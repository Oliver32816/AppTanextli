// Mi perfil (igual que pages/Perfil.jsx): tu avance total, números, siguiente lección,
// avance por categoría, logros y el vocabulario que ya aprendiste.
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../servicios/audios.dart';
import '../../servicios/estadisticas.dart';
import '../../servicios/progreso.dart';
import '../../servicios/sesion.dart';
import '../../tema/colores.dart';
import '../../widgets/barra_superior.dart';
import '../../widgets/comunes.dart';
import '../../widgets/menu_lateral.dart';
import '../../widgets/seccion.dart';
import '../../widgets/tany.dart';

String _formatearNombre(String? nombre) => (nombre ?? 'Usuario')
    .trim()
    .toLowerCase()
    .split(RegExp(r'\s+'))
    .where((p) => p.isNotEmpty)
    .map((p) => p[0].toUpperCase() + p.substring(1))
    .join(' ');

String _iniciales(String nombre) => nombre.split(' ').where((p) => p.isNotEmpty).take(2).map((p) => p[0]).join();

// Frase de Tany según cuánto lleva el usuario
String _mensajeTany(int porcentaje) {
  if (porcentaje == 0) return 'Seré tu mentora, gusto en conocerte. ¡Empecemos!';
  if (porcentaje < 50) return '¡Tú puedes! Aprendes rápidamente.';
  if (porcentaje < 100) return '¡Has progresado bastante! Falta menos.';
  return '¡Felicidades! Completaste todas las lecciones.';
}

String _grupoDeVoz(int porcentaje) {
  if (porcentaje == 0) return 'perfil0';
  if (porcentaje < 50) return 'perfilPoco';
  if (porcentaje < 100) return 'perfilMedio';
  return 'perfilTodo';
}

class PantallaPerfil extends StatefulWidget {
  const PantallaPerfil({super.key});

  @override
  State<PantallaPerfil> createState() => _PantallaPerfilState();
}

class _PantallaPerfilState extends State<PantallaPerfil> {
  String? _vozTexto;

  @override
  void initState() {
    super.initState();
    final grupo = _grupoDeVoz(Estadisticas.resumen().porcentaje);
    VozTany.decir([VozTany.elegir(grupo)], onFrase: (f) {
      if (mounted && f.texto.isNotEmpty) setState(() => _vozTexto = f.texto);
    });
  }

  @override
  void dispose() {
    Audios.detener();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        drawer: const MenuLateral(),
        body: Stack(
          children: [
            const Positioned.fill(child: FondoDecorativo()),
            SafeArea(
              child: ValueListenableBuilder<int>(
                valueListenable: Progreso.cambios,
                builder: (context, _, __) => _contenido(context),
              ),
            ),
          ],
        ),
      );

  Widget _contenido(BuildContext context) {
    final tx = context.tx;
    final u = Sesion.instancia.usuario;
    final r = Estadisticas.resumen();
    final logros = Estadisticas.logros(r);
    final ganados = logros.where((l) => l.logrado).length;
    final siguiente = Estadisticas.siguienteLeccion();
    final vocabulario = Estadisticas.vocabulario();
    final nombre = _formatearNombre(u?['nombre_usuario'] as String?);
    final rol = '${u?['rol'] ?? ''}'.isEmpty ? 'Estudiante' : '${u!['rol']}'[0].toUpperCase() + '${u['rol']}'.substring(1);
    final foto = u?['foto_url'] as String?;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      children: [
        const BarraSuperior(),
        const SizedBox(height: 6),
        // ---------- Encabezado ----------
        Aparecer(
          child: Container(
            clipBehavior: Clip.antiAlias,
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 0),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: tx.oscuro
                    ? const [Color(0xFF1F5C41), Color(0xFF15402D), Color(0xFF0B1F16)]
                    : const [Tx.verde500, Tx.verde700, Tx.verde900],
              ),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 32,
                      backgroundColor: const Color(0xFFFFD29A),
                      backgroundImage: foto != null ? NetworkImage(foto) : null,
                      child: foto == null
                          ? Text(_iniciales(nombre),
                              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Tx.verde900))
                          : null,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('MI PERFIL',
                              style: TextStyle(color: Colors.white70, fontSize: 11.5, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
                          Text(nombre,
                              style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w800)),
                          Text('${u?['correo'] ?? ''}', style: const TextStyle(color: Colors.white70, fontSize: 13)),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                            decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: .15), borderRadius: BorderRadius.circular(99)),
                            child: Text('⭐ $rol',
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(child: Padding(padding: const EdgeInsets.only(bottom: 18), child: _AnilloTotal(r.porcentaje))),
                    SizedBox(
                      width: 170,
                      height: 230,
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: Tany(
                          tam: 150,
                          rutina: 'perfil',
                          entrada: 'deslizar',
                          mensaje: _vozTexto ?? _mensajeTany(r.porcentaje),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        // ---------- Números ----------
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.45,
          children: [
            _Estadistica('📘', r.leccionesCompletadas, '/${r.leccionesTotales}', 'Lecciones completadas', Tx.verde600),
            _Estadistica('📖', r.palabras, '', 'Palabras aprendidas', Tx.azul500),
            _Estadistica('🏁', r.categoriasTerminadas, '/${r.categorias.length}', 'Categorías terminadas', Tx.naranja500),
            _Estadistica('🏆', ganados, '/${logros.length}', 'Logros', Tx.morado500),
          ],
        ),
        const SizedBox(height: 16),
        // ---------- Qué sigue ----------
        Aparecer(
          retraso: 2,
          child: Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: tx.naranja100,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Tx.naranja500.withValues(alpha: .3)),
            ),
            child: Row(
              children: [
                Text(siguiente?.categoria.icono ?? '🏆', style: const TextStyle(fontSize: 34)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(siguiente == null ? '¡Increíble!' : 'Tu siguiente lección · ${siguiente.categoria.titulo}',
                          style: TextStyle(color: tx.textoSuave, fontSize: 12.5, fontWeight: FontWeight.w700)),
                      Text(
                        siguiente?.titulo ?? 'Completaste todas las lecciones disponibles. Pronto habrá más.',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: tx.texto),
                      ),
                    ],
                  ),
                ),
                if (siguiente != null)
                  FilledButton(
                    style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12)),
                    onPressed: () => context.push('/categoria/${siguiente.categoria.id}/leccion/${siguiente.leccion.id}'),
                    child: const Text('Continuar →'),
                  ),
              ],
            ),
          ),
        ),
        // ---------- Avance por categoría ----------
        TarjetaSeccion(
          icono: '📊',
          titulo: 'Avance por categoría',
          subtitulo: 'Cuánto llevas en cada sección.',
          retraso: 2,
          children: [
            for (final c in r.categorias)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    Text(c.categoria.icono, style: const TextStyle(fontSize: 26)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(c.categoria.titulo,
                                    style: TextStyle(fontWeight: FontWeight.w800, color: tx.texto)),
                              ),
                              Text('${c.completadas}/${c.total} · ${(c.fraccion * 100).round()}%',
                                  style: TextStyle(color: tx.textoSuave, fontSize: 13, fontWeight: FontWeight.w600)),
                            ],
                          ),
                          const SizedBox(height: 6),
                          _Barra(c.fraccion, tx.colorCategoria(c.categoria.color)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        // ---------- Logros ----------
        TarjetaSeccion(
          icono: '🏅',
          titulo: 'Logros',
          subtitulo: 'Insignias que ganas al aprender.',
          extra: Contador('$ganados de ${logros.length}'),
          retraso: 3,
          children: [
            LayoutBuilder(builder: (context, c) {
              final ancho = (c.maxWidth - 10) / 2;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [for (final l in logros) SizedBox(width: ancho, child: _TarjetaLogro(l))],
              );
            }),
          ],
        ),
        // ---------- Vocabulario ----------
        TarjetaSeccion(
          icono: '🗣️',
          titulo: 'Mi vocabulario',
          subtitulo: 'Palabras en náhuatl que ya conoces.',
          extra: Contador('${r.palabras} palabras'),
          children: [
            if (vocabulario.isEmpty)
              Text('🌱 Completa tu primera lección y aquí aparecerán las palabras que aprendas.',
                  style: TextStyle(color: tx.textoSuave))
            else
              for (final e in vocabulario.entries) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 6, bottom: 8),
                  child: Text('${Estadisticas.avanceDe(e.key).categoria.icono} ${Estadisticas.avanceDe(e.key).categoria.titulo}',
                      style: TextStyle(fontWeight: FontWeight.w800, color: tx.texto)),
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final p in e.value)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: tx.colorCategoria(Estadisticas.avanceDe(e.key).categoria.color).withValues(alpha: .10),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p.nahuatl, style: TextStyle(fontWeight: FontWeight.w800, color: tx.texto)),
                            Text(p.espanol, style: TextStyle(color: tx.textoSuave, fontSize: 12.5)),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
              ],
          ],
        ),
      ],
    );
  }
}

class _AnilloTotal extends StatelessWidget {
  const _AnilloTotal(this.porcentaje);
  final int porcentaje;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 124,
        height: 124,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: porcentaje / 100),
          duration: const Duration(milliseconds: 1200),
          curve: Curves.easeOutCubic,
          builder: (context, v, _) => Stack(
            fit: StackFit.expand,
            children: [
              CircularProgressIndicator(
                value: v,
                strokeWidth: 10,
                strokeCap: StrokeCap.round,
                color: const Color(0xFFFFD29A),
                backgroundColor: Colors.white.withValues(alpha: .18),
              ),
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('${(v * 100).round()}%',
                        style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900)),
                    const Text('avance', style: TextStyle(color: Colors.white70, fontSize: 12)),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}

class _Estadistica extends StatelessWidget {
  const _Estadistica(this.icono, this.valor, this.total, this.texto, this.color);
  final String icono;
  final int valor;
  final String total;
  final String texto;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tx.fondo2,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: .35), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(icono, style: const TextStyle(fontSize: 22)),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              NumeroAnimado(valor, estilo: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: color)),
              Text(total, style: TextStyle(color: tx.textoTenue, fontWeight: FontWeight.w700)),
            ],
          ),
          Text(texto, maxLines: 2, style: TextStyle(color: tx.textoSuave, fontSize: 12.5, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _Barra extends StatelessWidget {
  const _Barra(this.fraccion, this.color, {this.alto = 9});
  final double fraccion;
  final Color color;
  final double alto;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(99),
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: fraccion),
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeOutCubic,
          builder: (context, v, _) => LinearProgressIndicator(
            value: v,
            minHeight: alto,
            color: color,
            backgroundColor: color.withValues(alpha: .15),
          ),
        ),
      );
}

class _TarjetaLogro extends StatelessWidget {
  const _TarjetaLogro(this.l);
  final Logro l;

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: l.logrado ? tx.naranja100 : tx.fondo,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: l.logrado ? Tx.naranja500.withValues(alpha: .5) : tx.borde),
      ),
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Opacity(opacity: l.logrado ? 1 : .4, child: Text(l.icono, style: const TextStyle(fontSize: 28))),
              const SizedBox(height: 4),
              Text(l.titulo, style: TextStyle(fontWeight: FontWeight.w800, color: tx.texto)),
              Text(l.descripcion, style: TextStyle(color: tx.textoSuave, fontSize: 12)),
              const SizedBox(height: 8),
              _Barra(l.meta == 0 ? 1 : l.actual / l.meta, l.logrado ? Tx.naranja500 : tx.primario, alto: 6),
              const SizedBox(height: 4),
              Text(l.logrado ? '¡Conseguido!' : '${l.actual}/${l.meta}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: l.logrado ? const Color(0xFFB8601A) : tx.textoTenue,
                  )),
            ],
          ),
          if (!l.logrado) const Positioned(top: 0, right: 0, child: Text('🔒', style: TextStyle(fontSize: 14))),
        ],
      ),
    );
  }
}
