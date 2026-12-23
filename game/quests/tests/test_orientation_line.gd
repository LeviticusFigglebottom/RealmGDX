extends SceneTree
## prod-quest: the orientation questline "The Road In" on a booted ValleySession (no scene), headless:
##   OL01  data: 8 steps, every flavour's text present, no step without a blade/bow/staff difference
##   OL02  the full line, step by step, from counters: each step is written in the journal (quest_kind orientation,
##         no clock), pinned on the map, closed with its outcome, and the next one opens; rewards through the one purse
##         and the ItemLedger
##   OL03  a counter of a later step never advances this one; a fact below the need does not complete
##   OL04  discipline flavour: yard requirements, lesson order, card text and the yard's gift differ across
##         blade / bow / staff (and hybrid)
##   OL05  skip at the start and skip mid-line (the journal's action) reach the same end state as the full run
##   OL06  save mid-line (the yard half done) -> load in a fresh session: the line's state is byte-exact
##   OL07  determinism: the same script on two fresh sessions gives the same state hash, journal and ledger
##   godot --headless --path game --script res://quests/tests/test_orientation_line.gd

const U := preload("res://people/tests/t_util.gd")
const LineT := preload("res://quests/orientation/orientation_line.gd")

const SCRIPT := [
	["at_flagon", 1], ["welcomed", 1], ["rested", 1], ["morning", 1], ["bought", 1], ["board_read", 1],
	["guard", 2], ["parry", 2], ["light", 1], ["heavy", 1], ["bow", 3], ["spell", 3],
	["crag_clear", 1], ["horse", 1], ["barrow_reached", 1],
]

var _horse_grants: Array = []


func _boot() -> ValleySession:
	var s := ValleySession.new()
	var b := s.boot({"seed": 7, "player_slots": [0], "jump_in_year": 1})
	return s if bool(b.get("ok", false)) else null


func _grant(slot: int) -> bool:
	_horse_grants.append(slot)
	return true


## Feeds the whole script (enough of every counter for any flavour).
func _play(l: OrientationLine, slot: int, upto_step: String = "") -> void:
	for row: Array in SCRIPT:
		if upto_step != "" and l.current_step_id(slot) == upto_step:
			return
		for i in int(row[1]):
			if row[0] in ["morning", "crag_clear", "horse"]:
				l.set_fact(slot, String(row[0]), 1)
			else:
				l.record(slot, String(row[0]))


func _pins(s: ValleySession, slot: int) -> Array:
	var out: Array = []
	for p: Dictionary in s.surfaces.player_state(slot).map_pins:
		out.append(String(p.label))
	return out


func _initialize() -> void:
	var u = U.new("orientation_line")
	var t0 := Time.get_ticks_msec()
	# ---- OL01 data
	var ids := LineT.step_ids()
	var data_ok := ids.size() == 8 and ids[0] == "arrival" and ids[7] == "barrow"
	var flav_ok := true
	for sid: String in ids:
		for f: String in LineT.FLAVOURS:
			for field: String in ["eyebrow", "title", "objective", "body", "hint", "done"]:
				data_ok = data_ok and LineT.step_text(sid, field, f).strip_edges() != ""
		var bodies := {}
		for f: String in ["blade", "bow", "staff"]:
			bodies[LineT.step_text(sid, "body", f)] = true
		flav_ok = flav_ok and bodies.size() == 3
	for les: String in ["guard", "parry", "light", "heavy", "bow", "spell"]:
		for f: String in LineT.FLAVOURS:
			for field: String in ["short", "label", "teach", "done"]:
				data_ok = data_ok and LineT.lesson_text(les, field, f) != ""
	u.check(data_ok, "OL01 the line's data: 8 steps from arrival to the barrow, every text present for every flavour", ids)
	u.check(flav_ok, "OL01 every step reads differently for blade, bow and staff")

	# ---- OL02 the full line
	var s := _boot()
	u.check(s != null, "a valley session boots")
	if s == null:
		quit(u.finish())
		return
	var l := LineT.of(s)
	u.check(l != null and s.game_session.get_subsystem("orientation") == l, "the line is the session's 'orientation' subsystem (PLYR)")
	l.grant_horse = Callable(self, &"_grant")
	s.purse.reconcile(0)
	var coin0 := s.purse.coin(0)
	var items0 := s.m9_world.item_ledger.list_items(0).size()
	u.check(l.offer(0, "blade") and l.is_active(0) and l.offer_pending(0) and l.current_step_id(0) == "arrival",
		"a New Journey offers the line: the first step is live and the start choice is on the card")
	var b0 := l.beat(0)
	u.check(String(b0.get("next_action", "")) == "begin" and String(b0.get("dismiss_action", "")) == "skip"
		and String(b0.get("next_label", "")) == "Show me the valley" and String(b0.get("dismiss_label", "")) == "I know these roads",
		"the card's start choice: Show me the valley / I know these roads", [b0.get("next_label"), b0.get("dismiss_label")])
	u.check(l.begin(0) and not l.offer_pending(0), "Show me the valley takes the choice off the card")
	var per_step_ok := true
	var walk: Array = []
	for row: Array in SCRIPT:
		var before := l.current_step_id(0)
		var ent := s.quest_log.get_entry(0, LineT.QUEST_PREFIX + before)
		per_step_ok = per_step_ok and String(ent.get("status", "")) == "active" and String(ent.get("quest_kind", "")) == "orientation" \
			and String(ent.get("clock_kind", "")) == "none" and String(ent.get("title", "")) != "" \
			and _pins(s, 0).has(LineT.pin_label(before, "blade"))
		for i in int(row[1]):
			if row[0] in ["morning", "crag_clear", "horse"]:
				l.set_fact(0, String(row[0]), 1)
			else:
				l.record(0, String(row[0]))
		if l.current_step_id(0) != before:
			var closed := s.quest_log.get_entry(0, LineT.QUEST_PREFIX + before)
			per_step_ok = per_step_ok and String(closed.get("status", "")) == "completed" and String(closed.get("outcome_note", "")) != ""
			walk.append(before)
	u.check(walk == ids and l.status(0) == LineT.ST_COMPLETE, "every step completes in order from its counters, and the line ends", walk)
	u.check(per_step_ok, "each step is in the journal (orientation, no clock) and pinned on the map while active; closed with its outcome")
	s.purse.reconcile(0)
	var coin1 := s.purse.coin(0)
	var led_items := s.m9_world.item_ledger.list_items(0)
	var names: Array = []
	for it: ItemModel in led_items.slice(items0):
		names.append(it.display_name)
	u.check(coin1 - coin0 == 75 and int(l.state(0).coin_cp) == 75, "rewards through the one purse: 10 + 40 + 25 coppers", [coin0, coin1])
	u.check(names == ["Flagon latch-token", "Ser Aldric's whetstone", "Rubbing of the barrow's door-stone"],
		"items through the ItemLedger, given by name (the blade's gift from the yard)", names)
	u.check(String(led_items[items0].history[0].kind) == "traded" and String(led_items[items0].history[0].actor_name) == "Marta Quillfeather",
		"the token's history says Marta gave it", led_items[items0].history[0] if led_items.size() > items0 else {})
	var full_end := l.end_state(0)

	# ---- OL03 counters of another step do nothing; facts below need
	var s3 := _boot()
	var l3 := LineT.of(s3)
	l3.offer(0, "staff")
	var none1 := l3.record(0, "bought")
	var none2 := l3.record(0, "horse")          # remembered for its own step (test_orientation_never_sticks), not counted here
	u.check(none1.is_empty() and none2.is_empty() and l3.current_step_id(0) == "arrival" and (l3.state(0).progress as Dictionary).is_empty(),
		"a counter that belongs to another step does not move this one")
	_play(l3, 0, "yard")
	for i in 2:
		l3.record(0, "spell")
	for c: String in ["guard", "parry", "light", "heavy", "bow"]:
		l3.record(0, c)
	var still_yard := l3.current_step_id(0) == "yard"
	l3.record(0, "spell")
	u.check(still_yard and l3.current_step_id(0) == "road", "the staff's yard needs three spells: two are not enough, the third completes it")

	# ---- OL04 flavour
	var reqs := {}
	var orders := {}
	var gifts := {}
	var cards := {}
	for f: String in ["blade", "bow", "staff", "hybrid"]:
		reqs[f] = JSON.stringify(LineT.requirements("yard", f))
		orders[f] = JSON.stringify(LineT.lesson_order(f))
		gifts[f] = String(LineT.step_reward("yard", f).get("item", ""))
		var sf := LineT.new()
		sf.offer(0, f)
		sf.begin(0)
		cards[f] = JSON.stringify(sf.beat(0))
	u.check(_set_of(reqs.values()).size() == 4, "the yard asks different things of blade, bow, staff and hybrid", reqs)
	u.check(_set_of(orders.values()).size() == 4 and _set_of(gifts.values()).size() == 4, "lesson order and the yard's gift differ by discipline", gifts)
	u.check(_set_of(cards.values()).size() == 4, "the card reads differently for each discipline")
	var talk_m := {}
	for f: String in ["blade", "bow", "staff"]:
		talk_m[JSON.stringify(LineT.talk_lines("marta_quillfeather", "welcome", f))] = true
	u.check(talk_m.size() == 3, "Marta's welcome (talk data for the dialogue system) differs by discipline")

	# ---- OL05 skip
	_horse_grants.clear()
	var s5 := _boot()
	var l5 := LineT.of(s5)
	l5.grant_horse = Callable(self, &"_grant")
	l5.offer(0, "blade")
	s5.purse.reconcile(0)
	var c50 := s5.purse.coin(0)
	u.check(l5.skip(0) and l5.status(0) == LineT.ST_SKIPPED, "I know these roads: the line is set aside")
	s5.purse.reconcile(0)
	var skip_end := l5.end_state(0)
	u.check(JSON.stringify(skip_end) == JSON.stringify(full_end) and s5.purse.coin(0) - c50 == 75 and _horse_grants == [0],
		"the skip grants the end state of a full run (journal closed, rewards, pins) and the horse", [skip_end, full_end])
	u.check(String(s5.quest_log.get_entry(0, "orient_yard").get("outcome_note", "")) == String(LineT.data().skip_outcome),
		"the journal says the skipped steps were set aside")
	var s6 := _boot()
	var l6 := LineT.of(s6)
	l6.grant_horse = Callable(self, &"_grant")
	l6.offer(0, "blade")
	_play(l6, 0, "yard")
	l6.record(0, "guard")
	u.check(l6.skip(0) and JSON.stringify(l6.end_state(0)) == JSON.stringify(full_end) and not l6.skip(0),
		"setting the line aside mid-way (the journal) reaches the same end state, once")

	# ---- OL06 save mid-line -> load byte-exact
	var s7 := _boot()
	var l7 := LineT.of(s7)
	l7.offer(0, "bow")
	_play(l7, 0, "yard")
	l7.record(0, "bow")
	l7.record(0, "guard")
	var before_save := JSON.stringify(l7.to_dict(0))
	var tmp := OS.get_user_data_dir().path_join("orientation_line_test")
	DirAccess.make_dir_recursive_absolute(tmp)
	var path := tmp.path_join("mid_line.rlmsav")
	var sv := s7.save_valley(path)
	var s8 := ValleySession.new()
	s8.boot({"seed": 7, "player_slots": [0], "jump_in_year": 1})
	var ld := s8.load_valley(path)
	var l8 := LineT.of(s8)
	var after_load := JSON.stringify(l8.to_dict(0))
	u.check(bool(sv.get("ok", false)) and bool(ld.get("ok", false)) and before_save == after_load and l8.current_step_id(0) == "yard"
		and int((l8.state(0).progress as Dictionary).get("bow", 0)) == 1,
		"save mid-line and load it: the line's state is byte-exact (yard, one arrow, one guard)", [sv.get("error", ""), ld.get("error", ""), before_save.length()])
	u.check(String(s8.quest_log.get_entry(0, "orient_yard").get("status", "")) == "active", "the journal's open step comes back with it")
	DirAccess.remove_absolute(path)

	# ---- OL07 determinism
	var hashes := []
	var ledgers := []
	for run in 2:
		var sd := _boot()
		var ldl := LineT.of(sd)
		ldl.grant_horse = Callable(self, &"_grant")
		ldl.offer(0, "hybrid")
		_play(ldl, 0)
		hashes.append(ldl.state_hash(0) + "|" + JSON.stringify(sd.quest_log.get_entries(0)).sha256_text())
		ledgers.append(RealmRng.hash_variant(sd.m9_world.item_ledger.to_dict(0)))
	u.check(hashes[0] == hashes[1] and ledgers[0] == ledgers[1], "the same script twice gives the same line, journal and ledger", hashes)
	print("orientation_line: %d ms" % (Time.get_ticks_msec() - t0))
	quit(u.finish())


static func _set_of(a: Array) -> Dictionary:
	var d := {}
	for v: Variant in a:
		d[v] = true
	return d
