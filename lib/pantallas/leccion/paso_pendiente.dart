// Actividades que todavía se están pasando a Flutter (partes 3B, 3C y 3D).
// Se pueden saltar para seguir probando la lección; ese día la lección no se guarda.
import 'package:flutter/material.dart';

import '../../servicios/actividades.dart';
import '../../tema/colores.dart';
import 'fases.dart';
import 'piezas.dart';

class PasoPendiente extends StatelessWidget {
  const PasoPendiente({super.key, required this.fase, required this.onSaltar});
  final Fase fase;
  final VoidCallback onSaltar;

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    final info = infoDe(fase.actividad.split('@').first);
    return Column(
      children: [
        const ZonaTany(mensaje: '¡Estoy preparando esta actividad para ti!'),
        const SizedBox(height: 8),
        TarjetaPaso(
          child: Column(
            children: [
              TituloActividad(numero: fase.numero, de: fase.de, titulo: info.titulo),
              const SizedBox(height: 12),
              Icon(info.icono, size: 46, color: tx.primario),
              const SizedBox(height: 10),
              Text(info.texto, textAlign: TextAlign.center, style: TextStyle(color: tx.textoSuave, fontSize: 15)),
              if (fase.palabra != null) ...[
                const SizedBox(height: 14),
                Text(fase.palabra!.nahuatl,
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: tx.texto)),
                Text(fase.palabra!.espanol, style: TextStyle(color: tx.textoSuave)),
              ],
              const SizedBox(height: 14),
              Text('Esta actividad llega en la siguiente actualización de la app.',
                  textAlign: TextAlign.center, style: TextStyle(color: tx.textoTenue, fontSize: 13)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(onPressed: onSaltar, child: const Text('Saltar por ahora')),
        ),
      ],
    );
  }
}
