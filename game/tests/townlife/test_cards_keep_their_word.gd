extends SceneTree
## Cloud CT, spec order S12 (docs/cloud/qa/ROWS_2.md Row 11): eight cards said that something happened, and nothing did.
## From New Journey, by player commands only (walk, face, interact, a card's button): before and after each press the
## clock, the skills, the purse and the pack are written down, and what the card promised is looked for in them.
##   CK1  the pell: parry, answer and drill take twenty minutes each and teach the arm in hand (or the button says the
##        post has no more to teach it)
##   CK2  the guild's practice lock: a pin, a false pin and the trap take their minutes and teach roguery, once a day
##        each; the second pin that day takes its minutes, teaches nothing, and its button says so
##   CK3  the stables' ring: half an hour, and riding, once a day
##   CK4  an inn's kitchen: an hour, for its coppers, once a day
##   CK5  the drill-master unlearns an edge: his price and a day of drill on the clock; then he has no more of the day
##   CK6  Orchard End: a buyer the town will refuse finds the button shut, with the town's reason on it
##   CK7  the muster: read once and pressed one after the other, whoever each button named is who joins, for its price
##   CK8  the bridge-warden can be asked why, and answers with the Chronicle's reasons
##   CK9  the slot's day taken is in its save section, and only its own
## Each check is one function over two records; "planted" feeds it the record QA found (nothing changed), and it must fail.
## Run: godot --headless --path game --script res://tests/townlife/test_cards_keep_their_word.gd

const TD := preload("res://tests/townlife/town_drive.gd")
const Words := preload("res://ui/kit/screen_words.gd")

var D: RefCounted = null
var v: LivingValley = null
var tl: TownLife = null
var slot := 0
var checks := 0
var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


# ------------------------------------------------------------------ what a press changed

## The four things QA compared: {t minute, cp, xp {skill: xp}, pack {what: count}}.
func _snap() -> Dictionary:
	var xp := {}
	var b := SkillBook.of(v.session)
	for id: String in b.skill_order:
		xp[id] = b.xp(slot, id)
	var pack := {}
	var led: ItemLedger = v.session.progression.property_deeds.item_ledger
	if led != null and led.is_slot_active(slot):
		for r: Dictionary in led.goods_rows(slot):
			pack[String(r["id"])] = int(pack.get(String(r["id"]), 0)) + int(r["count"])
	return {"t": ValleyOrientation.visible_minute(v), "cp": TownLife.money_of(v.session, slot), "xp": xp, "pack": pack}


static func _minutes(a: Dictionary, b: Dictionary) -> int:
	return int(b["t"]) - int(a["t"])


## What his own feet teach on the way (a fresh corner of the map, a few strides) is no card's doing.
const WALKING := ["scouting", "athletics"]

## The skills that rose between two records: {skill: by}.
static func _rose(a: Dictionary, b: Dictionary) -> Dictionary:
	var out := {}
	for k: String in (b["xp"] as Dictionary):
		var d := float(b["xp"][k]) - float((a["xp"] as Dictionary).get(k, 0.0))
		if absf(d) > 0.0001 and not WALKING.has(k):
			out[k] = snappedf(d, 0.01)
	return out


## Whether the press took `minutes` (two either way) and taught `skill` ("" for: taught nothing).
static func _kept(a: Dictionary, b: Dictionary, minutes: int, skill: String) -> bool:
	var rose := _rose(a, b)
	var taught: bool = rose.is_empty() if skill == "" else (rose.size() == 1 and float(rose.get(skill, 0.0)) > 0.0 and float(rose[skill]) < 60.0)
	return absi(_minutes(a, b) - minutes) <= 2 and taught


static func _said(a: Dictionary, b: Dictionary) -> String:
	return "%d min, purse %d -> %d, skills %s, pack %s" % [_minutes(a, b), int(a["cp"]), int(b["cp"]), str(_rose(a, b)),
		"as it was" if str(a["pack"]) == str(b["pack"]) else "%s -> %s" % [str(a["pack"]), str(b["pack"])]]


## The open card's button: {there, on, text, hint}.
func _button(id: String) -> Dictionary:
	var c: Control = v.hud_orchestrator.interaction_card if v.hud_orchestrator != null else null
	if c == null or not bool(c.call(&"is_open")):
		return {"there": false, "on": false, "text": "", "hint": ""}
	var b: Button = c.call(&"choice_button", id) as Button
	var row := {}
	for r_v: Variant in ((c.get(&"_spec") as Dictionary).get("choices", []) as Array if c.get(&"_spec") is Dictionary else []):
		if String((r_v as Dictionary)["id"]) == id:
			row = r_v
	return {"there": b != null, "on": b != null and not b.disabled, "text": String(row.get("text", "")), "hint": String(row.get("hint", ""))}


func _press(id: String) -> Array:
	var a := _snap()
	var went: bool = await D.click(id)
	await D.frames(6)
	return [went, a, _snap()]


func _open_at(at: Vector3, want_id: String) -> bool:
	for i in 8:
		var turn := Vector3(0, 0, 1.2).rotated(Vector3.UP, i * TAU / 8.0)
		await D.run_to(at + turn, at)
		await D.press(&"interact")
		await D.frames(4)
		if D.card_ids().has(want_id):
			return true
		if not D.card_ids().is_empty():
			await D.press(&"menu_back")
		await D.frames(20)
	print("  no card with '%s' at %s: prompt '%s', card %s" % [want_id, str(at), D.prompt(), str(D.card_ids())])
	return false


func _shut() -> void:
	if not await D.click("leave"):
		await D.press(&"menu_back")
	await D.frames(4)


# ------------------------------------------------------------------ the eight

func _run() -> void:
	D = TD.new(self, "cards_word")
	var j: Dictionary = await D.boot("sandbox")      # his own way from the first (the first hour of the shown round holds systems back)
	v = D.v
	_gate("CK0", bool(j.get("ok", false)), "Title -> New Journey -> Begin Journey by the buttons boots the valley", str(j))
	if bool(j.get("ok", false)):
		tl = ValleyLife.of(v).provider("townlife") as TownLife
		slot = v.local_slot
		await D.frames(30)
		await _orchard()
		await _pell()
		await _lock()
		await _ring()
		await _kitchen()
		await _unlearn()      # before the muster: a day of drill passes a dawn, and a band is paid at dawn
		await _muster()
		await _warden()
		_saved()
	await D.finish()
	print("CARDS KEEP THEIR WORD: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _pell() -> void:
	var at: Vector3 = ValleyGroundedProps.use_point_of(v, "sparring_ring")
	var opened := await _open_at(at, "perfect_parry")
	for act: String in ["perfect_parry", "riposte_strike", "directional_drill"]:
		var but := _button(act)
		var r := await _press(act)
		var rose := _rose(r[1], r[2])
		var spent := String(but["hint"]).contains(Words.w("screen.practice.post_spent"))
		var fam := "" if spent else String(rose.keys()[0]) if rose.size() == 1 else "?"
		_gate("CK1 " + act, opened and bool(r[0]) and _kept(r[1], r[2], 20, fam) and (fam == "" or WeaponSkills.CANONICAL_FAMILIES.has(fam)),
			"twenty minutes at the post, and the arm learns by them (or its button says it cannot)", "'%s'; %s" % [but["hint"], _said(r[1], r[2])])
		_gate("CK1p " + act, not _kept(r[1], r[1], 20, fam), "planted: the record QA found (nothing changed) fails the check")
	await _shut()


func _lock() -> void:
	var opened := await _open_at(ValleyGroundedProps.use_point_of(v, "guild_strongbox"), "pick_wardlock_pin")
	for row: Array in [["pick_wardlock_pin", 10], ["test_spool_tension", 10], ["disarm_crossbow_trap", 20]]:
		var r := await _press(String(row[0]))
		_gate("CK2 " + String(row[0]), opened and bool(r[0]) and _kept(r[1], r[2], int(row[1]), "roguery"), "it takes its %d minutes and teaches the fingers" % int(row[1]), _said(r[1], r[2]))
		_gate("CK2p " + String(row[0]), not _kept(r[1], r[1], int(row[1]), "roguery"), "planted: nothing changed fails the check")
	var but := _button("pick_wardlock_pin")
	var again := await _press("pick_wardlock_pin")
	_gate("CK2 again", bool(again[0]) and _kept(again[1], again[2], 10, "") and String(but["hint"]).contains(Words.w("screen.practice.day_spent")),
		"a second pin the same day takes its minutes, teaches nothing more, and its button said so", "'%s'; %s" % [but["hint"], _said(again[1], again[2])])
	ValleySkillLessons.planted_off = true
	var farm := await _press("pick_wardlock_pin")
	ValleySkillLessons.planted_off = false
	_gate("CK2 farm", bool(farm[0]) and _kept(farm[1], farm[2], 10, "roguery") and not _kept(farm[1], farm[2], 10, ""), "planted: with the day's bound off the pin teaches again, and the check sees it", _said(farm[1], farm[2]))
	await _shut()


func _ring() -> void:
	var opened := await _open_at(v.world.smithy_pos, "test_charge_gait")
	var r := await _press("test_charge_gait")
	_gate("CK3", opened and bool(r[0]) and _kept(r[1], r[2], 30, "riding"), "a turn at the ring takes half an hour and teaches the saddle", _said(r[1], r[2]))
	_gate("CK3p", not _kept(r[1], r[1], 30, "riding"), "planted: nothing changed fails the check")
	var again := await _press("test_charge_gait")
	_gate("CK3 again", bool(again[0]) and _kept(again[1], again[2], 30, ""), "a second turn that day is for the joy of it", _said(again[1], again[2]))
	await _shut()


## The first inn of the valley whose kitchen takes a hand for its supper.
func _kitchen() -> void:
	var inn := {}
	for b: Dictionary in tl.businesses(v):
		if String(b["sid"]) == TownLife.VALLEY_SID and not TownModel.act_by_id(b, "wash_pots").is_empty():
			inn = b
			break
	var opened := false
	for _i in 6:
		if inn.is_empty() or opened:
			break
		await D.go_to(inn)
		await D.press(&"interact")
		await D.frames(2)
		opened = D.card_ids().has("act:wash_pots")
		if not opened:
			await _shut()
			await D.frames(30)
	var r := await _press("act:wash_pots")
	var paid := func(a: Dictionary, b: Dictionary) -> bool: return absi(_minutes(a, b) - 60) <= 2 and int(b["cp"]) - int(a["cp"]) == 4
	_gate("CK4", opened and bool(r[0]) and paid.call(r[1], r[2]) and not bool(_button("act:wash_pots")["on"]), "%s: an hour in the kitchen takes an hour, pays four coppers, once a day" % String(inn.get("name", "?")), _said(r[1], r[2]))
	var free_coin: Dictionary = (r[1] as Dictionary).merged({"cp": int(r[1]["cp"]) + 4}, true)
	_gate("CK4p", not paid.call(r[1], free_coin), "planted: four coppers in no time fails the check")
	await _shut()


func _orchard() -> void:
	var homes := ValleyHomes.of(v.session)
	var h: Dictionary = homes.house("cottage_back_se")
	var opened := await _open_at(ValleyHomesLife.door_point(h), "home_buy")
	v.session.surfaces.credit_coin(slot, 400)      # HARNESS: the price in hand, so the standing alone refuses
	if v.session.purse != null:
		v.session.purse.reconcile(slot)
	await _shut()
	opened = await _open_at(ValleyHomesLife.door_point(h), "home_buy") and opened
	var but := _button("home_buy")
	var need := homes.min_standing_of(int(h["bid"]))
	var have := homes.standing_of(slot)
	# The house's own word on it, asked for past the button: the button must have said the same.
	var res := homes.buy(slot, int(h["bid"]))
	var honest := func(b: Dictionary) -> bool: return bool(b["there"]) and bool(b["on"]) == bool(res["ok"]) and (bool(res["ok"]) or String(b["hint"]) == String(res["text"]))
	_gate("CK6", opened and have < need and not bool(res["ok"]) and honest.call(but), "the town asks a standing of %d, his is %d: the button is shut and says so" % [need, have], str(but))
	_gate("CK6p", not honest.call({"there": true, "on": true, "hint": but["hint"]}), "planted: a lit button that refuses fails the check")
	v.session.surfaces.credit_coin(slot, 40 - homes.purse_of(slot))      # HARNESS: a light purse, for the next door and the drill-master
	if v.session.purse != null:
		v.session.purse.reconcile(slot)
	await _shut()
	var east: Dictionary = homes.house("cottage_e")
	var o2 := await _open_at(ValleyHomesLife.door_point(east), "home_buy")
	var poor := _button("home_buy")
	var r2 := homes.buy(slot, int(east["bid"]))
	_gate("CK6b", o2 and not bool(r2["ok"]) and not bool(poor["on"]) and String(poor["hint"]) == String(r2["text"]), "a purse too light finds the other house's button shut, with that reason", "purse %d; %s; the sale itself: %s" % [homes.purse_of(slot), str(poor), String(r2["text"])])
	await _shut()


## As QA played it: the card is read once, and every man on it is hired by what was read.
func _muster() -> void:
	v.session.surfaces.credit_coin(slot, 200)      # HARNESS: the price of two men in hand
	v.session.purse.reconcile(slot)
	var wb := v.get_node_or_null(ValleyWarBand.NODE_NAME) as ValleyWarBand
	var kinds: Array = WarBandData.retainer_kinds()
	var opened := await _open_at(wb._yard_pos(), "hire:" + String((kinds[0] as Dictionary)["id"]))
	var read := {}
	for k: Dictionary in kinds:
		read[String(k["id"])] = String(_button("hire:" + String(k["id"]))["text"])
	print("  the muster offers: %s" % str(read.values()))
	var band := wb.band()
	var same := func(text: String, who: String) -> bool: return who != "" and text.contains(who)
	for k: Dictionary in kinds:
		var id := String(k["id"])
		var before := band.living(slot).size()
		var r := await _press("hire:" + id)
		var live := band.living(slot)
		var m: Dictionary = live[live.size() - 1] if live.size() > before else {}
		_gate("CK7 " + id, opened and bool(r[0]) and live.size() == before + 1 and same.call(String(read[id]), String(m.get("name", "")))
			and String(m.get("kind", "")) == id and int(r[1]["cp"]) - int(r[2]["cp"]) == band.hire_cost(slot, k),
			"who the button named is who joins, armed as it said, for its price", "'%s' -> %s, %s; %s" % [read[id], m.get("name", "nobody"), m.get("kind", ""), _said(r[1], r[2])])
	_gate("CK7p", not same.call(String(read.values()[0]), String(read.values()[1])), "planted: another man's name fails the check")
	var names := {}
	for x: String in read.values():
		names[x.get_slice(",", 0)] = true
	_gate("CK7b", names.size() == kinds.size(), "a man of his own stands under each weapon", str(names.keys()))
	# The men at the rail are in the slot's save, and a load finds the same ones there.
	var d: Dictionary = JSON.parse_string(JSON.stringify(band.slot_to_dict(slot)))
	var other := WarBand.new()
	other.world_seed = band.world_seed
	var back := other.slot_from_dict(slot, d)
	_gate("CK7s", bool(back["ok"]) and str(other.offers(slot)) == str(band.offers(slot)) and not band.offers(slot).is_empty(), "saved and loaded, the same men wait", str(band.offers(slot)))
	await _shut()


func _warden() -> void:
	var view := v.get_node_or_null(RealmArrivalsView.NODE_NAME) as RealmArrivalsView
	var opened := false
	for _i in 10:
		var at := Vector3.INF
		for w: Dictionary in view.roster():
			if String(w["role"]) == "toll_keeper":
				at = w["pos"]
		if not at.is_finite():
			await D.frames(60)
			continue
		await D.run_to(at + Vector3(1.3, 0, 0), at)
		await D.press(&"interact")
		await D.frames(4)
		if D.card_ids().has("leave") and String((view._card_ref)) == "toll_keeper":
			opened = true
			break
		await _shut()
	var ids: PackedStringArray = D.card_ids()
	var c: Control = v.hud_orchestrator.interaction_card
	var r := await _press("why")
	var notice := String(((c.get(&"_spec") as Dictionary).get("notice", {}) as Dictionary).get("text", "")) if c.get(&"_spec") is Dictionary else ""
	var q := view.collectors().toll_quote(slot)
	# What he says has the realm, the base and each reason that weighs today, with the Chronicle's own figures.
	var tells := func(text: String) -> bool:
		var ok := text.contains(String(q.get("realm_name", "?"))) and text.contains(str(int(q["base"])))
		if int(q["pressure_bp"]) > 0:
			ok = ok and text.contains(RealmCollectors._share(int(q["pressure_bp"]))) and text.contains(RealmCollectors._num(int(round(float(q["treasury"])))))
		for e: String in q.get("enemies", []):
			ok = ok and text.contains(e)
		return ok
	_gate("CK8", opened and ids.has("why") and bool(r[0]) and tells.call(notice), "the warden, asked why, tells why", "%s -> '%s'; %s" % [str(ids), notice, _said(r[1], r[2])])
	_gate("CK8p", not tells.call(""), "planted: a warden who says nothing fails the check")
	await _shut()


func _unlearn() -> void:
	var sl := ValleyLife.of(v).provider("skills") as ValleySkillsLife
	var b := SkillBook.of(v.session)
	var opened := await _open_at(sl.trainer_pos(v), "lesson_blade")
	var id := ""
	for x: String in D.card_ids():
		if x.begins_with("sk:unpick:"):
			id = x
	var skill := id.get_slice(":", 2)
	var tier := int(id.get_slice(":", 3))
	var but := _button(id)
	var price := b.unpick_price(tier)
	if TownLife.money_of(v.session, slot) < price:
		_gate("CK5a", not bool(but["on"]) and String(but["hint"]).contains(str(price)), "a purse too light: the button is shut and says the price", str(but))
		v.session.surfaces.credit_coin(slot, price)      # HARNESS: the price in hand
		v.session.purse.reconcile(slot)
		await _shut()
		opened = await _open_at(sl.trainer_pos(v), id)
	var had := b.chosen(slot, skill, tier)
	var r := await _press(id)
	var day := func(x: Dictionary, y: Dictionary) -> bool: return absi(_minutes(x, y) - 480) <= 2 and int(x["cp"]) - int(y["cp"]) == price
	_gate("CK5", opened and id != "" and had != "" and bool(r[0]) and b.chosen(slot, skill, tier) == "" and day.call(r[1], r[2]), "a day of drill to unlearn '%s': eight hours and his price" % had, _said(r[1], r[2]))
	_gate("CK5p", not day.call(r[1], (r[1] as Dictionary).merged({"cp": int(r[1]["cp"]) - price}, true)), "planted: the price gone and no time fails the check")
	var res := ValleySkillLessons.of(v.session).can_take(slot, "polearm")
	_gate("CK5b", String(res["reason"]) == "today", "the day is spent: no lesson on top of it", str(res))
	await _shut()


func _saved() -> void:
	var bl := ValleySkillLessons.of(v.session)
	var d := bl.to_dict(slot)
	var fresh := ValleySkillLessons.new()
	var back := fresh.from_dict(slot, JSON.parse_string(JSON.stringify(d)))
	var bounds: Dictionary = d.get("bounds", {})
	_gate("CK9", bool(back["ok"]) and str(fresh.to_dict(slot)) == str(d) and ["pin", "feel", "trap", "ring", "lesson"].all(func(k: String) -> bool: return bounds.has(k))
		and bl.to_dict(slot + 1).is_empty(), "what was practised today is in the slot's save, and in no other's", str(bounds))
