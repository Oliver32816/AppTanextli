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
  int get categoriasTerminadas => categorias.where((c) => c.terminada).length;
  int get categoriasIniciadas => categorias.where((c) => c.completadas > 0).length;
}

// Insignia: cuánto lleva (actual) y cuánto necesita (meta)
class Logro {
  Logro(this.icono, this.titulo, this.descripcion, int actual, this.meta) : actual = actual > meta ? meta : actual;
  final String icono;
  final String titulo;
  final String descripcion;
  final int actual;
  final int meta;
  bool get logrado => actual >= meta;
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

  // Insignias (las mismas de la web)
  static List<Logro> logros(Resumen r) {
    AvanceCategoria avance(String id) => r.categorias.firstWhere((c) => c.categoria.id == id);
    final familia = avance('familia');
    final colores = avance('colores');
    final numeros = avance('numeros');
    final mitad = (r.leccionesTotales / 2).ceil();
    return [
      Logro('🌱', 'Primer paso', 'Completa tu primera lección', r.leccionesCompletadas, 1),
      Logro('🔥', 'Constante', 'Completa 5 lecciones', r.leccionesCompletadas, 5),
      Logro('⭐', 'Dedicado', 'Completa 10 lecciones', r.leccionesCompletadas, 10),
      Logro('🧭', 'Mitad del camino', 'Completa la mitad de todas las lecciones', r.leccionesCompletadas, mitad),
      Logro('📖', 'Primeras palabras', 'Aprende 10 palabras', r.palabras, 10),
      Logro('📚', 'Buen vocabulario', 'Aprende 25 palabras', r.palabras, 25),
      Logro('🏆', 'Gran hablante', 'Aprende 50 palabras', r.palabras, 50),
      Logro('🗺️', 'Explorador', 'Empieza 3 categorías distintas', r.categoriasIniciadas, 3),
      Logro('👪', 'Familia completa', 'Termina la sección Familia', familia.completadas, familia.total),
      Logro('🎨', 'Arcoíris', 'Termina la sección Colores', colores.completadas, colores.total),
      Logro('🔢', 'Sé contar hasta 20', 'Termina la sección Números', numeros.completadas, numeros.total),
      Logro('👑', 'Maestro de Tanextli', 'Termina Familia, Colores y Números',
          familia.completadas + colores.completadas + numeros.completadas, familia.total + colores.total + numeros.total),
    ];
  }
}
