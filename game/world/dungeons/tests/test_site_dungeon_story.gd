extends SceneTree
## Site dungeon story, roster and saves (docs/slice/site-dungeons/STORY.md):
##   T  every id kinds.json uses has text in site_text.json (lint);
##   K  every kind x SEEDS seeds: a name, notice, 3 rumours, journal lines, era lines, room labels and hooks, none
##      empty, no unresolved {token}, no raw id; same plan same text; two seeds two names;
##   F  a plan missing its fields still reads (generic text), never crashes;
##   G  roster from region plans (RegionPlanner): one plan per site, digest stable, slots = DungeonRoster's;
##   A  roster from a synthetic atlas: one plan per dungeon site, slots stable, near reasons and history eras;
##   C  roster from Chronicle SiteDescriptors: the captured fixture, and live Chronicle when the class is there;
##   S  SiteDungeonSave: two player slots x two sites through a DUNG sectioned chunk and back.
## godot --headless --path game --script res://world/dungeons/tests/test_site_dungeon_story.gd [-- --seeds N]

const RegionPlanner := preload("res://world/region/region_planner.gd")
const RegionPlanInputs := preload("res://world/region/region_plan_inputs.gd")
const FIXTURE := "res://world/dungeons/tests/fixtures/chronicle_site_descriptors.json"

var _pass := 0
var _fail := 0
var SEEDS := 20
var _raw_id: RegEx = RegEx.create_from_string("[A-Za-z]+_[A-Za-z_]+|\\{|\\}")


func _ok(id: String, ok: bool, what: String, got: String = "") -> void:
	print("  [%s] [%s] %s%s" % ["PASS" if ok else "FAIL", id, what, (" -- " + got) if got != "" else ""])
	if ok:
		_pass += 1
	else:
		_fail += 1


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var i := args.find("--seeds")
	if i >= 0 and i + 1 < args.size():
		SEEDS = int(args[i + 1])
	call_deferred("_run")


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	print("=== SITE DUNGEON STORY ===")
	var TH := SiteDungeonPlanner.theme_kinds()
	var T := SiteDungeonStory.text()
	_ok("T0", not T.is_empty() and not TH.is_empty(), "site_text.json and kinds.json load")
	var miss := SiteDungeonStory.lint(TH)
	_ok("T1", miss.is_empty(), "every id of kinds.json has text", str(miss.slice(0, 10)))
	var knobs := DungeonRoster.resolve_knobs({"dungeon.depth": [1, 4]})
	_kinds(TH, knobs)
	_fallbacks(knobs)
	_region(knobs)
	_atlas(knobs)
	_chronicle(knobs)
	_save(knobs)
	print("  time %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_pass, _pass + _fail, _fail])
	quit(1 if _fail > 0 else 0)


## "" when `s` is fine, else what is wrong with it.
func _bad(s: String) -> String:
	if s.strip_edges() == "":
		return "empty"
	var m := _raw_id.search(s)
	if m != null:
		return "raw id or token '%s' in: %s" % [m.get_string(), s]
	return ""


func _texts(p: Dictionary, near: Dictionary) -> Array:
	var out: Array = [SiteDungeonStory.name(p, near), SiteDungeonStory.title_name(p, near), SiteDungeonStory.notice(p, near),
		SiteDungeonStory.journal_title(p, near), SiteDungeonStory.kind_line(p), SiteDungeonStory.entrance_line(p)]
	var rum := SiteDungeonStory.rumours(p, near)
	out.append_array(rum)
	if rum.size() < 3:
		out.append("")
	for st: String in SiteDungeonStory.STAGES + SiteDungeonStory.EVENTS:
		out.append(SiteDungeonStory.journal(p, st, near))
	out.append_array(SiteDungeonStory.era_lines(p, near))
	for rw: Dictionary in p.mission.get("rewards", []):
		out.append(SiteDungeonStory.reward_name(p, rw))
	for L: Dictionary in p.levels:
		for id: String in (L.rooms as Dictionary).keys():
			out.append(SiteDungeonStory.room_label(p, id))
	var h := SiteDungeonStory.hooks(p, near)
	out.append(String(h.notice.ctx.text))
	out.append(String(h.journal.open.args.body))
	out.append(String(h.journal.done.args.body))
	for deed: String in ["dungeon_cleared", "boss_slain", "dungeon_looted", "secret_found"]:
		for rec: Dictionary in h.deeds[deed]:
			out.append(String(rec.ctx.text) if rec.has("ctx") else String(rec.args.body))
	return out


func _kinds(TH: Dictionary, knobs: Dictionary) -> void:
	var kinds: Array = (TH.kinds as Dictionary).keys()
	kinds.sort()
	var near := {name = "Eskmere", settlement_id = 77, culture = ""}
	var sample := ""
	for kind: String in kinds:
		var bad := ""
		var names := {}
		var n_texts := 0
		var same := true
		for s in SEEDS:
			var rec := SiteDungeonRecord.from_dict({site_id = "d%d" % s, seed = 5000 + s * 104729, kind = kind, tier = 1 + (s % 6), biome = "mixed_forest"})
			var p := SiteDungeonPlanner.plan(rec, knobs)
			for nr: Dictionary in [near, {}]:
				for t: Variant in _texts(p, nr):
					n_texts += 1
					var why := _bad(String(t))
					if why != "" and bad == "":
						bad = "seed %d: %s" % [int(p.seed), why]
			names[SiteDungeonStory.name(p, near)] = true
			if s < 3:
				same = same and _texts(p, near) == _texts(SiteDungeonPlanner.plan(rec, knobs), near)
			if s == 0 and kind == "barrow":
				sample = "%s | %s" % [SiteDungeonStory.title_name(p, near), SiteDungeonStory.notice(p, near)]
		_ok("K:%s" % kind, bad == "", "%d seeds: name, notice, rumours, journal, eras, rooms, hooks read clean" % SEEDS, bad if bad != "" else "%d lines" % n_texts)
		_ok("D:%s" % kind, same, "same plan, same text")
		var a := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "a", seed = 11, kind = kind, tier = 3}), knobs)
		var b := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "b", seed = 12, kind = kind, tier = 3}), knobs)
		_ok("N:%s" % kind, SiteDungeonStory.name(a) != SiteDungeonStory.name(b) and names.size() >= int(SEEDS * 0.75),
			"two seeds, two names; distinct names over the seeds", "%s / %s; %d of %d" % [SiteDungeonStory.name(a), SiteDungeonStory.name(b), names.size(), SEEDS])
	print("  sample: " + sample)


func _fallbacks(knobs: Dictionary) -> void:
	var junk := {seed = 3, kind = "no_such_kind", faction = "nobody", entrance_piece = "nowhere", story = {reason = "no_reason"},
		era_layers = [{era = "breach", cause = "no_cause", years_ago = 50}, "junk"], levels = [{rooms = {"R1": {purpose = "nothing_here"}}}]}
	var bad := ""
	for t: Variant in _texts_safe(junk):
		var why := _bad(String(t))
		if why != "" and bad == "":
			bad = why
	_ok("F1", bad == "", "a plan with unknown ids reads generic lines", bad)
	var empty_ok := SiteDungeonStory.name({}) != "" and SiteDungeonStory.notice({}) != "" and SiteDungeonStory.rumours({}).size() == 3 \
		and SiteDungeonStory.journal({}, "open") != "" and not SiteDungeonStory.era_lines({}).is_empty() and SiteDungeonStory.room_label({}, "x") != ""
	_ok("F2", empty_ok, "an empty plan reads generic lines")
	var p := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "z", seed = 9, kind = "barrow", tier = 2}), knobs)
	_ok("F3", SiteDungeonStory.journal(p, "no_stage") != "", "an unknown journal stage falls back")


func _texts_safe(p: Dictionary) -> Array:
	var out: Array = [SiteDungeonStory.name(p), SiteDungeonStory.notice(p), SiteDungeonStory.journal_title(p),
		SiteDungeonStory.kind_line(p), SiteDungeonStory.entrance_line(p), SiteDungeonStory.room_label(p, "R1")]
	out.append_array(SiteDungeonStory.rumours(p))
	for st: String in SiteDungeonStory.STAGES + SiteDungeonStory.EVENTS:
		out.append(SiteDungeonStory.journal(p, st))
	out.append_array(SiteDungeonStory.era_lines(p))
	out.append(String(SiteDungeonStory.hooks(p).notice.ctx.text))
	return out


# ---- rosters

func _region(knobs: Dictionary) -> void:
	var kinds := DungeonRoster.load_kinds()
	for ws: int in [1, 7]:
		var inputs := RegionPlanInputs.build(ws, RegionPlanInputs.demo_settlements(), 0, {})
		var region: Dictionary = RegionPlanner.plan(inputs)
		var sites: Array = region.get("sites", [])
		var r := SiteDungeonRoster.from_region_plan(region, knobs)
		var r2 := SiteDungeonRoster.from_region_plan(region.duplicate(true), knobs)
		var specs: Array = DungeonRoster.plan(sites, int(region.seed), knobs, kinds).specs
		var slots_ok := true
		for spec: Dictionary in specs:
			slots_ok = slots_ok and int(r.slots_by_site_id.get(String(spec.id), -1)) == int(spec.slot) and int(spec.slot) >= 1
		var named := true
		var lint_ok := true
		for id: String in r.plans_by_site_id.keys():
			var near: Dictionary = r.near_by_site_id[id]
			named = named and String(near.get("name", "")) != "" and _bad(SiteDungeonStory.notice(r.plans_by_site_id[id], near)) == ""
			lint_ok = lint_ok and bool(SiteDungeonLint.lint(r.plans_by_site_id[id]).ok)
		_ok("G1:%d" % ws, (r.plans_by_site_id as Dictionary).size() == sites.size() and sites.size() > 0, "one plan per region site", "%d / %d" % [(r.plans_by_site_id as Dictionary).size(), sites.size()])
		_ok("G2:%d" % ws, String(r.digest) == String(r2.digest) and String(r.digest) != "", "same region plan, same roster digest", String(r.digest).substr(0, 12))
		_ok("G3:%d" % ws, slots_ok, "slots are DungeonRoster's (slot 0 stays the Hollowbone Barrow)")
		_ok("G4:%d" % ws, named and lint_ok, "every plan has a named near hamlet, reads clean and lints")


func _atlas_dict() -> Dictionary:
	return {
		year = 120,
		realms = [{id = 1, culture_id = "fjordfolk"}, {id = 2, culture_id = "imperial"}],
		settlements = [
			{id = 101, name = "Eskmere", x = 1000, z = 1000, owner = 1, founding_reason = "found.mine", famine = false},
			{id = 102, name = "Highcombe", x = 9000, z = 2000, owner = 2, founding_reason = "found.harbour", besieged = true},
			{id = 103, name = "Thornwick", x = 4000, z = 8000, owner = 2, founding_reason = "found.fields", famine = true},
		],
		sites = [
			{id = 7, kind = "dungeon", poi = "barrow", x = 1200, z = 900, biome = "mixed_forest", realm = 1, near = 101, origin = "crypt", depth_tier = 3, threat = 0.4, plan_seed = 91001,
				history = [{year = 40, kind_token = "sacked"}]},
			{id = 3, kind = "dungeon", poi = "abandoned_mine", x = 800, z = 1300, biome = "highland_moor", realm = 1, origin = "mine", depth_tier = 2, plan_seed = 91002},
			{id = 12, kind = "lair", poi = "wolf_den", x = 4100, z = 7900, biome = "mixed_forest", realm = 2, origin = "cave", depth_tier = 1, plan_seed = 91003},
			{id = 5, kind = "shrine", poi = "standing_stones", x = 5000, z = 5000, biome = "mixed_forest", realm = 2, plan_seed = 91004},
			{id = 20, kind = "dungeon", poi = "sunken_temple", x = 8800, z = 2100, biome = "mixed_forest", realm = 2, near = 102, origin = "crypt", depth_tier = 4, plan_seed = 91005,
				history = [{year = 10, kind_token = "colony_founded"}, {year = 95, kind_token = "settlement_captured"}]},
		],
	}


func _atlas(knobs: Dictionary) -> void:
	var A := _atlas_dict()
	var r := SiteDungeonRoster.from_atlas(A, knobs)
	var r2 := SiteDungeonRoster.from_atlas(_atlas_dict(), knobs)
	var ids: Array = (r.plans_by_site_id as Dictionary).keys()
	ids.sort()
	_ok("A1", ids == ["12", "20", "3", "7"], "one plan per dungeon site (the shrine skipped)", str(ids))
	_ok("A2", String(r.digest) == String(r2.digest), "same atlas, same digest", String(r.digest).substr(0, 12))
	var sl: Dictionary = r.slots_by_site_id
	_ok("A3", int(sl["3"]) == 1 and int(sl["7"]) == 2 and int(sl["12"]) == 3 and int(sl["20"]) == 4, "slots: 1 + index in id order", str(sl))
	var fewer := _atlas_dict()
	(fewer.sites as Array).remove_at(4)
	var r3 := SiteDungeonRoster.from_atlas(fewer, knobs)
	var kept := true
	for id: String in ["3", "7", "12"]:
		kept = kept and int(r3.slots_by_site_id[id]) == int(sl[id]) and String(r3.plans_by_site_id[id].digest) == String(r.plans_by_site_id[id].digest)
	_ok("A4", kept, "dropping the last site keeps every other slot and plan")
	var n3: Dictionary = r.near_by_site_id["3"]
	_ok("A5", String(n3.name) == "Eskmere" and (n3.reasons as Array).has("miners_trapped"), "nearest settlement found by position; its founding reason raises its reasons", str(n3))
	_ok("A6", String(r.records_by_site_id["7"].culture_builder) == "fjordfolk" and String(r.near_by_site_id["12"].name) == "Thornwick",
		"kingdom culture and nearest settlement reach the record")
	var p7: Dictionary = r.plans_by_site_id["7"]
	var br := {}
	for e: Dictionary in p7.era_layers:
		if String(e.era) == "breach":
			br = e
	_ok("A7", String(br.get("event", "")) == "sacked" and String(br.get("cause", "")) == "delving" and int(br.get("years_ago", 0)) == 80,
		"a history row becomes the breach era (cause, years, event kept)", str(p7.era_layers))
	var lines := SiteDungeonStory.era_lines(p7, r.near_by_site_id["7"])
	var has_hist := false
	for l: String in lines:
		has_hist = has_hist or l.contains("Eskmere")
	_ok("A8", has_hist and (p7.era_layers as Array).size() <= 2, "the history reads in the place and era layers stay <= 2", str(lines))
	var p20: Dictionary = r.plans_by_site_id["20"]
	_ok("A9", int((p20.era_layers[0] as Dictionary).years_ago) >= 110, "the builders predate the oldest history row", str(p20.era_layers))


func _chronicle(knobs: Dictionary) -> void:
	var f := FileAccess.open(FIXTURE, FileAccess.READ)
	var fx: Dictionary = JSON.parse_string(f.get_as_text()) if f != null else {}
	_ok("C0", fx.size() >= 3, "captured SiteDescriptor fixture loads")
	var s5 := str((3 << 56) | 5)
	var s16 := str((3 << 56) | 16)
	var sites := [
		{id = 900001, kind = "dungeon", poi = "barrow", biome = "temperate_meadow", near = s5, origin = "crypt", depth_tier = 3, plan_seed = 4242},
		{id = 900002, kind = "lair", poi = "wolf_den", biome = "temperate_meadow", near = s16, origin = "cave", depth_tier = 2, plan_seed = 4343},
	]
	var r := SiteDungeonRoster.from_chronicle_sites(fx, sites, knobs)
	var n: Dictionary = r.near_by_site_id.get("900001", {})
	var p: Dictionary = r.plans_by_site_id.get("900001", {})
	var br := {}
	for e: Dictionary in p.get("era_layers", []):
		if String(e.era) == "breach":
			br = e
	_ok("C1", String(n.get("name", "")) == "Caelunmund" and (r.plans_by_site_id as Dictionary).size() == 2, "near settlement read from its descriptor", str(n))
	_ok("C2", String(br.get("event", "")) == "sacked" and String(br.get("cause", "")) == "delving", "the town's sack is the barrow's breach era", str(p.get("era_layers", [])))
	_ok("C3", String(r.records_by_site_id["900001"].history_source) == "chronicle" and _bad(SiteDungeonStory.notice(p, n)) == "", "history source is Chronicle; the story reads clean")
	if not ClassDB.class_exists("Chronicle"):
		_ok("C4", true, "live Chronicle not registered: fixture only")
		return
	var data := DataRoot.path("config")
	var ch: Object = ClassDB.instantiate("Chronicle")
	ch.set_threads(4)
	if not ch.create(data.path_join("presets/old_empire.json"), 1, data.path_join("schema.json")):
		_ok("C4", false, "live Chronicle create", str(ch.get_error()))
		return
	ch.run_years(60)
	var live := SiteDungeonRoster.from_chronicle_sites(ch, sites, knobs)
	_ok("C4", String(live.digest) == String(r.digest), "live Chronicle (get_site_descriptor_json) gives the fixture's roster", "%s / %s" % [String(live.digest).substr(0, 12), String(r.digest).substr(0, 12)])
	# The live world's own dungeon and lair rows (get_sites), not captured ones: every plan's history is Chronicle's.
	var rows := SiteDungeonRoster.live_sites(ch)
	var world := SiteDungeonRoster.from_chronicle(ch, knobs)
	var plans: Dictionary = world.plans_by_site_id
	var derived := 0
	var not_chron := 0
	var builders_since := 0
	var fac_ok := 0
	var fac_want := 0
	for row: Dictionary in rows:
		var sid := str(row.id)
		var p2: Dictionary = plans.get(sid, {})
		var rec2: Dictionary = world.records_by_site_id.get(sid, {})
		if String(p2.get("history_source", "")) == "derived":
			derived += 1
		if String(rec2.get("history_source", "")) != "chronicle":
			not_chron += 1
		var eras: Array = p2.get("era_layers", [])
		var want_ago := maxi(1, int(row.year) - int(row.since))
		if not eras.is_empty() and (int((eras[0] as Dictionary).years_ago) == want_ago or int((eras[0] as Dictionary).years_ago) == want_ago * 10):
			builders_since += 1
		var fac := SiteDungeonRoster.occupant_faction(String(row.get("occupant", "")))
		if fac != "":
			fac_want += 1
			if String(p2.get("faction", "")) == fac:
				fac_ok += 1
	_ok("C5", rows.size() >= 3 and plans.size() == rows.size() and derived == 0 and not_chron == 0,
		"live get_sites(): every dungeon and lair Chronicle placed is planned from its history (none derived)",
		"rows=%d plans=%d derived=%d not_chronicle=%d" % [rows.size(), plans.size(), derived, not_chron])
	_ok("C6", builders_since == rows.size() and fac_want > 0 and fac_ok == fac_want,
		"the builders' era is the row's since; the faction is the row's occupant",
		"builders=%d/%d factions=%d/%d" % [builders_since, rows.size(), fac_ok, fac_want])
	var again := SiteDungeonRoster.from_chronicle(ch, knobs)
	_ok("C7", String(again.digest) == String(world.digest) and (world.errors as Array).is_empty(), "the live roster is deterministic and error-free", str(world.errors))
	var bad_lines: Array = []
	for sid2: Variant in plans.keys():
		var why := _bad(SiteDungeonStory.notice(plans[sid2], world.near_by_site_id.get(sid2, {})))
		if why != "":
			bad_lines.append("%s: %s" % [str(sid2), why])
	_ok("C8", bad_lines.is_empty(), "every live dungeon's notice reads clean (Chronicle's eras and occupants in the words)", str(bad_lines.slice(0, 3)))


# ---- saves

func _save(knobs: Dictionary) -> void:
	var pa := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "site_1", seed = 321, kind = "lair", tier = 2}), knobs)
	var pb := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "site_2", seed = 654, kind = "barrow", tier = 4}), knobs)
	var sv := SiteDungeonSave.new()
	var lock_b := String((pb.mission.locks as Array)[0].id) if not (pb.mission.locks as Array).is_empty() else "lk0"
	sv.take_key(0, "site_2", lock_b)
	sv.open_lock(0, "site_2", lock_b)
	var sec := sv.find_secret(1, "site_2", "sec0")
	sv.open_shortcut(1, "site_2")
	sv.spring_trap("site_2", "tr0")
	sv.visit_level(0, "site_2", 0)
	var lv := sv.visit_level(0, "site_2", 1)
	sv.set_stage(0, "site_2", "open")
	sv.set_stage(1, "site_1", "done")
	var events: Array = []
	for pk: Dictionary in pa.occupants.packs:
		events.append_array(sv.slay(1, "site_1", SiteDungeonSave.pack_key(pk), pa).events)
	var boss_room := String(pa.mission.boss.room)
	var l1 := sv.loot_reward(1, "site_1", boss_room, pa)
	var l2 := sv.loot_reward(0, "site_1", boss_room, pa)
	_ok("S1", events.has("boss_slain") and events.has("cleared") and bool(l1.ok) and not bool(l2.ok) and (l1.events as Array).has("looted"),
		"slaying every pack slays the boss and clears it; a reward is looted once", str(events))
	_ok("S2", (sec.events as Array).has("secret_found") and (lv.events as Array).has("level_reached"), "secrets and new levels report their story events")
	_ok("S3", sv.has_key(0, "site_2", lock_b) and not sv.has_key(1, "site_2", lock_b) and sv.is_lock_open("site_2", lock_b),
		"keys are per player slot, opened locks are shared")
	# through a DUNG sectioned chunk and back
	var secs := [SaveGame.slot_section(SaveGame.SHARED_SECTION, {"site_dungeons": sv.save_shared_dict()})]
	for s: int in [0, 1]:
		secs.append(SaveGame.slot_section(s, {"site_dungeons": sv.to_dict(s)}))
	var chunk := SaveGame.make_sectioned_chunk("DUNG", secs)
	var un := SaveGame.unpack_sections(chunk.payload)
	var sv2 := SiteDungeonSave.new()
	var all_ok := bool(un.ok) and not chunk.has("error")
	for sec_d: Dictionary in un.sections:
		var dec := SaveGame.decode_json_payload(sec_d.payload)
		all_ok = all_ok and bool(dec.ok)
		var obj: Dictionary = (dec.value as Dictionary).get("site_dungeons", {})
		var res: Dictionary = sv2.load_shared_dict(obj) if int(sec_d.key) == SaveGame.SHARED_SECTION else sv2.from_dict(int(sec_d.key), obj)
		all_ok = all_ok and bool(res.ok)
	_ok("S4", all_ok and sv2.state_hash() == sv.state_hash(), "two slots x two sites survive a DUNG chunk byte for byte", sv2.state_hash().substr(0, 12))
	_ok("S5", sv2.stage(0, "site_2") == "open" and sv2.stage(1, "site_1") == "done" and int(sv2.site_state("site_1").cleared) == 1
		and (sv2.slot_state(0, "site_2").levels_visited as Array) == [0, 1] and int(sv2.site_state("site_2").shortcut_opened) == 1,
		"stages, cleared, levels visited and the shortcut come back")
	var bad := sv2.from_dict(3, {"schema_version": 99, "sites": {}})
	var bad2 := sv2.load_shared_dict({"schema_version": 1, "sites": []})
	_ok("S6", not bool(bad.ok) and not bool(bad2.ok) and sv2.state_hash() == sv.state_hash(), "a bad section is refused and changes nothing")
