extends TestCase


func test_csv_tem_os_dois_idiomas_em_toda_linha() -> void:
	var f := FileAccess.open("res://localization/textos.csv", FileAccess.READ)
	var header := f.get_csv_line()
	assert_eq(Array(header), ["keys", "en", "pt_BR"])
	var line_no := 1
	while not f.eof_reached():
		var row := f.get_csv_line()
		line_no += 1
		if row.size() == 1 and row[0] == "":
			continue
		assert_eq(row.size(), 3, "linha %d" % line_no)
		for i in range(1, row.size()):
			assert_true(row[i].strip_edges() != "", "linha %d (%s) vazia em %s" % [line_no, row[0], header[i]])


func test_trocar_idioma_muda_o_texto() -> void:
	var old := Settings.locale
	Settings.set_locale("pt_BR", false)
	assert_eq(String(TranslationServer.translate("MENU_NEW_GAME")), "Novo jogo")
	Settings.set_locale("en", false)
	assert_eq(String(TranslationServer.translate("MENU_NEW_GAME")), "New game")
	Settings.set_locale(old, false)


func test_scripts_nao_usam_chave_inexistente() -> void:
	# Procura chaves MAIÚSCULAS entre aspas nas cenas e confere no CSV.
	var known := {}
	var f := FileAccess.open("res://localization/textos.csv", FileAccess.READ)
	while not f.eof_reached():
		var row := f.get_csv_line()
		known[row[0]] = true
	var re := RegEx.create_from_string("\"((?:MENU|PAUSE|HUD|DLG|NAME|VIS)_[A-Z0-9_]+)\"")
	for dir in ["res://scenes", "res://scripts", "res://data/dialogos"]:
		for path in _files(dir):
			if not (path.ends_with(".tscn") or path.ends_with(".gd") or path.ends_with(".json")):
				continue
			for m in re.search_all(FileAccess.get_file_as_string(path)):
				assert_true(known.has(m.get_string(1)), "%s usa chave desconhecida %s" % [path, m.get_string(1)])


func _files(dir: String) -> Array[String]:
	var out: Array[String] = []
	for f in DirAccess.get_files_at(dir):
		out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_files(dir.path_join(d)))
	return out
