extends RefCounted
## Places the logical map of the simulation on the island.

const WorldState := preload("res://simulation/world_state.gd")

const CELL := 0.72
const FLATTEN := 0.82
const TILES := {"fruit": "B", "forest": "T", "rock": "R"}

static func to_world(cell: Vector2i) -> Vector3:
	var center := Vector2(WorldState.MAP[0].length() - 1, WorldState.MAP.size() - 1) / 2.0
	var flat := (Vector2(cell) - center) * CELL
	return Vector3(flat.x, ground(flat), flat.y)

static func to_cell(point: Vector3) -> Vector2i:
	var center := Vector2(WorldState.MAP[0].length() - 1, WorldState.MAP.size() - 1) / 2.0
	return Vector2i((Vector2(point.x, point.z) / CELL + center).round())

## Height of the grass, the same curve as the island model.
static func ground(flat: Vector2) -> float:
	var round_point := Vector2(flat.x, flat.y / FLATTEN)
	return 1.18 - 0.06 * smoothstep(0.5, 0.84, round_point.length() / coast(round_point.angle()))

## Distance from the centre to the coast, the same outline as the island model and the sea.
static func coast(angle: float) -> float:
	return 5.35 + 0.2 * sin(2 * angle + 0.6) + 0.16 * sin(3 * angle + 2.1) + 0.1 * sin(5 * angle + 0.4)

static func cells(tile: String) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for y in WorldState.MAP.size():
		for x in WorldState.MAP[y].length():
			if WorldState.MAP[y][x] == tile:
				found.append(Vector2i(x, y))
	return found

## Direction from a working cell to the resource next to it.
static func towards_resource(cell: Vector2i, site: String) -> Vector2i:
	for offset: Vector2i in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
		var next := cell + offset
		if TILES.has(site) and WorldState.MAP[next.y][next.x] == TILES[site]:
			return offset
	return Vector2i.DOWN
