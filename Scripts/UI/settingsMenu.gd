extends CanvasLayer

signal closed

@export var custom_font: Font = preload("res://Sprites/Fonts/mainFont.png")

@onready var menu_panel: Control = $MenuPanel
@onready var master_slider: HSlider = $MenuPanel/HBoxContainer/MasterSlider
@onready var sfx_slider: HSlider = $MenuPanel/HBoxContainer2/SFXSlider
@onready var music_slider: HSlider = $MenuPanel/HBoxContainer3/MusicSlider
@onready var keys_container: Control = $MenuPanel/KeysContainer
@onready var default_button: Button = $MenuPanel/DefaultButton
@onready var back_button: Button = $MenuPanel/BackButton

var action_buttons := {}
var listening_action := ""

var _tween_slide: Tween
var _buttons: Array[Control] = []
var _original_positions: Dictionary = {}
var _button_tweens: Dictionary = {}

@export var hover_offset: Vector2 = Vector2(20, 0)
@export var neighbor_offset: Vector2 = Vector2(-10, 0)
@export var tween_duration: float = 0.3

const SLIDE_DURATION := 0.4

const ACTION_LABELS := {
	"left": "left   ",
	"right": "right  ",
	"down": "down   ",
	"jump": "jump   ",
	"dash": "dash   "
}

var _menu_hidden_x: float
var _menu_visible_x: float


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS

	_menu_visible_x = 0.0
	_menu_hidden_x = -menu_panel.size.x

	_setup_sliders()
	_setup_buttons()
	_create_action_buttons()
	update_button_labels()

	_buttons = [default_button, back_button]
	for btn in _buttons:
		_original_positions[btn] = btn.position
		btn.mouse_entered.connect(_on_button_hovered.bind(btn))
		btn.mouse_exited.connect(_on_button_exited)
		if custom_font:
			btn.add_theme_font_override("font", custom_font)

	menu_panel.position.x = _menu_hidden_x
	_slide_menu_to(_menu_visible_x)


func _setup_sliders() -> void:
	master_slider.value = SettingsManager.master_volume
	sfx_slider.value = SettingsManager.sfx_volume
	music_slider.value = SettingsManager.music_volume

	master_slider.value_changed.connect(_on_master_changed)
	sfx_slider.value_changed.connect(_on_sfx_changed)
	music_slider.value_changed.connect(_on_music_changed)


func _on_master_changed(val: float) -> void:
	SettingsManager.master_volume = val
	SettingsManager.apply_volumes()
	SettingsManager.save_settings()


func _on_sfx_changed(val: float) -> void:
	SettingsManager.sfx_volume = val
	SettingsManager.apply_volumes()
	SettingsManager.save_settings()


func _on_music_changed(val: float) -> void:
	SettingsManager.music_volume = val
	var pause_menu = get_parent()
	if pause_menu and pause_menu.has_method("_stop_fade_tween"):
		pause_menu._stop_fade_tween()
	SettingsManager.apply_volumes()
	SettingsManager.save_settings()


func _setup_buttons() -> void:
	default_button.text = "  defaults  "
	back_button.text = "  back  "


func _create_action_buttons() -> void:
	var actions = ["left", "right", "down", "jump", "dash"]
	for action in actions:
		var hbox = HBoxContainer.new()
		var label = Label.new()
		label.text = ACTION_LABELS[action]
		var btn = Button.new()
		btn.text = ""
		btn.pressed.connect(_on_key_button_pressed.bind(action, btn))
		hbox.add_child(label)
		hbox.add_child(btn)
		keys_container.add_child(hbox)
		action_buttons[action] = btn
		if custom_font:
			label.add_theme_font_override("font", custom_font)
			btn.add_theme_font_override("font", custom_font)


func update_button_labels() -> void:
	for action in action_buttons:
		var event = SettingsManager.action_keys[action]
		var btn = action_buttons[action]
		btn.text = _event_to_label(event)


func _event_to_label(event: InputEvent) -> String:
	if event is InputEventKey:
		return _physical_key_to_label(event.physical_keycode)
	if event is InputEventJoypadButton:
		return "btn " + str(event.button_index)
	if event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_LEFT: return "lmb"
			MOUSE_BUTTON_RIGHT: return "rmb"
			MOUSE_BUTTON_MIDDLE: return "mmb"
			_: return "m" + str(event.button_index)
	return "   "


func _physical_key_to_label(physical_keycode: int) -> String:
	match physical_keycode:
		KEY_A: return "a"
		KEY_B: return "b"
		KEY_C: return "c"
		KEY_D: return "d"
		KEY_E: return "e"
		KEY_F: return "f"
		KEY_G: return "g"
		KEY_H: return "h"
		KEY_I: return "i"
		KEY_J: return "j"
		KEY_K: return "k"
		KEY_L: return "l"
		KEY_M: return "m"
		KEY_N: return "n"
		KEY_O: return "o"
		KEY_P: return "p"
		KEY_Q: return "q"
		KEY_R: return "r"
		KEY_S: return "s"
		KEY_T: return "t"
		KEY_U: return "u"
		KEY_V: return "v"
		KEY_W: return "w"
		KEY_X: return "x"
		KEY_Y: return "y"
		KEY_Z: return "z"
		KEY_SPACE: return "space"
		KEY_SHIFT: return "shift"
		KEY_CTRL: return "ctrl"
		KEY_ALT: return "alt"
		KEY_ENTER: return "enter"
		KEY_ESCAPE: return "esc"
		KEY_TAB: return "tab"
		KEY_UP: return "up"
		KEY_DOWN: return "down"
		KEY_LEFT: return "left"
		KEY_RIGHT: return "right"
		_:
			return "key " + str(physical_keycode)


func _on_key_button_pressed(action: String, button: Button) -> void:
	if listening_action != "":
		return
	listening_action = action
	button.text = "   "
	get_viewport().gui_release_focus()
	set_process_input(true)


func _input(event: InputEvent) -> void:
	if listening_action == "":
		return

	var captured_event: InputEvent = null
	if (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton) and event.pressed:
		captured_event = event

	if captured_event and not _is_event_already_used(captured_event):
		if captured_event is InputEventKey:
			captured_event.keycode = 0
			captured_event.key_label = 0
			captured_event.unicode = 0
		SettingsManager.set_action_key(listening_action, captured_event)
		_update_after_rebind()
		get_viewport().set_input_as_handled()


func _is_event_already_used(event: InputEvent) -> bool:
	var actions = SettingsManager.action_keys
	for action in actions:
		var ev = actions[action]
		if ev == null:
			continue
		if ev is InputEventKey and event is InputEventKey:
			if ev.physical_keycode == event.physical_keycode:
				return true
		if ev is InputEventJoypadButton and event is InputEventJoypadButton and ev.button_index == event.button_index:
			return true
		if ev is InputEventMouseButton and event is InputEventMouseButton and ev.button_index == event.button_index:
			return true
	return false


func _update_after_rebind() -> void:
	listening_action = ""
	update_button_labels()
	SettingsManager.save_settings()
	set_process_input(false)


func _on_default_button_pressed() -> void:
	SettingsManager.apply_defaults()
	master_slider.value = SettingsManager.master_volume
	sfx_slider.value = SettingsManager.sfx_volume
	music_slider.value = SettingsManager.music_volume
	update_button_labels()
	SettingsManager.save_settings()


func _on_back_button_pressed() -> void:
	_slide_menu_to(_menu_hidden_x).finished.connect(func():
		closed.emit()
		queue_free()
	)


func _slide_menu_to(target_x: float) -> Tween:
	if _tween_slide and _tween_slide.is_valid():
		_tween_slide.kill()
	_tween_slide = create_tween()
	_tween_slide.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUINT)
	_tween_slide.tween_property(menu_panel, "position:x", target_x, SLIDE_DURATION)
	return _tween_slide


func _on_button_hovered(hovered: Control) -> void:
	for btn in _buttons:
		var tw = _button_tweens.get(btn)
		if tw and tw.is_valid():
			tw.kill()
		var target_pos: Vector2 = _original_positions[btn]
		if btn == hovered:
			target_pos += hover_offset
		else:
			target_pos += neighbor_offset
		var new_tw = create_tween()
		new_tw.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUINT)
		new_tw.tween_property(btn, "position", target_pos, tween_duration)
		_button_tweens[btn] = new_tw


func _on_button_exited() -> void:
	for btn in _buttons:
		var tw = _button_tweens.get(btn)
		if tw and tw.is_valid():
			tw.kill()
		var new_tw = create_tween()
		new_tw.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUINT)
		new_tw.tween_property(btn, "position", _original_positions[btn], tween_duration)
		_button_tweens[btn] = new_tw
