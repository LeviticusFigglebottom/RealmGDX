extends SceneTree
## Cloud CT (join A): five old realm-house simulations joined into businesses the player walks into. Their best rules
## are now acts on the business's card (data/themes/fantasy/towns/kinds/<kind>.json, the "from" note in each):
##   Royal Mint        -> money_changer: assay your purse, pass a clipped coin, wager on the trial of the pyx
##   Craft Guilds      -> guildhall:     an apprentice's task, the masterpiece, trade outside the charter
##   Market Auctions   -> market_hall:   bid against a rival, a sealed bid, a forward price on grain
##   Plague Medicine   -> hospital:      theriac or the pedlar's nostrum, smoke the wards, the plague cordon watch
##   Arcane Academy + Universities -> academy: matriculate, the bachelor's examination, the warding circle
##
## Player commands only (docs/cloud/AUDIT1_ORDERS.md rule 1, through town_drive.gd): Title -> New Journey -> Begin
## Journey by the buttons, E through Input.parse_input_event, the run along a line, card buttons pressed. Each joined
## act is pressed and its outcome checked against its own data (the purse by cost and coin, friendship, fame, the bag,
## the buffs, the law deed, the goods), day after day (a bed at the city's inn between) until each kind has shown a
## failing outcome too. Planted faults: an act id removed from the catalogue in memory is caught by the same check that
## finds the joined acts on the card; a purse off by one copper is caught by the effect check.
##
## The towns are the country's own (REALM_REGION=1, seed 5, town_drive's COUNTRY rules), in the houses the settlement
## planner laid: the player does the city's four kinds, then walks to the town that keeps the hospital. Scaffolding, said plainly: the purse is topped up so the acts can be paid for day after day; the
## cordon watch needs a plague, which no player command can start, so the test writes one into TownLife's reading of
## the Chronicle's hour (test_town_crises proves that reading with a real siege and a real fire).
##
## Run: godot --headless --path game --script res://tests/townlife/test_town_joins_a.gd

const LJ := preload("res://tests/life/life_journey.gd")
const TD := preload("res://tests/townlife/town_drive.gd")

const SEED := 5
const MAX_DAYS := 8

## kind -> the joined acts (the crisis-only act is checked under its crisis).
## In the order of a morning's walk: the earliest doors first (the changer opens last, at eight).
const JOINS := {
	"hospital": ["theriac", "nostrum", "fumigate"],
	"market_hall": ["bid_rival", "sealed_bid", "grain_forward"],
	"academy": ["matriculate", "examination", "ward_circle"],
	"guildhall": ["apprentice_task", "masterpiece", "outside_trade"],
	"money_changer": ["assay_purse", "pass_clipped", "pyx_wager"],
}
## kind -> a stock row joined from the same sim (bought once from the Buy page).
const ROWS := {"money_changer": "coin_balance", "guildhall": "task_book", "hospital": "vinegar_sponge", "academy": "lecture_course"}
const CRISIS_ACT := ["hospital", "cordon_watch", "plague"]

var D: RefCounted = null
var checks := 0
var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _card() -> Control:
	return D.v.hud_orchestrator.interaction_card if D.v.hud_orchestrator != null else null


## Clicks the card's button `id` (any number of choices; false when it is not there or not enabled).
func _click(id: String) -> bool:
	var c := _card()
	if c == null or not bool(c.call(&"is_open")):
		return false
	var b := c.call(&"choice_button", id) as Button
	if b == null or b.disabled:
		return false
	b.pressed.emit()
	await D.frames(2)
	return true


func _enabled(id: String) -> bool:
	var c := _card()
	var b := c.call(&"choice_button", id) as Button if c != null and bool(c.call(&"is_open")) else null
	return b != null and not b.disabled


func _snap(v: LivingValley, b: Dictionary) -> Dictionary:
	var s := v.session
	var log := TownLifeLog.of(s)
	return {"money": TownLife.money_of(s, v.local_slot), "friend": int(log.biz(v.local_slot, String(b["bid"])).get("friend", 0)),
		"fame": log.fame(v.local_slot, String(b["sid"])), "bag": log.bag(v.local_slot).duplicate(),
		"buffs": log.buffs_at(v.local_slot, TownLife.now_min(v))}


## Whether the outcome of `act` matches its own data: what went wrong, or "" when everything did what it says.
static func effect_faults(act: Dictionary, before: Dictionary, after: Dictionary, out: Dictionary) -> String:
	var effs: Array = (act.get("effects", []) as Array).duplicate()
	var won: Variant = out.get("won", null)
	if act.get("chance", null) is Dictionary:
		if won == null:
			return "a chance act with no roll"
		effs.append_array((act["chance"] as Dictionary)["win" if won == true else "lose"] as Array)
	var fr := TownCatalog.top().get("friend", {}) as Dictionary
	var lo := int(fr.get("min", -100))
	var hi := int(fr.get("max", 100))
	var money := int(before["money"]) - int(act.get("cost", 0))
	var friend := clampi(int(before["friend"]) + int(fr.get("per_act", 2)), lo, hi)
	var fame := int(before["fame"])
	var bag: Dictionary = (before["bag"] as Dictionary).duplicate()
	var buffs: Array = []
	var deeds: Array = []
	for e: Dictionary in effs:
		var k := String(e.keys()[0])
		match k:
			"coin":  # theme-lint: ok (the effect schema key)
				money += int(e[k])
			"friend":
				friend = clampi(friend + int(e[k]), lo, hi)
			"fame":
				fame = clampi(fame + int(e[k]), -100, 100)
			"keep":
				bag[String(e[k])] = int(bag.get(String(e[k]), 0)) + 1
			"buff":
				buffs.append(String((e[k] as Dictionary)["id"]))
			"law", "good":
				deeds.append(k)
	var why: Array = []
	if not bool(out.get("ok", false)) or String(out.get("text", "")) == "":
		why.append("no outcome or no words")
	if int(after["money"]) != money:
		why.append("purse %d, expected %d" % [int(after["money"]), money])
	if int(after["friend"]) != friend:
		why.append("friendship %d, expected %d" % [int(after["friend"]), friend])
	if int(after["fame"]) != fame:
		why.append("fame %d, expected %d" % [int(after["fame"]), fame])
	for id: String in bag.keys():
		if int((after["bag"] as Dictionary).get(id, 0)) != int(bag[id]):
			why.append("bag %s %d, expected %d" % [id, int((after["bag"] as Dictionary).get(id, 0)), int(bag[id])])
	for id: String in buffs:
		if not (after["buffs"] as Array).has(id):
			why.append("no buff " + id)
	for k: String in deeds:
		var done := false
		for a: Dictionary in (out.get("applied", []) as Array):
			if String(a.get("key", "")) == k and bool(a.get("ok", false)):
				done = true
		if not done:
			why.append("the %s effect did not land" % k)
	return "; ".join(PackedStringArray(why))


## The joined acts of `kid` missing from the card's buttons.
static func missing_on_card(kid: String, ids: PackedStringArray) -> Array:
	var out: Array = []
	for aid: String in (JOINS[kid] as Array):
		if TownModel.act_by_id({"kind": kid}, aid).is_empty() or not Array(ids).has("act:" + aid):
			out.append(aid)
	return out


## The places the player goes, each with an inn: the kinds of JOINS it keeps that no place before it does, the places
## with the most kinds first. [{name, inn, bizs {kind: business}}]
func _legs(tl: TownLife, v: LivingValley) -> Array:
	var towns: Array = tl.towns(v).filter(func(e: Dictionary) -> bool: return bool((e["town"] as Dictionary).get("own_people", false)) and D.kinds_of(e).has("inn"))
	towns.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["businesses"] as Array).size() > (b["businesses"] as Array).size())
	var out: Array = []
	var got: Dictionary = {}
	for e: Dictionary in towns:
		var kinds: Dictionary = D.kinds_of(e)
		var bizs: Dictionary = {}
		for kid: String in JOINS.keys():
			if kinds.has(kid) and not got.has(kid):
				bizs[kid] = kinds[kid]
				got[kid] = true
		if not bizs.is_empty():
			out.append({"name": String((e["town"] as Dictionary)["name"]), "inn": kinds["inn"], "bizs": bizs})
	return out


func _sleep_at_inn(v: LivingValley, inn: Dictionary) -> bool:
	await D.to_dusk()
	var t0 := TownLife.now_min(v)
	await D.go_to(inn)
	await D.press(&"interact")
	await _click("beds")
	var slept := false
	for cid: String in LJ.card_ids(v):
		var r := TownModel.row_of(inn, cid.substr(4)) if cid.begins_with("buy:") else {}
		if (r.get("use", {}) as Dictionary).has("sleep") and await _click(cid):
			slept = true
			break
	await _click("back")
	await _click("leave")
	await D.frames(4)
	return slept and TownLife.now_min(v) > t0 + 60.0      # gone to bed at two in the morning, he still wakes at seven


## Beds at the inn until the next day's morning (a bed taken by day wakes the player in the evening).
func _next_morning(v: LivingValley, inn: Dictionary) -> bool:
	var t0 := TownLife.now_min(v)      # hours slept, not a new day's number: he may go to bed after midnight
	for _i in 4:
		if not await _sleep_at_inn(v, inn):
			return false
		if TownLife.now_min(v) - t0 >= 60.0 and TownLife.hour_of(v) >= 5.5 and TownLife.hour_of(v) < 10.0:
			return true
	return false


## Presses one act on the open card and checks its outcome against its data. Returns the outcome's `won`.
func _do(v: LivingValley, tl: TownLife, b: Dictionary, kid: String, aid: String, tag: String) -> Variant:
	var act: Dictionary = TownModel.act_by_id(b, aid).get("act", {})
	var before := _snap(v, b)
	var pressed := await _click("act:" + aid)
	var out := tl.last_outcome
	var after := _snap(v, b)
	var why := effect_faults(act, before, after, out) if pressed else "the button was not there or not enabled"
	var won: Variant = out.get("won", null)
	_gate(tag, pressed and why == "" and String(out.get("choice", "")) == "act:" + aid,
		"%s: %s %s (%s)" % [kid, aid, "won" if won == true else ("lost" if won == false else "done"), String(out.get("text", "")).left(70)],
		why if why != "" else "purse %d -> %d, friend %d -> %d, fame %d -> %d" % [before["money"], after["money"], before["friend"], after["friend"], before["fame"], after["fame"]])
	if pressed and bool(act.get("once_per_day", false)):
		_gate(tag + "o", not _enabled("act:" + aid), "%s: %s is done for today (its button is greyed)" % [kid, aid])
	return won if pressed else null


func _run() -> void:
	D = TD.new(self, "town_joins_a")
	var j: Dictionary = await D.boot("", SEED, TD.COUNTRY)
	var v: LivingValley = D.v
	_gate("JA0", bool(j.get("ok", false)), "Title -> New Journey -> Begin Journey by the buttons boots the valley", str(j))
	if not bool(j.get("ok", false)):
		await _end()
		return
	var s := v.session
	var slot := v.local_slot
	var seed := int(s.world_seed)
	var tl: TownLife = ValleyLife.of(v).provider("townlife") as TownLife
	s.surfaces.credit_coin(slot, 3000)   # scaffolding: a purse for a week of acts (the purse's arithmetic is what is checked)
	var orient := ValleyOrientation.of(v)
	if orient != null and orient.has_method(&"choose"):
		orient.choose("skip")   # the guided road's offer, set aside by its button
	var legs := _legs(tl, v)
	var bizs: Dictionary = {}
	for leg: Dictionary in legs:
		bizs.merge(leg["bizs"] as Dictionary)
	_gate("JA1", bizs.size() == JOINS.size(), "the country's towns keep all five joined kinds, each town with an inn",
		str(legs.map(func(l: Dictionary) -> String: return "%s: %s" % [l["name"], str((l["bizs"] as Dictionary).keys())])))
	if bizs.size() != JOINS.size():
		await _end()
		return
	# ---- every joined kind's data names where its rules came from
	var from_ok := true
	for kid: String in JOINS.keys():
		from_ok = from_ok and String(TownCatalog.kind(kid).get("from", "")).contains("from the old")
	_gate("JA2", from_ok, "each joined kind names the old rules its acts came from")
	# ---- the first evening: a bed at the city's inn, then the days
	_gate("JA3", await _sleep_at_inn(v, legs[0]["inn"]), "a night at the first town's inn: the player wakes at %.1f h" % TownLife.hour_of(v))
	var lost: Dictionary = {}
	var pressed_once: Dictionary = {}
	var rows_bought: Dictionary = {}
	var planted_done := false
	var met: Dictionary = {}
	for li in legs.size():
		var leg: Dictionary = legs[li]
		var here: Dictionary = leg["bizs"]
		for day in MAX_DAYS:
			# work takes its hours, so a day holds a few acts: the houses with something still to do come first
			var round_a: Array = here.keys()
			var todo := func(k: String) -> int: return (JOINS[k] as Array).filter(func(a: String) -> bool: return not pressed_once.has(k + ":" + a)).size() + int(not lost.has(k))
			round_a.sort_custom(func(x: String, y: String) -> bool: return int(todo.call(x)) > int(todo.call(y)))
			for kid: String in round_a:
				if int(todo.call(kid)) == 0:
					continue
				var b: Dictionary = bizs[kid]
				await D.go_to(b)
				var hrs := TownModel.hours_of(b, tl.crises_at(v, String(b["sid"])), tl.rhythm_at(v, String(b["sid"])))
				if bool(hrs.get("shut", false)):   # the town's rest day: this door stays shut until tomorrow
					print("  day %d: %s is shut for the rest day" % [day, kid])
					continue
				var waited := 0
				var h_w := TownLife.hour_of(v)
				while not tl.is_open_now(v, b) and waited < 60:   # too early: the player idles by the door (no keys)
					await D.frames(120)
					waited += 1
				if waited > 0:
					print("  day %d: waited at the %s from %.2f h to %.2f h" % [day, kid, h_w, TownLife.hour_of(v)])
				if not tl.is_open_now(v, b):
					continue
				var pr := LJ.prompt(v)
				await D.press(&"interact")
				var ids := LJ.card_ids(v)
				if not met.has(kid):
					met[kid] = day
					var miss := missing_on_card(kid, ids)
					_gate("JA4-" + kid, pr.contains(String(b["name"])) and miss.is_empty() and not Array(ids).has("act:" + String(CRISIS_ACT[1])),
						"%s: at the door the HUD names %s; E opens its card with the joined acts" % [kid, String(b["name"])], "missing %s; prompt '%s'" % [str(miss), pr])
					# a stock row joined from the same rules, bought from the Buy page
					if ROWS.has(kid) and await _click("buy"):
						var rid := String(ROWS[kid])
						var row := TownModel.row_of(b, rid)
						var before := _snap(v, b)
						var got := await _click("buy:" + rid)
						var after := _snap(v, b)
						var use: Dictionary = row.get("use", {})
						var landed := (use.has("keep") and int((after["bag"] as Dictionary).get(String(use["keep"]), 0)) == int((before["bag"] as Dictionary).get(String(use["keep"]), 0)) + 1) \
							or (use.has("buff") and (after["buffs"] as Array).has(String((use["buff"] as Dictionary)["id"])))
						rows_bought[kid] = got and landed and int(after["money"]) < int(before["money"])
						_gate("JA5-" + kid, bool(rows_bought[kid]), "%s: bought %s; it lands in the bag or as a buff, paid from the purse" % [kid, String(row.get("words", rid))],
							"%d -> %d" % [before["money"], after["money"]])
						await _click("back")
					# planted: one joined act removed from the catalogue in memory: the card no longer offers it and the check
					# that passed above reports it missing
					if kid == "money_changer" and not planted_done:
						var acts: Array = TownCatalog.kind(kid)["acts"]
						var idx := -1
						for i in acts.size():
							if String((acts[i] as Dictionary)["id"]) == "assay_purse":
								idx = i
						var removed: Dictionary = acts[idx] if idx >= 0 else {}
						if idx >= 0:
							acts.remove_at(idx)
						await _click("leave")
						await D.press(&"interact")
						var miss2 := missing_on_card(kid, LJ.card_ids(v))
						if idx >= 0:
							acts.insert(idx, removed)
						await _click("leave")
						await D.press(&"interact")
						_gate("JA6", idx >= 0 and miss2 == ["assay_purse"] and missing_on_card(kid, LJ.card_ids(v)).is_empty(),
							"planted: with assay_purse taken out of the data, the card lacks it and the check names it; put back, it is there", str(miss2))
						# planted: a purse off by one copper is caught by the effect check
						var a0: Dictionary = TownModel.act_by_id(b, "rate_talk").get("act", {})
						var snap := _snap(v, b)
						var fake_after := snap.duplicate(true)
						fake_after["money"] = int(snap["money"]) - 1
						fake_after["friend"] = int(snap["friend"]) + 3
						var fake_out := {"ok": true, "text": "words", "won": null, "applied": []}
						_gate("JA7", effect_faults(a0, snap, fake_after, fake_out).contains("purse"), "planted: a purse one copper short of what the act says is caught")
						planted_done = true
				var acts_a: Array = (JOINS[kid] as Array).duplicate()
				acts_a.sort_custom(func(x: String, y: String) -> bool: return int(pressed_once.has(kid + ":" + x)) < int(pressed_once.has(kid + ":" + y)))
				for aid: String in acts_a:
					if not _enabled("act:" + aid):
						continue
					var won: Variant = await _do(v, tl, b, kid, aid, "JA8-%s-%s-%d-d%d" % [kid, aid, li, day])
					pressed_once[kid + ":" + aid] = true
					if won == false:
						lost[kid] = "%s on day %d" % [aid, day]
				await _click("leave")
			var all_lost := true
			for kid: String in here.keys():
				all_lost = all_lost and lost.has(kid)
				for aid: String in (JOINS[kid] as Array):
					all_lost = all_lost and pressed_once.has(kid + ":" + aid)
			if all_lost:
				break
			_gate("JA9-%d-d%d" % [li, day], await _next_morning(v, leg["inn"]), "to bed at the inn until the next morning (day %d): wakes at %.1f h" % [day, TownLife.hour_of(v)])
	var every := true
	for kid: String in JOINS.keys():
		for aid: String in (JOINS[kid] as Array):
			every = every and pressed_once.has(kid + ":" + aid)
	_gate("JA10", every, "every joined act was pressed on its card at least once", str(pressed_once.keys()))
	for kid: String in JOINS.keys():
		_gate("JA11-" + kid, lost.has(kid), "%s: a joined act failed at least once, with its losing effects (%s)" % [kid, String(lost.get(kid, "none"))])
	# ---- the plague comes: the hospital offers the watch on the cordon, and the keeper says so
	var hosp: Dictionary = bizs["hospital"]
	await D.to_dusk()                     # a night's watch: on offer from dusk
	await D.go_to(hosp)
	tl.crises_at(v, String(hosp["sid"]))
	tl._crises[String(hosp["sid"])] = [String(CRISIS_ACT[2])]   # scaffolding (see above): this hour's reading says plague
	await D.press(&"interact")
	var body := String(tl.last_card.get("body", ""))
	var line := String(((TownCatalog.kind("hospital")["words"] as Dictionary)["crisis"] as Dictionary)["plague"])
	_gate("JA12", Array(LJ.card_ids(v)).has("act:cordon_watch") and body.contains(line.left(30)), "under the plague the hospital offers the cordon watch and the matron says why", body.left(90))
	await _do(v, tl, hosp, "hospital", "cordon_watch", "JA13")
	await _click("leave")
	tl._crises.clear()
	await D.go_to(hosp)
	await D.press(&"interact")
	_gate("JA14", not Array(LJ.card_ids(v)).has("act:cordon_watch"), "the plague over, the cordon watch is no longer offered")
	await _click("leave")
	await _end()


func _end() -> void:
	await D.finish()
	print("TOWN JOINS A: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
