extends RefCounted
## Keeps one game in two copies. The oldest one is overwritten, so a failed write never loses the game.

const WorldState := preload("res://simulation/world_state.gd")
const SaveFormat := preload("res://persistence/save_format.gd")

## Format 2 adds the sawmill and the quarry, and format 3 the workshop. SaveFormat completes the older ones.
## Older versions of the game must not open the new ones, so any new content needs a new number.
const FORMAT := 3
const COPIES: Array[String] = ["partida-a.json", "partida-b.json"]
const PREVIOUS := "anterior.json"
## The previous game is written apart and takes its place once it can be read.
const PREVIOUS_DRAFT := "anterior-nueva.json"

var _folder: String
var _generation := 0
## Copy with the current game. The next write goes to the other one.
var _current := -1
## A newer version of the game wrote here, so nothing is overwritten.
var _locked := false

func _init(folder: String) -> void:
	_folder = folder

## Result with the state and its status: empty, ok, recovered, damaged or future.
func load_game() -> Dictionary:
	var found := {"status": "empty", "state": null}
	var damaged := 0
	_current = -1
	_generation = 0
	_locked = false
	for i in COPIES.size():
		var copy := _read(COPIES[i])
		match copy.status:
			"future": _locked = true
			"damaged": damaged += 1
			"ok":
				if copy.generation > _generation:
					_generation = copy.generation
					_current = i
					found.state = copy.state
	if _locked:
		return {"status": "future", "state": null}
	if found.state != null:
		found.status = "recovered" if damaged > 0 else "ok"
	elif damaged > 0:
		found.status = "damaged"
	return found

## Empty when the game is safe on the device, or the reason when it is not.
func save_game(state: WorldState) -> String:
	if _locked:
		return "future"
	var target := (_current + 1) % COPIES.size()
	if not _write(COPIES[target], state, _generation + 1):
		return "write_failed"
	_generation += 1
	_current = target
	return ""

func has_previous() -> bool:
	return _read(PREVIOUS).status == "ok"

## Sets a game apart before starting another one.
func keep_as_previous(state: WorldState) -> bool:
	return not _locked and _write(PREVIOUS_DRAFT, state, 1) and _place_previous()

func load_previous() -> WorldState:
	return _read(PREVIOUS).get("state")

## Exchanges the current game and the previous one. Null, with nothing changed, when it is not possible.
func swap_previous(state: WorldState) -> WorldState:
	var other := load_previous()
	if _locked or other == null or not _write(PREVIOUS_DRAFT, state, 1) or not save_game(other).is_empty():
		return null
	_place_previous()
	return other

func _place_previous() -> bool:
	return DirAccess.rename_absolute(_folder.path_join(PREVIOUS_DRAFT), _folder.path_join(PREVIOUS)) == OK

func _write(file_name: String, state: WorldState, generation: int) -> bool:
	if DirAccess.make_dir_recursive_absolute(_folder) != OK:
		return false
	var content := JSON.stringify(SaveFormat.encode(state), "", false)
	var text := JSON.stringify({"format": FORMAT, "generation": generation, "checksum": content.sha256_text(), "content": content}, "", false)
	var file := FileAccess.open(_folder.path_join(file_name), FileAccess.WRITE)
	if file == null:
		return false
	var stored := file.store_string(text)
	file.close()
	# Only what can be read again counts as saved.
	return stored and _read(file_name).status == "ok"

func _read(file_name: String) -> Dictionary:
	var path := _folder.path_join(file_name)
	if not FileAccess.file_exists(path):
		return {"status": "empty"}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"status": "damaged"}
	var data: Variant = _parse(file.get_buffer(file.get_length()).get_string_from_utf8())
	if not data is Dictionary or not data.get("format") is float:
		return {"status": "damaged"}
	if data.format > FORMAT:
		return {"status": "future"}
	if not data.get("content") is String or not data.get("generation") is float or data.content.sha256_text() != data.get("checksum"):
		return {"status": "damaged"}
	var state := SaveFormat.decode(_parse(data.content), int(data.format))
	if state == null:
		return {"status": "damaged"}
	return {"status": "ok", "state": state, "generation": int(data.generation)}

func _parse(text: String) -> Variant:
	var json := JSON.new()
	return json.data if json.parse(text) == OK else null
