extends RefCounted
## Growth of the community. Nobody arrives without an invitation from the player.

const WorldState := preload("res://simulation/world_state.gd")
const Orders := preload("res://simulation/orders/orders.gd")

const DAYS_OF_FOOD := 2

## Facts for the invitation card, with the food that one more person would mean.
static func describe(state: WorldState) -> Dictionary:
	var population := state.villagers.size()
	var housing := state.housing()
	var daily := (population + 1) * WorldState.DAILY_RATIONS
	var needed := daily * DAYS_OF_FOOD
	var reason := ""
	if population >= WorldState.MAX_PEOPLE:
		reason = "community_full"
	elif population >= housing:
		reason = "no_housing"
	elif state.missing_rations > 0:
		reason = "missing_rations"
	elif state.stock.food < needed:
		reason = "not_enough_food"
	return {"population": population, "housing": housing, "food": state.stock.food,
		"daily_food": daily, "needed_food": needed, "reason": reason}

static func invite(state: WorldState, order_id: String, revision: int) -> Dictionary:
	var content := ["invite"]
	var answer := Orders.check(state, order_id, revision, content)
	if not answer.is_empty():
		return answer
	var reason: String = describe(state).reason
	if not reason.is_empty():
		return Orders.reject(state, reason)
	return Orders.accept(state, order_id, content, {"villager": state.add_villager().id})
