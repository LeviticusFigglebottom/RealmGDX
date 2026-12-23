extends SceneTree
## The long form of the walked valley's soak (docs/WORLD_VITALITY.md section P2): a year of Belorgard with nobody and
## with a scripted player (valley_soak.gd), the Chronicle's own fire on day 30, the bands S1..S13 evaluated and a
## report printed: the bands table, monthly rows and the run time. Not in CI (a year takes minutes); the CI form is
## test_walked_valley_soak.gd (a quarter-year).
##   godot --headless --path game --script res://tests/world/valley_soak_year.gd -- [--days=365] [--seed=42] [--fire=30]
##     [--only=quiet|player] [--every=30 (days between the printed rows)]
## Exit code = bands missed.

const Soak := preload("res://tests/world/valley_soak.gd")


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var days := 365
	var seed_v := 42
	var fire := 30
	var only := ""
	var every := 30
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--days="):
			days = int(a.get_slice("=", 1))
		elif a.begins_with("--seed="):
			seed_v = int(a.get_slice("=", 1))
		elif a.begins_with("--fire="):
			fire = int(a.get_slice("=", 1))
		elif a.begins_with("--only="):
			only = a.get_slice("=", 1)
		elif a.begins_with("--every="):
			every = maxi(1, int(a.get_slice("=", 1)))
	var t0 := Time.get_ticks_msec()
	var q := {}
	var p := {}
	if only != "player":
		q = Soak.run({"days": days, "player": false, "seed": seed_v, "fire_day": fire, "verbose": true})
	if only != "quiet":
		p = Soak.run({"days": days, "player": true, "seed": seed_v, "fire_day": fire, "verbose": true})
	var misses := 0
	var res: Array = []
	for r: Dictionary in [q, p]:
		if r.is_empty():
			continue
		if not bool(r.get("ok", false)):
			print("BOOT FAILED: ", r.get("error", ""))
			quit(1)
			return
		var b := Soak.check_bands(r, q if r == p and not q.is_empty() else {})
		res.append(b)
		print("== %s: run time %s usec" % ["player" if bool(r.player) else "quiet", str(r.usec)])
		if bool(r.player):
			print("   deeds: %s" % str(r.deeds))
		for c: Dictionary in b:
			print("   %s %s  %s" % ["ok  " if bool(c.ok) else "MISS", String(c.id), String(c.detail)])
			if not bool(c.ok):
				misses += 1
		print("   month | town pressure / mood | mean mood (sd, at clamp) | reasons | events info rels journal handled dirty | rumours fresh / facts / age d | prices | player")
		for x: Dictionary in r.samples:
			if int(x.day) % every != 0 and int(x.day) != 1 and int(x.day) != fire + 1 and int(x.day) != days:
				continue
			var pr: PackedStringArray = []
			for g: Variant in (x.prices as Dictionary).keys():
				pr.append("%s %.2f" % [String(g), float(x.prices[g])])
			var pl := ""
			if x.has("player"):
				var pp: Dictionary = x.player
				pl = "standing %d trust %d rank %d coin %d op %.0f (%d known, +%d/-%d) fame %d estate %s journal %d" % [int(pp.standing), int(pp.trust), int(pp.rank), int(pp.coin),
					float(pp.op_mean), int(pp.op_known), int(pp.op_pos), int(pp.op_neg), int(pp.fame), str(int(pp.estate) != 0), int(pp.journal)]
			print("   d%d | %d / %d | %.1f (%.1f, %.2f) | %s | %d %d %d %d %d %d | %d / %d / %.1f | %s | %s" % [int(x.day), int(x.town_pressure), int(x.town_mood),
				float(x.mood_mean), float(x.mood_sd), float(x.mood_clamped), str(x.reasons), int(x.events), int(x.info_rows), int(x.rel_rows),
				int(x.journal), int(x.handled), int(x.dirty), int(x.info_fresh), int(x.facts_in_circulation), float(x.info_age_mean_days),
				", ".join(pr), pl])
		print("   saves: ")
		for sv: Dictionary in r.saves:
			print("     d%d people %d B, store snapshot %d B, extended %d B, surfaces %d B, static mem %.1f MB, objects %d" % [int(sv.day), int(sv.people_json),
				int(sv.store_snapshot), int(sv.extended), int(sv.surfaces_json), float(sv.static_mem) / 1048576.0, int(sv.objects)], " notices %d B quest log %d B " % [int(sv.get("notices", 0)), int(sv.get("quest_log", 0))], str(sv.get("parts", {})))
	if not res.is_empty():
		print("== bands table rows (quiet / player):")
		print(Soak.band_rows(res))
	print("== whole run %d s, %d bands missed" % [(Time.get_ticks_msec() - t0) / 1000, misses])
	quit(misses)
