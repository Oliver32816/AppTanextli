// Presentación de la categoría (igual que pages/catInfo.jsx): "¿Qué hay en cada lección?",
// Tany que te da la bienvenida y las actividades que trae cada lección.
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../servicios/actividades.dart';
import '../../servicios/contenido.dart';
import '../../tema/colores.dart';
import '../../widgets/barra_superior.dart';
import '../../widgets/comunes.dart';
import '../../widgets/menu_lateral.dart';
import '../../widgets/tany.dart';
import '../../widgets/tany/estados.dart';

class PantallaCategoriaIntro extends StatelessWidget {
  const PantallaCategoriaIntro({super.key, required this.categoriaId});
  final String categoriaId;

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    final categoria = Contenido.categorias[categoriaId];
    if (categoria == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => context.go('/menu'));
      return const SizedBox.shrink();
    }
    final color = tx.colorCategoria(categoria.color);

    // Las actividades de la lección 1: "Escucha y repite" y luego Actividad 1, 2, 3…
    var numero = 0;
    final tarjetas = [
      for (final tipo in actividadesDe(categoriaId, 1))
        (
          tipo: tipo,
          info: infoDe(tipo),
          titulo: tipo == 'escuchar' ? infoDe(tipo).titulo : 'Actividad ${++numero}: ${infoDe(tipo).titulo}',
        ),
    ];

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
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => context.go('/menu'),
                    icon: const Icon(Icons.arrow_back_rounded, size: 18),
                    label: const Text('Volver al inicio'),
                    style: TextButton.styleFrom(foregroundColor: tx.primario),
                  ),
                ),
                Aparecer(
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(categoria.icono, style: const TextStyle(fontSize: 26)),
                          const SizedBox(width: 8),
                          Text(categoria.titulo,
                              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: tx.textoCategoria(categoria.color))),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text('🍃 ¿Qué hay en cada lección? 🍃',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: tx.texto, letterSpacing: -.3)),
                    ],
                  ),
                ),
                // Tany con su globo (espacio fijo para que nada brinque al aparecer el globo)
                SizedBox(
                  height: 230,
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: TanyHablando(
                      key: ValueKey(categoriaId),
                      grupo: 'categoria',
                      tam: 150,
                      rutina: rutinasTany.containsKey(categoriaId) ? categoriaId : 'categoria',
                      entrada: entradaPorCategoria[categoriaId] ?? 'deslizar',
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                for (final (i, t) in tarjetas.indexed)
                  Aparecer(
                    retraso: i > 4 ? 4 : i,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: tx.fondo2,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: tx.borde, width: 1.5),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: .14),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(t.info.icono, color: color),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(t.titulo,
                                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: tx.texto)),
                                const SizedBox(height: 3),
                                Text(t.info.texto, style: TextStyle(color: tx.textoSuave, height: 1.35)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                BotonPrincipal(
                  texto: 'Continuar',
                  flecha: true,
                  onPressed: () => context.push('/categoria/$categoriaId/lecciones'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
