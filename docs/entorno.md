# Entorno de trabajo

## Equipos y decisiones técnicas

El equipo principal es el MacBook Pro M3 Pro de 11 núcleos de CPU, 14 de GPU y 18 GB de memoria unificada. Se usará para Godot, Blender, Android y la firma de iOS. Comprobar almacenamiento disponible antes de instalar los SDK.

Se propone Godot Standard con GDScript por su editor ligero, código abierto y facilidad para probar escenas pequeñas. Unity sigue siendo una alternativa si hacen falta integraciones comerciales específicas. Unreal y su edición remota para iOS se valoraron, pero su coste de edición en este equipo aconseja empezar con Godot. Un único proyecto servirá para Android e iOS.

## Clonar

```sh
git clone https://github.com/apergas/little-genesis.git
cd little-genesis
git switch develop
```

El repositorio es público y se puede clonar sin cuenta. Para subir cambios, usa una cuenta con permiso de escritura. Importa project.godot en Godot.

## Verificación local

Con Godot en el PATH como godot, desde la raíz:

```sh
godot --headless --editor --import --path .
godot --headless --path . --script res://tests/smoke.gd
godot --headless --path . --script res://tests/unit/orbit_camera_test.gd
godot --headless --path . --script res://tests/models_test.gd
godot --headless --path . --script res://tests/worker_test.gd
godot --headless --path . --script res://tests/selection_test.gd
godot --headless --path . --script res://tests/unit/simulation_test.gd
godot --headless --path . --script res://tests/unit/game_session_test.gd
godot --headless --path . --script res://tests/unit/construction_test.gd
godot --headless --path . --script res://tests/unit/farm_test.gd
godot --headless --path . --script res://tests/unit/sawmill_test.gd
godot --headless --path . --script res://tests/unit/research_test.gd
godot --headless --path . --script res://tests/unit/goal_test.gd
godot --headless --path . --script res://tests/unit/advice_test.gd
godot --headless --path . --script res://tests/unit/save_test.gd
godot --headless --path . --script res://tests/build_test.gd
godot --headless --path . --script res://tests/farm_view_test.gd
godot --headless --path . --script res://tests/sawmill_view_test.gd
godot --headless --path . --script res://tests/workshop_view_test.gd
godot --headless --path . --script res://tests/save_view_test.gd
godot --headless --path . --script res://tests/tips_view_test.gd
godot --path .
```

Para abrir el juego desde el editor basta F5. La partida se guarda en la carpeta partida de los datos de usuario del proyecto. Al instanciar main.tscn en una prueba, asignar antes save_folder a una cadena vacía o a una carpeta propia para no tocar esa partida.

## Blender y Godot en macOS

En el Mac de desarrollo se instalaron Blender 5.3.1 y Godot 4.8 bajo ~/Applications. El [generador](../art_source/village/generate.py) crea todos los modelos del juego en formato GLB, sin cámaras ni luces. Usar estos comandos desde la raíz en una copia de trabajo sin cambios pendientes, porque sobrescribe los GLB.

```sh
~/Applications/Blender.app/Contents/MacOS/Blender --background --factory-startup --disable-autoexec --python-exit-code 1 --python art_source/village/generate.py
~/Applications/Godot.app/Contents/MacOS/Godot --headless --editor --import --path .
python3 -m unittest discover -s tools
```

## MCP local opcional

El [puente del proyecto](../tools/editor_mcp.py) es un proceso stdio de Python 3, sin dependencias externas. Ofrece blender_info, godot_import y godot_validate. Solo admite operaciones fijas sin parámetros. La importación actualiza la caché y las pruebas ejecutan código del proyecto. Revisar el repositorio antes de confiar en él. No ofrece control interactivo del editor ni requiere instalar complementos de terceros.

En este Mac hay una configuración local ignorada por Git. En otro equipo, dentro de .codex/config.toml del repositorio, adaptar estas rutas absolutas y abrir Little Genesis en Codex como proyecto de confianza solo después de revisarlo. El puente busca Blender y Godot en ~/Applications y después en el PATH.

```toml
[mcp_servers.little_genesis]
command = "/ruta/a/python3"
args = ["-I", "/ruta/little-genesis/tools/editor_mcp.py"]
cwd = "/ruta/little-genesis"
tool_timeout_sec = 120
```

Verificar desde la raíz con `codex mcp get little_genesis`. [Configuración oficial de Codex](https://developers.openai.com/codex/mcp/).

El primer arranque no requiere complementos. Evaluar GUT para las pruebas unitarias de GDScript y Git LFS antes de añadir modelos o texturas grandes. Al activar LFS, documentar las extensiones y verificar un clon desde cada equipo.

## Exportación futura

- [Android](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html). Instalar las plantillas correspondientes a la versión exacta de Godot, el JDK y el SDK requeridos en el Mac. Probar en un teléfono por USB antes de preparar el paquete firmado para Google Play.
- [iOS](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_ios.html). Clonar la misma revisión en el Mac, instalar Godot con sus plantillas y Xcode. Configurar identificador de aplicación y equipo de firma, exportar el proyecto de Xcode y probar en iPhone antes de TestFlight.
- Mantener claves, certificados y credenciales fuera del repositorio. La interfaz táctil, los identificadores, las firmas y los perfiles de exportación definitivos están pendientes.

## Prueba en iPhone desde el Mac

Requiere Xcode, la plantilla ios.zip de Godot 4.8 y un iPhone emparejado con el modo de desarrollador activo. Desde la raíz, sustituyendo EQUIPO y UDID:

```sh
mkdir -p exports/ios && touch exports/.gdignore
~/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --export-debug iOS exports/ios/little-genesis.xcodeproj
xcodebuild -project exports/ios/little-genesis.xcodeproj -scheme little-genesis -configuration Debug -destination "id=UDID" -derivedDataPath exports/ios/build -allowProvisioningUpdates DEVELOPMENT_TEAM=EQUIPO CODE_SIGN_STYLE=Automatic CODE_SIGN_IDENTITY="Apple Development" PROVISIONING_PROFILE_SPECIFIER= build
xcrun devicectl device install app --device UDID exports/ios/build/Build/Products/Debug-iphoneos/little-genesis.app
xcrun devicectl device process launch --device UDID com.apergas.littlegenesis
```

El preset lleva un equipo ficticio. El real se indica al compilar y no se guarda en Git. El identificador y el icono son provisionales. Con una cuenta gratuita hay que confiar en el certificado desde los ajustes del iPhone y reinstalar a los siete días. Para medir, seguir el [protocolo](mediciones.md).

## Vista web local

Instala las plantillas de exportación de Godot 4.8 Standard desde el gestor de plantillas del editor. Usa Python 3.9 o posterior y deja Godot en el PATH como godot o en ~/Applications/Godot.app. Desde la raíz ejecuta `python3 tools/web_preview.py` y abre [localhost:8080](http://localhost:8080/) en Chrome o en el navegador de Codex con WebGL 2.

El servidor escucha en 127.0.0.1. Solo sirve los archivos exportados y la revisión. Al guardar cambios en game/, main/, simulation/, persistence/, project.godot o export_presets.cfg vuelve a exportar y recarga la escena desde el inicio. Detén el proceso con Ctrl+C. Si el puerto está ocupado, comprueba si la vista ya está abierta antes de iniciar otra copia.

La exportación Web usa Compatibility sin hilos. El agua puede verse más oscura que en Mobile. Para verificarla gira la isla, pulsa Recentrar, asigna una persona al bosque y pulsa ×1. Debe volver con un tronco y la madera debe subir a 2. Las pruebas físicas de F1 siguen pendientes.

## Versión web en GitHub Pages

El [flujo de publicación](../.github/workflows/pages.yml) importa el proyecto con Godot 4.8, ejecuta todas las pruebas, exporta el preset Web sin hilos y lo despliega. Se inicia con cada cambio en main, que solo recibe versiones etiquetadas, o a mano desde Actions. No publica develop. Las descargas de Godot se comprueban con su SHA-256.

El origen de Pages es GitHub Actions, en Settings, Pages. El repositorio es público, condición para usar Pages con el plan gratuito. La dirección es https://apergas.github.io/little-genesis/.
