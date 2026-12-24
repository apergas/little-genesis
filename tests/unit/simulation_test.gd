extends SceneTree

const STATE := "res://simulation/world_state.gd"
const SIMULATION := "res://simulation/simulation.gd"

var failures := 0
var orders := 0
var World: GDScript
var Sim: GDScript

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr(message)

func _initialize() -> void:
	if not ResourceLoader.exists(STATE) or not ResourceLoader.exists(SIMULATION):
		printerr("Missing simulation")
		quit(1)
		return
	World = load(STATE)
	Sim = load(SIMULATION)
	test_idle()
	test_first_day()
	test_limits()
	test_repeated_and_stale_orders()
	test_release_without_cargo()
	test_release_with_cargo()
	test_release_order()
	test_blocked_route()
	test_hunger()
	test_describe()
	test_conservation()
	print("Simulation failures: ", failures)
	quit(int(failures > 0))

func order(state: RefCounted, site: String, count: int) -> Dictionary:
	orders += 1
	return Sim.assign(state, "order-%d" % orders, state.revision, site, count)

func run(state: RefCounted, steps: int) -> Array:
	var events := []
	for i in steps:
		events.append_array(Sim.advance(state))
	return events

func test_idle() -> void:
	var state: RefCounted = World.new()
	var start: Dictionary = state.snapshot()
	check(start.population == {"free": 2, "assigned": 0, "retiring": 0}, "Start with two free people")
	check(start.stock == {"food": 8, "wood": 0, "stone": 0}, "Start with eight food")
	run(state, 59)
	check(state.stock == start.stock, "Nothing is produced without orders")
	check(state.snapshot().population.free == 2, "Nobody takes a job alone")

func test_first_day() -> void:
	var state: RefCounted = World.new()
	check(order(state, "fruit", 1).accepted and order(state, "forest", 1).accepted, "Accept both jobs")
	run(state, 11)
	check(state.stock.food == 8, "No delivery before step 12")
	run(state, 1)
	check(state.stock.food == 10 and state.stock.wood == 2, "First delivery at step 12")
	run(state, 12)
	check(state.stock.food == 12 and state.stock.wood == 4, "Second delivery at step 24")
	run(state, 36)
	check(state.stock.food == 16 and state.stock.wood == 10, "First day balance")
	check(state.stock.stone == 0, "Only the chosen sites produce")

func test_limits() -> void:
	var state: RefCounted = World.new()
	var before: Dictionary = state.snapshot()
	var result := order(state, "rock", 2)
	check(not result.accepted and result.reason == "over_capacity" and result.maximum == 1, "Rock has one place")
	check(order(state, "forest", -1).reason == "invalid_count", "Reject negative people")
	check(order(state, "moon", 1).reason == "unknown_site", "Reject unknown site")
	check(state.snapshot() == before, "A rejected order changes nothing")
	check(order(state, "forest", 1).accepted, "Assign one")
	result = order(state, "fruit", 2)
	check(result.reason == "not_enough_people" and result.maximum == 1, "Explain the maximum")
	check(state.snapshot().sites.fruit.assigned == 0, "Never apply partially")
	check(order(state, "forest", 0).accepted and state.snapshot().population.free == 2, "Zero places")

func test_repeated_and_stale_orders() -> void:
	var state: RefCounted = World.new()
	var first: Dictionary = Sim.assign(state, "tap", 0, "forest", 1)
	var second: Dictionary = Sim.assign(state, "tap", 0, "forest", 1)
	check(first.accepted and first == second and state.revision == 1, "Double tap returns the same result")
	check(Sim.assign(state, "tap", 1, "forest", 2).reason == "order_conflict", "Same ID with other content")
	check(Sim.assign(state, "old", 0, "fruit", 1).reason == "stale_revision", "Reject an old revision")
	check(state.snapshot().population.assigned == 1, "Only one person assigned")

func test_release_without_cargo() -> void:
	var state: RefCounted = World.new()
	order(state, "forest", 1)
	run(state, 9)
	order(state, "forest", 0)
	check(state.snapshot().population.free == 2, "Free at once without cargo")
	run(state, 20)
	check(state.stock.wood == 0, "Cancelled work produces nothing")
	order(state, "forest", 2)
	order(state, "forest", 1)
	check(state.villagers[1].site == "forest", "Second person takes the place")
	run(state, 12)
	check(state.stock.wood == 2, "Work restarts in full")

func test_release_with_cargo() -> void:
	var state: RefCounted = World.new()
	order(state, "forest", 1)
	run(state, 10)
	order(state, "forest", 0)
	check(state.snapshot().population == {"free": 1, "assigned": 0, "retiring": 1}, "Finish the delivery first")
	run(state, 1)
	check(state.stock.wood == 0, "Still walking")
	run(state, 1)
	check(state.stock.wood == 2 and state.snapshot().population.free == 2, "Deliver once and become free")
	run(state, 30)
	check(state.stock.wood == 2, "Do not start another trip")

func test_release_order() -> void:
	var state: RefCounted = World.new()
	order(state, "forest", 1)
	run(state, 10)
	order(state, "forest", 2)
	order(state, "forest", 1)
	check(state.villagers[0].site == "forest" and state.villagers[0].cargo == 2, "Keep whoever carries")
	check(state.villagers[1].site == "", "Release the person without cargo")
	state = World.new()
	order(state, "forest", 2)
	order(state, "forest", 1)
	check(state.villagers[0].site == "" and state.villagers[1].site == "forest", "Then release by ID")

func test_blocked_route() -> void:
	var state: RefCounted = World.new()
	order(state, "forest", 1)
	run(state, 10)
	state.walkable.erase(state.depot)
	run(state, 15)
	var snapshot: Dictionary = state.snapshot()
	check(snapshot.villagers[0].waiting == "no_route" and snapshot.sites.forest.assigned == 1, "Keep the order and explain")
	check(state.stock.wood == 0 and snapshot.villagers[0].cargo == 2, "Keep the cargo")
	state.walkable[state.depot] = true
	run(state, 2)
	check(state.stock.wood == 2 and state.snapshot().villagers[0].waiting == "", "Resume and deliver once")

func test_hunger() -> void:
	var state: RefCounted = World.new()
	state.stock.food = 1
	var events := run(state, 60)
	check(state.stock.food == 0 and state.missing_rations == 1, "Never go below zero")
	check(events == [{"type": "day_closed", "day": 1, "eaten": 1, "missing": 1}], "Report missing rations")
	check(state.snapshot().population.free == 2, "Hunger moves nobody")
	order(state, "fruit", 2)
	run(state, 60)
	check(state.stock.food == 18 and state.missing_rations == 0, "Recover by gathering")

func test_describe() -> void:
	var state: RefCounted = World.new()
	var report: Dictionary = Sim.describe(state, "forest")
	check(report.trip_steps == 12 and report.yield == 2 and report.resource == "wood", "Describe the trip")
	check(report.assigned == 0 and report.maximum == 2 and report.next_delivery == -1, "Nobody is coming")
	order(state, "forest", 1)
	for left in range(12, 0, -1):
		check(Sim.describe(state, "forest").next_delivery == left, "Next delivery in %d" % left)
		run(state, 1)
	check(Sim.describe(state, "fruit").maximum == 1, "One person left")
	run(state, 3)
	state.walkable.erase(Vector2i(5, 3))
	run(state, 1)
	report = Sim.describe(state, "forest")
	check(report.waiting == "no_route" and report.next_delivery == -1, "Explain the blocked trip")

func test_conservation() -> void:
	var state: RefCounted = World.new()
	var random := RandomNumberGenerator.new()
	random.seed = 4207
	var delivered := {"food": 0, "wood": 0, "stone": 0}
	var eaten := 0
	for i in 2000:
		if random.randi_range(0, 6) == 0:
			order(state, ["fruit", "forest", "rock"][random.randi_range(0, 2)], random.randi_range(0, 3))
		for event: Dictionary in Sim.advance(state):
			if event.type == "delivered":
				delivered[event.resource] += event.amount
			else:
				eaten += event.eaten
		var snapshot: Dictionary = state.snapshot()
		var people: Dictionary = snapshot.population
		if people.free + people.assigned + people.retiring != 2:
			check(false, "People are conserved")
			return
		for villager: Dictionary in snapshot.villagers:
			if not state.walkable.has(villager.cell):
				check(false, "Nobody leaves the walkable land")
				return
	check(delivered.food > 0 and delivered.wood > 0 and delivered.stone > 0, "Every site was used")
	check(state.stock == {"food": 8 + delivered.food - eaten, "wood": delivered.wood, "stone": delivered.stone},
		"Stock matches deliveries")
