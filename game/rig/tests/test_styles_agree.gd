extends SceneTree
## The poses the game reads (res://rig/styles/*.tres) are the ones their script writes (RigStyleDefaults, rig/tools/make_styles.gd): a pose
## changed in the script alone never reaches the game.
##   SA1  every style: the same gait, tuning, poses and clips
##   SA2  planted: one bone turned by a degree, a pose gone and a clip shorter are told
##   godot --headless --path game --script res://rig/tests/test_styles_agree.gd

var fails := 0


func _ok(id: String, c: bool, what: String) -> void:
	print("%s %s %s" % ["ok  " if c else "FAIL", id, what])
	fails += 0 if c else 1


## Where `a` and `b` differ, as "path: a | b".
static func apart(a: Variant, b: Variant, at := "") -> Array[String]:
	var out: Array[String] = []
	if a is Dictionary and b is Dictionary:
		var keys := {}
		for k: Variant in (a as Dictionary).keys() + (b as Dictionary).keys():
			keys[String(k)] = k
		for k: String in keys:
			var k2: Variant = keys[k]
			if not (a as Dictionary).has(k2) or not (b as Dictionary).has(k2):
				out.append("%s/%s: only in the %s" % [at, k, "script" if (b as Dictionary).has(k2) else "file"])
			else:
				out.append_array(apart(a[k2], b[k2], at + "/" + k))
	elif a is Array and b is Array:
		if (a as Array).size() != (b as Array).size():
			out.append("%s: %d | %d long" % [at, (a as Array).size(), (b as Array).size()])
		else:
			for i in (a as Array).size():
				out.append_array(apart(a[i], b[i], "%s/%d" % [at, i]))
	elif a is Vector3 and b is Vector3:
		if (a as Vector3).distance_to(b) > 0.01:
			out.append("%s: %s | %s" % [at, (a as Vector3).snappedf(0.1), (b as Vector3).snappedf(0.1)])
	elif (a is float or a is int) and (b is float or b is int):
		if absf(float(a) - float(b)) > 0.0005:
			out.append("%s: %s | %s" % [at, a, b])
	elif str(a) != str(b):
		out.append("%s: %s | %s" % [at, a, b])
	return out


static func parts(s: RigStyle) -> Dictionary:
	return {"gait": s.gait, "tuning": s.tuning, "poses": s.poses, "clips": s.clips}


func _initialize() -> void:
	for n: StringName in [&"default", &"brute"]:
		var file := parts(load(RigWorld.STYLE_DIR + String(n) + ".tres") as RigStyle)
		var made := parts(RigStyleDefaults.make(n))
		var d := apart(file, made, String(n))
		_ok("SA1", d.is_empty(), "%s: %d differences (file | script)" % [n, d.size()])
		for line: String in d:
			print("     " + line)
		if n == &"default":
			var bent: Dictionary = made.duplicate(true)
			var ps: Dictionary = bent["poses"]
			var first: Dictionary = ps[ps.keys()[0]]
			for b: Variant in first:
				if first[b] is Vector3:
					first[b] = (first[b] as Vector3) + Vector3(1, 0, 0)
					break
			ps.erase(ps.keys()[1])
			var cl: Dictionary = bent["clips"]
			(cl[cl.keys()[0]] as Dictionary)["length"] = 0.0123
			_ok("SA2", apart(made, bent).size() == 3, "planted: %s" % [apart(made, bent)])
	print("STYLES AGREE: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(fails)
