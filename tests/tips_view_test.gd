extends "res://tests/save_view_test.gd"
## Suggestions on screen: what they say, how to skip them and what is remembered.

func press(button: Button) -> void:
	check(button.is_visible_in_tree() and not button.disabled, "%s can be pressed" % button.name)
	button.pressed.emit()

func marked(button: Button) -> bool:
	return button.has_theme_stylebox_override("normal")

func play() -> void:
	folder = "user://prueba-sugerencias"
	clean()
	await open()
	check(hud.tip.visible and hud.tip_text.text.contains("Frutos") and marked(hud.fruit), "Suggest the berries")
	check(not hud.notice.visible, "Say it once")
	await check_layout("First tip")
	press(hud.fruit)
	await check_layout("Tip with a card")
	press(hud.more)
	check(scene.session.snapshot().population.free == 2, "A suggestion gives no order")
	press(hud.confirm)
	check(hud.tip_text.text.contains("×1") and marked(hud.normal) and not marked(hud.fruit), "Suggest the clock")
	press(hud.normal)
	run(1)
	check(hud.tip_text.text.contains("Bosque") and marked(hud.forest), "Suggest the forest")
	press(hud.forest)
	press(hud.more)
	press(hud.confirm)
	check(hud.tip_text.text.contains("4 de madera") and not marked(hud.forest), "Tell what to wait for")
	press(hud.pause)
	check(hud.tip_text.text.contains("parado") and marked(hud.normal), "Tell that nothing moves in pause")
	press(hud.normal)
	run_until(func(now: Dictionary) -> bool: return now.stock.wood >= 4)
	check(marked(hud.build), "Suggest the shelter")
	press(hud.build)
	check(not hud.tip.visible, "Leave the map in sight")
	tap_cell(PLOT)
	press(hud.primary)
	check(hud.tip.visible and hud.tip_text.text.contains("Bosque") and hud.tip_text.text.contains("obra del refugio"), "Explain who can build")
	await check_layout("Tip with a work")
	press(hud.secondary)
	check(not hud.tip.visible, "One question at a time")
	press(hud.secondary)

	press(hud.skip)
	check(not hud.tip.visible and not marked(hud.forest) and hud.notice.text.contains("Partida"), "Skip the suggestions")
	run(3)
	check(not hud.tip.visible, "They stay away")
	await open()
	press(hud.primary)
	check(not hud.tip.visible, "Remember it")
	press(hud.game)
	check(not hud.tips.button_pressed, "Show the choice")
	await check_layout("Game with tips")
	hud.tips.button_pressed = true
	check(hud.tip.visible, "Bring them back")
	await open()
	check(not hud.tip.visible, "Welcome first")
	press(hud.primary)
	check(hud.tip.visible, "Remember that too")

	var file := FileAccess.open(folder.path_join("ajustes.json"), FileAccess.WRITE)
	file.store_string('{"tips": 3')
	file.close()
	await open()
	press(hud.primary)
	check(hud.tip.visible and scene.session.snapshot().step > 0, "Damaged settings do not touch the game")
	clean()
	await open()
	await follow()
	clean()

## A whole game by doing what the panel says, with every kind of suggestion on screen.
func follow() -> void:
	var seen := {}
	var pointed := 0
	for i in 600:
		var advice: Dictionary = scene.session.describe_advice()
		if advice.is_empty():
			break
		check(hud.tip.visible and not hud.tip_text.text.contains("%"), "Show %s" % advice)
		if not seen.has([advice.id, advice.get("kind")]):
			seen[[advice.id, advice.get("kind")]] = true
			await check_layout("Tip %s" % advice)
		match advice.id:
			"send", "release":
				var site: Dictionary = scene.session.snapshot().sites[advice.site]
				if site.has("total"):
					hud.close_requested.emit()
					scene._present()
					var above: Vector3 = scene.pointer.global_position - Grid.to_world(site.cell)
					check(scene.pointer.visible and above.y > 0.5 and Vector2(above.x, above.z).length() < 0.1, "Point at the work")
					tap_cell(site.cell)
					check(hud.title.text.contains("Obra") and not scene.pointer.visible, "Tap the work under the arrow")
					pointed += 1
				else:
					check(not scene.pointer.visible, "Jobs have their own button")
					hud.site_requested.emit(advice.site)
				press(hud.more if advice.id == "send" else hud.less)
				press(hud.confirm)
			"start":
				press(hud.fast)
				check(not hud.tip.visible, "The clock is already running")
				run(1)
			"invite":
				press(hud.people_button)
				press(hud.primary)
			"build":
				press(hud.build)
				if advice.kind == "farm":
					press(hud.farm_kind)
				if hud.primary.disabled:
					tap_cell(PLOT if advice.kind == "shelter" else Vector2i(3, 7))
				press(hud.primary)
			_: run(1)
	var state: Dictionary = scene.session.snapshot()
	check(state.goal_reached and not hud.tip.visible, "Reach the goal and stop suggesting")
	check(pointed == 2 and not scene.pointer.visible, "Point at both works")
	check(hud.notice.text.contains("Objetivo conseguido"), "Announce the goal")
	check(["wait_food", "hold", "invite", "release"].all(func(id: String) -> bool:
		return seen.keys().any(func(key: Array) -> bool: return key[0] == id)), "See every kind of suggestion")
	print("Goal reached on screen at step ", state.step)
