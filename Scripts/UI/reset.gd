extends CanvasLayer

@onready var yes_button: Button = $ResetPanel/Yes
@onready var no_button: Button = $ResetPanel/No
@onready var reset_panel: Control = $ResetPanel

const SLIDE_DURATION := 0.5

var player: CharacterBody2D
var _tween_slide: Tween
var _hidden_y: float = 0.0
var _reset_on_close: bool = false
var _is_closing: bool = false

@export var hover_offset: Vector2 = Vector2(0, 10)
@export var neighbor_offset: Vector2 = Vector2(0, -5)
@export var tween_duration: float = 0.3

var _buttons: Array[Control] = []
var _original_positions: Dictionary = {}
var _button_tweens: Dictionary = {}


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	hide()
	player = get_tree().get_first_node_in_group("player")
	_hidden_y = -reset_panel.size.y
	reset_panel.position.y = _hidden_y

	_buttons = [yes_button, no_button]
	for btn in _buttons:
		_original_positions[btn] = btn.position
		btn.mouse_entered.connect(_on_button_hovered.bind(btn))
		btn.mouse_exited.connect(_on_button_exited)


func open() -> void:
	show()
	get_tree().paused = true
	_slide_to(0.0)


func _slide_to(target_y: float) -> Tween:
	if _tween_slide and _tween_slide.is_valid():
		_tween_slide.kill()
	_tween_slide = create_tween()
	_tween_slide.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUINT)
	_tween_slide.tween_property(reset_panel, "position:y", target_y, SLIDE_DURATION)
	return _tween_slide


func _on_yes_pressed() -> void:
	if _is_closing:
		return
	_is_closing = true
	_reset_on_close = true
	_slide_to(_hidden_y).finished.connect(_after_slide_out)


func _on_no_pressed() -> void:
	if _is_closing:
		return
	_is_closing = true
	_reset_on_close = false
	_slide_to(_hidden_y).finished.connect(_after_slide_out)


func _after_slide_out() -> void:
	hide()
	if _reset_on_close:
		SaveManager.reset_best_score()
	get_tree().paused = false
	if is_instance_valid(player):
		player.die()
	_is_closing = false


func _on_button_hovered(hovered: Control) -> void:
	_animate_all_buttons(true, hovered)


func _on_button_exited(_btn: Control = null) -> void:
	_animate_all_buttons(false, null)


func _animate_all_buttons(is_hover: bool, hovered: Control) -> void:
	for btn in _buttons:
		var tw = _button_tweens.get(btn)
		if tw and tw.is_valid():
			tw.kill()
		var target_pos: Vector2 = _original_positions[btn]
		if is_hover:
			if btn == hovered:
				target_pos += hover_offset
			else:
				target_pos += neighbor_offset
		var new_tw := create_tween()
		new_tw.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUINT)
		new_tw.tween_property(btn, "position", target_pos, tween_duration)
		_button_tweens[btn] = new_tw
