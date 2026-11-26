// Pantallas que todavía se están pasando de la web a Flutter (se reemplazan fase por fase).
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../tema/colores.dart';
import '../widgets/barra_superior.dart';
import '../widgets/comunes.dart';
import '../widgets/tany.dart';

class PantallaEnConstruccion extends StatelessWidget {
  const PantallaEnConstruccion({super.key, required this.titulo, required this.fase});
  final String titulo;
  final String fase;

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: FondoDecorativo()),
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              children: [
                const BarraSuperior(regresar: true),
                const SizedBox(height: 30),
                const Center(child: Tany(tam: 200, rutina: 'configuracion', mensaje: '¡Estoy preparando esta sección para ti!')),
                const SizedBox(height: 18),
                Text(titulo,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: tx.texto)),
                const SizedBox(height: 6),
                Text('Muy pronto en la app ($fase).',
                    textAlign: TextAlign.center, style: TextStyle(color: tx.textoSuave, fontSize: 15)),
                const SizedBox(height: 22),
                Center(
                  child: FilledButton.icon(
                    onPressed: () => context.go('/menu'),
                    icon: const Icon(Icons.home_rounded),
                    label: const Text('Volver al inicio'),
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
