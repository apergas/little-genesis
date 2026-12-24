extends RefCounted
## Building works. A work is a place for one builder that keeps its cost reserved until it ends.

const WorldState := preload("res://simulation/world_state.gd")
const Routes := preload("res://simulation/routes/routes.gd")
const Orders := preload("res://simulation/orders/orders.gd")
const Effects := preload("res://simulation/research/effects.gd")

const BUILDINGS := {
	"shelter": {"cost": {"wood": 4}, "steps": 12, "housing": 2},
	"farm": {"cost": {"wood": 4, "stone": 1}, "steps": 16, "housing": 0, "fertile": true,
		"job": {"capacity": 2, "resource": "food", "yield": 3, "water_bonus": 1}},
	"sawmill": {"cost": {"wood": 6, "stone": 2}, "steps": 20, "housing": 0,
		"job": {"capacity": 2, "resource": "wood", "yield": 3, "water_bonus": 0}},
	"quarry": {"cost": {"wood": 4, "stone": 3}, "steps": 20, "housing": 0,
		"job": {"capacity": 2, "resource": "stone", "yield": 2, "water_bonus": 0}},
	"workshop": {"cost": {"wood": 6, "stone": 4}, "steps": 24, "housing": 0,
		"job": {"capacity": 1, "resource": "", "yield": 0, "water_bonus": 0}},
}
## Steps of work in each trip of a job.
const WORK_STEPS := 8

## Facts and first problem of a building on a plot. Reserves nothing.
static func preview(state: WorldState, kind: String, cell: Vector2i) -> Dictionary:
	if not BUILDINGS.has(kind):
		return {"kind": kind, "cell": cell, "reason": "unknown_building", "access": Routes.NO_ROUTE}
	var rules: Dictionary = BUILDINGS[kind]
	var access := _access(state, cell)
	var reason := _limit(state, kind)
	if reason.is_empty():
		reason = _plot_problem(state, kind, cell, access)
	if reason.is_empty() and state.villagers.any(func(villager: WorldState.Villager) -> bool: return villager.cell == cell):
		reason = "occupied"
	if reason.is_empty():
		for resource: String in rules.cost:
			if state.stock[resource] < rules.cost[resource]:
				reason = "not_enough_materials"
	var plan := {"kind": kind, "cell": cell, "access": access, "reason": reason,
		"cost": rules.cost.duplicate(), "steps": rules.steps, "housing": rules.housing}
	if rules.has("job"):
		var trip := Routes.distance(_without(state, cell), state.depot, access)
		plan.merge({"resource": rules.job.resource, "near_water": state.near_water(cell), "water_bonus": rules.job.water_bonus,
			"yield": Effects.harvest(state.upgrades, kind, _yield(state, kind, cell), state.near_water(cell), trip),
			"trip_steps": trip * 2 + Effects.work_steps(state.upgrades, kind, WORK_STEPS) if trip >= 0 else -1})
	return plan

## The land around the plot decides the harvest.
static func _yield(state: WorldState, kind: String, cell: Vector2i) -> int:
	var job: Dictionary = BUILDINGS[kind].job
	return job.yield + (job.water_bonus if state.near_water(cell) else 0)

## Plots where the ground allows the building, without looking at materials or passers-by.
static func plots(state: WorldState, kind: String) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	if not BUILDINGS.has(kind) or not _limit(state, kind).is_empty():
		return found
	for cell in state.walkable:
		if _plot_problem(state, kind, cell, _access(state, cell)).is_empty():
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

## Buildings finished in the previous step start to count. Those with a job open it without workers.
static func activate(state: WorldState, events: Array[Dictionary]) -> void:
	for building_id in state.buildings:
		var building := state.buildings[building_id]
		if not building.active:
			building.active = true
			if BUILDINGS[building.kind].has("job"):
				var job: Dictionary = BUILDINGS[building.kind].job
				state.sites[building_id] = {"kind": building.kind, "cell": building.cell, "access": building.access,
					"capacity": job.capacity, "resource": job.resource, "yield": _yield(state, building.kind, building.cell),
					"near_water": state.near_water(building.cell), "water_bonus": job.water_bonus}
			events.append({"type": "built", "site": building_id, "kind": building.kind})

static func _close(state: WorldState, site_id: String) -> void:
	for villager in state.villagers:
		if villager.site == site_id:
			villager.release()
	state.sites.erase(site_id)

## Homes for more than the largest community would only use up the land.
static func _limit(state: WorldState, kind: String) -> String:
	if BUILDINGS[kind].get("fertile", false):
		var has_room := state.fertile.keys().any(func(cell: Vector2i) -> bool: return state.walkable.has(cell))
		return "" if has_room else "no_fertile_land"
	if WorldState.SOURCES.has(kind) or kind == "workshop":
		# A second one would share the same places or the same upgrade.
		for places: Dictionary in [state.sites, state.buildings]:
			for id: String in places:
				if places[id].get("kind", "") == kind:
					return "one_workshop" if kind == "workshop" else "already_built"
	var planned := WorldState.FOUNDERS
	for building_id in state.buildings:
		planned += state.buildings[building_id].housing
	for site_id in state.sites:
		if state.is_work(site_id):
			planned += BUILDINGS[state.sites[site_id].kind].housing
	return "community_limit" if BUILDINGS[kind].housing > 0 and planned >= WorldState.MAX_PEOPLE else ""

static func _plot_problem(state: WorldState, kind: String, cell: Vector2i, access: Vector2i) -> String:
	if not state.walkable.has(cell) or cell == state.depot:
		return "not_buildable"
	var for_farm: bool = BUILDINGS[kind].get("fertile", false)
	if for_farm != state.fertile.has(cell):
		return "needs_fertile_land" if for_farm else "fertile_land"
	if WorldState.SOURCES.has(kind) and not state.near(cell, WorldState.TILES[WorldState.SOURCES[kind]]):
		return "needs_" + WorldState.SOURCES[kind]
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
	if not for_farm:
		# There is always a place left for the farms.
		var open := Routes.reachable(state.walkable, state.depot)
		for land in state.fertile:
			if open.has(land):
				needed.append(land)
	var reached := Routes.reachable(_without(state, cell), state.depot)
	for point in needed:
		if not reached.has(point):
			return "blocks_path"
	for other: String in WorldState.SOURCES:
		if other != kind and state.near(cell, WorldState.TILES[WorldState.SOURCES[other]]) and _takes_last_plot(state, other, cell, access):
			return "last_" + other
	return ""

## Buildings stay for ever, so there is always a plot left for the sawmill and the quarry.
static func _takes_last_plot(state: WorldState, kind: String, cell: Vector2i, access: Vector2i) -> bool:
	if not _limit(state, kind).is_empty():
		return false
	var walkable := state.walkable
	state.walkable = _without(state, cell)
	var left := plots(state, kind).filter(func(plot: Vector2i) -> bool: return plot != access)
	state.walkable = walkable
	return left.is_empty()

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
