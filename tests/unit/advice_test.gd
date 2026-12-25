extends SceneTree
## The advice has to lead a new player to the first goal and never act by itself.

const World := preload("res://simulation/world_state.gd")
const Sim := preload("res://simulation/simulation.gd")
const Build := preload("res://simulation/construction/construction.gd")
const Research := preload("res://simulation/research/research.gd")
const Community := preload("res://simulation/community/community.gd")
const PLOTS := {"shelter": Vector2i(5, 7), "farm": Vector2i(3, 7), "workshop": Vector2i(6, 7)}

var failures := 0
var orders := 0
## Upgrade that the obedient player likes.
var favourite := "axe"
var Advice: GDScript

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr(message)

func _initialize() -> void:
	if not ResourceLoader.exists("res://simulation/community/advice.gd"):
		printerr("Missing advice")
		quit(1)
		return
	Advice = load("res://simulation/community/advice.gd")
	test_opening()
	test_no_effect()
	test_followed()
	test_other_starts()
	test_hunger()
	test_first_upgrade()
	test_upgrade_starts()
	test_end()
	print("Advice failures: ", failures)
	quit(int(failures > 0))

func next_id() -> String:
	orders += 1
	return "order-%d" % orders

func assign(state: World, site: String, count: int) -> void:
	var result := Sim.assign(state, next_id(), state.revision, site, count)
	check(result.accepted, "Assign %d to %s: %s" % [count, site, result.reason])

func run(state: World, steps: int) -> void:
	for i in steps:
		Sim.advance(state)

## Does what the advice says, as an obedient player. False when there is only waiting.
func obey(state: World) -> bool:
	var advice: Dictionary = Advice.describe(state)
	match advice.get("id", ""):
		"send": assign(state, advice.site, state.assigned_to(advice.site).size() + 1)
		"release": assign(state, advice.site, state.assigned_to(advice.site).size() - 1)
		"build":
			var plots := Build.plots(state, advice.kind)
			var plot: Vector2i = PLOTS[advice.kind] if PLOTS[advice.kind] in plots else plots[0]
			var result := Build.place(state, next_id(), state.revision, advice.kind, plot)
			check(result.accepted or result.reason == "occupied", "Build the %s: %s" % [advice.kind, result.reason])
			return result.accepted
		"invite":
			check(Community.invite(state, next_id(), state.revision).accepted, "Invite when advised")
		"choose":
			var result: Dictionary = Research.start(state, next_id(), state.revision, favourite)
			check(result.accepted or favourite == "irrigation", "Choose when advised")
			return result.accepted
		_: return false
	return true

func reached_goal(state: World) -> bool:
	return state.goal_reached

func has_upgrade(state: World) -> bool:
	return not state.upgrades.is_empty()

## Steps until the goal or another end, or -1.
func follow(state: World, limit := 900, finished := reached_goal) -> int:
	while state.step < limit and not finished.call(state):
		var actions := 0
		while obey(state):
			actions += 1
			if actions > 10:
				check(false, "Advice goes round in circles at step %d: %s" % [state.step, Advice.describe(state)])
				return -1
		run(state, 1)
	return state.step if finished.call(state) else -1

func test_opening() -> void:
	var state := World.new()
	check(Advice.describe(state) == {"id": "send", "site": "fruit", "kind": "fruit", "hungry": false}, "Start at the berries")
	assign(state, "fruit", 1)
	check(Advice.describe(state).id == "start", "Then start the clock")
	run(state, 1)
	check(Advice.describe(state).get("site", "") == "forest", "Then the forest")
	assign(state, "forest", 1)
	check(Advice.describe(state) == {"id": "wait_goods", "kind": "shelter", "resource": "wood", "have": 0, "need": 4}, "Then wait for the wood")

func test_no_effect() -> void:
	var state := World.new()
	assign(state, "fruit", 1)
	run(state, 5)
	var before := state.snapshot()
	Advice.describe(state)
	check(state.snapshot() == before, "Reading the advice changes nothing")

func test_followed() -> void:
	var state := World.new()
	var steps := follow(state)
	check(steps > 0 and steps <= 480, "Reach the goal by following the advice: %d" % steps)
	check(state.missing_rations == 0, "Nobody goes hungry on the way")
	print("Goal reached with advice at step ", steps)

## A player who ignored the advice at first still gets there.
func test_other_starts() -> void:
	for start: Array in [["forest", 2], ["fruit", 2], ["rock", 1]]:
		for wait: int in [30, 90, 200]:
			var state := World.new()
			assign(state, start[0], start[1])
			run(state, wait)
			var steps := follow(state, 1500)
			check(steps > 0, "Reach the goal after %d steps at %s" % [wait, start[0]])

func test_hunger() -> void:
	var state := World.new()
	state.add_villager()
	state.add_villager()
	assign(state, "fruit", 1)
	assign(state, "forest", 2)
	assign(state, "rock", 1)
	state.stock.food = 0
	run(state, 60)
	var advice: Dictionary = Advice.describe(state)
	check(state.missing_rations > 0 and advice.id == "release" and advice.site != "fruit" and advice.hungry, "Take somebody to the food")

## From the goal, the same obedient player gets a workshop and the upgrade that they choose.
func test_first_upgrade() -> void:
	for wanted: String in ["axe", "irrigation"]:
		favourite = wanted
		var state := World.new()
		var goal := follow(state)
		check(not Advice.describe(state).is_empty(), "Go on after the goal")
		var steps := follow(state, goal + 600, has_upgrade)
		check(steps > 0 and state.upgrades == ([wanted] as Array[String]), "Get the %s by following the advice" % wanted)
		check(state.missing_rations == 0, "Nobody goes hungry for the %s" % wanted)
		check(Advice.describe(state).is_empty(), "Then leave the player alone")
		print("First upgrade, ", wanted, ", at step ", steps, ", ", steps - goal, " after the goal")
	favourite = "axe"

## Any job, stock or building after the goal has to lead there too, without going hungry in circles.
func test_upgrade_starts() -> void:
	var starts := [{"fruit": 2, "farm-1": 1}, {"forest": 2, "rock": 1}, {"farm-1": 1, "rock": 1}, {"fruit": 1}, {}, {"fruit": 2, "forest": 2}]
	for start: Dictionary in starts:
		for food: int in [0, 8, 200]:
			var state := World.new()
			state.stock.wood = 10
			state.stock.stone = 4
			state.add_villager()
			state.add_villager()
			for kind: String in ["farm", "shelter"]:
				check(Build.place(state, next_id(), state.revision, kind, PLOTS[kind]).accepted, "Place the %s" % kind)
				for site: String in state.buildings:
					if state.is_work(site):
						assign(state, site, 1)
				run(state, 60)
			for site: String in start:
				assign(state, site, start[site])
			state.goal_reached = true
			state.stock.food = food
			run(state, 20)
			check(follow(state, 1500, has_upgrade) > 0, "Get an upgrade from %s with %d of food: %s" % [start, food, Advice.describe(state)])

func test_end() -> void:
	var state := World.new()
	state.goal_reached = true
	state.upgrades.append("axe")
	for i in 200:
		run(state, 1)
		check(Advice.describe(state).is_empty(), "No advice after the first upgrade")
