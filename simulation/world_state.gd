extends RefCounted
## State of one game. Only GameSession may hand it to the simulation for changes.

const INITIAL_FOOD := 8
## Food that each person eats when the day closes.
const DAILY_RATIONS := 2
const FOUNDERS := 2
const MAX_PEOPLE := 10
## Closes in a row that complete the first goal.
const GOAL_DAYS := 3
## Tiles of the map with something to gather.
const TILES := {"fruit": "B", "forest": "T", "rock": "R"}
## Buildings that work the resource next to them, and share its places with whoever gathers there directly.
const SOURCES := {"sawmill": "forest", "quarry": "rock"}
const SHARED_PLACES := 2
const NO_CELL := Vector2i(-1, -1)
## . grass, F fertile land, H hearth, ~ water, B berries, T forest, R rock.
## Only grass, fertile land and hearth can be walked.
const MAP: Array[String] = [
	"~~~~~~~~~~~~",
	"~~~.TTTT~~~~",
	"~~..TTTT..~~",
	"~..........~",
	"~..........~",
	"~.B..H..R..~",
	"~.B.....R..~",
	"~.FF.......~",
	"~~FF.......~",
	"~~FF......~~",
	"~~~~....~~~~",
	"~~~~~~~~~~~~",
]

class Villager extends RefCounted:
	var id: int
	var cell: Vector2i
	## Destination of the current order. Empty when free.
	var site := ""
	var work_done := 0
	var cargo := 0
	var resource := ""
	## Delivers the current cargo and then becomes free.
	var retiring := false
	var waiting := ""
	## Conditions of the current trip, fixed when it starts. No work steps means that it has not started.
	var trip_work := 0
	var trip_yield := 0
	## Step in which the trip left the hearth, or -1 when it started elsewhere and says nothing of its length.
	var trip_start := -1

	func end_trip() -> void:
		trip_work = 0
		trip_yield = 0
		trip_start = -1

	func release() -> void:
		end_trip()
		site = ""
		work_done = 0
		retiring = false
		waiting = ""

var step := 0
var revision := 0
var missing_rations := 0
## Days in a row that met the first goal.
var goal_streak := 0
var goal_reached := false
var depot := Vector2i.ZERO
var walkable: Dictionary[Vector2i, bool] = {}
## Land for farms, also under the ones already built.
var fertile: Dictionary[Vector2i, bool] = {}
var stock: Dictionary[String, int] = {"food": INITIAL_FOOD, "wood": 0, "stone": 0}
## Access is the walkable cell where people work, next to the resource or the plot.
## A building work adds its kind, cell, reserved cost and progress. A farm adds its kind and cell.
var sites: Dictionary[String, Dictionary] = {
	"fruit": {"access": Vector2i(3, 5), "capacity": 2, "resource": "food", "yield": 1},
	"forest": {"access": Vector2i(5, 3), "capacity": 2, "resource": "wood", "yield": 2},
	"rock": {"access": Vector2i(7, 5), "capacity": 1, "resource": "stone", "yield": 1},
}
## Finished buildings. They count from the step after the last work.
var buildings: Dictionary[String, Dictionary] = {}
var placed := 0
## Finished upgrades, in order.
var upgrades: Array[String] = []
## Upgrade in preparation with its reserved cost and progress. Empty without one.
var research := {}
## Last measured trip of each job, and the one before it changed.
var records: Dictionary[String, Dictionary] = {}
var villagers: Array[Villager] = []
## Accepted orders by ID, so that a retry returns its first result.
var processed_orders: Dictionary[String, Dictionary] = {}

func _init() -> void:
	for y in MAP.size():
		for x in MAP[y].length():
			var tile := MAP[y][x]
			if tile == "F":
				fertile[Vector2i(x, y)] = true
			if tile in [".", "F", "H"]:
				walkable[Vector2i(x, y)] = true
			if tile == "H":
				depot = Vector2i(x, y)
	for i in FOUNDERS:
		add_villager()

func add_villager() -> Villager:
	var villager := Villager.new()
	villager.id = villagers.size() + 1
	villager.cell = depot
	villagers.append(villager)
	return villager

func near_water(cell: Vector2i) -> bool:
	return near(cell, "~")

func near(cell: Vector2i, tile: String) -> bool:
	for offset: Vector2i in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
		var next := cell + offset
		if next.y >= 0 and next.y < MAP.size() and next.x >= 0 and next.x < MAP[next.y].length() and MAP[next.y][next.x] == tile:
			return true
	return false

func is_work(site_id: String) -> bool:
	return sites.has(site_id) and sites[site_id].has("total")

## Site of the workshop once it is open, or empty.
func workshop() -> String:
	for site_id in sites:
		if sites[site_id].get("kind", "") == "workshop" and not is_work(site_id):
			return site_id
	return ""

## Places to live in the hearth and in active buildings.
func housing() -> int:
	var places := FOUNDERS
	for building_id in buildings:
		if buildings[building_id].active:
			places += buildings[building_id].housing
	return places

## Food for one day of the whole community.
func daily_food() -> int:
	return villagers.size() * DAILY_RATIONS

func free_people() -> int:
	return villagers.filter(func(villager: Villager) -> bool: return villager.site.is_empty()).size()

## People who hold a place. Whoever is retiring has already left it.
func assigned_to(site_id: String) -> Array[Villager]:
	return villagers.filter(func(villager: Villager) -> bool:
		return villager.site == site_id and not villager.retiring)

## Resource of the map that a job uses, or empty for farms and works.
func source_of(site_id: String) -> String:
	if is_work(site_id):
		return ""
	var kind: String = sites[site_id].get("kind", site_id)
	return SOURCES.get(kind, kind if SOURCES.values().has(kind) else "")

## The other jobs on the same resource.
func partners(site_id: String) -> Array[String]:
	var found: Array[String] = []
	var source := source_of(site_id)
	for other in sites:
		if not source.is_empty() and other != site_id and source_of(other) == source:
			found.append(other)
	return found

## Places left for a job once the people on the same resource are counted.
func places(site_id: String) -> int:
	# Without a chosen upgrade there is nothing to do at the workshop.
	if research.is_empty() and site_id == workshop():
		return 0
	var others := 0
	for other in partners(site_id):
		others += assigned_to(other).size()
	return sites[site_id].capacity if partners(site_id).is_empty() else mini(sites[site_id].capacity, SHARED_PLACES - others)

## Plain copy for views and tests. Changing it never changes the game.
func snapshot() -> Dictionary:
	var people: Array[Dictionary] = []
	var population := {"free": 0, "assigned": 0, "retiring": 0}
	for villager in villagers:
		var status := "free" if villager.site.is_empty() else ("retiring" if villager.retiring else "assigned")
		population[status] += 1
		people.append({
			"id": villager.id, "cell": villager.cell, "site": villager.site, "status": status,
			"work_done": villager.work_done, "cargo": villager.cargo, "resource": villager.resource,
			"waiting": villager.waiting,
			"kind": sites[villager.site].get("kind", villager.site) if not villager.site.is_empty() else "",
			"building": is_work(villager.site),
			"plot": sites[villager.site].get("cell", NO_CELL) if not villager.site.is_empty() else NO_CELL,
		})
	var jobs := {}
	var reserved := {}
	for site_id in sites:
		jobs[site_id] = sites[site_id].duplicate(true)
		jobs[site_id]["source"] = source_of(site_id)
		jobs[site_id]["assigned"] = assigned_to(site_id).size()
		if is_work(site_id):
			for resource: String in sites[site_id].cost:
				reserved[resource] = reserved.get(resource, 0) + sites[site_id].cost[resource]
	for resource: String in research.get("cost", {}):
		reserved[resource] = reserved.get(resource, 0) + research.cost[resource]
	return {
		"upgrades": upgrades.duplicate(), "research": research.duplicate(true), "records": records.duplicate(true),
		"step": step, "revision": revision, "missing_rations": missing_rations,
		"goal_streak": goal_streak, "goal_reached": goal_reached, "goal_days": GOAL_DAYS, "depot": depot,
		"stock": stock.duplicate(), "daily_food": daily_food(), "reserved": reserved, "buildings": buildings.duplicate(true),
		"population": population, "housing": housing(), "sites": jobs, "villagers": people,
	}
