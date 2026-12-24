extends RefCounted
## Turns the state of a game into plain data and back. Anything unexpected is refused.

const WorldState := preload("res://simulation/world_state.gd")
const Construction := preload("res://simulation/construction/construction.gd")
const Research := preload("res://simulation/research/research.gd")

const NUMBERS: Array[String] = ["step", "revision", "missing_rations", "placed", "goal_streak"]
const PERSON := {"id": TYPE_INT, "cell": TYPE_VECTOR2I, "site": TYPE_STRING, "work_done": TYPE_INT,
	"cargo": TYPE_INT, "resource": TYPE_STRING, "retiring": TYPE_BOOL, "waiting": TYPE_STRING,
	"trip_work": TYPE_INT, "trip_yield": TYPE_INT, "trip_start": TYPE_INT}
const RESEARCH := {"upgrade": TYPE_STRING, "cost": TYPE_DICTIONARY, "done": TYPE_INT, "total": TYPE_INT}
const RECORD := {"steps": TYPE_INT, "amount": TYPE_INT, "old_steps": TYPE_INT, "old_amount": TYPE_INT}
const PLOT := {"kind": TYPE_STRING, "cell": TYPE_VECTOR2I, "access": TYPE_VECTOR2I}
const WORK := {"capacity": TYPE_INT, "cost": TYPE_DICTIONARY, "done": TYPE_INT, "total": TYPE_INT}
const JOB := {"capacity": TYPE_INT, "resource": TYPE_STRING, "yield": TYPE_INT, "near_water": TYPE_BOOL, "water_bonus": TYPE_INT}
const BUILDING := {"housing": TYPE_INT, "active": TYPE_BOOL}

static func encode(state: WorldState) -> Dictionary:
	var data := {"goal_reached": state.goal_reached, "stock": state.stock,
		"buildings": state.buildings, "orders": state.processed_orders,
		"upgrades": state.upgrades, "research": state.research, "records": state.records}
	for field in NUMBERS:
		data[field] = state.get(field)
	# The sites of the map come from the rules, so only the ones of the player are kept.
	var sites := {}
	for site_id in state.sites:
		if state.sites[site_id].has("cell"):
			sites[site_id] = state.sites[site_id]
	data["sites"] = sites
	var people := []
	for villager in state.villagers:
		var person := {}
		for field: String in PERSON:
			person[field] = villager.get(field)
		people.append(person)
	data["villagers"] = people
	return _pack(data)

## State of the saved game or null when the data makes no sense.
static func decode(packed: Variant, format := 3) -> WorldState:
	var data: Variant = _unpack(packed)
	if not data is Dictionary:
		return null
	if format < 3:
		_add_workshop(data)
	var state := WorldState.new()
	for field in NUMBERS:
		if not data.get(field) is int or data[field] < 0:
			return null
		state.set(field, data[field])
	if not _has(data, {"goal_reached": TYPE_BOOL, "stock": TYPE_DICTIONARY, "buildings": TYPE_DICTIONARY,
			"sites": TYPE_DICTIONARY, "orders": TYPE_DICTIONARY, "villagers": TYPE_ARRAY,
			"upgrades": TYPE_ARRAY, "research": TYPE_DICTIONARY, "records": TYPE_DICTIONARY}):
		return null
	state.goal_reached = data.goal_reached
	if data.stock.size() != state.stock.size() or not _is_goods(data.stock):
		return null
	for resource: String in data.stock:
		state.stock[resource] = data.stock[resource]
	if not _read_places(state, data) or not _read_research(state, data) or not _read_people(state, data.villagers):
		return null
	for order_id: Variant in data.orders:
		if not order_id is String or not _has(data.orders[order_id], {"content": TYPE_ARRAY, "result": TYPE_DICTIONARY}):
			return null
		state.processed_orders[order_id] = data.orders[order_id]
	return state

## Games before the workshop. Trips already started take their conditions again, which are still the basic ones.
static func _add_workshop(data: Dictionary) -> void:
	data.merge({"upgrades": [], "research": {}, "records": {}}, true)
	if data.get("villagers") is Array:
		for person: Variant in data.villagers:
			if person is Dictionary:
				person.merge({"trip_work": 0, "trip_yield": 0, "trip_start": -1}, true)

static func _read_research(state: WorldState, data: Dictionary) -> bool:
	for id: Variant in data.upgrades:
		if not id is String or not _is_next(state, id):
			return false
		state.upgrades.append(id)
	if not data.research.is_empty():
		if not _has(data.research, RESEARCH) or not _is_goods(data.research.cost) or not _is_next(state, data.research.upgrade):
			return false
		if state.workshop().is_empty() or data.research.done < 0 or data.research.done >= data.research.total:
			return false
		state.research = data.research
	for site_id: Variant in data.records:
		if not site_id is String or not state.sites.has(site_id) or not _has(data.records[site_id], RECORD):
			return false
		state.records[site_id] = data.records[site_id]
	return true

## An upgrade that could be chosen with the ones already read.
static func _is_next(state: WorldState, id: String) -> bool:
	return Research.UPGRADES.has(id) and not state.upgrades.has(id) \
		and (Research.UPGRADES[id].needs.is_empty() or state.upgrades.has(Research.UPGRADES[id].needs))

static func _read_places(state: WorldState, data: Dictionary) -> bool:
	var taken := {}
	for building_id: String in data.buildings:
		var building: Variant = data.buildings[building_id]
		if not _is_plot(state, building) or not _has(building, BUILDING) or taken.has(building.cell):
			return false
		taken[building.cell] = building_id
		state.buildings[building_id] = building
	for site_id: String in data.sites:
		var site: Variant = data.sites[site_id]
		if state.sites.has(site_id) or not _is_plot(state, site):
			return false
		if site.has("total"):
			if not _has(site, WORK) or not _is_goods(site.cost) or taken.has(site.cell) or site.done < 0 or site.done >= site.total:
				return false
			taken[site.cell] = site_id
		elif not _has(site, JOB) or (site.kind != "workshop" and not state.stock.has(site.resource)) or taken.get(site.cell) != site_id:
			return false
		state.sites[site_id] = site
	for building_id in state.buildings:
		var has_job: bool = Construction.BUILDINGS[state.buildings[building_id].kind].has("job")
		if state.sites.has(building_id) != (has_job and state.buildings[building_id].active):
			return false
	for cell: Vector2i in taken:
		state.walkable.erase(cell)
	return true

static func _read_people(state: WorldState, people: Array) -> bool:
	if people.size() < WorldState.FOUNDERS or people.size() > mini(WorldState.MAX_PEOPLE, state.housing()):
		return false
	while state.villagers.size() < people.size():
		state.add_villager()
	for i in people.size():
		var person: Variant = people[i]
		if not _has(person, PERSON) or person.id != i + 1 or not state.walkable.has(person.cell):
			return false
		if not person.site.is_empty() and not state.sites.has(person.site):
			return false
		if person.cargo < 0 or person.work_done < 0 or (person.cargo > 0) != state.stock.has(person.resource):
			return false
		if person.trip_work < 0 or person.trip_yield < 0 or person.trip_start > state.step:
			return false
		if person.site.is_empty() and (person.cargo > 0 or person.retiring):
			return false
		for field: String in PERSON:
			state.villagers[i].set(field, person[field])
	return state.sites.keys().all(func(site_id: String) -> bool:
		return state.assigned_to(site_id).size() <= state.places(site_id))

static func _is_plot(state: WorldState, place: Variant) -> bool:
	return _has(place, PLOT) and Construction.BUILDINGS.has(place.kind) and place.cell != state.depot \
		and state.walkable.has(place.cell) and state.walkable.has(place.access)

static func _is_goods(goods: Dictionary) -> bool:
	return goods.keys().all(func(resource: Variant) -> bool:
		return resource in ["food", "wood", "stone"] and goods[resource] is int and goods[resource] >= 0)

static func _has(data: Variant, fields: Dictionary) -> bool:
	return data is Dictionary and fields.keys().all(func(field: String) -> bool:
		return data.has(field) and typeof(data[field]) == fields[field])

## JSON has no cells, so they travel as {"x", "y"}. Every number of the game is whole.
static func _pack(value: Variant) -> Variant:
	if value is Vector2i:
		return {"x": value.x, "y": value.y}
	if value is Dictionary:
		var packed := {}
		for key: Variant in value:
			packed[key] = _pack(value[key])
		return packed
	if value is Array:
		return value.map(_pack)
	return value

static func _unpack(value: Variant) -> Variant:
	if value is float:
		return int(value) if value == floorf(value) else value
	if value is Array:
		return value.map(_unpack)
	if value is Dictionary:
		if value.size() == 2 and value.get("x") is float and value.get("y") is float:
			return Vector2i(int(value.x), int(value.y))
		var data := {}
		for key: Variant in value:
			data[key] = _unpack(value[key])
		return data
	return value
