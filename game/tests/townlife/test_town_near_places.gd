extends SceneTree
## Cloud CT (lead, 25 December): the three places of the near country as the owner meets them. New Journey as it stands (no rule
## changed) on one seed; by keys to the board of each place and to every house with a purpose there, at eleven in the morning, and
## once more to the small place after dusk. Prints the table docs/cloud/ct/NEAR_PLACES.md is made of.
##   NP0  New Journey boots the near country, with places in it
##   per place (a, b, c):
##   NPx1 what he needs is there and named: a bed, a meal, a forge, a market, a healer in every one; in a village and up the law or
##        the nearest that has it by name; in a town and up all eight
##   NPx2 every house with a purpose opens its own card at the key, with keeper, hours and words
##   NPx3 at every one that is open he can do something, and what he tries first works
##   NPx4 the board on the square answers the key, its rows mark the house on his map, and it says what sells where
##   NPx5 the word is kept, and names another town than the one he stands in: what the board says a good costs and fetches is what the stalls ask and give for the first
##   NP6  the smallest place without an inn, purse empty, after dusk: an hour's wood for a bed, and he wakes in the morning
##   NP7  the lands tell: what a place lives by is cheap there, and in one of the others it fetches more than it cost
##   NP8  Belorgard's shopkeeper says what sells where too
##   planted: NP1p a place without its smith and shop has no forge; NP7p by the history alone what a place lives by is not cheap in all
## Said plainly: he runs in a straight line (town_drive.gd), the hour is set by the wait's own rule, his purse is filled for the doors.
##   godot --headless --path game --script res://tests/townlife/test_town_near_places.gd -- seed=1 [preset=free_cities] [doors=0: NP6 to NP8 alone]

const LJ := preload("res://tests/life/life_journey.gd")
const TD := preload("res://tests/townlife/town_drive.gd")
const NEED := {"hamlet": ["bed", "meal", "smith", "market", "healer"], "village": ["bed", "meal", "smith", "market", "healer"],
	"town": ["bed", "meal", "smith", "market", "healer", "law", "temple"]}

var D: RefCounted = null
var v: LivingValley = null
var tl: TownLife = null
var checks := 0
var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


## Lets the hours go by until `hour` (the wait's own rule).
func _to(hour: float) -> void:
	var min_left := int(fposmod(hour - TownLife.hour_of(v), 24.0) * 60.0)
	ValleyOrientation.pass_minutes(v, min_left)
	await D.frames(30)


func _close() -> void:
	for id: String in ["back", "leave"]:
		if tl.card_open():
			await D.click(id)
	if tl.card_open():
		await D.press(&"ui_cancel")


## The key at `at`, until the card's title holds `title`. "" or what is wrong.
func _key_at(at: Vector3, title: String) -> String:
	var pr := ""
	for i in 4:
		await D.go_to({"pos": at})
		pr = D.prompt()
		await D.press(&"interact")
		if tl.card_open() and String(tl.last_card.get("title", "")) == title:
			return ""
		await _close()
		if not tl.card_open():
			await D.press(&"ui_cancel")
		await D.frames(60)
	return "'%s' said '%s', card '%s'" % [title, pr, tl.last_card.get("title", "")]


## The first plain thing on the open card that works.
func _do_one(b: Dictionary) -> String:
	for cid: String in Array(D.card_ids()):
		var e := TownModel.act_by_id(b, cid.substr(4)) if cid.begins_with("act:") else {}
		if not e.is_empty() and String(e.get("role", "")) == "acts" and TownModel.minutes_of(e["act"], 720) <= 20 and String((e["act"] as Dictionary).get("handler", "")) == "" \
				and not str(e["act"]).contains('"sleep"') and await D.click(cid):
			return cid if bool(tl.last_outcome.get("ok", false)) else ""
	if Array(D.card_ids()).has("buy") and await D.click("buy"):
		for cid2: String in Array(D.card_ids()):
			if cid2.begins_with("buy:") and not (TownModel.row_of(b, cid2.substr(4)).get("use", {}) as Dictionary).has("sleep") and await D.click(cid2):
				return cid2 if bool(tl.last_outcome.get("ok", false)) else ""
	for cid3: String in Array(D.card_ids()):
		if cid3.begins_with("act:") and await D.click(cid3):
			return cid3 if bool(tl.last_outcome.get("ok", false)) else ""
	return ""


## What stands at the counter by the people's own day: the hours of 9, 13, 17, 21 at which one of the house's people is within 9 m.
func _there(b: Dictionary, rosters: Dictionary) -> String:
	var names: Array = (b["staff"] as Array).map(func(x: Dictionary) -> String: return String(x["name"]))
	var out := PackedStringArray()
	for h: int in rosters:
		for r: Dictionary in rosters[h]:
			if String(r["name"]).replace("~", "").replace("  ", " ") in names and (r["spot"] as Vector2).distance_to(Vector2(b["pos"].x, b["pos"].z)) < 9.0:
				out.append(str(h) if String(r["name"]).replace("~", "").replace("  ", " ") == String(b["keeper"]) else "(%d)" % h)
				break
	if out.is_empty():
		for h2: int in rosters:
			if (rosters[h2] as Array).any(func(r2: Dictionary) -> bool: return String(r2["name"]).replace("~", "").replace("  ", " ") in names):
				return "elsewhere"
		return "nobody of this place"
	return "/".join(out)


func _run() -> void:
	var seed_v := 1
	var knobs := {}
	var doors := true
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seed="):
			seed_v = int(a.get_slice("=", 1))
		elif a.begins_with("preset="):
			knobs["preset"] = a.get_slice("=", 1)
		elif a == "doors=0":
			doors = false
	D = TD.new(self, "town_near_places_%d" % seed_v)
	var j: Dictionary = await D.boot("", seed_v, knobs)
	v = D.v
	var recs: Array = SettlementServices.design_of(v).settlement_recs.duplicate() if bool(j.get("ok", false)) and SettlementServices.design_of(v) != null else []
	_gate("NP0", recs.size() >= 2, "New Journey, seed %d: the near country with %d places" % [seed_v, recs.size()],
		str(recs.map(func(r: Dictionary) -> String: return "%s, %s, %d houses" % [r["name"], r.get("tier", ""), (r["buildings"] as Array).size()])))
	if recs.is_empty():
		await _end()
		return
	tl = ValleyLife.of(v).provider("townlife") as TownLife
	var orient := ValleyOrientation.of(v)
	if orient != null:
		orient.choose("skip")
	v.session.surfaces.credit_coin(v.local_slot, 3000)      # scaffolding: a purse for the doors
	await D.frames(20)
	var tags := "abcd"
	for i in recs.size() if doors else 0:
		await _place(tags[i], recs[i])
	_lands(recs)
	await _small(recs)
	await _home()
	await _end()


func _place(tag: String, rec: Dictionary) -> void:
	var sid := "s%d" % int(rec["settlement_id"])
	var town := tl.town_of(v, sid)
	var bs := TownBoard._houses(tl, v, sid)
	var tier := String(rec.get("tier", "hamlet"))
	var c: Vector2 = rec["pos"]
	await D.run_to(LJ.ground(v, Vector3(c.x, 0.0, c.y)))
	await _to(11.0)
	print("PLACE %s | %s | %s of the %s | %s | lives by %s | %d houses" % [tag, rec["name"], tier, rec["culture"], rec.get("biome", ""), ", ".join(PackedStringArray(town["trades"])), (rec["buildings"] as Array).size()])
	var missing: Array = []
	var named := true
	for r: Dictionary in (TownBoard.doc()["find"] as Array):
		var h := TownBoard.house_for(bs, r)
		if h.is_empty():
			var other := TownBoard.nearest_with(tl.towns(v), town, r)
			print("  NEED %s | none | nearest %s" % [r["id"], other if other != "" else "nowhere"])
			if String(r["id"]) in (NEED.get(tier, NEED["town"]) as Array):
				missing.append(r["id"])
			named = named and (other != "" or String(r["id"]) != "law" or tier == "hamlet")
		else:
			print("  NEED %s | %s | %s" % [r["id"], h["name"], h["kind"]])
	_gate("NP%s1" % tag, missing.is_empty() and named, "%s: what a traveller needs is there, or he is told where" % rec["name"], str(missing))
	if tag == "a":
		var less := bs.filter(func(x: Dictionary) -> bool: return not (String(x["kind"]) in ["smith", "armourer", "general_shop"]))
		_gate("NP1p", TownBoard.house_for(less, TownBoard._row("smith")).is_empty(), "planted: without its smith and its shop it has no forge")
	var crowd := SettlementTalk.crowd_of(v)
	var rosters := {}
	for h2: int in [9, 13, 17, 21]:
		rosters[h2] = crowd.roster_at(h2 * 60.0).filter(func(x: Dictionary) -> bool: return String(x["settlement"]) == String(rec["id"])) if crowd != null else []
	var wrong: Array = []
	var idle: Array = []
	for b: Dictionary in bs:
		if TownLife.hour_of(v) > 14.0:
			await _to(11.0)
		var why := await _key_at(b["pos"], String(b["name"]))
		if why == "" and (String(tl.last_card.get("subtitle", "")).find(String(b["keeper"])) < 0 or String(tl.last_card.get("body", "")).strip_edges() == ""):
			why = "%s: no keeper or no words" % b["name"]
		if why != "":
			wrong.append(why)
			continue
		var what := ""
		var n := 0
		if tl.is_open_now(v, b):
			var c2: Array = tl.last_card.get("choices", [])
			n = c2.filter(func(x: Dictionary) -> bool: return bool(x.get("enabled", true)) and String(x["id"]) != "leave").size()
			what = await _do_one(b)
			if what == "":
				idle.append(String(b["name"]))
		print("  HOUSE %s | %s | %s | %s | %s | %s | %d" % [b["kind"], b["name"], b["keeper"], TownBoard.hours_words(TownModel.hours_of(b)), _there(b, rosters), what if what != "" else "shut", n])
		await _close()
	_gate("NP%s2" % tag, wrong.is_empty(), "%s: each of %d doors opens its own card" % [rec["name"], bs.size()], str(wrong))
	_gate("NP%s3" % tag, idle.is_empty(), "%s: something to do at every open one" % rec["name"], str(idle))
	await _board(tag, rec, sid)


func _board(tag: String, rec: Dictionary, sid: String) -> void:
	var mine := TownBoard.boards(SettlementServices.design_of(v)).filter(func(b: Dictionary) -> bool: return String(b["sid"]) == sid)
	var said := ""
	if mine.is_empty():                       # no board on this square: a keeper is asked
		var b0: Dictionary = TownBoard._houses(tl, v, sid)[0]
		said = await _key_at(b0["pos"], String(b0["name"]))
		said = "" if said == "" and await D.click("about:town") else "no way to ask"
	else:
		said = await _key_at(Vector3(mine[0]["pos"].x, 0.0, mine[0]["pos"].y), TownBoard.word("title", {"town": rec["name"]}))
	if said != "":
		_gate("NP%s4" % tag, false, "%s: the board answers" % rec["name"], said)
		return
	print("  BOARD %s | %s" % [tl.last_card["title"], str((tl.last_card["facts"] as Array).map(func(f: Dictionary) -> String: return "%s: %s" % [f["k"], f["v"]]))])
	var found: bool = await D.click("board:find")
	found = found and await D.click("board:go:market")
	var pin := preload("res://quests/quest_goal.gd").pin(v, v.local_slot)
	var market := TownBoard.house_for(TownBoard._houses(tl, v, sid), TownBoard._row("market"))
	var marked := not pin.is_empty() and Vector2(pin["pos"].x, pin["pos"].z).distance_to(Vector2(market["pos"].x, market["pos"].z)) < 1.0
	await D.click("board:read" if not mine.is_empty() else "back")
	if mine.is_empty():
		await D.click("about:town")
	var told: bool = await D.click("board:trade")
	print("  TRADE %s" % String(tl.last_card["body"]).replace("\n\n", " "))
	_gate("NP%s4" % tag, found and marked and told, "%s: %s; a house marked, trade told" % [rec["name"], "the board on the square" if not mine.is_empty() else "no board, a keeper asked"], str(pin))
	var tr := TownBoard.trade_of(tl, v, sid)
	var kept := true
	for w: String in ["carry", "bring"]:
		var t: Dictionary = tr[w]
		if t.is_empty():
			continue
		var at: Array = []                    # the stalls by their own markets, wherever he stands; the home town as its waystone has it
		for x: String in [sid, String(t["sid"])]:
			at.append(TownBoard.prices(tl, v, x, StringName(t["id"])) if x == TownLife.VALLEY_SID else [v.session.surfaces.buy_price_for(v.local_slot, StringName(t["id"]), tl.market_of(v, {"sid": x})),
				v.session.surfaces.sell_price_for(v.local_slot, StringName(t["id"]), tl.market_of(v, {"sid": x}))])
		var ask: int = at[0][0] if w == "carry" else at[1][0]
		var give: int = at[1][1] if w == "carry" else at[0][1]
		kept = kept and String(t["other"]) != String(rec["name"])
		kept = kept and ask == int(t["cost"]) and give == int(t["fetch"]) and String(tl.last_card["body"]).contains(str(give))
	_gate("NP%s5" % tag, kept, "%s: the stalls' own prices are what is told" % rec["name"], str([tr["carry"], tr["bring"]]))
	await _close()


func _lands(recs: Array) -> void:
	for planted: bool in [false, true]:
		LandWorth.planted_blind = planted
		var out: Array = []
		var pays := 0
		for r: Dictionary in recs:
			var m := SettlementServices.open_market(v.session.surfaces, r, v.session.chronicle, v.session)
			for g: String in (r["goods"] as Array):
				if ValleySurfaces.BASE_PRICES.has(StringName(g)):
					var cost := v.session.surfaces.buy_price(StringName(g), m)
					if float(cost) > 0.86 * float(ValleySurfaces.BASE_PRICES[StringName(g)]):
						out.append("%s: %s %d" % [r["name"], g, cost])
					for o: Dictionary in recs:
						if o != r and v.session.surfaces.sell_price(StringName(g), SettlementServices.open_market(v.session.surfaces, o, v.session.chronicle, v.session)) > cost:
							pays += 1
							break
		if planted:
			print("  planted, by the history alone: not cheap where it is made: %s; pays elsewhere for %d of %d" % [str(out), pays, recs.size()])
		else:
			_gate("NP7", out.is_empty() and pays >= recs.size() - 1, "what a place lives by is cheap there, and pays elsewhere", "%s; %d of %d" % [str(out), pays, recs.size()])
	LandWorth.planted_blind = false


func _small(recs: Array) -> void:
	var least := {}
	var b := {}
	for r: Dictionary in recs:
		var h := TownBoard.house_for(TownBoard._houses(tl, v, "s%d" % int(r["settlement_id"])), TownBoard._row("bed"))
		if not (String(h["kind"]) in ["inn", "slum_lodging"]) and (least.is_empty() or (r["buildings"] as Array).size() < (least["buildings"] as Array).size()):
			least = r
			b = h
	if least.is_empty():
		print("  every place has an inn here: no favour is needed")
		return
	var c: Vector2 = least["pos"]
	await D.run_to(LJ.ground(v, Vector3(c.x, 0.0, c.y)))
	await _to(20.5)
	var purse := TownLife.money_of(v.session, v.local_slot)
	v.session.surfaces.credit_coin(v.local_slot, -purse)
	var why := await _key_at(b["pos"], String(b["name"]))
	var row := ""
	for id: String in Array(D.card_ids()):
		if id.begins_with("service:bed"):
			row = id
	var day := TownLife.today(v)
	var slept: bool = why == "" and row != "" and await D.click(row) and await D.click("service:bed:favour")
	await D.frames(60)
	_gate("NP6", slept and TownLife.today(v) == day + 1 and TownLife.hour_of(v) < 9.0 and TownLife.money_of(v.session, v.local_slot) == 0, "%s, without a copper: wood split at %s, and morning" % [least["name"], b["name"]],
		"%s; row '%s', day %d to %d, %.1f h, purse %d" % [why, row, day, TownLife.today(v), TownLife.hour_of(v), TownLife.money_of(v.session, v.local_slot)])


func _home() -> void:
	var shop := {}
	for b: Dictionary in TownBoard._houses(tl, v, TownLife.VALLEY_SID):
		if String(b["kind"]) == "general_shop":
			shop = b
	await D.run_to(shop["pos"], Vector3.INF, 3.0)
	await _to(11.0)
	var why := await _key_at(shop["pos"], String(shop["name"]))
	var ok: bool = why == "" and await D.click("board:trade")
	_gate("NP8", ok and (tl.last_card["body"] as String).length() > 20, "%s in the home town says what sells where" % shop["keeper"], why if why != "" else String(tl.last_card.get("body", "")).replace("\n\n", " "))


func _end() -> void:
	print("TOWN NEAR PLACES: %d/%d passed" % [checks - fails, checks])
	if D != null:
		await D.finish()
	quit(1 if fails > 0 else 0)
