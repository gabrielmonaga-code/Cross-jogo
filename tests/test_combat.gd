extends TestCase
## Testes de combate com física de verdade (jogador e inimigo na mesma cena).

var arena: Node2D
var player: Player
var enemy: Enemy


func before_each() -> void:
	GameState.reset()
	arena = Node2D.new()
	tree.root.add_child(arena)
	player = load("res://scenes/actors/player.tscn").instantiate()
	enemy = load("res://scenes/actors/enemy_corrompido.tscn").instantiate()
	arena.add_child(player)
	arena.add_child(enemy)
	player.global_position = Vector2(0, 0)
	enemy.global_position = Vector2(26, 0)
	await physics_frames(2)


func after_each() -> void:
	arena.queue_free()
	await physics_frames(1)


func test_ataque_do_jogador_acerta_o_inimigo() -> void:
	player.aim_direction = Vector2.RIGHT
	enemy.set_physics_process(false)  # inimigo parado
	var before := enemy.health.current_health
	player.attack_pivot.rotation = 0.0
	player.hitbox.activate()
	await physics_frames(3)
	player.hitbox.deactivate()
	assert_eq(enemy.health.current_health, before - player.hitbox.damage)


func test_golpe_acerta_uma_vez_por_ativacao() -> void:
	enemy.set_physics_process(false)
	enemy.health.invulnerability_time = 0.0
	var before := enemy.health.current_health
	player.attack_pivot.rotation = 0.0
	player.hitbox.activate()
	await physics_frames(8)
	player.hitbox.deactivate()
	assert_eq(before - enemy.health.current_health, player.hitbox.damage)


func test_inimigo_ataca_quem_esta_perto() -> void:
	var before := player.health.current_health
	player.set_physics_process(false)
	await physics_frames(70)  # ~1,1 s: aviso + golpe
	assert_lt(player.health.current_health, before, "jogador deveria ter levado dano")


func test_esquiva_deixa_invencivel() -> void:
	player.controls_enabled = true
	assert_true(player.try_dodge())
	assert_true(player.health.invulnerable)
	assert_eq(player.health.take_damage(DamageInfo.new(10)), 0)
	await physics_frames(20)
	assert_false(player.health.invulnerable, "invencibilidade não acabou")


func test_inimigo_morre_e_avisa() -> void:
	var died := [false]
	var cb := func(_e): died[0] = true
	Events.enemy_died.connect(cb)
	enemy.health.take_damage(DamageInfo.new(999))
	assert_true(died[0])
	assert_eq(enemy.state, Enemy.State.DEAD)
	Events.enemy_died.disconnect(cb)
