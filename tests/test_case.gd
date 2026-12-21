class_name TestCase
extends RefCounted
## Base dos testes. Cada método que começa com "test_" é um teste.
## Métodos podem usar "await" (o executor espera).

var tree: SceneTree
var failures: Array[String] = []
var _current := ""


func before_each() -> void:
	pass


func after_each() -> void:
	pass


func fail(msg: String) -> void:
	failures.append("%s: %s" % [_current, msg])


func assert_true(cond: bool, msg := "esperava verdadeiro") -> void:
	if not cond:
		fail(msg)


func assert_false(cond: bool, msg := "esperava falso") -> void:
	if cond:
		fail(msg)


func assert_eq(actual: Variant, expected: Variant, msg := "") -> void:
	if typeof(actual) != typeof(expected) or actual != expected:
		fail("%s esperado <%s>, veio <%s>" % [msg, str(expected), str(actual)])


func assert_lt(a: Variant, b: Variant, msg := "") -> void:
	if not (a < b):
		fail("%s esperava %s < %s" % [msg, str(a), str(b)])


## Espera N frames de física (para colisões e movimento acontecerem).
func physics_frames(n: int) -> void:
	for i in n:
		await tree.physics_frame
