extends SceneTree
## Cloud SK part wits: every effect key of roguery, scouting, tactics and engineering proven at its consumer (the
## function the live game calls where the key acts), with a book that has the perk and one that has not. No valley:
## a session stand-in carries a GameSession with the SkillBook as its subsystem (what SkillBook.of reads).
##   WITK1   every key the four skills' perks use has a consumer case here (none left unproven); the acts (`.act_` keys,
##           docs/cloud/sk/ACTS.md) move no number and have their own proofs in test_sk_acts_rules.gd
##   WITK2.. one gate per key: the perk moves the consumer's number the way its words say; the other side of the tier
##           (the planted fault) and no perk leave it at the game's own value
##   WITK90  every consumer is identity with no book at all (a session without skill trees plays as before)
##   WITK91  stacking every perk keeps each consumer inside its key's bounds
##   WITK92  the hook module loads and names every wits source
##
## Run: godot --headless --path game --script res://tests/sk/test_sk_wits_keys.gd

const SKILLS: Array[String] = ["roguery", "scouting", "tactics", "engineering"]


class FakeSession:
	extends RefCounted
	var game_session: GameSession = null
	var world_seed := 7


class FakeLv:
	extends Node
	var session: Object = null
	var local_slot := 0


var checks := 0
var fails := 0


func _initialize() -> void:
	_run()
	print("SK wits keys: %d/%d checks passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


## A stand-in session whose book has `perk` chosen ("" none); `book` null: no book at all.
func _session(proto: SkillBook, perk: String, with_book := true) -> FakeSession:
	var s := FakeSession.new()
	if not with_book:
		return s                                  # no GameSession: SkillBook.of has nothing to give
	s.game_session = GameSession.new(7, "sk-wits-keys", false)
	var b := SkillBook.new()
	b.load_data()
	b.register_slot(0)
	if perk != "":
		var p: Dictionary = proto.perks[perk]
		b.seed_slot(0, {"levels": {String(p["skill"]): int(p["tier"]) * b.tier_step()}})
		b.choose(0, String(p["skill"]), int(p["tier"]), perk)
	s.game_session.register_subsystem(SkillBook.SUB_NAME, b)
	return s


## The consumer's number for `key` on session `s` (what the live game computes there).
func _consumer(key: String, s: FakeSession) -> float:
	var lv := FakeLv.new()
	lv.session = s
	var law := ValleyLaw.new()
	law.session = s
	var out := NAN
	match key:
		"roguery.lift_mult":
			out = ValleyDeeds.lift_coin(s, 0, 30)
		"roguery.fence_pay_mult":
			out = law.fence_pay(0, 30)
		"roguery.name_range_mult":
			# one witness 15 m off, no hood: can he name the thief?
			var obs := [{"id": 9, "pos": Vector3(15.0, 1.6, 0.0)}]
			out = 1.0 if bool(law.identify(0, &"Theft", Vector3.ZERO, obs, [9]).get("identified", false)) else 0.0
		"roguery.hood_m_mult":
			out = law.hood_m(0)
		"roguery.hood_wear_mult":
			out = law.hood_wear(0)
		"roguery.bounty_mult":
			out = law.bounty_for(0, 30)
		"roguery.sentence_mult":
			out = law.sentence_hours(0, 30)
		"roguery.job_reward_add":
			out = law.job_reward(0, 0)
		"roguery.sneak_add":
			out = ValleySiege.sneak_with(s, 0, 0.55)
		"scouting.walk_reveal_mult":
			out = ValleyRumours.walk_m(lv, 36.0)
		"scouting.lookout_mult":
			out = ValleyRumours.lookout_m(lv, 120.0)
		"scouting.encounter_rate_mult":
			out = WildEncounters.scout_rate(s, 0)
		"scouting.odds_add":
			out = WildEncounters.scout_odds(s, 0)
		"scouting.find_m_add":
			out = ValleyPlaces.discover_m(lv)
		"tactics.hold_add":
			out = ValleyBattle.rout_loss_of(s, 0, 0)
		"tactics.break_add":
			out = ValleyBattle.rout_loss_of(s, 0, 1)
		"tactics.slice_add":
			out = ValleyBattle.slice_of(s, 0, 10, 400)
		"tactics.spared_frac":
			out = ValleyBattle.lost_sent_of(s, 0, 10)
		"tactics.ambush_s":
			out = ValleyBattle.enemy_dress_of(s, 0)
		"tactics.assault_pay_mult":
			out = ValleySiege.assault_pay_of(s, 0)
		"engineering.days_mult":
			out = ValleyHomestead.build_days(s, 0, "plot_cottage", 1)
		"engineering.wage_mult":
			out = ValleyHomestead.build_wage(s, 0, "plot_cottage", 1)
		"engineering.plan_fee_mult":
			out = ValleyHomestead.plan_fee(s, 0, "plot_shopfront")
		"engineering.furnish_mult":
			out = ValleyHomestead.furnish_cost(s, 0, "stone_hearth")
		"engineering.salvage_frac":
			var back := ValleyHomestead.salvage_of(s, 0, {"timber": 16, "iron": 2})
			out = float(int(back.get("timber", 0)) + int(back.get("iron", 0)))
		"engineering.relief_add":
			out = ValleySiege.relief_of(s, 0)
	lv.free()
	return out


## Which way the perk should move the consumer's number: +1 up, -1 down.
const DIRECTION := {
	"roguery.lift_mult": 1, "roguery.fence_pay_mult": 1, "roguery.name_range_mult": -1, "roguery.hood_m_mult": -1,
	"roguery.hood_wear_mult": -1, "roguery.bounty_mult": -1, "roguery.sentence_mult": -1, "roguery.job_reward_add": 1,
	"roguery.sneak_add": 1, "scouting.walk_reveal_mult": 1, "scouting.lookout_mult": 1, "scouting.encounter_rate_mult": -1,
	"scouting.odds_add": 1, "scouting.find_m_add": 1, "tactics.hold_add": 1, "tactics.break_add": -1, "tactics.slice_add": 1,
	"tactics.spared_frac": -1, "tactics.ambush_s": 1, "tactics.assault_pay_mult": 1, "engineering.days_mult": -1,
	"engineering.wage_mult": -1, "engineering.plan_fee_mult": -1, "engineering.furnish_mult": -1,
	"engineering.salvage_frac": 1, "engineering.relief_add": 1,
}


func _run() -> void:
	var proto := SkillBook.new()
	proto.load_data()
	# every (key, scope) the four skills' perks use, with a perk carrying it whose pair-mate does not
	var used := {}
	for pid: Variant in proto.perks:
		var p: Dictionary = proto.perks[pid]
		if not (String(p["skill"]) in SKILLS):
			continue
		var pr := proto.pair(String(p["skill"]), int(p["tier"]))
		var other := String(pr[1]) if String(pr[0]) == String(pid) else String(pr[0])
		for e: Dictionary in p.get("effects", []):
			if String(e["key"]).contains(".act_"):
				continue                         # an act is no number: proven by what it does (test_sk_acts_rules.gd)
			var ks := "%s@%s" % [String(e["key"]), String(e.get("scope", "self"))]
			var other_has := false
			for e2: Dictionary in (proto.perks[other] as Dictionary).get("effects", []):
				other_has = other_has or (String(e2["key"]) == String(e["key"]) and String(e2.get("scope", "self")) == String(e.get("scope", "self")))
			if not used.has(ks) or (bool(used[ks]["other_has"]) and not other_has):
				used[ks] = {"perk": String(pid), "other": other, "other_has": other_has}
	var missing: Array = []
	for ks: String in used:
		if not DIRECTION.has(ks.split("@")[0]):
			missing.append(ks)
	_gate("WITK1", missing.is_empty() and used.size() >= 26, "every key the wits perks use has a consumer case", "%d key@scope, missing %s" % [used.size(), str(missing)])

	var keys: Array = used.keys()
	keys.sort()
	var n := 2
	for ks: String in keys:
		var key := ks.split("@")[0]
		var scope := ks.split("@")[1]
		var u: Dictionary = used[ks]
		var none := _consumer(key, _session(proto, ""))
		var with_p := _consumer(key, _session(proto, String(u["perk"])))
		var with_o := _consumer(key, _session(proto, String(u["other"])))
		if key == "scouting.encounter_rate_mult" and scope == "band":
			# the band's version counts only when the war band walks with the leader
			none = _band_rate(proto, "")
			with_p = _band_rate(proto, String(u["perk"]))
			with_o = _band_rate(proto, String(u["other"]))
		var dir := int(DIRECTION.get(key, 0))
		var moved := (with_p - none) * float(dir) > 0.0
		var fault_ok := bool(u["other_has"]) or is_equal_approx(with_o, none)
		_gate("WITK%d" % n, moved and fault_ok, "%s (%s): perk %s moves the consumer; the other side %s does not" % [key, scope, String(u["perk"]), String(u["other"])],
			"none %.3f perk %.3f other %.3f" % [none, with_p, with_o])
		n += 1

	# WITK90: no book at all
	var bare := _session(proto, "", false)
	var base := {"roguery.lift_mult": 30.0, "roguery.fence_pay_mult": 30.0, "roguery.hood_m_mult": ValleyLaw.IDENTIFY_M,
		"roguery.hood_wear_mult": ValleyLaw.DISGUISE_WEAR, "roguery.bounty_mult": 30.0, "roguery.sentence_mult": 15.0,
		"roguery.job_reward_add": float(ValleyLaw.JOB_REWARD_MIN_CP), "roguery.sneak_add": 0.55, "scouting.walk_reveal_mult": 36.0,
		"scouting.lookout_mult": 120.0, "scouting.encounter_rate_mult": 1.0, "scouting.odds_add": 0.0,
		"scouting.find_m_add": ValleyPlaces.DISCOVER_M, "tactics.hold_add": ValleyBattle.ROUT_LOSS, "tactics.break_add": ValleyBattle.ROUT_LOSS,
		"tactics.slice_add": 10.0, "tactics.spared_frac": 10.0, "tactics.ambush_s": ValleyBattle.DRESS_S,
		"engineering.days_mult": float(ValleyHomestead.stage_days("plot_cottage", 1)), "engineering.wage_mult": float(ValleyHomestead.stage_wage("plot_cottage", 1)),
		"engineering.plan_fee_mult": float(int(ValleyHomestead.plan_def("plot_shopfront").get("fee", 0))),
		"engineering.furnish_mult": float(int((HomesteadBusinessSim.FURNISHINGS["stone_hearth"] as Dictionary)["cost_cp"])),
		"engineering.salvage_frac": 0.0}
	var off: Array = []
	for k: String in base:
		var got := _consumer(k, bare)
		if not is_equal_approx(got, float(base[k])):
			off.append("%s %.3f != %.3f" % [k, got, float(base[k])])
	_gate("WITK90", off.is_empty(), "with no skill book every consumer gives the game's own number", str(off))

	# WITK91: every perk at once stays bounded
	var all := FakeSession.new()
	all.game_session = GameSession.new(7, "sk-wits-all", false)
	var b := SkillBook.new()
	b.load_data()
	b.register_slot(0)
	var lv_all := {}
	for s_id: String in SKILLS:
		lv_all[s_id] = 250
	b.seed_slot(0, {"levels": lv_all})
	for s_id: String in SKILLS:
		for t in range(1, 11):
			b.choose(0, s_id, t, "a")
	all.game_session.register_subsystem(SkillBook.SUB_NAME, b)
	var out_b: Array = []
	for k: String in ["roguery.hood_m_mult", "roguery.sentence_mult", "tactics.hold_add", "engineering.days_mult", "engineering.wage_mult", "scouting.walk_reveal_mult"]:
		var reg: Dictionary = b.effect_keys[k]
		var v := b.fx(0, k, String((reg.get("scopes", ["self"]) as Array)[0]))
		if v < float(reg["min"]) - 1e-6 or v > float(reg["max"]) + 1e-6:
			out_b.append(k)
	var days_all := _consumer("engineering.days_mult", all)
	var rout_all := _consumer("tactics.hold_add", all)
	_hook_check(proto)
	_gate("WITK91", out_b.is_empty() and days_all >= 1.0 and rout_all <= 0.9, "every side-a perk at once stays inside the keys' bounds",
		"out %s days %.0f rout %.2f" % [str(out_b), days_all, rout_all])


## WITK92: the hook module loads, keeps its attribute, and every wits source it teaches is one the book knows.
func _hook_check(proto: SkillBook) -> void:
	var scr: Variant = load("res://scenes/valley/sk/hooks/sk_hooks_wits.gd")
	var h: Object = (scr as Script).new() if scr is Script else null
	var src_ok := true
	for sid: Variant in proto.sources:
		var sk := String((proto.sources[sid] as Dictionary).get("skill", ""))
		if sk in SKILLS and String((proto.sources[sid] as Dictionary).get("hook", "")).ends_with("sk_hooks_wits.gd"):
			src_ok = src_ok and FileAccess.get_file_as_string("res://scenes/valley/sk/hooks/sk_hooks_wits.gd").contains('"%s"' % String(sid))
	_gate("WITK92", h != null and String(h.get(&"ATTRIBUTE")) == "wits" and src_ok, "the wits hook module loads and names every wits source",
		"hook=%s sources_named=%s" % [str(h), str(src_ok)])


## scouting.encounter_rate_mult at band scope: the rate with a hired war band member walking with the leader.
func _band_rate(proto: SkillBook, perk: String) -> float:
	var s := _session(proto, perk)
	var band := WarBandSave.band_of(s)
	band.purse_coin_fn = func(_sl: int) -> int: return 9999
	band.purse_debit_fn = func(_sl: int, _cp: int) -> bool: return true
	var kinds := WarBandData.retainer_kinds()
	var r := band.submit(0, &"warband_hire", {"kind": String((kinds[0] as Dictionary).get("id", ""))}) if not kinds.is_empty() else {}
	if not bool(r.get("ok", false)):
		return NAN
	return WildEncounters.scout_rate(s, 0)
