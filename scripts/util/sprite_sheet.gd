class_name SpriteSheet
extends RefCounted
## Monta SpriteFrames a partir de folhas de sprite em tira horizontal.
## Para trocar a arte, basta trocar os PNGs ou os números da tabela.


## config: { "nome_animacao": {"path": String, "frames": int, "fps": float, "loop": bool} }
static func build(config: Dictionary, frame_size := Vector2i(128, 128)) -> SpriteFrames:
	var frames := SpriteFrames.new()
	if frames.has_animation(&"default"):
		frames.remove_animation(&"default")
	for anim_name in config:
		var c: Dictionary = config[anim_name]
		var tex: Texture2D = load(c["path"])
		frames.add_animation(anim_name)
		frames.set_animation_speed(anim_name, c.get("fps", 10.0))
		frames.set_animation_loop(anim_name, c.get("loop", true))
		var count: int = c.get("frames", tex.get_width() / frame_size.x)
		for i in count:
			var atlas := AtlasTexture.new()
			atlas.atlas = tex
			atlas.region = Rect2(i * frame_size.x, 0, frame_size.x, frame_size.y)
			frames.add_frame(anim_name, atlas)
	return frames


## Direções das folhas de 8 direções, na ordem das linhas (de cima para baixo).
const DIRECTIONS := ["s", "se", "e", "ne", "n", "nw", "w", "sw"]


## Monta SpriteFrames a partir de folhas com uma linha por direção
## (ordem de DIRECTIONS). Cada animação vira "nome_direcao", ex.: "walk_ne".
## Se existir "<arquivo>_n.png" ao lado, ele vira o mapa de normal (luz 2D).
## config: { "nome": {"path": String, "frames": int, "fps": float, "loop": bool} }
static func build_directional(config: Dictionary, frame_size := Vector2i(80, 80)) -> SpriteFrames:
	var frames := SpriteFrames.new()
	if frames.has_animation(&"default"):
		frames.remove_animation(&"default")
	for anim_name in config:
		var c: Dictionary = config[anim_name]
		var path: String = c["path"]
		var tex := CanvasTexture.new()
		tex.diffuse_texture = load(path)
		var normal_path := path.get_basename() + "_n.png"
		if ResourceLoader.exists(normal_path):
			tex.normal_texture = load(normal_path)
		var count: int = c.get("frames", tex.diffuse_texture.get_width() / frame_size.x)
		for row in DIRECTIONS.size():
			var name: String = "%s_%s" % [anim_name, DIRECTIONS[row]]
			frames.add_animation(name)
			frames.set_animation_speed(name, c.get("fps", 10.0))
			frames.set_animation_loop(name, c.get("loop", true))
			for i in count:
				var atlas := AtlasTexture.new()
				atlas.atlas = tex
				atlas.region = Rect2(i * frame_size.x, row * frame_size.y, frame_size.x, frame_size.y)
				frames.add_frame(name, atlas)
	return frames


## Direção da folha (s, se, e, ...) para um vetor de mira na tela.
## A tela é "achatada" na vertical pela câmera; desfaz isso antes de escolher.
static func direction_for(screen_dir: Vector2) -> String:
	if screen_dir.length_squared() < 0.0001:
		return "s"
	var ground := Iso.screen_to_ground(screen_dir)
	# ângulo com 0 = leste, crescendo no sentido horário na tela (y para baixo)
	var sector := wrapi(roundi(ground.angle() / (PI / 4.0)), 0, 8)
	return ["e", "se", "s", "sw", "w", "nw", "n", "ne"][sector]
