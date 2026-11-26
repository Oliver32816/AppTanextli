// Funciones de apoyo de la lección (las mismas de pages/Leccion.jsx de la web).
import 'dart:math' as math;

import '../../servicios/contenido.dart';

final _azar = math.Random();

T elegirAlAzar<T>(List<T> lista) => lista[_azar.nextInt(lista.length)];

List<T> mezclar<T>(Iterable<T> lista) => [...lista]..shuffle(_azar);

const _sinAcento = {
  'á': 'a', 'à': 'a', 'ä': 'a', 'â': 'a', 'é': 'e', 'è': 'e', 'ë': 'e', 'ê': 'e',
  'í': 'i', 'ì': 'i', 'ï': 'i', 'î': 'i', 'ó': 'o', 'ò': 'o', 'ö': 'o', 'ô': 'o',
  'ú': 'u', 'ù': 'u', 'ü': 'u', 'û': 'u', 'ñ': 'n',
};

// Quita mayúsculas, acentos, signos y espacios de más para comparar lo que escribe el usuario
String normalizar(String texto) {
  final b = StringBuffer();
  for (final c in texto.trim().toLowerCase().split('')) {
    b.write(_sinAcento[c] ?? c);
  }
  return b
      .toString()
      .replaceAll(RegExp(r"['’‘ʼ]"), '')
      .replaceAll(RegExp(r'[¿?¡!.,;:"“”()\-–]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

// Una palabra de una frase, con los signos que lleva antes y después (para que no den pistas)
class Parte {
  const Parte(this.antes, this.texto, this.despues);
  final String antes;
  final String texto;
  final String despues;
}

final _token = RegExp(r'^([¿¡"“(]*)(.*?)([?!.,;:"”)]*)$');

List<Parte> palabrasDeFrase(String frase) => [
      for (final t in frase.trim().split(RegExp(r'\s+')))
        if (_token.firstMatch(t) case final m?) Parte(m.group(1) ?? '', m.group(2) ?? '', m.group(3) ?? ''),
    ];

String campoDe(Palabra p, String campo) => campo == 'espanol' ? p.espanol : p.nahuatl;

// "Completa la frase": tapa la palabra que menos se repite y busca 3 opciones equivocadas
({List<Parte> partes, int hueco, List<String> opciones}) armarHueco(
  Palabra p,
  List<Palabra> palabras,
  List<Palabra> todas, {
  String campo = 'nahuatl',
}) {
  final partes = palabrasDeFrase(campoDe(p, campo));
  final frecuencia = <String, int>{};
  for (final q in palabras) {
    for (final k in palabrasDeFrase(campoDe(q, campo)).map((x) => normalizar(x.texto)).toSet()) {
      frecuencia[k] = (frecuencia[k] ?? 0) + 1;
    }
  }
  final candidatos = [for (var i = 0; i < partes.length; i++) if (partes[i].texto.isNotEmpty) i];
  int frec(int i) => frecuencia[normalizar(partes[i].texto)] ?? 1;
  final minimo = candidatos.map(frec).reduce(math.min);
  final hueco = elegirAlAzar(candidatos.where((i) => frec(i) == minimo).toList());
  final correcta = partes[hueco].texto;

  // Opciones equivocadas: palabras de otras frases que no aparezcan en esta (una por frase)
  final enLaFrase = partes.map((x) => normalizar(x.texto)).toSet();
  final vistos = <String>{};
  final distractores = <String>[];
  for (final q in [...mezclar(palabras), ...mezclar(todas)]) {
    if (q.nahuatl.startsWith('(falta)')) continue;
    for (final x in mezclar(palabrasDeFrase(campoDe(q, campo)))) {
      final k = normalizar(x.texto);
      if (x.texto.isEmpty || enLaFrase.contains(k) || vistos.contains(k)) continue;
      vistos.add(k);
      distractores.add(x.texto);
      break;
    }
    if (distractores.length == 3) break;
  }
  return (partes: partes, hueco: hueco, opciones: mezclar([correcta, ...distractores]));
}

const _numerosEnEspanol = [
  'uno', 'dos', 'tres', 'cuatro', 'cinco', 'seis', 'siete', 'ocho', 'nueve', 'diez',
  'once', 'doce', 'trece', 'catorce', 'quince', 'dieciseis', 'diecisiete', 'dieciocho', 'diecinueve', 'veinte',
];

// El número (1 a 20) de una palabra, o null si no es un número
int? numeralDe(Palabra p) {
  final i = _numerosEnEspanol.indexOf(normalizar(p.espanol));
  return i == -1 ? null : i + 1;
}

// 3 opciones equivocadas distintas (que no repitan el texto que va en los botones)
List<Palabra> elegirDistractores(Palabra p, List<Palabra> palabras, List<Palabra> todas, String campo) {
  final vistos = {campoDe(p, campo)};
  final elegidas = <Palabra>[];
  for (final q in [...mezclar(palabras), ...mezclar(todas)]) {
    if (elegidas.length == 3) break;
    if (q.nahuatl == p.nahuatl) continue; // misma palabra en náhuatl: también sería correcta
    if (!vistos.add(campoDe(q, campo))) continue;
    elegidas.add(q);
  }
  return elegidas;
}

// Colores para el repaso: primero los que aún no han salido
List<Palabra> elegirColores(List<Palabra> palabras, int cantidad, Set<String> usados) {
  final elegidos = mezclar(palabras.where((p) => !usados.contains(p.nahuatl))).take(cantidad).toList();
  if (elegidos.length < cantidad) {
    elegidos.addAll(mezclar(palabras.where((p) => !elegidos.contains(p))).take(cantidad - elegidos.length));
  }
  usados.addAll(elegidos.map((p) => p.nahuatl));
  return mezclar(elegidos);
}

class Ficha {
  const Ficha(this.id, this.texto);
  final String id;
  final String texto;
}

// Arma el número: fichas con las piezas del número en náhuatl + 3 piezas de otros números
({List<Ficha> fichas, List<String> solucion}) armarNumero(Palabra p, List<Palabra> palabras, List<Palabra> todas) {
  final piezas = p.nahuatl.trim().split(RegExp(r'\s+'));
  final enNumero = piezas.map(normalizar).toSet();
  final vistas = <String>{};
  final equivocadas = <String>[];
  for (final q in [...mezclar(palabras), ...mezclar(todas)]) {
    for (final t in q.nahuatl.trim().split(RegExp(r'\s+'))) {
      final k = normalizar(t);
      if (enNumero.contains(k) || !vistas.add(k)) continue;
      equivocadas.add(t);
    }
    if (equivocadas.length >= 3) break;
  }
  final fichas = [
    for (var i = 0; i < piezas.length; i++) Ficha('n$i', piezas[i]),
    for (var i = 0; i < math.min(3, equivocadas.length); i++) Ficha('x$i', equivocadas[i]),
  ];
  return (fichas: mezclar(fichas), solucion: piezas);
}

// Mezcla los números para que ninguno quede junto a su anterior o siguiente (7 y 8, 12 y 13…)
List<Palabra> mezclarSinConsecutivos(List<Palabra> lista) {
  var ultima = mezclar(lista);
  for (var intento = 0; intento < 300; intento++) {
    final prueba = mezclar(lista);
    var bien = true;
    for (var i = 1; i < prueba.length; i++) {
      if (((numeralDe(prueba[i]) ?? 0) - (numeralDe(prueba[i - 1]) ?? 0)).abs() == 1) {
        bien = false;
        break;
      }
    }
    if (bien) return prueba;
    ultima = prueba;
  }
  return ultima;
}

// "1-10" → solo los números del 1 al 10, revueltos
List<Palabra> palabrasDelRango(List<Palabra> palabras, String rango) {
  final partes = rango.split('-').map(int.parse).toList();
  return mezclarSinConsecutivos(palabras.where((p) {
    final n = numeralDe(p);
    return n != null && n >= partes[0] && n <= partes[1];
  }).toList());
}
