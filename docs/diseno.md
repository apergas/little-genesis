# Diseño de juego · Little Genesis

## La experiencia

El jugador gira un mundo diminuto con un dedo. Se acerca para ver cómo se mueve la gente y se aleja para decidir dónde colocar el siguiente elemento. En una sesión de dos o tres minutos debería poder hacer un cambio, observar su consecuencia y dejar al poblado trabajando por su cuenta.

La propuesta mezcla el planeta observable de Tiny Worlds, la colocación por vecindad de Pocket Islands y la recuperación ambiental de Lost Valley. También se valoraron mazmorras autónomas, una fábrica automatizada y la supervivencia en un faro. Estas últimas son ideas alternativas, fuera del alcance inicial.

## De la primera isla a una comunidad

1. **Recuperar.** El jugador acerca agua a terreno seco. Aparece vegetación y se habilita un espacio fértil.
2. **Fundar.** Dos habitantes llegan con una hoguera. Recolectan comida y madera. El jugador coloca un refugio y una granja.
3. **Organizar.** Un bosque cercano reduce el recorrido hasta el aserradero. El agua favorece a la granja y la roca permite extraer piedra. La vista previa debe explicar la ventaja antes de construir.
4. **Descubrir.** La comunidad detecta una necesidad, invierte trabajo y materiales y compara el resultado con la práctica anterior. El jugador puede intervenir o dejar que el alcalde decida.
5. **Observar.** Caminos, edificios y actividades hacen visible el cambio. El diario conserva qué se decidió, cuánto costó y qué mejoró.

La escena de F0 es una maqueta de composición. La primera partida jugable comenzará con menos elementos. La isla permite ensayar la cámara y la escala. Queda por decidir si el mundo final será esférico, una isla ampliable o un conjunto de piezas hexagonales.

## Alcance propuesto

| Elemento | Límite inicial de diseño |
|---|---|
| Mundo | Una comunidad en un territorio pequeño |
| Terrenos | Agua, suelo seco, pradera, bosque, roca y suelo fértil |
| Recursos | Comida, madera y piedra |
| Edificios | Refugio, granja, aserradero, cantera y taller |
| Habitantes | Dos al fundar, hasta diez en el primer ensayo |
| Tecnología | Hasta diez mejoras demostrables para validar el ciclo |
| Tiempo | Día y noche. Estaciones y clima después |

Son cifras de partida para medir complejidad. Antes de programar el catálogo decidiremos qué mejoras serán diseñadas y cuáles podrá descubrir la simulación. El paso de la prehistoria al futuro es una aspiración a largo plazo.

## Qué aprovechar de Evolution

Mantener la simulación separada del dibujo. Cada día recibe decisiones, valida recursos y produce un cierre reproducible. Una persona solo puede trabajar en un destino alcanzable. Si cruza agua, la ruta y el puente deben verse.

Al principio basta una política local sencilla. Al crecer la comunidad, cada concejal recibirá exclusivamente observaciones de su área y devolverá propuestas con costes y resultados esperados. El alcalde combinará los informes y decidirá el presupuesto. El científico podrá proponer ensayos. El constructor verificará nuevas reglas sobre copias. Ningún agente necesitará leer el código ni la memoria de otro sector.

En las cinco semillas de Evolution F16 la última evidencia científica llegó entre los días 174 y 215. La supervivencia por sí sola no sostuvo la investigación. Para Little Genesis proponemos ensayar el desgaste de refugios y comparar reparaciones con materiales distintos. Registrar el primer uso y el beneficio neto después del mantenimiento. Evitar desbloqueos por fecha que oculten la falta de utilidad.

No se han copiado el motor, las partidas ni los agentes de Evolution. El funcionamiento básico se diseñará para jugar sin conexión ni gasto obligatorio de tokens.
