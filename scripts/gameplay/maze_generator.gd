extends RefCounted

## Deterministic maze generator for all 18 levels (3 sets of 6).
## Produces a 2D cell grid where:
##   1 = living-flame wall
##   0 = obsidian corridor floor
##   2 = open Boss Arena chamber floor
## Guarantees perimeter enclosure, spawn cell, midpoint checkpoint, shrine
## (Sets 2-3), scattered lore clues, enemy spawns, pickups, boss spawn, and exit portal.

const CampaignData := preload("res://scripts/gameplay/campaign_data.gd")

const CELL_FLOOR: int = 0
const CELL_WALL: int = 1
const CELL_ARENA: int = 2


static func generate(set_num: int, level_num: int) -> Dictionary:
	var spec: Dictionary = CampaignData.get_level_spec(set_num, level_num)
	if spec.is_empty():
		return {}
	var width: int = int(spec["maze_width"])
	var height: int = int(spec["maze_height"])
	if width % 2 == 0:
		width += 1
	if height % 2 == 0:
		height += 1

	var rng := RandomNumberGenerator.new()
	rng.seed = set_num * 1009 + level_num * 6661 + 42

	var grid: Array = []
	for y in range(height):
		var row: Array[int] = []
		row.resize(width)
		row.fill(CELL_WALL)
		grid.append(row)

	# Recursive backtracker (iterative stack to avoid recursion limits).
	var spawn := Vector2i(1, 1)
	grid[spawn.y][spawn.x] = CELL_FLOOR
	var stack: Array[Vector2i] = [spawn]
	var dirs: Array[Vector2i] = [
		Vector2i(0, -2),
		Vector2i(2, 0),
		Vector2i(0, 2),
		Vector2i(-2, 0),
	]

	while not stack.is_empty():
		var cur: Vector2i = stack[stack.size() - 1]
		var neighbors: Array[Vector2i] = []
		for d in dirs:
			var nxt := cur + d
			if nxt.x > 0 and nxt.x < width - 1 and nxt.y > 0 and nxt.y < height - 1:
				if grid[nxt.y][nxt.x] == CELL_WALL:
					neighbors.append(nxt)
		if neighbors.is_empty():
			stack.pop_back()
		else:
			var chosen: Vector2i = neighbors[rng.randi_range(0, neighbors.size() - 1)]
			var mid := Vector2i((cur.x + chosen.x) >> 1, (cur.y + chosen.y) >> 1)
			grid[mid.y][mid.x] = CELL_FLOOR
			grid[chosen.y][chosen.x] = CELL_FLOOR
			stack.append(chosen)

	# Braid a few loops for Doom-style flanking and strafing.
	for y in range(2, height - 2):
		for x in range(2, width - 2):
			if grid[y][x] == CELL_WALL and rng.randf() < 0.14:
				var horiz_open: bool = grid[y][x - 1] == CELL_FLOOR and grid[y][x + 1] == CELL_FLOOR
				var vert_open: bool = grid[y - 1][x] == CELL_FLOOR and grid[y + 1][x] == CELL_FLOOR
				if horiz_open != vert_open:
					grid[y][x] = CELL_FLOOR

	# Carve a spacious 5x5 Boss Arena in the bottom-right corner inside the outer wall.
	var arena_min_x := maxi(3, width - 6)
	var arena_min_y := maxi(3, height - 6)
	for ay in range(arena_min_y, height - 1):
		for ax in range(arena_min_x, width - 1):
			grid[ay][ax] = CELL_ARENA

	# Ensure multiple clean approaches open into the arena from surrounding corridors.
	grid[arena_min_y][arena_min_x - 1] = CELL_FLOOR
	grid[arena_min_y - 1][arena_min_x] = CELL_FLOOR
	grid[mini(height - 2, arena_min_y + 2)][arena_min_x - 1] = CELL_FLOOR
	grid[arena_min_y - 1][mini(width - 2, arena_min_x + 2)] = CELL_FLOOR

	var boss_cell := Vector2i(width - 4, height - 4)
	var exit_cell := Vector2i(width - 2, height - 2)

	# Collect open corridor cells (excluding spawn and arena).
	var open_cells: Array[Vector2i] = []
	for y in range(1, height - 1):
		for x in range(1, width - 1):
			var c := Vector2i(x, y)
			if grid[y][x] == CELL_FLOOR and c != spawn:
				open_cells.append(c)

	# Sort by Manhattan distance from spawn to place landmarks deterministically.
	open_cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var da := absi(a.x - spawn.x) + absi(a.y - spawn.y)
		var db := absi(b.x - spawn.x) + absi(b.y - spawn.y)
		if da == db:
			return a.y < b.y if a.y != b.y else a.x < b.x
		return da < db
	)

	var checkpoint_cell := spawn
	if not open_cells.is_empty():
		checkpoint_cell = open_cells[open_cells.size() >> 1]

	var shrine_cell := Vector2i(-1, -1)
	if bool(spec.get("has_shrine", false)) and open_cells.size() > 3:
		shrine_cell = open_cells[mini(open_cells.size() - 1, int(float(open_cells.size()) / 3.0))]

	var used := {spawn: true, boss_cell: true, exit_cell: true, checkpoint_cell: true}
	if shrine_cell.x >= 0:
		used[shrine_cell] = true

	var clue_cells: Array[Vector2i] = []
	var clues_list: Array = spec.get("clues", [])
	for i in range(clues_list.size()):
		var target_idx := clampi(int((float(i + 1) / float(clues_list.size() + 1)) * float(open_cells.size())), 0, maxi(0, open_cells.size() - 1))
		var picked := _pick_unused(open_cells, target_idx, used)
		if picked.x >= 0:
			used[picked] = true
			clue_cells.append(picked)

	var enemy_cells: Array[Vector2i] = []
	var enemy_count: int = int(spec.get("enemy_count", 4))
	for i in range(enemy_count):
		var idx := clampi(int((float(i + 1) / float(enemy_count + 1)) * float(open_cells.size())), 1, maxi(1, open_cells.size() - 1))
		var picked := _pick_unused(open_cells, idx, used)
		if picked.x >= 0:
			used[picked] = true
			enemy_cells.append(picked)

	var pickup_cells: Array[Vector2i] = []
	var pickup_count := clampi(int(float(width + height) / 6.0), 6, 12)
	for i in range(pickup_count):
		var idx := clampi(int((float(i + 1) / float(pickup_count + 1)) * float(open_cells.size())), 0, maxi(0, open_cells.size() - 1))
		var picked := _pick_unused(open_cells, idx, used)
		if picked.x >= 0:
			used[picked] = true
			pickup_cells.append(picked)

	var grid_flat := PackedByteArray()
	grid_flat.resize(width * height)
	for y in range(height):
		var row_offset := y * width
		for x in range(width):
			grid_flat[row_offset + x] = int(grid[y][x])

	return {
		"set": set_num,
		"level": level_num,
		"width": width,
		"height": height,
		"grid": grid,
		"grid_flat": grid_flat,
		"spawn": spawn,
		"checkpoint": checkpoint_cell,
		"shrine": shrine_cell,
		"boss_cell": boss_cell,
		"exit_cell": exit_cell,
		"clue_cells": clue_cells,
		"enemy_cells": enemy_cells,
		"pickup_cells": pickup_cells,
	}


static func cell_at(maze: Dictionary, x: int, y: int) -> int:
	var width: int = int(maze.get("width", 0))
	var height: int = int(maze.get("height", 0))
	if x < 0 or x >= width or y < 0 or y >= height:
		return CELL_WALL
	var flat: Variant = maze.get("grid_flat", null)
	if flat is PackedByteArray and (flat as PackedByteArray).size() == width * height:
		return int((flat as PackedByteArray)[y * width + x])
	var grid: Variant = maze.get("grid", [])
	if grid is Array and y < grid.size() and x < grid[y].size():
		return int(grid[y][x])
	return CELL_WALL


static func _pick_unused(cells: Array[Vector2i], start_idx: int, used: Dictionary) -> Vector2i:
	if cells.is_empty():
		return Vector2i(-1, -1)
	var n := cells.size()
	for offset in range(n):
		var c: Vector2i = cells[(start_idx + offset) % n]
		if not used.has(c):
			return c
	return Vector2i(-1, -1)
