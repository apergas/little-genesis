extends RefCounted
## Owns one game. Every change to the world goes through here.

signal stepped(events: Array[Dictionary])

const WorldState := preload("res://simulation/world_state.gd")
const Simulation := preload("res://simulation/simulation.gd")
const Construction := preload("res://simulation/construction/construction.gd")
const Community := preload("res://simulation/community/community.gd")
const Research := preload("res://simulation/research/research.gd")
const Goal := preload("res://simulation/community/goal.gd")
const Advice := preload("res://simulation/community/advice.gd")
const SaveStore := preload("res://persistence/save_store.gd")
const GameClock := preload("res://game/session/game_clock.gd")

var _state := WorldState.new()
var _clock := GameClock.new()

## Continues a saved game, always paused.
func restore(state: WorldState) -> void:
	_state = state
	_clock = GameClock.new()

## Empty when it is saved, or the reason when it is not.
func save(store: SaveStore) -> String:
	return store.save_game(_state)

func keep_as_previous(store: SaveStore) -> bool:
	return store.keep_as_previous(_state)

## Exchanges this game with the previous one. False, with nothing changed, when it is not possible.
func swap_previous(store: SaveStore) -> bool:
	var other := store.swap_previous(_state)
	if other != null:
		restore(other)
	return other != null

func speed() -> int:
	return _clock.speed

func set_speed(value: int) -> bool:
	return _clock.set_speed(value)

func assign(order_id: String, revision: int, site_id: String, count: int) -> Dictionary:
	return Simulation.assign(_state, order_id, revision, site_id, count)

func place(order_id: String, revision: int, kind: String, cell: Vector2i) -> Dictionary:
	return Construction.place(_state, order_id, revision, kind, cell)

func cancel(order_id: String, revision: int, site_id: String, refund: Dictionary) -> Dictionary:
	return Construction.cancel(_state, order_id, revision, site_id, refund)

func start_research(order_id: String, revision: int, upgrade: String) -> Dictionary:
	return Research.start(_state, order_id, revision, upgrade)

func cancel_research(order_id: String, revision: int, refund: Dictionary) -> Dictionary:
	return Research.cancel(_state, order_id, revision, refund)

func invite(order_id: String, revision: int) -> Dictionary:
	return Community.invite(_state, order_id, revision)

func advance(delta: float) -> void:
	for i in _clock.advance(delta):
		stepped.emit(Simulation.advance(_state))

func describe(site_id: String) -> Dictionary:
	return Simulation.describe(_state, site_id)

func describe_research() -> Dictionary:
	return Research.describe(_state)

func describe_goal() -> Dictionary:
	return Goal.describe(_state)

## Next suggestion for a new player. Empty when there is none.
func describe_advice() -> Dictionary:
	return Advice.describe(_state)

func describe_community() -> Dictionary:
	return Community.describe(_state)

## Forecast of a building. It changes nothing.
func preview(kind: String, cell: Vector2i) -> Dictionary:
	return Construction.preview(_state, kind, cell)

func plots(kind: String) -> Array[Vector2i]:
	return Construction.plots(_state, kind)

## Part of the next step already elapsed, from 0 to 1.
func step_progress() -> float:
	return _clock.progress()

func snapshot() -> Dictionary:
	return _state.snapshot()
