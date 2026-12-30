extends SceneTree
## Cloud DB life after (docs/cloud/db/AFTER.md): the model, its caps and its save, without the valley scene.
##   A1 the rules and the theme's tables lint clean, every kind of today and of the new kinds has a table
##   A2 planted faults: the lint catches a bad state, a bad weight, an unknown condition, a who with no text, a
##      friendly outcome with no who, a kind with only conditional outcomes
##   A3 the state machine moves only along the tables; hostile states wait for the player; a row stops at max_gen
##   A4 caps: never more than changes_per_day changes a day, never more than max_hostile hostile sites, the cool-down
##   A5 determinism: the same rows, days and seed give the same changes; another seed gives other ones
##   A6 conditions: no looting where nothing was left, no haunting without dead left lying, no watch without a town
##   A7 the player disrupts: clearing a hostile site sends it back to cleared, secured, friendly outcomes weigh more
##   A8 a site that changes hands gets a new pack plan (the newcomers' species), deterministic, the old plan kept
##   A9 the save: canonical and round-trips; an old save without rows keeps its shape; planted faults refused
##   A10 on the session (ValleySession, live Chronicle): clearing a site by progress commands makes a row, the
##      days move it, its effects hold (rewards emptied or the packs standing again), the plan is overlaid, the town
##      has news of it (bounded), and the save round-trips it through the Format-3 file
##   A11 the lines read as a person says them: "the Vaults" within a sentence and "The" at its head only, and nothing "near" a
##      place that has no name (planted: the title's own form)
## godot --headless --path game --script res://world/dungeons/db/tests/test_db_site_after.gd

const NEW_KINDS := ["crypt", "dragon_roost", "beast_nest", "insect_hive", "oubliette", "smugglers_cove", "haunted_manor",
	"ice_cavern", "fey_hollow", "cult_shrine", "siege_tunnel", "vault_library"]

var _passed := 0
var _failed := 0


func _ok(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] " + label + ((" -- " + detail) if detail != "" else ""))
	else:
		_failed += 1
		printerr("  [FAIL] " + label + ((" -- " + detail) if detail != "" else ""))


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ctx(id: String, kind: String, extra: Dictionary = {}) -> Dictionary:
	var c := {site_id = id, kind = kind, faction = "bandits", newcomers = {"goblins": 2.0, "beasts": 1.0}, haunt_ok = true,
		reward_left = true, unburied = true, near_town = true, big = true}
	c.merge(extra, true)
	return c


func _all_kinds() -> Array:
	var ks: Array = (SiteDungeonPlanner.theme_kinds().get("kinds", {}) as Dictionary).keys()
	for k: String in NEW_KINDS:
		if not (k in ks):
			ks.append(k)
	ks.sort()
	return ks


func _run() -> void:
	await process_frame
	var R := SiteAfter.rules()
	var T := SiteAfter.theme()
	# A1
	var kinds := _all_kinds()
	var errs := SiteAfter.lint(R, T, kinds)
	var named := 0
	for k: String in kinds:
		if (T.kinds as Dictionary).has(k):
			named += 1
	_ok(errs.is_empty() and named == kinds.size() and kinds.size() >= 25, "A1 rules and theme lint clean; %d of %d kinds have their own table" % [named, kinds.size()], str(errs))
	_ok(not SiteAfter.table("no_such_kind", "cleared", T).is_empty(), "A1 a kind the theme does not name falls back to the default table")
	# A2 planted faults
	var faults := {
		"bad state": func(t: Dictionary) -> void: (t.kinds.cave.cleared as Array).append({to = "vanished", w = 1}),
		"bad weight": func(t: Dictionary) -> void: (t.kinds.cave.cleared as Array).append({to = "quiet", w = 0}),
		"unknown condition": func(t: Dictionary) -> void: (t.kinds.cave.cleared as Array).append({"to": "quiet", "w": 1, "if": "moon_full"}),
		"who with no text": func(t: Dictionary) -> void: (t.kinds.cave.cleared as Array).append({to = "resettled", w = 1, who = "dragonkin"}),
		"friendly with no who": func(t: Dictionary) -> void: (t.kinds.cave.cleared as Array).append({to = "guarded", w = 1}),
		"only conditional": func(t: Dictionary) -> void: t.kinds["cave"] = {"cleared": [{"to": "looted", "w": 1, "if": "reward_left"}]},
		"state with no text": func(t: Dictionary) -> void: (t.text.state as Dictionary).erase("haunted"),
	}
	for name: String in faults:
		var t2: Dictionary = T.duplicate(true)
		(faults[name] as Callable).call(t2)
		var e2 := SiteAfter.lint(R, t2, kinds)
		_ok(not e2.is_empty(), "A2 planted fault caught: %s" % name, str(e2.slice(0, 1)))
	var r_bad: Dictionary = R.duplicate(true)
	r_bad.caps.changes_per_day = 0
	_ok(not SiteAfter.lint(r_bad, T, kinds).is_empty(), "A2 planted fault caught: a zero cap")
	# A3 state machine
	var rows := {}
	var ctxs := {}
	for i in 12:
		var id := "s%02d" % i
		var k: String = kinds[i % kinds.size()]
		rows[id] = SiteAfter.new_row("cleared", 0)
		ctxs[id] = _ctx(id, k)
	var hist: Array = []
	var bad_edges: Array = []
	for d in range(1, 60):
		var before := {}
		for id: String in rows:
			before[id] = String(rows[id].state)
		var ch := SiteAfter.step_day(rows, ctxs, d, 7)
		for c: Dictionary in ch:
			var allowed := false
			for e: Dictionary in SiteAfter.table(String(ctxs[c.site_id].kind), String(c.from), T):
				allowed = allowed or String(e.to) == String(c.to)
			if not allowed or String(before[c.site_id]) != String(c.from):
				bad_edges.append("%s %s->%s" % [c.site_id, c.from, c.to])
			if SiteAfter.is_hostile(String(c.from)):
				bad_edges.append("hostile moved: %s" % c.site_id)
		hist.append(ch)
	var max_gen := 0
	var n_changes := 0
	var to_seen := {}
	for ch: Array in hist:
		n_changes += ch.size()
		for c: Dictionary in ch:
			to_seen[String(c.to)] = true
	for id: String in rows:
		max_gen = maxi(max_gen, int(rows[id].gen))
	_ok(bad_edges.is_empty() and n_changes > 0 and max_gen <= int(SiteAfter.cap("max_gen")),
		"A3 %d changes over 59 days, all along the tables, hostile ones wait, gen <= %d" % [n_changes, int(SiteAfter.cap("max_gen"))], "%s seen=%s" % [str(bad_edges.slice(0, 3)), str(to_seen.keys())])
	# A4 caps: forty sites that all want to move every day
	var r_hot: Dictionary = R.duplicate(true)
	r_hot.states.cleared.chance = 1.0
	r_hot.states.cleared.min_days = 0
	r_hot.states.looted.chance = 1.0
	r_hot.states.resettled.chance = 1.0
	r_hot.states.quiet.chance = 1.0
	var rows4 := {}
	var ctx4 := {}
	for i in 40:
		var id := "h%02d" % i
		rows4[id] = SiteAfter.new_row("cleared", 0)
		ctx4[id] = _ctx(id, "cave")
	var per_day_max := 0
	var hostile_max := 0
	var cool_bad := 0
	var last_change := {}
	for d in range(1, 40):
		var ch := SiteAfter.step_day(rows4, ctx4, d, 3, r_hot, T)
		per_day_max = maxi(per_day_max, ch.size())
		for c: Dictionary in ch:
			if last_change.has(c.site_id) and d - int(last_change[c.site_id]) < int(SiteAfter.cap("cooldown_days", r_hot)):
				cool_bad += 1
			last_change[c.site_id] = d
		var h := 0
		for id: String in rows4:
			if SiteAfter.is_hostile(String(rows4[id].state)):
				h += 1
		hostile_max = maxi(hostile_max, h)
	_ok(per_day_max <= int(SiteAfter.cap("changes_per_day")) and per_day_max > 0, "A4 at most %d changes a day with forty sites eager to move (max seen %d)" % [int(SiteAfter.cap("changes_per_day")), per_day_max])
	_ok(hostile_max <= int(SiteAfter.cap("max_hostile")) and hostile_max > 0, "A4 at most %d hostile sites at once (max seen %d)" % [int(SiteAfter.cap("max_hostile")), hostile_max])
	_ok(cool_bad == 0, "A4 no site changes again inside its cool-down", "violations=%d" % cool_bad)
	# planted fault for the cap check itself: a cap raised to 40 lets more through, and the same check sees it
	var r_loose: Dictionary = r_hot.duplicate(true)
	r_loose.caps.changes_per_day = 40
	var rows4b := {}
	for i in 40:
		rows4b["h%02d" % i] = SiteAfter.new_row("cleared", 0)
	var loose := SiteAfter.step_day(rows4b, ctx4, 1, 3, r_loose, T)
	_ok(loose.size() > int(SiteAfter.cap("changes_per_day")), "A4 planted fault: with the cap raised the per-day check would fail (%d changes)" % loose.size())
	# A5 determinism
	var a := _sim(kinds, 11)
	var b := _sim(kinds, 11)
	var c2 := _sim(kinds, 12)
	_ok(a == b and a != c2 and a.length() > 10, "A5 same seed, same changes; another seed, other changes", "%s | %s" % [a.left(60), c2.left(60)])
	# A6 conditions
	var o_none := SiteAfter.options(SiteAfter.new_row("cleared", 0), _ctx("x", "barrow", {reward_left = false, unburied = false, near_town = false}), false, R, T)
	var tos := []
	for o: Dictionary in o_none:
		tos.append(String(o.to))
	_ok(not ("looted" in tos) and not ("haunted" in tos) and not ("guarded" in tos) and not tos.is_empty(), "A6 a barrow with nothing left, no dead lying and no town near: %s" % str(tos))
	var o_all := SiteAfter.options(SiteAfter.new_row("cleared", 0), _ctx("x", "barrow"), false, R, T)
	var tos2 := []
	for o: Dictionary in o_all:
		tos2.append(String(o.to))
	_ok("looted" in tos2 and "haunted" in tos2 and "guarded" in tos2, "A6 with all of them: %s" % str(tos2))
	var o_full := SiteAfter.options(SiteAfter.new_row("cleared", 0), _ctx("x", "barrow"), true, R, T)
	var any_hostile := false
	for o: Dictionary in o_full:
		any_hostile = any_hostile or SiteAfter.is_hostile(String(o.to))
	_ok(not any_hostile and not o_full.is_empty(), "A6 hostile outcomes are dropped when the world holds max_hostile")
	# A7 the player disrupts
	var rows7 := {"m": SiteAfter.new_row("retaken", 3)}
	rows7.m.gen = 1
	rows7.m.faction = "goblins"
	var cl := SiteAfter.on_cleared(rows7, "m", 5)
	var w_plain := 0.0
	var w_sec := 0.0
	for o: Dictionary in SiteAfter.options(SiteAfter.new_row("cleared", 0), _ctx("m", "mine"), false, R, T):
		if String(o.to) == "resettled":
			w_plain += float(o.w)
	for o: Dictionary in SiteAfter.options(rows7.m, _ctx("m", "mine"), false, R, T):
		if String(o.to) == "resettled":
			w_sec += float(o.w)
	_ok(bool(cl.changed) and bool(cl.again) and String(rows7.m.state) == "cleared" and int(rows7.m.secured) == 1 and String(rows7.m.prev) == "retaken",
		"A7 clearing newcomers sends the site back to cleared, secured", str(rows7.m))
	_ok(w_sec > w_plain * 2.0, "A7 secured: the miners' return weighs %.0f against %.0f" % [w_sec, w_plain])
	var rows7b := {}
	_ok(SiteAfter.on_entered(rows7b, "q", 2) and String(rows7b.q.state) == "entered" and SiteAfter.on_entered(rows7b, "q", 4) and int(rows7b.q.since) == 4,
		"A7 fighting in a site and leaving makes it 'entered'; fighting again resets its clock")
	# A8 overlay
	var rec := SiteDungeonRecord.blank()
	rec.merge({site_id = "t_over", seed = 4242, tier = 3, danger = -1.0, biome = "temperate_forest", poi = "abandoned_mine", origin_story = "mine", kind = "mine", faction = "bandits", family = "temperate"}, true)
	var plan := SiteDungeonPlanner.plan(rec, DungeonRoster.resolve_knobs({}))
	var TH := SiteDungeonPlanner.theme_kinds()
	var other := "goblins" if String(plan.faction) != "goblins" else "bandits"
	var r8 := SiteAfter.new_row("retaken", 1)
	r8.faction = other
	r8.occ = 1
	r8.gen = 1
	var p1 := SiteAfter.overlay_plan(plan, r8)
	var p2 := SiteAfter.overlay_plan(plan, r8)
	var allowed_sp := {}
	for role: String in ["guard", "lair", "boss"]:
		for sp: Variant in ((TH.factions as Dictionary)[other] as Dictionary).get(role, []):
			allowed_sp[String(sp)] = true
		for sw: Variant in (((TH.factions as Dictionary)[other] as Dictionary).get("biome_swap", {}) as Dictionary).values():
			for sp2: Variant in (sw as Dictionary).get(role, []):
				allowed_sp[String(sp2)] = true
	var all_new := true
	for pk: Dictionary in (p1.occupants as Dictionary).packs:
		all_new = all_new and allowed_sp.has(String(pk.species))
	_ok(String(p1.faction) == other and String(plan.faction) != other and all_new and not ((p1.occupants as Dictionary).packs as Array).is_empty()
		and JSON.stringify(p1.occupants) == JSON.stringify(p2.occupants) and not is_same(p1, plan) and String(p1.after_key) != "",
		"A8 %s -> %s: %d new packs, all the newcomers' own, deterministic, old plan untouched" % [plan.faction, other, ((p1.occupants as Dictionary).packs as Array).size()])
	# A9 save shape
	var sv := SiteDungeonSave.new()
	sv.visit_level(0, "x", 0)
	var old_bytes := JSON.stringify(sv.save_shared_dict())
	_ok(not old_bytes.contains("after"), "A9 a save with no rows keeps the old shape (no 'after' key)")
	sv.after = {day = 9, sites = {"x": rows7.m.duplicate(), "y": SiteAfter.new_row("looted", 4)}}
	var sh := sv.save_shared_dict()
	var twin := SiteDungeonSave.new()
	var lr := twin.load_shared_dict(JSON.parse_string(JSON.stringify(sh)))
	_ok(bool(lr.ok) and JSON.stringify(twin.save_shared_dict()) == JSON.stringify(sh) and twin.after.sites.size() == 2, "A9 rows round-trip through JSON byte-equal", str(lr))
	var bads := {
		"unknown state": {day = 1, sites = {"x": {state = "gone", who = "", faction = "", prev = "", since = 1, gen = 0, occ = 0, clears = 0, secured = 0}}},
		"fractional day": {day = 1.5, sites = {}},
		"missing field": {day = 1, sites = {"x": {state = "cleared"}}},
		"sites not a dict": {day = 1, sites = []},
	}
	for name: String in bads:
		var d2: Dictionary = JSON.parse_string(JSON.stringify(sh))
		d2["after"] = bads[name]
		var t3 := SiteDungeonSave.new()
		var r3 := t3.load_shared_dict(d2)
		_ok(not bool(r3.ok) and String(r3.error).contains("after"), "A9 planted fault refused: %s" % name, String(r3.error))
	# A10 on the session
	await _session_part()
	print("DB_SITE_AFTER_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	quit(0 if _failed == 0 else 1)


func _sim(kinds: Array, wseed: int) -> String:
	var rows := {}
	var ctxs := {}
	for i in 10:
		var id := "d%02d" % i
		rows[id] = SiteAfter.new_row("cleared", 0)
		ctxs[id] = _ctx(id, kinds[(i * 3) % kinds.size()])
	var out := PackedStringArray()
	for d in range(1, 30):
		for c: Dictionary in SiteAfter.step_day(rows, ctxs, d, wseed):
			out.append("%d:%s:%s>%s:%s:%s" % [d, c.site_id, c.from, c.to, c.who, c.faction])
	return ",".join(out)


func _session_part() -> void:
	var vs := ValleySession.new()
	var br := vs.boot({"seed": 1, "preset": "old_empire", "jump_in_year": 8, "player_slots": [0],
		"config_overrides": {"dungeon.depth": [1, 1]}})
	var roster := vs.ensure_site_dungeon_roster()
	var plans: Dictionary = roster.get("plans_by_site_id", {})
	_ok(bool(br.get("ok", false)) and plans.size() >= 3, "A10 the session boots with a roster of %d sites" % plans.size())
	if plans.size() < 3:
		vs.release()
		return
	var ids: Array = plans.keys()
	ids.sort()
	var sd := SiteDungeonSave.of(vs)
	# clear three sites by the progress commands, leave a fourth half done
	var cleared_ids: Array = []
	for id: Variant in ids.slice(0, 3):
		var got_clear := false
		for pk: Variant in ((plans[id] as Dictionary).get("occupants", {}) as Dictionary).get("packs", []):
			if String((pk as Dictionary).get("role", "")) == "wander":
				continue
			var r := vs.record_site_dungeon_progress(0, String(id), "slay", SiteDungeonSave.pack_key(pk))
			got_clear = got_clear or ("cleared" in (r.get("events", []) as Array))
		if int(sd.site_state(String(id)).cleared) == 1:
			cleared_ids.append(String(id))
	var rows := SiteAfterLive.rows(sd)
	var made := 0
	for id: String in cleared_ids:
		if rows.has(id) and String(rows[id].state) == "cleared":
			made += 1
	_ok(cleared_ids.size() >= 2 and made == cleared_ids.size(), "A10 %d sites cleared by progress commands, each has a 'cleared' row" % made, str(cleared_ids))
	if ids.size() > 3:
		var half := String(ids[3])
		for pk: Variant in ((plans[half] as Dictionary).get("occupants", {}) as Dictionary).get("packs", []):
			if String((pk as Dictionary).get("role", "")) != "wander":
				vs.record_site_dungeon_progress(0, half, "slay", SiteDungeonSave.pack_key(pk))
				break
		_ok(rows.has(half) and String(rows[half].state) == "entered", "A10 a site left half done is 'entered'")
	# the days pass: the Chronicle moves, then the world's days (as the clock's midnight does)
	var changes: Array = []
	for _d in 10:
		vs.chronicle.call(&"advance_days", 1)
		var sm := vs.advance_world_days(1)
		changes.append_array(sm.get("site_after", []))
	var effects_ok := true
	var kinds_seen := {}
	for c: Dictionary in changes:
		kinds_seen[String(c.to)] = true
		var st := sd.site_state(String(c.site_id))
		if String(c.to) == "looted" and SiteAfterLive.row(vs, String(c.site_id)).state == "looted":
			for rw: Variant in ((SiteAfterLive.base_plan(vs.site_dungeon_roster, String(c.site_id)).get("mission", {}) as Dictionary).get("rewards", [])):
				effects_ok = effects_ok and (st.rewards_looted as Array).has(String((rw as Dictionary).room))
		if SiteAfter.is_hostile(String(c.to)) and SiteAfter.is_hostile(String(SiteAfterLive.row(vs, String(c.site_id)).state)):
			effects_ok = effects_ok and (st.packs_slain as Array).is_empty() and int(st.cleared) == 0
	_ok(not changes.is_empty() and effects_ok, "A10 ten days move %d sites (%s), and what they did holds in the save" % [changes.size(), str(kinds_seen.keys())])
	# the plan follows a change of hands
	var over_ok := true
	var n_over := 0
	for id: Variant in rows.keys():
		var p: Dictionary = (vs.ensure_site_dungeon_roster().plans_by_site_id as Dictionary)[id]
		over_ok = over_ok and String(p.get("after_key", "")) == SiteAfter.key_of(rows[id])
		if String(rows[id].faction) != "":
			n_over += 1
			over_ok = over_ok and String(p.faction) == String(rows[id].faction)
	_ok(over_ok, "A10 the roster's plans carry each row's key (%d changed hands)" % n_over)
	# the town's news, bounded
	var heard: Array = []
	for _i in 6:
		var nw := SiteAfterLive.news(vs, 0, vs.settlement_name())
		if not nw.is_empty():
			heard.append(String(nw.text))
	print("     heard: %s" % str(heard))
	_ok(not heard.is_empty() and heard.size() <= int((SiteAfter.rules().talk as Dictionary).per_day), "A10 the town tells %d lines today (at most %d)" % [heard.size(), int((SiteAfter.rules().talk as Dictionary).per_day)])
	# A11: how the lines read, every state's and every who's, on a place whose title begins with "The" and has no named neighbour
	var tid := ""
	for id: Variant in ids:
		if SiteDungeonStory.title_name(SiteAfterLive.base_plan(vs.site_dungeon_roster, String(id)), {}).begins_with("The "):
			tid = String(id)
	var TX: Dictionary = SiteAfter.theme().text
	var odd: Array = []
	var n_lines := 0
	var was_near: Dictionary = (vs.site_dungeon_roster.near_by_site_id as Dictionary).get(tid, {})
	for named: bool in [true, false]:
		vs.site_dungeon_roster.near_by_site_id[tid] = was_near if named else {}
		for group: String in ["state", "who"]:
			for k: String in (TX[group] as Dictionary):
				for part: String in ["mouth", "banner", "talk"]:
					var v: Variant = (TX[group][k] as Dictionary).get(part, "")
					for tpl: String in (v if v is Array else [v]):
						var line := SiteAfterLive._fill(tpl, vs, tid, {state = "quiet"})
						n_lines += 1
						if misread(line):
							odd.append(line)
	vs.site_dungeon_roster.near_by_site_id[tid] = was_near
	_ok(tid != "" and odd.is_empty() and n_lines > 60, "A11 %d lines read as they are said" % n_lines, str(odd.slice(0, 4)))
	_ok(misread("Don't go near The Vaults after dark.") and misread("Wild beasts are in the Vaults now, near .") and misread("Half of  has work there now.") and not misread("Word is out. The Vaults stand empty."), "A11 planted: a title within a sentence and a nameless neighbour are told")
	# save round trip through the Format-3 file
	var path := ProjectSettings.globalize_path("user://db_site_after_rt.rlmsav")
	var h0 := sd.state_hash()
	var svr := vs.save_valley(path)
	var vs2 := ValleySession.new()
	var ld := vs2.load_valley(path)
	var sd2 := SiteDungeonSave.of(vs2)
	_ok(bool(svr.get("ok", false)) and bool(ld.get("ok", false)) and sd2 != null and sd2.state_hash() == h0 and not sd2.after.is_empty(),
		"A10 the rows round-trip through the save file", "%s %s" % [str(svr.get("error", "")), str(ld.get("error", ""))])
	DirAccess.remove_absolute(path)
	vs.release()
	vs2.release()


## "The" within a sentence, or "near" nothing.
static func misread(line: String) -> bool:
	var re := RegEx.create_from_string("[^.!?\\s:\"] The |near ?[.,!?]|(of|from|by|in) {2}| {2}")
	return re.search(line) != null
