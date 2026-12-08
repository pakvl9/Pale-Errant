extends AudioStreamPlayer2D

@export var loop_start: float = 4.14
@export var loop_end: float = 109.0

var _loop_timer: Timer


func _ready():
	if stream:
		play()
		_loop_timer = Timer.new()
		_loop_timer.one_shot = true
		_loop_timer.timeout.connect(_on_loop_timer_timeout)
		add_child(_loop_timer)
		var first_interval = max(loop_end - get_playback_position(), 0.0)
		_loop_timer.start(first_interval)


func _on_loop_timer_timeout():
	if loop_end > loop_start:
		seek(loop_start)
		_loop_timer.start(loop_end - loop_start)
