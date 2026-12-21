class_name Hurtbox
extends Area2D
## Área que RECEBE golpes. Repassa o dano para o HealthComponent.

signal hit_received(info: DamageInfo, applied: int)

@export var health: HealthComponent


func receive_hit(info: DamageInfo) -> int:
	if health == null:
		return 0
	var applied := health.take_damage(info)
	if applied > 0:
		hit_received.emit(info, applied)
	return applied
