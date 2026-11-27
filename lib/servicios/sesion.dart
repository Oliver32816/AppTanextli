// Cuenta del usuario (igual que services/authService.js + App.jsx de la web):
// registro, inicio de sesión, sesión guardada, verificación de correo, contraseña y
// el "latido" que marca "Ahora" en Administración mientras la app está abierta.
import 'dart:async';

import 'package:flutter/widgets.dart';

import 'almacen.dart';
import 'api.dart';
import 'google.dart';
import 'progreso.dart';

class Sesion extends ChangeNotifier with WidgetsBindingObserver {
  Sesion._();
  static final Sesion instancia = Sesion._();

  static const _claveUsuario = 'tanextli_user';

  Map<String, dynamic>? usuario;
  bool revisando = true;
  Timer? _latido;
  StreamSubscription<void>? _vencida;
  // Cuentas anteriores a la verificación de correo pueden dejarla "para después" (solo mientras la app siga abierta)
  final Set<String> _verificacionPospuesta = {};

  bool get esAdmin => ['admin', 'superuser'].contains(usuario?['rol']);

  // Correo sin confirmar: cuenta nueva (false) = obligatorio; cuenta anterior (null) = se puede posponer.
  // Si el servidor no envía el dato, no se pide nada.
  bool get correoPendiente {
    final u = usuario;
    if (u == null || !u.containsKey('correo_verificado')) return false;
    final v = u['correo_verificado'];
    return v == false || (v == null && !_verificacionPospuesta.contains('${u['id']}'));
  }

  bool get verificacionObligatoria => usuario?['correo_verificado'] == false;

  // ---------- Arranque ----------
  Future<void> iniciar() async {
    WidgetsBinding.instance.addObserver(this);
    _vencida ??= Api.sesionVencida.listen((_) => cerrarSesion());

    if (Api.token != null) {
      try {
        final datos = await Api.pedir('/perfil');
        await _guardar(datos);
      } on ErrorApi catch (e) {
        if (e.sinConexion) {
          usuario = _usuarioGuardado(); // sin internet no se saca a la persona de la app
        } else {
          await _limpiar();
        }
      }
      if (usuario != null) await Progreso.sincronizar();
    }
    revisando = false;
    _ajustarLatido();
    notifyListeners();
  }

  Map<String, dynamic>? _usuarioGuardado() {
    final d = Almacen.json(_claveUsuario);
    return d is Map ? Map<String, dynamic>.from(d) : null;
  }

  Future<void> _guardar(Map<String, dynamic> datos) async {
    final token = datos['token'];
    if (token is String) await Almacen.guardarTexto(claveToken, token);
    final u = datos['usuario'];
    if (u is Map) {
      usuario = Map<String, dynamic>.from(u);
      await Almacen.guardarJson(_claveUsuario, usuario);
    }
  }

  Future<void> actualizarUsuario(Map<String, dynamic> cambios) async {
    usuario = {...?usuario, ...cambios};
    await Almacen.guardarJson(_claveUsuario, usuario);
    notifyListeners();
  }

  // Después de iniciar sesión (correo o Google): primero el progreso, luego la app
  Future<void> _entrar(Map<String, dynamic> datos) async {
    await _guardar(datos);
    await Progreso.sincronizar();
    _ajustarLatido();
    notifyListeners();
  }

  // ---------- Cuenta ----------
  Future<void> iniciarSesion(String correo, String password) async {
    final datos = await Api.pedir('/login',
        metodo: 'POST', cuerpo: {'correo': correo, 'password': password}, conToken: false);
    await _entrar(datos);
  }

  // Registro con correo y contraseña. Después de crear la cuenta inicia sesión sola.
  Future<void> registrar(String nombreUsuario, String correo, String password) async {
    await Api.pedir('/registro',
        metodo: 'POST',
        cuerpo: {'nombre_usuario': nombreUsuario, 'correo': correo, 'password': password},
        conToken: false);
    await iniciarSesion(correo, password);
  }

  // "Continuar con Google": credential es el idToken de Google (se conecta en una fase siguiente)
  Future<void> iniciarConGoogle(String credential) async {
    final datos = await Api.pedir('/auth/google', metodo: 'POST', cuerpo: {'credential': credential}, conToken: false);
    await _entrar(datos);
  }

  Future<void> cambiarPassword(String actual, String nueva) async {
    await Api.pedir('/perfil/password',
        metodo: 'PUT', cuerpo: {'password_actual': actual, 'password_nueva': nueva});
    await actualizarUsuario({'debe_cambiar_password': false});
  }

  // ---- Verificar el correo (código de 6 números) ----
  Future<Map<String, dynamic>> enviarCodigoVerificacion() =>
      Api.pedir('/auth/verificacion/enviar', metodo: 'POST', cuerpo: <String, dynamic>{});

  Future<void> confirmarCorreo(String codigo) async {
    final datos = await Api.pedir('/auth/verificacion/confirmar', metodo: 'POST', cuerpo: {'codigo': codigo});
    final u = datos['usuario'];
    await actualizarUsuario({if (u is Map) ...Map<String, dynamic>.from(u), 'correo_verificado': true});
  }

  // Configuración → "Verificar ahora": vuelve a pedir el código aunque la haya pospuesto
  void verificarAhora() {
    _verificacionPospuesta.remove('${usuario?['id']}');
    if (usuario != null && !usuario!.containsKey('correo_verificado')) usuario!['correo_verificado'] = null;
    notifyListeners();
  }

  void posponerVerificacion() {
    _verificacionPospuesta.add('${usuario?['id']}');
    notifyListeners();
  }

  // ---- Olvidé mi contraseña ----
  Future<void> pedirCodigoRestablecer(String correo) =>
      Api.pedir('/auth/password/olvide', metodo: 'POST', cuerpo: {'correo': correo}, conToken: false);

  Future<void> restablecerConCodigo(String correo, String codigo, String nueva) async {
    final datos = await Api.pedir('/auth/password/restablecer',
        metodo: 'POST',
        cuerpo: {'correo': correo, 'codigo': codigo, 'password_nueva': nueva},
        conToken: false);
    await _entrar(datos);
  }

  Future<void> cerrarSesion() async {
    _detenerLatido();
    Api.avisarSalida(); // quita el "Ahora" de esta cuenta antes de borrar el token
    ServicioGoogle.salir(); // la próxima vez vuelve a preguntar con qué cuenta entrar
    await _limpiar();
    notifyListeners();
  }

  Future<void> _limpiar() async {
    usuario = null;
    await Almacen.borrar(claveToken);
    await Almacen.borrar(_claveUsuario);
    await Progreso.olvidar();
  }

  // ---------- Latido: "Ahora" en Administración ----------
  void _ajustarLatido() {
    if (usuario != null) {
      _enviarLatido();
      _latido ??= Timer.periodic(const Duration(seconds: 30), (_) => _enviarLatido());
    } else {
      _detenerLatido();
    }
  }

  void _detenerLatido() {
    _latido?.cancel();
    _latido = null;
  }

  void _enviarLatido() {
    if (Api.token == null) return;
    Api.pedir('/auth/latido', metodo: 'POST', cuerpo: <String, dynamic>{}).then((_) {}, onError: (Object _) {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (usuario == null) return;
    if (state == AppLifecycleState.resumed) {
      _ajustarLatido();
    } else if (state == AppLifecycleState.paused || state == AppLifecycleState.detached) {
      _detenerLatido();
      Api.avisarSalida();
    }
  }
}
