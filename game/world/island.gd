extends "res://game/world/geometry.gd"

const HOUSE := preload("res://game/buildings/house/house.tscn")
const PINE := preload("res://game/world/pine/pine.glb")
const TREE_SITES := [
	Vector2(-3.2, -1.7), Vector2(-2.2, -2.8), Vector2(0, -3.1),
	Vector2(2.4, -2.3), Vector2(3.6, -0.6), Vector2(-3.5, 0.6), Vector2(3.3, 1.8),
]
var rng := RandomNumberGenerator.new()
var pine_transforms: Array[Transform3D] = []

func _ready() -> void:
	rng.seed = 4207
	make_environment()
	make_water()
	make_island()
	var house := HOUSE.instantiate() as Node3D
	house.position = Vector3(0.5, 1.19, 0.2)
	add_child(house)
	make_trees()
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
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(180, 180)
	var water := shape(mesh, Vector3(0, -0.65, 0), Color("#32a8a9"))
	water.material_override.roughness = 0.38
	for i in range(110):
		var angle := rng.randf_range(0, TAU)
		var radius := rng.randf_range(5.5, 23)
		var glint := box(Vector3(cos(angle)*radius, -0.632, sin(angle)*radius), Vector3(rng.randf_range(0.15, 0.65), 0.008, 0.025), Color("#6ac5bd"))
		glint.rotation.y = -0.15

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
			var y: float = [-0.62, 0.1, 1.03, 1.16][k]
			if k == 1: y += rng.randf_range(-0.2, 0.2)
			ring.append(Vector3(cos(a)*radius, y, sin(a)*radius*0.82))
		rings.append(ring)
	for k in range(3):
		for i in range(n):
			var j := (i+1)%n
			var palette: Array = [Color("#83634d"), Color("#96755a"), Color("#715440")] if k < 2 else [Color("#76a74d"), Color("#81b454"), Color("#6e9e46")]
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
	var trees := MultiMesh.new()
	trees.transform_format = MultiMesh.TRANSFORM_3D
	trees.mesh = (model.find_child("Pine", true, false) as MeshInstance3D).mesh
	model.free()
	trees.instance_count = TREE_SITES.size()
	for i in TREE_SITES.size():
		var site: Vector2 = TREE_SITES[i]
		var height := rng.randf_range(0.8, 1.2)
		var orientation := Basis(Vector3.UP, i * 2.4).scaled(Vector3.ONE * height)
		# Sink the foot into the sloped grass at the island edge.
		var pose := Transform3D(orientation, Vector3(site.x, 1.02, site.y))
		pine_transforms.append(pose)
		trees.set_instance_transform(i, pose)
	var grove := MultiMeshInstance3D.new()
	grove.name = "Pines"
	grove.multimesh = trees
	add_child(grove)

func make_details() -> void:
	for i in range(26):
		var z := rng.randf_range(1.35, 3.65)
		var x := rng.randf_range(-0.38, 0.38) + sin(z*1.6)*0.45
		cone(Vector3(x, 1.19, z), 0.24, 0.24, 0.035, Color("#c6a575"), null, 6)
	for i in range(25):
		var x := rng.randf_range(-3.6, 3.6)
		var z := rng.randf_range(-2.5, 2.5)
		if abs(x-0.5) < 1.5 and abs(z-0.2) < 1.4: continue
		cone(Vector3(x, 1.24, z), 0.075, 0.035, 0.13, Color("#f4cd69"), null, 5)
