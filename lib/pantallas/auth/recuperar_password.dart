// "¿La olvidaste?" (igual que pages/Auth/RecuperarPassword.jsx):
// 1) se escribe el correo y llega un código de 6 números; 2) código + contraseña nueva e inicia sesión.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../servicios/api.dart';
import '../../servicios/sesion.dart';
import '../../tema/colores.dart';
import '../../widgets/comunes.dart';

class RecuperarPassword extends StatefulWidget {
  const RecuperarPassword({super.key, required this.correoInicial, required this.onVolver, required this.decir});

  final String correoInicial;
  final VoidCallback onVolver;
  final void Function(String? texto, [int ms]) decir;

  @override
  State<RecuperarPassword> createState() => _RecuperarPasswordState();
}

class _RecuperarPasswordState extends State<RecuperarPassword> {
  late final _correo = TextEditingController(text: widget.correoInicial);
  final _codigo = TextEditingController();
  final _nueva = TextEditingController();
  bool _pasoCodigo = false;
  bool _cargando = false;
  bool _verPassword = false;
  String? _error;
  String? _aviso;

  @override
  void dispose() {
    _correo.dispose();
    _codigo.dispose();
    _nueva.dispose();
    super.dispose();
  }

  Future<void> _pedirCodigo() async {
    FocusScope.of(context).unfocus();
    final correo = _correo.text.trim();
    if (correo.isEmpty) {
      setState(() => _error = 'Escribe el correo de tu cuenta.');
      return;
    }
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      await Sesion.instancia.pedirCodigoRestablecer(correo);
      setState(() {
        _pasoCodigo = true;
        _aviso = 'Si el correo tiene una cuenta, te enviamos un código de 6 números. Revisa también la carpeta de spam.';
      });
      widget.decir('Revisa tu correo', 3000);
    } on ErrorApi catch (e) {
      setState(() => _error = e.mensaje);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  Future<void> _restablecer() async {
    FocusScope.of(context).unfocus();
    if (_codigo.text.length != 6) {
      setState(() => _error = 'El código tiene 6 números.');
      return;
    }
    if (_nueva.text.length < 8) {
      setState(() => _error = 'La contraseña nueva debe tener mínimo 8 caracteres.');
      return;
    }
    setState(() {
      _cargando = true;
      _error = null;
    });
    widget.decir('Un momento…', 10000);
    try {
      await Sesion.instancia.restablecerConCodigo(_correo.text.trim(), _codigo.text, _nueva.text);
    } on ErrorApi catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.mensaje;
        _codigo.clear();
      });
      widget.decir('Revisa el código', 3000);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    final tituloEstilo = TextStyle(fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -.6, color: tx.texto);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Insignia('Recuperar cuenta'),
        const SizedBox(height: 12),
        Wrap(children: [
          Text('Nueva ', style: tituloEstilo),
          TextoDegradado('contraseña', estilo: tituloEstilo),
        ]),
        const SizedBox(height: 4),
        Text(
          _pasoCodigo
              ? 'Escribe el código que llegó a ${_correo.text.trim()} y elige tu nueva contraseña.'
              : 'Escribe el correo de tu cuenta y te enviaremos un código para cambiarla.',
          style: TextStyle(color: tx.textoSuave, fontSize: 15),
        ),
        const SizedBox(height: 18),
        if (!_pasoCodigo) ...[
          TextField(
            controller: _correo,
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            onSubmitted: (_) => _pedirCodigo(),
            decoration: const InputDecoration(hintText: 'tucorreo@ejemplo.com', prefixIcon: Icon(Icons.mail_outline_rounded)),
          ),
        ] else ...[
          if (_aviso != null) ...[Alerta(_aviso!, info: true), const SizedBox(height: 14)],
          TextField(
            controller: _codigo,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            maxLength: 6,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            autofillHints: const [AutofillHints.oneTimeCode],
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: 10),
            decoration: const InputDecoration(hintText: '••••••', counterText: ''),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _nueva,
            obscureText: !_verPassword,
            maxLength: 72,
            onSubmitted: (_) => _restablecer(),
            decoration: InputDecoration(
              hintText: 'Contraseña nueva (mínimo 8)',
              prefixIcon: const Icon(Icons.lock_outline_rounded),
              counterText: '',
              suffixIcon: IconButton(
                icon: Icon(_verPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                onPressed: () => setState(() => _verPassword = !_verPassword),
              ),
            ),
          ),
        ],
        if (_error != null) ...[const SizedBox(height: 14), Alerta(_error!)],
        const SizedBox(height: 18),
        BotonPrincipal(
          texto: _pasoCodigo ? 'Cambiar contraseña y entrar' : 'Enviarme el código',
          textoCargando: _pasoCodigo ? 'Cambiando…' : 'Enviando…',
          cargando: _cargando,
          flecha: true,
          onPressed: _pasoCodigo ? _restablecer : _pedirCodigo,
        ),
        const SizedBox(height: 8),
        Center(
          child: Wrap(
            alignment: WrapAlignment.center,
            children: [
              if (_pasoCodigo)
                TextButton(
                  onPressed: () => setState(() {
                    _pasoCodigo = false;
                    _codigo.clear();
                    _error = null;
                  }),
                  child: Text('Cambiar correo', style: TextStyle(color: tx.primario, fontWeight: FontWeight.w700)),
                ),
              TextButton(
                onPressed: widget.onVolver,
                child: Text('Volver a iniciar sesión', style: TextStyle(color: tx.primario, fontWeight: FontWeight.w800)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
