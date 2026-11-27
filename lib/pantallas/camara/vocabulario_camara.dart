// Traduce lo que ve la cámara usando NUESTRO vocabulario (igual que services/vocabularioCamara.js):
// 1) pide las palabras al servidor (GET /palabras: solo las que ya tienen náhuatl);
// 2) sin conexión, usa las palabras de las lecciones que vienen con la app.
// La búsqueda ignora mayúsculas, acentos y artículos ("La silla" = "silla").
import '../../servicios/api.dart';
import '../../servicios/contenido.dart';
import 'objetos_camara.dart';

class Traduccion {
  const Traduccion(this.espanol, this.nahuatl, this.tipo);
  final String espanol;
  final String? nahuatl; // null = "Desconocido"
  final String tipo;
}

const _acentos = {'á': 'a', 'é': 'e', 'í': 'i', 'ó': 'o', 'ú': 'u', 'ü': 'u', 'ñ': 'n'};

String normalizarPalabra(String texto) {
  var t = texto.toLowerCase().split('').map((c) => _acentos[c] ?? c).join();
  t = t.replaceFirst(RegExp(r'^(el|la|los|las|un|una|mi)\s+'), '');
  return t.replaceAll(RegExp(r'[¡!¿?.,]'), '').trim();
}

class VocabularioCamara {
  static Map<String, String>? _diccionario; // español normalizado → náhuatl
  static Future<Map<String, String>>? _carga;

  static void _agregar(Map<String, String> mapa, String? espanol, String? nahuatl) {
    final clave = normalizarPalabra(espanol ?? '');
    if (clave.isEmpty || nahuatl == null || nahuatl.isEmpty || mapa.containsKey(clave)) return;
    mapa[clave] = nahuatl;
  }

  static Future<Map<String, String>> cargar() => _carga ??= () async {
        final mapa = <String, String>{};
        try {
          final datos = await Api.pedir('/palabras');
          for (final p in (datos['palabras'] as List? ?? const [])) {
            final m = p as Map;
            _agregar(mapa, m['espanol'] as String?, m['nahuatl'] as String?);
          }
        } on ErrorApi {
          // sin conexión: solo las palabras de las lecciones
        }
        for (final p in Contenido.todasLasPalabras()) {
          _agregar(mapa, p.espanol, p.nahuatl);
        }
        _diccionario = mapa;
        return mapa;
      }();

  // Primero se RECONOCE el objeto (en inglés), luego se TRADUCE al español y al final se busca
  // en nuestro vocabulario. Siempre hay respuesta: si no está, nahuatl = null ("Desconocido").
  static Traduccion traducir(String nombreIngles) {
    final objeto = objetosCamara[nombreIngles];
    if (objeto == null) {
      final enIngles = nombreIngles.isEmpty ? '¿?' : nombreIngles[0].toUpperCase() + nombreIngles.substring(1);
      return Traduccion(enIngles, null, 'objeto');
    }
    for (final opcion in objeto.es) {
      final encontrada = _diccionario?[normalizarPalabra(opcion)];
      if (encontrada != null) return Traduccion(objeto.es.first, encontrada, objeto.tipo);
    }
    return Traduccion(objeto.es.first, null, objeto.tipo);
  }
}
