extends SceneTree

const Grid := preload("res://game/world/grid.gd")

var failures := 0
var scene: Node3D
var camera: Camera3D
var hud: CanvasLayer

func check(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		failures += 1

func tap(point: Vector3) -> void:
	var touch := InputEventScreenTouch.new()
	touch.position = camera.unproject_position(point)
	touch.pressed = true
	camera._unhandled_input(touch)
	touch.pressed = false
	camera._unhandled_input(touch)

func run(steps: int) -> void:
	var target: int = scene.session.snapshot().step + steps
	for i in steps * 12:
		if scene.session.snapshot().step < target:
			scene._process(0.1)

func _initialize() -> void:
	for size in [Vector2i(390, 844), Vector2i(1100, 760)]:
		root.size = size
		scene = preload("res://main/main.tscn").instantiate()
		scene.save_folder = ""
		root.add_child(scene)
		scene.set_process(false)
		await process_frame
		await process_frame
		camera = scene.get_node("OrbitCamera")
		hud = scene.get_node("HUD")
		await play()
		scene.queue_free()
		await process_frame
	print("Selection failures: ", failures)
	quit(int(failures > 0))

func play() -> void:
	var card: Control = hud.card
	check(hud.pause.button_pressed and not card.visible, "Start paused without a card")
	hud.game.pressed.emit()
	await process_frame
	await process_frame
	check(hud.reduce.is_visible_in_tree() and root.get_visible_rect().encloses(hud.reduce.get_global_rect()) and hud.reduce.size.y >= 48, "Offer less motion")
	check(hud.food.text.contains("8") and hud.people.text.contains("2"), "Show the opening stock")
	for i in 30:
		scene._process(0.1)
	check(scene.session.snapshot().step == 0, "Wait for the player")

	tap(Grid.to_world(Vector2i(5, 1)) + Vector3.UP * 1.1)
	await process_frame
	await process_frame
	check(card.visible and hud.title.text.contains("Bosque") and scene.marker.visible, "Tap the forest")
	check(hud.info.text.contains("12 s"), "Show the trip length")
	check(scene.session.snapshot().population.free == 2, "Looking gives no order")
	check(hud.confirm.disabled, "Nothing to confirm yet")
	hud.more.pressed.emit()
	check(scene.session.snapshot().population.free == 2, "A draft gives no order")
	hud.confirm.pressed.emit()
	hud.confirm.pressed.emit()
	check(scene.session.snapshot().sites.forest.assigned == 1, "Confirm once")
	check(hud.confirm.disabled and hud.people.text.contains("1"), "Show the result")

	var view := root.get_visible_rect()
	var controls: Array = [hud.pause, hud.normal, hud.fast, hud.recenter, hud.less, hud.more, hud.confirm,
		hud.fruit, hud.forest, hud.rock, hud.build, hud.people_button]
	for control: Control in controls:
		check(view.encloses(control.get_global_rect()), "%s is clipped" % control.name)
		check(control.size.x >= 48 and control.size.y >= 48, "%s is too small" % control.name)
		for other: Control in controls:
			check(control == other or not control.get_global_rect().intersects(other.get_global_rect()),
				"%s overlaps %s" % [control.name, other.name])
	check(not hud.top.get_global_rect().intersects(hud.bottom.get_global_rect()), "Panels overlap")

	hud.normal.pressed.emit()
	check(not hud.notice.visible, "Hide the pause hint")
	run(12)
	check(hud.wood.text.contains("2"), "Show the first delivery")
	check(scene.session.snapshot().stock.food == 8, "Only the chosen site produces")
	hud.fruit.pressed.emit()
	check(hud.title.text.contains("Frutos"), "Open a job from the bar")
	hud.more.pressed.emit()
	check(hud.more.disabled, "Stop at the available people")
	hud.confirm.pressed.emit()
	check(scene.session.snapshot().population.free == 0, "Everybody works")
	hud.pause.pressed.emit()
	var paused: Vector3 = scene.workers[0].position
	for i in 20:
		scene._process(0.1)
	check(scene.workers[0].position == paused, "Pause freezes the walk")

	tap(scene.workers[1].global_position + Vector3.UP * 0.4)
	check(hud.title.text.contains("Habitante 2") and not hud.draft.visible, "Inspect a person")
	hud.reduce.button_pressed = true
	check(scene.workers.all(func(worker) -> bool: return worker.reduced_motion), "Reduce motion")
	camera.tapped.emit(Vector2(4, view.size.y / 2.0))
	check(not card.visible and not scene.marker.visible, "Tap the sea to close")

	hud.fast.pressed.emit()
	scene.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	check(scene.session.speed() == 0 and hud.pause.button_pressed, "Pause in the background")
	hud.fast.pressed.emit()
	run(60 - scene.session.snapshot().step)
	check(hud.day.text.contains("2") and hud.notice.visible, "Announce the new day")
