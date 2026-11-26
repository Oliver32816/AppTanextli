// "Une las parejas" (igual que PasoUnir de la web):
//   unir       → une cada palabra en náhuatl con su traducción en español
//   unirNumero → une la imagen de cada número con su nombre en náhuatl
// Al tocar suena la palabra; si la pareja es incorrecta parpadea en rojo.
import 'dart:async';

import 'package:flutter/material.dart';

import '../../servicios/audios.dart';
import '../../servicios/contenido.dart';
import '../../tema/colores.dart';
import 'barra_resultado.dart';
import 'fases.dart';
import 'piezas.dart';
import 'utilidades.dart';

class PasoUnir extends StatefulWidget {
  const PasoUnir({super.key, required this.fase, required this.onSiguiente, this.saludo});
  final Fase fase;
  final void Function(bool primerIntento) onSiguiente;
  final String? saludo;

  @override
  State<PasoUnir> createState() => _PasoUnirState();
}

class _PasoUnirState extends State<PasoUnir> {
  late final List<Palabra> _izquierda = mezclar(widget.fase.palabras);
  late final List<Palabra> _derecha = mezclar(widget.fase.palabras);
  String? _selIzq;
  String? _selDer;
  final List<({String izq, String der})> _unidas = [];
  ({String izq, String der})? _fallo;
  bool _huboError = false;
  Timer? _t;

  bool get _esNumeros => widget.fase.tipo == 'unirNumero';
  // Cada botón de la izquierda tiene su propio id (primo y prima se escriben igual en náhuatl)
  String _idIzq(Palabra p) => '${p.nahuatl}|${p.espanol}';
  String _valorDer(Palabra p) => _esNumeros ? p.nahuatl : p.espanol;
  bool get _completo => _unidas.length == widget.fase.palabras.length;

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  void _evaluar(String izq, String der) {
    final palabra = widget.fase.palabras.firstWhere((p) => _idIzq(p) == izq);
    // Si dos palabras se escriben igual en náhuatl, cualquiera de sus traducciones vale
    final acierta = widget.fase.palabras.any((q) => q.nahuatl == palabra.nahuatl && _valorDer(q) == der);
    if (acierta) {
      setState(() {
        _unidas.add((izq: izq, der: der));
        _selIzq = null;
        _selDer = null;
      });
    } else {
      setState(() {
        _huboError = true;
        _fallo = (izq: izq, der: der);
      });
      _t = Timer(const Duration(milliseconds: 700), () {
        if (!mounted) return;
        setState(() {
          _fallo = null;
          _selIzq = null;
          _selDer = null;
        });
      });
    }
  }

  void _tocarIzquierda(Palabra p) {
    final id = _idIzq(p);
    if (_fallo != null || _unidas.any((u) => u.izq == id)) return;
    Audios.reproducir(_esNumeros ? p.audioEspanol : p.audio); // el número suena en español ("dos")
    final nuevo = _selIzq == id ? null : id;
    setState(() => _selIzq = nuevo);
    if (nuevo != null && _selDer != null) _evaluar(nuevo, _selDer!);
  }

  void _tocarDerecha(Palabra p) {
    final valor = _valorDer(p);
    if (_fallo != null || _unidas.any((u) => u.der == valor)) return;
    if (_esNumeros) {
      Audios.reproducir(p.audio);
    } else if (p.audioEspanol != null) {
      Audios.reproducir(p.audioEspanol);
    }
    final nuevo = _selDer == valor ? null : valor;
    setState(() => _selDer = nuevo);
    if (nuevo != null && _selIzq != null) _evaluar(_selIzq!, nuevo);
  }

  // unida (verde tenue) · fallo (rojo) · seleccionada (resaltada) · normal
  String _estado(bool izquierda, String valor) {
    if (_unidas.any((u) => (izquierda ? u.izq : u.der) == valor)) return 'unida';
    if (_fallo != null && (izquierda ? _fallo!.izq : _fallo!.der) == valor) return 'fallo';
    if ((izquierda ? _selIzq : _selDer) == valor) return 'seleccionada';
    return 'normal';
  }

  Widget _par(String estado, Widget hijo, VoidCallback onTap) {
    final tx = context.tx;
    var borde = tx.borde;
    var fondo = tx.fondo2;
    switch (estado) {
      case 'unida':
        borde = Tx.verde400.withValues(alpha: .6);
        fondo = tx.verde100;
      case 'fallo':
        borde = const Color(0xFFB3261E);
        fondo = tx.oscuro ? const Color(0xFF4A2220) : const Color(0xFFFDECEC);
      case 'seleccionada':
        borde = tx.primario;
        fondo = tx.verde200;
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 250),
        opacity: estado == 'unida' ? .55 : 1,
        child: Material(
          color: fondo,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: estado == 'unida' ? null : onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              constraints: const BoxConstraints(minHeight: 60),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: borde, width: 2),
              ),
              child: hijo,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    final f = widget.fase;
    final estiloTexto = TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: tx.texto);

    return Column(
      children: [
        ZonaTany(
          mensaje: _completo
              ? null
              : (widget.saludo ??
                  (_esNumeros ? 'Une cada número con su nombre en náhuatl' : 'Une cada palabra con su traducción')),
        ),
        const SizedBox(height: 4),
        TituloActividad(numero: f.numero, de: f.de, titulo: _esNumeros ? 'Une el número' : 'Une las parejas'),
        const SizedBox(height: 6),
        Text(_esNumeros ? 'Une cada número con su nombre en náhuatl' : 'Selecciona los pares',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: tx.textoSuave)),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                children: [
                  for (final p in _izquierda)
                    _par(
                      _estado(true, _idIzq(p)),
                      _esNumeros && numeralDe(p) != null
                          ? ImagenNumero(numero: numeralDe(p)!)
                          : Text(p.nahuatl, textAlign: TextAlign.center, style: estiloTexto),
                      () => _tocarIzquierda(p),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                children: [
                  for (final p in _derecha)
                    _par(
                      _estado(false, _valorDer(p)),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (!_esNumeros && p.colorHex != null) ...[
                            MuestraColor(hex: p.colorHex!, tam: 20),
                            const SizedBox(width: 8),
                          ],
                          Flexible(child: Text(_valorDer(p), textAlign: TextAlign.center, style: estiloTexto)),
                        ],
                      ),
                      () => _tocarDerecha(p),
                    ),
                ],
              ),
            ),
          ],
        ),
        if (_completo) ...[
          const SizedBox(height: 8),
          BarraResultado(
            correcto: true,
            textoBoton: 'Continuar',
            onPressed: () => widget.onSiguiente(!_huboError),
          ),
        ],
      ],
    );
  }
}
