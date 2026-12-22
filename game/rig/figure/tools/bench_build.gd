extends SceneTree
## Where the time of building one person goes (worker's work, run here on one thread), and a sum over all that the sculptor
## made, so that a faster sculptor can be held against the one before it: the same people must give the same sum.
##   godot --headless --path game --script res://rig/figure/tools/bench_build.gd -- [n=30] [first=0]

func _initialize() -> void:
	var n := 30
	var first := 0
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("n="):
			n = int(s.get_slice("=", 1))
		elif s.begins_with("first="):
			first = int(s.get_slice("=", 1))
	FigureModel.enabled = true
	var roles := [&"commoner", &"farmer", &"smith", &"merchant", &"guard", &"priest", &"ruler", &"miner"]
	var folks := ["hearthfolk", "fjordfolk", "wellfolk", "fenfolk", "canopy_kin", "forgefolk", "imperial", "clanfolk", "hedgefolk", "steppe_riders"]
	var us := {}
	var sum := 0
	var all := PackedInt32Array(range(RigParts.BONES.size()))
	var none := PackedInt32Array()
	for i in range(first, first + n):
		var t := [Time.get_ticks_usec()]
		var lap := func(what: String) -> void:
			var now := Time.get_ticks_usec()
			us[what] = int(us.get(what, 0)) + now - int(t[0])
			t[0] = now
		var f: String = folks[i % 10]
		var look := NpcAssembler.look_for({person_seed = 1000 + i * 37, role = roles[i % 8], sex = &"m" if i % 2 == 0 else &"f", culture = StringName(f),
			age_band = &"child" if i % 11 == 7 else (&"elder" if i % 7 == 3 else &"adult")}, {culture = StringName(f), wealth = &"common", variety = 1.0, gore = "low"})
		lap.call("look")
		var rd := NpcAssembler.build_rig_desc(look)
		lap.call("description")
		var m := FigureModel.new()
		m.sculpt.plan(rd)
		lap.call("plan")
		m.sculpt.sculpt()
		lap.call("sculpt")
		var s: RefCounted = m.sculpt.sculptor
		sum = hash([sum, s.call(&"digest")])
		t[0] = Time.get_ticks_usec()
		m.sculpt.sway(true)
		var a: Array = s.call(&"bake", FigureModel._dressed(all), 1, none, true)
		lap.call("bake 1/64")
		sum = hash([sum, hash(a[Mesh.ARRAY_VERTEX]), hash(a[Mesh.ARRAY_NORMAL]), hash(a[Mesh.ARRAY_COLOR]), hash(a[Mesh.ARRAY_INDEX]), hash(a[Mesh.ARRAY_WEIGHTS])])
		t[0] = Time.get_ticks_usec()
		m._face()
		lap.call("face")
		m.sculpt.paint_far()
		lap.call("paint far")
		m.sculpt.sway(false)
		for k: int in [2, 4]:
			a = s.call(&"bake", FigureModel._dressed(all), k, none, true)
			lap.call("bake 1/%d" % (64 / k))
			sum = hash([sum, hash(a[Mesh.ARRAY_VERTEX]), hash(a[Mesh.ARRAY_COLOR])])
			t[0] = Time.get_ticks_usec()
			m._handed(a, all, true)
			lap.call("hands")
	var line := PackedStringArray()
	var whole := 0.0
	for w: String in us:
		whole += float(us[w]) / 1000.0 / n
		line.append("%s %.1f" % [w, float(us[w]) / 1000.0 / n])
	print("BUILD %d people: %.1f ms each | %s | sum %x" % [n, whole, ", ".join(line), sum])
	quit()
