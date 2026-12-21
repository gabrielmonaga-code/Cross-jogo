extends SceneTree
## Gera o TileSet isométrico e o mapa de teste a partir do desenho em texto abaixo.
## Depois de gerado, o mapa pode ser editado à mão no editor do Godot normalmente.
##
## Rodar (na pasta do projeto):
##   godot --headless -s res://tools/gerar_nivel_teste.gd
##
## Legenda do mapa:
##   #  parede alta          _  mureta (borda da frente)
##   .  piso                 p  pilar art déco
##   b  braseiro             v  luz azul de vitral
##   E  inimigo Corrompido   C  Cello (NPC)
##   S  onde o jogador nasce

const TILESET_PATH := "res://scenes/levels/tileset_hebrom.tres"
const LEVEL_PATH := "res://scenes/levels/hebrom_salao_teste.tscn"

const MAP := [
	"####################",
	"#b.......v........b_",
	"#..p...p....p...p.._",
	"#.................._",
	"#.......E....E....._",
	"#..p...p....p...p.._",
	"#.........v........_",
	"#..........E....E.._",
	"#..p...p....p...p.._",
	"#.................._",
	"#.....C............_",
	"#..p..S.p...vp...p._",
	"#b................b_",
	"____________________",
]

const FLOOR_SOURCE := 0
const WALL_SOURCE := 1
const WALL_TILE := Vector2i(0, 0)
const RAIL_TILE := Vector2i(1, 0)

var PILLAR: PackedScene
var BRAZIER: PackedScene
var ENEMY: PackedScene
var CELLO: PackedScene


func _initialize() -> void:
	PILLAR = load("res://scenes/props/pilar_deco.tscn")
	BRAZIER = load("res://scenes/props/braseiro.tscn")
	ENEMY = load("res://scenes/actors/enemy_corrompido.tscn")
	CELLO = load("res://scenes/actors/npc_cello.tscn")
	var tileset := build_tileset()
	var err := ResourceSaver.save(tileset, TILESET_PATH)
	assert(err == OK)
	tileset = load(TILESET_PATH)
	var level := build_level(tileset)
	var packed := PackedScene.new()
	err = packed.pack(level)
	assert(err == OK)
	err = ResourceSaver.save(packed, LEVEL_PATH)
	print("Nível salvo em %s (erro=%d)" % [LEVEL_PATH, err])
	level.free()
	quit(0 if err == OK else 1)


func diamond() -> PackedVector2Array:
	return PackedVector2Array([Vector2(-32, 0), Vector2(0, -16), Vector2(32, 0), Vector2(0, 16)])


func build_tileset() -> TileSet:
	var ts := TileSet.new()
	ts.tile_shape = TileSet.TILE_SHAPE_ISOMETRIC
	ts.tile_layout = TileSet.TILE_LAYOUT_DIAMOND_DOWN
	ts.tile_size = Vector2i(64, 32)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, 1)
	ts.set_physics_layer_collision_mask(0, 0)
	ts.add_occlusion_layer()
	ts.set_occlusion_layer_light_mask(0, 1)

	var floor_src := TileSetAtlasSource.new()
	floor_src.texture = load("res://assets/tiles/piso_marmore.png")
	floor_src.texture_region_size = Vector2i(64, 32)
	ts.add_source(floor_src, FLOOR_SOURCE)
	for i in 3:
		floor_src.create_tile(Vector2i(i, 0))

	var wall_src := TileSetAtlasSource.new()
	wall_src.texture = load("res://assets/tiles/bloco_parede.png")
	wall_src.texture_region_size = Vector2i(64, 64)
	ts.add_source(wall_src, WALL_SOURCE)
	for tile in [WALL_TILE, RAIL_TILE]:
		wall_src.create_tile(tile)
		var td := wall_src.get_tile_data(tile, 0)
		td.texture_origin = Vector2i(0, 16)
		td.add_collision_polygon(0)
		td.set_collision_polygon_points(0, 0, diamond())
		if tile == WALL_TILE:
			var occ := OccluderPolygon2D.new()
			occ.polygon = diamond()
			td.set_occluder(0, occ)
	return ts


func own(node: Node, owner_node: Node) -> void:
	node.owner = owner_node


func build_level(tileset: TileSet) -> Level:
	var root := Level.new()
	root.name = "HebromSalaoTeste"
	root.level_id = "hebrom_salao_teste"
	root.level_id = "hebrom_salao_teste"

	var dark := CanvasModulate.new()
	dark.name = "Escuridao"
	dark.color = Color(0.16, 0.16, 0.24)
	root.add_child(dark)
	own(dark, root)

	var floor := TileMapLayer.new()
	floor.name = "Piso"
	floor.tile_set = tileset
	floor.z_index = -10
	root.add_child(floor)
	own(floor, root)

	var entities := Node2D.new()
	entities.name = "Entities"
	entities.y_sort_enabled = true
	root.add_child(entities)
	own(entities, root)

	var walls := TileMapLayer.new()
	walls.name = "Paredes"
	walls.tile_set = tileset
	walls.y_sort_enabled = true
	walls.light_mask = 2
	entities.add_child(walls)
	own(walls, root)

	var lights := Node2D.new()
	lights.name = "Luzes"
	root.add_child(lights)
	own(lights, root)

	var counters := {}
	for y in MAP.size():
		var row: String = MAP[y]
		for x in row.length():
			var ch := row[x]
			var cell := Vector2i(x, y)
			if ch == "#":
				walls.set_cell(cell, WALL_SOURCE, WALL_TILE)
				continue
			if ch == "_":
				floor.set_cell(cell, FLOOR_SOURCE, Vector2i(0, 0))
				walls.set_cell(cell, WALL_SOURCE, RAIL_TILE)
				continue
			if ch == " ":
				continue
			var variant := 1 if (x + y) % 5 == 0 else (2 if (x * 3 + y) % 7 == 0 else 0)
			floor.set_cell(cell, FLOOR_SOURCE, Vector2i(variant, 0))
			var pos := floor.map_to_local(cell)
			match ch:
				"p":
					_place(PILLAR, "Pilar", pos, entities, root, counters)
				"b":
					_place(BRAZIER, "Braseiro", pos, entities, root, counters)
				"E":
					_place(ENEMY, "Corrompido", pos, entities, root, counters)
				"C":
					_place(CELLO, "Cello", pos, entities, root, counters)
				"S":
					var spawn := Marker2D.new()
					spawn.name = "PlayerSpawn"
					spawn.position = pos
					entities.add_child(spawn)
					own(spawn, root)
				"v":
					var light := PointLight2D.new()
					light.name = "Vitral%d" % lights.get_child_count()
					light.texture = load("res://assets/luz/luz_suave.png")
					light.texture_scale = 0.9
					light.color = Color(0.33, 0.47, 1.0)
					light.energy = 0.8
					light.range_item_cull_mask = 3
					light.height = 40.0  # luz "acima" do chão, para os mapas de normal
					light.position = pos
					lights.add_child(light)
					own(light, root)
	return root


func _place(scene: PackedScene, base_name: String, pos: Vector2, parent: Node, root: Node, counters: Dictionary) -> void:
	counters[base_name] = counters.get(base_name, 0) + 1
	var inst := scene.instantiate()
	inst.name = "%s%d" % [base_name, counters[base_name]]
	inst.position = pos
	parent.add_child(inst)
	own(inst, root)
