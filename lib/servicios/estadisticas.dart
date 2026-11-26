// Avance del usuario calculado con las lecciones y el progreso (igual que services/estadisticas.js).
import 'contenido.dart';
import 'progreso.dart';

class AvanceCategoria {
  AvanceCategoria(this.categoria, this.completadas);

  final Categoria categoria;
  final int completadas;

  int get total => categoria.lecciones.length;
  bool get terminada => completadas >= total;
  double get fraccion => total == 0 ? 0 : completadas / total;
}

class SiguienteLeccion {
  SiguienteLeccion(this.categoria, this.leccion);

  final Categoria categoria;
  final LeccionInfo leccion;

  String get titulo => leccion.esFinal ? 'Repaso general' : 'Lección ${leccion.id}: ${leccion.titulo}';
}

class Resumen {
  Resumen({
    required this.categorias,
    required this.leccionesCompletadas,
    required this.leccionesTotales,
    required this.palabras,
  });

  final List<AvanceCategoria> categorias;
  final int leccionesCompletadas;
  final int leccionesTotales;
  final int palabras;

  int get porcentaje => leccionesTotales == 0 ? 0 : (leccionesCompletadas * 100 / leccionesTotales).round();
}

class Estadisticas {
  static AvanceCategoria avanceDe(String id) {
    final cat = Contenido.categorias[id]!;
    final hechas = Progreso.cantidadCompletadas(id);
    return AvanceCategoria(cat, hechas > cat.lecciones.length ? cat.lecciones.length : hechas);
  }

  // Palabras de las lecciones completadas (sin repasos y sin repetir), por categoría
  static Map<String, List<Palabra>> vocabulario() {
    final resultado = <String, List<Palabra>>{};
    for (final entrada in Contenido.categorias.entries) {
      final vistas = <String, Palabra>{};
      final hechas = Progreso.cantidadCompletadas(entrada.key);
      for (final leccion in entrada.value.lecciones.take(hechas)) {
        if (leccion.esFinal) continue;
        for (final p in Contenido.palabrasDe(entrada.key, leccion.id)) {
          vistas.putIfAbsent(p.espanol, () => p);
        }
      }
      if (vistas.isNotEmpty) resultado[entrada.key] = vistas.values.toList();
    }
    return resultado;
  }

  // La primera lección pendiente que ya tiene contenido
  static SiguienteLeccion? siguienteLeccion() {
    for (final entrada in Contenido.categorias.entries) {
      final hechas = Progreso.cantidadCompletadas(entrada.key);
      if (hechas >= entrada.value.lecciones.length) continue;
      final leccion = entrada.value.lecciones[hechas];
      if (Contenido.tieneContenido(entrada.key, leccion.id)) return SiguienteLeccion(entrada.value, leccion);
    }
    return null;
  }

  static Resumen resumen() {
    final avances = [for (final id in Contenido.categorias.keys) avanceDe(id)];
    final voc = vocabulario();
    return Resumen(
      categorias: avances,
      leccionesCompletadas: avances.fold(0, (s, a) => s + a.completadas),
      leccionesTotales: avances.fold(0, (s, a) => s + a.total),
      palabras: voc.values.fold(0, (s, l) => s + l.length),
    );
  }
}
