// Almacenamiento local del celular (equivale al localStorage de la web).
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class Almacen {
  static late SharedPreferences _prefs;

  static Future<void> iniciar() async {
    _prefs = await SharedPreferences.getInstance();
  }

  static String? texto(String clave) => _prefs.getString(clave);

  static Future<void> guardarTexto(String clave, String valor) => _prefs.setString(clave, valor);

  static dynamic json(String clave) {
    final t = _prefs.getString(clave);
    if (t == null) return null;
    try {
      return jsonDecode(t);
    } catch (_) {
      return null;
    }
  }

  static Future<void> guardarJson(String clave, Object? valor) => _prefs.setString(clave, jsonEncode(valor));

  static Future<void> borrar(String clave) => _prefs.remove(clave);
}
