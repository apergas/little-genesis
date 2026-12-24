extends SceneTree

func _initialize() -> void:
	var scene := load("res://scenes/main.tscn") as PackedScene
	if scene == null:
		push_error("Cannot load main scene")
		quit(1)
		return
	var root_node := scene.instantiate()
	root.add_child(root_node)
	await process_frame
	if root_node.get_viewport().get_camera_3d() == null:
		push_error("Missing active camera")
		quit(1)
		return
	print("Little Genesis smoke test passed")
	quit(0)
