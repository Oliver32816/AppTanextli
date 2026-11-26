// "Completa la frase" / "Completa la palabra" (igual que PasoCompletaHueco de la web):
// la frase tiene un hueco y se elige la ficha que falta. Tocar el hueco lo vacía.
import 'package:flutter/material.dart';

import '../../servicios/actividades.dart';
import '../../servicios/contenido.dart';
import '../../tema/colores.dart';
import 'barra_resultado.dart';
import 'fases.dart';
import 'piezas.dart';

class PasoCompleta extends StatefulWidget {
  const PasoCompleta({super.key, required this.fase, required this.onSiguiente, this.saludo});
  final Fase fase;
  final void Function(bool primerIntento) onSiguiente;
  final String? saludo;

  @override
  State<PasoCompleta> createState() => _PasoCompletaState();
}

class _PasoCompletaState extends State<PasoCompleta> with EstadoComprobar<PasoCompleta> {
  Palabra get _palabra => widget.fase.palabra!;
  bool get _escucha => widget.fase.modo == 'espanol'; // escucha el náhuatl y completa en español
  String get _correcta => widget.fase.partes[widget.fase.hueco].texto;

  @override
  bool esCorrecta(String seleccion) => seleccion == _correcta;

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    final f = widget.fase;
    final estiloFrase = TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: tx.texto, height: 1.6);

    Color bordeHueco = tx.primario;
    if (resultado == true) bordeHueco = Tx.verde600;
    if (resultado == false) bordeHueco = const Color(0xFFB3261E);

    return Column(
      children: [
        ZonaTany(
          mensaje: resultado == null
              ? (widget.saludo ?? (_escucha ? 'Escucha la frase y elige la palabra que falta en español' : 'Elige la palabra que falta'))
              : null,
        ),
        const SizedBox(height: 4),
        TituloActividad(numero: f.numero, de: f.de, titulo: infoDe(f.actividad).titulo),
        const SizedBox(height: 6),
        Text(
          _escucha
              ? 'Escucha y completa la frase en español'
              : (f.modo == 'palabra' ? 'Completa la palabra en náhuatl' : 'Completa la frase'),
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: tx.textoSuave),
        ),
        const SizedBox(height: 14),
        if (_escucha) ...[
          BotonAudio(key: ValueKey(_palabra.audio), audio: _palabra.audio, tam: 68),
          if (_palabra.audio == null) Text('Dice: ${_palabra.nahuatl}', style: TextStyle(color: tx.textoSuave)),
          const SizedBox(height: 14),
        ],
        TarjetaPaso(
          child: Column(
            children: [
              if (!_escucha) ...[
                Text(_palabra.espanol, style: TextStyle(color: tx.textoSuave, fontSize: 16, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
              ],
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (var i = 0; i < f.partes.length; i++)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (f.partes[i].antes.isNotEmpty) Text(f.partes[i].antes, style: estiloFrase),
                        if (i == f.hueco)
                          GestureDetector(
                            onTap: seleccion != null && resultado == null ? () => setState(() => seleccion = null) : null,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              constraints: const BoxConstraints(minWidth: 70),
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                              decoration: BoxDecoration(
                                color: seleccion == null ? Colors.transparent : tx.verde100,
                                border: Border(bottom: BorderSide(color: bordeHueco, width: 3)),
                              ),
                              child: Text(seleccion ?? ' ', textAlign: TextAlign.center, style: estiloFrase.copyWith(color: tx.primario)),
                            ),
                          )
                        else
                          Text(f.partes[i].texto, style: estiloFrase),
                        if (f.partes[i].despues.isNotEmpty) Text(f.partes[i].despues, style: estiloFrase),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),
        if (resultado != true)
          AyudaRepaso(
            fallos: fallos,
            respuesta: f.partes.map((x) => '${x.antes}${x.texto}${x.despues}').join(' '),
            onSaltar: () => widget.onSiguiente(false),
          ),
        const SizedBox(height: 18),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final op in f.opcionesTexto)
              FichaBoton(
                texto: op,
                usada: seleccion == op,
                onTap: resultado == null ? () => elegir(op) : null,
              ),
          ],
        ),
        const SizedBox(height: 18),
        pieComprobar(widget.onSiguiente),
      ],
    );
  }
}
