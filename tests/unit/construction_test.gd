extends SceneTree

const FILES := ["res://simulation/world_state.gd", "res://simulation/simulation.gd",
	"res://simulation/construction/construction.gd", "res://simulation/community/community.gd"]
## Two steps from the hearth, with its access next to it.
const PLOT := Vector2i(5, 7)

var failures := 0
var orders := 0
var World: GDScript
var Sim: GDScript
var Build: GDScript
var Community: GDScript

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr(message)

func _initialize() -> void:
	for path: String in FILES:
		if not ResourceLoader.exists(path):
			printerr("Missing " + path)
			quit(1)
			return
	World = load(FILES[0])
	Sim = load(FILES[1])
	Build = load(FILES[2])
	Community = load(FILES[3])
	test_preview()
	test_rejected_plots()
	test_blocked_paths()
	test_reserve_once()
	test_spec_example()
	test_refund()
	test_retire_and_resume()
	test_shelter_limit()
	test_invite_limits()
	test_invite()
	test_conservation()
	print("Construction failures: ", failures)
	quit(int(failures > 0))

func next_id() -> String:
	orders += 1
	return "order-%d" % orders

func assign(state: RefCounted, site: String, count: int) -> Dictionary:
	return Sim.assign(state, next_id(), state.revision, site, count)

func place(state: RefCounted, cell: Vector2i) -> Dictionary:
	return Build.place(state, next_id(), state.revision, "shelter", cell)

func cancel(state: RefCounted, site: String, refund: Dictionary) -> Dictionary:
	return Build.cancel(state, next_id(), state.revision, site, refund)

func invite(state: RefCounted) -> Dictionary:
	return Community.invite(state, next_id(), state.revision)

func run(state: RefCounted, steps: int) -> Array:
	var events := []
	for i in steps:
		events.append_array(Sim.advance(state))
	return events

func rich() -> RefCounted:
	var state: RefCounted = World.new()
	state.stock.wood = 40
	return state

func test_preview() -> void:
	var state: RefCounted = World.new()
	var before: Dictionary = state.snapshot()
	var report: Dictionary = Build.preview(state, "shelter", PLOT)
	check(report.reason == "not_enough_materials", "Explain the missing wood")
	check(report.cost == {"wood": 4} and report.steps == 12 and report.housing == 2, "Describe the shelter")
	check(report.access == Vector2i(5, 6), "Use the neighbour closest to the hearth")
	state.stock.wood = 4
	check(Build.preview(state, "shelter", PLOT).reason == "", "Accept the plot")
	state.stock.wood = 0
	check(state.snapshot() == before, "A preview changes nothing")

func test_rejected_plots() -> void:
	var state := rich()
	var before: Dictionary = state.snapshot()
	for entry: Array in [[Vector2i(0, 0), "not_buildable"], [Vector2i(5, 1), "not_buildable"],
			[Vector2i(-3, 40), "not_buildable"], [state.depot, "not_buildable"],
			[Vector2i(5, 3), "needed_access"], [Vector2i(3, 5), "needed_access"]]:
		check(place(state, entry[0]).reason == entry[1], "Reject %s" % entry[0])
	check(Build.place(state, next_id(), 0, "castle", PLOT).reason == "unknown_building", "Reject unknown building")
	check(Build.place(state, next_id(), 7, "shelter", PLOT).reason == "stale_revision", "Reject an old revision")
	state.villagers[0].cell = PLOT
	check(place(state, PLOT).reason == "occupied", "Do not build on a person")
	state.villagers[0].cell = state.depot
	check(state.snapshot() == before, "Rejections change nothing")
	check(place(state, PLOT).accepted, "Build on free grass")
	check(place(state, PLOT).reason == "not_buildable", "One building per plot")
	check(place(state, Vector2i(5, 6)).reason == "needed_access", "Keep the access of the work")

func test_blocked_paths() -> void:
	var state := rich()
	# Leave a single corridor between the hearth and the forest.
	for x in range(1, 11):
		if x != 5:
			state.walkable.erase(Vector2i(x, 4))
	check(place(state, Vector2i(5, 4)).reason == "blocks_path", "Keep the way to every job")
	state = rich()
	for cell: Vector2i in [Vector2i(5, 9), Vector2i(4, 10), Vector2i(6, 10)]:
		state.walkable.erase(cell)
	check(place(state, Vector2i(5, 10)).reason == "no_route", "Require an access")

func test_reserve_once() -> void:
	var state: RefCounted = World.new()
	state.stock.wood = 5
	var first: Dictionary = Build.place(state, "tap", 0, "shelter", PLOT)
	var second: Dictionary = Build.place(state, "tap", 0, "shelter", PLOT)
	check(first.accepted and first == second and first.site == "shelter-1", "Double tap returns the same work")
	check(state.stock.wood == 1 and state.snapshot().reserved == {"wood": 4}, "Reserve the cost once")
	check(Build.place(state, "tap", 1, "shelter", Vector2i(6, 7)).reason == "order_conflict", "Same ID with other content")
	check(not state.walkable.has(PLOT), "The plot is taken")
	run(state, 30)
	check(state.sites["shelter-1"].done == 0, "The work waits for the player")
	check(assign(state, "shelter-1", 2).reason == "over_capacity", "One builder")

func test_spec_example() -> void:
	var state: RefCounted = World.new()
	assign(state, "fruit", 1)
	assign(state, "forest", 1)
	run(state, 24)
	check(state.stock.wood == 4 and place(state, PLOT).accepted and state.stock.wood == 0, "Reserve the first wood")
	assign(state, "forest", 0)
	check(assign(state, "shelter-1", 1).accepted, "Move the woodcutter")
	var report: Dictionary = Sim.describe(state, "shelter-1")
	check(report.kind == "shelter" and report.remaining == 13 and report.total == 12, "One step of walk and twelve of work")
	var events := run(state, 13)
	var snapshot: Dictionary = state.snapshot()
	check(not snapshot.sites.has("shelter-1") and snapshot.buildings.has("shelter-1"), "The work ends")
	check(snapshot.population.free == 1 and snapshot.reserved == {}, "The builder is free and the wood is used")
	check(snapshot.housing == 2 and events.all(func(event: Dictionary) -> bool: return event.type != "built"), "Not active yet")
	events = run(state, 1)
	check(state.snapshot().housing == 4 and state.step < 60, "Active on the next step, before the first meal")
	check(events.any(func(event: Dictionary) -> bool: return event == {"type": "built", "site": "shelter-1", "kind": "shelter"}), "Announce it once")
	run(state, 20)
	check(state.stock.wood == 0 and state.villagers[1].site == "", "Nobody goes back to the forest alone")

func test_refund() -> void:
	var state := rich()
	place(state, PLOT)
	check(cancel(state, "shelter-1", {"wood": 1}).reason == "refund_changed", "Confirm the exact refund")
	check(cancel(state, "forest", {}).reason == "unknown_site", "Only works can be cancelled")
	var revision: int = state.revision
	var first: Dictionary = Build.cancel(state, "undo", revision, "shelter-1", {"wood": 4})
	check(first.accepted and state.stock.wood == 40 and state.walkable.has(PLOT), "Return everything before the work")
	check(Build.cancel(state, "undo", revision, "shelter-1", {"wood": 4}) == first and state.stock.wood == 40, "Refund once")
	place(state, PLOT)
	assign(state, "shelter-2", 1)
	run(state, 2)
	check(Sim.describe(state, "shelter-2").refund == {"wood": 3}, "Round down after one step of work")
	run(state, 6)
	check(cancel(state, "shelter-2", {"wood": 1}).accepted and state.stock.wood == 37, "Return the unused part")
	check(state.snapshot().population.free == 2 and state.snapshot().housing == 2, "Free the builder")

func test_retire_and_resume() -> void:
	var state := rich()
	place(state, PLOT)
	assign(state, "shelter-1", 1)
	run(state, 6)
	assign(state, "shelter-1", 0)
	run(state, 10)
	check(state.sites["shelter-1"].done == 5 and state.snapshot().population.free == 2, "Keep the progress")
	check(Sim.describe(state, "shelter-1").remaining == -1, "Nobody is building")
	assign(state, "shelter-1", 1)
	run(state, 9)
	check(state.snapshot().housing == 4, "Finish the rest")

func test_shelter_limit() -> void:
	var state := rich()
	var placed := 0
	for cell: Vector2i in Build.plots(state, "shelter"):
		if place(state, cell).accepted:
			placed += 1
	check(placed == 4, "Four shelters house ten people")
	check(Build.preview(state, "shelter", Vector2i(8, 8)).reason == "community_limit", "Explain the limit")
	check(Build.plots(state, "shelter").is_empty(), "Offer no plots")

func test_invite_limits() -> void:
	var state: RefCounted = World.new()
	state.stock.food = 100
	check(invite(state).reason == "no_housing", "The hearth only shelters the founders")
	state.buildings["shelter-9"] = {"kind": "shelter", "cell": PLOT, "access": PLOT + Vector2i.UP, "housing": 2, "active": true}
	state.stock.food = 11
	var report: Dictionary = Community.describe(state)
	check(report == {"population": 2, "housing": 4, "food": 11, "daily_food": 6, "needed_food": 12, "reason": "not_enough_food"}, "Two days for three")
	check(invite(state).reason == "not_enough_food", "Require food")
	state.stock.food = 12
	state.missing_rations = 1
	check(invite(state).reason == "missing_rations", "Recover first")
	state.missing_rations = 0
	check(state.villagers.size() == 2 and invite(state).accepted, "Then accept")

func test_invite() -> void:
	var state: RefCounted = World.new()
	state.stock.food = 100
	for i in 5:
		state.buildings["shelter-%d" % (i + 20)] = {"kind": "shelter", "cell": PLOT, "access": PLOT, "housing": 2, "active": true}
	var first: Dictionary = Community.invite(state, "tap", 0)
	check(first.accepted and Community.invite(state, "tap", 0) == first and state.villagers.size() == 3, "Double tap invites once")
	check(first.villager == 3 and state.villagers[2].cell == state.depot, "Arrive free at the hearth")
	check(state.snapshot().population.free == 3 and state.stock.food == 100, "Arriving is free")
	run(state, 60)
	check(state.stock.food == 94, "Eat from the next close")
	while invite(state).accepted:
		pass
	check(state.villagers.size() == 10 and invite(state).reason == "community_full", "Ten people at most")

func test_conservation() -> void:
	var state: RefCounted = World.new()
	var random := RandomNumberGenerator.new()
	random.seed = 4207
	var delivered := {"food": 0, "wood": 0, "stone": 0}
	var eaten := 0
	var used := 0
	var built := 0
	var invited := 0
	for i in 6000:
		var works: Array = state.sites.keys().filter(func(id: String) -> bool: return state.sites[id].has("done"))
		match random.randi_range(0, 12):
			0:
				var ids: Array = state.sites.keys()
				assign(state, ids[random.randi_range(0, ids.size() - 1)], random.randi_range(0, 2))
			1:
				place(state, Vector2i(random.randi_range(0, 11), random.randi_range(0, 11)))
			2:
				invited += int(invite(state).accepted)
			3:
				if not works.is_empty() and random.randi_range(0, 4) == 0:
					var refund: Dictionary = Build.refund(state.sites[works[0]])
					check(cancel(state, works[0], refund).accepted, "Cancel with the shown refund")
					used += 4 - refund.wood
		for event: Dictionary in Sim.advance(state):
			match event.type:
				"delivered": delivered[event.resource] += event.amount
				"day_closed": eaten += event.eaten
				"built": built += 1
		var snapshot: Dictionary = state.snapshot()
		var people: Dictionary = snapshot.population
		if people.free + people.assigned + people.retiring != 2 + invited or snapshot.villagers.size() > maxi(2, snapshot.housing):
			check(false, "People are conserved and housed")
			return
		if snapshot.villagers.any(func(villager: Dictionary) -> bool: return not state.walkable.has(villager.cell) or villager.waiting != ""):
			check(false, "Nobody is trapped by a building")
			return
	check(built > 0 and invited > 0, "The community grew")
	var finished: int = state.buildings.size()
	check(state.stock.wood + state.snapshot().reserved.get("wood", 0) == delivered.wood - used - finished * 4, "Wood is conserved")
	check(state.stock.food == 8 + delivered.food - eaten, "Food is conserved")
