class_name Interactable
extends Area2D
## Algo com que o jogador pode interagir apertando E.
## Mostra um aviso quando o jogador chega perto.

signal interacted(by: Node)

@export var prompt_key := "HUD_INTERACT"
@export var prompt_label: Label


func _ready() -> void:
	collision_layer = 32
	collision_mask = 2
	monitoring = true
	body_entered.connect(func(b): if b is Player and prompt_label: prompt_label.visible = true)
	body_exited.connect(func(b): if b is Player and prompt_label: prompt_label.visible = false)
	if prompt_label:
		prompt_label.text = prompt_key
		prompt_label.visible = false


func interact(by: Node) -> void:
	interacted.emit(by)
