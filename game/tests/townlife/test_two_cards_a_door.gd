extends SceneTree
## A shop's door in the country has two cards a step apart: the house's own and the plain goods sold there. Which one the key opens
## hangs on the side he comes from (seed 6, Brannan's Livery: from the north it sold him fish and would not take his horse). Each leads to
## the other (cloud X). By the key and the cards' rows, from New Journey, three shops walked up to from eight sides each.
##   TC1  from every side the key opens a card of that door
##   TC2  whichever comes up, the house's own card is a row away; PLANTED: a goods card without the row is caught
##   TC3  and from the house's card the goods are a row away, and one thing can be bought
##   STAGED: the peoples and sizes of the three places (as the services gate does), the hour, the purse
##   godot --headless --path game --script res://tests/townlife/test_two_cards_a_door.gd

const LC := preload("res://tests/life/life_country.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const Lab := preload("res://world/settlement/tools/town_lab.gd")

const StallHand := preload("res://tests/life/stall_hand.gd")
var c: RefCounted = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func _own(b: Dictionary) -> bool:
	return c.tl().card_open() and String(c.tl().last_card.get("title", "")).contains(String(b["name"]))


func _goods() -> bool:
	return (c.D.card_ids() as PackedStringArray).has("evening:counter")


func _away() -> void:
	StallHand.shut(c.v)                  # (the goods lie in the stall's window now, and it stays up till it is shut)
	SettlementServices.of(c.v).close_card()
	c.tl().put_down()
	await c.D.frames(3)


func _run() -> void:
	SettlementPlanner.tool_tiers = [2, 1, 2]
	SettlementPlanner.tool_facts = ["town:clanfolk", "village:fenfolk", "town:wellfolk"].map(func(p: String) -> Dictionary: return Lab.facts_of(p))
	c = LC.new()
	c.gate("TC0", await c.boot_seed(self, "two_cards", 6, {}), "New Journey with the near country")
	await c.pass_to_hour(10.0)
	c.tl().pay(c.v, 300)
	var rec: Dictionary = (SettlementServices.design_of(c.v).settlement_recs as Array).filter(func(r: Dictionary) -> bool: return String(r["id"]) == "settlement_hamlet_1")[0]
	await c.into(rec)
	var shops: Array = c.tl().businesses(c.v).filter(func(b: Dictionary) -> bool:
		return String(b["sid"]) == "s%d" % int(rec["settlement_id"]) and c.tl().is_open_now(c.v, b) and not TownLife.wares_at(c.v, b).is_empty())
	shops.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a["kind"]) == "stable" and String(b["kind"]) != "stable")
	var none: Array = []
	var no_way: Array = []
	var no_goods: Array = []
	var goods_first := 0
	var house_first := 0
	var bought := 0
	for b: Dictionary in shops.slice(0, 3):
		for side in 8:
			var p: Vector3 = b["pos"]
			LJ.stand(c.v, p + Vector3(sin(side * PI / 4.0), 0.0, cos(side * PI / 4.0)) * 1.4, p)
			await c.D.wait_ground()
			LJ.face(c.v, p)
			await c.D.frames(3)
			await c.D.press(&"interact")
			await c.D.frames(3)
			var at := "%s from %d" % [b["name"], side * 45]
			if _goods():
				goods_first += 1
				await c.D.click("evening:counter")
				await c.D.frames(3)
				if not _own(b):
					no_way.append("%s: %s" % [at, String(c.tl().last_card.get("title", "")) if c.tl().card_open() else str(c.D.card_ids())])
			elif _own(b):
				house_first += 1
			else:
				none.append("%s: %s" % [at, c.v.interact_prompt()])
			if _own(b):
				if not await c.D.click("wares") or not _goods():
					no_goods.append(at)
				elif bought == 0:
					var p0: int = c.purse()
					for id: String in c.D.card_ids():
						if id.begins_with("buy:") and await c.D.click(id):
							break
					bought = p0 - c.purse()
			await _away()
	c.gate("TC1", shops.size() >= 3 and none.size() <= 4 and goods_first + house_first >= 20, "from the sides of three shops the key opens the one card or the other",
		"%d times the goods, %d times the house, else %s" % [goods_first, house_first, str(none)])
	# Which card comes first hangs on where a house's goods lie: on batch 11's ground the house's own came from all 24 sides (31 December). So the
	# way from the goods is asked for by itself, whichever the key found.
	var pt := TownLife.wares_at(c.v, shops[0])
	SettlementServices.of(c.v).open_stall_card(pt)
	await c.D.frames(3)
	if not _goods() or not await c.D.click("evening:counter"):
		no_way.append("the goods card of %s" % shops[0]["name"])
	await c.D.frames(3)
	if not _own(shops[0]):
		no_way.append("%s: the row leads elsewhere" % shops[0]["name"])
	await _away()
	(pt["stall"] as Dictionary)["building"] = ""                     # PLANTED: a goods card that does not know its house
	SettlementServices.of(c.v).open_stall_card(pt)
	await c.D.frames(3)
	var blind := not _goods()
	await _away()
	c.gate("TC2", no_way.is_empty() and blind, "from the goods the house's own card is a row away; PLANTED: a card without the row is caught", "%s, planted %s" % [str(no_way), blind])
	c.gate("TC3", no_goods.is_empty() and bought > 0, "from the house's card the goods are a row away", "%s, paid %d" % [str(no_goods), bought])
	SettlementPlanner.tool_tiers = []
	SettlementPlanner.tool_facts = []
	quit(await c.end("TWO CARDS"))
