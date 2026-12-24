extends SceneTree

func _initialize() -> void:
	var scene := load("res://game/buildings/house/house.tscn") as PackedScene
	if scene == null:
		quit(1)
		return
	var house := scene.instantiate()
	var model := house.get_node_or_null("Model")
	if model == null:
		push_error("House model missing")
		house.free()
		quit(1)
		return
	var bounds := AABB()
	var first := true
	var triangles := 0
	var materials := {}
	for mesh_node: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var box: AABB = mesh_node.get_aabb()
		var transform_to_house: Transform3D = Transform3D.IDENTITY
		var cursor: Node3D = mesh_node
		while cursor != house:
			transform_to_house = cursor.transform * transform_to_house
			cursor = cursor.get_parent() as Node3D
		box = transform_to_house * box
		bounds = box if first else bounds.merge(box)
		first = false
		for surface in mesh_node.mesh.get_surface_count():
			var arrays := mesh_node.mesh.surface_get_arrays(surface)
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			triangles += (indices.size() if not indices.is_empty() else vertices.size()) / 3
			var material := mesh_node.mesh.surface_get_material(surface)
			if material != null:
				materials[material.get_instance_id()] = true
	var valid := not first and bounds.size.x > 2.4 and bounds.size.z > 2.1 and bounds.size.y > 2.3 and absf(bounds.get_center().x) < 0.3 and absf(bounds.get_center().z) < 0.3 and absf(bounds.position.y) < 0.05 and triangles < 5000 and materials.size() > 3 and materials.size() <= 16
	print("House bounds: ", bounds, " triangles: ", triangles, " materials: ", materials.size())
	house.free()
	if not valid:
		push_error("House geometry outside budget or bounds")
	quit(0 if valid else 1)
