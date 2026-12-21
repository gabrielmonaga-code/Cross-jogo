extends Node
## Estado da partida atual: tudo que precisa ir para o save.
## Escolhas e consequências ficam em `flags`.

const DEFAULT_LEVEL := "res://scenes/levels/hebrom_salao_teste.tscn"

var level_path: String = DEFAULT_LEVEL
var player_position: Vector2 = Vector2.ZERO
var has_player_position := false
var player_health: int = -1  # -1 = vida cheia
var flags: Dictionary = {}
## Futuro: criação de personagem (nome, especialidade, build).
var profile: Dictionary = {"name": "", "specialty": ""}
var play_time_seconds: float = 0.0


func _process(delta: float) -> void:
	if not get_tree().paused:
		play_time_seconds += delta


func reset() -> void:
	level_path = DEFAULT_LEVEL
	player_position = Vector2.ZERO
	has_player_position = false
	player_health = -1
	flags = {}
	profile = {"name": "", "specialty": ""}
	play_time_seconds = 0.0


func set_flag(flag: String, value: Variant = true) -> void:
	flags[flag] = value


func get_flag(flag: String, default: Variant = false) -> Variant:
	return flags.get(flag, default)


func to_dict() -> Dictionary:
	return {
		"level_path": level_path,
		"player_position": [player_position.x, player_position.y],
		"has_player_position": has_player_position,
		"player_health": player_health,
		"flags": flags.duplicate(true),
		"profile": profile.duplicate(true),
		"play_time_seconds": play_time_seconds,
	}


func from_dict(data: Dictionary) -> void:
	reset()
	level_path = data.get("level_path", DEFAULT_LEVEL)
	var pos: Array = data.get("player_position", [0, 0])
	player_position = Vector2(float(pos[0]), float(pos[1]))
	has_player_position = bool(data.get("has_player_position", false))
	player_health = int(data.get("player_health", -1))
	flags = data.get("flags", {})
	profile = data.get("profile", profile)
	play_time_seconds = float(data.get("play_time_seconds", 0.0))
