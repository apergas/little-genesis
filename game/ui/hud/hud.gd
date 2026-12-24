extends CanvasLayer
## Shows the confirmed state and collects intentions. It gives no orders by itself.

signal reset_requested()
signal speed_requested(speed: int)
signal site_requested(site_id: String)
signal assignment_requested(site_id: String, count: int)
signal build_requested()
signal kind_requested(kind: String)
signal place_requested()
signal cancel_requested(site_id: String, refund: Dictionary)
signal people_requested()
signal invite_requested()
signal close_requested()
signal motion_reduced(enabled: bool)

const MAX_WIDTH := 520.0
const NOTICE_SECONDS := 6.0
const SITES := {"fruit": "Frutos", "forest": "Bosque", "rock": "Roca", "shelter": "Refugio", "farm": "Granja"}
const RESOURCES := {"food": "comida", "wood": "madera", "stone": "piedra"}
const REASONS := {
	"stale_revision": "La situación ha cambiado. Revisa la cantidad y confirma otra vez.",
	"not_enough_people": "No hay bastantes personas libres.",
	"over_capacity": "No quedan más plazas.",
	"refund_changed": "La devolución ha cambiado. Revísala y confirma otra vez.",
	"not_enough_materials": "Faltan materiales para empezar.",
	"not_buildable": "Aquí no se puede construir. Elige una casilla marcada.",
	"fertile_land": "La tierra fértil se guarda para las granjas.",
	"needs_fertile_land": "La granja necesita tierra fértil. Elige una casilla marcada.",
	"no_fertile_land": "Ya hay una granja en cada casilla fértil.",
	"needed_access": "Esta casilla da paso a un puesto o a un edificio.",
	"no_route": "No hay camino hasta esta casilla.",
	"blocks_path": "Aquí cortaría el paso a alguien.",
	"occupied": "Hay una persona en esta casilla.",
	"community_limit": "Ya hay refugios suficientes para diez personas.",
	"community_full": "La comunidad ha llegado a diez personas.",
	"no_housing": "Falta una plaza libre. Construye un refugio.",
	"missing_rations": "Ayer faltó comida. Podrás invitar tras un día con raciones para todos.",
}

@onready var root := $Root as Control
@onready var top := $Root/Top as Control
@onready var bottom := $Root/Bottom as Control
@onready var food := $Root/Top/Stock/Row/Food as Label
@onready var wood := $Root/Top/Stock/Row/Wood as Label
@onready var stone := $Root/Top/Stock/Row/Stone as Label
@onready var people := $Root/Top/Stock/Row/People as Label
@onready var pause := $Root/Top/Bar/Pause as Button
@onready var normal := $Root/Top/Bar/Normal as Button
@onready var fast := $Root/Top/Bar/Fast as Button
@onready var day := $Root/Top/Bar/Day as Label
@onready var recenter := $Root/Top/Bar/Recenter as Button
@onready var notice := $Root/Top/Notice as Label
@onready var card := $Root/Bottom/Card as Control
@onready var title := $Root/Bottom/Card/Column/Title as Label
@onready var info := $Root/Bottom/Card/Column/Info as Label
@onready var kinds := $Root/Bottom/Card/Column/Kinds as Control
@onready var shelter_kind := $Root/Bottom/Card/Column/Kinds/Shelter as Button
@onready var farm_kind := $Root/Bottom/Card/Column/Kinds/Farm as Button
@onready var draft := $Root/Bottom/Card/Column/Draft as Control
@onready var less := $Root/Bottom/Card/Column/Draft/Less as Button
@onready var count := $Root/Bottom/Card/Column/Draft/Count as Label
@onready var more := $Root/Bottom/Card/Column/Draft/More as Button
@onready var confirm := $Root/Bottom/Card/Column/Draft/Confirm as Button
@onready var actions := $Root/Bottom/Card/Column/Actions as Control
@onready var secondary := $Root/Bottom/Card/Column/Actions/Secondary as Button
@onready var primary := $Root/Bottom/Card/Column/Actions/Primary as Button
@onready var jobs := $Root/Bottom/Jobs as Control
@onready var growth := $Root/Bottom/Growth as Control
@onready var build := $Root/Bottom/Growth/Build as Button
@onready var farm := $Root/Bottom/Growth/Farm as Button
@onready var people_button := $Root/Bottom/Growth/People as Button
@onready var fruit := $Root/Bottom/Jobs/Fruit as Button
@onready var forest := $Root/Bottom/Jobs/Forest as Button
@onready var rock := $Root/Bottom/Jobs/Rock as Button
@onready var reduce := $Root/Bottom/Reduce as CheckButton

var _report := {}
var _farms: Array[String] = []
var _wanted := 0
## What the action buttons answer to: "", "placing", "work", "cancelling" or "people".
var _mode := ""
var _notice_left := 0.0

func _ready() -> void:
	get_viewport().size_changed.connect(layout)
	recenter.pressed.connect(reset_requested.emit)
	reduce.toggled.connect(motion_reduced.emit)
	for entry: Array in [[pause, 0], [normal, 1], [fast, 2]]:
		(entry[0] as Button).pressed.connect(speed_requested.emit.bind(entry[1]))
	for entry: Array in [[fruit, "fruit"], [forest, "forest"], [rock, "rock"]]:
		(entry[0] as Button).pressed.connect(site_requested.emit.bind(entry[1]))
	less.pressed.connect(_change_draft.bind(-1))
	more.pressed.connect(_change_draft.bind(1))
	confirm.pressed.connect(_confirm)
	primary.pressed.connect(_act.bind(true))
	secondary.pressed.connect(_act.bind(false))
	build.pressed.connect(build_requested.emit)
	shelter_kind.pressed.connect(kind_requested.emit.bind("shelter"))
	farm_kind.pressed.connect(kind_requested.emit.bind("farm"))
	farm.pressed.connect(_open_next_farm)
	people_button.pressed.connect(people_requested.emit)
	layout()

func _process(delta: float) -> void:
	if _notice_left > 0.0:
		_notice_left -= delta
		if _notice_left <= 0.0:
			notice.visible = false

func layout() -> void:
	var size := get_viewport().get_visible_rect().size
	var margin := Vector4(12, 12, 12, 12)
	if OS.has_feature("mobile"):
		var safe := DisplayServer.get_display_safe_area()
		var scale_factor := size / Vector2(get_window().size)
		var start := Vector2(safe.position) * scale_factor
		var end := size - Vector2(safe.end) * scale_factor
		margin += Vector4(start.x, start.y, end.x, end.y)
	# Keep the controls together on wide windows.
	var spare := maxf(size.x - margin.x - margin.z - MAX_WIDTH, 0.0) / 2.0
	root.offset_left = margin.x + spare
	root.offset_top = margin.y
	root.offset_right = -margin.z - spare
	root.offset_bottom = -margin.w

func show_state(state: Dictionary, speed: int, steps_per_day: int) -> void:
	food.text = "Comida %d" % state.stock.food
	wood.text = "Madera %d" % state.stock.wood
	stone.text = "Piedra %d" % state.stock.stone
	people.text = "Libres %d/%d" % [state.population.free, state.villagers.size()]
	people_button.text = "Habitantes %d/%d" % [state.villagers.size(), state.housing]
	day.text = "Día %d" % (floori(state.step / float(steps_per_day)) + 1)
	pause.set_pressed_no_signal(speed == 0)
	normal.set_pressed_no_signal(speed == 1)
	fast.set_pressed_no_signal(speed == 2)
	for entry: Array in [[fruit, "fruit"], [forest, "forest"], [rock, "rock"]]:
		var site: Dictionary = state.sites[entry[1]]
		(entry[0] as Button).text = "%s %d/%d" % [SITES[entry[1]], site.assigned, site.capacity]
	_farms.clear()
	var farmers := 0
	var places := 0
	for site_id: String in state.sites:
		var site: Dictionary = state.sites[site_id]
		if site.get("kind", "") == "farm" and not site.has("total"):
			_farms.append(site_id)
			farmers += site.assigned
			places += site.capacity
	farm.visible = not _farms.is_empty()
	farm.text = "Granja %d/%d" % [farmers, places]

## With several farms, each press shows the next one.
func _open_next_farm() -> void:
	site_requested.emit(_farms[(_farms.find(_report.get("site", "")) + 1) % _farms.size()])

## Refreshes the card and keeps the amount being edited while the site is the same.
func show_site(report: Dictionary) -> void:
	var same: bool = card.visible and _report.get("site", "") == report.site
	if not same or _wanted == _report.assigned:
		_wanted = report.assigned
	_report = report
	_wanted = clampi(_wanted, 0, report.maximum)
	if report.has("total"):
		if not same:
			_mode = "work"
		_show_work()
		return
	title.text = "%s · %d de %d plazas" % [SITES[report.kind], report.assigned, report.capacity]
	var lines: Array[String] = []
	if report.trip_steps < 0:
		lines.append("Sin camino hasta la hoguera.")
	else:
		lines.append("%d de %s por viaje. Ida, trabajo y vuelta a la hoguera, %d s." % [
			report.yield, RESOURCES[report.resource], report.trip_steps])
	if report.kind == "farm":
		lines.append(_water_text(report))
	if report.waiting == "no_route":
		lines.append("En espera porque no hay camino. La orden sigue vigente.")
	elif report.next_delivery >= 0:
		lines.append("Próxima entrega en %d s." % report.next_delivery)
	else:
		lines.append("Nadie trabaja aquí.")
	info.text = "\n".join(lines)
	_open("", true)

## The harvest of the land and the part that comes from the water, apart.
func _water_text(report: Dictionary) -> String:
	return ("Incluye %d por el agua." if report.near_water else "Junto al agua, %d más.") % report.water_bonus

func _show_work() -> void:
	title.text = "Obra · %s" % SITES[_report.kind]
	if _mode == "cancelling":
		info.text = "Si cancelas la obra recuperas %s y la casilla queda libre." % _amounts(_report.refund)
		_open("cancelling", false, "Sí, cancelar", "Volver")
		return
	var lines: Array[String] = ["%d de %d s de trabajo hechos." % [_report.done, _report.total]]
	if _report.assigned == 0:
		lines.append("Espera a que envíes a una persona.")
	elif _report.waiting == "no_route":
		lines.append("En espera porque no hay camino. La orden sigue vigente.")
	else:
		lines.append("Estará lista en %d s." % _report.remaining)
	info.text = "\n".join(lines)
	_open("work", true, "", "Cancelar obra")

## Forecast of a building before the player confirms it.
func show_placing(plan: Dictionary) -> void:
	_report = {}
	title.text = "Construir · %s" % SITES[plan.kind]
	shelter_kind.set_pressed_no_signal(plan.kind == "shelter")
	farm_kind.set_pressed_no_signal(plan.kind == "farm")
	var lines: Array[String] = ["%s, %d s de trabajo." % [_amounts(plan.cost), plan.steps]]
	if plan.housing > 0:
		lines.append("Da casa a %d personas más." % plan.housing)
	elif plan.reason in ["", "not_enough_materials"]:
		lines.append("%d de comida cada %d s. %s" % [plan.yield, plan.trip_steps, _water_text(plan)])
	lines.append("Toca otra casilla para cambiar de sitio." if plan.reason.is_empty() else REASONS[plan.reason])
	info.text = "\n".join(lines)
	_open("placing", false, "Construir aquí", "Salir", not plan.reason.is_empty())

func show_community(report: Dictionary) -> void:
	_report = {}
	title.text = "Habitantes · %d de %d plazas" % [report.population, report.housing]
	var lines: Array[String] = ["Con una persona más se comerán %d raciones al día. Hay %d." % [
		report.population + 1, report.food]]
	if report.reason == "not_enough_food":
		lines.append("Hacen falta %d de comida, para dos días." % report.needed_food)
	elif not report.reason.is_empty():
		lines.append(REASONS[report.reason])
	else:
		lines.append("Llegará a la hoguera sin oficio.")
	info.text = "\n".join(lines)
	_open("people", false, "Invitar", "Cerrar", not report.reason.is_empty())

func show_text(heading: String, body: String) -> void:
	_report = {}
	title.text = heading
	info.text = body
	_open("", false)

func _open(mode: String, with_draft: bool, primary_text := "", secondary_text := "", blocked := false) -> void:
	_mode = mode
	kinds.visible = mode == "placing"
	# The map has to stay in sight to choose a plot.
	_show_menu(mode != "placing")
	draft.visible = with_draft
	actions.visible = not secondary_text.is_empty()
	primary.visible = not primary_text.is_empty()
	primary.text = primary_text
	primary.disabled = blocked
	secondary.text = secondary_text
	card.visible = true
	# The card needs the room on a phone.
	reduce.visible = false
	if with_draft:
		_refresh_draft()

## The mode changes with the result, so a second tap finds nothing to confirm.
func _act(accepted: bool) -> void:
	match [_mode, accepted]:
		["placing", true]: place_requested.emit()
		["people", true]: invite_requested.emit()
		["cancelling", true]: cancel_requested.emit(_report.site, _report.refund)
		["work", false], ["cancelling", false]:
			_mode = "cancelling" if _mode == "work" else "work"
			_show_work()
		["placing", false], ["people", false]: close_requested.emit()

func _amounts(goods: Dictionary) -> String:
	var parts: Array[String] = []
	for resource: String in goods:
		if goods[resource] > 0:
			parts.append("%d de %s" % [goods[resource], RESOURCES[resource]])
	return " y ".join(parts) if not parts.is_empty() else "cero materiales"

func show_person(person: Dictionary) -> void:
	var body := "Libre. Elige un oficio para darle trabajo."
	if not person.site.is_empty():
		var building: bool = person.building
		if building:
			body = "Construye una granja." if person.kind == "farm" else "Construye un refugio."
		else:
			body = "Trabaja en %s." % SITES[person.kind].to_lower()
		if person.status == "retiring":
			body = "Entrega su última carga y queda libre."
		elif person.waiting == "no_route":
			body += " Espera porque no hay camino."
		elif person.work_done > 0:
			body += " Está trabajando." if building else " Está recogiendo."
		elif person.cargo == 0:
			body += " Va de camino."
	if person.cargo > 0:
		body += "\nLleva %d de %s a la hoguera." % [person.cargo, RESOURCES[person.resource]]
	show_text("Habitante %d" % person.id, body)

func _show_menu(shown: bool) -> void:
	jobs.visible = shown
	growth.visible = shown

func close_card() -> void:
	_show_menu(true)
	card.visible = false
	reduce.visible = true
	_mode = ""
	_report = {}

func notify(text: String) -> void:
	notice.text = text
	notice.visible = true
	_notice_left = NOTICE_SECONDS

func clear_notice() -> void:
	notice.visible = false

func explain(reason: String) -> void:
	notify(REASONS.get(reason, "No se ha podido aplicar la orden."))

func _change_draft(amount: int) -> void:
	_wanted = clampi(_wanted + amount, 0, _report.maximum)
	_refresh_draft()

func _refresh_draft() -> void:
	count.text = str(_wanted)
	less.disabled = _wanted == 0
	more.disabled = _wanted >= _report.maximum
	confirm.disabled = _wanted == _report.assigned

func _confirm() -> void:
	if not _report.is_empty() and _wanted != _report.assigned:
		assignment_requested.emit(_report.site, _wanted)
