extends CharacterBody2D

const SPEED := 200.0
const JUMP_VELOCITY := -400.0
const DASH_SPEED := 600.0
const DASH_DURATION := 0.2
const DASH_COOLDOWN := 0.5
const GRAVITY := 1200.0
const JUMP_RELEASE_FORCE := 0.5
const FRICTION_MULTIPLIER := 6.0

const WALL_GRAB_GRAVITY := 400.0
const WALL_GRAB_MAX_FALL_SPEED := 60.0
const WALL_JUMP_VELOCITY_X := 400.0
const WALL_JUMP_VELOCITY_Y := -400.0
const WALL_JUMP_COOLDOWN := 0.2

const DASH_DOWN_SPEED := 800.0
const DASH_DOWN_COOLDOWN := 0.5
const FLOOR_CHECK_DISTANCE := 75.0

const ECHO_DASH_HORIZONTAL_SPEED := 100.0
const DASH_INTO_KNOCKBACK_SPEED := 200.0

enum PlayerState {
	START_ANIM,
	IDLE,
	RUN,
	JUMP,
	DOUBLE_JUMP,
	WALL_GRAB,
	DASH,
	DASH_DOWN_FROZEN,
	DASH_DOWN_ACTIVE,
	ECHO_DASH_LOCKED,
	ECHO_DASH_FREEFALL,
	ECHO_DASH_LANDING,
	KNOCKBACK,
	DEAD
}
var _state := PlayerState.START_ANIM

var is_dash_into_knockback: bool:
	get: return _state == PlayerState.KNOCKBACK

var can_release_early := true
var is_jumping: bool:
	get: return _state in [PlayerState.JUMP, PlayerState.DOUBLE_JUMP]

var has_double_jump := true
var double_jump_used := false
var can_dash := true
var is_dashing: bool:
	get: return _state == PlayerState.DASH

var dash_direction := 1
var is_dead: bool:
	get: return _state == PlayerState.DEAD

var was_on_floor := true

var is_start_animation: bool:
	get: return _state == PlayerState.START_ANIM

var is_wall_grab: bool:
	get: return _state == PlayerState.WALL_GRAB

var wall_normal := 0
var last_wall_jump_side := 0
var wall_jump_cooldown_timer := 0.0

var is_dash_down: bool:
	get: return _state in [PlayerState.DASH_DOWN_FROZEN, PlayerState.DASH_DOWN_ACTIVE]

var dash_down_frozen: bool:
	get: return _state == PlayerState.DASH_DOWN_FROZEN

var can_dash_down := true

var is_echo_dashing: bool:
	get: return _state in [PlayerState.ECHO_DASH_LOCKED, PlayerState.ECHO_DASH_FREEFALL, PlayerState.ECHO_DASH_LANDING]

var echo_dash_phase := 0
var echo_dash_velocity := -1000.0
var echo_dash_duration := 0.4
var original_collision_mask := 0
var original_collision_layer := 0
var echo_timer := 0.0

var speed_multiplier: float = 1.0

var _dash_timer := 0.0
var _dash_cooldown_timer := 0.0
var _dash_down_cooldown_timer := 0.0
var _knockback_cooldown_timer := 0.0

var _facing_direction := 1
var _current_anim := ""

@onready var sprite: AnimatedSprite2D = $sprite
@onready var hitbox := $hitbox
@onready var coyote_timer := Timer.new()
@onready var jump_buffer_timer := Timer.new()
@onready var wall_coyote_timer := Timer.new()
@onready var wall_left: RayCast2D = $rayCasts/wall_left
@onready var wall_right: RayCast2D = $rayCasts/wall_right
@onready var floor_check: RayCast2D = $rayCasts/ray_down
@onready var tilemap: TileMap = null
@onready var particlesDashDown: CPUParticles2D = $particles/dashDown
@onready var ray_up: RayCast2D = $rayCasts/rayCastsEchoDash/ray_up
@onready var ray_down_safe: RayCast2D = $rayCasts/rayCastsEchoDash/ray_down
@onready var ray_landing: RayCast2D = $rayCasts/rayCastsEchoDash/ray_landing
@onready var UI: CanvasLayer = $Camera/UI
@onready var camera: Camera2D = $Camera
@onready var monster: Node2D

func _ready() -> void:
	coyote_timer.one_shot = true
	coyote_timer.wait_time = 0.1
	add_child(coyote_timer)

	wall_coyote_timer.one_shot = true
	wall_coyote_timer.wait_time = 0.15
	add_child(wall_coyote_timer)

	jump_buffer_timer.one_shot = true
	jump_buffer_timer.wait_time = 0.15
	add_child(jump_buffer_timer)

	wall_left.enabled = true
	wall_right.enabled = true
	floor_check.enabled = true
	floor_check.target_position = Vector2(0, FLOOR_CHECK_DISTANCE)
	if ray_landing:
		ray_landing.enabled = true

	monster = get_tree().get_first_node_in_group("monster")
	original_collision_mask = collision_mask
	original_collision_layer = collision_layer

	var is_main := get_tree().current_scene.name == "main"
	camera.enabled = is_main
	UI.visible = is_main

	if is_main:
		sprite.play("startAnimation")
	else:
		if SaveManager.current_stage < 3:
			sprite.play("playerWakeUpStandart")
		else:
			sprite.play("playerWakeUpWings")

	set_physics_process(false)
	sprite.animation_finished.connect(_on_start_animation_finished, CONNECT_ONE_SHOT)

func _on_start_animation_finished() -> void:
	if get_tree().current_scene.name == "main":
		position = Vector2(256, 295)
	_state = PlayerState.IDLE
	set_physics_process(true)

func _physics_process(delta: float) -> void:
	if _state == PlayerState.DEAD:
		return

	_update_timers(delta)

	if _state in [PlayerState.ECHO_DASH_LOCKED, PlayerState.ECHO_DASH_FREEFALL, PlayerState.ECHO_DASH_LANDING]:
		_process_echo_dash(delta, Input.get_axis("left", "right"))
		return

	if _state == PlayerState.KNOCKBACK:
		velocity.y += GRAVITY * delta
		move_and_slide()
		if is_on_floor():
			_change_state(PlayerState.IDLE)
		return

	_check_damage_tiles()

	var direction := Input.get_axis("left", "right")
	var jump_pressed := Input.is_action_just_pressed("jump")
	var jump_released := Input.is_action_just_released("jump")
	var down_held := Input.is_action_pressed("down")
	var dash_pressed := Input.is_action_just_pressed("dash")
	var on_floor := is_on_floor()

	_update_wall_grab(direction, on_floor)

	match _state:
		PlayerState.DASH:
			velocity.x = dash_direction * DASH_SPEED
			velocity.y = 0.0
		PlayerState.DASH_DOWN_FROZEN:
			velocity.y += GRAVITY * delta
			if on_floor or floor_check.is_colliding():
				sprite.play()
				_change_state(PlayerState.DASH_DOWN_ACTIVE)
		_:
			_apply_movement(delta, direction, on_floor)

	if _state not in [PlayerState.DASH, PlayerState.DASH_DOWN_FROZEN, PlayerState.DASH_DOWN_ACTIVE]:
		_handle_jump(jump_pressed, jump_released, on_floor)

	_handle_dash(dash_pressed, down_held)

	move_and_slide()
	_update_ground_state(on_floor)
	_update_animation(direction, on_floor)

func _update_timers(delta: float) -> void:
	wall_jump_cooldown_timer = max(0.0, wall_jump_cooldown_timer - delta)

	if _state == PlayerState.DASH:
		_dash_timer -= delta
		if _dash_timer <= 0.0:
			_change_state(PlayerState.IDLE if is_on_floor() else (PlayerState.DOUBLE_JUMP if double_jump_used else PlayerState.JUMP))
			_dash_cooldown_timer = DASH_COOLDOWN

	_dash_cooldown_timer = max(0.0, _dash_cooldown_timer - delta)
	can_dash = _dash_cooldown_timer <= 0.0

	_dash_down_cooldown_timer = max(0.0, _dash_down_cooldown_timer - delta)
	can_dash_down = _dash_down_cooldown_timer <= 0.0

	_knockback_cooldown_timer = max(0.0, _knockback_cooldown_timer - delta)
	if _knockback_cooldown_timer <= 0.0:
		can_dash = true

	if wall_jump_cooldown_timer <= 0.0:
		last_wall_jump_side = 0

func _check_damage_tiles() -> void:
	if not tilemap:
		return
	var local_pos := tilemap.to_local(global_position)
	var map_coords := tilemap.local_to_map(local_pos)
	for layer in tilemap.get_layers_count():
		var tile_data := tilemap.get_cell_tile_data(layer, map_coords)
		if tile_data and tile_data.get_custom_data("damage") == true:
			die()
			return

func _update_wall_grab(direction: float, on_floor: bool) -> void:
	if on_floor or _state == PlayerState.DEAD:
		if _state == PlayerState.WALL_GRAB:
			_change_state(PlayerState.IDLE)
		return

	var on_left := wall_left.is_colliding() and wall_left.get_collider() != self
	var on_right := wall_right.is_colliding() and wall_right.get_collider() != self

	if not (on_left or on_right):
		if _state == PlayerState.WALL_GRAB:
			wall_coyote_timer.start()
			_change_state(PlayerState.JUMP)
		return

	var wall_side := -1 if on_left else 1
	if direction != wall_side or _state == PlayerState.DASH:
		if _state == PlayerState.WALL_GRAB:
			wall_coyote_timer.start()
			_change_state(PlayerState.JUMP)
		return

	if wall_jump_cooldown_timer > 0.0 and wall_side == last_wall_jump_side:
		if _state == PlayerState.WALL_GRAB:
			wall_coyote_timer.start()
			_change_state(PlayerState.JUMP)
		return

	if _state != PlayerState.WALL_GRAB:
		_change_state(PlayerState.WALL_GRAB)
		wall_normal = wall_side
		_reset_double_jump()
	else:
		wall_normal = wall_side

func _apply_movement(delta: float, direction: float, on_floor: bool) -> void:
	if _state == PlayerState.WALL_GRAB:
		velocity.x = 0.0
		velocity.y = move_toward(velocity.y, WALL_GRAB_MAX_FALL_SPEED, WALL_GRAB_GRAVITY * delta)
	else:
		velocity.y += GRAVITY * delta
		var mult := 1.0
		if is_instance_valid(monster):
			mult += 0.01 * monster.speed_bonus
		speed_multiplier = mult

		if direction != 0.0:
			velocity.x = direction * SPEED * speed_multiplier
			_facing_direction = direction
			sprite.scale.x = direction
		else:
			velocity.x = move_toward(velocity.x, 0.0, SPEED * FRICTION_MULTIPLIER * delta * speed_multiplier)

func _handle_jump(jump_pressed: bool, jump_released: bool, on_floor: bool) -> void:
	if _state == PlayerState.WALL_GRAB and jump_pressed:
		_perform_wall_jump()
		return

	if jump_pressed:
		if not on_floor:
			jump_buffer_timer.start()

		if on_floor or not coyote_timer.is_stopped():
			_perform_ground_jump()
		elif not on_floor and wall_coyote_timer.time_left > 0.0:
			_perform_wall_jump()
		elif has_double_jump and not double_jump_used and not on_floor and SaveManager.current_stage >= 3:
			_perform_double_jump()

	if jump_released and _state in [PlayerState.JUMP, PlayerState.DOUBLE_JUMP] and velocity.y < 0.0 and can_release_early:
		velocity.y *= JUMP_RELEASE_FORCE

func _perform_ground_jump() -> void:
	velocity.y = JUMP_VELOCITY
	_change_state(PlayerState.JUMP)
	_reset_double_jump()
	coyote_timer.stop()
	wall_coyote_timer.stop()

func _perform_double_jump() -> void:
	velocity.y = JUMP_VELOCITY
	_change_state(PlayerState.DOUBLE_JUMP)
	double_jump_used = true
	has_double_jump = false
	coyote_timer.stop()
	wall_coyote_timer.stop()

func _perform_wall_jump() -> void:
	wall_coyote_timer.stop()
	velocity.x = -wall_normal * WALL_JUMP_VELOCITY_X
	velocity.y = WALL_JUMP_VELOCITY_Y
	_change_state(PlayerState.JUMP)
	_reset_double_jump()
	last_wall_jump_side = wall_normal
	wall_jump_cooldown_timer = WALL_JUMP_COOLDOWN

func _reset_double_jump() -> void:
	double_jump_used = false
	has_double_jump = true

func _handle_dash(dash_pressed: bool, down_held: bool) -> void:
	if SaveManager.current_stage < 2:
		return

	if dash_pressed and can_dash and _state != PlayerState.DASH:
		if down_held and SaveManager.current_stage >= 5 and can_dash_down and double_jump_used and not floor_check.is_colliding():
			_start_dash_down()
		elif not down_held:
			var dir := int(_facing_direction)
			if _state == PlayerState.WALL_GRAB:
				dir = -wall_normal
			_start_dash(dir)

func _start_dash(dir: int) -> void:
	_change_state(PlayerState.DASH)
	can_dash = false
	dash_direction = dir
	_dash_timer = DASH_DURATION
	_facing_direction = dir
	sprite.scale.x = dir

func _start_dash_down() -> void:
	if _state in [PlayerState.ECHO_DASH_LOCKED, PlayerState.ECHO_DASH_FREEFALL, PlayerState.ECHO_DASH_LANDING]:
		return
	_change_state(PlayerState.DASH_DOWN_FROZEN)
	can_dash_down = false
	velocity.y = DASH_DOWN_SPEED
	velocity.x = 0.0
	_reset_double_jump()
	sprite.play("dashDown")
	sprite.pause()
	sprite.frame = 3

func _update_ground_state(on_floor: bool) -> void:
	if was_on_floor and not on_floor:
		coyote_timer.start()
	was_on_floor = on_floor

	if on_floor:
		_reset_double_jump()
		if _state in [PlayerState.JUMP, PlayerState.DOUBLE_JUMP, PlayerState.WALL_GRAB, PlayerState.DASH_DOWN_ACTIVE]:
			_change_state(PlayerState.IDLE)
		if jump_buffer_timer.time_left > 0.0:
			_perform_ground_jump()

func _update_animation(direction: float, on_floor: bool) -> void:
	if _state == PlayerState.DEAD:
		_play_anim("dead")
	elif _state == PlayerState.DASH:
		_play_anim("dash")
	elif _state == PlayerState.WALL_GRAB:
		_play_anim("grab")
	elif _state == PlayerState.DASH_DOWN_FROZEN:
		return
	elif _state == PlayerState.DASH_DOWN_ACTIVE:
		return
	elif not on_floor:
		if double_jump_used:
			_play_anim("dbl_jump")
		else:
			_play_anim("jump")
	elif abs(velocity.x) > 0.1:
		_play_anim("run")
	else:
		_play_anim("idle")

func _play_anim(anim_name: String) -> void:
	if _current_anim != anim_name:
		_current_anim = anim_name
		sprite.play(anim_name)

func _change_state(new_state: PlayerState) -> void:
	_state = new_state

func die() -> void:
	if _state == PlayerState.DEAD:
		return
	_change_state(PlayerState.DEAD)
	sprite.stop()
	_play_anim("dead")
	$particles/die.emitting = true
	await sprite.animation_finished
	set_physics_process(false)
	if get_tree().current_scene.name == "main":
		$Camera/deadScreen.open()
	else:
		get_tree().reload_current_scene()

func _on_tilemap_detector_body_entered(body: Node2D) -> void:
	if body is TileMap:
		tilemap = body
		if not body.tree_exiting.is_connected(_on_tilemap_removed.bind(body)):
			body.tree_exiting.connect(_on_tilemap_removed.bind(body))

func _on_tilemap_detector_body_exited(body: Node2D) -> void:
	if body == tilemap:
		tilemap = null

func _on_tilemap_removed(body: Node) -> void:
	if body == tilemap:
		tilemap = null

func _process_echo_dash(delta: float, direction: float) -> void:
	match _state:
		PlayerState.ECHO_DASH_LOCKED:
			velocity.x = direction * ECHO_DASH_HORIZONTAL_SPEED
			if direction != 0.0:
				_facing_direction = direction
				sprite.scale.x = direction
			velocity.y += GRAVITY * delta
			move_and_slide()
			echo_timer -= delta

			_play_anim("echodash")
			if velocity.y < -300.0:
				sprite.frame = 5
			elif velocity.y < -100.0:
				sprite.frame = 6
			else:
				sprite.frame = 7
			sprite.pause()

			var can_unfreeze := false
			if echo_timer <= 0.0:
				if velocity.y <= 0.0 and not ray_up.is_colliding():
					can_unfreeze = true
				elif velocity.y > 0.0 and not ray_down_safe.is_colliding():
					can_unfreeze = true
			if can_unfreeze:
				_change_state(PlayerState.ECHO_DASH_FREEFALL)
				sprite.play("echodash")
				_current_anim = ""

		PlayerState.ECHO_DASH_FREEFALL:
			velocity.x = direction * ECHO_DASH_HORIZONTAL_SPEED
			if direction != 0.0:
				_facing_direction = direction
				sprite.scale.x = direction
			velocity.y += GRAVITY * delta
			move_and_slide()

			if not sprite.is_playing() or sprite.animation != "echodash":
				_play_anim("echodash")

			if ray_landing and ray_landing.is_colliding() and velocity.y >= 0.0:
				_change_state(PlayerState.ECHO_DASH_LANDING)
				velocity.x = 0.0
				_cancel_phantom_mode()
				_play_anim("echodashExit")
				particlesDashDown.emitting = true
				sprite.animation_finished.connect(_on_echo_landing_finished, CONNECT_ONE_SHOT)

		PlayerState.ECHO_DASH_LANDING:
			velocity.y += GRAVITY * delta
			move_and_slide()

func _cancel_phantom_mode() -> void:
	collision_mask = original_collision_mask
	collision_layer = original_collision_layer
	for i in 50:
		if not move_and_collide(Vector2.ZERO, true):
			break
		position.y -= 2.0
	velocity = Vector2.ZERO
	move_and_slide()

func _on_echo_landing_finished() -> void:
	if _state == PlayerState.ECHO_DASH_LANDING:
		_finish_echo_dash()

func _finish_echo_dash() -> void:
	collision_mask = original_collision_mask
	collision_layer = original_collision_layer
	_change_state(PlayerState.IDLE if is_on_floor() else PlayerState.JUMP)
	_reset_double_jump()
	_dash_down_cooldown_timer = DASH_DOWN_COOLDOWN

func start_echo_dash() -> void:
	if _state in [PlayerState.ECHO_DASH_LOCKED, PlayerState.ECHO_DASH_FREEFALL, PlayerState.ECHO_DASH_LANDING]:
		return
	original_collision_mask = collision_mask
	original_collision_layer = collision_layer
	collision_mask = 2
	collision_layer = 0
	velocity.x = 0.0
	velocity.y = echo_dash_velocity
	echo_timer = echo_dash_duration
	_change_state(PlayerState.ECHO_DASH_LOCKED)
	_reset_double_jump()

func start_dash_into_knockback(dir: int) -> void:
	_change_state(PlayerState.KNOCKBACK)
	velocity.x = dir * DASH_INTO_KNOCKBACK_SPEED
	velocity.y = -150.0
	_play_anim("jump")
	can_dash = false
	_knockback_cooldown_timer = DASH_COOLDOWN
