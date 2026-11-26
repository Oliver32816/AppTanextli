// Tarjeta de sección con encabezado (ícono, título y subtítulo), como .pf-tarjeta de la web.
import 'package:flutter/material.dart';

import '../tema/colores.dart';
import 'comunes.dart';

class TarjetaSeccion extends StatelessWidget {
  const TarjetaSeccion({
    super.key,
    required this.icono,
    required this.titulo,
    required this.subtitulo,
    required this.children,
    this.extra,
    this.retraso = 0,
    this.borde,
  });

  final String icono;
  final String titulo;
  final String subtitulo;
  final List<Widget> children;
  final Widget? extra; // algo a la derecha del encabezado (por ejemplo "3 de 12")
  final int retraso;
  final Color? borde;

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    return Aparecer(
      retraso: retraso,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: tx.fondo2,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: borde ?? tx.borde, width: borde == null ? 1 : 1.5),
          boxShadow: const [BoxShadow(color: Color(0x0F0F2E22), blurRadius: 16, offset: Offset(0, 6))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: tx.verde100, borderRadius: BorderRadius.circular(13)),
                  child: Text(icono, style: const TextStyle(fontSize: 21)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(titulo, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: tx.texto)),
                      Text(subtitulo, style: TextStyle(color: tx.textoSuave, fontSize: 13.5)),
                    ],
                  ),
                ),
                if (extra != null) extra!,
              ],
            ),
            const SizedBox(height: 14),
            ...children,
          ],
        ),
      ),
    );
  }
}

// Pastilla con un número a la derecha del encabezado
class Contador extends StatelessWidget {
  const Contador(this.texto, {super.key});
  final String texto;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(color: context.tx.verde100, borderRadius: BorderRadius.circular(99)),
        child: Text(texto, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5, color: context.tx.primario)),
      );
}

// Número que sube poco a poco hasta su valor
class NumeroAnimado extends StatelessWidget {
  const NumeroAnimado(this.valor, {super.key, this.estilo, this.sufijo = '', this.ms = 900});
  final int valor;
  final TextStyle? estilo;
  final String sufijo;
  final int ms;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: valor.toDouble()),
        duration: Duration(milliseconds: ms),
        curve: Curves.easeOutCubic,
        builder: (context, v, _) => Text('${v.round()}$sufijo', style: estilo),
      );
}
