# Little Genesis · Especificación de juego

24 de diciembre de 2026 · Aprobada el 24 de diciembre de 2026 · [Arquitectura Godot](2026-12-24-arquitectura-godot.md) · [Fases](../fases.md)

## 1. Qué se juega

Un juego de construcción y gestión para una persona en Android e iPhone. El placer está en diseñar una isla pequeña, observar el trabajo de sus habitantes y entender qué cambio ha conseguido el jugador. En una sesión de dos o tres minutos debe poder tomar una decisión y ver su primer efecto. Funciona localmente sin cuenta ni conexión.

**Decisiones del usuario.** Control estratégico y económico 100 % humano. Asignación por oficio y destino. Los habitantes repiten la tarea ordenada hasta que el jugador cambie la asignación. Dirección artística de formas suaves, que sustituye a la A, low poly premium. Godot y Blender como base de producción.

**Propuestas que se someten a revisión.** Una isla delimitada en vertical, tiempo real con pausa, economía y cifras de equilibrio de este documento, crecimiento voluntario, catálogo de mejoras diseñado a mano y partida abierta sin derrota irreversible. El primer objetivo es lograr una comunidad estable. No se fija una duración obligatoria ni se premia esperar días reales.

| Control considerado | Acción del jugador | Coste en pantalla pequeña |
|---|---|---|
| Elegido, por oficio y destino | Asignar dos personas a un bosque y una a una parcela | Un ajuste por grupo. Requiere mostrar disponibilidad y bloqueos |
| Por individuo | Elegir persona, acción y lugar | Más precisión, más selecciones al crecer |
| Por acción | Ordenar cada viaje o golpe | Interacción constante que impide observar el conjunto |

No hay alcalde, concejales, IA que juegue, constructor que publique reglas ni investigadores que decidan por su cuenta. Encontrar un camino, elegir qué trabajador libre representa una plaza y repetir una orden son tareas mecánicas. Quedan fuera multijugador, combate, generación de código, monetización, planeta esférico, expansión infinita y simulación en segundo plano.

## 2. Primera sesión

La portada ofrece continuar, nueva partida y ajustes. Con una partida existente, iniciar otra requiere confirmación y un guardado recuperable. El reloj comienza en pausa. La vista abre sobre una hoguera a pie de playa, dos habitantes libres, un bosque, un afloramiento de piedra, una zona fértil junto al agua y una fuente básica de alimento. La casa y el molino de la referencia representan una etapa posterior.

1. El jugador toca una zona de frutos. El panel muestra dos libres, rendimiento, duración del trayecto y destino de la carga. Pulsa +, confirma y reanuda el reloj. Ve a una persona recoger frutos y regresar.
2. Asigna al segundo habitante al bosque. Al entregar madera aumenta el saldo. Los números de la barra superior abren un desglose de entradas y consumo.
3. En Construir elige refugio. La silueta se ajusta al terreno y muestra coste, acceso y salida. Puede moverla o cancelar sin coste. Al confirmar reserva madera. La obra espera hasta que asigne una persona a construcción.
4. Retira al leñador, espera la entrega pendiente si la hay y lo destina al refugio. Al completarlo queda libre. La obra no lo devuelve al bosque. El jugador decide si construir una granja o guardar.
5. Con vivienda y comida puede invitar a un habitante. Una tarjeta explica el nuevo consumo antes de aceptar. La comunidad no crece por decisión del sistema.

El tutorial sugiere acciones, admite omisión y nunca las confirma. Pausa permite examinar, construir y asignar, con efectos temporales detenidos hasta reanudar. Las velocidades previstas son pausa, ×1 y ×2. No hay progreso por cerrar la aplicación o alterar el reloj.

## 3. Pantalla y control táctil

- Una isla 3D con cámara ortográfica en tres cuartos. Arrastrar rota. Pellizcar modifica distancia aparente. Tocar selecciona. Un gesto que exceda el umbral de arrastre cancela la pulsación. La interfaz consume primero el toque. En escritorio se conserva arrastre y rueda.
- Vista vertical preferente. Parte superior para comida, madera, piedra, población y pausa. Parte inferior para Construir, Oficios y, desde F4, Mejoras. Una ficha contextual inferior muestra nombre, ocupación, plazas, próxima entrega, motivo de espera y controles de cantidad. El mapa sigue visible. Cerrar la ficha no descarta órdenes confirmadas.
- Previsualización, confirmación y resultado deben distinguirse. Usar texto o iconos además del color. Botones de al menos 48 unidades lógicas como punto de partida, respetando áreas seguras y escalado. Recentrar devuelve al encuadre general. Ofrecer volumen y silencio.
- Un toque en una persona muestra tarea, destino, ruta y carga. La reasignación se realiza desde el grupo. El jugador puede ver de inmediato dónde están los trabajadores y por qué falta producción.

## 4. Mundo y autoridad sobre los oficios

Comenzar en una isla fija diseñada a mano. Propuesta de 12 × 12 celdas lógicas de cuatro vecinos bajo una costa irregular. La cuadrícula se revela al colocar obras. Cada edificio ocupa una celda en el primer ensayo y necesita acceso a una vecina transitable. La hoguera es depósito y punto de partida. Agua y roca son intransitables. La extracción usa una orilla o un punto de trabajo vecino. Los caminos se dibujan sobre la ruta válida. Sin puentes en F2, el agua nunca se atraviesa.

| Terreno | Uso y consecuencia visible |
|---|---|
| Agua | Delimita costa y riego. La espuma marca el borde |
| Suelo seco | Admite restauración en F3 |
| Pradera | Construcción y recolección en arbustos señalados |
| Bosque | Tala con árboles en distintas fases de rebrote |
| Roca | Extracción desde borde accesible |
| Tierra fértil | Granja. Mostrar por separado el rendimiento por vecindad |

La orden es una cantidad deseada por pareja de oficio y destino. Aumentarla toma personas libres hasta el límite del puesto. Si la cantidad solicitada supera las disponibles, explicar el máximo y no aplicar parcialmente. Reducirla aparta primero a quien no tiene carga y después por ID estable. Sin carga se cancela el trabajo parcial sin producir. Con carga finaliza la entrega antes de quedar libre. La interfaz distingue libres, asignados y en retirada. Su suma debe ser la población. Ninguna persona ocupa dos puestos.

Ciclo de trabajo: desplazarse al destino, trabajar, recoger, regresar, entregar y repetir. Un puesto finito como una obra libera al equipo al completarse o cancelarse. Si falta acceso, un insumo o espacio para entregar, el puesto conserva el equipo y espera. Al desaparecer el bloqueo se reanuda la misma orden. La carga permanece identificada hasta una única entrega. Evitar que una obra corte el último camino de regreso de alguien o bloquee el alimento básico. No cambiar de destino para solucionar un problema económico. Ofrecer retirar la asignación y explicar el efecto.

## 5. Economía inicial propuesta para probar en F2

Un segundo a ×1 equivale a un paso. Un día tiene 60 pasos. Empezar con dos personas, 8 de comida, 0 de madera y 0 de piedra. Cada habitante consume dos unidades de comida al cierre de día. El [ajuste de comida](../results/f2-6.md) explica el cambio desde la cifra inicial de una. La hoguera admite las dos personas fundadoras. Limitar la primera comunidad a diez. Almacén sin límite inicial. No hay moneda ni compras.

| Trabajo o edificio | Requisito y coste | Resultado base |
|---|---|---|
| Recoger frutos | Acceso gratuito, dos plazas | 1 comida por persona y viaje |
| Talar | Bosque, dos plazas | 2 maderas por viaje |
| Recoger piedra | Afloramiento, una plaza | 1 piedra por viaje |
| Refugio | 4 maderas, 12 pasos de trabajo | 2 plazas adicionales |
| Granja | 4 maderas, 1 piedra, 16 pasos | Dos plazas de cultivo. Cada viaje da 3 comidas, 4 junto al agua |
| Aserradero | 6 maderas, 2 piedras, 20 pasos, junto al bosque | Dos plazas. 3 maderas por viaje desde el bosque vinculado |
| Cantera | 4 maderas, 3 piedras, 20 pasos, junto a roca | Dos plazas. 2 piedras por viaje |
| Taller | 6 maderas, 4 piedras, 24 pasos | Una plaza para ejecutar la mejora elegida en F4 |

Cada trabajador tarda un paso por arista y ocho pasos de trabajo por viaje básico. Al llegar al depósito entrega en ese mismo paso. El viaje siguiente comienza en el próximo paso. Resolver las retiradas antes de iniciar otro viaje. La vuelta sigue una ruta válida. Los valores de construcción son jornadas de una persona medidas en pasos, con una plaza por obra inicialmente. El constructor camina primero al acceso de la obra y después aporta un paso de trabajo por segundo simulado. La granja, el aserradero y la cantera utilizan el mismo tiempo base por viaje. Un puesto mejorado requiere asignación explícita. Un bosque admite dos plazas compartidas entre tala directa y aserradero. Una roca admite una plaza directa o hasta dos con cantera, con un máximo conjunto de dos. Se admite un aserradero y una cantera, y siempre queda una casilla libre para cada uno. El taller se habilita junto con las mejoras.

**Ejemplo de arranque.** Con frutos y bosque a dos pasos de la hoguera, un viaje dura 12 pasos. Si se asigna al inicio una persona a cada recurso, al paso 24 hay 10 comidas y 4 maderas. Reservar un refugio deja cero madera libre. Retirar al leñador justo tras la entrega y asignarlo a la obra contigua permite terminarla antes del primer consumo. Si se mantienen ambos oficios todo el día, cinco viajes por persona dejan 9 comidas después del consumo y 10 maderas. El orden de resolución está en la arquitectura.

**Construcción.** Una obra pasa de vista previa a reserva, trabajo y entrega. Reserva todo el coste al confirmar. Cada unidad sale del saldo libre una sola vez. Al terminar consume la reserva y activa el edificio al paso siguiente. Cancelar antes del primer trabajo devuelve todo. Con trabajo iniciado devuelve la parte no empleada de cada material, redondeada hacia abajo en proporción a los pasos restantes. Mostrar la devolución exacta antes de confirmar. En F2 se pueden cancelar obras, sin demolición de edificios terminados. Reservar en el diseño del mapa ubicaciones suficientes para el objetivo y rechazar un emplazamiento que elimine la última posibilidad de completarlo.

**Crecimiento y recuperación.** Invitar es una acción humana con vivienda disponible y al menos dos días de alimento para la población resultante. Cada invitación añade una persona libre, con consumo desde el próximo cierre. Ante déficit, consumir lo disponible sin saldos negativos, indicar cuántas raciones faltaron y bloquear invitaciones hasta un cierre cubierto. Mantener recolección básica disponible. No hay muerte ni cambio automático de oficio. Garantizar acceso a frutos renovables y madera y piedra básicas. No se exige una cantera para obtener la piedra con que se construye.

**Primer objetivo opcional.** Alojar a cuatro personas, tener una granja activa y alimentar a todos durante tres cierres consecutivos con esas condiciones. Mostrar el progreso y permitir continuar. La pérdida de una condición reinicia la racha. F2 debe ser jugable sin estaciones ni tecnología.

## 6. Naturaleza y progresión

En F3 el jugador marca una parcela seca junto al agua para restaurar y le asigna trabajo. El resultado pasa a suelo fértil y habilita la granja. Mostrar antes y después. Al talar, el árbol cambia a tocón y después a brote. Si se agota el bosque, la tala vinculada espera rebrote o retirada manual. El ciclo día y noche es visual inicialmente. Introducir lluvia, animales y estaciones de uno en uno después de validar claridad y rendimiento. Una estación nunca elimina todas las rutas de alimentación.

En F4 el taller ofrece un catálogo acotado de hasta diez mejoras. El jugador elige una, reserva recursos y asigna una persona. Ver requisitos, coste, duración, efecto, destino y rendimiento previsto antes de confirmar. Una investigación activa como máximo. Pausar o retirar personal conserva avance. Cancelar aplica la misma política de devolución que una obra. No repetir cobros ni acumular el efecto después de cargar. Cada viaje fija su coste y rendimiento al salir. Los ya iniciados conservan sus condiciones.

Ejemplo de primera rama para equilibrar: el hacha reforzada consume 2 maderas, 2 piedras y 20 pasos del taller. Reduce la tarea de tala básica de ocho a seis pasos. Con una distancia de dos, un viaje baja de doce a diez pasos. **Ajuste de F4.1.** Las cifras y el alcance vigentes están en el [resultado de F4.1](../results/f4-1.md) y sustituyen a las de este ejemplo. Como prueba de dependencia, las alforjas exigen el hacha, 4 maderas, 2 piedras y 30 pasos. Permiten traer una madera adicional por viaje de tala básica en rutas de cuatro o más aristas de ida. Como alternativa independiente, el riego cuesta 2 maderas, 3 piedras y 20 pasos. Suma una comida por viaje de granja sin agua adyacente. El mapa de F4 debe ofrecer ambos casos de uso. No desbloquear por mera fecha. Registrar el efecto en el primer uso y permitir comparar producción, recorridos y mantenimiento. Si la comunidad es estable, el jugador puede dedicarse a mejorar el paisaje. No se fuerza el crecimiento mediante averías artificiales.

## 7. Arte y entrega

[Referencia A seleccionada](referencia-a.png) · [Guía de arte](../arte.md). La imagen es conceptual. F1 debe validar una escena jugable con una casa, un árbol, un habitante, un camino y agua antes de producir el conjunto completo. Molino, embarcadero y barca son objetivos visuales posteriores sin sistemas de navegación o comercio implícitos. Los detalles no deben ocupar las áreas de interacción ni ocultar la lectura desde lejos.

La [hoja de ruta](../fases.md) contiene los criterios de aceptación por entrega. Los contratos de datos, guardado, pruebas y separación de responsabilidades se definen en la [arquitectura](2026-12-24-arquitectura-godot.md). Las cifras son hipótesis para el primer ensayo y se registrarán los ajustes junto con las pruebas que los motiven.
