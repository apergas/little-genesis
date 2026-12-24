extends Node3D
## Building of one plot. It is drawn as a silhouette, as a work in stages or finished.

const Look := preload("res://game/world/look.gd")
const VALID := Color(0.2, 0.62, 0.95, 0.8)
const INVALID := Color(0.95, 0.22, 0.16, 0.8)

## Parts of the model in the order they are built.
@export var stages: Array[String] = []
## The roof of a cabin hangs a little over the next plots so that it is taller than a person.
@export var size := 1.0

@onready var model := $Model as Node3D

func _ready() -> void:
	scale = Vector3.ONE * size
	Look.dress(model)
	Look.add_shade(self, 1.0, 0.02)

## Turns the door towards the access.
func face(cell: Vector2i, access: Vector2i) -> void:
	var direction := access - cell
	rotation.y = atan2(direction.x, direction.y)

## Each stage appears as the work advances, from 0 to 1.
func show_progress(done: float) -> void:
	for i in stages.size():
		(model.get_node(stages[i]) as Node3D).visible = done * (stages.size() - 1) >= i

## The reason is also written on the card, so colour is not the only sign.
func show_silhouette(valid: bool) -> void:
	$Shade.visible = false
	for stage in stages:
		var mesh := model.get_node(stage) as MeshInstance3D
		if mesh.material_override == Look.paint():
			var tint := StandardMaterial3D.new()
			tint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			tint.roughness = 0.85
			mesh.material_override = tint
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(mesh.material_override as StandardMaterial3D).albedo_color = VALID if valid else INVALID
