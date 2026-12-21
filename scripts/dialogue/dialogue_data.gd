class_name DialogueData
extends RefCounted
## Carrega e valida diálogos escritos em JSON (data/dialogos/*.json).
##
## Formato:
## {
##   "id": "cello_intro",
##   "start": "inicio",
##   "nodes": {
##     "inicio": {"speaker": "NAME_CELLO", "portrait": "res://...png",
##                "text": "CHAVE_DO_TEXTO", "next": "outro_no"},
##     "escolha": {"speaker": ..., "text": ...,
##                 "choices": [{"text": "CHAVE", "next": "no", "set_flags": {"flag": true},
##                              "requires_flag": "opcional"}]}
##   }
## }
## "next": null encerra o diálogo. Os textos são CHAVES do arquivo
## localization/textos.csv, para funcionar em português e inglês.

const DIALOGUE_DIR := "res://data/dialogos"


static func path_for(dialogue_id: String) -> String:
	return "%s/%s.json" % [DIALOGUE_DIR, dialogue_id]


static func load_dialogue(dialogue_id: String) -> Dictionary:
	var path := path_for(dialogue_id)
	if not FileAccess.file_exists(path):
		push_error("Diálogo não encontrado: %s" % path)
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(data) != TYPE_DICTIONARY:
		push_error("Diálogo com JSON inválido: %s" % path)
		return {}
	return data


static func list_dialogue_ids() -> Array[String]:
	var ids: Array[String] = []
	for f in DirAccess.get_files_at(DIALOGUE_DIR):
		if f.ends_with(".json"):
			ids.append(f.get_basename())
	return ids


## Retorna a lista de problemas encontrados (vazia = tudo certo).
static func validate(data: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	if not data.has("nodes") or typeof(data["nodes"]) != TYPE_DICTIONARY:
		errors.append("sem 'nodes'")
		return errors
	var nodes: Dictionary = data["nodes"]
	if not nodes.has(data.get("start", "")):
		errors.append("'start' aponta para nó inexistente: %s" % data.get("start"))
	for node_id in nodes:
		var node: Dictionary = nodes[node_id]
		if not node.has("text"):
			errors.append("nó %s sem 'text'" % node_id)
		var portrait: String = node.get("portrait", "")
		if portrait != "" and not ResourceLoader.exists(portrait):
			errors.append("nó %s: retrato não existe: %s" % [node_id, portrait])
		var targets: Array = []
		if node.has("choices"):
			for c in node["choices"]:
				if not c.has("text"):
					errors.append("nó %s: escolha sem 'text'" % node_id)
				targets.append(c.get("next"))
		else:
			targets.append(node.get("next"))
		for t in targets:
			if t != null and not nodes.has(t):
				errors.append("nó %s aponta para nó inexistente: %s" % [node_id, t])
	return errors


## Todas as chaves de tradução usadas pelo diálogo.
static func text_keys(data: Dictionary) -> Array[String]:
	var keys: Array[String] = []
	for node_id in data.get("nodes", {}):
		var node: Dictionary = data["nodes"][node_id]
		for k in ["speaker", "text"]:
			if node.get(k, "") != "":
				keys.append(node[k])
		for c in node.get("choices", []):
			keys.append(c["text"])
	return keys
