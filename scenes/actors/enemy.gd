class_name Enemy
extends CharacterBody2D
## Inimigo básico ("Corrompido"): persegue, avisa antes de atacar
## (o corpo treme e avermelha) e golpeia. Base para os outros inimigos.

enum State { IDLE, CHASE, WINDUP, ATTACK, RECOVER, HURT, DEAD }

@export var move_speed := 68.0
@export var detection_radius := 170.0
@export var attack_range := 30.0
@export var windup_time := 0.45
@export var attack_time := 0.15
@export var recover_time := 0.55

@onready var sprite: Sprite2D = $Sprite
@onready var health: HealthComponent = $Health
@onready var hitbox: Hitbox = $AttackPivot/Hitbox
@onready var attack_pivot: Node2D = $AttackPivot

var state: State = State.IDLE
var target: Node2D
var _state_time := 0.0
var _knockback := Vector2.ZERO
var _base_sprite_pos: Vector2


func _ready() -> void:
	add_to_group("enemies")
	hitbox.owner_body = self
	_base_sprite_pos = sprite.position
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)


func _physics_process(delta: float) -> void:
	_state_time += delta
	_knockback = _knockback.move_toward(Vector2.ZERO, 800.0 * delta)
	if target == null or not is_instance_valid(target):
		target = get_tree().get_first_node_in_group("player") as Node2D

	match state:
		State.IDLE:
			velocity = Vector2.ZERO
			if _target_distance() < detection_radius:
				_enter(State.CHASE)
		State.CHASE:
			var d := _target_distance()
			if d > detection_radius * 1.4:
				_enter(State.IDLE)
			elif d <= attack_range:
				_enter(State.WINDUP)
			else:
				velocity = global_position.direction_to(target.global_position) * move_speed
		State.WINDUP:
			velocity = Vector2.ZERO
			# Aviso visual: treme e fica vermelho antes do golpe.
			sprite.position = _base_sprite_pos + Vector2(randf_range(-1, 1), 0)
			sprite.modulate = Color(1.0, 0.55, 0.55).lerp(Color.WHITE, 1.0 - _state_time / windup_time)
			if _state_time >= windup_time:
				sprite.position = _base_sprite_pos
				sprite.modulate = Color.WHITE
				if target:
					attack_pivot.rotation = global_position.direction_to(target.global_position).angle()
				hitbox.activate()
				_enter(State.ATTACK)
		State.ATTACK:
			velocity = Vector2.from_angle(attack_pivot.rotation) * 120.0
			if _state_time >= attack_time:
				hitbox.deactivate()
				_enter(State.RECOVER)
		State.RECOVER:
			velocity = Vector2.ZERO
			if _state_time >= recover_time:
				_enter(State.CHASE)
		State.HURT:
			velocity = _knockback
			if _state_time >= 0.25:
				_enter(State.CHASE)
		State.DEAD:
			velocity = Vector2.ZERO
	if state != State.HURT:
		velocity += _knockback
	sprite.flip_h = target != null and target.global_position.x < global_position.x
	move_and_slide()


func _target_distance() -> float:
	if target == null or not is_instance_valid(target):
		return INF
	if target is Player and (target as Player).state == Player.State.DEAD:
		return INF
	return global_position.distance_to(target.global_position)


func _enter(new_state: State) -> void:
	state = new_state
	_state_time = 0.0


func _on_damaged(info: DamageInfo) -> void:
	if health.is_dead():
		return
	hitbox.deactivate()
	sprite.position = _base_sprite_pos
	_knockback = info.knockback
	_enter(State.HURT)
	sprite.modulate = Color(3, 3, 3)  # pisca branco
	create_tween().tween_property(sprite, "modulate", Color.WHITE, 0.15)


func _on_died() -> void:
	hitbox.deactivate()
	_enter(State.DEAD)
	collision_layer = 0
	$Hurtbox.set_deferred("monitorable", false)
	Events.enemy_died.emit(self)
	var t := create_tween()
	t.tween_property(sprite, "modulate", Color(0.4, 0.1, 0.1, 0.0), 0.6)
	t.tween_callback(queue_free)
