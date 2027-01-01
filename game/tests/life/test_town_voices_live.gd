extends SceneTree
## The talk of the country's three places in the running game (QA AUDIT_9 point 3; docs/cloud/x/voices.md). New Journey, seed 1, the near
## country: he runs into each place and talks with twenty of its people on two days, by the same path as the interact key.
##   TV1  what each says of their own accord is said once a day in the place, and not first again the next day
##   TV2  one in three names a shop, a town or a wild place that is there
##   TV3  no child speaks of prices, harvests or proclamations
##   TV5  he buys at a stall by its card; the next day its keeper says so first, and after F5 and F9 on the day after that again
##   TV6  in one place on one day no greeting comes twice
##   TV7  a change of the laws is told one law a person, each once in the place, and no edict is read out (QA AUDIT_10 row 5; STAGED: the change)
##   TV8  whoever keeps a house and stands at its door is spoken to by a row of the house's card (row 7; STAGED: where they stand)
##   TV9  the bells are those of the place he is in (row 3)
##   TV4  after F5 and F9 they still have something to say
## It prints every sentence, and how often a greeting came twice.
##   godot --headless --path game --script res://tests/life/test_town_voices_live.gd
## TOWN_VOICES_SEED=2: another country, to see whether the first one is luck.

const LC := preload("res://tests/life/life_country.gd")
const ASKED := 20

var c: RefCounted = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func _run() -> void:
	c = LC.new()
	if not c.gate("TV0", await c.boot_seed(self, "town_voices", maxi(1, int(OS.get_environment("TOWN_VOICES_SEED"))), {}), "New Journey with the near country"):
		quit(await c.end("TOWN VOICES"))
		return
	var twice: Array = []
	var few: Array = []
	var grown: Array = []
	var places := 0
	var heard := 0
	var greet_twice: Array = []
	var customer: Array = []                # [place's record id, keeper's key, name, what the card said]
	var recalled := ""
	var laws: Array = []
	var at_door: Array = []
	var bells: Array = []
	for rec: Dictionary in SettlementServices.design_of(c.v).settlement_recs:
		await c.pass_to_hour(10.0)
		await c.into(rec)
		var before := {}
		var book := RealmLawBook.of(c.v.session)
		book.change = {"tick": book._now(), "sid": int(rec["settlement_id"]), "realm": "Testmark", "ruler": "Ada", "new": "realm", "rows": [["tolls", "in", "Bridge Penny"], ["alms", "in", "Poor Loaf"], ["curfew", "out", "Covered Fire"]]}
		var told := {}
		bells.append(TownRhythm.in_earshot(c.v) == "s%d" % int(rec["settlement_id"]))
		var n_place := 0
		for day in 2:
			if day == 1:
				await c.pass_to_hour(9.0)
				await c.pass_to_hour(10.0)
			var talk := SettlementTalk.of(c.v)
			var tw: SettlementCrowd.Town = null
			for t: SettlementCrowd.Town in talk.crowd().towns:
				if String(t.rec["id"]) == String(rec["id"]):
					tw = t
			var said := {}
			var greets := {}
			var see := 0
			if day == 0:
				at_door.append(await _at_door(rec, tw))
			if day == 0 and customer.is_empty():
				customer = await _buy(rec, tw)
			elif day == 1 and not customer.is_empty() and customer[0] == rec["id"]:
				recalled = _remembers(talk, customer)
			var n := 0
			var step := maxi(1, tw.agents.size() / ASKED)
			for i in range(0, tw.agents.size(), step):
				var a: SettlementCrowd.Agent = tw.agents[i]
				if n >= ASKED:
					break
				var r: Dictionary = talk.talk_to_key(a.key)
				if r.is_empty():
					continue
				n += 1
				heard += 1
				var own := ""
				for l: Dictionary in r.get("lines", []):
					var text := String(l.get("text", ""))
					if String(l.get("kind", "")) == "place" or (bool(r.get("grave", false)) and String(l.get("kind", "")) == "deed"):      # (the matter that weighs on them: theirs, and said alone)
						own = text
					elif String(l.get("kind", "")) in ["greet", "remember"]:
						if greets.has(text):
							greet_twice.append("%s day %d: %s" % [rec["name"], day, text])
						greets[text] = true
					if text in _law_says():
						laws.append("twice: " + text if told.has(text) else "")
						told[text] = true
					elif text.contains("From today") or text.contains("struck out"):
						laws.append("an edict: " + text)
					if a.age == "child" and String(l.get("kind", "")) in ["town", "news"]:
						grown.append(text)
				talk.close()
				var why := _weighs(r.get("lines", []), "s%d" % int(rec["settlement_id"])) if own == "" else ""
				if why != "":                                   # said alone, and true here at this moment: nothing else lets anybody off
					print("  %s | day %d | %s speaks of the %s instead" % [rec["name"], day, a.name, why])
					continue
				if own == "":
					print("  %s | day %d | %s has no word of their own: %s" % [rec["name"], day, a.name, str(r.get("lines", [])).left(300)])
				if own == "" or said.has(own) or String(before.get(a.key, "")) == own:
					twice.append("%s day %d: %s: %s" % [rec["name"], day, a.name, own])
				said[own] = true
				before[a.key] = own
				see += int(_names_somewhere(own, String(rec["name"]), talk, tw))
				print("  %s | day %d | %s (%s, %s): %s" % [rec["name"], day, a.name, a.age, a.r["role"], own])
			n_place = maxi(n_place, n)
			print("  %s | day %d | %d of %d name something one can go and see" % [rec["name"], day, see, n])
			if see * 3 < n:
				few.append("%s day %d: %d of %d" % [rec["name"], day, see, n])
		places += int(n_place >= 8)
	c.gate("TV1", places == 3 and twice.is_empty(), "in %d places each says a thing of their own, once a day" % places, str(twice.slice(0, 5)))
	c.gate("TV2", few.is_empty(), "one in three names something one can go and see", str(few))
	c.gate("TV3", grown.is_empty(), "no child talks like an alderman", str(grown.slice(0, 4)))
	c.gate("TV7", laws.size() >= 3 and laws.all(func(x: String) -> bool: return x == ""), "of new laws each person tells one, each once: %d told" % laws.size(), str(laws))
	c.gate("TV8", at_door.has("ok") and at_door.all(func(x: String) -> bool: return x == "ok"), "who keeps a house and stands at its door is spoken to from its card", str(at_door))
	c.gate("TV9", bells.size() == 3 and not bells.has(false), "the bells are those of the place he is in", str(bells))
	await c.save_load()
	await c.seconds(2.0)
	var again := SettlementTalk.of(c.v)
	var after := 0
	for t2: SettlementCrowd.Town in (again.crowd().towns if again != null and again.crowd() != null else []):
		for a2: SettlementCrowd.Agent in t2.agents.slice(0, 3):
			after += int((again.talk_to_key(a2.key).get("lines", []) as Array).any(func(l: Dictionary) -> bool: return String(l.get("kind", "")) == "place"))
			again.close()
	c.gate("TV6", greet_twice.is_empty(), "no greeting twice in one place on one day", str(greet_twice.slice(0, 5)))
	await c.pass_to_hour(9.0)
	await c.pass_to_hour(10.0)
	for back: Dictionary in SettlementServices.design_of(c.v).settlement_recs:      # he goes back to that place: far off nobody is awake
		if not customer.is_empty() and String(back["id"]) == String(customer[0]):
			await c.into(back)
	var after_load := _remembers(SettlementTalk.of(c.v), customer)
	c.gate("TV5", not customer.is_empty() and recalled != "" and after_load != "", "the keeper he bought from remembers it, and still after F9", "%s | %s | %s" % [str(customer), recalled, after_load])
	c.gate("TV4", after >= 3, "after F5 and F9 they still have something to say", str(after))
	print("  %d talks" % heard)
	quit(await c.end("TOWN VOICES"))


func _law_says() -> Array:
	var s: Dictionary = RealmLaws.words_doc()["folk_says"]
	return [s["tolls"]["in"], s["alms"]["in"], s["curfew"]["out"], String(s["new"]["realm"]).replace("{realm}", "Testmark")]


## Puts the keeper of a house of the place before its door and opens its card: "ok", "bad", or "" when no keeper of a house is about.
func _at_door(rec: Dictionary, tw: SettlementCrowd.Town) -> String:
	var tl := ValleyLife.of(c.v).provider("townlife") as TownLife
	var staged := false
	for b: Dictionary in tl.businesses(c.v):
		if String(b["sid"]) != "s%d" % int(rec["settlement_id"]) or staged:
			continue
		for a: SettlementCrowd.Agent in tw.agents:
			if a.name != String(b["keeper"]):
				continue
			var was := [a.pos2, a.drawn, a.phase]
			a.pos2 = Vector2((b["pos"] as Vector3).x + 1.5, (b["pos"] as Vector3).z)
			a.drawn = true
			a.phase = SettlementCrowd.PH_AT
			tl.open_card(c.v, b)
			var has: bool = c.D.card_ids().has("talk")
			tl.choose(c.v, "talk")
			var good: bool = has and not tl.card_open() and SettlementTalk.of(c.v).talking_key == a.key
			SettlementTalk.of(c.v).close()
			a.pos2 = was[0]
			a.drawn = was[1]
			a.phase = was[2]
			tl.open_card(c.v, b)
			var w0 := SettlementTalk.crowd_of(c.v).whereabouts(int(rec["settlement_id"]), String(b["keeper"]))
			var gone: bool = String(w0.get("building", "")) == String(b["building_id"]) or (was[0] as Vector2).distance_to(Vector2((b["pos"] as Vector3).x, (b["pos"] as Vector3).z)) <= SettlementServices.TALK_M or not c.D.card_ids().has("talk")
			tl.put_down()
			if not (good and gone):
				return "bad"
			staged = true
			break
	# And who is awake within their own house: found by the crowd's own word of where they are, spoken to by the same row.
	var inside := 0
	for b2: Dictionary in tl.businesses(c.v):
		if String(b2["sid"]) != "s%d" % int(rec["settlement_id"]) or inside >= 3:
			continue
		var w := SettlementTalk.crowd_of(c.v).whereabouts(int(rec["settlement_id"]), String(b2["keeper"]))
		if w.is_empty() or not bool(w["indoors"]) or bool(w["asleep"]) or bool(w["walking"]) or String(w["building"]) != String(b2["building_id"]):
			continue
		inside += 1
		tl.open_card(c.v, b2)
		tl.choose(c.v, "talk")
		var said := SettlementTalk.of(c.v).talking_key == String(w["key"]) and not (SettlementTalk.of(c.v).last_response.get("lines", []) as Array).is_empty()
		SettlementTalk.of(c.v).close()
		if not said:
			return "bad: %s in %s" % [b2["keeper"], b2["name"]]
	print("  %s: %d keepers spoken to within their houses" % [rec["name"], inside])
	return "ok"


## What may be said in the place of a word of their own, and only while it is so: a fire, plague or war here now, the ruler's fall. Else "".
func _weighs(lines: Array, sid: String) -> String:
	var now: Array = (ValleyLife.of(c.v).provider("townlife") as TownLife).crises_at(c.v, sid)
	for l: Dictionary in lines:
		if bool(l.get("trouble", false)):
			for k: String in ["fire", "plague", "war", "siege"]:
				if k in now:
					return k
		if l.has("fate") and TownFates.of(c.v.session).any(func(f: Dictionary) -> bool: return int(f["event"]) == int(l["fate"])):
			return "ruler's fall"
	return ""


## Buys one thing at a kept stall of the place, by E and the card's button. (STAGED: the purse.)
func _buy(rec: Dictionary, tw: SettlementCrowd.Town) -> Array:
	c.v.session.surfaces.pack_adjust(c.v.local_slot, 200, 0) if c.v.session.surfaces.has_method(&"pack_adjust") else c.v.session.deeds._pack_adjust(c.v.local_slot, 200, 0, "", "")
	var svc := SettlementServices.of(c.v)
	for pt: Dictionary in SettlementServices.points_of(SettlementServices.design_of(c.v), SettlementServices.kit_of(c.v)):
		if String(pt["kind"]) != "stall" or String(pt["settlement"]) != String(rec["id"]):
			continue
		await c.walk_and_press(pt["pos"], 1.0)
		for id: String in c.D.card_ids():
			if id.begins_with("buy:") and c.D.LJ.StallHand.is_open(c.v):
				var who := String(svc.point_near(c.v.player_actor.global_position).get("seller", ""))
				if await c.D.click(id) and TownMemory.of(c.v.session).town(c.v.local_slot, int(rec["settlement_id"])).has(who):
					c.D.LJ.StallHand.shut(c.v)
					for a: SettlementCrowd.Agent in tw.agents:
						if a.name == who:
							return [rec["id"], a.key, who, id]
		c.D.LJ.StallHand.shut(c.v)
		svc.close_card()
	return []


func _remembers(talk: SettlementTalk, customer: Array) -> String:
	if customer.is_empty():
		return ""
	var r := talk.talk_to_key(String(customer[1]))
	talk.close()
	for l: Dictionary in r.get("lines", []):
		if String(l.get("kind", "")) == "remember":
			return String(l["text"])
	return ""


## Whether `text` names a shop of the place, a neighbour town or a wild place, by the very lists the town has.
func _names_somewhere(text: String, _place: String, talk: SettlementTalk, tw: SettlementCrowd.Town) -> bool:
	var f: Dictionary = ((talk.book(tw).get("voice", {}) as Dictionary).get("facts", {}) as Dictionary)
	for g: Array in [["shops", "shop"], ["near", "near"], ["wild", "wild"]]:
		for x: Dictionary in f.get(g[0], []):
			if text.to_lower().contains(String(x[g[1]]).to_lower()):
				return true
	return false
