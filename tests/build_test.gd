extends SceneTree

const Grid := preload("res://game/world/grid.gd")
const PLOT := Vector2i(5, 7)

var failures := 0
var scene: Node3D
var camera: Camera3D
var hud: CanvasLayer

func check(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		failures += 1

func run(steps: int) -> void:
	var target: int = scene.session.snapshot().step + steps
	for i in steps * 12:
		if scene.session.snapshot().step < target:
			scene._process(0.1)

func tap_cell(cell: Vector2i) -> void:
	camera.tapped.emit(camera.unproject_position(Grid.to_world(cell)))

func check_layout(moment: String) -> void:
	await process_frame
	await process_frame
	var view := root.get_visible_rect()
	var controls: Array = hud.root.find_children("*", "Button", true, false).filter(
		func(control: Control) -> bool: return control.is_visible_in_tree())
	for control: Control in controls:
		check(view.encloses(control.get_global_rect()), "%s: %s is clipped" % [moment, control.name])
		check(control.size.x >= 48 and control.size.y >= 48, "%s: %s is too small" % [moment, control.name])
		for other: Control in controls:
			check(control == other or not control.get_global_rect().intersects(other.get_global_rect()),
				"%s: %s overlaps %s" % [moment, control.name, other.name])
	check(not hud.top.get_global_rect().intersects(hud.bottom.get_global_rect()), "%s: panels overlap" % moment)

func _initialize() -> void:
	if not ResourceLoader.exists("res://game/buildings/shelter/shelter.tscn"):
		push_error("Missing shelter")
		quit(1)
		return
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
	print("Play failures: ", failures)
	quit(int(failures > 0))

func play() -> void:
	hud.build.pressed.emit()
	check(hud.title.text.contains("Refugio") and hud.info.text.contains("4 de madera"), "Show the cost")
	check(hud.primary.disabled and hud.info.text.contains("Falta"), "Explain the missing wood")
	check(scene.ghost.visible and scene.plots.visible, "Show the silhouette and the grid")
	await check_layout("Placing")
	hud.secondary.pressed.emit()
	check(not scene.ghost.visible and not scene.plots.visible and not hud.card.visible, "Leave without cost")

	hud.assignment_requested.emit("forest", 2)
	hud.normal.pressed.emit()
	run(24)
	check(scene.session.snapshot().stock.wood == 8, "Gather the wood")
	hud.assignment_requested.emit("forest", 0)
	hud.pause.pressed.emit()
	hud.build.pressed.emit()
	tap_cell(Vector2i(5, 6))
	tap_cell(PLOT)
	check(scene.ghost.position.is_equal_approx(Grid.to_world(PLOT)) and not hud.primary.disabled, "Move the silhouette")
	tap_cell(Vector2i(5, 3))
	check(hud.primary.disabled and hud.info.text.contains("paso"), "Explain a rejected plot")
	tap_cell(PLOT)
	check(scene.session.snapshot().stock.wood == 8, "A silhouette costs nothing")
	hud.primary.pressed.emit()
	hud.primary.pressed.emit()
	var state: Dictionary = scene.session.snapshot()
	check(state.stock.wood == 4 and state.reserved == {"wood": 4} and scene.buildings.size() == 1, "Reserve once")
	check(not scene.ghost.visible and hud.title.text.contains("Refugio") and hud.draft.visible, "Open the card of the work")
	await check_layout("Work")

	hud.secondary.pressed.emit()
	check(hud.info.text.contains("4 de madera") and not hud.draft.visible, "Show the refund first")
	await check_layout("Cancel")
	hud.secondary.pressed.emit()
	check(scene.session.snapshot().sites.has("shelter-1") and hud.draft.visible, "Keep the work")
	hud.secondary.pressed.emit()
	hud.primary.pressed.emit()
	hud.primary.pressed.emit()
	check(scene.session.snapshot().stock.wood == 8 and scene.buildings.is_empty() and not hud.card.visible, "Cancel and refund once")

	hud.build.pressed.emit()
	tap_cell(PLOT)
	hud.primary.pressed.emit()
	hud.more.pressed.emit()
	hud.confirm.pressed.emit()
	check(scene.session.snapshot().sites["shelter-2"].assigned == 1, "Send a builder")
	hud.people_button.pressed.emit()
	check(hud.primary.disabled and hud.info.text.contains("plaza"), "Explain the missing home")
	tap_cell(PLOT)
	check(hud.title.text.contains("Refugio"), "Tap the work")
	hud.normal.pressed.emit()
	hud.assignment_requested.emit("shelter-2", 1)
	check(not hud.notice.visible, "Hide an answered hint")
	run(18)
	state = scene.session.snapshot()
	check(state.housing == 4 and state.population.free == 2, "Finish the shelter")
	check(hud.notice.visible and hud.notice.text.contains("Refugio"), "Announce the shelter")
	check(not hud.draft.visible and hud.info.text.contains("2"), "The card shows the finished shelter")

	hud.people_button.pressed.emit()
	check(hud.primary.disabled and hud.info.text.contains("6 raciones") and hud.info.text.contains("12"), "Explain the missing food")
	hud.assignment_requested.emit("fruit", 2)
	run_until(func(now: Dictionary) -> bool: return now.stock.food >= 12)
	hud.assignment_requested.emit("fruit", 0)
	run_until(func(now: Dictionary) -> bool: return now.population.free == 2)
	hud.people_button.pressed.emit()
	check(not hud.primary.disabled and hud.info.text.contains("6 raciones"), "Explain the new consumption")
	await check_layout("People")
	check(scene.session.snapshot().population.free == 2, "Looking invites nobody")
	hud.primary.pressed.emit()
	hud.primary.pressed.emit()
	check(scene.session.snapshot().villagers.size() == 3 and scene.workers.size() == 3, "Invite once")
	check(hud.people.text.contains("3/3") and hud.title.text.contains("Habitante 3"), "Show who arrived")
	var food: int = scene.session.snapshot().stock.food
	hud.assignment_requested.emit("fruit", 2)
	run_until(func(now: Dictionary) -> bool: return now.stock.food == food + 2)
	check(scene.workers.size() == 3, "Keep playing")
	hud.assignment_requested.emit("fruit", 0)
	run_until(func(now: Dictionary) -> bool: return now.step % 60 == 0 and now.stock.food < 6)
	check(hud.notice.text.contains("mañana harán falta 6"), "Warn before the food runs out")
	run(60)
	check(hud.notice.text.contains("Han faltado"), "Tell when it runs out")

func run_until(ready: Callable) -> void:
	for i in 240:
		if ready.call(scene.session.snapshot()):
			return
		run(1)
	check(false, "Wait too long")
