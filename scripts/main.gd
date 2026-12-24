extends Node3D

var camera: Camera3D
var yaw := 0.65
var pitch := 0.62
var zoom := 19.0
var dragging := false
var touches := {}
var rng := RandomNumberGenerator.new()
var world := Node3D.new()

func _ready() -> void:
	rng.seed = 4207
	add_child(world)
	make_environment()
	make_water()
	make_island()
	make_house()
	make_trees()
	make_details()
	camera = Camera3D.new()
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.current = true
	get_viewport().size_changed.connect(update_camera)
	update_camera()
	make_caption()

func material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.88
	return m

func shape(mesh: Mesh, pos: Vector3, color: Color, parent: Node3D = null) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material(color)
	(parent if parent != null else world).add_child(node)
	node.position = pos
	return node

func box(pos: Vector3, dimensions: Vector3, color: Color, parent: Node3D = null) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	return shape(mesh, pos, color, parent)

func cone(pos: Vector3, bottom: float, top: float, height: float, color: Color, parent: Node3D = null, sides := 7) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 1
	return shape(mesh, pos, color, parent)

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
	world.add_child(land)
	for i in range(24):
		var a := TAU * i / 24
		rock(Vector3(cos(a)*5.8, -0.35, sin(a)*4.75), Vector3(0.38, rng.randf_range(0.25, 0.55), 0.38), Color("#89745f"))

func add_triangle(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	st.set_color(color)
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)

func make_house() -> void:
	var home := Node3D.new()
	world.add_child(home)
	home.position = Vector3(0.5, 1.19, 0.2)
	box(Vector3(0, 0.12, 0), Vector3(2.4, 0.24, 2.1), Color("#aa8c68"), home)
	box(Vector3(0, 0.91, 0), Vector3(2.15, 1.45, 1.8), Color("#f0d7a2"), home)
	for side in [-1, 1]:
		var roof := box(Vector3(side*0.62, 1.94, 0), Vector3(1.53, 0.16, 2.2), Color("#db7038"), home)
		roof.rotation.z = -side * 0.48
	box(Vector3(0.65, 2.13, -0.45), Vector3(0.32, 0.85, 0.34), Color("#a65d40"), home)
	box(Vector3(0, 0.68, 0.917), Vector3(0.52, 1.05, 0.08), Color("#795035"), home)
	for x in [-0.75, 0.75]:
		box(Vector3(x, 1.05, 0.93), Vector3(0.43, 0.48, 0.08), Color("#80583a"), home)
		box(Vector3(x, 1.05, 0.98), Vector3(0.32, 0.35, 0.05), Color("#8cc9c1"), home)

func make_trees() -> void:
	for p in [Vector3(-3.2,0,-1.7), Vector3(-2.2,0,-2.8), Vector3(0,0,-3.1), Vector3(2.4,0,-2.3), Vector3(3.6,0,-0.6), Vector3(-3.5,0,0.6), Vector3(3.3,0,1.8)]:
		var h := rng.randf_range(0.8, 1.2)
		cone(Vector3(p.x, 1.18+0.36*h, p.z), 0.13, 0.09, 0.72*h, Color("#765033"))
		cone(Vector3(p.x, 1.18+1.03*h, p.z), 0.64*h, 0.06, 1.15*h, Color("#43834a"))
		cone(Vector3(p.x, 1.18+1.56*h, p.z), 0.46*h, 0.02, 0.92*h, Color("#599951"))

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

func update_camera() -> void:
	if not is_instance_valid(camera): return
	var aspect := get_viewport().get_visible_rect().size
	var portrait := maxf(1.0, aspect.y / maxf(aspect.x, 1.0))
	camera.size = zoom * portrait
	var target := Vector3(0, 0.55, 0)
	camera.position = target + Vector3(sin(yaw)*cos(pitch), sin(pitch), cos(yaw)*cos(pitch))*30
	camera.look_at(target, Vector3.UP)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT: dragging = event.pressed
		if event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP: zoom = maxf(11, zoom-1)
		if event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN: zoom = minf(30, zoom+1)
		update_camera()
	elif event is InputEventMouseMotion and dragging:
		rotate_camera(event.relative)
	elif event is InputEventScreenTouch:
		if event.pressed: touches[event.index] = true
		else: touches.erase(event.index)
	elif event is InputEventScreenDrag:
		if touches.size() == 1: rotate_camera(event.relative)
	elif event is InputEventMagnifyGesture:
		zoom = clampf(zoom / event.factor, 11, 30)
		update_camera()

func rotate_camera(delta: Vector2) -> void:
	yaw -= delta.x * 0.007
	pitch = clampf(pitch + delta.y * 0.005, 0.3, 1.22)
	update_camera()

func make_caption() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var label := Label.new()
	label.text = "LITTLE GENESIS"
	label.position = Vector2(22, 16)
	label.add_theme_font_size_override("font_size", 22)
	label.add_theme_color_override("font_color", Color("#f5e4bd"))
	label.add_theme_color_override("font_shadow_color", Color("#244651"))
	label.add_theme_constant_override("shadow_offset_y", 2)
	layer.add_child(label)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
