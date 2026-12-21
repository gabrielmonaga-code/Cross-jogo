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
