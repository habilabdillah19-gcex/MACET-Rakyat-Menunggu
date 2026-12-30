extends SceneTree
## Runs every tests/*_test.gd, or only the files named after "--":
##   godot --headless --path game --script res://tests/run.gd -- replay_test
## or only one test: "-- replay_test.test_name".


## Script errors do not stop a test by themselves, so they are counted here.
class ErrorCounter extends Logger:
	var errors: Array[String] = []

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String, _notify: bool,
			type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if type != Logger.ERROR_TYPE_WARNING:
			errors.append.call_deferred("%s:%d %s" % [file, line, rationale if rationale else code])


var _counter := ErrorCounter.new()


func _initialize() -> void:
	OS.add_logger(_counter)
	_run.call_deferred()


func _run() -> void:
	var wanted := OS.get_cmdline_user_args()
	var passed := 0
	var failed := 0
	for file in ResourceLoader.list_directory("res://tests"):
		var name := file.get_basename()
		var some := Array(wanted).filter(func(one: String) -> bool: return one.begins_with(name + "."))
		if not file.ends_with("_test.gd") or (not wanted.is_empty() and name not in wanted and some.is_empty()):
			continue
		for method: Dictionary in (load("res://tests/" + file) as GDScript).get_script_method_list():
			if not method.name.begins_with("test_") or (name not in wanted and not some.is_empty() and "%s.%s" % [name, method.name] not in some):
				continue
			# A new instance per test, so no test depends on another.
			var suite: TestSuite = load("res://tests/" + file).new()
			suite.tree = self
			var started := Time.get_ticks_msec()
			@warning_ignore("redundant_await")
			await suite.call(method.name)
			await process_frame
			suite.failures.append_array(_counter.errors)
			_counter.errors.clear()
			var label := "%s.%s (%d ms)" % [file.get_basename(), method.name, Time.get_ticks_msec() - started]
			if suite.failures.is_empty():
				passed += 1
				print("ok    ", label)
			else:
				failed += 1
				print("FAIL  ", label)
				for line in suite.failures.slice(0, 8):
					print("        ", line)
	print("%d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 or passed == 0 else 0)
