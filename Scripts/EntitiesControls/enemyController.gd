extends CharacterBody2D

var speed := 100
var direction := 1 
var gravity := 1200.0
var is_in_hurt_area = false
var is_dead = false

@onready var sprite := $sprite
@onready var ray_wall := $sprite/ray_wall
@onready var ray_floor := $sprite/ray_floor
@onready var tilemap: TileMap = null

func _physics_process(delta):
	if is_dead:
		return
		
	if tilemap and is_instance_valid(tilemap):
		var local_pos = tilemap.to_local(global_position)
		var map_coords = tilemap.local_to_map(local_pos)
		
		for layer in range(tilemap.get_layers_count()):
			var tile_data = tilemap.get_cell_tile_data(layer, map_coords)
			if tile_data and tile_data.get_custom_data("damage") == true:
				die()
				break
	
	velocity.y += gravity * delta
	velocity.x = direction * speed
	move_and_slide()
	
	if ray_wall.is_colliding() or (not ray_floor.is_colliding() and not sprite.animation == "jump"):
		direction *= -1
		sprite.scale.x = direction

func die():
	is_dead = true
	set_physics_process(false)
	sprite.play("dead")
	await sprite.animation_finished
	queue_free()


func _on_hitbox_body_entered(body: Node2D) -> void:
	if body.name == "player" and !is_dead:
		body.die()


func _on_hurtbox_body_entered(body: Node2D) -> void:
	if body.name == "player":
		die()
		body.velocity.y = -300

func _on_tilemap_detector_body_entered(body: Node2D) -> void:
	if body is TileMap:
		tilemap = body
