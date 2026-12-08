extends CanvasLayer

const PAUSE_MUSIC_DB := -80.0
const SLIDE_DURATION := 0.4
const FADE_DURATION := 1.0

@export var custom_font: Font

@onready var menu_panel: Control = $MenuPanel
@onready var resume_button: Button = $MenuPanel/ResumeButton
@onready var settings_button: Button = $MenuPanel/SettingsButton
@onready var quit_button: Button = $MenuPanel/QuitButton

var _tween_slide: Tween
var _original_positions: Dictionary = {}
var _buttons: Array[Control] = []
var _button_tweens: Dictionary = {}

@export var hover_offset: Vector2 = Vector2(20, 0)
@export var neighbor_offset: Vector2 = Vector2(-10, 0)
@export var tween_duration: float = 0.3

var _is_hidden_for_settings := false

var _fade_timer: float = 0.0
var _fade_from_db: float = 0.0
var _fade_to_db: float = 0.0
var _is_fading: bool = false
var _music_bus_idx: int = -1


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	hide()

	_music_bus_idx = AudioServer.get_bus_index("Music")

	_buttons = [resume_button, settings_button, quit_button]
	for btn in _buttons:
		_original_positions[btn] = btn.position
		btn.mouse_entered.connect(_on_button_hovered.bind(btn))
		btn.mouse_exited.connect(_on_button_exited)
		if custom_font:
			btn.add_theme_font_override("font", custom_font)
		btn.text = "  " + btn.text.to_lower() + "  "

	menu_panel.position.x = -menu_panel.size.x


func _process(delta: float) -> void:
	if not _is_fading:
		return
	_fade_timer += delta
	var t := clampf(_fade_timer / FADE_DURATION, 0.0, 1.0)
	t = _ease_in_out(t)
	AudioServer.set_bus_volume_db(_music_bus_idx, lerpf(_fade_from_db, _fade_to_db, t))
	if t >= 1.0:
		_is_fading = false


func _ease_in_out(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	if t < 0.5:
		return 4.0 * t * t * t
	return 1.0 - pow(-2.0 * t + 2.0, 3.0) / 2.0


func _fade_music_to(target_db: float) -> void:
	_fade_from_db = AudioServer.get_bus_volume_db(_music_bus_idx)
	_fade_to_db = target_db
	_fade_timer = 0.0
	_is_fading = true


func _stop_fade_tween() -> void:
	_is_fading = false


func _input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return

	var dead_screen := get_tree().get_first_node_in_group("dead_screen")
	if dead_screen and dead_screen.visible:
		return

	var reset_screen := get_tree().get_first_node_in_group("reset_screen")
	if reset_screen and reset_screen.visible:
		return

	if visible and not _is_hidden_for_settings:
		_on_resume_button_pressed()
	elif not visible and not _is_hidden_for_settings:
		open()


func open() -> void:
	show()
	_fade_music_to(PAUSE_MUSIC_DB)
	get_tree().paused = true
	_slide_menu_to(0.0)


func _on_resume_button_pressed() -> void:
	var target_db := _safe_linear_to_db(SettingsManager.music_volume)
	_fade_music_to(target_db)
	_slide_menu_to(-menu_panel.size.x).finished.connect(_after_slide_out_resume)


func _after_slide_out_resume() -> void:
	get_tree().paused = false
	hide()


func _on_settings_button_pressed() -> void:
	var settings_ui = preload("res://Scenes/UI/settings_menu.tscn").instantiate()
	if custom_font:
		settings_ui.custom_font = custom_font
	settings_ui.closed.connect(_on_settings_closed)
	add_child(settings_ui)
	hide_pause_menu()


func _on_settings_closed() -> void:
	show_pause_menu()


func hide_pause_menu() -> void:
	_is_hidden_for_settings = true
	_slide_menu_to(-menu_panel.size.x).finished.connect(func(): hide())


func show_pause_menu() -> void:
	show()
	_is_hidden_for_settings = false
	_slide_menu_to(0.0)


func _on_quit_button_pressed() -> void:
	var target_db := _safe_linear_to_db(SettingsManager.music_volume)
	AudioServer.set_bus_volume_db(_music_bus_idx, target_db)
	_is_fading = false
	_slide_menu_to(-menu_panel.size.x).finished.connect(func():
		get_tree().paused = false
		get_tree().change_scene_to_file("res://Scenes/Outcomes/menu.tscn")
	)


func _safe_linear_to_db(value: float) -> float:
	if value <= 0.0:
		return -80.0
	return linear_to_db(value)


func _slide_menu_to(target_x: float) -> Tween:
	if _tween_slide and _tween_slide.is_valid():
		_tween_slide.kill()
	_tween_slide = create_tween()
	_tween_slide.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUINT)
	_tween_slide.tween_property(menu_panel, "position:x", target_x, SLIDE_DURATION)
	return _tween_slide


func _on_button_hovered(hovered: Control) -> void:
	if _is_hidden_for_settings:
		return
	_animate_all_buttons(true, hovered)


func _on_button_exited(_btn: Control = null) -> void:
	if _is_hidden_for_settings:
		return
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
