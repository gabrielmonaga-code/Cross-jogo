extends SceneTree
## Executor de testes. Na pasta do projeto:
##   godot --headless -s res://tests/run_tests.gd
## Sai com código 1 se algum teste falhar (o GitHub usa isso).

const TEST_DIR := "res://tests"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var total := 0
	var failed: Array[String] = []
	var files := DirAccess.get_files_at(TEST_DIR)
	files.sort()
	for f in files:
		if not (f.begins_with("test_") and f.ends_with(".gd")) or f == "test_case.gd":
			continue
		var script: GDScript = load("%s/%s" % [TEST_DIR, f])
		var methods: Array[String] = []
		for m in script.get_script_method_list():
			if m.name.begins_with("test_") and m.name not in methods:
				methods.append(m.name)
		print("● %s (%d)" % [f, methods.size()])
		for m in methods:
			var tc: TestCase = script.new()
			tc.tree = self
			tc._current = "%s › %s" % [f.get_basename(), m]
			await tc.before_each()
			await tc.call(m)
			await tc.after_each()
			total += 1
			if tc.failures.is_empty():
				print("   ✓ ", m)
			else:
				print("   ✗ ", m)
				for msg in tc.failures:
					print("       ", msg)
				failed.append_array(tc.failures)
	print("")
	print("%d testes, %d falharam" % [total, failed.size()])
	quit(1 if not failed.is_empty() or total == 0 else 0)
