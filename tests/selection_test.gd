extends SceneTree

var failures := 0
var taps := 0

func check(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		failures += 1

func _initialize() -> void:
	var scene := preload("res://main/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	var camera = scene.get_node("OrbitCamera")
	var hud = scene.get_node("HUD")
	var label = hud.get_node("Selection")
	camera.tapped.connect(func(_point): taps += 1)
	for size in [Vector2i(390, 844), Vector2i(1100, 760)]:
		root.size = size
		await process_frame
		var touch := InputEventScreenTouch.new()
		touch.position = camera.unproject_position(scene.get_node("Worker").position + Vector3.UP * 0.7)
		touch.pressed = true
		camera._unhandled_input(touch)
		touch.pressed = false
		camera._unhandled_input(touch)
		check(label.text == "Leñador" and scene.marker.visible, "Tap worker")
		var mouse := InputEventMouseButton.new()
		mouse.button_index = MOUSE_BUTTON_LEFT
		mouse.position = camera.unproject_position(Vector3(0.5, 2.4, 0.2))
		mouse.pressed = true
		camera._unhandled_input(mouse)
		mouse.pressed = false
		camera._unhandled_input(mouse)
		check(label.text == "Vivienda", "Click house")
		scene._select_at(camera.unproject_position(Vector3(-3.5, 2.1, 0.6)))
		check(label.text == "Pino 6" and not scene.get_node("Worker").active, "Inspect pine without starting")
		var chop := hud.get_node("Chop") as Button
		var reduce := hud.get_node("Reduce") as CheckButton
		check(not chop.get_global_rect().intersects(reduce.get_global_rect()), "Buttons overlap")
		check(not chop.get_global_rect().intersects(label.get_global_rect()), "Caption overlaps")
		reduce.button_pressed = true
		check(scene.get_node("Worker").reduced_motion, "Reduce motion")
		scene._select_at(Vector2.ZERO)
		check(not label.visible and not scene.marker.visible, "Clear selection")
	check(taps == 4, "Expected four taps")
	print("Selection failures: ", failures)
	quit(int(failures > 0))
