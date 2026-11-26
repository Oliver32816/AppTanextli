// Aviso de privacidad y Términos de uso (los mismos textos de pages/Legal.jsx).
// Se pueden abrir sin iniciar sesión (desde el registro).
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../tema/colores.dart';
import '../../widgets/comunes.dart';

const correoContacto = 'tanextlpro7a@gmail.com';

// Un bloque es un párrafo (String) o una lista (List<String>). **texto** se ve en negritas.
class _Seccion {
  const _Seccion(this.titulo, this.bloques);
  final String titulo;
  final List<Object> bloques;
}

const _privacidad = [
  _Seccion('Responsable', [
    '**El equipo de desarrollo de Tanextli**, a través de esta App, con domicilio en **Camino Real s/n, Barrio de Tetela, C.P. 73780, Libres, Puebla**, es responsable del tratamiento de los datos personales que nos proporciones, conforme a la Ley Federal de Protección de Datos Personales en Posesión de los Particulares (LFPDPPP) y demás normativa aplicable.',
    'Contacto de privacidad: **$correoContacto**.',
  ]),
  _Seccion('Datos que recabamos', [
    [
      '**Cuenta:** nombre de usuario, correo electrónico y contraseña (la contraseña se guarda cifrada con un algoritmo de un solo sentido; nadie puede verla).',
      '**Aprendizaje:** lecciones completadas, palabras practicadas, puntajes y fechas de práctica.',
      '**Práctica de pronunciación (próximamente):** el texto que el reconocedor de voz de tu dispositivo entendió y qué tan parecido fue a la palabra correcta. **No guardamos grabaciones de voz.**',
      '**Técnicos:** registros del servidor (fecha, hora y dirección IP) necesarios para la seguridad y el funcionamiento del servicio.',
    ],
    'No solicitamos datos sensibles, de ubicación precisa, ni información financiera.',
  ]),
  _Seccion('Para qué los usamos', [
    '**Finalidades necesarias:**',
    [
      'Crear y proteger tu cuenta, e iniciar sesión.',
      'Guardar tu avance para que continúes donde te quedaste en la web o en el celular.',
      'Evaluar la pronunciación y darte retroalimentación.',
    ],
    '**Finalidades adicionales** (puedes oponerte escribiendo al contacto de privacidad, sin que afecte tu acceso):',
    ['Generar estadísticas **agregadas y anónimas** para mejorar las lecciones, por ejemplo, saber qué palabras cuestan más trabajo.'],
  ]),
  _Seccion('Niñas, niños y adolescentes', [
    'Tanextli está pensado para el aprendizaje de personas de todas las edades, incluidas niñas y niños. Cuando la persona usuaria sea menor de edad, **su madre, padre o tutor debe otorgar el consentimiento** para crear la cuenta y para el tratamiento de sus datos. Recabamos solo los datos mínimos necesarios y nunca los usamos con fines publicitarios.',
  ]),
  _Seccion('Terceros y transferencias', [
    [
      '**No vendemos ni rentamos datos personales.**',
      'El reconocimiento de voz lo realiza el sistema de tu dispositivo (Google en Android, Apple en iOS), conforme a sus propias políticas de privacidad. Tanextli solo recibe el texto resultante.',
      'Si inicias sesión con Google, Google nos comparte tu nombre y correo, según tu autorización.',
      'Podremos compartir información cuando lo exija una autoridad competente, conforme a la ley.',
    ],
  ]),
  _Seccion('Derechos ARCO', [
    'Tienes derecho a **Acceder** a tus datos, **Rectificarlos**, **Cancelarlos** u **Oponerte** a su uso, así como a revocar tu consentimiento. Envía tu solicitud a **$correoContacto** indicando tu nombre, el correo de tu cuenta, el derecho que deseas ejercer y, en su caso, el documento que acredite la representación del menor. Responderemos en un plazo máximo de 20 días hábiles.',
  ]),
  _Seccion('Seguridad', [
    [
      'Conexiones cifradas (HTTPS) en todo el servicio.',
      'Contraseñas cifradas con algoritmos de un solo sentido.',
      'Base de datos sin acceso desde internet y con usuarios de mínimos privilegios.',
      'Herramientas de administración disponibles únicamente en una red privada.',
      'Respaldos periódicos y registros de seguridad.',
    ],
  ]),
  _Seccion('Conservación', [
    'Conservamos los datos mientras tu cuenta esté activa. Si solicitas la cancelación, eliminaremos o anonimizaremos tus datos, salvo los que debamos conservar por obligación legal.',
  ]),
  _Seccion('Almacenamiento en el dispositivo', [
    'No usamos cookies de publicidad ni de rastreo. La app puede guardar en tu navegador o dispositivo preferencias como el tema claro u oscuro y tu sesión iniciada.',
  ]),
  _Seccion('Cambios al aviso', [
    'Cualquier cambio a este aviso se publicará en esta misma página con su fecha de actualización.',
  ]),
];

const _terminos = [
  _Seccion('Qué es Tanextli', [
    'Una aplicación gratuita y educativa para aprender náhuatl, creada como proyecto de servicio social. Las palabras y los audios fueron grabados por un hablante de la lengua.',
  ]),
  _Seccion('Tu cuenta', [
    [
      'Usa datos verdaderos y cuida tu contraseña.',
      'Cada cuenta es personal.',
      'Podemos suspender cuentas que se usen para dañar la aplicación o a otras personas.',
    ],
  ]),
  _Seccion('El contenido', [
    'Las lecciones, los audios y las imágenes son del proyecto Tanextli y de sus colaboradores. Puedes usarlos para aprender; no los copies ni los vendas sin permiso.',
  ]),
  _Seccion('Disponibilidad', [
    'Hacemos lo posible por que la aplicación funcione siempre, pero puede haber interrupciones o cambios. Tanextli se ofrece «tal cual», sin garantías.',
  ]),
  _Seccion('Privacidad', ['El uso de tus datos se explica en el **aviso de privacidad**.']),
  _Seccion('Contacto', ['Para cualquier duda escribe a **$correoContacto**.']),
];

class PantallaLegal extends StatelessWidget {
  const PantallaLegal({super.key, required this.privacidad});
  final bool privacidad;

  // "Hola **mundo**" → texto con negritas
  TextSpan _rico(String texto, TextStyle base) {
    final partes = texto.split('**');
    return TextSpan(style: base, children: [
      for (var i = 0; i < partes.length; i++)
        TextSpan(text: partes[i], style: i.isOdd ? const TextStyle(fontWeight: FontWeight.w800) : null),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    final secciones = privacidad ? _privacidad : _terminos;
    final base = TextStyle(color: tx.textoSuave, fontSize: 15, height: 1.5);

    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: FondoDecorativo()),
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Regresar',
                      icon: const Icon(Icons.arrow_back_rounded),
                      onPressed: () => context.canPop() ? context.pop() : context.go('/menu'),
                    ),
                    const MarcaTanextli(),
                    const Spacer(),
                    const BotonTema(),
                  ],
                ),
                const SizedBox(height: 10),
                // Pestañas Privacidad / Términos
                Center(
                  child: SegmentedButton<bool>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: true, label: Text('🛡️ Privacidad')),
                      ButtonSegment(value: false, label: Text('📄 Términos')),
                    ],
                    selected: {privacidad},
                    onSelectionChanged: (s) => context.replace(s.first ? '/privacidad' : '/terminos'),
                  ),
                ),
                const SizedBox(height: 18),
                Aparecer(
                  child: Column(
                    children: [
                      Insignia(privacidad ? 'Aviso de privacidad integral' : 'Términos de uso'),
                      const SizedBox(height: 10),
                      Wrap(
                        alignment: WrapAlignment.center,
                        children: [
                          Text(privacidad ? 'Tu privacidad ' : 'Reglas ',
                              style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: tx.texto)),
                          TextoDegradado(privacidad ? 'es primero' : 'claras',
                              estilo: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        privacidad
                            ? 'Explicamos con palabras claras qué datos usa Tanextli, para qué y cómo los cuidamos. Última actualización: 22 de noviembre de 2026.'
                            : 'Al usar Tanextli aceptas estos términos. Si no estás de acuerdo, por favor no uses la aplicación. Última actualización: 23 de noviembre de 2026.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: tx.textoSuave),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Aparecer(
                  retraso: 2,
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: tx.fondo2,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: tx.borde),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (privacidad) ...[
                          const Alerta(
                            'Borrador para revisión. Este texto debe revisarlo el equipo junto con la institución responsable del servicio social antes de publicarse como versión definitiva.',
                            info: true,
                          ),
                          const SizedBox(height: 10),
                        ],
                        for (final (i, s) in secciones.indexed) ...[
                          Padding(
                            padding: const EdgeInsets.only(top: 12, bottom: 6),
                            child: Text('${i + 1}. ${s.titulo}',
                                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: tx.texto)),
                          ),
                          for (final b in s.bloques)
                            if (b is String)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Text.rich(_rico(b, base)),
                              )
                            else if (b is List<String>)
                              for (final punto in b)
                                Padding(
                                  padding: const EdgeInsets.only(left: 6, bottom: 6),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('•  ', style: base.copyWith(color: tx.primario, fontWeight: FontWeight.w900)),
                                      Expanded(child: Text.rich(_rico(punto, base))),
                                    ],
                                  ),
                                ),
                        ],
                        const SizedBox(height: 14),
                        Center(
                          child: OutlinedButton.icon(
                            onPressed: () => launchUrl(Uri(scheme: 'mailto', path: correoContacto)),
                            icon: const Icon(Icons.mail_outline_rounded),
                            label: const Text('Escribir a $correoContacto'),
                          ),
                        ),
                      ],
                    ),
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
