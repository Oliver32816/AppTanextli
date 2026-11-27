// Detector de objetos con el mismo modelo de la web (EfficientDet-Lite0 de MediaPipe).
// Corre en el celular con TensorFlow Lite: la imagen nunca sale del dispositivo.
// Cada cuadro de la cámara (YUV) se convierte a una imagen RGB de 320 × 320, ya girada
// como se ve en la pantalla, y el modelo devuelve recuadros, clases y confianzas.
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

import 'objetos_camara.dart';
import 'seguidor.dart';

class DetectorObjetos {
  Interpreter? _modelo;
  int _tam = 320;
  bool _entradaBytes = true; // uint8 (0..255) o float32 (-1..1)
  int? _iCajas, _iClases, _iConfianzas, _iCantidad;

  bool get listo => _modelo != null;

  Future<void> cargar() async {
    if (_modelo != null) return;
    final opciones = InterpreterOptions()..threads = 4;
    final modelo = await Interpreter.fromAsset('assets/modelos/efficientdet_lite0.tflite', options: opciones);
    final entrada = modelo.getInputTensor(0);
    _tam = entrada.shape[1];
    _entradaBytes = entrada.type == TensorType.uint8;
    // Salidas: cajas [1,N,4], clases [1,N], confianzas [1,N] y cantidad [1] (el orden cambia según el modelo)
    final salidas = modelo.getOutputTensors();
    final candidatas = <int>[];
    for (var i = 0; i < salidas.length; i++) {
      final s = salidas[i].shape;
      final nombre = salidas[i].name.toLowerCase();
      if (s.length == 3 && s.last == 4) {
        _iCajas = i;
      } else if (s.length == 1) {
        _iCantidad = i;
      } else if (nombre.contains('score')) {
        _iConfianzas = i;
      } else if (nombre.contains('class') || nombre.contains('categor')) {
        _iClases = i;
      } else {
        candidatas.add(i);
      }
    }
    // Si los nombres no lo dicen, se acomodan en el orden de siempre: clases y luego confianzas
    if (_iClases == null && candidatas.isNotEmpty) _iClases = candidatas.removeAt(0);
    if (_iConfianzas == null && candidatas.isNotEmpty) _iConfianzas = candidatas.removeAt(0);
    _modelo = modelo;
  }

  void cerrar() {
    _modelo?.close();
    _modelo = null;
  }

  // rotacion: cuántos grados hay que girar la imagen del sensor para verla derecha (0, 90, 180, 270)
  List<Deteccion> detectar(CameraImage imagen, int rotacion) {
    final modelo = _modelo;
    if (modelo == null || _iCajas == null || _iClases == null || _iConfianzas == null) return const [];

    final rgb = _convertir(imagen, rotacion);
    final tensor = modelo.getInputTensor(0);
    if (_entradaBytes) {
      tensor.data = rgb;
    } else {
      final f = Float32List(rgb.length);
      for (var i = 0; i < rgb.length; i++) {
        f[i] = (rgb[i] - 127.5) / 127.5;
      }
      tensor.data = f.buffer.asUint8List();
    }
    modelo.invoke();

    final salidaCajas = modelo.getOutputTensor(_iCajas!);
    final n = salidaCajas.shape[1];
    final cajas = List.generate(1, (_) => List.generate(n, (_) => List.filled(4, 0.0)));
    final clases = List.generate(1, (_) => List.filled(n, 0.0));
    final confianzas = List.generate(1, (_) => List.filled(n, 0.0));
    salidaCajas.copyTo(cajas);
    modelo.getOutputTensor(_iClases!).copyTo(clases);
    modelo.getOutputTensor(_iConfianzas!).copyTo(confianzas);

    // Si las "clases" parecen confianzas (números entre 0 y 1 con decimales), estaban al revés
    var c = clases[0];
    var s = confianzas[0];
    final pareceConfianza = c.every((v) => v >= 0 && v <= 1) && c.any((v) => v != v.roundToDouble());
    if (pareceConfianza) {
      final t = c;
      c = s;
      s = t;
    }

    final resultado = <Deteccion>[];
    for (var i = 0; i < n; i++) {
      if (s[i] < .2) continue;
      final indice = c[i].round();
      if (indice < 0 || indice >= etiquetasCoco.length || etiquetasCoco[indice] == '???') continue;
      final b = cajas[0][i]; // ymin, xmin, ymax, xmax (de 0 a 1)
      final y1 = b[0].clamp(0.0, 1.0);
      final x1 = b[1].clamp(0.0, 1.0);
      final y2 = b[2].clamp(0.0, 1.0);
      final x2 = b[3].clamp(0.0, 1.0);
      if (x2 <= x1 || y2 <= y1) continue;
      resultado.add(Deteccion(etiquetasCoco[indice], s[i], Caja(x1, y1, x2 - x1, y2 - y1)));
    }
    return resultado;
  }

  // YUV420 → RGB de tam × tam, girada como se ve en la pantalla
  Uint8List _convertir(CameraImage img, int rotacion) {
    final tam = _tam;
    final salida = Uint8List(tam * tam * 3);
    final ancho = img.width;
    final alto = img.height;
    final y = img.planes[0];
    final u = img.planes.length > 1 ? img.planes[1] : null;
    final v = img.planes.length > 2 ? img.planes[2] : null;
    final filaY = y.bytesPerRow;
    final filaUV = u?.bytesPerRow ?? 0;
    final pasoUV = u?.bytesPerPixel ?? 1;
    final girada = rotacion == 90 || rotacion == 270;
    final anchoGirado = girada ? alto : ancho;
    final altoGirado = girada ? ancho : alto;

    var o = 0;
    for (var oy = 0; oy < tam; oy++) {
      final py = (oy * altoGirado) ~/ tam;
      for (var ox = 0; ox < tam; ox++) {
        final px = (ox * anchoGirado) ~/ tam;
        int sx, sy;
        switch (rotacion) {
          case 90:
            sx = py;
            sy = alto - 1 - px;
          case 270:
            sx = ancho - 1 - py;
            sy = px;
          case 180:
            sx = ancho - 1 - px;
            sy = alto - 1 - py;
          default:
            sx = px;
            sy = py;
        }
        final yy = y.bytes[sy * filaY + sx];
        var r = yy, g = yy, b = yy;
        if (u != null && v != null) {
          final iuv = (sy >> 1) * filaUV + (sx >> 1) * pasoUV;
          final uu = u.bytes[iuv] - 128;
          final vv = v.bytes[iuv] - 128;
          r = (yy + 1.402 * vv).round();
          g = (yy - .344 * uu - .714 * vv).round();
          b = (yy + 1.772 * uu).round();
        }
        salida[o++] = r.clamp(0, 255);
        salida[o++] = g.clamp(0, 255);
        salida[o++] = b.clamp(0, 255);
      }
    }
    return salida;
  }
}
