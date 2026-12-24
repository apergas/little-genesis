extends RefCounted
## Turns frame time into whole simulation steps. Starts paused.

const SPEEDS: Array[int] = [0, 1, 2]
## Longer frames come from a suspended or stalled app, so the excess is discarded.
const MAX_FRAME := 0.25

var speed := 0
var _pending := 0.0

func set_speed(value: int) -> bool:
	if value not in SPEEDS:
		return false
	speed = value
	return true

func advance(delta: float) -> int:
	_pending += clampf(delta, 0.0, MAX_FRAME) * speed
	var steps := floori(_pending)
	_pending -= steps
	return steps

func progress() -> float:
	return _pending
