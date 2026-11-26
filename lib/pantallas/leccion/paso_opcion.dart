// Actividades de opción múltiple (igual que PasoOpcionMultiple de la web):
//   opcion       → escucha la palabra en español y elige cómo se dice en náhuatl
//   escuchaElige → escucha la palabra en náhuatl y elige su significado en español
//   leeElige     → lee la palabra en español y elige cómo se dice en náhuatl
//   leeNahuatl   → lee la palabra en náhuatl y elige su significado en español
import 'package:flutter/material.dart';

import '../../servicios/actividades.dart';
import '../../servicios/contenido.dart';
import '../../tema/colores.dart';
import 'barra_resultado.dart';
import 'fases.dart';
import 'piezas.dart';

class PasoOpcion extends StatefulWidget {
  const PasoOpcion({super.key, required this.fase, required this.onSiguiente, this.saludo});
  final Fase fase;
  final void Function(bool primerIntento) onSiguiente;
  final String? saludo;

  @override
  State<PasoOpcion> createState() => _PasoOpcionState();
}

class _PasoOpcionState extends State<PasoOpcion> with EstadoComprobar<PasoOpcion> {
  Palabra get _palabra => widget.fase.palabra!;
  String get _modo => widget.fase.tipo;
  bool get _botonesEnEspanol => _modo == 'escuchaElige' || _modo == 'leeNahuatl';
  bool get _esLectura => _modo == 'leeElige' || _modo == 'leeNahuatl';

  String _id(Palabra p) => '${p.nahuatl}|${p.espanol}';
  String _texto(Palabra p) => _botonesEnEspanol ? p.espanol : p.nahuatl;

  @override
  bool esCorrecta(String seleccion) => seleccion == _id(_palabra);

  String get _pista => switch (_modo) {
        'escuchaElige' => 'Escucha la palabra y elige su significado en español',
        'leeElige' => 'Lee la palabra y elige cómo se dice en náhuatl',
        'leeNahuatl' => 'Lee la palabra en náhuatl y elige su significado en español',
        _ => 'Escucha el audio y escoge la respuesta correcta',
      };

  String get _instruccion => switch (_modo) {
        'escuchaElige' => 'Escucha la palabra en náhuatl y elige su significado en español',
        'leeElige' => 'Lee la palabra en español y elige cómo se dice en náhuatl',
        'leeNahuatl' => 'Lee la palabra en náhuatl y elige su significado en español',
        _ => _palabra.audioEspanol != null
            ? 'Escucha la palabra en español y elige cómo se dice en náhuatl'
            : 'Escucha la palabra y elige cómo se escribe en náhuatl',
      };

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    final f = widget.fase;
    final sinAudio = f.audioDelPaso == null;

    return Column(
      children: [
        ZonaTany(mensaje: resultado == null ? (widget.saludo ?? _pista) : null),
        const SizedBox(height: 4),
        TituloActividad(numero: f.numero, de: f.de, titulo: infoDe(f.actividad.split('@').first).titulo),
        const SizedBox(height: 6),
        Text(_instruccion,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: tx.texto, height: 1.3)),
        const SizedBox(height: 14),
        if (_esLectura)
          TarjetaPaso(
            child: Column(
              children: [
                Text('Lee la palabra', style: TextStyle(color: tx.textoSuave, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(_modo == 'leeNahuatl' ? _palabra.nahuatl : _palabra.espanol,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: tx.texto)),
              ],
            ),
          )
        else ...[
          BotonAudio(key: ValueKey(f.audioDelPaso), audio: f.audioDelPaso, tam: 72),
          if (sinAudio)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_modo == 'escuchaElige' ? 'Dice: ${_palabra.nahuatl}' : 'Significa: ${_palabra.espanol}',
                  style: TextStyle(color: tx.textoSuave)),
            ),
        ],
        if (resultado != true)
          AyudaRepaso(
            fallos: fallos,
            nahuatl: _esLectura ? null : _palabra.nahuatl,
            espanol: _esLectura ? null : _palabra.espanol,
            respuesta: _texto(_palabra),
            onSaltar: () => widget.onSiguiente(false),
          ),
        const SizedBox(height: 18),
        CuadriculaOpciones(
          children: [
            for (final op in f.opciones)
              BotonOpcion(
                texto: _texto(op),
                seleccionada: seleccion == _id(op),
                resultado: resultado,
                onTap: resultado == null ? () => elegir(_id(op)) : null,
              ),
          ],
        ),
        const SizedBox(height: 18),
        pieComprobar(widget.onSiguiente),
      ],
    );
  }
}
