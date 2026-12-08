extends Area2D

var deaths_on_this_scene : int = 0
var transition_shader_visible : bool = false

func _ready() -> void:
	pass

func _on_player_died() -> void:
	deaths_on_this_scene += 1

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and deaths_on_this_scene >= 2:
		SaveManager.advance_stage()
		
		show_shader_and_change_scene(body)

func show_shader_and_change_scene(player: Node2D) -> void:
	var shader_node = player.get_node("TransitionShader")
	if shader_node:
		shader_node.visible = true
		var material = shader_node.material as ShaderMaterial
		var tween = create_tween()
		tween.tween_method(
			func(value: float): material.set_shader_parameter("progress", value),
			0.0, 1.0, 1.0
		)
		await tween.finished
	
	get_tree().paused = true
	get_tree().change_scene_to_file("res://main.tscn")
