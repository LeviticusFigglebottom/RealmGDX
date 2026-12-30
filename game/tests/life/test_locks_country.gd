extends SceneTree
## The two locks test_life_locks does not play (cloud X, ledger A30): the guild's strongbox and the vault of a rich family, in the
## near country, by the houses' own cards; New Journey.
##   LC1  the row opens the lock's card, which says of what sort it is; nothing is won or lost by opening it
##   LC2  tried place by place it opens, or he is caught at it: then the act's own cost, and no more of it that night
##   LC3  open, it holds what the house has; taken, it is in his pack or purse, marked, and the lock is a new one for days
##   LC4  PLANTED: with the lock's words of what lies in it left out of the act, there is nothing to take
##   STAGED: the picks, the hours, his regard put back after a catch so that the next night can be tried
##   godot --headless --path game --script res://tests/life/test_locks_country.gd [-- seed=N]

const LC := preload("res://tests/life/life_country.gd")

var c: RefCounted = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func _locks() -> Object:
	return c.tl().handlers["locks"]


func _act(b: Dictionary) -> Dictionary:
	return TownCatalog.kind(String(b["kind"]))["thief"]


func _open(b: Dictionary) -> bool:
	for _i in 4:
		c.tl().put_down()
		if c.tl().is_open_now(c.v, b):
			c.tl().open_card(c.v, b)
			await c.D.frames(4)
			if (c.D.card_ids() as PackedStringArray).has("act:" + String(_act(b)["id"])):
				return true
		await c.pass_to_hour(6.0)
		await c.pass_to_hour(10.0)
	return false


func _tries() -> Array:
	return Array(c.D.card_ids()).filter(func(id: String) -> bool: return id.begins_with("locks:try:"))


## One night after the other until it stands open: {open, nights, caught, card}.
func _pick(b: Dictionary) -> Dictionary:
	var out := {"open": false, "nights": 0, "caught": 0, "card": "", "still": true}
	for _n in 8:
		out["nights"] += 1
		if not await _open(b):
			return out
		var p0: int = c.purse()
		await c.D.click("act:" + String(_act(b)["id"]))
		await c.D.frames(3)
		if out["card"] == "":
			out["card"] = c.card_text()
			out["still"] = c.purse() == p0 and not _tries().is_empty()
		var tried := 0
		while tried < 40 and not (c.D.card_ids() as PackedStringArray).has("locks:take"):
			var t := _tries()
			if t.is_empty():
				break
			await c.D.click(String(t[tried % t.size()]))
			await c.D.frames(2)
			tried += 1
		if (c.D.card_ids() as PackedStringArray).has("locks:take"):
			out["open"] = true
			return out
		out["caught"] += int(bool(_locks().last.get("caught", false)))
		c.tl().put_down()
		c.law().answer_all(c.v.local_slot)                            # STAGED: the next night is not the watch's
		c.v._deeds_presenter().close_card()
		c.life().close_card()
		c.tl().state_of(c.v, b)["friend"] = 0
		await c.pass_to_hour(6.0)
		await c.pass_to_hour(10.0)
	return out


func _run() -> void:
	c = LC.new()
	var seed_val := 1
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seed="):
			seed_val = a.trim_prefix("seed=").to_int()
	c.gate("LC0", await c.boot_seed(self, "locks_country", seed_val, {}), "New Journey with the near country")
	await c.pass_to_hour(10.0)
	var houses := {}
	for b: Dictionary in c.tl().businesses(c.v):
		if String(b["kind"]) in ["guildhall", "churchyard"] and not houses.has(b["kind"]) and _locks().is_lock(_act(b)):
			houses[String(b["kind"])] = b
	if not c.gate("LC0b", not houses.is_empty(), "a guildhall or a churchyard with a lock", str(houses.keys())):
		quit(await c.end("LOCKS COUNTRY"))
		return
	for kind: String in houses:
		var b: Dictionary = houses[kind]
		_picks()
		var r := await _pick(b)
		var sort: String = _locks().tier_at(b)
		c.gate("LC1 " + kind, bool(r["still"]) and String(r["card"]).contains("A %s lock" % sort), "its card says of what sort it is, and opening it costs nothing", "%s: %s" % [b["name"], String(r["card"]).left(260)])
		c.gate("LC2 " + kind, bool(r["open"]) and int(r["caught"]) <= int(r["nights"]), "picked in the end", "%d nights, caught %d times" % [r["nights"], r["caught"]])
		var act := _act(b)
		var win: Array = (act["chance"] as Dictionary)["win"]
		(act["chance"] as Dictionary)["win"] = []                         # PLANTED
		var none: Dictionary = _locks().holds_now(c.v, b, act)
		(act["chance"] as Dictionary)["win"] = win
		var has: Dictionary = _locks().holds_now(c.v, b, act)
		var p0: int = c.purse()
		var g0: int = c.law().stolen_goods(c.v.local_slot).size()
		await c.D.click("locks:take")
		await c.D.frames(3)
		var caught := bool(_locks().last.get("caught", false))
		var got: int = c.purse() - p0
		var more: int = c.law().stolen_goods(c.v.local_slot).size() - g0
		var shut: String = _locks().refusal(c.v, b, act)
		c.gate("LC3 " + kind, shut != "" and (caught or got == int(has["coin"]) and more >= mini(1, (has["goods"] as Dictionary).size())), "what lay in it is his, marked, and the lock is a new one",
			"%s, %d copper, %d marked, caught %s, '%s'" % [str(has), got, more, caught, shut])
		c.gate("LC4 " + kind, int(none["coin"]) == 0 and (none["goods"] as Dictionary).is_empty() and (int(has["coin"]) > 0 or not (has["goods"] as Dictionary).is_empty()), "PLANTED: an act that names nothing holds nothing")
		c.tl().put_down()
	quit(await c.end("LOCKS COUNTRY"))


## STAGED: the picks he would have bought from the hooded man.
func _picks() -> void:
	ValleyThiefLife._heist(c.v).add_picks(c.v.local_slot, 12)
