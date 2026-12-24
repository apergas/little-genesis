extends RefCounted
## Rules shared by every order: a retry returns its first result and an old revision is rejected.

const WorldState := preload("res://simulation/world_state.gd")

## Answer for a repeated or outdated order. Empty when the order has to be examined.
static func check(state: WorldState, order_id: String, revision: int, content: Array) -> Dictionary:
	if state.processed_orders.has(order_id):
		var previous := state.processed_orders[order_id]
		if previous.content == content:
			return previous.result.duplicate(true)
		return reject(state, "order_conflict")
	if revision != state.revision:
		return reject(state, "stale_revision")
	return {}

static func accept(state: WorldState, order_id: String, content: Array, facts := {}) -> Dictionary:
	state.revision += 1
	var result := {"accepted": true, "reason": "", "revision": state.revision}
	result.merge(facts)
	state.processed_orders[order_id] = {"content": content.duplicate(true), "result": result}
	return result.duplicate(true)

static func reject(state: WorldState, reason: String, facts := {}) -> Dictionary:
	var result := {"accepted": false, "reason": reason, "revision": state.revision}
	result.merge(facts)
	return result
