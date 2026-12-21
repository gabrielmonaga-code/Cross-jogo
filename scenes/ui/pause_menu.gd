extends CanvasLayer
## Menu de pausa (Esc): continuar, salvar, carregar, idioma, menu principal.

signal save_requested
signal load_requested

@onready var root: Control = %Root
@onready var load_button: Button = %LoadButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	root.visible = false
	%ResumeButton.pressed.connect(close)
	%SaveButton.pressed.connect(func(): save_requested.emit())
	load_button.pressed.connect(func(): close(); load_requested.emit())
	%LanguageButton.pressed.connect(Settings.cycle_locale)
	%MenuButton.pressed.connect(_to_main_menu)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		if root.visible:
			close()
		else:
			open()


func open() -> void:
	root.visible = true
	load_button.disabled = not SaveSystem.has_save()
	get_tree().paused = true
	%ResumeButton.grab_focus()


func close() -> void:
	root.visible = false
	get_tree().paused = false


func _to_main_menu() -> void:
	close()
	get_tree().change_scene_to_file("res://scenes/menus/main_menu.tscn")
