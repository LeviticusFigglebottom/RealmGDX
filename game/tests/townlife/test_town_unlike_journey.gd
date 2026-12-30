extends SceneTree
## Cloud CT (the lead's order of 30 December, docs/cloud/ct/UNLIKE.md): what makes this place unlike the last one, as the player meets it.
## New Journey as it stands, on one seed; he rides into each place of the near country, reads, asks, and comes at the hour of its custom.
##   UJ0  the near country has its places, and no two are alike (PlaceCharacter.faults)
##   per place (a, b, c):
##   UJx1 the board says it in one sentence (where the square has none, a keeper), and a keeper who is asked says the same first
##   UJx2 before its hour nobody can join the custom; at its hour people of the place stand there, the key is offered by the custom's own
##        words, he takes part, it costs and gives what it says, and is done for the day
##   UJx3 the person of the sentence keeps that house, and has that quirk in the talk the game itself builds
##   UJx4 the sight of the sentence lies in the country in that direction
##   UJ5  after F5 and F9 every place says the same sentence and knows the day he joined its custom; the next day it is held again
##   planted: UJ2p nobody comes together, and there is nothing to join (as it was); UJ5p without the record another draw says something else
## Said plainly: he runs in a straight line (town_drive.gd), the hour is set by the wait's own rule, his purse is filled. Nothing is drawn
## headless: how the gathering looks is the pictures'.
##   godot --headless --path game --script res://tests/townlife/test_town_unlike_journey.gd -- seed=1 [preset=frontier_colonies] [only=b: that place alone,
## where memory is short: one place is a run of some ten minutes and three to five gigabytes]

const LC := preload("res://tests/life/life_country.gd")

var c: RefCounted = null
var tl: TownLife = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	var seed_v := 1
	var knobs := {}
	var only := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seed="):
			seed_v = int(a.get_slice("=", 1))
		elif a.begins_with("preset="):
			knobs["preset"] = a.get_slice("=", 1)
		elif a.begins_with("only="):
			only = a.get_slice("=", 1)
	c = LC.new()
	var up: bool = await c.boot_seed(self, "town_unlike_%d" % seed_v, seed_v, knobs)
	var recs: Array = SettlementServices.design_of(c.v).settlement_recs.duplicate() if up and SettlementServices.design_of(c.v) != null else []
	tl = c.tl() if up else null
	var all: Dictionary = _part().all(tl, c.v) if up else {}
	c.gate("UJ0", recs.size() >= 1 and all.size() == recs.size() and PlaceCharacter.faults(all).is_empty(), "seed %d: %d places, none alike" % [seed_v, recs.size()], str(PlaceCharacter.faults(all)))
	if recs.is_empty():
		quit(await c.end("TOWN UNLIKE"))
		return
	c.v.session.surfaces.credit_coin(c.v.local_slot, 50)      # scaffolding: a small purse
	var tags := "abcdefgh"
	var last := {}
	for i in recs.size():
		if only == "" or only == tags[i]:
			await _place(tags[i], recs[i], "s%d" % int(recs[i]["settlement_id"]), i == 0 or only != "")
			last = recs[i]
	await _after(last)
	quit(await c.end("TOWN UNLIKE"))


func _part() -> TownCharacter:
	return tl.handlers[TownCharacter.PART]


func _says() -> Dictionary:
	var out := {}
	for sid: String in _part().all(tl, c.v):
		out[sid] = TownCharacter.line_of(tl, c.v, sid)
	return out


func _leave() -> void:
	for id: String in ["back", "leave"]:
		if tl.card_open():
			await c.D.click(id)
	if tl.card_open():
		await c.D.press(&"ui_cancel")


func _place(tag: String, rec: Dictionary, sid: String, first: bool) -> void:
	var ch: Dictionary = _part().all(tl, c.v)[sid]
	var row := PlaceCharacter.custom_row(String(ch["custom"]))
	var l := TownCharacter.line_of(tl, c.v, sid)
	var at := PlaceCharacter.spot(row, rec)
	var spot := Vector3(at.x, 0.0, at.y)
	await c.into(rec)
	if first:                                      # the day before, as it was without the part
		TownCharacter.planted = "empty"
		await c.pass_to_hour(float(row["hour"]) - 0.7)
		await c.D.run_to(LC.LJ.ground(c.v, spot), Vector3.INF, 1.5)
		await c.pass_to_hour(float(row["hour"]) + 0.25)
		await c.seconds(5.0)
		c.gate("UJ2p", _part().part_candidates(tl, c.v, c.v.player_actor.global_position).is_empty(), "planted: nobody comes together, and there is nothing to join")
		TownCharacter.planted = ""
		await c.pass_to_hour(float(row["hour"]) + 2.0)
	await c.pass_to_hour(float(row["hour"]) - 0.7)
	await c.into(rec)
	# Before the hour: nobody, and nothing to press.
	await c.D.run_to(LC.LJ.ground(c.v, spot), Vector3.INF, 1.5)
	await c.seconds(1.5)
	var early: bool = _part().part_candidates(tl, c.v, c.v.player_actor.global_position).is_empty()
	await c.pass_to_hour(float(row["hour"]) + 0.25)
	_where(rec)
	for _i in 120:                                 # they are on their way
		await c.seconds(0.5)
		if _part().gathered(c.v, sid) >= 4:
			break
	var there := _part().gathered(c.v, sid)
	_where(rec)
	var want := String(row["prompt"]).get_slice("] ", 1)
	var said := ""
	for stop: float in [1.5, 2.5, 0.8, 3.2]:       # the people stand round it: he comes up from here or there
		said = await c.walk_and_press(LC.LJ.ground(c.v, spot), stop)
		if tl.card_open() and String(tl.last_card.get("title", "")) == String(row["title"]):
			break
		await _leave()
		await c.D.press(&"ui_cancel")
	var opened: bool = tl.card_open() and String(tl.last_card.get("title", "")) == String(row["title"])
	var purse: int = c.purse()
	var fame := TownLifeLog.of(c.v.session).fame(c.v.local_slot, sid)
	var host := tl.business(c.v, String((tl.town_of(c.v, sid)["identity"] as Dictionary)["host"]))
	var friend := int(tl.state_of(c.v, host).get("friend", 0))
	var joined: bool = opened and await c.D.click("character:join")
	var paid: int = purse - int(c.purse())
	var got := {"fame": TownLifeLog.of(c.v.session).fame(c.v.local_slot, sid) - fame, "friend": int(tl.state_of(c.v, host).get("friend", 0)) - friend}
	var gives := _gives(row["act"], String(tl.last_card.get("body", "")))
	var spent: bool = not c.D.card_ids().has("character:join")
	print("  CUSTOM %s | %d there | '%s' | %s" % [row["id"], there, said, String(tl.last_card.get("body", "")).replace("\n\n", " / ")])
	await _leave()
	c.gate("UJ%s2" % tag, early and there >= 2 and opened and said.contains(want) and joined and paid == int((row["act"] as Dictionary).get("cost", 0)) and got == gives and spent,
		"%s: %s at %d, %d stand there, he joins them" % [rec["name"], row["id"], int(row["hour"]), there], "early %s, prompt '%s', opened %s, joined %s, paid %d, got %s of %s, spent %s" % [early, said, opened, joined, paid, got, gives, spent])
	await _said(tag, rec, sid, l)
	_person(tag, rec, ch)
	var sight: Array = (ValleyLife.of(c.v).provider("places") as ValleyPlaces).country_list.filter(func(p: Dictionary) -> bool: return String(p["id"]) == ch["sight"])
	c.gate("UJ%s4" % tag, sight.size() == 1 and l.contains(String(ch["sight_title"])) and SettlementVoice._dir(Vector2(sight[0]["pos"].x, sight[0]["pos"].z) - (rec["pos"] as Vector2)) == ch["dir"],
		"%s lies %s of %s" % [ch["sight_title"], ch["dir"], rec["name"]])


## {sid: the day he last took part}, whole numbers as a load gives them back too.
func _did() -> Dictionary:
	var out := {}
	var d: Dictionary = TownLifeLog.of(c.v.session).part(c.v.local_slot, TownCharacter.PART).get("did", {})
	for k: String in d:
		out[k] = int(d[k])
	return out


## The name and the friendship the act's row promises: by its effects, and where it is judged by how the page says it went.
static func _gives(act: Dictionary, page: String) -> Dictionary:
	var effs: Array = (act.get("effects", []) as Array).duplicate()
	if act.has("chance"):
		effs.append_array(act["chance"]["win"] if page.contains(String(act["chance"]["win_text"])) else act["chance"]["lose"])
	var out := {"fame": 0, "friend": 0}
	for e: Dictionary in effs:
		for k: String in out:
			out[k] = int(out[k]) + int(e.get(k, 0))
	return out


## Where those who keep it are now (for whoever reads the log).
func _where(rec: Dictionary) -> void:
	for tw: SettlementCrowd.Town in SettlementTalk.crowd_of(c.v).towns:
		if String(tw.rec["id"]) == String(rec["id"]):
			print("  KEEPERS %.2f h, day %s, live %s, sky %s: %s" % [c.hour(), str(tw.day.keys()), tw.live, SettlementTalk.crowd_of(c.v).sky_asks, "; ".join(PackedStringArray(tw.customs.keys().map(func(k: String) -> String:
				var a: SettlementCrowd.Agent = tw.by_key.get(k, null)
				return "%s none" % k if a == null else "%s %s %s ill %s %.0f m" % [k, a.phase, a.place_kind, a.ill, a.pos2.distance_to(tw.rec["pos"])])))])


func _said(tag: String, rec: Dictionary, sid: String, l: String) -> void:
	await c.pass_to_hour(11.0)
	await c.into(rec)
	var mine := TownBoard.boards(SettlementServices.design_of(c.v)).filter(func(b: Dictionary) -> bool: return String(b["sid"]) == sid)
	var on_board := "no board here"
	if not mine.is_empty():
		for _i in 3:
			await c.walk_and_press(LC.LJ.ground(c.v, Vector3(mine[0]["pos"].x, 0.0, mine[0]["pos"].y)), 1.2)
			if tl.card_open() and String(tl.last_card.get("title", "")) == TownBoard.word("title", {"town": rec["name"]}):
				break
			await _leave()
		on_board = String(tl.last_card.get("body", ""))
		await _leave()
	var asked := ""
	for b: Dictionary in TownBoard._houses(tl, c.v, sid):
		if not tl.is_open_now(c.v, b) or asked != "":
			continue
		await c.D.go_to(b)
		await c.D.press(&"interact")
		if tl.card_open() and await c.D.click("about:town"):
			asked = String(tl.last_card.get("body", ""))
		await _leave()
	print("  SAID %s" % l)
	c.gate("UJ%s1" % tag, l != "" and (mine.is_empty() or on_board.contains(l)) and asked.begins_with(l) and asked.count(l) == 1, "%s: said %s and by a keeper" % [rec["name"], "on the board" if not mine.is_empty() else "by no board, the square has none,"], "board: %s; keeper: %s" % [on_board.left(300), asked.left(300)] if not asked.begins_with(l) or not mine.is_empty() and not on_board.contains(l) else "")


func _person(tag: String, rec: Dictionary, ch: Dictionary) -> void:
	var talk := SettlementTalk.of(c.v)
	var has: Array = []
	var name := ""
	for tw: SettlementCrowd.Town in talk.crowd().towns:
		if String(tw.rec["id"]) == String(rec["id"]):
			var st: Object = talk.book(tw)["store"]
			var npc := int(st.call(&"person_by_key", StringName(String(ch["key"]))))
			has = st.call(&"quirk_tokens", npc) if npc != 0 else []
			name = String((tw.by_key.get(ch["key"]) as SettlementCrowd.Agent).name) if tw.by_key.has(ch["key"]) else ""
	var keeps := TownBoard._houses(tl, c.v, "s%d" % int(rec["settlement_id"])).any(func(b: Dictionary) -> bool: return b["name"] == ch["house"] and b["keeper"] == ch["who"])
	c.gate("UJ%s3" % tag, keeps and name == ch["who"] and has.any(func(q: Variant) -> bool: return String(q).ends_with(String(ch["trait"]))), "%s keeps %s: %s" % [ch["who"], ch["house"], ch["trait"]], "%s %s" % [name, has])


func _after(rec: Dictionary) -> void:
	var sid := "s%d" % int(rec["settlement_id"])
	var had := _says()
	var did := JSON.stringify(_did())
	var was := TownCharacter._done(c.v, sid)
	await c.save_load()
	tl = c.tl()
	await c.into(rec)
	var same := _says() == had
	var still := TownCharacter._done(c.v, sid) == was and JSON.stringify(_did()) == did and did.contains(sid)      # (at eleven the next morning it may be another day)
	var row := PlaceCharacter.custom_row(String(_part().all(tl, c.v)[sid]["custom"]))
	await c.pass_to_hour(3.5)
	await c.pass_to_hour(float(row["hour"]) + 0.25)
	await c.into(rec)
	for _i in 120:
		await c.seconds(0.5)
		if _part().gathered(c.v, sid) >= 2:
			break
	var again := _part().gathered(c.v, sid) >= 2 and not TownCharacter._done(c.v, sid)
	_where(rec)
	c.gate("UJ5", same and still and again, "after F9 every place says the same and knows the day he joined; the next day it is held again", "same %s, known %s (done that day %s), again %s" % [same, still, was, again])
	var places: Array = _part()._places.values()
	var wild: Array = (ValleyLife.of(c.v).provider("places") as ValleyPlaces).country_list.map(func(p: Dictionary) -> Dictionary: return {"id": String(p["id"]), "poi": String(p["poi"]), "title": "", "pos": Vector2(p["pos"].x, p["pos"].z)})
	var now: Dictionary = _part().all(tl, c.v)
	var turned := false
	for k in range(1, 6):
		var other := PlaceCharacter.compose(places, wild, 1000 * k, SettlementServices.design_of(c.v).seed_val)
		turned = turned or other.keys().any(func(x: String) -> bool: return other[x]["custom"] != now[x]["custom"])
	c.gate("UJ5p", turned, "planted: without the record another draw gives other customs")
