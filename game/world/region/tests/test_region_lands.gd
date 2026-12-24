extends SceneTree
## Which lands the worlds have (region_planner.gd _choose_lands): counted over many seeds, climates and sizes. Enough of them for
## the size, not the same in every seed, none in a climate that has no ground for it, the strange ones seldom and never more than
## two, every one with a coherent piece worth walking, and every land that needs no coast somewhere.
##   godot --headless --path game --script res://world/region/tests/test_region_lands.gd -- [seeds=40] [sizes=tiny,medium] [climates=cold,hot]

const Planner := preload("res://world/region/region_planner.gd")
const Inputs := preload("res://world/region/region_plan_inputs.gd")
const HOT := ["desert_dunes", "savanna", "jungle"]             # these belong to warm and hot worlds,
const FROST := ["glacier", "tundra"]                           # these to cold ones

var fails := 0


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	fails += 0 if c else 1


func _initialize() -> void:
	_run.call_deferred()


const ONE_STEP_C := 10.0               # from one climate to the next the mean goes up by 9 to 13 degrees
static var _bands := {}               # land -> its temperatures   # op_lint: static ok, the main thread's


## How many degrees a climate's mean lies outside a land's own temperatures.
static func _off_climate(id: String, climate: String) -> float:
	if _bands.is_empty():
		for d: Dictionary in Inputs.build(1, [], 0, {})["biomes"]:
			_bands[String(d["id"])] = d["temperature_c"]
	var b: Array = _bands.get(id, [-99.0, 99.0])
	var c := float({"frozen": -14.0, "cold": -4.0, "temperate": 9.0, "warm": 18.0, "hot": 27.0}[climate])
	return maxf(maxf(float(b[0]) - c, c - float(b[1])), 0.0)


static func planner(seed_v: int, size: String, climate: String) -> RefCounted:
	var p: RefCounted = Planner.new()
	var given := Inputs.build(seed_v, [], 0, {"world.size": size, "world.climate": climate})
	p.seed = seed_v
	p.knobs = given["knobs"]
	p.rules = given["rules"]
	p.basin = given["basin"]
	p.biome_defs = given["biomes"]
	p._overlays = given.get("overlays", [])
	p._reach_in = given.get("basin_reach", {})
	p.call("_setup_extent")
	p.call("_build_river")
	p.call("_build_elevation")
	p.set_meta("f", p.call("_build_biomes"))
	return p


## [ids, shares, the largest whole piece of each as a share of the map, side in km, wet share, usual lands there is ground for,
## the share where a land is the only one that can stand] of one world.
static func lands(seed_v: int, size: String, climate: String) -> Array:
	var p := planner(seed_v, size, climate)
	var f: Dictionary = p.get_meta("f")
	var n := int(f["n"])
	var dom: PackedInt32Array = p.g_dom
	var seen := PackedByteArray()
	seen.resize(n * n)
	var most := PackedInt32Array()
	most.resize((f["ids"] as Array).size())
	for o in n * n:
		if seen[o] == 1:
			continue
		var b := dom[o]
		var q := PackedInt32Array([o])
		seen[o] = 1
		var h := 0
		while h < q.size():
			var c := q[h]
			h += 1
			for e: int in [c - 1 if c % n > 0 else -1, c + 1 if c % n < n - 1 else -1, c - n, c + n]:
				if e >= 0 and e < n * n and seen[e] == 0 and dom[e] == b:
					seen[e] = 1
					q.append(e)
		most[b] = maxi(most[b], q.size())
	return [f["ids"], f["share"], Array(most).map(func(x: int) -> float: return float(x) / float(n * n)), p.half * 2.0 / 1000.0,
		float(Array(p.g_r).filter(func(v: float) -> bool: return v >= 0.7).size()) / float(n * n), int(p.stats.get("lands_fit", 0)), p.stats.get("lands_alone", {})]


## What the planner gives the lands to choose from: height, warmth, rain and way to water at 2, 25, 50, 75, 98 and 100 %, and how
## many per cent of the ground suit each land, a number per seed.
func _fields(size: String, climate: String, seeds: int) -> void:
	var suits := {}
	var q := {"height": [], "warmth": [], "rain": [], "to water": []}
	for s in range(1, seeds + 1):
		var p := planner(s, size, climate)
		for o in range(0, (p.g_e as PackedFloat64Array).size(), 7):
			(q["height"] as Array).append(p.g_e[o])
			(q["warmth"] as Array).append(p.g_t[o])
			(q["rain"] as Array).append(p.g_r[o])
			(q["to water"] as Array).append(p.g_redge[o])
		for d: Dictionary in p.biome_defs:
			if String(d["coast"]) == "required":
				continue
			var fits: Array = []
			var quality: Array = []
			p.call("_biome_scores", d, 1.0, 0.75, 450.0, 4, null, fits, quality)
			var k := 0
			for f: float in fits:
				k += int(f >= 0.6)
			var id := String(d["id"])
			if not suits.has(id):
				suits[id] = []
			(suits[id] as Array).append(roundi(100.0 * k / fits.size()))
	for key: String in q:
		var a: Array = q[key]
		a.sort()
		q[key] = [0.02, 0.25, 0.5, 0.75, 0.98, 1.0].map(func(u: float) -> float: return snappedf(a[int(u * (a.size() - 1))], 0.01))
	print("Q %s %s %s" % [size, climate, q])
	for id2: String in suits:
		print("S %s %s %s %s" % [size, climate, id2, suits[id2]])


func _run() -> void:
	var args := {}
	for a: String in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	if args.has("fields"):
		for size0: String in String(args.get("sizes", "medium")).split(","):
			for climate0: String in String(args.get("climates", "frozen,cold,temperate,warm,hot")).split(","):
				_fields(size0, climate0, int(args["fields"]))
		quit()
		return
	var seeds := int(args.get("seeds", "40"))
	var sizes := String(args.get("sizes", "tiny,medium")).split(",")
	var climates := String(args.get("climates", "frozen,cold,temperate,warm,hot")).split(",")
	var rb: Dictionary = Inputs.build(1, [])["rules"]["biomes"]
	var strange: Array = rb["strange"]
	var all := {}                              # id -> {climate: worlds}
	for d: Dictionary in Inputs.load_biomes():
		if String(d["coast"]) != "required":
			all[String(d["id"])] = {}
	var worlds := 0
	var smallest := INF
	var small_of := ""
	var odd_worlds := 0
	var odd_most := 0
	var wrong := 0
	var far_off := 0.0
	var far_what := ""
	var widest := 0.0
	var widest_of := ""
	var widest_at: Array = []
	var odd_wide := 0.0
	var odd_of := ""
	var wet := {}                              # climate -> [worlds with a wet side, those with fen, those with lakeland]
	for size in sizes:
		for climate in climates:
			var few := 99
			var least_all := 99
			var many := 0
			var fit_sum := 0
			var sum := 0
			var sets := {}
			var least := INF
			var always := {}
			var t0 := Time.get_ticks_msec()
			for s in range(1, seeds + 1):
				var r := lands(s, size, climate)
				var ids: Array = r[0]
				few = mini(few, ids.size() if ids.size() < int(r[5]) else 99)      # fewer than it could have
				least_all = mini(least_all, ids.size())
				many = maxi(many, ids.size())
				sum += ids.size()
				sets[str(ids)] = int(sets.get(str(ids), 0)) + 1
				fit_sum += int(r[5])
				var odd := 0
				var wt: Array = wet.get(climate, [0, 0, 0])
				if float(r[4]) >= 0.2:
					wt[0] += 1
					wt[1] += 1 if ids.has("fen") else 0
					wt[2] += 1 if ids.has("lakeland") else 0
				wet[climate] = wt
				for i in ids.size():
					var id := String(ids[i])
					always[id] = int(always.get(id, 0)) + 1
					if all.has(id):
						all[id][climate] = int(all[id].get(climate, 0)) + 1
					odd += 1 if strange.has(id) else 0
					var sh := float(r[1][i]) - float((r[6] as Dictionary).get(id, 0.0))      # beyond what is its alone
					if strange.has(id) and sh > odd_wide:
						odd_wide = sh
						odd_of = "%s in %s %s seed %d" % [id, size, climate, s]
					elif not strange.has(id) and ids.size() > 4 and sh > widest:
						widest = sh
						widest_at = [s, size, climate]
						widest_of = "%s in %s %s seed %d" % [id, size, climate, s]
					var how_far := _off_climate(id, climate)
					if how_far > far_off:
						far_off = how_far
						far_what = "%s in %s %s seed %d" % [id, size, climate, s]
					wrong += 1 if HOT.has(id) and climate in ["frozen", "cold", "temperate"] or FROST.has(id) and climate in ["temperate", "warm", "hot"] else 0
					if all.has(id) and i < (r[2] as Array).size():
						var km2 := float(r[2][i]) * float(r[3]) * float(r[3])
						least = minf(least, km2)
						if km2 < smallest:
							smallest = km2
							small_of = "%s in %s %s seed %d" % [id, size, climate, s]
				odd_worlds += 1 if odd > 0 else 0
				odd_most = maxi(odd_most, odd)
				worlds += 1
			var every: Array = always.keys().filter(func(k: String) -> bool: return int(always[k]) == seeds)
			print("L %-7s %-9s lands %d to %d, mean %.1f; %d different sets in %d; smallest whole piece %.2f km2; in every one: %s (%.0f ms a world)" % [size, climate, least_all, many, float(sum) / seeds,
				sets.size(), seeds, least, every, float(Time.get_ticks_msec() - t0) / seeds])
			print("L         ", always, "; ground for %.1f usual ones on the mean" % (float(fit_sum) / seeds))
			var often: Array = sets.keys()
			often.sort_custom(func(a: String, b: String) -> bool: return int(sets[a]) > int(sets[b]))
			print("L         most often: ", often.slice(0, 3).map(func(k: String) -> String: return "%d x %s" % [sets[k], k]))
			# On the mean what a player should find; the least where a dry or frozen world honestly has little to choose from.
			var want: Array = {"frozen": [4, 4.0], "cold": [4, 5.0], "hot": [5, 7.0]}.get(climate, [7, 7.0])
			var off := 2 if size == "tiny" else 1 if size == "small" else 0
			_ok(few >= int(want[0]) - off and float(sum) / seeds >= float(want[1]) - off, "%s %s: %d lands and more where there is ground for more, %.1f on the mean (%d and %.0f wanted)" % [size, climate, few, float(sum) / seeds, int(want[0]) - off, float(want[1]) - off])
			_ok(sets.size() * 8 >= seeds * 3 if climate != "frozen" else sets.size() > 1, "%s %s: worlds differ (%d sets in %d)" % [size, climate, sets.size(), seeds])
	for id2: String in all:
		print("T %-18s %s" % [id2, "  ".join(Array(climates).map(func(c: String) -> String: return "%s %d" % [c, int(all[id2].get(c, 0))]))])
	var never: Array = all.keys().filter(func(k: String) -> bool: return (all[k] as Dictionary).is_empty())
	if seeds >= 20 and climates.size() == 5:
		_ok(never.is_empty(), "every land that needs no coast comes somewhere; never: %s" % str(never))
	_ok(wrong == 0, "no dunes, savanna or jungle below warm, no glacier or tundra above cold (%d)" % wrong)
	_ok(far_off <= ONE_STEP_C, "no land more than one step of warmth from its world: %.0f degrees at most (%s)" % [far_off, far_what])
	_ok(_off_climate("savanna", "frozen") > ONE_STEP_C and _off_climate("glacier", "temperate") > ONE_STEP_C, "the rule itself: savanna in a frozen world, a glacier in a temperate one, are caught")
	_ok(odd_most <= 2 and odd_worlds < worlds, "the strange lands in %d of %d worlds, at most %d in one" % [odd_worlds, worlds, odd_most])
	_ok(smallest > (0.08 if "tiny" in sizes or "small" in sizes else 0.1), "the smallest land's whole piece is %.2f km2 (%s)" % [smallest, small_of])
	print("W worlds with a wet side [all, fen, lakeland]: ", wet)
	for wc: String in ["cold", "temperate"]:
		if wet.has(wc) and int(wet[wc][0]) >= 12:
			_ok(int(wet[wc][1]) * 4 >= int(wet[wc][0]), "%s: a fen in %d of %d worlds with a wet side" % [wc, wet[wc][1], wet[wc][0]])
			_ok(int(wet[wc][2]) > 0, "%s: lakeland in %d of %d worlds with a wet side" % [wc, wet[wc][2], wet[wc][0]])
	_ok(odd_wide <= 0.22, "a strange land is a place in its country: %.2f of it at most (%s)" % [odd_wide, odd_of])
	var why := ""
	if widest > 0.5:
		var wp := planner(int(widest_at[0]), String(widest_at[1]), String(widest_at[2]))
		why = " %s %s %s" % [wp.get_meta("f")["ids"], wp.get_meta("f")["share"], wp.stats]
	_ok(widest <= 0.5, "no land takes half a country of five lands and more: %.2f (%s)%s" % [widest, widest_of, why])
	print("SUMMARY %s (%d worlds)" % ["PASS" if fails == 0 else "%d FAILED" % fails, worlds])
	quit(0 if fails == 0 else 1)
