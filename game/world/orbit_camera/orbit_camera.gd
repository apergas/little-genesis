extends Camera3D

signal tapped(point: Vector2)

const TAP_LIMIT := 8.0
const INITIAL_YAW := 0.65
const INITIAL_PITCH := 0.62
const INITIAL_ZOOM := 15.0
const MIN_ZOOM := 11.0
const MAX_ZOOM := 30.0
const MIN_PITCH := 0.30
const MAX_PITCH := 1.22
const TARGET := Vector3(0, 0.55, 0)

var yaw := INITIAL_YAW
var pitch := INITIAL_PITCH
var zoom := INITIAL_ZOOM
var _travel := 0.0
var _press := Vector2.ZERO
var _dragging := false
var _touches: Dictionary = {}
var _pinched := false

func _ready() -> void:
	get_viewport().size_changed.connect(_update_view)
	get_window().focus_exited.connect(_clear_gestures)
	_update_view()

func reset_view() -> void:
	yaw = INITIAL_YAW
	pitch = INITIAL_PITCH
	zoom = INITIAL_ZOOM
	_clear_gestures()
	if is_inside_tree():
		_update_view()

func _update_view() -> void:
	var dimensions := get_viewport().get_visible_rect().size
	var portrait := maxf(1.0, dimensions.y / maxf(dimensions.x, 1.0))
	size = zoom * portrait
	position = TARGET + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * 30.0
	look_at(TARGET, Vector3.UP)

func _clear_gestures() -> void:
	_dragging = false
	_touches.clear()
	_pinched = false

func _rotate_view(delta: Vector2) -> void:
	yaw -= delta.x * 0.007
	pitch = clampf(pitch + delta.y * 0.005, MIN_PITCH, MAX_PITCH)
	_update_view()

func _touch_distance() -> float:
	var positions := _touches.values()
	return (positions[0] as Vector2).distance_to(positions[1] as Vector2)

func _unhandled_input(event: InputEvent) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_press = event.position
				_travel = 0.0
			elif _dragging and not event.canceled and _is_tap(event.position):
				tapped.emit(event.position)
			_dragging = event.pressed and not event.canceled
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom = clampf(zoom - event.factor, MIN_ZOOM, MAX_ZOOM)
			_update_view()
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom = clampf(zoom + event.factor, MIN_ZOOM, MAX_ZOOM)
			_update_view()
	elif event is InputEventMouseMotion:
		if _dragging:
			_track_drag(event.relative)
	elif event is InputEventScreenTouch:
		if event.pressed and not event.canceled:
			if _touches.is_empty():
				_press = event.position
				_travel = 0.0
			_touches[event.index] = event.position
			if _touches.size() >= 2:
				_pinched = true
		else:
			if _touches.has(event.index) and not _pinched and not event.canceled and _is_tap(event.position):
				tapped.emit(event.position)
			_touches.erase(event.index)
			if _touches.is_empty():
				_pinched = false
	elif event is InputEventScreenDrag:
		if not _touches.has(event.index):
			return
		if _touches.size() == 2:
			var before := _touch_distance()
			_touches[event.index] = event.position
			var after := _touch_distance()
			if before > 0.0 and after > 0.0:
				zoom = clampf(zoom * before / after, MIN_ZOOM, MAX_ZOOM)
				_update_view()
		else:
			_touches[event.index] = event.position
			if _touches.size() == 1 and not _pinched:
				_track_drag(event.relative)
	elif event is InputEventMagnifyGesture:
		if event.factor > 0.0:
			zoom = clampf(zoom / event.factor, MIN_ZOOM, MAX_ZOOM)
			_update_view()

func _is_tap(point: Vector2) -> bool:
	return _travel <= TAP_LIMIT and point.distance_to(_press) <= TAP_LIMIT

func _track_drag(delta: Vector2) -> void:
	_travel += delta.length()
	if _travel > TAP_LIMIT:
		_rotate_view(delta)
