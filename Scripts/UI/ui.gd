extends CanvasLayer

@onready var score_label: Label = $Control/Score
@onready var player: CharacterBody2D = $"../.."
@onready var monster: Node2D = get_tree().get_first_node_in_group("monster")

var score: int = 0

var ability_score: float = 0.0
var earned_time_score: float = 0.0
var earned_height_score: float = 0.0
var displayed_score: float = 0.0

var prev_player_y: float = 0.0
var _last_displayed_int: int = -1

@export var time_score_per_second: float = 10.0
@export var height_score_multiplier: float = 1.0
@export var lerp_speed: float = 5.0


func _ready() -> void:
	displayed_score = 0.0
	if player:
		prev_player_y = player.position.y


func _process(delta: float) -> void:
	if not is_instance_valid(monster) or not is_instance_valid(player):
		return

	var speed_multiplier: float = 1.0 + 0.1 * monster.speed_bonus
	earned_time_score += delta * time_score_per_second * speed_multiplier

	var current_y: float = player.position.y
	var height_delta: float = max(0.0, prev_player_y - current_y)
	earned_height_score += height_delta * height_score_multiplier * speed_multiplier
	prev_player_y = current_y

	var target_score: float = max(0.0, ability_score + earned_time_score + earned_height_score)
	displayed_score = lerp(displayed_score, target_score, delta * lerp_speed)

	var display_int: int = int(displayed_score)
	if display_int != _last_displayed_int:
		_last_displayed_int = display_int
		score = _last_displayed_int
		score_label.text = "score " + str(display_int)
