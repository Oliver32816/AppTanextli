# Tanextli · App móvil en Flutter

Misma app que la web (FrontendTanextli): mismo servidor, mismas APIs y mismo progreso.
Los datos de las lecciones salen de la web (`data/categorias.js`, `data/lecciones.js`, `data/lobita.json`)
convertidos a JSON en `assets/datos/`.

## Fases

| Fase | Contenido | Estado |
|------|-----------|--------|
| 1 | Base: tema claro/oscuro, API, sesión, latido, login, registro, recuperar contraseña, verificar correo, contraseña temporal, menú principal, menú lateral | ✅ |
| 2 | Categoría (presentación) y lista de lecciones con progreso | ⏳ |
| 3 | Lección: todas las actividades, audios y guardado de progreso | ⏳ |
| 4 | Tany animada por capas (ojos, cejas, boca, cola) y voz completa | ⏳ |
| 5 | Perfil, Configuración, Acerca de, Términos, Privacidad, Bienvenida | ⏳ |
| 6 | XAR Náhuatl (cámara con reconocimiento de objetos) y Administración | ⏳ |
| 7 | Login nativo con Google, ícono, pantalla de inicio y APK de publicación | ⏳ |

## Estructura

```
lib/
  main.dart            arranque
  app.dart             rutas (mismas que la web) y tema
  servicios/           api, sesión, progreso, estadísticas, audios, contenido, tema
  tema/colores.dart    colores --tx-* de la web (claro y oscuro)
  widgets/             piezas compartidas (fondo, Tany, menú lateral, barra superior)
  pantallas/           una carpeta por sección
```
