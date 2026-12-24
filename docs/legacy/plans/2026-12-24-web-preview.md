# Vista local de F1

[Especificación](../../specs/2026-12-24-little-genesis.md) · Ejecutar con $boost-executing-plans.

Ver la misma escena de F1 en Chrome sin compilar para móvil. Godot 4.8 exporta Web con Compatibility y un solo hilo. Python 3 sirve el resultado en la interfaz local y avisa al navegador al cambiar los recursos.

1. [x] Comprobar que falta el lanzador con python3 tools/web_preview.py. Definir Web en export_presets.cfg y el ajuste web en project.godot. Conservar Mobile en Mac y teléfonos.
2. [x] Implementar tools/web_preview.py. Probar desde la raíz con python3 tools/web_preview.py y comprobar que localhost:8080 entrega HTML y WebAssembly, sin acceso al código fuente. Cambiar la fecha de un recurso y comprobar la recarga.
3. [x] LG-11 y LG-12. En el navegador girar la cámara, recentrar y probar la tala hasta que aparezca Repetir tala. Revisar pruebas de entorno, documentación y diff antes de integrar.
