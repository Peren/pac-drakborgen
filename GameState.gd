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

func record_pellet_eaten(tile_pos: Vector2i, pellet_grid_pos: Vector2i):
	var tile_data = overworld_grid.get(tile_pos)
	if tile_data:
		if not pellet_grid_pos in tile_data["eaten_pellets"]:
			tile_data["eaten_pellets"].append(pellet_grid_pos)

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
var high_scores = [] # List of scores

func _ready():
	load_scores()

func reset_game():
	overworld_grid = {}
	current_overworld_pos = Vector2i(6, 8) # Bottom center
	pouch_gold = 0
	daylight_timer = 300.0
	is_night = false
	current_gear = {"head": null, "body": null, "feet": null}
	
	generate_overworld_maze()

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
