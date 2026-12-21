extends TestCase


func _locales_messages(key: String) -> Dictionary:
	var result := {}
	for path in ProjectSettings.get_setting("internationalization/locale/translations"):
		var t: Translation = load(path)
		result[t.locale] = t.get_message(key)
	return result


func test_todos_os_dialogos_sao_validos() -> void:
	var ids := DialogueData.list_dialogue_ids()
	assert_true(ids.size() >= 1, "nenhum diálogo encontrado")
	for id in ids:
		var data := DialogueData.load_dialogue(id)
		assert_false(data.is_empty(), "%s não carregou" % id)
		for err in DialogueData.validate(data):
			fail("%s: %s" % [id, err])


func test_textos_dos_dialogos_existem_nos_dois_idiomas() -> void:
	for id in DialogueData.list_dialogue_ids():
		for key in DialogueData.text_keys(DialogueData.load_dialogue(id)):
			var msgs := _locales_messages(key)
			for loc in ["en", "pt_BR"]:
				assert_true(String(msgs.get(loc, "")) != "", "%s: chave %s sem texto em %s" % [id, key, loc])


func test_runner_segue_escolhas_e_liga_flags() -> void:
	GameState.reset()
	var runner := DialogueRunner.new(GameState)
	var done := [false]
	runner.finished.connect(func(): done[0] = true)
	runner.start(DialogueData.load_dialogue("cello_intro"))
	assert_eq(runner.current_id, "inicio")
	runner.advance()
	runner.advance()
	assert_eq(runner.current_id, "pergunta")
	assert_eq(runner.available_choices().size(), 2)
	runner.advance()  # sem escolher não avança
	assert_eq(runner.current_id, "pergunta")
	runner.advance(1)
	assert_eq(runner.current_id, "o_que_sao")
	runner.advance()
	runner.advance(0)
	assert_true(GameState.get_flag("cello_aceitou_treino"), "flag não ligada")
	runner.advance()
	assert_true(done[0], "diálogo não terminou")
	assert_false(runner.is_running())
	GameState.reset()


func test_escolha_com_requisito_some_sem_a_flag() -> void:
	GameState.reset()
	var data := {
		"start": "a",
		"nodes": {"a": {"text": "X", "choices": [
			{"text": "X", "next": null},
			{"text": "X", "next": null, "requires_flag": "segredo"},
		]}},
	}
	var runner := DialogueRunner.new(GameState)
	runner.start(data)
	assert_eq(runner.available_choices().size(), 1)
	GameState.set_flag("segredo")
	assert_eq(runner.available_choices().size(), 2)
	GameState.reset()


func test_validador_acha_erros() -> void:
	var bad := {"start": "x", "nodes": {"a": {"text": "T", "next": "nao_existe"}}}
	assert_eq(DialogueData.validate(bad).size(), 2)
