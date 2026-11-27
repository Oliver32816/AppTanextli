// Inicio de sesión, registro y "¿La olvidaste?" (igual que pages/Auth/AuthScreen.jsx):
// fondo animado, Tany con palabras en náhuatl que cambian en burbujas y el formulario.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../servicios/api.dart';
import '../../servicios/contenido.dart';
import '../../servicios/google.dart';
import '../../servicios/sesion.dart';
import '../../tema/colores.dart';
import '../../widgets/comunes.dart';
import '../../widgets/tany.dart';
import 'recuperar_password.dart';

final _correoValido = RegExp(r'^[^\s@]+@[^\s@]+\.[a-z]{2,}$', caseSensitive: false);

// Vocabulario de las lecciones para las burbujas: las palabras más cortas, sin repetir y al azar
List<Palabra> _armarVocabulario() {
  final vistas = <String>{};
  final lista = <Palabra>[];
  for (final p in Contenido.todasLasPalabras()) {
    if (p.nahuatl.isEmpty || p.nahuatl.length > 16) continue;
    if (!vistas.add(p.nahuatl.toLowerCase())) continue;
    lista.add(p);
  }
  return lista..shuffle(math.Random());
}

class PantallaAuth extends StatefulWidget {
  const PantallaAuth({super.key});

  @override
  State<PantallaAuth> createState() => _PantallaAuthState();
}

class _PantallaAuthState extends State<PantallaAuth> {
  final _nombre = TextEditingController();
  final _correo = TextEditingController();
  final _password = TextEditingController();

  bool _esRegistro = false;
  bool _recuperando = false;
  bool _verPassword = false;
  bool _aceptaTerminos = false;
  bool _cargando = false;
  String? _mensaje;
  String? _globo;
  String _estadoTany = 'reposo';
  List<double>? _mirada;
  Timer? _tGlobo;

  // Tany reacciona un rato (con globo y expresión) y luego vuelve a reposo (como useMascota de la web)
  void _decir(String? texto, [int ms = 3000, String estado = 'reposo']) {
    _tGlobo?.cancel();
    setState(() {
      _globo = texto;
      _estadoTany = estado;
    });
    _tGlobo = Timer(Duration(milliseconds: ms), () {
      if (mounted) {
        setState(() {
          _globo = null;
          _estadoTany = 'reposo';
        });
      }
    });
  }

  @override
  void initState() {
    super.initState();
    // Al abrir la pantalla Tany saluda con un globo
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _decir('¡Hola! Inicia sesión para seguir aprendiendo náhuatl', 5000, 'saludando'),
    );
    // ¿La app se abrió de nuevo al regresar de "Continuar con Google"?
    ServicioGoogle.tokenAlAbrir().then((token) {
      if (token != null && mounted) _entrarConGoogle(token);
    });
  }

  @override
  void dispose() {
    _tGlobo?.cancel();
    _nombre.dispose();
    _correo.dispose();
    _password.dispose();
    super.dispose();
  }

  void _alternarModo() {
    setState(() {
      _esRegistro = !_esRegistro;
      _mensaje = null;
    });
    _decir(_esRegistro ? '¡Crea tu cuenta!' : '¡Qué bueno verte de nuevo!', 2500, 'feliz');
  }

  Future<void> _enviar() async {
    FocusScope.of(context).unfocus();
    final correo = _correo.text.trim();
    setState(() => _mensaje = null);

    if (correo.isEmpty || _password.text.isEmpty || (_esRegistro && _nombre.text.trim().isEmpty)) {
      setState(() => _mensaje = 'Completa todos los campos.');
      return;
    }
    if (_esRegistro && !_correoValido.hasMatch(correo)) {
      setState(() => _mensaje =
          'Escribe un correo electrónico real (por ejemplo, nombre@gmail.com). Te enviaremos un código para confirmarlo.');
      _decir('Revisa tu correo', 3500, 'pensando');
      return;
    }
    if (_esRegistro && _password.text.length < 8) {
      setState(() => _mensaje = 'La contraseña debe tener mínimo 8 caracteres.');
      return;
    }
    if (_esRegistro && !_aceptaTerminos) {
      setState(() => _mensaje = 'Para crear tu cuenta acepta los Términos y condiciones y el Aviso de privacidad.');
      _decir('Falta aceptar los términos', 3500, 'pensando');
      return;
    }

    setState(() => _cargando = true);
    _decir('Un momento…', 10000, 'pensando');
    try {
      if (_esRegistro) {
        await Sesion.instancia.registrar(_nombre.text.trim(), correo, _password.text);
      } else {
        await Sesion.instancia.iniciarSesion(correo, _password.text);
      }
      if (mounted) _decir(_esRegistro ? '¡Cuenta creada!' : '¡Bienvenido!', 2500, 'celebrando');
      // Sesion avisa al router y la app pasa sola al menú (o a verificar el correo)
    } on ErrorApi catch (e) {
      if (!mounted) return;
      setState(() {
        if (_esRegistro && e.status == 409) {
          _mensaje = 'Ese correo ya tiene una cuenta. Inicia sesión o entra con Google.';
        } else if (!_esRegistro && (e.status == 401 || e.status == 404)) {
          _mensaje = 'Correo o contraseña incorrectos. Si aún no tienes cuenta, crea una.';
        } else {
          _mensaje = e.mensaje;
        }
      });
      _decir(_esRegistro ? 'Revisa tus datos' : 'No encontré tu cuenta', 4000, 'error');
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  // "Continuar con Google": se elige la cuenta en el navegador → el servidor revisa el token
  Future<void> _entrarConGoogle([String? tokenListo]) async {
    setState(() {
      _mensaje = null;
      _cargando = true;
    });
    _decir('Un momento…', 10000, 'pensando');
    try {
      final token = tokenListo ?? await ServicioGoogle.obtenerToken();
      if (token == null) {
        _decir(null, 100); // regresó sin elegir cuenta
        return;
      }
      await Sesion.instancia.iniciarConGoogle(token);
      if (mounted) _decir('¡Bienvenido!', 2500, 'celebrando');
    } on ErrorGoogle catch (e) {
      if (mounted) setState(() => _mensaje = e.mensaje);
      _decir('No pude entrar con Google', 4000, 'error');
    } on ErrorApi catch (e) {
      if (mounted) setState(() => _mensaje = e.mensaje);
      _decir('No pude entrar con Google', 4000, 'error');
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: FondoDecorativo()),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const MarcaTanextli(),
                          const Spacer(),
                          const BotonTema(),
                        ],
                      ),
                      const SizedBox(height: 4),
                      _EscenaTany(
                        globo: _globo,
                        estado: _estadoTany,
                        mirada: _mirada,
                        onDespertar: () => _decir('¡Uy! Me quedé dormida… ¡ya desperté!', 3000, 'sorprendida'),
                      ),
                      Aparecer(
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
                          decoration: BoxDecoration(
                            color: tx.superficie,
                            borderRadius: BorderRadius.circular(Tx.radioL),
                            border: Border.all(color: tx.borde),
                            boxShadow: const [
                              BoxShadow(color: Color(0x330F2E22), blurRadius: 40, offset: Offset(0, 20), spreadRadius: -18),
                            ],
                          ),
                          child: AnimatedSize(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeOutCubic,
                            child: _recuperando
                                ? RecuperarPassword(
                                    correoInicial: _correo.text.trim(),
                                    decir: _decir,
                                    onVolver: () {
                                      setState(() {
                                        _recuperando = false;
                                        _mensaje = null;
                                      });
                                      _decir('¡Qué bueno verte de nuevo!', 2500, 'feliz');
                                    },
                                  )
                                : _formulario(context),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text.rich(
                        TextSpan(
                          text: 'Al continuar aceptas los ',
                          children: [
                            _enlace(context, 'términos', '/terminos'),
                            const TextSpan(text: ' y el '),
                            _enlace(context, 'aviso de privacidad', '/privacidad'),
                            const TextSpan(text: '.'),
                          ],
                        ),
                        textAlign: TextAlign.center,
                        style: TextStyle(color: tx.textoTenue, fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  WidgetSpan _enlace(BuildContext context, String texto, String ruta) => WidgetSpan(
        alignment: PlaceholderAlignment.baseline,
        baseline: TextBaseline.alphabetic,
        child: GestureDetector(
          onTap: () => context.push(ruta),
          child: Text(texto,
              style: TextStyle(
                color: context.tx.primario,
                fontWeight: FontWeight.w700,
                fontSize: 12.5,
                decoration: TextDecoration.underline,
                decorationColor: context.tx.primario,
              )),
        ),
      );

  Widget _formulario(BuildContext context) {
    final tx = context.tx;
    final tituloEstilo = TextStyle(fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: -.6, color: tx.texto);
    return Column(
      key: ValueKey(_esRegistro),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Aparecer(child: Insignia(_esRegistro ? 'Cuenta nueva' : 'Bienvenido de vuelta')),
        const SizedBox(height: 12),
        Aparecer(
          retraso: 1,
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.end,
            children: [
              Text(_esRegistro ? 'Crea tu ' : 'Inicia ', style: tituloEstilo),
              TextoDegradado(_esRegistro ? 'cuenta' : 'sesión', estilo: tituloEstilo),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Aparecer(
          retraso: 2,
          child: Text(
            _esRegistro ? 'Guarda tu avance y aprende a tu ritmo.' : 'Tu progreso te espera donde lo dejaste.',
            style: TextStyle(color: tx.textoSuave, fontSize: 15),
          ),
        ),
        const SizedBox(height: 18),
        Aparecer(
          retraso: 3,
          // Mientras escribe, Tany escucha y mira hacia el formulario
          child: Focus(
            onFocusChange: (enfocado) {
              setState(() => _mirada = enfocado ? const [4, 1] : null);
              if (enfocado) _decir(null, 4000, 'escuchando');
            },
            child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_esRegistro) ...[
                _Etiqueta('Nombre de usuario'),
                TextField(
                  controller: _nombre,
                  maxLength: 80,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.nickname],
                  decoration: const InputDecoration(
                    hintText: '¿Cómo te llamas?',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 14),
              ],
              _Etiqueta('Correo electrónico'),
              TextField(
                controller: _correo,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autocorrect: false,
                maxLength: 254,
                autofillHints: const [AutofillHints.email],
                decoration: const InputDecoration(
                  hintText: 'tucorreo@ejemplo.com',
                  prefixIcon: Icon(Icons.mail_outline_rounded),
                  counterText: '',
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(child: _Etiqueta('Contraseña')),
                  if (!_esRegistro)
                    TextButton(
                      onPressed: () {
                        setState(() {
                          _recuperando = true;
                          _mensaje = null;
                        });
                        _decir('Te ayudo a recuperarla', 3000, 'curiosa');
                      },
                      child: Text('¿La olvidaste?', style: TextStyle(color: tx.primario, fontWeight: FontWeight.w700)),
                    ),
                ],
              ),
              TextField(
                controller: _password,
                obscureText: !_verPassword,
                maxLength: 72,
                textInputAction: TextInputAction.done,
                autofillHints: [_esRegistro ? AutofillHints.newPassword : AutofillHints.password],
                onSubmitted: (_) => _enviar(),
                decoration: InputDecoration(
                  hintText: _esRegistro ? 'Mínimo 8 caracteres' : 'Tu contraseña',
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                  counterText: '',
                  suffixIcon: IconButton(
                    tooltip: _verPassword ? 'Ocultar contraseña' : 'Mostrar contraseña',
                    icon: Icon(_verPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                    onPressed: () => setState(() => _verPassword = !_verPassword),
                  ),
                ),
              ),
              if (_esRegistro) ...[
                const SizedBox(height: 10),
                InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => setState(() {
                    _aceptaTerminos = !_aceptaTerminos;
                    _mensaje = null;
                  }),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Checkbox(
                        value: _aceptaTerminos,
                        onChanged: (v) => setState(() {
                          _aceptaTerminos = v ?? false;
                          _mensaje = null;
                        }),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text.rich(
                            TextSpan(
                              text: 'He leído y acepto los ',
                              children: [
                                _enlace(context, 'Términos y condiciones', '/terminos'),
                                const TextSpan(text: ' y el '),
                                _enlace(context, 'Aviso de privacidad', '/privacidad'),
                                const TextSpan(text: '.'),
                              ],
                            ),
                            style: TextStyle(color: tx.textoSuave, fontSize: 13.5),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (_mensaje != null) ...[const SizedBox(height: 14), Alerta(_mensaje!)],
              const SizedBox(height: 18),
              BotonPrincipal(
                texto: _esRegistro ? 'Crear mi cuenta' : 'Entrar',
                flecha: true,
                cargando: _cargando,
                onPressed: _esRegistro && !_aceptaTerminos ? null : _enviar,
              ),
            ],
          ),
          ),
        ),
        const SizedBox(height: 16),
        Aparecer(
          retraso: 4,
          child: Row(
            children: [
              Expanded(child: Divider(color: tx.borde)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text('o', style: TextStyle(color: tx.textoTenue)),
              ),
              Expanded(child: Divider(color: tx.borde)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Aparecer(
          retraso: 4,
          child: SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _cargando ? null : () => _entrarConGoogle(),
              icon: const Text('G', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Color(0xFF4285F4))),
              label: Text(_esRegistro ? 'Registrarte con Google' : 'Continuar con Google'),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Center(
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(_esRegistro ? '¿Ya tienes cuenta?' : '¿Aún no tienes cuenta?',
                  style: TextStyle(color: tx.textoSuave)),
              TextButton(
                onPressed: _alternarModo,
                child: Text(_esRegistro ? 'Inicia sesión' : 'Crea una cuenta gratis',
                    style: TextStyle(color: tx.primario, fontWeight: FontWeight.w800)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Etiqueta extends StatelessWidget {
  const _Etiqueta(this.texto);
  final String texto;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6, left: 2),
        child: Text(texto, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: context.tx.texto)),
      );
}

// ---------- Escena: Tany sobre un orbe con tres burbujas de palabras que cambian por turnos ----------
class _EscenaTany extends StatefulWidget {
  const _EscenaTany({required this.globo, required this.estado, this.mirada, this.onDespertar});
  final String? globo;
  final String estado;
  final List<double>? mirada;
  final VoidCallback? onDespertar;

  @override
  State<_EscenaTany> createState() => _EscenaTanyState();
}

class _EscenaTanyState extends State<_EscenaTany> with SingleTickerProviderStateMixin {
  static final List<Palabra> _vocabulario = _armarVocabulario();
  final List<int> _indices = [0, 1, 2];
  int _turno = 0;
  int _siguiente = 3;
  Timer? _t;
  late final AnimationController _orbe = AnimationController(vsync: this, duration: const Duration(seconds: 10))
    ..repeat();

  @override
  void initState() {
    super.initState();
    if (_vocabulario.length > 3) {
      _t = Timer.periodic(const Duration(milliseconds: 1600), (_) {
        setState(() {
          _indices[_turno % 3] = _siguiente % _vocabulario.length;
          _siguiente++;
          _turno++;
        });
      });
    }
  }

  @override
  void dispose() {
    _t?.cancel();
    _orbe.dispose();
    super.dispose();
  }

  Widget _burbuja(int i) {
    final tx = context.tx;
    final p = _vocabulario.isEmpty ? null : _vocabulario[_indices[i] % _vocabulario.length];
    final espanol = p == null ? 'Familia' : (RegExp(r'^\d+$').hasMatch(p.espanol) ? 'Número ${p.espanol}' : p.espanol);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: tx.oscuro ? tx.fondo2 : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tx.borde),
        boxShadow: const [BoxShadow(color: Color(0x220F2E22), blurRadius: 18, offset: Offset(0, 8))],
      ),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 450),
        transitionBuilder: (child, a) => ScaleTransition(
          scale: CurvedAnimation(parent: a, curve: Curves.easeOutBack),
          child: FadeTransition(opacity: a, child: child),
        ),
        child: Column(
          key: ValueKey('${p?.nahuatl}-$i-${_indices[i]}'),
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(p?.nahuatl ?? 'Cenchan',
                style: TextStyle(fontWeight: FontWeight.w800, color: tx.primario, fontSize: 14)),
            Text(espanol, style: TextStyle(color: tx.textoTenue, fontSize: 11, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    return SizedBox(
      height: 290,
      child: Stack(
        alignment: Alignment.bottomCenter,
        clipBehavior: Clip.none,
        children: [
          // Orbe que cambia de forma detrás de Tany
          Positioned(
            bottom: 6,
            child: AnimatedBuilder(
              animation: _orbe,
              builder: (context, _) {
                final t = _orbe.value * 2 * math.pi;
                return Transform.rotate(
                  angle: t / 4,
                  child: Container(
                    width: 210 + 8 * math.sin(t),
                    height: 200 + 8 * math.cos(t),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(110 + 20 * math.sin(t)),
                        topRight: Radius.circular(90 + 20 * math.cos(t)),
                        bottomLeft: Radius.circular(95 - 15 * math.cos(t)),
                        bottomRight: Radius.circular(115 - 15 * math.sin(t)),
                      ),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [tx.verde200, tx.naranja100],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Positioned(top: 104, right: 0, child: _burbuja(0)),
          Positioned(top: 150, left: 0, child: _burbuja(1)),
          Positioned(bottom: 10, right: 8, child: _burbuja(2)),
          Positioned(
            bottom: 0,
            child: Tany(
              tam: 190,
              mensaje: widget.globo,
              estado: widget.estado,
              mirada: widget.mirada,
              entrada: 'rebote',
              onDespertar: widget.onDespertar,
            ),
          ),
        ],
      ),
    );
  }
}
