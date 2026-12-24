extends RefCounted
## Upgrades of the workshop. The player chooses one, its cost is reserved and one person prepares it.

const WorldState := preload("res://simulation/world_state.gd")
const Orders := preload("res://simulation/orders/orders.gd")
const Routes := preload("res://simulation/routes/routes.gd")
const Construction := preload("res://simulation/construction/construction.gd")
const Effects := preload("res://simulation/research/effects.gd")

const UPGRADES := {
	"axe": {"cost": {"wood": 8, "stone": 2}, "steps": 20, "needs": ""},
	"irrigation": {"cost": {"wood": 10, "stone": 4}, "steps": 20, "needs": ""},
	"saddlebags": {"cost": {"wood": 16, "stone": 4}, "steps": 30, "needs": "axe"},
}

## Everything the player needs to compare the upgrades before choosing.
static func describe(state: WorldState) -> Dictionary:
	var found := {}
	for id: String in UPGRADES:
		var rules: Dictionary = UPGRADES[id]
		found[id] = {"cost": rules.cost.duplicate(), "steps": rules.steps, "needs": rules.needs,
			"reason": _problem(state, id), "changes": _changes(state, id)}
	return {"workshop": state.workshop(), "active": state.research.get("upgrade", ""), "upgrades": found}

static func start(state: WorldState, order_id: String, revision: int, id: String) -> Dictionary:
	var content := ["research", id]
	var answer := Orders.check(state, order_id, revision, content)
	if not answer.is_empty():
		return answer
	var reason := _problem(state, id)
	if not reason.is_empty():
		return Orders.reject(state, reason)
	var cost: Dictionary = UPGRADES[id].cost.duplicate()
	for resource: String in cost:
		state.stock[resource] -= cost[resource]
	state.research = {"upgrade": id, "cost": cost, "done": 0, "total": UPGRADES[id].steps}
	return Orders.accept(state, order_id, content, {"site": state.workshop()})

## Same refund as a building work. The player confirms the amount on screen.
static func cancel(state: WorldState, order_id: String, revision: int, expected: Dictionary) -> Dictionary:
	var content := ["cancel_research", expected]
	var answer := Orders.check(state, order_id, revision, content)
	if not answer.is_empty():
		return answer
	if state.research.is_empty():
		return Orders.reject(state, "no_research")
	var returned := Construction.refund(state.research)
	if returned != expected:
		return Orders.reject(state, "refund_changed", {"refund": returned})
	for resource: String in returned:
		state.stock[resource] += returned[resource]
	_finish(state)
	return Orders.accept(state, order_id, content, {"refund": returned})

## One step of work at the workshop.
static func work(state: WorldState, events: Array[Dictionary]) -> void:
	state.research.done += 1
	if state.research.done >= state.research.total:
		var id: String = state.research.upgrade
		state.upgrades.append(id)
		_finish(state)
		events.append({"type": "researched", "upgrade": id})

static func _finish(state: WorldState) -> void:
	state.research = {}
	for villager in state.villagers:
		if villager.site == state.workshop():
			villager.release()

static func _problem(state: WorldState, id: String) -> String:
	if not UPGRADES.has(id):
		return "unknown_upgrade"
	if state.upgrades.has(id):
		return "researched"
	if state.workshop().is_empty():
		return "no_workshop"
	if not state.research.is_empty():
		return "researching"
	if not UPGRADES[id].needs.is_empty() and not state.upgrades.has(UPGRADES[id].needs):
		return "needs_" + UPGRADES[id].needs
	for resource: String in UPGRADES[id].cost:
		if state.stock[resource] < UPGRADES[id].cost[resource]:
			return "not_enough_materials"
	return ""

## Trips of the current jobs that would change, with their values before and after.
static func _changes(state: WorldState, id: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var with_it := state.upgrades.duplicate()
	var without: Array[String] = state.upgrades.duplicate()
	without.erase(id)
	if not with_it.has(id):
		with_it.append(id)
	for site_id in state.sites:
		var site := state.sites[site_id]
		if state.is_work(site_id) or site.resource.is_empty():
			continue
		var before := trip(state, site_id, without)
		var after := trip(state, site_id, with_it)
		if before != after and before.steps > 0:
			var change := {"kind": site.get("kind", site_id), "resource": site.resource, "before": before, "after": after}
			if not found.has(change):
				found.append(change)
	return found

## Length and load of one trip from the hearth with some upgrades.
static func trip(state: WorldState, site_id: String, upgrades: Array[String]) -> Dictionary:
	var site := state.sites[site_id]
	var kind: String = site.get("kind", site_id)
	var way := Routes.distance(state.walkable, state.depot, site.access)
	var work_steps := Effects.work_steps(upgrades, kind, Construction.WORK_STEPS)
	return {"work": work_steps, "steps": way * 2 + work_steps if way >= 0 else -1,
		"amount": Effects.harvest(upgrades, kind, site.yield, site.get("near_water", false), way)}
