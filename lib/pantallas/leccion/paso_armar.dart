// "Arma con fichas" (igual que PasoArmar de la web). Se tocan las fichas en orden:
//   numero  → arma el número en náhuatl (Números 3 y 4)
//   escucha → escucha la frase en náhuatl y arma su traducción (repaso de Frases)
//   lee     → lee la frase en español y arma el náhuatl (repaso de Frases)
//   dictado → escucha y arma la palabra en náhuatl (repaso de Familia)
import 'package:flutter/material.dart';

import '../../servicios/actividades.dart';
import '../../servicios/audios.dart';
import '../../servicios/contenido.dart';
import '../../tema/colores.dart';
import 'barra_resultado.dart';
import 'fases.dart';
import 'piezas.dart';
import 'utilidades.dart';

class PasoArmar extends StatefulWidget {
  const PasoArmar({super.key, required this.fase, required this.onSiguiente, this.saludo});
  final Fase fase;
  final void Function(bool primerIntento) onSiguiente;
  final String? saludo;

  @override
  State<PasoArmar> createState() => _PasoArmarState();
}

class _PasoArmarState extends State<PasoArmar> {
  final List<String> _elegidas = []; // ids de las fichas, en el orden en que se tocaron
  bool? _resultado;
  int _fallos = 0;
  bool _sonando = false;

  Palabra get _palabra => widget.fase.palabra!;
  String get _modo => widget.fase.modo ?? 'numero';
  bool get _esDictado => _modo == 'dictado';
  bool get _escucha => _modo == 'escucha' || _esDictado;
  bool get _esNumero => _modo == 'numero';

  String _textoDe(String id) => widget.fase.fichas.firstWhere((o) => o.id == id).texto;

  List<String> get _audios =>
      widget.fase.audios.isNotEmpty ? widget.fase.audios : [if (_palabra.audio != null) _palabra.audio!];

  Future<void> _reproducir() async {
    setState(() => _sonando = true);
    await VozTany.reproducirSeguidos(_audios);
    if (mounted) setState(() => _sonando = false);
  }

  void _tocarFicha(String id) {
    if (_resultado != null) return;
    setState(() {
      if (!_elegidas.remove(id)) _elegidas.add(id);
    });
  }

  void _comprobar() {
    final armada = _elegidas.map((id) => normalizar(_textoDe(id))).join(' ');
    final buscada = widget.fase.solucion.map(normalizar).join(' ');
    final ok = armada == buscada;
    setState(() {
      if (!ok) _fallos++;
      _resultado = ok;
    });
  }

  void _reintentar() => setState(() {
        _elegidas.clear();
        _resultado = null;
      });

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    final f = widget.fase;

    final instruccion = _esDictado
        ? 'Escucha y arma la palabra en náhuatl'
        : _escucha
            ? 'Escucha y selecciona las palabras'
            : _esNumero
                ? 'Arma el número en náhuatl'
                : 'Lee y selecciona las frases en náhuatl';
    final pista = _esDictado
        ? 'Escucha con atención y arma la palabra con las fichas'
        : _escucha
            ? 'Escucha y arma la frase en español'
            : _esNumero
                ? 'Toca las piezas en orden para armar el número'
                : 'Arma la frase en náhuatl, en orden';

    Color bordeArmado = tx.borde;
    if (_resultado == true) bordeArmado = Tx.verde600;
    if (_resultado == false) bordeArmado = const Color(0xFFB3261E);

    return Column(
      children: [
        ZonaTany(mensaje: _resultado == null ? (widget.saludo ?? pista) : null),
        const SizedBox(height: 4),
        TituloActividad(numero: f.numero, de: f.de, titulo: infoDe(f.actividad).titulo),
        const SizedBox(height: 6),
        Text(instruccion, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: tx.textoSuave)),
        const SizedBox(height: 14),
        if (_escucha)
          AnimatedScale(
            scale: _sonando ? 1.08 : 1,
            duration: const Duration(milliseconds: 200),
            child: Material(
              color: _sonando ? tx.primario : tx.verde100,
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: _reproducir,
                child: SizedBox(
                  width: 70,
                  height: 70,
                  child: Icon(Icons.volume_up_rounded, size: 36, color: _sonando ? tx.sobrePrimario : tx.primario),
                ),
              ),
            ),
          )
        else
          TarjetaPaso(
            child: Column(
              children: [
                Text(_esNumero ? 'Arma este número' : 'Lee la frase',
                    style: TextStyle(color: tx.textoSuave, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(_esNumero ? '${numeralDe(_palabra) ?? ''}' : _palabra.espanol,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: _esNumero ? 44 : 28, fontWeight: FontWeight.w900, color: tx.texto)),
                if (_esNumero) Text(_palabra.espanol, style: TextStyle(color: tx.textoSuave, fontSize: 16)),
              ],
            ),
          ),
        if (_resultado != true)
          AyudaRepaso(
            fallos: _fallos,
            nahuatl: _escucha ? _palabra.nahuatl : null,
            espanol: _escucha ? _palabra.espanol : null,
            respuesta: f.solucion.join(' '),
            onSaltar: () => widget.onSiguiente(false),
          ),
        const SizedBox(height: 16),
        // Zona donde se arma la respuesta
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 70),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: tx.fondo2,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: bordeArmado, width: 2),
          ),
          child: _elegidas.isEmpty
              ? Center(
                  child: Text('Toca las fichas para armar la frase',
                      style: TextStyle(color: tx.textoTenue, fontStyle: FontStyle.italic)))
              : Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final id in _elegidas)
                      FichaBoton(texto: _textoDe(id), onTap: _resultado == null ? () => _tocarFicha(id) : null),
                  ],
                ),
        ),
        const SizedBox(height: 16),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final op in f.fichas)
              FichaBoton(
                texto: op.texto,
                usada: _elegidas.contains(op.id),
                onTap: _resultado == null ? () => _tocarFicha(op.id) : null,
              ),
          ],
        ),
        if (_resultado == true && _escucha)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(_esDictado ? 'Significa: ${_palabra.espanol}' : 'Se dice: ${_palabra.nahuatl}',
                style: TextStyle(color: tx.textoSuave, fontWeight: FontWeight.w600)),
          ),
        const SizedBox(height: 18),
        if (_resultado == null)
          SizedBox(
            width: double.infinity,
            child: FilledButton(onPressed: _elegidas.isEmpty ? null : _comprobar, child: const Text('Comprobar')),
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
