extends Node3D

const OrbitCamera := preload("res://game/world/orbit_camera/orbit_camera.gd")
const Hud := preload("res://game/ui/hud/hud.gd")

@onready var marker := $Marker as Label3D
@onready var camera := $OrbitCamera as OrbitCamera
@onready var hud := $HUD as Hud

func _ready() -> void:
	camera.tapped.connect(_select_at)
	$HUD/Reduce.toggled.connect(_reduce_motion)
	hud.reset_requested.connect(camera.reset_view)
	$HUD/Chop.pressed.connect(_start_demo)
	$Worker.finished.connect(_finish_demo)

func _start_demo() -> void:
	$HUD/Chop.disabled = true
	$HUD/Chop.text = "Tala en curso…"
	$Worker.start($Island.pine_transforms[5].origin)

func _finish_demo() -> void:
	$HUD/Chop.disabled = false
	$HUD/Chop.text = "Repetir tala"

func _reduce_motion(enabled: bool) -> void:
	$Island/Sea.material_override.set_shader_parameter("motion", 0.0 if enabled else 1.0)
	$Worker.reduced_motion = enabled

func _select_at(point: Vector2) -> void:
	var origin := camera.project_ray_origin(point)
	var ray := camera.project_ray_normal(point)
	var targets := {
		"Vivienda": AABB($Island/House.position + Vector3(-1.5, 0, -1.4), Vector3(3, 2.9, 2.8)),
		"Leñador": AABB($Worker.position + Vector3(-0.4, 0, -0.4), Vector3(0.8, 1.3, 0.8)),
	}
	for i in $Island.pine_transforms.size():
		var pose: Transform3D = $Island.pine_transforms[i]
		var scale_y := pose.basis.y.length()
		targets["Pino %d" % (i + 1)] = AABB(pose.origin + Vector3(-0.53, 0, -0.53) * scale_y,
			Vector3(1.06, 2.61, 1.06) * scale_y)
	var nearest := INF
	var title := ""
	for label in targets:
		var hit: Variant = targets[label].intersects_ray(origin, ray)
		if hit != null and origin.distance_squared_to(hit) < nearest:
			nearest = origin.distance_squared_to(hit)
			title = label
	$HUD/Selection.text = title
	$HUD/Selection.visible = not title.is_empty()
	marker.visible = not title.is_empty()
	if marker.visible:
		var bounds: AABB = targets[title]
		var parent: Node = $Worker if title == "Leñador" else self
		if marker.get_parent() != parent:
			marker.reparent(parent)
		marker.global_position = bounds.get_center() + Vector3.UP * (bounds.size.y / 2.0 + 0.49)
