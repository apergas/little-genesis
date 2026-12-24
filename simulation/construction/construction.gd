extends RefCounted
## Building works. A work is a place for one builder that keeps its cost reserved until it ends.

const WorldState := preload("res://simulation/world_state.gd")
const Routes := preload("res://simulation/routes/routes.gd")
const Orders := preload("res://simulation/orders/orders.gd")

const BUILDINGS := {
	"shelter": {"cost": {"wood": 4}, "steps": 12, "housing": 2},
}

## Facts and first problem of a building on a plot. Reserves nothing.
static func preview(state: WorldState, kind: String, cell: Vector2i) -> Dictionary:
	if not BUILDINGS.has(kind):
		return {"kind": kind, "cell": cell, "reason": "unknown_building", "access": Routes.NO_ROUTE}
	var rules: Dictionary = BUILDINGS[kind]
	var access := _access(state, cell)
	var reason := _limit(state, kind)
	if reason.is_empty():
		reason = _plot_problem(state, cell, access)
	if reason.is_empty() and state.villagers.any(func(villager: WorldState.Villager) -> bool: return villager.cell == cell):
		reason = "occupied"
	if reason.is_empty():
		for resource: String in rules.cost:
			if state.stock[resource] < rules.cost[resource]:
				reason = "not_enough_materials"
	return {"kind": kind, "cell": cell, "access": access, "reason": reason,
		"cost": rules.cost.duplicate(), "steps": rules.steps, "housing": rules.housing}

## Plots where the ground allows the building, without looking at materials or passers-by.
static func plots(state: WorldState, kind: String) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	if not BUILDINGS.has(kind) or not _limit(state, kind).is_empty():
		return found
	for cell in state.walkable:
		if _plot_problem(state, cell, _access(state, cell)).is_empty():
			found.append(cell)
	return found

static func place(state: WorldState, order_id: String, revision: int, kind: String, cell: Vector2i) -> Dictionary:
	var content := ["place", kind, cell]
	var answer := Orders.check(state, order_id, revision, content)
	if not answer.is_empty():
		return answer
	var plan := preview(state, kind, cell)
	if not plan.reason.is_empty():
		return Orders.reject(state, plan.reason)
	for resource: String in plan.cost:
		state.stock[resource] -= plan.cost[resource]
	state.placed += 1
	var site_id := "%s-%d" % [kind, state.placed]
	state.walkable.erase(cell)
	state.sites[site_id] = {"kind": kind, "cell": cell, "access": plan.access, "capacity": 1,
		"cost": plan.cost, "done": 0, "total": plan.steps}
	return Orders.accept(state, order_id, content, {"site": site_id})

## The player confirms the refund on screen, so a different one is rejected and shown again.
static func cancel(state: WorldState, order_id: String, revision: int, site_id: String, expected: Dictionary) -> Dictionary:
	var content := ["cancel", site_id, expected]
	var answer := Orders.check(state, order_id, revision, content)
	if not answer.is_empty():
		return answer
	if not state.is_work(site_id):
		return Orders.reject(state, "unknown_site")
	var site := state.sites[site_id]
	var returned := refund(site)
	if returned != expected:
		return Orders.reject(state, "refund_changed", {"refund": returned})
	for resource: String in returned:
		state.stock[resource] += returned[resource]
	state.walkable[site.cell] = true
	_close(state, site_id)
	return Orders.accept(state, order_id, content, {"refund": returned})

static func refund(site: Dictionary) -> Dictionary:
	var returned := {}
	for resource: String in site.cost:
		returned[resource] = floori(site.cost[resource] * (site.total - site.done) / float(site.total))
	return returned

## One step of work by the builder. The last one turns the work into a building.
static func work(state: WorldState, site_id: String) -> void:
	var site := state.sites[site_id]
	site.done += 1
	if site.done < site.total:
		return
	state.buildings[site_id] = {"kind": site.kind, "cell": site.cell, "access": site.access,
		"housing": BUILDINGS[site.kind].housing, "active": false}
	_close(state, site_id)

## Buildings finished in the previous step start to count.
static func activate(state: WorldState, events: Array[Dictionary]) -> void:
	for building_id in state.buildings:
		var building := state.buildings[building_id]
		if not building.active:
			building.active = true
			events.append({"type": "built", "site": building_id, "kind": building.kind})

static func _close(state: WorldState, site_id: String) -> void:
	for villager in state.villagers:
		if villager.site == site_id:
			villager.release()
	state.sites.erase(site_id)

## Homes for more than the largest community would only use up the land.
static func _limit(state: WorldState, kind: String) -> String:
	var planned := WorldState.FOUNDERS
	for building_id in state.buildings:
		planned += state.buildings[building_id].housing
	for site_id in state.sites:
		if state.is_work(site_id):
			planned += BUILDINGS[state.sites[site_id].kind].housing
	return "community_limit" if BUILDINGS[kind].housing > 0 and planned >= WorldState.MAX_PEOPLE else ""

static func _plot_problem(state: WorldState, cell: Vector2i, access: Vector2i) -> String:
	if not state.walkable.has(cell) or cell == state.depot:
		return "not_buildable"
	var needed: Array[Vector2i] = []
	for places: Dictionary in [state.sites, state.buildings]:
		for id: String in places:
			needed.append(places[id].access)
	if needed.has(cell):
		return "needed_access"
	if access == Routes.NO_ROUTE:
		return "no_route"
	for villager in state.villagers:
		if villager.cell != cell:
			needed.append(villager.cell)
	var reached := Routes.reachable(_without(state, cell), state.depot)
	for point in needed:
		if not reached.has(point):
			return "blocks_path"
	return ""

## Neighbour with the shortest way to the hearth once the plot is taken.
static func _access(state: WorldState, cell: Vector2i) -> Vector2i:
	if not state.walkable.has(cell) or cell == state.depot:
		return Routes.NO_ROUTE
	var reached := Routes.reachable(_without(state, cell), state.depot)
	var best := Routes.NO_ROUTE
	for offset in Routes.NEIGHBOURS:
		var neighbour := cell + offset
		if reached.has(neighbour) and (best == Routes.NO_ROUTE or reached[neighbour] < reached[best]):
			best = neighbour
	return best

static func _without(state: WorldState, cell: Vector2i) -> Dictionary[Vector2i, bool]:
	var rest := state.walkable.duplicate()
	rest.erase(cell)
	return rest
