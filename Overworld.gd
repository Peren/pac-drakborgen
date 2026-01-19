extends Node2D

@onready var tile_parent = $TileParent
const TILE_SCENE = preload("res://OverworldTile.tscn")
const PLAYER_SCENE = preload("res://OverworldPlayer.tscn")
const TILE_SIZE = 70 # 64 + 6 spacing

var player_marker: Node2D

func _ready():
	setup_overworld()
	spawn_player()

func setup_overworld():
	for child in tile_parent.get_children():
		child.queue_free()
	
	for y in range(GameState.GRID_HEIGHT):
		for x in range(GameState.GRID_WIDTH):
			var tile = TILE_SCENE.instantiate()
			var pos = Vector2i(x, y)
			
			tile.coords = pos
			tile.position = Vector2(x * TILE_SIZE, y * TILE_SIZE)
			tile_parent.add_child(tile)
			
			if x == 6 and y == 4:
				tile.set_special("Vault")
			if x == 6 and y == 8:
				tile.set_special("Start")
			
			if GameState.overworld_grid[pos]["revealed"]:
				tile.reveal(GameState.overworld_grid[pos])
			else:
				tile.hide_tile()

func _unhandled_input(event):
	var dir = Vector2i.ZERO
	if event.is_action_pressed("ui_up") or event.is_action_pressed("move_up"):
		dir = Vector2i.UP
	elif event.is_action_pressed("ui_down") or event.is_action_pressed("move_down"):
		dir = Vector2i.DOWN
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("move_left"):
		dir = Vector2i.LEFT
	elif event.is_action_pressed("ui_right") or event.is_action_pressed("move_right"):
		dir = Vector2i.RIGHT
		
	if dir != Vector2i.ZERO:
		attempt_move(dir)

func attempt_move(dir: Vector2i):
	var current_pos = GameState.current_overworld_pos
	var current_tile_data = GameState.overworld_grid.get(current_pos)
	
	if not current_tile_data:
		return

	# Connection check
	var can_move = false
	if dir == Vector2i.UP and current_tile_data.get("n", false): can_move = true
	elif dir == Vector2i.DOWN and current_tile_data.get("s", false): can_move = true
	elif dir == Vector2i.LEFT and current_tile_data.get("w", false): can_move = true
	elif dir == Vector2i.RIGHT and current_tile_data.get("e", false): can_move = true
	
	if not can_move:
		return
	
	# Exit check: if at start tile and moving South (Already handled by can_move s: true)
	if current_pos == Vector2i(6, 8) and dir == Vector2i.DOWN:
		trigger_run_evaluation()
		return
		
	var new_pos = current_pos + dir
		
	GameState.current_overworld_pos = new_pos
	
	# Reveal current tile if hidden
	if GameState.overworld_grid.has(new_pos) and not GameState.overworld_grid[new_pos]["revealed"]:
		reveal_tile_at(new_pos)
	
	update_player_position()
	
	# Transition to Maze (Delay slightly for visual feedback)
	await get_tree().create_timer(0.4).timeout
	enter_maze(new_pos, dir)

func enter_maze(pos: Vector2i, dir: Vector2i):
	GameState.current_maze_tile = pos
	GameState.last_move_dir = dir
	get_tree().change_scene_to_file("res://Maze.tscn")

func reveal_tile_at(pos: Vector2i):
	# Persistence
	if not GameState.overworld_grid.has(pos):
		return
	
	GameState.overworld_grid[pos]["revealed"] = true
	
	# Update visual tile
	for child in tile_parent.get_children():
		if child.coords == pos:
			child.reveal(GameState.overworld_grid[pos])
			break

func spawn_player():
	player_marker = PLAYER_SCENE.instantiate()
	add_child(player_marker)
	update_player_position()
	
	# Reveal start tile
	reveal_tile_at(GameState.current_overworld_pos)

func update_player_position():
	var grid_pos = GameState.current_overworld_pos
	player_marker.position = Vector2(grid_pos.x * TILE_SIZE, grid_pos.y * TILE_SIZE)

func trigger_run_evaluation():
	# For now, just save and go back to menu. 
	# Later we can add a dedicated evaluation screen.
	GameState.save_score(GameState.pouch_gold)
	get_tree().change_scene_to_file("res://MainMenu.tscn")

func _on_back_to_menu_pressed():
	get_tree().change_scene_to_file("res://MainMenu.tscn")
