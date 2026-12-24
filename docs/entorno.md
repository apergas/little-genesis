# Entorno de trabajo

## Equipos y decisiones técnicas

Equipo de contraste en Windows con Intel Core i7 de 12.ª generación, RTX 3050 Laptop de 4 GB y 16 GB de RAM. Probar antes de comprar hardware. Si el editor y Blender juntos provocan paginación, evaluar 32 GB. El equipo principal es el MacBook Pro M3 Pro de 11 núcleos de CPU, 14 de GPU y 18 GB de memoria unificada. Se usará para Godot, Blender, Android y la firma de iOS. Comprobar almacenamiento disponible antes de instalar los SDK.

Se propone Godot Standard con GDScript por su editor ligero, código abierto y facilidad para probar escenas pequeñas. Unity sigue siendo una alternativa si hacen falta integraciones comerciales específicas. Unreal y su edición remota para iOS se valoraron, pero su coste de edición en este equipo aconseja empezar con Godot. Un único proyecto servirá para Android e iOS.

## Clonar en Windows

Instala [Git para Windows](https://git-scm.com/download/win) y la edición Standard de Godot enlazada en el README. En PowerShell, desde la carpeta donde quieras guardar el proyecto, ejecuta:

```powershell
git clone https://github.com/apergas/little-genesis.git
cd little-genesis
git switch develop
```

Usa la cuenta con acceso al repositorio privado cuando Git solicite autenticación. Abre esa misma carpeta en Codex e importa project.godot en Godot. Si aparecen errores de controlador gráfico, comprueba los controladores de la GPU y prueba el renderizador Compatibility en una rama de prueba.

## Verificación local

Con Godot en el PATH como godot, desde la raíz:

```powershell
godot --headless --editor --import --path .
godot --headless --path . --script res://tests/smoke.gd
godot --headless --path . --script res://tests/unit/orbit_camera_test.gd
godot --path .
```

Si usas el ZIP de Windows sin configurar el PATH, sustituye godot por la ruta del ejecutable de consola. En PowerShell, para una ruta con espacios usa el operador & seguido de la ruta entre comillas. Para abrir el juego desde el editor basta F5.

## Herramientas previstas

Blender producirá modelos y animaciones. Evaluar [Blender Lab MCP](https://www.blender.org/lab/mcp-server/) y un conector de Godot compatible con la versión elegida en una copia de prueba. Revisar origen, permisos y ejecución de código antes de habilitarlos. No guardar secretos ni rutas personales en Git. Los MCP son herramientas de desarrollo y quedan fuera del juego distribuido.

El primer arranque no requiere complementos. Evaluar GUT para las pruebas unitarias de GDScript y Git LFS antes de añadir modelos o texturas grandes. Al activar LFS, documentar las extensiones y verificar un clon desde cada equipo.

## Exportación futura

- [Android](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html). Instalar las plantillas correspondientes a la versión exacta de Godot, el JDK y el SDK requeridos en el Mac o en Windows. Probar en un teléfono por USB antes de preparar el paquete firmado para Google Play.
- [iOS](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_ios.html). Clonar la misma revisión en el Mac, instalar Godot con sus plantillas y Xcode. Configurar identificador de aplicación y equipo de firma, exportar el proyecto de Xcode y probar en iPhone antes de TestFlight.
- Mantener claves, certificados y credenciales fuera del repositorio. La interfaz táctil, los identificadores, las firmas y los perfiles de exportación definitivos están pendientes.
