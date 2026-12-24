extends "res://scenes/valley/n/tests/test_n_week_e2e.gd"
## Lane N with W (QA AUDIT_5 no. 9: "dear grain never comes down again"). It does, over a month, and nobody said so. New
## Journey; the tithe granary is burnt (by code), then the days pass and the stall is asked every second one.
##   BE01 BEFORE   before the fire nobody speaks of bread coming down
##   BE02 DEAR     after it grain costs at least DEAR times what it did
##   BE03 SAID     while it is still dear and falls, the keeper says so on the stall's own card
##   BE04 TRUE     he never says it on a day when grain costs more than it did when he was last asked
##   BE05 DOWN     before WATCH_DAYS days are out grain costs no more than twice what it did, and the talk of it is over
##   BE06 PLANTED  the rule turned round (a price that rises taken for one that falls) is caught by BE04's own count
##   WK06 ERRORS   0 script errors
## Run: godot --headless --fixed-fps 60 --path game --script res://scenes/valley/n/tests/test_n_bread_eases_e2e.gd

const WATCH_DAYS := 90      # on next6 grain is still twice its base on day 60; how long it should last is the lead's to say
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
			return {"easing": text.contains("coming down at last"), "ratio": float(g["index_ratio"]), "trend": float(g["trend"]), "cp": v.session.surfaces.buy_price(&"grain"), "text": text}
	return {}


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
	var keeper := int(v.session.deeds.store.person_by_key(&"wendel_marsh"))
	var before := await _ask(keeper)
	_ok("BE01", "before the fire nobody speaks of bread coming down", not before.is_empty() and not bool(before["easing"]), "ratio %.2f, trend %.2f" % [float(before.get("ratio", 0.0)), float(before.get("trend", 0.0))])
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
		print("      day %d: grain %.2f of its base (%d cp), trend %+.3f%s" % [2 * d + 2, r["ratio"], r["cp"], r["trend"], ", 'coming down'" if r["easing"] else ""])
	var top := 0.0
	for r: Dictionary in rows:
		top = maxf(top, float(r["ratio"]))
	var said := rows.filter(func(r: Dictionary) -> bool: return bool(r["easing"])).size()
	_ok("BE02", "the fire makes grain dear", bool(burnt.get("ok", false)) and top >= float(before["ratio"]) * DEAR, "%.2f before, %.2f at the top" % [before["ratio"], top])
	_ok("BE03", "the keeper says that it comes down while it does", said >= 2, "on %d of %d days asked" % [said, rows.size()])
	var false_words := lies(rows, func(r: Dictionary) -> bool: return bool(r["easing"]))
	_ok("BE04", "and never when it went up", said > 0 and false_words == 0, "%d" % false_words)
	_ok("BE05", "it comes down again, and then he speaks of it no more", float(rows[-1]["ratio"]) <= maxf(1.5, float(before["ratio"]) * 2.0) and not bool(rows[-1]["easing"]), "%.2f on day %d" % [rows[-1]["ratio"], WATCH_DAYS])
	_ok("BE06", "planted: the rule turned round is caught", lies([before] + rows, func(r: Dictionary) -> bool: return float(r["ratio"]) >= 1.5 and float(r["trend"]) >= 0.04) > 0)
	_ok("WK06", "0 script errors", trap.count == 0, "\n".join(trap.lines))
	print("test_n_bread_eases_e2e: %d passed, %d failed" % [_passed, _failed])
	await LJ.finish(self, j)
	quit(_failed)
