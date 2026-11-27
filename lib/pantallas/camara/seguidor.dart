// Seguidor de objetos (igual que services/seguidorObjetos.js): hace que la cámara sea estable.
//  1. Ignora clases que casi nunca están frente a la cámara y que el modelo confunde.
//  2. Un objeto se MUESTRA cuando su confianza PROMEDIO llega a 0.45 (0.6 si es raro en casa);
//     ya visible, se sigue mientras siga >= 0.25 (así no parpadea).
//  3. Sin duplicados: un recuadro por objeto.
//  4. Cada objeto se sigue entre cuadros: recuadro suavizado y nombre decidido por "votos".
import 'dart:math' as math;

class Caja {
  const Caja(this.x, this.y, this.ancho, this.alto); // de 0 a 1 respecto a la imagen
  final double x, y, ancho, alto;
}

class Deteccion {
  const Deteccion(this.nombre, this.confianza, this.caja);
  final String nombre;
  final double confianza;
  final Caja caja;
}

class ObjetoSeguido {
  ObjetoSeguido(this.id, this.nombre, this.confianza, this.caja, this.votos);
  final int id;
  String nombre;
  double confianza;
  Caja caja;
  final Map<String, double> votos;
  int vistas = 1;
  int perdidas = 0;
  bool mostrado = false;
}

const _ignoradas = {
  'frisbee', 'skis', 'snowboard', 'kite', 'surfboard', 'baseball bat', 'baseball glove',
  'tennis racket', 'parking meter', 'fire hydrant', 'stop sign',
};
const _raros = {
  'hot dog', 'traffic light', 'airplane', 'train', 'boat', 'elephant', 'bear', 'zebra',
  'giraffe', 'tie', 'skateboard', 'toilet', 'hair drier', 'toaster',
};
const _umbralNacer = .35;
const _umbralMostrar = .45;
const _umbralMostrarRaro = .6;
const _umbralSeguir = .25;
const _paraAparecer = 3;
const _paraDesaparecer = 4;
const _suavizado = .55;

double _interseccion(Caja a, Caja b) {
  final x1 = math.max(a.x, b.x);
  final y1 = math.max(a.y, b.y);
  final x2 = math.min(a.x + a.ancho, b.x + b.ancho);
  final y2 = math.min(a.y + a.alto, b.y + b.alto);
  return math.max(0.0, x2 - x1) * math.max(0.0, y2 - y1);
}

double _iou(Caja a, Caja b) {
  final inter = _interseccion(a, b);
  final union = a.ancho * a.alto + b.ancho * b.alto - inter;
  return union > 0 ? inter / union : 0;
}

double _dentro(Caja chico, Caja grande) {
  final area = chico.ancho * chico.alto;
  return _interseccion(chico, grande) / (area == 0 ? 1 : area);
}

double _mezclar(double a, double b, double t) => a + (b - a) * t;

class SeguidorObjetos {
  List<ObjetoSeguido> _objetos = [];
  int _siguienteId = 1;

  void limpiar() => _objetos = [];

  // sinFiltro: prueba SIN margen de error (no se exige ninguna confianza mínima)
  List<ObjetoSeguido> actualizar(List<Deteccion> detecciones, {bool sinFiltro = false}) {
    double minimo(double v) => sinFiltro ? 0 : v;

    // 1 y 3: filtrar y quitar repetidos (se queda el más seguro)
    final ordenadas = detecciones
        .where((d) => !_ignoradas.contains(d.nombre) && d.confianza >= minimo(_umbralSeguir))
        .toList()
      ..sort((a, b) => b.confianza.compareTo(a.confianza));
    final limpias = <Deteccion>[];
    for (final d in ordenadas) {
      final repetida = limpias.any((k) =>
          _iou(k.caja, d.caja) >= .5 ||
          (k.nombre == d.nombre && (_dentro(d.caja, k.caja) > .85 || _dentro(k.caja, d.caja) > .85)));
      if (!repetida) limpias.add(d);
    }

    // 4: emparejar con los objetos que ya se seguían
    final usados = <int>{};
    for (final d in limpias) {
      ObjetoSeguido? mejor;
      var mejorIou = .3;
      for (final o in _objetos) {
        if (usados.contains(o.id)) continue;
        final v = _iou(o.caja, d.caja);
        if (v > mejorIou) {
          mejor = o;
          mejorIou = v;
        }
      }
      if (mejor != null) {
        usados.add(mejor.id);
        mejor.caja = Caja(
          _mezclar(mejor.caja.x, d.caja.x, _suavizado),
          _mezclar(mejor.caja.y, d.caja.y, _suavizado),
          _mezclar(mejor.caja.ancho, d.caja.ancho, _suavizado),
          _mezclar(mejor.caja.alto, d.caja.alto, _suavizado),
        );
        mejor.votos.updateAll((_, v) => v * .8);
        mejor.votos[d.nombre] = (mejor.votos[d.nombre] ?? 0) + d.confianza;
        mejor.nombre = mejor.votos.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
        mejor.confianza = _mezclar(mejor.confianza, d.confianza, .35);
        mejor.vistas++;
        mejor.perdidas = 0;
      } else {
        if (d.confianza < minimo(_umbralNacer)) continue;
        final nuevo = ObjetoSeguido(_siguienteId++, d.nombre, d.confianza, d.caja, {d.nombre: d.confianza});
        _objetos.add(nuevo);
        usados.add(nuevo.id);
      }
    }

    for (final o in _objetos) {
      if (!usados.contains(o.id)) o.perdidas++;
    }
    _objetos = _objetos.where((o) => o.perdidas <= _paraDesaparecer).toList();

    return _objetos.where((o) {
      if (o.vistas < _paraAparecer || o.perdidas > 2) return false;
      if (o.mostrado) return true; // una vez mostrado, se queda aunque baje un poco
      o.mostrado = o.confianza >= minimo(_raros.contains(o.nombre) ? _umbralMostrarRaro : _umbralMostrar);
      return o.mostrado;
    }).toList();
  }
}
