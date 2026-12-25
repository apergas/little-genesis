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
signal workshop_requested()
## Confirms the upgrade on the card.
signal upgrade_requested(upgrade: String)
signal invite_requested()
signal close_requested()
signal goal_requested()
signal game_requested()
signal save_requested()
## Asks for the confirmation card of "new" or "previous".
signal change_requested(change: String)
signal new_game_requested()
signal previous_requested()
signal tips_changed(enabled: bool)

const MAX_WIDTH := 520.0
const NOTICE_SECONDS := 6.0
const SITES := {"fruit": "Frutos", "forest": "Bosque", "rock": "Roca", "shelter": "Refugio", "farm": "Granja",
	"sawmill": "Aserradero", "quarry": "Cantera", "workshop": "Taller"}
## The same with its article, to complete a sentence.
const WORKS := {"shelter": "el refugio", "farm": "la granja", "sawmill": "el aserradero", "quarry": "la cantera", "workshop": "el taller"}
const RESOURCES := {"food": "comida", "wood": "madera", "stone": "piedra"}
const UPGRADES := {"axe": "Hacha reforzada", "irrigation": "Riego", "saddlebags": "Alforjas"}
const UPGRADE_EFFECTS := {
	"axe": "Trabajar la madera dura 2 s menos por viaje.",
	"irrigation": "Las granjas sin agua al lado dan 1 comida más por viaje.",
	"saddlebags": "Traen 1 más por viaje si el puesto está a 4 pasos o más de la hoguera.",
}
## Buildings that a suggestion talks about.
const ADVISED := {"shelter": "El refugio", "farm": "La granja", "workshop": "El taller", "upgrade": "La primera mejora"}
const ADVISED_OF := {"shelter": "del refugio", "farm": "de la granja", "workshop": "del taller"}
const ADVISED_NEW := {
	"shelter": "Ya puedes levantar un refugio.",
	"farm": "Ya puedes levantar una granja.",
	"workshop": "Un taller permite preparar mejoras y ya puedes levantarlo.",
}
const REASONS := {
	"researched": "Ya la tienes.",
	"no_workshop": "Hace falta un taller.",
	"researching": "Ya se prepara otra mejora.",
	"needs_axe": "Antes hace falta el hacha reforzada.",
	"no_research": "Elige antes una mejora.",
	"one_workshop": "Con un taller basta.",
	"stale_revision": "La situación ha cambiado. Revisa la cantidad y confirma otra vez.",
	"not_enough_people": "No hay bastantes personas libres.",
	"over_capacity": "No quedan más plazas.",
	"refund_changed": "La devolución ha cambiado. Revísala y confirma otra vez.",
	"not_enough_materials": "Faltan materiales para empezar.",
	"not_buildable": "Aquí no se puede construir. Elige una casilla marcada.",
	"fertile_land": "La tierra fértil se guarda para las granjas.",
	"needs_fertile_land": "La granja necesita tierra fértil. Elige una casilla marcada.",
	"no_fertile_land": "Ya hay una granja en cada casilla fértil.",
	"needs_forest": "El aserradero va junto al bosque. Elige una casilla marcada.",
	"needs_rock": "La cantera va junto a la roca. Elige una casilla marcada.",
	"already_built": "Ya tienes uno. Otro compartiría las mismas dos plazas.",
	"last_sawmill": "Es la última casilla para un aserradero.",
	"last_quarry": "Es la última casilla para una cantera.",
	"shared_places": "Solo caben dos personas en total. Retira antes a alguien.",
	"needed_access": "Esta casilla da paso a un puesto o a un edificio.",
	"no_route": "No hay camino hasta esta casilla.",
	"blocks_path": "Aquí cortaría el paso a alguien.",
	"occupied": "Hay una persona en esta casilla.",
	"community_limit": "Ya hay refugios suficientes para diez personas.",
	"community_full": "La comunidad ha llegado a diez personas.",
	"no_housing": "Falta una plaza libre. Construye un refugio.",
	"missing_rations": "Ayer faltó comida. Podrás invitar tras un día con raciones para todos.",
}

## Where each job is, to complete a sentence.
const PLACES := {"fruit": "los frutos", "forest": "el bosque", "rock": "la roca", "farm": "la granja",
	"sawmill": "el aserradero", "quarry": "la cantera", "shelter": "la obra del refugio", "workshop": "el taller"}
## Cards that need the whole screen or an answer first.
const WITHOUT_TIP: Array[String] = ["placing", "upgrades", "cancelling", "new", "previous", "welcome"]

const SAVE_PROBLEMS := {
	"write_failed": "No se ha podido guardar. Libera espacio y pulsa Guardar ahora.",
	"future": "La partida guardada es de una versión más nueva. Actualiza el juego para abrirla. Lo que juegues ahora no se guardará.",
	"off": "Esta partida no se guarda.",
}

## Border of the button that the suggestion talks about.
@export var suggested_style: StyleBox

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
@onready var tip := $Root/Top/Tip as Control
@onready var tip_text := $Root/Top/Tip/Row/Text as Label
@onready var skip := $Root/Top/Tip/Row/Skip as Button
@onready var notice := $Root/Top/Notice as Label
@onready var card := $Root/Bottom/Card as Control
@onready var title := $Root/Bottom/Card/Column/Title as Label
@onready var info := $Root/Bottom/Card/Column/Info as Label
@onready var kinds := $Root/Bottom/Card/Column/Kinds as Control
@onready var shelter_kind := $Root/Bottom/Card/Column/Kinds/Shelter as Button
@onready var farm_kind := $Root/Bottom/Card/Column/Kinds/Farm as Button
@onready var sawmill_kind := $Root/Bottom/Card/Column/Kinds/Sawmill as Button
@onready var quarry_kind := $Root/Bottom/Card/Column/Kinds/Quarry as Button
@onready var workshop_kind := $Root/Bottom/Card/Column/Kinds/Workshop as Button
@onready var upgrades := $Root/Bottom/Card/Column/Upgrades as Control
@onready var axe := $Root/Bottom/Card/Column/Upgrades/Axe as Button
@onready var irrigation := $Root/Bottom/Card/Column/Upgrades/Irrigation as Button
@onready var saddlebags := $Root/Bottom/Card/Column/Upgrades/Saddlebags as Button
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
@onready var options := $Root/Bottom/Options as Control
@onready var goal := $Root/Bottom/Options/Goal as Button
@onready var improve := $Root/Bottom/Options/Improve as Button
@onready var game := $Root/Bottom/Options/Game as Button
@onready var menu := $Root/Bottom/Card/Column/Menu as Control
@onready var tips := $Root/Bottom/Card/Column/Menu/Tips as CheckButton
@onready var new_game := $Root/Bottom/Card/Column/Menu/Games/New as Button
@onready var previous := $Root/Bottom/Card/Column/Menu/Games/Previous as Button

var _report := {}
var _farms: Array[String] = []
## Jobs that each button of the bar opens in turn.
var _jobs: Dictionary[Button, Array] = {}
var _wanted := 0
## What the action buttons answer to: "", "placing", "work", "cancelling", "people",
## "goal", "game", "upgrades", "new", "previous" or "welcome".
var _mode := ""
var _notice_left := 0.0
## Upgrades as last described, and the one on the card.
var _catalogue := {}
var _upgrade := "axe"
var _suggested: Button
var _suggested_site := ""

func _ready() -> void:
	get_viewport().size_changed.connect(layout)
	recenter.pressed.connect(reset_requested.emit)
	tips.toggled.connect(tips_changed.emit)
	skip.pressed.connect(tips_changed.emit.bind(false))
	for entry: Array in [[pause, 0], [normal, 1], [fast, 2]]:
		(entry[0] as Button).pressed.connect(speed_requested.emit.bind(entry[1]))
	for button: Button in [fruit, forest, rock]:
		button.pressed.connect(_open_job.bind(button))
	less.pressed.connect(_change_draft.bind(-1))
	more.pressed.connect(_change_draft.bind(1))
	confirm.pressed.connect(_confirm)
	primary.pressed.connect(_act.bind(true))
	secondary.pressed.connect(_act.bind(false))
	build.pressed.connect(build_requested.emit)
	for entry: Array in [[shelter_kind, "shelter"], [farm_kind, "farm"], [sawmill_kind, "sawmill"], [quarry_kind, "quarry"], [workshop_kind, "workshop"]]:
		(entry[0] as Button).pressed.connect(kind_requested.emit.bind(entry[1]))
	for entry: Array in [[axe, "axe"], [irrigation, "irrigation"], [saddlebags, "saddlebags"]]:
		(entry[0] as Button).pressed.connect(_choose_upgrade.bind(entry[1]))
	improve.pressed.connect(workshop_requested.emit)
	farm.pressed.connect(_open_next_farm)
	goal.pressed.connect(goal_requested.emit)
	game.pressed.connect(game_requested.emit)
	new_game.pressed.connect(change_requested.emit.bind("new"))
	previous.pressed.connect(change_requested.emit.bind("previous"))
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
	goal.text = "Objetivo logrado" if state.goal_reached else "Objetivo %d/%d" % [state.goal_streak, state.goal_days]
	day.text = "Día %d" % (floori(state.step / float(steps_per_day)) + 1)
	pause.set_pressed_no_signal(speed == 0)
	normal.set_pressed_no_signal(speed == 1)
	fast.set_pressed_no_signal(speed == 2)
	for entry: Array in [[fruit, "fruit"], [forest, "forest"], [rock, "rock"]]:
		var ids: Array[String] = [entry[1]]
		var assigned: int = state.sites[entry[1]].assigned
		var places: int = state.sites[entry[1]].capacity
		for site_id: String in state.sites:
			if site_id != entry[1] and state.sites[site_id].source == entry[1]:
				ids.push_front(site_id)
				assigned += state.sites[site_id].assigned
				places = maxi(places, state.sites[site_id].capacity)
		_jobs[entry[0]] = ids
		(entry[0] as Button).text = "%s %d/%d" % [SITES[entry[1]], assigned, places]
	improve.visible = state.buildings.values().any(func(building: Dictionary) -> bool:
		return building.kind == "workshop" and building.active)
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

## Suggests the next action without giving it. An empty advice hides the panel.
func show_tip(advice: Dictionary, speed: int) -> void:
	var target: Button = null
	var bar := {"fruit": fruit, "forest": forest, "sawmill": forest, "rock": rock, "quarry": rock, "farm": farm, "workshop": improve}
	_suggested_site = advice.get("site", "")
	var id: String = advice.get("id", "")
	if speed == 0 and (id == "hold" or id.begins_with("wait")):
		id = "resume"
	elif speed > 0 and id == "start":
		id = ""
	match id:
		"send":
			if advice.kind == "shelter" or (advice.kind == "farm" and not _farms.has(advice.site)) or (advice.kind == "workshop" and not improve.visible):
				tip_text.text = "Toca la obra %s bajo la flecha, elige una persona con + y confirma." % ADVISED_OF[advice.kind]
			elif advice.kind == "workshop":
				target = improve
				tip_text.text = "La mejora necesita a alguien. Pulsa Mejoras, elige una persona con + y confirma."
			else:
				target = bar[advice.kind]
				tip_text.text = "Pulsa %s, elige una persona más con + y confirma." % _label(target)
			if advice.hungry:
				tip_text.text = "La comida no alcanza. " + tip_text.text
		"release":
			target = bar[advice.kind]
			tip_text.text = "%s Pulsa %s, baja a %d con − y confirma." % [
				"La comida no alcanza." if advice.hungry else "Hace falta alguien en %s." % PLACES[advice.target], _label(target), advice.left]
		"build":
			target = build
			tip_text.text = "%s Pulsa Construir y elige una casilla." % ADVISED_NEW[advice.kind]
		"invite":
			target = people_button
			tip_text.text = "Hay casa y comida para alguien más. Pulsa Habitantes para invitar."
		"start":
			target = normal
			tip_text.text = "Pulsa ×1 para que pase el tiempo y empiece el trabajo."
		"resume":
			target = normal
			tip_text.text = "El tiempo está parado. Pulsa ×1 para seguir."
		"wait_goods": tip_text.text = "%s necesita %d de %s. Hay %d." % [
			ADVISED[advice.kind], advice.need, RESOURCES[advice.resource], advice.have]
		"wait_work": tip_text.text = "%s está en marcha. Espera a que termine." % ADVISED[advice.kind]
		"choose":
			target = improve
			tip_text.text = "Ya hay materiales para una mejora. Pulsa Mejoras, compáralas y elige la que quieras."
		"wait_upgrade": tip_text.text = "La mejora está en marcha. Contará desde el viaje siguiente a terminarla."
		"wait_release": tip_text.text = "Alguien quedará libre al entregar su carga."
		"wait_food": tip_text.text = "Para invitar hacen falta %d de comida. Hay %d." % [advice.need, advice.have]
		"hold": tip_text.text = "Mantén a todos alimentados. Llevas %d de %d días." % [advice.streak, advice.days]
		"wait_soon": tip_text.text = "El edificio nuevo se abre en un segundo."
		_: tip_text.text = ""
	_mark(target)
	_place_tip()

func _label(button: Button) -> String:
	return SITES[{fruit: "fruit", forest: "forest", rock: "rock", farm: "farm"}[button]] if button != improve else improve.text

func _place_tip() -> void:
	tip.visible = not tip_text.text.is_empty() and _mode not in WITHOUT_TIP
	# An open card needs the room on a phone, unless the suggestion talks about a button of this row.
	options.visible = not card.visible or (tip.visible and _suggested == improve and jobs.visible)

func _mark(target: Button) -> void:
	if target == _suggested:
		return
	for state: String in ["normal", "hover"]:
		if _suggested != null:
			_suggested.remove_theme_stylebox_override(state)
		if target != null:
			target.add_theme_stylebox_override(state, suggested_style)
	_suggested = target

## Opens the building of the forest or the rock first and the direct job with another press.
func _open_job(button: Button) -> void:
	_open_next(button, _jobs[button])

func _open_next_farm() -> void:
	_open_next(farm, _farms)

## Each press shows the next one, starting with the one that the suggestion talks about.
func _open_next(button: Button, sites: Array) -> void:
	var open: String = _report.get("site", "")
	if button == _suggested and _suggested_site in sites and open != _suggested_site:
		site_requested.emit(_suggested_site)
	else:
		site_requested.emit(sites[(sites.find(open) + 1) % sites.size()])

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
	if not report.partner.is_empty():
		lines.append("Comparte dos plazas con %s, que ocupa %d. Pulsa %s otra vez para verlo." % [
			PLACES[report.partner], report.partner_assigned, SITES[report.source]])
	if report.waiting == "no_route":
		lines.append("En espera porque no hay camino. La orden sigue vigente.")
	elif report.next_delivery >= 0:
		lines.append("Próxima entrega en %d s." % report.next_delivery)
	else:
		lines.append("Nadie trabaja aquí.")
	if report.record.get("old_steps", 0) > 0:
		lines.append("Último viaje, %d en %d s. Antes, %d en %d s." % [
			report.record.amount, report.record.steps, report.record.old_amount, report.record.old_steps])
	info.text = "\n".join(lines)
	_open("", true)

## The harvest of the land and the part that comes from the water, apart.
func _water_text(report: Dictionary) -> String:
	return ("Incluye %d por el agua." if report.near_water else "Junto al agua, %d más.") % report.water_bonus

func _show_work() -> void:
	var at_workshop: bool = _report.kind == "workshop" and _report.has("upgrade")
	title.text = "Taller · %s" % UPGRADES[_report.upgrade] if at_workshop else "Obra · %s" % SITES[_report.kind]
	if _mode == "cancelling":
		info.text = ("Si cancelas la mejora recuperas %s." if at_workshop
			else "Si cancelas la obra recuperas %s y la casilla queda libre.") % _amounts(_report.refund)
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
	_open("work", true, "", "Cancelar mejora" if at_workshop else "Cancelar obra")

## Forecast of a building before the player confirms it.
func show_placing(plan: Dictionary) -> void:
	_report = {}
	title.text = "Construir · %s" % SITES[plan.kind]
	for entry: Array in [[shelter_kind, "shelter"], [farm_kind, "farm"], [sawmill_kind, "sawmill"], [quarry_kind, "quarry"], [workshop_kind, "workshop"]]:
		(entry[0] as Button).set_pressed_no_signal(plan.kind == entry[1])
	var lines: Array[String] = ["%s, %d s de trabajo." % [_amounts(plan.cost), plan.steps]]
	if plan.housing > 0:
		lines.append("Da casa a %d personas más." % plan.housing)
	elif plan.kind == "workshop":
		lines.append("Una persona prepara en él la mejora que elijas.")
	elif plan.reason in ["", "not_enough_materials"]:
		var extra := _water_text(plan) if plan.kind == "farm" else "Comparte las dos plazas %s." % (
			"del bosque" if plan.kind == "sawmill" else "de la roca")
		lines.append("%d de %s cada %d s. %s" % [plan.yield, RESOURCES[plan.resource], plan.trip_steps, extra])
	lines.append("Toca otra casilla para cambiar de sitio." if plan.reason.is_empty() else REASONS[plan.reason])
	info.text = "\n".join(lines)
	_open("placing", false, "Construir aquí", "Salir", not plan.reason.is_empty())

## Every upgrade can be read at any time. Only the button on the card chooses one.
func show_upgrades(catalogue: Dictionary) -> void:
	_report = {}
	_catalogue = catalogue
	for entry: Array in [[axe, "axe"], [irrigation, "irrigation"], [saddlebags, "saddlebags"]]:
		(entry[0] as Button).set_pressed_no_signal(entry[1] == _upgrade)
	var upgrade: Dictionary = catalogue.upgrades[_upgrade]
	title.text = "Mejoras · %s" % UPGRADES[_upgrade]
	var lines: Array[String] = [UPGRADE_EFFECTS[_upgrade]]
	for change: Dictionary in upgrade.changes:
		if change.before.steps != change.after.steps:
			lines.append("%s, viajes de %d s en vez de %d." % [SITES[change.kind], change.after.steps, change.before.steps])
		else:
			lines.append("%s, %d por viaje en vez de %d." % [SITES[change.kind], change.after.amount, change.before.amount])
	if upgrade.changes.is_empty():
		lines.append("Ahora no cambiaría ningún puesto.")
	if upgrade.reason != "researched":
		lines.append("Cuesta %s. Son %d s de trabajo." % [_amounts(upgrade.cost), upgrade.steps])
	if not upgrade.reason.is_empty():
		lines.append(REASONS[upgrade.reason])
	info.text = "\n".join(lines)
	_open("upgrades", false, "Elegir", "Cerrar", not upgrade.reason.is_empty())

func _choose_upgrade(id: String) -> void:
	_upgrade = id
	show_upgrades(_catalogue)

func show_community(report: Dictionary) -> void:
	_report = {}
	title.text = "Habitantes · %d de %d plazas" % [report.population, report.housing]
	var lines: Array[String] = ["Con una persona más se comerán %d raciones al día. Hay %d." % [
		report.daily_food, report.food]]
	if report.reason == "not_enough_food":
		lines.append("Hacen falta %d de comida, para dos días." % report.needed_food)
	elif not report.reason.is_empty():
		lines.append(REASONS[report.reason])
	else:
		lines.append("Llegará a la hoguera sin oficio.")
	info.text = "\n".join(lines)
	_open("people", false, "Invitar", "Cerrar", not report.reason.is_empty())

func show_goal(report: Dictionary) -> void:
	_report = {}
	title.text = "Objetivo · Una comunidad estable"
	var lines: Array[String] = [
		"Personas: %d de %d." % [mini(report.people, report.needed_people), report.needed_people],
		"Granja construida: %s." % ("sí" if report.farm else "no"),
		"Días seguidos sin hambre: %d de %d." % [report.streak, report.needed_days]]
	if report.reached:
		lines.append("Conseguido. Puedes seguir jugando.")
	elif report.streak == 0:
		lines.append("Los días cuentan al cumplir lo demás.")
	info.text = "\n".join(lines)
	_open("goal", false, "", "Cerrar")

## Saving is automatic. The button is for a second try or for peace of mind.
func show_game(problem: String, has_previous: bool) -> void:
	_report = {}
	title.text = "Partida"
	info.text = "Se guarda sola en este dispositivo." if problem.is_empty() else SAVE_PROBLEMS[problem]
	previous.visible = has_previous
	_open("game", false, "Guardar ahora", "Cerrar", problem in ["future", "off"])

func show_change(change: String) -> void:
	_report = {}
	if change == "new":
		title.text = "¿Empezar otra partida?"
		info.text = "La partida actual se conserva como anterior y sustituye a la que hubiera."
		_open("new", false, "Empezar otra", "Volver")
	else:
		title.text = "¿Ir a la partida anterior?"
		info.text = "La partida actual ocupa su lugar. Podrás volver a ella."
		_open("previous", false, "Cambiar", "Volver")

func show_welcome(state: Dictionary, steps_per_day: int, recovered: bool) -> void:
	_report = {}
	title.text = "Little Genesis"
	var lines: Array[String] = ["Tu isla te espera en el día %d, con %d personas." % [
		floori(state.step / float(steps_per_day)) + 1, state.villagers.size()]]
	if recovered:
		lines.append("La última copia estaba dañada. Se ha recuperado la anterior.")
	info.text = "\n".join(lines)
	_open("welcome", false, "Continuar", "Nueva partida")

func show_text(heading: String, body: String) -> void:
	_report = {}
	title.text = heading
	info.text = body
	_open("", false)

func _open(mode: String, with_draft: bool, primary_text := "", secondary_text := "", blocked := false) -> void:
	_mode = mode
	kinds.visible = mode == "placing"
	menu.visible = mode == "game"
	upgrades.visible = mode == "upgrades"
	# The map has to stay in sight to choose a plot.
	_show_menu(mode not in ["placing", "upgrades", "game", "new", "previous", "welcome"])
	draft.visible = with_draft
	actions.visible = not secondary_text.is_empty()
	primary.visible = not primary_text.is_empty()
	primary.text = primary_text
	primary.disabled = blocked
	secondary.text = secondary_text
	card.visible = true
	_place_tip()
	if with_draft:
		_refresh_draft()

## The mode changes with the result, so a second tap finds nothing to confirm.
func _act(accepted: bool) -> void:
	match [_mode, accepted]:
		["placing", true]: place_requested.emit()
		["upgrades", true]: upgrade_requested.emit(_upgrade)
		["people", true]: invite_requested.emit()
		["cancelling", true]: cancel_requested.emit(_report.site, _report.refund)
		["work", false], ["cancelling", false]:
			_mode = "cancelling" if _mode == "work" else "work"
			_show_work()
		["game", true]: save_requested.emit()
		["new", true]: new_game_requested.emit()
		["previous", true]: previous_requested.emit()
		["new", false], ["previous", false]: game_requested.emit()
		["welcome", false]: change_requested.emit("new")
		["placing", false], ["upgrades", false], ["people", false], ["goal", false], ["game", false], ["welcome", true]: close_requested.emit()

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
			body = "Construye %s." % WORKS[person.kind]
		else:
			body = "Trabaja en %s." % SITES[person.kind].to_lower()
		if person.kind == "workshop" and not building:
			body = "Prepara una mejora en el taller."
		if person.status == "retiring":
			body = "Entrega su última carga y queda libre."
		elif person.waiting == "no_route":
			body += " Espera porque no hay camino."
		elif person.work_done > 0:
			body += " Está trabajando." if building or person.kind == "workshop" else " Está recogiendo."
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
	_mode = ""
	_report = {}
	_place_tip()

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
