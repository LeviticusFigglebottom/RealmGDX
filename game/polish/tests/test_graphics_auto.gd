extends SceneTree
## Gates for the detected graphics (GraphicsAuto, GraphicsMeter, GraphicsQuality.apply_prefs), all without a display:
##   A1 machines of every kind start on a sensible rung, a finer screen on a lower scale, never off the ladder;
##   A2 the measurement: it steps down while drawing is too slow, up while there is room, never up again after a step
##      down, stops at the ends and after max_moves, and leaves the picture alone when the processor is the limit;
##   A3 the card's memory is read from the registry's own text, for the card in use;
##   A4 every single option goes over the preset and "As the Preset" gives it back; no preset drops the glow;
##   A5 the adaptive scale moves a step at a time between its floor and the chosen scale, and holds in between;
##   A6 the words are plain and whole;
##   A7 a card that can draw the full picture (High, all its grass and shadows, full resolution) is never put below it.
## godot --headless --path game --script res://polish/tests/test_graphics_auto.gd

var fails := 0
var checks := 0


func _ok(c: bool, what: String) -> void:
	checks += 1
	print(("ok   " if c else "FAIL ") + what)
	if not c:
		fails += 1


static func _m(o := {}) -> Dictionary:
	return {"gpu": "Card", "discrete": true, "integrated": false, "software": false, "video_mb": 8192, "threads": 12, "ram_mb": 32000,
		"screen": Vector2i(1920, 1080), "hz": 60.0}.merged(o, true)


func _initialize() -> void:
	var r := GraphicsAuto.rules()
	var L: Array = r["ladder"]
	var tier := func(o: Dictionary) -> String: return String(L[GraphicsAuto.choose(_m(o), r)][0])
	var scale := func(o: Dictionary) -> float: return float(L[GraphicsAuto.choose(_m(o), r)][1])
	_ok(tier.call({"video_mb": 16384}) == "ultra" and tier.call({}) == "high" and tier.call({"video_mb": 6144}) == "medium" and tier.call({"video_mb": 2048}) == "low",
		"A1 16, 8, 6 and 2 GB cards start on Ultra, High, Medium and Low")
	_ok(tier.call({"video_mb": 0}) == "high" and tier.call({"integrated": true, "discrete": false}) == "low" and tier.call({"software": true, "discrete": false}) == "low",
		"A1 a discrete card of unknown memory starts on High, an integrated or software one on Low")
	_ok(tier.call({"video_mb": 16384, "threads": 4}) == "medium" and tier.call({"video_mb": 16384, "ram_mb": 8000}) == "medium", "A1 few threads or little memory hold it at Medium")
	var four_k := {"screen": Vector2i(3840, 2160)}
	_ok(scale.call(four_k) == 1.0 and tier.call(four_k) == "high", "A1 a card with the memory for it keeps High at full resolution on a 4K screen")
	var six := {"video_mb": 6144}
	_ok(scale.call(four_k.merged(six)) <= scale.call(six) and tier.call(four_k.merged(six)) == "medium", "A1 a smaller card keeps its preset there, no finer than before (%.2f, %.2f)" % [scale.call(four_k.merged(six)), scale.call(six)])
	var inside := true
	for v: int in [0, 1000, 4000, 8000, 24000]:
		for s: Vector2i in [Vector2i(1280, 720), Vector2i(2560, 1080), Vector2i(7680, 4320)]:
			for k: bool in [true, false]:
				var c := GraphicsAuto.choose(_m({"video_mb": v, "screen": s, "integrated": k}), r)
				inside = inside and c >= 0 and c < L.size()
	_ok(inside, "A1 every machine lands on the ladder")

	var run := func(start: int, cost: Callable, cpu: float) -> Array:
		var rung := start
		var moved := 0
		var n := 0
		var why := ""
		while n < 20:
			n += 1
			var v := GraphicsAuto.verdict(rung, float(cost.call(rung)), cpu, moved, r)
			moved += int(v["rung"]) - rung
			rung = int(v["rung"])
			why = String(v["why"])
			if bool(v["done"]):
				break
		return [rung, n, why]
	var slow: Array = run.call(6, func(k: int) -> float: return 6.0 + 4.0 * k, 4.0)      # 14 ms at rung 2
	_ok(slow[0] == 2 and slow[1] <= 5, "A2 too slow steps down until it fits (%s)" % str(slow))
	var fast: Array = run.call(4, func(k: int) -> float: return 0.5 * k, 4.0)
	_ok(fast[0] == L.size() - 1, "A2 room to spare climbs to the top (%s)" % str(fast))
	var over: Array = run.call(5, func(k: int) -> float: return 5.0 if k <= 5 else 20.0, 4.0)
	_ok(over[0] == 5 and over[2] == "stepped_back", "A2 a step up that is too slow is taken back (%s)" % str(over))
	var cliff: Array = run.call(6, func(k: int) -> float: return 20.0 if k >= 6 else 1.0, 4.0)
	_ok(cliff[0] == 5, "A2 after a step down it never climbs again (%s)" % str(cliff))
	_ok((run.call(0, func(_k: int) -> float: return 50.0, 4.0) as Array)[0] == 0 and int((run.call(7, func(_k: int) -> float: return 50.0, 4.0) as Array)[0]) == 7 - int(r["max_moves"]),
		"A2 it stops at the bottom and after %d moves" % int(r["max_moves"]))
	_ok((run.call(6, func(_k: int) -> float: return 9.0, 30.0) as Array) == [6, 1, "processor"], "A2 a slow processor leaves the picture alone")

	# A7 a machine that draws the full picture today keeps it: neither the choice nor the measurement goes below it
	var full: int = L.find(r["full"])
	var least := GraphicsAuto.floor_of(_m(), r)
	var under: Array[String] = []
	for v7: int in [8192, 12288, 16384, 24576]:
		for s7: Vector2i in [Vector2i(1280, 720), Vector2i(2560, 1440), Vector2i(3840, 2160), Vector2i(7680, 4320)]:
			var m7 := _m({"video_mb": v7, "screen": s7})
			var at := GraphicsAuto.choose(m7, r)
			var from := at
			var moved7 := 0
			for _k7 in 20:
				var ans := GraphicsAuto.verdict(at, 60.0, 4.0, moved7, r, GraphicsAuto.floor_of(m7, r))
				moved7 += int(ans["rung"]) - at
				at = int(ans["rung"])
				if bool(ans["done"]):
					break
			if from < full or at < full:
				under.append("%d MB %s: %d, %d" % [v7, s7, from, at])
	_ok(full > 0 and least == full and under.is_empty(), "A7 from 8 GB on never below %s, however slow it measures %s" % [str(r["full"]), str(under)])
	var hi := GraphicsQuality.get_preset(GraphicsQuality.HIGH)
	var rows: Array = L.slice(full).map(func(row: Array) -> Dictionary: return GraphicsQuality.get_preset(GraphicsQuality.parse_preset(row[0])))
	_ok(rows.all(func(p7: Dictionary) -> bool: return float(p7["foliage_density_scale"]) >= float(hi["foliage_density_scale"]) and float(p7["shadow_max_distance"]) >= float(hi["shadow_max_distance"]) \
		and int(p7["directional_shadow_size"]) >= int(hi["directional_shadow_size"]) and int(p7["max_shadowed_omnis"]) >= int(hi["max_shadowed_omnis"]) and float(p7["view_distance"]) >= float(hi["view_distance"])),
		"A7 no rung from there up has less grass, shorter shadows or a nearer end of sight than High")
	_ok((run.call(full, func(_k: int) -> float: return 60.0, 4.0) as Array)[0] < full, "A7 (planted) without the floor the same measurement takes it down")
	_ok(not GraphicsAuto.in_play(), "A7 nothing is detected under a tool: its pictures stay what they were")

	var reg := "HKEY_LOCAL_MACHINE\\X\\0000\r\n    DriverDesc    REG_SZ    Small Card\r\n    HardwareInformation.qwMemorySize    REG_QWORD    0x80000000\r\n\r\nHKEY_LOCAL_MACHINE\\X\\0001\r\n    HardwareInformation.qwMemorySize    REG_QWORD    0x3fc000000\r\n    DriverDesc    REG_SZ    Big Card\r\n"
	_ok(GraphicsAuto.parse_video_mb(reg, "Big Card") == 16320 and GraphicsAuto.parse_video_mb(reg, "Small Card") == 2048 and GraphicsAuto.parse_video_mb(reg, "Other") == 0
			and GraphicsAuto.parse_video_mb("", "Big Card") == 0, "A3 the memory is the one of the card in use, 0 when it is not told")

	var prefs := ClientPrefsStore.new(true, "", "user://test_graphics_auto")
	prefs.reset_slot(0)
	var bad: Array[String] = []
	for key: String in GraphicsQuality.OPTIONS:
		_ok(prefs.has_pref(key), "A4 %s is a preference" % key)
		var vals: Array = prefs.get_pref_def(key)["values"]
		for v: String in vals:
			if v != "preset" and not (GraphicsQuality.OPTIONS[key] as Dictionary).has(v):
				bad.append("%s=%s" % [key, v])
			prefs.set_pref(0, key, v)
			GraphicsQuality.overrides = GraphicsQuality.options_from(prefs, 0)
			var eff := GraphicsQuality.effective(GraphicsQuality.HIGH)
			var o: Variant = (GraphicsQuality.OPTIONS[key] as Dictionary).get(v)
			if o is Dictionary:
				for k2: String in o:
					if eff[k2] != o[k2]:
						bad.append("%s=%s not applied" % [key, v])
		prefs.set_pref(0, key, "preset")
	prefs.set_pref(0, "graphics.shadows", "ultra")
	GraphicsQuality.overrides = GraphicsQuality.options_from(prefs, 0)
	_ok(float(GraphicsQuality.effective(GraphicsQuality.LOW)["shadow_max_distance"]) == float(GraphicsQuality.get_preset(GraphicsQuality.ULTRA)["shadow_max_distance"]), "A4 shadows alone can be Ultra on Low")
	prefs.set_pref(0, "graphics.shadows", "preset")
	GraphicsQuality.overrides = GraphicsQuality.options_from(prefs, 0)
	var back := GraphicsQuality.effective(GraphicsQuality.HIGH)
	for k3: String in GraphicsQuality.get_preset(GraphicsQuality.HIGH):
		if not k3 in ["vsync_mode", "max_fps"] and back[k3] != GraphicsQuality.get_preset(GraphicsQuality.HIGH)[k3]:
			bad.append("%s not given back" % k3)
	_ok(bad.is_empty(), "A4 every value of every option goes over the preset and comes back (%s)" % str(bad))
	var glow := true
	for p in GraphicsQuality.preset_count():
		glow = glow and bool(GraphicsQuality.get_preset(p)["glow_enabled"]) and int(GraphicsQuality.get_preset(p)["directional_shadow_mode"]) != DirectionalLight3D.SHADOW_ORTHOGONAL
	_ok(glow, "A4 every preset keeps the glow of lights and shadows in cascades")
	# what a player chose before there was a preference for it (kept as the draw distance) still counts, until he chooses anew
	var was := {}
	for d8: int in [128, 192, 256, 384]:
		prefs.set_pref(0, "display.render_distance", d8)
		GraphicsQuality.apply_prefs(prefs, 0, null, null)
		was[d8] = GraphicsQuality.get_current_preset_name()
	_ok(was == {128: "Low", 192: "Medium", 256: "High", 384: "Ultra"}, "A8 an earlier choice is kept (%s)" % str(was))
	GraphicsQuality.forget_chosen_before(prefs, 0)
	_ok(int(prefs.get_pref(0, "display.render_distance")) == int(prefs.get_pref_def("display.render_distance")["default"]), "A8 and is put away by a new one")
	var on := {}
	for q: String in ["low", "medium", "high", "ultra"]:
		prefs.set_pref(0, "graphics.quality", q)
		GraphicsQuality.apply_prefs(prefs, 0, null, null)
		on[q] = GraphicsQuality.adaptive_on
	_ok(on == {"low": true, "medium": true, "high": false, "ultra": false}, "A4 the adaptive scale is off by default on High and above (%s)" % str(on))
	GraphicsQuality.overrides = {}
	GraphicsQuality.adaptive_on = false
	GraphicsQuality.current_preset = GraphicsQuality.HIGH

	var s2 := 1.0
	for _k in 40:
		s2 = GraphicsMeter.adapted(s2, 1.0, 30.0, 16.7)
	var low := s2
	for _k2 in 40:
		s2 = GraphicsMeter.adapted(s2, 0.85, 4.0, 16.7)
	_ok(is_equal_approx(low, GraphicsMeter.ADAPT_FLOOR) and is_equal_approx(s2, 0.85) and is_equal_approx(GraphicsMeter.adapted(0.7, 1.0, 13.5, 16.7), 0.7), "A5 the scale goes to its floor, back to the chosen scale, and holds between (%.2f, %.2f)" % [low, s2])

	var w := GraphicsAuto.result_words({"machine": GraphicsAuto.machine_words(_m()), "rung": 5, "gpu_ms": 9.1, "cpu_ms": 5.0, "why": "fits"}, r)
	print("     " + w)
	_ok(w.contains("8 GB") and w.contains("High at 85% resolution") and w.contains("9.1 ms"), "A6 the words say the machine, the choice and the measurement")
	print("GRAPHICS AUTO: %s (%d/%d)" % ["PASS" if fails == 0 else "FAIL", checks - fails, checks])
	quit(0 if fails == 0 else 1)
