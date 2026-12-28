extends RefCounted

const WIDTH: int = 7
const HEIGHT: int = 5


static func expected(row: int, target: int, mirrors: Array, mask: int, beacons: Array) -> bool:
	var dirs: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]
	var slash_dir: Array[int] = [3, 2, 1, 0]
	var backslash_dir: Array[int] = [1, 0, 3, 2]
	var mirror_bits: Dictionary[int, int] = {}
	for k: int in range(mirrors.size()):
		mirror_bits[int(mirrors[k])] = (mask >> k) & 1
	var remaining: Dictionary[int, bool] = {}
	for i: int in range(beacons.size()):
		remaining[int(beacons[i])] = true
	var visited: Dictionary[int, bool] = {}
	var x: int = 0
	var y: int = row
	var dir: int = 0
	while x >= 0 and x < WIDTH and y >= 0 and y < HEIGHT:
		var cell: int = WIDTH * y + x
		var state: int = cell * 4 + dir
		if visited.has(state):
			return false
		visited[state] = true
		remaining.erase(cell)
		if mirror_bits.has(cell):
			dir = backslash_dir[dir] if mirror_bits[cell] == 1 else slash_dir[dir]
		var step: Vector2i = dirs[dir]
		x += step.x
		y += step.y
	return x == WIDTH and y == target and dir == 0 and remaining.is_empty()
