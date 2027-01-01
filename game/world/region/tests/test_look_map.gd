extends SceneTree
## The country's look map (RegionBiomeLook): which land's ground lies where.
##   LM1 the kernel's map is the script's to the byte, in the countries of numbers 3, 4 and 5
##   LM2 and it is the same whether one worker makes it or all of them
##   LM3 planted: a map that differs in one texel is caught
##   LM4 whoever asks for a texel before the map is made gets one (the ice on the water does, in the first frames of a journey)
##   godot --headless --path game --script res://world/region/tests/test_look_map.gd -- [revs=5]

var fails := 0


func _ok(id: String, c: bool, what: String) -> void:
	print("%s %s %s" % ["PASS" if c else "FAIL", id, what])
	fails += 0 if c else 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var revs := [RegionSwitch.GROUNDED, RegionSwitch.QUARTERED, RegionSwitch.TOWNED]
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("revs="):
			revs = Array(a.trim_prefix("revs=").split(",")).map(func(r: String) -> int: return int(r))
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(1, &"temperate_meadow", false)
	for rev: int in revs:
		var d := RegionDesign.new()
		d.country_rev = rev
		d.setup(bel, 1, RegionDesign.make_plan(1, [], 0, {}, "?", rev), true)
		var fast := _map(d, false, -1)
		_ok("LM0", fast._kern != null, "number %d: the kernel makes the map" % rev)
		var early := RegionBiomeLook.new()
		early.start(d)
		_ok("LM4", early.map_bytes().size() == early.map_n * early.map_n * 4 and early._texel(early.map_n - 1, early.map_n - 1).size() == 4, "number %d: a texel can be asked for while the map is being made" % rev)
		early.wait()
		_ok("LM4b", early.map_bytes() == fast.map_bytes(), "and it is the same map afterwards")
		var slow := _map(d, true, -1)
		_ok("LM1", _unlike(fast.map_bytes(), slow.map_bytes()) == 0, "number %d: %d x %d texels, the kernel's and the script's the same (%d unlike); kernel %.0f ms, script %.0f ms; %s" % [
			rev, fast.map_n, fast.map_n, _unlike(fast.map_bytes(), slow.map_bytes()), fast.map_ms, slow.map_ms, fast.map_bytes().hex_encode().sha256_text().left(16)])
		var alone := _map(d, false, 1)
		_ok("LM2", _unlike(fast.map_bytes(), alone.map_bytes()) == 0, "number %d: one worker alone makes the same map (%.0f ms)" % [rev, alone.map_ms])
		var spoilt := fast.map_bytes()
		spoilt[spoilt.size() / 2] = (spoilt[spoilt.size() / 2] + 1) % 256
		_ok("LM3", _unlike(spoilt, slow.map_bytes()) == 1, "planted: one texel that differs is caught")
	print("test_look_map: %s" % ("PASS" if fails == 0 else "FAIL (%d)" % fails))
	quit(mini(fails, 1))


func _map(d: RegionDesign, by_script: bool, workers: int) -> RegionBiomeLook:
	var l := RegionBiomeLook.new()
	RegionBiomeLook.script_only = by_script
	RegionBiomeLook.workers = workers
	l.start(d, true)
	RegionBiomeLook.script_only = false
	RegionBiomeLook.workers = -1
	return l


static func _unlike(a: PackedByteArray, b: PackedByteArray) -> int:
	if a == b:
		return 0
	if a.size() != b.size():
		return maxi(a.size(), b.size())
	var n := 0
	for i in a.size():
		n += int(a[i] != b[i])
	return n
