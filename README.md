# Little Genesis

![Escena de F1.6 en Godot](docs/results/f1-6-escritorio.png)

Un mundo en miniatura para Android e iPhone. La idea es devolver la vida a una isla y acompañar a una pequeña comunidad mientras aprende a vivir en ella.

**F1.6 · [Selección táctil](docs/results/f1-6.md) en Godot 4.8 Standard.** La primera escena muestra una isla 3D con [siete pinos](docs/results/f1-3.md), agua y una casa. Arrastra para girar la cámara. Usa la rueda del ratón o el gesto de pellizco para cambiar el zoom. Pulsa **Recentrar** para recuperar el encuadre inicial. Toca un objeto para identificarlo o el mar para quitar la selección. Activa **Menos movimiento** para detener las ondas y suavizar los golpes. Pulsa **Probar tala** para ver al leñador ir al pino 6 y volver con madera. Es una prueba visual. La construcción, los oficios controlados por el jugador y la economía están pendientes.

## Probar en el navegador

Con Godot 4.8, las plantillas web y Python 3, ejecuta `python3 tools/web_preview.py` desde la raíz y abre [Little Genesis](http://localhost:8080/). Consulta la [guía de configuración](docs/entorno.md#vista-web-local).

## Abrir en Windows

1. Instala [Godot 4.8 Standard para Windows x86_64](https://github.com/godotengine/godot-builds/releases/download/4.8-stable/Godot_v4.8-stable_win64.exe.zip). Extrae el ZIP y abre el ejecutable. No necesitas .NET.
2. Con la sesión de GitHub iniciada, [descarga esta versión de desarrollo](https://github.com/apergas/little-genesis/archive/refs/heads/develop.zip) y extrae la carpeta completa.
3. En el gestor de proyectos de Godot pulsa **Importar**, selecciona el archivo `project.godot` y abre el proyecto. Pulsa **F5**.

Para seguir desarrollando desde Windows, conviene clonar el repositorio en lugar de bajar el ZIP. Consulta la [guía de trabajo entre equipos](docs/entorno.md).

## Documentación

| Documento | Contenido |
|---|---|
| [Especificación general](docs/specs/2026-12-24-little-genesis.md) | Aprobada. Control humano por oficio, economía y progresión |
| [Arquitectura Godot](docs/specs/2026-12-24-arquitectura-godot.md) | Escenas, carpetas, contratos, persistencia y pruebas |
| [Planes](docs/plans/README.md) | Entregas y comprobaciones |
| [Archivo histórico](docs/legacy/README.md) | Documentos concluidos que ya no guían el desarrollo |
| [Arte y rendimiento](docs/arte.md) | Estética low poly premium, Blender, presupuesto móvil y prueba de cámara |
| [Entorno](docs/entorno.md) | Windows, Mac, Git, herramientas, pruebas y exportación |
| [Fases](docs/fases.md) | Secuencia de desarrollo y criterios para avanzar |

El proyecto se puede abrir sin Blender, MCP, SDK móviles ni credenciales de IA. La isla se genera en Godot y la [vivienda de Blender](docs/results/f1-2.md) se incluye en formato GLB. Este repositorio contiene el proyecto fuente. Aún no se distribuyen aplicaciones instalables para móvil.

## Ramas y versiones

Ver [cambios por versión](CHANGELOG.md) y [normas para Codex](AGENTS.md). La versión del producto se lee en `project.godot`, propiedad `application/config/version`. La etiqueta anotada del merge en main identifica la entrega exacta. Para identificar una copia de trabajo ejecuta `git describe --dirty --always`.

| Rama | Origen | Destino |
|---|---|---|
| main | Base del proyecto | Solo recibe entregas etiquetadas |
| develop | main | Integra planes comprobados |
| feature/LG-F1-camera | develop | develop |
| release/0.1.0 | develop | main y después main a develop |
| hotfix/0.1.1 | main | main y después main a develop |

Usar una feature por plan, con descripción corta en inglés separada por guiones. Los commits llevan verbo en imperativo en inglés y no incluyen atribución a la IA. Ejemplos de tarea y fase: `[LG-F1-T3]: Add touch controls` y `[LG-F1]: Integrate camera controls`. Integrar con `--no-ff`. Las features nunca van directamente a main.

### Cuándo publicar

En la serie 0.x incrementar Y para cada nueva capacidad visible y reiniciar Z. Incrementar Z para corregir una entrega. Incluir documentación y cambios internos en la próxima entrega. Una fase puede generar varias versiones si ofrece resultados independientes. No crear etiquetas de trabajo futuras.

| Hito | Criterio |
|---|---|
| v0.0.0 | Base F0, maqueta inicial y prueba de arranque |
| v0.1.0 prevista | Primera entrega visual de F1 |
| Siguientes 0.x | Mecánicas, entorno y progresión según entregas comprobadas |
| v1.0.0 | Primera versión jugable estable validada en Android e iPhone |

Los números de compilación de las tiendas, el formato de guardado y las reglas de simulación se versionarán por separado. Una entrega del repositorio no implica publicación en tiendas.

### Cómo cerrar una entrega

1. Actualizar las referencias remotas y comprobar que el árbol está limpio y que la versión, rama y etiqueta están libres en ambos repositorios. Abrir release/X.Y.Z desde develop. Para una urgencia abrir hotfix/X.Y.Z desde main y limitar los cambios a la corrección.
2. Ajustar config/version en project.godot sin el prefijo v. Trasladar las novedades de «Sin publicar» a una sección fechada en CHANGELOG.md. Mantener el encabezado para los siguientes cambios.
3. Ejecutar las comprobaciones de [entorno](docs/entorno.md), revisar la isla y repetir las pruebas de la fase. Registrar `[LG-F1]: Prepare release X.Y.Z`, usando la fase real.
4. Integrar la candidata en main con --no-ff. Comprobar el resultado y crear allí `git tag -a vX.Y.Z -m "Release X.Y.Z"`. Devolver main a develop con --no-ff. Si hay conflictos o fallos detener la publicación hasta resolverlos.
5. Publicar juntas las ramas afectadas y la etiqueta con git push --atomic. Comprobar en origin el commit etiquetado, la rama de entrega y que develop contiene main. Conservar release/X.Y.Z apuntando al último commit de preparación.
6. Tras cada integración comprobar las features fusionadas y aplicar la limpieza de AGENTS.md. Conservar siempre main, develop, todas las release/* y las etiquetas. Nunca desplazar una etiqueta publicada.
