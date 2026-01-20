extends Node2D

@onready var walls = $Walls
@onready var player_spawn = $PlayerSpawn

const TILE_SIZE = 32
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
	var maze_size_px = GameState.MAZE_GRID_SIZE * TILE_SIZE
	var center = Vector2(maze_size_px, maze_size_px) / 2
	$Camera2D.position = center
	$Camera2D.anchor_mode = Camera2D.ANCHOR_MODE_DRAG_CENTER
	# Ensure walls node is at origin
	walls.position = Vector2.ZERO
	
	# Entry animation: Zoom in from a bit further out
	$Camera2D.zoom = Vector2(1.5, 1.5)
	create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).tween_property($Camera2D, "zoom", Vector2(1, 1), 0.5)

func _process(_delta):
	$HUD/VBox/GoldLabel.text = "Gold: " + str(GameState.pouch_gold)
	
	# Auto-exit if all remaining pellets are eaten
	if GameState.total_gold_in_maze > 0 and GameState.gold_collected_in_maze >= GameState.total_gold_in_maze:
		complete_room()

func complete_room():
	set_process(false)
	# Zoom out animation
	var tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.tween_property($Camera2D, "zoom", Vector2(0.5, 0.5), 0.4)
	await tween.finished
	get_tree().change_scene_to_file("res://Overworld.tscn")

func generate_maze():
	var tile_pos = GameState.current_maze_tile
	var tile_data = GameState.overworld_grid[tile_pos]
	var layout = GameState.get_room_layout(tile_pos)
	
	# Instantiate Walls and Pellets
	var eaten_pellets = tile_data.get("eaten_pellets", [])
	
	for y in range(GameState.MAZE_GRID_SIZE):
		for x in range(GameState.MAZE_GRID_SIZE):
			var pos = Vector2(x * TILE_SIZE, y * TILE_SIZE)
			var grid_pos = Vector2i(x, y)
			
			if layout[y][x] == '#':
				var wall = WALL_SCENE.instantiate()
				wall.position = pos
				walls.add_child(wall)
			elif layout[y][x] == '.':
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
	var current_pos = GameState.current_overworld_pos
	
	# Exit check (Moving south from start tile)
	if current_pos == Vector2i(6, 8) and dir == Vector2i.DOWN:
		var tile_data = GameState.overworld_grid.get(current_pos)
		if tile_data and tile_data.get("s", false):
			GameState.save_score(GameState.pouch_gold)
			GameState.delete_session()
			get_tree().change_scene_to_file("res://MainMenu.tscn")
			return

	if GameState.move_player(dir):
		# IF NEXT ROOM IS CLEARED -> ZOOM OUT (Go to map)
		if GameState.is_room_cleared(GameState.current_overworld_pos):
			var tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
			tween.tween_property($Camera2D, "zoom", Vector2(0.5, 0.5), 0.4)
			await tween.finished
			get_tree().change_scene_to_file("res://Overworld.tscn")
		else:
			# Seamless transition to the NEXT maze
			# We don't zoom out here to keep the flow fast
			get_tree().change_scene_to_file("res://Maze.tscn")
	else:
		# Fallback to map if move is blocked or invalid
		var tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tween.tween_property($Camera2D, "zoom", Vector2(0.5, 0.5), 0.4)
		await tween.finished
		get_tree().change_scene_to_file("res://Overworld.tscn")

func _on_back_to_overworld_pressed():
	var tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.tween_property($Camera2D, "zoom", Vector2(0.5, 0.5), 0.3)
	await tween.finished
	get_tree().change_scene_to_file("res://Overworld.tscn")
