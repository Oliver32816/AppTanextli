// Verificar el correo con un código de 6 números (igual que pages/Auth/VerificarCorreo.jsx).
// Cuenta nueva: obligatorio. Cuenta anterior: se puede dejar "para después".
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../servicios/api.dart';
import '../../servicios/sesion.dart';
import '../../tema/colores.dart';
import '../../widgets/comunes.dart';

class PantallaVerificarCorreo extends StatefulWidget {
  const PantallaVerificarCorreo({super.key});

  @override
  State<PantallaVerificarCorreo> createState() => _PantallaVerificarCorreoState();
}

class _PantallaVerificarCorreoState extends State<PantallaVerificarCorreo> {
  static const _esperaReenvio = 60;
  final _codigo = TextEditingController();
  final bool _obligatoria = Sesion.instancia.verificacionObligatoria;
  late bool _enviado = _obligatoria; // la cuenta nueva ya recibió su código al registrarse
  late int _espera = _obligatoria ? _esperaReenvio : 0;
  bool _cargando = false;
  bool _listo = false;
  String? _error;
  String? _aviso;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _contar();
  }

  void _contar() {
    _t?.cancel();
    _t = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_espera <= 0) {
        t.cancel();
      } else {
        setState(() => _espera--);
      }
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    _codigo.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    setState(() {
      _error = null;
      _cargando = true;
    });
    try {
      final datos = await Sesion.instancia.enviarCodigoVerificacion();
      if (datos['ya_verificado'] == true) {
        await Sesion.instancia.actualizarUsuario({'correo_verificado': true});
        return;
      }
      setState(() {
        _enviado = true;
        _espera = _esperaReenvio;
        _aviso = 'Te enviamos un código nuevo. Revisa también la carpeta de spam.';
      });
      _contar();
    } on ErrorApi catch (e) {
      setState(() => _error = e.mensaje);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  Future<void> _confirmar() async {
    FocusScope.of(context).unfocus();
    if (_codigo.text.length != 6) {
      setState(() => _error = 'El código tiene 6 números.');
      return;
    }
    setState(() {
      _error = null;
      _cargando = true;
    });
    try {
      // Primero se muestra la palomita y después entra a la app
      await Api.pedir('/auth/verificacion/confirmar', metodo: 'POST', cuerpo: {'codigo': _codigo.text});
      setState(() => _listo = true);
      await Future<void>.delayed(const Duration(milliseconds: 1400));
      await Sesion.instancia.actualizarUsuario({'correo_verificado': true});
    } on ErrorApi catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.mensaje;
        _codigo.clear();
      });
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tx = context.tx;
    final correo = Sesion.instancia.usuario?['correo'] ?? 'tu correo';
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
                  child: Aparecer(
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
                          Row(children: [const Spacer(), const BotonTema()]),
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 400),
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              color: _listo ? Tx.verde400 : tx.verde100,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Icon(_listo ? Icons.check_rounded : Icons.mail_outline_rounded,
                                size: 34, color: _listo ? Colors.white : tx.primario),
                          ),
                          const SizedBox(height: 16),
                          if (_listo) ...[
                            Wrap(children: [
                              Text('¡Correo ', style: tituloEstilo),
                              TextoDegradado('verificado', estilo: tituloEstilo),
                              Text('!', style: tituloEstilo),
                            ]),
                            const SizedBox(height: 6),
                            Text('Gracias. Si algún día olvidas tu contraseña, podrás recuperarla con tu correo.',
                                style: TextStyle(color: tx.textoSuave, fontSize: 15)),
                          ] else ...[
                            Wrap(children: [
                              Text('Verifica tu ', style: tituloEstilo),
                              TextoDegradado('correo', estilo: tituloEstilo),
                            ]),
                            const SizedBox(height: 6),
                            Text(
                              _enviado
                                  ? 'Enviamos un código de 6 números a $correo. Escríbelo aquí para confirmar que el correo es tuyo.'
                                  : 'Confirma que $correo es tu correo. Así podrás recuperar tu cuenta si olvidas tu contraseña.',
                              style: TextStyle(color: tx.textoSuave, fontSize: 15),
                            ),
                            const SizedBox(height: 18),
                            if (_enviado) ...[
                              if (_aviso != null) ...[Alerta(_aviso!, info: true), const SizedBox(height: 14)],
                              TextField(
                                controller: _codigo,
                                keyboardType: TextInputType.number,
                                textAlign: TextAlign.center,
                                maxLength: 6,
                                autofocus: true,
                                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                autofillHints: const [AutofillHints.oneTimeCode],
                                onSubmitted: (_) => _confirmar(),
                                style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: 10),
                                decoration: const InputDecoration(hintText: '••••••', counterText: ''),
                              ),
                            ],
                            if (_error != null) ...[const SizedBox(height: 14), Alerta(_error!)],
                            const SizedBox(height: 16),
                            BotonPrincipal(
                              texto: _enviado ? 'Verificar correo' : 'Enviarme el código',
                              textoCargando: _enviado ? 'Verificando…' : 'Enviando…',
                              cargando: _cargando,
                              onPressed: _enviado ? _confirmar : _enviar,
                            ),
                            if (_enviado)
                              Center(
                                child: TextButton(
                                  onPressed: _espera > 0 || _cargando ? null : _enviar,
                                  child: Text(_espera > 0 ? '¿No llegó? Reenviar en $_espera s' : '¿No llegó? Reenviar código'),
                                ),
                              ),
                            const SizedBox(height: 4),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (!_obligatoria)
                                  TextButton(
                                    onPressed: Sesion.instancia.posponerVerificacion,
                                    child: const Text('Ahora no'),
                                  ),
                                TextButton(
                                  onPressed: Sesion.instancia.cerrarSesion,
                                  child: const Text('Cerrar sesión'),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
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
