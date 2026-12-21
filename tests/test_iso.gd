extends TestCase


func test_ida_e_volta_grade_tela() -> void:
	for x in range(-5, 6):
		for y in range(-5, 6):
			var cell := Vector2i(x, y)
			assert_eq(Iso.screen_to_grid(Iso.grid_to_screen(cell)), cell, "célula %s" % cell)


func test_bate_com_o_tilemap() -> void:
	var layer := TileMapLayer.new()
	layer.tile_set = load("res://scenes/levels/tileset_hebrom.tres")
	var origin := layer.map_to_local(Vector2i.ZERO)
	for cell in [Vector2i(3, 1), Vector2i(0, 7), Vector2i(5, 5)]:
		assert_eq(layer.map_to_local(cell) - origin, Iso.grid_to_screen(cell), "célula %s" % cell)
	layer.free()
