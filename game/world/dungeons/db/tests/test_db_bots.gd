extends SceneTree
## Cloud DB proof bots, CI mode (docs/cloud/db/BOTS.md): a small sample of kinds and sizes cleared by three skills
## through the player's commands, on a sim clock, with the pass/fail bands of data/dungeons/db/bots.json.
##   BT1 coverage from data: the sample is every kind of the theme x every size band; a kind or a size band added to
##       the data is in the sample with no code change (planted: an extra kind, size_bands in the rules)
##   BT2 the bands catch what they guard: a clean result set passes; each band B1..B9 has a planted row that breaks
##       it, and check() names that band
##   BT3 the CI sample is played (novice, steady, expert on each plan) and keeps to the bands
##   BT4 the player's path: every run went through the bus (levels visited and chests taken are in the save as the
##       bot counted them; a slain boss and a clear are the save's own word), nothing was poked
##   BT5 determinism: the same sample, seed and skill play the same run again
##   BT6 the delve setting is a parameter: with delve_settings.json its rows are read (supplies, defeat hours),
##       without it the bots play the place as it is
##   BT7 a kill counts toward the struck body's own pack (ValleySiteDungeons._on_site_hit): a guard of the boss's own
##       species falling is not "boss slain" (the bots found it too: by plan order alone the first guard counted to the
##       boss; the bosses part's fix keys it on the body's id, this keeps it from coming back)
##   BT8 no loop round the bot goes on for ever: a room goes by its id alone, and a driver whom his answers lead nowhere
##       (QA's stood in the crypt's lift cage: he looked for the room "L0R01|(40, 7, 33)") is given nothing more after
##       STALL_MAX of them; planted: without the guard he is asked on
## godot --headless --path game --script res://world/dungeons/db/tests/test_db_bots.gd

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
	create_timer(1700.0).timeout.connect(func() -> void:
		printerr("FAIL watchdog: the test ran past 1700 s")
		quit(2))
	_run.call_deferred()


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	print("=== DB PROOF BOTS (CI) ===")
	var cfg := DelveBotRun.config()
	_coverage(cfg)
	_bands(cfg)
	_own_pack()
	var vs := DelveBotRun.boot("")
	var world := DelveBotWorld.new()
	world.name = "DelveBotWorld"
	root.add_child(world)
	world.setup(vs)
	_stands_still(world, cfg)
	_reads(cfg)
	var rows := DelveBotRun.sample("ci", cfg)
	var skills: Array = ((cfg.sample as Dictionary).ci as Dictionary).get("skills", ["novice", "steady", "expert"])
	var results := DelveBotRun.play(world, rows, skills, cfg, "", func(r: Dictionary) -> void:
		print("  row %s: %s, %.1f min, deaths %d, back up %d, supplies %d, dead ends %d (%d), revisits %d/%d, puzzles %d/%d/%d of %d, boss %s/%s, loot %d+%d, untold %d (%d ms)" % [
			String(r.site_id), String(r.ended), float(r.minutes), int(r.deaths), int(r.retreats), int(r.supplies_used), int(r.dead_ends),
			int(r.longest_dead_end), int(r.revisits), int(r.rooms_seen), int(r.puzzles_solved), int(r.puzzles_forced), int(r.puzzles_skipped),
			int(r.puzzles), str(r.boss_reached), str(r.boss_slain), int(r.loot_found), int(r.kill_loot), int(r.untold_hits), int(r.wall_ms)]))
	# BT3
	var chk := DelveBotBands.check(results, cfg.get("bands", {}))
	_ok(results.size() == rows.size() * skills.size() and rows.size() >= 3, "BT3 the CI sample was played: %d samples x %d skills" % [rows.size(), skills.size()])
	_ok(bool(chk.ok), "BT3 the sample keeps to the bands", str(chk.fails))
	for k: Dictionary in chk.get("known", []):
		print("  known (handed to its owner, bots.json bands.known): %s %s: %s" % [String(k.band), String(k.site_id), String(k.what)])
	print(DelveBotRun.table_md(results))
	for f: Dictionary in DelveBotRun.faults(results, cfg):
		print("  fault: %s %s/%s/%s: %s" % [String(f["class"]), String(f.kind), String(f.size), String(f.skill), String(f.what)])
	# BT4
	_bus(vs, results)
	# BT5
	_determinism(world, rows, cfg, results)
	# BT6
	_setting(cfg)
	world.release()
	root.remove_child(world)
	world.free()
	vs.release()
	print("SUMMARY: %d/%d PASS, %d FAIL (%d ms)" % [_passed, _passed + _failed, _failed, Time.get_ticks_msec() - t0])
	quit(0 if _failed == 0 else 1)


## A driver who asks where to go and never goes: how often he is answered, at most `most` times. {asked, room}
static func _asks(bot: DelveBot, most: int) -> Dictionary:
	var n := 0
	var first := ""
	while n < most:
		bot._dirty = true
		bot._refresh()
		var room := bot._pick_room()
		if first == "":
			first = room
		if bot._next_task().is_empty() and room == "":
			break
		n += 1
	return {asked = n, room = first}


## BT9: a blow shown longer is read oftener, by one curve for every fight.
func _reads(cfg: Dictionary) -> void:
	var q: Dictionary = cfg.get("reading", {})
	var ok := true
	for p: float in [0.35, 0.7, 0.92]:
		ok = ok and DelveBot.reads(p, float(q.get("see_s", 0.0)), cfg) == 0.0 and is_equal_approx(DelveBot.reads(p, float(q.get("at_s", 0.0)), cfg), p)
		ok = ok and DelveBot.reads(p, 0.4, cfg) < DelveBot.reads(p, 0.7, cfg) - 0.1 and DelveBot.reads(p, 0.7, cfg) < DelveBot.reads(p, 1.2, cfg)
	_ok(ok and DelveBot.reads(0.0, 3.0, cfg) == 0.0, "BT9 nothing is read before it can be seen, 0.4 s less often than 0.7 s, 1.2 s oftener", "%.2f %.2f %.2f" % [DelveBot.reads(0.35, 0.4, cfg), DelveBot.reads(0.35, 0.7, cfg), DelveBot.reads(0.35, 1.2, cfg)])


func _stands_still(world: DelveBotWorld, cfg: Dictionary) -> void:
	var rec := SiteDungeonRecord.from_dict({site_id = "bt8", seed = 8441, kind = "crypt", tier = 1})
	rec["size"] = "den"
	world.set_sites([{site_id = "bt8", plan = SiteDungeonPlanner.plan(rec, DungeonRoster.resolve_knobs({})), slot = 1}])
	var bot := DelveBot.new(world, "bt8", "steady", cfg, {}, 5)
	bot._spawn_hero()
	bot._enter_level(0, "")
	var most := DelveBot.STALL_MAX + 20
	var got := _asks(bot, most)
	_ok((bot.plan.levels[0].rooms as Dictionary).has(got.room) and int(got.asked) <= DelveBot.STALL_MAX, "BT8 the next room is a room's id (%s), and one who only asks is let go after %d" % [got.room, int(got.asked)])
	bot.t += 1.0
	bot._dirty = true
	bot._refresh()
	_ok(not bot.stalled, "BT8 when he moves on he is answered again")
	DelveBot.stall_guard = false
	var bad := _asks(bot, most)
	DelveBot.stall_guard = true
	_ok(int(bad.asked) == most, "BT8 planted: without the guard he is asked for as long as one likes (%d)" % int(bad.asked))
	bot._teardown()


func _coverage(cfg: Dictionary) -> void:
	var ks := DelveBotRun.kinds()
	var bands := DelveBotRun.sizes(cfg)
	var full := DelveBotRun.sample("full", cfg)
	var seen := {}
	for r: Dictionary in full:
		seen["%s|%s" % [r.kind, r.size]] = true
	var all := true
	for k: String in ks:
		for b: Dictionary in bands:
			all = all and seen.has("%s|%s" % [k, b.id])
	_ok(ks.size() >= 13 and not bands.is_empty() and all, "BT1 the full sample is every kind x every size band (%d x %d)" % [ks.size(), bands.size()])
	# planted: a kind the theme does not have yet, size bands the rules do not have yet
	var more: Array = ks.duplicate()
	more.append("zz_planted_kind")
	var with_kind := DelveBotRun.sample("full", cfg, {all_kinds = more})
	_ok(with_kind.any(func(r: Dictionary) -> bool: return String(r.kind) == "zz_planted_kind"), "BT1 planted: a kind added to the data is sampled")
	var RU := SiteDungeonPlanner.rules().duplicate(true)
	RU["size_bands"] = {order = ["den", "hold"], den = {tiers = [1, 1], minutes = [3, 8]}, hold = {tiers = [1, 2], minutes = [10, 30]}}
	var with_den := DelveBotRun.sample("ci", cfg, {rules = RU})
	_ok(with_den.any(func(r: Dictionary) -> bool: return String(r.size) == "den" and bool(r.size_own)), "BT1 planted: a den size band in the rules is sampled (the record asks for it)")
	var ci := DelveBotRun.sample("ci", cfg)
	_ok(ci.all(func(r: Dictionary) -> bool: return ks.has(String(r.kind))), "BT1 the CI sample draws from the theme's kinds", "%d rows" % ci.size())


func _clean_row(skill: String) -> Dictionary:
	return {site_id = "x_" + skill, kind = "cave", size = "hold", tier = 1, skill = skill, cleared = true, deaths = 0,
		untold_deaths = 0, longest_dead_end = 1, empty_in_a_row = 1, revisits = 2, rooms_seen = 5, ended = "cleared",
		minutes = 4.0, minutes_band = [10, 30]}


func _bands(cfg: Dictionary) -> void:
	var B: Dictionary = cfg.get("bands", {})
	var clean: Array = [_clean_row("novice"), _clean_row("steady"), _clean_row("expert")]
	_ok(bool(DelveBotBands.check(clean, B).ok), "BT2 a clean result set keeps to every band")
	var plants := {
		"B1": func(rs: Array) -> void: rs[1].cleared = false; rs[1].ended = "gave_up",
		"B2": func(rs: Array) -> void: rs[2].deaths = int(B.get("expert_deaths_per_run_max", 1)) + 1,
		"B3": func(rs: Array) -> void:
			for i in int(B.get("expert_deaths_total_max", 2)) + 1:
				var r := _clean_row("expert")
				r.deaths = 1
				rs.append(r),
		"B4": func(rs: Array) -> void: rs[0].untold_deaths = int(B.get("untold_deaths_max", 0)) + 1,
		"B5": func(rs: Array) -> void: rs[0].longest_dead_end = int(B.get("dead_end_rooms_max", 3)) + 1,
		"B6": func(rs: Array) -> void: rs[0].empty_in_a_row = int(B.get("empty_rooms_in_a_row_max", 4)) + 1,
		"B7": func(rs: Array) -> void: rs[1].revisits = int(ceil(float(B.get("steady_revisit_ratio_max", 2.5)) * 5.0)) + 1,
		"B8": func(rs: Array) -> void: rs[0].ended = "stuck",
		"B9": func(rs: Array) -> void: rs[1].minutes = 30.0 * float(B.get("steady_minutes_over_band_max", 2.5)) + 1.0,
	}
	for band: String in DelveBotBands.ALL:
		var rs: Array = []
		for r: Dictionary in clean:
			rs.append(r.duplicate(true))
		(plants[band] as Callable).call(rs)
		var chk := DelveBotBands.check(rs, B)
		_ok(not bool(chk.ok) and (chk.counts as Dictionary).has(band) and (chk.counts as Dictionary).size() == 1,
			"BT2 planted fault for %s is caught (and only that band)" % band, str(chk.counts))


	# a known fault (handed to its owner) is listed, not failed, for its kind only
	var Bk := B.duplicate(true)
	Bk["known"] = [{band = "B1", kind = "zz_known", owner = "test", why = "planted"}]
	var rk: Array = [_clean_row("novice"), _clean_row("steady"), _clean_row("expert")]
	rk[1].kind = "zz_known"
	rk[1].cleared = false
	var ck := DelveBotBands.check(rk, Bk)
	rk[1].kind = "cave"
	var ck2 := DelveBotBands.check(rk, Bk)
	_ok(bool(ck.ok) and (ck.known as Array).size() == 1 and not bool(ck2.ok) and (ck2.counts as Dictionary).has("B1"),
		"BT2 planted: a known fault is listed for its own kind and still caught for any other", "%s / %s" % [str(ck.known), str(ck2.counts)])


class _Bus extends RefCounted:
	var sent: Array = []
	func submit_sim_command(slot: int, op: StringName, args: Dictionary) -> Dictionary:
		sent.append([slot, String(op), args.duplicate()])
		return {ok = true}


class _World extends Node3D:
	var session: Object = null


func _own_pack() -> void:
	var w := _World.new()
	var bus := _Bus.new()
	w.session = bus
	var sd := ValleySiteDungeons.new(w)
	var rows := [{id = "0/R2/ghast#0", pack_key = "0/R2/ghast", species = "ghast", role = "boss"},
		{id = "0/R4/ghast#0", pack_key = "0/R4/ghast", species = "ghast", role = "guard"}]
	var plan := {occupants = {packs = [{level = 0, room = "R2", species = "ghast", role = "boss"}, {level = 0, room = "R4", species = "ghast", role = "guard"}]}}
	sd.slots[1] = {site_id = "s", plan = plan, occupants = rows, pack_bodies = ValleySiteDungeons.field_roster(rows, []).pack_bodies}
	sd._on_site_hit({defeated = true, target_kind = "ghast", target_id = "site_0/R4/ghast#0", slot = 0}, 1)
	var first := String((bus.sent[0] as Array)[2].arg) if not bus.sent.is_empty() else ""
	# planted: a hit that names no body of the level falls back to the plan's order (the boss's pack first)
	sd.slots[1].pack_bodies = ValleySiteDungeons.field_roster(rows, []).pack_bodies
	sd._on_site_hit({defeated = true, target_kind = "ghast", target_id = "site_nobody", slot = 0}, 1)
	var second := String((bus.sent[1] as Array)[2].arg) if bus.sent.size() > 1 else ""
	_ok(first == "0/R4/ghast" and second == "0/R2/ghast", "BT7 the guard's fall slays the guard's pack, not the boss's", "%s / planted %s" % [first, second])
	w.free()


func _bus(vs: ValleySession, results: Array) -> void:
	var save := SiteDungeonSave.of(vs)
	var bad: Array = []
	for r: Dictionary in results:
		var sid := String(r.site_id)
		var st := save.site_state(sid)
		var ss := save.slot_state(0, sid)
		if not (ss.get("levels_visited", []) as Array).has(0):
			bad.append("%s: level 0 not visited in the save" % sid)
		if (ss.get("rewards_taken", []) as Array).size() != int(r.loot_found):
			bad.append("%s: chests %d in the save, %d counted" % [sid, (ss.get("rewards_taken", []) as Array).size(), int(r.loot_found)])
		if bool(r.cleared) != (int(st.get("cleared", 0)) == 1) or bool(r.boss_slain) != (int(st.get("boss_slain", 0)) == 1):
			bad.append("%s: cleared/boss differ from the save" % sid)
		if int(r.kills) > 0 and (st.get("packs_slain", []) as Array).is_empty():
			bad.append("%s: kills but no pack slain over the bus" % sid)
	_ok(bad.is_empty(), "BT4 every run's progress is the save's own (over the CommandBus)", str(bad))


func _determinism(world: DelveBotWorld, rows: Array, cfg: Dictionary, results: Array) -> void:
	var again := DelveBotRun.play(world, [rows[0]], ["steady"], cfg, "", Callable(), "_again")
	var first: Dictionary = {}
	for r: Dictionary in results:
		if String(r.skill) == "steady" and int(r.seed) == int((rows[0] as Dictionary).seed) and String(r.kind) == String((rows[0] as Dictionary).kind) and String(r.size) == String((rows[0] as Dictionary).size):
			first = r.duplicate()
			break
	var b: Dictionary = (again[0] as Dictionary).duplicate()
	for k: String in ["wall_ms", "site_id"]:
		first.erase(k)
		b.erase(k)
	var diff: Array = []
	for k: String in first.keys():
		if JSON.stringify(DelveBotRun.json_safe({v = first[k]})) != JSON.stringify(DelveBotRun.json_safe({v = b.get(k)})):
			diff.append("%s: %s vs %s" % [k, str(first[k]), str(b.get(k))])
	_ok(not first.is_empty() and diff.is_empty(), "BT5 the same sample, seed and skill play the same run", str(diff))


func _setting(_cfg: Dictionary) -> void:
	var doc := DelveBotRun.settings_doc()
	if doc.is_empty():
		_ok(DelveBotRun.settings().is_empty() and DelveBotRun.setting_row("").is_empty(), "BT6 no delve settings in the data yet: the bots play the place as it is")
		return
	var ids := DelveBotRun.settings()
	var all := true
	for id: Variant in ids:
		all = all and (DelveBotRun.setting_row(String(id)).has("supplies"))
	_ok(not ids.is_empty() and all and DelveBotRun.has_setting_knob(), "BT6 every delve setting is a parameter the bots read (%d)" % ids.size())
