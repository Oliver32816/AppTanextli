// "Continuar con Google" nativo (Google no permite su inicio de sesión dentro de una página
// incrustada, así que en la app se usa el selector de cuentas de Android).
// Google entrega un idToken y el servidor lo revisa en POST /auth/google, igual que en la web.
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';

// ID de cliente WEB de Google: el mismo de la web (VITE_GOOGLE_CLIENT_ID en FrontendTanextli/.env)
// y de GOOGLE_CLIENT_IDS en el servidor. No es secreto: también va dentro de la página web.
const idClienteWebGoogle = 'PEGA_AQUI_TU_ID.apps.googleusercontent.com';

class ErrorGoogle implements Exception {
  ErrorGoogle(this.mensaje);
  final String mensaje;
  @override
  String toString() => mensaje;
}

class ServicioGoogle {
  static final GoogleSignIn _google = GoogleSignIn(
    scopes: const ['email', 'profile'],
    serverClientId: idClienteWebGoogle,
  );

  static bool get configurado => !idClienteWebGoogle.startsWith('PEGA_AQUI');

  // Abre el selector de cuentas. Devuelve el idToken, o null si la persona lo cerró.
  static Future<String?> obtenerToken() async {
    if (!configurado) {
      throw ErrorGoogle('El inicio con Google aún no está activado en esta versión de la app. Por ahora entra con tu correo y contraseña.');
    }
    try {
      await _google.signOut(); // que siempre pregunte con qué cuenta entrar
      final cuenta = await _google.signIn();
      if (cuenta == null) return null;
      final token = (await cuenta.authentication).idToken;
      if (token == null) throw ErrorGoogle('Google no entregó el permiso. Inténtalo de nuevo.');
      return token;
    } on PlatformException catch (e) {
      // ApiException 10 = la app no está registrada en Google Cloud (paquete o SHA-1)
      if ('${e.message} ${e.details}'.contains('ApiException: 10')) {
        throw ErrorGoogle('Esta app todavía no está registrada en Google Cloud (huella SHA-1).');
      }
      if (e.code == 'network_error') throw ErrorGoogle('Sin conexión. Revisa tu internet.');
      throw ErrorGoogle('No se pudo entrar con Google. Inténtalo de nuevo.');
    }
  }

  static Future<void> salir() async {
    try {
      await _google.signOut();
    } catch (_) {}
  }
}
