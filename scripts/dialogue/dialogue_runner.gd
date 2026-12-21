class_name DialogueRunner
extends RefCounted
## Percorre um diálogo nó a nó, sem depender da interface.
## A caixa de diálogo (UI) só mostra o que o runner manda.

signal node_changed(node: Dictionary)
signal finished

var data: Dictionary = {}
var current_id: Variant = null
var state: Node  # GameState (injetável nos testes)


func _init(p_state: Node = null) -> void:
	state = p_state


func start(p_data: Dictionary) -> void:
	data = p_data
	_go_to(data.get("start"))


func is_running() -> bool:
	return current_id != null


func current_node() -> Dictionary:
	if current_id == null:
		return {}
	return data["nodes"][current_id]


## Escolhas disponíveis no nó atual (respeitando "requires_flag").
func available_choices() -> Array:
	var result: Array = []
	for c in current_node().get("choices", []):
		var req: String = c.get("requires_flag", "")
		if req == "" or (state != null and state.get_flag(req)):
			result.append(c)
	return result


## Avança. Em nó com escolhas, passe o índice da escolha (de available_choices()).
func advance(choice_index := -1) -> void:
	if current_id == null:
		return
	var choices := available_choices()
	if not choices.is_empty():
		if choice_index < 0 or choice_index >= choices.size():
			return  # precisa escolher
		var choice: Dictionary = choices[choice_index]
		_apply_flags(choice.get("set_flags", {}))
		_go_to(choice.get("next"))
	else:
		_go_to(current_node().get("next"))


func _apply_flags(flags: Dictionary) -> void:
	if state == null:
		return
	for f in flags:
		state.set_flag(f, flags[f])


func _go_to(node_id: Variant) -> void:
	if node_id == null or not data.get("nodes", {}).has(node_id):
		current_id = null
		finished.emit()
		return
	current_id = node_id
	var node := current_node()
	_apply_flags(node.get("set_flags", {}))
	node_changed.emit(node)
