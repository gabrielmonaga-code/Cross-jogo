extends Control
## Tela inicial.

@onready var continue_button: Button = %ContinueButton


func _ready() -> void:
	get_tree().paused = false
	%NewGameButton.pressed.connect(_new_game)
	continue_button.pressed.connect(_continue)
	%VisualRoomButton.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/sala_testes/sala_testes_visuais.tscn"))
	%LanguageButton.pressed.connect(Settings.cycle_locale)
	%QuitButton.pressed.connect(get_tree().quit)
	%QuitButton.visible = not OS.has_feature("web")
	continue_button.disabled = not SaveSystem.has_save()
	%Version.text = tr("MENU_VERSION") % ProjectSettings.get_setting("application/config/version")
	Events.language_changed.connect(func(_l): %Version.text = tr("MENU_VERSION") % ProjectSettings.get_setting("application/config/version"))
	(%NewGameButton as Button).grab_focus()


func _new_game() -> void:
	GameState.reset()
	get_tree().change_scene_to_file("res://scenes/main/game.tscn")


func _continue() -> void:
	if SaveSystem.load_game():
		get_tree().change_scene_to_file("res://scenes/main/game.tscn")
