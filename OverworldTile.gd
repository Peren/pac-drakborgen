extends Node2D

var coords = Vector2i.ZERO
var is_revealed = false
var type = "Hidden"

@onready var background = $Background
@onready var icon = $Icon
@onready var label = $CoordsLabel

func hide_tile():
	is_revealed = false
	background.color = Color(0.2, 0.2, 0.25, 1) # Dark greyish blue
	icon.hide()
	label.text = ""

func set_special(special_type: String):
	if special_type == "Vault":
		background.color = Color(0.4, 0.2, 0.1, 1) # Dark brown red
		label.text = "VAULT"

func reveal(tile_data: Dictionary):
	is_revealed = true
	type = tile_data.get("type", "Chamber")
	background.color = Color(0.4, 0.4, 0.5, 1) # Lighter stone color
	icon.show()
	# Here we would set the icon texture based on type (Straight, L-Turn, etc.)
	label.text = type
