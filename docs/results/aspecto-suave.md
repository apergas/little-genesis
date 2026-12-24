# Cambio a formas suaves

[Isla](aspecto-isla.png) · [De cerca](aspecto-isla-cerca.png) · [Guía de arte](../arte.md)

El 24 de diciembre de 2026 se comparó en un prototipo jugable el [aspecto facetado](aspecto-actual.png) con uno [redondeado](aspecto-suave.png). El usuario eligió el redondeado para todo el juego. El prototipo y los modelos facetados se retiraron y siguen en el historial de Git.

## Qué cambia

- Isla con playa, pinos, arbustos, rocas, hoguera, refugio, personas, hierba y flores redondeados, creados con [un solo generador](../../art_source/village/generate.py).
- Cielo como luz ambiental, sol lateral, luz de relleno, ajuste de tono y suavizado de bordes de cuatro muestras.
- Agua con orilla continua y espuma. Manchas de contacto bajo recursos, edificios y personas.
- Las plantas desaparecen bajo un edificio y vuelven si se cancela la obra.
- Quien recoge frutos ya no lleva el hacha.

## Fallos corregidos

- La cámara abarcaba 4000 m de profundidad y las sombras del sol casi no aparecían. Ahora abarca 140 m.
- El renderizador web mostraba los colores mucho más oscuros que el nativo. Una curva de color los acerca.

## Coste en Mac M3 Pro

Medición a 1170 × 1266 sin sincronización vertical, dos series de 400 fotogramas.

| | Facetado | Suave |
|---|---|---|
| GPU, mediana | 1,9 y 2,3 ms | 2,6 y 3,4 ms |
| Llamadas de dibujo | 125 a 127 | 75 a 77 |
| Triángulos | 11 000 | 28 400 |
| Datos del juego en web | 1,0 MB | 2,1 MB |

## Pendiente

- Medir en iPhone y Android. La versión está instalada en un iPhone 12 Pro, pero la grabación por wifi falló y hace falta USB. El coste en el Mac no acredita el objetivo de 60 FPS.
- Las animaciones siguen usando piezas rígidas.
