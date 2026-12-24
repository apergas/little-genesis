# Prueba de aspecto suave

[Aspecto actual](aspecto-actual.png) · [Aspecto suave](aspecto-suave.png) · [De cerca](aspecto-suave-cerca.png) · [Guía de arte](../arte.md)

Comparación hecha el 24 de diciembre de 2026 para decidir si el juego deja las caras planas. Es un prototipo. El juego publicado no cambia y la dirección A, low poly premium, sigue vigente hasta que se decida otra cosa.

La escena prototypes/soft/soft.tscn ejecuta el juego real y solo sustituye lo que se dibuja. Un botón alterna los dos aspectos durante la partida. Abrirla en Godot y pulsar F6. La carpeta queda fuera de las exportaciones.

## Qué cambia

- Isla, pinos, arbustos, rocas, hoguera, refugio, personas y plantas redondeados, creados con art_source/soft/generate.py en Blender. El sombreado de los rincones va en los colores de cada modelo.
- Cielo como luz ambiental, sol lateral, luz de relleno, ajuste de tono y suavizado de bordes de cuatro muestras.
- Agua con orilla continua, espuma y arena visible en el borde. Manchas de contacto bajo cada objeto.

## Coste en Mac M3 Pro

Medición a 1170 × 1266 sin sincronización vertical, dos series de 400 fotogramas por aspecto.

| | Actual | Suave |
|---|---|---|
| GPU, mediana | 1,9 y 2,3 ms | 3,1 y 3,3 ms |
| Llamadas de dibujo | 125 a 127 | 77 |
| Triángulos | 11 000 | 27 500 |
| Datos del juego en web | 1,0 MB | 2,2 MB, con ambos aspectos |

La GPU sube cerca de la mitad. En el navegador integrado, con la página en segundo plano, ambos aspectos dieron cifras parecidas, 35 FPS el suave y 31 el actual, que no sirven como medida absoluta. En el iPhone no se ha medido y es la comprobación necesaria antes de adoptarlo.

## Hallazgos sobre el juego actual

- La cámara abarca 4000 m de profundidad. Las sombras del sol pierden precisión y casi no aparecen. Con 120 m se ven bien.
- El renderizador web muestra los colores mucho más oscuros que el nativo. El prototipo lo compensa con una curva de color.

## Límites

- Las animaciones son las actuales, con piezas rígidas. Quien recoge frutos sigue llevando el hacha.
- El interior del acantilado y la puerta del refugio necesitan otra pasada de modelado.
- Los modelos actuales y los suaves conviven en el prototipo. Al adoptar uno se retiraría el otro.
