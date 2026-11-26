// Repaso de Colores (igual que PasoColor de la web):
//   mira    → mira el color y elige cómo se dice en náhuatl
//   escucha → escucha la palabra en náhuatl y toca el color
import 'package:flutter/material.dart';

import '../../servicios/actividades.dart';
import '../../servicios/contenido.dart';
import '../../tema/colores.dart';
import 'barra_resultado.dart';
import 'fases.dart';
import 'piezas.dart';

class PasoColor extends StatefulWidget {
  const PasoColor({super.key, required this.fase, required this.onSiguiente, this.saludo});
  final Fase fase;
  final void Function(bool primerIntento) onSiguiente;
  final String? saludo;

  @override
  State<PasoColor> createState() => _PasoColorState();
}

class _PasoColorState extends State<PasoColor> with EstadoComprobar<PasoColor> {
  Palabra get _palabra => widget.fase.palabra!;
  bool get _escucha => widget.fase.modo == 'escucha';

  @override
  bool esCorrecta(String seleccion) => seleccion == _palabra.nahuatl;

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    final f = widget.fase;

    return Column(
      children: [
        ZonaTany(
          mensaje: resultado == null
              ? (widget.saludo ?? (_escucha ? 'Escucha con atención y toca el color correcto' : 'Mira el color y elige su nombre'))
              : null,
        ),
        const SizedBox(height: 4),
        TituloActividad(numero: f.numero, de: f.de, titulo: infoDe(f.actividad).titulo),
        const SizedBox(height: 6),
        Text(
          _escucha ? 'Escucha la palabra en náhuatl y toca el color' : 'Mira el color y elige cómo se dice en náhuatl',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: tx.texto),
        ),
        const SizedBox(height: 14),
        if (_escucha) ...[
          BotonAudio(key: ValueKey(_palabra.audio), audio: _palabra.audio, tam: 72),
          const SizedBox(height: 18),
          // Cuadrícula de colores para tocar
          LayoutBuilder(builder: (context, c) {
            final ancho = (c.maxWidth - 24) / 3;
            return Wrap(
              spacing: 12,
              runSpacing: 14,
              children: [
                for (final op in f.opciones) SizedBox(width: ancho, child: _colorParaTocar(op, ancho)),
              ],
            );
          }),
        ] else ...[
          MuestraColor(hex: _palabra.colorHex ?? '#cccccc', tam: 130),
          const SizedBox(height: 18),
          CuadriculaOpciones(
            children: [
              for (final op in f.opciones)
                BotonOpcion(
                  texto: op.nahuatl,
                  tamTexto: 17,
                  seleccionada: seleccion == op.nahuatl,
                  resultado: resultado,
                  onTap: resultado == null ? () => elegir(op.nahuatl) : null,
                ),
            ],
          ),
        ],
        if (resultado != true)
          AyudaRepaso(
            fallos: fallos,
            nahuatl: _escucha ? _palabra.nahuatl : null,
            espanol: _escucha ? _palabra.espanol : null,
            respuesta: '${_palabra.nahuatl} (${_palabra.espanol})',
            onSaltar: () => widget.onSiguiente(false),
          ),
        const SizedBox(height: 18),
        pieComprobar(widget.onSiguiente),
      ],
    );
  }

  Widget _colorParaTocar(Palabra op, double ancho) {
    final tx = context.tx;
    final elegido = seleccion == op.nahuatl;
    Color borde = tx.borde;
    if (elegido) {
      borde = resultado == null ? tx.primario : (resultado! ? Tx.verde600 : const Color(0xFFB3261E));
    }
    final tam = ancho * .78;
    return Column(
      children: [
        GestureDetector(
          onTap: resultado == null ? () => elegir(op.nahuatl) : null,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: tam,
            height: tam,
            transform: Matrix4.diagonal3Values(elegido ? 1.08 : 1, elegido ? 1.08 : 1, 1),
            transformAlignment: Alignment.center,
            decoration: BoxDecoration(
              color: colorDesdeHex(op.colorHex ?? '#cccccc'),
              shape: BoxShape.circle,
              border: Border.all(color: borde, width: elegido ? 4 : 2),
              boxShadow: const [BoxShadow(color: Color(0x220F2E22), blurRadius: 10, offset: Offset(0, 5))],
            ),
            child: elegido && resultado != null
                ? Icon(resultado! ? Icons.check_rounded : Icons.close_rounded, color: Colors.white, size: tam * .45)
                : null,
          ),
        ),
        const SizedBox(height: 6),
        Text(op.espanol, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: tx.textoSuave)),
      ],
    );
  }
}
