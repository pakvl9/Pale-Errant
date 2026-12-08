extends CharacterBody2D

var speed := 100.0
var direction := 1.0
var gravity := 1200.0
var is_in_hurt_area := false
var is_dead := false
var is_dash_into := false

const DASH_INTO_SPEED := 400.0
const DASH_INTO_FRICTION := 800.0
const WALL_BOUNCE_FACTOR := 0.5

var original_collision_layer := 0
var original_collision_mask := 0

@onready var monster: Node2D = $"../../monster"
@onready var hurtboxDashInto = $hurtbox/hurtbox_dashInto_collision
@onready var hurtboxStandart = $hurtbox/hurtbox_standart_collision
@onready var particlesDashInto = $particles/dashInto
@onready var blocked_hitbox = $blocked
@onready var hitbox = $Collision
@onready var sprite = $sprite
@onready var ray_wall = $sprite/rayCasts/ray_wall
@onready var ray_floor = $sprite/rayCasts/ray_floor
@onready var tilemap: TileMap = null


func _ready():
	original_collision_layer = collision_layer
	original_collision_mask = collision_mask


func _physics_process(delta: float):
	if is_dead:
		return

	if is_dash_into:
		_process_on_dash_into(delta)
		return

	if tilemap:
		var local_pos = tilemap.to_local(global_position)
		var map_coords = tilemap.local_to_map(local_pos)
		for layer in range(tilemap.get_layers_count()):
			var tile_data = tilemap.get_cell_tile_data(layer, map_coords)
			if tile_data and tile_data.get_custom_data("damage") == true:
				die()
				return

	velocity.y += gravity * delta
	velocity.x = direction * speed
	move_and_slide()

	if ray_wall.is_colliding() or not ray_floor.is_colliding():
		direction *= -1.0
		sprite.scale.x = direction


func die():
	if is_dead:
		return
	is_dead = true
	set_physics_process(false)
	sprite.play("dead")
	if not sprite.is_connected("animation_finished", _on_death_animation_finished):
		sprite.connect("animation_finished", _on_death_animation_finished, CONNECT_ONE_SHOT)


func _on_death_animation_finished():
	queue_free()


func _on_hitbox_body_entered(body: Node2D) -> void:
	if is_dead or is_dash_into:
		return
	if body.name == "player" and not body.is_dashing:
		body.die()


func _on_tilemap_detector_body_entered(body: Node2D) -> void:
	if body is TileMap:
		tilemap = body


func _on_tilemap_detector_body_exited(body: Node2D) -> void:
	if body == tilemap:
		tilemap = null


func _on_hurtbox_area_entered(area: Area2D) -> void:
	if is_dead:
		return
	if area.is_in_group("player_attack"):
		var player = area.owner
		if player == null:
			player = area.get_parent()

		if not is_instance_valid(player):
			return

		if player.has_method("start_echo_dash") and player.is_dash_down:
			player.start_echo_dash()
			if is_instance_valid(player.UI):
				player.UI.score += 300
			monster.speed_bonus += 6
			die()
		elif is_dash_into:
			return
		else:
			monster.speed_bonus += 2
			if is_instance_valid(player.UI):
				player.UI.score += 100
			die()
			player.velocity.y = -300.0


func start_dash_into(dir: int):
	is_dash_into = true
	velocity.x = dir * DASH_INTO_SPEED
	velocity.y = 0.0

	hurtboxDashInto.set_deferred("disabled", false)
	hurtboxStandart.set_deferred("disabled", true)
	blocked_hitbox.set_deferred("disabled", false)
	hitbox.set_deferred("disabled", true)

	particlesDashInto.emitting = true
	sprite.play("dashInto")


func _process_on_dash_into(delta: float):
	velocity.y += gravity * delta
	velocity.x = move_toward(velocity.x, 0.0, DASH_INTO_FRICTION * delta)
	move_and_slide()

	if is_on_wall():
		velocity.x *= -WALL_BOUNCE_FACTOR


func _on_dash_into_detector_body_entered(body: Node2D) -> void:
	if is_dead or is_dash_into:
		return
	if body.name == "player" and body.is_dashing:
		if is_instance_valid(body) and is_instance_valid(body.UI):
			body.UI.score += 200
		monster.speed_bonus += 4
		if body.has_method("start_dash_into_knockback"):
			body.start_dash_into_knockback(-body.dash_direction)
		start_dash_into(body.dash_direction)
