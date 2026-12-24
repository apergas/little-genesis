extends RefCounted
## Materials shared by the island, the buildings and the people.

const SHADE := Color(0.05, 0.14, 0.12, 0.6)

static var _paint: StandardMaterial3D
static var _shade: PlaneMesh

## Every model keeps its colours and soft corners in its vertices, so one material is enough.
static func paint() -> StandardMaterial3D:
	if _paint == null:
		_paint = new_paint()
	return _paint

static func new_paint(tint := Color.WHITE) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.albedo_color = tint
	material.roughness = 0.85
	# A light edge separates each volume from the background.
	material.rim_enabled = true
	material.rim = 0.35
	material.rim_tint = 0.6
	return material

static func dress(model: Node) -> void:
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = paint()

## Meshes of a model by name, for repeated instances.
static func meshes(model: PackedScene) -> Dictionary[String, Mesh]:
	var found: Dictionary[String, Mesh] = {}
	var scene := model.instantiate()
	for mesh: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		found[mesh.name] = mesh.mesh
	scene.free()
	return found

## Soft contact shadow of one metre. The Mobile renderer has no ambient occlusion of its own.
static func shade_mesh() -> PlaneMesh:
	if _shade == null:
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_texture = soft_disc(SHADE)
		_shade = PlaneMesh.new()
		_shade.size = Vector2.ONE
		_shade.material = material
	return _shade

static func add_shade(parent: Node3D, size: float, height := 0.03) -> void:
	var shade := MeshInstance3D.new()
	shade.name = "Shade"
	shade.mesh = shade_mesh()
	shade.position.y = height
	shade.scale = Vector3.ONE * size
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(shade)

static func soft_disc(color: Color) -> GradientTexture2D:
	var ramp := Gradient.new()
	ramp.set_color(0, color)
	ramp.set_color(1, Color(color, 0.0))
	var picture := GradientTexture2D.new()
	picture.gradient = ramp
	picture.fill = GradientTexture2D.FILL_RADIAL
	picture.fill_from = Vector2(0.5, 0.5)
	picture.fill_to = Vector2(0.5, 0.0)
	return picture

## The web renderer shows the colours much darker than the native one. This brings both close.
static func web_curve() -> GradientTexture1D:
	var ramp := Gradient.new()
	ramp.set_color(0, Color.BLACK)
	ramp.set_color(1, Color.WHITE)
	for i in range(1, 12):
		var value := pow(i / 12.0, 2.2)
		ramp.add_point(value, Color(value, value, value).linear_to_srgb())
	var curve := GradientTexture1D.new()
	curve.gradient = ramp
	return curve
