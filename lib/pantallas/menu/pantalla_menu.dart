// Menú principal (igual que pages/Menu.jsx): saludo con Tany, tu avance, la palabra del día
// y las categorías con su progreso real.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../servicios/audios.dart';
import '../../servicios/contenido.dart';
import '../../servicios/estadisticas.dart';
import '../../servicios/progreso.dart';
import '../../servicios/sesion.dart';
import '../../tema/colores.dart';
import '../../widgets/barra_superior.dart';
import '../../widgets/comunes.dart';
import '../../widgets/menu_lateral.dart';
import '../../widgets/tany.dart';
import 'tarjeta_categoria.dart';

String _saludoDelDia() {
  final h = DateTime.now().hour;
  if (h < 12) return 'Buenos días';
  if (h < 19) return 'Buenas tardes';
  return 'Buenas noches';
}

String nombreSaludo(Map<String, dynamic>? usuario) {
  final primero = '${usuario?['nombre_usuario'] ?? ''}'.trim().split(' ').first;
  if (primero.isEmpty) return 'amigo';
  return primero[0].toUpperCase() + primero.substring(1).toLowerCase();
}

// Una palabra distinta cada día (la misma para todos ese día)
Palabra? _palabraDelDia() {
  final todas = Contenido.todasLasPalabras().where((p) => p.nahuatl.isNotEmpty && p.espanol.isNotEmpty && p.audio != null).toList();
  if (todas.isEmpty) return null;
  final dia = DateTime.now().millisecondsSinceEpoch ~/ 86400000;
  return todas[dia % todas.length];
}

class PantallaMenu extends StatefulWidget {
  const PantallaMenu({super.key});

  @override
  State<PantallaMenu> createState() => _PantallaMenuState();
}

class _PantallaMenuState extends State<PantallaMenu> {
  String? _globo;
  Timer? _tGlobo;

  @override
  void initState() {
    super.initState();
    // Tany se presenta (la primera vez) y pregunta qué quieres aprender
    VozTany.decir(VozTany.secuenciaMenu(), onFrase: (f) {
      if (!mounted) return;
      _tGlobo?.cancel();
      setState(() => _globo = f.texto.isEmpty ? null : f.texto);
      _tGlobo = Timer(const Duration(seconds: 7), () {
        if (mounted) setState(() => _globo = null);
      });
    });
  }

  @override
  void dispose() {
    _tGlobo?.cancel();
    Audios.detener();
    super.dispose();
  }

  // Se vuelve a dibujar cuando cambia el avance (al terminar una lección o sincronizar)
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
        valueListenable: Progreso.cambios,
        builder: (context, _, __) => _contenido(context),
      );

  Widget _contenido(BuildContext context) {
    final resumen = Estadisticas.resumen();
    final siguiente = Estadisticas.siguienteLeccion();
    final ancho = MediaQuery.sizeOf(context).width;

    return Scaffold(
      drawer: const MenuLateral(),
      body: Stack(
        children: [
          const Positioned.fill(child: FondoDecorativo()),
          const Positioned.fill(child: _HojasFlotando()),
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
              children: [
                const BarraSuperior(),
                const SizedBox(height: 8),
                Aparecer(child: _Hero(globo: _globo, siguiente: siguiente)),
                const SizedBox(height: 16),
                Aparecer(retraso: 1, child: _Datos(resumen: resumen)),
                const SizedBox(height: 16),
                const Aparecer(retraso: 2, child: _PalabraDelDia()),
                const SizedBox(height: 26),
                Aparecer(
                  retraso: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Elige qué aprender',
                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: context.tx.texto)),
                      const SizedBox(height: 2),
                      Text('Cada categoría tiene lecciones cortas y un repaso final.',
                          style: TextStyle(color: context.tx.textoSuave)),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                GridView.count(
                  crossAxisCount: ancho >= 640 ? 2 : 1,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 14,
                  childAspectRatio: ancho >= 640 ? 1.45 : 1.75,
                  children: [
                    for (final (i, id) in Contenido.orden.indexed)
                      TarjetaCategoria(avance: Estadisticas.avanceDe(id), indice: i),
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

// ---------- Bienvenida ----------
class _Hero extends StatelessWidget {
  const _Hero({required this.globo, required this.siguiente});
  final String? globo;
  final SiguienteLeccion? siguiente;

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    final sig = siguiente;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: tx.oscuro
              ? const [Color(0xFF1F5C41), Color(0xFF15402D), Color(0xFF0B1F16)]
              : const [Tx.verde500, Tx.verde700, Tx.verde900],
          stops: const [0, .55, 1],
        ),
        boxShadow: const [BoxShadow(color: Color(0x590F2E22), blurRadius: 60, offset: Offset(0, 30), spreadRadius: -20)],
      ),
      child: Stack(
        children: [
          // Brillo naranja en la esquina (radial-gradient del hero en la web)
          Positioned(
            right: -80,
            bottom: -80,
            child: Container(
              width: 260,
              height: 260,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [Color(0x59F08C2B), Color(0x00F08C2B)]),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .15),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: Colors.white.withValues(alpha: .2)),
                  ),
                  child: Text(_saludoDelDia(),
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
                ),
                const SizedBox(height: 12),
                Wrap(
                  alignment: WrapAlignment.center,
                  children: [
                    const Text('¡Hola, ',
                        style: TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: -.5)),
                    TextoDegradado(
                      nombreSaludo(Sesion.instancia.usuario),
                      colores: const [Color(0xFFFFD29A), Color(0xFFFFFFFF), Color(0xFFC8EFD6)],
                      estilo: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: -.5),
                    ),
                    const Text('!',
                        style: TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800)),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Tu esfuerzo de hoy te acerca a grandes logros. Sigue aprendiendo náhuatl con Tany.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white.withValues(alpha: .85), fontSize: 15, height: 1.4),
                ),
                const SizedBox(height: 16),
                if (sig != null)
                  Material(
                    color: tx.oscuro ? const Color(0xFFE7F5EC) : Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => context.push('/categoria/${sig.categoria.id}/leccion/${sig.leccion.id}'),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(10, 10, 16, 10),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: tx.oscuro ? const Color(0xFFC8EFD6) : const Color(0xFFE6F7EC),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(sig.categoria.icono, style: const TextStyle(fontSize: 22)),
                            ),
                            const SizedBox(width: 12),
                            Flexible(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('CONTINUAR',
                                      style: TextStyle(
                                          fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1, color: Tx.verde600)),
                                  Text(sig.titulo,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w800, color: Tx.verde900, fontSize: 15)),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            const Text('→', style: TextStyle(color: Tx.verde700, fontSize: 20, fontWeight: FontWeight.w800)),
                          ],
                        ),
                      ),
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
                    child: const Text('🏆 ¡Completaste todas las lecciones!',
                        style: TextStyle(fontWeight: FontWeight.w800, color: Tx.verde900)),
                  ),
                TextButton(
                  onPressed: () => context.push('/perfil'),
                  child: const Text('Ver mi progreso',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        decoration: TextDecoration.underline,
                        decorationColor: Colors.white54,
                      )),
                ),
                // Tany sobre su orbe
                SizedBox(
                  height: 270,
                  child: Stack(
                    alignment: Alignment.bottomCenter,
                    children: [
                      Positioned(
                        bottom: -40,
                        child: Container(
                          width: 230,
                          height: 230,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                                colors: [Colors.white.withValues(alpha: .22), Colors.white.withValues(alpha: 0)]),
                          ),
                        ),
                      ),
                      const Positioned(top: 40, left: 30, child: _Chispa(retraso: 0)),
                      const Positioned(top: 90, right: 26, child: _Chispa(retraso: 1)),
                      const Positioned(bottom: 60, left: 50, child: _Chispa(retraso: 2)),
                      Positioned(bottom: 0, child: Tany(tam: 190, mensaje: globo, rutina: 'menu', entrada: 'asomar')),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Chispa extends StatefulWidget {
  const _Chispa({required this.retraso});
  final int retraso;

  @override
  State<_Chispa> createState() => _ChispaState();
}

class _ChispaState extends State<_Chispa> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 3))
    ..value = widget.retraso / 3
    ..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: Tween(begin: .25, end: 1.0).animate(_c),
        child: ScaleTransition(
          scale: Tween(begin: .7, end: 1.15).animate(_c),
          child: const Text('✦', style: TextStyle(color: Color(0xFFFFD29A), fontSize: 18)),
        ),
      );
}

// ---------- Tu avance: números que suben poco a poco ----------
class _Datos extends StatelessWidget {
  const _Datos({required this.resumen});
  final Resumen resumen;

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    Widget dato(int valor, String sufijo, String texto, String icono) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
            decoration: BoxDecoration(color: tx.fondo2, borderRadius: BorderRadius.circular(16)),
            child: Column(
              children: [
                Text(icono, style: const TextStyle(fontSize: 20)),
                const SizedBox(height: 4),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: valor.toDouble()),
                  duration: const Duration(milliseconds: 900),
                  curve: Curves.easeOutCubic,
                  builder: (context, v, _) => Text('${v.round()}$sufijo',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        color: tx.oscuro ? Tx.verde400 : Tx.verde700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      )),
                ),
                Text(texto,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: tx.textoSuave)),
              ],
            ),
          ),
        );

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: tx.superficie,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: tx.borde),
      ),
      child: Row(
        children: [
          dato(resumen.porcentaje, '%', 'de avance total', '📈'),
          const SizedBox(width: 8),
          dato(resumen.leccionesCompletadas, '', 'de ${resumen.leccionesTotales} lecciones', '✅'),
          const SizedBox(width: 8),
          dato(resumen.palabras, '', 'palabras aprendidas', '📖'),
        ],
      ),
    );
  }
}

// ---------- Palabra del día con su audio ----------
class _PalabraDelDia extends StatefulWidget {
  const _PalabraDelDia();

  @override
  State<_PalabraDelDia> createState() => _PalabraDelDiaState();
}

class _PalabraDelDiaState extends State<_PalabraDelDia> with SingleTickerProviderStateMixin {
  final Palabra? _palabra = _palabraDelDia();
  bool _sonando = false;
  late final AnimationController _ondas = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));

  @override
  void dispose() {
    _ondas.dispose();
    super.dispose();
  }

  Future<void> _escuchar() async {
    setState(() => _sonando = true);
    _ondas.repeat();
    await Audios.reproducir(_palabra?.audio);
    if (!mounted) return;
    _ondas.stop();
    setState(() => _sonando = false);
  }

  @override
  Widget build(BuildContext context) {
    final p = _palabra;
    if (p == null) return const SizedBox.shrink();
    final tx = context.tx;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Tx.naranja500.withValues(alpha: .25)),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [tx.naranja100, tx.fondo2],
          stops: const [0, .65],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('✨ PALABRA DEL DÍA',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.4,
                color: tx.oscuro ? const Color(0xFFF5B06B) : const Color(0xFFB8601A),
              )),
          const SizedBox(height: 6),
          TextoDegradado(
            p.nahuatl,
            colores: tx.oscuro
                ? const [Color(0xFFF5B06B), Tx.naranja500, Tx.verde400]
                : const [Color(0xFFB8601A), Tx.naranja500, Tx.verde600],
            estilo: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900, letterSpacing: -.5),
          ),
          Text(p.espanol, style: TextStyle(fontWeight: FontWeight.w700, color: tx.textoSuave, fontSize: 16)),
          const SizedBox(height: 12),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Tx.naranja500,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
            onPressed: _sonando ? null : _escuchar,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedBuilder(
                  animation: _ondas,
                  builder: (context, _) => Row(
                    children: [
                      for (var i = 0; i < 4; i++)
                        Container(
                          margin: const EdgeInsets.symmetric(horizontal: 1.5),
                          width: 3,
                          height: _sonando ? 6 + 10 * (0.5 + 0.5 * math.sin((_ondas.value + i * .2) * 2 * math.pi)) : 8,
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(2)),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Text(_sonando ? 'Escuchando…' : 'Escuchar'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------- Hojas que flotan en el fondo ----------
class _HojasFlotando extends StatefulWidget {
  const _HojasFlotando();

  @override
  State<_HojasFlotando> createState() => _HojasFlotandoState();
}

class _HojasFlotandoState extends State<_HojasFlotando> with SingleTickerProviderStateMixin {
  static const _hojas = [
    (x: .08, d: .0, s: 22.0),
    (x: .22, d: .3, s: 16.0),
    (x: .41, d: .15, s: 26.0),
    (x: .63, d: .5, s: 18.0),
    (x: .78, d: .65, s: 24.0),
    (x: .92, d: .2, s: 15.0),
  ];
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 20))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final opacidad = context.tx.oscuro ? .18 : .45;
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, c) => AnimatedBuilder(
          animation: _c,
          builder: (context, _) => Stack(
            children: [
              for (final h in _hojas)
                Builder(builder: (context) {
                  final t = (_c.value + h.d) % 1;
                  return Positioned(
                    left: c.maxWidth * h.x + 18 * math.sin(t * 4 * math.pi),
                    top: c.maxHeight * t - 30,
                    child: Opacity(
                      opacity: opacidad,
                      child: Transform.rotate(
                        angle: t * 4 * math.pi,
                        child: Text('🍃', style: TextStyle(fontSize: h.s)),
                      ),
                    ),
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }
}
