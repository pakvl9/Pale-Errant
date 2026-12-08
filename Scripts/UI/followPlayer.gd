extends Control

var player: CharacterBody2D
var _last_player_pos: Vector2


func _ready() -> void:
	player = get_tree().get_first_node_in_group("player")
	if player:
		_last_player_pos = player.global_position
		global_position = _last_player_pos


func _process(_delta: float) -> void:
	if not is_instance_valid(player):
		return
	var pos := player.global_position
	if pos != _last_player_pos:
		_last_player_pos = pos
		global_position = pos
