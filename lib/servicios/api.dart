// Conexión con el backend de Tanextli (igual que services/api.js de la web).
// Agrega el token de la sesión y convierte las respuestas de error en mensajes claros.
import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'almacen.dart';

const String origenServidor = 'https://olo.tail0de9ec.ts.net';
const String apiUrl = '$origenServidor/api';
const String claveToken = 'tanextli_token';

class ErrorApi implements Exception {
  ErrorApi(this.mensaje, {this.status, this.sinConexion = false});

  final String mensaje;
  final int? status;
  final bool sinConexion;

  @override
  String toString() => mensaje;
}

class Api {
  static String? get token => Almacen.texto(claveToken);

  // Avisa a la app que la sesión venció (Sesion regresa al login)
  static final StreamController<void> _vencida = StreamController<void>.broadcast();
  static Stream<void> get sesionVencida => _vencida.stream;

  // Rutas donde un 401 significa "dato incorrecto" y no "sesión vencida"
  static const List<String> _noCierra = ['/login', '/perfil/password'];

  static Future<Map<String, dynamic>> pedir(
    String endpoint, {
    String metodo = 'GET',
    Object? cuerpo,
    bool conToken = true,
  }) async {
    final tk = conToken ? token : null;
    final peticion = http.Request(metodo, Uri.parse('$apiUrl$endpoint'));
    peticion.headers['Accept'] = 'application/json';
    if (tk != null) peticion.headers['Authorization'] = 'Bearer $tk';
    if (cuerpo != null) {
      peticion.headers['Content-Type'] = 'application/json; charset=utf-8';
      peticion.body = jsonEncode(cuerpo);
    }

    http.Response respuesta;
    try {
      final enviada = await peticion.send().timeout(const Duration(seconds: 20));
      respuesta = await http.Response.fromStream(enviada);
    } catch (_) {
      throw ErrorApi(
        'No hay conexión con el servidor. Revisa tu internet e intenta de nuevo.',
        sinConexion: true,
      );
    }

    Map<String, dynamic> datos = {};
    try {
      final d = jsonDecode(utf8.decode(respuesta.bodyBytes));
      if (d is Map<String, dynamic>) datos = d;
    } catch (_) {
      // respuesta sin JSON
    }

    if (respuesta.statusCode < 200 || respuesta.statusCode >= 300) {
      final mensaje = (datos['mensaje'] ?? datos['error'] ?? 'Ocurrió un error, intenta de nuevo.').toString();
      // Token vencido o inválido en una petición que lo usaba
      if (respuesta.statusCode == 401 && tk != null && !_noCierra.contains(endpoint)) {
        _vencida.add(null);
      }
      throw ErrorApi(mensaje, status: respuesta.statusCode);
    }
    return datos;
  }

  // Avisa que la app se cerró o quedó en segundo plano ("Ahora" desaparece en Administración)
  static void avisarSalida([String? tk]) {
    final t = tk ?? token;
    if (t == null) return;
    unawaited(
      http
          .post(Uri.parse('$apiUrl/auth/salida'), headers: {'Authorization': 'Bearer $t'})
          .timeout(const Duration(seconds: 8))
          .then((_) {}, onError: (Object _) {}),
    );
  }
}
