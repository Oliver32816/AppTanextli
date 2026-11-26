// Entró con una contraseña temporal: debe elegir una nueva (igual que pages/Auth/CambiarPassword.jsx).
import 'package:flutter/material.dart';

import '../../servicios/api.dart';
import '../../servicios/sesion.dart';
import '../../tema/colores.dart';
import '../../widgets/comunes.dart';

class PantallaCambiarPassword extends StatefulWidget {
  const PantallaCambiarPassword({super.key});

  @override
  State<PantallaCambiarPassword> createState() => _PantallaCambiarPasswordState();
}

class _PantallaCambiarPasswordState extends State<PantallaCambiarPassword> {
  final _actual = TextEditingController();
  final _nueva = TextEditingController();
  final _repetir = TextEditingController();
  bool _cargando = false;
  String? _mensaje;

  @override
  void dispose() {
    _actual.dispose();
    _nueva.dispose();
    _repetir.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    FocusScope.of(context).unfocus();
    setState(() => _mensaje = null);
    if (_nueva.text.length < 8) return setState(() => _mensaje = 'La nueva contraseña debe tener mínimo 8 caracteres.');
    if (_nueva.text != _repetir.text) return setState(() => _mensaje = 'Las contraseñas nuevas no coinciden.');
    if (_nueva.text == _actual.text) {
      return setState(() => _mensaje = 'La nueva contraseña debe ser distinta de la temporal.');
    }
    setState(() => _cargando = true);
    try {
      await Sesion.instancia.cambiarPassword(_actual.text, _nueva.text);
    } on ErrorApi catch (e) {
      if (mounted) setState(() => _mensaje = e.status == 401 ? 'La contraseña temporal no es correcta.' : e.mensaje);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  Widget _campo(TextEditingController c, String pista) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          controller: c,
          obscureText: true,
          maxLength: 72,
          decoration: InputDecoration(hintText: pista, prefixIcon: const Icon(Icons.lock_outline_rounded), counterText: ''),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    final tituloEstilo = TextStyle(fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -.6, color: tx.texto);
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: FondoDecorativo()),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: tx.superficie,
                      borderRadius: BorderRadius.circular(Tx.radioL),
                      border: Border.all(color: tx.borde),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.key_rounded, size: 40, color: tx.primario),
                        const SizedBox(height: 12),
                        Wrap(children: [
                          Text('Crea tu nueva ', style: tituloEstilo),
                          TextoDegradado('contraseña', estilo: tituloEstilo),
                        ]),
                        const SizedBox(height: 6),
                        Text('Entraste con una contraseña temporal. Elige una nueva para proteger tu cuenta.',
                            style: TextStyle(color: tx.textoSuave, fontSize: 15)),
                        const SizedBox(height: 18),
                        _campo(_actual, 'Contraseña temporal'),
                        _campo(_nueva, 'Contraseña nueva (mínimo 8)'),
                        _campo(_repetir, 'Repite la contraseña nueva'),
                        if (_mensaje != null) ...[Alerta(_mensaje!), const SizedBox(height: 12)],
                        BotonPrincipal(texto: 'Guardar contraseña', cargando: _cargando, onPressed: _guardar),
                        Center(
                          child: TextButton(onPressed: Sesion.instancia.cerrarSesion, child: const Text('Cerrar sesión')),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
