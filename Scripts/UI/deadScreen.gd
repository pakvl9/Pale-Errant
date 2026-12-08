extends CanvasLayer

const SLIDE_DURATION := 0.5

@onready var death_panel: Control = $DeathPanel
@onready var score_label: Label = $DeathPanel/score
@onready var best: Label = $DeathPanel/best
@onready var UI: CanvasLayer = $"../UI"
@onready var play_again_button: Button = $DeathPanel/PlayAgainButton
@onready var quit_button: Button = $DeathPanel/QuitButton

var player: CharacterBody2D
var _shaders_node: CanvasItem
var _tween_slide: Tween
var _hidden_y: float = 0.0
var _is_closing: bool = false

@export var hover_offset: Vector2 = Vector2(0, 10)
@export var neighbor_offset: Vector2 = Vector2(0, -5)
@export var tween_duration: float = 0.3

var _buttons: Array[Control] = []
var _original_positions: Dictionary[Control, Vector2] = {}
var _button_tweens: Dictionary[Control, Tween] = {}


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	hide()
	player = get_tree().get_first_node_in_group("player")
	if player:
		_shaders_node = player.get_node("Shaders")
	_hidden_y = -death_panel.size.y
	death_panel.position.y = _hidden_y

	_buttons = [play_again_button, quit_button]
	for btn in _buttons:
		_original_positions[btn] = btn.position
		btn.mouse_entered.connect(_on_button_hovered.bind(btn))
		btn.mouse_exited.connect(_on_button_exited)


func open() -> void:
	if not player or not UI:
		return
	show()
	get_tree().paused = true

	var current_score := int(UI.score)
	score_label.text = "score " + str(current_score)
	SaveManager.try_update_best_score(current_score)
	best.text = "best " + str(SaveManager.best_score)

	if _shaders_node:
		_shaders_node.show()
	_slide_to(0.0)


func _slide_to(target_y: float) -> Tween:
	if _tween_slide and _tween_slide.is_valid():
		_tween_slide.kill()
	_tween_slide = create_tween()
	_tween_slide.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUINT)
	_tween_slide.tween_property(death_panel, "position:y", target_y, SLIDE_DURATION)
	return _tween_slide


func _on_play_again_pressed() -> void:
	if _is_closing:
		return
	_is_closing = true
	_slide_to(_hidden_y).finished.connect(_after_slide_out_restart)


func _after_slide_out_restart() -> void:
	hide()
	if _shaders_node:
		_shaders_node.hide()
	get_tree().paused = false
	get_tree().reload_current_scene()


func _on_quit_pressed() -> void:
	if _is_closing:
		return
	_is_closing = true
	_slide_to(_hidden_y).finished.connect(_after_slide_out_quit)


func _after_slide_out_quit() -> void:
	hide()
	if _shaders_node:
		_shaders_node.hide()
	get_tree().paused = false
	get_tree().change_scene_to_file("res://Scenes/Outcomes/menu.tscn")


func _on_button_hovered(hovered: Control) -> void:
	_animate_all_buttons(true, hovered)


func _on_button_exited() -> void:
	_animate_all_buttons(false, null)


func _animate_all_buttons(is_hover: bool, hovered: Control) -> void:
	for btn in _buttons:
		var tw = _button_tweens.get(btn)
		if tw and tw.is_valid():
			tw.kill()
		var target_pos := _original_positions[btn]
		if is_hover:
			if btn == hovered:
				target_pos += hover_offset
			else:
				target_pos += neighbor_offset
		var new_tw := create_tween()
		new_tw.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUINT)
		new_tw.tween_property(btn, "position", target_pos, tween_duration)
		_button_tweens[btn] = new_tw
