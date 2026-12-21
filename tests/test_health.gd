extends TestCase


func _make(max_hp := 50, invuln := 0.0) -> HealthComponent:
	var h := HealthComponent.new()
	h.max_health = max_hp
	h.invulnerability_time = invuln
	tree.root.add_child(h)
	return h


func test_dano_reduz_vida() -> void:
	var h := _make()
	var applied := h.take_damage(DamageInfo.new(20))
	assert_eq(applied, 20)
	assert_eq(h.current_health, 30)
	h.free()


func test_morre_ao_zerar_e_nao_passa_de_zero() -> void:
	var h := _make(10)
	var died := [false]
	h.died.connect(func(): died[0] = true)
	assert_eq(h.take_damage(DamageInfo.new(25)), 10)
	assert_eq(h.current_health, 0)
	assert_true(died[0], "sinal died não disparou")
	assert_eq(h.take_damage(DamageInfo.new(5)), 0, "morto não leva dano")
	h.free()


func test_invencivel_nao_leva_dano() -> void:
	var h := _make()
	h.invulnerable = true
	assert_eq(h.take_damage(DamageInfo.new(10)), 0)
	assert_eq(h.current_health, 50)
	h.free()


func test_tempo_de_invencibilidade_apos_dano() -> void:
	var h := _make(50, 10.0)
	h.take_damage(DamageInfo.new(10))
	assert_eq(h.take_damage(DamageInfo.new(10)), 0, "segundo golpe imediato deveria ser ignorado")
	h.free()


func test_cura_nao_passa_do_maximo() -> void:
	var h := _make()
	h.take_damage(DamageInfo.new(10))
	h.heal(999)
	assert_eq(h.current_health, 50)
	h.free()
