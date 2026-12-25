extends SceneTree
## Every script under game/ parses and compiles, the tests' own included. An import compiles only what a scene or a
## class name reaches: a test that extends a broken test, or calls a function another lane took away, was found by nobody
## until its own row ran (the siege journeys and test_town_brew_live, 2026-12-23, both broken by merges).
##   ES0  every script loads, but for KNOWN, each with its reason
##   ES1  PLANTED: a script that calls what is not there does not load by the same question
##   godot --headless --path game --script res://tests/test_every_script_loads.gd      (about 1 min)

const KNOWN := {
	"res://tools/golden/oracle.gd": "a tool of the first golden dungeons; it calls BuildingPlan as it was before the planner's rewrite",
}


static func loads(s: GDScript) -> bool:
	return s != null and s.can_instantiate()


func _initialize() -> void:
	var todo: Array[String] = ["res://"]
	var n := 0
	var bad: Array[String] = []
	var cured: Array[String] = []
	while not todo.is_empty():
		var d: String = todo.pop_back()
		for sub: String in DirAccess.get_directories_at(d):
			if not sub.begins_with("."):
				todo.append(d.path_join(sub))
		for f: String in DirAccess.get_files_at(d):
			if not f.ends_with(".gd"):
				continue
			n += 1
			var p := d.path_join(f)
			Engine.print_error_messages = not KNOWN.has(p)      # (the runner counts every SCRIPT ERROR line)
			var ok := loads(load(p) as GDScript)
			Engine.print_error_messages = true
			if not ok and not KNOWN.has(p):
				bad.append(p)
			elif ok and KNOWN.has(p):
				cured.append(p)
	var planted := GDScript.new()
	planted.source_code = "extends RefCounted\nfunc f() -> void:\n\tVector3.no_such_function()\n"
	Engine.print_error_messages = false
	planted.reload()
	Engine.print_error_messages = true
	var caught := not loads(planted)
	print("%s ES0 %d scripts load  [%s]" % ["PASS" if n > 1500 and bad.is_empty() else "FAIL", n, ", ".join(bad)])
	print("%s ES0b no script on the known list loads by now (take it off)  [%s]" % ["PASS" if cured.is_empty() else "FAIL", ", ".join(cured)])
	print("%s ES1 planted: a script that calls what is not there is caught" % ("PASS" if caught else "FAIL"))
	quit(0 if n > 1500 and bad.is_empty() and cured.is_empty() and caught else 1)
