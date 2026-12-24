extends Node3D
## Draws one person between two confirmed simulation steps. It never changes the game.

const Grid := preload("res://game/world/grid.gd")
const Look := preload("res://game/world/look.gd")
const GOODS_COLORS := {"food": Color("#d8433b"), "grain": Color("#eebb45"), "stone": Color("#9a9c9e")}

var reduced_motion := false
@onready var model := $Model as Node3D
@onready var arm := $Model/RightArm as Node3D
@onready var axe := $Model/Axe as Node3D
@onready var log_mesh := $Model/Log as Node3D
var goods := MeshInstance3D.new()

func _ready() -> void:
	Look.dress(model)
	Look.add_shade(self, 0.75)
	axe.reparent(arm)
	axe.rotation.z = PI
	var mesh := SphereMesh.new()
	mesh.radius = 0.19
	mesh.height = 0.34
	mesh.radial_segments = 16
	mesh.rings = 8
	goods.mesh = mesh
	goods.material_override = StandardMaterial3D.new()
	goods.position = Vector3(0, 0.62, 0.32)
	model.add_child(goods)

## Progress goes from 0 to 1 while the person covers the last confirmed step.
func present(previous: Dictionary, current: Dictionary, progress: float) -> void:
	var kind: String = current.get("kind", current.site)
	var by_hand: bool = kind in ["fruit", "farm"] and not current.get("building", false)
	var from := Grid.to_world(previous.cell)
	var to := Grid.to_world(current.cell)
	var moving: bool = previous.cell != current.cell
	# Several people can share a cell, so each one keeps to a place in it.
	var row: float = [0.2, -0.2, 0.0, 0.36, -0.36][((current.id - 1) / 2) % 5]
	var side := Vector3(-0.27 if current.id % 2 else 0.27, 0, row)
	position = from.lerp(to, progress) + side
	var working: bool = not moving and previous.cargo == 0 and (current.work_done > 0 or current.cargo > 0)
	var direction := Vector3.BACK
	if moving:
		direction = to - from
	elif working:
		var plot: Vector2i = current.get("plot", Grid.WorldState.NO_CELL)
		var offset := plot - Vector2i(current.cell)
		if plot == Grid.WorldState.NO_CELL:
			offset = Grid.towards_resource(current.cell, current.site)
		direction = Vector3(offset.x, 0, offset.y)
	rotation.y = atan2(direction.x, direction.z)
	# The last cell before a delivery is still walked with the load.
	var load_state := previous if moving else current
	var carried: String = load_state.resource if load_state.cargo > 0 and not working else ""
	if carried == "food" and load_state.get("kind", "") == "farm":
		carried = "grain"
	_pose(sin(progress * TAU) if moving else 0.0, carried, not kind.is_empty() and not by_hand)
	if working:
		var swing := smoothstep(0.0, 0.68, progress) - smoothstep(0.68, 0.91, progress)
		if by_hand:
			$Model/LeftArm.rotation.x = -1.1 - 0.4 * swing
			arm.rotation.x = -1.1 - (0.2 if reduced_motion else 0.7) * swing
		else:
			axe.rotation.x = 0.96
			arm.rotation.x = -1.05 - (0.35 if reduced_motion else 1.65) * swing

func _pose(stride: float, carried: String, needs_tool: bool) -> void:
	var loaded := not carried.is_empty()
	model.position.y = 0.0 if reduced_motion else absf(stride) * 0.045
	$Model/LeftLeg.rotation.x = stride * 0.55
	$Model/RightLeg.rotation.x = -stride * 0.55
	arm.rotation.x = -1.55 if loaded else stride * 0.32
	$Model/LeftArm.rotation.x = -1.55 if loaded else -stride * 0.32
	axe.visible = needs_tool and not loaded
	axe.rotation.x = 0.0
	log_mesh.visible = carried == "wood"
	goods.visible = loaded and carried != "wood"
	if goods.visible:
		goods.material_override.albedo_color = GOODS_COLORS[carried]
