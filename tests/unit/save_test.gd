extends SceneTree

const World := preload("res://simulation/world_state.gd")
const Sim := preload("res://simulation/simulation.gd")
const Build := preload("res://simulation/construction/construction.gd")
const Community := preload("res://simulation/community/community.gd")
const Research := preload("res://simulation/research/research.gd")
const SaveFormat := preload("res://persistence/save_format.gd")
const SaveStore := preload("res://persistence/save_store.gd")
const FOLDER := "user://prueba-guardado"

var failures := 0
var orders := 0

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr(message)

func _initialize() -> void:
	clean()
	test_same_future()
	test_two_copies()
	test_damaged()
	test_future_version()
	test_older_formats()
	test_no_space()
	test_previous()
	test_refused_data()
	clean()
	print("Save failures: ", failures)
	quit(int(failures > 0))

func clean() -> void:
	for folder: String in [FOLDER + "/bloqueada", FOLDER]:
		if DirAccess.dir_exists_absolute(folder):
			for entry in DirAccess.get_files_at(folder):
				DirAccess.remove_absolute(folder.path_join(entry))
			for entry in DirAccess.get_directories_at(folder):
				DirAccess.remove_absolute(folder.path_join(entry))
			DirAccess.remove_absolute(folder)

func write(file_name: String, text: String) -> void:
	var file := FileAccess.open(FOLDER.path_join(file_name), FileAccess.WRITE)
	file.store_string(text)
	file.close()

func next_id() -> String:
	orders += 1
	return "order-%d" % orders

## Any order the player could give, the same for the same numbers.
func play(state: World, random: RandomNumberGenerator, order_id: String) -> void:
	var kind := random.randi_range(0, 9)
	var amount := random.randi_range(0, 2)
	var pick := random.randi_range(0, 99)
	var cell := Vector2i(random.randi_range(0, 11), random.randi_range(0, 11))
	match kind:
		0, 1:
			var ids := state.sites.keys()
			ids.sort()
			Sim.assign(state, order_id, state.revision, ids[pick % ids.size()], amount)
		2:
			var building: String = ["shelter", "farm", "sawmill", "quarry", "workshop"][pick % 5]
			var plots := Build.plots(state, building)
			if building != "shelter" and not plots.is_empty():
				cell = plots[pick % plots.size()]
			Build.place(state, order_id, state.revision, building, cell)
		3: Community.invite(state, order_id, state.revision)
		5: Research.start(state, order_id, state.revision, ["axe", "irrigation", "saddlebags"][pick % 3])
		6:
			if pick < 8 and not state.research.is_empty():
				Research.cancel(state, order_id, state.revision, Build.refund(state.research))
		4:
			for id: String in state.sites.keys():
				if pick < 8 and state.is_work(id):
					Build.cancel(state, order_id, state.revision, id, Build.refund(state.sites[id]))
					return

func everything(state: World) -> Dictionary:
	var all := state.snapshot()
	all["placed"] = state.placed
	all["walkable"] = state.walkable
	all["orders"] = state.processed_orders
	all["details"] = state.villagers.map(func(person: World.Villager) -> Array: return [person.retiring, person.work_done, person.trip_work, person.trip_yield, person.trip_start])
	return all

## A restored game goes on exactly like the one that was never closed.
func test_same_future() -> void:
	var state := World.new()
	var random := RandomNumberGenerator.new()
	random.seed = 4207
	# Enough for a growing community whatever the orders are.
	state.stock = {"food": 900, "wood": 150, "stone": 60} as Dictionary[String, int]
	var store := SaveStore.new(FOLDER)
	var seen := {"work": 0, "cargo": 0, "farm": 0, "sawmill": 0, "quarry": 0, "workshop": 0, "research": 0, "upgrades": 0, "records": 0, "retiring": 0}
	for i in 2500:
		play(state, random, "a-%d" % i)
		Sim.advance(state)
		seen.work += int(not state.snapshot().reserved.is_empty())
		seen.cargo += int(state.villagers.any(func(person: World.Villager) -> bool: return person.cargo > 0))
		for kind: String in ["farm", "sawmill", "quarry", "workshop"]:
			seen[kind] += int(state.buildings.keys().any(func(id: String) -> bool: return id.begins_with(kind)))
		seen.retiring += int(state.villagers.any(func(person: World.Villager) -> bool: return person.retiring))
		seen.research += int(state.research.get("done", 0) > 0)
		seen.upgrades += int(not state.upgrades.is_empty())
		seen.records += int(state.records.values().any(func(record: Dictionary) -> bool: return record.old_steps > 0))
		if i % 25 == 0:
			var copy: World
			if i % 250 == 0:
				check(store.save_game(state) == "", "Save at step %d" % i)
				copy = SaveStore.new(FOLDER).load_game().state
			else:
				copy = SaveFormat.decode(JSON.parse_string(JSON.stringify(SaveFormat.encode(state), "", false)))
			if copy == null or everything(copy) != everything(state):
				check(false, "Restore the same state at step %d" % i)
				return
			var branch := SaveFormat.decode(JSON.parse_string(JSON.stringify(SaveFormat.encode(state), "", false)))
			var luck := RandomNumberGenerator.new()
			luck.seed = i
			var other_luck := RandomNumberGenerator.new()
			other_luck.seed = i
			for step in 70:
				play(copy, luck, "b-%d" % step)
				play(branch, other_luck, "b-%d" % step)
				check(Sim.advance(copy) == Sim.advance(branch), "Same events")
			check(everything(copy) == everything(branch), "Same future from step %d" % i)
	check(seen.values().all(func(times: int) -> bool: return times > 0), "Saved works, loads, farms and retirements: %s" % seen)
	# A repeated order after closing the game keeps its first answer.
	var game := World.new()
	var first := Sim.assign(game, "tap", 0, "forest", 1)
	store.save_game(game)
	var opened: World = SaveStore.new(FOLDER).load_game().state
	check(Sim.assign(opened, "tap", 0, "forest", 1) == first and opened.revision == 1, "Retry after opening")
	clean()

func test_two_copies() -> void:
	var store := SaveStore.new(FOLDER)
	check(store.load_game() == {"status": "empty", "state": null}, "Nothing saved yet")
	var state := World.new()
	for i in 3:
		Sim.advance(state)
		check(store.save_game(state) == "", "Save")
	check(DirAccess.get_files_at(FOLDER).size() == 2, "Two copies")
	var opened := SaveStore.new(FOLDER)
	var result := opened.load_game()
	check(result.status == "ok" and result.state.step == 3, "Open the newest")
	Sim.advance(state)
	opened.save_game(state)
	check(SaveStore.new(FOLDER).load_game().state.step == 4, "Go on from the newest")
	clean()

func test_damaged() -> void:
	for damage: String in ["cut", "empty", "changed", "noise"]:
		var store := SaveStore.new(FOLDER)
		var state := World.new()
		Sim.advance(state)
		store.save_game(state)
		Sim.advance(state)
		store.save_game(state)
		var text := FileAccess.get_file_as_string(FOLDER.path_join("partida-b.json"))
		match damage:
			"cut": write("partida-b.json", text.left(text.length() / 2))
			"empty": write("partida-b.json", "")
			"changed": write("partida-b.json", text.replace("\\\"food\\\":8", "\\\"food\\\":9"))
			"noise": write("partida-b.json", "\u0001[[[")
		check(FileAccess.get_file_as_string(FOLDER.path_join("partida-b.json")) != text, "Damage: " + damage)
		var opened := SaveStore.new(FOLDER)
		var result := opened.load_game()
		check(result.status == "recovered" and result.state.step == 1, "Recover the older copy: " + damage)
		check(opened.save_game(state) == "" and SaveStore.new(FOLDER).load_game().status == "ok", "Repair the damaged copy: " + damage)
		write("partida-a.json", "{")
		write("partida-b.json", "{")
		check(SaveStore.new(FOLDER).load_game() == {"status": "damaged", "state": null}, "Tell when nothing is left: " + damage)
		clean()

func test_future_version() -> void:
	var store := SaveStore.new(FOLDER)
	store.save_game(World.new())
	var text := '{"format": 4, "anything": true}'
	write("partida-b.json", text)
	var opened := SaveStore.new(FOLDER)
	check(opened.load_game().status == "future", "Do not open a newer format")
	check(opened.save_game(World.new()) == "future" and not opened.keep_as_previous(World.new()), "Do not write over it")
	check(FileAccess.get_file_as_string(FOLDER.path_join("partida-b.json")) == text, "Keep the newer game")
	clean()

## Games of 0.3.0 to 0.4.1 say format 1 and those of 0.5.0 format 2. None of them knows the workshop.
func test_older_formats() -> void:
	for format: int in [1, 2]:
		var state := World.new()
		Sim.assign(state, "tap", 0, "forest", 1)
		for i in 5:
			Sim.advance(state)
		var data := SaveFormat.encode(state)
		for field: String in ["upgrades", "research", "records"]:
			data.erase(field)
		for person: Dictionary in data.villagers:
			for field: String in ["trip_work", "trip_yield", "trip_start"]:
				person.erase(field)
		var content := JSON.stringify(data, "", false)
		DirAccess.make_dir_recursive_absolute(FOLDER)
		write("partida-a.json", JSON.stringify({"format": format, "generation": 1, "checksum": content.sha256_text(), "content": content}))
		var opened := SaveStore.new(FOLDER)
		var result := opened.load_game()
		check(result.status == "ok" and result.state.step == 5, "Open format %d" % format)
		if result.state == null:
			continue
		for i in 90:
			check(Sim.advance(result.state) == Sim.advance(state), "Go on as before from format %d" % format)
		check(opened.save_game(result.state) == "" and FileAccess.get_file_as_string(FOLDER.path_join("partida-b.json")).contains('"format":3'), "Save it in the current one")
		clean()

func test_no_space() -> void:
	var store := SaveStore.new(FOLDER)
	var state := World.new()
	Sim.advance(state)
	store.save_game(state)
	# A folder in the place of the second copy makes every write fail, like a full device.
	DirAccess.make_dir_absolute(FOLDER.path_join("partida-b.json"))
	Sim.advance(state)
	check(store.save_game(state) == "write_failed" and state.step == 2, "Report the failed write")
	check(SaveStore.new(FOLDER).load_game().state.step == 1, "Keep the last good copy")
	DirAccess.remove_absolute(FOLDER.path_join("partida-b.json"))
	check(store.save_game(state) == "" and SaveStore.new(FOLDER).load_game().state.step == 2, "Try again")
	clean()

func test_previous() -> void:
	var store := SaveStore.new(FOLDER)
	check(not store.has_previous() and store.load_previous() == null, "No previous game")
	var old := World.new()
	Sim.advance(old)
	store.save_game(old)
	check(store.keep_as_previous(old), "Set the game apart")
	store.save_game(World.new())
	store.save_game(World.new())
	check(store.has_previous() and store.load_previous().step == 1, "Recover it after starting another")
	check(SaveStore.new(FOLDER).load_game().state.step == 0, "The new game is the current one")
	var fresh: World = SaveStore.new(FOLDER).load_game().state
	check(store.swap_previous(fresh).step == 1, "Go back to it")
	check(SaveStore.new(FOLDER).load_game().state.step == 1 and store.load_previous().step == 0, "Exchange both games")
	check(store.swap_previous(old).step == 0 and store.load_previous().step == 1, "And back again")
	DirAccess.make_dir_absolute(FOLDER.path_join("anterior-nueva.json"))
	check(not store.keep_as_previous(World.new()) and store.swap_previous(World.new()) == null, "Report the failed exchange")
	check(store.load_previous().step == 1 and SaveStore.new(FOLDER).load_game().state.step == 0, "Lose nothing when it fails")
	clean()

func test_refused_data() -> void:
	var state := World.new()
	state.stock.wood = 40
	state.stock.stone = 9
	Build.place(state, next_id(), state.revision, "farm", Vector2i(3, 7))
	Sim.assign(state, next_id(), state.revision, "farm-1", 1)
	for i in 30:
		Sim.advance(state)
	Build.place(state, next_id(), state.revision, "shelter", Vector2i(5, 7))
	var good := JSON.stringify(SaveFormat.encode(state), "", false)
	check(SaveFormat.decode(JSON.parse_string(good)) != null, "Accept the good data")
	var changes := {
		"negative stock": func(data: Dictionary) -> void: data.stock.wood = -1.0,
		"unknown stock": func(data: Dictionary) -> void: data.stock["gold"] = 1.0,
		"half unit": func(data: Dictionary) -> void: data.stock.wood = 1.5,
		"no step": func(data: Dictionary) -> void: data.erase("step"),
		"person in the water": func(data: Dictionary) -> void: data.villagers[0].cell = {"x": 0.0, "y": 0.0},
		"unknown job": func(data: Dictionary) -> void: data.villagers[0].site = "castle",
		"no people": func(data: Dictionary) -> void: data.villagers.clear(),
		"people without home": func(data: Dictionary) -> void: data.villagers.append(data.villagers[1].duplicate().merged({"id": 3.0}, true)),
		"free person with cargo": func(data: Dictionary) -> void: data.villagers[0].merge({"cargo": 2.0, "resource": "wood"}, true),
		"unknown building": func(data: Dictionary) -> void: data.buildings["farm-1"].kind = "castle",
		"building in the water": func(data: Dictionary) -> void: data.buildings["farm-1"].cell = {"x": 0.0, "y": 0.0},
		"farm without job": func(data: Dictionary) -> void: data.sites.erase("farm-1"),
		"two on a plot": func(data: Dictionary) -> void: data.sites["shelter-2"].cell = {"x": 3.0, "y": 7.0},
		"finished work": func(data: Dictionary) -> void: data.sites["shelter-2"].done = 12.0,
		"three at the forest": func(data: Dictionary) -> void:
			data.buildings["sawmill-9"] = {"kind": "sawmill", "cell": {"x": 4.0, "y": 3.0}, "access": {"x": 4.0, "y": 4.0}, "housing": 0.0, "active": true}
			data.sites["sawmill-9"] = {"kind": "sawmill", "cell": {"x": 4.0, "y": 3.0}, "access": {"x": 4.0, "y": 4.0}, "capacity": 9.0,
				"resource": "wood", "yield": 3.0, "near_water": false, "water_bonus": 0.0}
			data.buildings["shelter-9"] = {"kind": "shelter", "cell": {"x": 6.0, "y": 7.0}, "access": {"x": 6.0, "y": 6.0}, "housing": 2.0, "active": true}
			data.villagers.append(data.villagers[1].duplicate().merged({"id": 3.0}, true))
			for person: Dictionary in data.villagers:
				person.merge({"site": "sawmill-9", "work_done": 0.0, "cargo": 0.0, "resource": "", "retiring": false}, true),
		"unknown upgrade": func(data: Dictionary) -> void: data.upgrades = ["wheel"],
		"upgrade twice": func(data: Dictionary) -> void: data.upgrades = ["axe", "axe"],
		"upgrade before its need": func(data: Dictionary) -> void: data.upgrades = ["saddlebags"],
		"research without workshop": func(data: Dictionary) -> void:
			data.research = {"upgrade": "axe", "cost": {"wood": 8.0, "stone": 2.0}, "done": 1.0, "total": 20.0},
		"record of nowhere": func(data: Dictionary) -> void:
			data.records["castle"] = {"steps": 12.0, "amount": 2.0, "old_steps": 0.0, "old_amount": 0.0},
		"list instead of people": func(data: Dictionary) -> void: data.villagers = {},
	}
	for name: String in changes:
		var data: Dictionary = JSON.parse_string(good)
		changes[name].call(data)
		check(SaveFormat.decode(data) == null, "Refuse: " + name)
	for nonsense: Variant in [null, [], "", 3.0, {}]:
		check(SaveFormat.decode(nonsense) == null, "Refuse nonsense")
