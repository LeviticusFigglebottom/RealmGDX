extends SceneTree
## Gates for what a wild beast does with its day (FaunaLife over RegionFauna), with the faults that must make them fail:
##   1 the data: every kind's creature, young and clips are there, its hours are hours, a kind that fights has a warning;
##   2 its day: asleep when it sleeps, at the water when it drinks, else feeding; the hours wrap over midnight;
##   3 its place: what lives by the water stands by the water; the same twice;
##   4 its young: only in their season, as many as the rule says, never without a grown one;
##   5 it stands its ground, then gives way; and what is no such kind does neither.
## godot --headless --path game --script res://world/fauna/tests/test_fauna_life.gd

var fails := 0
var passed := 0


func _ok(c: bool, what: String) -> void:
	if not c:
		print("FAIL " + what)
	passed += int(c)
	fails += int(not c)


## What is wrong with a kind's `life`, or "" (also asked of the planted ones).
static func _wrong(id: String, kd: Dictionary, warns: Dictionary) -> String:
	var lf := FaunaLife.life(kd)
	for k: String in lf:
		if not k in ["home", "swim", "drinks", "sleeps", "young", "stand_m", "back_m", "foe", "threat", "doc"]:
			return "%s: no such rule as `%s`" % [id, k]
	var who := String(kd.get("creature", ""))
	if not CreatureLibrary.has(who):
		return "%s: no body `%s`" % [id, who]
	var clips := CreatureLibrary.spec_of(who).get("clips", {}) as Dictionary
	for c: Array in [["sleeps", "sleep"], ["drinks", "drink"], ["stand_m", String(lf.get("threat", "threat"))]]:
		if lf.has(c[0]) and not clips.has(c[1]) and not (c[1] == "drink" and clips.has("graze")):
			return "%s: `%s` without the clip %s" % [id, c[0], c[1]]
	for k: String in ["sleeps", "drinks"]:
		for w: Array in lf.get(k, []):
			if w.size() != 2 or float(w[0]) < 0.0 or float(w[0]) >= 24.0 or float(w[1]) < 0.0 or float(w[1]) > 24.0 or is_equal_approx(float(w[0]), float(w[1])):
				return "%s: `%s` %s is no time of day" % [id, k, w]
	if lf.has("home") and not String(lf["home"]) in ["water", "shore"]:
		return "%s: no such home" % id
	var y := lf.get("young", {}) as Dictionary
	if not y.is_empty():
		if not CreatureLibrary.has(String(y.get("creature", ""))):
			return "%s: its young have no body" % id
		if String(y["creature"]) == who:
			return "%s: its young are the grown ones" % id
		if int((y["n"] as Array)[0]) < 1 or int((y["n"] as Array)[1]) < int((y["n"] as Array)[0]):
			return "%s: so many young cannot be" % id
	if lf.has("back_m") and float(lf["back_m"]) >= float(lf.get("stand_m", 0.0)):
		return "%s: it gives way before it stands" % id
	if lf.has("foe") and not warns.has(String(lf["foe"])):
		return "%s: it fights without a warning" % id
	return ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(null, 0, {"region": true, "build_visuals": false, "build_dungeon": false, "build_nav": false})
	var d: RegionDesign = vw.region.design
	var f := RegionFauna.new()
	f.setup(d, vw.region.look, vw.region.seed_val)
	CreatureSpec.add_dir(DataRoot.path(String(f.rules["creature_dir"])))       # the lands' own bodies, as the view adds them
	var warns := (DataRoot.load_json("monsters/wilds.json") as Dictionary).get("warns", {}) as Dictionary
	var lively := 0
	for id: String in f.kinds:
		var kd: Dictionary = f.kinds[id]
		if FaunaLife.life(kd).is_empty():
			continue
		lively += 1
		var w := _wrong(id, kd, warns)
		_ok(w == "", w)
	_ok(lively >= 9, "%d kinds have a day of their own" % lively)
	var bear := (f.kinds["brown_bear"] as Dictionary).duplicate(true)
	for p: Array in [["sleeps", [[5.0, 5.0]]], ["foe", "nobody"], ["home", "tree"], ["back_m", 99.0], ["naps", []], ["young", {"creature": "brown_bear", "n": [1, 2]}]]:
		var bad := bear.duplicate(true)
		(bad["life"] as Dictionary)[p[0]] = p[1]
		_ok(_wrong("planted", bad, warns) != "", "planted: a wrong `%s` is found" % p[0])
	# 2 its day
	var g := {"u": 0.5, "drink": Vector2(8, 0)}
	var kd := {"life": {"sleeps": [[22.0, 5.0]], "drinks": [[6.0, 8.0]]}}
	for t: Array in [[23.0, "sleep"], [2.0, "sleep"], [4.9, "sleep"], [5.1, "feed"], [6.5, "drink"], [8.5, "feed"], [21.9, "feed"]]:
		_ok(FaunaLife.doing(g, kd, t[0]) == t[1], "at %.1f: %s, not %s" % [t[0], t[1], FaunaLife.doing(g, kd, t[0])])
	_ok(FaunaLife.doing({"u": 0.5}, kd, 6.5) == "feed", "no water near: it does not go to drink")
	_ok(FaunaLife.doing({"u": 0.0}, kd, 22.2) == "feed" and FaunaLife.doing({"u": 1.0}, kd, 21.8) == "sleep", "not all herds at one stroke of the clock")
	var hs := {"moving": false, "wary": false, "off": Vector2.ZERO}
	FaunaLife.step(g, hs, kd, 6.5, 100.0, false)
	_ok(bool(hs["moving"]) and bool(hs["slow"]) and (hs["to"] as Vector2) == Vector2(8, 0), "it walks to the water")
	var fr := {"moving": false, "wary": false, "off": Vector2(30, 0), "calm_at": 140.0}
	FaunaLife.step(g, fr, kd, 6.5, 100.0, false)
	_ok(not bool(fr["moving"]), "frightened, it does not go to drink at once")
	FaunaLife.step(g, fr, kd, 6.5, 150.0, false)
	_ok(bool(fr["moving"]), "and later it does")
	# 3, 4 where they are and who is with them
	var c0 := f.cell_at(-d.half, -d.half)
	var c1 := f.cell_at(d.half, d.half)
	var shore := 0
	var young := 0
	var drinks := 0
	for cz in range(c0.y, c1.y + 1):
		for cx in range(c0.x, c1.x + 1):
			var plan := f.cell_plan(Vector2i(cx, cz))
			_ok(var_to_str(plan) == var_to_str(f.cell_plan(Vector2i(cx, cz))), "cell %d,%d: the same twice" % [cx, cz])
			for h: Dictionary in plan:
				if String(h["cls"]) != "ground":
					continue
				var k: Dictionary = f.kinds[String(h["kind"])]
				var at: Vector2 = h["c"]
				if FaunaLife.life(k).has("home"):
					shore += 1
					_ok(FaunaLife.to_water(f, at) < 6.0, "%s lives by the water, %.1f m from it" % [h["kind"], FaunaLife.to_water(f, at)])
				var kids := 0
				for m: Dictionary in h["m"]:
					kids += int(bool(m.get("kid", false)))
				if kids > 0:
					young += 1
					var n: Array = (FaunaLife.life(k)["young"] as Dictionary)["n"]
					_ok(kids <= int(n[1]) and kids < (h["m"] as Array).size(), "%s: %d young with a grown one" % [h["kind"], kids])
				var dr: Vector2 = h.get("drink", Vector2.ZERO)
				if dr != Vector2.ZERO:
					drinks += 1
					_ok(FaunaLife.to_water(f, at + dr) < 3.0 and FaunaLife.depth(f, at + dr) < 0.1, "%s drinks at the edge, not in it" % h["kind"])
	print("  %d by the water, %d with young, %d that go to drink" % [shore, young, drinks])
	_ok(shore > 0 and young > 0 and drinks > 0, "all three are there to be seen")
	var was := MonsterLook.season
	MonsterLook.season = 1
	_ok(FaunaLife.young_now(f.kinds["otter"] as Dictionary), "young otters in summer")
	MonsterLook.season = 3
	_ok(not FaunaLife.young_now(f.kinds["otter"] as Dictionary) and not FaunaLife.young_now(f.kinds["lynx"] as Dictionary), "none in winter")
	MonsterLook.season = was
	# 5
	_ok(FaunaLife.stands(bear, 60.0) == "" and FaunaLife.stands(bear, 12.0) == "stand" and FaunaLife.stands(bear, 3.0) == "back", "a bear stands its ground, and gives way at arm's length")
	_ok(FaunaLife.stands(f.kinds["deer"] as Dictionary, 3.0) == "", "a deer does neither")
	print("FAUNA LIFE: %s (%d passed, %d failed)" % ["PASS" if fails == 0 else "FAILED", passed, fails])
	quit(0 if fails == 0 else 1)
