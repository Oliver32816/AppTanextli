// Barra superior de las pantallas de la app: menú (o regresar), marca y botón de tema.
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'comunes.dart';

class BarraSuperior extends StatelessWidget {
  const BarraSuperior({super.key, this.regresar = false});
  final bool regresar; // true = flecha para volver en lugar del menú

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          if (regresar)
            IconButton(
              tooltip: 'Regresar',
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: () => context.canPop() ? context.pop() : context.go('/menu'),
            )
          else
            Builder(
              builder: (context) => IconButton(
                tooltip: 'Menú',
                icon: const Icon(Icons.menu_rounded),
                onPressed: () => Scaffold.of(context).openDrawer(),
              ),
            ),
          const SizedBox(width: 4),
          const MarcaTanextli(),
          const Spacer(),
          const BotonTema(),
        ],
      ),
    );
  }
}
