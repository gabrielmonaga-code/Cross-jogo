extends Node2D
## Sala de testes visuais: mostra lado a lado tudo que compõe o visual do jogo
## (personagens, objetos, tiles, objetos em fatias, luz, sombra, paleta,
## retratos e efeitos) para avaliar a arte antes de usar no jogo.
##
## Arte nova: coloque PNGs na pasta "teste_visual" (ao lado do CROSS.exe,
## ou na pasta do projeto no editor) e aperte R. Veja AssetFolder para os nomes.

const PALETTE := [
	["Pergaminho", Color("e8dcc0")],
	["Verde-musgo", Color("4a5d3a")],
	["Bronze", Color("8c6a3f")],
	["Latão", Color("c9a552")],
	["Ouro velho", Color("cfa24a")],
	["Cobalto (vitral)", Color("2f4fa8")],
	["Vinho (inimigo)", Color("6e1e2a")],
	["Teoritmos", Color("3a6fd8")],
	["Vetignose", Color("e0c040")],
	["Hedonilatria", Color("c0283a")],
]

const LIGHT_COLORS := [
	["VIS_LIGHT_GLORY", Color(1.0, 0.82, 0.52)],
	["VIS_LIGHT_COBALT", Color(0.33, 0.47, 1.0)],
	["VIS_LIGHT_CORRUPTION", Color(0.85, 0.15, 0.2)],
	["VIS_LIGHT_WHITE", Color(1, 1, 1)],
]

const NIGHT := Color(0.16, 0.16, 0.24)
const DUSK := Color(0.55, 0.45, 0.5)
const DAY := Color(1, 1, 1)

const ROOM := 20  # tamanho da sala em tiles
const HERO_ANIMS := ["idle", "walk", "attack_1", "attack_2", "dodge", "hurt", "dead"]
## A cada quanto tempo (s) o protagonista da vitrine vira para a próxima direção.
const HERO_TURN_TIME := 1.4

@onready var floor_layer: TileMapLayer = $Piso
@onready var walls: TileMapLayer = $Entities/Paredes
@onready var entities: Node2D = $Entities
@onready var showcase: Node2D = $Entities/Vitrine
@onready var user_items: Node2D = $Entities/SeusArquivos
@onready var user_tiles: TileMapLayer = $TilesDoUsuario
@onready var darkness: CanvasModulate = $Escuridao
@onready var mouse_light: PointLight2D = $LuzDoMouse
@onready var camera: Camera2D = $Camera
@onready var status_label: Label = %Status
@onready var help_panel: Control = %Ajuda
@onready var palette_panel: Control = %Paleta
@onready var dialogue_box = $DialogueBox
@onready var fx_root: Node2D = $Efeitos
## Rótulos ficam numa camada própria para a escuridão não apagá-los.
@onready var labels_root: CanvasLayer = $Rotulos

var asset_dir := ""
var user_assets: Array[Dictionary] = []
var _ambient := 0
var _light_color := 0
var _flicker := true
var _spin := true
var _squash_idx := 0
var _portrait_idx := 0
var _stacks: Array[StackedSprite] = []
var _flash_target: Node2D
var _t := 0.0
var _hero_sprites: Array[AnimatedSprite2D] = []
var _hero_dir := 0


func _ready() -> void:
	get_tree().paused = false
	if asset_dir == "":
		asset_dir = AssetFolder.default_dir()
	AssetFolder.ensure_dir(asset_dir)
	_build_room()
	_build_showcase()
	_build_palette()
	reload_user_assets()
	_apply_ambient()
	_apply_light_color()
	_update_status()
	Events.language_changed.connect(func(_l): _update_status())
	if Settings.touch_mode:
		_build_touch_toolbar()
	# Arrastar PNGs para a janela do jogo (também funciona no navegador).
	get_window().files_dropped.connect(_on_files_dropped)


# ---------------------------------------------------------------- montagem

func cell_pos(x: float, y: float) -> Vector2:
	return Vector2((x - y) * 32.0, (x + y) * 16.0 + 16.0)


## Posição na vitrine: fileira (de cima para baixo) e coluna centralizada.
func slot(row: int, col: float, cols: int, spacing := 72.0) -> Vector2:
	return Vector2((col - (cols - 1) / 2.0) * spacing, 190.0 + row * 100.0)


func _build_room() -> void:
	for y in ROOM:
		for x in ROOM:
			var variant := 1 if (x + y) % 5 == 0 else 0
			floor_layer.set_cell(Vector2i(x, y), 0, Vector2i(variant, 0))
	for i in ROOM:
		walls.set_cell(Vector2i(i, 0), 1, Vector2i(0, 0))
		walls.set_cell(Vector2i(0, i), 1, Vector2i(0, 0))
		walls.set_cell(Vector2i(i, ROOM - 1), 1, Vector2i(1, 0))
		walls.set_cell(Vector2i(ROOM - 1, i), 1, Vector2i(1, 0))
	camera.position = Vector2(0, 340)


func _label(text: String, pos: Vector2, owner_node: Node, size := 8) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 3)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(110, 12)
	l.position = pos + Vector2(-55, 4)
	labels_root.add_child(l)
	# o rótulo some junto com o objeto (ao recarregar a pasta)
	owner_node.tree_exiting.connect(l.queue_free)
	return l


func _add(node: Node2D, pos: Vector2, label_key: String, parent: Node = showcase) -> Node2D:
	node.position = pos
	parent.add_child(node)
	if label_key != "":
		_label(label_key, pos, node)
	return node


func _build_showcase() -> void:
	# Fileira 1: todas as animações do protagonista, girando pelas 8 direções.
	var frames := SpriteSheet.build_directional(load("res://scenes/actors/player.gd").ANIMATIONS)
	for i in HERO_ANIMS.size():
		var spr := AnimatedSprite2D.new()
		spr.sprite_frames = frames
		spr.offset = Vector2(0, -22)  # pés no pixel (40, 62) do quadro 80x80
		spr.set_meta("anim", HERO_ANIMS[i])
		spr.play(HERO_ANIMS[i] + "_s")
		spr.animation_finished.connect(func(): spr.play())
		_hero_sprites.append(spr)
		_add(spr, slot(0, i, HERO_ANIMS.size(), 70.0), HERO_ANIMS[i])

	# Fileira 2: personagens e objetos desenhados.
	var corrompido := Sprite2D.new()
	corrompido.texture = load("res://assets/sprites/inimigos/corrompido.png")
	corrompido.offset = Vector2(0, -30)
	_add(corrompido, slot(1, 0, 7), "VIS_LABEL_ENEMY")
	var cello := Sprite2D.new()
	cello.texture = load("res://assets/sprites/npcs/cello.png")
	cello.offset = Vector2(0, -34)
	_add(cello, slot(1, 1, 7), "NAME_CELLO")
	_add(load("res://scenes/props/pilar_deco.tscn").instantiate(), slot(1, 2, 7), "VIS_LABEL_PILLAR")
	_add(load("res://scenes/props/braseiro.tscn").instantiate(), slot(1, 3, 7), "VIS_LABEL_BRAZIER")

	# Efeito: inimigo que pisca como se levasse golpe.
	var dummy := Sprite2D.new()
	dummy.texture = corrompido.texture
	dummy.offset = Vector2(0, -30)
	_flash_target = _add(dummy, slot(1, 4, 7), "VIS_LABEL_HIT_FLASH")
	var sparks := _make_particles(Color(1, 0.85, 0.45), 18, false)
	_add(sparks, slot(1, 5, 7) + Vector2(0, -16), "VIS_LABEL_GLORY_SPARKS")
	var smoke := _make_particles(Color(0.45, 0.08, 0.12, 0.8), 14, false, true)
	_add(smoke, slot(1, 6, 7) + Vector2(0, -8), "VIS_LABEL_CORRUPTION")

	# Fileira 3: objetos em fatias (sprite stacking).
	var stacks := [
		["res://assets/stacks/relicario_stack14.png", 14, "VIS_LABEL_STACK_RELIC"],
		["res://assets/stacks/coluna_stack40.png", 40, "VIS_LABEL_STACK_COLUMN"],
		["res://assets/stacks/lampiao_stack32.png", 32, "VIS_LABEL_STACK_LAMP"],
	]
	for i in stacks.size():
		var st := StackedSprite.new()
		st.texture = load(stacks[i][0])
		st.slice_count = stacks[i][1]
		st.spin_speed = 0.8
		st.light_mask = 1
		_stacks.append(st)
		_add(st, slot(2, i, stacks.size(), 110.0), stacks[i][2])


func _make_particles(color: Color, amount: int, one_shot: bool, rising := false) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = load("res://assets/luz/luz_suave.png")
	p.amount = amount
	p.one_shot = one_shot
	p.explosiveness = 0.9 if one_shot else 0.0
	p.lifetime = 0.9 if not rising else 1.6
	p.scale_amount_min = 0.03
	p.scale_amount_max = 0.07 if not rising else 0.16
	p.direction = Vector2(0, -1)
	p.spread = 70.0 if not rising else 25.0
	p.gravity = Vector2(0, 60) if not rising else Vector2(0, -12)
	p.initial_velocity_min = 30.0 if not rising else 6.0
	p.initial_velocity_max = 70.0 if not rising else 14.0
	p.color = color
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 1))
	ramp.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = ramp
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD if not rising else CanvasItemMaterial.BLEND_MODE_MIX
	p.material = mat
	p.emitting = true
	return p


func _build_palette() -> void:
	var grid: GridContainer = %PaletaGrade
	for entry in PALETTE:
		var sw := ColorRect.new()
		sw.custom_minimum_size = Vector2(16, 12)
		sw.color = entry[1]
		grid.add_child(sw)
		var l := Label.new()
		l.text = "%s  #%s" % [entry[0], entry[1].to_html(false)]
		l.add_theme_font_size_override("font_size", 9)
		grid.add_child(l)


# ------------------------------------------------------- arquivos do usuário

func reload_user_assets() -> void:
	for c in user_items.get_children():
		c.queue_free()
	user_tiles.clear()
	var tileset := TileSet.new()
	tileset.tile_shape = TileSet.TILE_SHAPE_ISOMETRIC
	tileset.tile_layout = TileSet.TILE_LAYOUT_DIAMOND_DOWN
	tileset.tile_size = Vector2i(64, 32)
	user_tiles.tile_set = tileset
	user_assets = AssetFolder.scan(asset_dir)
	_stacks = _stacks.filter(func(s): return is_instance_valid(s) and s.get_parent() == showcase)
	var col := 0
	var tile_col := 0
	for a in user_assets:
		var tex: Texture2D = a["texture"]
		var pos := slot(3, col % 6, 6, 80.0) + Vector2(0, (col / 6) * 80.0)
		match a["kind"]:
			AssetFolder.Kind.STATIC:
				var s := Sprite2D.new()
				s.texture = tex
				s.offset = Vector2(0, -tex.get_height() / 2.0)
				_add(s, pos, a["file"], user_items)
				col += 1
			AssetFolder.Kind.ANIMATION:
				var an := AnimatedSprite2D.new()
				an.sprite_frames = AssetFolder.strip_frames(tex, a["frames"], a["fps"])
				an.offset = Vector2(0, -tex.get_height() / 2.0)
				an.play()
				_add(an, pos, a["file"], user_items)
				col += 1
			AssetFolder.Kind.STACK:
				var st := StackedSprite.new()
				st.texture = tex
				st.slice_count = a["slices"]
				st.top_first = a["top_first"]
				st.spin_speed = 0.8 if _spin else 0.0
				st.squash = _current_squash()
				_stacks.append(st)
				_add(st, pos, a["file"], user_items)
				col += 1
			AssetFolder.Kind.TILE:
				var src := TileSetAtlasSource.new()
				src.texture = tex
				src.texture_region_size = Vector2i(tex.get_width(), tex.get_height())
				var id := tileset.add_source(src)
				src.create_tile(Vector2i.ZERO)
				for y in 3:
					for x in 3:
						user_tiles.set_cell(Vector2i(14 + x, 2 + y + tile_col * 4), id, Vector2i.ZERO)
				var tl := Node2D.new()
				user_items.add_child(tl)
				_label(a["file"], cell_pos(15, 3 + tile_col * 4) + Vector2(0, 20), tl)
				tile_col += 1
			AssetFolder.Kind.PORTRAIT:
				pass  # aparecem na caixa de diálogo (tecla T)
	_update_status()


func portraits() -> Array[Dictionary]:
	var list: Array[Dictionary] = [
		{"name": "NAME_CELLO", "texture": load("res://assets/retratos/cello.png")},
		{"name": "NAME_PAULO", "texture": load("res://assets/retratos/paulo.png")},
	]
	for a in user_assets:
		if a["kind"] == AssetFolder.Kind.PORTRAIT:
			list.append({"name": a["name"].trim_prefix("retrato_").trim_prefix("portrait_").capitalize(), "texture": a["texture"]})
	return list


func show_next_portrait() -> void:
	if dialogue_box.is_open():
		return
	var list := portraits()
	var p: Dictionary = list[_portrait_idx % list.size()]
	_portrait_idx += 1
	dialogue_box.open_data({
		"start": "a",
		"nodes": {"a": {"speaker": p["name"], "portrait_texture": p["texture"], "text": "VIS_PORTRAIT_SAMPLE", "next": null}},
	}, "sala_testes")


# --------------------------------------------------------------- controles

func _current_squash() -> float:
	return [0.5, 0.75, 1.0][_squash_idx]


func _apply_ambient() -> void:
	darkness.color = [NIGHT, DUSK, DAY][_ambient]


func _apply_light_color() -> void:
	mouse_light.color = LIGHT_COLORS[_light_color][1]


func _update_status() -> void:
	status_label.text = tr("VIS_STATUS") % [
		tr(["VIS_AMBIENT_NIGHT", "VIS_AMBIENT_DUSK", "VIS_AMBIENT_DAY"][_ambient]),
		tr(LIGHT_COLORS[_light_color][0]),
		tr("VIS_ON") if mouse_light.shadow_enabled else tr("VIS_OFF"),
		_current_squash(),
		user_assets.size(),
		asset_dir,
	]


func _process(delta: float) -> void:
	_t += delta
	mouse_light.global_position = get_global_mouse_position()
	if _flicker:
		mouse_light.energy = 1.1 + sin(_t * 7.0) * 0.05 + sin(_t * 19.0) * 0.03
	else:
		mouse_light.energy = 1.1
	var move := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	camera.position += move * 260.0 * delta / camera.zoom.x
	if fmod(_t, HERO_TURN_TIME) < delta:
		turn_hero()
	# Pisca de golpe a cada 1,2 s.
	if _flash_target and fmod(_t, 1.2) < delta:
		_flash_target.modulate = Color(3, 3, 3)
		create_tween().tween_property(_flash_target, "modulate", Color.WHITE, 0.15)


## Vira os protagonistas da vitrine para a próxima direção.
func turn_hero() -> void:
	_hero_dir = (_hero_dir + 1) % SpriteSheet.DIRECTIONS.size()
	for spr in _hero_sprites:
		spr.play("%s_%s" % [spr.get_meta("anim"), SpriteSheet.DIRECTIONS[_hero_dir]])


func _unhandled_input(event: InputEvent) -> void:
	if dialogue_box.is_open():
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			camera.zoom = (camera.zoom * 1.25).clamp(Vector2(0.5, 0.5), Vector2(4, 4))
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			camera.zoom = (camera.zoom / 1.25).clamp(Vector2(0.5, 0.5), Vector2(4, 4))
		elif event.button_index == MOUSE_BUTTON_LEFT:
			burst(get_global_mouse_position())
		return
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		get_tree().change_scene_to_file("res://scenes/menus/main_menu.tscn")
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if do_command(event.keycode):
		get_viewport().set_input_as_handled()


## Executa um comando da sala (as mesmas teclas da ajuda). Retorna se conhecia a tecla.
func do_command(keycode: Key) -> bool:
	match keycode:
		KEY_1:
			_ambient = (_ambient + 1) % 3
			_apply_ambient()
		KEY_2:
			_light_color = (_light_color + 1) % LIGHT_COLORS.size()
			_apply_light_color()
		KEY_3:
			mouse_light.shadow_enabled = not mouse_light.shadow_enabled
		KEY_4:
			_flicker = not _flicker
		KEY_5:
			_spin = not _spin
			for st in _stacks:
				if is_instance_valid(st):
					st.spin_speed = 0.8 if _spin else 0.0
		KEY_6:
			_squash_idx = (_squash_idx + 1) % 3
			for st in _stacks:
				if is_instance_valid(st):
					st.squash = _current_squash()
		KEY_R:
			reload_user_assets()
		KEY_T:
			show_next_portrait()
		KEY_P:
			palette_panel.visible = not palette_panel.visible
		KEY_H:
			help_panel.visible = not help_panel.visible
		_:
			return false
	_update_status()
	return true


func _on_files_dropped(files: PackedStringArray) -> void:
	if AssetFolder.import_files(files, asset_dir) > 0:
		reload_user_assets()


## Barra de botões para celular (substitui as teclas de número).
func _build_touch_toolbar() -> void:
	var bar := HFlowContainer.new()
	bar.position = Vector2(6, 6)
	bar.size = Vector2(440, 40)
	bar.add_theme_constant_override("h_separation", 3)
	bar.add_theme_constant_override("v_separation", 3)
	var commands := [
		[KEY_1, "VIS_TOUCH_AMBIENT"], [KEY_2, "VIS_TOUCH_LIGHT"], [KEY_3, "VIS_TOUCH_SHADOW"],
		[KEY_5, "VIS_TOUCH_SPIN"], [KEY_6, "VIS_TOUCH_TILT"], [KEY_T, "VIS_TOUCH_PORTRAIT"],
		[KEY_P, "VIS_TOUCH_PALETTE"], [KEY_H, "VIS_TOUCH_HELP"],
	]
	for c in commands:
		var b := Button.new()
		b.text = c[1]
		b.add_theme_font_size_override("font_size", 9)
		b.pressed.connect(do_command.bind(c[0]))
		bar.add_child(b)
	$UI.add_child(bar)
	help_panel.visible = false
	palette_panel.visible = false


## Explosão de faíscas de Glória onde o mouse clicar.
func burst(pos: Vector2) -> void:
	var p := _make_particles(Color(1, 0.85, 0.45), 24, true)
	p.position = pos
	fx_root.add_child(p)
	p.finished.connect(p.queue_free)
