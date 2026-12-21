class_name AssetFolder
extends RefCounted
## Lê os PNGs da pasta "teste_visual" para a sala de testes visuais.
## Os arquivos são lidos direto do disco, então dá para trocar a arte
## com o jogo exportado aberto (aperte R na sala para recarregar).
##
## Nomes reconhecidos (o resto do nome é livre):
##   qualquer_coisa.png           imagem parada
##   andar_anim8.png              animação: 8 quadros lado a lado
##   andar_anim8_fps12.png        mesma coisa, a 12 quadros por segundo
##   bau_stack16.png              objeto em fatias (sprite stacking) com 16 fatias
##   bau_stack16_topo.png         idem, mas a primeira fatia é a de cima
##   retrato_cello.png            retrato para a caixa de diálogo
##   tile_marmore.png             tile de chão (64x32) espalhado num pedaço do piso

enum Kind { STATIC, ANIMATION, STACK, PORTRAIT, TILE }

const README_NAME := "LEIA-ME.txt"
const README_TEXT := """Sala de testes visuais da CROSS

Coloque arquivos PNG nesta pasta e aperte R na sala para recarregar.
Como nomear:
  nome.png                 imagem parada
  nome_anim8.png           animação com 8 quadros lado a lado (fps padrão 10)
  nome_anim8_fps12.png     animação com 8 quadros a 12 quadros por segundo
  nome_stack16.png         objeto em fatias (SpriteStack/MagicaVoxel), 16 fatias, do chão para cima
  nome_stack16_topo.png    igual, mas a primeira fatia da imagem é a de cima
  retrato_nome.png         retrato da caixa de diálogo (aperte T)
  tile_nome.png            tile de chão isométrico 64x32
"""


## Pasta usada: ao lado do .exe no jogo exportado, ou res://teste_visual no editor.
static func default_dir() -> String:
	if OS.has_feature("web"):
		return "user://teste_visual"
	if OS.has_feature("editor"):
		return ProjectSettings.globalize_path("res://teste_visual")
	return OS.get_executable_path().get_base_dir().path_join("teste_visual")


static func ensure_dir(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var readme := dir.path_join(README_NAME)
	if not FileAccess.file_exists(readme):
		var f := FileAccess.open(readme, FileAccess.WRITE)
		if f:
			f.store_string(README_TEXT)


## Copia arquivos (por exemplo arrastados para a janela) para a pasta.
## Retorna quantos PNGs foram copiados.
static func import_files(paths: PackedStringArray, dir: String) -> int:
	ensure_dir(dir)
	var n := 0
	for p in paths:
		if p.get_extension().to_lower() == "png":
			if DirAccess.copy_absolute(p, dir.path_join(p.get_file())) == OK:
				n += 1
	return n


## Interpreta o nome do arquivo. Retorna {kind, name, frames, fps, slices, top_first}.
static func parse_name(file_name: String) -> Dictionary:
	var base := file_name.get_basename()
	var lower := base.to_lower()
	var info := {"kind": Kind.STATIC, "name": base, "frames": 1, "fps": 10.0, "slices": 1, "top_first": false}
	var re_fps := RegEx.create_from_string("_fps(\\d+)")
	var m := re_fps.search(lower)
	if m:
		info["fps"] = float(m.get_string(1))
	m = RegEx.create_from_string("_anim(\\d+)").search(lower)
	if m:
		info["kind"] = Kind.ANIMATION
		info["frames"] = max(1, int(m.get_string(1)))
	m = RegEx.create_from_string("_stack(\\d+)").search(lower)
	if m:
		info["kind"] = Kind.STACK
		info["slices"] = max(1, int(m.get_string(1)))
		info["top_first"] = lower.contains("_topo") or lower.contains("_top")
	if lower.begins_with("retrato_") or lower.begins_with("portrait_"):
		info["kind"] = Kind.PORTRAIT
	elif lower.begins_with("tile_"):
		info["kind"] = Kind.TILE
	return info


## Lista os PNGs da pasta, já interpretados e com a textura carregada.
static func scan(dir: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not DirAccess.dir_exists_absolute(dir):
		return out
	var files := DirAccess.get_files_at(dir)
	files.sort()
	for f in files:
		if f.get_extension().to_lower() != "png":
			continue
		var img := Image.load_from_file(dir.path_join(f))
		if img == null or img.is_empty():
			push_warning("Não consegui ler %s" % f)
			continue
		var info := parse_name(f)
		info["file"] = f
		info["texture"] = ImageTexture.create_from_image(img)
		out.append(info)
	return out


## SpriteFrames para uma tira horizontal de quadros.
static func strip_frames(tex: Texture2D, frames: int, fps: float) -> SpriteFrames:
	var sf := SpriteFrames.new()
	sf.set_animation_speed(&"default", fps)
	sf.set_animation_loop(&"default", true)
	var w := tex.get_width() / frames
	for i in frames:
		var a := AtlasTexture.new()
		a.atlas = tex
		a.region = Rect2(i * w, 0, w, tex.get_height())
		sf.add_frame(&"default", a)
	return sf
