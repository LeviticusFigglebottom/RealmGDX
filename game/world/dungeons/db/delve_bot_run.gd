class_name DelveBotRun
extends RefCounted
## The proof bots' harness (docs/cloud/db/BOTS.md): which samples to play (every kind of the theme's kinds.json x
## every size band of site_rules.json, or the bots' fallback bands while there are none, x the skills), the session
## they play in (booted once, the delve setting as a parameter when that knob exists), the run of every sample by
## every skill on the same plan (one site id per skill, so each starts fresh), the bands (DelveBotBands) and the faults
## ("unfair", "dull"), and the table for BOTS.md. New kinds, sizes and settings in the data are picked up with no
## code change.
##   DelveBotRun.config()                    bots.json
##   DelveBotRun.kinds() / sizes() / settings()
##   DelveBotRun.sample(mode, cfg)           [{kind, size, tier, seed, minutes_band}]
##   DelveBotRun.boot(setting)               a booted ValleySession (slot 0), the setting set when the knob exists
##   DelveBotRun.play(world, rows, cfg, setting, on_row)   every row x every skill -> result rows
##   DelveBotRun.table_md(results) / faults(results, cfg) / summary(results)

const CFG_REL := "dungeons/db/bots.json"
const SETTINGS_REL := "dungeons/db/delve_settings.json"
const SETTING_KNOB := "dungeon.delve_setting"
const _JourneyKnobs = preload("res://core/journey_knobs.gd")


static func config() -> Dictionary:
	var v: Variant = DataRoot.load_json(CFG_REL)
	return v if v is Dictionary else {}


static func kinds() -> Array:
	var ks: Array = (SiteDungeonPlanner.theme_kinds().get("kinds", {}) as Dictionary).keys()
	ks.sort()
	return ks


## Size bands in order: [{id, tiers: [lo, hi], minutes: [lo, hi] or []}]. site_rules.json size_bands when it has
## them, else bots.json sizes_fallback.
static func sizes(cfg: Dictionary = {}, rules_over: Dictionary = {}) -> Array:
	var RU := rules_over if not rules_over.is_empty() else SiteDungeonPlanner.rules()
	var B: Dictionary = RU.get("size_bands", {})
	if B.is_empty():
		B = (cfg if not cfg.is_empty() else config()).get("sizes_fallback", {})
	var out: Array = []
	for id: Variant in B.get("order", []):
		var b: Dictionary = B.get(String(id), {})
		var tiers: Array = b.get("tiers", [1, 1])
		out.append({id = String(id), tiers = [int(tiers[0]), int(tiers[1])], minutes = b.get("minutes", []),
			own = RU.has("size_bands")})
	return out


## The delve settings document ({} when the data has none yet) and its ids in order.
static func settings_doc() -> Dictionary:
	if not FileAccess.file_exists(DataRoot.path(SETTINGS_REL)):
		return {}
	var v: Variant = DataRoot.load_json(SETTINGS_REL)
	return v if v is Dictionary else {}


static func settings() -> Array:
	return (settings_doc().get("order", []) as Array).duplicate()


static func setting_row(id: String) -> Dictionary:
	var d := settings_doc()
	if d.is_empty():
		return {}
	var use := id if id != "" else String(d.get("default", ""))
	return (d.get("settings", {}) as Dictionary).get(use, {})


## True when the config schema has the delve setting knob (then the session is booted with it).
static func has_setting_knob() -> bool:
	var v: Variant = DataRoot.load_json(DataRoot.schema_path())
	return JSON.stringify(v).contains("\"%s\"" % SETTING_KNOB)


## The samples of a mode: {kind, size, tier, seed, minutes_band}. `ci`: the first `kinds` kinds (rotated by
## kind_offset) at the lowest tier of each named size that exists, plus the `extra` rows; `full`: every kind x size.
## opts: kinds (only these), seeds, all_kinds (instead of the theme's: tests), rules (instead of site_rules: tests).
static func sample(mode: String, cfg: Dictionary, opts: Dictionary = {}) -> Array:
	var S: Dictionary = (cfg.get("sample", {}) as Dictionary).get(mode, {})
	var ks: Array = opts.get("all_kinds", kinds())
	var bands := sizes(cfg, opts.get("rules", {}))
	var by_id := {}
	for b: Dictionary in bands:
		by_id[String(b.id)] = b
	var seeds: Array = opts.get("seeds", S.get("seeds", [1]))
	var rows: Array = []
	var only_kinds: Array = opts.get("kinds", [])
	if mode == "ci":
		var n := mini(int(S.get("kinds", 4)), ks.size())
		var off := int(S.get("kind_offset", 0))
		var pick: Array = []
		for i in n:
			pick.append(ks[(i + off) % ks.size()])
		for k: String in pick:
			for sz: Variant in S.get("sizes", []):
				if by_id.has(String(sz)):
					for sd_v: Variant in seeds:
						rows.append(_row(k, by_id[String(sz)], int((by_id[String(sz)] as Dictionary).tiers[0]), int(sd_v)))
		# no named size exists yet (before size bands): the first band stands in
		if rows.is_empty() and not bands.is_empty():
			for k: String in pick:
				for sd_v: Variant in seeds:
					rows.append(_row(k, bands[0], int((bands[0] as Dictionary).tiers[0]), int(sd_v)))
		for ex: Variant in S.get("extra", []):
			var e: Array = ex
			var bid := String(e[1])
			if by_id.has(bid) and not ks.is_empty():
				for sd_v: Variant in seeds:
					rows.append(_row(String(ks[int(e[0]) % ks.size()]), by_id[bid], int((by_id[bid] as Dictionary).tiers[0]), int(sd_v)))
	else:
		for k: String in ks:
			if not only_kinds.is_empty() and not only_kinds.has(k):
				continue
			for b: Dictionary in bands:
				if not (opts.get("sizes", []) as Array).is_empty() and not (opts.get("sizes", []) as Array).has(String(b.id)):
					continue
				var tiers: Array = [int(b.tiers[0])]
				if bool(S.get("both_ends", false)) and int(b.tiers[1]) != int(b.tiers[0]):
					tiers.append(int(b.tiers[1]))
				for tr: int in tiers:
					for sd_v: Variant in seeds:
						rows.append(_row(k, b, tr, int(sd_v)))
	return rows


static func _row(kind: String, band: Dictionary, tier: int, seed_v: int) -> Dictionary:
	return {kind = kind, size = String(band.id), tier = tier, seed = seed_v, minutes_band = band.get("minutes", []),
		size_own = bool(band.get("own", false))}


## The planner's plan for a sample row, as the region would ask it (SiteDungeonRecord, the journey's dungeon knobs).
static func plan_of(row: Dictionary, knobs: Dictionary) -> Dictionary:
	var seed_v := (RealmRng.hash_string("%s|%s|%d|%d" % [row.kind, row.size, int(row.tier), int(row.seed)]) & 0x3fffffff) + 1
	var rec := SiteDungeonRecord.from_dict({site_id = "bot_%s_%s_t%d_s%d" % [row.kind, row.size, int(row.tier), int(row.seed)],
		seed = seed_v, kind = String(row.kind), tier = int(row.tier)})
	if bool(row.get("size_own", false)):
		rec["size"] = String(row.size)          # SiteSize.band_of: a record's size wins
	if String(row.get("preset", "")) != "":
		rec["preset"] = String(row.preset)      # a dungeon laid out by hand (tools/run_preset_bots.gd)
	return SiteDungeonPlanner.plan(rec, knobs)


## A booted session for player slot 0; with the delve setting knob in the schema, `setting` is set on it.
static func boot(setting: String = "") -> ValleySession:
	var vs := ValleySession.new()
	var ov := {}
	if setting != "" and has_setting_knob():
		ov[SETTING_KNOB] = setting
	var b: Dictionary = (config().get("boot", {}) as Dictionary).duplicate()
	b["player_slots"] = [0]
	b["config_overrides"] = ov
	var br := vs.boot(b)
	if not bool(br.get("ok", false)):
		push_error("DelveBotRun: the session did not boot: %s" % str(br))
	return vs


## Plays every row with every skill of `skills`. `on_row(result)` is called after each run (progress, streaming).
## `tag` is put after each site id (a replay of the same sample needs places nobody has been to yet).
static func play(world: DelveBotWorld, rows: Array, skills: Array, cfg: Dictionary, setting: String, on_row: Callable = Callable(), tag := "") -> Array:
	var knobs := DungeonRoster.resolve_knobs(_JourneyKnobs.overrides_of(world.session))
	var srow := setting_row(setting)
	var c2 := cfg.duplicate(true)
	c2["_settings_doc"] = settings_doc()
	var results: Array = []
	for row: Dictionary in rows:
		var base: Dictionary = (row.plan as Dictionary) if row.has("plan") else plan_of(row, knobs)
		var sites: Array = []
		# every skill's site stands in the roster, each in its own dungeon slot, the same every time (the same place in
		# the world); a bot's seed is its row's and its skill's, not its turn in this call (a replay of one skill is the same run)
		var order: Array = (cfg.get("skills", {}) as Dictionary).keys()
		var by_skill := {}
		for sk: Variant in order:
			var p := base.duplicate(true)
			p.site_id = "%s_%s%s" % [String(base.site_id), String(sk), tag]
			by_skill[String(sk)] = String(p.site_id)
			sites.append({site_id = String(p.site_id), plan = p, slot = 1 + order.find(sk)})
		world.set_sites(sites)
		for i in skills.size():
			var k := maxi(order.find(String(skills[i])), 0)
			var bot := DelveBot.new(world, String(by_skill.get(String(skills[i]), "")), String(skills[i]), c2, srow, int(row.seed) * 7919 + k)
			var t0 := Time.get_ticks_msec()
			var r := bot.run()
			r["size"] = String(row.size) if String(r.get("size", "")) == "" else String(r.size)
			r["minutes_band"] = row.get("minutes_band", [])
			r["setting"] = setting if setting != "" else String(settings_doc().get("default", "-"))
			r["seed"] = int(row.seed)
			r["wall_ms"] = Time.get_ticks_msec() - t0
			results.append(r)
			if on_row.is_valid():
				on_row.call(r)
	return results


# ------------------------------------------------------------------ the report

## The faults of the results: [{site_id, kind, size, skill, class: "unfair"|"dull", what}].
static func faults(results: Array, cfg: Dictionary) -> Array:
	var F: Dictionary = cfg.get("faults", {})
	var out: Array = []
	for r: Dictionary in results:
		var tag := {site_id = String(r.site_id), kind = String(r.kind), size = String(r.size), skill = String(r.skill)}
		if int(r.untold_deaths) > 0:
			out.append(_f(tag, "unfair", "deaths by a blow with no tell on screen: %d" % int(r.untold_deaths)))
		if String(r.skill) == "steady" and not bool(r.cleared):
			out.append(_f(tag, "unfair", "steady could not clear it (%s, %d deaths)" % [String(r.ended), int(r.deaths)]))
		if String(r.ended) == "stuck":
			out.append(_f(tag, "unfair", "nothing left to do and not cleared (a pack or the boss out of reach)"))
		if int(r.longest_dead_end) > int(F.get("dead_end_rooms", 2)):
			out.append(_f(tag, "dull", "a dead end of %d empty rooms" % int(r.longest_dead_end)))
		if int(r.empty_in_a_row) > int(F.get("empty_rooms_in_a_row", 3)):
			out.append(_f(tag, "dull", "%d empty rooms in a row" % int(r.empty_in_a_row)))
		if String(r.skill) == "steady" and int(r.deaths) + int(r.retreats) == 0 and float(r.revisits) / maxf(float(r.rooms_seen), 1.0) > float(F.get("revisit_ratio", 1.5)):
			out.append(_f(tag, "dull", "%d rooms entered again for %d seen" % [int(r.revisits), int(r.rooms_seen)]))
	return out


static func _f(tag: Dictionary, cls: String, what: String) -> Dictionary:
	var d := tag.duplicate()
	d["class"] = cls
	d["what"] = what
	return d


## One markdown table row per result: kind x size x skill.
static func table_md(results: Array) -> String:
	var lines: Array[String] = [
		"| kind | size | tier | skill | cleared | min | deaths | back up | supplies used/found | dead ends (longest) | revisits/seen | empty in a row | puzzles solved/forced/skipped | boss reached/slain | loot (chests + kills) | untold hits |",
		"|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|",
	]
	for r: Dictionary in results:
		lines.append("| %s | %s | %d | %s | %s | %.1f | %d | %d | %d/%d | %d (%d) | %d/%d | %d | %d/%d/%d of %d | %s/%s | %d + %d | %d |" % [
			String(r.kind), String(r.size), int(r.tier), String(r.skill), "yes" if bool(r.cleared) else "no (%s)" % String(r.ended),
			float(r.minutes), int(r.deaths), int(r.retreats), int(r.supplies_used), int(r.supplies_found), int(r.dead_ends),
			int(r.longest_dead_end), int(r.revisits), int(r.rooms_seen), int(r.empty_in_a_row), int(r.puzzles_solved),
			int(r.puzzles_forced), int(r.puzzles_skipped), int(r.puzzles),
			("yes" if bool(r.boss_reached) else "no") if bool(r.has_boss) else "-", ("yes" if bool(r.boss_slain) else "no") if bool(r.has_boss) else "-",
			int(r.loot_found), int(r.kill_loot), int(r.untold_hits)])
	return "\n".join(lines)


## Per skill: runs, cleared, deaths, minutes (mean), supplies (mean), puzzles skipped, untold deaths.
static func summary(results: Array) -> Dictionary:
	var by := {}
	for r: Dictionary in results:
		var k := String(r.skill)
		if not by.has(k):
			by[k] = {runs = 0, cleared = 0, deaths = 0, minutes = 0.0, supplies = 0, skipped = 0, untold_deaths = 0, boss_slain = 0, bosses = 0}
		var s: Dictionary = by[k]
		s.runs = int(s.runs) + 1
		s.cleared = int(s.cleared) + (1 if bool(r.cleared) else 0)
		s.deaths = int(s.deaths) + int(r.deaths)
		s.minutes = float(s.minutes) + float(r.minutes)
		s.supplies = int(s.supplies) + int(r.supplies_used)
		s.skipped = int(s.skipped) + int(r.puzzles_skipped)
		s.untold_deaths = int(s.untold_deaths) + int(r.untold_deaths)
		s.bosses = int(s.bosses) + (1 if bool(r.has_boss) else 0)
		s.boss_slain = int(s.boss_slain) + (1 if bool(r.boss_slain) else 0)
	return by


static func json_safe(r: Dictionary) -> Dictionary:
	return SiteDungeonPlanner.to_json_safe(r) as Dictionary


const MARK_OPEN := "<!-- bots:results -->"
const MARK_CLOSE := "<!-- /bots:results -->"


## The results section of BOTS.md: per skill, the bands, every row, the faults.
static func report_md(results: Array, cfg: Dictionary, mode: String, setting: String) -> String:
	var L: Array[String] = []
	L.append("Run: mode `%s`, %d runs, delve setting `%s`, %d kinds, sizes %s." % [mode, results.size(),
		setting if setting != "" else String(settings_doc().get("default", "(none in the data yet)")), kinds().size(),
		", ".join(sizes(cfg).map(func(b: Dictionary) -> String: return String(b.id)))])
	L.append("")
	L.append("### Per skill")
	L.append("")
	L.append("| skill | runs | cleared | deaths | mean min | supplies used | puzzles skipped | bosses slain | untold deaths |")
	L.append("|---|---|---|---|---|---|---|---|---|")
	var S := summary(results)
	for sk: Variant in (cfg.get("skills", {}) as Dictionary).keys():
		if not S.has(sk):
			continue
		var s: Dictionary = S[sk]
		L.append("| %s | %d | %d | %d | %.1f | %d | %d | %d of %d | %d |" % [String(sk), int(s.runs), int(s.cleared), int(s.deaths),
			float(s.minutes) / maxf(float(s.runs), 1.0), int(s.supplies), int(s.skipped), int(s.boss_slain), int(s.bosses), int(s.untold_deaths)])
	L.append("")
	var chk := DelveBotBands.check(results, cfg.get("bands", {}))
	L.append("### Bands (the CI rules, applied to this run)")
	L.append("")
	if bool(chk.ok):
		L.append("All bands kept.")
	else:
		for f: Dictionary in chk.fails:
			L.append("- %s %s: %s" % [String(f.band), String(f.site_id), String(f.what)])
	L.append("")
	L.append("### Every run")
	L.append("")
	L.append(table_md(results))
	L.append("")
	L.append("### Faults found by the bots")
	L.append("")
	var fl := faults(results, cfg)
	if fl.is_empty():
		L.append("None.")
	for f: Dictionary in fl:
		L.append("- **%s** %s %s (%s): %s" % [String(f["class"]), String(f.kind), String(f.size), String(f.skill), String(f.what)])
	return "\n".join(L)


## Writes `body` between the results marks of the markdown file at `path` (appends the marks when it has none).
static func write_md(path: String, body: String) -> bool:
	var p := path if path.begins_with("res://") or path.begins_with("/") else ProjectSettings.globalize_path("res://").path_join(path)
	var old := FileAccess.get_file_as_string(p) if FileAccess.file_exists(p) else ""
	var block := "%s\n%s\n%s" % [MARK_OPEN, body, MARK_CLOSE]
	var a := old.find(MARK_OPEN)
	var b := old.find(MARK_CLOSE)
	var text := old.substr(0, a) + block + old.substr(b + MARK_CLOSE.length()) if a >= 0 and b > a else old + ("\n" if old != "" else "") + block + "\n"
	var f := FileAccess.open(p, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(text)
	return true
