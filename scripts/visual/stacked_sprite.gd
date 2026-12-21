@tool
class_name StackedSprite
extends Node2D
## "Sprite stacking": desenha um objeto como uma pilha de fatias vistas de cima,
## para parecer 3D, girando de verdade e recebendo a luz dinâmica do Godot.
## É a técnica do programa SpriteStack e da skill sprite-stacking
## (github.com/danielwh2/sprite-stacking, licença MIT), cujos números seguimos:
## fatias giradas no centro simétrico, achatadas pela inclinação da câmera
## e erguidas 1 px por fatia, sempre com filtro "nearest".
##
## A imagem tem as fatias do chão para cima. Padrão: lado a lado, chão à esquerda
## (formato do SpriteStack, MagicaVoxel e da skill). Também aceita em coluna.

@export var texture: Texture2D:
	set(v):
		texture = v
		queue_redraw()
@export_range(1, 256) var slice_count := 1:
	set(v):
		slice_count = max(1, v)
		queue_redraw()
## Distância em pixels entre uma fatia e a próxima (1.0 = padrão).
@export_range(0.0, 4.0, 0.05) var slice_spacing := 1.0:
	set(v):
		slice_spacing = v
		queue_redraw()
## Achatamento vertical (inclinação da câmera). 0.5 casa com os tiles 2:1 do jogo;
## a skill recomenda 0.75 para câmera top-down inclinada.
@export_range(0.1, 1.0, 0.01) var squash := 0.5:
	set(v):
		squash = v
		queue_redraw()
## Ângulo atual do objeto (radianos).
@export var angle := 0.0:
	set(v):
		angle = v
		queue_redraw()
## Giro automático (radianos por segundo). 0 = parado.
@export var spin_speed := 0.0
## Escurece um pouco as fatias de baixo para dar leitura de altura.
@export_range(0.0, 0.5, 0.01) var height_shade := 0.12:
	set(v):
		height_shade = v
		queue_redraw()
## Sombra projetada no chão.
@export var ground_shadow := true:
	set(v):
		ground_shadow = v
		queue_redraw()
@export var shadow_color := Color(0.05, 0.05, 0.08, 0.35)
@export var shadow_offset := Vector2(0.4, 0.22)
## true = detecta sozinho se as fatias estão lado a lado ou em coluna.
@export var layout_auto := true
@export var vertical := false
## Se a primeira fatia da imagem é a de CIMA (alguns exportadores fazem assim).
@export var top_first := false


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(delta: float) -> void:
	if spin_speed != 0.0 and not Engine.is_editor_hint():
		angle = wrapf(angle + spin_speed * delta, 0.0, TAU)


func is_vertical() -> bool:
	if texture == null or not layout_auto:
		return vertical
	return texture.get_height() > texture.get_width()


## Confere se a imagem divide certinho pelo número de fatias.
func is_valid() -> bool:
	if texture == null:
		return false
	var side := texture.get_height() if is_vertical() else texture.get_width()
	return side % slice_count == 0


func slice_size() -> Vector2:
	if texture == null:
		return Vector2.ZERO
	if is_vertical():
		return Vector2(texture.get_width(), texture.get_height() / float(slice_count))
	return Vector2(texture.get_width() / float(slice_count), texture.get_height())


## Região da imagem da fatia z (0 = chão).
func slice_region(z: int) -> Rect2:
	var s := slice_size()
	var idx := (slice_count - 1 - z) if top_first else z
	if is_vertical():
		return Rect2(0, idx * s.y, s.x, s.y)
	return Rect2(idx * s.x, 0, s.x, s.y)


## Altura visual total da pilha (útil para posicionar rótulos).
func stack_height() -> float:
	return slice_count * slice_spacing + slice_size().y * squash


func _draw() -> void:
	if not is_valid():
		if texture:
			push_warning("StackedSprite: a imagem (%dx%d) não divide por %d fatias" % [texture.get_width(), texture.get_height(), slice_count])
		return
	var s := slice_size()
	# Centro simétrico (w-1)/2 evita "bambolear" ao girar.
	var rect := Rect2(-(s.x - 1.0) * 0.5, -(s.y - 1.0) * 0.5, s.x, s.y)
	var spin := Transform2D(angle, Vector2.ZERO)
	if ground_shadow:
		for z in slice_count:
			var lift := z * slice_spacing
			var off := Vector2(roundf(lift * shadow_offset.x), roundf(lift * shadow_offset.y * squash))
			draw_set_transform_matrix(Transform2D(Vector2(1, 0), Vector2(0, squash), off) * spin)
			draw_texture_rect_region(texture, rect, slice_region(z), shadow_color)
	for z in slice_count:
		var t := float(z) / float(max(1, slice_count - 1))
		var shade := 1.0 - height_shade * (1.0 - t)
		var lift := roundf(z * slice_spacing)
		draw_set_transform_matrix(Transform2D(Vector2(1, 0), Vector2(0, squash), Vector2(0, -lift)) * spin)
		draw_texture_rect_region(texture, rect, slice_region(z), Color(shade, shade, shade))
	draw_set_transform_matrix(Transform2D.IDENTITY)
