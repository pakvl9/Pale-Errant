extends Node2D

const MOVE_DISTANCE: float = 150.0
const SIDE_OFFSET: float = 25.0
const INIT_DURATION: float = 1.0
const ABYSS_DELAY: float = 0.0
const MIN_DURATION: float = 0.2
const MAX_DURATION: float = 1.5
const MIN_DIST: float = 100.0
const MAX_DIST: float = 600.0
const DURATION_SMOOTH: float = 2.0
const HALF_MOVE_DISTANCE: float = MOVE_DISTANCE / 2.0

@export var relaxation_steps: int = 5
@export var relaxation_decrease_percent: float = 1.0

var speed_bonus: float = 0.0
var hand_move_count: int = 0
var current_duration: float = INIT_DURATION

var initial_right_x: float
var initial_left_x: float

@onready var right_hand: AnimatedSprite2D = $right_hand
@onready var left_hand: AnimatedSprite2D = $left_hand
@onready var abyss: AnimatedSprite2D = $abyss
@onready var player: CharacterBody2D = $"../player"


func _ready() -> void:
	initial_right_x = right_hand.position.x
	initial_left_x = left_hand.position.x
	start_climbing()


func start_climbing() -> void:
	while is_instance_valid(player) and not player.is_dead:
		await move_hand(right_hand, 1, initial_right_x)
		$right_hand/particles.emitting = true
		await move_hand(left_hand, -1, initial_left_x)
		$left_hand/particles.emitting = true


func move_hand(hand: AnimatedSprite2D, side_sign: int, initial_x: float) -> void:
	hand.position.x = initial_x
	hand.play("idle")

	var start_hand_pos := hand.position
	var random_offset := randf_range(-20.0, 20.0)
	var start_abyss_y := abyss.position.y

	var duration_with_bonus := current_duration / (1.0 + speed_bonus / 100.0)
	duration_with_bonus = max(duration_with_bonus, 0.05)

	var tween_hand := create_tween()
	var tween_abyss := create_tween()

	tween_abyss.tween_interval(ABYSS_DELAY)

	tween_hand.tween_method(
		func(value: float):
			var x = start_hand_pos.x + side_sign * SIDE_OFFSET * sin(value * PI) + random_offset * value
			var y = start_hand_pos.y - MOVE_DISTANCE * value
			hand.position = Vector2(x, y),
		0.0, 1.0, duration_with_bonus
	)

	tween_abyss.tween_property(abyss, "position:y", start_abyss_y - HALF_MOVE_DISTANCE, duration_with_bonus)

	await tween_hand.finished
	await tween_abyss.finished

	hand.play("grab")

	hand_move_count += 1
	if hand_move_count >= relaxation_steps:
		speed_bonus = max(0.0, speed_bonus - relaxation_decrease_percent)
		hand_move_count = 0


func _process(delta: float) -> void:
	if not is_instance_valid(player):
		return

	var dist_y: float = abs(right_hand.global_position.y - player.global_position.y)

	if dist_y > 1024.0:
		position.y += 512.0

	var distance_factor: float = clamp((dist_y - MIN_DIST) / (MAX_DIST - MIN_DIST), 0.0, 1.0)
	var target_duration: float = lerp(MAX_DURATION, MIN_DURATION, distance_factor)
	current_duration = move_toward(current_duration, target_duration, DURATION_SMOOTH * delta)


func _on_hitbox_body_entered(body: Node2D) -> void:
	if body.has_method("die") and (body.is_in_group("enemy") or body.is_in_group("player")):
		body.die()
