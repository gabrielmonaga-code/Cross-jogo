class_name Hitbox
extends Area2D
## Área que CAUSA dano enquanto está ativa (durante o golpe).
## Cada ativação acerta cada alvo no máximo uma vez.

signal hit_landed(hurtbox: Hurtbox, applied: int)

@export var damage: int = 10
@export var knockback_force: float = 180.0
## Dono do golpe (para não se acertar e para calcular o empurrão).
@export var owner_body: Node2D

var active := false
var _already_hit: Array[Hurtbox] = []


func _ready() -> void:
	monitorable = false
	monitoring = true


func activate() -> void:
	active = true
	_already_hit.clear()


func deactivate() -> void:
	active = false


func _physics_process(_delta: float) -> void:
	if not active:
		return
	for area in get_overlapping_areas():
		if area is Hurtbox:
			try_hit(area)


func try_hit(hurtbox: Hurtbox) -> int:
	if hurtbox in _already_hit:
		return 0
	if owner_body != null and hurtbox.get_parent() == owner_body:
		return 0
	_already_hit.append(hurtbox)
	var origin := owner_body.global_position if owner_body else global_position
	var dir := (hurtbox.global_position - origin).normalized()
	var info := DamageInfo.new(damage, owner_body, dir * knockback_force)
	var applied := hurtbox.receive_hit(info)
	if applied > 0:
		hit_landed.emit(hurtbox, applied)
	return applied
