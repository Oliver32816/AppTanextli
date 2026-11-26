// Paso "Escucha y repite" (igual que PasoEscuchaRepite de la web): se escucha la palabra y se
// repite en voz alta con el micrófono. Mantén presionado para grabar, o toca para empezar y
// toca de nuevo para terminar. La grabación no se guarda: es solo para practicar.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:record/record.dart';

import '../../servicios/audios.dart';
import '../../tema/colores.dart';
import 'fases.dart';
import 'piezas.dart';

class PasoEscucha extends StatefulWidget {
  const PasoEscucha({super.key, required this.fase, required this.onContinuar, this.saludo, this.primero = false});
  final Fase fase;
  final void Function(bool primerIntento) onContinuar;
  final String? saludo; // frase de inicio de la lección (primer paso)
  final bool primero;

  @override
  State<PasoEscucha> createState() => _PasoEscuchaState();
}

class _PasoEscuchaState extends State<PasoEscucha> with SingleTickerProviderStateMixin {
  final AudioRecorder _grabador = AudioRecorder();
  StreamSubscription<List<int>>? _flujo;
  // inactiva | grabando | lista | error | permitido
  String _grabacion = 'inactiva';
  bool _quiereGrabar = false;
  bool _modoToque = false;
  DateTime _inicioPulso = DateTime.now();
  String? _instruccion;
  late final AnimationController _pulso = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));

  @override
  void initState() {
    super.initState();
    // En la primera palabra ya habló el inicio de la lección; en las demás da la instrucción
    if (!widget.primero) {
      VozTany.decir([VozTany.elegir('escucha')], onFrase: (f) {
        if (mounted && f.texto.isNotEmpty) setState(() => _instruccion = f.texto);
      });
    }
  }

  @override
  void dispose() {
    _quiereGrabar = false;
    _flujo?.cancel();
    _grabador.dispose();
    _pulso.dispose();
    super.dispose();
  }

  Future<void> _iniciar() async {
    _quiereGrabar = true;
    final antes = DateTime.now();
    try {
      final permitido = await _grabador.hasPermission();
      if (!permitido) {
        _quiereGrabar = false;
        if (mounted) setState(() => _grabacion = 'error');
        return;
      }
      // Soltó el botón mientras Android pedía el permiso
      if (!_quiereGrabar) {
        if (DateTime.now().difference(antes).inMilliseconds > 600 && mounted) setState(() => _grabacion = 'permitido');
        return;
      }
      Audios.detener();
      final flujo = await _grabador.startStream(const RecordConfig(encoder: AudioEncoder.pcm16bits));
      _flujo = flujo.listen((_) {});
      if (!mounted) return;
      setState(() => _grabacion = 'grabando');
      _pulso.repeat(reverse: true);
    } catch (_) {
      _quiereGrabar = false;
      if (mounted) setState(() => _grabacion = 'error');
    }
  }

  Future<void> _terminar() async {
    _quiereGrabar = false;
    _modoToque = false;
    if (!await _grabador.isRecording()) return;
    await _grabador.stop();
    await _flujo?.cancel();
    _flujo = null;
    _pulso.stop();
    if (!mounted) return;
    setState(() => _grabacion = 'lista');
    VozTany.decir([VozTany.elegir('avance')]); // Tany felicita
  }

  void _alPresionar() {
    // Si ya está grabando (porque tocó antes), este toque termina la grabación
    if (_modoToque || _grabacion == 'grabando') {
      _terminar();
      return;
    }
    _inicioPulso = DateTime.now();
    _iniciar();
  }

  void _alSoltar() {
    if (!_quiereGrabar || _modoToque) return;
    if (DateTime.now().difference(_inicioPulso).inMilliseconds < 400) {
      // Toque corto: sigue grabando hasta que vuelva a tocar el micrófono
      setState(() => _modoToque = true);
    } else {
      _terminar();
    }
  }

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    final p = widget.fase.palabra!;

    var mensaje = '¡Escucha con atención y luego repite conmigo!';
    if (_grabacion == 'lista') {
      mensaje = '¡Muy bien! Ya practicaste esta palabra.';
    } else if (_grabacion == 'permitido') {
      mensaje = '¡Listo! Ya puedes usar el micrófono. Inténtalo otra vez.';
    } else if (_grabacion == 'error') {
      mensaje = 'No pude usar el micrófono. Revisa el permiso en Ajustes.';
    }
    final globo = _grabacion == 'inactiva' ? (widget.saludo ?? _instruccion ?? mensaje) : mensaje;

    final textoMic = switch (_grabacion) {
      'grabando' => _modoToque ? 'Grabando… toca de nuevo para terminar' : 'Grabando… suelta o toca de nuevo para terminar',
      'lista' => 'Listo. Puedes grabar otra vez o continuar.',
      'permitido' => 'Micrófono permitido. Mantén presionado y repite.',
      'error' => 'No se pudo usar el micrófono',
      _ => 'Mantén presionado y repite (o toca para empezar y toca para terminar)',
    };
    final grabando = _grabacion == 'grabando';

    return Column(
      children: [
        ZonaTany(
          mensaje: globo,
          estado: switch (_grabacion) {
            'lista' || 'permitido' => 'feliz',
            'error' => 'animo',
            'grabando' => 'escucha',
            _ => null,
          },
        ),
        const SizedBox(height: 8),
        TarjetaPaso(
          child: Column(
            children: [
              if (p.colorHex != null) ...[MuestraColor(hex: p.colorHex!), const SizedBox(height: 12)],
              Text(p.nahuatl,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: tx.texto)),
              Text(p.espanol, style: TextStyle(fontSize: 17, color: tx.textoSuave, fontWeight: FontWeight.w600)),
              const SizedBox(height: 14),
              BotonAudio(key: ValueKey(widget.fase.audioDelPaso), audio: widget.fase.audioDelPaso),
              const SizedBox(height: 18),
              // Micrófono: mantener presionado o tocar
              Listener(
                onPointerDown: (_) => _alPresionar(),
                onPointerUp: (_) => _alSoltar(),
                onPointerCancel: (_) => _alSoltar(),
                child: AnimatedBuilder(
                  animation: _pulso,
                  builder: (context, hijo) => Transform.scale(scale: grabando ? 1 + .07 * _pulso.value : 1, child: hijo),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: grabando ? tx.primario : null,
                      gradient: grabando ? null : RadialGradient(colors: [tx.fondo2, tx.verde100]),
                      border: Border.all(color: grabando ? Tx.verde900 : tx.verde200, width: 3),
                      boxShadow: grabando
                          ? [BoxShadow(color: tx.primario.withValues(alpha: .45), blurRadius: 24, spreadRadius: 2)]
                          : const [],
                    ),
                    child: Icon(Icons.mic_rounded, size: 46, color: grabando ? tx.sobrePrimario : tx.primario),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(textoMic,
                  textAlign: TextAlign.center, style: TextStyle(color: tx.textoSuave, fontSize: 13.5, height: 1.3)),
              if (_grabacion == 'error')
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text('Permite el micrófono en Ajustes → Aplicaciones → Tanextli → Permisos.',
                      textAlign: TextAlign.center, style: TextStyle(color: Tx.rojo500, fontSize: 13)),
                ),
              const SizedBox(height: 8),
              if (_grabacion == 'inactiva' || _grabacion == 'error' || _grabacion == 'permitido')
                TextButton(
                  onPressed: () => setState(() => _grabacion = 'lista'),
                  child: const Text('No puedo usar el micrófono ahora'),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        BotonPaso(texto: 'Continuar', onPressed: _grabacion == 'lista' ? () => widget.onContinuar(false) : null),
      ],
    );
  }
}
