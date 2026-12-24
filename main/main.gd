extends Node3D
## Connects the game session with its view and controls.

const GameSession := preload("res://game/session/game_session.gd")
const Simulation := preload("res://simulation/simulation.gd")
const Grid := preload("res://game/world/grid.gd")
const Island := preload("res://game/world/island.gd")
const OrbitCamera := preload("res://game/world/orbit_camera/orbit_camera.gd")
const Hud := preload("res://game/ui/hud/hud.gd")
const Worker := preload("res://game/worker/worker.gd")
const WORKER_SCENE := preload("res://game/worker/worker.tscn")
const Building := preload("res://game/buildings/building.gd")
const BUILDINGS: Dictionary[String, PackedScene] = {
	"shelter": preload("res://game/buildings/shelter/shelter.tscn"),
	"farm": preload("res://game/buildings/farm/farm.tscn"),
}
const PERSON_SCALE := 0.75

@onready var island := $Island as Island
@onready var marker := $Marker as MeshInstance3D
@onready var camera := $OrbitCamera as OrbitCamera
@onready var hud := $HUD as Hud
@onready var plots := $Plots as MultiMeshInstance3D

var session := GameSession.new()
var workers: Array[Worker] = []
var buildings: Dictionary[String, Building] = {}
var ghosts: Dictionary[String, Building] = {}
## Silhouette of the chosen building.
var ghost: Building
var _entrance := MeshInstance3D.new()
## Plot under the silhouette while the player places a building.
var _plot := Vector2i.ZERO
var _kind := "shelter"
var _reduced_motion := false
var _previous: Array = []
var _state := {}
## Selected target as [kind, id]. Empty without selection.
var _selection := []
var _orders := 0

func _ready() -> void:
	_state = session.snapshot()
	_make_placing_view()
	session.stepped.connect(_on_stepped)
	camera.tapped.connect(_select_at)
	hud.reset_requested.connect(camera.reset_view)
	hud.speed_requested.connect(_set_speed)
	hud.site_requested.connect(func(site_id: String) -> void: _select(["site", site_id]))
	hud.assignment_requested.connect(_assign)
	hud.build_requested.connect(func() -> void: _start_placing(_kind))
	hud.kind_requested.connect(_start_placing)
	hud.place_requested.connect(_place)
	hud.cancel_requested.connect(_cancel)
	hud.people_requested.connect(func() -> void: _select(["people"]))
	hud.invite_requested.connect(_invite)
	hud.close_requested.connect(func() -> void: _select([]))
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
		if event.type == "built":
			hud.notify("Granja terminada. Asigna a quien vaya a cultivarla." if event.kind == "farm"
				else "Refugio terminado. Ya hay casa para %d personas." % _state.housing)
		elif event.type == "day_closed":
			if event.missing > 0:
				hud.notify("Fin del día %d. Han faltado %d raciones." % [event.day, event.missing])
			else:
				hud.notify("Fin del día %d. Se han comido %d raciones." % [event.day, event.eaten])

func _refresh() -> void:
	_state = session.snapshot()
	_sync_people()
	_sync_buildings()
	hud.show_state(_state, session.speed(), Simulation.STEPS_PER_DAY)
	if _selection.is_empty():
		return
	match _selection[0]:
		"site": _show_site(_selection[1])
		"people": hud.show_community(session.describe_community())
		"placing": _show_plan()
		"person": hud.show_person(_state.villagers[_selection[1]])
		"hearth": hud.show_text("Hoguera", "Aquí se entregan la comida, la madera y la piedra.")
		"field": hud.show_text("Tierra fértil", "Pulsa Construir y elige Granja para cultivar aquí.")

func _show_site(site_id: String) -> void:
	if _state.sites.has(site_id):
		hud.show_site(session.describe(site_id))
	else:
		var building: Dictionary = _state.buildings[site_id]
		if building.kind == "farm":
			hud.show_text("Granja", "Terminada. Se podrá cultivar en un segundo.")
			return
		hud.show_text("Refugio", "Da casa a %d personas." % building.housing if building.active
			else "Terminado. Dará casa a %d personas en un segundo." % building.housing)

func _sync_people() -> void:
	for i in range(workers.size(), _state.villagers.size()):
		var worker := WORKER_SCENE.instantiate() as Worker
		worker.scale = Vector3.ONE * PERSON_SCALE
		worker.reduced_motion = _reduced_motion
		add_child(worker)
		workers.append(worker)
	for i in range(_previous.size(), _state.villagers.size()):
		_previous.append(_state.villagers[i])

func _sync_buildings() -> void:
	var present := {}
	for site_id: String in _state.sites:
		if _state.sites[site_id].has("total"):
			present[site_id] = float(_state.sites[site_id].done) / _state.sites[site_id].total
	for site_id: String in _state.buildings:
		present[site_id] = 1.0
	var removed := false
	for site_id: String in buildings.keys():
		if not present.has(site_id):
			buildings[site_id].queue_free()
			buildings.erase(site_id)
			removed = true
	var changed := present.size() != buildings.size()
	for site_id: String in present:
		if not buildings.has(site_id):
			var place: Dictionary = _state.sites.get(site_id, _state.buildings.get(site_id))
			var building := BUILDINGS[place.kind].instantiate() as Building
			add_child(building)
			building.position = Grid.to_world(place.cell)
			building.face(place.cell, place.access)
			buildings[site_id] = building
		buildings[site_id].show_progress(present[site_id])
	if changed or removed:
		var cells: Array[Vector2i] = []
		for site_id in buildings:
			cells.append(_state.sites.get(site_id, _state.buildings.get(site_id)).cell)
		island.clear_plots(cells)

func _present() -> void:
	for i in workers.size():
		workers[i].present(_previous[i], _state.villagers[i], session.step_progress())
	if marker.visible and _selection[0] == "person":
		marker.global_position = workers[_selection[1]].global_position + Vector3.UP * 1.3

func _make_placing_view() -> void:
	for kind in BUILDINGS:
		ghosts[kind] = BUILDINGS[kind].instantiate() as Building
		ghosts[kind].visible = false
		add_child(ghosts[kind])
	ghost = ghosts[_kind]
	var tile := PlaneMesh.new()
	tile.size = Vector2.ONE * Grid.CELL * 0.86
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.albedo_color = Color(0.05, 0.3, 0.32, 0.38)
	tile.material = paint
	plots.multimesh = MultiMesh.new()
	plots.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	plots.multimesh.mesh = tile
	_entrance.mesh = tile.duplicate()
	_entrance.material_override = paint.duplicate()
	_entrance.material_override.albedo_color = Color(1, 0.98, 0.85, 0.95)
	_entrance.material_override.no_depth_test = true
	_entrance.material_override.render_priority = 1
	_entrance.scale = Vector3.ONE * 0.6
	_entrance.visible = false
	add_child(_entrance)

## Opens the silhouette on the free plot closest to the hearth, better in front of it.
func _start_placing(kind: String) -> void:
	ghost.visible = false
	_kind = kind
	ghost = ghosts[kind]
	var cells := session.plots(kind)
	plots.multimesh.instance_count = cells.size()
	for i in cells.size():
		plots.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, Grid.to_world(cells[i]) + Vector3.UP * 0.05))
	_plot = _state.depot
	var nearest := INF
	for cell in cells:
		var distance := Vector2(cell).distance_squared_to(Vector2(_state.depot) + Vector2(0.4, 0.9))
		if distance < nearest and _state.villagers.all(func(person: Dictionary) -> bool: return person.cell != cell):
			nearest = distance
			_plot = cell
	_select(["placing"])

func _show_plan() -> void:
	var plan := session.preview(_kind, _plot)
	ghost.position = Grid.to_world(_plot)
	ghost.show_silhouette(plan.reason.is_empty())
	marker.global_position = ghost.position + Vector3.UP * 1.5
	_entrance.visible = plan.access != Vector2i(-1, -1)
	if _entrance.visible:
		ghost.face(_plot, plan.access)
		_entrance.position = Grid.to_world(plan.access) + Vector3.UP * 0.07
	hud.show_placing(plan)

func _place() -> void:
	var result := session.place(_next_order(), _state.revision, _kind, _plot)
	if result.accepted:
		_state = session.snapshot()
		_select(["site", result.site])
		hud.notify("Obra reservada. Envía a una persona para construirla.")
	else:
		_refresh()
		hud.explain(result.reason)

func _cancel(site_id: String, refund: Dictionary) -> void:
	var result := session.cancel(_next_order(), _state.revision, site_id, refund)
	if result.accepted:
		_select([])
		hud.notify("Obra cancelada.")
	else:
		_refresh()
		hud.explain(result.reason)

func _invite() -> void:
	var result := session.invite(_next_order(), _state.revision)
	if result.accepted:
		_refresh()
		_select(["person", result.villager - 1])
		hud.notify("Ha llegado una persona. Dale un oficio cuando quieras.")
	else:
		_refresh()
		hud.explain(result.reason)

func _next_order() -> String:
	_orders += 1
	return "ui-%d" % _orders

func _set_speed(speed: int) -> void:
	session.set_speed(speed)
	if speed > 0:
		hud.clear_notice()
	_refresh()

func _assign(site_id: String, count: int) -> void:
	var result := session.assign(_next_order(), _state.revision, site_id, count)
	_refresh()
	if not result.accepted:
		hud.explain(result.reason)
	elif session.speed() == 0:
		hud.notify("Orden confirmada. Pulsa ×1 para que avance el tiempo.")
	else:
		hud.clear_notice()

func _reduce_motion(enabled: bool) -> void:
	_reduced_motion = enabled
	island.reduced_motion = enabled
	for worker in workers:
		worker.reduced_motion = enabled

func _select(target: Array) -> void:
	_selection = target
	var placing: bool = target == ["placing"]
	ghost.visible = placing
	plots.visible = placing
	_entrance.visible = placing
	marker.visible = not target.is_empty() and target[0] != "people"
	if target.is_empty():
		hud.close_card()
		_refresh()
		return
	match target[0]:
		"site":
			var is_building := not Grid.TILES.has(target[1])
			var cells: Array[Vector2i] = []
			if is_building:
				cells.append(_state.sites.get(target[1], _state.buildings.get(target[1])).cell)
			else:
				cells = Grid.cells(Grid.TILES[target[1]])
			var center := Vector3.ZERO
			for cell in cells:
				center += Grid.to_world(cell) / cells.size()
			marker.global_position = center + Vector3.UP * (2.5 if target[1] == "forest" else (1.5 if is_building else 1.2))
		"hearth":
			marker.global_position = Grid.to_world(_state.depot) + Vector3.UP * 0.9
		"field":
			marker.global_position = Grid.to_world(target[1]) + Vector3.UP * 0.6
	_refresh()
	_present()

func _select_at(point: Vector2) -> void:
	var origin := camera.project_ray_origin(point)
	var ray := camera.project_ray_normal(point)
	if _selection == ["placing"]:
		var ground: Variant = Plane(Vector3.UP, Grid.ground(Vector2.ZERO)).intersects_ray(origin, ray)
		if ground != null:
			# The grass slopes, so the first cell gives the height for the second try.
			ground = Plane(Vector3.UP, Grid.to_world(Grid.to_cell(ground)).y).intersects_ray(origin, ray)
			_plot = Grid.to_cell(ground)
			_refresh()
		return
	var targets: Array[Array] = [[["hearth"], _bounds(Grid.to_world(_state.depot), 0.5, 0.5)]]
	for i in workers.size():
		targets.append([["person", i], _bounds(workers[i].global_position, 0.5, 1.0)])
	for site_id: String in Grid.TILES:
		for cell in Grid.cells(Grid.TILES[site_id]):
			targets.append([["site", site_id], _bounds(Grid.to_world(cell), Grid.CELL, 1.8 if site_id == "forest" else 0.7)])
	for cell in Grid.cells("F"):
		targets.append([["field", cell], _bounds(Grid.to_world(cell), Grid.CELL, 0.08)])
	for site_id in buildings:
		targets.append([["site", site_id], _bounds(buildings[site_id].position, Grid.CELL, 0.9)])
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
