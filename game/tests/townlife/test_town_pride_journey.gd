extends SceneTree
## Cloud CT (lead, 25 December): the country's towns as different places to a man with ears and a purse. New Journey as it stands on
## one seed; he rides into each place by its road, waits for half past ten, and prints the rows docs/cloud/ct/PRIDES.md is made of.
##   PJ0  New Journey boots the near country, and every place in it has a pride of its own
##   PJ1  Belorgard's shopkeeper says what the places round about are known for, and marks one on his map
##   per place (a, b, c):
##   PJx1 from the edge of the place to where the thing stands is less than a minute at a run; the key opens its page by its own words
##   PJx2 done there: the first act works, takes its price, and is done for today, there and at the card of the house that looks after it
##        (of two sides, the other is shut as well)
##   PJx3 heard there: of the first eight people he speaks with at least two speak of a pride (one, where fewer than six are out of doors), and one of the first four of their own town's, no line twice;
##   PJx4 the keeper asked about the town says it first, and what the neighbour is like
##   PJ5  the place it is tied to is marked on his map from the page, where the country has one, and has a word of the town itself (TownPrides.told_at)
##   PJ6  after F5 and F9 every place is proud of the same, and the thing remembers what he did; the next day it can be done again
##   planted: PJ6p with the record of prides emptied and other trades a place would be proud of something else
## Said plainly: he runs in a straight line (town_drive.gd), the hour is set by the wait's own rule, his purse is filled. Nothing is
## drawn headless: that the thing is SEEN is the pictures' (docs/cloud/ct/PHOTOS.md).
##   godot --headless --path game --script res://tests/townlife/test_town_pride_journey.gd -- seed=1 [preset=free_cities]

const LC := preload("res://tests/life/life_country.gd")
const RUN_MPS := 5.0

var c: RefCounted = null
var tl: TownLife = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	var seed_v := 1
	var knobs := {}
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seed="):
			seed_v = int(a.get_slice("=", 1))
		elif a.begins_with("preset="):
			knobs["preset"] = a.get_slice("=", 1)
	c = LC.new()
	var up: bool = await c.boot_seed(self, "town_pride_%d" % seed_v, seed_v, knobs)
	var recs: Array = SettlementServices.design_of(c.v).settlement_recs.duplicate() if up and SettlementServices.design_of(c.v) != null else []
	tl = c.tl() if up else null
	var ids := _prides() if up else {}
	c.gate("PJ0", recs.size() >= 2 and ids.size() == recs.size() and ids.values().all(func(x: String) -> bool: return x != "") and _uniq(ids.values()) == ids.size(),
		"seed %d: %d places, each proud of its own" % [seed_v, recs.size()], str(ids))
	if recs.is_empty():
		quit(await c.end("TOWN PRIDE"))
		return
	c.v.session.surfaces.credit_coin(c.v.local_slot, 400)      # scaffolding: a small purse
	await _home()
	var tags := "abcdefgh"
	var did := {}
	var marks := 0
	var tied := 0
	for i in recs.size():
		var rec: Dictionary = recs[i]
		var sid := "s%d" % int(rec["settlement_id"])
		did[sid] = await _place(tags[i], rec, sid)
		var t := tl.town_of(c.v, sid)
		var w := TownPrides.wild_of(c.v, t)
		if not w.is_empty():
			tied += 1
			await _open(t)
			var ok: bool = await c.D.click("pride:wild")
			var pin := preload("res://quests/quest_goal.gd").pin(c.v, c.v.local_slot)
			marks += int(ok and not pin.is_empty() and Vector2(pin["pos"].x, pin["pos"].z).distance_to(Vector2(w["pos"].x, w["pos"].z)) < 2.0)
			var there := TownPrides.told_at(c.v, String(w["id"]))
			marks -= int(not there.contains(String(t["name"])) or there.contains("{"))
			print("  WILD %s | %s | %s | %s" % [t["name"], w["title"], w["dir"], there])
			await c.D.click("leave")
	c.gate("PJ5", marks == tied, "%d of %d places are tied to one out in the country, and it is marked" % [tied, recs.size()], str(marks))
	await _after(recs, ids, did)
	quit(await c.end("TOWN PRIDE"))


func _prides() -> Dictionary:
	var out := {}
	for e: Dictionary in tl.towns(c.v):
		if bool(e["town"].get("own_people", false)):
			out[e["town"]["sid"]] = String((e["town"]["identity"] as Dictionary).get("pride", ""))
	return out


static func _uniq(a: Array) -> int:
	var d := {}
	for x: Variant in a:
		d[x] = true
	return d.size()


func _home() -> void:
	var shop := {}
	for b: Dictionary in TownBoard._houses(tl, c.v, TownLife.VALLEY_SID):
		if String(b["kind"]) == "general_shop":
			shop = b
	await c.pass_to_hour(10.5)
	await c.D.go_to(shop)
	await c.D.press(&"interact")
	var asked: bool = await c.D.click("pride:home")
	var text := String(tl.last_card.get("body", ""))
	var row := ""
	for id: String in c.D.card_ids():
		if id.begins_with("pride:town:") and row == "":
			row = id
	var marked: bool = row != "" and await c.D.click(row)
	var to := tl.town_of(c.v, row.get_slice(":", 2))
	var pin := preload("res://quests/quest_goal.gd").pin(c.v, c.v.local_slot)
	c.gate("PJ1", asked and marked and not pin.is_empty() and Vector2(pin["pos"].x, pin["pos"].z).distance_to(to["centre"]) < 2.0 and not text.contains("{"),
		"%s at home tells of the places round about, and marks %s" % [shop.get("keeper", ""), to.get("name", "")], text.replace("\n\n", " / "))
	await c.D.click("back")
	await c.D.click("leave")


func _part() -> TownPrides:
	return tl.handlers[TownPrides.PART]


## He walks up to the thing and presses the key; whether its page opened, and the prompt.
func _open(t: Dictionary) -> Array:
	var s := _part().spot_of(c.v, t)
	if s.is_empty():
		return [false, "it stands nowhere"]
	var words: String = await c.walk_and_press(Vector3(s["pos"].x, 0.0, s["pos"].y), float(TownPride.of_town(t)["thing"]["half"]) * 0.6 + 1.2)
	return [tl.card_open() and String(tl.last_card.get("title", "")) == String(TownPride.of_town(t)["thing"]["title"]), words]


func _place(tag: String, rec: Dictionary, sid: String) -> String:
	var t := tl.town_of(c.v, sid)
	var r := TownPride.of_town(t)
	var s := _part().spot_of(c.v, t)
	var edge: Vector2 = rec.get("arrival", (rec["pos"] as Vector2) + Vector2(float(rec["radius"]), 0.0))
	await c.go(edge)
	await c.into(rec)
	await c.pass_to_hour(10.5)                  # once he is there: the ride takes hours
	await c.into(rec)
	var host := tl.business(c.v, String(t["identity"]["host"]))
	if bool(TownBoard._hours(tl, c.v, host).get("shut", false)):          # the day of rest: he reads that, and comes the day after
		await _open(t)
		print("  REST %s" % String(tl.last_card.get("body", "")).get_slice("\n\n", 2))
		await c.D.click("leave")
		await c.pass_to_hour(9.0)
		await c.pass_to_hour(10.5)
		await c.into(rec)
	var way := edge.distance_to(s.get("pos", Vector2.INF))
	var op: Array = await _open(t)
	var t0 := Time.get_ticks_usec()              # done once for each place, on the frame he comes near
	TownPride.spot(rec, float(r["thing"]["half"]), TownPride.solids_of(SettlementServices.design_of(c.v), rec), float(r["thing"].get("deep", 0.0)))
	print("  COST %.1f ms to find the spot among %d houses" % [(Time.get_ticks_usec() - t0) / 1000.0, (rec["buildings"] as Array).size()])
	print("PRIDE %s | %s of the %s | %s | %s | %s | %.0f m from the middle" % [t["name"], rec.get("tier", ""), rec["culture"], t["trades"], r["id"], r["sort"], (s["pos"] as Vector2).distance_to(rec["pos"])])
	print("  HOUR %.1f, day %d, %s" % [c.hour(), TownLife.today(c.v), tl.rhythm_at(c.v, sid).get("market_day", false)])
	c.gate("PJ%s1" % tag, op[0] and way / RUN_MPS < 60.0 and String(op[1]).contains(String(r["thing"]["prompt"]).get_slice("] ", 1)),
		"%s: '%s', %.0f s from the edge" % [t["name"], op[1], way / RUN_MPS], str(tl.last_card.get("title", "")))
	print("  PAGE %s" % String(tl.last_card.get("body", "")).replace("\n\n", " / "))
	var act: Dictionary = (r["acts"] as Array)[0]
	var before: int = c.purse()
	var ok: bool = await c.D.click("pride:act:" + String(act["id"]))
	var out: Dictionary = tl.last_outcome.duplicate()
	var paid: int = before - int(c.purse())
	var coin := 0                               # what the outcome itself paid out
	for ap: Dictionary in out.get("applied", []):
		coin += int(ap["value"]) if String(ap["key"]) == "coin" else 0
	var spent := true                           # each of the pride's acts is done for the day, at the thing...
	for ch: Dictionary in tl.last_card["choices"]:
		if String(ch["id"]).begins_with("pride:act:"):
			spent = spent and not bool(ch["enabled"])
	print("  DONE %s | %s" % [act["label"], out.get("text", "")])
	await c.D.click("leave")
	var h := tl.business(c.v, String(t["identity"]["host"]))
	await c.D.go_to(h)
	await c.D.press(&"interact")
	var at_card := 0                            # ...and at the house
	for ch2: Dictionary in tl.last_card.get("choices", []):
		if String(ch2["id"]).begins_with("act:pride_"):
			at_card += 1
			spent = spent and not bool(ch2["enabled"])
	c.gate("PJ%s2" % tag, ok and bool(out.get("ok", false)) and paid == -coin and spent and at_card == (r["acts"] as Array).size(),
		"%s: done at the thing for %d, and it is done for today at %s too" % [t["name"], int(act.get("cost", 0)), h["name"]], "%s, paid %d, at the card %d" % [out, paid, at_card])
	var asked: bool = await c.D.click("about:town")
	var ab := String(tl.last_card.get("body", ""))
	print("  KEEPER %s" % ab.replace("\n\n", " / "))
	var near := TownIdentity.neighbours(t, tl.towns(c.v).filter(func(e: Dictionary) -> bool: return bool(e["town"].get("own_people", false))), 1)
	c.gate("PJ%s4" % tag, asked and ab.begins_with("%s is known for %s" % [t["name"], r["known"]]) and not near.is_empty() and ab.contains(TownPride.near_line(near[0], t)), "%s says it, and what %s is like" % [h["keeper"], near[0]["name"] if not near.is_empty() else "nobody"], ab)
	await c.D.click("back")
	await c.D.click("leave")
	await _heard(tag, rec, t)
	return String(act["id"])


func _heard(tag: String, rec: Dictionary, t: Dictionary) -> void:
	await c.into(rec)
	var talk := SettlementTalk.of(c.v)
	var own: Array = (TownPride.of_town(t)["say"] as Array).map(func(x: Dictionary) -> String: return TownModel.fill(String(x["t"]), {"town": t["name"]}))
	var told: Array = []
	var near := 0
	var first := false
	var n := 0
	for a: SettlementCrowd.Agent in talk.crowd().drawn_agents():
		if String(a.town.rec["id"]) != String(rec["id"]) or n >= 8:
			continue
		var resp: Dictionary = talk.talk_to_key(a.key)
		if resp.is_empty():
			continue
		n += 1
		for l: Dictionary in resp.get("lines", []):
			var of_it := own.filter(func(x: String) -> bool: return String(l["text"]).ends_with(x))      # (to a stranger they say first what the place is known for)
			if not of_it.is_empty():
				told.append(of_it[0])
				first = first or n <= 4
				print("  SAID %s (%s): %s" % [a.name, a.age, l["text"]])
			elif String(l.get("kind", "")) == "place" and _of_neighbour(String(l["text"])):
				near += 1
				print("  OF ANOTHER %s (%s): %s" % [a.name, a.age, l["text"]])
		talk.close()
	c.gate("PJ%s3" % tag, first and told.size() + near >= (2 if n >= 6 else 1) and _uniq(told) == told.size(), "%s: of %d people %d speak of it, %d of a neighbour's" % [t["name"], n, told.size(), near])


func _of_neighbour(text: String) -> bool:
	for e: Dictionary in tl.towns(c.v):
		for l: Variant in (TownPride.of_town(e["town"]).get("near", []) as Array):
			if TownModel.fill(String(l), {"near": e["town"].get("name", "")}) == text:
				return true
	return false


func _after(recs: Array, ids: Dictionary, did: Dictionary) -> void:
	await c.save_load()
	tl = c.tl()
	var same := _prides() == ids
	var kept := TownPrides.kept(c.v.session)
	var rec: Dictionary = recs.back()
	await c.into(rec)
	await c.pass_to_hour(9.0)                                  # a night goes by
	await c.pass_to_hour(10.5)
	var sid := "s%d" % int(rec["settlement_id"])
	var t := tl.town_of(c.v, sid)
	await c.into(rec)
	var op: Array = await _open(t)
	var body := String(tl.last_card.get("body", ""))
	var words := String((TownPride.of_town(t)["after"] as Dictionary)[did[sid]])
	var again: bool = await c.D.click("pride:act:" + String(did[sid]))
	c.gate("PJ6", same and kept == ids and op[0] and body.contains(words.get_slice("{", 0)) and again and bool(tl.last_outcome.get("ok", false)), "after F9 and a night: the same prides, it remembers him in %s, and he can do it again" % t["name"], body.replace("\n\n", " / "))
	await c.D.click("leave")
	var rows: Array = tl.towns(c.v).filter(func(e: Dictionary) -> bool: return bool(e["town"].get("own_people", false))).duplicate(true)
	for e2: Dictionary in rows:
		e2["town"]["trades"] = ["trade"] if e2["town"]["trades"] != ["trade"] else ["stone"]
		e2["town"]["entity"] = int(e2["town"]["entity"]) + 1
	TownIdentity.decorate(rows, 1)
	c.gate("PJ6p", rows.any(func(e3: Dictionary) -> bool: return String((e3["town"]["identity"] as Dictionary).get("pride", "")) != ids[e3["town"]["sid"]]), "planted: without the record they would be proud of something else")
