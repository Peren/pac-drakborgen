extends Node2D

@onready var tile_parent = $TileParent
const TILE_SCENE = preload("res://OverworldTile.tscn")
const PLAYER_SCENE = preload("res://OverworldPlayer.tscn")
const TILE_SIZE = 70 # 64 + 6 spacing

var player_marker: Node2D
var camera: Camera2D

func _ready():
	setup_camera()
	setup_overworld()
	spawn_player()
	
	# Entry animation if coming from Maze
	animate_entry()

func setup_camera():
	camera = Camera2D.new()
	add_child(camera)
	camera.anchor_mode = Camera2D.ANCHOR_MODE_DRAG_CENTER
	# Center the camera on the whole grid initially or follow player
	# Given 13x9 tiles of 70px: 910x630. Center is ~455, 315.
	camera.position = Vector2(GameState.GRID_WIDTH * TILE_SIZE, GameState.GRID_HEIGHT * TILE_SIZE) / 2

func animate_entry():
	# If we just came from a maze, we should start zoomed in and zoom out
	# For simplicity, let's always do a slight zoom out to settle the view
	camera.zoom = Vector2(2.0, 2.0)
	var tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(camera, "zoom", Vector2(1.0, 1.0), 0.8)
	var target_center = Vector2(GameState.GRID_WIDTH * TILE_SIZE, GameState.GRID_HEIGHT * TILE_SIZE) / 2
	tween.tween_property(camera, "position", target_center, 0.8)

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
	
	# Exit check (Moving south from start tile)
	if current_pos == Vector2i(6, 8) and dir == Vector2i.DOWN:
		var tile_data = GameState.overworld_grid.get(current_pos)
		if tile_data and tile_data.get("s", false):
			trigger_run_evaluation()
			return

	if GameState.move_player(dir):
		# Visual update
		setup_overworld()
		update_player_position()
		
		# Transition to Maze ONLY if NOT cleared
		if not GameState.is_room_cleared(GameState.current_overworld_pos):
			# Zoom animation
			var target_pos = player_marker.position
			var tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
			tween.tween_property(camera, "position", target_pos, 0.4)
			tween.tween_property(camera, "zoom", Vector2(4.0, 4.0), 0.4)
			
			await tween.finished
			get_tree().change_scene_to_file("res://Maze.tscn")
		# If cleared, we just stay on the map

func reveal_tile_at(pos: Vector2i):
	# Redundant if using move_player, but kept for manually revealing if needed
	if not GameState.overworld_grid.has(pos):
		return
	GameState.overworld_grid[pos]["revealed"] = true
	setup_overworld()

func spawn_player():
	player_marker = PLAYER_SCENE.instantiate()
	add_child(player_marker)
	update_player_position()
	
	# Reveal start tile
	GameState.overworld_grid[GameState.current_overworld_pos]["revealed"] = true
	setup_overworld()

func update_player_position():
	var grid_pos = GameState.current_overworld_pos
	player_marker.position = Vector2(grid_pos.x * TILE_SIZE, grid_pos.y * TILE_SIZE)

func trigger_run_evaluation():
	# For now, just save and go back to menu. 
	# Later we can add a dedicated evaluation screen.
	GameState.save_score(GameState.pouch_gold)
	GameState.delete_session()
	get_tree().change_scene_to_file("res://MainMenu.tscn")

func _on_back_to_menu_pressed():
	get_tree().change_scene_to_file("res://MainMenu.tscn")
