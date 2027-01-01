extends "res://scenes/valley/n/tests/test_n_week_e2e.gd"
## Lane N with W (QA AUDIT_5 no. 9: "dear grain never comes down again"). It does, over a month, and nobody said so. New
## Journey; the tithe granary is burnt (by code), then the days pass and the stall is asked every second one.
##   BE01 BEFORE   before the fire nobody speaks of bread coming down
##   BE02 DEAR     after it grain costs at least DEAR times what it did
##   BE03 SAID     while it is still dear and falls the stall's own card is never silent: he tells of the grain on its way,
##                  lost or come, else that it is coming down
##   BE04 TRUE     he never says it on a day when grain costs more than it did when he was last asked
##   BE05 DOWN     before WATCH_DAYS days are out grain costs no more than twice what it did, and the talk of it is over
##   BE07 CARTS    a ruler's grain (SIM_CONTRACT 20.21) is told of on the stall's card while it is on the road, with the town
##                  it comes from and the days, just as the Chronicle has it; lost and come are told too (rows made by hand)
##   BE06 PLANTED  the rule turned round (a price that rises taken for one that falls) is caught by BE04's own count
##   WK06 ERRORS   0 script errors
## Run: godot --headless --fixed-fps 60 --path game --script res://scenes/valley/n/tests/test_n_bread_eases_e2e.gd

const WATCH_DAYS := 50      # with the ruler's carts fair after about 30 days, without them still 1.8 times its base on day 90 (measured on next6)
const DEAR := 2.0


func _texts(node: Node, out: PackedStringArray) -> PackedStringArray:
	if node is Label or node is RichTextLabel:
		out.append(String(node.get(&"text")))
	for c: Node in node.get_children():
		_texts(c, out)
	return out


## What the keeper's card says, and the grain row of the Chronicle's board on that day.
func _ask(keeper: int) -> Dictionary:
	v.deeds_presenter.open_stall(keeper)
	await _frames(3)
	var text := " ".join(_texts(v.hud_orchestrator.interaction_card, PackedStringArray()))
	LJ.press_card(v, "leave")
	await _frames(3)
	var goods: Array = (v.session.chronicle.call(&"prices", v.session.active_settlement_id) as Dictionary).get("goods", [])
	for g: Dictionary in goods:
		if String(g.get("theme_id", "")) == "grain":
			var row := {"easing": text.contains("coming down at last"), "ratio": float(g["index_ratio"]), "trend": float(g["trend"]), "cp": v.session.surfaces.buy_price(&"grain"), "text": text, "cart": 0, "true": true}
			for c: Dictionary in v.session.chronicle.call(&"view").call(&"get_active_caravans"):
				if bool(c.get("relief", false)) and int(c["goal"]) == v.session.active_settlement_id:
					row["cart"] = int(c["home"])
					row["true"] = bool(row["true"]) and text.contains("grain on the road from")
			row["said"] = "road" if text.contains("grain on the road from") else ("lost" if text.contains("The wagons never got here") else ("came" if text.contains("Wagons came in from") else ("easing" if row["easing"] else "")))
			return row
	return {}


## The rule on rows made by hand: a cart on the road, one robbed, one come, one for another town, and old news.
func _run_rule() -> void:
	const T := 100 * 1440
	var kind := func(k: StringName) -> int: return PeopleEnums.EVENT_KINDS.find(k)
	var sent := {"kind": kind.call(&"Relief"), "subkind": 1, "place": 7, "tick": T - 3000, "actors": [{"id": 7}, {"id": 9}, {"id": 55}, {"id": 1001}]}
	var came := sent.merged({"subkind": 2, "tick": T - 100}, true)
	var lost := {"kind": kind.call(&"CaravanLost"), "place": 9, "tick": T - 200, "actors": [{"id": 9}, {"id": 8}, {"id": 1001}]}
	var cart := {"relief": true, "goal": 7, "home": 9, "arrive": T + 2000}
	var said := func(carts: Array, evs: Array) -> String:
		var x := ValleyEconomyNews.relief(carts, evs, 7, T)
		return "%s %d %d" % [x["what"], x["from"], x["days"]]
	var got: Array = [said.call([cart], [sent]), said.call([], [sent, lost]), said.call([], [sent, came]), said.call([cart.merged({"goal": 8}, true), cart.merged({"relief": false}, true)], []),
		said.call([], [sent, lost.merged({"tick": T - 8000}, true)]), said.call([], [lost]), said.call([cart], [sent, lost])]
	_ok("BE07", "the rule: on the road, robbed, come, another town's or a merchant's cart, old news, a loss that was no relief, another after a lost one",
		got == ["coming 9 2", "lost 9 0", "came 9 0", " 0 0", " 0 0", " 0 0", "coming 9 2"], str(got))


## Days on which "it is coming down" was said though grain cost more than when he was last asked.
static func lies(rows: Array, said: Callable) -> int:
	var k := 0
	for i in range(1, rows.size()):
		if bool(said.call(rows[i])) and float(rows[i]["ratio"]) > float(rows[i - 1]["ratio"]) * 1.02:
			k += 1
	return k


func _run() -> void:
	print("test_n_bread_eases_e2e: bread after the granary's fire")
	var j := await _boot("bread")
	if v == null:
		_ok("BOOT", "New Journey reaches the valley", false)
		quit(1)
		return
	_run_rule()
	var keeper := int(v.session.deeds.store.person_by_key(&"wendel_marsh"))
	var before := await _ask(keeper)
	_ok("BE01", "before the fire nobody speaks of bread coming down", not before.is_empty() and not bool(before["easing"]), "ratio %.2f, trend %.2f" % [float(before.get("ratio", 0.0)), float(before.get("trend", 0.0))])
	ValleyRegard.planted_blind = true          # the fire is to be somebody else's: whom the watch looks for, an honest stall tells nothing but that
	var burnt := v.session.deeds.burn_granary(v.local_slot, ValleyDeeds.GRANARY_POS + Vector3(-4.0, 0.0, 1.0), [], Callable(), true)
	var rows: Array = []
	for d in WATCH_DAYS / 2:
		ValleyOrientation.pass_minutes(v, 2880)
		await _frames(4)
		for _i in 4:                       # who came to the door meanwhile is no part of this
			if v._is_any_modal_open() and LJ.press_card(v, "leave"):
				await _frames(3)
		rows.append(await _ask(keeper))
		var r: Dictionary = rows[-1]
		print("      day %d: grain %.2f of its base (%d cp), trend %+.3f%s" % [2 * d + 2, r["ratio"], r["cp"], r["trend"], ", '%s'" % r["said"] if r["said"] != "" else ""])
	var top := 0.0
	for r: Dictionary in rows:
		top = maxf(top, float(r["ratio"]))
	var falls := rows.filter(func(r: Dictionary) -> bool: return float(r["ratio"]) >= 1.5 and float(r["trend"]) <= -0.04)
	var said := falls.filter(func(r: Dictionary) -> bool: return r["said"] != "").size()
	_ok("BE02", "the fire makes grain dear", bool(burnt.get("ok", false)) and top >= float(before["ratio"]) * DEAR, "%.2f before, %.2f at the top" % [before["ratio"], top])
	_ok("BE03", "while it is dear and falls the keeper has a word for it", falls.size() >= 2 and said == falls.size(), "on %d of %d such days; a silent one: %s" % [said, falls.size(), falls.filter(func(r: Dictionary) -> bool: return r["said"] == "").map(func(r: Dictionary) -> String: return String(r["text"]).left(420)).slice(0, 1)])
	var board := func(ratio: float, trend: float) -> bool: return ValleyEconomyNews.easing([{"theme_id": "grain", "index_ratio": ratio, "trend": trend}], "grain", 400)
	_ok("BE03", "the rule: dear and falling yes; dear and rising, dear and still, cheap and falling no", board.call(3.0, -0.1) and not board.call(3.0, 0.1) and not board.call(3.0, -0.01) and not board.call(1.2, -0.3))
	var false_words := lies(rows, func(r: Dictionary) -> bool: return bool(r["easing"]))
	_ok("BE04", "and he never says that it comes down when it went up", false_words == 0, "%d" % false_words)
	_ok("BE05", "it comes down again, and then he speaks of it no more", float(rows[-1]["ratio"]) <= 1.5 and not bool(rows[-1]["easing"]), "%.2f on day %d" % [rows[-1]["ratio"], WATCH_DAYS])
	var on_road := rows.filter(func(r: Dictionary) -> bool: return int(r["cart"]) != 0 and float(r["ratio"]) >= 1.5)
	if on_road.is_empty():
		print("      no ruler sent grain in this world")
	_ok("BE07", "whenever a ruler's grain is on the road the keeper tells of it", on_road.all(func(r: Dictionary) -> bool: return bool(r["true"])), "%d days with a cart on the road" % on_road.size())
	_ok("BE06", "planted: the rule turned round is caught", lies([before] + rows, func(r: Dictionary) -> bool: return float(r["ratio"]) >= 1.5 and float(r["trend"]) >= 0.04) > 0)
	_ok("WK06", "0 script errors", trap.count == 0, "\n".join(trap.lines))
	print("test_n_bread_eases_e2e: %d passed, %d failed" % [_passed, _failed])
	await LJ.finish(self, j)
	quit(_failed)
