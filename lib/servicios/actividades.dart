// Actividades de cada lección (igual que data/actividades.js de la web).
import 'package:flutter/material.dart';

import 'contenido.dart';

class InfoActividad {
  const InfoActividad(this.titulo, this.texto, this.icono);
  final String titulo;
  final String texto;
  final IconData icono;
}

const _microfono = Icons.mic_rounded;
const _altavoz = Icons.volume_up_rounded;
const _documento = Icons.description_rounded;
const _lapiz = Icons.edit_rounded;

const Map<String, InfoActividad> infoActividades = {
  'unirNumero': InfoActividad('Une el número', 'Une cada número con su nombre en náhuatl', _documento),
  'escuchar': InfoActividad('Escucha y repite', 'Escucha la palabra en náhuatl y repítela con tu voz', _microfono),
  'escuchaElige': InfoActividad('Escucha y elige', 'Escucha la palabra y elige su significado en español', _altavoz),
  'leeElige': InfoActividad('Lee y elige', 'Lee la palabra en español y elige cómo se dice en náhuatl', _documento),
  'escritura': InfoActividad('Escribe', 'Escribe la palabra en náhuatl', _lapiz),
  'unir': InfoActividad('Une las parejas', 'Une cada palabra con su pareja', _documento),
  'completa': InfoActividad('Completa la frase', 'Elige la palabra que falta para completar la frase', _lapiz),
  'escuchaFrase':
      InfoActividad('Escucha y selecciona', 'Escucha la frase en náhuatl y arma su traducción en español', _altavoz),
  'opcion': InfoActividad('Escucha y elige', 'Escucha la palabra y elige cómo se escribe en náhuatl', _altavoz),
  'escuchaArma':
      InfoActividad('Escucha y selecciona', 'Escucha la frase en náhuatl y arma su traducción en español', _altavoz),
  'leeArma': InfoActividad('Lee y selecciona', 'Lee la frase en español y arma cómo se dice en náhuatl', _documento),
  'completaDialogo': InfoActividad('Completa la frase', 'Elige la frase que falta para completar el diálogo', _lapiz),
  'miraColor': InfoActividad('Mira y elige', 'Mira el color y elige cómo se dice en náhuatl', _documento),
  'escuchaColor': InfoActividad('Escucha y toca el color', 'Escucha la palabra en náhuatl y toca el color', _altavoz),
  'armaNumero': InfoActividad('Arma el número', 'Arma el número en náhuatl tocando sus piezas en orden', _lapiz),
  'leeNahuatl': InfoActividad('Lee y elige', 'Lee la palabra en náhuatl y elige su significado en español', _documento),
  'completaPalabra':
      InfoActividad('Completa la palabra', 'Elige la parte que falta para completar la palabra en náhuatl', _lapiz),
  'parejaFamilia': InfoActividad('¿Cuál es su pareja?', 'Elige la pareja de la palabra (abuelo → abuela)', _documento),
  'dictadoFamilia': InfoActividad('Escucha y arma', 'Escucha la palabra en náhuatl y arma con las fichas', _altavoz),
  'verdaderoFalso': InfoActividad('Verdadero o falso', 'Decide si la traducción es verdadera o falsa', _documento),
  // Actividades con rango de números (repaso general de Números)
  'escritura@1-10': InfoActividad('Escribe', 'Escribe en náhuatl los números del 1 al 10', _lapiz),
  'opcion@11-20':
      InfoActividad('Escucha y elige', 'Escucha el número y elige cómo se dice en náhuatl (del 11 al 20)', _altavoz),
};

// Todas las lecciones de la categoría (menos el repaso final) usan las mismas
const _porCategoria = {
  'numeros': ['escuchar', 'unirNumero', 'opcion', 'escritura'],
};

// Lecciones que cambian alguna actividad de su categoría (tienen prioridad)
const _porLeccion = {
  'numeros': {
    3: ['escuchar', 'unirNumero', 'opcion', 'armaNumero'],
    4: ['escuchar', 'unirNumero', 'opcion', 'armaNumero'],
  },
  'familia': {
    1: ['escuchar', 'opcion', 'leeNahuatl', 'escritura'],
    2: ['escuchar', 'escuchaElige', 'leeElige', 'unir'],
    3: ['escuchar', 'unir', 'escuchaElige', 'completaPalabra'],
    4: ['escuchar', 'opcion', 'unir', 'escritura'],
  },
};

const _porDefecto = ['escuchar', 'opcion', 'escritura'];

List<String> actividadesDe(String categoriaId, int leccionId, {bool esFinal = false}) {
  final propias = (Contenido.lecciones[categoriaId]?[leccionId]?['actividades'] as List?)?.cast<String>();
  if (esFinal) return propias ?? _porDefecto;
  final especial = _porLeccion[categoriaId]?[leccionId];
  if (especial != null) return especial;
  return _porCategoria[categoriaId] ?? propias ?? _porDefecto;
}

InfoActividad infoDe(String tipo) =>
    infoActividades[tipo] ?? const InfoActividad('Actividad', 'Practica lo que aprendiste', _documento);
