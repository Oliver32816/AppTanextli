// Estados, movimientos y rutinas de Tany: los mismos de la web
// (components/MascotaAnimada.jsx, components/Mascota.css y data/mascotaAnimaciones.js).
// Todas las medidas están en píxeles del lienzo original de 640 × 877.

// ---------- Postura y vaivén de cada estado ----------
// brazo (b): base = hacia dónde apunta · amp = cuánto se mueve · dur = velocidad
// mano (w):  giro en la muñeca · cola (c) · cabeza (h): rot/y = postura, amp/bob/dur = vaivén
// orejas (o): oi/od = postura, amp/dur = vaivén · cejas: rot y y (negativo = suben)
class EstadoTany {
  const EstadoTany({
    this.boca = 'sonrisa',
    this.ojos = 'abiertos',
    this.mirada = const [0, 0],
    this.vivo = false,
    this.cuerpo = 'respirar',
    this.bBase = 0, this.bAmp = 0, this.bDur = 3,
    this.wBase = 0, this.wAmp = 0,
    this.cBase = 0, this.cAmp = 0, this.cDur = 3,
    this.hAmp = 0, this.hBob = 0, this.hDur = 3, this.hRot = 0, this.hY = 0,
    this.oAmp = 0, this.oDur = 3, this.oiRot = 0, this.odRot = 0,
    this.ciRot = 0, this.ciY = 0, this.cdRot = 0, this.cdY = 0,
  });

  final String boca; // sonrisa | hablando | grande | triste | sorpresa | hmm
  final String ojos; // abiertos | felices | cerrados
  final List<double> mirada; // hacia dónde miran las pupilas [x, y]
  final bool vivo; // mira a los lados y mueve una oreja por su cuenta
  final String cuerpo; // movimiento de todo el cuerpo (ver movimientosCuerpo)
  final double bBase, bAmp, bDur, wBase, wAmp, cBase, cAmp, cDur;
  final double hAmp, hBob, hDur, hRot, hY, oAmp, oDur, oiRot, odRot, ciRot, ciY, cdRot, cdY;
}

const Map<String, EstadoTany> estadosTany = {
  'reposo': EstadoTany(
    vivo: true,
    bBase: -86, bAmp: 3, bDur: 3.2, wBase: 6, wAmp: 2, cBase: 4, cAmp: 6, cDur: 2.6,
    hAmp: 1.2, hBob: -2, hDur: 3.2, oAmp: 1.5, oDur: 3.6,
  ),
  'saludando': EstadoTany(
    bBase: -6, bAmp: 17, bDur: .55, wBase: 0, wAmp: 11, cBase: 5, cAmp: 12, cDur: .7,
    hRot: 3, hY: -3, hAmp: 3, hBob: -2, hDur: .55, oAmp: 3, oDur: 1.1, ciY: -3, cdY: -3,
  ),
  'hablando': EstadoTany(
    boca: 'hablando', vivo: true,
    bBase: -52, bAmp: 12, bDur: 1.3, wBase: 4, wAmp: 6, cBase: 4, cAmp: 7, cDur: 1.4,
    hAmp: 1.8, hBob: -2, hDur: .5, oAmp: 2, oDur: 1.6, ciY: -2, cdY: -2,
  ),
  'escuchando': EstadoTany(
    vivo: true,
    bBase: -80, bAmp: 2, bDur: 3, wBase: 5, wAmp: 2, cBase: -4, cAmp: 4, cDur: 2,
    hRot: -6, hY: -2, hAmp: .8, hBob: 0, hDur: 3, oAmp: 1, oDur: 3, oiRot: 6, odRot: -6, ciY: -6, cdY: -6,
  ),
  'pensando': EstadoTany(
    boca: 'hmm', mirada: [-7, -3],
    bBase: 12, bAmp: 2, bDur: 2.5, wBase: 8, wAmp: 3, cBase: 0, cAmp: 3, cDur: 2,
    hRot: 6, hY: -3, hAmp: 1, hBob: -1, hDur: 2.4, oAmp: 1.5, oDur: 2.6, oiRot: 8, odRot: -2,
    ciRot: -8, ciY: -9, cdRot: -6, cdY: 2,
  ),
  'feliz': EstadoTany(
    ojos: 'felices',
    bBase: -6, bAmp: 10, bDur: .9, wBase: 0, wAmp: 8, cBase: 6, cAmp: 12, cDur: .6,
    hRot: 4, hY: -3, hAmp: 2, hBob: -3, hDur: 1.2, oAmp: 3, oDur: .9, ciY: -5, cdY: -5,
  ),
  'celebrando': EstadoTany(
    boca: 'grande', ojos: 'felices', cuerpo: 'saltar',
    bBase: -4, bAmp: 14, bDur: .35, wBase: 0, wAmp: 12, cBase: 6, cAmp: 16, cDur: .35,
    hY: -4, hAmp: 4, hBob: -4, hDur: .5, oAmp: 7, oDur: .35, ciY: -7, cdY: -7,
  ),
  'triste': EstadoTany(
    boca: 'triste', mirada: [-2, 6], cuerpo: 'decaer',
    bBase: -88, bAmp: 1.5, bDur: 3, wBase: 10, wAmp: 1, cBase: 22, cAmp: 1, cDur: 3,
    hRot: 3, hY: 8, hAmp: .8, hBob: 0, hDur: 3.5, oAmp: .8, oDur: 3.5, oiRot: -14, odRot: 14,
    ciRot: -16, ciY: -3, cdRot: 16, cdY: -3,
  ),
  'sorprendida': EstadoTany(
    boca: 'sorpresa', mirada: [0, -3], cuerpo: 'brinco',
    bBase: 8, bAmp: 3, bDur: 1.2, wBase: 0, wAmp: 3, cBase: -8, cAmp: 8, cDur: .5,
    hY: -5, hAmp: 0, hBob: 0, hDur: 3, oAmp: .8, oDur: 1.2, oiRot: 8, odRot: -8, ciY: -11, cdY: -11,
  ),
  'error': EstadoTany(
    boca: 'triste', mirada: [-4, 5], cuerpo: 'temblar',
    bBase: -72, bAmp: 5, bDur: .2, wBase: 8, wAmp: 4, cBase: 14, cAmp: 3, cDur: .3,
    hRot: 2, hY: 4, hAmp: 2, hBob: 0, hDur: .2, oAmp: 2, oDur: .2, oiRot: -10, odRot: 10,
    ciRot: -14, ciY: -2, cdRot: 14, cdY: -2,
  ),
  'bailando': EstadoTany(
    boca: 'grande', ojos: 'felices', cuerpo: 'bailar',
    bBase: -4, bAmp: 18, bDur: .6, wBase: 0, wAmp: 12, cBase: 6, cAmp: 20, cDur: .3,
    hY: -2, hAmp: 5, hBob: -4, hDur: .6, oAmp: 9, oDur: .3, ciY: -6, cdY: -6,
  ),
  'pirueta': EstadoTany(
    boca: 'grande', ojos: 'felices', cuerpo: 'pirueta',
    bBase: -10, bAmp: 10, bDur: .5, wBase: 0, wAmp: 10, cBase: 8, cAmp: 18, cDur: .3,
    hY: -4, hAmp: 3, hBob: -3, hDur: .5, oAmp: 6, oDur: .3, ciY: -7, cdY: -7,
  ),
  'emocionada': EstadoTany(
    boca: 'grande', mirada: [0, -2], cuerpo: 'rebote',
    bBase: -2, bAmp: 20, bDur: .3, wBase: 0, wAmp: 12, cBase: 6, cAmp: 20, cDur: .25,
    hY: -3, hAmp: 3, hBob: -3, hDur: .25, oAmp: 8, oDur: .25, ciY: -8, cdY: -8,
  ),
  'agradecida': EstadoTany(
    ojos: 'felices', cuerpo: 'asentir',
    bBase: -84, bAmp: 2, bDur: 3, wBase: 6, wAmp: 2, cBase: 6, cAmp: 3, cDur: 2.4,
    hRot: 4, hY: 7, hAmp: 1, hBob: 1, hDur: 2.2, oAmp: 1, oDur: 2.2, oiRot: -5, odRot: 5, ciY: -2, cdY: -2,
  ),
  'curiosa': EstadoTany(
    mirada: [-8, -1], vivo: true, cuerpo: 'asomar',
    bBase: -48, bAmp: 6, bDur: 2.2, wBase: 8, wAmp: 3, cBase: -6, cAmp: 8, cDur: 1.8,
    hRot: -7, hY: -2, hAmp: 1, hBob: 0, hDur: 2.4, oAmp: 2, oDur: 1.4, oiRot: 8, odRot: -8,
    ciRot: -6, ciY: -9, cdY: -4,
  ),
  'timida': EstadoTany(
    mirada: [-8, 5], cuerpo: 'balanceo',
    bBase: -86, bAmp: 1.5, bDur: 3.4, wBase: 10, wAmp: 1, cBase: 18, cAmp: 2, cDur: 3,
    hRot: -5, hY: 8, hAmp: .8, hBob: 0, hDur: 3.4, oAmp: .8, oDur: 3.4, oiRot: -10, odRot: 10,
    ciRot: -10, ciY: -2, cdRot: 10, cdY: -2,
  ),
  'orgullosa': EstadoTany(
    mirada: [3, -3], cuerpo: 'inflar',
    bBase: -50, bAmp: 3, bDur: 2.6, wBase: 6, wAmp: 2, cBase: -8, cAmp: 6, cDur: 2.2,
    hY: -6, hAmp: .6, hBob: 0, hDur: 2.8, oAmp: 1.5, oDur: 2.8, oiRot: 4, odRot: -4, ciY: -5, cdY: -5,
  ),
  'sonolienta': EstadoTany(
    ojos: 'cerrados', cuerpo: 'respiroLento',
    bBase: -86, bAmp: 1, bDur: 5, wBase: 8, wAmp: 1, cBase: 16, cAmp: 1.5, cDur: 5,
    hRot: 4, hY: 8, hAmp: 1.5, hBob: 2, hDur: 5, oAmp: .6, oDur: 5, oiRot: -10, odRot: 10,
    ciRot: -10, ciY: 2, cdRot: 10, cdY: 2,
  ),
};

// Miradas "al azar" cuando está viva
const miradasAlAzar = [[-8.0, 0.0], [-5.0, -2.0], [3.0, 0.0], [0.0, 3.0], [-6.0, 3.0], [2.0, -2.0]];

// ---------- Movimientos de todo el cuerpo (keyframes) ----------
class Cuadro {
  const Cuadro(this.t, {this.x = 0, this.y = 0, this.rot = 0, this.sx = 1, this.sy = 1, this.op = 1});
  final double t; // 0..1
  final double x, y, rot, sx, sy, op;
}

class Movimiento {
  const Movimiento(this.dur, this.cuadros, {this.veces = 0, this.mantener = false});
  final double dur; // segundos
  final List<Cuadro> cuadros;
  final int veces; // 0 = sin fin
  final bool mantener; // se queda en el último cuadro (animation-fill-mode: forwards)
}

const Cuadro _id0 = Cuadro(0);
const Cuadro _id1 = Cuadro(1);

const Map<String, Movimiento> movimientosCuerpo = {
  'respirar': Movimiento(3.4, [_id0, Cuadro(.5, sx: 1.006, sy: 1.014), _id1]),
  'saltar': Movimiento(1, [
    _id0, Cuadro(.15, sx: 1.04, sy: .95), Cuadro(.40, y: -16, rot: -2, sx: .98, sy: 1.03),
    Cuadro(.60, y: -18, rot: 2, sx: .98, sy: 1.02), Cuadro(.85, sx: 1.03, sy: .96), _id1,
  ]),
  'decaer': Movimiento(.8, [_id0, Cuadro(1, y: 6, sx: 1.01, sy: .965)], veces: 1, mantener: true),
  'brinco': Movimiento(.7, [
    _id0, Cuadro(.30, y: -8, sx: .98, sy: 1.03), Cuadro(.55, sx: 1.03, sy: .96), Cuadro(.75, y: -2), _id1,
  ], veces: 1),
  'temblar': Movimiento(.55, [
    _id0, Cuadro(.15, x: -9), Cuadro(.30, x: 9), Cuadro(.45, x: -7), Cuadro(.60, x: 7),
    Cuadro(.75, x: -4), Cuadro(.90, x: 3), _id1,
  ], veces: 3),
  'bailar': Movimiento(1.2, [
    _id0, Cuadro(.12, x: -8, rot: -4, sx: 1.03, sy: .97), Cuadro(.25, x: -10, y: -3, rot: -5, sx: .99, sy: 1.03),
    Cuadro(.50, sx: 1.03, sy: .97), Cuadro(.62, x: 8, rot: 4, sx: 1.03, sy: .97),
    Cuadro(.75, x: 10, y: -3, rot: 5, sx: .99, sy: 1.03), _id1,
  ]),
  'pirueta': Movimiento(1.8, [
    _id0, Cuadro(.15, x: -6, y: -5, rot: -7, sx: 1.02, sy: .98), Cuadro(.30, x: 6, y: -2, rot: 7, sx: 1.02, sy: .98),
    Cuadro(.45, x: -6, y: -5, rot: -7, sx: 1.02, sy: .98), Cuadro(.60, x: 6, y: -2, rot: 7, sx: 1.02, sy: .98),
    Cuadro(.75, sx: 1.03, sy: .96), _id1,
  ]),
  'rebote': Movimiento(.5, [
    _id0, Cuadro(.20, sx: 1.04, sy: .95), Cuadro(.50, y: -8, sx: .98, sy: 1.03), Cuadro(.80, sx: 1.03, sy: .96), _id1,
  ]),
  'asentir': Movimiento(2.2, [_id0, Cuadro(.5, y: 3, rot: 4, sy: .985), _id1]),
  'asomar': Movimiento(3.2, [
    Cuadro(0, x: -6, rot: -3, sx: 1.02, sy: 1.02), Cuadro(.5, x: 6, rot: 3, sx: 1.04, sy: 1.04),
    Cuadro(1, x: -6, rot: -3, sx: 1.02, sy: 1.02),
  ]),
  'balanceo': Movimiento(3.2, [Cuadro(0, x: -3, rot: -2), Cuadro(.5, x: 3, rot: 2), Cuadro(1, x: -3, rot: -2)]),
  'inflar': Movimiento(2.8, [_id0, Cuadro(.5, y: -3, sx: 1.03, sy: 1.03), _id1]),
  'respiroLento': Movimiento(5, [_id0, Cuadro(.5, y: 3, sx: 1.015, sy: 1.03), _id1]),
};

// ---------- Entradas: cómo aparece al abrirse la pantalla ----------
const Map<String, Movimiento> entradasTany = {
  'rebote': Movimiento(1, [
    Cuadro(0, y: -40, op: 0), Cuadro(.45, sx: 1.05, sy: .93), Cuadro(.65, y: -7, sx: .98, sy: 1.03),
    Cuadro(.82, sx: 1.02, sy: .98), _id1,
  ], veces: 1),
  'deslizar': Movimiento(.8, [Cuadro(0, x: 140, op: 0), _id1], veces: 1),
  'asomar': Movimiento(.9, [Cuadro(0, y: 140, op: 0), Cuadro(.6, y: -12), _id1], veces: 1),
  'zoom': Movimiento(.7, [Cuadro(0, sx: .3, sy: .3, op: 0), Cuadro(.7, sx: 1.08, sy: 1.08), _id1], veces: 1),
  'aparecer': Movimiento(.8, [Cuadro(0, op: 0), _id1], veces: 1),
};

// ---------- Animaciones con nombre (data/mascotaAnimaciones.js) ----------
// Un estado puede tener variantes: cada vez elige una distinta (sin repetir la anterior)
const Map<String, List<String>> animacionesTany = {
  'reposo': ['reposo'],
  'saludo': ['saludando'],
  'feliz': ['feliz', 'agradecida', 'orgullosa', 'emocionada', 'bailando'],
  'celebra': ['celebrando', 'bailando', 'pirueta', 'emocionada'],
  'animo': ['triste', 'timida', 'pensando'],
  'habla': ['hablando'],
  'escucha': ['escuchando'],
  'piensa': ['pensando'],
  'sorpresa': ['sorprendida'],
  'error': ['error', 'triste', 'timida'],
  'baila': ['bailando'],
};

// ---------- Rutinas: la mascota cambia de estado sola, en bucle ----------
const Map<String, List<(String, int)>> rutinasTany = {
  'menu': [('saludo', 3500), ('habla', 3000), ('curiosa', 4000), ('reposo', 6000), ('orgullosa', 3500), ('reposo', 7000)],
  'categoria': [('emocionada', 2500), ('escucha', 4500), ('piensa', 3000), ('baila', 2500), ('reposo', 5000)],
  'acerca': [('orgullosa', 4000), ('feliz', 3000), ('pirueta', 2500), ('reposo', 5000), ('saludo', 3000)],
  'noEncontrada': [('timida', 4000), ('sorpresa', 2200), ('curiosa', 3500), ('piensa', 3500), ('animo', 3500)],
  'perfil': [('saludo', 3000), ('agradecida', 4000), ('reposo', 6000), ('curiosa', 3500), ('reposo', 5000)],
  'configuracion': [('piensa', 4500), ('curiosa', 3500), ('reposo', 5000), ('habla', 3000), ('reposo', 6000)],
  'leccion': [('escucha', 6000), ('habla', 3500), ('piensa', 4000), ('emocionada', 2500), ('reposo', 5000)],
  'exito': [('pirueta', 2500), ('baila', 3500), ('agradecida', 3000), ('orgullosa', 3000)],
  'espera': [('sonolienta', 6000), ('curiosa', 3000), ('reposo', 3000)],
  'familia': [('saludo', 3000), ('agradecida', 3500), ('reposo', 5000), ('timida', 3000), ('feliz', 3000)],
  'colores': [('curiosa', 4000), ('sorpresa', 2000), ('reposo', 4500), ('emocionada', 2500), ('piensa', 3500)],
  'numeros': [('piensa', 3500), ('escucha', 4000), ('reposo', 4000), ('orgullosa', 3000), ('habla', 3000)],
  'frases': [('habla', 3500), ('escucha', 3500), ('agradecida', 2500), ('reposo', 4500)],
};

// Cómo aparece la mascota en cada categoría
const Map<String, String> entradaPorCategoria = {
  'familia': 'deslizar',
  'colores': 'zoom',
  'numeros': 'asomar',
  'frases': 'aparecer',
};

final Map<String, String> _ultimaVariante = {};

// "feliz" → una de sus variantes; "curiosa" → curiosa; desconocido → reposo
String resolverEstadoTany(String nombre) {
  final variantes = animacionesTany[nombre];
  if (variantes == null) return estadosTany.containsKey(nombre) ? nombre : 'reposo';
  if (variantes.length == 1) return variantes.first;
  final opciones = variantes.where((v) => v != _ultimaVariante[nombre]).toList()..shuffle();
  _ultimaVariante[nombre] = opciones.first;
  return opciones.first;
}
