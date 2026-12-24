extends RefCounted
## What each upgrade changes in a trip. Without upgrades every value is the basic one.

const WorldState := preload("res://simulation/world_state.gd")

## Steps of work that the reinforced axe saves in each trip to the forest or the sawmill.
const AXE_SAVES := 2
const IRRIGATION_ADDS := 1
const SADDLEBAGS_ADD := 1
## Cells of the way to the hearth from which the saddlebags are worth it.
const LONG_WAY := 4

static func work_steps(upgrades: Array[String], kind: String, basic: int) -> int:
	var on_wood: bool = WorldState.SOURCES.get(kind, kind) == "forest"
	return basic - AXE_SAVES if on_wood and upgrades.has("axe") else basic

static func harvest(upgrades: Array[String], kind: String, basic: int, near_water: bool, way: int) -> int:
	var amount := basic
	if kind == "farm" and not near_water and upgrades.has("irrigation"):
		amount += IRRIGATION_ADDS
	if way >= LONG_WAY and upgrades.has("saddlebags"):
		amount += SADDLEBAGS_ADD
	return amount
