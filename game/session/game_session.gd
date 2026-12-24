extends RefCounted
## Owns one game. Every change to the world goes through here.

signal stepped(events: Array[Dictionary])

const WorldState := preload("res://simulation/world_state.gd")
const Simulation := preload("res://simulation/simulation.gd")
const GameClock := preload("res://game/session/game_clock.gd")

var _state := WorldState.new()
var _clock := GameClock.new()

func speed() -> int:
	return _clock.speed

func set_speed(value: int) -> bool:
	return _clock.set_speed(value)

func assign(order_id: String, revision: int, site_id: String, count: int) -> Dictionary:
	return Simulation.assign(_state, order_id, revision, site_id, count)

func advance(delta: float) -> void:
	for i in _clock.advance(delta):
		stepped.emit(Simulation.advance(_state))

func describe(site_id: String) -> Dictionary:
	return Simulation.describe(_state, site_id)

## Part of the next step already elapsed, from 0 to 1.
func step_progress() -> float:
	return _clock.progress()

func snapshot() -> Dictionary:
	return _state.snapshot()
