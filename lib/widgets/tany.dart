// Tany, la mascota de Tanextli, animada por capas igual que en la web
// (components/MascotaAnimada.jsx + Mascota.jsx): parpadea, mira a los lados, mueve orejas,
// cola, brazo y cabeza, cambia de expresión y se duerme con "zzz" tras 20 s sin actividad.
//
// Uso:
//   Tany(estado: 'feliz')          una animación con nombre (feliz, celebra, animo, saludo…)
//   Tany(rutina: 'menu')           va cambiando de estado sola (rutinas de la web)
//   Tany(entrada: 'rebote')        cómo aparece: rebote | deslizar | asomar | zoom | aparecer
//   Tany(mensaje: '¡Hola!')        globo de diálogo que flota arriba sin mover el diseño
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../servicios/audios.dart';
import '../tema/colores.dart';
import 'tany/capas.dart';
import 'tany/estados.dart';
import 'tany/pintor.dart';

// Última vez que la persona tocó la pantalla (Tany se duerme tras 20 s sin actividad)
class ActividadTany {
  static DateTime ultima = DateTime.now();
  static void tocar() => ultima = DateTime.now();
}

class Tany extends StatefulWidget {
  const Tany({
    super.key,
    this.tam = 200,
    this.mensaje,
    this.estado,
    this.rutina,
    this.entrada,
    this.mirada,
    this.dormir = true,
    this.onDespertar,
  });

  final double tam;
  final String? mensaje; // texto del globo (null = sin globo)
  final String? estado; // animación con nombre o estado directo
  final String? rutina; // si se pone, se ignora "estado"
  final String? entrada;
  final List<double>? mirada; // [x, y] para forzar hacia dónde mira
  final bool dormir;
  final VoidCallback? onDespertar;

  @override
  State<Tany> createState() => _TanyState();
}

class _TanyState extends State<Tany> with SingleTickerProviderStateMixin {
  static const _dormirTras = Duration(seconds: 20);
  final AnimadorTany _a = AnimadorTany();
  final _azar = math.Random();
  late final Ticker _ticker;
  Duration _ultimo = Duration.zero;
  bool _lista = CapasTany.listas != null;

  Timer? _tRutina;
  int _paso = 0;
  Timer? _tMirada;
  Timer? _tOreja;
  Timer? _tDormir;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((transcurrido) {
      final dt = ((transcurrido - _ultimo).inMicroseconds / 1e6).clamp(0.0, .1);
      _ultimo = transcurrido;
      _a.avanzar(dt);
    })..start();
    _a.miradaForzada = widget.mirada;
    _aplicarEstado();
    if (_lista) {
      _a.empezarEntrada(widget.entrada);
    } else {
      CapasTany.cargar().then((_) {
        if (!mounted) return;
        setState(() => _lista = true);
        _a.empezarEntrada(widget.entrada);
      });
    }
    _programarOreja();
    _programarMirada();
    if (widget.dormir) {
      _tDormir = Timer.periodic(const Duration(seconds: 1), (_) => _revisarSueno());
    }
  }

  @override
  void didUpdateWidget(Tany viejo) {
    super.didUpdateWidget(viejo);
    _a.miradaForzada = widget.mirada;
    if (viejo.estado != widget.estado || viejo.rutina != widget.rutina) _aplicarEstado();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _tRutina?.cancel();
    _tMirada?.cancel();
    _tOreja?.cancel();
    _tDormir?.cancel();
    _a.dispose();
    super.dispose();
  }

  // ---------- Estado o rutina ----------
  void _aplicarEstado() {
    _tRutina?.cancel();
    final pasos = widget.rutina == null ? null : rutinasTany[widget.rutina!];
    if (pasos != null && pasos.isNotEmpty) {
      _paso = 0;
      _ponerPaso(pasos);
    } else {
      _cambiar(resolverEstadoTany(widget.estado ?? 'reposo'));
    }
  }

  void _ponerPaso(List<(String, int)> pasos) {
    final (nombre, ms) = pasos[_paso % pasos.length];
    _cambiar(resolverEstadoTany(nombre));
    _tRutina = Timer(Duration(milliseconds: ms), () {
      if (!mounted) return;
      _paso++;
      _ponerPaso(pasos);
    });
  }

  void _cambiar(String estado) {
    if (_a.dormida) return;
    _a.cambiarEstado(estado);
    _programarMirada();
  }

  // ---------- Vida propia: mira a los lados y mueve una oreja de vez en cuando ----------
  void _programarMirada() {
    _tMirada?.cancel();
    _a.miradaAzar = null;
    if (!_a.cfg.vivo || _a.dormida) return;
    _tMirada = Timer(Duration(milliseconds: 1800 + _azar.nextInt(3200)), () {
      if (!mounted) return;
      _a.miradaAzar = miradasAlAzar[_azar.nextInt(miradasAlAzar.length)];
      _tMirada = Timer(Duration(milliseconds: 900 + _azar.nextInt(1200)), () {
        if (!mounted) return;
        _programarMirada();
      });
    });
  }

  void _programarOreja() {
    _tOreja = Timer(Duration(milliseconds: 4000 + _azar.nextInt(6000)), () {
      if (!mounted) return;
      if (!_a.dormida) _a.moverOreja(_azar.nextBool() ? 'i' : 'd');
      _programarOreja();
    });
  }

  // ---------- Se duerme tras 20 s sin tocar la pantalla y despierta al tocarla ----------
  void _revisarSueno() {
    final inactiva = DateTime.now().difference(ActividadTany.ultima) > _dormirTras;
    if (inactiva && !_a.dormida) {
      _tRutina?.cancel();
      _a.cambiarEstado('sonolienta');
      _a.dormida = true;
      _a.inicioDormida = _a.tiempo;
      _a.miradaAzar = null;
      setState(() {});
    } else if (!inactiva && _a.dormida) {
      _a.dormida = false;
      _aplicarEstado();
      widget.onDespertar?.call();
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final mensaje = _a.dormida ? null : widget.mensaje;
    return SizedBox(
      width: widget.tam,
      height: widget.tam,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: AnimatedOpacity(
              opacity: _lista ? 1 : 0,
              duration: const Duration(milliseconds: 350),
              child: AnimatedBuilder(
                animation: _a,
                builder: (context, hijo) {
                  final ent = _a.entrada == null ? null : entradasTany[_a.entrada!];
                  final op = ent == null ? 1.0 : muestrear(ent, _a.tiempo - _a.inicioEntrada).op;
                  return Opacity(opacity: op.clamp(0.0, 1.0), child: hijo);
                },
                child: RepaintBoundary(
                  child: CustomPaint(painter: PintorTany(_a, oscuro: context.tx.oscuro)),
                ),
              ),
            ),
          ),
          // El globo flota arriba de Tany sin empujar ni encimar el diseño
          Positioned(
            bottom: widget.tam + 2,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              transitionBuilder: (child, a) => ScaleTransition(
                scale: a,
                alignment: Alignment.bottomCenter,
                child: FadeTransition(opacity: a, child: child),
              ),
              child: mensaje == null
                  ? const SizedBox.shrink(key: ValueKey('sin-globo'))
                  : GloboTany(mensaje, key: ValueKey(mensaje)),
            ),
          ),
        ],
      ),
    );
  }
}

// Globo de diálogo de Tany con su colita
class GloboTany extends StatelessWidget {
  const GloboTany(this.texto, {super.key});
  final String texto;

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    final fondo = tx.oscuro ? tx.fondo2 : Colors.white;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          constraints: const BoxConstraints(maxWidth: 220),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: fondo,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: tx.borde),
            boxShadow: const [BoxShadow(color: Color(0x2E0F2E22), blurRadius: 24, offset: Offset(0, 10))],
          ),
          child: Text(
            texto,
            textAlign: TextAlign.center,
            style: TextStyle(color: tx.texto, fontWeight: FontWeight.w700, fontSize: 14, height: 1.3),
          ),
        ),
        CustomPaint(size: const Size(18, 9), painter: _Colita(fondo, tx.borde)),
      ],
    );
  }
}

class _Colita extends CustomPainter {
  _Colita(this.fondo, this.borde);
  final Color fondo;
  final Color borde;

  @override
  void paint(Canvas canvas, Size s) {
    final p = Path()
      ..moveTo(0, 0)
      ..lineTo(s.width / 2, s.height)
      ..lineTo(s.width, 0);
    canvas.drawPath(p, Paint()..color = fondo);
    canvas.drawPath(p, Paint()
      ..color = borde
      ..style = PaintingStyle.stroke);
  }

  @override
  bool shouldRepaint(_Colita old) => old.fondo != fondo || old.borde != borde;
}

// Tany que dice una frase del grupo al abrir la pantalla (igual que useLobita de la web)
// y muestra el texto en su globo durante unos segundos.
class TanyHablando extends StatefulWidget {
  const TanyHablando({
    super.key,
    required this.grupo,
    this.tam = 160,
    this.ms = 5000,
    this.estado,
    this.rutina,
    this.entrada,
  });
  final String grupo;
  final double tam;
  final int ms;
  final String? estado;
  final String? rutina;
  final String? entrada;

  @override
  State<TanyHablando> createState() => _TanyHablandoState();
}

class _TanyHablandoState extends State<TanyHablando> {
  String? _globo;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    VozTany.decir([VozTany.elegir(widget.grupo)], onFrase: (f) {
      if (!mounted || f.texto.isEmpty) return;
      _t?.cancel();
      setState(() => _globo = f.texto);
      _t = Timer(Duration(milliseconds: widget.ms), () {
        if (mounted) setState(() => _globo = null);
      });
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    Audios.detener();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Tany(
        tam: widget.tam,
        mensaje: _globo,
        estado: widget.estado,
        rutina: widget.rutina,
        entrada: widget.entrada,
      );
}
