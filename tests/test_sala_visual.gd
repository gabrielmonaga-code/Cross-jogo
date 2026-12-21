extends TestCase
## Sala de testes visuais e objetos em fatias (sprite stacking).

const TMP := "user://teste_visual_tmp"


func _png(path: String, w: int, h: int) -> void:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.8, 0.6, 0.3))
	img.save_png(path)


func before_each() -> void:
	var dir := ProjectSettings.globalize_path(TMP)
	DirAccess.make_dir_recursive_absolute(dir)
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(f))


func test_nomes_de_arquivo_sao_entendidos() -> void:
	var a := AssetFolder.parse_name("andar_anim8_fps12.png")
	assert_eq(a["kind"], AssetFolder.Kind.ANIMATION)
	assert_eq(a["frames"], 8)
	assert_eq(a["fps"], 12.0)
	var s := AssetFolder.parse_name("bau_stack16_topo.png")
	assert_eq(s["kind"], AssetFolder.Kind.STACK)
	assert_eq(s["slices"], 16)
	assert_true(s["top_first"])
	assert_eq(AssetFolder.parse_name("retrato_ophelia.png")["kind"], AssetFolder.Kind.PORTRAIT)
	assert_eq(AssetFolder.parse_name("tile_marmore.png")["kind"], AssetFolder.Kind.TILE)
	assert_eq(AssetFolder.parse_name("pilar.png")["kind"], AssetFolder.Kind.STATIC)


func test_fatias_lado_a_lado_e_em_coluna() -> void:
	var st := StackedSprite.new()
	st.texture = load("res://assets/stacks/relicario_stack14.png")  # 336x24, lado a lado
	st.slice_count = 14
	assert_false(st.is_vertical())
	assert_true(st.is_valid())
	assert_eq(st.slice_size(), Vector2(24, 24))
	assert_eq(st.slice_region(0), Rect2(0, 0, 24, 24))
	assert_eq(st.slice_region(13), Rect2(312, 0, 24, 24))
	st.top_first = true
	assert_eq(st.slice_region(0), Rect2(312, 0, 24, 24), "com top_first a fatia do chão é a última")
	st.slice_count = 5
	assert_false(st.is_valid(), "336 não divide por 5")
	var img := Image.create(10, 40, false, Image.FORMAT_RGBA8)
	st.texture = ImageTexture.create_from_image(img)
	st.slice_count = 4
	st.top_first = false
	assert_true(st.is_vertical())
	assert_eq(st.slice_region(2), Rect2(0, 20, 10, 10))
	st.free()


func test_sala_carrega_arquivos_da_pasta() -> void:
	var dir := ProjectSettings.globalize_path(TMP)
	_png(dir.path_join("parado.png"), 16, 16)
	_png(dir.path_join("andar_anim4.png"), 64, 16)
	_png(dir.path_join("bau_stack8.png"), 128, 16)
	_png(dir.path_join("retrato_teste.png"), 32, 40)
	_png(dir.path_join("tile_teste.png"), 64, 32)
	var sala = load("res://scenes/sala_testes/sala_testes_visuais.tscn").instantiate()
	sala.asset_dir = dir
	tree.root.add_child(sala)
	await physics_frames(2)
	assert_true(FileAccess.file_exists(dir.path_join(AssetFolder.README_NAME)), "LEIA-ME não criado")
	assert_eq(sala.user_assets.size(), 5)
	var items: Node = sala.get_node("Entities/SeusArquivos")
	assert_eq(items.find_children("*", "StackedSprite", false, false).size(), 1)
	assert_eq(items.find_children("*", "AnimatedSprite2D", false, false).size(), 1)
	assert_eq(items.find_children("*", "Sprite2D", false, false).size(), 1)
	var tiles: TileMapLayer = sala.get_node("TilesDoUsuario")
	assert_eq(tiles.get_used_cells().size(), 9)
	assert_eq(sala.portraits().size(), 3, "2 retratos do jogo + 1 da pasta")
	sala.show_next_portrait()
	assert_true(sala.dialogue_box.is_open(), "caixa de diálogo não abriu")
	sala.queue_free()
	await physics_frames(2)


func test_controles_de_toque_movem_o_personagem() -> void:
	var tc = load("res://scenes/ui/touch_controls.tscn").instantiate()
	tc.force_visible = true
	tree.root.add_child(tc)
	assert_true(Settings.touch_mode)
	tc.set_stick(Vector2(1, 0))
	assert_true(Input.is_action_pressed("move_right"), "analógico não apertou move_right")
	assert_false(Input.is_action_pressed("move_left"))
	tc.set_stick(Vector2(0.05, 0))
	assert_false(Input.is_action_pressed("move_right"), "zona morta não funcionou")
	assert_eq(tc.find_children("*", "TouchScreenButton", false, false).size(), 4)
	tc.queue_free()
	await physics_frames(1)
	Settings.touch_mode = false


func test_arrastar_png_copia_para_a_pasta() -> void:
	var dir := ProjectSettings.globalize_path(TMP)
	var src := ProjectSettings.globalize_path("user://arrastado_anim2.png")
	_png(src, 32, 16)
	assert_eq(AssetFolder.import_files(PackedStringArray([src, "/nao/existe.txt"]), dir), 1)
	assert_true(FileAccess.file_exists(dir.path_join("arrastado_anim2.png")))
