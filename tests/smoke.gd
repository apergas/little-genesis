extends SceneTree

const SCENES := [
	"res://game/world/island.tscn",
	"res://game/buildings/house/house.tscn",
	"res://game/buildings/shelter/shelter.tscn",
	"res://game/ui/hud/hud.tscn",
	"res://main/main.tscn",
]

func _initialize() -> void:
	if ProjectSettings.get_setting("application/run/main_scene") != "res://main/main.tscn":
		push_error("Project does not start the tested main scene")
		quit(1)
		return
	for path: String in SCENES:
		if not ResourceLoader.exists(path):
			push_error("Missing scene: " + path)
			quit(1)
			return
		var scene := load(path) as PackedScene
		if scene == null:
			push_error("Cannot load scene: " + path)
			quit(1)
			return
		var instance := scene.instantiate()
		root.add_child(instance)
		await process_frame
		if path == "res://game/world/island.tscn":
			var sea := instance.get_node_or_null("Sea") as MeshInstance3D
			var path_node := instance.get_node_or_null("Path")
			if sea == null or sea.mesh.get_faces().size() != 17 * 6 or not instance.has_node("Glints"):
				push_error("Missing shore strips or glints")
				quit(1)
				return
			if path_node == null or path_node.get_child_count() != 6:
				push_error("Missing stepping stones")
				quit(1)
				return
			if not instance.has_node("Hearth"):
				push_error("Island does not contain its hearth")
				quit(1)
				return
		if path == "res://main/main.tscn":
			var camera := instance.get_node_or_null("OrbitCamera") as Camera3D
			var button := instance.get_node_or_null("HUD/Root/Top/Bar/Recenter") as Button
			if camera == null or button == null or root.get_camera_3d() != camera:
				push_error("Missing active camera or recenter button")
				quit(1)
				return
			var original_size := root.size
			root.size = Vector2i(390, 844)
			await process_frame
			if not root.get_visible_rect().encloses(button.get_global_rect()) or button.size.y < 48:
				push_error("Recenter button is clipped or too small in portrait")
				quit(1)
				return
			root.size = original_size
			await process_frame
			var initial := camera.transform
			camera.set("yaw", 1.4)
			camera.set("zoom", 12.0)
			camera.call("_update_view")
			button.pressed.emit()
			if not camera.transform.is_equal_approx(initial) or not is_equal_approx(float(camera.get("zoom")), 15.0):
				push_error("Recenter did not restore camera")
				quit(1)
				return
		instance.queue_free()
		await process_frame
	print("Little Genesis smoke test passed")
	quit(0)
