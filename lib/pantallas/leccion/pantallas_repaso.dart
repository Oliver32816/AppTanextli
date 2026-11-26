// Repaso general (igual que IntroRepaso y ResumenRepaso de la web):
// tarjetas para elegir cada actividad y, al terminar todas, el desempeño por actividad.
import 'package:flutter/material.dart';

import '../../tema/colores.dart';
import '../../widgets/comunes.dart';
import '../../widgets/tany.dart';
import 'piezas.dart';

const titulosRepaso = {
  'miraColor': 'Mira y elige',
  'escuchaColor': 'Escucha y toca el color',
  'escuchaArma': 'Escucha y selecciona',
  'leeArma': 'Lee y selecciona',
  'completaDialogo': 'Completa la frase',
  'unir': 'Une las parejas',
  'unirNumero': 'Une número y nombre',
  'opcion': 'Escucha y elige',
  'escuchaElige': 'Escucha y selecciona',
  'leeElige': 'Lee y selecciona',
  'completa': 'Completa la frase',
  'completaEs': 'Escucha y completa',
  'escuchaFrase': 'Escucha y arma la frase',
  'escritura': 'Escribe en náhuatl',
  'leeNahuatl': 'Lee y selecciona',
  'completaPalabra': 'Completa la palabra',
  'parejaFamilia': '¿Cuál es su pareja?',
  'dictadoFamilia': 'Escucha y arma',
  'verdaderoFalso': 'Verdadero o falso',
};

const _iconosRepaso = {
  'escuchaColor': Icons.volume_up_rounded,
  'escuchaArma': Icons.volume_up_rounded,
  'escuchaFrase': Icons.volume_up_rounded,
  'escuchaElige': Icons.volume_up_rounded,
  'opcion': Icons.volume_up_rounded,
  'dictadoFamilia': Icons.volume_up_rounded,
  'completaDialogo': Icons.edit_rounded,
  'completa': Icons.edit_rounded,
  'completaEs': Icons.edit_rounded,
  'escritura': Icons.edit_rounded,
  'verdaderoFalso': Icons.edit_rounded,
};

const _coloresRepaso = [Tx.verde600, Tx.morado500, Tx.naranja500, Tx.azul500];

class ActividadRepaso {
  const ActividadRepaso({required this.tipo, required this.numero, required this.total});
  final String tipo;
  final int numero;
  final int total;
}

String _plural(int n) => '$n ${n == 1 ? 'pregunta' : 'preguntas'}';

class IntroRepaso extends StatelessWidget {
  const IntroRepaso({
    super.key,
    required this.actividades,
    required this.hechas,
    required this.aciertos,
    required this.onEmpezar,
    this.saludo,
  });

  final List<ActividadRepaso> actividades;
  final Set<int> hechas;
  final Map<int, int> aciertos;
  final void Function(int numero) onEmpezar;
  final String? saludo;

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    return Column(
      children: [
        ZonaTany(mensaje: saludo ?? 'Elige una actividad para empezar'),
        const SizedBox(height: 6),
        Text('Pon a prueba tus conocimientos con las actividades de repaso',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: tx.textoSuave)),
        const SizedBox(height: 16),
        for (final (i, a) in actividades.indexed)
          Aparecer(
            retraso: i > 4 ? 4 : i,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _TarjetaRepaso(
                actividad: a,
                color: _coloresRepaso[i % _coloresRepaso.length],
                hecha: hechas.contains(a.numero),
                aciertos: aciertos[a.numero] ?? 0,
                onTap: () => onEmpezar(a.numero),
              ),
            ),
          ),
      ],
    );
  }
}

class _TarjetaRepaso extends StatelessWidget {
  const _TarjetaRepaso({
    required this.actividad,
    required this.color,
    required this.hecha,
    required this.aciertos,
    required this.onTap,
  });

  final ActividadRepaso actividad;
  final Color color;
  final bool hecha;
  final int aciertos;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    return Material(
      color: hecha ? color.withValues(alpha: tx.oscuro ? .18 : .10) : tx.fondo2,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color.withValues(alpha: .5), width: 2),
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(16)),
                child: Icon(_iconosRepaso[actividad.tipo] ?? Icons.description_rounded, color: Colors.white, size: 28),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('ACTIVIDAD ${actividad.numero}',
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, letterSpacing: 1, color: tx.textoTenue)),
                    Text(titulosRepaso[actividad.tipo] ?? actividad.tipo,
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: tx.texto)),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: hecha ? color : color.withValues(alpha: .14),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        hecha ? '✓ $aciertos/${actividad.total}' : _plural(actividad.total),
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: hecha ? Colors.white : tx.texto,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: color, size: 32),
            ],
          ),
        ),
      ),
    );
  }
}

class ResumenRepaso extends StatefulWidget {
  const ResumenRepaso({
    super.key,
    required this.actividades,
    required this.aciertos,
    required this.porcentaje,
    required this.guardada,
    required this.onContinuar,
    required this.onInicio,
    required this.onProgreso,
  });

  final List<ActividadRepaso> actividades;
  final Map<int, int> aciertos;
  final int porcentaje;
  final bool guardada;
  final VoidCallback onContinuar;
  final VoidCallback onInicio;
  final VoidCallback onProgreso;

  @override
  State<ResumenRepaso> createState() => _ResumenRepasoState();
}

class _ResumenRepasoState extends State<ResumenRepaso> {
  bool _oculta = false;

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    return Column(
      children: [
        const SizedBox(height: 8),
        const TanyHablando(grupo: 'finRepaso', tam: 180, ms: 6000, estado: 'celebra', entrada: 'zoom'),
        const SizedBox(height: 12),
        Aparecer(
          child: Column(
            children: [
              const TextoDegradado('¡Felicidades!',
                  estilo: TextStyle(fontSize: 34, fontWeight: FontWeight.w900, letterSpacing: -.5)),
              Text('Has completado el repaso general',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: tx.textoSuave)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Aparecer(
          retraso: 1,
          child: TarjetaPaso(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Desempeño por actividad', style: TextStyle(fontWeight: FontWeight.w800, color: tx.texto, fontSize: 16)),
                const SizedBox(height: 8),
                for (final a in widget.actividades)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Actividad ${a.numero}', style: TextStyle(fontSize: 12, color: tx.textoTenue)),
                              Text(titulosRepaso[a.tipo] ?? a.tipo,
                                  style: TextStyle(fontWeight: FontWeight.w800, color: tx.texto)),
                            ],
                          ),
                        ),
                        Text('${widget.aciertos[a.numero] ?? 0}/${a.total}',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: tx.primario)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (widget.porcentaje < 70 && !_oculta) ...[
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: tx.naranja100, borderRadius: BorderRadius.circular(16)),
            child: Column(
              children: [
                Text('Sacaste ${widget.porcentaje}%', style: TextStyle(fontWeight: FontWeight.w800, color: tx.texto)),
                const SizedBox(height: 4),
                Text('Te recomendamos repasar las lecciones de este tema para reforzar lo aprendido. Es opcional.',
                    textAlign: TextAlign.center, style: TextStyle(color: tx.textoSuave)),
                Wrap(
                  alignment: WrapAlignment.center,
                  children: [
                    TextButton(onPressed: widget.onContinuar, child: const Text('Repasar lecciones')),
                    TextButton(onPressed: () => setState(() => _oculta = true), child: const Text('Ahora no')),
                  ],
                ),
              ],
            ),
          ),
        ],
        if (!widget.guardada) ...[
          const SizedBox(height: 14),
          const Alerta('Este repaso no se guardó en tu progreso porque saltaste alguna actividad.', info: true),
        ],
        const SizedBox(height: 20),
        SizedBox(width: double.infinity, child: FilledButton(onPressed: widget.onContinuar, child: const Text('Continuar'))),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: OutlinedButton(onPressed: widget.onInicio, child: const Text('Volver al inicio'))),
            const SizedBox(width: 10),
            Expanded(child: OutlinedButton(onPressed: widget.onProgreso, child: const Text('Ver mi progreso'))),
          ],
        ),
      ],
    );
  }
}
