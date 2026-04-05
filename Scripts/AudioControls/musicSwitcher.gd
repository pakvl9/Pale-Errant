extends AudioStreamPlayer2D

@export var min_jump_interval: float = 0.5
@export var max_jump_interval: float = 3.0
@export var pause_probability: float = 0.3
@export var min_pause_duration: float = 0.1
@export var max_pause_duration: float = 0.5    

var rng = RandomNumberGenerator.new()
var stream_length: float = 0.0
var next_jump_time: float = 0.0
var is_random_mode: bool = false

func _ready():
	rng.randomize()
	if stream:
		stream_length = stream.get_length()
		if stream_length <= 0:
			push_error("Не удалось получить длину аудиопотока.")
	else:
		push_error("Аудиопоток не назначен.")
	start_glitch_mode()

func start_glitch_mode():
	if stream_length <= 0:
		return
	seek(rng.randf_range(0.0, stream_length))
	play()
	is_random_mode = true
	_schedule_next_jump()

func stop_glitch_mode():
	is_random_mode = false

func _schedule_next_jump():
	var interval = rng.randf_range(min_jump_interval, max_jump_interval)
	next_jump_time = Time.get_ticks_usec() / 1_000_000.0 + interval

func _process(delta):
	if not is_random_mode or not playing:
		return
	
	var current_time = Time.get_ticks_usec() / 1_000_000.0
	if current_time >= next_jump_time:
		var new_pos = rng.randf_range(0.0, stream_length)
		seek(new_pos)
		_schedule_next_jump()
		
		if rng.randf() < pause_probability:
			_random_pause()

func _random_pause():
	stop()
	var pause_time = rng.randf_range(min_pause_duration, max_pause_duration)
	await get_tree().create_timer(pause_time).timeout
	play()
