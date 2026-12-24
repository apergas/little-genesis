extends SceneTree

const World := preload("res://simulation/world_state.gd")
const Sim := preload("res://simulation/simulation.gd")
const Build := preload("res://simulation/construction/construction.gd")
const Community := preload("res://simulation/community/community.gd")

var failures := 0
var orders := 0
var Goal: GDScript

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr(message)

func _initialize() -> void:
	if not ResourceLoader.exists("res://simulation/community/goal.gd"):
		printerr("Missing goal")
		quit(1)
		return
	Goal = load("res://simulation/community/goal.gd")
	test_streak()
	test_played()
	print("Goal failures: ", failures)
	quit(int(failures > 0))

func next_id() -> String:
	orders += 1
	return "order-%d" % orders

func assign(state: World, site: String, count: int) -> void:
	check(Sim.assign(state, next_id(), state.revision, site, count).accepted, "Assign %d to %s" % [count, site])

func place(state: World, kind: String, cell: Vector2i) -> String:
	var result := Build.place(state, next_id(), state.revision, kind, cell)
	check(result.accepted, "Place the %s: %s" % [kind, result.reason])
	return result.get("site", "")

func run(state: World, steps: int) -> Array:
	var events := []
	for i in steps:
		events.append_array(Sim.advance(state))
	return events

func reached(events: Array) -> int:
	return events.filter(func(event: Dictionary) -> bool: return event.type == "goal_reached").size()

func test_streak() -> void:
	var state := World.new()
	state.stock.food = 1000
	check(Goal.describe(state) == {"people": 2, "needed_people": 4, "farm": false, "streak": 0, "needed_days": 3, "reached": false}, "Start from nothing")
	run(state, 60)
	check(state.goal_streak == 0, "Two people are not enough")
	state.add_villager()
	state.add_villager()
	run(state, 60)
	check(state.goal_streak == 0, "A farm is needed")
	state.buildings["farm-1"] = {"kind": "farm", "cell": Vector2i(3, 7), "access": Vector2i(3, 6), "housing": 0, "active": false}
	run(state, 120)
	check(state.goal_streak == 2 and not state.goal_reached, "Count the closes in a row")
	state.stock.food = 3
	run(state, 60)
	check(state.goal_streak == 0, "A hungry day starts again")
	state.stock.food = 1000
	check(reached(run(state, 179)) == 0 and not state.goal_reached, "Not before the third close")
	check(reached(run(state, 1)) == 1 and state.goal_reached, "Reach it on the third close")
	check(reached(run(state, 240)) == 0, "Announce it once")
	state.stock.food = 0
	run(state, 60)
	check(state.goal_reached and Goal.describe(state).streak == 3, "An achieved goal is not lost")

## The whole first game with human orders only.
func test_played() -> void:
	var state := World.new()
	assign(state, "fruit", 1)
	assign(state, "forest", 1)
	run(state, 24)
	assign(state, "forest", 0)
	assign(state, place(state, "shelter", Vector2i(5, 7)), 1)
	run(state, 14)
	check(state.housing() == 4, "Shelter ready")
	assign(state, "forest", 1)
	run(state, 24)
	for i in 2:
		check(Community.invite(state, next_id(), state.revision).accepted, "Invite person %d: %s" % [i + 3, Community.describe(state)])
	assign(state, "fruit", 2)
	assign(state, "rock", 1)
	run(state, 24)
	assign(state, "rock", 0)
	var farm := place(state, "farm", Vector2i(3, 7))
	run(state, 6)
	assign(state, farm, 1)
	run(state, 30)
	assign(state, farm, 1)
	var steps := 0
	while not state.goal_reached and steps < 600:
		run(state, 1)
		steps += 1
	check(state.goal_reached, "Reach the goal")
	print("Goal reached at step ", state.step, ", day ", state.step / 60, " with ", state.stock)
