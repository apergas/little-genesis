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
	"sawmill": preload("res://game/buildings/sawmill/sawmill.tscn"),
	"quarry": preload("res://game/buildings/quarry/quarry.tscn"),
	"workshop": preload("res://game/buildings/workshop/workshop.tscn"),
}
const SaveStore := preload("res://persistence/save_store.gd")
const Settings := preload("res://persistence/settings.gd")
## Longest play between two saves, in seconds.
const SAVE_EVERY := 10.0
const FIRST_HINT := "En pausa. Elige un oficio, confirma y pulsa ×1."
const PERSON_SCALE := 0.75

## Folder of the saved game. Empty to play without saving, as the tests do.
@export var save_folder := "user://partida"

@onready var island := $Island as Island
@onready var marker := $Marker as MeshInstance3D
## Work that the suggestion talks about.
@onready var pointer := $Pointer as MeshInstance3D
@onready var camera := $OrbitCamera as OrbitCamera
@onready var hud := $HUD as Hud
@onready var plots := $Plots as MultiMeshInstance3D

var session := GameSession.new()
## Null when nothing is saved.
var store: SaveStore
## Null when nothing is saved.
var settings: Settings
## Suggestions for a new player.
var _tips := true
var _advice := {}
## Why the last save failed. Empty when the game is safe.
var save_problem := ""
var _unsaved := false
var _since_save := 0.0
var _recovered := false
var workers: Array[Worker] = []
var buildings: Dictionary[String, Building] = {}
var ghosts: Dictionary[String, Building] = {}
## Silhouette of the chosen building.
var ghost: Building
var _entrance := MeshInstance3D.new()
## Plot under the silhouette while the player places a building.
var _plot := Vector2i.ZERO
var _kind := "shelter"
var _previous: Array = []
var _state := {}
## Selected target as [kind, id]. Empty without selection.
var _selection := []
var _orders := 0

func _ready() -> void:
	_state = session.snapshot()
	_make_placing_view()
	session.stepped.connect(_on_stepped)
	hud.goal_requested.connect(func() -> void: _select(["goal"]))
	hud.game_requested.connect(func() -> void: _select(["game"]))
	hud.save_requested.connect(_save_now)
	hud.change_requested.connect(func(change: String) -> void: _select([change]))
	hud.new_game_requested.connect(_start_new_game)
	hud.previous_requested.connect(_open_previous)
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
	hud.workshop_requested.connect(func() -> void: _select(["site", session.describe_research().workshop]))
	hud.upgrade_requested.connect(_start_research)
	hud.close_requested.connect(func() -> void: _select([]))
	hud.tips_changed.connect(_show_tips)
	if not save_folder.is_empty():
		settings = Settings.new(save_folder)
		_tips = settings.tips
	hud.tips.set_pressed_no_signal(_tips)
	_refresh()
	_present()
	_hint(FIRST_HINT)
	_open_saved()

func _process(delta: float) -> void:
	session.advance(delta)
	_since_save += delta
	if _unsaved and _since_save >= SAVE_EVERY:
		_save()
	_present()

func _notification(what: int) -> void:
	if not is_node_ready():
		return
	match what:
		NOTIFICATION_APPLICATION_PAUSED: _set_speed(0)
		NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_WM_GO_BACK_REQUEST, NOTIFICATION_APPLICATION_FOCUS_OUT: _save()

func _open_saved() -> void:
	if save_folder.is_empty():
		save_problem = "off"
		return
	store = SaveStore.new(save_folder)
	var found := store.load_game()
	match found.status:
		"ok", "recovered":
			_recovered = found.status == "recovered"
			session.restore(found.state)
			_show_other_game()
			hud.clear_notice()
			_select(["welcome"])
		"damaged": hud.notify("No se ha podido leer la partida guardada. Empieza una nueva.")
		"future":
			save_problem = "future"
			hud.notify(Hud.SAVE_PROBLEMS.future)

func _save() -> void:
	_since_save = 0.0
	if store == null or not _unsaved:
		return
	var problem := session.save(store)
	_unsaved = not problem.is_empty()
	if problem != save_problem:
		save_problem = problem
		if not problem.is_empty():
			hud.notify(Hud.SAVE_PROBLEMS[problem])

func _save_now() -> void:
	_unsaved = true
	_save()
	hud.notify("Partida guardada." if save_problem.is_empty() else Hud.SAVE_PROBLEMS[save_problem])
	_refresh()

func _start_new_game() -> void:
	# A game without orders is not worth the place of the previous one.
	if store != null and save_problem != "future" and _state.revision > 0 and not session.keep_as_previous(store):
		hud.notify(Hud.SAVE_PROBLEMS.write_failed)
		return
	session.restore(GameSession.WorldState.new())
	_unsaved = true
	_save()
	_show_other_game()
	_select([])
	_hint(FIRST_HINT)

func _open_previous() -> void:
	if not session.swap_previous(store):
		hud.notify("No se ha podido abrir la partida anterior.")
		return
	_unsaved = false
	_show_other_game()
	_select([])
	hud.notify("Partida anterior abierta, en pausa.")

## Every person and building on screen belongs to the game that has been left.
func _show_other_game() -> void:
	_selection = []
	for worker in workers:
		worker.queue_free()
	workers.clear()
	for site_id in buildings:
		buildings[site_id].queue_free()
	buildings.clear()
	_previous = []
	island.clear_plots([] as Array[Vector2i])
	_refresh()
	_present()

func _on_stepped(events: Array[Dictionary]) -> void:
	_previous = _state.villagers
	_unsaved = true
	_refresh()
	for event in events:
		if event.type == "built":
			match event.kind:
				"shelter": hud.notify("Refugio terminado. Ya hay casa para %d personas." % _state.housing)
				"farm": hud.notify("Granja terminada. Asigna a quien vaya a cultivarla.")
				"sawmill": hud.notify("Aserradero terminado. Pulsa Bosque para asignar a quien trabaje en él.")
				"workshop": hud.notify("Taller terminado. Pulsa Mejoras para elegir la primera.")
				"quarry": hud.notify("Cantera terminada. Pulsa Roca para asignar a quien trabaje en ella.")
		elif event.type == "day_closed":
			if event.missing > 0:
				hud.notify("Fin del día %d. Han faltado %d raciones." % [event.day, event.missing])
			elif _state.stock.food < _state.daily_food:
				hud.notify("Fin del día %d. Quedan %d raciones y mañana harán falta %d." % [event.day, _state.stock.food, _state.daily_food])
			else:
				hud.notify("Fin del día %d. Se han comido %d raciones." % [event.day, event.eaten])
		elif event.type == "researched":
			hud.notify("%s lista. Cuenta desde el próximo viaje." % Hud.UPGRADES[event.upgrade])
		elif event.type == "goal_reached":
			hud.notify("Objetivo conseguido. Tu comunidad es estable. Puedes seguir jugando.")

func _refresh() -> void:
	_state = session.snapshot()
	_sync_people()
	_sync_buildings()
	hud.show_state(_state, session.speed(), Simulation.STEPS_PER_DAY)
	_advice = session.describe_advice() if _tips else {}
	hud.show_tip(_advice, session.speed())
	if _selection.is_empty():
		return
	match _selection[0]:
		"site": _show_site(_selection[1])
		"people": hud.show_community(session.describe_community())
		"placing": _show_plan()
		"goal": hud.show_goal(session.describe_goal())
		"game": hud.show_game(save_problem, store != null and store.has_previous())
		"new", "previous": hud.show_change(_selection[0])
		"welcome": hud.show_welcome(_state, Simulation.STEPS_PER_DAY, _recovered)
		"person": hud.show_person(_state.villagers[_selection[1]])
		"hearth": hud.show_text("Hoguera", "Aquí se entregan la comida, la madera y la piedra.")
		"field": hud.show_text("Tierra fértil", "Pulsa Construir y elige Granja para cultivar aquí.")

func _show_site(site_id: String) -> void:
	if site_id == session.describe_research().workshop and _state.research.is_empty():
		hud.show_upgrades(session.describe_research())
	elif _state.sites.has(site_id):
		hud.show_site(session.describe(site_id))
	else:
		var building: Dictionary = _state.buildings[site_id]
		if building.kind != "shelter":
			hud.show_text(Hud.SITES[building.kind], "La obra ha terminado. Se podrá trabajar en un segundo.")
			return
		hud.show_text("Refugio", "Da casa a %d personas." % building.housing if building.active
			else "Terminado. Dará casa a %d personas en un segundo." % building.housing)

func _sync_people() -> void:
	for i in range(workers.size(), _state.villagers.size()):
		var worker := WORKER_SCENE.instantiate() as Worker
		worker.scale = Vector3.ONE * PERSON_SCALE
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
	_point_at_work()
	for i in workers.size():
		workers[i].present(_previous[i], _state.villagers[i], session.step_progress())
	if marker.visible and _selection[0] == "person":
		marker.global_position = workers[_selection[1]].global_position + Vector3.UP * 1.3

## Works have no button, so the suggestion needs an arrow over them until their card is open.
func _point_at_work() -> void:
	var site_id: String = _advice.get("site", "")
	pointer.visible = hud.tip.visible and _advice.id == "send" and _state.sites[site_id].has("total") \
		and _selection != ["site", site_id]
	if pointer.visible:
		var built: float = float(_state.sites[site_id].done) / _state.sites[site_id].total
		pointer.position = buildings[site_id].position + Vector3.UP * (lerpf(0.7, 1.7, built) + sin(Time.get_ticks_msec() / 250.0) * 0.12)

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
		_keep_order()
		_state = session.snapshot()
		_select(["site", result.site])
		_hint("Obra reservada. Envía a una persona para construirla.")
	else:
		_refresh()
		hud.explain(result.reason)

func _start_research(upgrade: String) -> void:
	var result := session.start_research(_next_order(), _state.revision, upgrade)
	if result.accepted:
		_keep_order()
		_select(["site", result.site])
		hud.notify("Mejora elegida. Envía a una persona al taller.")
	else:
		_refresh()
		hud.explain(result.reason)

func _cancel(site_id: String, refund: Dictionary) -> void:
	if site_id == session.describe_research().workshop:
		_cancel_research(refund)
		return
	var result := session.cancel(_next_order(), _state.revision, site_id, refund)
	if result.accepted:
		_keep_order()
		_select([])
		hud.notify("Obra cancelada.")
	else:
		_refresh()
		hud.explain(result.reason)

func _cancel_research(refund: Dictionary) -> void:
	var result := session.cancel_research(_next_order(), _state.revision, refund)
	if result.accepted:
		_keep_order()
	_refresh()
	if result.accepted:
		hud.notify("Mejora cancelada.")
	else:
		hud.explain(result.reason)

func _invite() -> void:
	var result := session.invite(_next_order(), _state.revision)
	if result.accepted:
		_keep_order()
		_refresh()
		_select(["person", result.villager - 1])
		hud.notify("Ha llegado una persona. Dale un oficio cuando quieras.")
	else:
		_refresh()
		hud.explain(result.reason)

## The revision keeps the orders apart from the ones given before opening a saved game.
func _next_order() -> String:
	_orders += 1
	return "ui-%d-%d" % [_state.revision, _orders]

func _keep_order() -> void:
	_unsaved = true
	_save()

func _set_speed(speed: int) -> void:
	session.set_speed(speed)
	if speed > 0:
		hud.clear_notice()
		if _selection == ["welcome"]:
			_select([])
	else:
		_save()
	_refresh()

func _assign(site_id: String, count: int) -> void:
	var result := session.assign(_next_order(), _state.revision, site_id, count)
	if result.accepted:
		_keep_order()
	_refresh()
	if not result.accepted:
		hud.explain(result.reason)
	elif session.speed() == 0:
		_hint("Orden confirmada. Pulsa ×1 para que avance el tiempo.")
	else:
		hud.clear_notice()

## The suggestion on screen already says what comes next.
func _hint(text: String) -> void:
	if not hud.tip.visible:
		hud.notify(text)

func _show_tips(enabled: bool) -> void:
	_tips = enabled
	hud.tips.set_pressed_no_signal(enabled)
	if settings != null:
		settings.tips = enabled
		settings.save()
	hud.clear_notice()
	_refresh()
	if not enabled:
		hud.notify("Puedes recuperar las sugerencias en Partida.")

func _select(target: Array) -> void:
	_selection = target
	var placing: bool = target == ["placing"]
	ghost.visible = placing
	plots.visible = placing
	_entrance.visible = placing
	marker.visible = not target.is_empty() and target[0] in ["site", "person", "hearth", "field", "placing"]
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
