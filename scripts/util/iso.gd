class_name Iso
extends RefCounted
## Utilidades de projeção isométrica (tiles 64x32, proporção 2:1).

const TILE_SIZE := Vector2(64, 32)


## Converte uma direção da tela para a direção "do chão" (útil para mirar).
static func screen_to_ground(v: Vector2) -> Vector2:
	return Vector2(v.x, v.y * 2.0)


## Coordenada de grade -> posição na tela (centro do tile).
static func grid_to_screen(cell: Vector2i) -> Vector2:
	return Vector2((cell.x - cell.y) * TILE_SIZE.x * 0.5, (cell.x + cell.y) * TILE_SIZE.y * 0.5)


## Posição na tela -> coordenada de grade.
static func screen_to_grid(pos: Vector2) -> Vector2i:
	var gx := (pos.x / (TILE_SIZE.x * 0.5) + pos.y / (TILE_SIZE.y * 0.5)) * 0.5
	var gy := (pos.y / (TILE_SIZE.y * 0.5) - pos.x / (TILE_SIZE.x * 0.5)) * 0.5
	return Vector2i(roundi(gx), roundi(gy))
