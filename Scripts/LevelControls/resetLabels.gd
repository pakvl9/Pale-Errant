extends Node2D

func _on_reset_show_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		$reset_show.visible = true


func _on_reset_show_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		$reset_show.visible = false


func _on_reset_2_show_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		$reset2_show.visible = true


func _on_reset_2_show_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		$reset2_show.visible = false
