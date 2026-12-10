extends RefCounted
## Tiny assertion helper shared by the people/ and dialogue/ headless tests. Prints "CHECK ok|FAIL <name> <detail>"
## and a final "TEST <name> PASS|FAIL" line; `finish()` returns the exit code.

var name := ""
var fails := 0
var checks := 0


func _init(p_name: String) -> void:
	name = p_name


func check(ok: bool, what: String, detail: Variant = "") -> bool:
	checks += 1
	if not ok:
		fails += 1
	print("CHECK %s %s %s" % ["ok  " if ok else "FAIL", what, str(detail)])
	return ok


func finish() -> int:
	print("TEST %s %s (%d checks, %d failed)" % [name, "PASS" if fails == 0 else "FAIL", checks, fails])
	return 0 if fails == 0 else 1
