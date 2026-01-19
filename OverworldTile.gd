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
	elif special_type == "Start":
		background.color = Color(0.1, 0.3, 0.1, 1) # Dark green
		label.text = "EXIT"

func reveal(tile_data: Dictionary):
	is_revealed = true
	# type = tile_data.get("type", "Chamber")
	
	var n = tile_data.get("n", false)
	var s = tile_data.get("s", false)
	var e = tile_data.get("e", false)
	var w = tile_data.get("w", false)
	
	var connections = 0
	if n: connections += 1
	if s: connections += 1
	if e: connections += 1
	if w: connections += 1
	
	# Determine Type
	if connections == 4:
		type = "Chamber"
	elif connections == 3:
		type = "Crossroads"
	elif connections == 2:
		if (n and s) or (e and w):
			type = "Straight"
		else:
			type = "L-Turn"
	else:
		type = "Dead End"
	
	match type:
		"Straight": if background.color == Color(0.18, 0.18, 0.22, 1): background.color = Color(0.2, 0.4, 0.2, 1)
		"L-Turn": if background.color == Color(0.18, 0.18, 0.22, 1): background.color = Color(0.2, 0.2, 0.4, 1)
		"Crossroads": if background.color == Color(0.18, 0.18, 0.22, 1): background.color = Color(0.4, 0.2, 0.2, 1)
		"Chamber": if background.color == Color(0.18, 0.18, 0.22, 1): background.color = Color(0.4, 0.4, 0.2, 1)
		"Dead End": if background.color == Color(0.18, 0.18, 0.22, 1): background.color = Color(0.3, 0.3, 0.3, 1)
		
	# Simple door visualization
	icon.show()
	icon.modulate = Color(1, 1, 1, 0.1) # Very subtle background icon
	label.text = type
	
	# Create small markers for openings
	setup_doors(n, s, e, w)

func setup_doors(n, s, e, w):
	# Clear old markers if any (though usually only revealed once)
	for child in get_children():
		if child.name.begins_with("Door"): child.queue_free()
	
	if n: add_door(Vector2(0, -30))
	if s: add_door(Vector2(0, 30))
	if e: add_door(Vector2(30, 0))
	if w: add_door(Vector2(-30, 0))

func add_door(pos: Vector2):
	var d = ColorRect.new()
	d.name = "Door" + str(pos)
	d.size = Vector2(8, 8)
	d.position = pos - Vector2(4, 4)
	d.color = Color(1, 1, 0, 1) # Yellow door
	add_child(d)
