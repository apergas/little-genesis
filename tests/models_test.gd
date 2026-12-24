extends SceneTree
## Size, origin and triangle budget of every model generated in Blender.

const BUDGET := {
	"res://game/world/models/island.glb": 16000, "res://game/world/models/pine.glb": 2500,
	"res://game/world/models/bush.glb": 4000, "res://game/world/models/rock.glb": 4000,
	"res://game/world/models/hearth.glb": 4000, "res://game/world/models/details.glb": 1500,
	"res://game/world/models/soil.glb": 2000, "res://game/buildings/farm/farm.glb": 14000,
	"res://game/buildings/shelter/shelter.glb": 14000, "res://game/worker/worker.glb": 7000,
	"res://game/buildings/sawmill/sawmill.glb": 14000, "res://game/buildings/quarry/quarry.glb": 14000,
	"res://game/buildings/workshop/workshop.glb": 14000,
}

var failures := 0

func check(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		failures += 1

func _initialize() -> void:
	for path: String in BUDGET:
		var model := (load(path) as PackedScene).instantiate()
		var triangles := 0
		for node: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			check(node.mesh.get_surface_count() == 1, "%s: one surface per part" % path)
			check(node.mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_COLOR != 0, "%s: keep vertex colours" % path)
			triangles += node.mesh.get_faces().size() / 3
		print(path.get_file(), " triangles: ", triangles)
		check(triangles > 0 and triangles <= BUDGET[path], "%s: triangle budget" % path)
		model.free()

	var previous: Array = []
	for run in 2:
		var island := preload("res://game/world/island.tscn").instantiate()
		root.add_child(island)
		await process_frame
		var pines := island.get_node("Pines") as MultiMeshInstance3D
		var bounds := pines.multimesh.mesh.get_aabb()
		check(pines.multimesh.instance_count == 8 and absf(bounds.position.y) < 0.02 and bounds.size.y > 1.8, "Eight pines on the ground")
		check(run == 0 or previous == island.pine_transforms, "Same island every time")
		previous = island.pine_transforms
		island.queue_free()
		await process_frame

	for kind: String in ["shelter", "farm", "sawmill", "quarry", "workshop"]:
		var building: Node3D = load("res://game/buildings/%s/%s.tscn" % [kind, kind]).instantiate()
		root.add_child(building)
		await process_frame
		check(building.stages.size() == building.model.get_child_count(), "%s: use every part" % kind)
		var visible_stages := []
		for done: float in [0.0, 0.5, 1.0]:
			building.show_progress(done)
			visible_stages.append(building.stages.filter(func(stage: String) -> bool: return building.model.get_node(stage).visible).size())
		check(visible_stages == [1, 2, 4], "%s: build in stages" % kind)
	print("Model failures: ", failures)
	quit(int(failures > 0))
