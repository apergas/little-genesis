# Little Genesis

Leer el README y la especificación vigente. Aplicar su GitFlow en cada desarrollo. Mantener la aprobación del diseño separada de la publicación de versiones.

- Comprobar git status -sb, rama, cambios locales y referencias de origin. No sobrescribir trabajo ajeno. Abrir cada plan desde develop en feature/LG-F<n>-<descripcion-en-ingles>.
- Registrar cambios visibles en CHANGELOG.md bajo «Sin publicar». Antes de cada commit revisar git diff --cached --check y ejecutar la prueba de arranque de Godot y las pruebas aplicables. Seguir el formato de commits del README.
- Integrar con --no-ff en develop. Publicar develop antes de borrar referencias remotas. Una entrega visible comprobada sigue el procedimiento de release del README. Reservar main para versiones etiquetadas. Corregir urgencias en hotfix desde main.
- Al cerrar cada desarrollo ejecutar git fetch origin y revisar git worktree list. Identificar candidatas locales con git branch --merged develop --list 'feature/*' y remotas con git branch -r --merged origin/develop --list 'origin/feature/*'. Revisar cada rama por separado.
- Eliminar en local solo ramas feature/* integradas, desde develop, mediante git branch -d. Omitir las que estén en uso en otro directorio de trabajo. Si Git rechaza el borrado, investigar y no forzar.
- Para cada feature remota verificar que su punta actual es antepasada de origin/develop con git merge-base --is-ancestor. Proteger el borrado con git push --force-with-lease=refs/heads/NOMBRE:SHA origin :refs/heads/NOMBRE sustituyendo NOMBRE por la rama feature completa y SHA por el commit verificado. Si cambia, detenerse y volver a comprobar. No borrar una rama abierta, divergente o en revisión.
- Nunca borrar main, develop, release/* ni etiquetas locales o remotas. No realizar limpiezas masivas. Verificar al final git status -sb y las referencias en origin.
- Al cerrar un plan, trasladar a docs/legacy/ solo los documentos terminados sin uso actual. Mantener el índice y revisar enlaces relativos y referencias activas.
- docs/legacy refleja el árbol de docs por tipo, nunca por fase. Mover docs/specs a docs/legacy/specs, docs/plans a docs/legacy/plans y conservar el resto de rutas relativas. No duplicar documentos activos.
