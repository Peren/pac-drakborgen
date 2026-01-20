extends Node

# Macro State
var overworld_grid = {} # Vector2i -> TileData
var current_overworld_pos = Vector2i(0, 4) # Starting at the edge mid-height
const GRID_WIDTH = 13
const GRID_HEIGHT = 9

# Maze State
signal room_key_collected
var current_maze_tile = Vector2i.ZERO # Which overworld tile are we in?
var last_move_dir = Vector2i.UP # Default to UP (entering from South)
var gold_collected_in_maze = 0
var total_gold_in_maze = 0
const MAZE_GRID_SIZE = 19

func is_room_cleared(tile_pos: Vector2i) -> bool:
	var tile_data = overworld_grid.get(tile_pos)
	if not tile_data: return true
	
	var layout = get_room_layout(tile_pos)
	var total_pellets = 0
	for y in range(MAZE_GRID_SIZE):
		for x in range(MAZE_GRID_SIZE):
			if not layout[y][x]: # It's a path
				total_pellets += 1
				
	return tile_data["eaten_pellets"].size() >= total_pellets

func get_room_layout(tile_pos: Vector2i) -> Array:
	var tile_data = overworld_grid.get(tile_pos)
	var layout = []
	if not tile_data: return layout
	
	# Initialize all as walls
	for y in range(MAZE_GRID_SIZE):
		layout.append([])
		for x in range(MAZE_GRID_SIZE):
			layout[y].append(true)
			
	# Carve paths (Static logic matching previous Maze.gd)
	for x in range(MAZE_GRID_SIZE): layout[9][x] = false
	for y in range(MAZE_GRID_SIZE): layout[y][9] = false
	
	# Block doors if not connected
	if not tile_data.get("n", false): layout[0][9] = true
	if not tile_data.get("s", false): layout[MAZE_GRID_SIZE-1][9] = true
	if not tile_data.get("w", false): layout[9][0] = true
	if not tile_data.get("e", false): layout[9][MAZE_GRID_SIZE-1] = true
	
	# Add some structural inner paths
	for y in [3, 6, 12, 15]:
		for x in range(3, MAZE_GRID_SIZE-3): layout[y][x] = false
	for x in [3, 6, 12, 15]:
		for y in range(3, MAZE_GRID_SIZE-3): layout[y][x] = false
		
	return layout

func record_pellet_eaten(tile_pos: Vector2i, pellet_grid_pos: Vector2i):
	var tile_data = overworld_grid.get(tile_pos)
	if tile_data:
		if not pellet_grid_pos in tile_data["eaten_pellets"]:
			tile_data["eaten_pellets"].append(pellet_grid_pos)
			save_session()

func move_player(dir: Vector2i) -> bool:
	var current_tile = overworld_grid.get(current_overworld_pos)
	if not current_tile: return false
	
	# Connection check
	var can_move = false
	if dir == Vector2i.UP and current_tile.get("n", false): can_move = true
	elif dir == Vector2i.DOWN and current_tile.get("s", false): can_move = true
	elif dir == Vector2i.LEFT and current_tile.get("w", false): can_move = true
	elif dir == Vector2i.RIGHT and current_tile.get("e", false): can_move = true
	
	if not can_move: return false
	
	# Transition
	current_overworld_pos += dir
	last_move_dir = dir
	current_maze_tile = current_overworld_pos
	
	# Reveal
	if overworld_grid.has(current_overworld_pos):
		overworld_grid[current_overworld_pos]["revealed"] = true
		
	save_session()
	return true

# Player State
var pouch_gold = 0
var current_gear = {
	"head": null,
	"body": null,
	"feet": null
}

# Systems
var daylight_timer = 300.0 # 5 minutes
var is_night = false
const DEV_MODE = true

# Persistence
const SAVE_PATH = "user://hiscores.json"
const SESSION_PATH = "user://session.save"
var high_scores = [] # List of scores

func _ready():
	load_scores()

func has_save() -> bool:
	return FileAccess.file_exists(SESSION_PATH)

func save_session():
	var data = {
		"overworld_grid": overworld_grid,
		"current_overworld_pos": current_overworld_pos,
		"pouch_gold": pouch_gold,
		"daylight_timer": daylight_timer,
		"is_night": is_night,
		"current_gear": current_gear
	}
	
	var file = FileAccess.open(SESSION_PATH, FileAccess.WRITE)
	file.store_string(var_to_str(data))

func load_session() -> bool:
	if not has_save(): return false
	
	var file = FileAccess.open(SESSION_PATH, FileAccess.READ)
	var data = str_to_var(file.get_as_text())
	if data == null: return false
	
	pouch_gold = data.get("pouch_gold", 0)
	daylight_timer = data.get("daylight_timer", 300.0)
	is_night = data.get("is_night", false)
	current_gear = data.get("current_gear", {"head": null, "body": null, "feet": null})
	current_overworld_pos = data.get("current_overworld_pos", Vector2i(6, 8))
	current_maze_tile = current_overworld_pos
	overworld_grid = data.get("overworld_grid", {})
		
	return true

func delete_session():
	if has_save():
		DirAccess.remove_absolute(SESSION_PATH)

func reset_game():
	delete_session()
	overworld_grid = {}
	current_overworld_pos = Vector2i(6, 8) # Bottom center
	pouch_gold = 0
	daylight_timer = 300.0
	is_night = false
	current_gear = {"head": null, "body": null, "feet": null}
	
	generate_overworld_maze()
	save_session() # Initial save

func generate_overworld_maze():
	# Randomized DFS (Recursive Backtracker)
	var stack = []
	var visited = []
	var vault_pos = Vector2i(6, 4)
	var start_pos = Vector2i(6, 8) # The entrance/exit
	
	stack.append(vault_pos) # Still start from center to guarantee connectivity to start_pos
	visited.append(vault_pos)
	
	# Initialize grid with closed doors
	for y in range(GRID_HEIGHT):
		for x in range(GRID_WIDTH):
			overworld_grid[Vector2i(x, y)] = {
				"n": false, "s": false, "e": false, "w": false, 
				"revealed": DEV_MODE,
				"eaten_pellets": [] # Array of Vector2i grid positions
			}
	
	# Force an exit door on the start tile
	overworld_grid[start_pos]["s"] = true
	
	while stack.size() > 0:
		var current = stack[-1]
		var neighbors = get_unvisited_neighbors(current, visited)
		
		if neighbors.size() > 0:
			var next = neighbors[randi() % neighbors.size()]
			connect_tiles(current, next)
			visited.append(next)
			stack.append(next)
		else:
			stack.pop_back()

func get_unvisited_neighbors(pos: Vector2i, visited: Array) -> Array:
	var neighbors = []
	var dirs = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
	for d in dirs:
		var n = pos + d
		if n.x >= 0 and n.x < GRID_WIDTH and n.y >= 0 and n.y < GRID_HEIGHT:
			if not n in visited:
				neighbors.append(n)
	return neighbors

func connect_tiles(a: Vector2i, b: Vector2i):
	if b == a + Vector2i.UP:
		overworld_grid[a]["n"] = true
		overworld_grid[b]["s"] = true
	elif b == a + Vector2i.DOWN:
		overworld_grid[a]["s"] = true
		overworld_grid[b]["n"] = true
	elif b == a + Vector2i.LEFT:
		overworld_grid[a]["w"] = true
		overworld_grid[b]["e"] = true
	elif b == a + Vector2i.RIGHT:
		overworld_grid[a]["e"] = true
		overworld_grid[b]["w"] = true

func save_score(score: int):
	high_scores.append(score)
	high_scores.sort_custom(func(a, b): return a > b)
	high_scores = high_scores.slice(0, 10) # Keep top 10
	save_to_disk()

func save_to_disk():
	var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(high_scores))

func load_scores():
	if FileAccess.file_exists(SAVE_PATH):
		var file = FileAccess.open(SAVE_PATH, FileAccess.READ)
		var json = JSON.new()
		var error = json.parse(file.get_as_text())
		if error == OK:
			high_scores = json.data
