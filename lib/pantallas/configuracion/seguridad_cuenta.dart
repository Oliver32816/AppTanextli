// Configuración → Seguridad (igual que components/SeguridadCuenta.jsx): estado del correo y contraseña.
// Las contraseñas se guardan cifradas: nadie puede verlas. Se puede CAMBIAR (con la actual) o
// CREAR UNA NUEVA con un código que llega al correo (si no la recuerdas o entras con Google).
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../servicios/api.dart';
import '../../servicios/sesion.dart';
import '../../tema/colores.dart';
import '../../widgets/comunes.dart';

class SeguridadCuenta extends StatefulWidget {
  const SeguridadCuenta({super.key, required this.onAviso});
  final ValueChanged<String> onAviso;

  @override
  State<SeguridadCuenta> createState() => _SeguridadCuentaState();
}

class _SeguridadCuentaState extends State<SeguridadCuenta> {
  String? _modo; // null | cambiar | codigo
  final _actual = TextEditingController();
  final _nueva = TextEditingController();
  final _repetir = TextEditingController();
  final _codigo = TextEditingController();
  bool _codigoEnviado = false;
  bool _cargando = false;
  String? _error;
  int _espera = 0;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _nueva.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _t?.cancel();
    for (final c in [_actual, _nueva, _repetir, _codigo]) {
      c.dispose();
    }
    super.dispose();
  }

  void _limpiar() {
    for (final c in [_actual, _nueva, _repetir, _codigo]) {
      c.clear();
    }
    _error = null;
    _codigoEnviado = false;
  }

  void _abrir(String modo) => setState(() {
        _limpiar();
        _modo = _modo == modo ? null : modo;
      });

  String? _validarNueva() {
    if (_nueva.text.length < 8) return 'La nueva contraseña debe tener al menos 8 caracteres.';
    if (_nueva.text != _repetir.text) return 'Las contraseñas nuevas no coinciden.';
    return null;
  }

  Future<void> _guardarCambio() async {
    final problema = _validarNueva() ?? (_nueva.text == _actual.text ? 'La nueva contraseña debe ser distinta de la actual.' : null);
    if (problema != null) return setState(() => _error = problema);
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      await Sesion.instancia.cambiarPassword(_actual.text, _nueva.text);
      setState(() {
        _limpiar();
        _modo = null;
      });
      widget.onAviso('Contraseña actualizada. Úsala la próxima vez que entres.');
    } on ErrorApi catch (e) {
      setState(() => _error = e.status == 401 ? 'La contraseña actual no es correcta.' : e.mensaje);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  Future<void> _enviarCodigo() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      await Sesion.instancia.pedirCodigoRestablecer('${Sesion.instancia.usuario?['correo'] ?? ''}');
      setState(() {
        _codigoEnviado = true;
        _espera = 60;
      });
      _t?.cancel();
      _t = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted || _espera <= 0) return t.cancel();
        setState(() => _espera--);
      });
    } on ErrorApi catch (e) {
      setState(() => _error = e.mensaje);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  Future<void> _guardarConCodigo() async {
    if (_codigo.text.length != 6) return setState(() => _error = 'El código tiene 6 números.');
    final problema = _validarNueva();
    if (problema != null) return setState(() => _error = problema);
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      await Sesion.instancia.restablecerConCodigo(
          '${Sesion.instancia.usuario?['correo'] ?? ''}', _codigo.text, _nueva.text);
      if (!mounted) return;
      setState(() {
        _limpiar();
        _modo = null;
      });
      widget.onAviso('¡Listo! Tu contraseña nueva ya funciona para entrar con tu correo.');
    } on ErrorApi catch (e) {
      setState(() => _error = e.mensaje);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  // Botón para abrir cada opción (resaltado si está abierta)
  Widget _boton(String modo, String texto) => _modo == modo
      ? FilledButton.tonal(onPressed: () => _abrir(modo), child: Text(texto))
      : OutlinedButton(onPressed: () => _abrir(modo), child: Text(texto));

  Widget _campo(TextEditingController c, String pista) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: _CampoPassword(controller: c, pista: pista),
      );

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    final u = Sesion.instancia.usuario;
    final conGoogle = u?['proveedor'] == 'google';
    final verificado = u?['correo_verificado'] == true;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ---------- Correo ----------
        Row(
          children: [
            const Text('✉️', style: TextStyle(fontSize: 22)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Correo', style: TextStyle(fontWeight: FontWeight.w700, color: tx.texto)),
                  Text('${u?['correo'] ?? ''}', style: TextStyle(color: tx.textoSuave, fontSize: 13)),
                ],
              ),
            ),
            if (u != null && u.containsKey('correo_verificado'))
              verificado
                  ? Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(color: tx.verde100, borderRadius: BorderRadius.circular(99)),
                      child: Text('✓ Verificado',
                          style: TextStyle(color: tx.primario, fontWeight: FontWeight.w800, fontSize: 12.5)),
                    )
                  : TextButton(
                      onPressed: Sesion.instancia.verificarAhora,
                      child: const Text('Verificar ahora'),
                    ),
          ],
        ),
        const SizedBox(height: 14),
        // ---------- Contraseña ----------
        Row(
          children: [
            const Text('🔑', style: TextStyle(fontSize: 22)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Contraseña', style: TextStyle(fontWeight: FontWeight.w700, color: tx.texto)),
                  Text(
                    conGoogle
                        ? 'Entras con Google. Si quieres, crea una contraseña para entrar también con tu correo.'
                        : 'Está guardada cifrada: nadie puede verla, ni el equipo de Tanextli.',
                    style: TextStyle(color: tx.textoSuave, fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (!conGoogle) _boton('cambiar', 'Cambiar contraseña'),
            _boton('codigo', conGoogle ? 'Crear contraseña' : 'No la recuerdo'),
          ],
        ),
        if (_modo == 'cambiar') ...[
          const SizedBox(height: 14),
          _campo(_actual, 'Contraseña actual'),
          _campo(_nueva, 'Contraseña nueva'),
          _Fuerza(_nueva.text),
          const SizedBox(height: 10),
          _campo(_repetir, 'Repite la contraseña nueva'),
          if (_error != null) ...[Alerta(_error!), const SizedBox(height: 10)],
          BotonPrincipal(texto: 'Guardar contraseña', cargando: _cargando, onPressed: _guardarCambio),
        ],
        if (_modo == 'codigo') ...[
          const SizedBox(height: 14),
          if (!_codigoEnviado) ...[
            Text('Te enviaremos un código de 6 números a ${u?['correo'] ?? 'tu correo'}.',
                style: TextStyle(color: tx.textoSuave)),
            const SizedBox(height: 10),
            if (_error != null) ...[Alerta(_error!), const SizedBox(height: 10)],
            BotonPrincipal(texto: 'Enviarme el código', textoCargando: 'Enviando…', cargando: _cargando, onPressed: _enviarCodigo),
          ] else ...[
            const Alerta('Revisa tu correo (también la carpeta de spam).', info: true),
            const SizedBox(height: 10),
            TextField(
              controller: _codigo,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              maxLength: 6,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: 10),
              decoration: const InputDecoration(hintText: '••••••', counterText: ''),
            ),
            const SizedBox(height: 10),
            _campo(_nueva, 'Contraseña nueva'),
            _Fuerza(_nueva.text),
            const SizedBox(height: 10),
            _campo(_repetir, 'Repite la contraseña nueva'),
            if (_error != null) ...[Alerta(_error!), const SizedBox(height: 10)],
            BotonPrincipal(texto: 'Guardar contraseña', cargando: _cargando, onPressed: _guardarConCodigo),
            Center(
              child: TextButton(
                onPressed: _espera > 0 || _cargando ? null : _enviarCodigo,
                child: Text(_espera > 0 ? 'Reenviar en $_espera s' : 'Reenviar código'),
              ),
            ),
          ],
        ],
      ],
    );
  }
}

class _CampoPassword extends StatefulWidget {
  const _CampoPassword({required this.controller, required this.pista});
  final TextEditingController controller;
  final String pista;

  @override
  State<_CampoPassword> createState() => _CampoPasswordState();
}

class _CampoPasswordState extends State<_CampoPassword> {
  bool _ver = false;

  @override
  Widget build(BuildContext context) => TextField(
        controller: widget.controller,
        obscureText: !_ver,
        maxLength: 72,
        decoration: InputDecoration(
          hintText: widget.pista,
          counterText: '',
          prefixIcon: const Icon(Icons.lock_outline_rounded),
          suffixIcon: IconButton(
            tooltip: _ver ? 'Ocultar' : 'Mostrar',
            icon: Icon(_ver ? Icons.visibility_off_outlined : Icons.visibility_outlined),
            onPressed: () => setState(() => _ver = !_ver),
          ),
        ),
      );
}

// Qué tan segura es la contraseña nueva (solo orienta; el mínimo son 8 caracteres)
class _Fuerza extends StatelessWidget {
  const _Fuerza(this.password);
  final String password;

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    final reglas = [
      (password.length >= 8, '8 caracteres o más'),
      (RegExp(r'[a-z]').hasMatch(password) && RegExp(r'[A-Z]').hasMatch(password), 'Mayúsculas y minúsculas'),
      (RegExp(r'\d').hasMatch(password), 'Al menos un número'),
      (RegExp(r'[^A-Za-z0-9]').hasMatch(password) || password.length >= 12, 'Un símbolo o 12 caracteres'),
    ];
    final puntos = reglas.where((r) => r.$1).length;
    final nivel = password.isEmpty ? 0 : (password.length < 8 || puntos <= 2 ? 1 : (puntos == 3 ? 2 : 3));
    const colores = [Colors.transparent, Tx.rojo500, Tx.naranja500, Tx.verde600];
    const textos = ['', 'Débil', 'Aceptable', 'Fuerte'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (var i = 1; i <= 3; i++)
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  height: 6,
                  margin: const EdgeInsets.only(right: 4),
                  decoration: BoxDecoration(
                    color: nivel >= i ? colores[nivel] : tx.borde,
                    borderRadius: BorderRadius.circular(9),
                  ),
                ),
              ),
            if (password.isNotEmpty) ...[
              const SizedBox(width: 6),
              Text(textos[nivel], style: TextStyle(fontWeight: FontWeight.w800, color: colores[nivel], fontSize: 12.5)),
            ],
          ],
        ),
        const SizedBox(height: 6),
        for (final r in reglas)
          Text('${r.$1 ? '✓' : '•'} ${r.$2}',
              style: TextStyle(fontSize: 12.5, color: r.$1 ? tx.primario : tx.textoTenue, fontWeight: FontWeight.w600)),
      ],
    );
  }
}
