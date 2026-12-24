# Little Genesis

![Primera escena renderizada en Godot](docs/isla.png)

Un mundo en miniatura para Android e iPhone. La idea es devolver la vida a una isla y acompañar a una pequeña comunidad mientras aprende a vivir en ella.

**F0 · Proyecto inicial de Godot 4.8 Standard.** La primera escena muestra una isla 3D con árboles, agua y una casa. Arrastra para girar la cámara y usa la rueda del ratón para acercarte. Es una prueba visual. La construcción, los oficios controlados por el jugador y la economía están pendientes.

## Abrir en Windows

1. Instala [Godot 4.8 Standard para Windows x86_64](https://github.com/godotengine/godot-builds/releases/download/4.8-stable/Godot_v4.8-stable_win64.exe.zip). Extrae el ZIP y abre el ejecutable. No necesitas .NET.
2. Con la sesión de GitHub iniciada, [descarga el proyecto](https://github.com/apergas/little-genesis/archive/refs/heads/main.zip) y extrae la carpeta completa.
3. En el gestor de proyectos de Godot pulsa **Importar**, selecciona el archivo `project.godot` y abre el proyecto. Pulsa **F5**.

Para seguir desarrollando desde Windows, conviene clonar el repositorio en lugar de bajar el ZIP. Consulta la [guía de trabajo entre equipos](docs/entorno.md).

## Documentación

| Documento | Contenido |
|---|---|
| [Especificación general](docs/specs/2026-12-24-little-genesis.md) | Borrador para revisión. Control humano por oficio, economía y progresión |
| [Arquitectura Godot](docs/specs/2026-12-24-arquitectura-godot.md) | Escenas, carpetas, contratos, persistencia y pruebas |
| [Diseño de juego](docs/diseno.md) | Experiencia, mecánicas, autonomía y límites del primer prototipo |
| [Arte y rendimiento](docs/arte.md) | Estética low poly premium, Blender, presupuesto móvil y prueba de cámara |
| [Entorno](docs/entorno.md) | Windows, Mac, Git, herramientas, pruebas y exportación |
| [Fases](docs/fases.md) | Secuencia de desarrollo y criterios para avanzar |

El proyecto se puede abrir sin Blender, MCP, SDK móviles ni credenciales de IA. Los recursos de la escena inicial se generan en Godot. Este repositorio contiene el proyecto fuente. Aún no se distribuyen aplicaciones instalables para móvil.
