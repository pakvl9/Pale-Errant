extends Node2D

const MOVE_DURATION := 0.2
const TARGET_X := 375.0
const TARGET_Y := 295.0

const ANIM_RUN := "run"
const ANIM_RUNAWAY := "runaway"

@onready var dashes: Node2D = $Location/inscriptions/Dashes
@onready var dbljump: Node2D = $Location/inscriptions/Dbljump
@onready var dashinto: Node2D = $Location/inscriptions/Dashinto
@onready var echodash: Node2D = $Location/inscriptions/Echodash
@onready var start_label: Node2D = $Location/inscriptions/Start
@onready var door: Area2D = $door

@onready var mobile_controls_scene = preload("res://Scenes/UI/mobile_controls.tscn")
var mobile_controls: CanvasLayer = null

var door_triggered: bool = false
var player_body: CharacterBody2D = null
var player_sprite: AnimatedSprite2D = null
var player_in_door_zone: bool = false


func _ready() -> void:
	if DeviceDetector.is_mobile:
		mobile_controls = mobile_controls_scene.instantiate()
		add_child(mobile_controls)

	dashes.visible = false
	dbljump.visible = false
	dashinto.visible = false
	echodash.visible = false
	start_label.visible = false
	update_skill_visibility()


func update_skill_visibility() -> void:
	var stage := SaveManager.current_stage
	dashes.visible = stage >= 2
	dbljump.visible = stage >= 3
	dashinto.visible = stage >= 4
	echodash.visible = stage >= 5


func _on_start_show_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		start_label.visible = true


func _on_start_show_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		start_label.visible = false


func _on_door_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_in_door_zone = true
		player_body = body as CharacterBody2D
		if player_body:
			player_sprite = player_body.sprite as AnimatedSprite2D


func _on_door_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_in_door_zone = false
		if not door_triggered:
			player_body = null
			player_sprite = null


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("jump") and player_in_door_zone and not door_triggered:
		_start_door_sequence()


func _start_door_sequence() -> void:
	if player_body == null:
		return
	door_triggered = true

	if player_sprite and door:
		player_sprite.flip_h = door.global_position.x < player_body.global_position.x

	player_body.set_physics_process(false)
	player_body.set_process(false)
	player_body.velocity = Vector2.ZERO
	player_body.set_collision_layer_value(1, false)
	player_body.set_collision_mask_value(1, false)

	if player_sprite:
		player_sprite.play(ANIM_RUN)

	var target_pos := Vector2(TARGET_X, TARGET_Y)
	var tween := create_tween()
	tween.tween_property(player_body, "global_position", target_pos, MOVE_DURATION)
	tween.tween_callback(_play_runaway)


func _play_runaway() -> void:
	if player_sprite and player_sprite.sprite_frames and player_sprite.sprite_frames.has_animation(ANIM_RUNAWAY):
		player_sprite.play(ANIM_RUNAWAY)
		player_sprite.animation_finished.connect(_on_runaway_finished, CONNECT_ONE_SHOT)
	else:
		_change_scene()


func _on_runaway_finished(_anim_name: StringName = "") -> void:
	_change_scene()


func _change_scene() -> void:
	if player_body:
		player_body.set_collision_layer_value(1, true)
		player_body.set_collision_mask_value(1, true)
		player_body.set_physics_process(true)
		player_body.set_process(true)
	get_tree().change_scene_to_file("res://Scenes/main.tscn")
