extends RefCounted

## Validates level set/level indices and generated maze geometry/reachability.

const WALL_CELL: int = 1


static func is_valid_level(set_num: int, level_num: int) -> bool:
	return set_num >= 1 and set_num <= 3 and level_num >= 1 and level_num <= 6


static func total_levels() -> int:
	return 3 * 6


## Validates that a maze dictionary has valid bounds, enclosed outer walls,
## and BFS reachability from spawn to boss, exit, checkpoint, shrine, and clues.
static func validate_maze(maze: Dictionary) -> Dictionary:
	var errors: Array[String] = []
	if maze.is_empty():
		return {"valid": false, "errors": ["empty maze"], "reachable_count": 0}
	var width: int = int(maze.get("width", 0))
	var height: int = int(maze.get("height", 0))
	var grid: Variant = maze.get("grid", [])
	if width < 5 or height < 5 or not (grid is Array) or grid.size() != height:
		return {"valid": false, "errors": ["invalid grid dimensions"], "reachable_count": 0}

	# Verify perimeter walls enclose the level completely.
	for x in range(width):
		if int(grid[0][x]) != WALL_CELL or int(grid[height - 1][x]) != WALL_CELL:
			errors.append("open horizontal boundary at x=%d" % x)
			break
	for y in range(height):
		if not (grid[y] is Array) or grid[y].size() != width:
			errors.append("ragged row at y=%d" % y)
			return {"valid": false, "errors": errors, "reachable_count": 0}
		if int(grid[y][0]) != WALL_CELL or int(grid[y][width - 1]) != WALL_CELL:
			errors.append("open vertical boundary at y=%d" % y)
			break

	var spawn: Vector2i = maze.get("spawn", Vector2i(-1, -1))
	if not _is_walkable(grid, width, height, spawn):
		errors.append("spawn is not walkable")
		return {"valid": false, "errors": errors, "reachable_count": 0}

	# BFS reachability sweep from spawn using an O(1) head-index cursor.
	var visited: Dictionary = {spawn: true}
	var queue: Array[Vector2i] = [spawn]
	var head: int = 0
	var dirs: Array[Vector2i] = [
		Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
	]
	while head < queue.size():
		var cur: Vector2i = queue[head]
		head += 1
		for d in dirs:
			var nxt := cur + d
			if not visited.has(nxt) and _is_walkable(grid, width, height, nxt):
				visited[nxt] = true
				queue.append(nxt)

	for key in ["boss_cell", "exit_cell", "checkpoint"]:
		var pt: Variant = maze.get(key)
		if not (pt is Vector2i) or not visited.has(pt):
			errors.append("%s is unreachable" % key)

	var shrine: Variant = maze.get("shrine", Vector2i(-1, -1))
	if shrine is Vector2i and shrine.x >= 0 and not visited.has(shrine):
		errors.append("shrine is unreachable")

	var clues: Variant = maze.get("clue_cells", [])
	if clues is Array:
		for c in clues:
			if not (c is Vector2i) or not visited.has(c):
				errors.append("clue cell unreachable")
				break

	return {
		"valid": errors.is_empty(),
		"errors": errors,
		"reachable_count": visited.size(),
	}


static func _is_walkable(grid: Array, width: int, height: int, cell: Vector2i) -> bool:
	if cell.x < 0 or cell.x >= width or cell.y < 0 or cell.y >= height:
		return false
	return int(grid[cell.y][cell.x]) != WALL_CELL
