extends Node3D
## Connects the game session with its view and controls.

const GameSession := preload("res://game/session/game_session.gd")
const Simulation := preload("res://simulation/simulation.gd")
const Grid := preload("res://game/world/grid.gd")
const OrbitCamera := preload("res://game/world/orbit_camera/orbit_camera.gd")
const Hud := preload("res://game/ui/hud/hud.gd")
const Worker := preload("res://game/worker/worker.gd")
const WORKER_SCENE := preload("res://game/worker/worker.tscn")
const PERSON_SCALE := 0.75

@onready var marker := $Marker as MeshInstance3D
@onready var camera := $OrbitCamera as OrbitCamera
@onready var hud := $HUD as Hud

var session := GameSession.new()
var workers: Array[Worker] = []
var _previous: Array = []
var _state := {}
## Selected target as [kind, id]. Empty without selection.
var _selection := []
var _orders := 0

func _ready() -> void:
	_state = session.snapshot()
	_previous = _state.villagers
	for person: Dictionary in _state.villagers:
		var worker := WORKER_SCENE.instantiate() as Worker
		worker.scale = Vector3.ONE * PERSON_SCALE
		add_child(worker)
		workers.append(worker)
	session.stepped.connect(_on_stepped)
	camera.tapped.connect(_select_at)
	hud.reset_requested.connect(camera.reset_view)
	hud.speed_requested.connect(_set_speed)
	hud.site_requested.connect(func(site_id: String) -> void: _select(["site", site_id]))
	hud.assignment_requested.connect(_assign)
	hud.motion_reduced.connect(_reduce_motion)
	_refresh()
	_present()
	hud.notify("En pausa. Elige un oficio, confirma y pulsa ×1.")

func _process(delta: float) -> void:
	session.advance(delta)
	_present()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and is_node_ready():
		_set_speed(0)

func _on_stepped(events: Array[Dictionary]) -> void:
	_previous = _state.villagers
	_refresh()
	for event in events:
		if event.type == "day_closed":
			if event.missing > 0:
				hud.notify("Fin del día %d. Han faltado %d raciones." % [event.day, event.missing])
			else:
				hud.notify("Fin del día %d. Se han comido %d raciones." % [event.day, event.eaten])

func _refresh() -> void:
	_state = session.snapshot()
	hud.show_state(_state, session.speed(), Simulation.STEPS_PER_DAY)
	if _selection.is_empty():
		return
	match _selection[0]:
		"site": hud.show_site(session.describe(_selection[1]))
		"person": hud.show_person(_state.villagers[_selection[1]])
		"hearth": hud.show_text("Hoguera", "Aquí se entregan la comida, la madera y la piedra.")

func _present() -> void:
	for i in workers.size():
		workers[i].present(_previous[i], _state.villagers[i], session.step_progress())
	if marker.visible and _selection[0] == "person":
		marker.global_position = workers[_selection[1]].global_position + Vector3.UP * 1.3

func _set_speed(speed: int) -> void:
	session.set_speed(speed)
	if speed > 0:
		hud.clear_notice()
	_refresh()

func _assign(site_id: String, count: int) -> void:
	_orders += 1
	var result := session.assign("ui-%d" % _orders, _state.revision, site_id, count)
	_refresh()
	if not result.accepted:
		hud.explain(result.reason)
	elif session.speed() == 0:
		hud.notify("Orden confirmada. Pulsa ×1 para que avance el tiempo.")

func _reduce_motion(enabled: bool) -> void:
	$Island/Sea.material_override.set_shader_parameter("motion", 0.0 if enabled else 1.0)
	for worker in workers:
		worker.reduced_motion = enabled

func _select(target: Array) -> void:
	_selection = target
	marker.visible = not target.is_empty()
	if target.is_empty():
		hud.close_card()
		return
	match target[0]:
		"site":
			var cells := Grid.cells(Grid.TILES[target[1]])
			var center := Vector3.ZERO
			for cell in cells:
				center += Grid.to_world(cell) / cells.size()
			marker.global_position = center + Vector3.UP * (2.5 if target[1] == "forest" else 1.2)
		"hearth":
			marker.global_position = Grid.to_world(_state.depot) + Vector3.UP * 0.9
	_refresh()
	_present()

func _select_at(point: Vector2) -> void:
	var origin := camera.project_ray_origin(point)
	var ray := camera.project_ray_normal(point)
	var targets: Array[Array] = [[["hearth"], _bounds(Grid.to_world(_state.depot), 0.5, 0.5)]]
	for i in workers.size():
		targets.append([["person", i], _bounds(workers[i].global_position, 0.5, 1.0)])
	for site_id: String in Grid.TILES:
		for cell in Grid.cells(Grid.TILES[site_id]):
			targets.append([["site", site_id], _bounds(Grid.to_world(cell), Grid.CELL, 1.8 if site_id == "forest" else 0.7)])
	var nearest := INF
	var selected := []
	for target in targets:
		var hit: Variant = (target[1] as AABB).intersects_ray(origin, ray)
		if hit != null and origin.distance_squared_to(hit) < nearest:
			nearest = origin.distance_squared_to(hit)
			selected = target[0]
	_select(selected)

func _bounds(base: Vector3, width: float, height: float) -> AABB:
	return AABB(base - Vector3(width / 2.0, 0, width / 2.0), Vector3(width, height, width))
