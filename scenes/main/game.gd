extends Node
## Cena principal do jogo: carrega o nível, coloca o jogador e liga
## salvar/carregar, morte e interface.

const PLAYER_SCENE := preload("res://scenes/actors/player.tscn")

@onready var level_holder: Node2D = $LevelHolder
@onready var hud = $HUD
@onready var pause_menu = $PauseMenu

var level: Level
var player: Player


func _ready() -> void:
	get_tree().paused = false
	Events.player_died.connect(_on_player_died)
	Events.enemy_died.connect(_on_enemy_died)
	pause_menu.save_requested.connect(save_game)
	pause_menu.load_requested.connect(load_game)
	_load_level(GameState.level_path)


func _load_level(path: String) -> void:
	var scene: PackedScene = load(path)
	level = scene.instantiate()
	level_holder.add_child(level)
	_remove_defeated_enemies()
	player = PLAYER_SCENE.instantiate()
	player.position = GameState.player_position if GameState.has_player_position else level.get_spawn_position()
	level.get_entities_root().add_child(player)
	if GameState.player_health > 0:
		player.health.set_health(GameState.player_health)


func _enemy_flag(enemy: Node) -> String:
	return "derrotado/%s/%s" % [level.level_id, level.get_entities_root().get_path_to(enemy)]


func _remove_defeated_enemies() -> void:
	for enemy in level.find_children("*", "Enemy", true, false):
		if GameState.get_flag(_enemy_flag(enemy)):
			enemy.free()


func _on_enemy_died(enemy: Node) -> void:
	GameState.set_flag(_enemy_flag(enemy))
	Events.notification_requested.emit("HUD_ENEMY_DOWN")


func store_player_state() -> void:
	GameState.player_position = player.global_position
	GameState.has_player_position = true
	GameState.player_health = player.health.current_health


func save_game() -> void:
	if player.state == Player.State.DEAD:
		return
	store_player_state()
	if SaveSystem.save_game():
		Events.notification_requested.emit("HUD_GAME_SAVED")


func load_game() -> void:
	if SaveSystem.load_game():
		get_tree().reload_current_scene()
	else:
		Events.notification_requested.emit("HUD_NO_SAVE")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("quick_save"):
		save_game()
	elif event.is_action_pressed("quick_load"):
		load_game()


func _on_player_died() -> void:
	hud.show_center_message("HUD_YOU_FELL")
	await get_tree().create_timer(2.5).timeout
	if not SaveSystem.load_game():
		GameState.reset()
	get_tree().reload_current_scene()
