extends TestCase
## Sprite do protagonista: folhas de 8 direções e escolha da direção pela mira.


func test_folhas_tem_8_direcoes_e_mapa_de_normal() -> void:
	for anim in Player.ANIMATIONS:
		var c: Dictionary = Player.ANIMATIONS[anim]
		var tex: Texture2D = load(c["path"])
		assert_true(tex != null, "folha não carregou: %s" % anim)
		if tex:
			assert_eq(tex.get_width(), 80 * int(c["frames"]), "largura de %s" % anim)
			assert_eq(tex.get_height(), 80 * 8, "altura de %s" % anim)
		var normal_path: String = String(c["path"]).get_basename() + "_n.png"
		assert_true(ResourceLoader.exists(normal_path), "sem mapa de normal: %s" % anim)


func test_animacoes_existem_em_todas_as_direcoes() -> void:
	var frames := SpriteSheet.build_directional(Player.ANIMATIONS)
	for anim in Player.ANIMATIONS:
		for d in SpriteSheet.DIRECTIONS:
			var name := "%s_%s" % [anim, d]
			assert_true(frames.has_animation(name), "falta %s" % name)
			if frames.has_animation(name):
				assert_eq(frames.get_frame_count(name), int(Player.ANIMATIONS[anim]["frames"]))
				var t := frames.get_frame_texture(name, 0) as AtlasTexture
				assert_true(t.atlas is CanvasTexture, "sem CanvasTexture em %s" % name)
				assert_true((t.atlas as CanvasTexture).normal_texture != null)


func test_direcao_pela_mira() -> void:
	assert_eq(SpriteSheet.direction_for(Vector2.RIGHT), "e")
	assert_eq(SpriteSheet.direction_for(Vector2.LEFT), "w")
	assert_eq(SpriteSheet.direction_for(Vector2.DOWN), "s")
	assert_eq(SpriteSheet.direction_for(Vector2.UP), "n")
	# diagonal na tela isométrica (2:1) = diagonal no chão
	assert_eq(SpriteSheet.direction_for(Vector2(1, 0.5)), "se")
	assert_eq(SpriteSheet.direction_for(Vector2(-1, -0.5)), "nw")
	assert_eq(SpriteSheet.direction_for(Vector2(1, -0.5)), "ne")
	assert_eq(SpriteSheet.direction_for(Vector2(-1, 0.5)), "sw")
	assert_eq(SpriteSheet.direction_for(Vector2.ZERO), "s")


func test_jogador_vira_para_a_mira_e_toca_animacao() -> void:
	var player: Player = load("res://scenes/actors/player.tscn").instantiate()
	tree.root.add_child(player)
	await physics_frames(1)
	assert_eq(player.sprite.animation, StringName("idle_%s" % player.facing_dir))
	player.facing_dir = "ne"
	player.play_anim("walk")
	assert_eq(player.sprite.animation, &"walk_ne")
	player.sprite.frame = 3
	player.facing_dir = "n"
	player.play_anim("walk")
	assert_eq(player.sprite.animation, &"walk_n")
	assert_eq(player.sprite.frame, 3, "trocar de direção andando mantém o quadro")
	player.queue_free()
	await physics_frames(1)
