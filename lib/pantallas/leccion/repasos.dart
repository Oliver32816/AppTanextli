// Preguntas de los repasos generales de Familia y de Frases
// (iguales a data/repasoFamilia.js y data/repasoFrases.js de la web).
import 'dart:math' as math;

import '../../servicios/contenido.dart';
import 'fases.dart';
import 'utilidades.dart';

final _azar = math.Random();

Palabra _palabra(String nahuatl, String espanol, {String? audio}) =>
    Palabra.desdeJson({'nahuatl': nahuatl, 'espanol': espanol, 'audio': audio});

// ======================= Repaso de Familia =======================

// Parejas masculino / femenino (en español, como están en las lecciones)
const _parejas = [
  ['Padre', 'Madre'], ['Abuelo', 'Abuela'], ['Tío', 'Tía'], ['Primo', 'Prima'],
  ['Hermano', 'Hermana'], ['Nieto', 'Nieta'], ['Sobrino', 'Sobrina'], ['Cuñado', 'Cuñada'],
  ['Suegro', 'Suegra'], ['Señor', 'Señora'], ['Niño', 'Niña'], ['Hombre', 'Mujer'],
];

List<String> _piezas(Palabra p) => p.nahuatl.trim().split(RegExp(r'\s+'));

List<(Palabra, Palabra)> _parejasDe(List<Palabra> palabras) {
  Palabra? buscar(String espanol) =>
      palabras.where((p) => normalizar(p.espanol) == normalizar(espanol)).firstOrNull;
  return [
    for (final par in _parejas)
      if (buscar(par[0]) case final a?)
        if (buscar(par[1]) case final b?) (a, b),
  ];
}

List<Fase> armarPreguntasFamilia(
  String tipo,
  List<Palabra> palabras, {
  required String actividad,
  required int numero,
  required int de,
  int cantidad = 10,
}) {
  if (tipo == 'parejaFamilia') {
    // ¿Cuál es su pareja? Una pregunta por pareja (sin repetir), con 4 opciones en náhuatl
    return [
      for (final (a, b) in mezclar(_parejasDe(palabras)).take(cantidad))
        () {
          final (p, pareja) = _azar.nextBool() ? (a, b) : (b, a);
          final vistos = {normalizar(p.nahuatl), normalizar(pareja.nahuatl)};
          final equivocadas = <String>[];
          for (final q in mezclar(palabras)) {
            if (!vistos.add(normalizar(q.nahuatl))) continue;
            equivocadas.add(q.nahuatl);
            if (equivocadas.length == 3) break;
          }
          return Fase(
            tipo: 'pareja',
            actividad: actividad,
            palabra: p,
            pareja: pareja,
            opcionesTexto: mezclar([pareja.nahuatl, ...equivocadas]),
            numero: numero,
            de: de,
          );
        }(),
    ];
  }

  if (tipo == 'dictadoFamilia') {
    // Escucha y arma: solo palabras de 2 o más partes (Noikniuj tagat…), con fichas
    final compuestas = palabras.where((p) => p.audio != null && _piezas(p).length >= 2);
    return [
      for (final p in mezclar(compuestas).take(cantidad))
        () {
          final piezas = _piezas(p);
          final vistos = piezas.map(normalizar).toSet();
          final equivocadas = <String>[];
          for (final q in mezclar(palabras)) {
            for (final t in _piezas(q)) {
              if (vistos.add(normalizar(t))) equivocadas.add(t);
            }
            if (equivocadas.length >= 3) break;
          }
          return Fase(
            tipo: 'armar',
            actividad: actividad,
            palabra: p,
            modo: 'dictado',
            audios: [p.audio!],
            solucion: piezas,
            fichas: mezclar([
              for (var i = 0; i < piezas.length; i++) Ficha('n$i', piezas[i]),
              for (var i = 0; i < math.min(3, equivocadas.length); i++) Ficha('x$i', equivocadas[i]),
            ]),
            numero: numero,
            de: de,
          );
        }(),
    ];
  }

  // Verdadero o falso: la mitad de las afirmaciones son ciertas y la otra mitad no
  final suPareja = <Palabra, Palabra>{};
  for (final (a, b) in _parejasDe(palabras)) {
    suPareja[a] = b;
    suPareja[b] = a;
  }
  final elegidas = mezclar(palabras).take(cantidad).toList();
  final verdades = mezclar([for (var i = 0; i < elegidas.length; i++) i.isEven]);
  return [
    for (var i = 0; i < elegidas.length; i++)
      () {
        final p = elegidas[i];
        var mostrada = p;
        if (!verdades[i]) {
          final otras = palabras
              .where((q) => normalizar(q.espanol) != normalizar(p.espanol) && normalizar(q.nahuatl) != normalizar(p.nahuatl))
              .toList();
          // A veces la falsa usa a su pareja (Tatatsin = Abuela), que es la más engañosa
          final par = suPareja[p];
          mostrada = par != null && _azar.nextBool() ? par : elegirAlAzar(otras);
        }
        return Fase(
          tipo: 'verdaderoFalso',
          actividad: actividad,
          palabra: p,
          afirmacion: mostrada.espanol,
          esVerdad: verdades[i],
          numero: numero,
          de: de,
        );
      }(),
  ];
}

// ======================= Repaso de Frases =======================

const _nombres = ['Ana', 'Luis', 'Marcos', 'Lucía', 'Pedro', 'Sofía', 'Diego', 'Carla'];

bool _terminaEnSigno(String t) => RegExp(r'[?!.]$').hasMatch(t);

class _ParteCombo {
  const _ParteCombo(this.nahuatl, this.espanol, this.audio, this.esNombre);
  final String nahuatl;
  final String espanol;
  final String? audio;
  final bool esNombre;
}

class _Combo {
  _Combo(this.espanol, this.nahuatl, this.partes, this.nombre);
  final String espanol;
  final String nahuatl;
  final List<_ParteCombo> partes;
  final String nombre;
  List<String> get audios => [for (final p in partes) if (p.audio != null) p.audio!];
}

// Une las frases con coma (o espacio si la anterior ya cierra con ? ! .). Antes del nombre no lleva coma.
String _unir(List<_ParteCombo> partes, bool enEspanol) {
  var acc = '';
  for (var i = 0; i < partes.length; i++) {
    final texto = enEspanol ? partes[i].espanol : partes[i].nahuatl;
    if (i == 0) {
      acc = texto;
    } else {
      acc += (_terminaEnSigno(acc) || partes[i].esNombre ? ' ' : ', ') + texto;
    }
  }
  return acc;
}

_Combo _armarCombo(Map<String, dynamic> def, List<Palabra> individuales) {
  final nombre = elegirAlAzar(_nombres);
  final partes = [
    for (final p in (def['partes'] as List).cast<String>())
      if (p == '{nombre}')
        _ParteCombo(nombre, nombre, null, true)
      else
        () {
          final f = individuales.firstWhere((x) => x.espanol == p);
          return _ParteCombo(f.nahuatl, f.espanol, f.audio, false);
        }(),
  ];
  final espanol = ((def['espanol'] as String?) ?? _unir(partes, true)).replaceAll('{nombre}', nombre);
  return _Combo(espanol, _unir(partes, false), partes, nombre);
}

// Palabras sueltas de una frase en español, en minúsculas (el nombre conserva su mayúscula)
List<String> _palabrasEs(String texto, String nombre) => [
      for (final t in texto.split(RegExp(r'\s+')))
        if (t.replaceAll(RegExp(r'[¿?¡!.,;:"“”()]'), '') case final limpio when limpio.isNotEmpty)
          limpio == nombre ? limpio : limpio.toLowerCase(),
    ];

// Frases en náhuatl de relleno: que no estén en la combinación ni se repitan
List<String> _rellenoFrases(_Combo combo, List<Palabra> individuales, [int cuantos = 3]) {
  final enCombo = combo.partes.map((p) => normalizar(p.nahuatl)).toSet();
  final vistos = <String>{};
  final salida = <String>[];
  for (final x in mezclar(individuales)) {
    final k = normalizar(x.nahuatl);
    if (enCombo.contains(k) || !vistos.add(k)) continue;
    salida.add(x.nahuatl);
    if (salida.length == cuantos) break;
  }
  return salida;
}

// Palabras en español de relleno: una por frase, que no estén en la respuesta
List<String> _rellenoPalabras(List<String> solucion, List<Palabra> individuales, [int cuantos = 3]) {
  final enSolucion = solucion.map(normalizar).toSet();
  final vistos = <String>{};
  final salida = <String>[];
  for (final x in mezclar(individuales)) {
    for (final t in mezclar(_palabrasEs(x.espanol, ''))) {
      final k = normalizar(t);
      if (k.isEmpty || enSolucion.contains(k) || vistos.contains(k)) continue;
      vistos.add(k);
      salida.add(t);
      break;
    }
    if (salida.length == cuantos) break;
  }
  return salida;
}

List<Ficha> _comoFichas(List<String> textos) {
  final m = mezclar(textos);
  return [for (var i = 0; i < m.length; i++) Ficha('f$i', m[i])];
}

// Una frase de una lección (Conversación, Expresiones…): suena el náhuatl y se arma la traducción
Fase preguntaEscuchaFrase(Palabra p, List<Palabra> individuales,
    {required String actividad, required int numero, required int de}) {
  final solucion = _palabrasEs(p.espanol, '');
  return Fase(
    tipo: 'armar',
    actividad: actividad,
    palabra: p,
    modo: 'escucha',
    audios: [if (p.audio != null) p.audio!],
    solucion: solucion,
    fichas: _comoFichas([...solucion, ..._rellenoPalabras(solucion, individuales)]),
    numero: numero,
    de: de,
  );
}

// Elige las combinaciones de una actividad: primero de 2 frases y luego de 3, procurando que
// entren frases de las 4 lecciones y que no se repitan entre actividades
List<Map<String, dynamic>> _elegirCombinaciones(List<Map<String, dynamic>> pool, int cantidad, Set<int> usados) {
  List<int> leccionesDe(Map<String, dynamic> c) => [for (final l in (c['lecciones'] as List? ?? const [])) (l as num).toInt()];
  int idDe(Map<String, dynamic> c) => (c['id'] as num).toInt();
  final dos = mezclar(pool.where((c) => (c['partes'] as List).length == 2));
  final tres = mezclar(pool.where((c) => (c['partes'] as List).length >= 3));
  final cubiertas = <int>{};
  final elegidas = <Map<String, dynamic>>[];

  void tomar(List<Map<String, dynamic>> lista, int cuantas) {
    final disponibles = [...lista.where((c) => !usados.contains(idDe(c))), ...lista.where((c) => usados.contains(idDe(c)))];
    for (var k = 0; k < cuantas && disponibles.isNotEmpty; k++) {
      var mejor = 0;
      var mejorNuevas = -1;
      for (var i = 0; i < disponibles.length; i++) {
        final nuevas = leccionesDe(disponibles[i]).where((l) => !cubiertas.contains(l)).length;
        if (nuevas > mejorNuevas) {
          mejorNuevas = nuevas;
          mejor = i;
        }
      }
      final c = disponibles.removeAt(mejor);
      cubiertas.addAll(leccionesDe(c));
      usados.add(idDe(c));
      elegidas.add(c);
    }
  }

  tomar(dos, math.min((cantidad * .4).round(), cantidad));
  tomar(tres, cantidad - elegidas.length);
  if (elegidas.length < cantidad) {
    tomar([...dos, ...tres].where((c) => !elegidas.contains(c)).toList(), cantidad - elegidas.length);
  }
  return elegidas;
}

List<Fase> armarPreguntasRepaso(
  String tipo,
  List<Palabra> individualesTodas,
  Set<int> usados,
  int cantidad, {
  required String actividad,
  required int numero,
  required int de,
}) {
  final individuales = individualesTodas.where((p) => !p.nahuatl.startsWith('(falta)')).toList();
  final combinaciones = [
    for (final cat in Contenido.lecciones.values)
      for (final l in cat.values)
        for (final c in (l['combinaciones'] as List? ?? const [])) Map<String, dynamic>.from(c as Map),
  ];
  // Solo combinaciones cuyas frases existan de verdad en las lecciones
  var pool = combinaciones
      .where((c) => (c['partes'] as List).cast<String>().every((p) => p == '{nombre}' || individuales.any((x) => x.espanol == p)))
      .toList();
  // En "escucha" se oyen los audios: sin nombres, porque el nombre no tiene audio
  if (tipo == 'escuchaArma') pool = pool.where((c) => c['tieneNombre'] != true).toList();

  return [
    for (final def in _elegirCombinaciones(pool, cantidad, usados))
      () {
        final combo = _armarCombo(def, individuales);
        final palabra = _palabra(combo.nahuatl, combo.espanol);
        if (tipo == 'escuchaArma') {
          final solucion = _palabrasEs(combo.espanol, combo.nombre);
          return Fase(
            tipo: 'armar',
            actividad: actividad,
            palabra: palabra,
            modo: 'escucha',
            audios: combo.audios,
            solucion: solucion,
            fichas: _comoFichas([...solucion, ..._rellenoPalabras(solucion, individuales)]),
            numero: numero,
            de: de,
          );
        }
        if (tipo == 'leeArma') {
          final solucion = [for (final p in combo.partes) p.nahuatl];
          return Fase(
            tipo: 'armar',
            actividad: actividad,
            palabra: palabra,
            modo: 'lee',
            solucion: solucion,
            fichas: _comoFichas([...solucion, ..._rellenoFrases(combo, individuales)]),
            numero: numero,
            de: de,
          );
        }
        // completaDialogo: falta una frase del diálogo en náhuatl
        final candidatos = [for (var i = 0; i < combo.partes.length; i++) if (!combo.partes[i].esNombre) i];
        final hueco = elegirAlAzar(candidatos);
        final ultimo = combo.partes.length - 1;
        final partes = [
          for (var i = 0; i < combo.partes.length; i++)
            Parte(
              '',
              combo.partes[i].nahuatl,
              i < ultimo && !_terminaEnSigno(combo.partes[i].nahuatl) && !combo.partes[i + 1].esNombre ? ',' : '',
            ),
        ];
        return Fase(
          tipo: 'completa',
          actividad: actividad,
          palabra: palabra,
          partes: partes,
          hueco: hueco,
          opcionesTexto: mezclar([partes[hueco].texto, ..._rellenoFrases(combo, individuales)]),
          numero: numero,
          de: de,
        );
      }(),
  ];
}
