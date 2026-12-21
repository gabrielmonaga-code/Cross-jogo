extends PointLight2D
## Faz a luz "respirar" levemente, como chama de lanterna.

@export var base_energy := 1.0
@export var amount := 0.08
@export var speed := 7.0

var _t := randf() * 10.0


func _process(delta: float) -> void:
	_t += delta * speed
	energy = base_energy + sin(_t) * amount * 0.6 + sin(_t * 2.7) * amount * 0.4
