extends Node
## Salva e carrega a partida em JSON (fácil de ler e depurar).
## Arquivos em user://saves/. No Windows: %APPDATA%/Godot/app_userdata/CROSS/saves

const SAVE_VERSION := 1

var save_dir := "user://saves"


func slot_path(slot: int) -> String:
	return "%s/slot_%d.json" % [save_dir, slot]


func has_save(slot := 1) -> bool:
	return FileAccess.file_exists(slot_path(slot))


func save_game(slot := 1) -> bool:
	DirAccess.make_dir_recursive_absolute(save_dir)
	var payload := {
		"version": SAVE_VERSION,
		"saved_at": Time.get_datetime_string_from_system(),
		"state": GameState.to_dict(),
	}
	var file := FileAccess.open(slot_path(slot), FileAccess.WRITE)
	if file == null:
		push_error("Não consegui salvar: %s" % error_string(FileAccess.get_open_error()))
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	return true


func load_game(slot := 1) -> bool:
	if not has_save(slot):
		return false
	var text := FileAccess.get_file_as_string(slot_path(slot))
	var data: Variant = JSON.parse_string(text)
	if typeof(data) != TYPE_DICTIONARY or not data.has("state"):
		push_error("Save corrompido: %s" % slot_path(slot))
		return false
	data = migrate(data)
	GameState.from_dict(data["state"])
	return true


func delete_save(slot := 1) -> void:
	if has_save(slot):
		DirAccess.remove_absolute(slot_path(slot))


## Converte saves de versões antigas quando o formato mudar.
func migrate(data: Dictionary) -> Dictionary:
	return data
