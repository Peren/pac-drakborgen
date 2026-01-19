extends Area2D

var grid_pos: Vector2i

func _on_body_entered(body):
	if body.is_in_group("player"):
		GameState.record_pellet_eaten(GameState.current_maze_tile, grid_pos)
		GameState.gold_collected_in_maze += 1
		GameState.pouch_gold += 1
		queue_free()
