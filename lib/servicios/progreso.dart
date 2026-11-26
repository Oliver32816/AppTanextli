// Progreso del usuario guardado en el servidor (igual que services/progreso.js de la web):
// es el mismo avance en la web y en el celular. Las pantallas leen una copia local y cada
// lección terminada se envía al servidor; sin internet queda pendiente para la siguiente vez.
import 'package:flutter/foundation.dart';

import 'almacen.dart';
import 'api.dart';

class Progreso {
  static const _clave = 'tanextli_progreso';
  static const _clavePendientes = 'tanextli_progreso_pendiente';

  // Avisa a las pantallas (menú, categoría, perfil) que el avance cambió
  static final ValueNotifier<int> cambios = ValueNotifier(0);
  static void _avisar() => cambios.value++;

  static Map<String, List<int>> _leer() {
    final d = Almacen.json(_clave);
    if (d is! Map) return {};
    return {
      for (final e in d.entries)
        e.key.toString(): [for (final v in (e.value as List? ?? const [])) (v as num).toInt()],
    };
  }

  static List<Map<String, dynamic>> _pendientes() {
    final d = Almacen.json(_clavePendientes);
    if (d is! List) return [];
    return [for (final r in d) Map<String, dynamic>.from(r as Map)];
  }

  static List<int> leccionesCompletadas(String categoriaId) => _leer()[categoriaId] ?? const [];

  static int cantidadCompletadas(String categoriaId) => leccionesCompletadas(categoriaId).length;

  static Future<void> _agregarLocal(String categoriaId, int leccionId) async {
    final datos = _leer();
    final lista = {...?datos[categoriaId], leccionId}.toList()..sort();
    datos[categoriaId] = lista;
    await Almacen.guardarJson(_clave, datos);
    _avisar();
  }

  // Tipos de actividad de la app → tipos que guarda el servidor
  static const _tipoServidor = {
    'escritura': 'escritura',
    'completaPalabra': 'escritura',
    'armaNumero': 'escritura',
    'escuchar': 'pronunciacion',
  };

  static List<Map<String, dynamic>> resumirActividades(List<Map<String, dynamic>> actividades) {
    final grupos = <String, Map<String, dynamic>>{};
    for (final a in actividades) {
      final total = (a['total'] as num?)?.toInt() ?? 0;
      if (total == 0) continue;
      final aciertos = (a['aciertos'] as num?)?.toInt() ?? 0;
      final clave = _tipoServidor[a['tipo']] ?? 'opcion_multiple';
      final g = grupos.putIfAbsent(clave, () => {'tipo': clave, 'aciertos': 0, 'total': 0});
      g['aciertos'] = (g['aciertos'] as int) + (aciertos > total ? total : aciertos);
      g['total'] = (g['total'] as int) + total;
    }
    return grupos.values.toList();
  }

  static Future<void> _enviar(Map<String, dynamic> registro) =>
      Api.pedir('/progreso/lecciones', metodo: 'POST', cuerpo: registro);

  // Marca una lección como completada: se ve al instante y se envía al servidor
  static Future<void> marcarCompletada(
    String categoriaId,
    int leccionId, {
    List<Map<String, dynamic>> actividades = const [],
  }) async {
    await _agregarLocal(categoriaId, leccionId);
    final registro = {
      'categoria': categoriaId,
      'leccion': leccionId,
      'actividades': resumirActividades(actividades),
    };
    try {
      await _enviar(registro);
    } on ErrorApi catch (e) {
      if (e.sinConexion || (e.status ?? 0) >= 500) {
        await Almacen.guardarJson(_clavePendientes, [..._pendientes(), registro]);
      }
    }
  }

  // Al iniciar sesión y al abrir la app: envía lo pendiente y trae el avance del servidor
  static Future<bool> sincronizar() async {
    final quedan = <Map<String, dynamic>>[];
    for (final registro in _pendientes()) {
      try {
        await _enviar(registro);
      } on ErrorApi catch (e) {
        if (e.sinConexion || (e.status ?? 0) >= 500) quedan.add(registro);
      }
    }
    await Almacen.guardarJson(_clavePendientes, quedan);

    try {
      final respuesta = await Api.pedir('/progreso/yo/lecciones');
      final servidor = respuesta['progreso'];
      final datos = <String, List<int>>{};
      if (servidor is Map) {
        for (final e in servidor.entries) {
          datos[e.key.toString()] = [for (final v in (e.value as List? ?? const [])) (v as num).toInt()];
        }
      }
      // Se conserva lo que aún no llega al servidor
      for (final r in quedan) {
        final cat = r['categoria'] as String;
        datos[cat] = ({...?datos[cat], (r['leccion'] as num).toInt()}.toList()..sort());
      }
      await Almacen.guardarJson(_clave, datos);
      _avisar();
      return true;
    } on ErrorApi {
      return false; // sin conexión: se usa la copia local
    }
  }

  // Borra todo el avance (Configuración). Lanza ErrorApi si el servidor no lo pudo borrar.
  static Future<void> reiniciar() async {
    await Api.pedir('/progreso/yo', metodo: 'DELETE');
    await Almacen.guardarJson(_clave, <String, dynamic>{});
    await Almacen.guardarJson(_clavePendientes, <dynamic>[]);
    _avisar();
  }

  // Al cerrar sesión: la copia local pertenece a esa cuenta
  static Future<void> olvidar() async {
    await Almacen.borrar(_clave);
    await Almacen.borrar(_clavePendientes);
    _avisar();
  }
}
