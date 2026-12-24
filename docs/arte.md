# Dirección artística y rendimiento

## Formas suaves

[Isla actual](results/aspecto-isla.png) · [De cerca](results/aspecto-isla-cerca.png) · [Comparación y coste](results/aspecto-suave.md)

Decisión del usuario del 24 de diciembre de 2026. Sustituye a la dirección A, low poly premium, de la que se conservan la paleta y el encuadre de la [imagen conceptual](specs/referencia-a.png).

Usar volúmenes redondeados sin caras planas visibles, bordes biselados, pinos de pisos ondulados, tejados naranja, paredes crema, praderas luminosas y agua turquesa con espuma clara. Reservar el mayor contraste para manos, herramientas, puertas y cargas. Mantener sombras legibles, bordes claros entre parcelas y siluetas distintas al rotar. Usar pequeños detalles como macetas o faroles en los puntos de interés.

Comparar en pantalla de teléfono el encuadre general y el acercamiento de un trabajador. Desde lejos debe distinguirse qué está haciendo. Al acercarse deben verse la herramienta y la carga. El concepto orienta el estilo, sin exigir el coste de representar cada teja o brizna de trigo. Las alternativas de maqueta artesanal, cartoon y fantasía medieval quedan archivadas.

## Producción

- Generar todos los modelos con [un único programa](../art_source/village/generate.py) de Blender. El color y el sombreado de los rincones se guardan en los vértices y todos comparten el material de game/world/look.gd. No editar los GLB a mano, porque el generador los sobrescribe.
- Respetar el límite de triángulos por modelo que comprueba tests/models_test.gd.
- Usar generación de imágenes para explorar composición, paleta, iconos y materiales. Conservar referencias y procedencia de los recursos que se incorporen.
- Modelar por módulos en Blender. Trabajar en metros, colocar el origen en la base y comprobar escala, orientación y animaciones al exportar a GLB. Guardar originales fuera de las carpetas de importación del juego o excluirlos mediante .gdignore.
- Priorizar animaciones legibles de caminar, talar, transportar y construir. Mostrar las obras por etapas y conservar el mismo emplazamiento al terminar.
- Empezar con texturas de 512 o 1024 píxeles, reutilizar materiales y medir instancias de vegetación. Probar agua y viento con sombreadores ligeros, nubes simuladas y partículas puntuales de humo. Reservar sombras dinámicas para elementos cercanos.
- Para la noche, probar ventanas emisivas y una iluminación general fría. Usar luz precalculada donde la geometría permanezca fija. Evaluar efectos y música con OpenAI Sound en una fase posterior.

## Prueba en dispositivos

Partir del renderizador Mobile y estudiar Compatibility para hardware más modesto. Objetivos pendientes de medición: 60 FPS en gama media-alta y 30 FPS estables en equipos modestos. Presupuesto por fotograma aproximado de 16,7 y 33,3 ms respectivamente.

Comparar una isla vacía y un poblado con diez habitantes. Girar y acercar la cámara, activar agua, sombras y partículas por separado y repetir una sesión larga. Anotar modelo, sistema, resolución, tiempos de CPU y GPU, caídas sostenidas, temperatura, batería y tamaño de descarga. Validar controles con una mano, áreas seguras y legibilidad en vertical y en ventanas de escritorio redimensionables. El rendimiento del editor de escritorio no acredita estos objetivos.
