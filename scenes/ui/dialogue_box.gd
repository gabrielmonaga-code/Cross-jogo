extends CanvasLayer
## Caixa de diálogo com retrato ilustrado ao lado (estilo visual novel).
## Quem decide o que mostrar é o DialogueRunner; aqui é só apresentação.

const CHARS_PER_SECOND := 45.0

@onready var root: Control = %Root
@onready var portrait: TextureRect = %Portrait
@onready var speaker_label: Label = %Speaker
@onready var text_label: RichTextLabel = %Text
@onready var choices_box: VBoxContainer = %Choices
@onready var hint_label: Label = %Hint

var runner := DialogueRunner.new()
var dialogue_id := ""
var _typing_tween: Tween


func _ready() -> void:
	root.visible = false
	runner.state = GameState
	runner.node_changed.connect(_show_node)
	runner.finished.connect(_on_finished)
	Events.dialogue_requested.connect(open)
	Events.language_changed.connect(func(_l): if is_open(): _show_node(runner.current_node(), false))


func is_open() -> bool:
	return root.visible


func open(id: String) -> void:
	open_data(DialogueData.load_dialogue(id), id)


## Abre um diálogo já carregado (usado pela sala de testes visuais).
func open_data(data: Dictionary, id: String) -> void:
	if is_open() or data.is_empty():
		return
	dialogue_id = id
	root.visible = true
	Events.dialogue_started.emit(id)
	runner.start(data)


func _show_node(node: Dictionary, animate := true) -> void:
	if node.is_empty():
		return
	speaker_label.text = tr(node.get("speaker", ""))
	var portrait_path: String = node.get("portrait", "")
	portrait.texture = load(portrait_path) if portrait_path != "" else null
	if node.get("portrait_texture") is Texture2D:
		portrait.texture = node["portrait_texture"]
	portrait.visible = portrait.texture != null
	text_label.text = tr(node.get("text", ""))
	for c in choices_box.get_children():
		c.queue_free()
	var choices := runner.available_choices()
	for i in choices.size():
		var b := Button.new()
		b.text = "%d. %s" % [i + 1, tr(choices[i]["text"])]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(_choose.bind(i))
		choices_box.add_child(b)
	choices_box.visible = false
	hint_label.visible = false
	if _typing_tween:
		_typing_tween.kill()
	if animate:
		text_label.visible_ratio = 0.0
		var duration: float = max(0.15, text_label.get_total_character_count() / CHARS_PER_SECOND)
		_typing_tween = create_tween()
		_typing_tween.tween_property(text_label, "visible_ratio", 1.0, duration)
		_typing_tween.tween_callback(_on_typing_done)
	else:
		_finish_typing()


func is_typing() -> bool:
	return _typing_tween != null and _typing_tween.is_running()


func _finish_typing() -> void:
	if _typing_tween:
		_typing_tween.kill()
	text_label.visible_ratio = 1.0
	_on_typing_done()


func _on_typing_done() -> void:
	var has_choices := choices_box.get_child_count() > 0
	choices_box.visible = has_choices
	hint_label.visible = not has_choices
	if has_choices:
		(choices_box.get_child(0) as Button).grab_focus.call_deferred()


func _choose(index: int) -> void:
	runner.advance(index)


func _unhandled_input(event: InputEvent) -> void:
	if not is_open():
		return
	var advance_pressed: bool = event.is_action_pressed("interact") or event.is_action_pressed("attack") \
		or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE)
	if event is InputEventKey and event.pressed and not event.echo \
			and event.keycode >= KEY_1 and event.keycode <= KEY_9 and choices_box.visible:
		var idx: int = event.keycode - KEY_1
		if idx < runner.available_choices().size():
			get_viewport().set_input_as_handled()
			_choose(idx)
		return
	if not advance_pressed:
		return
	get_viewport().set_input_as_handled()
	if is_typing():
		_finish_typing()
	elif not choices_box.visible:
		runner.advance()


func _on_finished() -> void:
	root.visible = false
	# Espera um frame para o mesmo clique/tecla não reabrir o diálogo.
	await get_tree().process_frame
	Events.dialogue_finished.emit(dialogue_id)
