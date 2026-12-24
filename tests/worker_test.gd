extends SceneTree

var failures := 0

func check(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		failures += 1

func _initialize() -> void:
	var scene := preload("res://main/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	var worker = scene.get_node("Worker")
	var button := scene.get_node("HUD/Chop") as Button
	worker.set_process(false)
	worker._process(10.0)
	check(not worker.active and worker.position == worker.HOME, "Wait for player")
	for fps in [30, 60]:
		button.pressed.emit()
		check(worker.active and button.disabled, "Start once")
		for i in 8 * fps:
			worker._process(1.0 / fps)
			if i == fps:
				var elapsed: float = worker.elapsed
				worker.start(Vector3.ZERO)
				check(worker.elapsed == elapsed, "Ignore a second order")
			if i == 3 * fps:
				check(worker.position == worker.stop and worker.axe.visible, "Chop at the tree")
			if i == 6 * fps:
				check(worker.log_mesh.visible and not worker.axe.visible, "Return with a log")
		check(not worker.active and not button.disabled, "Finish once")
		check(worker.position == worker.HOME and not worker.log_mesh.visible, "Unload at home")
	print("Worker failures: ", failures)
	quit(int(failures > 0))
