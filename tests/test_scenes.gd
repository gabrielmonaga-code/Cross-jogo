extends TestCase


func _tscn_files(dir: String) -> Array[String]:
	var out: Array[String] = []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".tscn"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_tscn_files(dir.path_join(d)))
	return out


func test_todas_as_cenas_abrem() -> void:
	var scenes := _tscn_files("res://scenes")
	assert_true(scenes.size() >= 8)
	for path in scenes:
		var packed: PackedScene = load(path)
		assert_true(packed != null, "não carregou %s" % path)
		if packed:
			var inst := packed.instantiate()
			assert_true(inst != null, "não instanciou %s" % path)
			if inst:
				inst.free()


func test_nivel_tem_estrutura_minima() -> void:
	var level: Level = load(GameState.DEFAULT_LEVEL).instantiate()
	assert_true(level.get_node_or_null("Entities") != null, "sem Entities")
	assert_true(level.get_node_or_null("Entities/PlayerSpawn") != null, "sem PlayerSpawn")
	assert_true(level.find_children("*", "CanvasModulate").size() == 1, "sem escuridão (CanvasModulate)")
	assert_true(level.find_children("*", "Enemy", true, false).size() >= 1, "sem inimigos")
	assert_true(level.find_children("*", "PointLight2D", true, false).size() >= 3, "poucas luzes")
	level.free()


func test_jogo_inicia_com_jogador_e_lanterna() -> void:
	GameState.reset()
	var game: Node = load("res://scenes/main/game.tscn").instantiate()
	tree.root.add_child(game)
	await physics_frames(3)
	var player := tree.get_first_node_in_group("player") as Player
	assert_true(player != null, "jogador não apareceu")
	if player:
		var lantern := player.get_node("Lanterna") as PointLight2D
		assert_true(lantern.shadow_enabled, "lanterna sem sombra")
		assert_true(player.get_node("Camera") is Camera2D)
		assert_eq(player.health.current_health, player.health.max_health)
	game.queue_free()
	await physics_frames(2)


func test_npc_troca_dialogo_depois_da_escolha() -> void:
	GameState.reset()
	var npc: NPC = load("res://scenes/actors/npc_cello.tscn").instantiate()
	tree.root.add_child(npc)
	assert_eq(npc.current_dialogue_id(), "cello_intro")
	GameState.set_flag("cello_aceitou_treino")
	assert_eq(npc.current_dialogue_id(), "cello_depois")
	npc.free()
	GameState.reset()
