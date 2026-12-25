extends SceneTree
## Cloud CT joins B: five old realm-house sims joined into businesses a player walks into (docs/cloud/ct/TOWN_LIFE.md,
## each kind's "from" note). The library takes the Library Press's printing run, illuminated copy and secret press;
## the theatre the Travelling Troupes' audition, lampoon and open-air yard; the arena the Grand Tournament's and the
## Festival Tourneys' tilt (helm or shield), melee ransom and ballad; the bathhouse the Thermal Bathhouse's rooms in
## order, the skipped warm room and the boiler; the brewery the Culinary Brewing sim's own cask, aged cask and feast.
##
## From New Journey with player commands only: the wizard by its buttons, E through Input.parse_input_event, every
## card choice a button press. For each kind: walk to the door, read the prompt, press E, press each joined act's
## button and check what it did (purse, bag, fame, friendship, buff, debt, the law's book, the words on the card),
## won or lost; at least one lost outcome per kind. When a kind has not yet seen a loss, the player picks which act to
## try next from the seeded odds (TownModel.resolve, read only); the press is still the button.
## Planted faults it catches: a paid act pressed with an empty purse, and a once-a-day act pressed twice, are both
## refused with the purse and the act count unchanged.
##
## The city is the country's own (REALM_REGION=1, seed 5, town_drive's COUNTRY rules), whose houses the settlement
## planner laid. Scaffolding, said plainly: the purse gets 600 copper so the acts can be paid for (the purse is not
## what is tested, and it is emptied and refilled the same way for the planted fault).
##
## Run: godot --headless --path game --script res://tests/townlife/test_town_joins_b.gd

const LJ := preload("res://tests/life/life_journey.gd")
const TD := preload("res://tests/townlife/town_drive.gd")

const SEED := 5
const KINDS: Array[String] = ["inn", "arena", "theatre", "bathhouse", "brewery", "library"]
const JOINED := {
	"library": ["print_run", "bind_manuscript", "underground_press"],
	"theatre": ["audition", "lampoon", "open_yard"],
	"arena": ["tilt_helm", "tilt_shield", "bohurt", "ballad"],
	"bathhouse": ["full_round", "skip_warm", "stoke"],
	"brewery": ["brew_cask", "lay_down", "feast_pour"],
}
const SOURCES := {
	"library": ["library_press_sim"],
	"theatre": ["travelling_troupe_sim"],
	"arena": ["grand_tournament_sim", "festival_tourney_sim"],
	"bathhouse": ["thermal_bathhouse_sim"],
	"brewery": ["culinary_brewing_sim"],
}

var D: RefCounted = null
var v: LivingValley = null
var tl: TownLife = null
var sid := ""   # the city's
var checks := 0
var fails := 0
var done_acts: Dictionary = {}   # kind -> {act id: true}
var wins: Dictionary = {}        # kind -> n
var loses: Dictionary = {}       # kind -> n
var planted_short := false


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


## A click on the card's choice `id` (any number of choices: the card's own lookup, then the button's pressed signal).
func _click(id: String) -> bool:
	var card: Control = v.hud_orchestrator.interaction_card if v.hud_orchestrator != null else null
	if card == null or not bool(card.call(&"is_open")):
		return false
	var b: Button = card.call(&"choice_button", id) as Button
	if b == null or b.disabled:
		return false
	b.pressed.emit()
	await D.frames(3)
	return true


func _enabled(id: String) -> bool:
	var card: Control = v.hud_orchestrator.interaction_card if v.hud_orchestrator != null else null
	if card == null or not bool(card.call(&"is_open")):
		return false
	var b: Button = card.call(&"choice_button", id) as Button
	return b != null and not b.disabled


func _money() -> int:
	return TownLife.money_of(v.session, v.local_slot)


func _snap(b: Dictionary) -> Dictionary:
	var log := TownLifeLog.of(v.session)
	var st := tl.state_of(v, b)
	return {"money": _money(), "bag": log.bag(v.local_slot).duplicate(), "fame": log.fame(v.local_slot, sid),
		"friend": int(st.get("friend", 0)), "debt": int(st.get("debt", 0)), "serial": int(st.get("serial", 0))}


func _busy() -> float:
	return 1.0 if int(TownLife.hour_of(v)) in [11, 12, 13, 17, 18] else 0.0


## Would `act` win if pressed now? (the seeded roll the card will make; read only)
func _predict(b: Dictionary, act: Dictionary) -> bool:
	var st := tl.state_of(v, b)
	var r := TownModel.resolve(b, act, {"seed": int(v.session.world_seed), "slot": v.local_slot, "serial": int(st.get("serial", 0)),
		"friend": int(st.get("friend", 0)), "busy": _busy()})
	return r.get("won") == true


## Checks one pressed act against its outcome: the effects of the branch it took, each one seen in the world.
func _verify(b: Dictionary, act: Dictionary, out: Dictionary, before: Dictionary, after: Dictionary) -> Array:
	var why: Array = []
	var won: Variant = out.get("won", null)
	if not (won is bool):
		return [false, "no roll"]
	var c: Dictionary = act["chance"]
	var expect: Array = []
	if int(act.get("cost", 0)) > 0:
		expect.append({"coin": -int(act["cost"])})  # theme-lint: ok (the effect schema key)
	expect.append_array(c["win"] if won else c["lose"])
	var applied: Array = out.get("applied", []) as Array
	if applied.size() != expect.size():
		why.append("applied %d effects, the branch has %d" % [applied.size(), expect.size()])
	var coin := 0
	var fame := 0
	var friend := 0
	var debt := 0
	var keeps: Dictionary = {}
	for i in mini(applied.size(), expect.size()):
		var a: Dictionary = applied[i]
		var e: Dictionary = expect[i]
		var k := String(a["key"])
		if not e.has(k):
			why.append("effect %d is %s, the branch says %s" % [i, k, str(e.keys())])
			continue
		match k:
			"coin":  # theme-lint: ok (the effect schema key)
				coin += int(a["value"])
			"fame":
				fame += int(a["value"])
			"friend":
				friend += int(a["value"])
			"debt":
				debt += int(a["value"])
			"keep":
				keeps[String(a["value"])] = int(keeps.get(String(a["value"]), 0)) + 1
			"buff":
				var bid := String((a["value"] as Dictionary).get("id", ""))
				if not (bid in TownLifeLog.of(v.session).buffs_at(v.local_slot, TownLife.now_min(v))):
					why.append("buff %s not on" % bid)
			"law", "tire", "drink", "heal":
				if not bool(a.get("ok", false)):
					why.append("%s did not take" % k)
	if int(after["money"]) - int(before["money"]) != coin:
		why.append("purse moved %d, effects say %d" % [int(after["money"]) - int(before["money"]), coin])
	if int(after["fame"]) - int(before["fame"]) != fame:
		why.append("fame moved %d, effects say %d" % [int(after["fame"]) - int(before["fame"]), fame])
	var fr := TownCatalog.top().get("friend", {}) as Dictionary
	# the custom (per_act) first, then the act's own friendship effects (TownLife.do_act's order)
	var want_f := clampi(clampi(int(before["friend"]) + int(fr.get("per_act", 2)), int(fr.get("min", -100)), int(fr.get("max", 100))) + friend,
		int(fr.get("min", -100)), int(fr.get("max", 100)))
	if int(after["friend"]) != want_f:
		why.append("friendship %d, expected %d" % [int(after["friend"]), want_f])
	if int(after["debt"]) - int(before["debt"]) != debt:
		why.append("debt moved %d, effects say %d" % [int(after["debt"]) - int(before["debt"]), debt])
	for id: String in keeps.keys():
		var got := int((after["bag"] as Dictionary).get(id, 0)) - int((before["bag"] as Dictionary).get(id, 0))
		if got != int(keeps[id]):
			why.append("bag %s +%d, expected +%d" % [id, got, int(keeps[id])])
	if int(after["serial"]) != int(before["serial"]) + 1:
		why.append("act count did not move")
	var words := String(c.get("win_text" if won else "lose_text", ""))
	if not String(tl.last_card.get("body", "")).contains(words.left(30)):
		why.append("the card does not say what happened")
	var sum := "%s; purse %+d, fame %+d, friend %d->%d%s%s" % ["won" if won else "lost", coin, fame, int(before["friend"]), int(after["friend"]),
		(", debt %+d" % debt) if debt != 0 else "", (", bag " + str(keeps)) if not keeps.is_empty() else ""]
	return [why.is_empty(), sum + ("  " + "; ".join(PackedStringArray(why)) if not why.is_empty() else "")]


func _complete(kind: String) -> bool:
	return (done_acts.get(kind, {}) as Dictionary).size() == (JOINED[kind] as Array).size() and int(loses.get(kind, 0)) > 0


## At `b`'s door: E, then each joined act still to do (or, once all are done, again until one is lost), then leave.
func _visit(b: Dictionary) -> void:
	var kind := String(b["kind"])
	await D.go_to(b)
	var pr := LJ.prompt(v)
	_gate("JB-%s-door" % kind, pr.contains(String(b["name"])), "at the %s's door the HUD names it at %.1f h" % [kind, TownLife.hour_of(v)], pr)
	await D.press(&"interact")
	var title_ok := String(tl.last_card.get("title", "")).contains(String(b["name"])) and LJ.card_ids(v).size() > 0
	_gate("JB-%s-card" % kind, title_ok, "E opens %s's card" % String(b["name"]), String(tl.last_card.get("title", "")))
	if not title_ok:
		return
	# ---- planted fault 1 (first kind visited): an empty purse cannot pay for a paid act
	if not planted_short:
		planted_short = true
		var keep := _money()
		v.session.surfaces.credit_coin(v.local_slot, -keep)   # scaffolding: the purse emptied
		await _click("leave")
		await D.press(&"interact")
		var refused := true
		var paid := 0
		var before := _snap(b)
		for aid: String in (JOINED[kind] as Array):
			var a: Dictionary = TownModel.act_by_id(b, aid)["act"]
			if int(a.get("cost", 0)) > 0:
				paid += 1
				var en := _enabled("act:" + aid)
				var cl: bool = await _click("act:" + aid)
				if en or cl:
					refused = false
		var after := _snap(b)
		_gate("JB-planted-short", paid > 0 and refused and _money() == 0 and int(after["serial"]) == int(before["serial"]),
			"planted: with an empty purse the %s's %d paid acts are refused, nothing paid, nothing done" % [kind, paid])
		v.session.surfaces.credit_coin(v.local_slot, keep)
		await _click("leave")
		await D.press(&"interact")
	var pending: Array = []
	for aid: String in (JOINED[kind] as Array):
		if not (done_acts.get(kind, {}) as Dictionary).has(aid) or int(loses.get(kind, 0)) == 0:
			pending.append(aid)
	var last_id := ""
	while not pending.is_empty():
		var pick := String(pending[0])
		if int(loses.get(kind, 0)) == 0:   # still no loss seen here: try first the act the odds say will lose now
			for aid: String in pending:
				if not _predict(b, TownModel.act_by_id(b, aid)["act"]):
					pick = aid
					break
		pending.erase(pick)
		var act: Dictionary = TownModel.act_by_id(b, pick)["act"]
		if not _enabled("act:" + pick):
			print("  note: %s %s not offered now" % [kind, pick])
			continue
		var before := _snap(b)
		var clicked: bool = await _click("act:" + pick)
		var out := tl.last_outcome
		var after := _snap(b)
		if not clicked or String(out.get("choice", "")) != "act:" + pick:
			_gate("JB-%s-%s" % [kind, pick], false, "%s: the button %s did nothing" % [kind, pick])
			continue
		var res := _verify(b, act, out, before, after)
		_gate("JB-%s-%s" % [kind, pick], bool(res[0]), "%s: %s" % [kind, String(act.get("label", pick))], String(res[1]))
		if not done_acts.has(kind):
			done_acts[kind] = {}
		(done_acts[kind] as Dictionary)[pick] = true
		if out.get("won") == true:
			wins[kind] = int(wins.get(kind, 0)) + 1
		else:
			loses[kind] = int(loses.get(kind, 0)) + 1
		last_id = pick
	# ---- planted fault 2: the act just done, pressed again the same day, is refused
	if last_id != "":
		var before2 := _snap(b)
		var again: bool = await _click("act:" + last_id)
		var after2 := _snap(b)
		_gate("JB-%s-twice" % kind, not again and int(after2["money"]) == int(before2["money"]) and int(after2["serial"]) == int(before2["serial"]),
			"planted: %s pressed twice in a day at the %s is refused, purse and act count unchanged" % [last_id, kind])
	await _click("leave")


## A night at the city's inn: buy its bed (the one rest) and wake at first light.
func _sleep_at(inn: Dictionary) -> bool:
	await D.to_dusk()
	await D.go_to(inn)
	await D.press(&"interact")
	var slept := false
	var opened: bool = await _click("beds")
	if opened:
		for cid: String in LJ.card_ids(v):
			var r := TownModel.row_of(inn, cid.substr(4)) if cid.begins_with("buy:") else {}
			if (r.get("use", {}) as Dictionary).has("sleep"):
				slept = await _click(cid)
				break
		await _click("back")
	await _click("leave")
	return slept


func _run() -> void:
	D = TD.new(self, "town_joins_b")
	var j: Dictionary = await D.boot("", SEED, TD.COUNTRY)
	v = D.v
	_gate("JB0", bool(j.get("ok", false)), "Title -> New Journey -> Begin Journey by the buttons boots the valley", str(j))
	if not bool(j.get("ok", false)):
		await _end()
		return
	var s := v.session
	tl = ValleyLife.of(v).provider("townlife") as TownLife
	s.surfaces.credit_coin(v.local_slot, 600)   # scaffolding: a purse to pay for the acts
	var orient := ValleyOrientation.of(v)
	if orient != null and orient.has_method(&"choose"):
		orient.choose("skip")   # the guided road's offer, set aside by its button
	var entry: Dictionary = D.biggest_town(tl, KINDS)
	sid = String((entry.get("town", {}) as Dictionary).get("sid", ""))
	var all_biz: Dictionary = D.kinds_of(entry)
	var biz: Dictionary = {}
	for k: String in KINDS:
		if all_biz.has(k):
			biz[k] = all_biz[k]
	_gate("JB1", biz.size() == KINDS.size(), "a city of the country keeps an inn and the five joined kinds", str(biz.keys()))
	# ---- the data: each kind names the sim its rules came from, and has its joined acts with a win and a loss
	var data_ok := true
	var data_why: Array = []
	for kind: String in JOINED.keys():
		var k := TownCatalog.kind(kind)
		for src: String in (SOURCES[kind] as Array):
			if not String(k.get("from", "")).contains(src):
				data_ok = false
				data_why.append("%s from lacks %s" % [kind, src])
		for aid: String in (JOINED[kind] as Array):
			var e := TownModel.act_by_id({"kind": kind}, aid)
			var a: Dictionary = e.get("act", {})
			if a.is_empty() or not (a.get("chance", null) is Dictionary) or ((a["chance"] as Dictionary)["lose"] as Array).is_empty():
				data_ok = false
				data_why.append("%s %s" % [kind, aid])
	_gate("JB2", data_ok, "each joined kind names its sim (\"from\") and its joined acts can win or lose", str(data_why))
	if biz.size() != KINDS.size():
		await _end()
		return
	var inn: Dictionary = biz["inn"]
	for day in 10:         # work takes its hours: a day holds a few acts
		var all_done := true
		for kind: String in JOINED.keys():
			if not _complete(kind):
				all_done = false
		if all_done:
			break
		if day > 0:
			var to_bed := TownLife.now_min(v)      # hours, not a new day's number: he may go to bed after midnight
			var slept := false
			for _bed in 4:   # a bed taken by day wakes the player in the evening: to bed again until it is morning
				slept = await _sleep_at(inn)
				if not slept or (TownLife.now_min(v) - to_bed >= 60.0 and TownLife.hour_of(v) >= 5.5 and TownLife.hour_of(v) < 10.0):
					break
			_gate("JB-night%d" % day, slept and TownLife.hour_of(v) >= 5.5 and TownLife.hour_of(v) < 10.0,
				"a night at the inn: the player wakes at %.1f h" % TownLife.hour_of(v))
		# by the clock: the doors open now, then the player idles in the square (no keys) for the rest, up to a cap
		for _wait in 40:
			var left := false
			for kind: String in ["bathhouse", "brewery", "library", "arena", "theatre"]:
				var b: Dictionary = biz[kind]
				if _complete(kind):
					continue
				if tl.is_open_now(v, b):
					await _visit(b)
				if not _complete(kind):
					left = true
			if not left:
				break
			var any_open_later := false
			for kind: String in JOINED.keys():
				if not _complete(kind):
					var h := TownModel.hours_of(biz[kind])
					if TownLife.hour_of(v) < float(h.get("open", 0)) and float(h.get("open", 0)) < 21.0:
						any_open_later = true
			if not any_open_later:
				break
			await D.frames(600)
	var report: Array = []
	for kind: String in JOINED.keys():
		report.append("%s %d/%d acts, won %d lost %d" % [kind, (done_acts.get(kind, {}) as Dictionary).size(), (JOINED[kind] as Array).size(),
			int(wins.get(kind, 0)), int(loses.get(kind, 0))])
		_gate("JB-%s" % kind, _complete(kind), "the %s: every joined act pressed and checked, and at least one lost" % kind, report[-1])
	await _end()


func _end() -> void:
	await D.finish()
	print("TOWN JOINS B: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
