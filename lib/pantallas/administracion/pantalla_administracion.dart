// Administración de solo lectura (igual que pages/Administracion.jsx): cuántas cuentas hay,
// quién está en línea ahora ("Ahora" = la app mandó su latido hace menos de 75 s) y cuándo fue
// su último acceso. Los cambios se hacen en el panel completo, dentro de la red de Tailscale.
import 'dart:async';

import 'package:flutter/material.dart';

import '../../servicios/api.dart';
import '../../servicios/sesion.dart';
import '../../tema/colores.dart';
import '../../widgets/barra_superior.dart';
import '../../widgets/comunes.dart';
import '../../widgets/menu_lateral.dart';

const _enLineaSeg = 75;
const _actualizarCada = Duration(seconds: 15);
const _filtros = [('todos', 'Todos'), ('usuario', 'Estudiantes'), ('admin', 'Admin'), ('superuser', 'Superusuario')];
const _rolTexto = {'usuario': 'estudiante', 'admin': 'admin', 'superuser': 'superuser'};
const _meses = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];

double _minutosDesde(dynamic fecha) {
  final f = fecha == null ? null : DateTime.tryParse('$fecha');
  if (f == null) return double.infinity;
  return DateTime.now().difference(f.toLocal()).inSeconds / 60;
}

bool _enLineaAhora(Map<String, dynamic> u) => u.containsKey('ultima_senal')
    ? u['ultima_senal'] != null && _minutosDesde(u['ultima_senal']) * 60 < _enLineaSeg
    : _minutosDesde(u['ultimo_acceso']) < 3;

String _haceCuanto(dynamic fecha) {
  final min = _minutosDesde(fecha);
  if (min.isInfinite) return 'Nunca';
  String plural(int n, String una, String varias) => 'hace $n ${n == 1 ? una : varias}';
  if (min < 1) return 'hace un momento';
  if (min < 60) return plural(min.round(), 'minuto', 'minutos');
  if (min < 60 * 24) return plural((min / 60).round(), 'hora', 'horas');
  if (min < 60 * 24 * 30) return (min / 1440).round() == 1 ? 'ayer' : plural((min / 1440).round(), 'día', 'días');
  return plural((min / 43200).round(), 'mes', 'meses');
}

String _fechaCorta(dynamic fecha) {
  final f = fecha == null ? null : DateTime.tryParse('$fecha')?.toLocal();
  if (f == null) return '—';
  return '${f.day} ${_meses[f.month - 1]} ${f.year}';
}

String _iniciales(String nombre) {
  final partes = nombre.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).take(2);
  final t = partes.map((p) => p[0]).join().toUpperCase();
  return t.isEmpty ? '?' : t;
}

class PantallaAdministracion extends StatefulWidget {
  const PantallaAdministracion({super.key});

  @override
  State<PantallaAdministracion> createState() => _PantallaAdministracionState();
}

class _PantallaAdministracionState extends State<PantallaAdministracion> {
  List<Map<String, dynamic>>? _usuarios;
  String? _error;
  bool _cargando = false;
  String _busqueda = '';
  String _filtro = 'todos';
  bool _soloActivos = false;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _cargar();
    // La lista se refresca sola (y los "hace 3 minutos" se recalculan)
    _t = Timer.periodic(_actualizarCada, (_) => _cargar());
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  Future<void> _cargar() async {
    if (_cargando) return;
    setState(() => _cargando = true);
    try {
      final datos = await Api.pedir('/equipo/usuarios');
      final lista = [for (final u in (datos['usuarios'] as List? ?? const [])) Map<String, dynamic>.from(u as Map)];
      if (!mounted) return;
      setState(() {
        _usuarios = lista;
        _error = null;
      });
    } on ErrorApi catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.status == 404
            ? 'Esta vista estará disponible en cuanto se actualice el servidor.'
            : e.status == 403
                ? 'Esta sección es solo para administradores.'
                : e.mensaje;
      });
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    final lista = _usuarios ?? const <Map<String, dynamic>>[];
    final total = lista.length;
    final estudiantes = lista.where((u) => u['rol'] == 'usuario').length;
    final hoy = lista.where((u) => _minutosDesde(u['ultimo_acceso']) < 60 * 24).length;
    final enLinea = lista.where(_enLineaAhora).length;
    final texto = _busqueda.trim().toLowerCase();
    final visibles = lista
        .where((u) => _filtro == 'todos' || u['rol'] == _filtro)
        .where((u) => !_soloActivos || _minutosDesde(u['ultimo_acceso']) < 60 * 24 * 7)
        .where((u) => texto.isEmpty || '${u['nombre_usuario']} ${u['correo']}'.toLowerCase().contains(texto))
        .toList()
      // Los que están en línea primero, luego los más recientes; los que nunca han entrado, al final
      ..sort((a, b) {
        final la = _enLineaAhora(a) ? 1 : 0;
        final lb = _enLineaAhora(b) ? 1 : 0;
        if (la != lb) return lb - la;
        return _minutosDesde(a['ultimo_acceso']).compareTo(_minutosDesde(b['ultimo_acceso']));
      });
    final nombre = '${Sesion.instancia.usuario?['nombre_usuario'] ?? ''}'.trim().split(' ').first;

    Widget dato(String icono, int valor, String texto, Color color) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
            decoration: BoxDecoration(
              color: tx.fondo2,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: color.withValues(alpha: .4)),
            ),
            child: Column(
              children: [
                Text(icono, style: const TextStyle(fontSize: 20)),
                Text('$valor', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: color)),
                Text(texto,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11, color: tx.textoSuave, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        );

    return Scaffold(
      drawer: const MenuLateral(),
      body: Stack(
        children: [
          const Positioned.fill(child: FondoDecorativo()),
          SafeArea(
            child: RefreshIndicator(
              onRefresh: _cargar,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                children: [
                  const BarraSuperior(),
                  Aparecer(
                    child: Row(
                      children: [
                        const Text('🛡️', style: TextStyle(fontSize: 34)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Administración',
                                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: tx.texto)),
                              Text('Hola${nombre.isEmpty ? '' : ', $nombre'}. Aquí ves quién usa Tanextli.',
                                  style: TextStyle(color: tx.textoSuave)),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(color: tx.naranja100, borderRadius: BorderRadius.circular(99)),
                          child: const Text('Solo lectura',
                              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: Color(0xFFB8601A))),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      dato('👥', total, 'Cuentas en total', Tx.verde600),
                      const SizedBox(width: 8),
                      dato('📘', estudiantes, 'Estudiantes', Tx.azul500),
                      const SizedBox(width: 8),
                      dato('📅', hoy, 'Activos hoy', Tx.naranja500),
                      const SizedBox(width: 8),
                      dato('🟢', enLinea, 'En línea ahora', Tx.morado500),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    onChanged: (v) => setState(() => _busqueda = v),
                    decoration: const InputDecoration(
                      hintText: 'Buscar por nombre o correo…',
                      prefixIcon: Icon(Icons.search_rounded),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      for (final (valor, etiqueta) in _filtros)
                        ChoiceChip(
                          label: Text(etiqueta),
                          selected: _filtro == valor,
                          onSelected: (_) => setState(() => _filtro = valor),
                        ),
                      FilterChip(
                        label: const Text('Activos (7 días)'),
                        selected: _soloActivos,
                        onSelected: (v) => setState(() => _soloActivos = v),
                      ),
                      Text('  ${visibles.length} de $total', style: TextStyle(color: tx.textoSuave)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_error != null)
                    Alerta(_error!)
                  else if (_usuarios == null)
                    const Padding(padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator()))
                  else if (visibles.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Center(child: Text('No hay usuarios con esos filtros.', style: TextStyle(color: tx.textoSuave))),
                    )
                  else
                    for (final u in visibles) _FilaUsuario(u),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilaUsuario extends StatelessWidget {
  const _FilaUsuario(this.u);
  final Map<String, dynamic> u;

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    final enLinea = _enLineaAhora(u);
    final foto = u['foto_url'] as String?;
    final nombre = '${u['nombre_usuario'] ?? ''}';
    final rol = '${u['rol'] ?? 'usuario'}';
    final colorRol = rol == 'superuser' ? Tx.morado500 : (rol == 'admin' ? Tx.naranja500 : Tx.verde600);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tx.fondo2,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: enLinea ? Tx.verde400 : tx.borde, width: enLinea ? 1.5 : 1),
      ),
      child: Row(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: tx.verde200,
                backgroundImage: foto != null ? NetworkImage(foto) : null,
                child: foto == null
                    ? Text(_iniciales(nombre), style: TextStyle(fontWeight: FontWeight.w900, color: tx.primario))
                    : null,
              ),
              if (enLinea)
                Positioned(
                  right: -1,
                  bottom: -1,
                  child: Container(
                    width: 13,
                    height: 13,
                    decoration: BoxDecoration(
                      color: Tx.verde400,
                      shape: BoxShape.circle,
                      border: Border.all(color: tx.fondo2, width: 2),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(nombre, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontWeight: FontWeight.w800, color: tx.texto)),
                Text('${u['correo'] ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: tx.textoSuave, fontSize: 12.5)),
                const SizedBox(height: 4),
                // Wrap: si no cabe en una línea (rol "estudiante" + fecha), la fecha baja a la siguiente
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: colorRol.withValues(alpha: .14),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(_rolTexto[rol] ?? rol,
                          style: TextStyle(color: colorRol, fontWeight: FontWeight.w800, fontSize: 11.5)),
                    ),
                    Text('Registro: ${_fechaCorta(u['creado_en'])}', style: TextStyle(color: tx.textoTenue, fontSize: 11.5)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          enLinea
              ? Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(color: tx.verde100, borderRadius: BorderRadius.circular(99)),
                  child: Text('● Ahora', style: TextStyle(color: tx.primario, fontWeight: FontWeight.w900, fontSize: 12)),
                )
              : Text(_haceCuanto(u['ultimo_acceso']),
                  textAlign: TextAlign.right, style: TextStyle(color: tx.textoSuave, fontSize: 12)),
        ],
      ),
    );
  }
}