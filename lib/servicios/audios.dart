// Audios de pronunciación: se escuchan directo del servidor (igual que services/audios.js).
// La ruta "/audios/familia/..." se convierte en https://olo.tail0de9ec.ts.net/audios/familia/...
import 'dart:async';

import 'package:audioplayers/audioplayers.dart';

import 'almacen.dart';
import 'api.dart';
import 'contenido.dart';

String urlAudio(String ruta) {
  if (RegExp(r'^(https?:|data:)').hasMatch(ruta)) return ruta;
  return Uri.encodeFull('$origenServidor${ruta.startsWith('/') ? ruta : '/$ruta'}');
}

class Audios {
  static final AudioPlayer _reproductor = AudioPlayer();
  static Completer<void>? _actual;

  // Reproduce un audio y termina cuando acaba de sonar (o si se interrumpe con otro)
  static Future<void> reproducir(String? ruta) async {
    if (ruta == null || ruta.isEmpty) return;
    detener();
    final fin = Completer<void>();
    _actual = fin;
    late final StreamSubscription<void> sub;
    sub = _reproductor.onPlayerComplete.listen((_) {
      if (!fin.isCompleted) fin.complete();
      sub.cancel();
    });
    try {
      await _reproductor.play(UrlSource(urlAudio(ruta)));
    } catch (_) {
      if (!fin.isCompleted) fin.complete();
      await sub.cancel();
    }
    return fin.future;
  }

  static void detener() {
    final previo = _actual;
    if (previo != null && !previo.isCompleted) previo.complete();
    _actual = null;
    _reproductor.stop();
  }
}

// Voz de Tany: frases grabadas por Araceli (data/lobita.json). Se puede apagar en Configuración.
class VozTany {
  static const _claveVoz = 'tanextli_voz_tany';
  static bool _menuVisto = false;

  static bool get activa => Almacen.texto(_claveVoz) != 'apagada';
  static Future<void> cambiar(bool activa) => Almacen.guardarTexto(_claveVoz, activa ? 'encendida' : 'apagada');

  // Dice varias frases seguidas; onFrase avisa el texto para el globo
  static Future<void> decir(List<String> ids, {void Function(FraseTany)? onFrase}) async {
    for (final id in ids) {
      final frase = Contenido.frasesTany[id];
      if (frase == null) continue;
      onFrase?.call(frase);
      if (activa) {
        await Audios.reproducir(frase.audio);
      } else {
        await Future<void>.delayed(const Duration(milliseconds: 2500));
      }
    }
  }

  // Al abrir el menú: se presenta la primera vez de la sesión y luego pregunta
  static List<String> secuenciaMenu() {
    final primera = !_menuVisto;
    _menuVisto = true;
    return primera ? ['bienvenidos-tani', 'que-te-gustaria-aprender-hoy'] : ['que-te-gustaria-aprender-hoy'];
  }
}
