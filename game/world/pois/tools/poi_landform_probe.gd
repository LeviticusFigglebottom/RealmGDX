extends SceneTree
## Where the places of interest stand once the landforms are in the ground (docs/cloud/l/POIS.md, "Landforms"): over
## seeds and forced biome mixes (landform_probe.forced_plan), every placement fault (water, road, cliff, edge, bounds)
## and, with fit=1, the grown set pieces against the page ground (floating, buried columns). Headless:
##   godot --headless --path game --script res://world/pois/tools/poi_landform_probe.gd -- [seeds=1,2,3] [mixes=a,b] [fit=1]

const Probe := preload("res://world/region/tools/landform_probe.gd")
const Check := preload("res://world/pois/tests/poi_place_check.gd")
const MIXES := ["default", "badlands", "desert_dunes", "alpine", "fen", "lakeland", "coastal_cliffs", "redrock_canyon", "highland_moor", "badlands|lakeland"]


func _initialize() -> void:
	var args := {}
	for a: String in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv.size() == 2:
			args[kv[0]] = kv[1]
	var seeds: Array = []
	for s: String in String(args.get("seeds", "1,2,3,4,5,6")).split(","):
		seeds.append(int(s))
	var mixes: Array = MIXES if not args.has("mixes") else Array(String(args["mixes"]).split(","))
	var do_fit := String(args.get("fit", "0")) == "1"
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(null, 0, {"region": true, "build_visuals": false, "build_dungeon": false, "build_nav": false})
	var rg: RegionPager = vw.region
	var totals := {}
	var places := 0
	var faults: Array = []
	var fit_tot := {"columns": 0, "floating": 0, "buried": 0, "places_floating": 0, "places_buried": 0}
	var kinds := {}
	var shore := {"lake": 0, "river": 0}
	var grow_ms := {}
	var at_caves := {}
	var cave_kind_n := {}
	for mix: String in mixes:
		var mix_places := 0
		var mix_faults := 0
		for sd: int in seeds:
			var plan := RegionDesign.make_plan(sd)
			if mix != "default":
				var ids := Array(mix.split("|"))
				plan = Probe.forced_plan(plan, ids, 0.0 if ids.size() > 1 else 0.0)
			var d := Probe.design_for(vw.landscape, sd, plan, rg.use_native)
			var recs := PoiSetpiecePlan.records(d)
			mix_places += recs.size()
			for st: Dictionary in recs:
				var kind := String(st["poi"]["kind"])
				kinds[kind] = int(kinds.get(kind, 0)) + 1
				if kind == "shipwreck":
					shore["lake" if String(st.get("shore_of", "river")) == "lake" else "river"] += 1
				if (PoiSetpieceGrammar.kind_def(kind).get("cave", {}) as Dictionary).size() > 0:
					cave_kind_n[kind] = int(cave_kind_n.get(kind, 0)) + 1
					if st.has("cave"):
						at_caves[kind] = int(at_caves.get(kind, 0)) + 1
				var why := Check.fault(d, st)
				if why != "":
					mix_faults += 1
					var cat := why.split(":")[0].split(" at ")[0]
					totals[cat] = int(totals.get(cat, 0)) + 1
					faults.append("%s seed %d %s: %s" % [mix, sd, st["id"], why])
				if do_fit:
					var t0 := Time.get_ticks_usec()
					var f := Check.fit(d, st)
					var ms := (Time.get_ticks_usec() - t0) / 1000.0
					grow_ms[kind] = maxf(float(grow_ms.get(kind, 0.0)), ms)
					fit_tot["columns"] += int(f["columns"])
					fit_tot["floating"] += int(f["floating"])
					fit_tot["buried"] += int(f["buried"])
					if int(f["floating"]) > 0:
						fit_tot["places_floating"] += 1
						faults.append("%s seed %d %s: floating %d cols, worst gap %.2f m" % [mix, sd, st["id"], f["floating"], f["worst_gap"]])
					if int(f["buried"]) > 0:
						fit_tot["places_buried"] += 1
						faults.append("%s seed %d %s: buried %d cols, worst %.2f m" % [mix, sd, st["id"], f["buried"], f["worst_bury"]])
		places += mix_places
		print("MIX %-18s %3d places over %d seeds, %d placement faults" % [mix, mix_places, seeds.size(), mix_faults])
	for f2: String in faults:
		print("  FAULT ", f2)
	print("PLACES %d  FAULTS %s" % [places, JSON.stringify(totals)])
	print("KINDS ", JSON.stringify(kinds))
	print("SHIPWRECKS ", JSON.stringify(shore))
	print("CAVES at a mouth %s of %s" % [JSON.stringify(at_caves), JSON.stringify(cave_kind_n)])
	if do_fit:
		print("FIT ", JSON.stringify(fit_tot))
		print("GROW_MS_WORST ", JSON.stringify(grow_ms))
	quit()
