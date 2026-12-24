extends SceneTree

var failures := 0
var taps := 0

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr(message)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var scene := load("res://game/world/orbit_camera/orbit_camera.tscn") as PackedScene
	if scene == null:
		printerr("Missing orbit camera scene")
		quit(1)
		return
	var camera = scene.instantiate()
	root.add_child(camera)
	camera.tapped.connect(func(_point): taps += 1)
	await process_frame
	check(camera is Camera3D and camera.projection == Camera3D.PROJECTION_ORTHOGONAL, "Orthographic camera")
	root.size = Vector2i(1100, 760)
	await process_frame
	check(is_equal_approx(camera.size, 15.0), "Landscape initial size")
	root.size = Vector2i(390, 844)
	await process_frame
	var visible := root.get_visible_rect().size
	check(is_equal_approx(camera.size, 15.0 * visible.y / visible.x), "Portrait viewport framing")
	check(absf(camera.size * 390.0 / 844.0 - 15.0) < 0.02, "Portrait short-axis framing")
	var initial_yaw: float = camera.yaw
	var initial_pitch: float = camera.pitch
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	camera._unhandled_input(press)
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(30, 1000)
	camera._unhandled_input(motion)
	check(camera.yaw != initial_yaw and is_equal_approx(camera.pitch, 1.22), "Mouse drag and pitch limit")
	press.pressed = false
	camera._unhandled_input(press)
	var released_yaw: float = camera.yaw
	camera._unhandled_input(motion)
	check(is_equal_approx(camera.yaw, released_yaw), "Mouse release")
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	for i in range(40):
		camera._unhandled_input(wheel)
	check(is_equal_approx(camera.zoom, 11.0), "Zoom lower limit")
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	for i in range(40):
		camera._unhandled_input(wheel)
	check(is_equal_approx(camera.zoom, 30.0), "Zoom upper limit")
	camera.reset_view()
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.pressed = true
	touch.position = Vector2(100, 100)
	camera._unhandled_input(touch)
	touch.index = 1
	touch.position = Vector2(200, 100)
	camera._unhandled_input(touch)
	var drag := InputEventScreenDrag.new()
	drag.index = 1
	drag.position = Vector2(240, 100)
	drag.relative = Vector2(40, 0)
	camera._unhandled_input(drag)
	check(camera.zoom < 15.0 and is_equal_approx(camera.yaw, initial_yaw), "Pinch zoom without rotation")
	touch.pressed = false
	camera._unhandled_input(touch)
	drag.index = 0
	drag.position = Vector2(110, 100)
	drag.relative = Vector2(10, 0)
	camera._unhandled_input(drag)
	check(is_equal_approx(camera.yaw, initial_yaw), "Remaining finger cannot rotate after pinch")
	touch.index = 0
	camera._unhandled_input(touch)
	touch.pressed = true
	camera._unhandled_input(touch)
	drag.position = Vector2(120, 100)
	camera._unhandled_input(drag)
	check(not is_equal_approx(camera.yaw, initial_yaw), "New touch drag rotates")
	touch.canceled = true
	touch.pressed = false
	camera._unhandled_input(touch)
	var canceled_yaw: float = camera.yaw
	camera._unhandled_input(drag)
	check(is_equal_approx(camera.yaw, canceled_yaw), "Canceled touch stops drag")
	camera.reset_view()
	check(taps == 0, "Drag, pinch and cancellation must not select")
	check(is_equal_approx(camera.yaw, initial_yaw) and is_equal_approx(camera.pitch, initial_pitch) and is_equal_approx(camera.zoom, 15.0), "Reset view")
	camera.queue_free()
	if failures == 0:
		print("Orbit camera tests passed")
	quit(1 if failures else 0)
