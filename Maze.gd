extends Node2D

@onready var walls = $Walls
@onready var player_spawn = $PlayerSpawn

const TILE_SIZE = 32
const GRID_SIZE = 19 # 19x19
const WALL_SCENE = preload("res://Wall.tscn")
const PLAYER_SCENE = preload("res://MazePlayer.tscn")
const PELLET_SCENE = preload("res://Pellet.tscn")

var maze_offset = Vector2.ZERO

func _ready():
	GameState.gold_collected_in_maze = 0
	GameState.total_gold_in_maze = 0
	calculate_layout()
	generate_maze()
	spawn_player()

func calculate_layout():
	# Center the camera on the maze
	var maze_size_px = GRID_SIZE * TILE_SIZE
	var center = Vector2(maze_size_px, maze_size_px) / 2
	$Camera2D.position = center
	$Camera2D.anchor_mode = Camera2D.ANCHOR_MODE_DRAG_CENTER
	# Ensure walls node is at origin
	walls.position = Vector2.ZERO

func _process(_delta):
	$HUD/VBox/GoldLabel.text = "Gold: " + str(GameState.pouch_gold)
	
	# Auto-exit if all remaining pellets are eaten
	if GameState.total_gold_in_maze > 0 and GameState.gold_collected_in_maze >= GameState.total_gold_in_maze:
		complete_room()

func complete_room():
	set_process(false)
	# Brief pause for triumph feedback
	await get_tree().create_timer(0.6).timeout
	get_tree().change_scene_to_file("res://Overworld.tscn")

func generate_maze():
	var tile_data = GameState.overworld_grid[GameState.current_maze_tile]
	var layout = [] # 2D array of bools (true = wall)
	
	# Initialize all as walls
	for y in range(GRID_SIZE):
		layout.append([])
		for x in range(GRID_SIZE):
			layout[y].append(true)
			
	# Carve paths
	# Horizontal corridor
	for x in range(GRID_SIZE):
		layout[9][x] = false
	# Vertical corridor
	for y in range(GRID_SIZE):
		layout[y][9] = false
		
	# Block doors if not connected
	if not tile_data.get("n", false): layout[0][9] = true
	if not tile_data.get("s", false): layout[GRID_SIZE-1][9] = true
	if not tile_data.get("w", false): layout[9][0] = true
	if not tile_data.get("e", false): layout[9][GRID_SIZE-1] = true
	
	# Add some structural inner paths
	for y in [3, 6, 12, 15]:
		for x in range(3, GRID_SIZE-3):
			layout[y][x] = false
	for x in [3, 6, 12, 15]:
		for y in range(3, GRID_SIZE-3):
			layout[y][x] = false

	# Instantiate Walls and Pellets
	var eaten_pellets = tile_data.get("eaten_pellets", [])
	
	for y in range(GRID_SIZE):
		for x in range(GRID_SIZE):
			var pos = Vector2(x * TILE_SIZE, y * TILE_SIZE)
			var grid_pos = Vector2i(x, y)
			
			if layout[y][x]:
				var wall = WALL_SCENE.instantiate()
				wall.position = pos
				walls.add_child(wall)
			else:
				# Only spawn pellet if not already eaten
				if not grid_pos in eaten_pellets:
					var pellet = PELLET_SCENE.instantiate()
					pellet.position = pos + Vector2(16, 16)
					pellet.grid_pos = grid_pos
					walls.add_child(pellet)
					GameState.total_gold_in_maze += 1

func spawn_player():
	var p = PLAYER_SCENE.instantiate()
	var spawn_pos = Vector2(9, 9) # Default Center
	
	# Entry logic based on last movement
	match GameState.last_move_dir:
		Vector2i.UP:    spawn_pos = Vector2(9, 18) # Entered from South
		Vector2i.DOWN:  spawn_pos = Vector2(9, 0)  # Entered from North
		Vector2i.LEFT:  spawn_pos = Vector2(18, 9) # Entered from East
		Vector2i.RIGHT: spawn_pos = Vector2(0, 9)  # Entered from West
		
	p.position = spawn_pos * TILE_SIZE + Vector2(16, 16)
	p.exit_requested.connect(_on_player_exit)
	walls.add_child(p)

func _on_player_exit(dir: Vector2i):
	GameState.current_overworld_pos += dir
	get_tree().change_scene_to_file("res://Overworld.tscn")

func _on_back_to_overworld_pressed():
	get_tree().change_scene_to_file("res://Overworld.tscn")
