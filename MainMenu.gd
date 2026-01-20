extends Control

func _ready():
	update_high_scores()
	update_continue_visibility()

func update_continue_visibility():
	var continue_btn = $MainLayout/TitleContainer/ButtonContainer/ContinueButton
	continue_btn.visible = GameState.has_save()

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

func _on_continue_button_pressed():
	print("Continuing Exploration...")
	if GameState.load_session():
		get_tree().change_scene_to_file("res://Overworld.tscn")

func _on_new_button_pressed():
	print("Starting New Exploration...")
	GameState.reset_game()
	get_tree().change_scene_to_file("res://Overworld.tscn")

func _on_exit_button_pressed():
	get_tree().quit()
