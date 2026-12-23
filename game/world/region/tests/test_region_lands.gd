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


## [ids, shares, the largest whole piece of each as a share of the map] of one world.
static func lands(seed_v: int, size: String, climate: String) -> Array:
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
	var f: Dictionary = p.call("_build_biomes")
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
	return [f["ids"], f["share"], Array(most).map(func(x: int) -> float: return float(x) / float(n * n)), p.half * 2.0 / 1000.0]


func _run() -> void:
	var args := {}
	for a: String in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	var seeds := int(args.get("seeds", "8"))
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
	for size in sizes:
		for climate in climates:
			var few := 99
			var many := 0
			var sum := 0
			var sets := {}
			var least := INF
			var always := {}
			var t0 := Time.get_ticks_msec()
			for s in range(1, seeds + 1):
				var r := lands(s, size, climate)
				var ids: Array = r[0]
				few = mini(few, ids.size())
				many = maxi(many, ids.size())
				sum += ids.size()
				sets[str(ids)] = true
				var odd := 0
				for i in ids.size():
					var id := String(ids[i])
					always[id] = int(always.get(id, 0)) + 1
					if all.has(id):
						all[id][climate] = int(all[id].get(climate, 0)) + 1
					odd += 1 if strange.has(id) else 0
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
			print("L %-7s %-9s lands %d to %d, mean %.1f; %d different sets in %d; smallest whole piece %.2f km2; in every one: %s (%.0f ms a world)" % [size, climate, few, many, float(sum) / seeds,
				sets.size(), seeds, least, every, float(Time.get_ticks_msec() - t0) / seeds])
			print("L         ", always)
			_ok(few >= (5 if size == "tiny" else 7), "%s %s: at least %d lands" % [size, climate, few])
			_ok(sets.size() * 2 >= seeds, "%s %s: worlds differ (%d sets in %d)" % [size, climate, sets.size(), seeds])
	for id2: String in all:
		print("T %-18s %s" % [id2, "  ".join(Array(climates).map(func(c: String) -> String: return "%s %d" % [c, int(all[id2].get(c, 0))]))])
	var never: Array = all.keys().filter(func(k: String) -> bool: return (all[k] as Dictionary).is_empty())
	if seeds >= 20 and climates.size() == 5:
		_ok(never.is_empty(), "every land that needs no coast comes somewhere; never: %s" % str(never))
	_ok(wrong == 0, "no dunes, savanna or jungle below warm, no glacier or tundra above cold (%d)" % wrong)
	_ok(odd_most <= 2 and odd_worlds < worlds, "the strange lands in %d of %d worlds, at most %d in one" % [odd_worlds, worlds, odd_most])
	_ok(smallest > 0.1, "the smallest land's whole piece is %.2f km2 (%s)" % [smallest, small_of])
	print("SUMMARY %s (%d worlds)" % ["PASS" if fails == 0 else "%d FAILED" % fails, worlds])
	quit(0 if fails == 0 else 1)
