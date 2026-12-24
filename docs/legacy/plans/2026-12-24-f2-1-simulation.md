# F2.1 · Núcleo de simulación

Completado el 24 de diciembre de 2026 en feature/LG-F2-simulation-core. [Resultados](../../results/f2-1.md). [Juego](../../specs/2026-12-24-little-genesis.md) · [Arquitectura](../../specs/2026-12-24-arquitectura-godot.md) · [Criterios](../../fases.md)

Asignar personas por oficio y destino, producir con viajes repetidos y consumir comida cada día, sin gráficos. Cubre la lógica de LG-20, la asignación de LG-21 y la parte sin guardado de LG-AR02, LG-AR03 y LG-AR05. Quedan fuera interfaz, mapa 3D, construcción, invitaciones, tutorial y guardado. La demostración de F1 no cambia.

F1 sigue abierta por LG-13 y Android. Este corte no añade modelos ni coste de dibujo, por lo que no depende de esas [mediciones](../../mediciones.md).

## Archivos y contratos

| Archivo | Responsabilidad |
|---|---|
| simulation/world_state.gd | Estado de una partida, mapa inicial de 12 × 12 y snapshot() -> Dictionary con valores simples |
| simulation/routes/routes.gd | next_cell(walkable, from, to) -> Vector2i. Cuatro vecinos y orden fijo |
| simulation/simulation.gd | assign(state, order_id, revision, site_id, count) -> Dictionary y advance(state) -> Array[Dictionary] |
| game/session/game_clock.gd | Pausa, ×1 y ×2. Convierte segundos en pasos enteros |
| game/session/game_session.gd | Único escritor. Recibe órdenes, avanza y emite stepped(events) |

La simulación usa RefCounted y enteros. No conoce nodos, archivos, red ni hora del dispositivo.

## Decisiones de este corte

- La revisión cambia al aceptar una orden, no en cada paso. Así una ficha abierta sigue siendo válida mientras corre el tiempo.
- Quien se retira con carga deja de ocupar plaza, pero no queda libre hasta entregar.
- Quien queda libre sin carga permanece en su celda y sale desde ella en la siguiente orden.
- Frutos, bosque y roca tienen su acceso a dos pasos de la hoguera, como en el ejemplo de la especificación.

## T1 · Órdenes y viajes

- [x] Escribir tests/unit/simulation_test.gd. Cubrir reposo sin órdenes, ejemplo de los pasos 12, 24 y 60, exceso, orden repetida y obsoleta, retirada con y sin carga, bloqueo de ruta, hambre, agua y conservación de personas y recursos.
- [x] Ejecutar godot --headless --path . --script res://tests/unit/simulation_test.gd y confirmar el fallo por archivos ausentes.
- [x] Implementar world_state.gd, routes.gd y simulation.gd. Repetir hasta salida 0 sin errores del motor.

## T2 · Reloj y sesión

- [x] Escribir tests/unit/game_session_test.gd. Cubrir pausa inicial, velocidades, igualdad de estado a 30 y 60 FPS, dos partidas independientes y ausencia prolongada.
- [x] Confirmar el fallo, implementar game_clock.gd y game_session.gd y repetir.

## T3 · Cierre

- [x] Añadir ambas pruebas al puente MCP y a la guía de entorno. Ejecutar toda la batería y buscar dependencias prohibidas en simulation/.
- [x] Registrar resultados en docs/results/f2-1.md, actualizar fases e índices y archivar este plan.
