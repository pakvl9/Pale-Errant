extends Node

const ROOM_HEIGHT: int = 512

@onready var player = $player
@onready var monster = $monster
@export var room_scenes: Array[PackedScene] = []

var last_spawned_room: Node = null
var last_spawned_index: int = -1
var last_spawned_y: float = 0.0

@export var generation_threshold: int = 300

var _is_spawning = false

func _ready():
	room_scenes = [
		preload("res://Scenes/Rooms/room_1.tscn"),
		preload("res://Scenes/Rooms/room_2.tscn"),
		preload("res://Scenes/Rooms/room_3.tscn"),
		preload("res://Scenes/Rooms/room_4.tscn")
	]
	
	var start_room = $start_room
	if start_room:
		last_spawned_room = start_room
		last_spawned_y = start_room.global_position.y


func _process(delta):
	if player == null:
		return
	
	if not _is_spawning and player.global_position.y <= last_spawned_y + generation_threshold:
		spawn_next_room()

func spawn_next_room():
	if _is_spawning:
		return
	_is_spawning = true
	
	var next_index = _get_random_room_index(last_spawned_index)
	var new_room = room_scenes[next_index].instantiate()
	
	var new_y = last_spawned_y - ROOM_HEIGHT
	new_room.global_position = Vector2(0, new_y)

	add_child(new_room)

	last_spawned_room = new_room
	last_spawned_index = next_index
	last_spawned_y = new_room.global_position.y

	_cleanup_old_rooms()
	_is_spawning = false

func _get_random_room_index(except_index: int) -> int:
	var available = []
	for i in range(room_scenes.size()):
		if i != except_index:
			available.append(i)
	if available.is_empty():
		return randi() % room_scenes.size()
	return available[randi() % available.size()]

func _cleanup_old_rooms():
	if player == null:
		return
	for child in get_children():
		if child is Node2D and child != player and child != $start_room and child != last_spawned_room and child != monster:
			if child.global_position.y > player.global_position.y + 2 * ROOM_HEIGHT:
				child.queue_free()
