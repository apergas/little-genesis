extends RefCounted
## Next useful thing for a new player, read from the state of the game. It never gives an order.

const WorldState := preload("res://simulation/world_state.gd")
const Simulation := preload("res://simulation/simulation.gd")
const Construction := preload("res://simulation/construction/construction.gd")
const Community := preload("res://simulation/community/community.gd")
const Goal := preload("res://simulation/community/goal.gd")
const Research := preload("res://simulation/research/research.gd")

## Empty when there is nothing to suggest. Otherwise an ID with its facts:
## send and release a person, build, invite, choose an upgrade, start the clock, or wait for something.
## It leads to the first goal and then to the first upgrade.
static func describe(state: WorldState) -> Dictionary:
	if state.goal_reached and not state.upgrades.is_empty():
		return {}
	var gatherers := 0
	for site_id in _food_sites(state):
		gatherers += state.assigned_to(site_id).size()
	if gatherers == 0:
		return _send(state, _food_sites(state)[0])
	if state.step == 0:
		return {"id": "start"}
	var hungry := _harvest(state) < state.daily_food() and (state.missing_rations > 0 or state.stock.food < state.daily_food())
	if hungry and not _free_food_site(state).is_empty():
		return _send(state, _free_food_site(state), true)
	if state.goal_reached:
		return _first_upgrade(state)
	if not _has(state, "shelter"):
		return _build(state, "shelter")
	var people := state.villagers.size()
	var invitation := Community.describe(state)
	if people < Goal.PEOPLE:
		if invitation.reason.is_empty():
			return {"id": "invite"}
		if gatherers < 2:
			return _send(state, _free_food_site(state))
	if not _has(state, "farm"):
		var advice := _build(state, "farm")
		if not advice.is_empty():
			return advice
	# A finished building counts from the next step.
	if state.buildings.values().any(func(building: Dictionary) -> bool: return not building.active):
		return {"id": "wait_soon"}
	for site_id in _food_sites(state):
		if site_id != "fruit" and state.assigned_to(site_id).is_empty():
			return _send(state, site_id)
	if people < Goal.PEOPLE:
		return {"id": "wait_food", "have": state.stock.food, "need": invitation.needed_food}
	return {"id": "hold", "streak": state.goal_streak, "days": WorldState.GOAL_DAYS}

## From the workshop to its first upgrade. Which one is up to the player.
static func _first_upgrade(state: WorldState) -> Dictionary:
	if not _has(state, "workshop"):
		return _build(state, "workshop")
	var workshop := state.workshop()
	if workshop.is_empty():
		return {"id": "wait_soon"}
	if not state.research.is_empty():
		return _send(state, workshop) if state.assigned_to(workshop).is_empty() else {"id": "wait_upgrade"}
	var cheapest := {}
	for upgrade: Dictionary in Research.describe(state).upgrades.values():
		if upgrade.reason.is_empty():
			return {"id": "choose"}
		if upgrade.needs.is_empty() and (cheapest.is_empty() or _total(upgrade.cost) < _total(cheapest)):
			cheapest = upgrade.cost
	return _gather(state, "upgrade", cheapest)

static func _total(cost: Dictionary) -> int:
	return cost.values().reduce(func(sum: int, amount: int) -> int: return sum + amount, 0)

## The way to a finished building, from its materials to its builder.
static func _build(state: WorldState, kind: String) -> Dictionary:
	for site_id in state.sites:
		if state.is_work(site_id) and state.sites[site_id].kind == kind:
			if state.assigned_to(site_id).is_empty():
				return _send(state, site_id)
			return {"id": "wait_work", "kind": kind}
	var advice := _gather(state, kind, Construction.BUILDINGS[kind].cost)
	if advice.get("id", "") == "build" and Construction.plots(state, kind).is_empty():
		return {}
	return advice

## Finds who brings what is missing, or says that there is enough to build.
static func _gather(state: WorldState, kind: String, cost: Dictionary) -> Dictionary:
	var missing := ""
	var unattended := false
	for source: String in ["forest", "rock"]:
		var site_id := _best_site(state, source)
		var resource: String = state.sites[site_id].resource
		if state.stock[resource] >= cost.get(resource, 0):
			continue
		var gatherers := state.assigned_to(site_id).size()
		for other in state.partners(site_id):
			gatherers += state.assigned_to(other).size()
		if gatherers == 0:
			var advice := _send(state, site_id, false, cost)
			if not advice.is_empty():
				return advice
			unattended = true
		elif missing.is_empty():
			missing = resource
	if missing.is_empty():
		return {} if unattended else {"id": "build", "kind": kind}
	return {"id": "wait_goods", "kind": kind, "resource": missing, "have": state.stock[missing], "need": cost[missing]}

## Sends a free person or explains who can leave another job. With a cost, whoever still gathers it stays.
static func _send(state: WorldState, site_id: String, hungry := false, cost := {}) -> Dictionary:
	var kind: String = state.sites[site_id].get("kind", site_id)
	if state.free_people() > 0:
		return {"id": "send", "site": site_id, "kind": kind, "hungry": hungry}
	if state.villagers.any(func(villager: WorldState.Villager) -> bool: return villager.retiring):
		return {"id": "wait_release"}
	var others: Array[String] = ["rock", "forest", "fruit"]
	for other in state.sites:
		if WorldState.SOURCES.has(state.sites[other].get("kind", "")) and not state.is_work(other):
			others.push_front(other)
	if not state.workshop().is_empty():
		others.push_front(state.workshop())
	for other in others:
		var resource: String = state.sites[other].resource
		var workers := state.assigned_to(other).size()
		if other == site_id or workers == 0 or state.stock.get(resource, 0) < cost.get(resource, 0):
			continue
		# While the community grows, the berries keep their two people to be able to invite.
		if other == "fruit" and (workers < 2 or (_has(state, "shelter") and state.villagers.size() < Goal.PEOPLE)):
			continue
		# Once the goal is reached, nobody leaves the berries if the food would run short.
		if other == "fruit" and state.goal_reached and _harvest(state) - _harvest_of_one(state, other) < state.daily_food():
			continue
		return {"id": "release", "site": other, "kind": state.sites[other].get("kind", other), "target": kind, "left": workers - 1, "hungry": hungry}
	return {}

## The sawmill or the quarry when there is one, because they give more.
static func _best_site(state: WorldState, source: String) -> String:
	for site_id in state.partners(source):
		return site_id
	return source

## The farms go first because they give more.
static func _food_sites(state: WorldState) -> Array[String]:
	var found: Array[String] = []
	for site_id in state.sites:
		if not state.is_work(site_id) and state.sites[site_id].resource == "food":
			found.push_front(site_id)
	return found

static func _free_food_site(state: WorldState) -> String:
	for site_id in _food_sites(state):
		if state.assigned_to(site_id).size() < state.sites[site_id].capacity:
			return site_id
	return ""

## Food that the current workers bring in one day.
static func _harvest(state: WorldState) -> int:
	var total := 0
	for site_id in _food_sites(state):
		total += state.assigned_to(site_id).size() * _harvest_of_one(state, site_id)
	return total

static func _harvest_of_one(state: WorldState, site_id: String) -> int:
	var site := Simulation.describe(state, site_id)
	return site.yield * floori(Simulation.STEPS_PER_DAY / float(site.trip_steps)) if site.trip_steps > 0 else 0

static func _has(state: WorldState, kind: String) -> bool:
	return state.buildings.values().any(func(building: Dictionary) -> bool: return building.kind == kind)
