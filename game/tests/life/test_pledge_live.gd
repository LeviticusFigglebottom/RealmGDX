extends SceneTree
## "Leave something for coin" (cloud X, docs/cloud/x/QUARTERS_TRADE.md part 2), by the houses' own cards; New Journey, the near country.
##   PL1  the pawnbroker has the row; where one is, the general shop has not; in a village without one the shop has
##   PL2  the thing is shown with its coin and its day before he lets go of it; then the coin is his and the thing off his body
##   PL3  after F5 and F9 it is still there; the day before its time he is told; fetched for the same copper it is the same thing
##   PL4  what is lent, marked, stolen or looked for by others cannot be left, and the card says why
##   PL5  its day past it hangs for sale, dearer; after as long again it is gone, and he is told
##   PL6  three things at most; no house gives more for a thing than a shop would pay, nor than it asks
##   STAGED: the things and the purse, the hours (ValleyOrientation.pass_minutes)
##   godot --headless --path game --script res://tests/life/test_pledge_live.gd [-- seed=N]

const LC := preload("res://tests/life/life_country.gd")

var c: RefCounted = null
var told: Array = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func _slot() -> int:
	return c.v.local_slot


func _led() -> ItemLedger:
	return c.v.session.m9_world.item_ledger


func _give(base: String, salt: int, wealth := "middling") -> int:
	var it := GearMaker.make(_led().data, base, GearMaker.context(c.v.session, 0, wealth, salt))
	return int(PlayerGear.of(c.v.session, _slot()).take_new(it, false).get("item_id", 0)) if it != null else 0


func _open(b: Dictionary) -> bool:
	c.tl().put_down()
	c.tl().open_card(c.v, b)
	await c.D.frames(4)
	return Array(c.D.card_ids()).has("pledge:open")


## The house's page; on its day of rest he comes the next day.
func _page(b: Dictionary) -> Array:
	for _i in 3:
		if await _open(b):
			break
		c.tl().put_down()
		await _days(1)
	await c.D.click("pledge:open")
	return c.tl().last_card.get("choices", [])


func _row(rows: Array, id: String) -> Dictionary:
	for r: Dictionary in rows:
		if String(r["id"]) == id:
			return r
	return {}


func _days(n: int) -> void:
	for _d in n:
		await c.pass_to_hour(6.0)
		await c.pass_to_hour(10.0)
		for _i in 10:
			for line: String in String(c.v.hud._status_toast_lbl.text).split("\n", false):
				if not told.has(line):
					told.append(line)
			await c.D.frames(3)


func _heard(a: String, b: String) -> String:
	for x: String in told:
		if x.contains(a) and x.contains(b):
			return x
	return ""


func _run() -> void:
	c = LC.new()
	var seed_val := 1
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seed="):
			seed_val = a.trim_prefix("seed=").to_int()
	c.gate("PL0", await c.boot_seed(self, "pledge", seed_val, {}), "New Journey with the near country")
	await c.pass_to_hour(10.0)
	var pawn := {}
	var shop_there := {}
	var village := {}
	for b: Dictionary in c.tl().businesses(c.v):
		if String(b["kind"]) == "pawnbroker" and pawn.is_empty():
			pawn = b
	for b2: Dictionary in c.tl().businesses(c.v):
		if String(b2["kind"]) == "general_shop":
			if not pawn.is_empty() and String(b2["sid"]) == String(pawn["sid"]):
				shop_there = b2
			elif String(b2["sid"]) != TownLife.VALLEY_SID:
				village = b2
	var at_pawn: bool = not pawn.is_empty() and await _open(pawn)
	var at_shop: bool = not shop_there.is_empty() and await _open(shop_there)
	var at_village: bool = not village.is_empty() and await _open(village)
	c.gate("PL1", at_pawn and not at_shop and at_village, "the pawnbroker lends on things, the shop beside it does not, a village's shop does", "pawnbroker %s in %s, its shop %s, village %s %s" % [at_pawn, pawn.get("town", "-"), at_shop, village.get("town", "-"), at_village])
	if pawn.is_empty():
		pawn = village

	# ---- left
	var gear := _give("arm.gloves", 77, "rich")
	var sum := _led().get_item(_slot(), gear).item_hash()
	var rows := await _page(pawn)
	print("    the page: ", c.card_text().left(900))
	var row := _row(rows, "pledge:show:%d" % gear)
	await c.D.click("pledge:show:%d" % gear)
	var shown: String = c.card_text()
	print("    on the counter: ", shown.left(700))
	var still := not _led().is_away(_slot(), gear)
	var p0: int = c.purse()
	var gave: bool = await c.D.click("pledge:leave:%d" % gear)
	var lent: int = c.purse() - p0
	print("    ", c.tl().last_outcome.get("text", ""))
	c.gate("PL2", not row.is_empty() and still and shown.contains("in 14 days") and not shown.contains("{") and gave and lent > 0 and _led().is_away(_slot(), gear) and String(row["text"]).contains("%d copper" % lent),
		"shown with its coin and its day, then left for %d copper" % lent, "%s | away %s" % [str(row), _led().is_away(_slot(), gear)])

	# ---- fetched
	c.tl().put_down()
	await c.save_load()
	var kept := _led().is_away(_slot(), gear) and TownPledge.rows(c.v.session, _slot()).size() == 1
	await _days(12)
	var early := _heard("still lies at", String(pawn["house"] if pawn.has("house") else pawn["name"]))
	await _days(1)
	var note := _heard("still lies at", String(pawn["name"]))
	print("    told: ", note)
	c.v.session.surfaces.credit_coin(_slot(), 200)
	c.v.session.reconcile_purses()
	pawn = c.tl().business(c.v, String(pawn["bid"]))
	await _page(pawn)
	var p1: int = c.purse()
	var got: bool = await c.D.click("pledge:back:%d" % gear)
	var again := _led().get_item(_slot(), gear)
	c.gate("PL3", kept and early == "" and note != "" and got and p1 - c.purse() == lent and again != null and not _led().is_away(_slot(), gear) and again.item_hash() == sum and TownPledge.rows(c.v.session, _slot()).is_empty(),
		"kept over F5 and F9, told the day before, fetched for the same copper, the same thing", "kept %s, early '%s', told '%s', paid %d" % [kept, early, note, p1 - c.purse()])

	# ---- what may not be left
	var loan := _give("arm.gloves", 81, "rich")
	_led().get_item(_slot(), loan).craft_spec[ValleyGear.LOAN_KEY] = "Edda"
	var keep := _give("arm.boots", 82, "rich")
	_led().get_item(_slot(), keep).craft_profile[SiteLootGrant.DB_KEY] = {"cls": "keepsake"}
	var rows2 := await _page(pawn)
	var r1 := _row(rows2, "pledge:show:%d" % loan)
	var r2 := _row(rows2, "pledge:show:%d" % keep)
	if r1.is_empty() or r2.is_empty():
		print("    rows: ", rows2)
	var sly: Dictionary = c.tl().choose(c.v, "pledge:leave:%d" % keep)
	c.gate("PL4", not r1.is_empty() and not bool(r1["enabled"]) and String(r1["hint"]).contains("Edda") and not r2.is_empty() and not bool(r2["enabled"]) and String(r2["hint"]) != "" and not bool(sly["ok"]) and not _led().is_away(_slot(), keep),
		"what is lent or looked for stays with him, and the card says why", "%s | %s" % [str(r1), str(r2)])
	_led().remove_item(_slot(), loan)
	_led().remove_item(_slot(), keep)

	# ---- its day past
	await _page(pawn)
	await c.D.click("pledge:show:%d" % gear)
	await c.D.click("pledge:leave:%d" % gear)
	c.tl().put_down()
	told.clear()
	await _days(16)
	var rows3 := await _page(pawn)
	var sale := _row(rows3, "pledge:back:%d" % gear)
	var worth := GearCatalog.price_cp(_led().get_item(_slot(), gear))
	c.tl().put_down()
	await _days(14)
	var gone := _heard("Somebody has bought", String(pawn["name"]))
	c.gate("PL5", String(sale.get("text", "")).contains("Buy") and String(sale.get("text", "")).contains(str(worth)) and gone != "" and _led().get_item(_slot(), gear) == null and TownPledge.rows(c.v.session, _slot()).is_empty(),
		"past its day it hangs for sale at its worth; two weeks later it is gone, and he is told", "%s | %s" % [str(sale), gone])

	# ---- bounds
	var ids: Array = []
	for i in 5:
		ids.append(_give(["arm.gloves", "arm.boots", "arm.gloves", "arm.boots", "arm.gloves"][i], 90 + i, "rich"))
	var dear: Array = []
	var trade := ItemTrade.open(c.v.session, _slot(), "market", int(String(pawn["sid"]).trim_prefix("s")))
	for iid: int in ids:
		var it := _led().get_item(_slot(), iid)
		if it != null and (TownPledge.offer(it, trade.pays(it), 9999) > trade.pays(it) or TownPledge.offer(it, trade.pays(it), 9999) >= trade.ask(it)):
			dear.append(iid)
	for iid2: int in ids:
		await _page(pawn)
		await c.D.click("pledge:show:%d" % iid2)
		await c.D.click("pledge:leave:%d" % iid2)
	var n := TownPledge.rows(c.v.session, _slot()).size()
	await _page(pawn)
	c.gate("PL6", n == 3 and dear.is_empty() and not Array(c.D.card_ids()).any(func(x: String) -> bool: return x.begins_with("pledge:show:")), "three things at most, and none for more than a shop pays", "%d left, too dear %s" % [n, str(dear)])
	quit(await c.end("PLEDGE"))
