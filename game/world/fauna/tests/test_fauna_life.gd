extends SceneTree
## Gates for what a wild beast does with its day (FaunaLife over RegionFauna), with the faults that must make them fail:
##   1 the data: every kind's creature, young and clips are there, its hours are hours, a kind that fights has a warning;
##   2 its day: asleep when it sleeps, at the water when it drinks, else feeding; the hours wrap over midnight;
##   3 its place: what lives by the water stands by the water; the same twice;
##   4 its young: only in their season, as many as the rule says, never without a grown one;
##   5 it stands its ground, then gives way; and what is no such kind does neither.
##   6 a heavy beast goes down on its knees and gets up by them; one first seen lying lies; one without knees just lies.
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
	var sand := f.kinds["blowing_sand"] as Dictionary
	_ok(RegionFauna.in_its_land(sand, {"desert_dunes": 0.9, "cactus_scrub": 0.1}) and not RegionFauna.in_its_land(sand, {"desert_dunes": 0.3, "cactus_scrub": 0.7}), "sand flies over the dunes and not in the wood beside them")
	_ok(not RegionFauna.in_its_land(sand, {"desert_dunes": 1.0}, 0.9) and RegionFauna.in_its_land(sand, {"desert_dunes": 1.0}, 0.1), "no sand over the home meadow, whatever land the plan has laid under it")
	var look_was := f.look
	var warm_was := f.warmth
	f.warmth = null
	var dunes := _DuneLook.new()
	dunes.real = look_was
	f.look = dunes
	var by_home := f.mix_at(Vector2(0.0, 0.0))["motes"] as Dictionary
	var far_out := f.mix_at(Vector2(700.0, 0.0))["motes"] as Dictionary
	f.look = look_was
	f.warmth = warm_was
	_ok(not by_home.has("blowing_sand") and far_out.has("blowing_sand"), "a land of dunes only: none at home (%s), some in the open (%s)" % [by_home.keys(), far_out.keys()])
	var dune := func(q: Vector2) -> float: return q.x * 0.3 - q.y * 0.2 + 5.0
	var n := RegionFaunaView.STREAK_GRID
	var under := PackedFloat32Array()
	for k in n * n:
		under.append(dune.call(Vector2(float(k % n), float(k / n)) * 4.0 - Vector2.ONE * 12.0))
	var off := 0.0
	for q: Vector2 in [Vector2.ZERO, Vector2(11.9, -11.9), Vector2(-7.3, 3.1), Vector2(5.0, 9.9)]:
		off = maxf(off, absf(RegionFaunaView._ground_in(under, q, 12.0, 4.0) - float(dune.call(q))))
	_ok(off < 0.01 and absf(float(dune.call(Vector2(11.9, -11.9))) - under[n * n / 2]) > 5.0, "blown sand runs along the slope of its dune, %.3f m off it; planted: at the height of its middle it hangs metres away" % off)
	_ok(RegionFauna.in_its_land(f.kinds["deer"] as Dictionary, {"cactus_scrub": 1.0}), "planted: a kind that names no land is not kept out of any by this")
	_knees()
	_lean()
	_apart(f)
	_warmth()
	print("FAUNA LIFE: %s (%d passed, %d failed)" % ["PASS" if fails == 0 else "FAILED", passed, fails])
	quit(0 if fails == 0 else 1)


## 6 the warmth of the place, held against the planner's own table; no beast of hot lands on frozen ground
## 7 the day a region has a coast, something must live on it (seals and crabs wait for worldgen's great water)
const Planner := preload("res://world/region/region_planner.gd")
const PlanInputs := preload("res://world/region/region_plan_inputs.gd")
const SEA_KINDS := ["seal", "crab"]
func _warmth() -> void:
	var coasts: Array[String] = []
	for def: Dictionary in PlanInputs.build(1, [])["biomes"]:
		if String(def.get("coast", "any")) == "required":
			coasts.append(String(def["id"]))
	_ok(coasts.size() >= 3, "lands that need a coast: %s" % [coasts])
	for climate: String in ["frozen", "warm"]:
		var inputs := PlanInputs.build(4, [], 0, {"world.climate": climate})
		var pl := Planner.new()
		var plan: Dictionary = pl.run(inputs)
		var w := RegionWarmth.new(plan)
		var off := 0.0
		for j in range(0, pl.n, 7):
			for i in range(0, pl.n, 7):
				off = maxf(off, absf(w.at(Vector2(pl._gx(i), pl._gx(j))) - pl.g_t[j * pl.n + i]))
		# (the planner levels the hamlets' ground after it has drawn up its table: 2.6 m there is a tenth of a degree)
		_ok(off < 0.2, "%s: the warmth is the planner's own, %.3f C off at most" % [climate, off])
		var bel := ValleyLandscapeBuilder.new()
		bel.prepare(4, &"temperate_meadow", false)
		var d := RegionDesign.new()
		d.setup(bel, 4, plan, true)
		var lk := RegionBiomeLook.new()
		lk.start(d, true, {})
		var f := RegionFauna.new()
		f.setup(d, lk, 4)
		var bad := _strays(f)
		_ok(bad.is_empty(), "%s region: every beast stands where it is warm or cold enough for it %s" % [climate, bad.slice(0, 4)])
		if climate == "frozen":
			_ok("savanna" in d.biome_ids, "this frozen region is one that was given a savanna (else choose another seed for this row)")
			f.warmth = null
			var was := _strays(f, w)
			_ok(not was.is_empty(), "planted: beasts that do not ask are found on ground too cold for them (%d herds)" % was.size())
		_coast(d.biome_ids, coasts, f)
	_ok(not _shore_ok(["coastal_cliffs"], coasts, {}), "planted: a coast nobody lives on is found")


func _strays(f: RegionFauna, by: RegionWarmth = null) -> Array:
	var w := by if by != null else f.warmth
	var out: Array = []
	for at: Vector2i in _cells(f):
		for g: Dictionary in f.cell_plan(at):
			# (a cell asks at its middle; a herd may stand some steps off it)
			if not RegionFauna.lives_at(f.kinds[String(g["kind"])] as Dictionary, w.at(f.cell_centre(at))):
				out.append("%s at %.1f C" % [g["kind"], w.at(f.cell_centre(at))])
	return out


func _cells(f: RegionFauna) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var a := f.cell_at(-f.design.half, -f.design.half)
	var b := f.cell_at(f.design.half, f.design.half)
	for z in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			out.append(Vector2i(x, z))
	return out


func _shore_ok(lands: Array, coasts: Array[String], met: Dictionary) -> bool:
	for l: Variant in lands:
		if coasts.has(String(l)):
			return SEA_KINDS.any(func(k: String) -> bool: return met.has(k))
	return true


func _coast(lands: Array, coasts: Array[String], f: RegionFauna) -> void:
	var met := {}
	for at: Vector2i in _cells(f):
		for g: Dictionary in f.cell_plan(at):
			met[String(g["kind"])] = true
	_ok(_shore_ok(lands, coasts, met), "a coast in %s has seals or crabs on it (none of these lands is a coast yet)" % [lands])


## What a beast plays, one after the other, asked for `want` over `secs`.
func _plays(c: CreatureCrowd, p: CreatureCrowd.Play, want: String, secs: float) -> PackedStringArray:
	var out: PackedStringArray = []
	for i in int(secs * 20.0):
		var clip := c.by_knees(p, want)
		c.advance(p, clip, 0.05)
		if out.is_empty() or out[-1] != clip:
			out.append(clip)
	return out


func _knees() -> void:
	var c := CreatureCrowd.make("Knees", "camel", [], 2)
	var p := CreatureCrowd.Play.new()
	_ok(_plays(c, p, "stand", 0.5) == PackedStringArray(["stand"]), "a camel that stands, stands")
	var down := _plays(c, p, "sleep", 8.0)
	_ok(down == PackedStringArray(["kneel", "sleep"]), "a camel goes down on its knees to sleep: %s" % [down])
	var up := _plays(c, p, "graze", 8.0)
	_ok(up == PackedStringArray(["rise", "graze"]), "a camel gets up before it feeds: %s" % [up])
	_plays(c, p, "rest", 0.5)
	var half := _plays(c, p, "stand", 10.0)
	_ok(half == PackedStringArray(["kneel", "rise", "stand"]), "a camel disturbed half way ends the one before it begins the other: %s" % [half])
	var q := CreatureCrowd.Play.new()
	_ok(_plays(c, q, "sleep", 1.0) == PackedStringArray(["sleep"]), "a camel first seen lying lies")
	var o := CreatureCrowd.make("NoKnees", "coyote", [], 2)
	var r := CreatureCrowd.Play.new()
	_plays(o, r, "stand", 0.5)
	_ok(_plays(o, r, "sleep", 1.0) == PackedStringArray(["sleep"]), "a beast without the clips just lies down")
	c.free()
	o.free()


## A long body on a hillside: both its ends are on the ground, whichever way it lies.
func _lean() -> void:
	var lean := preload("res://creatures/ground_lean.gd")
	var hill := func(x: float, z: float) -> float: return 0.45 * x - 0.2 * z
	var worst := 0.0
	var level := 0.0
	for i in 12:
		var yaw := TAU * float(i) / 12.0
		var b := Basis(Vector3.UP, yaw) * lean.follow({}, Vector2(3.0, 5.0), yaw, 0.2, true, 0.1, hill)
		for end: Vector3 in [Vector3(0, 0, 0.4), Vector3(0, 0, -0.4), Vector3(0.12, 0, 0), Vector3(-0.12, 0, 0)]:
			var at := b * end
			worst = maxf(worst, absf(at.y - float(hill.call(at.x, at.z))))
			level = maxf(level, absf(float(hill.call((Basis(Vector3.UP, yaw) * end).x, (Basis(Vector3.UP, yaw) * end).z))))
	_ok(worst < 0.03, "a sleeper lies along its slope, %.0f mm off it at the most" % (worst * 1000.0))
	_ok(level > 0.15, "planted: laid level it hangs %.0f mm in the air" % (level * 1000.0))


## Nobody of a herd stands in another.
func _apart(f: RegionFauna) -> void:
	var near := INF
	var asked := 0
	var bad: Array[String] = []
	for c: Vector2i in _cells(f):
		for g: Dictionary in f.cell_plan(c):
			var a := float((f.kinds[String(g["kind"])] as Dictionary).get("apart_m", 0.0))
			if String(g["cls"]) != "ground" or a <= 0.0:
				continue
			var mem: Array = g["m"]
			for i in mem.size():
				for j in i:
					var d := (mem[i]["p"] as Vector2).distance_to(mem[j]["p"] as Vector2) / (a * (0.7 if bool(mem[i].get("kid", false)) else 1.0))
					asked += 1
					near = minf(near, d)
					if d < 0.999:
						bad.append("%s %.2f" % [g["kind"], d])
	_ok(asked > 100 and bad.is_empty(), "%d pairs of a herd, the nearest at %.2f of the room they need %s" % [asked, near, bad.slice(0, 4)])
	var way := Vector2.RIGHT
	_ok(RegionFauna._clear_of([{"p": Vector2.ZERO}], Vector2.ZERO, way, 0.1, 1.6).length() >= 1.6 and RegionFauna._clear_of([{"p": Vector2.ZERO}], Vector2.ZERO, way, 0.1, 0.0).length() < 0.2, "planted: without its room the second ox stands in the first")


## A country that is dunes from end to end, with the real home basin in its middle.
class _DuneLook extends RegionBiomeLook:
	var real: RegionBiomeLook = null

	func weights_at(_pos: Vector3) -> Dictionary:
		return {"desert_dunes": 1.0}

	func fauna_at(_pos: Vector3) -> Dictionary:
		return {}

	func belorgard_weight(x: float, z: float) -> float:
		return real.belorgard_weight(x, z)
