extends "res://scenes/valley/n/tests/test_n_country_family_e2e.gd"
## Lane N: the household over some weeks, by keys (docs/cloud/n/reach/household.md). From New Journey, in a village of the country (where=village) or
## in Belorgard (where=home). E, the talk's rows, the cards' buttons, F5 and F9 are his. HARNESS: he is set down beside whom he looks for, the days
## go by, whom he courts already thinks well of him (courting is test_n_country_family_e2e's and test_n_family_e2e's), and the illness is sent.
##   HW1 GUESTS   on the morning of the wedding at least six stand round the place, the card names them; the vows, with ale for all
##   HW2 FEAST    within two hours they sit at the inn; two of them speak of this very pair, not in the same words
##   HW3 KEPT     after F5 and F9 whoever has said so does not say it again, and another one still does
##   HC1 CRADLE   a child is born: a cradle by the door by day, E looks in; at night there is none
##   HC2 SMALL    some days on it plays before the door in the flesh, E speaks with it alone, it can be played with once a day
##   HC3 CHILD    then it runs about in the middle of the place by day, and lies in bed by night; the same child after F5 and F9, once
##   HC4 GROWN    a youth lends a hand; grown, it is as tall as others and may be the heir
##   HH1 SUPPER   husband or wife and child are at home together at seven in the evening; he sits down with them, once a day
##   HH2 AWAY     four days without a word: the first sentence counts them
##   HR1 ROOM     (village) he buys a house there: at half past seven in the evening husband or wife and child stand in its room, clear of him and each
##                other; E speaks with both
##   HR2 GONE     out of doors again nobody of them is seen; in the forenoon their hours have them elsewhere, and the room is empty
##   HD1 ILL      husband or wife falls ill: kept at home, before the door for two hours, he sits with them and sends for the healer
##   HD2 DEATH    another illness, uncared for: dead; what is left to him, no one to be courted; the next day the place stands together, he with them
##   HD3 KEPT     after F5 and F9 he is widowed still; a neighbour and the child say so; nobody has met the dead
## Planted: N_HOUSEHOLD_PLANT=alone (HW1, HW2, HW3 red), unborn (HC1 to HC4 red), no_hours (HH1, HH2 red), behind (HR1 red), undying (HD2, HD3 red)
##   godot --headless --path game --script res://scenes/valley/n/tests/test_n_household_e2e.gd [-- where=village|home seed=1 only=wed, child, hours, room or death]

var home := false
var hh: ValleyHousehold = null
var love := ""
var only := ""


func _run() -> void:
	ValleyHousehold.planted = OS.get_environment("N_HOUSEHOLD_PLANT")
	home = home or OS.get_cmdline_user_args().has("where=home")
	await super._run()


## In Belorgard he is not to be taken to the village first.
func go(r: Dictionary) -> bool:
	if not home:
		return await super.go(r)
	var g := ValleyFamily.of(v).green_pos
	LJ.stand(v, g + Vector3(4.0, 0.0, 0.0))
	await D.frames(240)
	return true


func again() -> void:
	await shut()
	await reload()
	vf = ValleyFamily.of(v)
	hh = ValleyHousehold.of(v)
	await D.frames(60)
	for i in 3000:
		if home or (town(rec) != null and town(rec).live and not town(rec).ctx.is_empty()):
			break
		if i == 600:
			print("NOTE the village sleeps after the load, he is at %s" % v.player_actor.global_position)
			LJ.stand(v, Vector3((rec["pos"] as Vector2).x + 4.0, 0, (rec["pos"] as Vector2).y))
		await physics_frame


func shut() -> void:
	for _i in 8:
		if not ValleyTalk.of(v).is_open() and not v._is_any_modal_open() and not v.back_is_taken():
			return
		await D.press(&"menu_back")
		await D.frames(8)


func talk() -> ResidentTalk:
	return ValleyTalk.of(v) if home else SettlementTalk.of(v)


## Where somebody is: {pos, out (to be met), kind}.
func seen(key: String) -> Dictionary:
	if home:
		var a := v.ai_director.residents.agent(key)
		return {} if a == null else {"pos": a.pos, "out": a.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK], "kind": a.activity, "still": a.phase == ValleyResidents.PH_AT, "name": a.speaker, "age": a.age}
	var b := SettlementTalk.crowd_of(v).agent(key)
	return {} if b == null else {"pos": b.pos, "out": b.phase != SettlementCrowd.PH_INDOORS, "kind": b.place_kind, "still": b.phase == SettlementCrowd.PH_AT, "name": b.name, "age": b.age}


func speak(key: String) -> bool:
	for t in 8:
		await shut()
		var s := seen(key)
		if s.is_empty():
			return false
		if bool(s["out"]):
			var at: Vector3 = s["pos"]
			var me := v.player_actor.global_position
			if Vector2(at.x - me.x, at.z - me.z).length() > 25.0:
				LJ.stand(v, Vector3(at.x + 3.0, 0.0, at.z))
				await D.frames(90)
				at = seen(key).get("pos", at)
			var side := Vector3(1.1, 0, 0).rotated(Vector3.UP, t * 1.3)
			await D.run_to(at + side, at, 0.2)
			await D.frames(8)
			if v.hud.prompt_text().contains("Enter "):      # (the key is a door's there: whoever reads that steps to their other side)
				continue
			await D.press(&"interact")
			await D.frames(10)
			if talk().is_open() and talk().talking_key == key:
				print("SAYS %s | %s" % [seen(key).get("name", ""), str((talk().last_response.get("lines", []) as Array).map(func(l: Dictionary) -> String: return "[%s] %s" % [l.get("kind", ""), l["text"]])).left(400)])
				return true
			print("NOTE beside %s (%s): '%s', HUD '%s', opens %s" % [seen(key).get("name", key), s["kind"], v.interact_prompt(), v.hud.prompt_text(), talk().talking_key if talk().is_open() else "nothing"])
		await D.frames(40)
	return false


func said() -> PackedStringArray:
	return PackedStringArray((talk().last_response.get("lines", []) as Array).filter(func(l: Dictionary) -> bool: return String(l.get("kind", "")) == "family").map(func(l: Dictionary) -> String: return String(l["text"])))


func rows() -> Array:
	return (talk().last_response.get("menu", []) as Array).map(func(m: Dictionary) -> String: return String(m["id"]))


func pick(id: String) -> Dictionary:
	var t := talk()
	if not rows().has(id):
		return {}
	t.panel.choice_selected.emit(t.talking, id)
	await D.frames(6)
	return t.last_response


func kids() -> Array:
	return vf.state(v.local_slot).get("children", [])


func spouse() -> Dictionary:
	return vf.state(v.local_slot).get("spouse", {})


func free_ones() -> Array:
	var out: Array = []
	if home:
		for a: ValleyResidents.Agent in v.ai_director.residents.agents:
			var p := v.session.deeds.person_by_key(a.key)
			if p != 0 and bool(vf.court_status(v.local_slot, p)["ok"]) and not vf.not_looking(a.key) and not a.key.begins_with("children"):
				out.append(a.key)
	else:
		for b: SettlementCrowd.Agent in town(rec).agents:
			if ValleyFamily.free_to_wed(town(rec).cast, b.r) and b.age == "adult" and not vf.not_looking(b.key):
				out.append(b.key)
		for b2: SettlementCrowd.Agent in town(rec).agents:
			if ValleyFamily.free_to_wed(town(rec).cast, b2.r) and b2.age != "adult" and not vf.not_looking(b2.key):
				out.append(b2.key)
	return out


func pass_to(h: float) -> void:
	await shut()
	if TownLife.hour_of(v) > h + 0.02:
		await morrow(h)
	else:
		await hour_to(h)


## One of `keys` at an hour they are out: [key, what they said of the family], ["", []] when nobody could be spoken with.
func one_of(keys: Array, skip: Array) -> Array:
	for k: String in keys:
		if not k in skip and bool(seen(k).get("out", false)) and await speak(k):
			if "".join(said()) != "":
				return [k, said()]
			print("NOTE %s says nothing of it; told: %s, day %d" % [k, str((spouse().get("told", {}) as Dictionary).keys()), vf.day() - int(spouse().get("wed_day", 0))])
	print("NOTE nobody of them at %.1f h: %s" % [TownLife.hour_of(v), ", ".join(PackedStringArray(keys.filter(func(k: String) -> bool: return not k in skip).map(func(k: String) -> String: return "%s %s" % [String(seen(k).get("name", k)).get_slice(" ", 0), seen(k).get("kind", "gone")])))])
	return ["", PackedStringArray()]


func _play() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = a.get_slice("=", 1)
	hh = ValleyHousehold.of(v)
	var slot := v.local_slot
	await pass_to(10.0)
	for k: String in free_ones():
		for _n in 3:
			for h: float in [10.0, 12.2, 14.0, 17.0]:
				if love == "" and TownLife.hour_of(v) <= h + 0.5:
					await pass_to(h)
					var near := await speak(k)
					for _m in 5:                          # courting is offered once they know each other a little (court.known_from, known_times)
						if not near or rows().has("family:court"):
							break
						near = await speak(k)
					if near and rows().has("family:court"):
						await pick("family:court")
						if rows().has("family:walk"):
							love = k
			if love != "":
				break
			await morrow(9.0)
		if love != "":
			break
	print("NOTE he courts %s" % str(seen(love)).left(160))
	if love == "":
		_ok("HW0", false, "somebody is to be courted")
		return
	for s: Dictionary in (vf._live_state(slot)["suitors"] as Dictionary).values():
		s["approval"] = 95                                  # HARNESS
	var g := await pick("family:gift:honey_cake")
	await pick("family:propose")
	_ok("HW0", not vf.betrothed(slot).is_empty() and not g.is_empty(), "asked, and yes", str(vf.betrothed(slot)).left(120))
	await _wedding(slot)
	if spouse().is_empty():
		return
	if only in ["", "child"]:
		await _child()
	if only in ["", "hours"]:
		if only != "":
			await child_day(9, 10.0)
		await _hours()
	if not home and only in ["", "room"]:
		if only != "":
			await child_day(9, 10.0)
		await _room(slot)
	if only in ["", "death"]:
		if only != "":
			await child_day(9, 10.0)
		await _death(slot)
	ValleyHousehold.planted = ""


func _wedding(slot: int) -> void:
	await morrow(10.0)
	var wp := vf.wedding_place(slot)
	LJ.stand(v, (wp["pos"] as Vector3) + Vector3(14, 0, 3))
	await D.frames(1500)                                  # they walk there on their own feet
	var there := hh.here(slot)
	if not home:
		var kept := hh.guests(slot).filter(func(k3: String) -> bool: return hh._called_away(town(rec), k3, HouseholdDay.sec("wedding")))
		ValleyHousehold.planted_called = true
		var was := hh._guests.duplicate(true)
		hh._guests.clear()
		var asked := hh.guests(slot)
		ValleyHousehold.planted_called = false
		hh._guests = was
		var busy := asked.filter(func(k4: String) -> bool: return hh._called_away(town(rec), k4, HouseholdDay.sec("wedding")))
		_ok("HW1", kept.is_empty(), "nobody is asked whom a matter of the village keeps elsewhere that morning", "%d asked; planted, as it was: %d of them could not come" % [hh.guests(slot).size(), busy.size()])
	for _i in 6:                                          # who of those asked is where, while they come
		var told := PackedStringArray()
		for k: String in hh.guests(slot):
			var g := seen(k)
			told.append("%s %s%s %.0f m" % [String(g.get("name", k)).get_slice(" ", 0), "stands" if bool(g.get("still", false)) else ("walks" if bool(g.get("out", false)) else "indoors"), " " + String(g.get("kind", "")),
				Vector2((g.get("pos", Vector3.ZERO) as Vector3).x - (wp["pos"] as Vector3).x, (g.get("pos", Vector3.ZERO) as Vector3).z - (wp["pos"] as Vector3).z).length()])
		print("NOTE the wedding at %.2f h: %d there; %s" % [TownLife.hour_of(v), there.size(), ", ".join(told)])
		if _i == 0 and not home:
			var tw2 := town(rec)
			for k2: String in hh.guests(slot):
				var b2: SettlementCrowd.Agent = tw2.by_key.get(k2)
				if b2 != null and b2.place_kind != "wedding":
					print("NOTE   %s: bidden %s, called %s, asked %s; by_hour %s hours %s, drawn %s synced %s held %s sky %s" % [b2.name, tw2.bidden.get(k2, []), tw2.called.get(k2, []), tw2.asked.get(k2, []), b2.spots[b2.by_hour[10]]["kind"], b2.spots[b2.hours[10]]["kind"], b2.drawn, b2.synced, b2.held, SettlementTalk.crowd_of(v).sky_asks])
		if there.size() >= 6:
			break
		await D.frames(600)
		there = hh.here(slot)
	var open := false
	for side: Vector3 in [Vector3(1.6, 0, 0), Vector3(-1.6, 0, 0), Vector3(0, 0, 1.6), Vector3(0, 0, -1.6), Vector3(5.5, 0, 0), Vector3(-5.5, 0, 0), Vector3(0, 0, 5.5), Vector3(0, 0, -5.5)]:
		await shut()
		await D.run_to((wp["pos"] as Vector3) + side, wp["pos"])
		await D.frames(20)
		await D.press(&"interact")
		await D.frames(6)
		if vf.card_open():
			open = true
			break
	var body := hh.wedding_body(slot)
	var before := purse()
	var vows: bool = await D.click("vows_treat")
	if not vows:
		await D.click("vows")
	await D.frames(500)
	_ok("HW1", open and there.size() >= 6 and there.size() <= 12 and body.contains(String(there[0])) and vows and purse() == before - 40 and hh.last_line != "" and not spouse().is_empty(),
		"the neighbours stand round the two, and are named", "%d there; '%s'; %s; purse %d" % [there.size(), body, vf.remarks.slice(-3), purse() - before])
	if spouse().is_empty() or not only in ["", "wed"]:
		return
	await pass_to(minf(TownLife.hour_of(v) + 1.2, 23.0))
	await D.frames(900)
	var who: Array = spouse().get("guests", [])
	var at_inn := who.filter(func(k: String) -> bool: return _at_inn(k)).size()
	await pass_to(TownLife.hour_of(v) + 3.2)              # the feast is over: they go about their day, and talk
	await D.frames(400)
	var one := await one_of(who, [])
	var two := await one_of(who, [one[0]])
	_ok("HW2", at_inn >= who.size() / 2 and at_inn > 0 and not (one[1] as PackedStringArray).is_empty() and not (two[1] as PackedStringArray).is_empty() and one[1] != two[1],
		"they drink to the two at the inn, and speak of them afterwards", "%d of %d at the inn; %s | %s" % [at_inn, who.size(), one, two])
	await again()
	var rep := ["", PackedStringArray(["?"])]
	for h2: float in [0.0, 10.2, 14.2]:
		if h2 > 0.0 and rep[0] == "":
			await shut()
			await pass_to(h2)
			await D.frames(200)
		if rep[0] == "" and one[0] != "" and await speak(String(one[0])):
			rep = [one[0], said()]
	var three := await one_of(who, [one[0], two[0]])
	for h: float in [10.2, 12.2, 14.2, 16.5]:                # the next day then, as they come out of doors
		if three[0] == "":
			await shut()
			await pass_to(h)
			await D.frames(200)
			three = await one_of(who, [one[0], two[0]])
	_ok("HW3", (rep[1] as PackedStringArray).is_empty() and not (three[1] as PackedStringArray).is_empty(), "after F5 and F9 nobody says it twice, and others say it still", "%s | %s" % [rep, three])


func _at_inn(k: String) -> bool:
	if home:
		return v.ai_director.residents.agent(k).zone == "inn_tables"
	var w := SettlementTalk.crowd_of(v).whereabouts(int(rec["settlement_id"]), k)
	return String(w.get("kind", "")) == "inn"


## To the day `n` of the first child's life, at hour `h`.
func child_day(n: int, h: float) -> void:
	for _i in 30:
		if not kids().is_empty() and vf.day() - int(kids()[0]["born_day"]) >= n:
			break
		await morrow(h)
	await pass_to(h)
	if home:
		var g := vf.green_pos
		LJ.stand(v, g + Vector3(4, 0, 0))
	else:
		LJ.stand(v, Vector3((rec["pos"] as Vector2).x + 4.0, 0, (rec["pos"] as Vector2).y))
	await D.frames(400)


func _child() -> void:
	var slot := v.local_slot
	await child_day(0, 11.0)
	if kids().is_empty():
		_ok("HC1", false, "a child is born")
		return
	var c: Dictionary = kids()[0]
	var name := String(c["given_name"])
	var key := ValleyHousehold.child_key(slot, c)
	var cs := hh.cradles(slot)
	var looked := ""
	if not cs.is_empty():
		var at: Vector3 = cs[0][1]
		for side: Vector3 in [Vector3(1.2, 0, 0), Vector3(-1.2, 0, 0), Vector3(0, 0, 1.2), Vector3(0, 0, -1.2)]:
			await shut()
			LJ.stand(v, at + side * 1.2)
			await D.frames(20)
			await D.run_to(at + side, at)
			await D.frames(10)
			if v.hud.prompt_text().contains(name):
				await D.press(&"interact")
				await D.frames(6)
				looked = vf.last_toast
				break
	await pass_to(22.5)
	_ok("HC1", looked.contains(name) and hh.cradles(slot).is_empty(), "a cradle by the door by day, and E looks in", "%s; %s" % [looked, cs])
	await child_day(4, 9.0)
	var s := seen(key)
	var spoke := await speak(key)
	var words := said()
	var n_lines := (talk().last_response.get("lines", []) as Array).size() if spoke else 0
	var menu := rows() if spoke else []
	var played := await pick("family:play")
	var twice := await pick("family:play")
	_ok("HC2", spoke and words.size() == 1 and n_lines == 1 and menu == ["family:play", "family:asked", "farewell"] and str(played.get("lines", [])) != str(twice.get("lines", [])) and int(kids()[0]["bond"]) > 30 - 5,
		"it plays before the door, and speaks for itself", "%s; %s; %s; then %s" % [str(s), words, str(played.get("lines", [])).left(140), str(twice.get("lines", [])).left(80)])
	await child_day(9, 10.0)
	var by_day := seen(key)
	var ran := await speak(key)
	var told := await pick("family:asked")
	var sex := String(kids()[0].get("sex", ""))
	await again()
	await pass_to(23.0)
	await D.frames(400)
	var by_night := seen(key)
	var many: int = (v.ai_director.residents.agents if home else town(rec).agents).filter(func(a: Object) -> bool: return String(a.get(&"key")).begins_with("family_")).size()
	_ok("HC3", bool(by_day.get("out", false)) and ran and not (told.get("lines", []) as Array).is_empty() and not by_night.is_empty() and not bool(by_night["out"]) and String(kids()[0].get("sex", "")) == sex and many <= kids().size() and many > 0,
		"it runs about by day and sleeps by night, the same after F5 and F9", "%s; %s; %d of %d" % [by_day, by_night, many, kids().size()])
	await child_day(15, 10.0)
	var youth := seen(key)
	await child_day(21, 10.0)
	var grown := seen(key)
	var spoke2 := await speak(key)
	_ok("HC4", String(youth.get("age", "")) == "youth" and bool(youth.get("out", false)) and String(grown.get("age", "")) == "adult" and spoke2 and not vf.grown_heir(slot).is_empty(),
		"a youth lends a hand; grown, it may take up the road", "%s; %s; %s" % [youth, grown, said()])


## His own feet over the step of the house `f`, by E.
func _step(f: Dictionary, h: Dictionary, inward: bool) -> bool:
	var room := (ValleyLife.of(v).provider("property") as ValleyHomesLife).room
	for i in 6:
		await shut()
		var sill: Vector3 = f["door"]
		var o: Vector3 = f["out"]
		await D.run_to(sill + o * (0.9 if inward else -0.6), sill - o * (2.0 if inward else -2.0), 0.3)
		await D.frames(20)
		await D.press(&"interact")
		await D.frames(40)
		if ValleyHouseRoom.in_house(f, v.player_actor.global_position) == inward:
			return true
	print("NOTE the step of %s: '%s', %s" % [h["label"], v.interact_prompt(), room.is_shut(String(h["site"]))])
	return false


func _room(slot: int) -> void:
	var free := TownDuties.homes_of(v, int(rec["settlement_id"]))
	if free.is_empty():
		_ok("HR1", false, "the village has an empty house")
		return
	var h: Dictionary = free[0]
	v.session.surfaces.credit_coin(slot, 1500)            # HARNESS: the price is not earned here
	v.session.purse.reconcile(slot)
	await pass_to(11.0)
	await home_door(h)
	var bought: bool = await D.click("home_buy")
	await pass_to(19.4)
	var key := ValleyHousehold.child_key(slot, kids()[0])
	var f := {}
	for _i in 2400:                                       # they walk home to it, and the room is read
		await physics_frame
		f = (ValleyLife.of(v).provider("property") as ValleyHomesLife).room.frame(v, String(h["site"]))
		if not f.is_empty() and not bool(seen(love)["out"]) and not bool(seen(key)["out"]) and _i > 300:
			break
	var went := not f.is_empty() and await _step(f, h, true)
	await D.frames(60)
	var a := seen(love)
	var b := seen(key)
	var me := v.player_actor.global_position
	var stand := went and ValleyHouseRoom.in_house(f, a["pos"]) and ValleyHouseRoom.in_house(f, b["pos"]) and (a["pos"] as Vector3).distance_to(b["pos"]) > 0.5 \
		and (a["pos"] as Vector3).distance_to(me) > 0.5 and (b["pos"] as Vector3).distance_to(me) > 0.5
	var heard := []
	for k: String in [love, key]:
		for t in 5:
			await shut()
			var at: Vector3 = seen(k)["pos"]
			await D.run_to(at + Vector3(0.9, 0, 0).rotated(Vector3.UP, t * 1.3), at, 0.4)
			await D.frames(8)
			await D.press(&"interact")
			await D.frames(10)
			if talk().is_open() and talk().talking_key == k:
				heard.append("".join(said()))
				break
			print("NOTE in the room beside %s: '%s'" % [k, v.interact_prompt()])
	await D.frames(20)
	await shut()
	await D.frames(30)
	var stay := ValleyHouseRoom.in_house(f, seen(love).get("pos", Vector3.INF)) if went else false
	_ok("HR1", bought and stand and stay and heard.size() == 2 and heard[0] != "" and heard[1] != "", "in the room of %s the family stands, and speaks with him" % h["label"], "%s %s; %s; %s; %s" % [bought, went, a, b, heard])
	if not went:
		return
	await _step(f, h, false)
	await D.frames(60)
	var drawn := SettlementTalk.crowd_of(v).drawn_agents().filter(func(x: SettlementCrowd.Agent) -> bool: return x.key in [love, key])
	await morrow(10.0)
	await _step(f, h, true)
	await D.frames(400)
	var still := SettlementTalk.crowd_of(v).drawn_agents().filter(func(x: SettlementCrowd.Agent) -> bool: return x.key in [love, key] and ValleyHouseRoom.in_house(f, x.pos))
	_ok("HR2", drawn.is_empty() and still.size() <= int(not bool(seen(love)["out"])), "he goes out and they are behind their door; by day the room is empty", "%s; %s; %s" % [drawn.size(), still.size(), seen(key)])
	await _step(f, h, false)


## Husband or wife spoken with, at whatever hour of the day they are out.
func meet_love() -> bool:
	for h: float in [8.0, 10.2, 11.2, 12.2, 14.0, 16.0, 17.2]:
		if TownLife.hour_of(v) > h + 0.5:
			continue
		await pass_to(h)
		await D.frames(200)
		if bool(seen(love).get("out", false)) and await speak(love):
			return true
	return false


func _hours() -> void:
	await pass_to(17.1)
	await D.frames(300)
	var key := ValleyHousehold.child_key(v.local_slot, kids()[0]) if not kids().is_empty() else ""
	var met := bool(seen(love).get("out", false)) and await speak(love)
	if not met:                                            # late at work: at the door of the house then, on the next evening
		await morrow(17.6)
		await D.frames(300)
		met = await speak(love)
	var ate := await pick("family:supper")
	if ate.is_empty():
		await pick("family:household")
		ate = await pick("family:supper")
	await pick("family:household")
	var twice := await pick("family:supper")
	await pass_to(19.3) if TownLife.hour_of(v) < 19.3 else await morrow(19.3)
	await D.frames(1200)
	var s := seen(love)
	var c := seen(key)
	_ok("HH1", met and not ate.is_empty() and str(ate.get("lines", [])) != str(twice.get("lines", [])) and not s.is_empty() and not bool(s["out"]) and not bool(c.get("out", true)),
		"supper together at home", "%s; %s; then %s; at seven %s, %s" % [met, str(ate.get("lines", [])).left(160), str(twice.get("lines", [])).left(90), s, c])
	await morrow(8.0)
	await meet_love()
	for _d in 4:
		await morrow(8.0)
	var n_days := vf.day() - int(spouse().get("talk_day", vf.day()))      # (by the book: on the first of them they may not have been met)
	var found := await meet_love()
	_ok("HH2", found and n_days in [4, 5] and "".join(said()).contains("%d days" % n_days), "four days without a word are counted", str(said()))


func _death(slot: int) -> void:
	await morrow(8.0)
	hh.fall_ill(slot)                                      # HARNESS
	await pass_to(10.3)
	await D.frames(400)
	var before_door := seen(love)
	var met := await speak(love)
	var ill := said()
	await pick("family:household")
	var sat := await pick("family:sit")
	var healer := await pick("family:healer")
	var r: Dictionary = (spouse().get("ill", {}) as Dictionary).duplicate()
	await pass_to(15.0)
	await D.frames(900)
	var later := seen(love)
	for _d in 10:
		if (spouse().get("ill", {}) as Dictionary).is_empty():
			break
		if await _sits():
			pass
		await morrow(8.0)
	_ok("HD1", met and ill.size() == 1 and not sat.is_empty() and not healer.is_empty() and int(r.get("care", 0)) == 1 and bool(r.get("healer", false)) and not bool(later["out"]) and not spouse().is_empty() and (spouse().get("ill", {}) as Dictionary).is_empty(),
		"ill at home, before the door for a while; cared for, and up again", "%s; %s; %s; then %s" % [before_door, ill, r, later])
	hh.fall_ill(slot)                                      # HARNESS: one nobody cares for, that ends badly tomorrow
	var sp: Dictionary = vf._live_state(slot)["spouse"]
	var band := hh._band(int(sp["npc_id"]))
	var bad: Dictionary = sp["ill"]
	for back in 400:
		bad["since"] = vf.day() - back
		bad["days"] = back + 1
		if back > 0 and HouseholdDay.dies(vf._seed(), int(sp["npc_id"]), bad, band):
			break
	var name := HouseholdDay.first(String(sp["name"]))
	var had := purse()
	await morrow(8.0)
	await D.frames(300)
	var left := purse() - had
	var gone := spouse().is_empty() and not bool(seen(love).get("out", false))
	print("NOTE the morning after: %s, spouse %s" % [seen(love), spouse()])
	var feed := str(v.session.notice_feed.to_dict(slot))
	await morrow(11.1 if home else 10.2)
	await D.frames(1200)
	var stood := ""
	var at: Vector3 = ValleyLivesLife.grave_at(v, int((TownLives.funeral(ValleyLivesLife.lives(v), int(ValleyLivesLife.lives(v)["n"]))).get("grave", 0))) if home else hh.vigil_at(slot)
	var ring: int = (v.ai_director.residents.agents.filter(func(a: ValleyResidents.Agent) -> bool: return a.activity == "mourning").size() if home
		else town(rec).agents.filter(func(b: SettlementCrowd.Agent) -> bool: return b.place_kind == "mourn").size())
	if at.is_finite():
		LJ.stand(v, at + Vector3(0, 0, 9))
		await D.frames(200)
		for side: Vector3 in [Vector3(0, 0, 2.4), Vector3(2.4, 0, 0.6), Vector3(-2.4, 0, 0.6), Vector3(0, 0, -2.4), Vector3(4.5, 0, 0), Vector3(-4.5, 0, 0)]:
			await shut()
			await D.run_to(at + side, at)
			await D.frames(15)
			if v.hud.prompt_text().contains(name):
				stood = v.hud.prompt_text()
				await D.press(&"interact")
				await D.frames(10)
				break
	_ok("HD2", gone and left >= 40 and left <= 100 and feed.contains(name) and ring >= 3 and stood != "" and hh.mourning(slot),
		"dead, and what is left to him; the next day they stand together, he with them", "gone %s, left %d, told %s; %d there; '%s'" % [gone, left, feed.contains(name), ring, stood])
	await again()
	await pass_to(maxf(14.2, TownLife.hour_of(v) + 0.05))
	await D.frames(300)
	var one := ["", PackedStringArray()]
	var court := false
	ValleyFamily.planted = "at_once"                  # (the row would come at the second talk with anybody free: that it does not is the mourning's doing)
	for a2: Object in (v.ai_director.residents.agents if home else town(rec).agents):
		var k := String(a2.get(&"key"))
		if k != love and not k.begins_with("family_") and not String(a2.get(&"age")) == "child" and bool(seen(k)["out"]) and await speak(k):
			court = court or rows().has("family:court")
			if one[0] == "" and "".join(said()) != "":
				one = [k, said()]
				break
	ValleyFamily.planted = ""
	var kid := PackedStringArray()
	if not kids().is_empty() and await speak(ValleyHousehold.child_key(slot, kids()[0])):
		kid = said()
	var words := (HouseholdDay.sec("child")["mourn"] as Array)
	_ok("HD3", spouse().is_empty() and not hh.late(slot).is_empty() and one[0] != "" and not court and kid.size() == 1 and words.has(kid[0]) and (home or not bool(seen(love).get("out", false))),      # (at home somebody else has the post and its key by then)
		"after F5 and F9 he is widowed, and they are sorry", "%s; %s" % [one, kid])


## The hour at the bedside, whenever they are before the door.
func _sits() -> bool:
	await pass_to(10.3)
	await D.frames(300)
	if not await speak(love):
		return false
	await pick("family:household")
	return not (await pick("family:sit")).is_empty()
