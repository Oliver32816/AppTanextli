// Acerca de Tanextli (igual que pages/AcercaDe.jsx): qué es, por qué el náhuatl,
// el equipo en carrusel, créditos del contenido y fuentes.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../tema/colores.dart';
import '../../widgets/barra_superior.dart';
import '../../widgets/comunes.dart';
import '../../widgets/menu_lateral.dart';
import '../../widgets/seccion.dart';
import '../../widgets/tany.dart';

// ====== Datos (los mismos de la web) ======
const _version = '1.0';

const _equipo = [
  ('Daniela Alvarado Isidro', 'Líder de proyecto, Análisis y Programación', Color.fromARGB(255, 15, 218, 120)),
  ('Karla Jazmín Calderón Hernández', 'Diseño y Programación', Color.fromARGB(250, 84, 6, 253)),
  ('Oliver Macias Fernández', 'Programación, Producción y Backend', Color.fromARGB(251, 18, 6, 253)),
  ('Roberto Carlos Rojas Valadez', 'Análisis y Programación', Color.fromARGB(187, 223, 237, 25)),
  ('Edgar Baez Santamaria', 'Análisis y Programación', Color.fromARGB(255, 248, 2, 2)),
  ('Araceli Arenas Castañeda', 'Colaboradora, Lingüista, Traducción y Voz de Tany', Color.fromARGB(255, 231, 5, 235)),
];

const _creditos = [
  ('🗺️', 'Variante del náhuatl', 'Náhuatl de la Sierra Noreste de Puebla'),
  ('📝', 'Palabras y traducciones', 'Araceli Arenas Castañeda y Daniela Alvarado Isidro'),
  ('🎙️', 'Audios de pronunciación', 'Voz de Tany: Araceli Arenas Castañeda'),
];

const _fuentes = [
  ('Instituto Nacional de Estadística y Geografía. (2020). Censo de Población y Vivienda 2020.',
      'https://www.inegi.org.mx/programas/ccpv/2020/'),
  ('Instituto Nacional de Lenguas Indígenas. (s.f.). Lenguas en riesgo.',
      'https://site.inali.gob.mx/Micrositios/DILM2019/lenguas_riesgo.html'),
];

const _funciones = [
  (Icons.mic_rounded, 'Escucha y repite', 'Practica tu pronunciación', Tx.verde600),
  (Icons.volume_up_rounded, 'Escucha y elige', 'Elige el significado de lo que oyes', Tx.azul500),
  (Icons.description_rounded, 'Lee y elige', 'Elige cómo se dice en náhuatl', Tx.morado500),
  (Icons.edit_rounded, 'Escribe', 'Pon a prueba lo que aprendiste', Tx.naranja500),
];

const _hablantes = 1651958;

String _iniciales(String nombre) => nombre.split(' ').where((p) => p.isNotEmpty).take(2).map((p) => p[0]).join();
List<String> _roles(String texto) =>
    texto.split(RegExp(r',\s*|\s+y\s+')).map((r) => r.trim()).where((r) => r.isNotEmpty).toList();
String _conComas(int n) => n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');

class PantallaAcerca extends StatelessWidget {
  const PantallaAcerca({super.key});

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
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
                          padding: const EdgeInsets.only(bottom: 20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Insignia('Aprende náhuatl'),
                              const SizedBox(height: 8),
                              Text('Acerca de', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: tx.texto)),
                              const TextoDegradado('Tanextli', estilo: TextStyle(fontSize: 32, fontWeight: FontWeight.w900)),
                              Text('Conecta con tu lengua, nuestra raíz.', style: TextStyle(color: tx.textoSuave)),
                              const SizedBox(height: 6),
                              Text('🍃 Versión $_version',
                                  style: TextStyle(color: tx.primario, fontWeight: FontWeight.w700, fontSize: 13)),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(
                        width: 150,
                        height: 210,
                        child: Align(alignment: Alignment.bottomCenter, child: Tany(tam: 145, rutina: 'acerca', entrada: 'zoom')),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                // ---------- Qué es ----------
                TarjetaSeccion(
                  icono: '🌱',
                  titulo: '¿Qué es Tanextli?',
                  subtitulo: 'Una aplicación gamificada para aprender y preservar el náhuatl.',
                  retraso: 1,
                  children: [
                    Text(
                      'Con lecciones por categorías, audios de pronunciación, práctica con el micrófono y actividades '
                      'interactivas, Tanextli acompaña a cada persona paso a paso en su aprendizaje, con Tany como guía.',
                      style: TextStyle(color: tx.textoSuave, height: 1.45),
                    ),
                    const SizedBox(height: 14),
                    LayoutBuilder(builder: (context, c) {
                      final ancho = (c.maxWidth - 10) / 2;
                      return Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          for (final (icono, titulo, texto, color) in _funciones)
                            Container(
                              width: ancho,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: .10),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(icono, color: color, size: 28),
                                  const SizedBox(height: 6),
                                  Text(titulo, style: TextStyle(fontWeight: FontWeight.w800, color: tx.texto)),
                                  Text(texto, style: TextStyle(color: tx.textoSuave, fontSize: 12.5)),
                                ],
                              ),
                            ),
                        ],
                      );
                    }),
                  ],
                ),
                // ---------- Por qué el náhuatl ----------
                TarjetaSeccion(
                  icono: '🇲🇽',
                  titulo: '¿Por qué el náhuatl?',
                  subtitulo: 'La lengua indígena con más hablantes en México.',
                  retraso: 2,
                  children: [
                    Center(
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: _hablantes.toDouble()),
                        duration: const Duration(milliseconds: 1600),
                        curve: Curves.easeOutQuart,
                        builder: (context, v, _) => TextoDegradado(
                          _conComas(v.round()),
                          estilo: const TextStyle(fontSize: 38, fontWeight: FontWeight.w900),
                        ),
                      ),
                    ),
                    Center(
                      child: Text('hablantes de náhuatl en México (INEGI, 2020)',
                          textAlign: TextAlign.center, style: TextStyle(color: tx.textoSuave, fontWeight: FontWeight.w600)),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Aun siendo la lengua indígena más hablada del país, enfrenta un proceso de desplazamiento entre las '
                      'nuevas generaciones. Tanextli nace para acercar la lengua a quienes quieren aprenderla y contribuir a '
                      'su preservación cultural.',
                      style: TextStyle(color: tx.textoSuave, height: 1.45),
                    ),
                  ],
                ),
                const _Equipo(),
                // ---------- Créditos ----------
                TarjetaSeccion(
                  icono: '🙌',
                  titulo: 'Créditos del contenido',
                  subtitulo: 'Gracias a quienes comparten su lengua.',
                  children: [
                    for (final (icono, titulo, texto) in _creditos)
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: tx.fondo, borderRadius: BorderRadius.circular(14)),
                        child: Row(
                          children: [
                            Text(icono, style: const TextStyle(fontSize: 24)),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(titulo,
                                      style: TextStyle(color: tx.textoTenue, fontSize: 12, fontWeight: FontWeight.w700)),
                                  Text(texto, style: TextStyle(fontWeight: FontWeight.w800, color: tx.texto)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                // ---------- Fuentes ----------
                TarjetaSeccion(
                  icono: '📚',
                  titulo: 'Fuentes',
                  subtitulo: 'Datos consultados para este proyecto.',
                  children: [
                    for (final (texto, url) in _fuentes)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(texto, style: TextStyle(color: tx.textoSuave, height: 1.35)),
                            TextButton(
                              onPressed: () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
                              child: const Text('Ver fuente ↗'),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                Center(
                  child: Text('🍃 Tanextli · Hecho con cariño en Libres, Puebla · Versión $_version',
                      textAlign: TextAlign.center, style: TextStyle(color: tx.textoTenue, fontSize: 12.5)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Carrusel del equipo: muestra a cada integrante, uno por uno
class _Equipo extends StatefulWidget {
  const _Equipo();

  @override
  State<_Equipo> createState() => _EquipoState();
}

class _EquipoState extends State<_Equipo> {
  static const _intervalo = Duration(seconds: 4);
  int _indice = 0;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _programar();
  }

  void _programar() {
    _t?.cancel();
    _t = Timer(_intervalo, () {
      if (!mounted) return;
      setState(() => _indice = (_indice + 1) % _equipo.length);
      _programar();
    });
  }

  void _ir(int i) {
    setState(() => _indice = (i + _equipo.length) % _equipo.length);
    _programar();
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    final (nombre, rol, color) = _equipo[_indice];
    return TarjetaSeccion(
      icono: '👥',
      titulo: 'Equipo de desarrollo',
      subtitulo: 'Las personas que hacen posible Tanextli.',
      children: [
        GestureDetector(
          onHorizontalDragEnd: (d) => _ir(_indice + ((d.primaryVelocity ?? 0) < 0 ? 1 : -1)),
          child: Row(
            children: [
              IconButton(onPressed: () => _ir(_indice - 1), icon: const Icon(Icons.chevron_left_rounded)),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 400),
                  transitionBuilder: (child, a) => FadeTransition(
                    opacity: a,
                    child: ScaleTransition(scale: Tween(begin: .92, end: 1.0).animate(a), child: child),
                  ),
                  child: Column(
                    key: ValueKey(_indice),
                    children: [
                      _AvatarAnimado(iniciales: _iniciales(nombre), color: color),
                      const SizedBox(height: 8),
                      Text('Integrante ${_indice + 1} de ${_equipo.length}',
                          style: TextStyle(color: tx.textoTenue, fontSize: 12, fontWeight: FontWeight.w700)),
                      Text(nombre,
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: tx.texto)),
                      const SizedBox(height: 6),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final r in _roles(rol))
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: .14),
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(r, style: TextStyle(color: tx.texto, fontSize: 12.5, fontWeight: FontWeight.w700)),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              IconButton(onPressed: () => _ir(_indice + 1), icon: const Icon(Icons.chevron_right_rounded)),
            ],
          ),
        ),
        const SizedBox(height: 14),
        // Lista de integrantes: el activo se resalta y su barra avanza
        Row(
          children: [
            for (final (i, (n, _, c)) in _equipo.indexed)
              Expanded(
                child: GestureDetector(
                  onTap: () => _ir(i),
                  child: Column(
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        width: i == _indice ? 38 : 32,
                        height: i == _indice ? 38 : 32,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: i == _indice ? c : c.withValues(alpha: .18),
                        ),
                        child: Text(_iniciales(n),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              color: i == _indice ? Colors.white : c,
                            )),
                      ),
                      const SizedBox(height: 4),
                      Text(n.split(' ').first,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 11, color: tx.textoSuave, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 3),
                      SizedBox(
                        height: 3,
                        child: i == _indice
                            ? TweenAnimationBuilder<double>(
                                key: ValueKey('barra-$_indice'),
                                tween: Tween(begin: 0, end: 1),
                                duration: _intervalo,
                                builder: (context, v, _) => FractionallySizedBox(
                                  widthFactor: v,
                                  alignment: Alignment.centerLeft,
                                  child: Container(color: c),
                                ),
                              )
                            : null,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          'Proyecto integrador de Ingeniería en Sistemas Computacionales, Programación Web Avanzada. '
          'Instituto Tecnológico Superior de Libres, 2026.',
          textAlign: TextAlign.center,
          style: TextStyle(color: tx.textoTenue, fontSize: 12.5),
        ),
      ],
    );
  }
}

// Avatar del integrante, igual que la web (.ac-foco-anillo y .ac-foco-iniciales):
// un anillo con degradado cónico que gira sin parar (4 s por vuelta) y el círculo con las
// iniciales, que entra con un "pop" (crece, gira un poco y se acomoda).
class _AvatarAnimado extends StatefulWidget {
  const _AvatarAnimado({required this.iniciales, required this.color});
  final String iniciales;
  final Color color;

  @override
  State<_AvatarAnimado> createState() => _AvatarAnimadoState();
}

class _AvatarAnimadoState extends State<_AvatarAnimado> with TickerProviderStateMixin {
  static const _tam = 108.0;
  late final AnimationController _giro = AnimationController(vsync: this, duration: const Duration(seconds: 4))
    ..repeat();
  late final AnimationController _pop = AnimationController(vsync: this, duration: const Duration(milliseconds: 600))
    ..forward();

  // ac-pop: 0% escala .6 y -12°, 70% escala 1.06 y 3°, 100% normal
  late final Animation<double> _escala = TweenSequence([
    TweenSequenceItem(tween: Tween(begin: .6, end: 1.06), weight: 70),
    TweenSequenceItem(tween: Tween(begin: 1.06, end: 1.0), weight: 30),
  ]).animate(CurvedAnimation(parent: _pop, curve: Curves.easeOutCubic));
  late final Animation<double> _angulo = TweenSequence([
    TweenSequenceItem(tween: Tween(begin: -12.0, end: 3.0), weight: 70),
    TweenSequenceItem(tween: Tween(begin: 3.0, end: 0.0), weight: 30),
  ]).animate(CurvedAnimation(parent: _pop, curve: Curves.easeOutCubic));

  @override
  void dispose() {
    _giro.dispose();
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    final c = widget.color;
    return SizedBox(
      width: _tam + 12,
      height: _tam + 12,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Anillo giratorio (6 px más grande por cada lado, como inset: -6px)
          RotationTransition(
            turns: _giro,
            child: Opacity(
              opacity: .8,
              child: Container(
                width: _tam + 12,
                height: _tam + 12,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: SweepGradient(
                    // conic-gradient(var(--t), transparent 40%, var(--t) 70%, transparent)
                    colors: [c, c.withValues(alpha: 0), c, c.withValues(alpha: 0)],
                    stops: const [0, .4, .7, 1],
                    transform: const GradientRotation(-math.pi / 2), // "from 0deg" empieza arriba
                  ),
                ),
              ),
            ),
          ),
          // Círculo con las iniciales
          AnimatedBuilder(
            animation: _pop,
            builder: (context, child) => Opacity(
              opacity: _pop.value.clamp(0.0, 1.0),
              child: Transform.rotate(
                angle: _angulo.value * math.pi / 180,
                child: Transform.scale(scale: _escala.value, child: child),
              ),
            ),
            child: Container(
              width: _tam,
              height: _tam,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color.lerp(c, Colors.white, .3)!, c],
                ),
                border: Border.all(color: tx.fondo2, width: 4),
                boxShadow: [
                  BoxShadow(color: c.withValues(alpha: .55), blurRadius: 30, offset: const Offset(0, 16), spreadRadius: -14),
                ],
              ),
              child: Text(
                widget.iniciales,
                style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w900, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
