extends RefCounted
## Rules of the game. One call to advance() is one simulated second.

const WorldState := preload("res://simulation/world_state.gd")
const Routes := preload("res://simulation/routes/routes.gd")
const Orders := preload("res://simulation/orders/orders.gd")
const Goal := preload("res://simulation/community/goal.gd")
const Construction := preload("res://simulation/construction/construction.gd")

const STEPS_PER_DAY := 60

## Sets how many people work at a site. Applies the whole order or nothing.
static func assign(state: WorldState, order_id: String, revision: int, site_id: String, count: int) -> Dictionary:
	var content := ["assign", site_id, count]
	var answer := Orders.check(state, order_id, revision, content)
	if not answer.is_empty():
		return answer
	if not state.sites.has(site_id):
		return Orders.reject(state, "unknown_site")
	var current := state.assigned_to(site_id)
	var capacity: int = state.sites[site_id].capacity
	var places := state.places(site_id)
	var maximum := mini(places, current.size() + state.free_people())
	if count < 0:
		return Orders.reject(state, "invalid_count", {"maximum": maximum})
	if count > capacity:
		return Orders.reject(state, "over_capacity", {"maximum": maximum})
	if count > places:
		return Orders.reject(state, "shared_places", {"maximum": maximum})
	if count > maximum:
		return Orders.reject(state, "not_enough_people", {"maximum": maximum})
	if count > current.size():
		_hire(state, site_id, count - current.size())
	else:
		_dismiss(current, current.size() - count)
	return Orders.accept(state, order_id, content, {"maximum": maximum})

## Facts for the site card. Reading them changes nothing.
static func describe(state: WorldState, site_id: String) -> Dictionary:
	var site := state.sites[site_id]
	if state.is_work(site_id):
		return _describe_work(state, site_id)
	var workers := state.assigned_to(site_id)
	var trip := Routes.distance(state.walkable, state.depot, site.access)
	var next_delivery := -1
	var waiting := ""
	for villager in state.villagers:
		if villager.site != site_id:
			continue
		if not villager.waiting.is_empty():
			waiting = villager.waiting
		var left := _steps_to_deliver(state, villager, site.access)
		if left >= 0 and (next_delivery < 0 or left < next_delivery):
			next_delivery = left
	var partner := ""
	var partner_assigned := 0
	for other in state.partners(site_id):
		partner = state.sites[other].get("kind", other)
		partner_assigned += state.assigned_to(other).size()
	return {
		"site": site_id, "kind": site.get("kind", site_id), "partner": partner, "partner_assigned": partner_assigned,
		"source": state.source_of(site_id), "near_water": site.get("near_water", false),
		"water_bonus": site.get("water_bonus", 0),
		"assigned": workers.size(), "capacity": site.capacity,
		"maximum": mini(state.places(site_id), workers.size() + state.free_people()),
		"resource": site.resource, "yield": site.yield,
		"trip_steps": trip * 2 + Construction.WORK_STEPS if trip >= 0 else -1,
		"next_delivery": next_delivery, "waiting": waiting,
	}

static func _describe_work(state: WorldState, site_id: String) -> Dictionary:
	var site := state.sites[site_id]
	var workers := state.assigned_to(site_id)
	var remaining := -1
	for villager in workers:
		var going := Routes.distance(state.walkable, villager.cell, site.access)
		if going >= 0:
			remaining = going + site.total - site.done
	return {
		"site": site_id, "kind": site.kind, "assigned": workers.size(), "capacity": site.capacity,
		"maximum": mini(site.capacity, workers.size() + state.free_people()),
		"done": site.done, "total": site.total, "remaining": remaining, "refund": Construction.refund(site),
		"waiting": workers[0].waiting if not workers.is_empty() else "",
	}

static func _steps_to_deliver(state: WorldState, villager: WorldState.Villager, access: Vector2i) -> int:
	if villager.cargo > 0:
		return Routes.distance(state.walkable, villager.cell, state.depot)
	var going := Routes.distance(state.walkable, villager.cell, access)
	var returning := Routes.distance(state.walkable, access, state.depot)
	if going < 0 or returning < 0:
		return -1
	return going + Construction.WORK_STEPS - villager.work_done + returning

static func advance(state: WorldState) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	state.step += 1
	Construction.activate(state, events)
	for villager in state.villagers:
		if not villager.site.is_empty():
			_advance_villager(state, villager, events)
	if state.step % STEPS_PER_DAY == 0:
		_close_day(state, events)
	return events

static func _hire(state: WorldState, site_id: String, amount: int) -> void:
	for villager in state.villagers:
		if amount == 0:
			return
		if villager.site.is_empty():
			villager.site = site_id
			amount -= 1

## Villagers arrive sorted by ID. Those without cargo leave first and become free at once.
static func _dismiss(workers: Array[WorldState.Villager], amount: int) -> void:
	for carrying: bool in [false, true]:
		for villager in workers:
			if amount == 0:
				return
			if (villager.cargo > 0) != carrying:
				continue
			if carrying:
				villager.retiring = true
			else:
				villager.release()
			amount -= 1

static func _advance_villager(state: WorldState, villager: WorldState.Villager, events: Array[Dictionary]) -> void:
	var site := state.sites[villager.site]
	var access: Vector2i = site.access
	villager.waiting = ""
	if villager.cargo == 0 and villager.cell == access:
		villager.work_done += 1
		if state.is_work(villager.site):
			Construction.work(state, villager.site)
			return
		if villager.work_done == Construction.WORK_STEPS:
			villager.work_done = 0
			villager.cargo = site.yield
			villager.resource = site.resource
		return
	var target := state.depot if villager.cargo > 0 else access
	var next := Routes.next_cell(state.walkable, villager.cell, target)
	if next == Routes.NO_ROUTE:
		villager.waiting = "no_route"
		return
	villager.cell = next
	if villager.cargo > 0 and next == state.depot:
		_deliver(state, villager, events)

static func _deliver(state: WorldState, villager: WorldState.Villager, events: Array[Dictionary]) -> void:
	state.stock[villager.resource] += villager.cargo
	events.append({"type": "delivered", "villager": villager.id, "site": villager.site,
		"resource": villager.resource, "amount": villager.cargo})
	villager.cargo = 0
	villager.resource = ""
	if villager.retiring:
		villager.release()

static func _close_day(state: WorldState, events: Array[Dictionary]) -> void:
	var needed := state.daily_food()
	var eaten := mini(needed, state.stock.food)
	state.stock.food -= eaten
	state.missing_rations = needed - eaten
	events.append({"type": "day_closed", "day": floori(state.step / float(STEPS_PER_DAY)),
		"eaten": eaten, "missing": state.missing_rations})
	Goal.close_day(state, events)
