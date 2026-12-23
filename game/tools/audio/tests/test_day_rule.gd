extends SceneTree
## The rule of data/audio/day_rule.json: at the square, in a wood and in a dungeon no hour is dead and none a crowd. The real layers
## decide (day_play.gd: places, people, score, ticked by hand, nothing rendered), day_rule.gd judges. Each check that guards the
## rule has its planted fault: a dead hour, a crowd of voices, one throat for all, a tune without a pause.
##   godot --headless --path game --script res://tools/audio/tests/test_day_rule.gd [-- seed=11 stay=240]

const DayRule := preload("res://tools/audio/day_rule.gd")
const DayPlay := preload("res://tools/audio/day_play.gd")
const HOURS: Array[float] = [0.0, 3.0, 6.0, 9.0, 12.0, 15.0, 18.0, 21.0]

var _n := 0
var _fails := 0
var _seed := 11
var _stay := 240.0
var rule: DayRule


func _check(ok: bool, what: String) -> void:
	_n += 1
	if not ok:
		_fails += 1
	print("  %s %s" % ["ok  " if ok else "FAIL", what])


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seed="):
			_seed = int(a.get_slice("=", 1))
		elif a.begins_with("stay="):
			_stay = float(a.get_slice("=", 1))
	_run.call_deferred()


func _run() -> void:
	rule = DayRule.new(DataRoot.load_json(DayRule.DATA) as Dictionary)
	_data()
	_sums()
	await _layers()
	await _planted()
	for i in 4:
		await process_frame
	print("DAY RULE: %d checks, %d failed" % [_n, _fails])
	quit(1 if _fails > 0 else 0)


# ------------------------------------------------------------------ the data and the sums

func _data() -> void:
	var gone: Array[String] = []
	for place: String in ["square", "wood", "under"]:
		for h in 48:
			var l := rule.limits(place, h * 0.5)
			for key: String in ["gap_s", "rest_s", "bare", "at_once", "front", "music"]:
				if not l.has(key):
					gone.append("%s %.1f %s" % [place, h * 0.5, key])
			if float(l["rest_s"]) >= float(l["gap_s"]) or int(l["front"]) > 3:
				gone.append("%s %.1f: rest over gap, or more than three voices" % [place, h * 0.5])
	_check(gone.is_empty(), "every half hour of every place has its limits: %s" % str(gone.slice(0, 5)))
	_check(rule.part_of(23.0) == "night" and rule.part_of(4.4) == "night" and rule.part_of(4.5) == "dawn" and rule.part_of(17.9) == "day" and rule.part_of(21.0) == "dusk", "the parts of the day")
	_check(DayRule.base("pl_owl_2") == "pl_owl" and DayRule.base("pl_barn_owl") == "pl_barn_owl", "variants are one sound")


## Made-up frames, 90 s: a bed and what `at` says sounds from second a to b: [cue, a, b, level].
func _frames(at: Array) -> Array:
	var out: Array = []
	for i in 450:
		var t := i * 0.2
		var row: Array = [["pl_wind_leaf", -38.0, true, 0.0]]
		for e: Array in at:
			if t >= float(e[1]) and t < float(e[2]):
				row.append([e[0], e[3], false, e[1]])
		out.append([t, row])
	return out


func _sums() -> void:
	var good := _frames([["pl_tit_1", 5, 9, -40.0], ["pe_babble_3", 14, 16, -36.0], ["pe_tool_anvil_1", 20, 24, -33.0], ["pl_finch_2", 31, 35, -40.0], ["pe_babble_9", 40, 43, -36.0],
		["pl_tit_2", 47, 52, -40.0], ["pe_door_open_1", 58, 60, -38.0], ["pl_finch_1", 66, 71, -40.0], ["pe_babble_4", 78, 82, -36.0], ["pl_tit_3", 85, 90, -40.0]])
	var m := rule.measure(good)
	_check(absf(float(m["gap_s"]) - 7.0) < 0.3 and rule.judge(m, "square", 12.0).is_empty(), "a village at noon: longest gap %.1f s, nothing outside %s" % [m["gap_s"], str(rule.judge(m, "square", 12.0))])
	var dead := rule.judge(rule.measure(_frames([["pl_tit_1", 5, 9, -40.0], ["pl_tit_2", 80, 84, -40.0]])), "square", 12.0)
	_check(_has(dead, "dead:") and _has(dead, "empty:"), "planted: 71 s of nothing at noon: %s" % str(dead))
	var five: Array = good.duplicate(true)
	for i in five.size():
		for k in 5:
			(five[i][1] as Array).append(["pe_babble_%d" % (10 + k), -34.0, false, floorf(i / 50.0) * 10.0 + k])
	var crowd := rule.judge(rule.measure(five), "square", 12.0)
	_check(_has(crowd, "voices ask for the ear") and _has(crowd, "no rest") and _has(crowd, "again: pe_babble"), "planted: five voices at once: %s" % str(crowd))
	var under := rule.measure(_frames([["pl_owl_1", 5, 9, -57.0], ["pl_owl_1", 30, 33, -63.0]]))
	_check(float(under["events_min"]) == 0.0, "what the wind covers, and what is too faint, is no event")
	var bell := rule.measure(_frames([["pe_bell_small_1", 1, 8, -36.0], ["pe_bell_small_2", 3, 10, -36.0], ["pe_bell_small_3", 5, 12, -36.0]]))
	_check(int(bell["front_top"]) == 1, "three strokes that ring together are one bell")


func _has(bad: Array[String], what: String) -> bool:
	return bad.any(func(s: String) -> bool: return s.contains(what))


# ------------------------------------------------------------------ the layers over a day

func _layers() -> void:
	var d := DayPlay.new()
	await d.setup(self, _seed)
	for place: String in ["square", "home_wood", "wood", "under"]:
		for h: float in HOURS:
			var m := rule.measure(d.stay(place, h, _stay))
			var bad := rule.judge(m, "wood" if place == "home_wood" else place, h)
			_check(bad.is_empty(), "%s %02d: gap %.1f rest %.1f bare %.2f, at once %d, front %d, %.0f events a minute, music %.2f %s" % [place, int(h), m["gap_s"], m["rest_s"], m["bare"], m["at_once"], m["front"], m["events_min"], m["music"], str(bad)])
			await process_frame
	for row: Array in [["square", 11.0], ["square", 23.5], ["wood", 11.0], ["wood", 23.5], ["under", 12.0]]:
		var share := d.music_share(row[0], row[1], 7200.0)
		var l: Array = rule.limits(row[0], row[1])["music"]
		_check(share >= float(l[0]) and share <= float(l[1]), "%s %02d: music %.0f%% of two hours (%s)" % [row[0], int(row[1]), 100.0 * share, str(l)])
		await process_frame
	d.free_all()


func _planted() -> void:
	# A dead hour: somebody takes the birds out of the wood, and the wood creaks no more.
	var doc := (DataRoot.load_json("audio/places.json") as Dictionary).duplicate(true)
	doc["biomes"]["mixed_forest"]["calls"] = {"twig": 0.02}
	var ppl := (DataRoot.load_json("audio/people.json") as Dictionary).duplicate(true)
	ppl["crowd"]["throats"] = 1
	ppl["crowd"]["again_s"] = 0.0
	ppl["classes"]["voice"]["db"] = 2
	var sc := (DataPacks.load_json("audio/score.json") as Dictionary).duplicate(true)
	sc["states"]["home"]["pause_s"] = [1, 2]
	var d := DayPlay.new()
	await d.setup(self, _seed, {"places": doc, "people": ppl, "score": sc})
	var bad := rule.judge(rule.measure(d.stay("wood", 6.0, _stay)), "wood", 6.0)
	_check(_has(bad, "dead:"), "planted: a wood without its birds at dawn: %s" % str(bad))
	bad = rule.judge(rule.measure(d.stay("square", 6.0, _stay)), "square", 6.0)
	_check(_has(bad, "again: pe_babble"), "planted: one throat for the whole village: %s" % str(bad))
	var share := d.music_share("square", 11.0, 3600.0)
	_check(share > float(rule.limits("square", 11.0)["music"][1]), "planted: a tune without a pause: %.0f%%" % (100.0 * share))
	d.free_all()
	# A crowd: everybody sings at once and nobody waits.
	doc = (DataRoot.load_json("audio/places.json") as Dictionary).duplicate(true)
	doc["rule"]["singers"] = [0, 8, 6, 8]
	doc["rule"]["life_rest_s"] = [0.2, 0.5]
	doc["rule"]["land_rest_s"] = [0.5, 1.0]
	d = DayPlay.new()
	await d.setup(self, _seed, {"places": doc})
	bad = rule.judge(rule.measure(d.stay("wood", 9.0, _stay)), "wood", 9.0)
	_check(_has(bad, "crowd:"), "planted: eight singers at once: %s" % str(bad))
	d.free_all()
