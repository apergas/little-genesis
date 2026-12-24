extends SceneTree
## Workshop and upgrades: LG-40 to LG-42.

const World := preload("res://simulation/world_state.gd")
const Sim := preload("res://simulation/simulation.gd")
const Build := preload("res://simulation/construction/construction.gd")
const Advice := preload("res://simulation/community/advice.gd")

var failures := 0
var orders := 0
var Research: GDScript

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr(message)

func _initialize() -> void:
	if not ResourceLoader.exists("res://simulation/research/research.gd"):
		printerr("Missing research")
		quit(1)
		return
	Research = load("res://simulation/research/research.gd")
	test_workshop()
	test_choice()
	test_needs_choice_and_worker()
	test_axe()
	test_irrigation()
	test_saddlebags()
	test_cancel()
	test_advice()
	print("Research failures: ", failures)
	quit(int(failures > 0))

func next_id() -> String:
	orders += 1
	return "order-%d" % orders

func assign(state: World, site: String, count: int) -> Dictionary:
	return Sim.assign(state, next_id(), state.revision, site, count)

func start(state: World, id: String) -> Dictionary:
	return Research.start(state, next_id(), state.revision, id)

func run(state: World, steps: int) -> Array:
	var events := []
	for i in steps:
		events.append_array(Sim.advance(state))
	return events

func build(state: World, kind: String, cell: Vector2i) -> String:
	var site: String = Build.place(state, next_id(), state.revision, kind, cell).site
	assign(state, site, 1)
	run(state, Sim.describe(state, site).remaining + 1)
	return site

func rich(workshop := true) -> World:
	var state := World.new()
	state.add_villager()
	state.add_villager()
	state.stock = {"food": 900, "wood": 90, "stone": 60} as Dictionary[String, int]
	if workshop:
		build(state, "workshop", Vector2i(6, 7))
	return state

func finish(state: World, id: String) -> void:
	check(start(state, id).accepted, "Start " + id)
	assign(state, state.workshop(), 1)
	run(state, Sim.describe(state, state.workshop()).remaining)
	check(state.upgrades.has(id) and state.research.is_empty(), "Finish " + id)

func deliveries(events: Array) -> Array:
	return events.filter(func(event: Dictionary) -> bool: return event.type == "delivered")

func test_workshop() -> void:
	var state := rich(false)
	check(start(state, "axe").reason == "no_workshop", "Upgrades need a workshop")
	var site := build(state, "workshop", Vector2i(6, 7))
	check(state.workshop() == site and state.stock.wood == 84 and state.stock.stone == 56, "Open the workshop for its cost")
	check(Build.preview(state, "workshop", Vector2i(5, 7)).reason == "one_workshop", "One is enough")
	check(assign(state, site, 1).reason == "no_research" and Sim.describe(state, site).maximum == 0, "Nothing to do without a choice")

func test_choice() -> void:
	var state := rich()
	var before := state.snapshot()
	var catalogue: Dictionary = Research.describe(state)
	check(state.snapshot() == before, "Looking changes nothing")
	check(catalogue.upgrades.axe.reason == "" and catalogue.upgrades.irrigation.reason == "", "Two alternatives")
	check(catalogue.upgrades.saddlebags.reason == "needs_axe", "One needs another")
	check(catalogue.upgrades.axe.changes == [{"kind": "forest", "resource": "wood",
		"before": {"work": 8, "steps": 12, "amount": 2}, "after": {"work": 6, "steps": 10, "amount": 2}}], "Forecast the axe: %s" % [catalogue.upgrades.axe.changes])
	check(catalogue.upgrades.irrigation.changes.is_empty(), "Say when nothing would change")
	check(start(state, "wheel").reason == "unknown_upgrade" and start(state, "saddlebags").reason == "needs_axe", "Refuse what cannot be chosen")
	var wood := state.stock.wood
	var order := next_id()
	var revision := state.revision
	var first: Dictionary = Research.start(state, order, revision, "axe")
	check(first.accepted and Research.start(state, order, revision, "axe") == first, "A repeated order gets its first answer")
	check(state.stock.wood == wood - 8 and state.snapshot().reserved == {"wood": 8, "stone": 2}, "Reserve once")
	check(start(state, "irrigation").reason == "researching" and start(state, "axe").reason == "researching", "One at a time")
	state.stock.wood = 0
	state.research = {}
	check(start(state, "irrigation").reason == "not_enough_materials", "Explain missing materials")

func test_needs_choice_and_worker() -> void:
	var state := rich()
	start(state, "axe")
	run(state, 100)
	check(state.research.done == 0 and state.upgrades.is_empty(), "No progress without a worker")
	assign(state, state.workshop(), 1)
	run(state, 10)
	var done: int = state.research.done
	assign(state, state.workshop(), 0)
	run(state, 30)
	check(done > 0 and state.research.done == done and state.free_people() == 4, "Taking the person away keeps the progress")
	assign(state, state.workshop(), 1)
	var events := run(state, Sim.describe(state, state.workshop()).remaining)
	check(events.any(func(event: Dictionary) -> bool: return event == {"type": "researched", "upgrade": "axe"}), "Announce it in the shown time")
	check(state.free_people() == 4 and start(state, "axe").reason == "researched", "Free the person and never pay twice")
	run(state, 50)
	check(state.upgrades == (["axe"] as Array[String]), "Count it once")

func test_axe() -> void:
	var state := rich()
	var farm := build(state, "farm", Vector2i(3, 7))
	var crop: Dictionary = Sim.describe(state, farm)
	assign(state, "forest", 1)
	run(state, Sim.describe(state, "forest").next_delivery)
	check(state.records.is_empty(), "Do not measure a trip that starts away from the hearth")
	run(state, 12)
	check(state.records.forest == {"steps": 12, "amount": 2, "old_steps": 0, "old_amount": 0}, "Measure the basic trip: %s" % [state.records])
	run(state, 3)
	# The upgrade arrives in the middle of a trip.
	state.upgrades.append("axe")
	check(Sim.describe(state, "forest").next_delivery == 9 and Sim.describe(state, "forest").trip_steps == 10, "Forecast this trip and the next ones")
	check(deliveries(run(state, 8)).is_empty() and deliveries(run(state, 1)).size() == 1, "A trip already started keeps its 12 steps")
	check(deliveries(run(state, 9)).is_empty() and deliveries(run(state, 1)).size() == 1, "The next one takes 10")
	check(state.records.forest == {"steps": 10, "amount": 2, "old_steps": 12, "old_amount": 2}, "Compare both measures")
	check(Sim.describe(state, farm) == crop, "The farm does not change")
	check(Sim.describe(state, "rock").trip_steps == 12, "Nor the rock")
	var sawmill := build(state, "sawmill", Vector2i(4, 3))
	check(Sim.describe(state, sawmill).trip_steps == 10 and Sim.describe(state, sawmill).yield == 3, "The sawmill uses it too")

func test_irrigation() -> void:
	var state := rich()
	var inland := build(state, "farm", Vector2i(3, 7))
	var coast := build(state, "farm", Vector2i(2, 8))
	check(Research.describe(state).upgrades.irrigation.changes.size() == 1, "Only the farm away from the water")
	finish(state, "irrigation")
	check(Sim.describe(state, inland).yield == 4 and Sim.describe(state, coast).yield == 4, "Both farms give the same")
	check(Build.preview(state, "farm", Vector2i(3, 8)).yield == 4, "Forecast new farms with it")
	assign(state, inland, 1)
	var food := state.stock.food
	run(state, Sim.describe(state, inland).next_delivery)
	check(state.stock.food == food + 4, "Bring one more")

func test_saddlebags() -> void:
	var state := rich()
	var near := build(state, "farm", Vector2i(3, 7))
	var far := build(state, "farm", Vector2i(2, 8))
	finish(state, "axe")
	finish(state, "saddlebags")
	check(Sim.describe(state, far).yield == 5 and Sim.describe(state, near).yield == 3, "One more on long ways only")
	check(Sim.describe(state, "forest").yield == 2, "The forest is close")

func test_cancel() -> void:
	var state := rich()
	var stock := state.stock.duplicate()
	start(state, "irrigation")
	check(Research.cancel(state, next_id(), state.revision, {"wood": 10, "stone": 4}).accepted and state.stock == stock, "Everything back before the work")
	check(Research.cancel(state, next_id(), state.revision, {}).reason == "no_research", "Cancel once")
	start(state, "irrigation")
	assign(state, state.workshop(), 1)
	while state.research.done < 5:
		run(state, 1)
	check(Research.cancel(state, next_id(), state.revision, {"wood": 10, "stone": 4}).reason == "refund_changed", "Confirm the shown refund")
	check(Research.cancel(state, next_id(), state.revision, {"wood": 7, "stone": 3}).accepted, "Return the unused part")
	check(state.stock.wood == stock.wood - 3 and state.free_people() == 4 and state.upgrades.is_empty(), "Free the person")
	check(start(state, "irrigation").accepted, "It can be chosen again")

func test_advice() -> void:
	var state := rich()
	start(state, "axe")
	state.research.total = 500
	assign(state, state.workshop(), 1)
	assign(state, "fruit", 1)
	assign(state, "forest", 2)
	state.stock.food = 0
	run(state, 60)
	var advice := Advice.describe(state)
	check(advice.id == "release" and advice.hungry, "Hunger goes first: %s" % advice)
