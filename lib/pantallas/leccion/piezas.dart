// Piezas compartidas por los pasos de la lección: zona de Tany, tarjeta, botón de audio,
// muestra de color y botón de "Continuar".
import 'package:flutter/material.dart';

import '../../servicios/audios.dart';
import '../../tema/colores.dart';
import '../../widgets/tany.dart';

// Rutina de Tany en la lección: la de su categoría (familia, colores, números, frases)
class RutinaLeccion extends InheritedWidget {
  const RutinaLeccion({super.key, required this.rutina, required super.child});
  final String rutina;

  static String de(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<RutinaLeccion>()?.rutina ?? 'leccion';

  @override
  bool updateShouldNotify(RutinaLeccion old) => old.rutina != rutina;
}

// Tany arriba de la actividad con su globo (espacio fijo para que la actividad no brinque)
class ZonaTany extends StatelessWidget {
  const ZonaTany({super.key, this.mensaje, this.estado, this.alto = 200, this.tam = 110});
  final String? mensaje;
  final String? estado; // si no se pone, usa la rutina de la categoría
  final double alto;
  final double tam;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: alto,
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Tany(
            tam: tam,
            mensaje: mensaje,
            estado: estado,
            rutina: estado == null ? RutinaLeccion.de(context) : null,
          ),
        ),
      );
}

// Tarjeta blanca donde va la actividad (lp-tarjeta)
class TarjetaPaso extends StatelessWidget {
  const TarjetaPaso({super.key, required this.child, this.padding = const EdgeInsets.all(22)});
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: tx.fondo2,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: tx.borde, width: 1.5),
        boxShadow: const [BoxShadow(color: Color(0x140F2E22), blurRadius: 18, offset: Offset(0, 8))],
      ),
      child: child,
    );
  }
}

// Título "Actividad 2 de 3" + nombre de la actividad
class TituloActividad extends StatelessWidget {
  const TituloActividad({super.key, required this.numero, required this.de, required this.titulo});
  final int numero;
  final int de;
  final String titulo;

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    return Column(
      children: [
        if (numero > 0)
          Text('ACTIVIDAD $numero DE $de',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1.2, color: tx.textoTenue)),
        const SizedBox(height: 2),
        Text(titulo,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: tx.texto)),
      ],
    );
  }
}

// Botón cuadrado con bocina que reproduce un audio del servidor
class BotonAudio extends StatefulWidget {
  const BotonAudio({super.key, required this.audio, this.tam = 60, this.alAparecer = false});
  final String? audio;
  final double tam;
  final bool alAparecer; // suena solo al abrir el paso

  @override
  State<BotonAudio> createState() => _BotonAudioState();
}

class _BotonAudioState extends State<BotonAudio> {
  bool _sonando = false;
  bool _aviso = false;

  @override
  void initState() {
    super.initState();
    if (widget.alAparecer) WidgetsBinding.instance.addPostFrameCallback((_) => _tocar());
  }

  Future<void> _tocar() async {
    if (widget.audio == null) {
      setState(() => _aviso = true);
      return;
    }
    setState(() {
      _sonando = true;
      _aviso = false;
    });
    await Audios.reproducir(widget.audio);
    if (mounted) setState(() => _sonando = false);
  }

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedScale(
          scale: _sonando ? 1.08 : 1,
          duration: const Duration(milliseconds: 200),
          child: Material(
            color: _sonando ? tx.primario : tx.verde100,
            borderRadius: BorderRadius.circular(widget.tam * .26),
            child: InkWell(
              borderRadius: BorderRadius.circular(widget.tam * .26),
              onTap: _tocar,
              child: SizedBox(
                width: widget.tam,
                height: widget.tam,
                child: Icon(Icons.volume_up_rounded,
                    size: widget.tam * .5, color: _sonando ? tx.sobrePrimario : tx.primario),
              ),
            ),
          ),
        ),
        if (_aviso)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text('No se pudo reproducir el audio.', style: TextStyle(color: Tx.rojo500, fontSize: 13)),
          ),
      ],
    );
  }
}

// Muestra de color (lecciones de Colores)
class MuestraColor extends StatelessWidget {
  const MuestraColor({super.key, required this.hex, this.tam = 76});
  final String hex;
  final double tam;

  @override
  Widget build(BuildContext context) => Container(
        width: tam,
        height: tam,
        decoration: BoxDecoration(
          color: colorDesdeHex(hex),
          borderRadius: BorderRadius.circular(tam * .28),
          border: Border.all(color: context.tx.borde, width: 2),
          boxShadow: const [BoxShadow(color: Color(0x220F2E22), blurRadius: 12, offset: Offset(0, 6))],
        ),
      );
}

Color colorDesdeHex(String hex) {
  final limpio = hex.replaceFirst('#', '');
  return Color(int.parse(limpio.length == 6 ? 'FF$limpio' : limpio, radix: 16));
}

// "Continuar" grande al final de cada paso
class BotonPaso extends StatelessWidget {
  const BotonPaso({super.key, required this.texto, required this.onPressed});
  final String texto;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        child: FilledButton(onPressed: onPressed, child: Text(texto)),
      );
}

// Ficha para tocar ("Completa la frase", "Arma el número", "Escucha y selecciona")
class FichaBoton extends StatelessWidget {
  const FichaBoton({super.key, required this.texto, required this.onTap, this.usada = false});
  final String texto;
  final VoidCallback? onTap;
  final bool usada; // ya se puso en la frase: queda como hueco tenue

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 180),
      opacity: usada ? .35 : 1,
      child: Material(
        color: usada ? tx.verde100 : tx.fondo2,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: usada ? null : onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border(
                top: BorderSide(color: tx.borde, width: 1.5),
                left: BorderSide(color: tx.borde, width: 1.5),
                right: BorderSide(color: tx.borde, width: 1.5),
                bottom: BorderSide(color: tx.borde, width: 4),
              ),
            ),
            child: Text(texto, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: tx.texto)),
          ),
        ),
      ),
    );
  }
}

// La "imagen" de un número: el número grande y puntos que muestran la cantidad
class ImagenNumero extends StatelessWidget {
  const ImagenNumero({super.key, required this.numero});
  final int numero;

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('$numero', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: tx.primario, height: 1)),
        const SizedBox(height: 5),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 3,
          runSpacing: 3,
          children: [
            for (var i = 0; i < numero; i++)
              Container(
                width: 7,
                height: 7,
                decoration: const BoxDecoration(color: Tx.naranja500, shape: BoxShape.circle),
              ),
          ],
        ),
      ],
    );
  }
}
