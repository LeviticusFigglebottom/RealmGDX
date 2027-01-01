extends SceneTree
## Cloud DB item 2, the boss layer without a world (docs/cloud/db/BOSSES.md). Each check carries a planted fault.
##   BU1  the data and the theme text are sound (DbBossBook.lint is clean), at least 15 bosses; planted faults each
##        caught by name (a one-phase boss, an unknown signature, room action, damage type, source, body, kind, ending
##        kind, a cost over the cap, a weakness nobody can learn, text missing)
##   BU2  every boss pack the planner makes for today's 13 kinds (every faction, every boss body, biome swaps) has a
##        boss; the new kinds' bosses fit whatever body their plans field; a plan of no listed kind and body has none
##   BU3  phases follow health and never go back, two at once when a blow takes it past both (planted: a phase table
##        out of order is refused by lint)
##   BU4  tells: every signature-th wind-up is the phase's signature, shown longer; knowing the weakness lengthens it;
##        the dark shortens it; all within the rule's band (planted: a 9 s base is clamped)
##   BU5  the weakness changes the fight measurably when known: weak type, open while winding, one ward anchor fewer
##   BU6  the other ways out: refused without the knowledge, before the phase, without the coin; saved for everyone;
##        a second refused; seal then starve; the coin moves through the purse; the deed history names the boss
##   BU7  the save keeps who knows what and how the boss ended; round-trips; an unused save keeps its old bytes
##   BU8  a fair arena: a wide clear room passes, a narrow one fails and drops collapse and fire, a cluttered one fails
##   BU12 named strokes (the vault's warden): a round shows them all, the guard-breaking sweep has the longest tell and
##        light and knowledge lengthen it; a boss without them is unchanged; planted: an unknown stroke, one without an
##        answer, an unfair tell, one without words
##   BU13 every boss asks for a parry with one stroke and forbids it with another, and says which; the tier's band keeps
##        a rat's body a fight and a wyrm's winnable; planted: a boss without a parry stroke, without a dodge stroke, an
##        unknown second signature, a second signature without words
##   BU19 no stroke of any lord, plain or named, in any part, in the dark and on the hardest delve, falls sooner than it can be read
##        (`tell_s`: LordShow stands clear 0.4 s in it); planted: the band as it was lets some through
##   BU9  names: a named boss's name is the plan's (same seed, same name), an unnamed one is titled by its body
## godot --headless --path game --script res://world/dungeons/db/tests/test_db_bosses_unit.gd

var fails := 0
var passes := 0


func _ok(c: bool, what: String) -> void:
	print(("  [PASS] " if c else "  [FAIL] ") + what)
	if c:
		passes += 1
	else:
		fails += 1


class FakeSurfaces:
	extends RefCounted
	var coin := {0: 100}
	func has_player(s: int) -> bool:
		return coin.has(s)
	func coin_of(s: int) -> int:
		return int(coin.get(s, 0))
	func credit_coin(s: int, d: int) -> int:
		coin[s] = int(coin.get(s, 0)) + d
		return int(coin[s])


class SlaySession:
	extends RefCounted
	var slain: Array = []
	func submit_sim_command(_slot: int, op: StringName, args: Dictionary) -> Dictionary:
		if op == &"site_dungeon_progress" and String(args.action) == "slay":
			slain.append(String(args.arg))
		return {"ok": true}


class SlayWorld:
	extends Node3D
	var session := SlaySession.new()


class FakeGame:
	extends RefCounted
	var subs := {}
	func get_subsystem(n: String) -> Object:
		return subs.get(n, null)
	func register_subsystem(n: String, o: Object) -> void:
		subs[n] = o


class FakeSession:
	extends RefCounted
	var surfaces := FakeSurfaces.new()
	var game_session := FakeGame.new()
	var site_dungeon_roster: Dictionary = {}
	var learnt: Array = []
	func submit_sim_command(slot: int, op: StringName, args: Dictionary) -> Dictionary:
		learnt.append([slot, String(op), args.duplicate()])
		var sv := SiteDungeonSave.of(self)
		if String(args.get("action", "")) == "boss_learn":
			return {ok = true, result = sv.learn_boss(slot, String(args.site_id), String(args.arg))}
		return {ok = false}
	var purse = null
	var deed_history: Array = []
	var emitted: Array = []
	var t := 1440 * 10
	func _current_chronicle_tick() -> int:
		return t
	func _emit_site_dungeon_hook_records(slot: int, recs: Array, site_id: String, salt: int) -> int:
		emitted.append_array(recs)
		return recs.size()


## [how many strokes, those that land within `least` seconds of their sign], from the quickest base a body has on the hardest delve.
func _too_quick(least: float) -> Array:
	var n := 0
	var out: Array = []
	var all: Array = (DbBossBook.data().bosses as Array).duplicate()
	for b: Dictionary in DbBossBook.data().bosses:                    # (and in the halls made for them)
		if b.has("hall"):
			all.append(DbBossBook.in_hall(b).merged({id = String(b.id) + "@hall"}, true))
	for b: Dictionary in all:
		var f := DbBossFight.new(b)
		for dark: bool in [false, true]:
			f.dark = dark
			for p in f.phases().size():
				f.phase = p
				for k in range(0, 13):
					var w := f.windup(k, 0.35 * 0.75, false)
					n += 1
					if float(w.s) < least - 1e-6:
						out.append("%s part %d %s%s: %.2f" % [b.id, p + 1, w.sig, w.stroke, w.s])
	return [n, out]


func _initialize() -> void:
	var D := DbBossBook.data()
	var T := DbBossBook.text()
	var SP := DbBossBook.species_ids()
	var TH := SiteDungeonPlanner.theme_kinds()
	var KINDS: Dictionary = TH.get("kinds", {})
	var PENDING := ["crypt", "dragon_roost", "beast_nest", "insect_hive", "oubliette", "smugglers_cove", "haunted_manor",
		"ice_cavern", "fey_hollow", "cult_shrine", "siege_tunnel", "vault_library"]
	# ---------------------------------------------------------------- BU1
	var errs := DbBossBook.lint(D, T, SP, KINDS, PENDING)
	_ok(errs.is_empty() and (D.bosses as Array).size() >= 15, "BU1 the boss data and text are sound: %d bosses, %d faults %s" % [(D.bosses as Array).size(), errs.size(), str(errs.slice(0, 6))])
	var planted := {
		"phases_not_2_or_3": func(d: Dictionary, _t: Dictionary) -> void: (d.bosses[0].phases as Array).resize(1),
		"unknown_signature": func(d: Dictionary, _t: Dictionary) -> void: d.bosses[0].phases[1]["sig"] = "kiss",
		"unknown_room_action": func(d: Dictionary, _t: Dictionary) -> void: d.bosses[0].phases[1]["room"] = ["confetti"],
		"unknown_dtype": func(d: Dictionary, _t: Dictionary) -> void: d.bosses[0].weakness["dtype"] = "tickle",
		"weakness_not_learnable": func(d: Dictionary, _t: Dictionary) -> void: d.bosses[0].weakness["from"] = [],
		"unknown_source": func(d: Dictionary, _t: Dictionary) -> void: d.bosses[0].weakness["from"] = ["dream"],
		"weakness_changes_nothing": func(d: Dictionary, _t: Dictionary) -> void: d.bosses[2].weakness = {"dtype": "", "open": false, "from": ["rumour"]},
		"unknown_body": func(d: Dictionary, _t: Dictionary) -> void: (d.bosses[0].bodies as Array).append("nobody_at_all"),
		"unknown_kind": func(d: Dictionary, _t: Dictionary) -> void: (d.bosses[0].kinds as Array).append("moon_base"),
		"unknown_ending_kind": func(d: Dictionary, _t: Dictionary) -> void: d.bosses[0].endings[0]["kind"] = "duel_at_dawn",
		"cost_over_cap": func(d: Dictionary, _t: Dictionary) -> void: d.bosses[2].endings[0]["cost_cp"] = 99999,
		"from_phase_never_comes": func(d: Dictionary, _t: Dictionary) -> void: (d.bosses as Array).filter(func(b: Dictionary) -> bool: return (b.endings as Array).size() > 1)[0].endings[1]["from_phase"] = 7,
		"phase_1_threshold": func(d: Dictionary, _t: Dictionary) -> void: d.bosses[0].phases[1]["at"] = 1.5,
		"text_no_tell": func(_d: Dictionary, t: Dictionary) -> void: (t.bosses.barrow_king.tells as Dictionary).erase("sweep"),
		"text_no_weakness_line": func(_d: Dictionary, t: Dictionary) -> void: t.bosses.barrow_king.weakness["record"] = "",
		"namesake": func(_d: Dictionary, t: Dictionary) -> void: (t.bosses.blight_source.names as Array).append("Physician Maud Harrow"),
		"said_twice": func(_d: Dictionary, t: Dictionary) -> void: (t.bosses.blight_source.names as Array).append("Physician Ibb Tansley"),
		"named_without_names": func(_d: Dictionary, t: Dictionary) -> void: t.bosses.barrow_king["names"] = [],
		"text_ending_rest_no_prompt": func(_d: Dictionary, t: Dictionary) -> void: (t.bosses.barrow_king.endings.rest as Dictionary).erase("prompt"),
		"text_cues_count": func(_d: Dictionary, t: Dictionary) -> void: (t.bosses.barrow_king.cues as Array).pop_back(),
		"too_few_bosses": func(d: Dictionary, _t: Dictionary) -> void: (d.bosses as Array).resize(9),
		"no_text": func(_d: Dictionary, t: Dictionary) -> void: (t.bosses as Dictionary).erase("rat_king"),
	}
	var caught := 0
	var missed: Array = []
	for want: String in planted:
		var d2: Dictionary = D.duplicate(true)
		var t2: Dictionary = T.duplicate(true)
		(planted[want] as Callable).call(d2, t2)
		var e2 := DbBossBook.lint(d2, t2, SP, KINDS, PENDING)
		if e2.any(func(x: String) -> bool: return x.contains(want)):
			caught += 1
		else:
			missed.append(want)
	_ok(caught == planted.size(), "BU1 planted faults caught: %d of %d %s" % [caught, planted.size(), str(missed)])

	# ---------------------------------------------------------------- BU2
	var facs: Dictionary = TH.get("factions", {})
	var holes: Array = []
	var tried := 0
	for k: String in KINDS:
		for f_v: Variant in (KINDS[k] as Dictionary).get("factions", {}):
			var f := String(f_v)
			var fac: Dictionary = facs.get(f, {})
			var bodies: Array = (fac.get("boss", []) as Array).duplicate()
			for sw: Variant in (fac.get("biome_swap", {}) as Dictionary).values():
				for b: Variant in (sw as Dictionary).get("boss", []):
					if not bodies.has(b):
						bodies.append(b)
			for b: Variant in bodies:
				tried += 1
				var pl := {kind = k, faction = f, occupants = {faction = f, packs = [{role = "boss", species = String(b), level = 0, room = "r"}]}}
				if DbBossBook.pick(pl).is_empty():
					holes.append("%s/%s/%s" % [k, f, String(b)])
	_ok(holes.is_empty() and tried > 40, "BU2 every boss body of every faction of today's kinds has a boss (%d tried) %s" % [tried, str(holes)])
	var new_ok := 0
	var new_n := 0
	for k: String in ["dragon_roost", "insect_hive", "oubliette", "haunted_manor", "ice_cavern", "fey_hollow", "siege_tunnel"]:
		new_n += 1
		var pl := {kind = k, faction = "whatever", occupants = {packs = [{role = "boss", species = "skeleton", level = 0, room = "r"}]}}
		if not DbBossBook.pick(pl).is_empty():
			new_ok += 1
	var none := DbBossBook.pick({kind = "moon_base", faction = "nobody", occupants = {packs = [{role = "boss", species = "skeleton"}]}})
	_ok(new_ok == new_n and none.is_empty(), "BU2 the new kinds' bosses fit any body (%d of %d); an unknown kind and body has none (planted)" % [new_ok, new_n])
	var knobs := DungeonRoster.resolve_knobs({})
	var real_n := 0
	var real_bad: Array = []
	for k: String in KINDS:
		for s in 4:
			var p := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "u%d" % s, seed = 9100 + s * 7919, kind = k, tier = 2 + s, biome = ["mixed_forest", "tundra", "jungle", "volcanic"][s]}), knobs)
			if DbBossBook.boss_pack(p).is_empty():
				continue
			real_n += 1
			if DbBossBook.card(p).is_empty():
				real_bad.append("%s/%s/%s" % [k, String(p.get("faction", "")), String(DbBossBook.boss_pack(p).species)])
	_ok(real_n > 20 and real_bad.is_empty(), "BU2 planner plans (%d with a boss pack) all have a boss %s" % [real_n, str(real_bad)])

	# ---------------------------------------------------------------- BU3
	var bk := DbBossBook.def_of("barrow_king")
	var f := DbBossFight.new(bk)
	var e0 := f.on_hp(0.9)
	var e1 := f.on_hp(0.5)
	var e2b := f.on_hp(0.8)
	var e3 := f.on_hp(0.2)
	_ok(e0.is_empty() and e1.size() == 1 and int(e1[0].phase) == 1 and (e1[0].room as Array).has("adds") and e2b.is_empty() and e3.size() == 1 and (e3[0].room as Array).has("dark") and f.phase == 2,
		"BU3 phases follow health (0.9 none, 0.5 -> 1 with adds, 0.8 back none, 0.2 -> 2 with dark)")
	var f2 := DbBossFight.new(bk)
	var both := f2.on_hp(0.1)
	_ok(both.size() == 2 and int(both[1].phase) == 2, "BU3 one blow past two thresholds passes both phases in order")

	# ---------------------------------------------------------------- BU4
	var R := DbBossBook.rules()
	var f3 := DbBossFight.new(bk)
	var w1 := f3.windup(1, 0.6, false)
	var w3 := f3.windup(3, 0.6, false)
	var w3k := f3.windup(3, 0.6, true)
	f3.dark = true
	var w3d := f3.windup(3, 0.6, false)
	f3.dark = false
	var wbig := f3.windup(3, 9.0, true)
	var sig_k := float(R.signatures.heavy.windup_k)
	_ok(String(w1.sig) == "" and String(w3.sig) == "heavy" and is_equal_approx(float(w3.s), 0.6 * sig_k) and float(w3k.s) > float(w3.s) + 0.29
			and float(w3d.s) < float(w3.s) and float(wbig.s) <= float((R.tell_s as Array)[1]) + 1e-6 and float(w3.deal_k) > 1.5,
		"BU4 the 3rd wind-up is the signature (%.2f s vs %.2f), known %.2f s, dark %.2f s, a 9 s base clamped to %.2f; it lands x%.2f" % [float(w3.s), float(w1.s), float(w3k.s), float(w3d.s), float(wbig.s), float(w3.deal_k)])

	# ---------------------------------------------------------------- BU19
	var least_s := LordShow.CLEAR_S + LordShow.QUICKEST_S * 0.5 + OccupantBody.STRIKE_S
	var quick := _too_quick(least_s)
	var was_band: Array = R.tell_s
	R["tell_s"] = [0.45, was_band[1]]
	var quick_was := _too_quick(least_s)
	R["tell_s"] = was_band
	_ok(int(quick[0]) > 200 and (quick[1] as Array).is_empty() and (quick_was[1] as Array).size() > 10,
		"BU19 %d strokes of all lords, none under %.2f s %s (planted: %d)" % [quick[0], least_s, (quick[1] as Array).slice(0, 5), (quick_was[1] as Array).size()])

	# ---------------------------------------------------------------- BU5
	var f4 := DbBossFight.new(bk)
	var unknown := f4.taken_k("heat", true, false)
	var weak := f4.taken_k("heat", false, true)
	var open := f4.taken_k("cut", true, true)
	var plain := f4.taken_k("cut", false, true)
	var lich := DbBossFight.new(DbBossBook.def_of("bone_lich"))
	var a_unk := lich.raise_ward(false)
	var warded := lich.taken_k("crush", false, false)
	var a_kn := lich.ward_anchors(true)
	var fell := false
	for i in a_unk:
		fell = lich.break_anchor()
	_ok(is_equal_approx(unknown, 1.0) and weak > 1.4 and open > 1.5 and is_equal_approx(plain, 1.0) and warded < 0.3 and a_kn == a_unk - 1 and fell and not lich.warded,
		"BU5 known weakness: heat x%.2f (unknown x%.2f), opening x%.2f; a ward takes x%.2f, %d anchors (%d known), broken it falls" % [weak, unknown, open, warded, a_unk, a_kn])

	# ---------------------------------------------------------------- BU6 / BU7
	var plan := _plan_for("barrow", "restless_dead", "barrow_wight")
	var c := DbBossBook.card(plan)
	var sess := FakeSession.new()
	var save := SiteDungeonSave.new()
	var sid := String(plan.site_id)
	var r_nk := DbBossEnd.apply(sess, save, 0, sid, "rest", plan)
	save.learn_boss(0, sid, "record")
	var r_ok := DbBossEnd.apply(sess, save, 0, sid, "rest", plan)
	var r_again := DbBossEnd.apply(sess, save, 0, sid, "rest", plan)
	var st := save.site_state(sid)
	_ok(not bool(r_nk.ok) and String(r_nk.why) == "needs_known" and bool(r_ok.ok) and not bool(r_again.ok) and (st.packs_slain as Array).has(String(c.pack_key))
			and (st.rewards_looted as Array).has(String(c.room)) and save.boss_settled(sid) and int(st.boss_slain) == 0,
		"BU6 lay to rest: refused unknown (%s), taken known, refused twice; the pack dealt with, the grave-gold left (forfeit), not slain" % String(r_nk.why))
	var hist := sess.deed_history.filter(func(h: Dictionary) -> bool: return String(h.deed_kind) == "site_dungeon_boss_ending")
	_ok(hist.size() == 1 and String(hist[0].boss_name) == String(c.name) and String(hist[0].text).contains(String(c.given)) and sess.emitted.size() >= 2,
		"BU6 the deed history names %s: \"%s\"; a deed and a journal entry go out" % [String(c.name), String(hist[0].text) if not hist.is_empty() else ""])
	# bandit: pay off (coin), spare (phase)
	var bp := _plan_for("ruin_hideout", "bandits", "bandit")
	var bsid := String(bp.site_id)
	var save2 := SiteDungeonSave.new()
	var sess2 := FakeSession.new()
	sess2.surfaces.coin[0] = 20
	var poor := DbBossEnd.apply(sess2, save2, 0, bsid, "pay_off", bp)
	var early := DbBossEnd.apply(sess2, save2, 0, bsid, "spare", bp, {}, 1)
	sess2.surfaces.coin[0] = 100
	var paid := DbBossEnd.apply(sess2, save2, 0, bsid, "pay_off", bp)
	_ok(String(poor.why) == "short_funds" and String(early.why) == "needs_phase" and bool(paid.ok) and int(sess2.surfaces.coin[0]) == 40,
		"BU6 paying off: refused at 20 coin (%s), spare refused before phase 2 (%s), paid at 100 -> %d left" % [String(poor.why), String(early.why), int(sess2.surfaces.coin[0])])
	# troll: seal, then starve; the trick slays
	var tp := _plan_for("cave", "goblins", "cave_troll")
	var tsid := String(tp.site_id)
	var save3 := SiteDungeonSave.new()
	var sess3 := FakeSession.new()
	var early_starve := DbBossEnd.apply(sess3, save3, 0, tsid, "starved", tp)
	var seal := DbBossEnd.apply(sess3, save3, 0, tsid, "seal_it_in", tp)
	var sealed_settled := save3.boss_settled(tsid)
	var starve := DbBossEnd.apply(sess3, save3, 0, tsid, "starved", tp)
	var save4 := SiteDungeonSave.new()
	save4.learn_boss(0, tsid, "rumour")
	var trick := DbBossEnd.apply(sess3, save4, 0, tsid, "bring_the_roof", tp)
	_ok(not bool(early_starve.ok) and bool(seal.ok) and not sealed_settled and bool(starve.ok) and save3.boss_settled(tsid)
			and (save3.boss_end_tags(tsid) as Array).has("sealed@10") and bool(trick.ok) and (trick.events as Array).has("boss_slain") and int(save4.site_state(tsid).boss_slain) == 1,
		"BU6 sealed in (day 10) is not settled, starved it is; a starve before a seal is refused; the roof trick slays it %s" % str(save3.boss_end_tags(tsid)))
	# BU7
	var d0 := save.to_dict(0)
	var sh := save.save_shared_dict()
	var twin := SiteDungeonSave.new()
	twin.load_shared_dict(sh)
	twin.from_dict(0, d0)
	var blank := SiteDungeonSave.new()
	blank.visit_level(0, "x", 0)
	blank.slay(0, "x", "0/r/a")
	_ok(twin.state_hash() == save.state_hash() and JSON.stringify(d0).contains("boss_known") and JSON.stringify(sh).contains("boss_end")
			and not JSON.stringify(blank.to_dict(0)).contains("boss_known") and not JSON.stringify(blank.save_shared_dict()).contains("boss_end"),
		"BU7 the save round-trips boss_known and boss_end; a save without them keeps the old shape")

	# ---------------------------------------------------------------- BU8
	var wide := _room_built(15.0, 5.0)
	var narrow := _room_built(8.0, 5.0)
	var a_w := DbBossBook.arena(wide.built, "boss", wide.reach)
	var a_n := DbBossBook.arena(narrow.built, "boss", narrow.reach)
	var clutter := _room_built(15.0, 5.0, true)
	var a_c := DbBossBook.arena(clutter.built, "boss", clutter.reach)
	var fn := DbBossFight.new(DbBossBook.def_of("pillar_troll"), {}, a_n.drop)
	fn.on_hp(0.5)
	var dropped := fn.on_hp(0.2)
	_ok(bool(a_w.ok) and not bool(a_n.ok) and String(a_n.why) == "narrow" and not bool(a_c.ok) and String(a_c.why) == "cluttered"
			and (a_n.drop as Array).has("collapse") and dropped.size() == 1 and not (dropped[0].room as Array).has("collapse"),
		"BU8 fair arena: 15 m clear passes (share %.2f), 8 m fails (narrow), cluttered fails (share %.2f); a tight room's collapse is dropped" % [float(a_w.share), float(a_c.share)])

	# ---------------------------------------------------------------- BU12
	var wd := DbBossBook.def_of("vault_warden")
	var wf := DbBossFight.new(wd)
	var seen := {}
	for i in range(1, 7):
		var w := wf.windup(i, 0.8, false)
		seen[w.stroke] = w
	var sw: Dictionary = seen.get("great_sweep", {})
	var th: Dictionary = seen.get("thrust", {})
	var longest := seen.values().all(func(x: Dictionary) -> bool: return float(sw.get("s", 0.0)) >= float(x.s))
	var sw_known := float(wf.windup(6, 0.8, true).s)
	wf.tell_add_s = 0.2
	var sw_lit := float(wf.windup(6, 0.8, false).s)
	wf.tell_add_s = 0.0
	wf.on_hp(0.45)
	var p2 := String(wf.windup(1, 0.8, false).stroke)
	_ok(seen.size() == 5 and longest and bool(sw.get("guard_break", false)) and float(th.get("cone_deg", 0.0)) > 0.0 and sw_known > float(sw.s) and sw_lit > float(sw.s) and wf.phase == 1 and p2 == "great_sweep",
		"BU12 named strokes: %d shown in one round, the sweep longest (%.2f s, known %.2f, lit %.2f) and through a guard, the thrust %.0f degrees wide; phase two opens with %s" % [seen.size(), float(sw.get("s", 0.0)), sw_known, sw_lit, float(th.get("cone_deg", 0.0)), p2])
	var old_boss := DbBossFight.new(DbBossBook.def_of("barrow_king")).windup(3, 0.8, false)
	_ok(String(old_boss.stroke) == "" and String(old_boss.sig) == "heavy", "BU12 a boss without named strokes fights as before (its third is %s)" % old_boss.sig)
	var planted_strokes := {
		"unknown_stroke": func(b: Dictionary, _x: Dictionary) -> void: (b.phases[0].strokes as Array).append("cartwheel"),
		"no_answer": func(b: Dictionary, _x: Dictionary) -> void: b.strokes.great_sweep["reach_add_m"] = 1.0,
		"unfair_numbers": func(b: Dictionary, _x: Dictionary) -> void: b.strokes.thrust["windup_k"] = 0.2,
		"text_no_stroke": func(_b: Dictionary, x: Dictionary) -> void: (x.answer as Dictionary).erase("thrust"),
	}
	var caught_s := 0
	for want: String in planted_strokes:
		var d3: Dictionary = D.duplicate(true)
		var t3: Dictionary = T.duplicate(true)
		(planted_strokes[want] as Callable).call(DbBossBook.def_of("vault_warden", d3), t3.bosses.vault_warden)
		caught_s += int(DbBossBook.lint(d3, t3, SP, KINDS, PENDING).any(func(x: String) -> bool: return x.contains(want)))
	_ok(caught_s == planted_strokes.size(), "BU12 planted stroke faults caught: %d of %d" % [caught_s, planted_strokes.size()])
	# ---------------------------------------------------------------- BU13
	var hv := DbBossFight.new(bk).windup(3, 0.6, false)
	var gl := DbBossFight.new(DbBossBook.def_of("grey_lady"))
	var g3 := gl.windup(3, 0.6, false)
	var g6 := gl.windup(6, 0.6, false)
	var swp: Dictionary = {}
	var kf := DbBossFight.new(bk)
	kf.on_hp(0.5)
	swp = kf.windup(3, 0.6, false)
	_ok(String(hv.read) == "parry" and float(hv.parry_reel_k) > 1.5 and not bool(hv.guard_break) and String(swp.read) == "dodge" and bool(swp.guard_break)
			and String(g3.sig) == "gaze" and String(g6.sig) == "heavy",
		"BU13 a heavy stroke asks for a parry (it opens him x%.1f as long), a sweep forbids one, two signatures of a phase take turns (%s, %s)" % [float(hv.parry_reel_k), g3.sig, g6.sig])
	var rat := DbBossBook.body_band(18.0, 3.0, 1)
	var wyrm := DbBossBook.body_band(9600.0, 90.0, 1)
	var deep := DbBossBook.body_band(9600.0, 90.0, 6)
	_ok(float(rat.health) >= 200.0 and float(rat.damage) >= 10.0 and float(wyrm.health) <= 500.0 and float(wyrm.damage) <= 25.0 and float(deep.health) > float(wyrm.health) * 2.0,
		"BU13 the place decides how hard the fight is: a rat's body %d health, a wyrm's %d at tier 1 and %d at tier 6" % [int(rat.health), int(wyrm.health), int(deep.health)])
	# ---------------------------------------------------------------- BU14
	var fnt := DbBossFight.new(bk)
	var none_first := range(1, 13).all(func(n: int) -> bool: return (fnt.windup(n, 0.6, false).into as Dictionary).is_empty())
	fnt = DbBossFight.new(bk)
	fnt.on_hp(0.2)
	var fw1 := fnt.windup(3, 0.3, false)
	var fw2 := fnt.windup(6, 0.3, false)
	var fw_into: Dictionary = fw2.into
	_ok(none_first and (fw1.into as Dictionary).is_empty() and String(fw2.read) == "parry" and String(fw_into.get("read", "")) == "dodge" and bool(fw_into.get("guard_break", false))
			and float(fw2.turns_s) >= 0.6 and float(fw2.s) >= float(fw2.turns_s) + 0.5,
		"BU14 a false stroke: never in the first phase, the first in earnest, the second a %s that turns %.1f s before it lands (shown %.1f s) into a blow with the answer %s" % [fw2.sig, float(fw2.turns_s), float(fw2.s), fw_into.get("read", "")])
	fnt.dark = true
	var dk1 := fnt.windup(9, 0.6, false)
	var dk2 := fnt.windup(12, 0.6, false)
	fnt.dark = false
	fnt.feints = false
	var bg1 := fnt.windup(3, 0.6, false)
	var bg2 := fnt.windup(6, 0.6, false)
	_ok([dk1, dk2, bg1, bg2].all(func(w: Dictionary) -> bool: return (w.into as Dictionary).is_empty()), "BU14 none in the dark, none where the place is for beginners")
	# ---------------------------------------------------------------- BU42: learn, use, change
	var lords := (DbBossBook.data().bosses as Array).filter(func(b: Dictionary) -> bool: return b.has("hall") and (b.hall as Dictionary).has("phases"))      # (the barrow king fights in his hall by his own parts)
	var odd: Array = []
	for b: Dictionary in lords:
		odd.append_array(DbBossBook.learn_use_change(b))
	var bad_one: Dictionary = (lords[0] as Dictionary).duplicate(true)
	bad_one.hall.phases[0]["own"] = "sings"
	bad_one.hall.phases[1]["shows"] = 1
	bad_one.hall.phases[2].erase("own")
	var named := DbBossBook.learn_use_change(bad_one)
	_ok(lords.size() >= 3 and odd.is_empty(), "BU42 every part of the %d fights in a hall has a move of its own, twice shown, and the next part another: %s" % [lords.size(), odd])
	_ok(["cannot_do_it_there", "shown_only_once", "no_move_of_its_own"].all(func(w: String) -> bool: return named.any(func(x: String) -> bool: return x.begins_with(w))), "BU42 planted: one that sings, one shown once, one with none are named: %s" % [named])
	# ---------------------------------------------------------------- BU41: no blow is shown for less than a man needs to answer it
	for loose: bool in [false, true]:
		var R0 := DbBossBook.rules().duplicate(true)
		if loose:
			R0["tell_s"] = [0.45, 2.6]
			R0["tell_dark_min_s"] = 0.45
		var short: Array[String] = []
		var asked := 0
		for b_v: Variant in DbBossBook.data().get("bosses", []):
			for def: Dictionary in ([b_v, DbBossBook.in_hall(b_v)] if (b_v as Dictionary).has("hall") else [b_v]):
				var ff := DbBossFight.new(def, R0)
				for ph in ff.phases().size():
					ff.phase = ph
					for in_dark: bool in [false, true]:
						ff.dark = in_dark
						for n in range(1, 7):
							asked += 1
							var s := float(ff.windup(n, 0.2, false).s)
							if s < (0.55 if in_dark else 0.51) - 0.001:
								short.append("%s/%d%s %.2f" % [String(def.id), ph + 1, " dark" if in_dark else "", s])
		if loose:
			_ok(not short.is_empty(), "BU41 planted: with 0.45 s allowed it is found: %d blows" % short.size())
		else:
			_ok(short.is_empty() and asked > 300, "BU41 no blow is shown for less than 0.51 s, none in the dark for less than 0.55: %d asked, %s" % [asked, short.slice(0, 4)])
	var short_gaze: Array[String] = []
	for b_v: Variant in D.bosses:
		var gf := DbBossFight.new(b_v)
		gf.dark = true
		for pi in gf.phases().size():
			gf.phase = pi
			for n: int in [3, 6]:
				var gw := gf.windup(n, 0.2, false)
				if bool(gw.gaze) and float(gw.s) < 1.2:
					short_gaze.append("%s/%d" % [String((b_v as Dictionary).id), pi])
	_ok(short_gaze.is_empty() and float(gl.windup(3, 0.2, false).s) >= 1.2, "BU14 every gaze is shown 1.2 s at least, from the quickest body in the dark %s" % ", ".join(short_gaze))
	# a tell missed once does not end the fight: the heaviest stroke of any boss, at any tier, on the hero fit for it
	var heavy_max := func(rules: Dictionary) -> Array:
		var worst := [0.0, ""]
		var bands: Array = (rules.body_band as Dictionary).damage
		for b_v: Variant in D.bosses:
			var hf := DbBossFight.new(b_v, rules)
			var ids: Array = ["heavy", "sweep"] + ((b_v as Dictionary).get("strokes", {}) as Dictionary).keys()
			for pi in hf.phases().size():
				hf.phase = pi
				for id: String in ids:
					for ti in bands.size():
						var fit: Array = [[100.0, 0.0], [109.0, 0.12], [118.0, 0.2]][ti / 2]      # max health, turned (bots.json fit)
						var share := float(bands[ti][1]) * float(hf.shape(id).deal_k) * (1.0 - float(fit[1])) / float(fit[0])
						if share > float(worst[0]):
							worst = [share, "%s %s tier %d" % [String((b_v as Dictionary).id), id, ti + 1]]
		return worst
	var hm: Array = heavy_max.call(DbBossBook.rules())
	var wild: Dictionary = DbBossBook.rules().duplicate(true)
	(wild.body_band as Dictionary).erase("deal_k_max")
	(wild.body_band as Dictionary).damage[3] = [18, 33]
	var hw: Array = heavy_max.call(wild)
	_ok(float(hm[0]) <= 0.52 and float(hw[0]) > 0.52, "BU15 no stroke takes more than half of a fit hero's health (worst %d%%, %s); planted, the old band is named (%d%%, %s)" % [int(100.0 * float(hm[0])), hm[1], int(100.0 * float(hw[0])), hw[1]])
	var planted_feints := {
		"feint_too_late": func(b: Dictionary) -> void: b.phases[2].feint["turns_s"] = 0.3,
		"feint_unknown": func(b: Dictionary) -> void: b.phases[2].feint["into"] = "cartwheel",
		"beginners_boss": func(b: Dictionary) -> void: b["beginner"] = true,
		"phase_0_feint": func(b: Dictionary) -> void: b.phases[0]["feint"] = {of = "heavy", into = "sweep", turns_s = 0.8},
	}
	var caught_f := 0
	for want: String in planted_feints:
		var d4: Dictionary = D.duplicate(true)
		(planted_feints[want] as Callable).call(DbBossBook.def_of("barrow_king", d4))
		caught_f += int(DbBossBook.lint(d4, T, SP, KINDS, PENDING).any(func(x: String) -> bool: return x.contains(want)))
	_ok(caught_f == planted_feints.size(), "BU14 planted false strokes caught: %d of %d" % [caught_f, planted_feints.size()])
	# ---------------------------------------------------------------- BU16
	var b16 := {site_id = "bu16", kind = "barrow", tier = 2, seed = 5, occupants = {packs = [{level = 0, room = "R9", species = "draugr", role = "boss", count = [1, 1], escort = [2, 2]}]}}
	var bkey := SiteDungeonSave.pack_key(DbBossBook.boss_pack(b16))
	var rows16: Array = []
	for i in 3:
		rows16.append({id = "%s#%d" % [bkey, i], pack_key = bkey, species = "draugr", role = "boss", room_id = "R9", cell = Vector3i.ZERO, yaw = 0.0})
	var figure16 := String(DbBossBook.pick(b16).get("body", ""))
	var own16 := DbBossBook.own_body(rows16, b16, {}, {figure16: true, "draugr": true})
	var none16 := DbBossBook.own_body(rows16, b16, {}, {"draugr": true})
	_ok(figure16 == "boss_barrow_king" and String(own16[0].species) == figure16 and String(own16[1].species) == "draugr" and String(own16[0].pack_key) == bkey
			and String(rows16[0].species) == "draugr" and String(none16[0].species) == "draugr",
		"BU16 the boss stands in the body his row names (%s), his household in theirs, the pack's key as it was; a body that is not there yet leaves the borrowed one" % figure16)
	# the dragon's own body is 22 m long: only a level laid out as a roost fields it
	var roost16 := {site_id = "bu16d", kind = "dragon_roost", tier = 5, seed = 5, levels = [{style = "halls"}], occupants = {packs = [{level = 0, room = "R9", species = "hearth_drake", role = "boss", count = [1, 1]}]}}
	var rrow16: Array = [{id = "%s#0" % SiteDungeonSave.pack_key(DbBossBook.boss_pack(roost16)), species = "hearth_drake"}]
	var hall16 := String(DbBossBook.own_body(rrow16, roost16, {}, {"boss_roost_dragon": true})[0].species)
	(roost16.levels as Array)[0].style = "roost"
	var roostb16 := String(DbBossBook.own_body(rrow16, roost16, {}, {"boss_roost_dragon": true})[0].species)
	_ok(hall16 == "hearth_drake" and roostb16 == "boss_roost_dragon", "BU16 the dragon's great body waits for a roost (a common hall fields %s, a roost %s)" % [hall16, roostb16])
	var wd16 := SlayWorld.new()
	var vsd := ValleySiteDungeons.new(wd16)
	var bodies16: Dictionary = ValleySiteDungeons.field_roster(own16, []).pack_bodies
	vsd.slots[3] = {site_id = "bu16", plan = b16, pack_bodies = bodies16}
	for i: int in [1, 2]:
		vsd._on_site_hit({defeated = true, target_id = "site_%s#%d" % [bkey, i], target_kind = "draugr", slot = 0}, 3)
	var early16: int = wd16.session.slain.size()
	vsd._on_site_hit({defeated = true, target_id = "site_%s#0" % bkey, target_kind = figure16, slot = 0}, 3)
	_ok(early16 == 0 and wd16.session.slain == [bkey], "BU16 his household falling is not his end (%d slain by it); his own fall is, whatever body he wears (%s)" % [early16, str(wd16.session.slain)])
	vsd.world = null
	vsd.slots.clear()
	wd16.free()
	var shared16: Dictionary = D.duplicate(true)
	DbBossBook.def_of("bone_lich", shared16)["body"] = "boss_barrow_king"
	_ok(DbBossBook.lint(shared16, T, SP, KINDS, PENDING).any(func(x: String) -> bool: return x.contains("body_not_its_own")), "BU16 planted: two bosses in one body are named")
	var planted_reads := {
		"no_parry_read": func(b: Dictionary, _x: Dictionary) -> void:
			for ph: Dictionary in b.phases:
				ph.sig = "sweep"
				ph.erase("sig2"),
		"no_dodge_read": func(b: Dictionary, _x: Dictionary) -> void:
			for ph: Dictionary in b.phases:
				ph.sig = "heavy"
				ph.erase("sig2"),
		"unknown_second_signature": func(b: Dictionary, _x: Dictionary) -> void: b.phases[0].sig2 = "cartwheel",
		"text_no_tell:heavy": func(_b: Dictionary, x: Dictionary) -> void: (x.tells as Dictionary).erase("heavy"),
	}
	var caught_r := 0
	for want: String in planted_reads:
		var d4: Dictionary = D.duplicate(true)
		var t4: Dictionary = T.duplicate(true)
		(planted_reads[want] as Callable).call(DbBossBook.def_of("grey_lady", d4), t4.bosses.grey_lady)
		caught_r += int(DbBossBook.lint(d4, t4, SP, KINDS, PENDING).any(func(x: String) -> bool: return x.contains(want)))
	_ok(caught_r == planted_reads.size(), "BU13 planted faults caught: %d of %d" % [caught_r, planted_reads.size()])
	# ---------------------------------------------------------------- BU9
	var c2 := DbBossBook.card(plan)
	var names: Array = T.bosses.barrow_king.names
	var tc := DbBossBook.card(tp)
	_ok(String(c.name) == String(c2.name) and names.has(String(c.given)) and String(c.name).length() > String(c.given).length() and not bool(tc.named) and String(tc.name).contains(String(tc.body)),
		"BU9 named: %s (same seed, same name); unnamed: %s" % [String(c.name), String(tc.name)])

	# ---------------------------------------------------------------- BU10 the dragon over a region
	var dp := _plan_for("lair", "great_beast", "frost_wyrm")
	dp["kind"] = "dragon_roost"                 # the roost kind another part is adding: the dragon fits any body there
	dp["site_id"] = "roost"
	var town := 4242
	var rs := FakeSession.new()
	rs.site_dungeon_roster = {plans_by_site_id = {"roost": dp, "barrow": plan}, near_by_site_id = {"roost": {settlement_id = town, name = "Ashby"}, "barrow": {settlement_id = 99, name = "Elsewhere"}}}
	var dcard := DbBossBook.card(dp, {settlement_id = town})
	var day := 20
	var raid := -1
	for d in 7:
		if DbBossRegion.raid_day({site_id = "roost", card = dcard}, d):
			raid = d
	var k_live := DbBossRegion.price_k(rs, town, "grain", raid + 1 if raid < 6 else 0)
	var k_raid := DbBossRegion.price_k(rs, town, "grain", raid)
	var k_far := DbBossRegion.price_k(rs, 99, "grain", day)
	var k_stone := DbBossRegion.price_k(rs, town, "stone", day)
	var rsave := SiteDungeonSave.of(rs)
	rs.surfaces.coin[0] = 500
	var trib := DbBossEnd.apply(rs, rsave, 0, "roost", "tribute", dp)
	var k_trib := DbBossRegion.price_k(rs, town, "grain", day)
	var rs2 := FakeSession.new()
	rs2.site_dungeon_roster = rs.site_dungeon_roster
	var rsave2 := SiteDungeonSave.of(rs2)
	rsave2.slay(0, "roost", String(dcard.pack_key), dp)
	var news := DbBossEnd.on_events(rs2, 0, "roost", ["boss_slain"], dp, {settlement_id = town})
	var k_dead := DbBossRegion.price_k(rs2, town, "grain", day)
	var talk_dead := DbBossTalk.tell(rs2, 0, town, "teller_a", false)
	var R2: Dictionary = DbBossBook.rules().region
	_ok(bool(dcard.region) and k_live > 1.05 and k_raid > k_live and k_raid <= float(R2.price_k_max) + 1e-6 and is_equal_approx(k_far, 1.0) and is_equal_approx(k_stone, 1.0)
			and bool(trib.ok) and k_trib > 1.0 and k_trib < k_live and is_equal_approx(k_dead, 1.0) and news >= 2 and String(talk_dead.get("text", "")).contains(String(dcard.name)),
		"BU10 %s over its town: food x%.2f (raid day x%.2f, cap %.2f), not elsewhere, not stone; tribute x%.2f; slain x%.2f and news (%d records): \"%s\"" % [String(dcard.name), k_live, k_raid, float(R2.price_k_max), k_trib, k_dead, news, String(talk_dead.get("text", ""))])
	# planted: a runaway price factor in the data is held at the cap
	var reg: Dictionary = DbBossBook.rules().region
	var keep_k := float(reg.price_k)
	reg["price_k"] = 3.0
	var k_runaway := DbBossRegion.price_k(_fresh_roost(dp, town), town, "grain", day)
	reg["price_k"] = keep_k
	_ok(is_equal_approx(k_runaway, float(reg.price_k_max)), "BU10 planted: a price factor of 3.0 in the data is held at the cap (x%.2f)" % k_runaway)

	# ---------------------------------------------------------------- BU11 the town's talk teaches a weakness
	var ts := FakeSession.new()
	var bpl := _plan_for("ruin_hideout", "bandits", "bandit")
	bpl["site_id"] = "hideout"
	ts.site_dungeon_roster = {plans_by_site_id = {"hideout": bpl, "barrow": plan}, near_by_site_id = {"hideout": {settlement_id = 7, name = "Ashby"}, "barrow": {settlement_id = 7, name = "Ashby"}}}
	var heard := DbBossTalk.tell(ts, 0, 7, "teller_b")
	var tsave := SiteDungeonSave.of(ts)
	var again := DbBossTalk.tell(ts, 0, 7, "teller_b")
	_ok(String(heard.get("site_id", "")) == "hideout" and String(heard.kind) == "rumour" and tsave.boss_known(0, "hideout").has("rumour") and String(heard.text).length() > 20
			and again.is_empty() and not tsave.boss_known(0, "barrow").has("rumour"),
		"BU11 \"Rumours?\" tells the bandit's weakness and it is learnt; asked again, nothing new; the barrow's (no rumour source) is never told: \"%s\"" % String(heard.get("text", "")))

	# ---------------------------------------------------------------- BU12 the loot part: a book found teaches; a forfeit hoard
	var ls := FakeSession.new()
	var bkp := _plan_for("barrow", "restless_dead", "barrow_wight")
	bkp["site_id"] = "mound"
	ls.site_dungeon_roster = {plans_by_site_id = {"mound": bkp}, near_by_site_id = {"mound": {}}}
	var found := {finds = [{cls = "lore", id = "l_mound_kings"}, {cls = "lore", id = "l_tide_table"}], lines = []}
	var taught := DbBossEnd.on_finds(ls, 0, found)
	var lsave := SiteDungeonSave.of(ls)
	var none_found := {finds = [{cls = "lore", id = "l_delvers_daybook"}], lines = []}
	var taught2 := DbBossEnd.on_finds(ls, 0, none_found)
	_ok(taught == 1 and lsave.boss_known(0, "mound").has("record") and (found.lines as Array).size() == 1 and taught2 == 0,
		"BU12 a found book whose row teaches barrow_wight teaches the mound's boss (line: \"%s\"); a book for another body teaches nothing" % (str(found.lines[0]) if not (found.lines as Array).is_empty() else ""))
	lsave.learn_boss(0, "mound", "survivor")
	DbBossEnd.apply(ls, lsave, 0, "mound", "rest", bkp)
	_ok(SiteLootBook.boss_taken(lsave, "mound"), "BU12 laying the king to rest forfeits his hoard: the loot part grants no boss hoard there")
	# ---------------------------------------------------------------- BU17
	var dw: Dictionary = (SiteDungeonPlanner.rules().tier_rules as Dictionary).dweller_band
	var bb: Dictionary = DbBossBook.rules().body_band
	var top := func(rows: Array) -> Array: return rows.map(func(r: Variant) -> float: return float(r[1]) if r is Array else float(r))
	var steep: Array = cliffs(dw.health, 1.5) + cliffs(dw.damage, 1.34) + cliffs(top.call(bb.health), 1.5) + cliffs(top.call(bb.damage), 1.34)
	_ok(steep.is_empty(), "BU17 from tier to tier dwellers and lords grow by a slope: at most half as much health again, a third more damage %s" % str(steep))
	_ok(cliffs([80, 125, 160], 1.5).size() == 1 and cliffs([15, 24, 26], 1.34).size() == 1, "BU17 planted: the steps of before (80 to 125 health, a lord's 15 to 24) are told")
	# ---------------------------------------------------------------- BU18
	var hall := func(sp: String, role: String, setting := "") -> Array:
		var q := {seed = 5, tier = 3, preset = "", occupants = {packs = [{level = 0, room = "boss", role = role, species = sp, count = [3, 3]}, {level = 0, room = "boss", role = "guard", species = "skeleton", count = [1, 1]}]}}
		if setting != "":
			q = DelveNumbers.packs_for(q, DelveSettings.profile(setting))
		return SiteDungeonOccupants.plan(q, 0, wide.built, wide.reach).occupants
	var big: Array = hall.call("kurgan_guardian", "guard")
	var hard: Array = hall.call("kurgan_guardian", "guard", "no_quarter")
	DelveNumbers.keep_crowd = false
	var all3: Array = hall.call("kurgan_guardian", "guard")
	DelveNumbers.keep_crowd = true
	var kept := all3.filter(func(o: Dictionary) -> bool: return big.any(func(x: Dictionary) -> bool: return x.id == o.id and x.cell == o.cell and x.yaw == o.yaw))
	_ok(big.size() == 3 and (hall.call("skeleton", "guard") as Array).size() == 4 and hard.size() > big.size(),
		"BU18 of bodies a full pack of whom takes all the tier allows two come at once and not three (three small ones do, and more on a harder setting): %d, %d, %d" % [big.size() - 1, 3, hard.size() - 1])
	var C: Dictionary = (SiteDungeonPlanner.rules().tier_rules as Dictionary).crowd
	var wrong := heavy_wrong(C)
	_ok(wrong.is_empty() and (C.heavy["3"] as Array).has("shard_wraith") and not (C.heavy["3"] as Array).has("redcap"), "BU18 the list of the heavy at each tier is what the sums say: by what they cost him, not by name %s" % str(wrong))
	var less := C.duplicate(true)
	(less.heavy["3"] as Array).erase("fire_elemental")
	(less.heavy["4"] as Array).append("redcap")
	_ok(heavy_wrong(less).size() == 2, "BU18 planted: one missing and one too many are told")
	_ok(all3.size() == 4 and kept.size() == big.size(), "BU18 planted: without the rule all three come; whoever stays stands where he stood (%d of %d)" % [kept.size(), big.size()])
	_once()
	_ended()
	_heard_of()


## BU22: which places a player has heard of, by one rule for drawn ones and ones laid out by hand; asking changes nothing.
func _heard_of() -> void:
	var fs := FakeSession.new()
	var p := {"site_id": "told_of"}
	var sv := SiteDungeonSave.of(fs)
	var first := SitePreset.heard_of(fs, 0, p)
	var h0 := sv.state_hash()
	SitePreset.heard_of(fs, 0, p)
	var still := sv.state_hash() == h0
	SitePreset.heard(fs, 0, p)
	var by_him := SitePreset.heard_of(fs, 0, p)
	var by_other := SitePreset.heard_of(fs, 1, p)
	sv.visit_level(1, "stood_in", 0)
	_ok(not first and still and by_him and not by_other and SitePreset.heard_of(fs, 1, {"site_id": "stood_in"}) and SitePreset.known(fs, 1, p),
		"BU22 a drawn place is heard of by him who was told and by nobody else, or who stood in it; the Ledger's old list still lets it through")


## BU21: how it stands with a lord is known in one place (DbBossEnd.ended_in): up, slain, gone by another ending, sealed in and then starved.
func _ended() -> void:
	var p := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "ended", seed = 4131, kind = "cave", tier = 2}), DungeonRoster.resolve_knobs({}))
	var key := SiteDungeonSave.pack_key(DbBossBook.boss_pack(p))
	var got := {}
	for how: String in ["up", "slain", "gone", "sealed", "starved", "trick"]:
		var sv := SiteDungeonSave.new()
		match how:
			"slain": sv.slay(1, "ended", key, p)
			"gone": sv.end_boss(0, "ended", "leave_it_the_lake", key, false, "", p)
			"sealed": sv.end_boss(0, "ended", "sealed@7", key, false, "", p)
			"starved":
				sv.end_boss(0, "ended", "sealed@7", key, false, "", p)
				sv.end_boss(0, "ended", "starved", key, false, "", p)
			"trick": sv.end_boss(2, "ended", "bring_the_roof", key, true, "", p)
		var hash0 := sv.state_hash()
		var e := DbBossEnd.ended_in(sv, p)
		got[how] = [e.how, e.tag, e.by, e.lord, sv.state_hash() == hash0]
	var want := {"up": ["", "", [], true, true], "slain": ["slain", "", [1], true, true], "gone": ["gone", "leave_it_the_lake", [0], true, true],
		"sealed": ["sealed", "", [], true, true], "starved": ["gone", "starved", [0], true, true], "trick": ["slain", "bring_the_roof", [2], true, true]}
	_ok(str(got) == str(want), "BU21 up, slain, gone, sealed, starved and tricked are told apart, by whom, and asking changes nothing %s" % str(got))
	var again: Array = []
	for to: String in ["retaken", "haunted", "reinforced"]:
		for old_save: bool in [false, true]:
			var sv3 := SiteDungeonSave.new()
			sv3.end_boss(0, "ended", "leave_it_the_lake", key, false, "", p)
			SiteAfterLive.rows(sv3)["ended"] = SiteAfter.new_row(to, 9)
			if not old_save:
				SiteAfterLive._act(sv3, p, {"site_id": "ended", "to": to})
			var e3 := DbBossEnd.ended_in(sv3, p)
			var anew := bool(sv3.end_boss(1, "ended", "seal_it_in", key, false, "", p).ok)
			again.append([to, old_save, e3.how, anew])
	_ok(str(again) == str([["retaken", false, "", true], ["retaken", true, "", false], ["haunted", false, "", true], ["haunted", true, "", false], ["reinforced", false, "gone", false], ["reinforced", true, "gone", false]]),
		"BU21 where others have moved in since, the old lord's going is no end of theirs, and theirs may be settled anew; with the old people it stands %s" % str(again))
	var took := {}
	for of: Array in [["smugglers_cove", "take_a_cut"], ["ruin_hideout", "pay_off"]]:
		var q := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "took", seed = 4131, kind = of[0], tier = 2}), DungeonRoster.resolve_knobs({}))
		var s2 := SiteDungeonSave.new()
		s2.end_boss(0, "took", String(of[1]), SiteDungeonSave.pack_key(DbBossBook.boss_pack(q)), false, "", q)
		took[of[1]] = int(DbBossEnd.ended_in(s2, q).took_cp)
	_ok(took == {"take_a_cut": 40, "pay_off": 0}, "BU21 whoever was given money to let a lord go is known by it, whoever paid him is not %s" % str(took))
	var nobody := DbBossEnd.ended_in(SiteDungeonSave.new(), {"site_id": "nowhere"})
	_ok(not bool(nobody.lord) and String(nobody.how) == "" and not bool(nobody.cleared), "BU21 a place without a lord, or none at all, has no end of one")


## BU20: a lord's fall is told by his own card and by nothing else: what he had on him is only what you take, and the page of it goes to the journal.
func _once() -> void:
	var loot := {"ok": true, "commodities": [{"id": "blight_ichor", "count": 2}]}
	var lord := DungeonBestiary._loot_text({"display_name": "Ibb Tansley", "db_boss": "blight_source"}, loot)
	var poor := DungeonBestiary._loot_text({"display_name": "Ibb Tansley", "db_boss": "blight_source"}, {"ok": true})
	var foe := DungeonBestiary._loot_text({"display_name": "Ghoul"}, loot)
	_ok(lord == "You take: 2 × blight ichor." and poor == "" and foe.begins_with("The ghoul falls. You take"), "BU20 what a lord had on him is told without his fall: \"%s\", \"%s\"; a dweller's with it: \"%s\"" % [lord, poor, foe])
	var heap := DungeonBestiary._loot_text({"display_name": "Golem"}, {"ok": true, "commodities": [{"id": "resonant_shard", "count": 2}, {"id": "resonant_shard", "count": 2}, {"id": "quartz"}]})
	_ok(heap == "The golem falls. You take: 4 × resonant shard, quartz.", "BU20 the same thing twice over is one number: \"%s\"" % heap)
	var twice: Array = []
	var lords := 0
	var silent := 0
	for kind: String in ["blight", "crypt", "cave"]:
		var p := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "once_" + kind, seed = 4131, kind = kind, tier = 2}), DungeonRoster.resolve_knobs({}))
		var page := DbBossBook.fallen_page(p, {})
		var ops: Array = (SiteDungeonStory.hooks(p, {}).deeds as Dictionary).boss_slain
		lords += int(page != "")
		if page != "" and ops.any(func(o: Dictionary) -> bool: return String(o.call).begins_with("push_") if o.has("call") else false):
			twice.append(kind)
		silent += int(not ops.any(func(o: Dictionary) -> bool: return str(o).contains(page)))
	_ok(lords > 0 and twice.is_empty() and silent == 0, "BU20 the page of a lord's fall goes to the journal (%d lords) and on no second card %s" % [lords, str(twice)])
	var none := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "once_none", seed = 4131, kind = "cave", tier = 2}), DungeonRoster.resolve_knobs({}))
	(none.occupants as Dictionary).packs = []
	var bare: Array = (SiteDungeonStory.hooks(none, {}).deeds as Dictionary).boss_slain
	_ok(bare.size() == 2, "BU20 planted: where no lord's page is, the card still tells it (%d ops)" % bare.size())
	print("SUMMARY: %d/%d PASS, %d FAIL" % [passes, passes + fails, fails])
	quit(0 if fails == 0 else 1)


func _fresh_roost(dp: Dictionary, town: int) -> FakeSession:
	var fs := FakeSession.new()
	fs.site_dungeon_roster = {plans_by_site_id = {"roost": dp}, near_by_site_id = {"roost": {settlement_id = town}}}
	return fs


## A real plan of `kind` whose boss pack is `body` of `faction` (the planner's own, the pack rewritten to the body).
func _plan_for(kind: String, faction: String, body: String) -> Dictionary:
	var knobs := DungeonRoster.resolve_knobs({})
	for s in 40:
		var p := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "%s_%d" % [kind, s], seed = 777 + s * 131, kind = kind, tier = 3, faction = faction, biome = "mixed_forest"}), knobs)
		var pk := DbBossBook.boss_pack(p)
		if pk.is_empty():
			continue
		pk["species"] = body
		return p
	return {}


## A one-room level: a square room `across` metres wide and `h` high, walkable all over (or with rubble heaped in its middle).
func _room_built(across: float, h: float, cluttered := false) -> Dictionary:
	var half := int(across * 8.0)
	var rooms := {"boss": {lo = Vector3i(0, 10, 0), hi = Vector3i(half * 2, 10 + int(h * 16.0), half * 2), floor_y = 10, centre = Vector3i(half, 10, half)}}
	var reach := {}
	for z in range(0, half * 2, 2):
		for x in range(0, half * 2, 2):
			if cluttered and Vector2(x - half, z - half).length() < 40.0:    # a heap of rubble fills the middle
				continue
			reach[Vector3i(x, 10, z)] = true
	return {built = {origin = Vector3i.ZERO, rooms = rooms}, reach = reach}


## Who stands wrongly in site_rules tier_rules.crowd.heavy, or is missing there ("3 -fire_elemental").
static func heavy_wrong(C: Dictionary) -> Array:
	var out: Array = []
	var lords: Array = (DbBossBook.data().bosses as Array).map(func(b: Dictionary) -> String: return String(b.get("body", "")))      # one body for one lord: they come alone, never as a pack
	for tier in range(2, 7):
		var l: Array = (C.heavy as Dictionary).get(str(tier), [])
		for sp: String in DelveDanger.monsters().species:
			if lords.has(sp) and not l.has(sp):
				continue
			if (DelveNumbers.full_share(sp, tier) >= float(C.share)) != l.has(sp):
				out.append("%d %s%s" % [tier, "+" if l.has(sp) else "-", sp])
	return out


## The steps of `row` steeper than `most`.
static func cliffs(row: Array, most: float) -> Array:
	var out: Array = []
	for i in range(1, row.size()):
		if float(row[i]) > float(row[i - 1]) * most:
			out.append("tier %d: %.0f to %.0f" % [i + 1, float(row[i - 1]), float(row[i])])
	return out
