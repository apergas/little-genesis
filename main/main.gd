extends Node3D

const OrbitCamera := preload("res://game/world/orbit_camera/orbit_camera.gd")
const Hud := preload("res://game/ui/hud/hud.gd")

@onready var camera := $OrbitCamera as OrbitCamera
@onready var hud := $HUD as Hud

func _ready() -> void:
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
