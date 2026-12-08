# Был полностью переписан, сохранен на всякий случай

extends CharacterBody2D

const SPEED = 300.0
const JUMP_VELOCITY = -400.0
const DASH_SPEED = 600.0
const DASH_DURATION = 0.2
const DASH_COOLDOWN = 0.5
const GRAVITY = 1200.0
const JUMP_RELEASE_FORCE = 0.5
const FRICTION_MULTIPLIER = 6.0

const WALL_GRAB_GRAVITY = 400.0
const WALL_GRAB_MAX_FALL_SPEED = 60.0
const WALL_JUMP_VELOCITY_X = 400.0
const WALL_JUMP_VELOCITY_Y = -400.0
const WALL_JUMP_COOLDOWN = 0.2

var can_release_early := true
var is_jumping := false
var has_double_jump := true
var double_jump_used := false
var can_dash := true
var is_dashing := false
var dash_direction := 1
var is_dead := false
var was_on_floor := true

var is_wall_grab := false
var wall_normal := 0
var last_wall_jump_side := 0
var wall_jump_cooldown_timer := 0.0

@onready var sprite := $sprite as AnimatedSprite2D
@onready var hitbox := $hitbox
@onready var coyote_timer := Timer.new()
@onready var jump_buffer_timer := Timer.new()
@onready var wall_left := $wall_left as RayCast2D
@onready var wall_right := $wall_right as RayCast2D
@onready var tilemap: TileMap = null

func _ready():
	coyote_timer.one_shot = true
	coyote_timer.wait_time = 0.1
	add_child(coyote_timer)
	
	jump_buffer_timer.one_shot = true
	jump_buffer_timer.wait_time = 0.15
	add_child(jump_buffer_timer)
	
	wall_left.enabled = true
	wall_right.enabled = true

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
	
	if wall_jump_cooldown_timer > 0:
		wall_jump_cooldown_timer -= delta
		if wall_jump_cooldown_timer <= 0:
			last_wall_jump_side = 0
	
	wall_left.force_raycast_update()
	wall_right.force_raycast_update()
	
	update_wall_grab_state()
	
	if is_wall_grab and not is_dashing:
		velocity.x = 0
		velocity.y += WALL_GRAB_GRAVITY * delta
		velocity.y = min(velocity.y, WALL_GRAB_MAX_FALL_SPEED)
	else:
		if not is_dashing:
			velocity.y += GRAVITY * delta
			var direction := Input.get_axis("left", "right")
			if direction != 0:
				velocity.x = direction * SPEED
				sprite.scale.x = direction
			else:
				velocity.x = move_toward(velocity.x, 0, SPEED * FRICTION_MULTIPLIER * delta)
	
	handle_jump()
	handle_dash()
	
	move_and_slide()
	
	update_ground_state()
	update_animation()

func update_wall_grab_state():
	if is_dead or is_on_floor():
		is_wall_grab = false
		return
	
	var on_left := wall_left.is_colliding()
	var on_right := wall_right.is_colliding()
	var on_wall := on_left or on_right
	var wall_side := 0
	if on_left:
		wall_side = -1
	elif on_right:
		wall_side = 1
	
	var direction := Input.get_axis("left", "right")
	
	var want_grab := on_wall and direction == wall_side and not is_dashing
	
	if want_grab and wall_jump_cooldown_timer > 0 and wall_side == last_wall_jump_side:
		want_grab = false
	
	if want_grab:
		if not is_wall_grab:
			is_wall_grab = true
			wall_normal = wall_side
			is_jumping = false
			double_jump_used = false
			has_double_jump = true
		elif wall_normal != wall_side:
			wall_normal = wall_side
	else:
		is_wall_grab = false

func handle_jump():
	if is_wall_grab and Input.is_action_just_pressed("jump"):
		perform_wall_jump()
		return
	
	if Input.is_action_just_pressed("jump"):
		if not is_on_floor():
			jump_buffer_timer.start()
		if is_on_floor() or not coyote_timer.is_stopped():
			perform_jump()
			double_jump_used = false
			has_double_jump = true
		elif has_double_jump and not double_jump_used and not is_on_floor():
			perform_double_jump()
	
	if Input.is_action_just_released("jump") and is_jumping and can_release_early:
		if velocity.y < 0:
			velocity.y *= JUMP_RELEASE_FORCE
		is_jumping = false

func perform_jump():
	velocity.y = JUMP_VELOCITY
	is_jumping = true
	coyote_timer.stop()
	double_jump_used = false
	has_double_jump = true

func perform_double_jump():
	velocity.y = JUMP_VELOCITY
	is_jumping = true
	double_jump_used = true
	has_double_jump = false
	coyote_timer.stop()

func perform_wall_jump():
	velocity.x = -wall_normal * WALL_JUMP_VELOCITY_X
	velocity.y = WALL_JUMP_VELOCITY_Y
	is_wall_grab = false
	is_jumping = true
	double_jump_used = false
	has_double_jump = true
	
	last_wall_jump_side = wall_normal
	wall_jump_cooldown_timer = WALL_JUMP_COOLDOWN

func handle_dash():
	if Input.is_action_just_pressed("dash") and can_dash and not is_dashing:
		var desired_direction = sign(sprite.scale.x)
		if is_wall_grab:
			desired_direction = -wall_normal
			is_wall_grab = false
		start_dash(desired_direction)
	
	if is_dashing:
		velocity.x = dash_direction * DASH_SPEED
		velocity.y = 0

func start_dash(dir):
	is_dashing = true
	can_dash = false
	dash_direction = dir
	sprite.scale.x = dir
	await get_tree().create_timer(DASH_DURATION).timeout
	end_dash()

func end_dash():
	is_dashing = false
	await get_tree().create_timer(DASH_COOLDOWN).timeout
	can_dash = true

func update_ground_state():
	if was_on_floor and not is_on_floor():
		coyote_timer.start()
	was_on_floor = is_on_floor()
	
	if is_on_floor():
		double_jump_used = false
		has_double_jump = true
		is_jumping = false
		is_wall_grab = false
		if jump_buffer_timer.time_left > 0:
			perform_jump()

func update_animation():
	if is_dead:
		sprite.play("dead")
		return
	
	if is_wall_grab:
		sprite.play("grab")
		return
	
	if is_dashing:
		sprite.play("dash")
	elif not is_on_floor():
		if double_jump_used:
			sprite.play("dbl_jump")
		else:
			sprite.play("jump")
	elif velocity.x != 0:
		sprite.play("run")
	else:
		sprite.play("idle")

func die():
	if is_dead:
		return
	is_dead = true
	sprite.play("dead")
	await sprite.animation_finished
	set_physics_process(false)
	queue_free()
	get_tree().change_scene_to_file("res://Scenes/main.tscn")

func _on_tilemap_detector_body_entered(body: Node2D) -> void:
	if body is TileMap:
		tilemap = body
