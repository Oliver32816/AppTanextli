// "Continuar con Google" sin registrar la app en Google Cloud.
// Google no deja usar su botón dentro de la app (ni en un WebView) si la app no está registrada
// con su huella SHA-1. Pero la página web de Tanextli SÍ está autorizada, así que:
//  1. La app abre en el navegador  https://olo.tail0de9ec.ts.net:8443/app-google?estado=…
//  2. Ahí aparece el botón oficial de Google (el mismo de la web) y la persona elige su cuenta.
//  3. La página regresa a la app con  intent://google?credential=…&estado=…  (solo este paquete
//     puede recibirlo) y la app manda el token a POST /auth/google, igual que la web.
// El "estado" es un número al azar que Google firma dentro del token (nonce): la app lo comprueba
// para aceptar solo el token de la ventana que ella misma abrió.
import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:app_links/app_links.dart';
import 'package:flutter/widgets.dart';
import 'package:url_launcher/url_launcher.dart';

import 'almacen.dart';

const _paginaGoogle = 'https://olo.tail0de9ec.ts.net:8443/app-google';
const _claveEstado = 'tanextli_google_estado';

class ErrorGoogle implements Exception {
  ErrorGoogle(this.mensaje);
  final String mensaje;
  @override
  String toString() => mensaje;
}

class ServicioGoogle {
  static final _enlaces = AppLinks();

  // Abre el navegador y espera a que regrese con el token. Devuelve null si la persona
  // regresó a la app sin elegir cuenta.
  static Future<String?> obtenerToken() async {
    final estado = _estadoAlAzar();
    // Se guarda por si Android cierra la app mientras se elige la cuenta (ver tokenAlAbrir)
    await Almacen.guardarTexto(_claveEstado, estado);
    final listo = Completer<String?>();
    Timer? espera;

    final sub = _enlaces.uriLinkStream.listen((uri) {
      if (uri.scheme != 'tanextli' || uri.host != 'google' || listo.isCompleted) return;
      // Enlaces viejos (de un intento anterior) se ignoran
      if (uri.queryParameters['estado'] != estado) return;
      final credential = _credencialValida(uri, estado);
      if (credential == null) {
        listo.completeError(ErrorGoogle('El inicio con Google no coincide. Inténtalo de nuevo.'));
        return;
      }
      listo.complete(credential);
    });

    // Si la persona vuelve a la app sin terminar (botón Atrás), se cancela
    final ciclo = AppLifecycleListener(onResume: () {
      espera?.cancel();
      espera = Timer(const Duration(seconds: 3), () {
        if (!listo.isCompleted) listo.complete(null);
      });
    });

    try {
      final abierta = await launchUrl(
        Uri.parse('$_paginaGoogle?estado=$estado'),
        mode: LaunchMode.externalApplication,
      );
      if (!abierta) throw ErrorGoogle('No pude abrir el navegador del celular.');
      return await listo.future.timeout(const Duration(minutes: 5), onTimeout: () => null);
    } finally {
      await Almacen.borrar(_claveEstado);
      espera?.cancel();
      ciclo.dispose();
      await sub.cancel();
    }
  }

  // Si Android cerró la app mientras se elegía la cuenta, el enlace de regreso la vuelve a abrir:
  // aquí se recupera ese token (solo si coincide con el estado guardado).
  static Future<String?> tokenAlAbrir() async {
    final estado = Almacen.texto(_claveEstado);
    if (estado == null) return null;
    try {
      final uri = await _enlaces.getInitialLink();
      if (uri == null || uri.scheme != 'tanextli' || uri.host != 'google') return null;
      return _credencialValida(uri, estado);
    } catch (_) {
      return null;
    } finally {
      await Almacen.borrar(_claveEstado);
    }
  }

  static Future<void> salir() async {}

  static String? _credencialValida(Uri uri, String estado) {
    final credential = uri.queryParameters['credential'];
    if (uri.queryParameters['estado'] != estado || credential == null) return null;
    return _nonceCorrecto(credential, estado) ? credential : null;
  }

  static String _estadoAlAzar() {
    final r = Random.secure();
    final bytes = List<int>.generate(24, (_) => r.nextInt(256));
    return base64UrlEncode(bytes).replaceAll('=', '');
  }

  // Lee el "nonce" dentro del token de Google (la firma la revisa el servidor)
  static bool _nonceCorrecto(String jwt, String estado) {
    try {
      final partes = jwt.split('.');
      if (partes.length != 3) return false;
      final datos = jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(partes[1]))));
      return datos is Map && datos['nonce'] == estado;
    } catch (_) {
      return false;
    }
  }
}
