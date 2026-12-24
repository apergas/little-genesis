extends "res://game/world/geometry.gd"
## Small cabin of one plot. It is drawn as a silhouette, as a work in stages or finished.

const POSTS := Color("#7a4a2c")
const WALLS := Color("#c08a56")
const ROOF := Color("#c4553a")
const VALID := Color(0.2, 0.62, 0.95, 0.8)
const INVALID := Color(0.95, 0.22, 0.16, 0.8)

## The roof hangs a little over the next plots so that the cabin is taller than a person.
const SIZE := 1.2

var _stages: Array[Node3D] = []

func _ready() -> void:
	scale = Vector3.ONE * SIZE
	for stage_name: String in ["Base", "Frame", "Walls", "Roof"]:
		var stage := Node3D.new()
		stage.name = stage_name
		add_child(stage)
		_stages.append(stage)
	box(Vector3(0, 0.02, 0), Vector3(0.68, 0.12, 0.64), Color("#9b958c"), _stages[0])
	for x: float in [-0.27, 0.27]:
		for z: float in [-0.24, 0.24]:
			box(Vector3(x, 0.33, z), Vector3(0.07, 0.52, 0.07), POSTS, _stages[1])
	box(Vector3(0, 0.33, -0.02), Vector3(0.52, 0.5, 0.44), WALLS, _stages[2])
	box(Vector3(0, 0.27, 0.205), Vector3(0.2, 0.36, 0.03), Color("#5d3823"), _stages[2])
	var gable := PrismMesh.new()
	gable.size = Vector3(0.58, 0.27, 0.46)
	shape(gable, Vector3(0, 0.7, -0.01), WALLS, _stages[2])
	for side: float in [-1.0, 1.0]:
		var slope := box(Vector3(side * 0.2, 0.74, 0), Vector3(0.5, 0.06, 0.7), ROOF, _stages[3])
		slope.rotation.z = -side * 0.75

## Turns the door towards the access.
func face(cell: Vector2i, access: Vector2i) -> void:
	var direction := access - cell
	rotation.y = atan2(direction.x, direction.y)

## Each stage appears as the work advances, from 0 to 1.
func show_progress(done: float) -> void:
	for i in _stages.size():
		_stages[i].visible = done * (_stages.size() - 1) >= i

## The reason is also written on the card, so colour is not the only sign.
func show_silhouette(valid: bool) -> void:
	for mesh: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		var tint := mesh.material_override as StandardMaterial3D
		tint.albedo_color = VALID if valid else INVALID
		tint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
