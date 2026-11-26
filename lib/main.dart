// Tanextli · app móvil en Flutter.
// Misma app que la web (FrontendTanextli): mismo servidor, mismas APIs y mismo progreso.
import 'dart:async';

import 'package:flutter/material.dart';

import 'app.dart';
import 'servicios/almacen.dart';
import 'servicios/contenido.dart';
import 'servicios/preferencias.dart';
import 'servicios/tema.dart';
import 'widgets/tany/capas.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    debugPrint('[Tanextli] 1/3 almacenamiento…');
    await Almacen.iniciar().timeout(const Duration(seconds: 10));
    debugPrint('[Tanextli] 2/3 contenido…');
    await Contenido.cargar().timeout(const Duration(seconds: 10));
    debugPrint('[Tanextli] 3/3 tema…');
    ControlTema.instancia.iniciar();
    Preferencias.iniciar(); // letra grande y apodo
    CapasTany.cargar(); // las capas de Tany se preparan mientras abre la app
    debugPrint('[Tanextli] listo, abriendo la app');
    runApp(const TanextliApp());
  } catch (error, pila) {
    // Si algo falla al arrancar, se muestra en pantalla en lugar de quedarse en el logo
    debugPrint('[Tanextli] ERROR al arrancar: $error\n$pila');
    runApp(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: SelectableText('No se pudo abrir Tanextli:\n\n$error\n\n$pila'),
          ),
        ),
      ),
    ));
  }
}