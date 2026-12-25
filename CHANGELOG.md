# Cambios de Little Genesis

## Sin publicar

## 0.6.1 (2026-12-25)

Sugerencias hasta la primera mejora. Comprobada en Mac y en la versión web local. Falta probarla en un teléfono.

- Las sugerencias siguen después del objetivo hasta la primera mejora. Guían a reunir materiales, levantar el taller y preparar la mejora que elija el jugador.
- Mejoras queda a la vista con otra ficha abierta cuando la sugerencia lo menciona.

## 0.6.0 (2026-12-24)

Taller y primeras mejoras. Comprobada en Mac y en la versión web local. Falta probarla en un teléfono.

- Taller con tres mejoras. Eliges una, reservas su coste y envías a una persona a prepararla. El hacha reforzada acorta los viajes de madera, el riego iguala las granjas de interior con las de la costa y las alforjas aumentan la carga en los trayectos largos.
- El botón Mejoras muestra coste, efecto en tus puestos y requisito antes de elegir. Se puede cancelar con la devolución a la vista.
- La ficha de cada puesto compara el último viaje medido con el anterior al cambio.
- Una partida guardada con esta versión no se abre en las anteriores. Las anteriores sí se abren en esta.

## 0.5.0 (2026-12-24)

Aserradero y cantera. Comprobada en Mac y en la versión web local. Falta probarla en un teléfono.

- Aserradero junto al bosque y cantera junto a la roca. Dan 3 maderas y 2 piedras por viaje, y se elige entre los cuatro edificios al construir.
- El bosque y la roca admiten a dos personas en total, contando el aserradero y la cantera. Los botones Bosque y Roca suman a todas y cambian de ficha con otra pulsación.
- Una partida guardada con esta versión no se abre en las anteriores. Las anteriores sí se abren en esta.

## 0.4.1 (2026-12-24)

Ajustes de las sugerencias. Comprobada en Mac y en la versión web local. Falta probarla en un teléfono.

- Una flecha señala en la isla la obra que espera a una persona cuando la sugerencia habla de ella.
- Se retira la opción Menos movimiento.

## 0.4.0 (2026-12-24)

Sugerencias para la primera partida y comida más exigente. Comprobada en Mac y en la versión web local. Falta probarla en un teléfono y con alguien que no conozca el juego. Las partidas de la 0.3.0 se conservan y adoptan las cifras nuevas de comida.

- Sugerencias para la primera partida, desde los frutos hasta el objetivo. Señalan el botón que toca, nunca dan órdenes y se pueden omitir. El interruptor está en Partida y se recuerda.
- La comida importa más. Cada persona come dos raciones al día y los frutos dan una por viaje. La granja no cambia y pasa a ser la forma de mantener a una comunidad que crece.
- Aviso al cerrar el día cuando no queda comida para el siguiente.

## 0.3.0 (2026-12-24)

Refugios, granjas, habitantes nuevos, primer objetivo y partida guardada, con un aspecto más suave. Comprobada en Mac y en la versión web local. Falta probarla en un teléfono, incluidos el guardado al suspender la aplicación y la fluidez.

- La partida se guarda sola en el dispositivo y se puede continuar al volver. Si una copia se daña, se recupera la anterior.
- Nueva partida con confirmación. La que dejas se conserva y puedes volver a ella.
- Primer objetivo opcional. Cuatro personas, una granja y tres días seguidos con comida para todos.
- Menos movimiento pasa a la ficha Partida.
- Construcción de refugios. Elige una casilla, revisa coste y entrada, confirma y envía a una persona. Una obra se puede cancelar con la devolución a la vista.
- Granjas en la tierra fértil del oeste. Dan 3 comidas por viaje, o 4 junto al agua, y admiten a dos personas.
- Al construir se elige entre refugio y granja, y la ficha ya no tapa la isla.
- Invitación de habitantes con casa y comida para dos días, hasta diez personas.
- [Aspecto nuevo](docs/results/aspecto-suave.md) con formas redondeadas en toda la isla, playa, hierba, flores, humo, luz de cielo y sombras suaves.
- Las sombras del sol se ven completas y los colores de la versión web se acercan a los de la aplicación.
- Quien recoge frutos ya no lleva el hacha.
- Botones Construir y Habitantes. Menos movimiento se oculta mientras hay una ficha abierta.

## 0.2.1 (2026-12-24)

Publicación de la versión web. El juego no cambia respecto a 0.2.0.

- Flujo de GitHub Actions que prueba, exporta y publica la versión web desde main en GitHub Pages.
- El repositorio pasa a ser público.

## 0.2.0 (2026-12-24)

Primera partida que se puede jugar, comprobada en Mac y en la vista web local. Falta probarla en un teléfono. Todavía no se guarda el progreso.

- Primera partida jugable. Asigna personas a frutos, bosque o roca, confirma y observa cómo trabajan y entregan en la hoguera.
- Saldos de comida, madera y piedra, personas libres, día en curso, pausa y velocidades ×1 y ×2.
- Ficha con plazas, duración del viaje y próxima entrega. Tocar a una persona muestra su tarea y su carga.
- La isla empieza con una hoguera. La casa volverá con la construcción y desaparece Probar tala.
- El encuadre inicial está más cerca y la partida se pausa al dejar la aplicación.

## 0.1.0 (2026-12-24)

Primera entrega visual de F1, comprobada en Mac y en un iPhone 12 Pro. Siguen pendientes el rendimiento con uso real en iPhone y todas las pruebas en Android.

- Exportación de desarrollo para iPhone con icono provisional.
- Vista local en el navegador con recarga automática al guardar cambios en el juego.
- Un toque identifica la casa, el leñador o un pino. Menos movimiento detiene las ondas y reduce la animación del leñador.
- Probar tala inicia un viaje de ida y vuelta con tres golpes de hacha y transporte de un tronco.
- El agua cambia de tono junto a la isla, con espuma animada, acantilados de piedra y una senda de seis losas.
- Los siete pinos comparten un modelo de Blender con tronco facetado y tres pisos de follaje.
- La casa incorpora tejas, vigas, chimenea de piedra, carpintería, farol y jardineras. El modelo se puede editar en Blender.
- La cámara admite pellizco con dos dedos y el botón Recentrar devuelve la isla al encuadre de partida.
- La isla, la casa, la cámara y los controles se pueden abrir por separado en Godot.
- Protocolo y primeros resultados de rendimiento en docs/mediciones.md.
- Núcleo de simulación de F2 con asignación, entregas y consumo diario. Aún no aparece en el juego.

## 0.0.0 (2026-12-24)

- Maqueta inicial de la isla en Godot 4.8 con cámara giratoria y zoom.
- Prueba de arranque y guía de desarrollo para Windows y macOS.
- Flujo de versiones con ramas de entrega conservadas y etiquetas anotadas.
