// Pasos del repaso general de Familia (iguales a PasoPareja y PasoVerdaderoFalso de la web):
//   ¿Cuál es su pareja? (abuelo → abuela)  ·  Verdadero o falso («Tatatsin» significa «Abuela»)
import 'package:flutter/material.dart';

import '../../servicios/actividades.dart';
import '../../servicios/contenido.dart';
import '../../tema/colores.dart';
import 'barra_resultado.dart';
import 'fases.dart';
import 'piezas.dart';

class PasoPareja extends StatefulWidget {
  const PasoPareja({super.key, required this.fase, required this.onSiguiente, this.saludo});
  final Fase fase;
  final void Function(bool primerIntento) onSiguiente;
  final String? saludo;

  @override
  State<PasoPareja> createState() => _PasoParejaState();
}

class _PasoParejaState extends State<PasoPareja> with EstadoComprobar<PasoPareja> {
  Palabra get _palabra => widget.fase.palabra!;
  Palabra get _pareja => widget.fase.pareja!;

  @override
  bool esCorrecta(String seleccion) => seleccion == _pareja.nahuatl;

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    final f = widget.fase;
    return Column(
      children: [
        ZonaTany(mensaje: resultado == null ? (widget.saludo ?? 'Piensa en su versión femenina o masculina') : null),
        const SizedBox(height: 4),
        TituloActividad(numero: f.numero, de: f.de, titulo: infoDe(f.actividad).titulo),
        const SizedBox(height: 6),
        Text('Elige la pareja de esta palabra en náhuatl',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: tx.textoSuave)),
        const SizedBox(height: 14),
        TarjetaPaso(
          child: Column(
            children: [
              Text('¿Cuál es la pareja de…?', style: TextStyle(color: tx.textoSuave, fontWeight: FontWeight.w600)),
              Text(_palabra.nahuatl,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: tx.texto)),
              Text(_palabra.espanol, style: TextStyle(color: tx.textoSuave, fontSize: 16)),
              const SizedBox(height: 12),
              BotonAudio(key: ValueKey(_palabra.audio), audio: _palabra.audio),
            ],
          ),
        ),
        if (resultado != true)
          AyudaRepaso(fallos: fallos, respuesta: _pareja.nahuatl, onSaltar: () => widget.onSiguiente(false)),
        const SizedBox(height: 18),
        CuadriculaOpciones(
          children: [
            for (final op in f.opcionesTexto)
              BotonOpcion(
                texto: op,
                tamTexto: 17,
                seleccionada: seleccion == op,
                resultado: resultado,
                onTap: resultado == null ? () => elegir(op) : null,
              ),
          ],
        ),
        const SizedBox(height: 18),
        pieComprobar(widget.onSiguiente,
            detalle: resultado == true ? '${_pareja.nahuatl} significa ${_pareja.espanol}' : null),
      ],
    );
  }
}

class PasoVerdaderoFalso extends StatefulWidget {
  const PasoVerdaderoFalso({super.key, required this.fase, required this.onSiguiente, this.saludo});
  final Fase fase;
  final void Function(bool primerIntento) onSiguiente;
  final String? saludo;

  @override
  State<PasoVerdaderoFalso> createState() => _PasoVerdaderoFalsoState();
}

class _PasoVerdaderoFalsoState extends State<PasoVerdaderoFalso> with EstadoComprobar<PasoVerdaderoFalso> {
  Palabra get _palabra => widget.fase.palabra!;

  @override
  bool esCorrecta(String seleccion) => (seleccion == 'verdadero') == widget.fase.esVerdad;

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    final f = widget.fase;
    final grande = TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: tx.texto);
    return Column(
      children: [
        ZonaTany(mensaje: resultado == null ? (widget.saludo ?? 'Lee con atención: ¿esa es su traducción?') : null),
        const SizedBox(height: 4),
        TituloActividad(numero: f.numero, de: f.de, titulo: infoDe(f.actividad).titulo),
        const SizedBox(height: 6),
        Text('¿Es verdadera esta afirmación?',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: tx.textoSuave)),
        const SizedBox(height: 14),
        TarjetaPaso(
          child: Column(
            children: [
              Text(_palabra.nahuatl, textAlign: TextAlign.center, style: grande),
              Text('significa', style: TextStyle(color: tx.textoSuave, fontSize: 16)),
              Text(f.afirmacion ?? '', textAlign: TextAlign.center, style: grande.copyWith(color: tx.primario)),
              const SizedBox(height: 12),
              BotonAudio(key: ValueKey(_palabra.audio), audio: _palabra.audio),
            ],
          ),
        ),
        const SizedBox(height: 18),
        CuadriculaOpciones(
          children: [
            for (final (valor, texto) in const [('verdadero', '✓  Verdadero'), ('falso', '✗  Falso')])
              BotonOpcion(
                texto: texto,
                seleccionada: seleccion == valor,
                resultado: resultado,
                onTap: resultado == null ? () => elegir(valor) : null,
              ),
          ],
        ),
        const SizedBox(height: 18),
        pieComprobar(widget.onSiguiente,
            detalle: resultado == true && !f.esVerdad ? '${_palabra.nahuatl} significa ${_palabra.espanol}' : null),
      ],
    );
  }
}
