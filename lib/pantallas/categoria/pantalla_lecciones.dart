// Lecciones de una categoría (igual que pages/Categoria.jsx): Tany, tu progreso en la sección
// y la lista de lecciones (completada ✓, la siguiente disponible y las demás bloqueadas 🔒).
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../servicios/contenido.dart';
import '../../servicios/progreso.dart';
import '../../tema/colores.dart';
import '../../widgets/barra_superior.dart';
import '../../widgets/comunes.dart';
import '../../widgets/menu_lateral.dart';
import '../../widgets/tany.dart';
import '../../widgets/tany/estados.dart';
import 'iconos_categoria.dart';

class PantallaLecciones extends StatelessWidget {
  const PantallaLecciones({super.key, required this.categoriaId});
  final String categoriaId;

  @override
  Widget build(BuildContext context) {
    final categoria = Contenido.categorias[categoriaId];
    if (categoria == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => context.go('/menu'));
      return const SizedBox.shrink();
    }
    final tx = context.tx;
    final color = tx.colorCategoria(categoria.color);

    return Scaffold(
      drawer: const MenuLateral(),
      body: Stack(
        children: [
          const Positioned.fill(child: FondoDecorativo()),
          SafeArea(
            // Se vuelve a dibujar cuando cambia el avance (al terminar una lección y regresar)
            child: ValueListenableBuilder<int>(
              valueListenable: Progreso.cambios,
              builder: (context, _, __) {
                final hechas = Progreso.cantidadCompletadas(categoriaId);
                final total = categoria.lecciones.length;
                final fraccion = total == 0 ? 0.0 : (hechas > total ? total : hechas) / total;

                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                  children: [
                    const BarraSuperior(),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () => context.canPop() ? context.pop() : context.go('/categoria/$categoriaId'),
                        icon: const Icon(Icons.arrow_back_rounded, size: 18),
                        label: const Text('Volver'),
                        style: TextButton.styleFrom(foregroundColor: tx.primario),
                      ),
                    ),
                    // ---------- Encabezado con Tany ----------
                    Aparecer(
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(18, 16, 8, 0),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: tx.borde),
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [color.withValues(alpha: tx.oscuro ? .20 : .14), tx.fondo2],
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 18),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('🍃', style: TextStyle(fontSize: 24)),
                                    Text(categoria.titulo,
                                        style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: tx.texto)),
                                    Text('¿Estás listo para empezar?',
                                        style: TextStyle(color: tx.textoSuave, fontSize: 15)),
                                  ],
                                ),
                              ),
                            ),
                            SizedBox(
                              width: 150,
                              height: 210,
                              child: Align(
                                alignment: Alignment.bottomCenter,
                                child: TanyHablando(
                                  key: ValueKey('lecciones-$categoriaId'),
                                  grupo: 'categoria',
                                  tam: 130,
                                  rutina: rutinasTany.containsKey(categoriaId) ? categoriaId : 'categoria',
                                  entrada: entradaPorCategoria[categoriaId] ?? 'deslizar',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    // ---------- Progreso en la sección ----------
                    Aparecer(
                      retraso: 1,
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: tx.fondo2,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: tx.borde),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Tu progreso en esta sección',
                                style: TextStyle(fontWeight: FontWeight.w700, color: tx.textoSuave)),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(99),
                                    child: TweenAnimationBuilder<double>(
                                      tween: Tween(begin: 0, end: fraccion),
                                      duration: const Duration(milliseconds: 900),
                                      curve: Curves.easeOutCubic,
                                      builder: (context, v, _) => LinearProgressIndicator(
                                        value: v,
                                        minHeight: 12,
                                        color: color,
                                        backgroundColor: color.withValues(alpha: .15),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text('${(fraccion * 100).round()}%',
                                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: tx.texto)),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    // ---------- Lecciones ----------
                    for (final (i, leccion) in categoria.lecciones.indexed)
                      Aparecer(
                        retraso: i > 4 ? 4 : i,
                        child: _TarjetaLeccion(
                          categoriaId: categoriaId,
                          leccion: leccion,
                          color: color,
                          icono: iconosLeccion[leccion.icono] ?? iconosCategoria[categoriaId] ?? Icons.school_rounded,
                          completada: i < hechas,
                          bloqueada: i > hechas,
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _TarjetaLeccion extends StatelessWidget {
  const _TarjetaLeccion({
    required this.categoriaId,
    required this.leccion,
    required this.color,
    required this.icono,
    required this.completada,
    required this.bloqueada,
  });

  final String categoriaId;
  final LeccionInfo leccion;
  final Color color;
  final IconData icono;
  final bool completada;
  final bool bloqueada;

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    final palabras = Contenido.palabrasDe(categoriaId, leccion.id).length;
    final cantidad = palabras > 0 ? palabras : (leccion.palabras ?? 0);
    final disponible = !completada && !bloqueada; // la siguiente lección

    return Opacity(
      opacity: bloqueada ? .55 : 1,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Material(
          color: completada ? color.withValues(alpha: tx.oscuro ? .18 : .10) : tx.fondo2,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: bloqueada
                ? () => ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Termina la lección anterior para desbloquear esta.')),
                    )
                : () => context.push('/categoria/$categoriaId/leccion/${leccion.id}'),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: disponible ? color : tx.borde, width: disponible ? 2 : 1.5),
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: .15),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(leccion.esFinal ? Icons.emoji_events_rounded : icono, color: color, size: 26),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(leccion.esFinal ? 'LECCIÓN FINAL' : 'LECCIÓN ${leccion.id}',
                            style: TextStyle(
                                fontSize: 11.5, fontWeight: FontWeight.w800, letterSpacing: 1, color: tx.textoCategoria(_nombreColor(context)))),
                        Text(leccion.titulo,
                            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: tx.texto)),
                        if (!leccion.esFinal)
                          Text('$cantidad palabras', style: TextStyle(color: tx.textoTenue, fontSize: 13)),
                      ],
                    ),
                  ),
                  Icon(
                    bloqueada
                        ? Icons.lock_rounded
                        : completada
                            ? Icons.check_box_rounded
                            : Icons.play_circle_fill_rounded,
                    color: bloqueada ? tx.textoTenue : color,
                    size: 30,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _nombreColor(BuildContext context) => Contenido.categorias[categoriaId]?.color ?? 'verde';
}
