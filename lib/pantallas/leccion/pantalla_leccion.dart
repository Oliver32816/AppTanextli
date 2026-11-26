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
import 'paso_familia.dart';
import 'paso_opcion.dart';
import 'pantallas_repaso.dart';
import 'piezas.dart';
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
                const Tany(tam: 180, estado: 'timida', mensaje: 'Esta lección estará lista muy pronto.'),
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
  // Actividades que se califican (todas menos "Escucha y repite"), con cuántas preguntas tiene cada una
  late final List<ActividadRepaso> _resumenActividades = [
    for (final (i, entrada) in _actividades.where((a) => a != 'escuchar').indexed)
      ActividadRepaso(
        tipo: entrada.split('@').first,
        numero: i + 1,
        total: _fases.where((f) => f.numero == i + 1).length,
      ),
  ];

  int _indice = 0;
  int _aciertosPrimero = 0;
  final Map<int, int> _aciertosPorActividad = {};
  bool _terminado = false;
  bool _huboPendientes = false;
  String? _saludo;
  // Repaso general: actividad en curso (null = tarjetas) y actividades ya terminadas
  int? _activa;
  final Set<int> _hechas = {};

  bool get _esRepaso => widget.leccion.esFinal;
  bool get _enIntro => _esRepaso && _activa == null && !_terminado;

  @override
  void initState() {
    super.initState();
    VozTany.reiniciarLeccion();
    // Al empezar, Tany saluda y (si la lección empieza escuchando) da la instrucción de repetir
    final ids = [
      VozTany.elegir('inicioLeccion'),
      if (!_esRepaso && _fases.isNotEmpty && _fases.first.tipo == 'escuchar') VozTany.elegir('escucha'),
    ];
    VozTany.decir(ids, onFrase: (f) {
      if (mounted && f.texto.isNotEmpty) setState(() => _saludo = f.texto);
    });
    // El saludo se queda solo unos segundos
    Future<void>.delayed(const Duration(seconds: 7), () {
      if (mounted) setState(() => _saludo = null);
    });
  }

  @override
  void dispose() {
    Audios.detener();
    super.dispose();
  }

  int get _puntuables => _fases.where((f) => f.tipo != 'escuchar').length;
  int get _precision => _puntuables == 0 ? 100 : (_aciertosPrimero * 100 / _puntuables).round();
  int get _porcentajeRepaso {
    final total = _resumenActividades.fold(0, (s, a) => s + a.total);
    final aciertos = _aciertosPorActividad.values.fold(0, (s, n) => s + n);
    return total == 0 ? 100 : (aciertos * 100 / total).round();
  }

  void _empezarActividad(int numero) {
    setState(() {
      _aciertosPorActividad[numero] = 0; // si la repite, empieza de cero
      _indice = _fases.indexWhere((f) => f.numero == numero);
      _activa = numero;
      _saludo = null;
    });
  }

  // primerIntento: true si acertó a la primera (cuenta para la precisión)
  void _avanzar(bool primerIntento) {
    final fase = _fases[_indice];
    if (!_soportada(fase)) _huboPendientes = true; // actividad saltada: la lección no se guarda
    setState(() {
      if (primerIntento) {
        _aciertosPrimero++;
        if (fase.numero > 0) _aciertosPorActividad[fase.numero] = (_aciertosPorActividad[fase.numero] ?? 0) + 1;
      }

      // Repaso: al acabar una actividad se regresa a las tarjetas
      final siguiente = _indice + 1 < _fases.length ? _fases[_indice + 1] : null;
      if (_esRepaso && (siguiente == null || siguiente.numero != fase.numero)) {
        _hechas.add(fase.numero);
        _activa = null;
        if (_hechas.length >= _resumenActividades.length) {
          _terminado = true;
          _guardar();
        }
        return;
      }

      if (siguiente == null) {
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
    Progreso.marcarCompletada(widget.categoriaId, widget.leccion.id, actividades: [
      for (final a in _resumenActividades)
        {'tipo': a.tipo, 'aciertos': _aciertosPorActividad[a.numero] ?? 0, 'total': a.total},
    ]);
  }

  static const _yaEnFlutter = {
    'escuchar', 'opcion', 'escuchaElige', 'leeElige', 'leeNahuatl', 'color',
    'unir', 'unirNumero', 'completa', 'armaNumero', 'armar', 'escritura', 'pareja', 'verdaderoFalso',
  };
  bool _soportada(Fase f) => _yaEnFlutter.contains(f.tipo);

  Widget _paso(Fase fase) {
    final saludo = _indice == 0 && !_esRepaso ? _saludo : null;
    if (fase.tipo == 'escuchar') {
      return PasoEscucha(fase: fase, onContinuar: _avanzar, saludo: saludo, primero: _indice == 0);
    }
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
      case 'armaNumero' || 'armar':
        return PasoArmar(fase: fase, onSiguiente: _avanzar, saludo: saludo);
      case 'escritura':
        return PasoEscritura(fase: fase, onSiguiente: _avanzar, saludo: saludo);
      case 'pareja':
        return PasoPareja(fase: fase, onSiguiente: _avanzar, saludo: saludo);
      case 'verdaderoFalso':
        return PasoVerdaderoFalso(fase: fase, onSiguiente: _avanzar, saludo: saludo);
    }
    return PasoPendiente(fase: fase, onSaltar: () => _avanzar(false));
  }

  Widget _contenido() {
    if (_enIntro) {
      return IntroRepaso(
        actividades: _resumenActividades,
        hechas: _hechas,
        aciertos: _aciertosPorActividad,
        onEmpezar: _empezarActividad,
        saludo: _saludo,
      );
    }
    if (_terminado && _esRepaso) {
      return ResumenRepaso(
        actividades: _resumenActividades,
        aciertos: _aciertosPorActividad,
        porcentaje: _porcentajeRepaso,
        guardada: !_huboPendientes,
        onContinuar: widget.onVolver,
        onInicio: () => context.go('/menu'),
        onProgreso: () => context.go('/perfil'),
      );
    }
    if (_terminado) {
      return ResumenLeccion(
        palabras: _palabras.length,
        precision: _precision,
        esFinal: widget.leccion.esFinal,
        guardada: !_huboPendientes,
        onContinuar: widget.onVolver,
        onRepasar: widget.onRepasar,
      );
    }
    return _paso(_fases[_indice]);
  }

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    final total = _fases.length;
    // Avance: en el repaso se mide solo dentro de la actividad en curso
    var progreso = total == 0 ? 0.0 : _indice / total;
    final activa = _activa;
    if (_esRepaso && activa != null) {
      final inicio = _fases.indexWhere((f) => f.numero == activa);
      final cantidad = _fases.where((f) => f.numero == activa).length;
      progreso = cantidad == 0 ? 0.0 : (_indice - inicio) / cantidad;
    }
    final titulo = widget.leccion.esFinal ? widget.leccion.titulo : 'Lección ${widget.leccion.id}: ${widget.leccion.titulo}';
    final claveContenido = _enIntro ? 'inicio' : (_terminado ? 'fin' : 'paso-$_indice');

    return RutinaLeccion(
      rutina: const ['familia', 'colores', 'numeros', 'frases'].contains(widget.categoriaId) ? widget.categoriaId : 'leccion',
      child: ContextoLeccion(
      esRepaso: _esRepaso,
      child: PopScope(
        // En el repaso, "atrás" dentro de una actividad regresa a las tarjetas
        canPop: !(_esRepaso && _activa != null && !_terminado),
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) setState(() => _activa = null);
        },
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
                            onPressed: _esRepaso && _activa != null && !_terminado
                                ? () => setState(() => _activa = null)
                                : widget.onVolver,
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
                    if (!_terminado && !_enIntro)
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
                          key: ValueKey(claveContenido),
                          padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 480),
                              child: _contenido(),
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
      ),
    ),
    );
  }
}
