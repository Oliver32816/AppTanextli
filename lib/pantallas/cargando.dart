// Pantalla de carga (igual que components/Cargando.jsx): logo con un anillo que gira.
import 'package:flutter/material.dart';

import '../tema/colores.dart';
import '../widgets/comunes.dart';

class PantallaCargando extends StatelessWidget {
  const PantallaCargando({super.key, this.mensaje = 'Cargando…'});
  final String mensaje;

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: FondoDecorativo()),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 92,
                  height: 92,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox.expand(child: CircularProgressIndicator(strokeWidth: 3, color: tx.primario)),
                      const LogoTanextli(tam: 56),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text(mensaje, style: TextStyle(color: tx.textoSuave, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
