class_name Player
extends CharacterBody2D
## Personagem jogável: anda (WASD), mira com o mouse, ataca (clique),
## esquiva (Espaço) e interage (E).

enum State { MOVE, ATTACK, DODGE, HURT, DEAD }

## Folhas do protagonista: 8 linhas (uma por direção), quadros de 80x80,
## pés no pixel (40, 62). Geradas por tools/protagonista/gerar_protagonista.py.
const ANIMATIONS := {
	"idle": {"path": "res://assets/sprites/protagonista/idle.png", "frames": 6, "fps": 7.0, "loop": true},
	"walk": {"path": "res://assets/sprites/protagonista/walk.png", "frames": 8, "fps": 11.0, "loop": true},
	"attack_1": {"path": "res://assets/sprites/protagonista/attack_1.png", "frames": 6, "fps": 20.0, "loop": false},
	"attack_2": {"path": "res://assets/sprites/protagonista/attack_2.png", "frames": 6, "fps": 20.0, "loop": false},
	"dodge": {"path": "res://assets/sprites/protagonista/dodge.png", "frames": 4, "fps": 22.0, "loop": false},
	"hurt": {"path": "res://assets/sprites/protagonista/hurt.png", "frames": 3, "fps": 14.0, "loop": false},
	"dead": {"path": "res://assets/sprites/protagonista/dead.png", "frames": 6, "fps": 9.0, "loop": false},
}

@export var move_speed := 120.0
@export var dodge_speed := 340.0
@export var dodge_duration := 0.18
@export var dodge_cooldown := 0.45
@export var attack_lunge := 90.0
## Janela para emendar o segundo golpe do combo.
@export var combo_window := 0.35

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var health: HealthComponent = $Health
@onready var hitbox: Hitbox = $AttackPivot/Hitbox
@onready var attack_pivot: Node2D = $AttackPivot
@onready var interaction_area: Area2D = $InteractionArea

var state: State = State.MOVE
var controls_enabled := true
var facing := Vector2.RIGHT
var aim_direction := Vector2.RIGHT
## Direção da folha de sprite em uso (s, se, e, ne, n, nw, w, sw).
var facing_dir := "s"
var current_anim := ""
var _state_time := 0.0
var _dodge_cd := 0.0
var _combo_step := 0
var _combo_timer := 0.0
var _dodge_dir := Vector2.ZERO
var _knockback := Vector2.ZERO


func _ready() -> void:
	add_to_group("player")
	sprite.sprite_frames = SpriteSheet.build_directional(ANIMATIONS)
	play_anim("idle")
	hitbox.owner_body = self
	health.health_changed.connect(_on_health_changed)
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	Events.dialogue_started.connect(func(_id): controls_enabled = false)
	Events.dialogue_finished.connect(func(_id): controls_enabled = true)
	_on_health_changed.call_deferred(health.current_health, health.max_health)


func _physics_process(delta: float) -> void:
	_state_time += delta
	_dodge_cd = max(0.0, _dodge_cd - delta)
	_combo_timer = max(0.0, _combo_timer - delta)
	_knockback = _knockback.move_toward(Vector2.ZERO, 900.0 * delta)
	_update_aim()

	match state:
		State.MOVE:
			_state_move()
		State.ATTACK:
			_state_attack()
		State.DODGE:
			_state_dodge()
		State.HURT:
			velocity = _knockback
			if _state_time > 0.22:
				_enter(State.MOVE)
		State.DEAD:
			velocity = Vector2.ZERO
	move_and_slide()


func _unhandled_input(event: InputEvent) -> void:
	if not controls_enabled or state == State.DEAD:
		return
	# No toque, um toque na tela vira "clique do mouse"; só o botão Atacar ataca.
	if Settings.touch_mode and event is InputEventMouseButton:
		return
	if event.is_action_pressed("attack"):
		try_attack()
	elif event.is_action_pressed("dodge"):
		try_dodge()
	elif event.is_action_pressed("interact"):
		try_interact()


func get_move_input() -> Vector2:
	if not controls_enabled:
		return Vector2.ZERO
	return Input.get_vector("move_left", "move_right", "move_up", "move_down")


func _update_aim() -> void:
	if not is_inside_tree() or get_viewport() == null:
		return
	if Settings.touch_mode:
		_update_touch_aim()
		return
	var to_mouse := get_global_mouse_position() - global_position
	if to_mouse.length() > 4.0:
		aim_direction = to_mouse.normalized()


## No celular não há mouse: mira no inimigo mais perto (se estiver perto)
## ou para onde o personagem está andando.
func _update_touch_aim() -> void:
	var best: Node2D = null
	var best_d := 90.0
	for e in get_tree().get_nodes_in_group("enemies"):
		var d: float = global_position.distance_to(e.global_position)
		if d < best_d and not (e is Enemy and e.state == Enemy.State.DEAD):
			best_d = d
			best = e
	if best:
		aim_direction = global_position.direction_to(best.global_position)
		return
	var input := get_move_input()
	if input.length() > 0.2:
		aim_direction = input.normalized()


func _state_move() -> void:
	var input := get_move_input()
	velocity = input * move_speed
	if input != Vector2.ZERO:
		facing = input.normalized()
		facing_dir = SpriteSheet.direction_for(aim_direction)
		play_anim("walk")
	else:
		# O personagem olha para o mouse (mira), como em Hyper Light Drifter.
		facing_dir = SpriteSheet.direction_for(aim_direction)
		play_anim("idle")


## Toca a animação na direção atual. Ao trocar só de direção (ex.: andando
## enquanto gira a mira), continua do mesmo quadro para não "engasgar".
func play_anim(anim: String, restart := false) -> void:
	var name := "%s_%s" % [anim, facing_dir]
	if sprite.animation == name and not restart:
		if not sprite.is_playing() and sprite.sprite_frames.get_animation_loop(name):
			sprite.play(name)
		return
	var keep_frame := anim == current_anim and not restart
	var frame := sprite.frame
	var progress := sprite.frame_progress
	sprite.play(name)
	if keep_frame:
		sprite.set_frame_and_progress(frame, progress)
	current_anim = anim


func try_attack() -> bool:
	if state not in [State.MOVE, State.ATTACK]:
		return false
	if state == State.ATTACK and _state_time < 0.18:
		return false  # ainda no começo do golpe atual
	_combo_step = 1 if (_combo_timer > 0.0 and _combo_step == 0) else 0
	_enter(State.ATTACK)
	attack_pivot.rotation = aim_direction.angle()
	facing_dir = SpriteSheet.direction_for(aim_direction)
	var anim := "attack_1" if _combo_step == 0 else "attack_2"
	play_anim(anim, true)
	velocity = aim_direction * attack_lunge
	return true


func _state_attack() -> void:
	velocity = velocity.move_toward(Vector2.ZERO, 600.0 * get_physics_process_delta_time())
	# Janela ativa do golpe (o momento em que o soco/golpe "acerta").
	if _state_time >= 0.06 and _state_time < 0.2:
		if not hitbox.active:
			hitbox.activate()
	elif hitbox.active:
		hitbox.deactivate()
	if _state_time >= 0.3:
		hitbox.deactivate()
		_combo_timer = combo_window
		_enter(State.MOVE)


func try_dodge() -> bool:
	if state not in [State.MOVE, State.ATTACK] or _dodge_cd > 0.0:
		return false
	hitbox.deactivate()
	var input := get_move_input()
	_dodge_dir = input.normalized() if input != Vector2.ZERO else aim_direction
	_enter(State.DODGE)
	health.invulnerable = true
	facing_dir = SpriteSheet.direction_for(_dodge_dir)
	play_anim("dodge", true)
	sprite.modulate = Color(1, 1, 1, 0.55)
	return true


func _state_dodge() -> void:
	velocity = _dodge_dir * dodge_speed
	if _state_time >= dodge_duration:
		health.invulnerable = false
		sprite.modulate = Color.WHITE
		_dodge_cd = dodge_cooldown
		_enter(State.MOVE)


func try_interact() -> bool:
	var target := nearest_interactable()
	if target == null:
		return false
	target.interact(self)
	return true


func nearest_interactable() -> Node:
	var best: Node = null
	var best_d := INF
	for area in interaction_area.get_overlapping_areas():
		if area.has_method("interact"):
			var d := global_position.distance_squared_to(area.global_position)
			if d < best_d:
				best_d = d
				best = area
	return best


func _enter(new_state: State) -> void:
	state = new_state
	_state_time = 0.0


func _on_health_changed(current: int, maximum: int) -> void:
	Events.player_health_changed.emit(current, maximum)


func _on_damaged(info: DamageInfo) -> void:
	if health.is_dead():
		return
	hitbox.deactivate()
	_knockback = info.knockback
	_enter(State.HURT)
	play_anim("hurt", true)
	_flash(Color(1.0, 0.4, 0.4))


func _on_died() -> void:
	hitbox.deactivate()
	_enter(State.DEAD)
	sprite.modulate = Color.WHITE
	play_anim("dead", true)
	controls_enabled = false
	Events.player_died.emit()


func _flash(color: Color) -> void:
	sprite.modulate = color
	var t := create_tween()
	t.tween_property(sprite, "modulate", Color.WHITE, 0.18)
