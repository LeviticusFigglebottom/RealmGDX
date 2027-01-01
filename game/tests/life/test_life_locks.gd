extends SceneTree
## Locks by the means of whoever owns them (cloud X, docs/cloud/x/stealth.md; ledger A30), from New Journey, by keys (walk up, crouch held,
## interact) and the cards' own buttons (life_country.gd and town_drive.gd say what is a player command). STAGED: the hours (the call every wait in the
## game ends in); that the watch is put off once a charge has been read (so that the story goes on); in LK9 how well the smith thinks of him (30, a month's
## custom); in LK8 how many picks he has left. Nothing about the catches, the dice or who sees is staged.
##   LK0  New Journey boots
##   LK1  by night the shop's back door has a fine lock and the bakery's a plain one: said on the row, and other to pick (three catches in seven places, two in five)
##   LK2  the plain one picked unseen, by what each try tells: a thing off the shelf, marked, and a share of the till in his purse; half an hour; nobody charged
##   LK3  bounded: no second door the same night, and this one not again for four days, told in days; then it is locked anew and can be tried
##   LK4  F5 and F9 keep it: which lock is out of his reach and what its keeper has still to miss
##   LK5  the keeper finds it some hours later and cannot say who
##   LK6  the fine one by its key: slipped off the hook by day (its dice may fail: then he is caught at it, once), turned by night: no pick, no sound
##   LK7  the alms box in broad day before eyes, broken: charged, and shut to him
##   LK8  a lock lost: with wrong tries only it goes stiff for the night, a pick snaps, nothing is taken
##   LK9  the smith lends his spare key: he lets himself in after hours and buys; then he robs the house with it and the smith knows
##   LK10 in a town of the country: a back door broken, loud; its people hear it, or the house wakes; or, unheard, the town misses it
##   LK11 the hooded man buys the lot
##   LK12 PLANTED FAULTS: with every lock plain the shop's says plain; with an emptied house full again he could go on all night
##   LK14 the strongbox behind the stall: its key lifted from its owner's pocket opens it
##   LK13 zero script errors
##   godot --headless --path game --script res://tests/life/test_life_locks.gd

const LC := preload("res://tests/life/life_country.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const _Log := preload("res://ai/tests/ai_test_log.gd")

var c: RefCounted = null
var told: Array = []
var _log: _Log = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func say(what: String) -> void:
	print("  [d%d %02d:%02d] %s" % [c.tick() / 1440, int(c.hour()), int(fposmod(c.hour(), 1.0) * 60.0), what])


func slot() -> int:
	return c.v.local_slot


func locks() -> RefCounted:
	return c.tl().handlers["locks"]


func biz(kind: String, sid := "valley") -> Dictionary:
	for b: Dictionary in c.tl().businesses(c.v):
		if String(b["kind"]) == kind and String(b["sid"]) == sid:
			return b
	return {}


func row_of(id: String) -> Dictionary:
	for ch: Dictionary in (c.tl().last_card.get("choices", []) as Array):
		if String(ch["id"]) == id:
			return ch
	return {}


func body() -> String:
	return String(c.tl().last_card.get("body", ""))


func eyes() -> int:
	var pr: ValleyDeedsPresenter = c.v._deeds_presenter()
	var dl: ValleyDeeds = c.v.session.deeds
	return CrimeWitness.witnesses(dl.store, dl.person_of(slot()), 0, c.v.player_actor.global_position, pr.observers(), pr._los).size()


## Up to the door of `b`, and its card by the interact key.
func to_door(b: Dictionary, low := false) -> bool:
	for _i in 6:
		await c.D.click("leave")
		Input.action_release(&"crouch")
		await c.D.go_to(b)
		if low:
			Input.action_press(&"crouch")
			await c.seconds(0.3)
		await c.D.press(&"interact")
		await c.D.frames(3)
		if c.tl().card_open() and String((c.tl()._talk as Dictionary).get("bid", "")) == String(b["bid"]):
			return true
		say("at %s the key brought up %s" % [b["name"], str(c.D.card_ids())])
		await c.D.click("leave")
		await c.seconds(1.0)
	return false


## Picks the open lock's card, halving the places by what each try tells; he waits while anybody would see. How many tries, -1 when it ended without opening.
func pick(b: Dictionary, act: String) -> int:
	var places := Array(c.D.card_ids()).filter(func(id: String) -> bool: return id.begins_with("locks:try:")).size()
	var lo := 0
	var hi := places - 1
	var not_here := {}
	for t in range(1, 40):
		for _w in 400:
			if eyes() == 0:
				break
			await c.D.frames(20)
		if not "locks:break" in c.D.card_ids():
			if not await to_door(b, true) or not await c.D.click(act):
				return -1
			if "locks:take" in c.D.card_ids():
				return t
		var open_at := range(lo, hi + 1).filter(func(p: int) -> bool: return not not_here.has(p))
		var at: int = open_at[open_at.size() / 2] if not open_at.is_empty() else (lo + hi) / 2
		if not await c.D.click("locks:try:%d" % at):
			return -1
		var said := body()
		say("place %d of %d: %s" % [at + 1, places, said.right(110)])
		if "locks:take" in c.D.card_ids():
			return t
		if not "locks:break" in c.D.card_ids():
			return -1
		if said.contains("further to the right"):
			lo = at + 1
		elif said.contains("further to the left"):
			hi = at - 1
		elif said.contains("false catch"):
			not_here[at] = true
			lo = maxi(lo, at - 1)
			hi = mini(hi, at + 1)
		elif not said.contains("snaps"):
			lo = 0
			hi = places - 1
			not_here = {}
		if lo > hi:
			lo = 0
			hi = places - 1
	return -1


func marked() -> Array:
	return c.law().stolen_goods(slot()).map(func(g: Dictionary) -> String: return String(g["name"]))


func charges() -> int:
	return c.law().open_charges(slot()).size()


## Whether the owner herself would notice him now (others may: then he has the key and a charge with it).
func she_sees(id: int) -> bool:
	var pr: ValleyDeedsPresenter = c.v._deeds_presenter()
	var dl: ValleyDeeds = c.v.session.deeds
	return not CrimeWitness.witnesses(dl.store, dl.person_of(slot()), 0, c.v.player_actor.global_position,
		pr.observers().filter(func(o: Dictionary) -> bool: return int(o["id"]) == id), pr._los).is_empty()


func out_rows() -> String:
	var rows: Dictionary = TownLifeLog.of(c.v.session).part(slot(), "locks").get("rows", {})
	var ks: Array = rows.keys()
	ks.sort()
	return str(ks.map(func(k: String) -> Array: return [k, int(rows[k]["day"]), int(rows[k]["out"]), String(rows[k]["why"])]))


func put_off() -> void:
	await c.D.click("arrest:pay")
	c.law().answer_all(slot())
	Input.action_release(&"crouch")


func _run() -> void:
	_log = _Log.new()
	OS.add_logger(_log)
	c = LC.new()
	if c.gate("LK0", await c.boot_seed(self, "life_locks", 11, {}), "New Journey boots"):
		c.v.hud.shown_hook = func(t: String) -> void:
			told.append(t)
			say("TOLD: %s" % t)
		await _story()
	Input.action_release(&"crouch")
	var errs := _log.errors.size()
	c.gate("LK13", errs == 0, "zero script errors", str(_log.errors.slice(0, 3)))
	OS.remove_logger(_log)
	quit(await c.end("LIFE LOCKS"))


func _story() -> void:
	c.v.set_live_weather("clear")
	var tl: TownLife = c.tl()
	var shop := biz("general_shop")
	var bakery := biz("bakery")
	var smith := biz("smith")
	var shrine := biz("temple")
	say("shop %s, bakery %s, smith %s, shrine %s" % [shop.get("name"), bakery.get("name"), smith.get("name"), shrine.get("name")])

	# ---- LK1: two sorts of lock
	await c.pass_to_hour(22.5)
	await to_door(shop, true)
	var hint_f := String(row_of("act:break_in").get("hint", ""))
	await c.D.click("act:break_in")
	var ids_f: PackedStringArray = c.D.card_ids()
	var body_f := body()
	say("%s: %s | %s" % [shop["name"], hint_f, c.card_text().left(500)])
	await c.D.click("back")
	await c.D.click("leave")
	await to_door(bakery, true)
	var hint_p := String(row_of("act:break_in").get("hint", ""))
	await c.D.click("act:break_in")
	var ids_p: PackedStringArray = c.D.card_ids()
	var body_p := body()
	say("%s: %s | %s" % [bakery["name"], hint_p, c.card_text().left(500)])
	var n_f := Array(ids_f).filter(func(i: String) -> bool: return i.begins_with("locks:try:")).size()
	var n_p := Array(ids_p).filter(func(i: String) -> bool: return i.begins_with("locks:try:")).size()
	c.gate("LK1", hint_f.contains("A fine lock") and hint_p.contains("A plain lock") and n_f == 7 and n_p == 5 and body_f.contains("three catches") and body_p.contains("two catches")
		and "locks:break" in ids_f and "locks:break" in ids_p, "a fine lock and a plain one, told and felt", "%d and %d places" % [n_f, n_p])

	# ---- LK2: the plain one, picked
	var st0: Dictionary = tl.state_of(c.v, bakery).duplicate(true)
	var c0: int = c.purse()
	var m0 := marked().size()
	var t0: int = c.tick()
	var n0 := charges()
	var tries := await pick(bakery, "act:break_in")
	var low: bool = c.v.player_actor.crouched
	var inside := body()
	for _w in 400:
		if eyes() == 0:
			break
		await c.D.frames(20)
	await c.D.click("locks:take")
	var st1: Dictionary = tl.state_of(c.v, bakery)
	var got: int = c.purse() - c0
	say("inside: %s | after: %s | marked %s" % [inside, body().left(300), str(marked())])
	c.gate("LK2", tries > 0 and low and got > 0 and got == int(st0["till"]) - int(st1["till"]) and got <= 20 and str(st0["stock"]) != str(st1["stock"]) and marked().size() == m0 + 1 and c.tick() - t0 >= 30
		and charges() == n0, "the plain lock picked in %d tries, unseen, and he stayed down: goods marked, coin out of the till, no charge" % tries, "%d coppers, %s" % [got, str(marked())])

	# ---- LK3a: no second door tonight, and not this one
	var again := row_of("act:break_in")
	await c.D.click("leave")
	await to_door(shop, true)
	var second := row_of("act:break_in")
	var forced: Dictionary = tl.do_act(c.v, shop, "break_in")
	await c.D.click("leave")

	# ---- LK4: saved and loaded
	Input.action_release(&"crouch")
	var rec0 := out_rows()
	var miss0: int = (c.law().thief(slot())["missing"] as Array).size()
	await c.save_load()
	c.v.hud.shown_hook = func(t: String) -> void:
		told.append(t)
		say("TOLD: %s" % t)
	tl = c.tl()
	var after: String = locks().refusal(c.v, biz("bakery"), TownModel.break_in()["act"])
	c.gate("LK4", miss0 == 1 and (c.law().thief(slot())["missing"] as Array).size() == 1 and after.contains("4 days") and out_rows() == rec0,
		"saved and loaded: the new lock and what is still to be missed", "%s | %s" % [after, str(c.law().thief(slot())["missing"])])

	# ---- LK5: missed
	var said0 := told.size()
	await c.pass_to_hour(7.5)
	await c.seconds(2.0)
	var found := told.slice(said0).filter(func(t: String) -> bool: return t.contains("found the lock forced"))
	c.gate("LK5", found.size() == 1 and charges() == n0, "its keeper finds it, and cannot say who", str(found))

	# ---- LK3b: four days
	await c.pass_to_hour(22.5)
	await to_door(biz("bakery"), true)
	var next := row_of("act:break_in")
	await c.D.click("leave")
	for _d in 3:
		await c.pass_to_hour(22.0)
		await c.pass_to_hour(22.5)
	await to_door(biz("bakery"), true)
	var later := row_of("act:break_in")
	await c.D.click("leave")
	Input.action_release(&"crouch")
	c.gate("LK3", not bool(again.get("enabled", true)) and not bool(second.get("enabled", true)) and String(second.get("hint", "")).contains("tried tonight") and not bool(forced.get("ok", true))
		and not bool(next.get("enabled", true)) and String(next.get("hint", "")).contains("3 days") and bool(later.get("enabled", false)),
		"no second door that night, not this one for four days, then again", "%s | %s | %s" % [second.get("hint"), next.get("hint"), later.get("hint")])

	# ---- LK6: the key to the fine one
	shop = biz("general_shop")
	var slips := 0
	var caught := 0
	var key := ""
	for _d in 14:
		await c.pass_to_hour(12.2)
		if not tl.is_open_now(c.v, shop):
			continue
		if tl.banned(tl.state_of(c.v, shop)):
			shop = smith          # no welcome there any more: the smith's lock is as fine
			if tl.banned(tl.state_of(c.v, shop)):
				break
			continue
		await to_door(shop)
		if row_of("locks:hook").is_empty():
			say("no hook at %s: %s" % [shop["name"], str(c.D.card_ids())])
			continue
		slips += 1
		await c.D.click("locks:hook")
		say("the hook: %s" % body().left(260))
		key = locks().holds(c.v, shop)
		if key != "":
			break
		caught += 1
		await put_off()
		await c.D.click("leave")
	var once: bool = key != "" and row_of("locks:hook").is_empty()
	await c.D.click("leave")
	await c.pass_to_hour(22.5)
	await to_door(shop, true)
	await c.D.click("act:break_in")
	var picks: int = ValleyThiefLife.picks_left(c.v)
	var dur: int = ValleyThiefLife._heist(c.v).get_slot_state(slot())["pick_durability_milli"]
	n0 = charges()
	var turned: bool = await c.D.click("locks:key")
	var open_by_key: bool = "locks:take" in c.D.card_ids()
	for _w in 400:
		if eyes() == 0:
			break
		await c.D.frames(20)
	await c.D.click("locks:take")
	say("with the key: %s" % body().left(300))
	c.gate("LK6", key == "taken" and once and turned and open_by_key and picks == ValleyThiefLife.picks_left(c.v) and dur == int(ValleyThiefLife._heist(c.v).get_slot_state(slot())["pick_durability_milli"])
		and locks().holds(c.v, shop) == "", "the key slipped off its hook (%d reaches, caught %d) opens the fine lock without a pick, and is no good afterwards" % [slips, caught], "%s, charges %d then %d" % [key, n0, charges()])
	await put_off()
	await c.D.click("leave")

	# ---- LK7: the alms box by day, broken before eyes
	for _d in 4:
		await c.pass_to_hour(11.5)
		if tl.is_open_now(c.v, shrine):
			break
	n0 = charges()
	await to_door(shrine)
	say("the shrine: %s" % str(row_of("act:rob_box")))
	await c.D.click("act:rob_box")
	var alms: String = c.card_text().left(400)
	say(alms)
	c0 = c.purse()
	await c.D.click("locks:break")
	await c.D.frames(4)
	say("broken: %s | charges %d -> %d" % [body().left(300), n0, charges()])
	var l7: Dictionary = locks().last.duplicate()
	c.gate("LK7", alms.contains("The alms box") and alms.contains("plain lock") and (bool(l7.get("caught", false)) or bool(l7.get("seen", false))) and charges() > n0 and c.purse() <= c0,
		"the alms box broken by day: he is caught at it and charged", "%s, %d charges" % [str(l7), charges() - n0])
	await put_off()
	await c.D.click("leave")

	# ---- LK8: a lock lost
	await c.pass_to_hour(22.5)
	var stable := biz("stable")
	for kind: String in ["stable", "guard_tower", "bakery"]:
		stable = biz(kind)
		await to_door(stable, true)
		if bool(row_of("act:break_in").get("enabled", false)):
			break
		await c.D.click("leave")
	var h := ValleyThiefLife._heist(c.v)
	(h._slots[slot()]["pick_inventory"] as Dictionary)["iron_pick"] = 2      # STAGED: he has two left, and the one in hand is worn
	h._slots[slot()]["pick_durability_milli"] = 300
	await c.D.click("act:break_in")
	c0 = c.purse()
	m0 = marked().size()
	var snapped := false
	var stiff := false
	var bad := 0
	for _t in 14:
		for _w in 400:
			if eyes() == 0:
				break
			await c.D.frames(20)
		if not "locks:break" in c.D.card_ids():
			break
		var id: String = locks()._lock(c.v, stable, locks()._act)      # he tries where it surely is not: a clumsy hand
		var lk := h.get_lock_state(id)
		var pin: Dictionary = (lk["pins"] as Array)[int(lk["active_pin_index"])]
		var far := 0 if int(pin["sweet_spot_mdeg"]) > 90000 else ValleyThiefLife.places_of(String(lk["tier"])) - 1
		await c.D.click("locks:try:%d" % far)
		bad += 1
		snapped = snapped or body().contains("snaps")
		stiff = body().contains("stiff")
	var l8: Dictionary = locks().last.duplicate()
	var no_more := row_of("act:break_in")
	say("clumsy: %s | %s" % [body().left(260), str(no_more)])
	c.gate("LK8", snapped and (stiff and bad == 5 or bool(l8.get("caught", false))) and c.purse() == c0 and marked().size() == m0 and (no_more.is_empty() or not bool(no_more.get("enabled", true))),
		"wrong tries only: a pick snaps, the lock goes stiff (or the house wakes), nothing taken", "%d tries, stiff %s, caught %s" % [bad, stiff, l8.get("caught", false)])
	await put_off()
	await c.D.click("leave")

	# ---- LK9: a key lent
	var friend_of := smith if shop != smith else biz("bakery")
	for _d in 5:
		await c.pass_to_hour(10.5)
		if tl.is_open_now(c.v, friend_of):
			break
	tl.state_of(c.v, friend_of)["friend"] = 30          # STAGED: a month's custom
	await to_door(friend_of)
	var asks := row_of("locks:ask")
	await c.D.click("locks:ask")
	say("the spare key: %s" % body().left(300))
	var lent: String = locks().holds(c.v, friend_of)
	await c.D.click("leave")
	await c.pass_to_hour(22.5)
	await to_door(friend_of, true)
	var shut_now: bool = not tl.is_open_now(c.v, friend_of)
	c0 = c.purse()
	await c.D.click("buy")
	var bought := false
	for id2: String in c.D.card_ids():
		if id2.begins_with("buy:") and await c.D.click(id2):
			bought = c.purse() < c0
			break
	say("after hours: %s, %d -> %d" % [body().left(160), c0, c.purse()])
	await c.D.click("back")
	n0 = charges()
	await c.D.click("act:break_in")
	await c.D.click("locks:key")
	for _w in 400:
		if eyes() == 0:
			break
		await c.D.frames(20)
	await c.D.click("locks:take")
	say("with his key: %s" % body().left(400))
	var fr := int(tl.state_of(c.v, friend_of).get("friend", 0))
	c.gate("LK9", not asks.is_empty() and lent == "lent" and shut_now and bought and fr < 0 and locks().holds(c.v, friend_of) == "", "a friend's spare key lets him in to buy after hours; robbing the house with it costs him the friend",
		"regard %d, %s" % [fr, str(locks().last)])
	await put_off()
	await c.D.click("leave")

	# ---- LK11: the hooded man
	m0 = marked().size()
	await c.pass_to_hour(2.0)
	var fence: Vector3 = ValleyLawLife.of(c.v).places(c.v).fence
	await c.walk_and_press(fence, 1.0)
	c0 = c.purse()
	var had := marked()
	await c.D.click("fence_sell")
	c.gate("LK11", had.size() >= 2 and marked().is_empty() and c.purse() > c0, "the hooded man buys the lot", "%s for %d" % [str(had), c.purse() - c0])
	await c.D.click("leave")

	# ---- LK14: the key of the strongbox behind the stall, out of its owner's pocket
	var th := ValleyThiefLife.of(c.v)
	var res: ValleyResidents = c.v.ai_director.residents
	var owner_id := ValleyThiefLife.box_owner(c.v)
	var has_key := false
	var line14 := ""
	for at_h: float in [20.75, 21.5, 19.75, 20.75, 21.5, 19.75, 20.75, 21.5]:
		await c.pass_to_hour(at_h)
		var a: ValleyResidents.Agent = null
		for g: ValleyResidents.Agent in res.agents:
			if int(c.v.session.deeds.store.person_by_key(StringName(g.key))) == owner_id and g.phase == ValleyResidents.PH_AT:
				a = g
		if a == null:
			continue
		res.external_hold[a.eid] = true           # STAGED: she stands where she stands while he comes up (as test_life_lock_purse does)
		Input.action_press(&"crouch")
		await c.seconds(0.3)
		await LJ.walk_to(self, c.v, a.pos - Vector3(sin(a.yaw), 0.0, cos(a.yaw)) * 1.3, 0.0)
		LJ.face(c.v, a.pos)
		await c.seconds(0.3)
		for _w in 200:
			if not she_sees(owner_id):
				break
			await c.D.frames(20)
		say("behind her: crouched %s, %d see him, she herself %s, prompt %s" % [c.v.player_actor.crouched, eyes(), she_sees(owner_id), c.v.interact_prompt()])
		if she_sees(owner_id) or not "[@steal]" in c.v.interact_prompt():
			res.external_hold.erase(a.eid)
			Input.action_release(&"crouch")
			continue
		await c.D.press(&"steal")
		await c.D.frames(3)
		await c.D.click("lift:" + ValleyThiefLife.KEY)
		line14 = "%s (odds %.2f)" % [th.last_line, th.last_odds]
		res.external_hold.erase(a.eid)
		Input.action_release(&"crouch")
		say("her pocket: %s" % line14)
		has_key = int(c.law().thief(slot())["box_key"]) == int(c.law().thief(slot())["box_n"])
		await c.seconds(1.0)
		if has_key:
			break
		await put_off()
	await c.pass_to_hour(23.5)
	await LJ.walk_to(self, c.v, ValleyThiefLife.box_at(c.v), 1.2)
	await c.D.press(&"interact")
	await c.D.frames(3)
	var by_key: bool = await c.D.click("key")
	var opened14: bool = "take" in c.D.card_ids()
	await c.D.click("leave")
	c.gate("LK14", has_key and by_key and opened14, "the strongbox's key out of its owner's pocket opens it", line14)
	await put_off()

	# ---- LK12: planted
	await c.pass_to_hour(22.5)
	shop = biz("general_shop")
	var act: Dictionary = TownModel.break_in()["act"]
	var honest: String = locks().note(shop, act)
	locks().planted = "all_plain"
	var blind: String = locks().note(shop, act)
	locks().planted = ""
	var free: Array = []
	for how: String in ["", "free_again"]:
		locks().planted = how
		var b12 := biz("bakery") if friend_of != biz("bakery") else biz("stable")
		(TownLifeLog.of(c.v.session).part(slot(), "locks")["rows"] as Dictionary).clear()
		(TownLifeLog.of(c.v.session).slot(slot())["buffs"] as Dictionary).clear()
		tl.state_of(c.v, b12)["friend"] = 0
		locks()._act = act
		locks()._row(c.v, b12, act)["open"] = true
		tl._talk = b12
		locks()._take(tl, c.v, b12, tl.state_of(c.v, b12), locks()._row(c.v, b12, act))
		free.append(locks().refusal(c.v, b12, act))
	locks().planted = ""
	await c.D.click("leave")
	c.gate("LK12", honest.contains("fine") and blind.contains("plain") and String(free[0]) != "" and String(free[1]) == "", "PLANTED FAULTS: every lock plain, and a house full again at once, are both seen", "%s/%s, %s" % [honest, blind, str(free)])
	await put_off()

	# ---- LK10: in the country
	var town: Dictionary = c.nearest(["town", "city", "village"])
	await c.pass_to_hour(21.0)
	await c.into(town)
	await c.pass_to_hour(21.6)
	var sid := "s%d" % int(town["settlement_id"])
	var tiers := {}
	var done := false
	for b: Dictionary in tl.businesses(c.v):
		if String(b["sid"]) != sid:
			continue
		if locks()._has_door(tl, c.v, b):
			tiers[locks().tier_at(b)] = int(tiers.get(locks().tier_at(b), 0)) + 1
		if done or tl.is_open_now(c.v, b):
			continue
		if not await to_door(b) or not bool(row_of("act:break_in").get("enabled", false)):
			continue
		n0 = charges()
		var n10 := told.size()
		await c.D.click("act:break_in")
		say("%s: %s" % [b["name"], c.card_text().left(300)])
		await c.D.click("locks:break")
		await c.D.frames(4)
		var l10: Dictionary = locks().last.duplicate()
		if "locks:take" in c.D.card_ids():
			await c.D.click("locks:take")
			await c.D.frames(4)
		done = true
		var hurt := charges() - n0
		var loss: bool = (TownMemory.of(c.v.session).town(slot(), int(town["settlement_id"])).get(TownMemory.ALL, {}) as Dictionary).has("loss")
		say("broken: %s | %s | charges +%d, loss %s, told %s" % [str(l10), body().left(200), hurt, loss, str(told.slice(n10)).left(300)])
		c.gate("LK10", (bool(l10.get("caught", false)) or bool(l10.get("seen", false))) == (hurt > 0) and (hurt > 0 or loss), "in %s a back door is broken: heard and charged, or missed in the morning" % town["name"], str(l10))
	if not done:
		c.gate("LK10", false, "no shut house in %s" % town["name"])
	say("locks in %s: %s" % [town["name"], str(tiers)])
