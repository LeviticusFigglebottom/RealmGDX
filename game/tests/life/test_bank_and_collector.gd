extends SceneTree
## The bank of a country town (cloud X, docs/cloud/x/QUARTERS_TRADE.md part 1), by the houses' own cards, New Journey, the near country.
##   BC1  he borrows; the lender says where, how much and by when; the clerk of the home market lends him nothing meanwhile
##   BC2  the day before it is due a note finds him; nobody comes before that, nor on the day it is due
##   BC3  a few days late somebody comes up to him, in the town he is in, by name and for that house; nothing stands on his name
##   BC4  he gives a part; after F5 and F9 the same one comes for the rest, and paid it is closed
##   BC5  a second debt refused to the collector's face is a fine on his name; paid at the bank it is off his name again
##   BC6  a letter of the bank is cashed at the guildhall of another town, and one of the home clerk's too, each once
##   BC7  robbed on the road, he hears the next morning where coin is safe; not when he keeps an account
##   STAGED: the purse, the hours (ValleyOrientation.pass_minutes, by days), the robbery's plan (ValleyDefeat.pay), letters written
##   godot --headless --path game --script res://tests/life/test_bank_and_collector.gd [-- seed=N]

const LC := preload("res://tests/life/life_country.gd")
const Defeat := preload("res://scenes/valley/valley_defeat.gd")

var c: RefCounted = null
var told: Array = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func _slot() -> int:
	return c.v.local_slot


func _purse(n: int) -> void:
	c.v.session.surfaces.credit_coin(_slot(), n - c.purse())
	c.v.session.reconcile_purses()


func _day() -> int:
	return int(TownLife.today(c.v))


func _listen() -> void:
	var t: String = c.v.hud._status_toast_lbl.text if c.v.hud._status_toast_timer > 0.0 else ""
	for line: String in t.split("\n", false):
		if not told.has(line):
			told.append(line)
			print("    [day %d %04.1f] TOLD %s" % [_day(), c.hour(), line])


## To ten in the morning, `days` days on; what he is told on the way is heard.
func _days(days: int) -> void:
	for _d in days:
		await c.pass_to_hour(1.0)
		for _i in 20:
			_listen()
			await c.D.frames(3)
		await c.pass_to_hour(10.0)
		for _i in 40:                    # one line after another: a note waits until the last was read
			_listen()
			await c.D.frames(6)
	if Array(c.D.card_ids()).has("refuse"):      # he spoke while the days were passed over: that card is of another day
		await c.D.press(&"ui_cancel")
		await c.D.frames(6)


## The collector's card within `sec` seconds: its text, "" when nobody comes. Any other card is put away.
func _met(sec: float) -> String:
	for _i in int(sec * 4.0):
		_listen()
		var ids := Array(c.D.card_ids())
		if ids.has("refuse") and ids.has("part"):
			return c.card_text()
		if not ids.is_empty() and ids.has("leave"):
			await c.D.click("leave")
		await c.seconds(0.25)
	return ""


func _heard(part: String) -> bool:
	return told.any(func(x: String) -> bool: return x.contains(part))


## Told on his screen, or written in his journal: after a day passed over, one line may push another off the screen.
func _known(part: String) -> bool:
	return _heard(part) or (c.v.session.surfaces.player_state(_slot()).get("journal", []) as Array).any(func(j: Dictionary) -> bool: return String(j.get("body", "")).contains(part))


func _written(part: String) -> Array:
	return (c.v.session.surfaces.player_state(_slot()).get("journal", []) as Array).map(func(j: Dictionary) -> String: return String(j.get("body", ""))).filter(func(x: String) -> bool: return x.contains(part))


func _fines() -> Array:
	return (c.v.session.surfaces.player_state(_slot()).get("fines", []) as Array).filter(func(f: Dictionary) -> bool: return not bool(f.get("paid", false)))


func _debts() -> Dictionary:
	return TownBank.rec_of(c.v)["debts"]


func _open(b: Dictionary) -> bool:
	c.tl().open_card(c.v, b)
	await c.D.frames(4)
	return c.tl().card_open()


func _borrow(bank: Dictionary, n: int) -> String:
	await _open(bank)
	await c.D.click("bank:credit")
	var ok: bool = await c.D.click("bank:borrow:%d" % n)
	var said: String = String(c.tl().last_outcome.get("text", "")) if ok else ""
	c.tl().put_down()
	return said


func _run() -> void:
	c = LC.new()
	var seed_val := 5
	var near := false
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seed="):
			seed_val = a.trim_prefix("seed=").to_int()
		elif a == "near":
			near = true
	await c.boot_seed(self, "bank_and_collector", seed_val, {} if near else LC.TD.COUNTRY)
	var bank := {}
	var hall := {}
	for b: Dictionary in c.tl().businesses(c.v):
		if String(b["kind"]) in ["bank", "guildhall", "money_changer", "pawnbroker"]:
			print("  %s: %s, %s (%s)" % [b["kind"], b["name"], b["town"], b["sid"]])
		if bank.is_empty() and String(b["kind"]) == "bank":
			bank = b
		elif String(b["kind"]) == "guildhall":
			hall = b
	if not c.gate("BC0", not bank.is_empty(), "New Journey, and a bank in the near country"):
		quit(await c.end("BANK AND COLLECTOR"))
		return
	var rec := {}
	for r: Dictionary in SettlementServices.design_of(c.v).settlement_recs:
		if "s%d" % int(r["settlement_id"]) == String(bank["sid"]):
			rec = r
	await c.pass_to_hour(10.0)
	await c.into(rec)
	_purse(60)

	# ---- he borrows
	var said := await _borrow(bank, 20)
	print("    the lender: ", said)
	c.v.session.ensure_hub_models(_slot())
	var here: int = c.v.session.active_settlement_id
	c.v.session.active_settlement_id = AwayTown.home_of(c.v)      # STAGED: as if he stood at the clerk's table at home
	ValleyRoadTravel.of(c.v).open_bank(_slot())
	var clerk: Dictionary = ValleyRoadTravel.of(c.v).last_card
	c.v.session.active_settlement_id = here
	var loan: Array = (clerk.get("choices", []) as Array).filter(func(x: Dictionary) -> bool: return String(x["id"]) == "bank_loan")
	await c.D.press(&"ui_cancel")
	c.gate("BC1", said.contains(String(bank["name"])) and said.contains(String(rec["name"])) and said.contains("in 14 days") and TownBank.owes(c.v.session, _slot())
		and loan.size() == 1 and not bool(loan[0]["enabled"]), "he is lent 20 and told where and by when; the home clerk lends nothing beside it", "%s | clerk %s" % [said, str(loan)])
	var due := int((_debts()[String(bank["sid"])] as Dictionary)["due"])

	# ---- told, and not come for
	await _days(due - 2 - _day())
	var early := _known("note from")
	await _days(1)
	for _i in 30:
		_listen()
		await c.D.frames(4)
	var in_time := _known("note from")
	await _days(1)
	var nobody := await _met(20.0)
	c.gate("BC2", not early and in_time and nobody == "" and TownBank.called(c.v.session, _slot()).is_empty(), "a note the day before; on the day itself nobody comes", "early %s, told %s, met '%s'" % [early, in_time, nobody])

	# ---- somebody comes
	await _days(3)
	var card := await _met(150.0)
	print("    the collector: ", card)
	c.gate("BC3", card != "" and _known(card.get_slice(" | ", 0) + " of the counting house is out") and card.contains(String(rec["name"])) and _fines().is_empty() and c.law().charges_here(_slot()).is_empty(), "days late, somebody of that house finds him in %s, and nothing stands on his name" % rec["name"], card.left(200))

	# ---- a part, a save, the rest
	var d: Dictionary = TownBank.called(c.v.session, _slot())[0] if card != "" else {}
	var owed := ValleyDebtCollector.owed(d) if not d.is_empty() else 0
	var c0: int = c.purse()
	var gave: bool = await c.D.click("part")
	var rest := int((_debts().get(String(bank["sid"]), {}) as Dictionary).get("owed", -1))
	var took: int = c0 - c.purse()
	await c.save_load()
	var kept := int((_debts().get(String(bank["sid"]), {}) as Dictionary).get("owed", -2))
	_purse(100)                          # STAGED: a curfew's fines by night had once left him under the sum when the card came
	await _days(4)
	var again := await _met(150.0)
	var c1: int = c.purse()
	var paid: bool = await c.D.click("pay")
	c.gate("BC4", gave and took > 0 and rest == owed - took and kept == rest and again != "" and paid and c1 - c.purse() == rest and _debts().is_empty() and _fines().is_empty(),
		"a part taken; after F5 and F9 the same one comes for the rest; paid, it is closed", "owed %d, took %d, left %d, kept %d; paid %d" % [owed, took, rest, kept, c1 - c.purse()])

	# ---- refused
	for b2: Dictionary in c.tl().businesses(c.v):
		if String(b2["bid"]) == String(bank["bid"]):
			bank = b2
	_purse(100)
	await _borrow(bank, 20)
	await _days(int((_debts()[String(bank["sid"])] as Dictionary)["due"]) + 3 - _day()) if not _debts().is_empty() else await _days(0)
	var third := await _met(150.0)
	var no: bool = await c.D.click("refuse")
	await c.seconds(1.0)
	var fines := _fines()
	print("    on his name: ", fines)
	await c.pass_to_hour(10.0)
	await _open(bank)
	await c.D.click("bank:credit")
	var page: String = c.card_text()
	var c2: int = c.purse()
	var lifted: bool = await c.D.click("bank:repay:all")
	c.tl().put_down()
	c.gate("BC5", third != "" and no and fines.size() == 1 and page.contains("stands on your name") and lifted and c2 - c.purse() == int(fines[0]["amount"] if fines.size() == 1 else -1) and _fines().is_empty() and _debts().is_empty(),
		"refused to his face it is a fine; paid at the bank it is off his name", "met %s, fines %s, page %s, paid %d" % [third != "", str(fines), page.left(160), c2 - c.purse()])

	# ---- letters
	if not hall.is_empty():
		var rec_b := TownBank.rec_of(c.v)
		TownBank.write_note(rec_b, TownBank.cfg_of({"kind": "bank"}), "s1" if String(hall["sid"]) != "s1" else "s2", 50, 500, _day())
		var home := AwayTown.home_of(c.v)
		var m8: Object = c.v.session.hub_m8.civic
		(m8.get(&"letters_of_credit") as Dictionary)[9001] = {"id": 9001, "owner_slot": _slot(), "issuer_branch_id": home, "face_value": 100, "fee_coin": 2, "net_payout": 98, "issued_day": 0, "redeemed": false, "redeemed_branch_id": 0}
		var c3: int = c.purse()
		await c.pass_to_hour(11.0)
		await _open(hall)
		var row: bool = await c.D.click("bank:note")
		var ids := Array(c.D.card_ids()).filter(func(x: String) -> bool: return x.begins_with("bank:cash:"))
		for id: String in ids:
			await c.D.click(id)
		var none := Array(c.D.card_ids()).any(func(x: String) -> bool: return x.begins_with("bank:cash:"))
		c.tl().put_down()
		c.gate("BC6", row and ids.size() == 2 and not none and c.purse() - c3 == 148, "the guildhall of %s cashes a bank's letter and the home clerk's, each once" % hall["town"], "%s, %d copper" % [str(ids), c.purse() - c3])

	# ---- robbed
	told.clear()
	Defeat.pay({"coin_taken": 40, "outcome": &"robbed"}, c.v.session, _slot())
	await _days(1)
	var word := _written("40 coppers gone on the road")
	var r2 := TownBank.rec_of(c.v)
	TownBank.deposit(r2, TownBank.cfg_of({"kind": "bank"}), String(bank["sid"]), 10, 10, _day())
	told.clear()
	Defeat.pay({"coin_taken": 40, "outcome": &"robbed"}, c.v.session, _slot())
	await _days(1)
	c.gate("BC7", word.size() == 1 and not String(word[0]).contains("{") and _written("gone on the road").size() == 1, "the morning after he hears where coin is safe; one who keeps an account does not", str(word))
	quit(await c.end("BANK AND COLLECTOR"))
