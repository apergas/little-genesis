extends RefCounted
## State of one game. Only GameSession may hand it to the simulation for changes.

const INITIAL_FOOD := 8
const FOUNDERS := 2
## . grass, H hearth, ~ water, B berries, T forest, R rock. Only grass and hearth can be walked.
const MAP: Array[String] = [
	"~~~~~~~~~~~~",
	"~~~.TTTT~~~~",
	"~~..TTTT..~~",
	"~..........~",
	"~..........~",
	"~.B..H..R..~",
	"~.B.....R..~",
	"~..........~",
	"~~.........~",
	"~~........~~",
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

	func release() -> void:
		site = ""
		work_done = 0
		retiring = false
		waiting = ""

var step := 0
var revision := 0
var missing_rations := 0
var depot := Vector2i.ZERO
var walkable: Dictionary[Vector2i, bool] = {}
var stock: Dictionary[String, int] = {"food": INITIAL_FOOD, "wood": 0, "stone": 0}
## Access is the walkable cell where people work, next to the resource.
var sites: Dictionary[String, Dictionary] = {
	"fruit": {"access": Vector2i(3, 5), "capacity": 2, "resource": "food", "yield": 2},
	"forest": {"access": Vector2i(5, 3), "capacity": 2, "resource": "wood", "yield": 2},
	"rock": {"access": Vector2i(7, 5), "capacity": 1, "resource": "stone", "yield": 1},
}
var villagers: Array[Villager] = []
## Accepted orders by ID, so that a retry returns its first result.
var processed_orders: Dictionary[String, Dictionary] = {}

func _init() -> void:
	for y in MAP.size():
		for x in MAP[y].length():
			var tile := MAP[y][x]
			if tile == "." or tile == "H":
				walkable[Vector2i(x, y)] = true
			if tile == "H":
				depot = Vector2i(x, y)
	for i in FOUNDERS:
		var villager := Villager.new()
		villager.id = i + 1
		villager.cell = depot
		villagers.append(villager)

func free_people() -> int:
	return villagers.filter(func(villager: Villager) -> bool: return villager.site.is_empty()).size()

## People who hold a place. Whoever is retiring has already left it.
func assigned_to(site_id: String) -> Array[Villager]:
	return villagers.filter(func(villager: Villager) -> bool:
		return villager.site == site_id and not villager.retiring)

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
		})
	var places := {}
	for site_id in sites:
		places[site_id] = sites[site_id].duplicate()
		places[site_id]["assigned"] = assigned_to(site_id).size()
	return {
		"step": step, "revision": revision, "missing_rations": missing_rations, "depot": depot,
		"stock": stock.duplicate(), "population": population, "sites": places, "villagers": people,
	}
