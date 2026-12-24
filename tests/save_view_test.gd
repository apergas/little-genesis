extends "res://tests/build_test.gd"
## Closes and opens the game as a player would, in a folder of its own.

const FOLDER := "user://prueba-vista"

func clean() -> void:
	for entry in DirAccess.get_files_at(FOLDER) if DirAccess.dir_exists_absolute(FOLDER) else PackedStringArray():
		DirAccess.remove_absolute(FOLDER.path_join(entry))
	DirAccess.remove_absolute(FOLDER)

func open() -> void:
	if is_instance_valid(scene):
		scene.queue_free()
		await process_frame
	scene = load("res://main/main.tscn").instantiate()
	scene.save_folder = FOLDER
	root.add_child(scene)
	scene.set_process(false)
	await process_frame
	await process_frame
	camera = scene.camera
	hud = scene.hud

func play() -> void:
	clean()
	await open()
	check(not hud.card.visible and scene.workers.size() == 2, "Start playing without a saved game")
	await check_layout("Start")
	hud.goal.pressed.emit()
	check(hud.info.text.contains("2 de 4") and hud.info.text.contains("no"), "Explain the goal")
	await check_layout("Goal")
	hud.secondary.pressed.emit()
	check(not hud.card.visible and hud.options.visible, "Close the goal")
	hud.game.pressed.emit()
	check(hud.info.text.contains("Se guarda sola") and hud.reduce.is_visible_in_tree() and not hud.previous.visible, "Show the game card")
	await check_layout("Game")
	hud.secondary.pressed.emit()

	hud.assignment_requested.emit("forest", 2)
	hud.normal.pressed.emit()
	run(27)
	hud.build_requested.emit()
	tap_cell(PLOT)
	hud.primary.pressed.emit()
	run(3)
	hud.pause.pressed.emit()
	var before: Dictionary = scene.session.snapshot()
	check(before.villagers.any(func(person: Dictionary) -> bool: return person.work_done > 0) and before.sites.has("shelter-1"), "Leave halfway")
	# No goodbye: the scene disappears as when the system closes the app.
	await open()
	check(scene.session.snapshot() == before and scene.session.speed() == 0, "Open the same game, paused")
	check(hud.title.text == "Little Genesis" and hud.info.text.contains("día 1") and not hud.jobs.visible, "Offer to continue")
	check(scene.buildings.size() == 1 and scene.workers.size() == 2, "Draw the saved game")
	await check_layout("Welcome")
	hud.primary.pressed.emit()
	check(not hud.card.visible and hud.jobs.visible, "Continue")
	hud.assignment_requested.emit("forest", 1)
	check(scene.session.snapshot().sites.forest.assigned == 1, "Orders work after opening")
	hud.normal.pressed.emit()
	run(6)
	before = scene.session.snapshot()

	# The last seconds are saved while playing, without pausing.
	scene._process(10.0)
	await open()
	check(scene.session.snapshot().step >= before.step, "Save while playing")

	hud.secondary.pressed.emit()
	check(hud.title.text.contains("otra partida") and hud.info.text.contains("anterior"), "Ask before starting another")
	await check_layout("New")
	hud.secondary.pressed.emit()
	check(hud.title.text == "Partida" and scene.session.snapshot().step > 0, "Change your mind")
	before = scene.session.snapshot()
	hud.new_game.pressed.emit()
	hud.primary.pressed.emit()
	hud.primary.pressed.emit()
	check(scene.session.snapshot().step == 0 and scene.buildings.is_empty() and scene.workers.size() == 2, "Start another")
	hud.game.pressed.emit()
	check(hud.previous.visible, "Offer the previous game")
	await check_layout("Game with previous")
	hud.new_game.pressed.emit()
	hud.primary.pressed.emit()
	hud.game.pressed.emit()
	hud.previous.pressed.emit()
	await check_layout("Previous")
	hud.primary.pressed.emit()
	check(scene.session.snapshot() == before and scene.buildings.size() == 1, "An empty game does not take the place of the previous one")
	await open()
	check(scene.session.snapshot() == before, "The recovered game is the current one")

	hud.primary.pressed.emit()
	for file_name: String in ["partida-a.json", "partida-b.json"]:
		DirAccess.remove_absolute(FOLDER.path_join(file_name))
		DirAccess.make_dir_absolute(FOLDER.path_join(file_name))
	hud.assignment_requested.emit("rock", 1)
	check(hud.notice.text.contains("No se ha podido guardar") or scene.save_problem == "write_failed", "Tell that it is not saved")
	hud.game.pressed.emit()
	check(hud.info.text.contains("Libera espacio") and not hud.primary.disabled, "Offer another try")
	await check_layout("Problem")
	for file_name: String in ["partida-a.json", "partida-b.json"]:
		DirAccess.remove_absolute(FOLDER.path_join(file_name))
	hud.primary.pressed.emit()
	check(hud.notice.text == "Partida guardada." and hud.info.text.contains("Se guarda sola"), "Save on the second try")
	clean()

	DirAccess.make_dir_recursive_absolute(FOLDER)
	var file := FileAccess.open(FOLDER.path_join("partida-a.json"), FileAccess.WRITE)
	file.store_string('{"format": 9}')
	file.close()
	await open()
	check(hud.notice.text.contains("más nueva") and scene.session.snapshot().step == 0, "Explain a newer game")
	hud.assignment_requested.emit("rock", 1)
	check(FileAccess.get_file_as_string(FOLDER.path_join("partida-a.json")) == '{"format": 9}', "Leave it untouched")
	clean()
