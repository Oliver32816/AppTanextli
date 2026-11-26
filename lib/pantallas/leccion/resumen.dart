// Pantalla final de la lección (igual que Resumen de la web): Tany celebrando,
// palabras y precisión, "Repasar lección" y "Continuar".
import 'package:flutter/material.dart';

import '../../tema/colores.dart';
import '../../widgets/comunes.dart';
import '../../widgets/tany.dart';

class ResumenLeccion extends StatelessWidget {
  const ResumenLeccion({
    super.key,
    required this.palabras,
    required this.precision,
    required this.esFinal,
    required this.guardada,
    required this.onContinuar,
    required this.onRepasar,
  });

  final int palabras;
  final int precision;
  final bool esFinal;
  final bool guardada; // false si tuvo actividades en construcción
  final VoidCallback onContinuar;
  final VoidCallback onRepasar;

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;

    Widget dato(String cabecera, String valor, Color color) => Expanded(
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: tx.fondo2,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: color, width: 2),
            ),
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  color: color,
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text(cabecera,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12, letterSpacing: .8)),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: double.tryParse(valor.replaceAll('%', '')) ?? 0),
                    duration: const Duration(milliseconds: 900),
                    curve: Curves.easeOutCubic,
                    builder: (context, v, _) => Text(
                      '${v.round()}${valor.endsWith('%') ? '%' : ''}',
                      style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: tx.texto),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );

    return Column(
      children: [
        const SizedBox(height: 8),
        TanyHablando(grupo: esFinal ? 'finRepaso' : 'finLeccion', tam: 190, ms: 6000, estado: 'celebra', entrada: 'zoom'),
        const SizedBox(height: 14),
        Aparecer(
          child: Text('¡Completaste la lección!',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: tx.texto)),
        ),
        const SizedBox(height: 18),
        Aparecer(
          retraso: 1,
          child: Row(
            children: [
              dato('PALABRAS', '$palabras', const Color(0xFFF4A261)),
              const SizedBox(width: 12),
              dato('PRECISIÓN', '$precision%', const Color(0xFF52B06A)),
            ],
          ),
        ),
        if (!guardada) ...[
          const SizedBox(height: 16),
          const Alerta(
            'Esta lección tiene actividades que todavía se están pasando a la app, así que hoy no se guardó en tu progreso.',
            info: true,
          ),
        ],
        const SizedBox(height: 22),
        Row(
          children: [
            Expanded(child: OutlinedButton(onPressed: onRepasar, child: const Text('Repasar lección'))),
            const SizedBox(width: 12),
            Expanded(child: FilledButton(onPressed: onContinuar, child: const Text('Continuar'))),
          ],
        ),
      ],
    );
  }
}
