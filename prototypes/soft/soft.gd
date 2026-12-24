extends Node3D
## Look prototype. Runs the real game and swaps only what is drawn, so both looks can be compared live.

const Main := preload("res://main/main.gd")
const Grid := preload("res://game/world/grid.gd")
const SEA := preload("res://prototypes/soft/sea.gdshader")
const PARTS: Array[String] = ["Body", "LeftLeg", "RightLeg", "LeftArm", "RightArm", "Axe", "Log"]

@onready var main := $Main as Main
@onready var switch := $Compare/Switch as Button

var soft := true
var _models := {}
var _paint := _make_paint(0.85)
var _soft_nodes: Array[Node3D] = []
var _old_nodes: Array[Node3D] = []
var _skinned := {}
var _old_environment: Environment
var _new_environment: Environment
var _sun: DirectionalLight3D
var _fill := DirectionalLight3D.new()
var _flame: MeshInstance3D
var _smoke: Array[MeshInstance3D] = []
var _sea := ShaderMaterial.new()
var _plants: Array[MultiMesh] = []
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 4207
	for model: String in ["island", "pine", "bush", "rock", "hearth", "cabin", "worker", "details"]:
		var scene := (load("res://prototypes/soft/%s.glb" % model) as PackedScene).instantiate()
		for mesh: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
			_models[mesh.name] = mesh.mesh
		scene.free()
	_make_light()
	_make_world()
	switch.theme = main.hud.root.theme
	switch.pressed.connect(func() -> void: apply(not soft))
	get_viewport().size_changed.connect(_place_switch)
	apply(true)
	_place_switch()

func _place_switch() -> void:
	# Below the notice, on the right side of the controls.
	var top := main.hud.top as Control
	switch.position = Vector2(top.global_position.x + top.size.x - switch.size.x, top.global_position.y + 160)

func _process(_delta: float) -> void:
	_skin_people()
	_skin_buildings()
	if not soft:
		return
	var time := Time.get_ticks_msec() / 1000.0
	_flame.scale = Vector3(1.0 + sin(time * 9.0) * 0.06, 1.0 + sin(time * 7.0) * 0.1, 1.0 + cos(time * 8.0) * 0.06)
	_sea.set_shader_parameter("motion", 0.0 if main._reduced_motion else 1.0)
	for i in _smoke.size():
		var age := fposmod(time * 0.22 + i / float(_smoke.size()), 1.0)
		_smoke[i].position = _flame.global_position + Vector3(sin(time + i) * 0.05 + age * 0.25, 0.4 + age * 1.1, 0)
		_smoke[i].scale = Vector3.ONE * sin(age * PI) * (0.35 + age * 0.75)

## Shows one look or the other. The game underneath does not change.
func apply(enabled: bool) -> void:
	soft = enabled
	for node in _soft_nodes:
		if is_instance_valid(node):
			node.visible = enabled
	for node in _old_nodes:
		if is_instance_valid(node):
			node.visible = not enabled
	var stage := main.get_node("Island").find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment
	stage.environment = _new_environment if enabled else _old_environment
	_sun.light_color = Color("#ffe2b8") if enabled else Color("#ffe4b2")
	_sun.light_energy = 1.5 if enabled else 1.25
	_sun.rotation_degrees = Vector3(-40, -66, 0) if enabled else Vector3(-55, -35, 0)
	_sun.shadow_bias = 0.03 if enabled else 0.1
	_sun.shadow_normal_bias = 1.0 if enabled else 2.0
	_sun.shadow_blur = 1.4 if enabled else 1.0
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if enabled else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	_sun.directional_shadow_max_distance = 48.0 if enabled else 100.0
	RenderingServer.directional_soft_shadow_filter_set_quality(
		RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM if enabled else RenderingServer.SHADOW_QUALITY_SOFT_LOW)
	# The default range of 4000 m leaves no depth precision for the shadows.
	main.camera.far = 120.0 if enabled else 4000.0
	get_viewport().msaa_3d = Viewport.MSAA_4X if enabled else Viewport.MSAA_DISABLED
	switch.text = "Ver aspecto actual" if enabled else "Ver aspecto suave"

func _make_paint(roughness: float) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.roughness = roughness
	# A light edge separates each volume from the background.
	paint.rim_enabled = true
	paint.rim = 0.35
	paint.rim_tint = 0.6
	return paint

func _tinted(color: Color) -> StandardMaterial3D:
	var paint := _make_paint(0.85)
	paint.albedo_color = color
	return paint

func _make_light() -> void:
	var island := main.get_node("Island")
	_old_environment = (island.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment).environment
	_sun = island.find_children("*", "DirectionalLight3D", true, false)[0]
	var sky_paint := ProceduralSkyMaterial.new()
	sky_paint.sky_top_color = Color("#8fc9ff")
	sky_paint.sky_horizon_color = Color("#ffe9cf")
	sky_paint.ground_horizon_color = Color("#d9d3a8")
	sky_paint.ground_bottom_color = Color("#4f8f8a")
	var sky := Sky.new()
	sky.sky_material = sky_paint
	_new_environment = Environment.new()
	_new_environment.background_mode = Environment.BG_COLOR
	_new_environment.background_color = Color("#1c4f63")
	_new_environment.sky = sky
	_new_environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	_new_environment.ambient_light_energy = 0.55
	_new_environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	_new_environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_new_environment.tonemap_white = 1.6
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		_new_environment.adjustment_enabled = true
		_new_environment.adjustment_color_correction = _web_curve()
	_fill.rotation_degrees = Vector3(-25, 140, 0)
	_fill.light_color = Color("#9fd0ff")
	_fill.light_energy = 0.16
	_fill.light_specular = 0.0
	add_child(_fill)
	_soft_nodes.append(_fill)

## The web renderer shows the colours much darker than the native one. This brings both close.
func _web_curve() -> GradientTexture1D:
	var ramp := Gradient.new()
	ramp.set_color(0, Color.BLACK)
	ramp.set_color(1, Color.WHITE)
	for i in range(1, 12):
		var value := pow(i / 12.0, 2.2)
		ramp.add_point(value, Color(value, value, value).linear_to_srgb())
	var curve := GradientTexture1D.new()
	curve.gradient = ramp
	return curve

func _make_world() -> void:
	var island := main.get_node("Island")
	for node in island.get_children():
		if node is Node3D and not node is DirectionalLight3D:
			_old_nodes.append(node)
	var world := Node3D.new()
	add_child(world)
	_soft_nodes.append(world)
	_put(world, "Island", Vector3.ZERO)

	var cells := FastNoiseLite.new()
	cells.noise_type = FastNoiseLite.TYPE_CELLULAR
	cells.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
	cells.frequency = 0.035
	cells.seed = 7
	var picture := cells.get_seamless_image(256, 256)
	picture.generate_mipmaps()
	_sea.shader = SEA
	_sea.set_shader_parameter("cells", ImageTexture.create_from_image(picture))
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * 160.0
	var sea := MeshInstance3D.new()
	sea.mesh = plane
	sea.material_override = _sea
	sea.position.y = -0.65
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(sea)

	var shadows: Array[Transform3D] = []
	var pines: Array[Transform3D] = []
	for pose: Transform3D in island.pine_transforms:
		var size := pose.basis.get_scale().x * _rng.randf_range(0.92, 1.12)
		var turn := Basis(Vector3.UP, _rng.randf_range(0, TAU)).scaled(Vector3.ONE * size)
		pines.append(Transform3D(turn, Vector3(pose.origin.x, Grid.ground(Vector2(pose.origin.x, pose.origin.z)) - 0.02, pose.origin.z)))
		shadows.append(_shade(pose.origin, 1.15))
	_scatter(world, "Pine", pines)
	for site: String in ["fruit", "rock"]:
		for cell in Grid.cells(Grid.TILES[site]):
			var spot := Grid.to_world(cell)
			var node := _put(world, "Bush" if site == "fruit" else "Rock", spot)
			node.rotation.y = cell.y * 1.9
			node.scale = Vector3.ONE * (1.0 if cell.y % 2 else 0.88)
			shadows.append(_shade(spot, 1.05))
	var hearth := Grid.to_world(Grid.cells("H")[0])
	_put(world, "Hearth", hearth)
	_flame = _put(world, "Flame", hearth)
	var fire := StandardMaterial3D.new()
	fire.vertex_color_use_as_albedo = true
	fire.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flame.material_override = fire
	_flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadows.append(_shade(hearth, 0.75))
	var puff := QuadMesh.new()
	puff.size = Vector2.ONE * 0.42
	var haze := StandardMaterial3D.new()
	haze.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	haze.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	haze.billboard_keep_scale = true
	haze.albedo_texture = _soft_disc(Color(1, 0.98, 0.94, 0.42))
	haze.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for i in 5:
		var smoke := MeshInstance3D.new()
		smoke.mesh = puff
		smoke.material_override = haze
		smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(smoke)
		_smoke.append(smoke)

	# Boulders break the straight line of the cliff.
	var boulders: Array[Transform3D] = []
	for i in 34:
		var angle := TAU * i / 34.0 + _rng.randf_range(-0.07, 0.07)
		var outline := 5.35 + 0.2 * sin(2 * angle + 0.6) + 0.16 * sin(3 * angle + 2.1) + 0.1 * sin(5 * angle + 0.4)
		var share := _rng.randf_range(1.0, 1.05) if i % 3 else _rng.randf_range(1.12, 1.24)
		var size := _rng.randf_range(0.7, 1.35) if i % 3 else _rng.randf_range(0.4, 0.75)
		boulders.append(Transform3D(Basis(Vector3.UP, angle * 5.0).scaled(Vector3(size, size * _rng.randf_range(0.75, 1.1), size)),
			Vector3(cos(angle) * outline * share, -0.62 if i % 3 else -0.78, sin(angle) * outline * share * 0.82)))
	_scatter(world, "Rock", boulders).material_override = _tinted(Color("#e8d2bd"))

	var stones: Array[Transform3D] = []
	for stone: Node3D in island.get_node("Path").get_children():
		stones.append(Transform3D(Basis(Vector3.UP, stones.size() * 1.3).scaled(Vector3(1.05, 1, 0.95)), stone.position - Vector3.UP * 0.035))
	_scatter(world, "Stone", stones)
	var tufts: Array[Transform3D] = []
	var flowers: Array[Transform3D] = []
	for i in 210:
		var angle := _rng.randf_range(0, TAU)
		var reach := sqrt(_rng.randf()) * 4.25
		var flat := Vector2(cos(angle) * reach, sin(angle) * reach * 0.82)
		if flat.distance_to(Vector2(hearth.x, hearth.z)) < 0.55 or (absf(flat.x + 0.2) < 0.45 and flat.y > 0.5 and flat.y < 3.5):
			continue
		var pose := Transform3D(Basis(Vector3.UP, angle * 7.0).scaled(Vector3.ONE * _rng.randf_range(0.7, 1.25)),
			Vector3(flat.x, Grid.ground(flat) - 0.005, flat.y))
		if i % 4 == 0:
			flowers.append(pose)
		else:
			tufts.append(pose)
	for entry: Array in [["Tuft", tufts], ["Flower", flowers]]:
		var plants := _scatter(world, entry[0], entry[1])
		plants.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_plants.append(plants.multimesh)
	_scatter_shadows(world, shadows)

func _put(parent: Node3D, model: String, spot: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = _models[model]
	node.material_override = _paint
	parent.add_child(node)
	node.position = spot
	return node

func _scatter(parent: Node3D, model: String, poses: Array[Transform3D]) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = _models[model]
	many.instance_count = poses.size()
	for i in poses.size():
		many.set_instance_transform(i, poses[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = _paint
	parent.add_child(node)
	return node

func _shade(spot: Vector3, size: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), Vector3(spot.x, Grid.ground(Vector2(spot.x, spot.z)) + 0.02, spot.z))

func _soft_disc(color: Color) -> GradientTexture2D:
	var ramp := Gradient.new()
	ramp.set_color(0, color)
	ramp.set_color(1, Color(color, 0.0))
	var picture := GradientTexture2D.new()
	picture.gradient = ramp
	picture.fill = GradientTexture2D.FILL_RADIAL
	picture.fill_from = Vector2(0.5, 0.5)
	picture.fill_to = Vector2(0.5, 0.0)
	return picture

func _shade_mesh() -> PlaneMesh:
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.albedo_texture = _soft_disc(Color(0.05, 0.14, 0.12, 0.6))
	var mesh := PlaneMesh.new()
	mesh.size = Vector2.ONE
	mesh.material = paint
	return mesh

## Soft contact shadows. The Mobile renderer has no ambient occlusion of its own.
func _scatter_shadows(parent: Node3D, poses: Array[Transform3D]) -> void:
	_models["Shade"] = _shade_mesh()
	var node := _scatter(parent, "Shade", poses)
	node.material_override = null
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _skin_people() -> void:
	for worker in main.workers:
		if _skinned.has(worker):
			continue
		_skinned[worker] = true
		for part in PARTS:
			var holder := worker.model.find_child(part, true, false) as Node3D
			for old: MeshInstance3D in holder.find_children("*", "MeshInstance3D", true, false):
				if old.get_parent() == holder:
					_swap(old, _put(holder, part + "Mesh", Vector3.ZERO))
		var shade := _put(worker, "Shade", Vector3.UP * 0.03)
		shade.material_override = null
		shade.scale = Vector3.ONE * 0.75
		shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shade.visible = soft
		_soft_nodes.append(shade)

func _skin_buildings() -> void:
	var shelters: Array[Node3D] = [main.ghost]
	for site_id in main.buildings:
		shelters.append(main.buildings[site_id])
	for shelter in shelters:
		if _skinned.has(shelter):
			continue
		_skinned[shelter] = true
		if shelter != main.ghost:
			_clear_plants(shelter.position)
		for stage: String in ["Base", "Frame", "Walls", "Roof"]:
			var holder := shelter.get_node(stage) as Node3D
			var old := holder.get_children()
			var fresh := _put(holder, stage, Vector3.ZERO)
			fresh.material_override = _make_paint(0.85)
			for node: MeshInstance3D in old:
				_swap(node, fresh)

func _clear_plants(spot: Vector3) -> void:
	for plants in _plants:
		for i in plants.instance_count:
			var pose := plants.get_instance_transform(i)
			if absf(pose.origin.x - spot.x) < 0.52 and absf(pose.origin.z - spot.z) < 0.52:
				plants.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -2, 0)))

func _swap(old: MeshInstance3D, fresh: MeshInstance3D) -> void:
	old.visible = not soft
	fresh.visible = soft
	_old_nodes.append(old)
	if not _soft_nodes.has(fresh):
		_soft_nodes.append(fresh)
