extends SceneTree
## Cloud PR gate (G023): the past he chose meets him. Every background New Journey offers, over three seeds; from the
## menu, then by the player's own actions: he stands in the street on the first evening, the interact key, a card's buttons,
## the walk to the place, F5 and F9.
##   KG01 somebody comes to him on the first evening when his first worry is over, and the screen says so
##   KG10 while it is his, whoever of his past lives here greets him by his name on the first evening, once, and wants nothing (no record of a
##        want, no card, his aim stands); planted, nobody does. One of the walked town's own says it when he comes by; what is between them
##        is their own talk (test_own_past), so those journeys end with this row
##   KG02 the card says his name, the caller's name and what is between them, and the first card of the journey named the
##        same person (a life with a lord over it: the one he is wed to, or whom his household owes)
##   KG03 the want can be met by what he has or can walk to, and is: coppers change hands, the caller and the town think better
##        (A past made in the creator is with one of the walked town's own; KG02 to KG06 and KG09 are staged with a tie of the Chronicle, `_far`.)
##   KG01 for a life taken over: nobody on the first evening, and on the evening after only the one he is wed to
##   KG04 it can be refused: worse thought of, nothing paid; the next evening the caller remembers, and it can be made good
##   KG05 put off or taken up, F5 and F9 keep it, and it can be finished after the load
##   KG06 the guided road's goal stays first; a word given has a goal line of its own where there is none
##   KG07 a save from before this part (no record, no `journey.kin`) opens and nobody comes
##   KG09 where the history knows nobody of his past in the town, a townsman stands in, and waits where he is
##   KG08 planted fault: nobody comes, and KG01 says so
## Split so that a run is minutes and holds few journeys: this file and _2 to _5 (every background, seeds 11, 23 and 5, three
## a run), _servant and _ruler (the ways that take a life over, the guided one, the compass), _refused (KG04 to KG08).
##
##   godot --headless --path game --script res://tests/pr/test_kin_greets.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
const LJ := preload("res://tests/life/life_journey.gd")
## What a greeting must say of each tie: written here, not read from the data.
const SAYS := {"debt_owed": "you owe me|I lent you", "kin": "kin", "mentor": "taught you", "rival": "crossed before", "heirloom": "your grandfather's", "counsel": "I keep your counsel",
	"wed": "wed", "wed_high": "wed", "tally": "you owe me"}
const FAMILIES: Array[String] = ["history_forged", "market_craft", "culture_kin", "local_calling", "adopt_notable"]

var v: LivingValley
var la: RealmLauncher
var u: Object
var _said_so := ""                   # the words on his screen when he was called


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


## New Journey as the menu grows it: a background by its family, or a way to begin that takes a life over.
func _begin(seed_val: int, family: String, way := "", preset := "old_empire", drive := "") -> bool:
	if la != null and is_instance_valid(la):
		la.queue_free()
		await _frames(3)
	var tag := "pr_kin_%d_%s%s" % [seed_val, family, way]
	var tmp := OS.get_user_data_dir().path_join(tag)
	DirAccess.make_dir_recursive_absolute(tmp)
	la = FD.make_launcher(self, tmp, tag)
	await _frames(3)
	var menu := la.menu_node
	var ok := false
	if way == "":
		ok = bool(FD.wizard_journey(la, preset, seed_val, 0, family).get("ok", false))
	else:
		menu.select_preset(preset)
		menu.set_world_seed(seed_val)
		menu.start_watch_world(5)
		menu.select_experience(way)
		ok = bool(menu.launch_new_world().get("ok", false))
	await _frames(30)
	v = la.active_world as LivingValley
	return ok and v != null and v.session != null


func _rec() -> Dictionary:
	return TownKin.record(v)


func _purse() -> int:
	return int(v.session.surfaces.coin_of(v.local_slot))


func _fame() -> int:
	return TownLifeLog.of(v.session).fame(v.local_slot, TownLife.VALLEY_SID)


func _hour(h: float) -> void:                       # the next time the clock shows `h`
	ValleyLawLife.pass_minutes(v, posmod(roundi((h - TownLife.hour_of(v)) * 60.0), 1440))
	await _frames(6)


func _card_text() -> String:                        # what the card on his screen says
	var out: PackedStringArray = []
	for l: Node in v.hud_orchestrator.interaction_card.find_children("*", "", true, false):
		if (l is Label or l is RichTextLabel) and (l as Control).is_visible_in_tree() and String(l.get(&"text")) != "":
			out.append(String(l.get(&"text")))
	return "\n".join(out)


## The first evening: he stands on the lane and waits. Seconds until somebody stands before him, -1 when nobody comes.
func _wait_for_caller(at_hour := 17.05, most_s := 60.0) -> float:
	ValleyOrientation.of(v).choose("skip")
	await _hour(at_hour)
	LJ.stand(v, Vector3(4.9, 0, 9.0), Vector3(0, 0, 0))
	var t := 0.0
	_said_so = ""
	while t < most_s:
		await physics_frame
		await process_frame
		if v.hud._status_toast_lbl != null and v.hud._status_toast_lbl.text.contains("calls your name"):
			_said_so = v.hud._status_toast_lbl.text
		t += maxf(root.get_process_delta_time(), 0.001)
		var b := v.get_node_or_null(KinCaller.NODE_NAME) as KinCaller
		if b != null and b.state == "here":
			return t
		if String(_rec().get("key", "")) != "" and TownKin.where(v, _rec()).is_finite():
			return t
	return -1.0


## He turns to the caller (walks up to them when they wait somewhere) and presses the interact key. True when the card opened.
func _hear() -> bool:
	for off: Vector3 in [Vector3(1.6, 0, 0), Vector3(-1.6, 0, 0), Vector3(0, 0, 1.6), Vector3(0, 0, -1.6)]:
		var p := TownKin.where(v, _rec())
		if not p.is_finite():
			await _frames(20)
			continue
		if v.player_actor.global_position.distance_to(p) > 2.6:
			LJ.stand(v, p + off, p)
		LJ.face(v, p)
		await _frames(2)
		if LJ.prompt(v).contains(String(_rec()["caller"])):
			await LJ.press(self, v, &"interact")
			await _frames(2)
			if not LJ.card_ids(v).is_empty():
				return true
		LJ.stand(v, p + off, p)
		await _frames(2)
	print("  not heard: caller %s, prompt '%s', player %s, rec %s" % [TownKin.where(v, _rec()), LJ.prompt(v), v.player_actor.global_position, _rec()])
	return false


func _press(id: String) -> String:
	if not LJ.press_card(v, id):
		return ""
	await _frames(3)
	return _card_text()


func _close() -> void:
	if not LJ.card_ids(v).is_empty():
		LJ.press_card(v, "leave")
	await _frames(3)


## Goes to the errand's place and does it by the key, or by standing there.
func _do_step() -> bool:
	var st := TownKin.open_step(_rec())
	if st.is_empty():
		return false
	var p := TownKin._spot(v, st["at"])
	for off: Vector3 in [Vector3(0.8, 0, 0), Vector3(-0.8, 0, 0), Vector3(0, 0, 0.8), Vector3(0, 0, -0.8)]:
		LJ.stand(v, p + off, p)
		await _frames(3)
		if String(st["how"]) == "pass":
			for _i in 60:
				await process_frame
				if int(_rec()["step"]) == 1:
					return true
		elif LJ.prompt(v).contains(String(st["prompt"])):
			await LJ.press(self, v, &"interact")
			if int(_rec()["step"]) == 1:
				return true
	print("  not done at %s: prompt '%s'" % [p, LJ.prompt(v)])
	return false


## The whole of it for one way to begin: KG01 to KG03 (and KG05 when `reload`).
func _whole(label: String, lord := false, reload := false) -> void:
	var op: Dictionary = v.session.journey.get("opening", {})
	var came := await _wait_for_caller()
	var rec := _rec()
	var hour := TownLife.hour_of(v)
	u.check(came >= 0.0 and int(rec.get("start", -1)) == TownLife.today(v) and hour >= 17.0 and hour < 22.0 and String(rec["state"]) == "due" and _said_so.contains(String(rec["caller"])),
		"KG01 %s: somebody comes on the first evening" % label, [came, hour, _said_so, rec])
	if came < 0.0:
		return
	var heard := await _hear()
	var text := _card_text()
	var full := TownKin.full_name(v)
	print("CHECK .... %s | %s | %s" % [label, op.get("hook", ""), text.replace("\n", " / ")])
	var kind := String(rec["kind"])
	var same := String(rec["caller"]) == String(op.get("partner_name", "")) and int(String(rec["pid"])) == int(op.get("partner_id", 0)) if not lord else kind in ["wed", "wed_high", "tally"]
	var living := false
	for n: Dictionary in v.session.chronicle.call(&"get_notables", 0):
		living = living or (int(n["id"]) == int(String(rec["pid"])) and int(n["residence"]) == int(v.session.active_settlement_id) and String(n["name"]) == String(rec["caller"]))
	u.check(heard and full.length() > 2 and text.contains(full.get_slice(" ", 0)) and RegEx.create_from_string("(?i)" + String(SAYS[kind])).search(text) != null
		and text.contains(String(rec["caller"])) and not text.contains("{") and same and (living or String(rec["key"]) != ""), "KG02 %s: his name, the tie, the same person" % label, [full, kind, rec["caller"], op.get("partner_name", ""), living, text])
	var p0 := _purse()
	var f0 := _fame()
	var op0 := int(rec["op"])
	var k := TownKin.kind_doc(rec)
	var said := ""
	var did := true
	if k.has("pay"):
		said = await _press("pay")
	else:
		await _press("accept")
		await _close()
		if reload:
			did = await _reloaded(label)
		did = did and await _do_step()
		if reload:
			did = did and await _reloaded(label)
		did = did and await _hear()
		said = await _press("report")
	await _close()
	rec = _rec()
	var want_change := -int(k["pay"]) if k.has("pay") else int(k["gift"])
	var st: Object = v.session.deeds.store
	var there := int(v.session.deeds.person_by_key("kin_" + String(rec["pid"]) if String(rec["key"]) == "" else String(rec["key"])))
	u.check(did and said != "" and String(rec["state"]) == "done" and _purse() - p0 == want_change and int(rec["op"]) > op0 and _fame() - f0 == int(k["fame_done"])
		and there != 0 and int(st.opinion(there, int(v.session.deeds.join_slot(v.local_slot)))) >= int(rec["op"]) * 10, "KG03 %s: the want is met" % label, [did, said, rec["state"], _purse() - p0, want_change, _fame() - f0, rec["op"]])


func _reloaded(label: String) -> bool:
	await LJ.press(self, v, &"quick_save")
	await _frames(10)
	var kept := JSON.stringify(_rec(), "", true)
	_rec()["state"] = "over"
	await LJ.press(self, v, &"quick_load")
	await _frames(30)
	ValleyOrientation.of(v).set_process(false)
	u.check(kept == JSON.stringify(_rec(), "", true), "KG05 %s: F5 and F9 keep it" % label, [kept, JSON.stringify(_rec(), "", true)])
	return kept == JSON.stringify(_rec(), "", true)


## What is said over somebody's head now with his name in it.
func _hailed() -> String:
	var mine := TownKin.full_name(v).get_slice(" ", 0)
	for n: Node in v.player_actor.get_parent().get_children():
		if n is BarkLabel and not n.is_queued_for_deletion() and String((n as BarkLabel).text).contains(mine):
			return String((n as BarkLabel).text)
	return ""


func _hello(label: String) -> void:
	var j: Dictionary = v.session.journey
	var key := String((j["opening"] as Dictionary).get("partner_key", ""))
	if not OneVoice.held(v):
		print("CHECK .... %s: he has no first worry, and hears at once what is between them" % label)
		return
	if key == OrientationLine.MARTA:
		print("CHECK .... %s: his past is with Marta, who greets him in her own hall" % label)
		return
	await _hour(17.6)
	var aim := v.hud.goal_text()
	var heard := ["", ""]
	for round: int in 2:
		TownKin.planted_no_hello = round == 0
		LJ.stand(v, Vector3(4.9, 0, 9.0), Vector3.ZERO)
		for i in (600 if round == 0 else 6000):
			await physics_frame
			await process_frame
			if key != "" and i % 30 == 0:
				var a := TownDuty._residents(v).agent(key)
				if a != null and Vector2(a.pos.x - v.player_actor.global_position.x, a.pos.z - v.player_actor.global_position.z).length() > 4.0:
					LJ.stand(v, a.pos + Vector3(2.5, 0, 0), a.pos)
			heard[round] = _hailed()
			if heard[round] != "":
				break
	TownKin.planted_no_hello = false
	var cards := LJ.card_ids(v)
	for _i in 900:
		await process_frame
	u.check(heard[0] == "" and heard[1] != "" and not String(heard[1]).contains("{") and cards.is_empty() and _hailed() == "" and (_rec().is_empty() or TownKin.is_own(_rec()) and String(_rec()["state"]) == "due")
		and v.hud.goal_text() == aim and bool(j.get("kin_hello", false)), "KG10 %s: one of his past greets him on the first evening, and wants nothing" % label, [heard, cards, _rec(), aim, v.hud.goal_text(), key])


const WORLDS := {11: "old_empire", 23: "dark_age", 5: "shattered_provinces"}


## A third of the fifteen: a journey's memory is not all given back, so a run holds few.
func _families(from: int) -> void:
	for i in range(from, from + 3):
		var seed_val: int = WORLDS.keys()[i / FAMILIES.size()]
		var f := FAMILIES[i % FAMILIES.size()]
		if await _begin(seed_val, f, "", String(WORLDS[seed_val])):
			var bg: Dictionary = v.session.journey["background"]
			u.check(String(bg.get("archetype", "")) == f, "KG00 seed %d %s: that background" % [seed_val, f], bg.get("archetype", ""))
			if (v.session.journey["opening"] as Dictionary).has("partner_key"):
				await _hello("seed %d %s" % [seed_val, f])
				continue
			await _whole("seed %d %s" % [seed_val, f], String((v.session.journey["opening"] as Dictionary).get("kind", "")) == "liege")
		else:
			u.check(false, "KG00 seed %d %s: the journey begins" % [seed_val, f], "")


## Which part this run is: the other files of this name extend this one.
func _part() -> String:
	return "1"


func _go() -> void:
	await process_frame
	var part := _part()
	u = U.new("kin_greets_" + part)
	var t0 := Time.get_ticks_msec()
	match part:
		"servant":
			for sd: int in WORLDS:
				await _life("servant", sd)
			await _life("guided", 11)
		"ruler":
			for sd: int in WORLDS:
				await _life("ruler", sd)
			await _compass()
		"refused":
			await _refusal()
		_:
			await _families((int(part) - 1) * 3)
	print("seconds: ", (Time.get_ticks_msec() - t0) / 1000)
	quit(u.finish())


## A way to begin that takes a life over, or leaves the guided road to the player.
func _life(way: String, sd: int) -> void:
	if await _begin(sd, "", way):
		if String(v.session.journey.get("kin", "")) == TownKin.WED_ONLY:
			var none := await _wait_for_caller(17.05, 15.0)
			u.check(none < 0.0 and _rec().is_empty(), "KG01 %s seed %d: a life taken over, and nobody calls on its first evening" % [way, sd], [none, _rec()])
			var wed := TownKin._wed_to(v.session)
			var at_the_bed: bool = not wed.is_empty() and str(int(wed["pid"])) == String(ValleyOwnLife.record(v).get("pid", ""))
			if wed.is_empty() or at_the_bed:          # (who stood at his bed that morning does not call on him as well)
				var still := await _wait_for_caller(17.05, 15.0)
				u.check(still < 0.0 and _rec().is_empty(), "KG01 %s seed %d: %s, and nobody comes the evening after" % [way, sd, "wed to who spoke to him in the morning" if at_the_bed else "wed to nobody here"], [still, _rec()])
				return
			await _whole("%s seed %d, the evening after" % [way, sd], true)
			return
		if way == "guided":
			await _hello("%s seed %d" % [way, sd])
			_far()
		await _whole("%s seed %d" % [way, sd], String((v.session.journey["opening"] as Dictionary).get("kind", "")) == "liege")
	else:
		u.check(false, "KG00 %s seed %d: the journey begins" % [way, sd], "")


## STAGED: his past is with somebody of the Chronicle and not with one of the walked town's own: who comes to him in the street then.
func _far(bg: Dictionary = {}) -> void:
	var j: Dictionary = v.session.journey
	(TownLifeLog.of(v.session).slot(v.local_slot)["parts"] as Dictionary).erase(TownKin.PART)
	j["kin"] = "due"
	j.erase("kin_hello")
	j["opening"] = JourneyStart_.resolve_opening_tie(v.session.chronicle, int(v.session.active_settlement_id), int(j["person_id"]), j["background"] if bg.is_empty() else bg)


## The tie only the creator's fifth drive has.
func _compass() -> void:
	await _begin(11, "history_forged")
	_far({"archetype": "nobody", "id": "nobody"})
	await _whole("the compass, seed 11")
	var led: ItemLedger = v.session.m9_world.item_ledger
	u.check(led.list_items(v.local_slot).any(func(it: ItemModel) -> bool: return it.base_id == "kit.compass"), "KG03 the compass is in his pack", "")


const JourneyStart_ := preload("res://scenes/valley/journey_start.gd")


func _refusal() -> void:
	await _begin(11, "culture_kin")
	_far()
	await _wait_for_caller()
	await _hear()
	var p0 := _purse()
	var f0 := _fame()
	var op0 := int(_rec()["op"])
	var said := await _press("refuse")
	await _close()
	var rec := _rec()
	u.check(said != "" and String(rec["state"]) == "refused" and _purse() == p0 and int(rec["op"]) < op0 and _fame() < f0, "KG04 it can be refused", [said, rec, _fame() - f0])
	await _hour(8.0)
	await _hour(17.5)
	await _frames(30)
	var again := await _hear()
	var words := _card_text()
	var ids := LJ.card_ids(v)
	await _press("accept")
	await _close()
	u.check(again and words.contains("still") and ids.has("accept") and String(_rec()["state"]) == "taken", "KG04 the next evening it is remembered, and can be made good", [again, words, ids, _rec()])
	var did := await _reloaded("a word given")
	did = did and await _do_step()
	did = did and await _hear()
	await _press("report")
	await _close()
	u.check(did and String(_rec()["state"]) == "done", "KG05 finished after the load", _rec())

	await _begin(11, "", "guided")
	_far()
	await _hello("somebody of the Chronicle")
	var fh := v.get_node("ValleyFirstHour") as ValleyFirstHour
	var road := ValleyOrientation.of(v).goal_line()
	var with_road := fh.goal()
	await _wait_for_caller()
	await _hear()
	var ids2 := LJ.card_ids(v)
	await _press("accept" if ids2.has("accept") else "later")
	await _close()
	await _frames(10)
	var alone := fh.goal()
	u.check(road != "" and with_road == road, "KG06 the road's goal stays first", [road, with_road])
	u.check(alone == TownKin.goal(v) and alone != "" and alone.length() <= 96, "KG06 a word given has a goal line", [alone, TownKin.goal(v)])

	v.session.journey.erase("kin")
	(TownLifeLog.of(v.session).slot(v.local_slot)["parts"] as Dictionary).erase(TownKin.PART)
	await LJ.press(self, v, &"quick_save")
	await _frames(10)
	await LJ.press(self, v, &"quick_load")
	await _frames(30)
	var old := await _wait_for_caller(17.05, 15.0)
	u.check(old < 0.0 and _rec().is_empty(), "KG07 an older save plays on without it", [old, _rec()])

	v.session.journey["opening"] = {"kind": "heirloom", "partner_id": 0, "partner_name": ""}
	v.session.journey["kin"] = "due"
	var in_s := await _wait_for_caller()
	rec = _rec()
	var spoke := in_s >= 0.0 and await _hear()
	words = _card_text()
	p0 = _purse()
	await _press("pay")
	await _close()
	u.check(spoke and String(rec["key"]) != "" and words.contains(TownKin.full_name(v).get_slice(" ", 0)) and String(_rec()["state"]) == "done" and _purse() < p0,
		"KG09 where the history knows nobody, a townsman of the walked town stands in", [in_s, words, _rec()])

	TownKin.planted_nobody = true
	await _begin(11, "market_craft")
	var none := await _wait_for_caller(17.05, 30.0)
	TownKin.planted_nobody = false
	u.check(none < 0.0, "KG08 planted fault: nobody comes, and it is seen", none)
