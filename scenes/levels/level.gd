class_name Level
extends Node2D
## Base de todo nível/mapa. Precisa ter:
##  - um nó "Entities" com Y-Sort ligado (personagens e objetos ficam aqui);
##  - um Marker2D "PlayerSpawn" (onde o jogador nasce).

@export var level_id := "nivel"


func get_entities_root() -> Node2D:
	return $Entities


func get_spawn_position() -> Vector2:
	var spawn := get_node_or_null("Entities/PlayerSpawn") as Marker2D
	return spawn.position if spawn else Vector2.ZERO
