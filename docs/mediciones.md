# Mediciones en dispositivos

[Fases](fases.md) · [Presupuesto móvil](arte.md#prueba-en-dispositivos) · [Instalar en iPhone](entorno.md#prueba-en-iphone-desde-el-mac)

Registro único de rendimiento en teléfonos físicos para LG-13 y LG-50. El editor, el simulador y las pruebas sin pantalla no acreditan estos objetivos.

## Objetivos

| Perfil | FPS | Tiempo por fotograma |
|---|---:|---:|
| Gama media-alta | 60 | 16,7 ms |
| Equipo modesto | 30 estables | 33,3 ms |

## Pruebas

| ID | Prueba | Duración | Qué hacer |
|---|---|---|---|
| M1 | Reposo | 12 s | Abrir la escena y no tocar la pantalla |
| M2 | Uso | 47 s | Asignar una persona a frutos y otra al bosque, pulsar ×2, girar, pellizcar, recentrar, tocar una persona y el mar. Hasta v0.4.0, repetir con Menos movimiento. En v0.1.0, tocar la casa y usar Probar tala |
| M3 | Memoria | 12 s | Repetir M1 con la plantilla de publicación y comparar con la de depuración |
| M4 | Sesión larga | 20 min | Repetir M2 de forma continua. Anotar batería al empezar y terminar, estado térmico y caídas sostenidas |

Anotar siempre modelo, sistema, revisión de Git, plantilla, duración y conexión. Dejar como pendiente lo que no se haya medido.

## Medir en iPhone

1. Instalar la revisión. Conectar por USB, desbloquear el teléfono y cerrar otras aplicaciones.
2. Comprobar que `xcrun devicectl device info details --device UDID` no indica localNetwork en Transport Type.
3. Grabar desde la raíz. La aplicación se reinicia sola y entonces empieza la secuencia.

```sh
xcrun xctrace record --template 'Game Performance Overview' --device UDID --time-limit 47s --output build/uso.trace --no-prompt --launch -- com.apergas.littlegenesis
python3 tools/frame_times.py build/uso.trace 2
```

El segundo argumento descarta los primeros segundos de arranque. Si no aparecen fotogramas, la grabación no es válida. Consultar el motivo con `xcrun xctrace export --input build/uso.trace --toc`. Para M4 usar además la plantilla Power Profiler. El método para Android se añadirá al disponer de un terminal.

## Resultados

| Fecha | Prueba | Dispositivo | Revisión y plantilla | FPS medios | Fotograma p95 | GPU activa p95 | Tardíos | Memoria máxima | Térmico |
|---|---|---|---|---:|---:|---:|---:|---:|---|
| 24-12-2026 | M1, 9 s útiles | iPhone 12 Pro, iOS 27.2.1 | Contenido de 0de08f5, depuración | 59,8 | 16,71 ms | 9,33 ms | 1 de 539 | 447 MiB | Nominal |

Tardíos cuenta los fotogramas de más de 17,5 ms.

## Intentos no válidos

- 24-12-2026, M2 en iPhone 12 Pro por wifi. La conexión se cortó a los 1,6 segundos sin fotogramas. En cuatro intentos posteriores Instruments agotó la espera antes de abrir la aplicación.
- 24-12-2026, M1 en iPhone 12 Pro por wifi con las formas suaves, revisión 7f33074. Instruments perdió el dispositivo y no grabó fotogramas. La instalación por wifi sí funcionó.

## Pendiente

- [ ] M1 con las formas suaves en iPhone 12 Pro por USB, para comparar con la fila del aspecto facetado.
- [ ] M2, M3 y M4 en iPhone 12 Pro.
- [ ] M1 a M4 en un teléfono Android.
