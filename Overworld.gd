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
	
	# Exit check: if at start tile and moving South
	if current_pos == Vector2i(6, 8) and dir == Vector2i.DOWN:
		trigger_run_evaluation()
		return
		
	var new_pos = current_pos + dir
	
	# Boundary check
	if new_pos.x < 0 or new_pos.x >= GameState.GRID_WIDTH or \
	   new_pos.y < 0 or new_pos.y >= GameState.GRID_HEIGHT:
		return
		
	GameState.current_overworld_pos = new_pos
	
	# Reveal current tile if hidden
	if GameState.overworld_grid.has(new_pos) and not GameState.overworld_grid[new_pos]["revealed"]:
		reveal_tile_at(new_pos)
	
	update_player_position()

func reveal_tile_at(pos: Vector2i):
	# Persistence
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
