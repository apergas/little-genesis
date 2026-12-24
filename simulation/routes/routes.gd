extends RefCounted
## Shortest routes on the grid. The fixed neighbour order keeps every game reproducible.

const NEIGHBOURS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const NO_ROUTE := Vector2i(-1, -1)

## Next cell of the shortest route, the same cell on arrival or NO_ROUTE.
static func next_cell(walkable: Dictionary[Vector2i, bool], from: Vector2i, to: Vector2i) -> Vector2i:
	if not walkable.has(to):
		return NO_ROUTE
	if from == to:
		return to
	var distances: Dictionary[Vector2i, int] = {to: 0}
	var pending: Array[Vector2i] = [to]
	var index := 0
	while index < pending.size():
		var cell := pending[index]
		index += 1
		for offset in NEIGHBOURS:
			var neighbour := cell + offset
			if walkable.has(neighbour) and not distances.has(neighbour):
				distances[neighbour] = distances[cell] + 1
				pending.append(neighbour)
	var best := NO_ROUTE
	for offset in NEIGHBOURS:
		var neighbour := from + offset
		if distances.has(neighbour) and (best == NO_ROUTE or distances[neighbour] < distances[best]):
			best = neighbour
	return best
