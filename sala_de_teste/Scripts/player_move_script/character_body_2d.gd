extends CharacterBody2D

# CONSTANTES
const SPEED := 300.0
const JUMP_VELOCITY := -300.0
const DOUBLE_JUMP_BOOST := -100.0   # Extra no segundo pulo
const GRAVITY := 800.0

const DASH_SPEED := 1900.0
const DASH_DURATION := 0.10
const DASH_COOLDOWN := 0.8

const WALL_JUMP_FORCE := 250.0
const WALL_JUMP_HEIGHT := -200.0
const WALL_JUMP_DURATION := 0.2
const WALL_SLIDE_GRIP_TIME := 0.6   # Tempo que "gruda" na parede

const GHOST_SCENE := preload("res://cenas/ghostrial.tscn")
const GHOST_INTERVAL := 0.05


# VARIÁVEIS DE ESTADO
var direction := Vector2.ZERO

# Dash
var is_dashing := false
var dash_timer := 0.0
var dash_cooldown_timer := 0.0
var can_dash_in_air := true          # Só permite 1 dash no ar

# Pulo
var jumps_left := 0
var max_jumps := 2

# Parede
var is_on_wall_sliding := false
var wall_slide_timer := WALL_SLIDE_GRIP_TIME
var wall_jump_timer := 0.0

# Ghost
var ghost_timer := 0.0

# REFERÊNCIAS
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	sprite.play("IDLE")


func _physics_process(delta: float) -> void:
	# 1Atualiza timers gerais
	_update_timers(delta)

	# 2Aplica gravidade (só quando faz sentido)
	_apply_gravity(delta)

	# 3Lê input
	direction = Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_up", "move_down")
	)

	# Sistemas principais
	_handle_wall_slide(delta)
	_handle_jump()
	_handle_dash(delta)

	# Movimento horizontal normal (quando não está dashando)
	if not is_dashing:
		_handle_horizontal_movement()

	# Move o personagem
	move_and_slide()

	# Atualiza animações (depois do movimento)
	_update_animations()


# SISTEMAS

func _update_timers(delta: float) -> void:
	if dash_cooldown_timer > 0.0:
		dash_cooldown_timer -= delta

	if wall_jump_timer > 0.0:
		wall_jump_timer -= delta

	if is_dashing:
		dash_timer -= delta
		ghost_timer -= delta

		if ghost_timer <= 0.0:
			_spawn_ghost()
			ghost_timer = GHOST_INTERVAL

		if dash_timer <= 0.0:
			is_dashing = false


func _apply_gravity(delta: float) -> void:
	if is_on_floor():
		jumps_left = max_jumps
		can_dash_in_air = true
		is_on_wall_sliding = false
		wall_slide_timer = WALL_SLIDE_GRIP_TIME
		return

	# Não aplica gravidade durante o dash nem enquanto está grudado na parede
	if is_dashing or (is_on_wall_sliding and wall_slide_timer > 0.0):
		return

	velocity.y += GRAVITY * delta


func _handle_horizontal_movement() -> void:
	if wall_jump_timer > 0.0:
		# Durante o wall jump, mantém a velocidade horizontal que foi aplicada
		return

	if direction.x != 0.0:
		velocity.x = direction.x * SPEED
		sprite.flip_h = direction.x < 0.0
	else:
		velocity.x = move_toward(velocity.x, 0.0, SPEED)


func _handle_jump() -> void:
	if not Input.is_action_just_pressed("ui_accept"):
		return
	if jumps_left <= 0 or wall_jump_timer > 0.0:
		return

	# Primeiro pulo normal, segundo pulo mais forte
	if jumps_left == max_jumps:
		velocity.y = JUMP_VELOCITY
	else:
		velocity.y = JUMP_VELOCITY + DOUBLE_JUMP_BOOST

	jumps_left -= 1


func _handle_dash(delta: float) -> void:
	if not Input.is_action_just_pressed("dash"):
		return
	if dash_cooldown_timer > 0.0:
		return
	if not is_on_floor() and not can_dash_in_air:
		return

	_start_dash()


func _start_dash() -> void:
	var dash_dir := direction

	# Se não tem direção, usa a última direção que o sprite está olhando
	if dash_dir == Vector2.ZERO:
		dash_dir = Vector2(-1.0 if sprite.flip_h else 1.0, 0.0)

	dash_dir = dash_dir.normalized()

	if dash_dir.y < 0.0:
		dash_dir.y += 0.5
		dash_dir = dash_dir.normalized()

	velocity = dash_dir * DASH_SPEED
	is_dashing = true
	dash_timer = DASH_DURATION
	dash_cooldown_timer = DASH_COOLDOWN
	ghost_timer = 0.0

	sprite.play("DASH")
	sprite.flip_h = dash_dir.x < 0.0

	if not is_on_floor():
		can_dash_in_air = false


func _handle_wall_slide(delta: float) -> void:
	if not is_on_wall_only():
		is_on_wall_sliding = false
		wall_slide_timer = WALL_SLIDE_GRIP_TIME
		return

	is_on_wall_sliding = true
	wall_slide_timer -= delta

	# Enquanto o timer de grip estiver ativo, gruda (velocity.y = 0)
	if wall_slide_timer > 0.0:
		velocity.y = 0.0
	else:
		# Depois começa a cair mais devagar
		velocity.y += (GRAVITY - 300.0) * delta

	# Wall Jump
	if Input.is_action_just_pressed("ui_accept") and jumps_left > 0:
		var wall_normal := get_wall_normal()
		velocity.x = wall_normal.x * WALL_JUMP_FORCE
		velocity.y = WALL_JUMP_HEIGHT
		wall_jump_timer = WALL_JUMP_DURATION

		jumps_left -= 1
		is_on_wall_sliding = false
		wall_slide_timer = WALL_SLIDE_GRIP_TIME


func _update_animations() -> void:
	if is_dashing:
		return  # Já toca DASH no início

	if not is_on_floor():
		# Local de animação de cair e pulo
		return

	if abs(velocity.x) > 10.0:
		if sprite.animation != "WALK":
			sprite.play("WALK")
	else:
		if sprite.animation != "IDLE":
			sprite.play("IDLE")


func _spawn_ghost() -> void:
	var ghost = GHOST_SCENE.instantiate()
	get_parent().add_child(ghost)

	ghost.global_position = global_position
	ghost.scale = sprite.scale
	ghost.rotation = rotation

	var ghost_sprite: AnimatedSprite2D = ghost.get_node("AnimatedSprite2D")
	ghost_sprite.sprite_frames = sprite.sprite_frames
	ghost_sprite.animation = sprite.animation
	ghost_sprite.frame = sprite.frame
	ghost_sprite.flip_h = sprite.flip_h
	ghost_sprite.play()