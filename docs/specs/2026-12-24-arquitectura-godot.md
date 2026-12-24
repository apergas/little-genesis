# Little Genesis · Arquitectura de Godot 4.8

Aprobada el 24 de diciembre de 2026 · [Especificación del juego](2026-12-24-little-genesis.md) · [Entorno](../entorno.md)

## 1. Decisión y alternativas

Godot Standard, GDScript tipado, renderizador Mobile, interfaz Control y mundo Node3D. Una partida local, una autoridad sobre el estado y una sola base de código para iOS y Android.

| Opción | Coste de empezar | Pruebas sin gráficos | Coste de cambiar el arte |
|---|---|---|---|
| Recomendada. Escenas por función y simulación independiente | Separar datos y presentación al principio | Se pueden simular jornadas sin instanciar el mapa | Cambiar el modelo conserva la lógica |
| Mantener la escena única de F0 | Mínimo | Exige iniciar toda la maqueta | Cada cambio pasa por el mismo script |
| Cada habitante y edificio controla su economía desde un Node | Bajo para una escena pequeña | Depende del árbol y del orden de actualización | Hay que conservar nodos y ciclos de vida concretos |

Se elige la primera como propuesta. No hace falta un framework de entidades, un bus global de mensajes ni un servidor. La organización por escenas sigue las recomendaciones de Godot. La separación de la simulación es una decisión del proyecto para probar la economía y garantizar que solo el jugador emite órdenes.

## 2. Estructura objetivo

Este árbol es una guía para los planes. Crear cada carpeta cuando tenga contenido. Los nombres de archivos son ejemplos de responsabilidades.

```text
res://
  project.godot
  main/
    main.tscn
    main.gd
  game/
    session/
      game_session.gd
      game_clock.gd
    world/
      island.tscn
      island.gd
      terrain/
      water/
      orbit_camera/
        orbit_camera.tscn
        orbit_camera.gd
    buildings/
      building_definition.gd
      farm/
        farm.tscn
        farm.gd
        farm.tres
        farm.glb
    villagers/
      villager.tscn
      villager.gd
      animations/
    research/
      upgrade_definition.gd
      upgrades/
    ui/
      hud/
      assignment_panel/
      build_panel/
      research_panel/
      settings/
  simulation/
    world_state.gd
    orders/
    economy/
    routes/
    construction/
    environment/
    research/
  persistence/
    save_store.gd
    migrations/
  shared/
    materials/
    audio/
    theme/
  localization/
  tests/
    smoke.gd
    unit/
    integration/
    fixtures/
  addons/
  art_source/       (.gdignore)
  docs/             (.gdignore)
```

Escena, controlador, malla, materiales y sonidos exclusivos se guardan juntos. Solo compartir recursos cuando exista un segundo consumidor. Los originales de Blender van en art_source, excluidos de importación. Los GLB exportados viven con la escena que los instancia. Envolver la escena importada en una escena propia para conservar puntos de interacción y animación al reimportar. Excluir tests, originales y documentos de los paquetes móviles. Reservar addons para complementos verificados. Versionar .uid, archivos de configuración de importación necesarios y recursos fuente. Ignorar .godot, binarios exportados, firmas y secretos.

Usar snake_case para directorios, archivos, funciones, señales y variables, PascalCase para clases y nodos, CONSTANT_CASE para constantes. Sangría con tabuladores. Tipar parámetros, resultados y colecciones de dominio. Preferir composición frente a jerarquías extensas. Usar identificadores estables independientes de los nombres traducidos. Centralizar textos traducibles y unidades. Evitar rutas absolutas y diferencias que dependan de mayúsculas.

## 3. Propiedad y dependencias

- Main compone la sesión, la vista de isla, la cámara, la interfaz y el almacén de partidas. Una escena hija comunica intenciones mediante señales. Su padre conecta las señales y entrega los datos necesarios. Evitar búsquedas desde la raíz y referencias a hermanos ocultas en nodos reutilizables.
- GameSession recibe las intenciones humanas y es el único escritor del estado. Cada sesión posee su propio WorldState. Crear una partida nueva descarta temporizadores, señales y referencias anteriores. Ningún AutoLoad posee habitantes ni inventario. Considerar uno solo para servicios realmente persistentes, como preferencias.
- Simulation utiliza objetos RefCounted y valores simples. Desconoce cámara, animación, sistema de archivos, hora del dispositivo y árbol de escenas. Recibe reglas por valor o como referencias de solo lectura. Los Resource .tres describen costes, requisitos y presentación estática. Nunca almacenar progreso de una partida en un Resource compartido.
- La vista recibe una instantánea de lectura y eventos de cambio con identificadores. Interpola desplazamientos y reproduce efectos. Una animación omitida, repetida o interrumpida no entrega bienes. La interfaz muestra el resultado confirmado y puede consultar una previsión sin alterar el mundo.
- SaveStore traduce el estado a un esquema versionado. El dominio no importa SaveStore. Las pruebas construyen estados mínimos y pueden sustituir el almacén por memoria.

## 4. Contratos y orden temporal

| Operación conceptual | Entrada | Salida y garantía |
|---|---|---|
| Previsualizar | Estado, tipo de obra, parcela y revisión | Coste, vecindad, ruta y motivo de rechazo. Sin reservar |
| Emitir orden | ID único, revisión, tipo y parámetros del jugador | Aceptación con nueva revisión o rechazo sin gasto. Repetir el mismo ID y contenido devuelve su resultado |
| Avanzar | Estado, reglas y un paso fijo | Siguiente estado, entregas, bloqueos y cambios visuales ordenados |
| Consultar | Revisión y selección | Estado de lectura, personal disponible, producción y razones de espera |
| Guardar y abrir | Instantánea o ranura | Nueva generación validada o error recuperable |

El reloj acumula tiempo solo en primer plano y sin pausa. La sesión serializa intenciones por orden de recepción entre pasos. Una previsión obsoleta se recalcula y requiere confirmación si cambian condiciones. En cada paso resolver rutas y capacidad, trabajo, entregas, obras y mejoras, y después consumo al cierre del día. Recorrer destinos por ID estable. Las mejoras tienen efecto desde el siguiente paso. Un paso nunca reasigna habitantes ni inicia nuevas obras. Usar enteros para cantidades, tiempo simulado y trabajo. El dibujo puede usar fracciones.

Estado mínimo persistido: versión de formato, versión de reglas, ID de mundo, semilla y estado aleatorio si procede, paso, revisión, parcelas y conexiones, población y trabajos, cargas, inventario libre y reservado, proyectos, tecnologías, bloqueos y órdenes procesadas necesarias para reintentos. Guardar identificadores, cantidades y progreso, nunca nodos ni rutas del editor. Registrar preferencias visuales por separado.

## 5. Persistencia y errores

Usar user:// con dos generaciones por ranura. Escribir la inactiva, cerrar, releer y validar esquema, integridad y referencias antes de considerarla vigente. Al abrir elegir la última válida. Si hay corrupción comunicar la recuperación. Si el formato es futuro conservarlo y no sobrescribirlo. Migrar en copia con prueba de la versión anterior. Si falta espacio, conservar el estado actual y el último guardado e informar con opción de reintento. Al suspender, pausar primero y solicitar guardado. Guardar también regularmente para tolerar cierres inesperados. Al volver, descartar el tiempo de ausencia y esperar reanudación humana.

## 6. Transición y pruebas

F0 conserva scenes/main.tscn, scripts/main.gd y tests/smoke.gd. En F1 extraer cámara, terreno y casa por separado usando el editor para mover recursos. Actualizar conjuntamente la escena principal, sus referencias y la prueba de arranque. Probar desde un clon sin caché después de cada extracción. Introducir dominio y guardados en F2, entorno en F3 y mejoras en F4.

| ID | Verificación de arquitectura |
|---|---|
| LG-AR01 | Abrir cada escena de cámara, isla, edificio e interfaz de forma aislada sin referencias rotas. Importar GLB de nuevo conserva el controlador |
| LG-AR02 | Igual semilla, reglas y órdenes al mismo paso producen idéntico estado a 30 y 60 FPS y sin vista. Dos partidas simultáneas no comparten saldos |
| LG-AR03 | Doble toque, orden desactualizada y revisión insuficiente no duplican costes. Una animación cancelada no cambia el balance |
| LG-AR04 | Tras guardar con obra y carga en ruta, restaurar y avanzar produce el mismo resultado. Probar escritura truncada, falta de espacio, versión futura y migración |
| LG-AR05 | Una búsqueda de dependencias de la simulación no encuentra UI, escenas, archivos ni servicios de red. Sin órdenes nuevas solo progresan tareas vigentes y reglas del entorno |

Conservar la prueba de arranque sin complementos. Evaluar GUT compatible con 4.8 para pruebas unitarias e integración antes de adoptarlo. Informar casos ejecutados, fallos y cobertura medible por fase. Diferenciar mediciones automatizadas, inspección visual y pruebas físicas. No declarar cobertura de dispositivos a partir de pruebas sin pantalla.

## Referencias oficiales

[Organización del proyecto](https://docs.godotengine.org/en/stable/tutorials/best_practices/project_organization.html) · [Escenas y dependencias](https://docs.godotengine.org/en/stable/tutorials/best_practices/scene_organization.html) · [Estilo GDScript](https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/gdscript_styleguide.html) · [AutoLoad y nodos internos](https://docs.godotengine.org/en/stable/tutorials/best_practices/autoloads_versus_internal_nodes.html) · [Guardado](https://docs.godotengine.org/en/stable/tutorials/io/saving_games.html)
