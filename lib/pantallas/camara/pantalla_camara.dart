// XAR Náhuatl (igual que pages/Camara.jsx): la cámara reconoce objetos y animales,
// muestra su nombre en náhuatl sobre la imagen y Tany te acompaña.
// Las palabras que descubres se guardan en "Tu colección".
import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../servicios/almacen.dart';
import '../../tema/colores.dart';
import '../../widgets/tany.dart';
import 'detector.dart';
import 'objetos_camara.dart';
import 'seguidor.dart';
import 'vocabulario_camara.dart';

const _claveColeccion = 'tanextli_xar_coleccion';
const _claveAjustes = 'tanextli_xar_ajustes_v3';
const _cadaMs = 110; // revisiones por segundo (deja respirar al celular)

class _Visible {
  _Visible(this.objeto, this.traduccion);
  final ObjetoSeguido objeto;
  final Traduccion traduccion;
}

class PantallaCamara extends StatefulWidget {
  const PantallaCamara({super.key});

  @override
  State<PantallaCamara> createState() => _PantallaCamaraState();
}

class _PantallaCamaraState extends State<PantallaCamara> with WidgetsBindingObserver {
  final _detector = DetectorObjetos();
  final _seguidor = SeguidorObjetos();
  CameraController? _control;
  CameraDescription? _camara;

  String _estado = 'cargando'; // cargando | lista | error
  String? _error; // permiso | sinCamara | modelo | otro
  bool _frontal = false;
  bool _pausada = false;
  bool _ocupado = false;
  String? _fallo; // último error al analizar un cuadro (se muestra para poder corregirlo)
  int _fallos = 0;
  DateTime _ultimo = DateTime.fromMillisecondsSinceEpoch(0);

  List<_Visible> _objetos = [];
  DateTime _sinNadaDesde = DateTime.now();
  List<({String espanol, String nahuatl})> _coleccion = [];
  final List<Traduccion> _vistasSesion = [];
  ({String espanol, String nahuatl})? _nueva;
  Timer? _tNueva;
  Timer? _tic;

  bool _verPersonas = false;
  bool _sinFiltro = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    final ajustes = Almacen.json(_claveAjustes);
    if (ajustes is Map) {
      _verPersonas = ajustes['verPersonas'] == true;
      _sinFiltro = ajustes['sinFiltro'] == true;
    }
    final guardada = Almacen.json(_claveColeccion);
    if (guardada is List) {
      _coleccion = [
        for (final p in guardada)
          if (p is Map) (espanol: '${p['espanol']}', nahuatl: '${p['nahuatl']}'),
      ];
    }
    // Para "¿Qué tienes ahí?" cuando pasa un rato sin ver nada
    _tic = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
    _encender();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    _tNueva?.cancel();
    _tic?.cancel();
    _apagar();
    _detector.cerrar();
    super.dispose();
  }

  // Si la app se va a segundo plano se apaga la cámara; al volver se enciende otra vez
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive || state == AppLifecycleState.paused) {
      _apagar();
    } else if (state == AppLifecycleState.resumed && _control == null && !_encendiendo && _estado != 'error') {
      _encender();
    }
  }

  void _guardarAjustes() =>
      Almacen.guardarJson(_claveAjustes, {'verPersonas': _verPersonas, 'sinFiltro': _sinFiltro});

  Future<void> _apagar() async {
    final c = _control;
    _control = null;
    if (c == null) return;
    try {
      if (c.value.isStreamingImages) await c.stopImageStream();
    } catch (_) {}
    await c.dispose();
  }

  bool _encendiendo = false;

  Future<void> _encender() async {
    if (_encendiendo) return;
    _encendiendo = true;
    try {
      await _encenderCamara();
    } finally {
      _encendiendo = false;
    }
  }

  Future<void> _encenderCamara() async {
    setState(() {
      _estado = 'cargando';
      _error = null;
    });
    try {
      await Future.wait([_detector.cargar(), VocabularioCamara.cargar()]);
    } catch (e) {
      debugPrint('[Tanextli] XAR no cargó el modelo: $e');
      if (mounted) {
        setState(() {
          _estado = 'error';
          _error = 'modelo';
        });
      }
      return;
    }
    try {
      final camaras = await availableCameras();
      if (camaras.isEmpty) throw CameraException('sinCamara', '');
      final direccion = _frontal ? CameraLensDirection.front : CameraLensDirection.back;
      final camara = camaras.firstWhere((c) => c.lensDirection == direccion, orElse: () => camaras.first);
      final control = CameraController(
        camara,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.yuv420,
      );
      await control.initialize();
      if (!mounted) {
        await control.dispose();
        return;
      }
      _camara = camara;
      _control = control;
      _seguidor.limpiar();
      await control.startImageStream(_procesar);
      setState(() {
        _estado = 'lista';
        _pausada = false;
        _sinNadaDesde = DateTime.now();
      });
    } on CameraException catch (e) {
      if (!mounted) return;
      setState(() {
        _estado = 'error';
        _error = e.code.startsWith('CameraAccess')
            ? 'permiso'
            : e.code == 'sinCamara'
                ? 'sinCamara'
                : 'otro';
      });
    }
  }

  Future<void> _cambiarCamara() async {
    await _apagar();
    setState(() {
      _frontal = !_frontal;
      _objetos = [];
    });
    await _encender();
  }

  void _procesar(CameraImage imagen) {
    if (_ocupado || _pausada || !mounted) return;
    final ahora = DateTime.now();
    if (ahora.difference(_ultimo).inMilliseconds < _cadaMs) return;
    _ultimo = ahora;
    _ocupado = true;
    try {
      var detecciones = _detector.detectar(imagen, _camara?.sensorOrientation ?? 90);
      if (!_verPersonas) detecciones = detecciones.where((d) => d.nombre != 'person').toList();
      final estables = _seguidor.actualizar(detecciones, sinFiltro: _sinFiltro);
      final visibles = [for (final o in estables) _Visible(o, VocabularioCamara.traducir(o.nombre))];
      setState(() {
        if (_objetos.isNotEmpty && visibles.isEmpty) _sinNadaDesde = DateTime.now();
        _objetos = visibles;
      });
      _revisarColeccion();
      _fallos = 0;
      if (_fallo != null) setState(() => _fallo = null);
    } catch (e) {
      // un cuadro con error no detiene la cámara; si se repite, se muestra el motivo
      _fallos++;
      if (_fallos == 1 || _fallos % 50 == 0) debugPrint('[Tanextli] XAR error en cuadro: $e');
      if (_fallos >= 5 && _fallo == null && mounted) setState(() => _fallo = '$e');
    } finally {
      _ocupado = false;
    }
  }

  // Lista sin repetidos (el más grande primero)
  List<_Visible> get _lista {
    final ordenados = [..._objetos]
      ..sort((a, b) => (b.objeto.caja.ancho * b.objeto.caja.alto).compareTo(a.objeto.caja.ancho * a.objeto.caja.alto));
    final vistos = <String>{};
    return [for (final o in ordenados) if (vistos.add(o.traduccion.espanol)) o];
  }

  // Palabras en náhuatl descubiertas con la cámara (solo objetos ya seguros, vistos ~0.5 s)
  void _revisarColeccion() {
    final seguras = _lista.where((o) => o.objeto.vistas >= 7).map((o) => o.traduccion).toList();
    if (seguras.isEmpty) return;
    for (final t in seguras) {
      if (!_vistasSesion.any((p) => p.espanol == t.espanol)) {
        _vistasSesion.insert(0, t);
        if (_vistasSesion.length > 16) _vistasSesion.removeLast();
      }
    }
    final nuevas = seguras.where((t) => t.nahuatl != null && !_coleccion.any((p) => p.espanol == t.espanol)).toList();
    if (nuevas.isEmpty) return;
    setState(() {
      _coleccion = [for (final t in nuevas) (espanol: t.espanol, nahuatl: t.nahuatl!), ..._coleccion];
      _nueva = (espanol: nuevas.first.espanol, nahuatl: nuevas.first.nahuatl!);
    });
    Almacen.guardarJson(_claveColeccion, [for (final p in _coleccion) {'espanol': p.espanol, 'nahuatl': p.nahuatl}]);
    _tNueva?.cancel();
    _tNueva = Timer(const Duration(milliseconds: 3200), () {
      if (mounted) setState(() => _nueva = null);
    });
  }

  Future<void> _alternarPausa() async {
    final c = _control;
    if (c == null) return;
    if (_pausada) {
      await c.resumePreview();
    } else {
      await c.pausePreview();
    }
    setState(() => _pausada = !_pausada);
  }

  // Qué hace y qué dice Tany
  (String, String) get _tany {
    if (_estado == 'error') return ('error', '¡Ups! Algo pasó con la cámara.');
    if (_estado == 'cargando') return ('piensa', 'Preparando mis ojos… 👀');
    if (_pausada) return ('escucha', 'Tómate tu tiempo para leer.');
    final nueva = _nueva;
    if (nueva != null) return ('celebra', '¡Nueva palabra! ${nueva.nahuatl} = ${nueva.espanol.toLowerCase()} ✨');
    final lista = _lista;
    if (lista.isEmpty) {
      return DateTime.now().difference(_sinNadaDesde).inSeconds > 9
          ? ('curiosa', '¿Qué tienes ahí? Acércame algo a la cámara.')
          : ('curiosa', 'Estoy observando… muéstrame un objeto o un animal.');
    }
    if (lista.length > 1) return ('emocionada', '¡Veo ${lista.length} cosas! Mira sus nombres.');
    final t = lista.first.traduccion;
    if (t.nahuatl != null) return ('feliz', '¡Eso es ${t.nahuatl}! Así se dice ${t.espanol.toLowerCase()}.');
    return ('piensa', 'Mmm… «${t.espanol}» todavía no la sé en náhuatl.');
  }

  @override
  Widget build(BuildContext context) {
    final lista = _lista;
    final (estadoTany, textoTany) = _tany;
    final control = _control;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Column(
        children: [
          // ================= Imagen de la cámara =================
          Expanded(
            child: LayoutBuilder(builder: (context, area) {
              return Stack(
                fit: StackFit.expand,
                children: [
                  if (control != null && control.value.isInitialized) _vista(control, area),
                  if (control != null && control.value.isInitialized)
                    ..._marcas(control, area),
                  if (_estado == 'lista' && lista.isEmpty && !_pausada) const _Mira(),
                  // Barra superior
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Row(
                          children: [
                            _BotonRedondo(
                              icono: Icons.arrow_back_rounded,
                              onTap: () => context.canPop() ? context.pop() : context.go('/menu'),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        width: 9,
                                        height: 9,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: _estado == 'lista' && !_pausada ? Tx.verde400 : Colors.white38,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      const Text('XAR Náhuatl',
                                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 17)),
                                    ],
                                  ),
                                  Text(
                                    _estado == 'lista'
                                        ? (_pausada
                                            ? 'Imagen en pausa'
                                            : lista.isEmpty
                                                ? 'Observando…'
                                                : '${lista.length} ${lista.length == 1 ? 'cosa' : 'cosas'} a la vista')
                                        : _estado == 'error'
                                            ? 'Sin cámara'
                                            : 'Preparando…',
                                    style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                                  ),
                                ],
                              ),
                            ),
                            _BotonRedondo(
                              icono: Icons.cameraswitch_rounded,
                              onTap: _estado == 'error' ? null : _cambiarCamara,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (_fallo != null)
                    Positioned(
                      left: 12,
                      right: 12,
                      bottom: 12,
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xCC5A1D1D),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'No pude analizar la imagen: $_fallo',
                          maxLines: 4,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontSize: 12),
                        ),
                      ),
                    ),
                  if (_nueva != null)
                    Positioned(
                      top: 90,
                      left: 30,
                      right: 30,
                      child: TweenAnimationBuilder<double>(
                        key: ValueKey(_nueva!.espanol),
                        tween: Tween(begin: 0, end: 1),
                        duration: const Duration(milliseconds: 500),
                        curve: Curves.elasticOut,
                        builder: (context, v, hijo) => Transform.scale(scale: v, child: hijo),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 20)],
                          ),
                          child: Column(
                            children: [
                              const Text('✦ ✧ ✦', style: TextStyle(color: Tx.naranja500)),
                              const Text('¡Nueva palabra en tu colección!',
                                  style: TextStyle(color: Tx.verde700, fontWeight: FontWeight.w700, fontSize: 12.5)),
                              Text(_nueva!.nahuatl,
                                  style: const TextStyle(color: Tx.verde900, fontSize: 28, fontWeight: FontWeight.w900)),
                              Text(_nueva!.espanol, style: const TextStyle(color: Colors.black54)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  if (_estado == 'cargando')
                    const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(color: Colors.white),
                          SizedBox(height: 12),
                          Text('Preparando la cámara…', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                          Text('La primera vez tarda unos segundos.', style: TextStyle(color: Colors.white70)),
                        ],
                      ),
                    ),
                  if (_estado == 'error') _AvisoError(error: _error ?? 'otro', onReintentar: _encender),
                ],
              );
            }),
          ),
          // ================= Panel de Tany =================
          _panel(lista, estadoTany, textoTany),
        ],
      ),
    );
  }

  // Tamaño de la imagen de la cámara en pantalla (cubre todo el espacio, como object-fit: cover)
  ({double ancho, double alto, double ox, double oy}) _medidas(CameraController c, BoxConstraints area) {
    final p = c.value.previewSize ?? const Size(640, 480);
    final pw = p.height; // en vertical se invierten
    final ph = p.width;
    final escala = (area.maxWidth / pw) > (area.maxHeight / ph) ? area.maxWidth / pw : area.maxHeight / ph;
    final ancho = pw * escala;
    final alto = ph * escala;
    return (ancho: ancho, alto: alto, ox: (area.maxWidth - ancho) / 2, oy: (area.maxHeight - alto) / 2);
  }

  Widget _vista(CameraController c, BoxConstraints area) {
    final m = _medidas(c, area);
    return ClipRect(
      child: OverflowBox(
        maxWidth: m.ancho,
        maxHeight: m.alto,
        child: SizedBox(width: m.ancho, height: m.alto, child: CameraPreview(c)),
      ),
    );
  }

  // Recuadros y etiquetas sobre cada objeto
  List<Widget> _marcas(CameraController c, BoxConstraints area) {
    final m = _medidas(c, area);
    final espejo = _frontal; // la cámara frontal se ve como espejo
    return [
      for (final v in _objetos)
        () {
          final caja = v.objeto.caja;
          final x0 = espejo ? 1 - caja.x - caja.ancho : caja.x;
          final izq = (m.ox + x0 * m.ancho).clamp(4.0, area.maxWidth - 34);
          final arriba = (m.oy + caja.y * m.alto).clamp(70.0, area.maxHeight - 34);
          final ancho = (caja.ancho * m.ancho).clamp(30.0, area.maxWidth - izq - 4);
          final alto = (caja.alto * m.alto).clamp(30.0, area.maxHeight - arriba - 4);
          final conocida = v.traduccion.nahuatl != null;
          final color = conocida ? Tx.verde400 : Tx.naranja500;
          return Positioned(
            key: ValueKey(v.objeto.id),
            left: izq,
            top: arriba,
            width: ancho,
            height: alto,
            child: IgnorePointer(
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: color, width: 3),
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 6,
                    top: alto > 90 ? 6 : -52,
                    child: Container(
                      constraints: BoxConstraints(maxWidth: area.maxWidth - izq - 12),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border(left: BorderSide(color: color, width: 4)),
                        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 8)],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${conocida ? v.traduccion.nahuatl : '¿?'}${_sinFiltro ? ' ${(v.objeto.confianza * 100).round()}%' : ''}',
                            style: const TextStyle(color: Tx.verde900, fontWeight: FontWeight.w900, fontSize: 16),
                          ),
                          Text(v.traduccion.espanol,
                              style: const TextStyle(color: Colors.black54, fontSize: 12, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }(),
    ];
  }

  Widget _panel(List<_Visible> lista, String estadoTany, String textoTany) {
    final tx = context.tx;
    final hayDesconocidas = lista.any((o) => o.traduccion.nahuatl == null);
    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .44),
      decoration: BoxDecoration(
        color: tx.fondo,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Tany(tam: 74, estado: estadoTany, dormir: false),
                  const SizedBox(width: 10),
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      child: Container(
                        key: ValueKey(textoTany),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: tx.fondo2,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: tx.borde),
                        ),
                        child: Text(textoTany, style: TextStyle(fontWeight: FontWeight.w700, color: tx.texto)),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (lista.isEmpty) ...[
                Text('Prueba con:', style: TextStyle(color: tx.textoSuave, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final s in sugerenciasCamara)
                      Chip(label: Text(s), visualDensity: VisualDensity.compact, side: BorderSide(color: tx.borde)),
                  ],
                ),
              ] else ...[
                for (final (i, o) in lista.take(2).indexed) _FilaObjeto(o.traduccion, principal: i == 0),
                if (lista.length > 2)
                  Text('y ${lista.length - 2} más en la imagen 👆', style: TextStyle(color: tx.textoSuave)),
              ],
              if (hayDesconocidas)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    '🌱 Las palabras «Desconocido» todavía no están en nuestro vocabulario. Pronto las agregaremos con ayuda de nuestro hablante de náhuatl.',
                    style: TextStyle(color: tx.textoSuave, fontSize: 12.5),
                  ),
                ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilterChip(
                    label: Text(_sinFiltro ? '🧪 Sin margen de error' : '🧪 Con margen de error'),
                    selected: _sinFiltro,
                    onSelected: (v) {
                      setState(() => _sinFiltro = v);
                      _guardarAjustes();
                    },
                  ),
                  FilterChip(
                    label: Text(_verPersonas ? '👤 Personas visibles' : '👤 Personas ocultas'),
                    selected: _verPersonas,
                    onSelected: (v) {
                      setState(() => _verPersonas = v);
                      _guardarAjustes();
                    },
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _estado == 'lista' ? _alternarPausa : null,
                  icon: Icon(_pausada ? Icons.play_arrow_rounded : Icons.pause_rounded),
                  label: Text(_pausada ? 'Continuar' : 'Pausar imagen'),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text('📚 Tu colección', style: TextStyle(fontWeight: FontWeight.w800, color: tx.texto)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text('${_coleccion.length} ${_coleccion.length == 1 ? 'palabra' : 'palabras'} en náhuatl',
                        style: TextStyle(color: tx.textoSuave, fontSize: 13)),
                  ),
                  if (_coleccion.isNotEmpty || _vistasSesion.isNotEmpty)
                    TextButton(
                      onPressed: () {
                        Almacen.guardarJson(_claveColeccion, <dynamic>[]);
                        setState(() {
                          _coleccion = [];
                          _vistasSesion.clear();
                        });
                      },
                      child: const Text('Reiniciar'),
                    ),
                ],
              ),
              if (_vistasSesion.isNotEmpty || _coleccion.isNotEmpty)
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final d in (_vistasSesion.isNotEmpty
                        ? _vistasSesion.map((t) => (t.espanol, t.nahuatl))
                        : _coleccion.map((p) => (p.espanol, p.nahuatl as String?))))
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: d.$2 != null ? tx.verde100 : tx.fondo2,
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(color: tx.borde),
                        ),
                        child: Text.rich(TextSpan(children: [
                          if (d.$2 != null) TextSpan(text: '${d.$2} ', style: const TextStyle(fontWeight: FontWeight.w900)),
                          TextSpan(text: d.$1),
                        ]), style: TextStyle(color: tx.texto, fontSize: 13)),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilaObjeto extends StatelessWidget {
  const _FilaObjeto(this.t, {required this.principal});
  final Traduccion t;
  final bool principal;

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    final conocida = t.nahuatl != null;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tx.fondo2,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: conocida ? Tx.verde400 : Tx.naranja500, width: principal ? 2 : 1),
      ),
      child: Row(
        children: [
          Text(iconoTipo[t.tipo] ?? '📦', style: const TextStyle(fontSize: 24)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('ESPAÑOL', style: TextStyle(fontSize: 10.5, color: tx.textoTenue, fontWeight: FontWeight.w800)),
                Text(t.espanol, style: TextStyle(fontWeight: FontWeight.w800, color: tx.texto)),
              ],
            ),
          ),
          Text('→', style: TextStyle(color: tx.textoTenue, fontSize: 18)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('NÁHUATL', style: TextStyle(fontSize: 10.5, color: tx.textoTenue, fontWeight: FontWeight.w800)),
                Text(t.nahuatl ?? 'Desconocido',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      color: conocida ? tx.primario : Tx.naranja500,
                    )),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BotonRedondo extends StatelessWidget {
  const _BotonRedondo({required this.icono, required this.onTap});
  final IconData icono;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.black.withValues(alpha: .45),
        shape: const CircleBorder(),
        child: IconButton(onPressed: onTap, icon: Icon(icono, color: Colors.white)),
      );
}

// Mira en el centro mientras busca algo
class _Mira extends StatelessWidget {
  const _Mira();

  @override
  Widget build(BuildContext context) => Center(
        child: IgnorePointer(
          child: Container(
            width: 220,
            height: 220,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.white54, width: 2),
              borderRadius: BorderRadius.circular(28),
            ),
          ),
        ),
      );
}

class _AvisoError extends StatelessWidget {
  const _AvisoError({required this.error, required this.onReintentar});
  final String error;
  final VoidCallback onReintentar;

  static const _mensajes = {
    'permiso': ('Necesito permiso para usar la cámara', 'Permítelo en Ajustes → Aplicaciones → Tanextli → Permisos → Cámara.'),
    'sinCamara': ('No encontré una cámara', 'Este dispositivo no tiene cámara disponible.'),
    'modelo': ('Falta el modelo de reconocimiento', 'No se encontró assets/modelos/efficientdet_lite0.tflite en la app.'),
    'otro': ('No se pudo abrir la cámara', 'Cierra otras apps que la estén usando e inténtalo de nuevo.'),
  };

  @override
  Widget build(BuildContext context) {
    final (titulo, texto) = _mensajes[error] ?? _mensajes['otro']!;
    return Center(
      child: Container(
        margin: const EdgeInsets.all(24),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('📷', style: TextStyle(fontSize: 40)),
            Text(titulo,
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17, color: Tx.verde900)),
            const SizedBox(height: 4),
            Text(texto, textAlign: TextAlign.center, style: const TextStyle(color: Colors.black54)),
            const SizedBox(height: 12),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Tx.verde700, foregroundColor: Colors.white),
              onPressed: onReintentar,
              child: const Text('Intentar de nuevo'),
            ),
          ],
        ),
      ),
    );
  }
}
