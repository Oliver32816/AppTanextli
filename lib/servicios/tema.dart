// Tema claro / oscuro (igual que services/tema.js): la primera vez sigue al celular;
// si la persona lo cambia, se recuerda su elección.
import 'package:flutter/material.dart';

import 'almacen.dart';

class ControlTema {
  ControlTema._();
  static final ControlTema instancia = ControlTema._();

  static const _clave = 'tanextli_tema';

  // 'claro', 'oscuro' o 'sistema'
  final ValueNotifier<String> elegido = ValueNotifier('sistema');

  void iniciar() {
    elegido.value = Almacen.texto(_clave) ?? 'sistema';
  }

  ThemeMode get modo => switch (elegido.value) {
        'claro' => ThemeMode.light,
        'oscuro' => ThemeMode.dark,
        _ => ThemeMode.system,
      };

  Future<void> elegir(String opcion) async {
    elegido.value = opcion;
    if (opcion == 'sistema') {
      await Almacen.borrar(_clave);
    } else {
      await Almacen.guardarTexto(_clave, opcion);
    }
  }

  // Botón de sol/luna: cambia al contrario de lo que se ve ahora
  Future<void> alternar(BuildContext context) =>
      elegir(Theme.of(context).brightness == Brightness.dark ? 'claro' : 'oscuro');
}
