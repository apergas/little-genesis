extends RefCounted
## Choices of the player that do not belong to any game.

const FILE := "ajustes.json"

var tips := true
var _folder: String

## Anything missing or unreadable keeps its first value.
func _init(folder: String) -> void:
	_folder = folder
	var json := JSON.new()
	var path := _folder.path_join(FILE)
	if FileAccess.file_exists(path) and json.parse(FileAccess.get_file_as_string(path)) == OK \
			and json.data is Dictionary and json.data.get("tips") is bool:
		tips = json.data.tips

func save() -> bool:
	if DirAccess.make_dir_recursive_absolute(_folder) != OK:
		return false
	var file := FileAccess.open(_folder.path_join(FILE), FileAccess.WRITE)
	return file != null and file.store_string(JSON.stringify({"tips": tips}))
