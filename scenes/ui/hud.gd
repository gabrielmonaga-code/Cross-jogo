extends CanvasLayer
## Interface durante o jogo: vida, dicas de controle e avisos.

@onready var health_bar: ProgressBar = %HealthBar
@onready var toast: Label = %Toast
@onready var center_message: Label = %CenterMessage

var _toast_tween: Tween


func _ready() -> void:
	Events.player_health_changed.connect(_on_health)
	Events.notification_requested.connect(show_toast)
	toast.modulate.a = 0.0
	center_message.visible = false
	_use_touch_hint.call_deferred()


func _use_touch_hint() -> void:
	if Settings.touch_mode:
		$Controls.text = "HUD_CONTROLS_TOUCH"


func _on_health(current: int, maximum: int) -> void:
	health_bar.max_value = maximum
	health_bar.value = current


func show_toast(text_key: String) -> void:
	toast.text = text_key
	toast.modulate.a = 1.0
	if _toast_tween:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(1.4)
	_toast_tween.tween_property(toast, "modulate:a", 0.0, 0.5)


func show_center_message(text_key: String) -> void:
	center_message.text = text_key
	center_message.visible = true
