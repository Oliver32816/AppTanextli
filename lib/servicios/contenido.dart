// Datos de la app: los mismos de la web (data/categorias.js, data/lecciones.js y data/lobita.json),
// convertidos a JSON en assets/datos para que la app y la web enseñen exactamente lo mismo.
import 'dart:convert';

import 'package:flutter/services.dart';

class LeccionInfo {
  LeccionInfo.desdeJson(Map<String, dynamic> j)
      : id = (j['id'] as num).toInt(),
        titulo = j['titulo'] as String,
        palabras = (j['palabras'] as num?)?.toInt(),
        esFinal = j['final'] == true,
        icono = j['icono'] as String?;

  final int id;
  final String titulo;
  final int? palabras;
  final bool esFinal;
  final String? icono;
}

class Categoria {
  Categoria.desdeJson(this.id, Map<String, dynamic> j)
      : titulo = j['titulo'] as String,
        descripcion = j['descripcion'] as String,
        icono = j['icono'] as String,
        color = j['color'] as String,
        lecciones = (j['lecciones'] as List)
            .map((l) => LeccionInfo.desdeJson(Map<String, dynamic>.from(l as Map)))
            .toList();

  final String id;
  final String titulo;
  final String descripcion;
  final String icono;
  final String color;
  final List<LeccionInfo> lecciones;
}

class Palabra {
  Palabra.desdeJson(Map<String, dynamic> j)
      : nahuatl = (j['nahuatl'] ?? '') as String,
        espanol = (j['espanol'] ?? '') as String,
        audio = j['audio'] as String?,
        audioEspanol = j['audioEspanol'] as String?,
        audioCompleto = j['audioCompleto'] as String?,
        colorHex = j['colorHex'] as String?;

  final String nahuatl;
  final String espanol;
  final String? audio;
  final String? audioEspanol;
  final String? audioCompleto;
  final String? colorHex;
}

class FraseTany {
  FraseTany.desdeJson(Map<String, dynamic> j)
      : id = j['id'] as String,
        texto = (j['texto'] ?? '') as String, // algunas frases solo tienen audio (por ejemplo final-tani)
        audio = j['audio'] as String?,
        estado = (j['estadoMascota'] ?? 'feliz') as String;

  final String id;
  final String texto;
  final String? audio;
  final String estado;
}

class Contenido {
  // Orden en que aparecen las categorías (igual que el menú de la web)
  static const List<String> orden = ['colores', 'numeros', 'familia', 'frases'];

  static late Map<String, Categoria> categorias;
  static late Map<String, Map<int, Map<String, dynamic>>> lecciones;
  static late Map<String, FraseTany> frasesTany;

  static Future<void> cargar() async {
    final cats = jsonDecode(await rootBundle.loadString('assets/datos/categorias.json')) as Map<String, dynamic>;
    categorias = {
      for (final e in cats.entries) e.key: Categoria.desdeJson(e.key, Map<String, dynamic>.from(e.value as Map)),
    };

    final lecs = jsonDecode(await rootBundle.loadString('assets/datos/lecciones.json')) as Map<String, dynamic>;
    lecciones = {
      for (final c in lecs.entries)
        c.key: {
          for (final l in (c.value as Map).entries)
            int.parse(l.key.toString()): Map<String, dynamic>.from(l.value as Map),
        },
    };

    final lobita = jsonDecode(await rootBundle.loadString('assets/datos/lobita.json')) as Map<String, dynamic>;
    frasesTany = {
      for (final f in (lobita['frases'] as List))
        (f as Map)['id'] as String: FraseTany.desdeJson(Map<String, dynamic>.from(f)),
    };
  }

  static bool tieneContenido(String categoriaId, int leccionId) =>
      lecciones[categoriaId]?[leccionId] != null;

  static List<Palabra> palabrasDe(String categoriaId, int leccionId) {
    final lista = lecciones[categoriaId]?[leccionId]?['palabras'] as List?;
    if (lista == null) return const [];
    return lista.map((p) => Palabra.desdeJson(Map<String, dynamic>.from(p as Map))).toList();
  }

  // Todas las palabras de todas las lecciones (palabra del día, burbujas del login)
  static List<Palabra> todasLasPalabras() => [
        for (final cat in lecciones.keys)
          for (final lec in lecciones[cat]!.keys) ...palabrasDe(cat, lec),
      ];
}
