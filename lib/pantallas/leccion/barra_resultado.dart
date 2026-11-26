// Barra de resultado (igual que BarraResultado de la web): aparece al comprobar la respuesta,
// verde si acertaste y roja si no, con Tany diciendo una frase distinta cada vez.
// También la ayuda del repaso general ("¿Necesitas ayuda?") tras varios intentos fallidos.
import 'package:flutter/material.dart';

import '../../servicios/audios.dart';
import '../../servicios/contenido.dart';
import '../../tema/colores.dart';
import '../../widgets/tany.dart';
import 'utilidades.dart';

const _titulosAcierto = ['¡Excelente!', '¡Muy bien!', '¡Perfecto!', '¡Bien hecho!', '¡Así se hace!', '¡Genial!', '¡Lo lograste!', '¡Correcto!'];
const _titulosError = [
  '¡Casi! Inténtalo de nuevo',
  '¡No te preocupes! Inténtalo nuevamente',
  '¡Ánimo! Corrígelo e inténtalo otra vez',
  '¡Sigue intentando!',
  '¡Ups! Revísalo con calma',
];

String _exclamar(String t) => RegExp(r'^[¡¿]').hasMatch(t) ? t : '¡$t!';

class BarraResultado extends StatefulWidget {
  const BarraResultado({
    super.key,
    required this.correcto,
    required this.textoBoton,
    required this.onPressed,
    this.detalle,
  });

  final bool correcto;
  final String textoBoton;
  final VoidCallback onPressed;
  final String? detalle;

  @override
  State<BarraResultado> createState() => _BarraResultadoState();
}

class _BarraResultadoState extends State<BarraResultado> {
  final _llave = GlobalKey();
  late final FraseTany? _frase = Contenido.frasesTany[VozTany.elegir(widget.correcto ? 'acierto' : 'error')];
  late final String _titulo = _armarTitulo();
  // Reacciones que van rotando, para que no sea siempre la misma
  late final String _estadoTany = widget.correcto
      ? _estadosAcierto[_turnoAcierto++ % _estadosAcierto.length]
      : _estadosError[_turnoError++ % _estadosError.length];
  static const _estadosAcierto = ['feliz', 'emocionada', 'agradecida', 'orgullosa', 'celebra', 'baila'];
  static const _estadosError = ['animo', 'timida', 'piensa'];
  static int _turnoAcierto = 0;
  static int _turnoError = 0;

  // El título es lo mismo que dice Tany (si la frase no trae texto, uno de los títulos escritos)
  String _armarTitulo() {
    final f = _frase;
    if (f != null && f.texto.isNotEmpty) return widget.correcto ? _exclamar(f.texto) : f.texto;
    return elegirAlAzar(widget.correcto ? _titulosAcierto : _titulosError);
  }

  @override
  void initState() {
    super.initState();
    final f = _frase;
    if (f != null) VozTany.decir([f.id]);
    // Que la barra quede a la vista aunque la actividad sea larga
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final c = _llave.currentContext;
      if (c != null) Scrollable.ensureVisible(c, duration: const Duration(milliseconds: 300), alignment: 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    final ok = widget.correcto;
    final fondo = ok
        ? (tx.oscuro ? const Color(0xFF173A26) : const Color(0xFFD7F5DD))
        : (tx.oscuro ? const Color(0xFF3A1C1A) : const Color(0xFFFDE4E1));
    final borde = ok ? const Color(0xFF9BD8A8) : const Color(0xFFF0B3AC);
    final colorTitulo = ok ? (tx.oscuro ? Tx.verde400 : Tx.verde900) : (tx.oscuro ? const Color(0xFFFFB4B4) : const Color(0xFFB3261E));

    return TweenAnimationBuilder<double>(
      key: _llave,
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutBack,
      builder: (context, v, hijo) => Transform.translate(offset: Offset(0, 40 * (1 - v)), child: Opacity(opacity: v.clamp(0.0, 1.0), child: hijo)),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: fondo,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: borde, width: 2),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Tany(tam: 78, estado: _estadoTany, entrada: ok ? 'zoom' : 'aparecer', dormir: false),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_titulo, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: colorTitulo)),
                      if (widget.detalle != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(widget.detalle!,
                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: tx.textoSuave)),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: ok ? (tx.oscuro ? Tx.verde400 : Tx.verde900) : const Color(0xFFB3261E),
                  foregroundColor: ok && tx.oscuro ? const Color(0xFF0C1712) : Colors.white,
                ),
                onPressed: widget.onPressed,
                child: Text(widget.textoBoton),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Le dice a los pasos si están en el repaso general (ahí aparece la ayuda tras 3 fallos)
class ContextoLeccion extends InheritedWidget {
  const ContextoLeccion({super.key, required this.esRepaso, required super.child});
  final bool esRepaso;

  static bool enRepaso(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ContextoLeccion>()?.esRepaso ?? false;

  @override
  bool updateShouldNotify(ContextoLeccion old) => old.esRepaso != esRepaso;
}

// "¿Necesitas ayuda?" del repaso general: ver cómo se escribe, qué significa o saltar la pregunta
class AyudaRepaso extends StatefulWidget {
  const AyudaRepaso({
    super.key,
    required this.fallos,
    required this.respuesta,
    required this.onSaltar,
    this.nahuatl,
    this.espanol,
  });

  static const desde = 3; // intentos fallidos para que aparezca

  final int fallos;
  final String respuesta;
  final VoidCallback onSaltar;
  final String? nahuatl;
  final String? espanol;

  @override
  State<AyudaRepaso> createState() => _AyudaRepasoState();
}

class _AyudaRepasoState extends State<AyudaRepaso> {
  String? _ver; // escribe | significa | respuesta

  @override
  Widget build(BuildContext context) {
    if (!ContextoLeccion.enRepaso(context) || widget.fallos < AyudaRepaso.desde) return const SizedBox.shrink();
    final tx = context.tx;

    Widget dato(String etiqueta, String valor) => Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text.rich(
            TextSpan(text: etiqueta, children: [
              TextSpan(text: valor, style: const TextStyle(fontWeight: FontWeight.w800)),
            ]),
            textAlign: TextAlign.center,
            style: TextStyle(color: tx.texto, fontSize: 15),
          ),
        );

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tx.naranja100,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Tx.naranja500.withValues(alpha: .4)),
      ),
      child: Column(
        children: [
          Text('¿Necesitas ayuda?', style: TextStyle(fontWeight: FontWeight.w800, color: tx.texto)),
          if (_ver == 'respuesta') ...[
            dato('La respuesta era: ', widget.respuesta),
            const SizedBox(height: 10),
            FilledButton(onPressed: widget.onSaltar, child: const Text('Continuar')),
          ] else ...[
            if (_ver == 'escribe' && widget.nahuatl != null) dato('Se escribe: ', widget.nahuatl!),
            if (_ver == 'significa' && widget.espanol != null) dato('Significa: ', widget.espanol!),
            Wrap(
              alignment: WrapAlignment.center,
              children: [
                if (widget.nahuatl != null)
                  TextButton(onPressed: () => setState(() => _ver = 'escribe'), child: const Text('Ver cómo se escribe')),
                if (widget.espanol != null)
                  TextButton(onPressed: () => setState(() => _ver = 'significa'), child: const Text('Ver qué significa')),
                TextButton(onPressed: () => setState(() => _ver = 'respuesta'), child: const Text('Saltar pregunta')),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

// Botón de opción: normal, seleccionado, correcto (verde) o incorrecto (rojo)
class BotonOpcion extends StatelessWidget {
  const BotonOpcion({
    super.key,
    required this.texto,
    required this.seleccionada,
    required this.resultado,
    required this.onTap,
    this.tamTexto = 19,
  });

  final String texto;
  final bool seleccionada;
  final bool? resultado; // null = sin comprobar · true = correcto · false = incorrecto
  final VoidCallback? onTap;
  final double tamTexto;

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    var borde = tx.borde;
    var fondo = tx.fondo2;
    if (seleccionada) {
      if (resultado == null) {
        borde = tx.primario;
        fondo = tx.verde200;
      } else if (resultado!) {
        borde = Tx.verde600;
        fondo = tx.oscuro ? const Color(0xFF1E4A31) : const Color(0xFFCDEED4);
      } else {
        borde = const Color(0xFFB3261E);
        fondo = tx.oscuro ? const Color(0xFF4A2220) : const Color(0xFFFDECEC);
      }
    }
    return AnimatedScale(
      scale: seleccionada && resultado == null ? 1.03 : 1,
      duration: const Duration(milliseconds: 150),
      child: Material(
        color: fondo,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            constraints: const BoxConstraints(minHeight: 66),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: borde, width: 2),
            ),
            child: Text(texto,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: tamTexto, fontWeight: FontWeight.w700, color: tx.texto)),
          ),
        ),
      ),
    );
  }
}

// Cuadrícula de 2 columnas para las opciones
class CuadriculaOpciones extends StatelessWidget {
  const CuadriculaOpciones({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, c) {
          final ancho = (c.maxWidth - 12) / 2;
          return Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [for (final h in children) SizedBox(width: ancho, child: h)],
          );
        },
      );
}

// Estado común de las actividades de "elige y comprueba"
mixin EstadoComprobar<T extends StatefulWidget> on State<T> {
  String? seleccion;
  bool? resultado; // null | true (correcto) | false (incorrecto)
  int fallos = 0;

  bool esCorrecta(String seleccion);

  void comprobar() {
    final s = seleccion;
    if (s == null) return;
    final ok = esCorrecta(s);
    setState(() {
      if (!ok) fallos++;
      resultado = ok;
    });
  }

  void reintentar() => setState(() {
        seleccion = null;
        resultado = null;
      });

  void elegir(String valor) {
    if (resultado != null) return;
    setState(() => seleccion = valor);
  }

  // "Comprobar" o la barra de resultado
  Widget pieComprobar(void Function(bool primerIntento) onSiguiente, {String? detalle}) {
    final r = resultado;
    if (r == null) {
      return SizedBox(
        width: double.infinity,
        child: FilledButton(onPressed: seleccion == null ? null : comprobar, child: const Text('Comprobar')),
      );
    }
    return BarraResultado(
      key: ValueKey('resultado-$fallos-$r'),
      correcto: r,
      detalle: detalle,
      textoBoton: r ? 'Continuar' : 'Intentar de nuevo',
      onPressed: r ? () => onSiguiente(fallos == 0) : reintentar,
    );
  }
}
