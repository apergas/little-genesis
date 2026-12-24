extends SceneTree

const World := preload("res://simulation/world_state.gd")
const Sim := preload("res://simulation/simulation.gd")
const Build := preload("res://simulation/construction/construction.gd")

const INLAND := Vector2i(3, 7)
const COAST := Vector2i(2, 8)
const COST := {"wood": 4, "stone": 1}

var failures := 0
var orders := 0

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr(message)

func _initialize() -> void:
	if not Build.BUILDINGS.has("farm"):
		printerr("Missing farm")
		quit(1)
		return
	test_terrain()
	test_preview()
	test_build_and_work()
	test_refund()
	test_two_farms()
	test_fertile_land_stays_reachable()
	test_random_play()
	print("Farm failures: ", failures)
	quit(int(failures > 0))

func next_id() -> String:
	orders += 1
	return "order-%d" % orders

func assign(state: RefCounted, site: String, count: int) -> Dictionary:
	return Sim.assign(state, next_id(), state.revision, site, count)

func place(state: RefCounted, kind: String, cell: Vector2i) -> Dictionary:
	return Build.place(state, next_id(), state.revision, kind, cell)

func run(state: RefCounted, steps: int) -> Array:
	var events := []
	for i in steps:
		events.append_array(Sim.advance(state))
	return events

func rich() -> RefCounted:
	var state := World.new()
	state.stock.wood = 60
	state.stock.stone = 20
	return state

func test_terrain() -> void:
	var state := rich()
	check(state.fertile.size() == 6, "Six fertile cells")
	check(state.fertile.keys().filter(func(cell: Vector2i) -> bool: return state.near_water(cell)).size() == 3, "Three by the water")
	check(state.fertile.keys().all(func(cell: Vector2i) -> bool: return state.walkable.has(cell)), "Fertile land can be walked")
	check(place(state, "farm", Vector2i(5, 7)).reason == "needs_fertile_land", "Farms need fertile land")
	check(place(state, "shelter", INLAND).reason == "fertile_land", "Keep fertile land for farms")
	check(place(state, "farm", Vector2i(0, 0)).reason == "not_buildable", "Water is not land")
	check(Build.plots(state, "farm").size() == 6, "Offer the fertile land")
	check(Build.plots(state, "shelter").all(func(cell: Vector2i) -> bool: return not state.fertile.has(cell)), "Offer no fertile land for shelters")

func test_preview() -> void:
	var state := World.new()
	var before := state.snapshot()
	var inland := Build.preview(state, "farm", INLAND)
	check(inland.cost == COST and inland.steps == 16 and inland.housing == 0, "Describe the farm")
	check(inland.reason == "not_enough_materials", "Explain the missing materials")
	check(inland.yield == 3 and not inland.near_water and inland.trip_steps == 14, "Three meals inland")
	var coast := Build.preview(state, "farm", COAST)
	check(coast.yield == 4 and coast.near_water and coast.trip_steps == 18, "One more by the water")
	check(state.snapshot() == before, "A preview changes nothing")
	state.stock.wood = 4
	check(Build.preview(state, "farm", INLAND).reason == "not_enough_materials", "Stone is needed too")
	state.stock.stone = 1
	check(Build.preview(state, "farm", INLAND).reason == "", "Accept with both")

func test_build_and_work() -> void:
	for entry: Array in [[INLAND, 3], [COAST, 4]]:
		var state := rich()
		var site: String = place(state, "farm", entry[0]).site
		check(state.snapshot().reserved == COST and state.stock.wood == 56 and state.stock.stone == 19, "Reserve both materials")
		assign(state, site, 1)
		check(state.snapshot().villagers[0].kind == "farm" and state.snapshot().villagers[0].building, "The person builds a farm")
		run(state, Sim.describe(state, site).remaining)
		check(not state.sites.has(site) and state.free_people() == 2, "The builder is free")
		check(assign(state, site, 1).reason == "unknown_site", "Not open until the next step")
		var events := run(state, 1)
		check(events.any(func(event: Dictionary) -> bool: return event == {"type": "built", "site": site, "kind": "farm"}), "Announce the farm")
		check(state.housing() == 2, "A farm is not a home")
		var food: int = state.stock.food
		run(state, 10)
		check(state.free_people() == 2 and state.stock.food == food, "Nobody farms without an order")
		check(assign(state, site, 3).reason == "over_capacity", "Two places")
		assign(state, site, 1)
		var report := Sim.describe(state, site)
		check(report.kind == "farm" and report.yield == entry[1] and report.near_water == (entry[1] == 4), "Describe the crop")
		check(state.snapshot().villagers[0].kind == "farm" and not state.snapshot().villagers[0].building, "The person farms")
		check(state.snapshot().villagers[0].plot == entry[0], "Face the crop")
		var deliveries := run(state, report.next_delivery).filter(func(event: Dictionary) -> bool: return event.type == "delivered")
		check(deliveries.size() == 1 and deliveries[0].amount == entry[1] and deliveries[0].resource == "food", "Deliver %d meals" % entry[1])
		deliveries = run(state, report.trip_steps).filter(func(event: Dictionary) -> bool: return event.type == "delivered")
		check(deliveries.size() == 1, "Repeat the order in the shown time")
		check(Build.cancel(state, next_id(), state.revision, site, {}).reason == "unknown_site", "A finished farm cannot be cancelled")

func test_refund() -> void:
	var state := rich()
	var site: String = place(state, "farm", INLAND).site
	check(Build.refund(state.sites[site]) == COST, "Everything before the work")
	assign(state, site, 1)
	run(state, 4)
	check(state.sites[site].done == 1 and Build.refund(state.sites[site]) == {"wood": 3, "stone": 0}, "Round each material down")
	check(Build.cancel(state, next_id(), state.revision, site, {"wood": 3, "stone": 0}).accepted, "Cancel with the shown refund")
	check(state.stock.wood == 59 and state.stock.stone == 19 and state.walkable.has(INLAND), "Return the unused part")

func test_two_farms() -> void:
	var state := rich()
	for cell: Vector2i in [INLAND, COAST]:
		var site: String = place(state, "farm", cell).site
		assign(state, site, 1)
		run(state, 40)
	var farms: Array = state.sites.keys().filter(func(id: String) -> bool: return state.sites[id].get("kind", "") == "farm")
	check(farms.size() == 2 and assign(state, farms[0], 1).accepted and assign(state, farms[1], 1).accepted, "Each farm has its places")

func test_fertile_land_stays_reachable() -> void:
	var state := rich()
	for cell in Build.plots(state, "shelter"):
		place(state, "shelter", cell)
	check(Build.plots(state, "farm").size() == 6, "Shelters never take the way to the farms")
	state = rich()
	for x in range(1, 11):
		if x != 4:
			state.walkable.erase(Vector2i(x, 6))
	check(Build.preview(state, "shelter", Vector2i(4, 6)).reason == "blocks_path", "Keep the last way to the fertile land")

func test_random_play() -> void:
	var state := World.new()
	var random := RandomNumberGenerator.new()
	random.seed = 77
	var delivered := {"food": 0, "wood": 0, "stone": 0}
	var used := {"wood": 0, "stone": 0}
	var eaten := 0
	var farms := 0
	for i in 4000:
		match random.randi_range(0, 9):
			0:
				var ids: Array = state.sites.keys()
				assign(state, ids[random.randi_range(0, ids.size() - 1)], random.randi_range(0, 2))
			1:
				place(state, ["farm", "shelter"][random.randi_range(0, 1)], Vector2i(random.randi_range(0, 11), random.randi_range(0, 11)))
			2:
				var works: Array = state.sites.keys().filter(func(id: String) -> bool: return state.is_work(id))
				if not works.is_empty() and random.randi_range(0, 9) == 0:
					var cost: Dictionary = state.sites[works[0]].cost
					var refund := Build.refund(state.sites[works[0]])
					Build.cancel(state, next_id(), state.revision, works[0], refund)
					for resource: String in cost:
						used[resource] += cost[resource] - refund[resource]
		for event: Dictionary in Sim.advance(state):
			match event.type:
				"delivered": delivered[event.resource] += event.amount
				"day_closed": eaten += event.eaten
				"built":
					farms += int(event.kind == "farm")
					for resource: String in Build.BUILDINGS[event.kind].cost:
						used[resource] += Build.BUILDINGS[event.kind].cost[resource]
		if state.villagers.any(func(person: World.Villager) -> bool: return person.waiting != ""):
			check(false, "Nobody is trapped")
			return
		if farms == 0 and Build.plots(state, "farm").is_empty() and state.sites.keys().all(func(id: String) -> bool: return not id.begins_with("farm")):
			check(false, "There is always room for the first farm")
			return
	check(farms > 0, "Farms were built")
	var pending := {"wood": 0, "stone": 0}
	for id in state.buildings:
		if not state.buildings[id].active:
			for resource: String in Build.BUILDINGS[state.buildings[id].kind].cost:
				pending[resource] += Build.BUILDINGS[state.buildings[id].kind].cost[resource]
	for resource: String in ["wood", "stone"]:
		check(state.stock[resource] + state.snapshot().reserved.get(resource, 0) + used[resource] + pending[resource] == delivered[resource], "%s is conserved" % resource)
	check(state.stock.food == 8 + delivered.food - eaten, "Food is conserved")
