extends TestCase

const REQUIRED := ["move_up", "move_down", "move_left", "move_right", "attack", "dodge", "interact", "pause", "quick_save", "quick_load"]


func test_acoes_de_controle_existem() -> void:
	for action in REQUIRED:
		assert_true(InputMap.has_action(action), "falta ação %s" % action)
		if InputMap.has_action(action):
			assert_true(InputMap.action_get_events(action).size() >= 1, "ação %s sem tecla" % action)


func test_ataque_tem_mouse_e_teclado() -> void:
	var has_mouse := false
	var has_key := false
	for e in InputMap.action_get_events("attack"):
		has_mouse = has_mouse or e is InputEventMouseButton
		has_key = has_key or e is InputEventKey
	assert_true(has_mouse and has_key)
