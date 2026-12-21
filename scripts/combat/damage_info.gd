class_name DamageInfo
extends RefCounted
## Um "pacote" de dano: quanto, de onde veio e para onde empurra.

var amount: int = 0
var source: Node = null
var knockback: Vector2 = Vector2.ZERO
## Futuro: Domínio/Estado do atacante (Classificação da Criação) para counters.
var domain: StringName = &""


func _init(p_amount := 0, p_source: Node = null, p_knockback := Vector2.ZERO) -> void:
	amount = p_amount
	source = p_source
	knockback = p_knockback
