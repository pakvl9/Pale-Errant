extends Node

const SETTINGS_PATH = "user://settings.json"

const ACTIONS = ["left", "right", "down", "jump", "dash"]

var master_volume: float = 1.0
var sfx_volume: float = 1.0
var music_volume: float = 1.0

var action_keys: Dictionary = {}

var _master_bus_idx: int = -1
var _sfx_bus_idx: int = -1
var _music_bus_idx: int = -1
var _buses_cached := false


func _ready():
	_cache_bus_indices()
	load_settings()


func _cache_bus_indices() -> void:
	_master_bus_idx = AudioServer.get_bus_index("Master")
	_sfx_bus_idx = AudioServer.get_bus_index("SFX")
	_music_bus_idx = AudioServer.get_bus_index("Music")
	_buses_cached = true


func load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		apply_defaults()
		return

	var file = FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if file == null:
		apply_defaults()
		return

	var text = file.get_as_text()
	file.close()

	var json = JSON.new()
	var err = json.parse(text)
	if err != OK:
		apply_defaults()
		return

	var data = json.data
	if not data is Dictionary:
		apply_defaults()
		return

	master_volume = data.get("master_volume", 1.0)
	sfx_volume = data.get("sfx_volume", 1.0)
	music_volume = data.get("music_volume", 1.0)

	action_keys.clear()
	var keys_data = data.get("action_keys", {})
	for action in ACTIONS:
		var dict = keys_data.get(action)
		if dict is Dictionary:
			var event = _dict_to_event(dict)
			action_keys[action] = event if event else _get_default_event(action)
		else:
			action_keys[action] = _get_default_event(action)

	apply_all_settings()


func apply_all_settings() -> void:
	apply_volumes()
	apply_keybindings()


func apply_volumes() -> void:
	if not _buses_cached:
		_cache_bus_indices()

	if _master_bus_idx >= 0:
		AudioServer.set_bus_volume_db(_master_bus_idx, linear_to_db(master_volume))
	if _sfx_bus_idx >= 0:
		AudioServer.set_bus_volume_db(_sfx_bus_idx, linear_to_db(sfx_volume))
	if _music_bus_idx >= 0:
		AudioServer.set_bus_volume_db(_music_bus_idx, linear_to_db(music_volume))


func apply_keybindings() -> void:
	for action in ACTIONS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		InputMap.action_erase_events(action)

		var event = action_keys.get(action, _get_default_event(action))
		if event:
			InputMap.action_add_event(action, event)


func set_action_key(action: String, new_event: InputEvent) -> void:
	if not action in ACTIONS:
		return
	if new_event is InputEventKey:
		new_event.keycode = 0
		new_event.unicode = 0
		new_event.key_label = 0
	action_keys[action] = new_event
	save_settings()
	apply_keybindings()


func apply_defaults() -> void:
	master_volume = 1.0
	sfx_volume = 1.0
	music_volume = 1.0

	action_keys.clear()
	for action in ACTIONS:
		action_keys[action] = _get_default_event(action)

	apply_all_settings()
	save_settings()


func save_settings() -> void:
	var key_dict := {}
	for action in ACTIONS:
		var event = action_keys.get(action)
		key_dict[action] = _event_to_dict(event if event else _get_default_event(action))

	var data = {
		"master_volume": master_volume,
		"sfx_volume": sfx_volume,
		"music_volume": music_volume,
		"action_keys": key_dict
	}

	var json_string = JSON.stringify(data, "\t")
	var file = FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if file:
		file.store_string(json_string)
		file.close()
	else:
		push_error("Не удалось записать файл настроек: ", SETTINGS_PATH)


func _event_to_dict(event: InputEvent) -> Dictionary:
	if event is InputEventKey:
		return {
			"type": "key",
			"keycode": event.keycode,
			"physical_keycode": event.physical_keycode,
			"pressed": event.pressed,
			"echo": event.echo
		}
	if event is InputEventMouseButton:
		return {
			"type": "mouse_button",
			"button_index": event.button_index,
			"pressed": event.pressed,
			"double_click": event.double_click
		}
	if event is InputEventJoypadButton:
		return {
			"type": "joypad_button",
			"button_index": event.button_index,
			"pressed": event.pressed,
			"pressure": event.pressure
		}
	return {}


func _dict_to_event(dict: Dictionary) -> InputEvent:
	var type = dict.get("type", "")
	match type:
		"key":
			var ev = InputEventKey.new()
			ev.keycode = 0
			ev.physical_keycode = dict.get("physical_keycode", 0)
			ev.key_label = 0
			ev.unicode = 0
			ev.pressed = dict.get("pressed", true)
			ev.echo = dict.get("echo", false)
			return ev
		"mouse_button":
			var ev = InputEventMouseButton.new()
			ev.button_index = dict.get("button_index", 1)
			ev.pressed = dict.get("pressed", true)
			ev.double_click = dict.get("double_click", false)
			return ev
		"joypad_button":
			var ev = InputEventJoypadButton.new()
			ev.button_index = dict.get("button_index", 0)
			ev.pressed = dict.get("pressed", true)
			ev.pressure = dict.get("pressure", 0.0)
			return ev
	return null


func _create_key_event(physical_keycode: int, pressed: bool = true) -> InputEventKey:
	var ev = InputEventKey.new()
	ev.keycode = 0
	ev.physical_keycode = physical_keycode
	ev.key_label = 0
	ev.unicode = 0
	ev.pressed = pressed
	return ev


func _get_default_event(action: String) -> InputEvent:
	match action:
		"left": return _create_key_event(KEY_A)
		"right": return _create_key_event(KEY_D)
		"down": return _create_key_event(KEY_S)
		"jump": return _create_key_event(KEY_SPACE)
		"dash": return _create_key_event(KEY_SHIFT)
	return null
