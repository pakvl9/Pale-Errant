extends Node2D

@export var parallax_scale: Vector2 = Vector2(0.1, 0.1)
@export var smooth_speed: float = 5.0

var _initial_global_pos: Vector2
var _camera_start_pos: Vector2
var _camera: Camera2D


func _ready() -> void:
	_initial_global_pos = global_position
	_camera = get_viewport().get_camera_2d()
	if _camera:
		_camera_start_pos = _camera.global_position


func _process(delta: float) -> void:
	if not _camera:
		return

	var cam_offset := _camera.global_position - _camera_start_pos
	var target_pos := _initial_global_pos + cam_offset * parallax_scale

	var weight := clampf(smooth_speed * delta, 0.0, 1.0)
	global_position = global_position.lerp(target_pos, weight)
