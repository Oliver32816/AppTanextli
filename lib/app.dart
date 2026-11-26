// App y rutas (igual que App.jsx): las mismas direcciones que la web.
// Sin sesión cualquier ruta muestra el login; con contraseña temporal pide cambiarla;
// con el correo sin confirmar pide verificarlo; después, el menú.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';

import 'pantallas/acerca/pantalla_acerca.dart';
import 'pantallas/auth/cambiar_password.dart';
import 'pantallas/auth/pantalla_auth.dart';
import 'pantallas/auth/verificar_correo.dart';
import 'pantallas/bienvenida/pantalla_bienvenida.dart';
import 'pantallas/cargando.dart';
import 'pantallas/categoria/pantalla_categoria_intro.dart';
import 'pantallas/categoria/pantalla_lecciones.dart';
import 'pantallas/configuracion/pantalla_configuracion.dart';
import 'pantallas/en_construccion.dart';
import 'pantallas/leccion/pantalla_leccion.dart';
import 'pantallas/legal/pantalla_legal.dart';
import 'pantallas/menu/pantalla_menu.dart';
import 'pantallas/perfil/pantalla_perfil.dart';
import 'servicios/preferencias.dart';
import 'servicios/sesion.dart';
import 'servicios/tema.dart';
import 'tema/colores.dart';
import 'widgets/tany.dart';

const _rutasDeAcceso = ['/cargando', '/entrar', '/cambiar-password', '/verificar-correo'];
const _rutasPublicas = ['/terminos', '/privacidad'];

GoRouter _crearRutas(Sesion sesion) => GoRouter(
      initialLocation: '/menu',
      refreshListenable: sesion,
      redirect: (context, state) {
        final ruta = state.matchedLocation;
        if (_rutasPublicas.contains(ruta)) return null;
        if (sesion.revisando) return ruta == '/cargando' ? null : '/cargando';

        final u = sesion.usuario;
        if (u == null) return ruta == '/entrar' ? null : '/entrar';
        if (u['debe_cambiar_password'] == true) return ruta == '/cambiar-password' ? null : '/cambiar-password';
        if (sesion.correoPendiente) return ruta == '/verificar-correo' ? null : '/verificar-correo';
        // La primera vez que entra, la bienvenida con Tany
        if (Bienvenida.pendiente(u)) return ruta == '/bienvenida' ? null : '/bienvenida';

        if (_rutasDeAcceso.contains(ruta)) return '/menu';
        if (ruta == '/administracion' && !sesion.esAdmin) return '/menu';
        return null;
      },
      routes: [
        GoRoute(path: '/', redirect: (context, state) => '/menu'),
        GoRoute(path: '/cargando', builder: (context, state) => const PantallaCargando()),
        GoRoute(path: '/entrar', builder: (context, state) => const PantallaAuth()),
        GoRoute(path: '/cambiar-password', builder: (context, state) => const PantallaCambiarPassword()),
        GoRoute(path: '/verificar-correo', builder: (context, state) => const PantallaVerificarCorreo()),
        GoRoute(path: '/menu', builder: (context, state) => const PantallaMenu()),
        GoRoute(
          path: '/categoria/:id',
          builder: (context, state) => PantallaCategoriaIntro(categoriaId: state.pathParameters['id']!),
          routes: [
            GoRoute(
              path: 'lecciones',
              builder: (context, state) => PantallaLecciones(categoriaId: state.pathParameters['id']!),
            ),
            GoRoute(
              path: 'leccion/:leccionId',
              builder: (context, state) => PantallaLeccion(
                categoriaId: state.pathParameters['id']!,
                leccionId: int.tryParse(state.pathParameters['leccionId'] ?? '') ?? 0,
              ),
            ),
          ],
        ),
        GoRoute(path: '/perfil', builder: (context, state) => const PantallaPerfil()),
        GoRoute(path: '/configuracion', builder: (context, state) => const PantallaConfiguracion()),
        GoRoute(path: '/acerca-de', builder: (context, state) => const PantallaAcerca()),
        GoRoute(path: '/bienvenida', builder: (context, state) => const PantallaBienvenida()),
        GoRoute(
          path: '/camara',
          builder: (context, state) => const PantallaEnConstruccion(titulo: 'XAR Náhuatl', fase: 'fase 6'),
        ),
        GoRoute(
          path: '/administracion',
          builder: (context, state) => const PantallaEnConstruccion(titulo: 'Administración', fase: 'fase 6'),
        ),
        GoRoute(path: '/terminos', builder: (context, state) => const PantallaLegal(privacidad: false)),
        GoRoute(path: '/privacidad', builder: (context, state) => const PantallaLegal(privacidad: true)),
      ],
      errorBuilder: (context, state) =>
          const PantallaEnConstruccion(titulo: 'Esta página no existe', fase: 'revisa la dirección'),
    );

class TanextliApp extends StatefulWidget {
  const TanextliApp({super.key});

  @override
  State<TanextliApp> createState() => _TanextliAppState();
}

class _TanextliAppState extends State<TanextliApp> {
  late final GoRouter _rutas = _crearRutas(Sesion.instancia);

  @override
  void initState() {
    super.initState();
    Sesion.instancia.iniciar(); // revisa la sesión guardada y trae el progreso del servidor
  }

  @override
  void dispose() {
    _rutas.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: ControlTema.instancia.elegido,
      builder: (context, _, __) => MaterialApp.router(
        title: 'Tanextli',
        debugShowCheckedModeBanner: false,
        theme: construirTema(TxColores.claro),
        darkTheme: construirTema(TxColores.noche),
        themeMode: ControlTema.instancia.modo,
        routerConfig: _rutas,
        // Cualquier toque cuenta como actividad (Tany se duerme tras 20 s sin tocar la pantalla)
        builder: (context, hijo) => Listener(
          onPointerDown: (_) => ActividadTany.tocar(),
          onPointerMove: (_) => ActividadTany.tocar(),
          // Configuración → "Letra más grande"
          child: ValueListenableBuilder<bool>(
            valueListenable: Preferencias.letraGrande,
            builder: (context, grande, _) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: grande ? const TextScaler.linear(1.15) : MediaQuery.of(context).textScaler,
              ),
              child: hijo ?? const SizedBox.shrink(),
            ),
          ),
        ),
        locale: const Locale('es', 'MX'),
        supportedLocales: const [Locale('es', 'MX'), Locale('es'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
      ),
    );
  }
}
