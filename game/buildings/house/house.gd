extends "res://game/world/geometry.gd"

func _ready() -> void:
	box(Vector3(0, 0.12, 0), Vector3(2.4, 0.24, 2.1), Color("#aa8c68"))
	box(Vector3(0, 0.91, 0), Vector3(2.15, 1.45, 1.8), Color("#f0d7a2"))
	for side in [-1, 1]:
		var roof := box(Vector3(side*0.62, 1.94, 0), Vector3(1.53, 0.16, 2.2), Color("#db7038"))
		roof.rotation.z = -side * 0.48
	box(Vector3(0.65, 2.13, -0.45), Vector3(0.32, 0.85, 0.34), Color("#a65d40"))
	box(Vector3(0, 0.68, 0.917), Vector3(0.52, 1.05, 0.08), Color("#795035"))
	for x in [-0.75, 0.75]:
		box(Vector3(x, 1.05, 0.93), Vector3(0.43, 0.48, 0.08), Color("#80583a"))
		box(Vector3(x, 1.05, 0.98), Vector3(0.32, 0.35, 0.05), Color("#8cc9c1"))
