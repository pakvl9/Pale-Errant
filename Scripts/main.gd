extends Node

const ROOM_HEIGHT: int = 512

@export var generation_threshold: int = 300

@export var stage5_rooms: Array[PackedScene] = [
	preload("res://Scenes/Rooms/stage5/room_1.tscn"),
	preload("res://Scenes/Rooms/stage5/room_2.tscn"),
	preload("res://Scenes/Rooms/stage5/room_3.tscn"),
	preload("res://Scenes/Rooms/stage5/room_4.tscn"),
	preload("res://Scenes/Rooms/stage5/room_5.tscn"),
	preload("res://Scenes/Rooms/stage5/room_6.tscn"),
	preload("res://Scenes/Rooms/stage5/room_7.tscn"),
	preload("res://Scenes/Rooms/stage5/room_8.tscn"),
	preload("res://Scenes/Rooms/stage5/room_9.tscn"),
	preload("res://Scenes/Rooms/stage5/room_10.tscn")
]

var current_rooms: Array[PackedScene] = []
var spawned_rooms: Array[Node2D] = []
var last_spawned_room: Node2D = null
var last_spawned_index: int = -1
var last_spawned_y: float = 0.0
var start_room_node: Node2D = null
var _is_spawning: bool = false

@onready var player: CharacterBody2D = $player
@onready var monster: Node2D = $monster

const mobile_controls_scene = preload("res://Scenes/UI/mobile_controls.tscn")
var mobile_controls: CanvasLayer = null


func _ready():
	if DeviceDetector.is_mobile:
		mobile_controls = mobile_controls_scene.instantiate()
		if mobile_controls:
			add_child(mobile_controls)

	var stage = SaveManager.current_stage
	_build_room_pool(stage)

	var start_room_scene = _get_start_room_scene(stage)
	if start_room_scene == null:
		push_error("Не удалось загрузить стартовую комнату для стадии " + str(stage))
		return

	start_room_node = start_room_scene.instantiate()
	if start_room_node == null:
		return

	start_room_node.global_position = Vector2(0, 0)
	add_child(start_room_node)
	spawned_rooms.append(start_room_node)
	last_spawned_room = start_room_node
	last_spawned_y = start_room_node.global_position.y


func _build_room_pool(stage: int) -> void:
	current_rooms.clear()
	current_rooms.append_array(stage5_rooms)



func _get_start_room_scene(stage: int) -> PackedScene:
	var path = "res://Scenes/Rooms/stage%d/start_room.tscn" % stage
	return load(path)


func _process(delta: float):
	if not is_instance_valid(player):
		return

	if not _is_spawning and player.global_position.y <= last_spawned_y + generation_threshold:
		spawn_next_room()


func spawn_next_room():
	if _is_spawning or current_rooms.is_empty():
		return
	_is_spawning = true

	var next_index = _get_random_room_index(last_spawned_index)
	var new_room = current_rooms[next_index].instantiate()
	if new_room == null:
		_is_spawning = false
		return

	var new_y = last_spawned_y - ROOM_HEIGHT
	new_room.global_position = Vector2(0, new_y)
	add_child(new_room)
	spawned_rooms.append(new_room)

	last_spawned_room = new_room
	last_spawned_index = next_index
	last_spawned_y = new_room.global_position.y

	_cleanup_old_rooms()
	_is_spawning = false


func _get_random_room_index(except_index: int) -> int:
	var total = current_rooms.size()
	if total <= 1:
		return 0

	var new_index = randi() % (total - 1)
	if new_index >= except_index:
		new_index += 1
	return new_index


func _cleanup_old_rooms():
	if not is_instance_valid(player):
		return

	var threshold_y = player.global_position.y + 2 * ROOM_HEIGHT
	var i = 0
	while i < spawned_rooms.size():
		var room = spawned_rooms[i]
		if not is_instance_valid(room) or (room != start_room_node and room.global_position.y > threshold_y):
			if room != start_room_node and is_instance_valid(room):
				room.queue_free()
			spawned_rooms.remove_at(i)
		else:
			i += 1
