extends SceneTree

const ISLAND := preload("res://game/world/island.tscn")

func _initialize() -> void:
	var previous: Array[Transform3D] = []
	for run in 2:
		var island := ISLAND.instantiate()
		root.add_child(island)
		await process_frame
		var grove := island.get_node_or_null("Pines") as MultiMeshInstance3D
		if grove == null or grove.multimesh == null or grove.multimesh.instance_count != 7:
			push_error("Expected seven instanced pines")
			quit(1)
			return
		var mesh := grove.multimesh.mesh
		if mesh == null or mesh.get_surface_count() != 1:
			push_error("Expected one shared pine surface")
			quit(1)
			return
		var bounds := mesh.get_aabb()
		var triangles := mesh.get_faces().size() / 3
		print("Pine bounds: ", bounds, " triangles: ", triangles)
		if absf(bounds.position.y) > 0.01 or absf(bounds.size.y - 2.61) > 0.01 or triangles != 62:
			push_error("Pine origin, scale or topology changed")
			quit(1)
			return
		for i in grove.multimesh.instance_count:
			var pose: Transform3D = island.pine_transforms[i]
			if DisplayServer.get_name() != "headless" and not pose.is_equal_approx(grove.multimesh.get_instance_transform(i)):
				push_error("Rendered pine does not match site")
				quit(1)
				return
			if run == 0:
				previous.append(pose)
			if not pose.is_equal_approx(previous[i]) or pose.origin != Vector3(
					island.TREE_SITES[i].x, 1.02, island.TREE_SITES[i].y):
				push_error("Unexpected pine transform")
				quit(1)
				return
		island.queue_free()
		await process_frame
	quit(0)
