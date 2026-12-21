extends Node
## Barramento de eventos global. Sistemas diferentes conversam por aqui
## sem precisar se conhecer diretamente.

signal player_health_changed(current: int, maximum: int)
signal player_died
signal enemy_died(enemy: Node)
signal dialogue_requested(dialogue_id: String)
signal dialogue_started(dialogue_id: String)
signal dialogue_finished(dialogue_id: String)
signal notification_requested(text_key: String)
signal language_changed(locale: String)
