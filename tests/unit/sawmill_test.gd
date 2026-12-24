extends SceneTree
## Sawmill and quarry: where they go, what they give and the places they share.

const World := preload("res://simulation/world_state.gd")
const Sim := preload("res://simulation/simulation.gd")
const Build := preload("res://simulation/construction/construction.gd")
const Advice := preload("res://simulation/community/advice.gd")
const Routes := preload("res://simulation/routes/routes.gd")
const PLOTS := {"sawmill": Vector2i(4, 3), "quarry": Vector2i(7, 6)}

var failures := 0
var orders := 0

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr(message)

func _initialize() -> void:
	if not Build.BUILDINGS.has("quarry"):
		printerr("Missing quarry")
		quit(1)
		return
	test_plots()
	test_build_and_work("sawmill", "forest", "wood", {"wood": 6, "stone": 2}, 3, 2)
	test_build_and_work("quarry", "rock", "stone", {"wood": 4, "stone": 3}, 2, 1)
	test_always_room()
	test_advice()
	print("Sawmill failures: ", failures)
	quit(int(failures > 0))

func next_id() -> String:
	orders += 1
	return "order-%d" % orders

func assign(state: World, site: String, count: int) -> Dictionary:
	return Sim.assign(state, next_id(), state.revision, site, count)

func place(state: World, kind: String, cell: Vector2i) -> Dictionary:
	return Build.place(state, next_id(), state.revision, kind, cell)

func run(state: World, steps: int) -> Array:
	var events := []
	for i in steps:
		events.append_array(Sim.advance(state))
	return events

func rich(people := 4) -> World:
	var state := World.new()
	while state.villagers.size() < people:
		state.add_villager()
	state.stock = {"food": 500, "wood": 60, "stone": 30} as Dictionary[String, int]
	return state

func build(state: World, kind: String) -> String:
	var site: String = place(state, kind, PLOTS[kind]).site
	assign(state, site, 1)
	run(state, Sim.describe(state, site).remaining + 1)
	check(state.sites.has(site) and not state.is_work(site), "Open the %s" % kind)
	return site

func test_plots() -> void:
	var state := rich()
	check(place(state, "sawmill", Vector2i(5, 7)).reason == "needs_forest", "The sawmill goes by the forest")
	check(place(state, "quarry", Vector2i(5, 7)).reason == "needs_rock", "The quarry goes by the rock")
	check(place(state, "sawmill", Vector2i(5, 3)).reason == "needed_access", "Keep the way to the forest")
	check(place(state, "quarry", Vector2i(3, 7)).reason == "fertile_land", "Keep the fertile land")
	for kind: String in PLOTS:
		var plots := Build.plots(state, kind)
		check(plots.size() >= 4 and PLOTS[kind] in plots, "Offer several plots for the %s: %s" % [kind, plots])
		check(plots.all(func(cell: Vector2i) -> bool: return state.near(cell, World.TILES[World.SOURCES[kind]])), "All by the resource")
	var plan := Build.preview(state, "sawmill", PLOTS.sawmill)
	check(plan.resource == "wood" and plan.yield == 3 and plan.trip_steps == 12, "Forecast the sawmill")

func test_build_and_work(kind: String, source: String, resource: String, cost: Dictionary, yields: int, direct: int) -> void:
	var state := rich()
	var before := state.stock.duplicate()
	check(assign(state, source, direct + 1).reason == "over_capacity", "Direct places at the %s" % source)
	var site := build(state, kind)
	for good: String in cost:
		check(state.stock[good] == before[good] - cost[good], "The %s costs %d of %s" % [kind, cost[good], good])
	check(Build.preview(state, kind, PLOTS[kind]).reason == "already_built" and Build.plots(state, kind).is_empty(), "Only one %s" % kind)
	check(state.free_people() == 4, "Nobody works there without an order")

	assign(state, source, 1)
	check(Sim.describe(state, site).maximum == 1 and Sim.describe(state, site).partner == source and Sim.describe(state, site).partner_assigned == 1, "Tell who shares the places")
	check(assign(state, site, 2).reason == "shared_places", "Two people at most on the %s" % source)
	check(assign(state, site, 1).accepted and assign(state, source, direct + int(direct == 1)).accepted == false, "Neither side takes a third person")
	assign(state, source, 0)
	check(assign(state, site, 2).accepted, "Both places at the %s" % kind)
	check(assign(state, source, 1).reason == "shared_places", "No place left for gathering directly")

	assign(state, site, 0)
	run(state, 30)
	assign(state, site, 1)
	var report := Sim.describe(state, site)
	var deliveries := run(state, report.next_delivery).filter(func(event: Dictionary) -> bool: return event.type == "delivered")
	check(deliveries.size() == 1 and deliveries[0].amount == yields and deliveries[0].resource == resource, "Deliver %d of %s" % [yields, resource])
	check(report.trip_steps == 12, "Same trip as gathering directly")

## Buildings cannot be removed, so no set of homes may take the last plot.
func test_always_room() -> void:
	for kind: String in PLOTS:
		var cells := Build.plots(rich(), kind)
		for skip in cells.size():
			var state := rich()
			for i in cells.size():
				place(state, "shelter", cells[(skip + i) % cells.size()])
			check(not Build.plots(state, kind).is_empty(), "Room for the %s after the homes from %d" % [kind, skip])

## The suggestions still work for somebody who builds these first.
func test_advice() -> void:
	var state := rich()
	var sawmill := build(state, "sawmill")
	state.stock.wood = 0
	assign(state, "fruit", 1)
	var advice := Advice.describe(state)
	check(advice.id == "send" and advice.site == sawmill and advice.kind == "sawmill", "Send people to the sawmill: %s" % advice)
	assign(state, sawmill, 1)
	check(Advice.describe(state).id == "wait_goods", "The sawmill already brings the wood")
	state.stock.wood = 4
	assign(state, sawmill, 2)
	assign(state, "rock", 1)
	var site: String = place(state, "shelter", Vector2i(5, 7)).site
	advice = Advice.describe(state)
	check(advice.id == "release" and advice.target == "shelter" and state.sites.has(site), "Take somebody for the work: %s" % advice)
