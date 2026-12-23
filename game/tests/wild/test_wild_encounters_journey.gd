extends SceneTree
## Cloud Y part 1 (WJ): an encounter on the road, end to end from New Journey with player commands only: walk out of
## Belorgard along a road, meet what the road holds ahead, see the prompt, press interact, press a card's choice;
## the purse, the realm's standing, the town's talk (a deed told to someone in Belorgard), the rumour list and the
## slot's encounter log change; the same kind is not offered next; a save and a load keep the log; a fight with
## people puts real bodies on the road, and walking away from it ends it.
## The journey's encounter-rate setting is put at 3 (travel.encounter_rate, the journey settings' knob) so the
## walk is short. Planted faults: a forged target id and a choice that does not exist are refused; a corrupt saved
## section is refused on load.
##
## Run: godot --headless --path game --script res://tests/wild/test_wild_encounters_journey.gd

const LJ := preload("res://tests/life/life_journey.gd")
const STEP_M := 8.0
const MAX_LEGS := 10

var checks := 0
var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _run() -> void:
	var j: Dictionary = await LJ.begin(self, "wild_journey")
	var v: LivingValley = j.get("v")
	_gate("WJ0", bool(j.get("ok", false)), "New Journey boots the valley", String(j.get("error", "")))
	if not bool(j.get("ok", false)):
		await _end(j)
		return
	var s := v.session
	(s.game_session.config_overrides as Dictionary)["travel.encounter_rate"] = 3.0
	var wild: WildEncounters = ValleyLife.of(v).provider("wild") as WildEncounters
	_gate("WJ1", wild != null, "the 'wild' provider is registered on the valley's life hook")
	if wild == null:
		await _end(j)
		return
	# ---- walk out along the longest road until something waits ahead
	var roads := wild.roads(v)
	var best := ""
	var best_len := 0.0
	for id: String in roads.keys():
		var r: Dictionary = roads[id]
		var span := float(r["s1"]) - 95.0
		if span > best_len:
			best_len = span
			best = id
	var r0: Dictionary = roads[best]
	var s_lo := 95.0
	var s_hi := float(r0["s1"]) - 4.0
	await LJ.walk_to(self, v, _road_pt(v, wild, r0, s_lo), 0.0)
	var e: Dictionary = {}
	var walked_legs := 0
	var sc := s_lo
	var dir := 1.0
	while e.is_empty() and walked_legs < MAX_LEGS:
		sc += dir * STEP_M
		if sc >= s_hi or sc <= s_lo:
			dir = -dir
			walked_legs += 1
			sc = clampf(sc, s_lo, s_hi)
		await LJ.walk_to(self, v, _road_pt(v, wild, r0, sc), 0.0)
		e = wild.live_of(v.local_slot)
	_gate("WJ2", not e.is_empty() and String(e.get("state", "")) == "waiting", "walking %s out of town, something waits on the road ahead" % best,
		"%s after %d legs, last draw %s" % [String(e.get("kind", "")), walked_legs, str(wild.last_draw.get("reason", ""))])
	if e.is_empty():
		await _end(j)
		return
	var kind := String(e["kind"])
	var ep: Vector3 = e["pos"]
	var pp := v.player_actor.global_position
	var ahead := Vector2(ep.x - pp.x, ep.z - pp.z).length()
	_gate("WJ3", ahead >= WildEncounters.MIN_AHEAD_M and ahead <= 40.0, "it stands ahead on the road, not on top of the player", "%.1f m, %s" % [ahead, kind])
	print("INFO facts %s" % str(wild.last_draw.get("facts", {})))
	print("INFO weights %s" % str(wild.last_draw.get("weights", {})))
	# ---- walk up to it: the prompt
	await LJ.walk_to(self, v, ep, 1.6)
	var spec: Dictionary = (WildEncounterDirector.doc()["kinds"] as Dictionary)[kind]
	var want_prompt := WildEncounterDirector.fill(String(spec["texts"]["prompt"]), e["vars"])
	_gate("WJ4", LJ.prompt(v) == want_prompt and want_prompt.begins_with("[@interact] "), "the HUD prompt names them", LJ.prompt(v))
	# ---- press interact: the card
	await LJ.press(self, v, &"interact")
	var ids := LJ.card_ids(v)
	var want_ids: Array = (spec["choices"] as Array).map(func(c: Dictionary) -> String: return String(c["id"]))
	_gate("WJ5", ids.size() >= 3 and ids.size() <= 5 and Array(ids) == want_ids, "interact opens the card with its choices", str(ids))
	# ---- press a choice
	var pick := ""
	for c: String in ["help", "pay", "buy", "rob", "talk", "wait"]:      # "wait": beasts on a kill offer no talk
		if c in Array(ids):
			pick = c
			break
	var c_spec: Dictionary = {}
	for c2: Dictionary in spec["choices"]:
		if String(c2["id"]) == pick:
			c_spec = c2
	var purse0 := WildEncounters.money_of(s, v.local_slot)
	var rep0: Dictionary = ValleyRankVerbs.of(s).rep(v.local_slot).duplicate()
	var rum0 := (s.quest_log.get_rumors(v.local_slot) as Array).size()
	var deeds0 := (s.deeds.log as Array).size()
	var log0 := WildEncounterLog.of(s).entries(v.local_slot).size()
	_gate("WJ6p", not LJ.press_card(v, "no_such_choice") and wild.live_of(v.local_slot).get("state", "") == "waiting", "planted fault: a choice the card does not hold is refused")
	var pressed := LJ.press_card(v, pick)
	for _i in 4:
		await process_frame
	var out := wild.last_outcome
	var purse1 := WildEncounters.money_of(s, v.local_slot)
	var rep1: Dictionary = ValleyRankVerbs.of(s).rep(v.local_slot)
	var entries := WildEncounterLog.of(s).entries(v.local_slot)
	_gate("WJ6", pressed and bool(out.get("ok", false)) and String(out.get("choice", "")) == pick and not LJ.card_ids(v).size(),
		"pressing '%s' answers them and closes the card" % pick, String(out.get("text", "")))
	var has_purse: bool = c_spec.has("money") or (c_spec.get("win", {}) as Dictionary).has("money")
	_gate("WJ7", (purse1 != purse0) == has_purse and int(out.get("money_delta", 0)) == purse1 - purse0, "the purse moves by what the choice costs or pays",
		"%d -> %d" % [purse0, purse1])
	var has_standing := c_spec.has("standing") or (c_spec.get("win", {}) as Dictionary).has("standing")
	var rep_moved := int(rep1.get("standing", 0)) != int(rep0.get("standing", 0)) or int(rep1.get("fame", 0)) != int(rep0.get("fame", 0)) or int(rep1.get("infamy", 0)) != int(rep0.get("infamy", 0))
	_gate("WJ8", rep_moved == has_standing, "the realm's standing answers the deed", "%s -> %s" % [str(rep0), str(rep1)])
	_gate("WJ9", entries.size() == log0 + 1 and String(entries[-1]["kind"]) == kind and String(entries[-1]["choice"]) == pick,
		"the slot's encounter log keeps it", str(entries[-1]) if not entries.is_empty() else "")
	var law := out.get("law", {}) as Dictionary
	if not law.is_empty():
		var told := String(law.get("report_to", ""))
		var who := int(s.deeds.person_by_key(told)) if told != "" else 0
		var knows: bool = who != 0 and not (s.deeds.store.info_row(who, int(law["event"])) as Dictionary).is_empty()
		_gate("WJ10", (s.deeds.log as Array).size() == deeds0 + 1 and int(law.get("event", 0)) != 0 and (told == "" or knows),
			"a deed in Belorgard's book, told to %s: the town will talk of it" % told, str(law))
	var rum1 := (s.quest_log.get_rumors(v.local_slot) as Array).size()
	var has_rum := String(out.get("rumour", "")) != ""
	_gate("WJ11", (rum1 == rum0 + 1) == has_rum, "a rumour of it goes round", String(out.get("rumour", "")))
	# ---- not the same kind next
	var pk := wild.peek(v)
	_gate("WJ12", String(pk["kind"]) != kind and float((pk["weights"] as Dictionary).get(kind, 1.0)) == 0.0, "the same kind is not offered next",
		"next %s" % String(pk["kind"]))
	var forged := {"kind": ValleyLife.KIND, "provider": "wild", "id": "wild:999999"}
	_gate("WJ13p", not v.use_interact_target(forged), "planted fault: a forged encounter id is refused")
	# ---- a quiet stretch: a little further on the road stays empty
	var st := WildEncounterLog.of(s).slot(v.local_slot)
	var walked0 := float(st["walked_m"])
	var guard := 0
	while wild.live_of(v.local_slot).size() > 0 and guard < 30:
		sc = clampf(sc + dir * STEP_M, s_lo, s_hi)
		if sc >= s_hi or sc <= s_lo:
			dir = -dir
		await LJ.walk_to(self, v, _road_pt(v, wild, r0, sc), 0.0)
		guard += 1
	var q := WildEncounterDirector.quiet_bounds(WildEncounterDirector.doc(), WildEncounters.rate_of(s))
	var quiet_ok := true
	while float(st["walked_m"]) - float(st["last_m"]) < float(q["m"]) - STEP_M and guard < 60:
		sc = clampf(sc + dir * STEP_M, s_lo, s_hi)
		if sc >= s_hi or sc <= s_lo:
			dir = -dir
		await LJ.walk_to(self, v, _road_pt(v, wild, r0, sc), 0.0)
		guard += 1
		if not wild.live_of(v.local_slot).is_empty():
			quiet_ok = false
	_gate("WJ14", quiet_ok and float(st["walked_m"]) > walked0, "the road stays quiet for the stretch after an encounter",
		"%.0f m walked, stretch %.0f m" % [float(st["walked_m"]) - float(st["last_m"]), float(q["m"])])
	# ---- save and load keep the log
	var path := String(j["tmp"]).path_join("wild.rlmsav")
	var sv := s.save_valley(path)
	_gate("WJ15", bool(sv.get("ok", false)), "the journey saves", String(sv.get("error", "")))
	var before := WildEncounterLog.of(s).to_dict(v.local_slot)
	var s2 := ValleySession.new()
	var ld := s2.load_valley(path)
	var after := WildEncounterLog.of(s2).to_dict(v.local_slot)
	var same := RealmRng.canonical_json(after) == RealmRng.canonical_json(before)
	_gate("WJ16", bool(ld.get("ok", false)) and same and (after["log"] as Array).size() == entries.size(),
		"a load keeps the encounter log, the memory and the stretch", "%d entries%s" % [(after.get("log", []) as Array).size(),
		"" if same else "\n  before %s\n  after  %s" % [str(before), str(after)]])
	var bad := WildEncounterLog.new().from_dict(v.local_slot, {"schema_version": 99, "log": "x"})
	_gate("WJ16p", not bool(bad.get("ok", true)), "planted fault: a corrupt saved section is refused", String(bad.get("error", "")))
	s2.release()
	# ---- a fight with people: real bodies on the road
	await _fight(v, wild, r0, s_lo, s_hi)
	await _end(j)


## The toll-takers placed ahead (the test places them: the draw is the director's job and is tested above), the
## player presses "Fight them": fighters through the combat encounters' own spawn, hostile and closing; walking
## away ends the fight and takes the bodies off the road.
func _fight(v: LivingValley, wild: WildEncounters, r0: Dictionary, s_lo: float, s_hi: float) -> void:
	var slot := v.local_slot
	if not wild.live_of(slot).is_empty():
		wild._clear(v, slot)
	var place := wild.place_info(v, v.player_actor.global_position)
	var read := wild.read_world(v, place)
	var e := wild._make(v, "highwaymen", read, place, {}, 9001, WildEncounters.now_min(v))
	wild._live[slot] = e
	await LJ.walk_to(self, v, e["pos"], 1.6)
	await LJ.press(self, v, &"interact")
	var ok := LJ.press_card(v, "fight")
	for _i in 6:
		await physics_frame
	var ids: Array = wild.live_of(slot).get("fighters", [])
	var cands := v.combat_encounters.get_lock_on_candidates(slot)
	var seen := 0
	for c: Variant in cands:
		if String((c as Dictionary).get("id", "")) in ids:
			seen += 1
	_gate("WJ17", ok and ids.size() == int((e["cast"] as Dictionary)["count"]) and seen == ids.size() and String(wild.live_of(slot).get("state", "")) == "fighting",
		"'Fight them' puts %d toll-takers on the road as bodies the player can lock on to and strike" % ids.size(), "%d of %d lockable" % [seen, ids.size()])
	# One falls to the player's blade (the test plays the blow's result: the striking itself is the combat tests'):
	# it is a Kill deed in Belorgard's book, as self-defence against outlaws.
	var deeds0 := (v.session.deeds.log as Array).size()
	if not ids.is_empty():
		var f: Dictionary = v.combat_encounters._targets_by_id.get(String(ids[0]), {})
		f["alive"] = false
		f["hurt_by_slot"] = slot
		for _i in 3:
			await physics_frame
	var dl: Array = v.session.deeds.log
	var last_deed: Dictionary = dl[-1] if dl.size() > deeds0 else {}
	_gate("WJ17b", String(last_deed.get("kind", "")) == "Kill" and String(last_deed.get("subkind", "")) == "road_highwaymen",
		"a toll-taker struck down is a Kill deed (self-defence) in Belorgard's book", str(last_deed.get("kind", "")))
	# Walk away down the road: the fight is left behind.
	var p := wild.place_info(v, v.player_actor.global_position)
	var sc := float(p.get("s", s_lo))
	var dir := -1.0 if sc - s_lo > s_hi - sc else 1.0
	var far := 0
	while String(wild.live_of(slot).get("state", "")) == "fighting" and far < 40:
		sc = clampf(sc + dir * STEP_M * 2.0, s_lo - 60.0, s_hi)
		await LJ.walk_to(self, v, _road_pt(v, wild, r0, maxf(sc, 5.0)), 0.0)
		far += 1
	var last := WildEncounterLog.of(v.session).entries(slot)
	_gate("WJ18", String(wild.live_of(slot).get("state", "done")) != "fighting" and String(last[-1]["choice"]) == "fight" and String(last[-1]["trace"]) in ["fled", "killed_outlaws"],
		"walking away ends the fight, and the log says how", str(last[-1]))


func _road_pt(v: LivingValley, wild: WildEncounters, r: Dictionary, s: float) -> Vector3:
	var xz: Vector2 = wild._road_xz(r, s)
	return LJ.ground(v, Vector3(xz.x, 0.0, xz.y))


func _end(j: Dictionary) -> void:
	await LJ.finish(self, j)
	print("WILD JOURNEY: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
