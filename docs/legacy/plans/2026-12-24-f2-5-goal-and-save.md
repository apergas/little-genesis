# F2.5 · Objetivo y guardado

Completado el 24 de diciembre de 2026 en feature/LG-F2-goal-and-save. [Resultados](../../results/f2-5.md). [Juego](../../specs/2026-12-24-little-genesis.md) · [Arquitectura](../../specs/2026-12-24-arquitectura-godot.md) · [Criterios](../../fases.md)

Dar al jugador un primer objetivo opcional y conservar su partida al cerrar. Cubre LG-23 salvo el tutorial, LG-24 y LG-AR04 salvo la migración, que necesita un segundo formato. Quedan fuera el tutorial, sonido, aserradero y cantera.

## Archivos y contratos

| Archivo | Cambio |
|---|---|
| simulation/community/goal.gd | describe(state) y close_day(state, events). Racha de días y logro |
| persistence/save_format.gd | encode(state) y decode(data). Traduce y valida el estado, sin archivos |
| persistence/save_store.gd | Dos generaciones, suma de comprobación, relectura, partida anterior |
| game/session/game_session.gd | Guarda y restaura sin entregar el estado a la vista |
| game/ui/hud/ | Ficha del objetivo, ficha de la partida y portada |
| main/main.gd | Guardado automático, continuar, nueva partida y volver a la anterior |
| tests/unit/goal_test.gd, tests/unit/save_test.gd, tests/save_view_test.gd | Reglas, archivos dañados y partida con toques |

## Decisiones de este corte

- El objetivo se comprueba al cierre de cada día con cuatro personas o más, una granja terminada y raciones para todos. Un cierre sin esas condiciones devuelve la racha a cero. Una vez logrado no se pierde.
- Se guarda al aceptar cada orden, al pausar, al salir y como mucho cada diez segundos de juego.
- Al abrir, la partida queda en pausa y la portada ofrece continuar o empezar otra. Sin partida guardada se entra directamente al juego.
- Empezar otra pide confirmación y conserva la partida actual como anterior. Se puede volver a ella.
- Una partida de una versión más nueva no se abre ni se sobrescribe.
- Las pruebas usan una carpeta propia o ninguna, nunca la partida del jugador.

## Tareas

- [x] T1. Escribir las pruebas del objetivo y del guardado. Confirmar que fallan.
- [x] T2. Implementar objetivo, formato y almacén.
- [x] T3. Implementar fichas, portada y guardado automático. Botones de 48 unidades o más, sin solapes en 390 × 844 y 1100 × 760.
- [x] T4. Cerrar el proceso de golpe y recargar la web para comprobar la recuperación.
- [x] T5. Ejecutar toda la batería, registrar resultados y archivar el plan.
