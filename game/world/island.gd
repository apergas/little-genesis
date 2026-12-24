extends "res://game/world/geometry.gd"

const PINE := preload("res://game/world/pine/pine.glb")
const Grid := preload("res://game/world/grid.gd")

var rng := RandomNumberGenerator.new()
var pine_transforms: Array[Transform3D] = []

func _ready() -> void:
	rng.seed = 4207
	make_environment()
	make_water()
	make_island()
	make_trees()
	make_hearth()
	make_resources()
	make_details()

func rock(pos: Vector3, scale_value: Vector3, color: Color) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 5
	mesh.rings = 2
	var node := shape(mesh, pos, color)
	node.scale = scale_value
	node.rotation.y = rng.randf_range(0, TAU)

func make_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#244651")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#c2e6e9")
	env.ambient_light_energy = 0.72
	var stage := WorldEnvironment.new()
	stage.environment = env
	add_child(stage)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -35, 0)
	sun.light_color = Color("#ffe4b2")
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	add_child(sun)

func make_water() -> void:
	# Keep the original three random samples per glint before terrain generation.
	var glints := SurfaceTool.new()
	glints.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 110:
		var angle := rng.randf_range(0, TAU)
		var radius := rng.randf_range(5.5, 23)
		var center := Vector3(cos(angle) * radius, -0.61, sin(angle) * radius)
		var along := Vector3(1, 0, 0.15) * rng.randf_range(0.15, 0.65) * 0.5
		var across := Vector3(0, 0, 0.024)
		for offset in [-along, across, along, -along, along, -across]:
			glints.set_normal(Vector3.UP)
			glints.add_vertex(center + offset)
	var reflections := shape(glints.commit(), Vector3.ZERO, Color("#6ac5bd"))
	reflections.name = "Glints"
	reflections.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
	reflections.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func make_sea(coast: Array) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Duplicate corners so each strip interpolates distance from its own coastline.
	for i in coast.size():
		var a: Vector3 = coast[i]
		var b: Vector3 = coast[(i + 1) % coast.size()]
		for corner in [0, 1, 2, 2, 1, 3]:
			var point := a if corner % 2 == 0 else b
			point.y = 0
			var distance_out := -0.5 if corner < 2 else 160.0
			surface.set_uv(Vector2(distance_out, 0))
			surface.add_vertex(point + point.normalized() * distance_out)
	var sea := MeshInstance3D.new()
	sea.name = "Sea"
	sea.mesh = surface.commit()
	sea.position.y = -0.65
	var shader := ShaderMaterial.new()
	shader.shader = preload("res://game/world/sea.gdshader")
	sea.material_override = shader
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)

func make_island() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var rings: Array = []
	var n := 17
	var jitter: Array = []
	for i in range(n):
		jitter.append(rng.randf_range(0.88, 1.13))
	for k in range(4):
		var ring: Array = []
		for i in range(n):
			var a := TAU * float(i) / n
			var radius: float = [6.1, 5.5, 5.15, 3.25][k] * jitter[i]
			var y: float = [-0.74, 0.1, 1.03, 1.16][k]
			if k == 1: y += rng.randf_range(-0.2, 0.2)
			ring.append(Vector3(cos(a)*radius, y, sin(a)*radius*0.82))
		rings.append(ring)
	make_sea(rings[0])
	for k in range(3):
		for i in range(n):
			var j := (i+1)%n
			var palette: Array = [Color("#806f62"), Color("#99816c"), Color("#65595a")] if k < 2 else [Color("#76a74d"), Color("#81b454"), Color("#6e9e46")]
			add_triangle(st, rings[k][i], rings[k+1][i], rings[k+1][j], palette[rng.randi_range(0, 2)])
			add_triangle(st, rings[k][i], rings[k+1][j], rings[k][j], palette[rng.randi_range(0, 2)])
	for i in range(n):
		add_triangle(st, rings[3][i], Vector3(0, 1.18, 0), rings[3][(i+1)%n], Color("#79aa4e"))
	st.generate_normals()
	var land := MeshInstance3D.new()
	land.mesh = st.commit()
	var mat := material(Color.WHITE)
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	land.material_override = mat
	add_child(land)
	for i in range(24):
		var a := TAU * i / 24
		rock(Vector3(cos(a)*5.8, -0.35, sin(a)*4.75), Vector3(0.38, rng.randf_range(0.25, 0.55), 0.38), Color("#89745f"))

func add_triangle(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	st.set_color(color)
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)

func make_trees() -> void:
	var model := PINE.instantiate()
	var cells := Grid.cells(Grid.TILES.forest)
	var trees := MultiMesh.new()
	trees.transform_format = MultiMesh.TRANSFORM_3D
	trees.mesh = (model.find_child("Pine", true, false) as MeshInstance3D).mesh
	model.free()
	trees.instance_count = cells.size()
	for i in cells.size():
		var height := rng.randf_range(0.6, 0.8)
		var orientation := Basis(Vector3.UP, i * 2.4).scaled(Vector3.ONE * height)
		var spot := Grid.to_world(cells[i])
		# Sink the foot into the sloped grass at the island edge.
		var pose := Transform3D(orientation, Vector3(spot.x + rng.randf_range(-0.1, 0.1), 1.02, spot.z))
		pine_transforms.append(pose)
		trees.set_instance_transform(i, pose)
	var grove := MultiMeshInstance3D.new()
	grove.name = "Pines"
	grove.multimesh = trees
	add_child(grove)

func make_hearth() -> void:
	var hearth := Node3D.new()
	hearth.name = "Hearth"
	add_child(hearth)
	hearth.position = Grid.to_world(Grid.cells("H")[0])
	for i in 7:
		var angle := TAU * i / 7
		cone(Vector3(cos(angle) * 0.21, 0.04, sin(angle) * 0.21), 0.075, 0.05, 0.1, Color("#8d8a86"), hearth, 5)
	for i in 3:
		var stick := cone(Vector3(0, 0.08, 0), 0.035, 0.035, 0.32, Color("#6b3a22"), hearth, 5)
		stick.rotation = Vector3(PI / 2, i * PI / 3, 0)
	for flame: Array in [[0.12, 0.34, Color("#f0782c")], [0.07, 0.22, Color("#ffd35a")]]:
		var fire := cone(Vector3(0, 0.1 + flame[1] / 2.0, 0), flame[0], 0.0, flame[1], flame[2], hearth, 5)
		fire.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

func make_resources() -> void:
	for cell in Grid.cells(Grid.TILES.fruit):
		var spot := Grid.to_world(cell)
		rock(spot + Vector3(0, 0.17, 0), Vector3(0.31, 0.29, 0.31), Color("#5f9a3c"))
		for i in 6:
			var angle := TAU * i / 6
			rock(spot + Vector3(cos(angle) * 0.26, 0.2 + 0.1 * (i % 2), sin(angle) * 0.26), Vector3.ONE * 0.055, Color("#d8433b"))
	for cell in Grid.cells(Grid.TILES.rock):
		var spot := Grid.to_world(cell)
		rock(spot + Vector3(0, 0.18, 0), Vector3(0.36, 0.5, 0.34), Color("#94979a"))
		rock(spot + Vector3(0.2, 0.08, 0.16), Vector3(0.19, 0.21, 0.19), Color("#b0b2b1"))

func make_details() -> void:
	var path := Node3D.new()
	path.name = "Path"
	add_child(path)
	var stones := [Color("#cf995d"), Color("#dfa96c"), Color("#c99358")]
	for i in 6:
		var flat := Vector2(-0.3 + sin(i * 0.9) * 0.16, 0.75 + i * 0.48)
		var stone := cone(Vector3(flat.x, Grid.ground(flat), flat.y), 0.24, 0.22, 0.05, stones[i % 3], path, 7)
		stone.scale.z = 0.62
		stone.rotation.y = sin(i * 1.6) * 0.22
	for i in 25:
		var flat := Vector2(rng.randf_range(-3.4, 3.4), rng.randf_range(-1.6, 2.7))
		if flat.length() < 0.9 or (absf(flat.x) < 0.7 and flat.y > 0):
			continue
		cone(Vector3(flat.x, Grid.ground(flat) + 0.05, flat.y), 0.06, 0.03, 0.1, Color("#f4cd69"), null, 5)
