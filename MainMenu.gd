extends Control

func _ready():
	update_high_scores()

func update_high_scores():
	var list_label = $MainLayout/HighScoreContainer/ScoreList
	var scores = GameState.high_scores
	
	if scores.is_empty():
		list_label.text = "No runs yet..."
		return
		
	var text = ""
	for i in range(scores.size()):
		text += str(i + 1) + ". " + str(scores[i]) + " Gold\n"
	list_label.text = text

func _on_start_button_pressed():
	# For now, just print. Later we will change to the Overworld scene.
	print("Starting Game...")
	# GameState.reset_game()
	# get_tree().change_scene_to_file("res://Overworld.tscn")

func _on_exit_button_pressed():
	get_tree().quit()
