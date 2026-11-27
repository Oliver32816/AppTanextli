// Detector de objetos con el mismo modelo de la web (EfficientDet-Lite0 de MediaPipe).
// Corre en el celular con TensorFlow Lite: la imagen nunca sale del dispositivo.
// Cada cuadro de la cámara (YUV) se convierte a una imagen RGB de 320 × 320, ya girada
// como se ve en la pantalla.
//
// El modelo puede venir de dos formas y aquí se aceptan las dos:
//  A) "Crudo" (el de MediaPipe): 2 salidas, ubicaciones [1, 19206, 4] y puntajes [1, 19206, 90].
//     Hay que decodificar las cajas con sus anclas, aplicar sigmoide y quitar repetidos (NMS),
//     que es lo que MediaPipe hace por dentro en la web.
//  B) Con posproceso: 4 salidas, cajas [1, N, 4], clases [1, N], confianzas [1, N] y cantidad [1].
// Las salidas cuantizadas (uint8 / int8) también se leen.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

import 'objetos_camara.dart';
import 'seguidor.dart';

const _confianzaMinima = .2;
const _maxCandidatos = 100;
const _maxResultados = 25;
const _iouRepetido = .5;

class DetectorObjetos {
  Interpreter? _modelo;
  int _tam = 320;
  TensorType _tipoEntrada = TensorType.uint8;

  // Forma B (con posproceso)
  int? _iCajas, _iClases, _iConfianzas;
  // Forma A (cruda)
  bool _crudo = false;
  int? _iUbicaciones, _iPuntajes;
  int _numClases = 90;
  Float32List? _anclas; // yc, xc, h, w (de 0 a 1) por cada ancla

  int _cuadros = 0;

  bool get listo => _modelo != null;

  Future<void> cargar() async {
    if (_modelo != null) return;
    final opciones = InterpreterOptions()..threads = 4;
    final modelo = await Interpreter.fromAsset('assets/modelos/efficientdet_lite0.tflite', options: opciones);
    modelo.allocateTensors();
    final entrada = modelo.getInputTensor(0);
    _tam = entrada.shape[1];
    _tipoEntrada = entrada.type;

    final salidas = modelo.getOutputTensors();
    final descripcion = [for (final t in salidas) '${t.name} ${t.shape} ${t.type}'];
    debugPrint('[Tanextli] XAR modelo: entrada ${entrada.shape} ${entrada.type}, salidas $descripcion');

    // ¿Forma cruda? Una salida [1, N, 4] y otra [1, N, C] con C > 4
    int? iUb, iPu;
    for (var i = 0; i < salidas.length; i++) {
      final s = salidas[i].shape;
      if (s.length == 3 && s[2] == 4) iUb ??= i;
      if (s.length == 3 && s[2] > 4) iPu ??= i;
    }
    if (iUb != null && iPu != null && salidas[iUb].shape[1] == salidas[iPu].shape[1]) {
      _crudo = true;
      _iUbicaciones = iUb;
      _iPuntajes = iPu;
      _numClases = salidas[iPu].shape[2];
      final anclas = _generarAnclas(_tam);
      final n = salidas[iUb].shape[1];
      if (anclas.length ~/ 4 != n) {
        throw StateError('El modelo tiene $n anclas y se esperaban ${anclas.length ~/ 4}');
      }
      _anclas = anclas;
      debugPrint('[Tanextli] XAR forma cruda: $n anclas, $_numClases clases');
    } else {
      _crudo = false;
      final candidatas = <int>[];
      for (var i = 0; i < salidas.length; i++) {
        final s = salidas[i].shape;
        final nombre = salidas[i].name.toLowerCase();
        if (s.length == 3 && s.last == 4) {
          _iCajas = i;
        } else if (s.length == 1) {
          // cantidad de detecciones: no se necesita
        } else if (nombre.contains('score')) {
          _iConfianzas = i;
        } else if (nombre.contains('class') || nombre.contains('categor')) {
          _iClases = i;
        } else {
          candidatas.add(i);
        }
      }
      if (_iClases == null && candidatas.isNotEmpty) _iClases = candidatas.removeAt(0);
      if (_iConfianzas == null && candidatas.isNotEmpty) _iConfianzas = candidatas.removeAt(0);
      if (_iCajas == null || _iClases == null || _iConfianzas == null) {
        throw StateError('No reconozco las salidas del modelo: $descripcion');
      }
      debugPrint('[Tanextli] XAR forma con posproceso: cajas=$_iCajas clases=$_iClases confianzas=$_iConfianzas');
    }
    _modelo = modelo;
  }

  void cerrar() {
    _modelo?.close();
    _modelo = null;
  }

  // rotacion: cuántos grados hay que girar la imagen del sensor para verla derecha (0, 90, 180, 270)
  List<Deteccion> detectar(CameraImage imagen, int rotacion) {
    final modelo = _modelo;
    if (modelo == null) return const [];

    final rgb = _convertir(imagen, rotacion);
    final tensor = modelo.getInputTensor(0);
    if (_tipoEntrada == TensorType.float32) {
      final f = Float32List(rgb.length);
      for (var i = 0; i < rgb.length; i++) {
        f[i] = (rgb[i] - 127.5) / 127.5;
      }
      tensor.data = f.buffer.asUint8List();
    } else if (_tipoEntrada == TensorType.int8) {
      final b = Uint8List(rgb.length);
      for (var i = 0; i < rgb.length; i++) {
        b[i] = (rgb[i] - 128) & 0xFF;
      }
      tensor.data = b;
    } else {
      tensor.data = rgb;
    }
    modelo.invoke();

    final resultado = _crudo ? _leerCrudo(modelo) : _leerPosproceso(modelo);
    _cuadros++;
    if (_cuadros == 1 || _cuadros % 100 == 0) {
      debugPrint('[Tanextli] XAR cuadro $_cuadros (${imagen.width}×${imagen.height}, giro $rotacion): '
          '${[for (final d in resultado.take(4)) '${d.nombre} ${(d.confianza * 100).round()}%']}');
    }
    return resultado;
  }

  // ---------- Forma A: decodificar anclas + sigmoide + NMS ----------
  List<Deteccion> _leerCrudo(Interpreter modelo) {
    final ub = _leer(modelo.getOutputTensor(_iUbicaciones!));
    final pu = _leer(modelo.getOutputTensor(_iPuntajes!));
    final anclas = _anclas!;
    final n = anclas.length ~/ 4;
    final c = _numClases;

    // ¿Los puntajes ya vienen entre 0 y 1, o son logits?
    var sonLogits = false;
    for (var i = 0; i < pu.length; i += 97) {
      if (pu[i] < 0 || pu[i] > 1) {
        sonLogits = true;
        break;
      }
    }
    final umbral = sonLogits ? math.log(_confianzaMinima / (1 - _confianzaMinima)) : _confianzaMinima;

    final candidatos = <({int ancla, int clase, double puntaje})>[];
    for (var a = 0; a < n; a++) {
      final base = a * c;
      var mejor = -1e9;
      var clase = -1;
      for (var k = 0; k < c; k++) {
        final v = pu[base + k];
        if (v > mejor) {
          mejor = v;
          clase = k;
        }
      }
      if (mejor < umbral) continue;
      final p = sonLogits ? 1 / (1 + math.exp(-mejor)) : mejor;
      candidatos.add((ancla: a, clase: clase, puntaje: p));
    }
    candidatos.sort((x, y) => y.puntaje.compareTo(x.puntaje));
    if (candidatos.length > _maxCandidatos) candidatos.removeRange(_maxCandidatos, candidatos.length);

    final elegidas = <Deteccion>[];
    for (final cand in candidatos) {
      if (cand.clase >= etiquetasCoco.length || etiquetasCoco[cand.clase] == '???') continue;
      final a = cand.ancla;
      final ya = anclas[a * 4], xa = anclas[a * 4 + 1], ha = anclas[a * 4 + 2], wa = anclas[a * 4 + 3];
      final ty = ub[a * 4], tx = ub[a * 4 + 1], th = ub[a * 4 + 2], tw = ub[a * 4 + 3];
      final yc = ty * ha + ya;
      final xc = tx * wa + xa;
      final h = math.exp(th) * ha;
      final w = math.exp(tw) * wa;
      final x1 = (xc - w / 2).clamp(0.0, 1.0);
      final y1 = (yc - h / 2).clamp(0.0, 1.0);
      final x2 = (xc + w / 2).clamp(0.0, 1.0);
      final y2 = (yc + h / 2).clamp(0.0, 1.0);
      if (x2 <= x1 || y2 <= y1) continue;
      final caja = Caja(x1, y1, x2 - x1, y2 - y1);
      final nombre = etiquetasCoco[cand.clase];
      // NMS por clase: si ya hay una caja de la misma clase casi encima, esta sobra
      final repetida = elegidas.any((e) => e.nombre == nombre && _iou(e.caja, caja) > _iouRepetido);
      if (repetida) continue;
      elegidas.add(Deteccion(nombre, cand.puntaje, caja));
      if (elegidas.length >= _maxResultados) break;
    }
    return elegidas;
  }

  // Anclas de EfficientDet-Lite0 (niveles 3 a 7, 3 escalas, proporciones 1, 2 y 0.5, escala 4)
  static Float32List _generarAnclas(int tam) {
    final valores = <double>[];
    final tamanos = <int>[];
    var t = tam;
    for (var nivel = 1; nivel <= 7; nivel++) {
      t = (t - 1) ~/ 2 + 1;
      if (nivel >= 3) tamanos.add(t);
    }
    const proporciones = [1.0, 2.0, 0.5];
    for (var i = 0; i < tamanos.length; i++) {
      final f = tamanos[i];
      final paso = tam / f;
      for (var y = 0; y < f; y++) {
        for (var x = 0; x < f; x++) {
          final cy = paso / 2 + y * paso;
          final cx = paso / 2 + x * paso;
          for (var escala = 0; escala < 3; escala++) {
            for (final p in proporciones) {
              final base = 4.0 * paso * math.pow(2, escala / 3);
              final ax = math.sqrt(p);
              final w = base * ax;
              final h = base / ax;
              valores
                ..add(cy / tam)
                ..add(cx / tam)
                ..add(h / tam)
                ..add(w / tam);
            }
          }
        }
      }
    }
    return Float32List.fromList(valores);
  }

  // ---------- Forma B: el modelo ya trae cajas, clases y confianzas ----------
  List<Deteccion> _leerPosproceso(Interpreter modelo) {
    final cajas = _leer(modelo.getOutputTensor(_iCajas!));
    var c = _leer(modelo.getOutputTensor(_iClases!));
    var s = _leer(modelo.getOutputTensor(_iConfianzas!));
    final n = math.min(cajas.length ~/ 4, math.min(c.length, s.length));

    // Si las "clases" parecen confianzas (números entre 0 y 1 con decimales), estaban al revés
    var pareceConfianza = true, conDecimales = false;
    for (var i = 0; i < n; i++) {
      if (c[i] < 0 || c[i] > 1) pareceConfianza = false;
      if (c[i] != c[i].roundToDouble()) conDecimales = true;
    }
    if (pareceConfianza && conDecimales) {
      final t = c;
      c = s;
      s = t;
    }

    final resultado = <Deteccion>[];
    for (var i = 0; i < n; i++) {
      if (s[i] < _confianzaMinima) continue;
      final indice = c[i].round();
      if (indice < 0 || indice >= etiquetasCoco.length || etiquetasCoco[indice] == '???') continue;
      final y1 = cajas[i * 4].clamp(0.0, 1.0);
      final x1 = cajas[i * 4 + 1].clamp(0.0, 1.0);
      final y2 = cajas[i * 4 + 2].clamp(0.0, 1.0);
      final x2 = cajas[i * 4 + 3].clamp(0.0, 1.0);
      if (x2 <= x1 || y2 <= y1) continue;
      resultado.add(Deteccion(etiquetasCoco[indice], s[i], Caja(x1, y1, x2 - x1, y2 - y1)));
    }
    return resultado;
  }

  // Lee una salida como números decimales (también si viene cuantizada)
  static Float32List _leer(Tensor t) {
    final bytes = Uint8List.fromList(t.data); // copia alineada
    final tipo = t.type;
    if (tipo == TensorType.float32) return bytes.buffer.asFloat32List();
    if (tipo == TensorType.uint8) {
      final q = t.params;
      return Float32List.fromList([for (final b in bytes) (b - q.zeroPoint) * q.scale]);
    }
    if (tipo == TensorType.int8) {
      final q = t.params;
      return Float32List.fromList([for (final b in bytes.buffer.asInt8List()) (b - q.zeroPoint) * q.scale]);
    }
    if (tipo == TensorType.int32) {
      return Float32List.fromList([for (final v in bytes.buffer.asInt32List()) v.toDouble()]);
    }
    throw StateError('Tipo de salida no soportado: $tipo');
  }

  static double _iou(Caja a, Caja b) {
    final x1 = math.max(a.x, b.x);
    final y1 = math.max(a.y, b.y);
    final x2 = math.min(a.x + a.ancho, b.x + b.ancho);
    final y2 = math.min(a.y + a.alto, b.y + b.alto);
    final inter = math.max(0.0, x2 - x1) * math.max(0.0, y2 - y1);
    final union = a.ancho * a.alto + b.ancho * b.alto - inter;
    return union > 0 ? inter / union : 0;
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
    final pasoY = y.bytesPerPixel ?? 1;
    final filaUV = u?.bytesPerRow ?? 0;
    final pasoUV = u?.bytesPerPixel ?? 1;
    final girada = rotacion == 90 || rotacion == 270;
    final anchoGirado = girada ? alto : ancho;
    final altoGirado = girada ? ancho : alto;
    final by = y.bytes;
    final bu = u?.bytes;
    final bv = v?.bytes;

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
        final iy = sy * filaY + sx * pasoY;
        final yy = iy < by.length ? by[iy] : 0;
        var r = yy, g = yy, b = yy;
        if (bu != null && bv != null) {
          final iuv = (sy >> 1) * filaUV + (sx >> 1) * pasoUV;
          if (iuv < bu.length && iuv < bv.length) {
            final uu = bu[iuv] - 128;
            final vv = bv[iuv] - 128;
            r = (yy + 1.402 * vv).round();
            g = (yy - .344 * uu - .714 * vv).round();
            b = (yy + 1.772 * uu).round();
          }
        }
        salida[o++] = r.clamp(0, 255);
        salida[o++] = g.clamp(0, 255);
        salida[o++] = b.clamp(0, 255);
      }
    }
    return salida;
  }
}
