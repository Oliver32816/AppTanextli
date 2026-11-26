// Piezas compartidas por todas las pantallas (equivalen a las clases tx- de styles/tema.css):
// fondo animado, marca, texto con degradado, alertas, botón de tema y botón principal.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../servicios/tema.dart';
import '../tema/colores.dart';

// ---------- Fondo decorativo: manchas de color que flotan despacio ----------
class FondoDecorativo extends StatefulWidget {
  const FondoDecorativo({super.key});

  @override
  State<FondoDecorativo> createState() => _FondoDecorativoState();
}

class _FondoDecorativoState extends State<FondoDecorativo> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 18))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Widget _mancha(Color color, double tam) => Container(
        width: tam,
        height: tam,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    final opacidad = tx.oscuro ? .45 : 1.0;
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = _c.value * 2 * math.pi;
          return Stack(
            children: [
              Positioned(
                top: -140 + 30 * math.sin(t),
                left: -120 + 20 * math.cos(t),
                child: Opacity(opacity: opacidad, child: _mancha(tx.verde200, 420)),
              ),
              Positioned(
                top: MediaQuery.sizeOf(context).height * .3 + 25 * math.sin(t + 2),
                right: -140 + 20 * math.cos(t + 2),
                child: Opacity(opacity: opacidad, child: _mancha(tx.naranja100, 360)),
              ),
              Positioned(
                bottom: -160 + 30 * math.sin(t + 4),
                left: MediaQuery.sizeOf(context).width * .2,
                child: Opacity(opacity: opacidad, child: _mancha(tx.verde100, 400)),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ---------- Logo y marca ----------
class LogoTanextli extends StatelessWidget {
  const LogoTanextli({super.key, this.tam = 38});
  final double tam;

  @override
  Widget build(BuildContext context) => SvgPicture.asset('assets/imagenes/logo.svg', width: tam, height: tam);
}

class MarcaTanextli extends StatelessWidget {
  const MarcaTanextli({super.key, this.claro = false});
  final bool claro; // texto blanco (sobre el menú lateral verde)

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const LogoTanextli(),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Tanextli',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 19, color: claro ? Colors.white : tx.texto)),
            Text('APRENDE NÁHUATL',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 10,
                  letterSpacing: 1.2,
                  color: claro ? Colors.white60 : tx.textoTenue,
                )),
          ],
        ),
      ],
    );
  }
}

// ---------- Texto con degradado verde → naranja (clase tx-degradado) ----------
class TextoDegradado extends StatelessWidget {
  const TextoDegradado(this.texto, {super.key, this.estilo, this.colores});
  final String texto;
  final TextStyle? estilo;
  final List<Color>? colores;

  @override
  Widget build(BuildContext context) => ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (r) => LinearGradient(
          colors: colores ?? const [Tx.verde600, Tx.verde400, Tx.naranja500],
        ).createShader(Rect.fromLTWH(0, 0, r.width, r.height)),
        child: Text(texto, style: estilo),
      );
}

// ---------- Insignia con punto que late (clase tx-insignia) ----------
class Insignia extends StatefulWidget {
  const Insignia(this.texto, {super.key});
  final String texto;

  @override
  State<Insignia> createState() => _InsigniaState();
}

class _InsigniaState extends State<Insignia> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 2))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: tx.verde100, borderRadius: BorderRadius.circular(999)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          FadeTransition(
            opacity: Tween(begin: 1.0, end: .35).animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut)),
            child: Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(color: Tx.verde400, shape: BoxShape.circle),
            ),
          ),
          const SizedBox(width: 8),
          Text(widget.texto,
              style: TextStyle(color: tx.primario, fontWeight: FontWeight.w700, fontSize: 12.5, letterSpacing: .4)),
        ],
      ),
    );
  }
}

// ---------- Alertas (tx-alerta-error / tx-alerta-info) ----------
class Alerta extends StatelessWidget {
  const Alerta(this.texto, {super.key, this.info = false});
  final String texto;
  final bool info;

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    final color = info ? (tx.oscuro ? Tx.verde400 : Tx.verde700) : (tx.oscuro ? const Color(0xFFFFB4B4) : Tx.rojo500);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: info ? tx.verde100 : tx.rojo100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(info ? Icons.info_outline_rounded : Icons.error_outline_rounded, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(texto, style: TextStyle(color: color, fontWeight: FontWeight.w600, height: 1.35))),
        ],
      ),
    );
  }
}

// ---------- Botón de sol / luna ----------
class BotonTema extends StatelessWidget {
  const BotonTema({super.key, this.claro = false});
  final bool claro;

  @override
  Widget build(BuildContext context) {
    final oscuro = Theme.of(context).brightness == Brightness.dark;
    final tx = context.tx;
    return IconButton(
      tooltip: oscuro ? 'Cambiar a tema claro' : 'Cambiar a tema oscuro',
      style: IconButton.styleFrom(
        backgroundColor: claro ? Colors.white.withValues(alpha: .08) : tx.superficie,
        side: BorderSide(color: claro ? Colors.white24 : tx.borde),
      ),
      onPressed: () => ControlTema.instancia.alternar(context),
      icon: AnimatedSwitcher(
        duration: const Duration(milliseconds: 350),
        transitionBuilder: (child, a) => RotationTransition(turns: a, child: FadeTransition(opacity: a, child: child)),
        child: Icon(
          oscuro ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
          key: ValueKey(oscuro),
          color: claro ? Colors.white : tx.texto,
        ),
      ),
    );
  }
}

// ---------- Botón principal a todo lo ancho, con "Un momento…" mientras carga ----------
class BotonPrincipal extends StatelessWidget {
  const BotonPrincipal({
    super.key,
    required this.texto,
    required this.onPressed,
    this.cargando = false,
    this.textoCargando = 'Un momento…',
    this.flecha = false,
  });

  final String texto;
  final VoidCallback? onPressed;
  final bool cargando;
  final String textoCargando;
  final bool flecha;

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: cargando ? null : onPressed,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (cargando) ...[
              SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2.4, color: tx.sobrePrimario),
              ),
              const SizedBox(width: 10),
            ],
            Text(cargando ? textoCargando : texto),
            if (flecha && !cargando) ...[const SizedBox(width: 8), const Icon(Icons.arrow_forward_rounded, size: 20)],
          ],
        ),
      ),
    );
  }
}

// ---------- Aparecer: sube y se desvanece al entrar (clase tx-aparecer + tx-retraso-N) ----------
class Aparecer extends StatelessWidget {
  const Aparecer({super.key, required this.child, this.retraso = 0});
  final Widget child;
  final int retraso; // 0..4, cada paso son 80 ms

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: Duration(milliseconds: 550 + retraso * 80),
        curve: Interval(retraso * 80 / (550 + retraso * 80), 1, curve: const Cubic(.2, .8, .2, 1)),
        builder: (context, v, hijo) => Opacity(
          opacity: v,
          child: Transform.translate(offset: Offset(0, 14 * (1 - v)), child: hijo),
        ),
        child: child,
      );
}
