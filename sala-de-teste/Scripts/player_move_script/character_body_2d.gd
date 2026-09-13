
extends CharacterBody2D


const SPEED = 300.0 
const JUMP_VELOCITY = -350.0 
const GRAVITY = 800.0 
 
 
var is_dashing : bool = false 
var dash_speed : float = 1900.0 
var dash_duration : float = 0.10
var dash_timer : float = 0.0 
var direction : Vector2
 
var dash_cooldown : float = 0.5
var dash_cooldown_timer : float = 0.8 
var dash_in_air = true 
 
var last_direction = 1.0 


#@export var ghost_scene: PackedScene
#var ghost_timer := 0.0
#var ghost_interval := 0.05
const GHOST = preload("res://cenas/ghostrial.tscn")
var ghost_timer = 0.0

var sprite: AnimatedSprite2D
var animation: AnimatedSprite2D


func _ready(): 
	sprite = $AnimatedSprite2D 
	animation = $AnimatedSprite2D 
	animation.play("IDLE")


func _physics_process(delta: float) -> void:
	
	# Gravidade
	if not is_on_floor():
		velocity.y += GRAVITY * delta
	else:
		dash_in_air = false
	
	dash_cooldown -= delta
	
	# Pulo
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = JUMP_VELOCITY
	
	# Movimento horizontal
	direction = Vector2(
		Input.get_axis("ui_left", "ui_right"),
		Input.get_axis("move_up", "move_down")
	)
	
	if not is_dashing:
		velocity.x = direction.x * SPEED
		animation.play("IDLE")
	
	# Inicio do dash e controle de fluxo
	if Input.is_action_just_pressed("dash") and dash_cooldown <= 0:
		if is_on_floor() or not dash_in_air:
			animation.play("DASH")
			start_dash(direction)
			
			if direction.x > 0:
				animation.flip_h = false
			elif direction.x < 0:
				animation.flip_h = true
	
	if is_dashing:
		dash_timer -= delta
		ghost_timer -= delta
		
		if ghost_timer < 0:
			criar_ghost()
			ghost_timer = 0.05
		
		if dash_timer <= 0:
			is_dashing = false
			animation.play("IDLE")
	else:
		if direction.x != 0:
			velocity.x = direction.x * SPEED
			sprite.flip_h = true if velocity.x < 0 else false
			animation.play("RUN")
		else:
			velocity.x = move_toward(velocity.x, 0, SPEED)
			animation.play("IDLE")
	
	move_and_slide()


func start_dash(direction: Vector2):
	if direction == Vector2.ZERO:
		direction = Vector2(-1 if sprite.flip_h else 1, 0)
	
	direction = direction.normalized()
	
	if direction.y < 0:
		direction.y += 0.5
	
	velocity = direction * dash_speed
	is_dashing = true
	dash_cooldown = dash_cooldown_timer
	dash_timer = dash_duration
	
	if not is_on_floor():
		dash_in_air = true


func criar_ghost():
	var ghost = GHOST.instantiate()
	get_parent().add_child(ghost)
	ghost.global_position = global_position
	ghost.scale = sprite.scale
	ghost.rotation = rotation
	
	var ghost_sprite = ghost.get_node("AnimatedSprite2D")
	ghost_sprite.sprite_frames = sprite.sprite_frames
	ghost_sprite.flip_h = sprite.flip_h
	ghost_sprite.frame = sprite.frame
	ghost_sprite.animation = sprite.animation
	ghost_sprite.play()
