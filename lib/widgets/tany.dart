// Tany, la mascota de Tanextli. En esta fase se usa su imagen completa con animación de flotar
// y entrada con rebote; en la fase de Tany animada se arma por capas (ojos, cejas, boca, cola)
// igual que components/MascotaAnimada.jsx de la web.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../servicios/audios.dart';
import '../tema/colores.dart';

class Tany extends StatefulWidget {
  const Tany({super.key, this.tam = 200, this.mensaje, this.flotar = true});

  final double tam;
  final String? mensaje; // texto del globo (null = sin globo)
  final bool flotar;

  @override
  State<Tany> createState() => _TanyState();
}

class _TanyState extends State<Tany> with TickerProviderStateMixin {
  late final AnimationController _flotar = AnimationController(vsync: this, duration: const Duration(seconds: 4));
  late final AnimationController _entrada = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
    ..forward();

  @override
  void initState() {
    super.initState();
    if (widget.flotar) _flotar.repeat();
  }

  @override
  void dispose() {
    _flotar.dispose();
    _entrada.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final entrada = CurvedAnimation(parent: _entrada, curve: Curves.elasticOut);
    // Tany ocupa solo su tamaño; el globo flota arriba de ella sin empujar ni encimar el diseño
    return SizedBox(
      width: widget.tam,
      height: widget.tam,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          AnimatedBuilder(
            animation: Listenable.merge([_flotar, _entrada]),
            builder: (context, hijo) => Transform.translate(
              offset: Offset(0, -8 * math.sin(_flotar.value * 2 * math.pi)),
              child: Transform.scale(scale: entrada.value.clamp(0.0, 1.2), child: hijo),
            ),
            child: Image.asset(
              'assets/imagenes/tany.webp',
              width: widget.tam,
              height: widget.tam,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.medium,
            ),
          ),
          Positioned(
            bottom: widget.tam + 2,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              transitionBuilder: (child, a) => ScaleTransition(
                scale: a,
                alignment: Alignment.bottomCenter,
                child: FadeTransition(opacity: a, child: child),
              ),
              child: widget.mensaje == null
                  ? const SizedBox.shrink(key: ValueKey('sin-globo'))
                  : GloboTany(widget.mensaje!, key: ValueKey(widget.mensaje)),
            ),
          ),
        ],
      ),
    );
  }
}

// Globo de diálogo de Tany con su colita
class GloboTany extends StatelessWidget {
  const GloboTany(this.texto, {super.key});
  final String texto;

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    final fondo = tx.oscuro ? tx.fondo2 : Colors.white;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          constraints: const BoxConstraints(maxWidth: 220),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: fondo,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: tx.borde),
            boxShadow: const [BoxShadow(color: Color(0x2E0F2E22), blurRadius: 24, offset: Offset(0, 10))],
          ),
          child: Text(
            texto,
            textAlign: TextAlign.center,
            style: TextStyle(color: tx.texto, fontWeight: FontWeight.w700, fontSize: 14, height: 1.3),
          ),
        ),
        CustomPaint(size: const Size(18, 9), painter: _Colita(fondo, tx.borde)),
      ],
    );
  }
}

class _Colita extends CustomPainter {
  _Colita(this.fondo, this.borde);
  final Color fondo;
  final Color borde;

  @override
  void paint(Canvas canvas, Size s) {
    final p = Path()
      ..moveTo(0, 0)
      ..lineTo(s.width / 2, s.height)
      ..lineTo(s.width, 0);
    canvas.drawPath(p, Paint()..color = fondo);
    canvas.drawPath(p, Paint()
      ..color = borde
      ..style = PaintingStyle.stroke);
  }

  @override
  bool shouldRepaint(_Colita old) => old.fondo != fondo || old.borde != borde;
}

// Tany que dice una frase del grupo al abrir la pantalla (igual que useLobita de la web)
// y muestra el texto en su globo durante unos segundos.
class TanyHablando extends StatefulWidget {
  const TanyHablando({super.key, required this.grupo, this.tam = 160, this.ms = 5000});
  final String grupo;
  final double tam;
  final int ms;

  @override
  State<TanyHablando> createState() => _TanyHablandoState();
}

class _TanyHablandoState extends State<TanyHablando> {
  String? _globo;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    VozTany.decir([VozTany.elegir(widget.grupo)], onFrase: (f) {
      if (!mounted || f.texto.isEmpty) return;
      _t?.cancel();
      setState(() => _globo = f.texto);
      _t = Timer(Duration(milliseconds: widget.ms), () {
        if (mounted) setState(() => _globo = null);
      });
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    Audios.detener();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Tany(tam: widget.tam, mensaje: _globo);
}
