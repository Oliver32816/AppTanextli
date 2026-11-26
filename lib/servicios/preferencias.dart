// Preferencias de la app (Configuración), igual que services/preferencias.js de la web:
// letra grande y el apodo con el que Tany te saluda. Se guardan en el celular.
import 'package:flutter/foundation.dart';

import 'almacen.dart';

class Preferencias {
  static const _clave = 'tanextli_preferencias';

  static final ValueNotifier<bool> letraGrande = ValueNotifier(false);
  static String apodo = ''; // vacío = su primer nombre

  static void iniciar() {
    final d = Almacen.json(_clave);
    if (d is Map) {
      letraGrande.value = d['letraGrande'] == true;
      apodo = '${d['apodo'] ?? ''}';
    }
  }

  static Future<void> _guardar() => Almacen.guardarJson(_clave, {'letraGrande': letraGrande.value, 'apodo': apodo});

  static Future<void> cambiarLetraGrande(bool valor) {
    letraGrande.value = valor;
    return _guardar();
  }

  static Future<void> cambiarApodo(String valor) {
    apodo = valor.trim();
    return _guardar();
  }

  // Regresa todo a como estaba al principio
  static Future<void> restablecer() async {
    letraGrande.value = false;
    apodo = '';
    await Almacen.borrar(_clave);
  }

  // Nombre con el que se saluda: el apodo si lo puso, si no su primer nombre ("EDGAR BÁEZ" → "Edgar")
  static String nombreSaludo(Map<String, dynamic>? usuario) {
    if (apodo.trim().isNotEmpty) return apodo.trim();
    final primero = '${usuario?['nombre_usuario'] ?? ''}'.trim().split(RegExp(r'\s+')).first;
    if (primero.isEmpty) return 'amigo';
    return primero[0].toUpperCase() + primero.substring(1).toLowerCase();
  }
}

// La bienvenida se muestra una sola vez por cuenta (igual que services/onboarding.js)
class Bienvenida {
  static String _clave(Map<String, dynamic>? u) => 'tanextli_onboarding_${u?['id'] ?? u?['correo'] ?? 'anonimo'}';
  static bool pendiente(Map<String, dynamic>? u) => Almacen.texto(_clave(u)) != 'listo';
  static Future<void> marcarVista(Map<String, dynamic>? u) => Almacen.guardarTexto(_clave(u), 'listo');
}
