// Configuración (igual que pages/Configuracion.jsx): apariencia, Tany, cuenta, ayuda,
// seguridad (correo y contraseña) y zona de cuidado.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../servicios/api.dart';
import '../../servicios/audios.dart';
import '../../servicios/preferencias.dart';
import '../../servicios/progreso.dart';
import '../../servicios/sesion.dart';
import '../../servicios/tema.dart';
import '../../tema/colores.dart';
import '../../widgets/barra_superior.dart';
import '../../widgets/comunes.dart';
import '../../widgets/menu_lateral.dart';
import '../../widgets/seccion.dart';
import '../../widgets/tany.dart';
import 'seguridad_cuenta.dart';

class PantallaConfiguracion extends StatefulWidget {
  const PantallaConfiguracion({super.key});

  @override
  State<PantallaConfiguracion> createState() => _PantallaConfiguracionState();
}

class _PantallaConfiguracionState extends State<PantallaConfiguracion> {
  late final _apodo = TextEditingController(text: Preferencias.apodo);
  bool _voz = VozTany.activa;
  String? _reaccion; // reacción momentánea de Tany (null = sigue su rutina)
  String? _ayuda;
  Timer? _t;
  final Map<String, String> _avisos = {};

  @override
  void initState() {
    super.initState();
    VozTany.decir([VozTany.elegir('ayuda')], onFrase: (f) {
      if (!mounted || f.texto.isEmpty) return;
      setState(() => _ayuda = f.texto);
      Future<void>.delayed(const Duration(seconds: 5), () {
        if (mounted) setState(() => _ayuda = null);
      });
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    _apodo.dispose();
    Audios.detener();
    super.dispose();
  }

  void _reaccionar(String estado) {
    _t?.cancel();
    setState(() => _reaccion = estado);
    _t = Timer(const Duration(milliseconds: 3500), () {
      if (mounted) setState(() => _reaccion = null);
    });
  }

  void _avisar(String seccion, String texto) => setState(() => _avisos[seccion] = texto);

  Widget _aviso(String seccion) {
    final texto = _avisos[seccion];
    if (texto == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Aparecer(child: Alerta('✓ $texto', info: true)),
    );
  }

  Future<bool> _confirmar(String titulo, String texto, String boton, {bool peligro = false}) async {
    final r = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(titulo),
        content: Text(texto),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          FilledButton(
            style: peligro ? FilledButton.styleFrom(backgroundColor: Tx.rojo500, foregroundColor: Colors.white) : null,
            onPressed: () => Navigator.pop(context, true),
            child: Text(boton),
          ),
        ],
      ),
    );
    return r ?? false;
  }

  Future<void> _cambiarTema(String valor) async {
    await ControlTema.instancia.elegir(valor);
    _avisar('apariencia', valor == 'sistema' ? 'El tema seguirá al de tu celular.' : 'Tema $valor activado.');
    _reaccionar('feliz');
  }

  Future<void> _guardarApodo() async {
    FocusScope.of(context).unfocus();
    await Preferencias.cambiarApodo(_apodo.text);
    _apodo.text = Preferencias.apodo;
    _avisar('tany', Preferencias.apodo.isEmpty ? 'Tany usará tu primer nombre.' : 'Tany te llamará «${Preferencias.apodo}».');
    _reaccionar('agradecida');
  }

  Future<void> _reiniciar() async {
    if (!await _confirmar('¿Borrar tu progreso?',
        'Todas las lecciones volverán a estar bloqueadas, en la app y en la web.', 'Sí, reiniciar',
        peligro: true)) {
      return;
    }
    try {
      await Progreso.reiniciar();
      _avisar('cuidado', 'Tu progreso se reinició.');
      _reaccionar('animo');
    } on ErrorApi catch (e) {
      _avisar('cuidado', 'No se pudo reiniciar: ${e.mensaje}');
    }
  }

  Future<void> _restablecer() async {
    if (!await _confirmar('¿Restablecer ajustes?', 'Quita el apodo, la letra grande y vuelve al tema automático. Tu progreso no se borra.', 'Restablecer')) {
      return;
    }
    await Preferencias.restablecer();
    await ControlTema.instancia.elegir('sistema');
    _apodo.clear();
    _avisar('cuidado', 'Los ajustes regresaron a como estaban.');
    _reaccionar('sorpresa');
  }

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    final u = Sesion.instancia.usuario;
    final rol = '${u?['rol'] ?? ''}'.isEmpty ? 'Estudiante' : '${u!['rol']}'[0].toUpperCase() + '${u['rol']}'.substring(1);
    final nombre = '${u?['nombre_usuario'] ?? ''}'.trim();
    final foto = u?['foto_url'] as String?;

    return Scaffold(
      drawer: const MenuLateral(),
      body: Stack(
        children: [
          const Positioned.fill(child: FondoDecorativo()),
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
              children: [
                const BarraSuperior(),
                // ---------- Encabezado ----------
                Aparecer(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Insignia('Ajustes'),
                              const SizedBox(height: 8),
                              Wrap(children: [
                                Text('Configu', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: tx.texto)),
                                const TextoDegradado('ración', estilo: TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
                              ]),
                              Text('Haz que Tanextli se adapte a ti: apariencia, Tany y tu cuenta.',
                                  style: TextStyle(color: tx.textoSuave)),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 140,
                        height: 200,
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: Tany(
                            tam: 125,
                            estado: _reaccion,
                            rutina: _reaccion == null ? 'configuracion' : null,
                            entrada: 'deslizar',
                            mensaje: _reaccion == null ? _ayuda : null,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                // ---------- Apariencia ----------
                TarjetaSeccion(
                  icono: '🎨',
                  titulo: 'Apariencia',
                  subtitulo: 'Cómo se ve la app.',
                  retraso: 1,
                  children: [
                    Text('Tema', style: TextStyle(fontWeight: FontWeight.w700, color: tx.texto)),
                    const SizedBox(height: 8),
                    ValueListenableBuilder<String>(
                      valueListenable: ControlTema.instancia.elegido,
                      builder: (context, elegido, _) => SegmentedButton<String>(
                        showSelectedIcon: false,
                        segments: const [
                          ButtonSegment(value: 'claro', label: Text('☀️ Claro')),
                          ButtonSegment(value: 'oscuro', label: Text('🌙 Oscuro')),
                          ButtonSegment(value: 'sistema', label: Text('📱 Auto')),
                        ],
                        selected: {elegido},
                        onSelectionChanged: (s) => _cambiarTema(s.first),
                      ),
                    ),
                    const SizedBox(height: 10),
                    ValueListenableBuilder<bool>(
                      valueListenable: Preferencias.letraGrande,
                      builder: (context, activa, _) => _Interruptor(
                        icono: '🔠',
                        titulo: 'Letra más grande',
                        texto: 'Agranda los textos y botones de toda la app.',
                        activo: activa,
                        onCambiar: (v) {
                          Preferencias.cambiarLetraGrande(v);
                          if (v) _reaccionar('feliz');
                        },
                      ),
                    ),
                    _aviso('apariencia'),
                  ],
                ),
                // ---------- Tany ----------
                TarjetaSeccion(
                  icono: '🐺',
                  titulo: 'Tany',
                  subtitulo: 'Tu guía en cada lección.',
                  retraso: 2,
                  children: [
                    Text('¿Cómo quieres que te llame?', style: TextStyle(fontWeight: FontWeight.w700, color: tx.texto)),
                    Text.rich(
                      TextSpan(text: 'Ahora te dice: ', children: [
                        TextSpan(text: '«${Preferencias.nombreSaludo(u)}»', style: const TextStyle(fontWeight: FontWeight.w800)),
                      ]),
                      style: TextStyle(color: tx.textoSuave),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _apodo,
                            maxLength: 20,
                            onSubmitted: (_) => _guardarApodo(),
                            decoration: const InputDecoration(hintText: 'Escribe un apodo', counterText: ''),
                          ),
                        ),
                        const SizedBox(width: 10),
                        FilledButton(onPressed: _guardarApodo, child: const Text('Guardar')),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _Interruptor(
                      icono: '🔊',
                      titulo: 'Voz de Tany',
                      texto: 'Habla al darte la bienvenida, al acertar y al equivocarte.',
                      activo: _voz,
                      onCambiar: (v) async {
                        setState(() => _voz = v);
                        await VozTany.cambiar(v);
                        if (v) VozTany.decir([VozTany.elegir('ayuda')]);
                      },
                    ),
                    _aviso('tany'),
                  ],
                ),
                // ---------- Mi cuenta ----------
                TarjetaSeccion(
                  icono: '👤',
                  titulo: 'Mi cuenta',
                  subtitulo: 'Tus datos en Tanextli.',
                  retraso: 3,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 26,
                          backgroundColor: tx.verde200,
                          backgroundImage: foto != null ? NetworkImage(foto) : null,
                          child: foto == null
                              ? Text(
                                  nombre.isEmpty
                                      ? 'T'
                                      : nombre.split(RegExp(r'\s+')).take(2).map((p) => p[0]).join().toUpperCase(),
                                  style: TextStyle(fontWeight: FontWeight.w900, color: tx.primario),
                                )
                              : null,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(nombre, style: TextStyle(fontWeight: FontWeight.w800, color: tx.texto)),
                              Text('${u?['correo'] ?? ''}', style: TextStyle(color: tx.textoSuave, fontSize: 13)),
                              Text(rol, style: TextStyle(color: tx.primario, fontSize: 12.5, fontWeight: FontWeight.w700)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: Sesion.instancia.cerrarSesion,
                        icon: const Icon(Icons.logout_rounded),
                        label: const Text('Cerrar sesión'),
                      ),
                    ),
                  ],
                ),
                // ---------- Ayuda ----------
                TarjetaSeccion(
                  icono: '💡',
                  titulo: 'Ayuda',
                  subtitulo: 'Atajos útiles.',
                  children: [
                    _Accion('👋', 'Ver la bienvenida otra vez', 'Repite el recorrido inicial con Tany.',
                        () => context.push('/bienvenida')),
                    _Accion('📈', 'Ver mi avance', 'Tus logros, tu siguiente lección y tu vocabulario.',
                        () => context.go('/perfil')),
                    _Accion('🛡️', 'Aviso de privacidad', 'Qué datos usamos y cómo los cuidamos.',
                        () => context.push('/privacidad')),
                  ],
                ),
                // ---------- Seguridad ----------
                TarjetaSeccion(
                  icono: '🔐',
                  titulo: 'Seguridad',
                  subtitulo: 'Tu correo y tu contraseña.',
                  children: [
                    SeguridadCuenta(onAviso: (texto) => _avisar('seguridad', texto)),
                    _aviso('seguridad'),
                  ],
                ),
                // ---------- Zona de cuidado ----------
                TarjetaSeccion(
                  icono: '⚠️',
                  titulo: 'Zona de cuidado',
                  subtitulo: 'Acciones que no se pueden deshacer.',
                  borde: Tx.rojo500.withValues(alpha: .35),
                  children: [
                    _FilaCuidado(
                      icono: '↺',
                      titulo: 'Restablecer ajustes',
                      texto: 'Quita el apodo, la letra grande y vuelve al tema automático. No borra tu progreso.',
                      boton: OutlinedButton(onPressed: _restablecer, child: const Text('Restablecer')),
                    ),
                    const SizedBox(height: 12),
                    _FilaCuidado(
                      icono: '🗑️',
                      titulo: 'Reiniciar mi progreso',
                      texto: 'Borra tus lecciones completadas en todos tus dispositivos.',
                      boton: FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: Tx.rojo500, foregroundColor: Colors.white),
                        onPressed: _reiniciar,
                        child: const Text('Reiniciar'),
                      ),
                    ),
                    _aviso('cuidado'),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Interruptor extends StatelessWidget {
  const _Interruptor({
    required this.icono,
    required this.titulo,
    required this.texto,
    required this.activo,
    required this.onCambiar,
  });
  final String icono;
  final String titulo;
  final String texto;
  final bool activo;
  final ValueChanged<bool> onCambiar;

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    return Row(
      children: [
        Text(icono, style: const TextStyle(fontSize: 22)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(titulo, style: TextStyle(fontWeight: FontWeight.w700, color: tx.texto)),
              Text(texto, style: TextStyle(color: tx.textoSuave, fontSize: 13)),
            ],
          ),
        ),
        Switch(value: activo, onChanged: onCambiar),
      ],
    );
  }
}

class _Accion extends StatelessWidget {
  const _Accion(this.icono, this.titulo, this.texto, this.onTap);
  final String icono;
  final String titulo;
  final String texto;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: tx.fondo,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Text(icono, style: const TextStyle(fontSize: 22)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(titulo, style: TextStyle(fontWeight: FontWeight.w800, color: tx.texto)),
                      Text(texto, style: TextStyle(color: tx.textoSuave, fontSize: 13)),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: tx.textoTenue),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FilaCuidado extends StatelessWidget {
  const _FilaCuidado({required this.icono, required this.titulo, required this.texto, required this.boton});
  final String icono;
  final String titulo;
  final String texto;
  final Widget boton;

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(icono, style: const TextStyle(fontSize: 20)),
            const SizedBox(width: 10),
            Expanded(child: Text(titulo, style: TextStyle(fontWeight: FontWeight.w800, color: tx.texto))),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(left: 30, top: 2, bottom: 8),
          child: Text(texto, style: TextStyle(color: tx.textoSuave, fontSize: 13)),
        ),
        Align(alignment: Alignment.centerRight, child: boton),
      ],
    );
  }
}
