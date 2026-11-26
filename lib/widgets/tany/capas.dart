// Capas de Tany (cola, brazo, cuerpo, cabeza, orejas, cejas, ojos y bocas).
// Todas miden 640 × 877 y se apilan en el mismo lugar. Se cargan una sola vez al abrir la app
// y Tany aparece cuando están listas, así nunca se ve "a pedazos".
import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';

const _nombres = [
  'cola', 'antebrazo', 'mano', 'cuerpo', 'oreja-i', 'oreja-d', 'cabeza', 'ceja-i', 'ceja-d',
  'ojo-fondo-i', 'ojo-fondo-d', 'iris-i', 'iris-d', 'pestanas-i', 'pestanas-d',
  'ojo-mascara-i', 'ojo-mascara-d', 'sonrisa',
  'boca-abierta', 'boca-grande', 'boca-triste', 'boca-sorpresa', 'boca-hmm',
  'ojo-cerrado-i', 'ojo-cerrado-d', 'ojo-feliz-i', 'ojo-feliz-d',
];

class CapasTany {
  static Map<String, ui.Image>? _imagenes;
  static Future<Map<String, ui.Image>>? _carga;

  static Map<String, ui.Image>? get listas => _imagenes;

  // Se decodifican a 448 px de ancho: se ven nítidas en el celular y usan poca memoria
  static Future<Map<String, ui.Image>> cargar() => _carga ??= () async {
        final resultado = <String, ui.Image>{};
        await Future.wait(_nombres.map((n) async {
          final datos = await rootBundle.load('assets/imagenes/tany/$n.webp');
          final codec = await ui.instantiateImageCodec(datos.buffer.asUint8List(), targetWidth: 448);
          resultado[n] = (await codec.getNextFrame()).image;
        }));
        _imagenes = resultado;
        return resultado;
      }();
}
