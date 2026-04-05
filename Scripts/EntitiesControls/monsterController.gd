extends Node2D

@onready var monster: Node2D = $"."
@onready var right_hand: AnimatedSprite2D = $right_hand
@onready var left_hand: AnimatedSprite2D = $left_hand
@onready var abyss: AnimatedSprite2D = $abyss
@onready var player: CharacterBody2D = $"../player"

const MOVE_DISTANCE: float = 150.0
const SIDE_OFFSET: float = 25.0
const INIT_DURATION: float = 1.0
const SPEED_FACTOR: float = 0.995
const MIN_DURATION: float = 0.2
const ABYSS_DELAY: float = 0

var current_duration: float = INIT_DURATION
var initial_right_x: float
var initial_left_x: float

func _ready() -> void:
	initial_right_x = right_hand.position.x
	initial_left_x = left_hand.position.x
	start_climbing()

func start_climbing() -> void:
	while true:
		await move_hand(right_hand, 1, initial_right_x)
		$right_hand/particles.emitting = true
		await move_hand(left_hand, -1, initial_left_x)
		$left_hand/particles.emitting = true
		current_duration = max(MIN_DURATION, current_duration * SPEED_FACTOR)

func move_hand(hand: AnimatedSprite2D, side_sign: int, initial_x: float) -> void:
	hand.position.x = initial_x
	hand.play("idle")
	
	var start_hand_pos = hand.position
	var random_offset = randf_range(-20.0, 20.0)
	var start_abyss_pos = abyss.position
	
	var tween_hand = create_tween()
	var tween_abyss = create_tween()
	
	tween_abyss.tween_interval(ABYSS_DELAY)
	
	tween_hand.tween_method(
		func(value: float):
			var x = start_hand_pos.x + side_sign * SIDE_OFFSET * sin(value * PI) + random_offset * value
			var y = start_hand_pos.y - MOVE_DISTANCE * value
			hand.position = Vector2(x, y), 0.0, 1.0, current_duration
	)
	
	tween_abyss.tween_property(abyss, "position:y", start_abyss_pos.y - MOVE_DISTANCE/2, current_duration)
	
	await tween_hand.finished
	await tween_abyss.finished
	
	hand.play("grab")

func _process(_delta: float) -> void:
	if player == null:
		return
	
	var dist_y = abs($right_hand.global_position.y - player.global_position.y)
	if dist_y > 1024:
		monster.position.y += 512

func _on_hitbox_body_entered(body: Node2D) -> void:
	if body.is_in_group("enemy") or body.is_in_group("player"):
		body.die()
