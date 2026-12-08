extends Node

const SAVE_PATH = "user://save_game.json"

var best_score: int = 0
var current_stage: int = 5


func _ready() -> void:
	load_game()
	current_stage = 5


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		best_score = 0
		current_stage = 5
		return

	var file = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		best_score = 0
		current_stage = 5
		return

	var json_string = file.get_as_text()
	file.close()

	var json = JSON.new()
	var error = json.parse(json_string)
	if error == OK:
		var data = json.data
		if data is Dictionary:
			best_score = int(data.get("best_score", 0))
			current_stage = int(data.get("stage", 5))
		else:
			best_score = 0
			current_stage = 5
	else:
		best_score = 0
		current_stage = 1


func save_data() -> void:
	var data = {
		"best_score": best_score,
		"stage": current_stage
	}
	var json_string = JSON.stringify(data, "\t")
	var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(json_string)
		file.close()


func try_update_best_score(current_score: int) -> bool:
	if current_score > best_score:
		best_score = current_score
		save_data()
		return true
	return false


func reset_best_score() -> void:
	best_score = 0
	current_stage = 1
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(SAVE_PATH)


func advance_stage() -> void:
	current_stage = mini(current_stage + 1, 5)
	save_data()
