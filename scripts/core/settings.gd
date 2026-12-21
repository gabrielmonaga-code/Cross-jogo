extends Node
## Preferências do jogador (idioma, por enquanto). Ficam em user://settings.cfg,
## separadas do save do jogo.

const SUPPORTED_LOCALES: Array[String] = ["pt_BR", "en"]
const LOCALE_NAMES := {"pt_BR": "Português", "en": "English"}

var settings_path := "user://settings.cfg"
var locale: String = "pt_BR"
## Verdadeiro quando os controles de toque estão na tela (celular/tablet).
var touch_mode := false


func _ready() -> void:
	load_settings()


func default_locale() -> String:
	return "pt_BR" if OS.get_locale_language() == "pt" else "en"


func set_locale(new_locale: String, persist := true) -> void:
	if new_locale not in SUPPORTED_LOCALES:
		push_warning("Idioma não suportado: %s" % new_locale)
		return
	locale = new_locale
	TranslationServer.set_locale(locale)
	if persist:
		save_settings()
	Events.language_changed.emit(locale)


func cycle_locale() -> void:
	var i := SUPPORTED_LOCALES.find(locale)
	set_locale(SUPPORTED_LOCALES[(i + 1) % SUPPORTED_LOCALES.size()])


func load_settings() -> void:
	var cfg := ConfigFile.new()
	var chosen := default_locale()
	if cfg.load(settings_path) == OK:
		chosen = cfg.get_value("geral", "idioma", chosen)
	set_locale(chosen, false)


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("geral", "idioma", locale)
	cfg.save(settings_path)
