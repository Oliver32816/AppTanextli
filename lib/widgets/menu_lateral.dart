// Menú lateral (igual que components/Sidebar.jsx): en el celular se desliza desde la izquierda.
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../servicios/sesion.dart';
import '../tema/colores.dart';
import 'comunes.dart';

class _Seccion {
  const _Seccion(this.ruta, this.texto, this.icono, this.tono);
  final String ruta;
  final String texto;
  final IconData icono;
  final Color tono;
}

const _secciones = [
  _Seccion('/menu', 'Inicio', Icons.home_rounded, Tx.verde400),
  _Seccion('/categoria/colores', 'Colores', Icons.palette_rounded, Color(0xFF9B7EF0)),
  _Seccion('/categoria/numeros', 'Números', Icons.pin_rounded, Color(0xFF4F9BE6)),
  _Seccion('/categoria/familia', 'Familia', Icons.family_restroom_rounded, Tx.naranja500),
  _Seccion('/categoria/frases', 'Frases', Icons.forum_rounded, Tx.verde400),
  _Seccion('/camara', 'XAR Náhuatl', Icons.photo_camera_rounded, Color(0xFF4F9BE6)),
];

class MenuLateral extends StatelessWidget {
  const MenuLateral({super.key});

  @override
  Widget build(BuildContext context) {
    final oscuro = context.tx.oscuro;
    final actual = GoRouterState.of(context).matchedLocation;
    final usuario = Sesion.instancia.usuario;
    final nombre = '${usuario?['nombre_usuario'] ?? ''}'.trim();
    final inicial = nombre.isEmpty ? '?' : nombre.characters.first.toUpperCase();

    Widget enlace(String ruta, String texto, IconData icono, {Color tono = Tx.verde400}) {
      final activo = actual == ruta || (ruta != '/menu' && actual.startsWith(ruta));
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Material(
          color: activo ? Colors.white.withValues(alpha: .14) : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () {
              Navigator.of(context).pop(); // cierra el menú
              if (!activo) context.go(ruta);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: activo ? tono : Colors.white.withValues(alpha: .08),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icono, size: 19, color: Colors.white),
                  ),
                  const SizedBox(width: 12),
                  Text(texto,
                      style: TextStyle(
                        color: activo ? Colors.white : Colors.white.withValues(alpha: .78),
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      )),
                ],
              ),
            ),
          ),
        ),
      );
    }

    Widget titulo(String t) => Padding(
          padding: const EdgeInsets.fromLTRB(10, 16, 10, 6),
          child: Text(t,
              style: TextStyle(
                color: Colors.white.withValues(alpha: .45),
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.4,
              )),
        );

    return Drawer(
      width: 290,
      backgroundColor: Colors.transparent,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: oscuro ? const [Color(0xFF12291E), Color(0xFF08130E)] : const [Tx.verde700, Tx.verde900],
          ),
        ),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 18),
            children: [
              Row(
                children: [
                  const MarcaTanextli(claro: true),
                  const Spacer(),
                  const BotonTema(claro: true),
                ],
              ),
              if (usuario != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .08),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: Tx.verde400,
                        child: Text(
                          inicial,
                          style: const TextStyle(color: Tx.verde900, fontWeight: FontWeight.w800),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${usuario['nombre_usuario'] ?? ''}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                            Text('${usuario['correo'] ?? ''}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: Colors.white.withValues(alpha: .6), fontSize: 12)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              titulo('APRENDER'),
              for (final s in _secciones) enlace(s.ruta, s.texto, s.icono, tono: s.tono),
              titulo('CUENTA'),
              enlace('/perfil', 'Perfil', Icons.person_rounded),
              enlace('/configuracion', 'Configuración', Icons.settings_rounded),
              enlace('/acerca-de', 'Acerca de', Icons.info_rounded),
              if (Sesion.instancia.esAdmin) enlace('/administracion', 'Administración', Icons.admin_panel_settings_rounded),
              const SizedBox(height: 18),
              Material(
                color: const Color(0xFFD64545).withValues(alpha: .16),
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () {
                    Navigator.of(context).pop();
                    Sesion.instancia.cerrarSesion();
                  },
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                    child: Row(
                      children: [
                        Icon(Icons.logout_rounded, color: Color(0xFFFFC9C9), size: 20),
                        SizedBox(width: 12),
                        Text('Cerrar sesión', style: TextStyle(color: Color(0xFFFFC9C9), fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
