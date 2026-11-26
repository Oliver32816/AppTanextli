// Tarjeta de una categoría (igual que components/CategoriaCard.jsx):
// ícono flotante, anillo de progreso animado y estado (Empezar / Continuar / ¡Completada!).
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../servicios/estadisticas.dart';
import '../../tema/colores.dart';

class TarjetaCategoria extends StatefulWidget {
  const TarjetaCategoria({super.key, required this.avance, this.indice = 0});
  final AvanceCategoria avance;
  final int indice;

  @override
  State<TarjetaCategoria> createState() => _TarjetaCategoriaState();
}

class _TarjetaCategoriaState extends State<TarjetaCategoria> with SingleTickerProviderStateMixin {
  late final AnimationController _flotar = AnimationController(vsync: this, duration: const Duration(seconds: 4))
    ..value = widget.indice * .25
    ..repeat();
  bool _presionada = false;

  @override
  void dispose() {
    _flotar.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    final a = widget.avance;
    final cat = a.categoria;
    final color = tx.colorCategoria(cat.color);
    final colorTexto = tx.textoCategoria(cat.color);
    final porcentaje = (a.fraccion * 100).round();
    final estado = a.terminada ? '¡Completada!' : (a.completadas > 0 ? 'Continuar' : 'Empezar');

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 500 + widget.indice * 90),
      curve: Curves.easeOutCubic,
      builder: (context, v, hijo) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, 24 * (1 - v)), child: hijo),
      ),
      child: AnimatedScale(
        scale: _presionada ? .97 : 1,
        duration: const Duration(milliseconds: 150),
        child: Material(
          color: tx.fondo2,
          borderRadius: BorderRadius.circular(22),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => context.push('/categoria/${cat.id}'),
            onHighlightChanged: (v) => setState(() => _presionada = v),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: tx.borde),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [color.withValues(alpha: tx.oscuro ? .16 : .10), tx.fondo2],
                  stops: const [0, .7],
                ),
              ),
              child: Stack(
                children: [
                  // Marca de agua con el ícono
                  Positioned(
                    right: -10,
                    bottom: -18,
                    child: Opacity(opacity: .08, child: Text(cat.icono, style: const TextStyle(fontSize: 96))),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            AnimatedBuilder(
                              animation: _flotar,
                              builder: (context, hijo) => Transform.translate(
                                offset: Offset(0, -4 * math.sin(_flotar.value * 2 * math.pi)),
                                child: hijo,
                              ),
                              child: Container(
                                width: 52,
                                height: 52,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: color.withValues(alpha: .16),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Text(cat.icono, style: const TextStyle(fontSize: 28)),
                              ),
                            ),
                            const Spacer(),
                            _Anillo(fraccion: a.fraccion, color: color, porcentaje: porcentaje),
                          ],
                        ),
                        const Spacer(),
                        Text(cat.titulo, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: tx.texto)),
                        const SizedBox(height: 2),
                        Text(cat.descripcion,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: tx.textoSuave, fontSize: 14)),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: Text('${a.completadas} de ${a.total} lecciones',
                                  style: TextStyle(color: tx.textoTenue, fontSize: 13, fontWeight: FontWeight.w600)),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: a.terminada ? color : color.withValues(alpha: .14),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text('$estado ${a.terminada ? '✓' : '→'}',
                                  style: TextStyle(
                                    color: a.terminada ? Colors.white : colorTexto,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                  )),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Anillo extends StatelessWidget {
  const _Anillo({required this.fraccion, required this.color, required this.porcentaje});
  final double fraccion;
  final Color color;
  final int porcentaje;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 54,
        height: 54,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: fraccion),
          duration: const Duration(milliseconds: 1100),
          curve: Curves.easeOutCubic,
          builder: (context, v, _) => Stack(
            fit: StackFit.expand,
            children: [
              CircularProgressIndicator(
                value: v,
                strokeWidth: 5,
                strokeCap: StrokeCap.round,
                color: color,
                backgroundColor: color.withValues(alpha: .15),
              ),
              Center(
                child: Text('$porcentaje%',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5, color: context.tx.texto)),
              ),
            ],
          ),
        ),
      );
}
