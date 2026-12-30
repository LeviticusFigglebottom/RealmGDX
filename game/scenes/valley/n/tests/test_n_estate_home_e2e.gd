extends "res://scenes/valley/n/tests/test_n_wishes_e2e.gd"
## Lane N, the wishes (docs/cloud/n/reach/wishes.md): the estate in Belorgard itself, by keys, from New Journey. He is set down before the
## exchequer's stone (code) and the purse is filled (code); E, W, the card's buttons, F5 and F9 are his.
##   EH1 DEED   at the stone a stead is bought; an empty house of Belorgard comes with it, and he walks into it by its door
##   EH2 BOOKS  that house's deed opens the books; money in its chest; F5 and F9 keep all of it
##   EH3 SOLD   sold at his own table: the house is the town's again, its door shut to him, what lay in the chest is in his purse
##   EH4 HOUSE  a house bought by itself is sold back at its deed, for less, never with his things still in the chest
## Planted: N_WISH_PLANT=paper: EH1 red.
##   godot --headless --path game --script res://scenes/valley/n/tests/test_n_estate_home_e2e.gd [-- seed=1]


func _run() -> void:
	ValleyManor.planted = OS.get_environment("N_WISH_PLANT")
	var args := {}
	for a in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.get_slice("=", 1)
	D = TD.new(self, "n_estate_%d" % OS.get_process_id())
	var j := await LJ.begin(self, "n_estate_%d" % OS.get_process_id(), String(args.get("preset", "old_empire")), int(args.get("seed", "1")))
	v = j.get("v")
	D.v = v
	launcher = j.get("launcher")
	if not bool(j.get("ok", false)):
		_ok("EH0", false, "a journey begins", str(j.get("error", "")))
		await _end()
		return
	v.world.arrival_timeout_s = 300.0
	var orient := ValleyOrientation.of(v)
	if orient != null:
		orient.choose("skip")
	await D.frames(20)
	LJ.dry_sky(v)
	_take()
	slot = v.local_slot
	rich(3000)                                        # STAGED: none of the prices is earned here
	await _home()
	ValleyManor.planted = ""
	await _end()


func at_stone() -> Array:
	await shut()
	await hour_to(11.0)
	var ws: Dictionary = (v.find_child("ValleyPillarHub", true, false) as Node).call(&"get_waystone", "assize_exchequer_pillar")
	var at: Vector3 = ws.get("world_pos", ws.get("pos", Vector3.INF))
	print("NOTE the stone: %s %s" % [str(ws.keys()), str(at)])
	for off: Vector3 in [Vector3(0, 0, 1.8), Vector3(1.8, 0, 0), Vector3(-1.8, 0, 0), Vector3(0, 0, -1.8)]:
		await shut()
		LJ.stand(v, at + off * 1.6, at)
		await D.frames(40)
		await D.run_to(at + off, at, 0.3)
		await D.frames(12)
		await D.press(&"interact")
		await D.frames(8)
		if ids().any(func(i: String) -> bool: return i.begins_with("manor_")):
			break
	return ids()


func _home() -> void:
	var rows := await at_stone()
	var bought: bool = await D.click("manor_buy_rustic_cottage")
	await D.frames(20)
	var eid := manor().estate_here(slot)
	var h := manor().seat_of(eid) if eid != 0 else {}
	var entered := false
	if not h.is_empty():
		LJ.stand(v, (h["door"] as Vector3) + (h["out"] as Vector3) * 3.0, h["door"])
		await D.frames(60)
		entered = await go_in(h)
	_ok("EH1", bought and eid != 0 and entered, "a stead bought at the stone, and the house that goes with it entered", str([rows, eid != 0, h.get("label", "no house"), entered]))
	if not entered:
		return
	var bid := int(h["bid"])
	var f := await frame(String(h["site"]))
	var opened: bool = await LJ.at_home(self, v, h, "chest")
	print("NOTE the chest: %s" % opened)
	await D.frames(8)
	await D.click("chest_put_money")
	await shut()
	await reload()
	f = await frame(String(h["site"]))
	var kept := manor().estate_here(slot) == eid and homes().owner_of(bid) == slot and inside(f) and int(homes().stash_of(slot, bid).get(ValleyHomes.MONEY_KEY, 0)) == 10
	await deed_of(h)
	var books: bool = ids().has("home_estate") and not ids().has("home_sell") and await D.click("home_estate")
	await D.frames(6)
	_ok("EH2", kept and books and ids().has("manor_sell"), "its deed opens the books, and F5 and F9 keep all of it", str([kept, ids()]))
	var had := purse()
	var worth := manor().worth_of(eid)
	await D.click("manor_sell")
	await D.frames(20)
	await shut()
	_ok("EH3", manor().estate_here(slot) == 0 and homes().owner_of(bid) != slot and purse() == had + worth + 10 and homes().stash_of(slot, bid).is_empty() and not await go_in(h), "sold at his own table: deed, house and chest", str([worth, purse() - had, homes().owner_of(bid)]))
	await shut()
	homes().buy(slot, bid)                                   # (by keys: test_life_property)
	var paid := int(homes().deed(bid)["deed_value"])
	homes().stash_move(slot, bid, ValleyHomes.MONEY_KEY, 10, true)
	await deed_of(h)
	var barred: bool = not await D.click("home_sell")
	homes().stash_move(slot, bid, ValleyHomes.MONEY_KEY, 10, false)
	await shut()
	await deed_of(h)
	had = purse()
	await D.click("home_sell")
	await D.frames(6)
	await D.click("home_sell_yes")
	await D.frames(20)
	_ok("EH4", barred and homes().owner_of(bid) != slot and purse() > had and purse() - had < paid, "a house of his own sold back at its deed, not with his things in the chest", str([barred, paid, purse() - had, homes().owner_of(bid)]))


## At the deed beside the door of `h`, from wherever he is.
func deed_of(h: Dictionary) -> Array:
	var f := await frame(String(h["site"]))
	if f.is_empty():
		return []
	await shut()
	var by := ValleyHomesLife.deed_point(f)
	LJ.stand(v, by + (f["out"] as Vector3) * 2.5, by)
	await D.frames(60)
	await D.run_to(by + (f["out"] as Vector3) * 0.9, by, 0.3)
	await D.frames(20)
	await D.press(&"interact")
	await D.frames(8)
	return ids()
