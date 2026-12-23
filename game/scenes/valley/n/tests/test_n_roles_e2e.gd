extends SceneTree
## Lane N by role (docs/cloud/n/reach/roles.md), from New Journey with the wide country on: a country town other than
## Belorgard, where a stranger finds what he needs by E at a house's door and the rows of its card. (Walking is town_drive's
## run_to; the purse, the wounds and the goods in his pack are set by code, and said.)
##   RO0 BOOT     New Journey; a town of the country reached
##   RO1 HEALER   hurt: E at the house of its healer, "Have your hurts seen to", dressed for his copper in that keeper's name; no Edyth
##   RO2 ORDER    the shop asks, for somebody of the town by name; promised; brought, paid at that town's worth; its word of him grows
##   RO3 SELL     what the land gives is sold on the shop's own page: his coin grows
##   RO4 TABLE    the table there: dice and a hand, the keeper's own share; caught cheating he is barred there, not at Belorgard
##   RO5 BALLAD   the barrel there: songs of that town's ruler and its first fire; sung, paid, and the town keeps the night
##   RO6 REST     a seat by the fire till dusk, a meal, a bed: he wakes at first light, and there is no second sleep
##   RO7 SAVE     F5 and F9: still barred there, the night still sung
##   RO8 WORDS    the fever's two sentences name the home town and its healer from the world's own records
## Planted: N_ROLES_PLANT=home_only (one healer, one table in the world): RO1 to RO6 red.
##   godot --headless --fixed-fps 60 --path game --script res://scenes/valley/n/tests/test_n_roles_e2e.gd [-- seed=5]

const LJ := preload("res://tests/life/life_journey.gd")
const TD := preload("res://tests/townlife/town_drive.gd")

var D: RefCounted = null
var v: LivingValley = null
var tl: TownLife = null
var town: Dictionary = {}
var _passed := 0
var _failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func _ok(gate: String, label: String, cond: bool, detail := "") -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
	print("  [%s] %s :: %s%s" % ["PASS" if cond else "FAIL", gate, label, (" -- " + detail) if detail != "" else ""])


func purse() -> int:
	return v.session.surfaces.coin_of(v.local_slot)


func fam() -> ValleyFamily:
	return ValleyFamily.of(v)


func text() -> String:
	var out := PackedStringArray()
	for n: Node in v.hud_orchestrator.interaction_card.find_children("*", "", true, false):
		if (n is Label or n is RichTextLabel) and (n as Control).is_visible_in_tree():
			out.append(String(n.get(&"text")))
	return " | ".join(out)


func fame() -> int:
	return TownLifeLog.of(v.session).fame(v.local_slot, String(town["sid"]))


## The clock moved to hour `h` by the call every wait ends in (code, not the key).
func hour_to(h: float) -> void:
	for _i in 60:
		var d := fposmod(h - TownLife.hour_of(v), 24.0)
		if d < 0.02 or d > 23.9:
			break
		ValleyOrientation.pass_minutes(v, mini(60, maxi(1, roundi(d * 60.0))))
		await D.frames(2)


## Walks to the house that serves `duty`, by an hour it is open, presses E. The house, {} when none.
func at_house(duty: String, h: float) -> Dictionary:
	await hour_to(h)
	var b := TownDuties.house_of(tl, v, String(town["sid"]), duty)
	if b.is_empty():
		return {}
	await D.go_to(b)
	await D.press(&"interact")
	await D.frames(4)
	return b


func _run() -> void:
	print("test_n_roles_e2e: a stranger in a country town")
	ValleyTownHouse.planted_home_only = OS.get_environment("N_ROLES_PLANT") == "home_only"
	var seed_v := 5
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seed="):
			seed_v = int(a.trim_prefix("seed="))
	D = TD.new(self, "n_roles")
	var j: Dictionary = await D.boot("", seed_v, TD.COUNTRY)
	v = D.v
	if not bool(j.get("ok", false)):
		_ok("RO0", "New Journey reaches the valley", false, str(j))
		await _end()
		return
	var orient := ValleyOrientation.of(v)
	if orient != null:
		orient.choose("skip")
	await D.frames(10)
	tl = ValleyLife.of(v).provider("townlife") as TownLife
	town = _nearest()
	if town.is_empty():
		_ok("RO0", "the country has a town with a healer and a tavern", false)
		await _end()
		return
	v.session.surfaces.credit_coin(v.local_slot, 600)
	v.session.purse.reconcile(v.local_slot)
	var c: Vector2 = town["centre"]
	await D.run_to(Vector3(c.x, 0.0, c.y))
	for _i in 600:
		if not ValleyTownHouse.folk(v, _here("table"), 200.0).is_empty():
			break
		await physics_frame
	var home := v.session.settlement_name(AwayTown.home_of(v.session))
	_ok("RO0", "%s, a %s of the country, not %s" % [town["name"], town["tier"], home], String(town["name"]) != home and int(town["settlement_id"]) != AwayTown.home_of(v.session),
		", ".join(TownDuties.rows().map(func(r: Dictionary) -> String: return "%s %s" % [r["id"], TownDuties.house_of(tl, v, String(town["sid"]), String(r["id"])).get("kind", "nobody")])))
	await _healer()
	await _order()
	await _table()
	await _ballad()
	await _rest()
	await _save()
	var n := ValleyNeeds.of(v)
	_ok("RO8", "the fever's sentences name %s and its healer" % home, n.say("outbreak_start", true) == "A spotted fever is going round %s. Matron Edyth has draughts for it." % home
		and n.say("outbreak_end", true).begins_with(home), n.say("outbreak_start", true))
	await _end()


func _end() -> void:
	print("N_ROLES_E2E_SUMMARY: passed=%d failed=%d" % [_passed, _failed])
	if D != null:
		D.finish()
		await D.frames(4)
	quit(0 if _failed == 0 else 1)


func _here(duty: String) -> Dictionary:
	var b := TownDuties.house_of(tl, v, String(town["sid"]), duty)
	return ValleyTownHouse.here_of(tl, v, b) if not b.is_empty() else {"id": int(town["settlement_id"]), "pos": Vector3((town["centre"] as Vector2).x, 0.0, (town["centre"] as Vector2).y)}


## The nearest generated village or town whose tavern and healer are houses of their own.
func _nearest() -> Dictionary:
	var p := v.player_actor.global_position
	var best := {}
	var bd := INF
	for t: Dictionary in tl.towns(v):
		var tw: Dictionary = t["town"]
		if int(tw.get("settlement_id", 0)) == 0 or String(tw["tier"]) == "hamlet":
			continue
		var d := Vector2(p.x, p.z).distance_to(tw["centre"])
		var kinds: Array = (t["businesses"] as Array).map(func(b: Dictionary) -> String: return String(b["kind"]))
		if d < bd and "tavern" in kinds and "general_shop" in kinds:
			best = tw
			bd = d
	return best


func _healer() -> void:
	var a := v.player_actor
	a.vitals.hp = 40.0        # wounds, set by code
	v.session.surfaces.set_hp(v.local_slot, 40)
	var b := await at_house("healer", 10.0)
	var ids := Array(D.card_ids())
	if b.is_empty() or not "duty:healer" in ids:
		_ok("RO1", "the healer's row on that house's card", false, "%s %s" % [b.get("name", "nobody"), str(ids)])
		await D.click("leave")
		return
	await D.click("duty:healer")
	var said := text()
	var n := ValleyNeeds.of(v)
	var price := n.dressing_price(v.local_slot)
	var c0 := purse()
	var t0 := TownLife.now_min(v)
	var went: bool = await D.click("dress")
	var after := text()
	_ok("RO1", "%s, %s's healer: %d copper, half an hour, whole again" % [b["keeper"], town["name"], price],
		went and a.vitals.hp >= a.vitals.max_hp - 0.5 and purse() == c0 - price and price > 0 and TownLife.now_min(v) - t0 >= 29.0, "hp %.0f purse %d -> %d, %.0f min" % [a.vitals.hp, c0, purse(), TownLife.now_min(v) - t0])
	_ok("RO1", "in that keeper's and that town's name, and nobody speaks of Edyth or Belorgard", said.contains(String(b["keeper"])) and said.contains(String(town["name"])) and after.contains(String(b["keeper"]))
		and not (said + after).contains("Edyth") and not (said + after).contains("Belorgard"), after.left(260))
	await D.click("leave")


func _order() -> void:
	var b := await at_house("buyer", 11.0)
	if not "duty:buyer" in Array(D.card_ids()):
		_ok("RO2", "the shop's row for what the neighbours want", false, "%s %s" % [b.get("name", "nobody"), str(D.card_ids())])
		await D.click("leave")
	else:
		await D.click("duty:buyer")
		var said := text()
		var land := ValleyLand.of(v)
		var o: Dictionary = (land.slots[v.local_slot] as Dictionary).get("order", {})
		var took: bool = await D.click("duty:buyer:take")
		var good := StringName(String(o.get("good", "grain")))
		var short: bool = not (await D.click("duty:buyer:give"))
		v.session.surfaces.credit_goods(v.local_slot, good, int(o.get("qty", 0)))      # the goods, set by code
		await D.click("back")
		await D.click("duty:buyer")
		var c0 := purse()
		var f0 := fame()
		var gave: bool = await D.click("duty:buyer:give")
		_ok("RO2", "somebody of the town wants %s x %s by a day: promised, not handed over empty, brought and paid %d" % [o.get("qty", 0), good, int(o.get("pay", 0))],
			took and short and gave and String(o.get("who", "")) != "" and said.contains(String(o["who"])) and purse() == c0 + int(o["pay"]) and fame() > f0, said.left(260))
		await D.click("back")
	# the shop's own page buys what the land gives
	v.session.surfaces.credit_goods(v.local_slot, &"grain", 2)
	await D.click("sell")
	var c1 := purse()
	var sold: bool = await D.click("sell:grain")
	_ok("RO3", "grain sold at %s" % b.get("name", "nobody"), sold and purse() > c1, "%d -> %d" % [c1, purse()])
	await D.click("back")
	await D.click("leave")


func _table() -> void:
	var b := await at_house("table", 19.0)
	if not "duty:table" in Array(D.card_ids()):
		_ok("RO4", "the table's row", false, "%s %s" % [b.get("name", "nobody"), str(D.card_ids())])
		await D.click("leave")
		return
	await D.click("duty:table")
	var said := text()
	var rounds: Array = fam().state(v.local_slot).get("gambling_ledger", [])
	var n0 := rounds.size()
	var c0 := purse()
	var diced: bool = await D.click("call:high")
	rounds = fam().state(v.local_slot).get("gambling_ledger", [])
	var r: Dictionary = rounds[-1] if rounds.size() > n0 else {}
	_ok("RO4", "dice at %s, the keeper's own share said" % b["name"], diced and said.contains(String(b["name"])) and not said.contains("Flagon") and said.contains(ValleyTavern.house_line(fam()))
		and int(r.get("town", 0)) == int(town["settlement_id"]) and purse() == c0 + int(r.get("net_cp", 0)), "share %d per mille, net %s; %s" % [ValleyTavern.house_cut_pm(fam()), r.get("net_cp", "-"), said.left(160)])
	await D.click("cards")
	await D.click("hold")
	await D.click("sleight")
	var f0 := fame()
	for _i in 6:
		if ValleyTavern.closed_until(fam(), v.local_slot) >= 0 or not await D.click("call:low"):
			break
	var shut := ValleyTavern.closed_until(fam(), v.local_slot)
	if shut < 0:      # nobody saw it tonight: the last round is marked as seen, by code, for the rows below
		(fam()._live_state(v.local_slot)["gambling_ledger"] as Array)[-1]["sleight"] = "caught"
		ValleyTavern.on_caught(fam(), v.local_slot)
		print("    STAGED: nobody caught him in six rounds")
	_ok("RO4", "caught cheating he is barred there, and the town hears of it", ValleyTavern.closed_until(fam(), v.local_slot) >= 0 and fame() < f0, "fame %d -> %d" % [f0, fame()])
	await D.click("leave")
	_ok("RO4", "the Flagon's table is open to him still", ValleyTavern.closed_until(fam(), v.local_slot) < 0 and fam().town_id() == 0)


func _ballad() -> void:
	var b := await at_house("barrel", 20.5)
	if not "duty:barrel" in Array(D.card_ids()):
		_ok("RO5", "the barrel's row", false, "%s %s" % [b.get("name", "nobody"), str(D.card_ids())])
		await D.click("leave")
		return
	await D.click("duty:barrel")
	await D.click("act:ballad")
	var there := ValleyTownHouse.matters(v, ValleyTownHouse.here_of(tl, v, b))
	var titles := " / ".join(ValleyTavern.subjects(fam(), v.local_slot, fam().night_of(fam().now_minutes())).map(func(s: Dictionary) -> String: return String(s["title"])))
	var ruler := String((there["names"] as Dictionary).get("ruler", ""))
	var song := ""
	for id: String in Array(D.card_ids()):
		if id in ["song:praise", "song:mock"]:
			song = id
	var c0 := purse()
	var sung: bool = await D.click(song)
	for _i in 1200:
		if not fam().set_playing():
			break
		await process_frame
	await D.frames(3)
	var perfs: Array = fam().state(v.local_slot).get("performances", [])
	_ok("RO5", "a ballad of %s's own ruler, sung at %s: the hat goes round" % [town["name"], b["name"]], sung and ruler != "" and titles.contains(ruler) and purse() > c0
		and int((perfs[-1] as Dictionary).get("town", 0)) == int(town["settlement_id"]), "%s; %d -> %d; %s" % [titles, c0, purse(), str(fam().last_set)])
	_ok("RO5", "no word of the Flagon or of Belorgard", not str(fam().last_set).contains("Flagon") and not titles.contains("Belorgard"))
	await D.click("leave")


func _rest() -> void:
	var b := await at_house("bed", 15.0)
	var ids := Array(D.card_ids())
	if not "duty:bed" in ids:
		_ok("RO6", "the row for a bed or a seat by the fire", false, "%s %s" % [b.get("name", "nobody"), str(ids)])
		await D.click("leave")
		return
	await D.click("duty:bed")
	var by_day := Array(D.card_ids())
	var early: bool = await D.click("duty:bed:sleep")
	var sat: bool = await D.click("duty:bed:wait_dusk")
	await D.frames(8)
	var dusk := TownLife.hour_of(v)
	_ok("RO6", "by day no bed is let; he sits by the fire till dusk", sat and not early and dusk >= 17.9 and dusk < 19.0, "%s, %.1f h" % [str(by_day), dusk])
	# a meal where the town feeds a traveller
	var m := await at_house("meal", 18.6)
	await D.click("buy")
	var ate := ""
	var c0 := purse()
	for r: Dictionary in TownModel.rows_of(m, []):
		if ate == "" and (r.get("use", {}) as Dictionary).has("eat") and await D.click("buy:" + String(r["id"])):
			ate = String(r["words"])
	_ok("RO6", "a meal at %s" % m["name"], ate != "" and purse() < c0, "%s, %d -> %d" % [ate, c0, purse()])
	await D.click("back")
	await D.click("leave")
	b = await at_house("bed", 21.0)
	var c1 := purse()
	var t0 := TownLife.now_min(v)
	var slept := false
	if String(b["kind"]) in (TownDuties.row_of("bed")["own"] as Array):
		await D.click("buy")
		slept = await D.click("buy:common_bed")
	else:
		await D.click("duty:bed")
		slept = await D.click("duty:bed:sleep")
	await D.frames(20)
	var h := TownLife.hour_of(v)
	_ok("RO6", "a bed at %s: paid, asleep till first light" % b["name"], slept and purse() < c1 and TownLife.now_min(v) - t0 > 540.0 and h >= 6.5 and h < 8.5, "%d -> %d, %.1f h" % [c1, purse(), h])
	await D.press(&"ui_cancel")
	_ok("RO6", "and no second sleep that day", tl.no_bed(v) != "", tl.no_bed(v))
	await D.press(&"rest_wait")
	await D.frames(3)
	_ok("RO6", "the wait key works in that town as at home", ValleyRest.of(v).card_open() and ValleyRest.of(v).choice_ids().has("wait_hour"), str(ValleyRest.of(v).choice_ids()))
	await D.click("leave")


func _save() -> void:
	await D.press(&"quick_save")
	await D.frames(10)
	await D.press(&"quick_load")
	await D.frames(40)
	if D.launcher.active_world is LivingValley:
		v = D.launcher.active_world as LivingValley
		D.v = v
	tl = ValleyLife.of(v).provider("townlife") as TownLife
	fam()._there = _here("table")
	var perfs: Array = fam().state(v.local_slot).get("performances", [])
	_ok("RO7", "after F5 and F9 he is still barred there, and the song is still theirs", ValleyTavern.closed_until(fam(), v.local_slot) >= 0 and not perfs.is_empty() and int((perfs[-1] as Dictionary).get("town", 0)) == int(town["settlement_id"]))
	fam()._there = {}
