extends Node3D

const OrbitCamera := preload("res://game/world/orbit_camera/orbit_camera.gd")
const Hud := preload("res://game/ui/hud/hud.gd")

@onready var camera := $OrbitCamera as OrbitCamera
@onready var hud := $HUD as Hud

func _ready() -> void:
	hud.reset_requested.connect(camera.reset_view)
