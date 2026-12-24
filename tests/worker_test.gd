extends SceneTree

const Grid := preload("res://game/world/grid.gd")

var failures := 0

func check(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		failures += 1

func person(cell: Vector2i, changes := {}) -> Dictionary:
	var data := {"id": 1, "cell": cell, "site": "forest", "status": "assigned", "work_done": 0,
		"cargo": 0, "resource": "", "waiting": ""}
	data.merge(changes, true)
	return data

func _initialize() -> void:
	var worker = preload("res://game/worker/worker.tscn").instantiate()
	root.add_child(worker)
	await process_frame
	var a := Vector2i(5, 5)
	var b := Vector2i(5, 4)
	worker.present(person(a), person(b), 0.0)
	var start: Vector3 = worker.position
	worker.present(person(a), person(b), 1.0)
	var end: Vector3 = worker.position
	check((end - start).is_equal_approx(Grid.to_world(b) - Grid.to_world(a)), "Walk one cell")
	worker.present(person(a), person(b), 0.5)
	check(worker.position.distance_to(start.lerp(end, 0.5)) < 0.03, "Interpolate the step")
	check(worker.axe.visible and not worker.log_mesh.visible, "Walk with the axe")
	worker.present(person(a, {"site": "fruit"}), person(b, {"site": "fruit"}), 0.5)
	check(not worker.axe.visible, "Gather berries without the axe")
	var loaded := {"cargo": 2, "resource": "wood"}
	worker.present(person(b, loaded), person(a), 0.5)
	check(worker.log_mesh.visible and not worker.axe.visible, "Carry the log until arrival")
	worker.present(person(b, {"cargo": 2, "resource": "food"}), person(a, {"cargo": 2, "resource": "food"}), 0.5)
	check(worker.goods.visible and not worker.log_mesh.visible, "Carry other goods")
	var access := Vector2i(5, 3)
	var swings := []
	for reduced in [false, true]:
		worker.reduced_motion = reduced
		worker.present(person(access, {"work_done": 1}), person(access, {"work_done": 2}), 0.68)
		swings.append(worker.arm.rotation.x)
	check(swings[0] < swings[1], "Shorter swing with reduced motion")
	worker.present(person(a, {"site": "", "status": "free"}), person(a, {"site": "", "status": "free"}), 0.7)
	check(not worker.axe.visible and not worker.goods.visible, "Idle with empty hands")
	print("Worker failures: ", failures)
	quit(int(failures > 0))
