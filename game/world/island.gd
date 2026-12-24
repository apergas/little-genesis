extends Node3D
## Draws the island with the models of art_source/village and the light of the scene.

const Grid := preload("res://game/world/grid.gd")
const Look := preload("res://game/world/look.gd")
const SEA := preload("res://game/world/sea.gdshader")
const MODELS: Array[PackedScene] = [
	preload("res://game/world/models/island.glb"), preload("res://game/world/models/pine.glb"),
	preload("res://game/world/models/bush.glb"), preload("res://game/world/models/rock.glb"),
	preload("res://game/world/models/hearth.glb"), preload("res://game/world/models/details.glb"),
	preload("res://game/world/models/soil.glb"),
]
const PLANTS := 210
const BOULDERS := 34
const NO_SHADOW := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

var reduced_motion := false:
	set(value):
		reduced_motion = value
		_sea.set_shader_parameter("motion", 0.0 if value else 1.0)
var pine_transforms: Array[Transform3D] = []
var _rng := RandomNumberGenerator.new()
var _meshes: Dictionary[String, Mesh] = {}
var _sea := ShaderMaterial.new()
var _flame: MeshInstance3D
var _smoke: Array[MeshInstance3D] = []
## Grass and flowers with their original places, to bring them back when a plot is free again.
var _plants: Dictionary[MultiMesh, Array] = {}
var _time := 0.0

func _ready() -> void:
	_rng.seed = 4207
	for model in MODELS:
		_meshes.merge(Look.meshes(model))
	_make_light()
	_make_sea()
	_put("Island", Vector3.ZERO).name = "Land"
	_make_resources()
	_make_hearth()
	_make_coast()
	_make_path()
	_make_fields()
	_make_plants()

func _process(delta: float) -> void:
	if reduced_motion:
		return
	_time += delta
	_flame.scale = Vector3(1.0 + sin(_time * 9.0) * 0.06, 1.0 + sin(_time * 7.0) * 0.1, 1.0 + cos(_time * 8.0) * 0.06)
	_move_smoke()

## Removes the plants under the buildings and returns the rest.
func clear_plots(cells: Array[Vector2i]) -> void:
	for plants in _plants:
		var places := _plants[plants]
		for i in places.size():
			var pose: Transform3D = places[i]
			if cells.any(func(cell: Vector2i) -> bool: return _covers(cell, pose.origin)):
				pose = Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -2, 0))
			plants.set_instance_transform(i, pose)

func _covers(cell: Vector2i, spot: Vector3) -> bool:
	var center := Grid.to_world(cell)
	return absf(spot.x - center.x) < 0.52 and absf(spot.z - center.z) < 0.52

func _make_light() -> void:
	var colors := ProceduralSkyMaterial.new()
	colors.sky_top_color = Color("#8fc9ff")
	colors.sky_horizon_color = Color("#ffe9cf")
	colors.ground_horizon_color = Color("#d9d3a8")
	colors.ground_bottom_color = Color("#4f8f8a")
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#17718f")
	environment.sky = Sky.new()
	environment.sky.sky_material = colors
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.55
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_white = 1.6
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		environment.adjustment_enabled = true
		environment.adjustment_color_correction = Look.web_curve()
	var stage := WorldEnvironment.new()
	stage.environment = environment
	add_child(stage)
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-40, -66, 0)
	sun.light_color = Color("#ffe2b8")
	sun.light_energy = 1.5
	sun.shadow_enabled = true
	sun.shadow_bias = 0.03
	sun.shadow_normal_bias = 1.0
	sun.shadow_blur = 1.4
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 48.0
	add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.name = "Fill"
	fill.rotation_degrees = Vector3(-25, 140, 0)
	fill.light_color = Color("#9fd0ff")
	fill.light_energy = 0.16
	fill.light_specular = 0.0
	add_child(fill)

func _make_sea() -> void:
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
	plane.size = Vector2.ONE * 400.0
	var sea := MeshInstance3D.new()
	sea.name = "Sea"
	sea.mesh = plane
	sea.material_override = _sea
	sea.position.y = -0.65
	sea.cast_shadow = NO_SHADOW
	add_child(sea)

func _make_resources() -> void:
	var shades: Array[Transform3D] = []
	for cell in Grid.cells(Grid.TILES.forest):
		var spot := Grid.to_world(cell) + Vector3(_rng.randf_range(-0.1, 0.1), 0, 0)
		var turn := Basis(Vector3.UP, _rng.randf_range(0, TAU)).scaled(Vector3.ONE * _rng.randf_range(0.6, 0.84))
		pine_transforms.append(Transform3D(turn, spot - Vector3.UP * 0.02))
		shades.append(_shade(spot, 1.15))
	_scatter("Pine", pine_transforms).name = "Pines"
	for entry: Array in [["Bush", "fruit"], ["Rock", "rock"]]:
		for cell in Grid.cells(Grid.TILES[entry[1]]):
			var node := _put(entry[0], Grid.to_world(cell))
			node.rotation.y = cell.y * 1.9
			node.scale = Vector3.ONE * (1.0 if cell.y % 2 else 0.88)
			shades.append(_shade(node.position, 1.05))
	shades.append(_shade(Grid.to_world(Grid.cells("H")[0]), 0.75))
	_scatter("", shades, Look.shade_mesh()).cast_shadow = NO_SHADOW

func _make_hearth() -> void:
	var spot := Grid.to_world(Grid.cells("H")[0])
	_put("Hearth", spot).name = "Hearth"
	_flame = _put("Flame", spot)
	var fire := StandardMaterial3D.new()
	fire.vertex_color_use_as_albedo = true
	fire.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flame.material_override = fire
	_flame.cast_shadow = NO_SHADOW
	var puff := QuadMesh.new()
	puff.size = Vector2.ONE * 0.42
	var haze := StandardMaterial3D.new()
	haze.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	haze.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	haze.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	haze.billboard_keep_scale = true
	haze.albedo_texture = Look.soft_disc(Color(1, 0.98, 0.94, 0.42))
	puff.material = haze
	for i in 5:
		var smoke := MeshInstance3D.new()
		smoke.mesh = puff
		smoke.cast_shadow = NO_SHADOW
		add_child(smoke)
		_smoke.append(smoke)
	_move_smoke()

func _move_smoke() -> void:
	for i in _smoke.size():
		var age := fposmod(_time * 0.22 + i / float(_smoke.size()), 1.0)
		_smoke[i].position = _flame.position + Vector3(sin(_time + i) * 0.05 + age * 0.25, 0.4 + age * 1.1, 0)
		_smoke[i].scale = Vector3.ONE * maxf(sin(age * PI) * (0.35 + age * 0.75), 0.001)

## Boulders break the straight line of the cliff.
func _make_coast() -> void:
	var boulders: Array[Transform3D] = []
	for i in BOULDERS:
		var angle := TAU * i / BOULDERS + _rng.randf_range(-0.07, 0.07)
		var in_water := i % 3 == 0
		var reach := Grid.coast(angle) * (_rng.randf_range(1.12, 1.24) if in_water else _rng.randf_range(1.0, 1.05))
		var size := _rng.randf_range(0.4, 0.75) if in_water else _rng.randf_range(0.7, 1.35)
		var turn := Basis(Vector3.UP, angle * 5.0).scaled(Vector3(size, size * _rng.randf_range(0.75, 1.1), size))
		boulders.append(Transform3D(turn, Vector3(cos(angle) * reach, -0.78 if in_water else -0.62, sin(angle) * reach * Grid.FLATTEN)))
	_scatter("Rock", boulders).material_override = Look.new_paint(Color("#e8d2bd"))

func _make_path() -> void:
	var stones: Array[Transform3D] = []
	for i in 6:
		var flat := Vector2(-0.3 + sin(i * 0.9) * 0.16, 0.75 + i * 0.48)
		stones.append(Transform3D(Basis(Vector3.UP, i * 1.3).scaled(Vector3(1.05, 1, 0.95)),
			Vector3(flat.x, Grid.ground(flat) - 0.035, flat.y)))
	_scatter("Stone", stones).name = "Path"

## Ploughed land shows where a farm fits.
func _make_fields() -> void:
	var fields: Array[Transform3D] = []
	for cell in Grid.cells("F"):
		fields.append(Transform3D(Basis(Vector3.UP, PI * (cell.y % 2)), Grid.to_world(cell)))
	_scatter("Soil", fields).name = "Fields"

func _make_plants() -> void:
	var tufts: Array[Transform3D] = []
	var flowers: Array[Transform3D] = []
	var hearth := Grid.to_world(Grid.cells("H")[0])
	for i in PLANTS:
		var angle := _rng.randf_range(0, TAU)
		var reach := sqrt(_rng.randf()) * 4.25
		var flat := Vector2(cos(angle) * reach, sin(angle) * reach * Grid.FLATTEN)
		var on_path := absf(flat.x + 0.2) < 0.45 and flat.y > 0.5 and flat.y < 3.5
		if on_path or flat.distance_to(Vector2(hearth.x, hearth.z)) < 0.55:
			continue
		var pose := Transform3D(Basis(Vector3.UP, angle * 7.0).scaled(Vector3.ONE * _rng.randf_range(0.7, 1.25)),
			Vector3(flat.x, Grid.ground(flat) - 0.005, flat.y))
		if not Grid.cells("F").any(func(cell: Vector2i) -> bool: return _covers(cell, pose.origin)):
			(flowers if i % 4 == 0 else tufts).append(pose)
	for entry: Array in [["Tuft", tufts], ["Flower", flowers]]:
		var node := _scatter(entry[0], entry[1])
		node.cast_shadow = NO_SHADOW
		_plants[node.multimesh] = entry[1]

func _put(model: String, spot: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = _meshes[model]
	node.material_override = Look.paint()
	add_child(node)
	node.position = spot
	return node

func _scatter(model: String, poses: Array[Transform3D], mesh: Mesh = null) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	node.multimesh = MultiMesh.new()
	node.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	node.multimesh.mesh = _meshes[model] if mesh == null else mesh
	node.multimesh.instance_count = poses.size()
	for i in poses.size():
		node.multimesh.set_instance_transform(i, poses[i])
	if mesh == null:
		node.material_override = Look.paint()
	add_child(node)
	return node

func _shade(spot: Vector3, size: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), spot + Vector3.UP * 0.02)
