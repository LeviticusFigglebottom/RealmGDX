extends SceneTree
## Cloud T, the country's own row beside test_errands_walked and test_q6_morning_errand (Belorgard's people): somebody of the next town
## asks something of him, and he does it. New Journey, no rule touched; a run, E, the cards' buttons, F5 and F9.
##   CE1  in the next town a house tells him what a neighbour is short of, by the neighbour's name, by a day, for a sum
##   CE2  he takes it: it is his word now, and F5 and F9 keep it; in another town they know it is owed elsewhere
##   CE3  with too little in his pack it cannot be handed over
##   CE4  he buys what is wanted at the stalls and shops of that town or of the country, or has it (STAGED when nobody sells it), and
##        gives it: the sum is his, the goods are gone, once
##   CE5  the day after next the house says what came of it
##   CE6  PLANTED: handed over twice it would pay twice; the second time there is nothing to give it for
##   godot --headless --path game --script res://tests/country/test_country_errand.gd

const CR := preload("res://tests/country/country_rows.gd")

var c: RefCounted = null


func _initialize() -> void:
	_run.call_deferred()


func _order() -> Dictionary:
	return ValleyLand.of(c.v)._ensure_slot(c.slot()).get("order", {})


func _page() -> String:
	return String(c.tl().last_card.get("body", "")) + " | " + c.card_text()


## The buyer's page of `b`: true when it is up.
func _ask(b: Dictionary) -> bool:
	return await c.knock(b) and await c.D.click("service:buyer")


func _run() -> void:
	c = CR.new()
	if not await c.begin(self, "country_errand"):
		quit(await c.end("COUNTRY ERRAND"))
		return
	c.money(400)
	await c.pass_to_hour(10.0)
	# The first town whose buyer has somebody asking today; a day later he asks again.
	var recs: Array = SettlementServices.design_of(c.v).settlement_recs.filter(func(r: Dictionary) -> bool: return int(r.get("settlement_id", 0)) != 0)
	recs.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return c.off(x) < c.off(y))
	var town: Dictionary = {}
	var b: Dictionary = {}
	var words := ""
	for day in 3:
		for rec: Dictionary in recs.slice(0, 2):
			b = c.serves(rec, "buyer")
			if b.is_empty():
				continue
			await c.into(rec)
			if await _ask(b) and c.row("service:buyer:take") != "":
				town = rec
				words = _page()
				break
			await c.leave()
		if not town.is_empty():
			break
		await c.pass_to_hour(9.9 if c.hour() > 10.0 else 10.0)
	var o := _order().duplicate()
	if not c.gate("CE1", not town.is_empty() and String(o.get("who", "")) != "" and words.contains(String(o["who"])) and not words.contains("{"), "in %s somebody is short of something" % town.get("name", "no town"), words.left(400)):
		quit(await c.end("COUNTRY ERRAND"))
		return
	var took: bool = await c.D.click("service:buyer:take")
	await c.leave()
	await c.save_load()
	var kept := _order().duplicate()
	var other: Dictionary = {}
	for rec: Dictionary in recs:
		if int(rec["settlement_id"]) != int(town["settlement_id"]) and not (c.serves(rec, "buyer") as Dictionary).is_empty() and other.is_empty():
			other = rec
	c.gate("CE2", took and int(kept.get("taken", 0)) == 1 and int(kept.get("sid", 0)) == int(town["settlement_id"]) and kept["good"] == o["good"] and int(kept["qty"]) == int(o["qty"]), "his word is given and kept by F5 and F9", str(kept))
	var good := StringName(String(o["good"]))
	var sf: Object = c.v.session.surfaces
	var have: int = sf.goods_of(c.slot(), good)
	var gave_short := false
	if await _ask(b):
		gave_short = have < int(o["qty"]) and await c.D.click("service:buyer:give")
	await c.leave()
	c.gate("CE3", have < int(o["qty"]) and not gave_short and int(_order().get("taken", 0)) == 1, "with %d of %d %s nothing is handed over" % [have, int(o["qty"]), good])
	if not other.is_empty():
		await c.into(other)
		var said := ""
		if await _ask(c.serves(other, "buyer")):
			said = _page()
		await c.leave()
		c.gate("CE2b", said.contains(String(town["name"])) or said.contains(String(o["who"])), "in %s they know he has promised elsewhere" % other["name"], said.left(300))
		await c.into(town)
	var bought := await _buy(good, int(o["qty"]) - have, town)
	var goods0: int = sf.goods_of(c.slot(), good)
	if goods0 < int(o["qty"]):
		print("  STAGED: %d of %s, which no stall of %s sells enough of (he bought %d)" % [int(o["qty"]) - goods0, good, town["name"], bought])
		sf.credit_goods(c.slot(), good, int(o["qty"]) - goods0) if sf.has_method(&"credit_goods") else ValleyLand.of(c.v)._give(c.slot(), good, int(o["qty"]) - goods0)
		goods0 = sf.goods_of(c.slot(), good)
	var hours_off: bool = not c.tl().is_open_now(c.v, b)
	if hours_off:
		await c.pass_to_hour(10.0)
	var p0: int = c.purse()
	var gave: bool = await _ask(b) and await c.D.click("service:buyer:give")
	var told := _page()
	await c.D.frames(4)
	var paid: int = c.purse() - p0
	c.gate("CE4", gave and paid > 0 and goods0 - int(sf.goods_of(c.slot(), good)) == int(o["qty"]), "he hands it over: %d for %d of %s" % [paid, int(o["qty"]), good], told.left(300))
	var p1: int = c.purse()
	var twice: bool = c.row("service:buyer:give") != "" and await c.D.click("service:buyer:give")
	c.gate("CE6", not twice and c.purse() == p1, "planted: a second time there is nothing to give it for")
	await c.leave()
	var after := ""
	for _d in 4:
		await c.pass_to_hour(9.9 if c.hour() > 10.0 else 10.0)
		if await _ask(b):
			after = _page()
		await c.leave()
		if after.contains(String(o["who"])):
			break
	c.gate("CE5", after.contains(String(o["who"])), "days later the house says what came of it", after.left(300))
	quit(await c.end("COUNTRY ERRAND"))


## Buys `n` of `good` at the town's stalls, by their cards. How many he got.
func _buy(good: StringName, n: int, rec: Dictionary) -> int:
	var got := 0
	var svc := SettlementServices.of(c.v)
	for pt: Dictionary in SettlementServices.points_of(SettlementServices.design_of(c.v), SettlementServices.kit_of(c.v)):
		if String(pt["kind"]) != "stall" or int((pt["rec"] as Dictionary)["settlement_id"]) != int(rec["settlement_id"]) or got >= n:
			continue
		await c.walk_and_press(pt["pos"], 1.0)
		while svc.is_card_open() and got < n and await c.D.click("buy:" + String(good)):
			got += 1
		svc.close_card()
		if c.tl().card_open():
			await c.leave()
	return got
