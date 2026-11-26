// "Escribe" (igual que PasoEscritura de la web): ¿Cómo se dice «…» en náhuatl?
// No importan mayúsculas, acentos ni signos. Tras 2 errores aparece la ayuda.
import 'package:flutter/material.dart';

import '../../servicios/audios.dart';
import '../../servicios/contenido.dart';
import '../../tema/colores.dart';
import 'barra_resultado.dart';
import 'fases.dart';
import 'piezas.dart';
import 'utilidades.dart';

class PasoEscritura extends StatefulWidget {
  const PasoEscritura({super.key, required this.fase, required this.onSiguiente, this.saludo});
  final Fase fase;
  final void Function(bool primerIntento) onSiguiente;
  final String? saludo;

  @override
  State<PasoEscritura> createState() => _PasoEscrituraState();
}

class _PasoEscrituraState extends State<PasoEscritura> {
  static const _ayudaDesde = 2;
  final _campo = TextEditingController();
  final _foco = FocusNode();
  bool? _resultado;
  int _fallos = 0;
  bool _verRespuesta = false;

  Palabra get _palabra => widget.fase.palabra!;

  @override
  void initState() {
    super.initState();
    // "Recuerda cómo lo aprendimos" (una vez por lección)
    if (VozTany.unaVezPorLeccion('escritura')) VozTany.decir([VozTany.elegir('escritura')]);
    _campo.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _campo.dispose();
    _foco.dispose();
    super.dispose();
  }

  void _comprobar() {
    if (_campo.text.trim().isEmpty || _resultado != null) return;
    final ok = normalizar(_campo.text) == normalizar(_palabra.nahuatl);
    setState(() {
      if (!ok) _fallos++;
      _resultado = ok;
    });
    if (ok) FocusScope.of(context).unfocus();
  }

  void _reintentar() {
    setState(() {
      _campo.clear();
      _resultado = null;
    });
    _foco.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    final f = widget.fase;
    final pregunta = _palabra.espanol.replaceAll(RegExp(r'^[¿¡\s]+|[?!.\s]+$'), '').toLowerCase();

    Color? bordeCampo;
    if (_resultado == true) bordeCampo = Tx.verde600;
    if (_resultado == false) bordeCampo = const Color(0xFFB3261E);

    return Column(
      children: [
        ZonaTany(mensaje: _resultado == null ? (widget.saludo ?? '¡Recuerda cómo lo aprendimos!') : null),
        const SizedBox(height: 4),
        TituloActividad(numero: f.numero, de: f.de, titulo: 'Escribe'),
        const SizedBox(height: 14),
        TarjetaPaso(
          child: Column(
            children: [
              if (_palabra.colorHex != null) ...[MuestraColor(hex: _palabra.colorHex!), const SizedBox(height: 12)],
              Text('¿Cómo se dice «$pregunta» en náhuatl?',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: tx.texto)),
              const SizedBox(height: 14),
              TextField(
                controller: _campo,
                focusNode: _foco,
                enabled: _resultado == null,
                autocorrect: false,
                enableSuggestions: false,
                textCapitalization: TextCapitalization.none,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: tx.texto),
                onSubmitted: (_) => _comprobar(),
                decoration: InputDecoration(
                  hintText: 'Escribe aquí…',
                  enabledBorder: bordeCampo == null
                      ? null
                      : OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: bordeCampo, width: 2)),
                  disabledBorder: bordeCampo == null
                      ? null
                      : OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: bordeCampo, width: 2)),
                ),
              ),
              if (_fallos >= _ayudaDesde && _resultado != true) ...[
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: tx.verde100, borderRadius: BorderRadius.circular(14)),
                  child: Column(
                    children: [
                      Text('¿No recuerdas cómo se escribe?',
                          style: TextStyle(fontWeight: FontWeight.w800, color: tx.texto)),
                      if (_verRespuesta)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text.rich(
                            TextSpan(text: 'Se escribe: ', children: [
                              TextSpan(text: _palabra.nahuatl, style: const TextStyle(fontWeight: FontWeight.w900)),
                            ]),
                            style: TextStyle(color: tx.texto, fontSize: 16),
                          ),
                        )
                      else
                        TextButton(
                          onPressed: () => setState(() => _verRespuesta = true),
                          child: const Text('Ver cómo se escribe'),
                        ),
                      if (_palabra.audio != null)
                        TextButton(
                          onPressed: () => Audios.reproducir(_palabra.audio),
                          child: const Text('Escuchar la palabra'),
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        if (_resultado != true)
          AyudaRepaso(fallos: _fallos, respuesta: _palabra.nahuatl, onSaltar: () => widget.onSiguiente(false)),
        const SizedBox(height: 18),
        if (_resultado == null)
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _campo.text.trim().isEmpty ? null : _comprobar,
              child: const Text('Comprobar'),
            ),
          )
        else
          BarraResultado(
            key: ValueKey('resultado-$_fallos-$_resultado'),
            correcto: _resultado!,
            textoBoton: _resultado! ? 'Continuar' : 'Intentar de nuevo',
            onPressed: _resultado! ? () => widget.onSiguiente(_fallos == 0) : _reintentar,
          ),
      ],
    );
  }
}
