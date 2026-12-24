extends CanvasLayer
## Shows the confirmed state and collects intentions. It gives no orders by itself.

signal reset_requested()
signal speed_requested(speed: int)
signal site_requested(site_id: String)
signal assignment_requested(site_id: String, count: int)
signal motion_reduced(enabled: bool)

const MAX_WIDTH := 520.0
const NOTICE_SECONDS := 6.0
const SITES := {"fruit": "Frutos", "forest": "Bosque", "rock": "Roca"}
const RESOURCES := {"food": "comida", "wood": "madera", "stone": "piedra"}
const REASONS := {
	"stale_revision": "La situación ha cambiado. Revisa la cantidad y confirma otra vez.",
	"not_enough_people": "No hay bastantes personas libres.",
	"over_capacity": "No quedan más plazas.",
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
@onready var draft := $Root/Bottom/Card/Column/Draft as Control
@onready var less := $Root/Bottom/Card/Column/Draft/Less as Button
@onready var count := $Root/Bottom/Card/Column/Draft/Count as Label
@onready var more := $Root/Bottom/Card/Column/Draft/More as Button
@onready var confirm := $Root/Bottom/Card/Column/Draft/Confirm as Button
@onready var fruit := $Root/Bottom/Jobs/Fruit as Button
@onready var forest := $Root/Bottom/Jobs/Forest as Button
@onready var rock := $Root/Bottom/Jobs/Rock as Button
@onready var reduce := $Root/Bottom/Reduce as CheckButton

var _report := {}
var _wanted := 0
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
	day.text = "Día %d" % (floori(state.step / float(steps_per_day)) + 1)
	pause.set_pressed_no_signal(speed == 0)
	normal.set_pressed_no_signal(speed == 1)
	fast.set_pressed_no_signal(speed == 2)
	for entry: Array in [[fruit, "fruit"], [forest, "forest"], [rock, "rock"]]:
		var site: Dictionary = state.sites[entry[1]]
		(entry[0] as Button).text = "%s %d/%d" % [SITES[entry[1]], site.assigned, site.capacity]

## Refreshes the card and keeps the amount being edited while the site is the same.
func show_site(report: Dictionary) -> void:
	var same: bool = card.visible and draft.visible and _report.get("site", "") == report.site
	if not same or _wanted == _report.assigned:
		_wanted = report.assigned
	_report = report
	_wanted = clampi(_wanted, 0, report.maximum)
	title.text = "%s · %d de %d plazas" % [SITES[report.site], report.assigned, report.capacity]
	var lines: Array[String] = []
	if report.trip_steps < 0:
		lines.append("Sin camino hasta la hoguera.")
	else:
		lines.append("%d de %s por viaje. Ida, trabajo y vuelta a la hoguera, %d s." % [
			report.yield, RESOURCES[report.resource], report.trip_steps])
	if report.waiting == "no_route":
		lines.append("En espera porque no hay camino. La orden sigue vigente.")
	elif report.next_delivery >= 0:
		lines.append("Próxima entrega en %d s." % report.next_delivery)
	else:
		lines.append("Nadie trabaja aquí.")
	info.text = "\n".join(lines)
	draft.visible = true
	card.visible = true
	_refresh_draft()

func show_text(heading: String, body: String) -> void:
	_report = {}
	title.text = heading
	info.text = body
	draft.visible = false
	card.visible = true

func show_person(person: Dictionary) -> void:
	var body := "Libre. Elige un oficio para darle trabajo."
	if not person.site.is_empty():
		body = "Trabaja en %s." % SITES[person.site].to_lower()
		if person.status == "retiring":
			body = "Entrega su última carga y queda libre."
		elif person.waiting == "no_route":
			body += " Espera porque no hay camino."
		elif person.work_done > 0:
			body += " Está recogiendo."
		elif person.cargo == 0:
			body += " Va de camino."
	if person.cargo > 0:
		body += "\nLleva %d de %s a la hoguera." % [person.cargo, RESOURCES[person.resource]]
	show_text("Habitante %d" % person.id, body)

func close_card() -> void:
	card.visible = false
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
