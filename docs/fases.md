# Little Genesis · Fases y criterios de aceptación

[Especificación del juego](specs/2026-12-24-little-genesis.md) · [Arquitectura](specs/2026-12-24-arquitectura-godot.md)

Alcance aprobado el 24 de diciembre de 2026. Cada fila delimita una entrega comprobable. El plan de implementación de cada bloque se escribirá después de validar el bloque anterior.

| Fase | Pregunta que debe resolver | Estado |
|---|---|---|
| F0 · Base | ¿Se abre la misma escena desde un clon limpio? | Prototipo en Mac |
| F1 · Dirección visual | ¿Es agradable mirar y manipular el mundo en un teléfono? | [F1.6 comprobada en Mac y, en parte, en iPhone](results/f1-6.md). Fase en curso |
| F2 · Primera partida | ¿Puede el jugador fundar, abastecer y guardar un poblado? | [F2.8 comprobada en Mac](results/f2-8.md). Fase en curso |
| F3 · Mundo vivo | ¿Se entienden las consecuencias del trabajo sobre el terreno? | Pendiente |
| F4 · Progresión manual | ¿Puede el jugador elegir y medir mejoras distintas? | [F4.1](results/f4-1.md) y [F4.2](results/f4-2.md) comprobadas en Mac, adelantada a F3 por decisión del propietario. Fase en curso |
| F5 · Distribución | ¿La misma revisión se puede entregar en iOS y Android? | Pendiente |

## F0 · Base reproducible

- **LG-00** Importar un clon limpio, ejecutar tests/smoke.gd y abrir F5 en el Mac principal. Anotar versión, GPU y errores.
- **LG-01** Abrir sin complementos, cuentas de juego ni red. Verificar que la documentación y los originales de arte quedan fuera de la importación. Evaluar por separado Blender, MCP y GUT. No exigirlos al jugador.

## F1 · Una vista jugable

- **LG-10** Descomponer la maqueta sin perder el arranque. Verificar LG-AR01. Registrar desde el mismo encuadre la imagen F0, el concepto A y el primer render real. Comprobar siluetas de vivienda, pino y trabajador a escala de teléfono.
- **LG-11** En vista vertical, girar, hacer zoom, recobrar encuadre y seleccionar un objeto sin que un arrastre confirme una acción. Verificar áreas seguras y texto legible.
- **LG-12** Una animación de prueba debe mostrar la ida de un trabajador, tala y vuelta con carga tras una acción del jugador. Sin economía simulada aún. Comparar agua, sombras y vegetación activadas y desactivadas.
- **LG-13** Medir una sesión en un iPhone y un Android identificados. Registrar tiempos por fotograma y consumo observado. Si falta un dispositivo, conservar el resultado pendiente y no atribuirlo al simulador. Antes de producir más modelos, revisar captura y coste.

## F2 · Primer juego completo en pequeño

- **LG-20** El mundo arranca en pausa con dos personas libres. Sin órdenes no se producen bienes ni obras. Confirmar una plaza de tala genera viajes repetidos exclusivamente al destino elegido. El ejemplo del día uno debe reproducirse con las distancias de la especificación.
- **LG-21** Probar cero plazas, exceso, reasignación con y sin carga, retirada simultánea y bloqueo de ruta. Comprobar conservación de personas y recursos. Ninguna figura cruza agua. Ante bloqueo, la orden persiste y se explica en la ficha.
- **LG-22** Probar vista previa, rechazo, reserva, cancelación inicial y parcial, finalización y doble confirmación. Verificar que cada edificio activa el efecto correspondiente, incluida la diferencia de una comida por viaje de granja junto al agua.
- **LG-23** Alcanzar el objetivo de cuatro personas con órdenes humanas. Probar también un día de hambre, recuperación por recolección y rechazo de invitación sin vivienda. El tutorial no decide. Un jugador nuevo debe poder observar su primera entrega en menos de tres minutos.
- **LG-24** Guardar y abrir en pausa, durante un viaje y a media obra. Simular suspensión y cierre abrupto. Verificar LG-AR02 a LG-AR05. No se pierde ni duplica una entrega confirmada al recargar el último guardado válido.

## F3 · Vida y restauración

- **LG-30** Mostrar una parcela seca, restaurarla por orden humana y comprobar el nuevo permiso de cultivo. Una parcela sin acceso debe rechazar la orden sin consumir materiales.
- **LG-31** Verificar tala, espera por agotamiento y rebrote. Sin orden vigente no se reanuda la tala. Verificar que se puede recuperar una partida donde todas las personas quedaron esperando.
- **LG-32** Comparar día y noche con el mismo estado económico. Evaluar después una sola variación climática y fauna ambiental. Las estaciones completas quedan condicionadas al rendimiento y a la legibilidad. Documentar explícitamente cualquier aplazamiento.

## F4 · Mejoras elegidas por el jugador

- **LG-40** Implementar primero dos alternativas de mejora y una dependencia. Mostrar el coste y el efecto antes de elegir. Sin selección o sin trabajador no progresa la investigación.
- **LG-41** Verificar una mejora de tala en un trayecto de dos celdas. La duración pasa de 12 a 10 pasos, sin cambiar la granja ni las tareas ya iniciadas. Mostrar en la ficha el cambio medido tras la primera entrega.
- **LG-42** Cancelar, reanudar, guardar y comprobar requisitos, exclusión mutua y rechazo de duplicados. Ampliar el catálogo solo cuando cada alternativa produzca un beneficio distinguible.

## F5 · Calidad y distribución

- **LG-50** Ensayar una isla con diez personas durante 20 minutos en dispositivos físicos. Registrar FPS, percentil 95 del tiempo de fotograma, memoria, temperatura y batería cuando puedan medirse. Objetivo de 60 FPS en gama media-alta y 30 estables en el perfil modesto. Investigar caídas sostenidas y ajustar sombras, agua y vegetación antes de reducir legibilidad.
- **LG-51** Instalar una compilación Android e iOS de la misma revisión. Probar arranque sin red, guardado entre versiones, suspensión, interrupción, escalado y gestos con áreas seguras. Revisar tamaño y excluir pruebas, secretos y fuentes de arte.
- **LG-52** Documentar firma, permisos, accesibilidad, licencias y distribución de prueba. La publicación en tiendas y los gastos de cuentas requieren una decisión posterior del propietario.

## Método

F1.1 separó cámara, isla, vivienda e interfaz. Consultar los [planes](plans/README.md) y comprobar los criterios de fase pendientes antes de ampliar el prototipo. Usar Boost para redactar solo el siguiente plan, enlazar criterios con pruebas y ejecutar después de la revisión correspondiente. No adelantar los planes de fases que puedan cambiar con lo aprendido.

Trabajar desde develop en feature/LG-F1-camera o equivalente. Mantener main para entregas y conservar release/*. Probar arranque, lógica, integración y dispositivos según el cambio. Revisar diferencias, registrar límites y cobertura disponible, integrar y retirar solo ramas de funcionalidad ya fusionadas. Distinguir versión de producto, formato de partida y reglas de simulación.
