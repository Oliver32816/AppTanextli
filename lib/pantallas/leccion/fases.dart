// Arma la lista de pasos de una lección en el orden de sus actividades
// (igual que construirFases de pages/Leccion.jsx).
import '../../servicios/contenido.dart';
import 'repasos.dart';
import 'utilidades.dart';

class Fase {
  Fase({
    required this.tipo,
    required this.actividad,
    this.palabra,
    this.palabras = const [],
    this.opciones = const [],
    this.opcionesTexto = const [],
    this.partes = const [],
    this.hueco = 0,
    this.fichas = const [],
    this.solucion = const [],
    this.audios = const [],
    this.audio,
    this.modo,
    this.pareja,
    this.afirmacion,
    this.esVerdad = false,
    this.numero = 0,
    this.de = 0,
  });

  // escuchar | unir | unirNumero | opcion | escuchaElige | leeElige | leeNahuatl |
  // completa | color | armaNumero | armar | pareja | verdaderoFalso | escritura
  final String tipo;
  final String actividad; // nombre de la actividad (para el título y el resumen)
  final Palabra? palabra;
  final List<Palabra> palabras; // "Une las parejas"
  final List<Palabra> opciones; // botones con palabras
  final List<String> opcionesTexto; // botones con texto ("Completa la frase")
  final List<Parte> partes;
  final int hueco;
  final List<Ficha> fichas; // "Arma el número"
  final List<String> solucion;
  final List<String> audios; // frases del repaso que unen varios audios seguidos
  final String? audio; // audio que suena en este paso (puede ser distinto al de la palabra)
  final String? modo; // completa: espanol | palabra · color: mira | escucha
  final Palabra? pareja; // ¿Cuál es su pareja? (abuelo → abuela)
  final String? afirmacion; // Verdadero o falso: «Papan» significa «afirmacion»
  final bool esVerdad;
  final int numero; // Actividad 1, 2, 3…
  final int de;

  String? get audioDelPaso => audio ?? palabra?.audio;
}

List<Fase> construirFases(List<Palabra> palabrasLeccion, List<Palabra> todas, List<String> actividades) {
  final puntuables = actividades.where((a) => a != 'escuchar').toList();
  final de = puntuables.length;
  final fases = <Fase>[];
  final usadosColor = <String>{};
  final usadosRepaso = <int>{}; // combinaciones de frases ya usadas (sin repetir entre actividades)

  for (final entrada in actividades) {
    // "escritura@1-10" = la actividad "escritura" solo con los números del 1 al 10
    final trozos = entrada.split('@');
    final tipo = trozos.first;
    final palabras = trozos.length > 1 ? palabrasDelRango(palabrasLeccion, trozos[1]) : palabrasLeccion;
    final numero = puntuables.indexOf(entrada) + 1;

    if (tipo == 'escuchar') {
      for (final p in palabras) {
        fases.add(Fase(tipo: tipo, actividad: entrada, palabra: p, audio: p.audioCompleto ?? p.audio));
      }
    } else if (tipo == 'unir' || tipo == 'unirNumero') {
      fases.add(Fase(tipo: tipo, actividad: entrada, palabras: palabras, numero: numero, de: de));
    } else if (const ['opcion', 'escuchaElige', 'leeElige', 'leeNahuatl'].contains(tipo)) {
      // Los botones llevan la palabra en español en "escuchaElige" y "leeNahuatl"
      final campo = tipo == 'escuchaElige' || tipo == 'leeNahuatl' ? 'espanol' : 'nahuatl';
      for (final p in palabras) {
        fases.add(Fase(
          tipo: tipo,
          actividad: entrada,
          palabra: p,
          opciones: mezclar([p, ...elegirDistractores(p, palabras, todas, campo)]),
          // En "opcion" suena la palabra en español (si existe) y se elige el náhuatl
          audio: tipo == 'opcion' ? (p.audioEspanol ?? p.audio) : p.audio,
          numero: numero,
          de: de,
        ));
      }
    } else if (const ['completa', 'completaEs', 'completaPalabra'].contains(tipo)) {
      final campo = tipo == 'completaEs' ? 'espanol' : 'nahuatl';
      for (final p in palabras) {
        if (p.nahuatl.startsWith('(falta)')) continue;
        if (palabrasDeFrase(campoDe(p, campo)).where((x) => x.texto.isNotEmpty).length < 2) continue;
        final h = armarHueco(p, palabras, todas, campo: campo);
        if (h.opciones.length < 3) continue;
        fases.add(Fase(
          tipo: 'completa',
          actividad: entrada,
          palabra: p,
          partes: h.partes,
          hueco: h.hueco,
          opcionesTexto: h.opciones,
          modo: tipo == 'completaEs' ? 'espanol' : (tipo == 'completaPalabra' ? 'palabra' : null),
          numero: numero,
          de: de,
        ));
      }
    } else if (tipo == 'miraColor' || tipo == 'escuchaColor') {
      // Repaso de Colores: 10 preguntas por actividad con los colores revueltos y 6 opciones
      for (final p in elegirColores(palabras, 10, usadosColor)) {
        fases.add(Fase(
          tipo: 'color',
          actividad: entrada,
          palabra: p,
          opciones: mezclar([p, ...mezclar(palabras.where((q) => q.nahuatl != p.nahuatl)).take(5)]),
          modo: tipo == 'miraColor' ? 'mira' : 'escucha',
          numero: numero,
          de: de,
        ));
      }
    } else if (tipo == 'armaNumero') {
      for (final p in palabras) {
        final a = armarNumero(p, palabras, todas);
        fases.add(Fase(
          tipo: 'armaNumero',
          actividad: entrada,
          palabra: p,
          fichas: a.fichas,
          solucion: a.solucion,
          modo: 'numero',
          numero: numero,
          de: de,
        ));
      }
    } else if (tipo == 'escritura') {
      for (final p in palabras) {
        fases.add(Fase(tipo: tipo, actividad: entrada, palabra: p, numero: numero, de: de));
      }
    } else if (tipo == 'escuchaFrase') {
      // Escucha la frase en náhuatl y arma su traducción en español (todas las frases de la lección)
      for (final p in palabras.where((p) => !p.nahuatl.startsWith('(falta)'))) {
        fases.add(preguntaEscuchaFrase(p, [...palabras, ...todas], actividad: entrada, numero: numero, de: de));
      }
    } else if (tipo == 'escuchaArma' || tipo == 'leeArma' || tipo == 'completaDialogo') {
      // Repaso general de Frases: las combinaciones salen de lecciones.json (campo "combinaciones")
      fases.addAll(armarPreguntasRepaso(tipo, palabras, usadosRepaso, 10, actividad: entrada, numero: numero, de: de));
    } else if (tipo == 'parejaFamilia' || tipo == 'dictadoFamilia' || tipo == 'verdaderoFalso') {
      // Repaso general de Familia: 10 preguntas al azar por actividad
      fases.addAll(armarPreguntasFamilia(tipo, palabras, actividad: entrada, numero: numero, de: de));
    }
  }
  return fases;
}
