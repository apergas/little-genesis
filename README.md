# Little Genesis

![Escena de F2.4 en Godot](docs/results/f2-4-escritorio.png)

Un mundo en miniatura para Android e iPhone. La idea es devolver la vida a una isla y acompañar a una pequeña comunidad mientras aprende a vivir en ella.

**F4.2 · [Sugerencias hasta la primera mejora](docs/results/f4-2.md) en Godot 4.8 Standard.** La isla empieza en pausa con una hoguera y dos personas libres. Toca los frutos, el bosque o la roca, o usa los botones inferiores. Elige cuántas personas trabajan, pulsa **Confirmar** y después **×1**. Irán, recogerán y entregarán en la hoguera hasta que cambies la orden. Al cerrar cada día se comen dos raciones por persona. **Construir** permite elegir entre un refugio, que da casa a dos personas más, una granja en la tierra fértil, un aserradero junto al bosque, una cantera junto a la roca y un taller, donde **Mejoras** permite elegir qué preparar. Alguien debe levantar cada obra. Con casa y comida para dos días, **Habitantes** permite invitar a una persona más. Arrastra para girar, pellizca o usa la rueda para acercar y pulsa **Recentrar** para volver. **Objetivo** muestra el progreso hacia una comunidad estable de cuatro personas. La partida se guarda sola en el dispositivo y **Partida** permite empezar otra o volver a la anterior. Las sugerencias superiores acompañan la primera partida hasta la primera mejora y se pueden omitir o recuperar en **Partida**.

## Probar en el navegador

Juega a la última versión publicada en [GitHub Pages](https://apergas.github.io/little-genesis/).

Con Godot 4.8, las plantillas web y Python 3, ejecuta `python3 tools/web_preview.py` desde la raíz y abre [Little Genesis](http://localhost:8080/). Consulta la [guía de configuración](docs/entorno.md#vista-web-local).

## Abrir en el editor

1. Instala [Godot 4.8 Standard](https://godotengine.org/download/archive/4.8-stable/). No necesitas .NET.
2. Clona el repositorio y cambia a develop. Consulta la [guía de entorno](docs/entorno.md).
3. En el gestor de proyectos de Godot pulsa **Importar**, selecciona `project.godot` y abre el proyecto. Pulsa **F5**.

## Documentación

| Documento | Contenido |
|---|---|
| [Especificación general](docs/specs/2026-12-24-little-genesis.md) | Aprobada. Control humano por oficio, economía y progresión |
| [Arquitectura Godot](docs/specs/2026-12-24-arquitectura-godot.md) | Escenas, carpetas, contratos, persistencia y pruebas |
| [Planes](docs/plans/README.md) | Entregas y comprobaciones |
| [Archivo histórico](docs/legacy/README.md) | Documentos concluidos que ya no guían el desarrollo |
| [Arte y rendimiento](docs/arte.md) | Estética de formas suaves, Blender, presupuesto móvil y prueba de cámara |
| [Entorno](docs/entorno.md) | Mac, Git, herramientas, pruebas y exportación |
| [Mediciones](docs/mediciones.md) | Protocolo y resultados de rendimiento en dispositivos |
| [Fases](docs/fases.md) | Secuencia de desarrollo y criterios para avanzar |

El proyecto se puede abrir sin Blender, MCP, SDK móviles ni credenciales de IA. Los [modelos de Blender](docs/arte.md) se incluyen en formato GLB. Este repositorio contiene el proyecto fuente. Aún no se distribuyen aplicaciones instalables para móvil.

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
| v0.1.0 | Primera entrega visual de F1, instalada en un iPhone |
| v0.2.0 | Primera partida que se puede jugar, F2.2 |
| v0.2.1 | Versión web en GitHub Pages |
| v0.3.0 | Construcción, habitantes, primer objetivo y guardado, F2.3 a F2.5. Pendiente de probar en teléfono |
| v0.4.0 | Sugerencias para la primera partida y equilibrio de la comida, F2.6 y F2.7. Pendiente de probar en teléfono |
| v0.4.1 | Flecha sobre las obras que esperan a alguien y retirada de Menos movimiento |
| v0.5.0 | Aserradero y cantera, F2.8. Pendiente de probar en teléfono |
| v0.6.0 | Taller y primeras mejoras, F4.1. Pendiente de probar en teléfono |
| v0.6.1 | Sugerencias hasta la primera mejora, F4.2. Pendiente de probar en teléfono |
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
