extends Node2D

@onready var play_button: Button = $Control/play
@onready var settings_button: Button = $Control/settings
@onready var exit_button: Button = $Control/exit

@export var main_scene_path: String = "res://Scenes/pillar.tscn"
@export var custom_font: Font = preload("res://Sprites/Fonts/mainFont.png")

@export var hover_offset: Vector2 = Vector2(20, 0)
@export var neighbor_offset: Vector2 = Vector2(-10, 0)
@export var tween_duration: float = 0.3

var original_positions: Dictionary = {}
var buttons: Array[Control] = []
var button_tweens: Dictionary = {}
var _is_loading: bool = false

func _ready() -> void:
	buttons = [play_button, settings_button, exit_button]
	for btn in buttons:
		original_positions[btn] = btn.position
		btn.mouse_entered.connect(_on_button_hovered.bind(btn))
		btn.mouse_exited.connect(_on_button_exited)
		if custom_font:
			btn.add_theme_font_override("font", custom_font)
		btn.text = "  " + btn.text.to_lower() + "  "

func _on_button_hovered(hovered_btn: Control) -> void:
	_animate_all_buttons(true, hovered_btn)

func _on_button_exited(_btn: Control = null) -> void:
	_animate_all_buttons(false, null)

func _animate_all_buttons(is_hover: bool, hovered: Control) -> void:
	for btn in buttons:
		var tw = button_tweens.get(btn)
		if tw and tw.is_valid():
			tw.kill()
		var target_pos: Vector2 = original_positions[btn]
		if is_hover:
			if btn == hovered:
				target_pos += hover_offset
			else:
				target_pos += neighbor_offset
		var new_tw = create_tween()
		new_tw.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUINT)
		new_tw.tween_property(btn, "position", target_pos, tween_duration)
		button_tweens[btn] = new_tw

func _on_play_pressed() -> void:
	if _is_loading:
		return
	_is_loading = true
	play_button.disabled = true
	get_tree().change_scene_to_file(main_scene_path)

func _on_settings_pressed() -> void:
	if _is_loading:
		return
	var settings_ui = preload("res://Scenes/UI/settings_menu.tscn").instantiate()
	if custom_font:
		settings_ui.custom_font = custom_font
	add_child(settings_ui)

func _on_exit_pressed() -> void:
	get_tree().quit()
