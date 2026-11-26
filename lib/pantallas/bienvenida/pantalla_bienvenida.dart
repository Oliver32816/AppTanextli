// Bienvenida (igual que pages/Onboarding.jsx): se muestra la primera vez que entras
// y se puede repetir desde Configuración. Tany presenta la app en pocos pasos.
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../servicios/contenido.dart';
import '../../servicios/preferencias.dart';
import '../../servicios/sesion.dart';
import '../../tema/colores.dart';
import '../../widgets/comunes.dart';
import '../../widgets/tany.dart';

class _Paso {
  const _Paso(this.tipo, this.estado, this.mensaje, {this.subtexto, this.items = const []});
  final String tipo; // bienvenida | categorias | tutorial | cierre
  final String estado;
  final String mensaje;
  final String? subtexto;
  final List<(Object, String, String)> items; // ícono (emoji o IconData), título, texto
}

final _pasos = [
  const _Paso('bienvenida', 'saludo', '¡Hola! Te doy la bienvenida a Tanextli',
      subtexto: 'Aprende náhuatl paso a paso. Yo te acompaño.'),
  _Paso('categorias', 'feliz', '¡Esto es todo lo que vas a aprender!', items: [
    for (final c in Contenido.categorias.values) (c.icono, c.titulo, c.descripcion),
  ]),
  const _Paso('tutorial', 'reposo', 'Así se usa Tanextli. Primero, elige una categoría.', items: [
    ('🏠', 'Menú principal', 'Toca una de las cuatro categorías para empezar.'),
    ('🧭', 'Menú lateral', 'Con el botón ☰ saltas a cualquier categoría, a Acerca de y más.'),
  ]),
  const _Paso('tutorial', 'reposo', 'Cada lección empieza practicando y sigue con 3 actividades.', items: [
    (Icons.mic_rounded, 'Escucha y repite', 'Oye la palabra en náhuatl y repítela con tu voz.'),
    (Icons.volume_up_rounded, 'Escucha y elige', 'Escucha la palabra y elige su significado.'),
    (Icons.edit_rounded, 'Escribe', 'Escribe la palabra en náhuatl.'),
    (Icons.description_rounded, 'Lee y elige', 'Lee la palabra en español y elige cómo se dice en náhuatl.'),
  ]),
  const _Paso('tutorial', 'reposo', 'Avanza lección por lección.', items: [
    (Icons.lock_rounded, 'Lecciones con candado', 'Completa la anterior para desbloquearlas.'),
    (Icons.check_box_rounded, 'Lecciones completadas', 'Se marcan con una casilla para que veas tu avance.'),
    ('📊', 'Tu progreso', 'La barra de cada categoría muestra cuánto llevas.'),
  ]),
  const _Paso('cierre', 'celebra', '¡Todo listo! Empecemos a aprender.'),
];

class PantallaBienvenida extends StatefulWidget {
  const PantallaBienvenida({super.key});

  @override
  State<PantallaBienvenida> createState() => _PantallaBienvenidaState();
}

class _PantallaBienvenidaState extends State<PantallaBienvenida> {
  int _paso = 0;

  Future<void> _terminar() async {
    await Bienvenida.marcarVista(Sesion.instancia.usuario);
    if (!mounted) return;
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/menu');
    }
  }

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    final actual = _pasos[_paso];
    final esUltimo = _paso == _pasos.length - 1;
    final grande = actual.tipo == 'bienvenida' || actual.tipo == 'cierre';

    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: FondoDecorativo()),
          SafeArea(
            child: Column(
              children: [
                // Barra de avance + "Saltar"
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 8, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: TweenAnimationBuilder<double>(
                            tween: Tween(end: (_paso + 1) / _pasos.length),
                            duration: const Duration(milliseconds: 350),
                            builder: (context, v, _) => LinearProgressIndicator(
                              value: v,
                              minHeight: 8,
                              color: tx.primario,
                              backgroundColor: tx.primario.withValues(alpha: .15),
                            ),
                          ),
                        ),
                      ),
                      if (!esUltimo) TextButton(onPressed: _terminar, child: const Text('Saltar')),
                    ],
                  ),
                ),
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
                      key: ValueKey(_paso),
                      padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
                      child: Column(
                        children: [
                          SizedBox(
                            height: grande ? 330 : 230,
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: Tany(
                                tam: grande ? 220 : 140,
                                estado: actual.estado,
                                entrada: grande ? 'rebote' : 'aparecer',
                                mensaje: grande ? null : actual.mensaje,
                                dormir: false,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          if (grande) ...[
                            Text(actual.mensaje,
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: tx.texto)),
                            if (actual.subtexto != null) ...[
                              const SizedBox(height: 6),
                              Text(actual.subtexto!,
                                  textAlign: TextAlign.center, style: TextStyle(color: tx.textoSuave, fontSize: 16)),
                            ],
                          ] else
                            for (final (i, (icono, titulo, texto)) in actual.items.indexed)
                              Aparecer(
                                retraso: i > 4 ? 4 : i,
                                child: Container(
                                  margin: const EdgeInsets.only(bottom: 10),
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: tx.fondo2,
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(color: tx.borde),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 46,
                                        height: 46,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color: tx.verde100,
                                          borderRadius: BorderRadius.circular(14),
                                        ),
                                        child: icono is IconData
                                            ? Icon(icono, color: tx.primario)
                                            : Text('$icono', style: const TextStyle(fontSize: 24)),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(titulo, style: TextStyle(fontWeight: FontWeight.w800, color: tx.texto)),
                                            Text(texto, style: TextStyle(color: tx.textoSuave, fontSize: 13.5)),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                        ],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                  child: Row(
                    children: [
                      if (_paso > 0)
                        Expanded(
                          child: OutlinedButton(onPressed: () => setState(() => _paso--), child: const Text('Atrás')),
                        ),
                      if (_paso > 0) const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: FilledButton(
                          onPressed: esUltimo ? _terminar : () => setState(() => _paso++),
                          child: Text(esUltimo ? '¡Empezar!' : 'Siguiente'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
