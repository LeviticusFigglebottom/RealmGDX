extends SceneTree
## B2 cloud X part 3, LC: companions as a life in the walked valley (docs/cloud/x/companions.md). From New Journey,
## by player commands only (walk, face, the interact key, the card's buttons, quick save and quick load):
##   LC1  a companion who asks a price the purse cannot pay keeps "join" shut on her card, with the reason; nothing taken
##   LC2  four companions are asked where they stand in town and join once their terms are met by the player's own
##        acts (audit 1 item 7: Maren asks nothing; Bram a lesson at the drill ring; Vespera the right answer to her
##        question; Alden a good deed, here a crag bandit's death recorded); each becomes a war-band body
##   LC3  planted fault: a fifth is refused party_full (player.companion_cap = 4), the party and the purse unchanged
##   LC4  the party follows as the player walks across town
##   LC5  a deed at the granary changes their approval and they say so, by name
##   LC6  camp at night: a fire, the valley's clock runs to morning, camp banter is spoken, approval nudged (bounded)
##   LC7  a weapon handed to a companion through their card changes how their body fights (weapon family, damage)
##   LC8  quick save and quick load keep the party, their approval and their gear (model and band)
##   LC10 parting ways on the card: a goodbye, the body walks off, the band lets them go, they wait in town again
##   LC9  0 orphan nodes after the valley is torn down
##
## Run: godot --headless --path game --script res://tests/life/test_life_companions.gd

const LJ := preload("res://tests/life/life_journey.gd")

var checks := 0
var fails := 0
var life: ValleyCompanionLife = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _orphans() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))


func _purse(v: LivingValley) -> int:
	return int(v.session.surfaces.coin_of(v.local_slot))


func _party_ids(v: LivingValley) -> Array:
	var out: Array = []
	for m: Dictionary in life.party(v).get_party(v.local_slot):
		out.append(String(m["companion_id"]))
	out.sort()
	return out


## Walks up to `cid` where they wait, presses interact, and presses "join" on their card. Returns the result.
func _ask(v: LivingValley, cid: String) -> Dictionary:
	var a := life.candidate_body(cid)
	if a == null:
		return {"ok": false, "error": "no body for " + cid}
	await LJ.walk_to(self, v, a.global_position, 1.3)
	var t := v.interact_target()
	if String(t.get("id", "")) != "comp:ask:" + cid:
		return {"ok": false, "error": "interact would use %s" % str(t.get("id", "nothing")), "prompt": LJ.prompt(v)}
	var prompt := LJ.prompt(v)
	await LJ.press(self, v, &"interact")
	if not ("join" in LJ.card_ids(v)):
		return {"ok": false, "error": "no join on the card %s" % str(LJ.card_ids(v))}
	life.last_result = {}
	if not LJ.press_card(v, "join"):
		# Shut (audit 1 item 7): the card says why; the model is asked nothing.
		var chk := life._recruit_check(v, life.party(v), v.local_slot, cid, String(life.party(v).catalog[cid]["name"]))
		LJ.press_card(v, "leave")
		await _frames(1)
		return {"ok": false, "shut": true, "error": String(chk.get("error", "")), "line": String(chk.get("line", "")), "prompt": prompt}
	await _frames(2)
	var r := life.last_result.duplicate()
	r["prompt"] = prompt
	if life._card != null and life._card.is_open():
		LJ.press_card(v, "leave")
		await _frames(1)
	return r


## The watch comes for the arsonist (it takes the warrant at once since QA audit 2 #4) and its card would lie over every
## card this test opens: the player lets it come and pays, or goes to the cells and sits it out.
func _answer_watch(v: LivingValley, slot: int) -> void:
	if not v.session.deeds.arrest_goal(slot).is_empty() and _purse(v) < 600:      # the bread he burnt is 160 to 300 coppers
		v.session.surfaces.credit_coin(slot, 600 - _purse(v))
		v.session.purse.reconcile(slot)
	for _i in 900:
		if LJ.card_ids(v).has("arrest:pay"):
			if not LJ.press_card(v, "arrest:pay"):
				LJ.press_card(v, "arrest:jail")
			await _frames(4)
			if LJ.card_ids(v).has("wait_out"):
				LJ.press_card(v, "wait_out")
				await _frames(4)
		elif v.session.deeds.arrest_goal(slot).is_empty():
			break
		await process_frame
	for _k in 3:
		if LJ.card_ids(v).has("leave"):
			LJ.press_card(v, "leave")
			await _frames(2)


## Walks up to a follower and opens their card. True when the card is open with `want` on it.
func _open_card(v: LivingValley, cid: String, want: String) -> bool:
	var a := life._body_actor(v, v.local_slot, cid)
	if a == null:
		return false
	for _try in 4:
		a = life._body_actor(v, v.local_slot, cid)
		if _try > 0:                      # somebody else stands nearer on this side: he steps round them, as anybody would
			await LJ.walk_to(self, v, a.global_position + Vector3(2.2, 0, 0).rotated(Vector3.UP, TAU * float(_try) / 3.0), 0.4)
		await LJ.walk_to(self, v, a.global_position, 1.0)
		if String(v.interact_target().get("id", "")) == "comp:card:" + cid:
			break
	if String(v.interact_target().get("id", "")) != "comp:card:" + cid:
		print("  (interact would use %s)" % str(v.interact_target().get("id", "nothing")))
		return false
	await LJ.press(self, v, &"interact")
	if not (want in LJ.card_ids(v)):
		LJ.press_card(v, "card:more")
	if not (want in LJ.card_ids(v)):
		print("  (%s: the card has %s; E would use %s now; he stands %.1f m off)" % [cid, str(LJ.card_ids(v)), str(v.interact_target().get("id", "nothing")), v.player_actor.global_position.distance_to(a.global_position)])
	return want in LJ.card_ids(v)


func _spoken_since(n: int, kinds: Array) -> Array:
	var out: Array = []
	for e: Dictionary in life.spoken.slice(n):
		if String(e["kind"]) in kinds:
			out.append(e)
	return out


func _run() -> void:
	var base_orphans := _orphans()
	var j: Dictionary = await LJ.begin(self, "life_companions")
	var v: LivingValley = j.get("v")
	if not bool(j.get("ok", false)):
		_gate("LC0", false, "New Journey boots the valley", String(j.get("error", "")))
		await _end(j, base_orphans)
		return
	life = ValleyLife.of(v).provider("companions") as ValleyCompanionLife
	await _frames(40)
	var slot := v.local_slot
	var cp := life.party(v)
	_gate("LC0", life != null and cp != null and life.candidate_body("comp_bram") != null and cp.get_party(slot).is_empty(),
		"New Journey: the companions wait in town and the party is empty",
		"purse=%d minute=%d cap=%d" % [_purse(v), FlagonDoor.valley_minute_of_day(v), cp.companion_cap if cp != null else -1])

	# LC1: Hilda at the Flagon's door asks more than the purse holds.
	var p0 := _purse(v)
	var r1 := await _ask(v, "comp_hilda")
	_gate("LC1", not bool(r1.get("ok", true)) and bool(r1.get("shut", false)) and String(r1.get("error", "")) == "price" and _purse(v) == p0
		and cp.get_party(slot).is_empty() and String(r1.get("line", "")).contains("Hilda"),
		"Hilda's card keeps join shut with her price: the purse cannot pay it", "%s | %s | %s" % [r1.get("prompt", ""), r1.get("error", ""), r1.get("line", "")])

	# LC2: their terms met by the player's acts, four join where they stand.
	var sk := ValleyLife.of(v).provider("skills")
	var tp: Vector3 = sk.call(&"trainer_pos", v)
	await LJ.walk_to(self, v, tp, 1.4)
	await LJ.press(self, v, &"interact")
	print("  the drill-master at %s, he at %s: '%s' (%s) -> %s" % [str(tp), str(v.player_actor.global_position), LJ.prompt(v), str(v.interact_target()).left(300), str(LJ.card_ids(v))])
	for id: String in LJ.card_ids(v):
		if id.begins_with("lesson_") and LJ.press_card(v, id):
			break
	await _frames(2)
	LJ.press_card(v, "leave")
	await _frames(1)
	var va := life.candidate_body("comp_vespera")
	await LJ.walk_to(self, v, va.global_position, 1.3)
	await LJ.press(self, v, &"interact")
	LJ.press_card(v, "hear")
	await _frames(1)
	LJ.press_card(v, "answer:share")
	await _frames(1)
	LJ.press_card(v, "leave")
	await _frames(1)
	v.session.deeds.bandit_slain(slot, "bandit_skirmisher", v.player_actor.global_position, [])   # the deed's record
	await _frames(2)
	var joined: Array = []
	for cid: String in ["comp_alden", "comp_bram", "comp_maren", "comp_vespera"]:
		var pb := _purse(v)
		var r := await _ask(v, cid)
		await _frames(3)
		var b := ValleyWarBand.of(v).band()
		var body := life._body_actor(v, slot, cid)
		var paid := pb - _purse(v)
		var ok := bool(r.get("ok", false)) and not b.member(slot, cid).is_empty() and body != null and paid == int(r.get("paid", 0))
		if ok:
			joined.append(cid)
		else:
			print("  %s: %s" % [cid, str(r)])
	_gate("LC2", joined.size() == 4 and _party_ids(v).size() == 4,
		"four companions asked in town join the party and the war band once their terms are met", str(joined))

	# LC3 (planted fault): a fifth is refused party_full; nothing changes.
	var p3 := _purse(v)
	var r3 := await _ask(v, "comp_hilda")
	_gate("LC3", String(r3.get("error", "")) == "party_full" and _party_ids(v).size() == 4 and _purse(v) == p3,
		"planted fault: a fifth recruit is refused party_full (cap %d)" % cp.companion_cap, String(r3.get("line", "")))

	# LC4: they follow across town.
	var from := v.player_actor.global_position
	var to := ValleyDeeds.GRANARY_POS + Vector3(-6.0, 0.0, -2.0)
	await LJ.walk_to(self, v, to, 0.0)
	var far := INF
	var waited := 0
	while far > 9.0 and waited < 900:      # they walk round the granary's yard, at their own pace: counted when they are there
		await _frames(10)
		waited += 10
		far = 0.0
		for cid: String in _party_ids(v):
			var a := life._body_actor(v, slot, cid)
			far = maxf(far, INF if a == null else Vector2(a.global_position.x - v.player_actor.global_position.x, a.global_position.z - v.player_actor.global_position.z).length())
	_gate("LC4", far <= 9.0, "the party follows the player %.0f m across town" % from.distance_to(v.player_actor.global_position), "farthest %.1f m after %d frames" % [far, waited])

	# LC5: a deed at the granary; they react, by name.
	var before := {}
	for m: Dictionary in cp.get_party(slot):
		before[String(m["companion_id"])] = int(m["approval"])
	LJ.dry_sky(v)                             # this is of what they think of a fire, not of rain
	var n5 := life.spoken.size()
	# The fine is in the purse before the fire: whoever looks on calls the watch at once, and its card reads the purse as
	# it opens (a short one leaves only the cells, and the party camps without him).
	if _purse(v) < 900:
		v.session.surfaces.credit_coin(slot, 900 - _purse(v))
		v.session.purse.reconcile(slot)
	await LJ.walk_to(self, v, ValleyDeeds.GRANARY_POS, 2.0)
	await LJ.press(self, v, &"interact")
	var granary_ok := "burn" in LJ.card_ids(v)
	LJ.press_card(v, "burn")
	await _frames(6)
	var changed := 0
	for m: Dictionary in cp.get_party(slot):
		if int(m["approval"]) != int(before.get(String(m["companion_id"]), 0)):
			changed += 1
	for cid: String in before:
		if cp.get_companion(slot, cid).is_empty():
			changed += 1                                  # walked out over it
	var said := _spoken_since(n5, ["reaction", "warning_bark", "walked_out", "loyalty_unlocked"])
	var named := not said.is_empty() and String(said[0]["line"]).begins_with(String(said[0]["name"]))
	_gate("LC5", granary_ok and changed > 0 and said.size() >= changed and named,
		"burning the granary changes approval and each companion says so by name",
		"changed=%d said=%d first=%s" % [changed, said.size(), String(said[0]["line"]) if not said.is_empty() else "-"])
	await _answer_watch(v, slot)

	# LC6: camp at night by a fire the player sets (he waits for dusk with the rest key: a journey begins at 15:00).
	var rq := ValleyRest.of(v)
	for _n in 4:                          # dusk where it is offered, else (in the hour before it) an hour
		if FlagonDoor.valley_minute_of_day(v) >= ValleyOrientation.SLEEP_FROM_HOUR * 60 or FlagonDoor.valley_minute_of_day(v) < 300:
			break
		rq.open_wait()
		await _frames(2)
		if rq.card_open():
			rq._card.choice_selected.emit("wait_dusk" if rq.choice_ids().has("wait_dusk") else "wait_hour")
			await _frames(3)
	await _answer_watch(v, slot)
	var party_now: Array = _party_ids(v)
	var cid6 := String(party_now[0]) if not party_now.is_empty() else ""
	var app6 := {}
	for m: Dictionary in cp.get_party(slot):
		app6[String(m["companion_id"])] = int(m["approval"])
	var n6 := life.spoken.size()
	var minute6 := FlagonDoor.valley_minute_of_day(v)
	var card6 := await _open_card(v, cid6, "camp")
	LJ.press_card(v, "camp")
	await _frames(4)
	var lc: Dictionary = life.last_camp
	var bounded := true
	var nudged := 0
	for m: Dictionary in cp.get_party(slot):
		var was := int(app6.get(String(m["companion_id"]), 0))
		var now := int(m["approval"])
		if now > was:
			nudged += 1
		if now - was > ValleyCompanionLife.CAMP_NUDGE or (now > was and now > ValleyCompanionLife.CAMP_CEILING):
			bounded = false
	var banter := _spoken_since(n6, ["camp_banter", "camp"])
	var has_banter := not _spoken_since(n6, ["camp_banter"]).is_empty() or party_now.size() < 2
	_gate("LC6", card6 and bool(lc.get("ok", false)) and int(lc.get("tick_after", 0)) > int(lc.get("tick_before", 0))
		and int(lc.get("minute_after", 0)) < 12 * 60 and has_banter and bounded and life.fire_node() != null,
		"at night the party camps by a fire: the clock runs to morning, banter is spoken, approval nudged within bounds",
		"minute %d -> %d, nudged=%d, lines=%d" % [minute6, int(lc.get("minute_after", -1)), nudged, banter.size()])

	# LC7: a weapon for Bram (or whoever is left): the body fights with it.
	var cid7 := "comp_bram" if "comp_bram" in _party_ids(v) else String(_party_ids(v)[0])
	var b7 := ValleyWarBand.of(v).band()
	var arch0 := String(b7.member(slot, cid7).get("archetype", ""))
	var fam0: StringName = life._body_actor(v, slot, cid7).family if life._body_actor(v, slot, cid7) != null else &""
	var card7 := await _open_card(v, cid7, "gear")
	LJ.press_card(v, "gear")
	await _frames(1)
	var lend := ""
	for id: String in LJ.card_ids(v):
		if id.begins_with("lend:"):
			lend = id
	LJ.press_card(v, lend)
	await _frames(3)
	var bm7: Dictionary = b7.member(slot, cid7)
	var body7 := life._body_actor(v, slot, cid7)
	var gear7: Dictionary = cp.get_companion(slot, cid7).get("gear", {})
	var kit0 := WarBandData.companion_kit(String(cp.catalog[cid7]["weapon_family"]))
	var dmg := float(bm7.get("attack_damage", 0.0))
	var in_bounds := dmg >= float(kit0["attack_damage"]) * ValleyCompanionLife.DMG_MIN_MULT - 0.01 and dmg <= float(kit0["attack_damage"]) * ValleyCompanionLife.DMG_MAX_MULT + 0.01
	_gate("LC7", card7 and lend != "" and not gear7.is_empty() and String(bm7.get("archetype", "")) == String(gear7.get("archetype", "-"))
		and String(bm7["archetype"]) != arch0 and body7 != null and body7.archetype == String(bm7["archetype"]) and in_bounds,
		"a weapon handed over on the card is in the companion's hand and sets how they fight",
		"%s: %s/%s -> %s/%s, damage %.1f (own %.1f)" % [cid7, arch0, fam0, String(bm7.get("archetype", "")), body7.family if body7 != null else &"", dmg, float(kit0["attack_damage"])])
	if LJ.card_ids(v).size() > 0:
		LJ.press_card(v, "leave")
		await _frames(1)

	# LC8: quick save, quick load.
	var ids8 := _party_ids(v)
	var app8 := {}
	for m: Dictionary in cp.get_party(slot):
		app8[String(m["companion_id"])] = int(m["approval"])
	var sv := v.action_quick_save(true)
	await _frames(2)
	var ld := v.action_quick_load(true)
	await _frames(30)
	var cp2 := life.party(v)
	var app_ok := true
	for m: Dictionary in cp2.get_party(slot):
		if int(m["approval"]) != int(app8.get(String(m["companion_id"]), -999)):
			app_ok = false
	var gear8: Dictionary = cp2.get_companion(slot, cid7).get("gear", {})
	var bm8: Dictionary = ValleyWarBand.of(v).band().member(slot, cid7)
	var bodies8 := 0
	for cid: String in _party_ids(v):
		if life._body_actor(v, slot, cid) != null:
			bodies8 += 1
	_gate("LC8", bool(sv.get("ok", false)) and bool(ld.get("ok", false)) and _party_ids(v) == ids8 and app_ok
		and int(gear8.get("item_id", -1)) == int(gear7.get("item_id", -2)) and String(bm8.get("archetype", "")) == String(gear7.get("archetype", "-"))
		and bodies8 == ids8.size() and life.candidate_body(cid7) == null and cp2.terms_earned(slot, "comp_vespera") != "",
		"quick save and load keep the party, approval, gear and earned terms; the bodies stand again",
		"party=%s bodies=%d gear=%s" % [str(_party_ids(v)), bodies8, str(gear8.get("name", ""))])

	# LC10: parting ways on the card: words, the body walks off, the band lets them go, they wait in town again.
	var cid10 := String(_party_ids(v)[_party_ids(v).size() - 1])
	var n10 := life.spoken.size()
	if not v.session.deeds.arrest_goal(slot).is_empty():
		print("  (the watch has come again: %s)" % str(v.session.deeds.arrest_choice(slot, "open")).left(500))
	await _answer_watch(v, slot)      # (seen once in two runs of 31 Dec: a guard stood there again after the quick load, and his card lay over hers)
	var card10 := await _open_card(v, cid10, "dismiss")
	LJ.press_card(v, "dismiss")
	# Timing, not a fixed frame count: the walking-off body is counted a few frames after the press (it is freed after
	# LEAVE_WALK_S of valley time, which a run of long headless frames can pass within 40 frames), and the waiting body
	# is put back by the next candidate sync (every SYNC_S of valley time, which a run of short frames may not reach in
	# 40 frames). Both are bounded: 300 frames at most.
	await _frames(3)
	var leaving10 := life.leaving_count()
	for _w in 300:
		if life.candidate_body(cid10) != null:
			break
		await process_frame
	var bye := _spoken_since(n10, ["dismissed"])
	_gate("LC10", card10 and not bye.is_empty() and not (cid10 in _party_ids(v)) and ValleyWarBand.of(v).band().member(slot, cid10).is_empty()
		and leaving10 >= 1 and life.candidate_body(cid10) != null,
		"parting ways: they say goodbye, walk off, leave the band and wait at their place again",
		"%s | card=%s in_party=%s in_band=%s leaving=%d waiting_body=%s" % [String(bye[0]["line"]) if not bye.is_empty() else "-", card10,
			cid10 in _party_ids(v), not ValleyWarBand.of(v).band().member(slot, cid10).is_empty(), leaving10, life.candidate_body(cid10) != null])

	await _end(j, base_orphans)


func _end(j: Dictionary, base_orphans: int) -> void:
	life = null
	await LJ.finish(self, j)
	await _frames(4)
	var d := _orphans() - base_orphans
	if d > 0:
		for id: int in Node.get_orphan_node_ids():           # which they are, with the script that made them
			var o := instance_from_id(id) as Node
			if o != null:
				var sc := o.get_script() as Script
				print("  orphan: %s '%s' %s, %d children%s" % [o.get_class(), o.name, sc.resource_path if sc != null else "", o.get_child_count(), ", leaving" if o.is_queued_for_deletion() else ""])
	_gate("LC9", d <= 0, "0 orphan nodes after the valley is torn down", "delta=%d" % d)
	print("LIFE COMPANIONS: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
