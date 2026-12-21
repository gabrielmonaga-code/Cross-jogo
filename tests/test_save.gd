extends TestCase

var _old_dir: String


func before_each() -> void:
	_old_dir = SaveSystem.save_dir
	SaveSystem.save_dir = "user://test_saves"
	SaveSystem.delete_save(9)
	GameState.reset()


func after_each() -> void:
	SaveSystem.delete_save(9)
	SaveSystem.save_dir = _old_dir
	GameState.reset()


func test_salvar_e_carregar_mantem_o_estado() -> void:
	GameState.player_position = Vector2(123, -45)
	GameState.has_player_position = true
	GameState.player_health = 37
	GameState.set_flag("cello_aceitou_treino")
	GameState.profile["name"] = "Teste"
	assert_true(SaveSystem.save_game(9), "save falhou")
	assert_true(SaveSystem.has_save(9))
	GameState.reset()
	assert_false(GameState.get_flag("cello_aceitou_treino"))
	assert_true(SaveSystem.load_game(9), "load falhou")
	assert_eq(GameState.player_position, Vector2(123, -45))
	assert_eq(GameState.player_health, 37)
	assert_true(GameState.get_flag("cello_aceitou_treino"))
	assert_eq(GameState.profile["name"], "Teste")


func test_carregar_sem_save_retorna_falso() -> void:
	assert_false(SaveSystem.load_game(9))


func test_save_corrompido_nao_quebra() -> void:
	DirAccess.make_dir_recursive_absolute(SaveSystem.save_dir)
	var f := FileAccess.open(SaveSystem.slot_path(9), FileAccess.WRITE)
	f.store_string("{isso não é json")
	f.close()
	assert_false(SaveSystem.load_game(9))
