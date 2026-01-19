extends Node

# Macro State
var overworld_grid = {} # Vector2i -> TileData
var current_overworld_pos = Vector2i(0, 4) # Starting at the edge mid-height
const GRID_WIDTH = 13
const GRID_HEIGHT = 9

# Player State
var pouch_gold = 0
var current_gear = {
	"head": null,
	"body": null,
	"feet": null
}

# Systems
var daylight_timer = 300.0 # 5 minutes
var is_night = false

# Persistence
const SAVE_PATH = "user://hiscores.json"
var high_scores = [] # List of scores

func _ready():
	load_scores()

func reset_game():
	overworld_grid = {}
	current_overworld_pos = Vector2i(0, 5)
	pouch_gold = 0
	daylight_timer = 300.0
	is_night = false
	current_gear = {"head": null, "body": null, "feet": null}

func save_score(score: int):
	high_scores.append(score)
	high_scores.sort_custom(func(a, b): return a > b)
	high_scores = high_scores.slice(0, 10) # Keep top 10
	save_to_disk()

func save_to_disk():
	var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(high_scores))

func load_scores():
	if FileAccess.file_exists(SAVE_PATH):
		var file = FileAccess.open(SAVE_PATH, FileAccess.READ)
		var json = JSON.new()
		var error = json.parse(file.get_as_text())
		if error == OK:
			high_scores = json.data
