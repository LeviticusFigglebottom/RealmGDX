extends SceneTree
## Lane S sampler (brief item 6): plans N site dungeons over kinds, tiers and seeds, furnishes them, places secrets,
## puzzles and pacing, builds and walks the first level of the first W of them, and writes a Markdown report of
## variety, repeats and faults. Exit 1 on any fault (unfair secret, unproved puzzle, missing pacing beat, failed
## walk, room without purpose).
## godot --headless --path game --script res://world/dungeons/tools/s_sampler.gd -- --n 200 --walk 26 --out <file.md>

var N := 200
var WALK := 26
var OUT := ""
var DENS := 0          # cloud DB: every DENS-th sample is planned as a den (size band; 0 = only by the kinds' shares)


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size() - 1:
		match a[i]:
			"--n": N = int(a[i + 1])
			"--walk": WALK = int(a[i + 1])
			"--out": OUT = a[i + 1]
			"--dens": DENS = int(a[i + 1])
	call_deferred("_run")


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	var lib := RoomBlueprints.library()
	var RU := SiteDungeonPlanner.rules()
	var TH := SiteDungeonPlanner.theme_kinds()
	var knobs := DungeonRoster.resolve_knobs({})
	var kinds: Array = (TH.kinds as Dictionary).keys()
	kinds.sort()
	var biomes := ["mixed_forest", "fen", "alpine", "ashlands", "desert_dunes", "coastal_cliffs", "deepwood", "glacier"]
	var faults: Array[String] = []
	var per_kind := {}
	var bp_use := {}
	var purpose_use := {}
	var stories := {}
	var adj_repeat := 0
	var adj_pairs := 0
	var fit := {ok = 0, under = 0, over = 0, none = 0}
	var puzzles_n := 0
	var fam_use := {}
	var pace_missing := {}
	var walk_ok := 0
	var walk_n := 0
	var secrets_n := 0
	var ramp_down := 0
	var near := {near_ok = 0, near_n = 0, far_ok = 0, far_n = 0}
	var band_n := {}
	for i in N:
		var kind: String = kinds[i % kinds.size()]
		var tier := 1 + (i / kinds.size()) % 6
		var seed := 50021 + i * 1000003
		var biome: String = biomes[(i * 7) % biomes.size()]
		var rec := SiteDungeonRecord.from_dict({site_id = "s%d" % i, seed = seed, kind = kind, tier = tier, biome = biome})
		if DENS > 0 and i % DENS == DENS - 1:
			rec["size"] = "den"
		var p := SiteDungeonPlanner.plan(rec, knobs, RU, TH)
		band_n[String(p.get("size", ""))] = int(band_n.get(String(p.get("size", "")), 0)) + 1
		var f := SiteFurnish.furnish(p, lib)
		var sec := SiteSecrets.plan_secrets(p, f)
		var pz := SitePuzzles.generate(p)
		var pc := SitePacing.pace(p, pz)
		var K: Dictionary = per_kind.get(kind, {n = 0, rooms = 0, bps = {}, purposes = {}})
		K.n += 1
		stories[String(f.story_line)] = true
		var chk := SiteSecrets.check(p, sec)
		if not bool(chk.ok):
			faults.append("%s seed %d: secrets %s" % [kind, seed, str(chk.faults)])
		secrets_n += ((p.mission as Dictionary).get("secrets", []) as Array).size()
		var pchk := SitePuzzleSolver.check(p, pz)
		if not bool(pchk.get("ok", false)):
			faults.append("%s seed %d: puzzles %s" % [kind, seed, str(pchk.get("violations", [])).left(200)])
		for q: Dictionary in pz.puzzles:
			puzzles_n += 1
			fam_use[String(q.family)] = int(fam_use.get(String(q.family), 0)) + 1
		for m: String in pc.missing:
			pace_missing[m] = int(pace_missing.get(m, 0)) + 1
			faults.append("%s seed %d tier %d: no %s beat" % [kind, seed, tier, m])
		if int(pc.ramp[1]) < int(pc.ramp[0]):
			ramp_down += 1
		var pr := SiteProgramme.pair_report(p, lib, SiteProgramme.assign(p, lib))
		for k: String in near:
			near[k] = int(near[k]) + int(pr[k])
		var levels: Array = p.levels
		for li in levels.size():
			var L: Dictionary = levels[li]
			var fr: Dictionary = (f.levels[li] as Dictionary).rooms
			for id: Variant in fr:
				var r: Dictionary = fr[id]
				K.rooms += 1
				if String(r.purpose) == "":
					faults.append("%s seed %d: room %s has no purpose" % [kind, seed, id])
				(K.purposes as Dictionary)[String(r.purpose)] = true
				purpose_use[String(r.purpose)] = int(purpose_use.get(String(r.purpose), 0)) + 1
				if String(r.blueprint) == "":
					fit.none += 1
				else:
					fit[String(r.fit)] = int(fit.get(String(r.fit), 0)) + 1
					(K.bps as Dictionary)[String(r.blueprint)] = true
					bp_use[String(r.blueprint)] = int(bp_use.get(String(r.blueprint), 0)) + 1
			for e: Dictionary in L.edges:
				var ra: Dictionary = fr.get(String(e.a), {})
				var rb: Dictionary = fr.get(String(e.b), {})
				if String(ra.get("blueprint", "")) == "" or String(rb.get("blueprint", "")) == "":
					continue
				adj_pairs += 1
				if String(ra.blueprint) == String(rb.blueprint) and String(ra.variant) == String(rb.variant) and String(ra.purpose) != "" and not String(ra.purpose).contains("crossing") and not String(ra.purpose).contains("junction"):
					adj_repeat += 1
		per_kind[kind] = K
		if i < WALK:
			walk_n += 1
			var built := SiteDungeonBuilder.build_level(p, 0)
			var w := SiteDungeonWalk.lint(built, p, 0)
			if bool(w.get("ok", false)):
				walk_ok += 1
			else:
				faults.append("%s seed %d: level 0 walk lint %s" % [kind, seed, str(w.get("violations", w.get("faults", []))).left(200)])
	var lines: Array[String] = []
	lines.append("# Lane S sample: %d site dungeons" % N)
	lines.append("")
	lines.append("Generated by `game/world/dungeons/tools/s_sampler.gd -- --n %d --walk %d` (default `dungeon.*` knobs; kinds in turn, tiers 1-6, eight biomes). %d ms." % [N, WALK, Time.get_ticks_msec() - t0])
	lines.append("")
	lines.append("Size bands: %s." % str(band_n))
	lines.append("")
	lines.append("## Faults: %d" % faults.size())
	for x: String in faults.slice(0, 40):
		lines.append("- " + x)
	lines.append("")
	lines.append("## Variety")
	lines.append("")
	lines.append("| kind | dungeons | rooms | purposes used | blueprints used |")
	lines.append("|---|---|---|---|---|")
	for k: String in kinds:
		var K: Dictionary = per_kind.get(k, {n = 0, rooms = 0, bps = {}, purposes = {}})
		lines.append("| %s | %d | %d | %d | %d |" % [k, K.n, K.rooms, (K.purposes as Dictionary).size(), (K.bps as Dictionary).size()])
	lines.append("")
	lines.append("- One-line stories: %d different over %d dungeons." % [stories.size(), N])
	lines.append("- Blueprints used: %d of %d in the library; rooms by fit: %s (`under`: the generated room is smaller than the blueprint's smallest size, see item 3)." % [bp_use.size(), (lib.blueprints as Array).size(), str(fit)])
	lines.append("- Repeats: %d of %d neighbouring room pairs share blueprint and variant (crossings left out)." % [adj_repeat, adj_pairs])
	lines.append("- Programme pairs: near held %d/%d, far held %d/%d." % [near.near_ok, near.near_n, near.far_ok, near.far_n])
	lines.append("- Secrets: %d; puzzles: %d, by family %s." % [secrets_n, puzzles_n, str(fam_use)])
	lines.append("- Pacing beats missing: %s (of %d dungeons)." % [str(pace_missing), N])
	lines.append("- Danger along the spine falls from the first half to the second in %d dungeons (reported, not a fault: a guarded gate is a fair start)." % ramp_down)
	lines.append("- Walk lint on level 0 of the first %d: %d clean." % [walk_n, walk_ok])
	var top := bp_use.keys()
	top.sort_custom(func(a: Variant, b: Variant) -> bool: return int(bp_use[a]) > int(bp_use[b]))
	lines.append("- Most used blueprints: %s." % ", ".join(top.slice(0, 8).map(func(x: Variant) -> String: return "%s %d" % [x, bp_use[x]])))
	var txt := "\n".join(lines) + "\n"
	print(txt)
	if OUT != "":
		var fh := FileAccess.open(OUT, FileAccess.WRITE)
		if fh != null:
			fh.store_string(txt)
			fh.close()
	quit(1 if not faults.is_empty() else 0)
