extends SceneTree

const SESSION := "res://game/session/game_session.gd"

var failures := 0

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr(message)

func _initialize() -> void:
	if not ResourceLoader.exists(SESSION):
		printerr("Missing game session")
		quit(1)
		return
	var Session: GDScript = load(SESSION)
	var session: RefCounted = Session.new()
	var other: RefCounted = Session.new()
	check(session.speed() == 0, "Start paused")
	check(session.assign("a", 0, "forest", 1).accepted, "Assign while paused")
	for i in 120:
		session.advance(0.1)
	check(session.snapshot().step == 0, "Pause stops time")
	check(not session.set_speed(3) and session.speed() == 0, "Only pause, x1 and x2")

	var deliveries := []
	session.stepped.connect(func(events: Array[Dictionary]) -> void: deliveries.append_array(events))
	check(session.set_speed(1), "Resume")
	for i in 60 * 13:
		if session.snapshot().step < 12:
			session.advance(1.0 / 60.0)
	check(deliveries.size() == 1 and deliveries[0].type == "delivered", "Report the delivery once")
	check(other.snapshot().stock.wood == 0 and other.snapshot().step == 0, "Games are independent")

	var copy: Dictionary = session.snapshot()
	copy.stock.wood = 999
	copy.villagers[0].cargo = 999
	check(session.snapshot().stock.wood == 2 and session.snapshot().villagers[0].cargo == 0, "Snapshots are copies")

	var states := []
	for fps: int in [30, 60]:
		for speed: int in [1, 2]:
			var game: RefCounted = Session.new()
			game.assign("a", 0, "fruit", 1)
			game.assign("b", 1, "forest", 1)
			game.set_speed(speed)
			var frames := 0
			while game.snapshot().step < 60 and frames < 5000:
				game.advance(1.0 / fps)
				frames += 1
			check(absi(frames * speed - 60 * fps) <= speed, "Day length at %d FPS and speed %d" % [fps, speed])
			states.append(game.snapshot())
	check(states.all(func(state: Dictionary) -> bool: return state == states[0]), "Same state at any frame rate")
	check(states[0].stock == {"food": 16, "wood": 10, "stone": 0}, "First day balance")

	var away: RefCounted = Session.new()
	away.set_speed(2)
	away.advance(3600.0)
	check(away.snapshot().step <= 1, "Discard absence")
	print("Session failures: ", failures)
	quit(int(failures > 0))
