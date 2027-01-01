extends "res://tests/w_travel/test_w_trading_days_live.gd"
## Cloud W: the things one saves for (TownSavedFor, docs/cloud/w/WORTH_WANTING.md), New Journey as it stands, by keys: the road post, E at a
## door, the card's buttons, F5 and F9. The purse, the hours waited and (from WW6 on) which things hang there are the test's.
##   WW1  the country has three to five things, none twice, each in a house that stands, and Belorgard's people know of one
##   WW2  who owns one in Belorgard says where it is made, and that house is on his map
##   WW3  there the keeper's card shows it; its page says the price and what is wanting, and does not sell without the coin
##   WW4  he sets his heart on it: told once when the purse is deep enough, not before
##   WW5  bought: the purse pays the price named and no more, the thing is his, and the row is gone or the next is on the bench
##   WW6  a cloak keeps the rain off only while it is worn; the boots, the scales and the staff do what their cards say
##   WW7  a share lays by its copper a day, ten days at the most, and pays once; a bed for life costs nothing; the saddle spares the horse
##   WW8  quick save and load keep all of it, and what hangs where
##   WW9  in a neighbour's place somebody owns one, speaks of it once, and can be asked
##   WW10 lane MQ's call: a knife called after its smith lies in his pack, a bed is his once, and an unknown gift is refused
##   WWp  planted: an item without its mark does nothing
##   godot --headless --path game --script res://tests/w_travel/test_w_saved_for_live.gd -- [seed=1]


var part: TownSavedFor = null


func _place_of(i: int) -> String:
	return "s%d" % int(v.session.valley_map.hamlets[i]["settlement_id"])


## The newest word of a wish in his journal.
func _wish() -> Dictionary:
	WordGiven.sync(v)
	var out := {}
	for e: Dictionary in v.session.quest_log.get_entries(v.local_slot):
		if String(e["quest_id"]).begins_with(WordGiven.QUEST + "wish_"):
			out = e
	return out


func _by_noon() -> void:
	var now := posmod(ValleyOrientation.visible_minute(v), 1440)
	if now < 9 * 60 or now > 15 * 60:
		ValleyOrientation.pass_minutes(v, posmod(10 * 60 - now, 1440))
		await _frames(40)


## E at the door of `b`, and its card. A shop's door in the country has two cards a step apart, its plain wares and the house's own, and
## the side he comes from decides (cloud X, 1922745c6a, lets each lead to the other): where the key says the wares, he steps round.
func _door(b: Dictionary) -> bool:
	for k in 4:
		if tl.card_open():
			return true
		if k == 0:
			await D.go_to(b)
		else:
			var at: Vector3 = b["pos"]
			var me := (v.player_actor as Node3D).global_position - at
			await D.run_to(at + Vector3(me.x, 0.0, me.z).normalized().rotated(Vector3.UP, [0.0, 0.9, -1.8, 2.6][k]) * 1.4, at)
		await D.press(&"interact")
		await D.frames(4)
		if tl.card_open():
			return true
		print("    no card at %s (%s): '%s', he stands at %s; %s" % [b.get("name", "?"), b["pos"], v.interact_prompt(), v.player_actor.global_position,
			str(v.interact_candidates().filter(func(c: Dictionary) -> bool: return (c["pos"] as Vector3).distance_to(v.player_actor.global_position) < 5.0).map(func(c: Dictionary) -> Array: return [c.get("id", c.get("kind")), c["pos"], c.get("bias_deg", 0.0), c.get("reach")])).left(1600)])
		await D.press(&"ui_cancel")
		await D.frames(20)
	return false


func _body() -> String:
	return str(tl.last_card.get("body", ""))


func _choice(id: String) -> Dictionary:
	for c: Dictionary in tl.last_card.get("choices", []):
		if String(c["id"]) == id:
			return c
	return {}


## What hangs in the place `sid` from now on (the test's own word, by the way a journey keeps it).
func _hang(sid: String, ids: Array) -> void:
	var rec := TownSavedFor._rec(v)
	for k: String in (rec["has"] as Dictionary).keys():
		rec["has"][k] = (rec["has"][k] as Array).filter(func(x: Variant) -> bool: return not ids.has(x))
	rec["has"][sid] = ids.duplicate()
	part._has_key = ""


## Buys thing `id` at `sid` by the card, the purse filled for it: [ok, copper paid].
func _buy_there(sid: String, id: String) -> Array:
	_set_purse(v, int(SavedFor.thing(id)["price"]) + 40)
	await _frames(2)
	if not await _door(TownSavedFor.house_of(tl, v, sid, id)):
		return [false, 0]
	var p0 := _purse()
	var ok: bool = await D.click(TownSavedFor.PREFIX + "see:" + id) and await D.click(TownSavedFor.PREFIX + "buy:" + id)
	await D.frames(4)
	return [ok, p0 - _purse()]


func _run() -> void:
	D = TD.new(self, "w_saved_%d" % seed_v)
	var j: Dictionary = await D.boot("", seed_v)
	v = D.v
	if not bool(j.get("ok", false)) or v.world.region == null:
		_gate("WW0", false, "New Journey lays the near country", str(j))
		quit(1)
		return
	v.world.arrival_timeout_s = 300.0
	tl = ValleyLife.of(v).provider("townlife") as TownLife
	part = TownSavedFor.of(v)
	var orient := ValleyOrientation.of(v)
	if orient != null:
		orient.choose("skip")
	sf = v.session.surfaces
	ValleyMounts.of(v).grant_horse(0, "bramble", "earned")
	await _frames(40)
	await _by_noon()
	await _want()
	print("SAVED FOR LIVE: %d passed, %d failed" % [_passed, _failed])
	await D.finish()
	quit(1 if _failed > 0 else 0)


func _want() -> void:
	var slot := v.local_slot
	var c := part.country(tl, v)
	var all: Array = []
	var homeless: Array = []
	for sid: String in c:
		for id: String in c[sid]:
			all.append(id)
			if TownSavedFor.house_of(tl, v, sid, id).is_empty():
				homeless.append(id)
		print("  %s: %s" % [tl.town_of(v, sid)["name"], ", ".join((c[sid] as Array).map(func(x: String) -> String: return "%s at %s, %d" % [x, TownSavedFor.house_of(tl, v, sid, x).get("name", "?"), SavedFor.thing(x)["price"]]))])
	var once := {}
	for id: String in all:
		once[id] = true
	var word := part.about_more(tl, v, TownLife.VALLEY_SID)
	_gate("WW1", all.size() >= 3 and all.size() <= 5 and once.size() == all.size() and homeless.is_empty() and not word.is_empty(), "the country has three to five things, none twice, each in a house that stands", "%s | %s" % [str(c), str(word)])
	# Who owns one in Belorgard: the talk itself, opened by his key.
	var talk := ValleyTalk.of(v)
	var who := String((SavedFor.doc()["home_owners"] as Array)[0])
	var r: Dictionary = talk.talk_to(v.session.deeds.person_by_key(who))
	var row: Array = (r.get("menu", []) as Array).filter(func(x: Dictionary) -> bool: return String(x["id"]) == TownSavedFor.PREFIX + "ask")
	var said: Dictionary = talk.choose(TownSavedFor.PREFIX + "ask") if not row.is_empty() else {}
	var home := part._owned_at_home(tl, v, who)
	var lines := " ".join((said.get("lines", []) as Array).map(func(l: Dictionary) -> String: return String(l["text"])))
	var hv := TownSavedFor.vars(tl, v, home["sid"], home["id"]) if not home.is_empty() else {}
	var pins: Array = MapKnowledge.of(v.session).world_pins(slot, 0)
	_gate("WW2", not home.is_empty() and lines.contains(String(hv["house"])) and lines.contains(str(hv["price"])) and pins.any(func(x: Dictionary) -> bool: return String(x["label"]).contains(String(hv["house"]))), "%s says where one gets it, and it is on his map" % who, "%s | %s | pins %s" % [lines, str(hv), str(pins).right(400)])
	talk.choose("farewell")
	await _frames(4)
	talk.close()
	await _frames(4)
	await _esc_out(v)
	# To a place that has one.
	_set_purse(v, 100)
	var idx := -1
	var sid := ""
	var order := range(1, v.session.valley_map.hamlets.size())      # the place with most houses first: the rows below hang other things there
	var houses := func(i: int) -> int: return tl.businesses(v).filter(func(q: Dictionary) -> bool: return String(q["sid"]) == _place_of(i)).size()
	order.sort_custom(func(x: int, y: int) -> bool: return houses.call(x) > houses.call(y))
	for i: int in order:
		if idx < 0 and v.world.hamlet_in_country(i) and not (c.get(_place_of(i), []) as Array).is_empty():
			var went := await _trip_via_waystone(v, i)
			await _settle_road(v, ValleyRoadTravel.find(v), slot)
			if not bool(went.get("ok", false)):
				print("    no trip to %d: %s, prompt '%s', modal %s, held %s" % [i, str(went).left(300), v.interact_prompt(), v._is_any_modal_open(), v.world.is_held(v.player_actor)])
				await _esc_out(v)
			else:
				idx = i
				sid = _place_of(i)
	if idx < 0:
		_gate("WW3", false, "a place with such a thing can be ridden to")
		return
	await _frames(40)
	await _by_noon()
	_set_purse(v, 100)
	var id := String(c[sid][0])
	var t := SavedFor.thing(id)
	var b := TownSavedFor.house_of(tl, v, sid, id)
	var v0 := TownSavedFor.vars(tl, v, sid, id)
	var open := await _door(b)
	var hangs := _body().contains(TownModel.fill(String(t["hangs"]), v0))
	var saw: bool = await D.click(TownSavedFor.PREFIX + "see:" + id)
	var buy := _choice(TownSavedFor.PREFIX + "buy:" + id)
	_gate("WW3", open and hangs and saw and not buy.is_empty() and not bool(buy["enabled"]) and String(buy["hint"]).contains(str(int(t["price"]) - _purse())) and String(buy["text"]).contains(str(t["price"])),
		"at %s it is seen, priced, and not to be had without the coin" % String(b.get("name", "?")), "%s | %s | %s" % [open, hangs, str(buy)])
	await D.click(TownSavedFor.PREFIX + "aim:" + id)
	await D.click("back")
	await D.click("leave")
	var aim: Dictionary = TownSavedFor._rec(v)["aim"]
	await _frames(100)
	var early := bool(aim.get("told", true))
	var w0 := _wish()
	_gate("WW4", String(w0.get("status", "")) == "active" and String(v0["town"]) in String(w0["objective"]) and "are wanting" in String(w0["objective"]), "and it stands in his journal: what, how much is wanting, where", str([w0.get("title"), w0.get("objective")]))
	_set_purse(v, int(t["price"]) + 7)
	ValleyMounts.of(v).grant_horse(slot, "bramble", "earned")
	var due := false
	for _i in 200:
		await _frames(1)
		due = due or bool(aim.get("told", false))
	_gate("WW4", String(aim.get("id", "")) == id and not early and due, "told when the purse is deep enough, and not before", str(aim))
	var got := await _buy_there(sid, id)
	var led := v.session.m9_world.item_ledger
	var mine := led.list_items(slot).filter(func(it: ItemModel) -> bool: return String(it.craft_spec.get(SavedFor.KEY, "")) == id)
	var is_item := (t["gives"] as Dictionary).has("item")
	var his := mine.size() == 1 and TownSavedFor.bench_days(v, sid, id) == int(SavedFor.rule("again_days")) if is_item else TownSavedFor.has(v, sid, id)
	_gate("WW5", bool(got[0]) and int(got[1]) == int(t["price"]) and his and (TownSavedFor._rec(v)["aim"] as Dictionary).is_empty(), "%s is his for %d" % [v0["a"], t["price"]], "%s, %s" % [str(got), str(mine.map(func(it: ItemModel) -> String: return GearCatalog.title(it)))])
	_gate("WW5", String(_wish().get("status", "")) == "completed", "and the journal says that it is his", str(_wish().get("notes")))
	await D.click("leave")
	await _things(sid)
	await _kept(sid, slot)
	await _owner(idx)
	var n := int(v.session.valley_map.hamlets[idx]["settlement_id"])
	(TownSavedFor._rec(v)["own"] as Dictionary).erase(TownSavedFor._key(sid, "bed"))
	var kn := TownSavedFor.give(v, "knife", n, "Maronia")
	var bed1 := TownSavedFor.give(v, "bed", n)
	var bed2 := TownSavedFor.give(v, "bed", n)
	var it := v.session.m9_world.item_ledger.get_item(slot, int(kn.get("item_id", 0)))
	_gate("WW10", bool(kn["ok"]) and String(kn["name"]) == "Maronia's knife" and it != null and bool(bed1["ok"]) and TownSavedFor.has(v, sid, "bed") and not bool(bed2["ok"]) and not bool(TownSavedFor.give(v, "nothing_such", n)["ok"]),
		"a village can pay with a thing", "%s, %s, %s" % [str(kn), str(bed1), str(bed2)])


## Each of the others, bought where he stands.
func _things(sid: String) -> void:
	var slot := v.local_slot
	var gear := PlayerGear.of(v.session, slot)
	var bad: Array = []
	for id: String in ["cloak", "boots", "scales", "staff"]:
		_hang(sid, [id])
		(TownSavedFor._rec(v)["own"] as Dictionary).erase(TownSavedFor._key(sid, id))
		var what := String(SavedFor.thing(id)["felt"][0])
		for old: ItemModel in gear.ledger.list_items(slot):      # the one bought before is laid aside
			if String(old.craft_spec.get(SavedFor.KEY, "")) == id:
				gear.ledger.remove_item(slot, old.item_id)
		var none := ValleyPlaces.felt(v, slot, what)
		var got := await _buy_there(sid, id)
		await D.click("leave")
		var it: ItemModel = null
		for x: ItemModel in gear.ledger.list_items(slot):
			if String(x.craft_spec.get(SavedFor.KEY, "")) == id:
				it = x
		if it == null:
			bad.append("%s: not his %s" % [id, str(got)])
			continue
		var carried := bool(SavedFor.thing(id).get("carried", false))
		var packed := ValleyPlaces.felt(v, slot, what)
		if not carried:
			gear.equip(it.item_id)
		var on := ValleyPlaces.felt(v, slot, what)
		var full: float = ValleyPlaces.FELT[what][1]
		if none != ValleyPlaces.FELT[what][0] or packed != (full if carried else none) or on != full or int(got[1]) != int(SavedFor.thing(id)["price"]):
			bad.append("%s: %s, in the pack %s, on him %s; paid %d" % [id, none, packed, on, got[1]])
		if id == "cloak":
			var wet := float(ValleyShelter.env(v, slot, {"rain": 1.0})["rain"])
			if not is_equal_approx(wet, 0.4) and wet != 0.0:
				bad.append("the rain wets him %.2f" % wet)
			var mark := String(it.craft_spec[SavedFor.KEY])
			it.craft_spec.erase(SavedFor.KEY)
			gear.ledger.revision += 1
			_gate("WWp", ValleyPlaces.felt(v, slot, what) == none, "planted: without its mark the cloak is a cloak")
			it.craft_spec[SavedFor.KEY] = mark
			gear.ledger.revision += 1
	_gate("WW6", bad.is_empty(), "the cloak, the boots, the scales and the staff do what their cards say", str(bad))
	bad = []
	_hang(sid, ["boat", "bed"])
	var got2 := await _buy_there(sid, "boat")
	var row0 := _choice(TownSavedFor.PREFIX + "take:boat")
	await D.click("leave")
	ValleyOrientation.pass_minutes(v, 3 * 1440)
	await _frames(40)
	await _by_noon()
	var three := TownSavedFor.laid_by(v, sid, "boat")
	await _door(TownSavedFor.house_of(tl, v, sid, "boat"))
	var p0 := _purse()
	await D.click(TownSavedFor.PREFIX + "take:boat")
	var gave := _purse() - p0
	var again := bool(_choice(TownSavedFor.PREFIX + "take:boat").get("enabled", true))
	await D.click("leave")
	TownSavedFor._rec(v)["paid"][TownSavedFor._key(sid, "boat")] = TownLife.today(v) - 40
	if not bool(got2[0]) or bool(row0.get("enabled", true)) or three < 24 or three > 32 or again or TownSavedFor.laid_by(v, sid, "boat") != 80 or not (gave == three or not tl.crises_at(v, sid).is_empty() and gave == 0):
		bad.append("the boat: %s, %d laid by, %d taken, again %s, most %d" % [str(got2), three, gave, again, TownSavedFor.laid_by(v, sid, "boat")])
	var got3 := await _buy_there(sid, "bed")
	await D.click("leave")
	if _hour() < 20.0:
		ValleyOrientation.pass_minutes(v, roundi((20.5 - _hour()) * 60.0))
		await _frames(30)
	var day := TownLife.today(v)
	p0 = _purse()
	await _door(TownSavedFor.house_of(tl, v, sid, "bed"))
	var slept: bool = await D.click(TownSavedFor.PREFIX + "sleep:bed")
	await _frames(40)
	if not bool(got3[0]) or not slept or TownLife.today(v) != day + 1 or _purse() != p0:
		bad.append("the bed: %s, slept %s, day %d to %d, purse %d to %d" % [str(got3), slept, day, TownLife.today(v), p0, _purse()])
	await _by_noon()
	_hang(sid, ["saddle"])
	(TownSavedFor._rec(v)["own"] as Dictionary).erase(TownSavedFor._key(sid, "saddle"))
	var sd := ValleySaddle.of(v)
	(sd.owned.get(slot, []) as Array).erase("drover_saddle")
	sd.fit(slot, "riding_saddle")
	var harrow := sd.card_choices(slot).any(func(x: Dictionary) -> bool: return String(x["id"]).ends_with("drover_saddle"))
	var got4 := await _buy_there(sid, "saddle")
	await D.click("leave")
	var hb := ValleyMounts.of(v).body(slot)
	if harrow or not bool(got4[0]) or hb == null or not is_equal_approx(hb.gear_drain, 0.8):
		bad.append("the saddle: %s, at Harrow's %s, drain %s" % [str(got4), harrow, str(hb.gear_drain) if hb != null else "no horse"])
	_gate("WW7", bad.is_empty(), "the share pays, the bed is free, the saddle spares her", str(bad))


func _kept(sid: String, slot: int) -> void:
	_hang(sid, ["boat", "bed", "saddle"])
	part.country(tl, v)
	var before := JSON.stringify(TownSavedFor._rec(v), "", true)
	var things := v.session.m9_world.item_ledger.list_items(slot).filter(func(it: ItemModel) -> bool: return it.craft_spec.has(SavedFor.KEY)).size()
	await _press_action(&"quick_save")
	await _frames(6)
	(TownSavedFor._rec(v)["own"] as Dictionary).clear()
	await _press_action(&"quick_load")
	await _frames(40)
	tl = ValleyLife.of(v).provider("townlife") as TownLife
	part = TownSavedFor.of(v)
	var after := JSON.stringify(JSON.parse_string(JSON.stringify(TownSavedFor._rec(v))), "", true)
	var again := v.session.m9_world.item_ledger.list_items(slot).filter(func(it: ItemModel) -> bool: return it.craft_spec.has(SavedFor.KEY)).size()
	var same := after == JSON.stringify(JSON.parse_string(before), "", true)
	_gate("WW8", same and things == again and things > 0 and TownSavedFor.has(v, sid, "bed") and TownSavedFor.has(v, sid, "saddle") and ValleyPlaces.felt(v, slot, "wind") > 1.0 and (part.country(tl, v)[sid] as Array).has("boat"), "quick save and load keep it all", "%s\n%s | %d, %d" % [before.left(300), after.left(300), things, again])


## The one who owns a thing here.
func _owner(_idx: int) -> void:
	var crowd := SettlementTalk.crowd_of(v)
	var here := v.session.active_settlement_id
	var who := ""
	for tw: SettlementCrowd.Town in crowd.towns:
		if int(tw.rec.get("settlement_id", 0)) == here:
			for a: SettlementCrowd.Agent in tw.agents:
				if who == "" and not part.owned_by(tl, v, a.key).is_empty():
					who = a.key
	if who == "":
		_gate("WW9", false, "somebody here owns a neighbour's thing")
		return
	var talk := SettlementTalk.of(v)
	var o := part.owned_by(tl, v, who)
	var said := TownModel.fill(String(SavedFor.thing(o["id"])["owner"]), TownSavedFor.vars(tl, v, o["sid"], o["id"]))
	var texts := func(r: Dictionary) -> String: return "\n".join((r.get("lines", []) as Array).map(func(l: Dictionary) -> String: return String(l["text"])))
	var first: Dictionary = talk.talk_to_key(who)
	var ask := (first.get("menu", []) as Array).any(func(x: Dictionary) -> bool: return String(x["id"]) == TownSavedFor.PREFIX + "ask")
	var one: String = texts.call(first)
	var ans: String = texts.call(talk.choose(TownSavedFor.PREFIX + "ask"))
	talk.choose("farewell")
	await _frames(4)
	var two: String = texts.call(talk.talk_to_key(who))
	talk.choose("farewell")
	_gate("WW9", one.contains(said) and ask and ans.contains(str(SavedFor.thing(o["id"])["price"])) and not two.contains(said), "who owns one speaks of it once, and says where when asked", "%s\n-- %s\n-- %s" % [one, ans, two])
