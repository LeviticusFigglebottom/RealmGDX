extends SceneTree
## Cloud M polish: the Council page's state is saved per player slot (ValleyPeopleSave.PoliticsAdapter,
## "valley_politics" in NOTB: section 255 the notables sim and lobby tallies, each slot's section its political
## ledger) and the council's motions ride on the FactionLedger (PROG). Round trip:
##   C1-C4  two slots join the Council page; slot 0 (Elder) backs an ambition, lobbies a policy and tables a motion;
##   C5-C7  save, load into a fresh session: before the page is built the state is staged (shared + each slot);
##   C8-C9  built, the notables, lobby tallies and each slot's ledger are the saved ones; slot 1 kept its own;
##   C10    the motion is still on the docket after load and after a daily re-read;
##   C11    a save made before the page is rebuilt carries the staged state through (save -> load -> save -> load);
##   C12    the rank gate is rebuilt on load (not saved).
##   godot --headless --path game --script res://tests/world/test_m_council_save.gd

const U := preload("res://people/tests/t_util.gd")
const SEED := 42


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _set_rank(s: ValleySession, slot: int, fid: String, standing: int, trust: int, deeds: int) -> void:
	var fl := s.progression.faction_ledger
	var rep: Dictionary = (fl._slots[slot]["factions"] as Dictionary)[fid]
	rep["standing"] = standing
	rep["trust"] = trust
	rep["positive_deeds"] = deeds
	fl.promote_rank(slot, fid, true, 0)


func _slot_hashes(pol: PoliticalActions) -> Dictionary:
	var out := {}
	for sl: int in pol.slot_ids():
		out[sl] = pol.slot_hash(sl)
	return out


## The slot's backed ambitions by identity (PoliticalActions' save rounds the float progress to its own precision;
## its slot_hash, compared in C9, is the module's measure of equality).
func _backed(led: Dictionary) -> Array:
	var out: Array = []
	for b: Dictionary in led.get("backed_ambitions", []):
		out.append([int(b.get("notable_id", 0)), String(b.get("ambition_id", "")), int(b.get("coin_gift", 0)), int(b.get("day", 0))])
	return out


func _run() -> void:
	var u = U.new("m_council_save")
	var s := ValleySession.new()
	var r := s.boot({"preset": "old_empire", "seed": SEED, "jump_in_year": 2, "player_slots": [0, 1], "threads": 2})
	u.check(bool(r.get("ok", false)), "C1 the valley session boots (slots 0 and 1)", r.get("error", ""))
	if not bool(r.get("ok", false)):
		quit(u.finish())
		return
	var rv := ValleyRankVerbs.of(s)
	var fid := rv.home_faction(0)
	_set_rank(s, 0, fid, 700, 420, 7)
	s.ensure_hub_models(0)
	s.ensure_hub_models(1)
	var pol: RankGatedPoliticalActions = s.hub_political
	u.check(pol != null and pol.slot_ledgers.has(0) and pol.slot_ledgers.has(1), "C2 both slots sit on the Council page", pol.slot_ids() if pol != null else [])
	if pol == null:
		quit(u.finish())
		return
	var target := {}
	var nids := pol.sim.notables.keys()
	nids.sort()
	for nid: Variant in nids:
		for a: Variant in ((pol.sim.notables[nid] as Dictionary).get("ambitions", []) as Array):
			if target.is_empty() and String((a as Dictionary).get("state", "")) == "active":
				target = {"nid": int(nid), "aid": String((a as Dictionary)["id"])}
	var back := pol.back_ambition(0, int(target.get("nid", 0)), String(target.get("aid", "")), 10)
	var realm := int((pol.slot_ledgers[0] as Dictionary)["realm_id"])
	var lob := pol.lobby_policy(0, realm, "grain_tariff", true, 20)
	u.check(bool(back.get("ok", false)) and bool(lob.get("ok", false)), "C3 an Elder backs an ambition and lobbies a policy", [back.get("error", ""), lob.get("error", "")])
	var fl := s.progression.faction_ledger
	var mot := fl.propose_motion(0, fid, "fund_watch")
	var mid := String(mot.get("motion_id", ""))
	u.check(bool(mot.get("ok", false)), "C4 and tables a motion in the realm's council", mot.get("error", ""))

	var hash0 := pol.state_hash()
	var slots0 := _slot_hashes(pol)
	var tallies0 := pol.lobby_tallies.duplicate(true)
	var backed0: Variant = (pol.slot_ledgers[0] as Dictionary)["backed_ambitions"]
	var led1 := (pol.slot_ledgers[1] as Dictionary).duplicate(true)
	var tmp := OS.get_user_data_dir().path_join("m_council_save")
	DirAccess.make_dir_recursive_absolute(tmp)
	var path := tmp.path_join("council.rlmsav")
	var sv := s.save_valley(path)
	u.check(bool(sv.get("ok", false)), "C5 the journey saves", sv.get("error", ""))

	var s2 := ValleySession.new()
	var ld := s2.load_valley(path)
	u.check(bool(ld.get("ok", false)), "C6 the journey loads into a fresh session", ld.get("error", ""))
	var pa: Variant = (s2.get_meta(&"ws5b_save") as Dictionary).get("politics") if s2.has_meta(&"ws5b_save") else null
	u.check(s2.hub_political == null and pa != null and bool(pa.has_staged) and (pa.staged_slots as Dictionary).has(0) and (pa.staged_slots as Dictionary).has(1),
		"C7 before the Council page is built its state is staged (shared + both slots)", (pa.staged_slots as Dictionary).keys() if pa != null else [])

	# C11: a save of the loaded journey before the page is rebuilt keeps the staged state.
	var path2 := tmp.path_join("council_relay.rlmsav")
	var sv2 := s2.save_valley(path2)
	var s3 := ValleySession.new()
	var ld3 := s3.load_valley(path2)
	s3.ensure_hub_models(0)
	s3.ensure_hub_models(1)
	var c11 := bool(sv2.get("ok", false)) and bool(ld3.get("ok", false)) and s3.hub_political != null and s3.hub_political.state_hash() == hash0
	s3.release()

	s2.ensure_hub_models(0)
	s2.ensure_hub_models(1)
	var pol2: RankGatedPoliticalActions = s2.hub_political
	u.check(pol2 != null and pol2.state_hash() == hash0, "C8 built after load: notables, lobby tallies and slot ledgers are the saved ones (state hash)",
		[hash0, pol2.state_hash() if pol2 != null else ""])
	u.check(pol2 != null and _slot_hashes(pol2) == slots0 and pol2.lobby_tallies == tallies0
		and _backed(pol2.slot_ledgers[0]) == _backed(pol.slot_ledgers[0]) and not (backed0 as Array).is_empty()
		and (pol2.slot_ledgers[1] as Dictionary) == led1 and ((pol2.slot_ledgers[1] as Dictionary)["policy_lobbies"] as Array).is_empty(),
		"C9 per slot: slot 0's backing and lobby come back, slot 1 keeps its own (empty) ledger", _slot_hashes(pol2) if pol2 != null else {})
	var fl2 := s2.progression.faction_ledger
	var on_docket := ((fl2.factions.get(fid, {}) as Dictionary).get("motions", {}) as Dictionary).has(mid)
	s2.chronicle.call(&"advance_days", 1)
	ValleyRankVerbs.of(s2).on_day(0, 1)
	var still := ((fl2.factions.get(fid, {}) as Dictionary).get("motions", {}) as Dictionary).has(mid)
	u.check(mid != "" and on_docket and still, "C10 the motion is on the docket after load and after the daily re-read", mid)
	u.check(c11, "C11 save -> load -> save (page not rebuilt) -> load: the Council state is carried through", [sv2.get("error", ""), ld3.get("error", "")])
	var refused := pol2.back_ambition(1, int(target.get("nid", 0)), String(target.get("aid", ""))) if pol2 != null else {}
	u.check(not bool(refused.get("ok", false)) and String(refused.get("error", "")).contains("Elder"), "C12 the rank gate is rebuilt on load: slot 1 is refused, naming Elder", refused.get("error", ""))
	s2.release()
	s.release()
	quit(u.finish())
