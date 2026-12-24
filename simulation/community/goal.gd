extends RefCounted
## First goal of the game. It is optional and the game goes on after it.

const WorldState := preload("res://simulation/world_state.gd")

const PEOPLE := 4

static func describe(state: WorldState) -> Dictionary:
	return {"people": state.villagers.size(), "needed_people": PEOPLE, "farm": _has_farm(state),
		"streak": WorldState.GOAL_DAYS if state.goal_reached else state.goal_streak, "needed_days": WorldState.GOAL_DAYS, "reached": state.goal_reached}

## Counts the days that close with every condition met. Any other day starts again.
static func close_day(state: WorldState, events: Array[Dictionary]) -> void:
	if state.goal_reached:
		return
	var stable := state.villagers.size() >= PEOPLE and _has_farm(state) and state.missing_rations == 0
	state.goal_streak = state.goal_streak + 1 if stable else 0
	if state.goal_streak >= WorldState.GOAL_DAYS:
		state.goal_reached = true
		events.append({"type": "goal_reached"})

static func _has_farm(state: WorldState) -> bool:
	return state.buildings.values().any(func(building: Dictionary) -> bool:
		return building.kind == "farm" and building.active)
