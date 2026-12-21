class_name NPC
extends StaticBody2D
## Personagem que conversa. Escolhe o diálogo conforme as flags do GameState.

@export var dialogue_id := "cello_intro"
## Se esta flag estiver ligada, usa o diálogo alternativo.
@export var after_flag := "cello_aceitou_treino"
@export var after_dialogue_id := "cello_depois"

@onready var interactable: Interactable = $Interactable


func _ready() -> void:
	interactable.interacted.connect(_on_interacted)


func current_dialogue_id() -> String:
	if after_flag != "" and GameState.get_flag(after_flag):
		return after_dialogue_id
	return dialogue_id


func _on_interacted(_by: Node) -> void:
	Events.dialogue_requested.emit(current_dialogue_id())
