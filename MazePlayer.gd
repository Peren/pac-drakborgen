extends CharacterBody2D

const SPEED = 200.0
const TILE_SIZE = 32
const MAZE_SIZE_PIXELS = 19 * 32

signal exit_requested(direction: Vector2i)

var current_dir = Vector2.ZERO
var next_dir = Vector2.ZERO
var target_pos = Vector2.ZERO
var is_moving = false

func _ready():
	add_to_group("player")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 1
	collision_mask = 1
	# Snap to current cell center immediately
	target_pos = position

func _physics_process(delta):
	# 1. Buffer Input
	var input_vec = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if input_vec.x > 0.5: next_dir = Vector2.RIGHT
	elif input_vec.x < -0.5: next_dir = Vector2.LEFT
	elif input_vec.y > 0.5: next_dir = Vector2.DOWN
	elif input_vec.y < -0.5: next_dir = Vector2.UP
	
	# 2. Movement Logic
	if not is_moving:
		# Check if we can turn to the buffered direction
		if next_dir != Vector2.ZERO and can_move_to(position + next_dir * TILE_SIZE):
			current_dir = next_dir
			target_pos = position + current_dir * TILE_SIZE
			is_moving = true
		# Or keep going straight
		elif current_dir != Vector2.ZERO and can_move_to(position + current_dir * TILE_SIZE):
			target_pos = position + current_dir * TILE_SIZE
			is_moving = true
	
	if is_moving:
		var move_dist = SPEED * delta
		position = position.move_toward(target_pos, move_dist)
		
		if position == target_pos:
			is_moving = false
			# Edge check when reaching a cell center
			check_boundaries()

func can_move_to(pos: Vector2) -> bool:
	var motion = pos - position
	# Use test_move to check for walls
	return not test_move(transform, motion)

func check_boundaries():
	if position.x < 0: exit_requested.emit(Vector2i.LEFT)
	elif position.x > MAZE_SIZE_PIXELS: exit_requested.emit(Vector2i.RIGHT)
	elif position.y < 0: exit_requested.emit(Vector2i.UP)
	elif position.y > MAZE_SIZE_PIXELS: exit_requested.emit(Vector2i.DOWN)
