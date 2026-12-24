# F2.2 · Partida visible

Completado el 24 de diciembre de 2026 en feature/LG-F2-playable-view. [Resultados](../../results/f2-2.md). [Juego](../../specs/2026-12-24-little-genesis.md) · [Arquitectura](../../specs/2026-12-24-arquitectura-godot.md) · [Criterios](../../fases.md)

Mostrar la simulación de [F2.1](../../results/f2-1.md) y permitir asignar personas con el dedo. Cubre los pasos 1 y 2 de la primera sesión, la parte visible de LG-20 y la ficha de LG-21. Quedan fuera construcción, invitaciones, tutorial guiado, desglose de saldos, portada y guardado.

## Archivos y contratos

| Archivo | Cambio |
|---|---|
| simulation/simulation.gd | describe(state, site_id) -> Dictionary con plazas, máximo, rendimiento, duración del viaje, próxima entrega y espera |
| game/session/game_session.gd | describe(site_id) y step_progress() -> float |
| game/world/grid.gd | Paso de celda lógica a posición en la isla y consulta de casillas |
| game/world/island.gd | Hoguera, bosque, frutos y roca en las casillas del mapa |
| game/worker/worker.gd | present(previous, current, progress). Solo dibuja |
| game/ui/hud/ | Saldos, pausa, ×1, ×2, ficha con cantidad y confirmación |
| main/main.gd | Conecta sesión, vista e interfaz |

## Decisiones de este corte

- La partida empieza con la hoguera, como pide la especificación. La casa de Blender se conserva como escena y volverá con la construcción.
- Se retira Probar tala. La tala real sale de una orden.
- Al dar un paso, la figura recorre ese tramo durante el segundo siguiente. El saldo se actualiza al confirmarse la entrega.
- Al pasar la aplicación a segundo plano la partida queda en pausa y espera reanudación humana.

## Tareas

- [x] T1. Ampliar tests/unit/simulation_test.gd con describe(). Reescribir tests/worker_test.gd para la vista y tests/selection_test.gd para una partida con toques. Adaptar smoke y pine. Confirmar fallos.
- [x] T2. Implementar consulta, cuadrícula, isla y habitantes.
- [x] T3. Implementar saldos, velocidad y ficha. Botones de 48 unidades o más, áreas seguras y sin solapes en 390 × 844 y 1100 × 760.
- [x] T4. Revisar capturas en vertical y escritorio, ejecutar toda la batería, registrar resultados y archivar el plan.
