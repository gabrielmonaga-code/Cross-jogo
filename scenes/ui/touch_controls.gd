extends CanvasLayer
## Controles de toque para celular e tablet: analógico à esquerda para andar,
## botões à direita para atacar, esquivar e falar, e pausa no canto.
## Só aparecem em telas de toque. No toque, o personagem mira para onde anda.

const MOVE_ACTIONS := ["move_left", "move_right", "move_up", "move_down"]
const DEAD_ZONE := 0.2

## Botões: [ação, texto (chave de tradução), posição a partir do canto inferior direito]
const BUTTONS := [
	["attack", "TOUCH_ATTACK", Vector2(-64, -64)],
	["dodge", "TOUCH_DODGE", Vector2(-120, -40)],
	["interact", "TOUCH_TALK", Vector2(-80, -120)],
]

@export var force_visible := false
@export var show_action_buttons := true

var stick_radius := 40.0
var stick_vector := Vector2.ZERO
var _stick_touch := -1
var _stick_origin := Vector2.ZERO
var _base: Sprite2D
var _knob: Sprite2D
var _base_tex: Texture2D = preload("res://assets/ui/toque_base.png")
var _knob_tex: Texture2D = preload("res://assets/ui/toque_manete.png")
var _button_tex: Texture2D = preload("res://assets/ui/toque_botao.png")


func _ready() -> void:
	layer = 25
	var active := force_visible or DisplayServer.is_touchscreen_available()
	visible = active
	Settings.touch_mode = active
	if not active:
		set_process_input(false)
		return
	_base = Sprite2D.new()
	_base.texture = _base_tex
	_base.visible = false
	add_child(_base)
	_knob = Sprite2D.new()
	_knob.texture = _knob_tex
	_knob.visible = false
	add_child(_knob)
	if show_action_buttons:
		for b in BUTTONS:
			_add_button(b[0], b[1], b[2], true)
	_add_button("pause", "TOUCH_PAUSE", Vector2(-28, 0), false)
	get_viewport().size_changed.connect(_layout)
	_layout()


func _add_button(action: String, text_key: String, offset: Vector2, bottom: bool) -> void:
	var btn := TouchScreenButton.new()
	btn.texture_normal = _button_tex
	btn.action = action
	btn.passby_press = false
	btn.set_meta("offset", offset)
	btn.set_meta("bottom", bottom)
	var shape := CircleShape2D.new()
	shape.radius = 24
	btn.shape = shape
	btn.shape_centered = true
	var label := Label.new()
	label.text = text_key
	label.size = Vector2(48, 48)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 8)
	btn.add_child(label)
	add_child(btn)


func _layout() -> void:
	var size := get_viewport().get_visible_rect().size
	for c in get_children():
		if c is TouchScreenButton:
			var off: Vector2 = c.get_meta("offset")
			var corner := Vector2(size.x, size.y) if c.get_meta("bottom") else Vector2(size.x, 28)
			c.position = corner + off - Vector2(24, 24)


func _input(event: InputEvent) -> void:
	var size := get_viewport().get_visible_rect().size
	if event is InputEventScreenTouch:
		if event.pressed and _stick_touch == -1 and event.position.x < size.x * 0.4 and event.position.y > size.y * 0.35:
			_stick_touch = event.index
			_stick_origin = event.position
			_base.position = event.position
			_knob.position = event.position
			_base.visible = true
			_knob.visible = true
			get_viewport().set_input_as_handled()
		elif not event.pressed and event.index == _stick_touch:
			_release_stick()
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index == _stick_touch:
		set_stick((event.position - _stick_origin) / stick_radius)
		_knob.position = _stick_origin + stick_vector * stick_radius
		get_viewport().set_input_as_handled()


## Aplica o analógico às ações de movimento (v vai de -1 a 1 em cada eixo).
func set_stick(v: Vector2) -> void:
	stick_vector = v.limit_length(1.0)
	if stick_vector.length() < DEAD_ZONE:
		stick_vector = Vector2.ZERO
	_set_axis("move_left", "move_right", stick_vector.x)
	_set_axis("move_up", "move_down", stick_vector.y)


func _set_axis(neg: String, pos: String, value: float) -> void:
	if value < 0.0:
		Input.action_press(neg, -value)
		Input.action_release(pos)
	elif value > 0.0:
		Input.action_press(pos, value)
		Input.action_release(neg)
	else:
		Input.action_release(neg)
		Input.action_release(pos)


func _release_stick() -> void:
	_stick_touch = -1
	set_stick(Vector2.ZERO)
	if _base:
		_base.visible = false
		_knob.visible = false


func _exit_tree() -> void:
	for a in MOVE_ACTIONS:
		Input.action_release(a)
