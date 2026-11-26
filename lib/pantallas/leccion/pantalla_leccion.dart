// Lección (igual que pages/Leccion.jsx): cabecera, barra de avance, un paso a la vez,
// Tany guiando y, al final, el resumen. Al terminar se guarda el progreso en el servidor
// con los aciertos de cada actividad (el mismo avance que en la web).
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../servicios/actividades.dart';
import '../../servicios/audios.dart';
import '../../servicios/contenido.dart';
import '../../servicios/progreso.dart';
import '../../tema/colores.dart';
import '../../widgets/comunes.dart';
import '../../widgets/tany.dart';
import 'barra_resultado.dart';
import 'fases.dart';
import 'paso_armar.dart';
import 'paso_color.dart';
import 'paso_completa.dart';
import 'paso_escritura.dart';
import 'paso_escucha.dart';
import 'paso_opcion.dart';
import 'paso_pendiente.dart';
import 'paso_unir.dart';
import 'resumen.dart';

class PantallaLeccion extends StatefulWidget {
  const PantallaLeccion({super.key, required this.categoriaId, required this.leccionId});
  final String categoriaId;
  final int leccionId;

  @override
  State<PantallaLeccion> createState() => _PantallaLeccionState();
}

class _PantallaLeccionState extends State<PantallaLeccion> {
  int _vuelta = 0; // sube al repasar la lección, para empezarla de nuevo

  @override
  Widget build(BuildContext context) {
    final categoria = Contenido.categorias[widget.categoriaId];
    final leccion = categoria?.lecciones.where((l) => l.id == widget.leccionId).firstOrNull;
    final volver = () => context.canPop() ? context.pop() : context.go('/categoria/${widget.categoriaId}/lecciones');

    if (categoria == null || leccion == null || !Contenido.tieneContenido(widget.categoriaId, widget.leccionId)) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Tany(tam: 180, mensaje: 'Esta lección estará lista muy pronto.'),
                const SizedBox(height: 16),
                FilledButton(onPressed: volver, child: const Text('Volver a las lecciones')),
              ],
            ),
          ),
        ),
      );
    }

    return _Reproductor(
      key: ValueKey('${widget.categoriaId}-${leccion.id}-$_vuelta'),
      categoriaId: widget.categoriaId,
      leccion: leccion,
      onVolver: volver,
      onRepasar: () => setState(() => _vuelta++),
    );
  }
}

class _Reproductor extends StatefulWidget {
  const _Reproductor({
    super.key,
    required this.categoriaId,
    required this.leccion,
    required this.onVolver,
    required this.onRepasar,
  });

  final String categoriaId;
  final LeccionInfo leccion;
  final VoidCallback onVolver;
  final VoidCallback onRepasar;

  @override
  State<_Reproductor> createState() => _ReproductorState();
}

class _ReproductorState extends State<_Reproductor> {
  late final List<String> _actividades =
      actividadesDe(widget.categoriaId, widget.leccion.id, esFinal: widget.leccion.esFinal);
  late final List<Palabra> _palabras = Contenido.palabrasDe(widget.categoriaId, widget.leccion.id);
  late final List<Fase> _fases = construirFases(
    _palabras,
    [for (final id in Contenido.lecciones[widget.categoriaId]!.keys) ...Contenido.palabrasDe(widget.categoriaId, id)],
    _actividades,
  );

  int _indice = 0;
  int _aciertosPrimero = 0;
  final Map<int, int> _aciertosPorActividad = {};
  bool _terminado = false;
  bool _huboPendientes = false;
  String? _saludo;

  @override
  void initState() {
    super.initState();
    VozTany.reiniciarLeccion();
    // Al empezar, Tany saluda y (si la lección empieza escuchando) da la instrucción de repetir
    final ids = [VozTany.elegir('inicioLeccion'), if (_fases.isNotEmpty && _fases.first.tipo == 'escuchar') VozTany.elegir('escucha')];
    VozTany.decir(ids, onFrase: (f) {
      if (mounted && _indice == 0 && f.texto.isNotEmpty) setState(() => _saludo = f.texto);
    });
  }

  @override
  void dispose() {
    Audios.detener();
    super.dispose();
  }

  int get _puntuables => _fases.where((f) => f.tipo != 'escuchar').length;
  int get _precision => _puntuables == 0 ? 100 : (_aciertosPrimero * 100 / _puntuables).round();

  // primerIntento: true si acertó a la primera (cuenta para la precisión)
  void _avanzar(bool primerIntento) {
    final fase = _fases[_indice];
    if (!_soportada(fase)) _huboPendientes = true; // actividad saltada: la lección no se guarda
    setState(() {
      if (primerIntento) {
        _aciertosPrimero++;
        if (fase.numero > 0) _aciertosPorActividad[fase.numero] = (_aciertosPorActividad[fase.numero] ?? 0) + 1;
      }
      if (_indice + 1 >= _fases.length) {
        _terminado = true;
        _guardar();
      } else {
        _indice++;
      }
    });
  }

  // Al terminar: se guarda en el servidor con los aciertos de cada actividad
  void _guardar() {
    if (_huboPendientes) return;
    final puntuables = _actividades.where((a) => a != 'escuchar').toList();
    Progreso.marcarCompletada(widget.categoriaId, widget.leccion.id, actividades: [
      for (var i = 0; i < puntuables.length; i++)
        {
          'tipo': puntuables[i].split('@').first,
          'aciertos': _aciertosPorActividad[i + 1] ?? 0,
          'total': _fases.where((f) => f.numero == i + 1).length,
        },
    ]);
  }

  // Pasos que ya están en Flutter (se van agregando en las partes 3B, 3C y 3D)
  static const _yaEnFlutter = {
    'escuchar', 'opcion', 'escuchaElige', 'leeElige', 'leeNahuatl', 'color',
    'unir', 'unirNumero', 'completa', 'armaNumero', 'escritura',
  };
  bool _soportada(Fase f) => _yaEnFlutter.contains(f.tipo);

  Widget _paso(Fase fase) {
    if (fase.tipo == 'escuchar') {
      return PasoEscucha(fase: fase, onContinuar: _avanzar, saludo: _indice == 0 ? _saludo : null, primero: _indice == 0);
    }
    final saludo = _indice == 0 ? _saludo : null;
    if (const ['opcion', 'escuchaElige', 'leeElige', 'leeNahuatl'].contains(fase.tipo)) {
      return PasoOpcion(fase: fase, onSiguiente: _avanzar, saludo: saludo);
    }
    switch (fase.tipo) {
      case 'color':
        return PasoColor(fase: fase, onSiguiente: _avanzar, saludo: saludo);
      case 'unir' || 'unirNumero':
        return PasoUnir(fase: fase, onSiguiente: _avanzar, saludo: saludo);
      case 'completa':
        return PasoCompleta(fase: fase, onSiguiente: _avanzar, saludo: saludo);
      case 'armaNumero':
        return PasoArmar(fase: fase, onSiguiente: _avanzar, saludo: saludo);
      case 'escritura':
        return PasoEscritura(fase: fase, onSiguiente: _avanzar, saludo: saludo);
    }
    return PasoPendiente(fase: fase, onSaltar: () => _avanzar(false));
  }

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    final total = _fases.length;
    final progreso = total == 0 ? 0.0 : _indice / total;
    final titulo = widget.leccion.esFinal ? widget.leccion.titulo : 'Lección ${widget.leccion.id}: ${widget.leccion.titulo}';

    return ContextoLeccion(
      esRepaso: widget.leccion.esFinal,
      child: Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: FondoDecorativo()),
          SafeArea(
            child: Column(
              children: [
                // ---------- Cabecera ----------
                Container(
                  padding: const EdgeInsets.fromLTRB(6, 6, 16, 10),
                  decoration: BoxDecoration(
                    color: tx.verde100,
                    borderRadius: const BorderRadius.vertical(bottom: Radius.circular(18)),
                    border: Border(bottom: BorderSide(color: tx.verde200, width: 2)),
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: 'Volver',
                        onPressed: widget.onVolver,
                        icon: Icon(Icons.arrow_back_rounded, color: tx.texto),
                      ),
                      Expanded(
                        child: Text(titulo,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17, color: tx.texto)),
                      ),
                    ],
                  ),
                ),
                if (!_terminado)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(end: progreso),
                        duration: const Duration(milliseconds: 300),
                        builder: (context, v, _) => LinearProgressIndicator(
                          value: v,
                          minHeight: 9,
                          color: tx.primario,
                          backgroundColor: tx.primario.withValues(alpha: .15),
                        ),
                      ),
                    ),
                  ),
                // ---------- Paso actual ----------
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 350),
                    transitionBuilder: (child, a) => FadeTransition(
                      opacity: a,
                      child: SlideTransition(
                        position: Tween(begin: const Offset(.08, 0), end: Offset.zero).animate(a),
                        child: child,
                      ),
                    ),
                    child: SingleChildScrollView(
                      key: ValueKey(_terminado ? 'fin' : _indice),
                      padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 480),
                          child: _terminado
                              ? ResumenLeccion(
                                  palabras: _palabras.length,
                                  precision: _precision,
                                  esFinal: widget.leccion.esFinal,
                                  guardada: !_huboPendientes,
                                  onContinuar: widget.onVolver,
                                  onRepasar: widget.onRepasar,
                                )
                              : _paso(_fases[_indice]),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
    );
  }
}
