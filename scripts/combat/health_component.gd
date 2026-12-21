class_name HealthComponent
extends Node
## Vida reutilizável: jogador, inimigos e objetos quebráveis usam o mesmo nó.

signal health_changed(current: int, maximum: int)
signal damaged(info: DamageInfo)
signal died

@export var max_health: int = 100
## Tempo de invencibilidade depois de levar dano (evita dano em sequência).
@export var invulnerability_time: float = 0.0

var current_health: int
var invulnerable := false
var _invuln_left := 0.0


func _ready() -> void:
	if current_health <= 0:
		current_health = max_health


func _process(delta: float) -> void:
	if _invuln_left > 0.0:
		_invuln_left -= delta


func is_dead() -> bool:
	return current_health <= 0


func can_take_damage() -> bool:
	return not is_dead() and not invulnerable and _invuln_left <= 0.0


## Retorna o dano realmente aplicado (0 se estava invencível ou morto).
func take_damage(info: DamageInfo) -> int:
	if not can_take_damage() or info.amount <= 0:
		return 0
	var applied: int = min(info.amount, current_health)
	current_health -= applied
	_invuln_left = invulnerability_time
	damaged.emit(info)
	health_changed.emit(current_health, max_health)
	if current_health <= 0:
		died.emit()
	return applied


func heal(amount: int) -> void:
	if is_dead():
		return
	current_health = min(current_health + amount, max_health)
	health_changed.emit(current_health, max_health)


func set_health(value: int) -> void:
	current_health = clampi(value, 0, max_health)
	health_changed.emit(current_health, max_health)
