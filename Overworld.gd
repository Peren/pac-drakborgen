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
			
			if GameState.overworld_grid.has(pos):
				tile.reveal(GameState.overworld_grid[pos])
			else:
				tile.hide_tile()

func spawn_player():
	player_marker = PLAYER_SCENE.instantiate()
	add_child(player_marker)
	update_player_position()

func update_player_position():
	var grid_pos = GameState.current_overworld_pos
	player_marker.position = Vector2(grid_pos.x * TILE_SIZE, grid_pos.y * TILE_SIZE)

func _on_back_to_menu_pressed():
	get_tree().change_scene_to_file("res://MainMenu.tscn")
