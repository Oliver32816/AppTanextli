// Dibuja a Tany capa por capa en cada cuadro de la animación (igual que Mascota.css):
// cuerpo que respira o salta, brazo y mano, cola, cabeza con vaivén, orejas, cejas,
// ojos que parpadean y miran (el iris solo se ve dentro del ojo) y la boca del estado.
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/rendering.dart';

import 'capas.dart';
import 'estados.dart';

// Puntos de giro en el lienzo de 640 × 877
const _pies = Offset(305.3, 851.6);
const _cola = Offset(455, 591);
const _brazo = Offset(191.4, 442);
const _mano = Offset(118.4, 396.4);
const _cabeza = Offset(266.2, 392.9);
const _orejaI = Offset(196.5, 157);
const _orejaD = Offset(412.8, 178.9);
const _cejaI = Offset(227.2, 179.8);
const _cejaD = Offset(361, 196.4);
const _boca = Offset(275.2, 336.8);
const _lienzo = Rect.fromLTWH(0, 0, 640, 877);

double _rad(double grados) => grados * math.pi / 180;

// ---------- Estado de la animación (se avanza en cada cuadro) ----------
class AnimadorTany extends ChangeNotifier {
  double tiempo = 0;
  String estado = 'reposo';
  EstadoTany get cfg => estadosTany[estado] ?? estadosTany['reposo']!;

  // Valores que cambian suavemente de un estado a otro (como las transiciones de CSS)
  final Map<String, double> _v = {};
  double v(String k) => _v[k] ?? 0;

  // Fases de los vaivenes (se acumulan para que no "brinquen" al cambiar de velocidad)
  double faseB = 0, faseC = 0, faseH = 0, faseO = 0;

  String cuerpo = 'respirar';
  double inicioCuerpo = 0;
  String? entrada;
  double inicioEntrada = 0;

  List<double> mirada = [0, 0];
  List<double>? miradaForzada;
  List<double>? miradaAzar;

  String? orejaTic; // 'i' | 'd'
  double inicioTic = 0;

  bool dormida = false;
  double inicioDormida = 0;

  AnimadorTany() {
    _fijar(cfg, inmediato: true);
  }

  Map<String, double> _objetivo(EstadoTany e) => {
        'bBase': e.bBase, 'bAmp': e.bAmp, 'wBase': e.wBase, 'wAmp': e.wAmp,
        'cBase': e.cBase, 'cAmp': e.cAmp, 'hAmp': e.hAmp, 'hBob': e.hBob, 'hRot': e.hRot, 'hY': e.hY,
        'oAmp': e.oAmp, 'oiRot': e.oiRot, 'odRot': e.odRot,
        'ciRot': e.ciRot, 'ciY': e.ciY, 'cdRot': e.cdRot, 'cdY': e.cdY,
      };

  Map<String, double> _meta = {};

  void _fijar(EstadoTany e, {bool inmediato = false}) {
    _meta = _objetivo(e);
    if (inmediato) _v.addAll(_meta);
  }

  void cambiarEstado(String nuevo) {
    if (nuevo == estado) return;
    estado = nuevo;
    _fijar(cfg);
    if (cfg.cuerpo != cuerpo) {
      cuerpo = cfg.cuerpo;
      inicioCuerpo = tiempo; // la animación del cuerpo empieza de nuevo (como en CSS)
    }
  }

  void empezarEntrada(String? nombre) {
    entrada = nombre;
    inicioEntrada = tiempo;
  }

  void moverOreja(String lado) {
    orejaTic = lado;
    inicioTic = tiempo;
  }

  void avanzar(double dt) {
    tiempo += dt;
    final e = cfg;
    faseB += dt / e.bDur;
    faseC += dt / e.cDur;
    faseH += dt / e.hDur;
    faseO += dt / e.oDur;
    final k = 1 - math.exp(-dt / .13);
    _meta.forEach((clave, meta) => _v[clave] = v(clave) + (meta - v(clave)) * k);
    final objetivoMirada = miradaForzada ?? miradaAzar ?? e.mirada;
    final km = 1 - math.exp(-dt / .05); // las pupilas se mueven rápido
    mirada = [
      mirada[0] + (objetivoMirada[0] - mirada[0]) * km,
      mirada[1] + (objetivoMirada[1] - mirada[1]) * km,
    ];
    if (orejaTic != null && tiempo - inicioTic > .6) orejaTic = null;
    notifyListeners();
  }
}

// Muestra un movimiento (keyframes) en un momento dado
Cuadro muestrear(Movimiento m, double t) {
  var p = t / m.dur;
  if (m.veces > 0 && p >= m.veces) return m.mantener ? m.cuadros.last : const Cuadro(1);
  p = p % 1;
  final c = m.cuadros;
  for (var i = 0; i < c.length - 1; i++) {
    final a = c[i];
    final b = c[i + 1];
    if (p >= a.t && p <= b.t) {
      final f = Curves.easeInOut.transform(b.t == a.t ? 1 : (p - a.t) / (b.t - a.t));
      double l(double x, double y) => x + (y - x) * f;
      return Cuadro(p,
          x: l(a.x, b.x), y: l(a.y, b.y), rot: l(a.rot, b.rot), sx: l(a.sx, b.sx), sy: l(a.sy, b.sy), op: l(a.op, b.op));
    }
  }
  return c.last;
}

// Aplica un cuadro alrededor de un punto de giro (translate → rotate → scale, como en CSS)
void _aplicar(Canvas canvas, Cuadro q, Offset o) {
  canvas.translate(o.dx + q.x, o.dy + q.y);
  canvas.rotate(_rad(q.rot));
  canvas.scale(q.sx, q.sy);
  canvas.translate(-o.dx, -o.dy);
}

void _girar(Canvas canvas, Offset o, double grados, {double ty = 0, bool trasladarAntes = true}) {
  canvas.translate(o.dx, o.dy);
  if (trasladarAntes) canvas.translate(0, ty);
  canvas.rotate(_rad(grados));
  if (!trasladarAntes) canvas.translate(0, ty);
  canvas.translate(-o.dx, -o.dy);
}

class PintorTany extends CustomPainter {
  PintorTany(this.a, {required this.oscuro}) : super(repaint: a);
  final AnimadorTany a;
  final bool oscuro;

  static final Paint _pintura = Paint()
    ..filterQuality = FilterQuality.medium
    ..isAntiAlias = true;

  @override
  void paint(Canvas canvas, Size size) {
    final img = CapasTany.listas;
    if (img == null) return;
    final e = a.cfg;
    final t = a.tiempo;

    void capa(String n, [Paint? p]) {
      final i = img[n];
      if (i == null) return;
      canvas.drawImageRect(i, Rect.fromLTWH(0, 0, i.width.toDouble(), i.height.toDouble()), _lienzo, p ?? _pintura);
    }

    // Vaivén senoidal: -1 → +1 → -1 en cada vuelta (como ease-in-out entre dos extremos)
    double onda(double fase) => -math.cos(fase * 2 * math.pi);

    final escala = size.height / 877;
    canvas.save();
    canvas.translate((size.width - 640 * escala) / 2, 0);
    canvas.scale(escala);

    // ---------- Entrada y movimiento de todo el cuerpo (desde los pies) ----------
    final ent = a.entrada == null ? null : entradasTany[a.entrada!];
    if (ent != null) _aplicar(canvas, muestrear(ent, t - a.inicioEntrada), _pies);
    final mov = movimientosCuerpo[a.cuerpo];
    if (mov != null) _aplicar(canvas, muestrear(mov, t - a.inicioCuerpo), _pies);

    // ---------- Cola (detrás de todo): gira desde la base y se curva un poco ----------
    final oc = onda(a.faseC);
    canvas.save();
    canvas.translate(_cola.dx, _cola.dy);
    canvas.rotate(_rad(a.v('cBase') + a.v('cAmp') * oc));
    canvas.skew(0, math.tan(_rad(a.v('cAmp') * .18 * oc)));
    canvas.translate(-_cola.dx, -_cola.dy);
    capa('cola');
    canvas.restore();

    // ---------- Brazo desde el hombro; la mano gira además desde la muñeca ----------
    canvas.save();
    _girar(canvas, _brazo, a.v('bBase') + a.v('bAmp') * onda(a.faseB));
    canvas.save();
    _girar(canvas, _mano, a.v('wBase') + a.v('wAmp') * onda(a.faseB + .2));
    capa('mano');
    canvas.restore();
    capa('antebrazo');
    canvas.restore();

    capa('cuerpo');

    // ---------- Cabeza: postura + vaivén; todo lo de la cara se mueve con ella ----------
    canvas.save();
    _girar(canvas, _cabeza, a.v('hRot'), ty: a.v('hY'));
    final sh = (1 - math.cos(a.faseH * 2 * math.pi)) / 2; // 0 → 1 → 0
    _girar(canvas, _cabeza, -a.v('hAmp') + 2 * a.v('hAmp') * sh, ty: a.v('hBob') * sh, trasladarAntes: false);

    // Orejas: postura propia, vaivén y, de vez en cuando, un tic rápido
    void oreja(String lado, Offset o, double postura, double vaiven) {
      canvas.save();
      var giro = postura;
      if (a.orejaTic == lado) {
        final sg = lado == 'i' ? 1.0 : -1.0;
        final tic = muestrear(
          Movimiento(.6, [
            const Cuadro(0), Cuadro(.22, rot: -9 * sg), Cuadro(.5, rot: 6 * sg), Cuadro(.78, rot: -3 * sg), const Cuadro(1),
          ], veces: 1),
          t - a.inicioTic,
        );
        giro += tic.rot;
      } else {
        giro += vaiven;
      }
      _girar(canvas, o, giro);
      capa('oreja-$lado');
      canvas.restore();
    }

    oreja('i', _orejaI, a.v('oiRot'), a.v('oAmp') * onda(a.faseO));
    oreja('d', _orejaD, a.v('odRot'), -a.v('oAmp') * onda(a.faseO / 1.35));

    capa('cabeza');

    // Cejas
    canvas.save();
    _girar(canvas, _cejaI, a.v('ciRot'), ty: a.v('ciY'));
    capa('ceja-i');
    canvas.restore();
    canvas.save();
    _girar(canvas, _cejaD, a.v('cdRot'), ty: a.v('cdY'));
    capa('ceja-d');
    canvas.restore();

    // Ojos
    if (e.ojos == 'felices') {
      capa('ojo-feliz-i');
      capa('ojo-feliz-d');
    } else if (e.ojos == 'cerrados') {
      capa('ojo-cerrado-i');
      capa('ojo-cerrado-d');
    } else {
      // Parpadeo cada 4.6 s: los ojos abiertos se cambian un instante por los cerrados
      final p = (t % 4.6) / 4.6;
      double abiertos = 1;
      if (p > .92 && p < .935) abiertos = 1 - (p - .92) / .015;
      if (p >= .935 && p <= .96) abiertos = 0;
      if (p > .96 && p < .975) abiertos = (p - .96) / .015;

      if (abiertos > 0) {
        canvas.saveLayer(_lienzo, Paint()..color = Color.fromRGBO(0, 0, 0, abiertos));
        for (final lado in const ['i', 'd']) {
          capa('ojo-fondo-$lado');
          // El iris se mueve, pero solo se ve dentro del ojo (máscara)
          canvas.saveLayer(_lienzo, Paint());
          canvas.save();
          canvas.translate(a.mirada[0], a.mirada[1]);
          capa('iris-$lado');
          canvas.restore();
          capa('ojo-mascara-$lado', Paint()
            ..blendMode = BlendMode.dstIn
            ..filterQuality = FilterQuality.medium);
          canvas.restore();
          capa('pestanas-$lado');
        }
        canvas.restore();
      }
      if (abiertos < 1) {
        final p2 = Paint()
          ..color = Color.fromRGBO(0, 0, 0, 1 - abiertos)
          ..filterQuality = FilterQuality.medium;
        capa('ojo-cerrado-i', p2);
        capa('ojo-cerrado-d', p2);
      }
    }

    // Boca
    switch (e.boca) {
      case 'hablando':
        // La boca abierta se abre y se cierra con ritmo irregular
        const pasos = [.25, 1.0, .45, .95, .2, .85, .35, .25];
        const tiempos = [0.0, .12, .26, .40, .55, .70, .85, 1.0];
        final p = (t % .8) / .8;
        var sy = .25;
        for (var i = 0; i < tiempos.length - 1; i++) {
          if (p >= tiempos[i] && p <= tiempos[i + 1]) {
            sy = ui.lerpDouble(pasos[i], pasos[i + 1], (p - tiempos[i]) / (tiempos[i + 1] - tiempos[i]))!;
          }
        }
        canvas.save();
        canvas.translate(_boca.dx, _boca.dy);
        canvas.scale(1, sy);
        canvas.translate(-_boca.dx, -_boca.dy);
        capa('boca-abierta');
        canvas.restore();
      case 'grande':
        capa('boca-grande');
      case 'triste':
        capa('boca-triste');
      case 'sorpresa':
        capa('boca-sorpresa');
      case 'hmm':
        capa('boca-hmm');
      default:
        capa('sonrisa');
    }

    canvas.restore(); // cabeza
    canvas.restore(); // lienzo

    // ---------- Dormida: "zzz" que suben junto a su cabeza ----------
    if (a.dormida) _zzz(canvas, size, t - a.inicioDormida, escala * 640);
  }

  void _zzz(Canvas canvas, Size size, double t, double ancho) {
    final em = math.max(13.0, ancho * .11);
    final caja = Rect.fromLTWH((size.width - ancho) / 2 - ancho * .06, -size.height * .04, em * 4.5, em * 5.5);
    const letras = ['z', 'z', 'Z'];
    const tamanos = [1.0, 1.35, 1.8];
    for (var i = 0; i < 3; i++) {
      final p = ((t - i) % 3) / 3;
      if (t - i < 0) continue;
      final op = p < .15 ? p / .15 : (p < .7 ? 1 - .1 * (p - .15) / .55 : .9 * (1 - (p - .7) / .3));
      final tp = TextPainter(
        text: TextSpan(
          text: letras[i],
          style: TextStyle(
            fontSize: em * tamanos[i],
            fontWeight: FontWeight.w900,
            color: (oscuro ? const Color(0xFFFFFFFF) : const Color(0xFF7C5CD6)).withValues(alpha: op.clamp(0.0, 1.0)),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      canvas.save();
      canvas.translate(caja.right - tp.width - 2.6 * em * p, caja.bottom - tp.height - 4.6 * em * p);
      canvas.rotate(_rad(10 - 24 * p));
      final s = .6 + .55 * p;
      canvas.scale(s);
      tp.paint(canvas, Offset.zero);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(PintorTany old) => old.a != a || old.oscuro != oscuro;
}
