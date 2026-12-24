# F2.3 · Refugio e invitaciones

Completado el 24 de diciembre de 2026 en feature/LG-F2-shelter-invitations. [Resultados](../../results/f2-3.md). [Juego](../../specs/2026-12-24-little-genesis.md) · [Arquitectura](../../specs/2026-12-24-arquitectura-godot.md) · [Criterios](../../fases.md)

Permitir que el jugador levante refugios e invite a nuevos habitantes. Cubre los pasos 3 a 5 de la primera sesión, LG-22 para el refugio y el rechazo de invitaciones de LG-23. Quedan fuera granja, aserradero, cantera, objetivo de cuatro personas, tutorial, portada y guardado.

## Archivos y contratos

| Archivo | Cambio |
|---|---|
| simulation/orders/orders.gd | Reintentos, revisión y rechazo comunes a todas las órdenes |
| simulation/construction/construction.gd | preview(state, kind, cell), place(...), cancel(..., refund), refund(site), work(...) y activate(...) |
| simulation/community/community.gd | describe(state) e invite(state, order_id, revision) |
| simulation/world_state.gd | Obras como puestos con coste reservado, edificios terminados y plazas de vivienda |
| game/session/game_session.gd | Expone previsión, obra, cancelación e invitación |
| game/buildings/shelter/ | Refugio dibujado en Godot con silueta y etapas de obra |
| game/ui/hud/ | Construir, Habitantes y fichas de colocación, obra y comunidad |
| main/main.gd | Modo de colocación, casillas disponibles y edificios |
| tests/unit/construction_test.gd, tests/build_test.gd | Reglas y partida con toques |

## Decisiones de este corte

- Una obra es un puesto de una plaza. Se asigna igual que un oficio y conserva su avance al retirar a la persona.
- La parcela se reserva al confirmar y deja de ser transitable. Se rechazan la hoguera, los puntos de acceso, las casillas ocupadas por personas y las que corten el camino de alguien o de un puesto.
- El edificio terminado empieza a contar en el paso siguiente.
- La cancelación incluye la devolución mostrada. Si ha cambiado, se rechaza y se vuelve a mostrar.
- No se admiten más refugios de los necesarios para diez personas. Así queda sitio de sobra para la granja del objetivo.
- Al invitar, la persona aparece en la hoguera, libre, y come desde el siguiente cierre.
- El refugio es una cabaña sencilla de una casilla. La casa de Blender representa una etapa posterior.

## Tareas

- [x] T1. Escribir las pruebas de reglas y de partida. Confirmar que fallan.
- [x] T2. Implementar órdenes comunes, construcción y comunidad.
- [x] T3. Implementar refugio, colocación y fichas. Botones de 48 unidades o más, sin solapes en 390 × 844 y 1100 × 760.
- [x] T4. Revisar capturas, ejecutar toda la batería, registrar resultados y archivar el plan.
