extends SceneTree
## What a guild's badge is worth (cloud X, docs/cloud/x/QUARTERS_TRADE.md part 3), by the houses' own cards; New Journey, the near country.
##   GU1  a town's hall says whose it is and which shops are of the trade; two halls of one town are of two trades
##   GU2  before he joins no shop speaks of a member, and the hall's board is shut to him; dues are for those on the roll
##   GU3  joined: every row the badge changes says what anybody else pays, that is so to the copper, and shops of no guild of his are as before
##   GU4  the hall's board has a real order for goods; it pays better than the same order at the buyer's; brought, it is paid
##   GU5  after F5 and F9 he is on the roll still; when his year is over he is told, and pays like anybody
##   GU6  caught cheating he is off the roll for a season: dearer, said on the rows, not let in again; then he may come back
##   GU7  seen lifting something from a stall in the square whose goods are the trade's, by the stall's own card, he is off the roll too, and it
##        stands in his journal; PLANTED: goods of no hall's trade leave the roll as it was
##   STAGED: the purse, the goods for the order, the hours (ValleyOrientation.pass_minutes), the cheat's bad luck (its row's chance set to 0)
##   godot --headless --path game --script res://tests/life/test_guild_live.gd [-- seed=N]

const LC := preload("res://tests/life/life_country.gd")

var c: RefCounted = null
var told: Array = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func _slot() -> int:
	return c.v.local_slot


func _guild() -> TownGuild:
	return c.tl().handlers[TownGuild.PART]


func _purse(n: int) -> void:
	c.v.session.surfaces.credit_coin(_slot(), n - c.purse())
	c.v.session.reconcile_purses()


func _days(n: int) -> void:
	for _d in n:
		await c.pass_to_hour(6.0)
		await c.pass_to_hour(10.0)
		for _i in 10:
			for line: String in String(c.v.hud._status_toast_lbl.text).split("\n", false):
				if not told.has(line):
					told.append(line)
			await c.D.frames(3)


## Opens the card of `b`, on its day of rest the next day's.
func _open(b: Dictionary) -> bool:
	for _i in 3:
		c.tl().put_down()
		if c.tl().is_open_now(c.v, b):
			c.tl().open_card(c.v, b)
			await c.D.frames(4)
			return c.tl().card_open()
		await _days(1)
	return false


## The shelf and the scales of `b`: {row id: [price, hint]}.
func _prices(b: Dictionary) -> Dictionary:
	var out := {}
	if not await _open(b):
		return out
	for page: String in ["buy", "sell"]:
		if not await c.D.click(page):
			continue
		for r: Dictionary in c.tl().last_card.get("choices", []):
			var id := String(r["id"])
			if id.begins_with(page + ":"):
				var rx := RegEx.create_from_string("(\\d+) copper").search_all(String(r["text"]))
				out[id] = [int(rx.back().get_string(1)) if not rx.is_empty() else 0, String(r.get("hint", ""))]
		await c.D.click("back")
	c.tl().put_down()
	return out


## The rows where `now` differs from `was`, and what is wrong with what they say.
func _judge(was: Dictionary, now: Dictionary, member: bool) -> Array:
	var moved := 0
	var bad: Array = []
	for id: String in now.keys():
		if not was.has(id):
			continue
		var a := int(was[id][0])
		var b := int(now[id][0])
		var says := String(now[id][1]).contains("Anybody else: %d copper" % a)
		if a != b:
			moved += 1
			var right := (b < a) == (member == id.begins_with("buy:"))
			if not says or not right:
				bad.append("%s %d -> %d '%s'" % [id, a, b, now[id][1]])
		elif String(now[id][1]).contains("Anybody else"):
			bad.append("%s %d promised for nothing '%s'" % [id, a, now[id][1]])
	return [moved, bad]


func _run() -> void:
	c = LC.new()
	var seed_val := 1
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seed="):
			seed_val = a.trim_prefix("seed=").to_int()
	c.gate("GU0", await c.boot_seed(self, "guild", seed_val, {}), "New Journey with the near country")
	await c.pass_to_hour(10.0)
	var by_town := {}
	for b: Dictionary in c.tl().businesses(c.v):
		if String(b["kind"]) == TownGuild.HALL:
			by_town[String(b["sid"])] = (by_town.get(String(b["sid"]), []) as Array) + [b]
	if by_town.is_empty():
		c.gate("GU1", false, "a guildhall in the near country")
		quit(await c.end("GUILD"))
		return
	var sid := String(by_town.keys()[0])
	for k: String in by_town.keys():
		if (by_town[k] as Array).size() > (by_town[sid] as Array).size():
			sid = k
	var trades: Array = []
	var says: Array = []
	for h: Dictionary in by_town[sid]:
		trades.append(String((_guild().halls(c.tl(), c.v, sid) as Dictionary).get(String(h["bid"]), "")))
		await _open(h)
		says.append(String(c.tl().last_card.get("body", "")))
		c.tl().put_down()
	print("    ", trades, "\n    ", "\n    ".join(PackedStringArray(says)))
	var hall: Dictionary = by_town[sid][0]
	var trade := String(trades[0])
	var shop := {}
	var other := {}
	for b2: Dictionary in c.tl().businesses(c.v):
		if String(b2["sid"]) != sid or String(b2["kind"]) == TownGuild.HALL:
			continue
		if shop.is_empty() and String(b2["kind"]) in TownGuild.kinds_of(trade):
			shop = b2
		elif other.is_empty() and not trades.any(func(t: String) -> bool: return String(b2["kind"]) in TownGuild.kinds_of(t)) and not TownModel.rows_of(b2).is_empty():
			other = b2
	c.gate("GU1", not trades.has("") and trades.size() == TownGuild.halls_in(c.tl().businesses(c.v).filter(func(b3: Dictionary) -> bool: return String(b3["sid"]) == sid), []).size() and String(says[0]).contains(String(shop.get("name", "?")))
		and (trades.size() < 2 or trades[0] != trades[1]), "each hall says whose it is, no two the same", str(trades))

	# ---- before
	_purse(400)
	for g: String in ["iron", "timber", "cloth", "grain", "stone", "meat_fish"]:
		ValleyLand.of(c.v)._give(_slot(), StringName(g), 3)
	var was := await _prices(shop)
	var was_other := await _prices(other)
	var quiet := was.values().all(func(x: Array) -> bool: return not String(x[1]).contains("Anybody else"))
	await _open(hall)
	var board := {}
	for r: Dictionary in c.tl().last_card.get("choices", []):
		if String(r["id"]) == "service:buyer":
			board = r
	var p0: int = c.purse()
	await c.D.click("act:dues")
	var no_dues: bool = c.purse() == p0 and String(c.tl().last_outcome.get("text", "")).contains("Join first")
	c.gate("GU2", was.size() > 2 and quiet and not board.is_empty() and not bool(board["enabled"]) and no_dues, "nobody speaks of a member yet, the board is shut, dues are for members", "%d rows, board %s, %s" % [was.size(), str(board), c.tl().last_outcome.get("text", "")])

	# ---- on the roll
	await _open(hall)
	var joined: bool = await c.D.click("act:join")
	var said := String(c.tl().last_outcome.get("text", ""))
	print("    ", said)
	c.tl().put_down()
	var now := await _prices(shop)
	var now_other := await _prices(other)
	var j := _judge(was, now, true)
	var j2 := _judge(was_other, now_other, true)
	for id: String in now.keys().slice(0, 5):
		print("    %s: %s -> %s" % [id, was.get(id, []), now[id]])
	c.gate("GU3", joined and p0 - c.purse() == 50 and int(j[0]) > 0 and (j[1] as Array).is_empty() and int(j2[0]) == 0 and (j2[1] as Array).is_empty(),
		"at %s %d of %d prices are a member's, each says so rightly; at %s none" % [shop["name"], j[0], now.size(), other.get("name", "-")], "%s | %s" % [str(j[1]), str(j2)])

	# ---- the hall's orders
	var order := {}
	var body := ""
	for _i in 8:                         # some weeks nobody of the trade wants anything
		await _open(hall)
		await c.D.click("service:buyer")
		order = (ValleyLand.of(c.v)._ensure_slot(_slot()) as Dictionary).get("order", {})
		body = c.card_text()
		if not order.is_empty() and order.has("sid"):
			break
		await _days(1)
	print("    the board: ", body.left(400))
	var paid := false
	var got := 0
	if not order.is_empty():
		await c.D.click("service:buyer:take")
		ValleyLand.of(c.v)._give(_slot(), StringName(String(order["good"])), int(order["qty"]))
		var p1: int = c.purse()
		var pay := int(order["pay"])
		paid = await c.D.click("service:buyer:give")
		got = c.purse() - p1
		paid = paid and got == pay
	c.tl().put_down()
	c.gate("GU4", not order.is_empty() and int(order.get("over", 0)) == 1 and paid, "a real order from the hall's board, brought and paid", "%s, %d copper" % [str(order), got])

	# ---- kept, and over
	await c.save_load()
	shop = c.tl().business(c.v, String(shop["bid"]))
	hall = c.tl().business(c.v, String(hall["bid"]))
	var kept := _guild().stands(c.tl(), c.v, shop) == 1
	var rolls := TownGuild.rolls(c.v.session, _slot())
	(rolls["%s|%s" % [sid, trade]] as Dictionary)["until"] = int(TownLife.today(c.v))      # STAGED: his year, not waited out
	told.clear()
	await _days(2)
	var over := (c.v.session.surfaces.player_state(_slot()).get("journal", []) as Array).map(func(jr: Dictionary) -> String: return String(jr.get("body", ""))).filter(func(x: String) -> bool: return x.contains("on the roll of"))
	c.gate("GU5", kept and over.size() == 1 and _guild().stands(c.tl(), c.v, shop) == 0, "on the roll after F5 and F9; its end is told once", "kept %s, %s" % [kept, str(over)])

	# ---- a cheat
	await _open(hall)
	await c.D.click("act:join")
	c.tl().put_down()
	var cheat: Dictionary = {}
	for a2: Dictionary in TownCatalog.kind(TownGuild.HALL).get("acts", []):
		if String(a2["id"]) == "outside_trade":
			cheat = a2
	var p: float = float((cheat["chance"] as Dictionary)["p"])
	(cheat["chance"] as Dictionary)["p"] = -9.0
	for _i2 in 12:                       # one time in twenty even the worst luck holds
		await _open(hall)
		await c.D.click("act:outside_trade")
		if _guild().stands(c.tl(), c.v, shop) < 0:
			break
		await _days(1)
	(cheat["chance"] as Dictionary)["p"] = p
	var struck := String(c.tl().last_outcome.get("text", ""))
	print("    ", struck)
	var out := await _prices(shop)
	var plain := {}
	for id2: String in out.keys():
		if id2.begins_with("buy:"):
			var rx2 := RegEx.create_from_string("Anybody else: (\\d+)").search(String(out[id2][1]))
			plain[id2] = [int(rx2.get_string(1)) if rx2 != null else int(out[id2][0]), ""]
	var j3 := _judge(plain, out, false)
	await _days(1)                       # one asks to join once a day
	await _open(hall)
	var p2: int = c.purse()
	await c.D.click("act:join")
	var refused: bool = c.purse() == p2 and String(c.tl().last_outcome.get("text", "")).contains("Not you")
	c.tl().put_down()
	(TownGuild.rolls(c.v.session, _slot())["%s|%s" % [sid, trade]] as Dictionary)["out"] = int(TownLife.today(c.v)) - 1      # STAGED: the season, not waited out
	await _days(1)
	await _open(hall)
	var back: bool = await c.D.click("act:join") and _guild().stands(c.tl(), c.v, shop) == 1
	c.tl().put_down()
	c.gate("GU6", struck.contains("struck you") and int(j3[0]) > 0 and (j3[1] as Array).is_empty() and refused and back, "caught cheating: dearer for a season, and said; not taken back before", "%s | refused %s, back %s" % [str(j3), refused, back])
	await _stall(sid, trade, shop)
	quit(await c.end("GUILD"))


func _stall(sid: String, trade: String, shop: Dictionary) -> void:
	var g := _guild()
	g.stall_robbed(c.tl(), c.v, sid, ["none of theirs"])
	var kept := g.stands(c.tl(), c.v, shop) == 1
	var mine: Array = ((TownGuild.cfg()["trades"] as Dictionary)[trade] as Dictionary)["goods"]
	var rec: Dictionary = (SettlementServices.design_of(c.v).settlement_recs as Array).filter(func(r: Dictionary) -> bool: return "s%d" % int(r.get("settlement_id", 0)) == sid)[0]
	await c.into(rec)
	var tried: Array = []
	var seen := false
	for pt: Dictionary in SettlementServices.points_of(SettlementServices.design_of(c.v), SettlementServices.kit_of(c.v)):
		if String(pt["kind"]) != "stall" or String(pt["settlement"]) != String(rec["id"]) or String(pt["seller"]) == "":
			continue
		var goods: Array = (pt["stall"] as Dictionary).get("goods", [])
		if not goods.any(func(x: Variant) -> bool: return mine.has(x)):
			tried.append("%s: %s" % [pt["seller"], str(goods)])
			continue
		var seq: int = c.v.session.deeds.next_seq()
		await c.walk_and_press(pt["pos"], 1.0)
		var ok: bool = await c.D.click("steal")
		await c.D.frames(6)
		SettlementServices.of(c.v).close_card()
		var last: Dictionary = (c.v.session.deeds.log as Array).back() if ok and c.v.session.deeds.next_seq() != seq else {}
		tried.append("%s: %s, %s, seen by %d" % [pt["seller"], str(goods), "stole" if not last.is_empty() else "no theft", (last.get("witnesses", []) as Array).size()])
		if g.stands(c.tl(), c.v, shop) < 0:
			seen = true
			break
	var told_so := (c.v.session.surfaces.player_state(_slot()).get("journal", []) as Array).any(func(jr: Dictionary) -> bool: return String(jr.get("body", "")).contains("struck you"))
	c.gate("GU7", kept and seen and told_so, "seen stealing from a stall of the trade he is off its roll, and reads it in his journal", "planted kept %s, journal %s; %s wants %s: %s" % [kept, told_so, trade, str(mine), str(tried)])
