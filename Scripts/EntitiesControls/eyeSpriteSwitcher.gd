extends AnimatedSprite2D

@export var min_interval: float = 1
@export var max_interval: float = 10
@onready var player: CharacterBody2D = $"../../../player"
@onready var iris: AnimatedSprite2D = $iris

var blink_timer: Timer
var eye_type: String = "normal"
var sub_mode: String = "normal"
var is_blinking: bool = false

func _ready() -> void:
	randomize()
	
	eye_type = "invert" if randf() < 0.5 else "normal"
	
	if eye_type == "normal":
		sub_mode = _random_sub_mode()
		_set_eye_and_iris_animation(sub_mode)
	else:
		_set_eye_and_iris_animation("invert")
	
	_update_iris_position()
	
	blink_timer = Timer.new()
	add_child(blink_timer)
	blink_timer.one_shot = true
	blink_timer.timeout.connect(_on_blink_timer_timeout)
	
	start_blink_timer()
	animation_finished.connect(_on_animation_finished)

func _set_eye_and_iris_animation(anim_name: String) -> void:
	play(anim_name)
	if iris:
		iris.play(anim_name)

func start_blink_timer() -> void:
	var interval = randf_range(min_interval, max_interval)
	blink_timer.start(interval)

func _random_sub_mode() -> String:
	var modes = ["normal", "aggressive", "happy"]
	return modes[randi() % modes.size()]

func _update_iris_position() -> void:
	if player == null:
		return
	
	var direction_global = (player.global_position - global_position).normalized()
	var offset = Vector2.ZERO
	
	match eye_type:
		"invert":
			offset = direction_global * 3
		"normal":
			match sub_mode:
				"normal":
					offset = direction_global * 3
				"aggressive":
					var hor = direction_global.x * 3
					offset = Vector2(hor, 0)
				"happy":
					offset = direction_global * 2.0
	if not (eye_type == "normal" and sub_mode == "aggressive"):
		offset.y += 2.0
	
	iris.position = offset

func _on_blink_timer_timeout() -> void:
	if is_blinking:
		return
	
	is_blinking = true
	iris.hide()
	
	if eye_type == "invert":
		play("Iblink")
	else:
		play("Nblink")

func _on_animation_finished() -> void:
	if not is_blinking:
		return
	
	is_blinking = false
	
	if eye_type == "normal":
		sub_mode = _random_sub_mode()
		_set_eye_and_iris_animation(sub_mode)
	else:
		_set_eye_and_iris_animation("invert")
	
	iris.show()
	_update_iris_position()
	start_blink_timer()

func _process(delta: float) -> void:
	if not is_blinking and iris.visible:
		_update_iris_position()
