extends "res://tests/pr/test_town_works.gd"
## Cloud PR gate: a hungry town stands before its granary (RiotCrew, TownRiot; SIM_CONTRACT 20.27, 20.28).
## The near country's places, without a window:
##   TR1 ten to fourteen (all a small place has) before the door of every place, an arm's length apart and clear of the houses, the watch between; all of them there at
##       ten and at five, nobody at seven in the evening; a feast does not send them home, a plague does
##   TR2 what the Chronicle's events say of it: lasting, ended, by whom, forgotten; PLANTED: another town's end does not end it
## A real journey (a rising the Chronicle itself makes in the near country):
##   TR3 told once in the next place, and it is on the map; who stands there says something of it
##   TR4 by the key: sacks out of his pack and bought there; with the last the Chronicle has its end by him, and they go home
##   TR5 F5 and F9: nobody stands there, and they speak of it as his doing
##   -- only=home: the player's own town has risen (a seed where it does):
##   TR6 he is told so; from seven to six ten to fourteen of its own people stand before the granary, three more in the watch's coat between, on free
##       ground, an arm's length apart, none with the name of one of the town's cast; in the evening nobody
##   TR7 the way he takes (way=) by the key, and TR8 F5, F9 and what is said of it, as above
##   -- way=stand|clear: TR4 is the side he takes, in blows by the key (wants a place with a watch: a town)
##   -- way=word: TR4 is the word to the ruler instead: what the card promised is on the road
##   godot --headless --path game --script res://tests/pr/test_town_riot.gd [-- only=laid|journey way=bread|word preset=dark_age seed=15; 29 for the sides]   (exit = failures)

var opt := {"only": "", "way": "bread", "preset": "dark_age", "seed": "15", "years": "50"}


func _go() -> void:
	u = U.new("town_riot")
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		if kv.size() == 2:
			opt[kv[0]] = kv[1]
	if not opt["only"] in ["journey", "home"]:
		_events()
		_laid_out()
	if opt["only"] == "home":
		await _at_home()
	elif opt["only"] != "laid":
		await _played()
	if launcher != null and is_instance_valid(launcher):
		(launcher as Node).queue_free()
	await process_frame
	await process_frame
	quit(u.finish())


func _laid_out() -> void:
	var dz: RegionDesign = (Cost.lay("old_empire", 1, 0) as Dictionary)["design"]
	var w := FakeWorld.new()
	var rg := FakeRegion.new()
	rg.design = dz
	w.region = rg
	root.add_child(w)
	clock = ValleyClock.new()
	sc = SettlementCrowd.new()
	root.add_child(sc)
	sc.setup(w, clock, dz, {"visuals": false, "world_seed": 1})
	var bad: Array = []
	var matters: Array = []
	var n := 0
	for tw: SettlementCrowd.Town in sc.towns:
		if not (CityDay.has_day(tw.rec) or VillageDay.has_day(tw.rec)):
			continue
		n += 1
		sc._wake(tw)
		give(tw)
		var crew := RiotCrew.of(tw.rec, tw.cast, tw.ctx, 500 + n, sc.seed_val)
		var st: Array = crew["stands"]
		var near := INF
		for i in st.size():
			for k in i:
				near = minf(near, (st[i] as Vector2).distance_to(st[k]))
		var shut := st.filter(func(p: Vector2) -> bool: return not WorksCrew._free(tw.rec, p, 0.3) and not st.slice(0, (crew["watch"] as Array).size()).has(p))
		sc.set_to_work(tw.idx, crew)
		var all := (crew["who"] as Dictionary).size()
		var folk := RiotCrew.people(tw.rec, tw.cast, tw.ctx, 500 + n, sc.seed_val)
		var free := (folk["crowd"] as Array).size() + (folk["watch"] as Array).size()      # a hamlet has no fourteen, and a village no watch
		var ten := at(tw, 10.0).size()
		var five := at(tw, 17.0).size()
		var eve := at(tw, 19.0).size()
		# a matter calls three of them away, one of whom has given his word for it
		var some := (folk["crowd"] as Array).slice(0, 3)
		if some.size() == 3 and not (folk["next"] as Array).is_empty():
			var calls := {}
			for k: String in some:
				calls[k] = [[8, 18, "home", ""]]
			var sworn := crew.duplicate(true)
			sworn["sure"] = [some[0]]
			sc.set_to_work(tw.idx, sworn)
			sc.call_out(int(tw.rec["settlement_id"]), calls)
			give(tw)
			var by := WorksCrew.today(tw.working, tw.day, tw.called)
			var alone := sworn.merged({"next": []}, true)
			var few := WorksCrew.today(alone, tw.day, tw.called).size()
			matters.append([tw.rec["name"], all, by.size(), some.map(func(k: String) -> bool: return by.has(k)), few, at(tw, 10.0).size()])
			sc.call_out(int(tw.rec["settlement_id"]), {})
			sc.set_to_work(tw.idx, crew)
		give(tw, {"feast": true, "rest": true})
		var feast := at(tw, 10.0).size()
		give(tw, {"crises": ["plague"]})
		var sick := at(tw, 10.0).size()
		sc.set_to_work(tw.idx, {})
		give(tw)
		var row := [tw.rec["name"], tw.rec.get("tier", "?"), all, (crew["watch"] as Array).size(), free, snappedf(near, 0.01), shut.size(), ten, five, eve, feast, sick, at(tw, 10.0).size()]
		print("NOTE %s" % str(row))
		if all < 6 or all != free or near < 0.7 or not shut.is_empty() or ten != all or five != all or eve != 0 or feast != all or sick != 0 or not at(tw, 10.0).is_empty():
			bad.append(row)
	u.check(n >= 3 and bad.is_empty(), "TR1 in %d places they stand before the granary, in its hours, and go home after" % n, bad)
	u.check(not matters.is_empty() and matters.all(func(m: Array) -> bool: return m[3] == [true, false, false] and m[4] == m[1] - 2 and m[2] >= mini(m[1], m[4] + 1) and m[5] == m[2]),
		"TR1b whom a matter calls away has another in his place, and who gave his word comes; PLANTED: with nobody to ask there are two fewer", matters)
	sc.queue_free()
	sc = null
	w.free()


func _events() -> void:
	var ev := func(id: int, day: int, step: int, place: int, who: Array, p1 := 0) -> Dictionary:
		return {"id": id, "kind": TownRiot.KIND, "subkind": step, "place": place, "tick": day * 1440 + 5, "payload0": 230, "payload1": p1,
			"actors": who.map(func(p: int) -> Dictionary: return {"id": p, "type": TownRiot.T_PERSON, "role": 0}) + [{"id": 9, "type": 5, "role": 0}]}
	var evs := [ev.call(1, 100, 1, 7, [70], 1), ev.call(2, 101, 1, 8, [70], 2), ev.call(3, 102, 5, 7, [70, 55])]
	var a := TownRiot.rows(evs, 102)
	var by: Array = a.filter(func(r: Dictionary) -> bool: return r["sid"] == 7)
	var other: Array = a.filter(func(r: Dictionary) -> bool: return r["sid"] == 8)
	u.check(a.size() == 2 and by[0]["end"] == "given" and (by[0]["by"] as Array).has(55) and by[0]["why"] == "empty" and TownRiot.lasts(other[0]) and other[0]["ruler"] == 70,
		"TR2 the end of one town's rising is its own", a)
	u.check(TownRiot.rows(evs, 140).is_empty() and TownRiot.rows(evs, 110).size() == 1, "TR2b after three weeks nobody speaks of it, and one without an end is not for ever", TownRiot.rows(evs, 110))


# ------------------------------------------------------------------ a journey

func riot() -> TownRiot:
	return TownRiot.part_of(v)


func _near_riot() -> Dictionary:
	for rec: Dictionary in v.world.region.design.settlement_recs:
		var r := riot().of_town(v, int(rec["settlement_id"]))
		if TownRiot.lasts(r) and TownLife.today(v) <= int(r["day"]) + 1 and (CityDay.has_day(rec) or VillageDay.has_day(rec)):
			return {"rec": rec, "r": r}
	return {}


func standing(sid: int) -> Array:
	return TownRiot.there(town(sid)) if town(sid) != null else []


## How many of them the day leaves there: not who is on the road to a market or the next place (WorksCrew.today), nor who waits in line at the
## baker's just now, as one does in a hungry town.
func called_out(sid: int) -> int:
	var who := WorksCrew.today(town(sid).working, town(sid).day, town(sid).called)
	return who.size() - town(sid).agents.filter(func(a: SettlementCrowd.Agent) -> bool: return who.has(a.key) and a.place_kind == "queue").size()


func to_speaker(sid: int) -> void:
	for _i in 1500:
		await physics_frame
		if standing(sid).size() >= called_out(sid):
			break
	var f := voice(sid)
	if f.is_empty():
		return
	var away: Vector2 = town(sid).working["face"]
	var at: Vector2 = f["pos"]
	LJ.stand(v, Vector3(at.x - away.y * 1.3, 0, at.y + away.x * 1.3), Vector3(at.x, 0, at.y))      # from the side, between the crowd and the watch
	await D.frames(30)
	at = voice(sid)["pos"]
	LJ.face(v, Vector3(at.x, 0, at.y))
	await D.frames(10)


func voice(sid: int) -> Dictionary:
	return riot().voice(v, "s%d" % sid)


func body() -> String:
	return String((ValleyLife.of(v).provider("townlife") as TownLife).last_card.get("body", ""))


## The attack key at the nearest foe who still stands, till the fight is over.
func _strike_till_over(f: Dictionary) -> void:
	var enc: ValleyCombatEncounters = v.combat_encounters
	for _i in 9000:
		await physics_frame
		if riot().fight.is_empty():
			break
		if _i % 12 != 0:
			continue
		var best := {}
		for id: String in f["foes"]:
			var st := enc.get_target_status(id)
			if not st.is_empty() and bool(st["alive"]) and String(st["state"]) != "floored" and (best.is_empty() or v.player_actor.global_position.distance_to(st["pos"]) < v.player_actor.global_position.distance_to(best["pos"])):
				best = st
		if not best.is_empty():
			LJ.face(v, best["pos"])
			if v.player_actor.global_position.distance_to(best["pos"]) < 2.2:
				await D.press(&"attack")


## He takes a side by the key, and strikes by the key till nobody of the other side stands.
func _side_by_blows(sid: int, prompt: String) -> void:
	var stood := standing(sid).size()
	await D.click("%s:%s" % [TownRiot.PART, opt["way"]])
	await D.frames(10)
	var f: Dictionary = riot().fight.duplicate()
	if f.is_empty():
		u.check(false, "TR4 it comes to blows", [prompt, D.card_ids(), stood])
		return
	var shown := standing(sid).size()
	var enc: ValleyCombatEncounters = v.combat_encounters
	await _strike_till_over(f)
	var r3 := riot().of_town(v, sid)
	print("NOTE end: %s" % riot().last_end)
	u.check(stood - shown == (f["foes"] as Array).size() and riot().fight.is_empty() and r3["end"] == ("opened" if String(opt["way"]) == "stand" else "cleared") and (r3["by"] as Array).has(TownRiot.person_of(v))
		and (f["foes"] as Array).all(func(id: String) -> bool: return enc.get_target_status(id).is_empty()), "TR4 by blows: his side has won, and the Chronicle has it", [stood, shown, f, r3])


func _played() -> void:
	D = TD.new(self, "town_riot")
	var j := await _begin(String(opt["preset"]), int(opt["seed"]), int(opt["years"]))
	D.v = v
	if not bool(j.get("ok", false)) or v == null or v.world.region == null:
		u.check(false, "TR3 New Journey lays the country", str(j.get("error", "")))
		return
	v.world.arrival_timeout_s = 300.0
	v.session.game_session.config_overrides["travel.encounter_rate"] = 0.0
	var orient := ValleyOrientation.of(v)
	if orient != null:
		orient.choose("skip")
	await D.frames(20)
	LJ.dry_sky(v)
	await hour_to(7.0)
	var f := _near_riot()
	var days := 0
	while f.is_empty() and days < 240:
		ValleyOrientation.pass_minutes(v, 1440)
		await D.frames(2)
		days += 1
		f = _near_riot()
	if f.is_empty():
		u.check(false, "TR3 a place of the near country rises within %d days" % days, [opt, riot().risings(v).size()])
		return
	var rec: Dictionary = f["rec"]
	var sid := int(rec["settlement_id"])
	var c: Vector2 = rec["pos"]
	print("NOTE after %d days: %s (%s) rises, %s" % [days, rec["name"], rec.get("tier", "?"), str(f["r"])])
	# ---- told, in the nearest other place and in its own words
	var there_ := riot().word_of(v, 0, c, 1)
	var twice := riot().word_of(v, 0, c, 2)
	var mark := MapKnowledge.of(v.session).mark_of(TownLife._slot(v), "%s:%d" % [TownRiot.PART, int(f["r"]["id"])])
	print("NOTE told: %s" % there_)
	u.check(there_.contains(String(rec["name"])) and twice == "" and not mark.is_empty() and not there_.contains("{"), "TR3 told once in the next place, and marked on the map", [there_, twice, mark])
	await hour_to(9.0)
	LJ.dry_sky(v)
	var here := Vector2(v.player_actor.global_position.x, v.player_actor.global_position.z)      # he comes to it by the road: where its day is known, and it is not yet out of doors
	var far := float(rec.get("radius", 0.0)) + SettlementCrowd.LIVE_M + TownCity.NEAR_M * 0.5
	if here.distance_to(c) > far:
		var by := c + (here - c).normalized() * far
		LJ.stand(v, Vector3(by.x, 0, by.y))
		await D.frames(150)
	print("NOTE from afar: live %s, crew %d" % [town(sid).live, (town(sid).working.get("who", {}) as Dictionary).size()])
	LJ.stand(v, Vector3(c.x, 0, c.y))
	var live := await wait_live(sid)
	LJ.dry_sky(v)
	await to_speaker(sid)
	var tw := town(sid)
	var says := standing(sid).map(func(a: SettlementCrowd.Agent) -> String: return TownRiot.talk_line(v, a))
	print("NOTE they say: %s" % str(says))
	u.check(live and says.size() == called_out(sid) and says.size() >= 6 and says.all(func(s: String) -> bool: return s != "" and not s.contains("{")), "TR3b %d stand there, and each has a word" % says.size(), [says.size(), called_out(sid), (tw.working.get("who", {}) as Dictionary).size(), TownLife.hour_of(v), tw.sick.keys(),
		tw.agents.filter(func(a: SettlementCrowd.Agent) -> bool: return (tw.working["who"] as Dictionary).has(String(a.r["id"])) and not standing(sid).has(a)).map(func(a: SettlementCrowd.Agent) -> Array: return [a.key, a.phase, a.place_kind, a.age, a.ill])])
	if voice(sid).is_empty():
		return
	var own: Dictionary = (v.session.chronicle.call(&"riot_state", sid, 0) as Dictionary).get("voice", {})
	var one := String(own.get("name", "-")).get_slice(" ", 0)
	u.check(int(voice(sid).get("id", 0)) == int(own.get("id", -1)) and standing(sid).all(func(a: SettlementCrowd.Agent) -> bool: return a.name.get_slice(" ", 0) != one), "TR3c who speaks for them is the Chronicle's own, %s, and no other there has the name" % one, [voice(sid), own])
	# ---- the key
	var slot := TownLife._slot(v)
	var ch: Object = v.session.chronicle
	v.session.surfaces.credit_goods(slot, &"grain", 4)      # four from his pack; the purse for the other two and the word
	v.session.surfaces.credit_coin(slot, 600)
	var own_name := TownRiot.first(voice(sid))
	var prompt := v.interact_prompt()
	await D.press(&"interact")
	await D.frames(6)
	print("NOTE %s | card: %s" % [prompt, body()])
	var p0 := purse()
	var g0: int = v.session.surfaces.goods_of(slot, &"grain")
	if String(opt["way"]) == "word":
		await D.click(TownRiot.PART + ":word")
		await D.frames(6)
		var cp := -1
		for want: int in [0, 100, 400]:
			if cp < 0 and int((ch.call(&"riot_state", sid, want) as Dictionary).get("load", 0)) > 0:
				cp = want
		var st: Dictionary = ch.call(&"riot_state", sid, maxi(cp, 0))
		print("NOTE card: %s | %s" % [body(), str(D.card_ids())])
		if cp < 0:
			u.check(false, "TR4 a cart would leave for one of the sums", st)
			return
		await D.click("%s:say%d" % [TownRiot.PART, cp])
		await D.frames(6)
		print("NOTE card: %s" % body())
		var carts := (ch.call(&"get_parties") as Array).filter(func(p: Dictionary) -> bool: return int(p.get("goal", p.get("dest", 0))) == sid)
		var r1 := riot().of_town(v, sid)
		u.check(prompt.contains(own_name) and purse() - p0 == -cp and r1["end"] == "heard" and (r1["by"] as Array).has(TownRiot.person_of(v)) and not carts.is_empty(),
			"TR4 the word: %d coppers, and the cart is on the road" % cp, [prompt, purse() - p0, r1, carts.size()])
	elif String(opt["way"]) in ["stand", "clear"]:
		await _side_by_blows(sid, prompt)
	else:
		var said: Array = []
		for k in 6:
			await D.click(TownRiot.PART + (":food" if k < 4 else ":buy"))
			await D.frames(6)
			said.append(body())
			print("NOTE card: %s" % body())
		var r2 := riot().of_town(v, sid)
		u.check(prompt.begins_with("[") and prompt.contains(own_name) and g0 - v.session.surfaces.goods_of(slot, &"grain") == 4 and purse() < p0 and r2["end"] == "given" and (r2["by"] as Array).has(TownRiot.person_of(v)) and String(said[4]).to_lower().contains("one more") and not str(said).contains("{"), "TR4 four sacks of his own and two bought: it is over, by him",
			[prompt, g0, v.session.surfaces.goods_of(slot, &"grain"), purse() - p0, r2])
	await D.click("leave")
	await D.frames(400)
	var left := standing(sid).size()
	# ---- F5, F9
	await D.press(&"quick_save")
	await D.frames(120)
	await D.press(&"quick_load")
	await D.frames(5)
	for _i in 18000:
		await physics_frame
		var w: Variant = launcher.get(&"active_world")
		if not (w is LivingValley) or (w as LivingValley).world == null or (w as LivingValley).world.region == null:
			continue
		v = w
		D.v = v
		if town(sid) != null and town(sid).live and not town(sid).ctx.is_empty() and not v.world.is_held(v.player_actor):
			break
	await D.frames(200)
	var after := riot().word_of(v, sid, c, 0)
	print("NOTE after: %s" % after)
	var kind := "end_%s_you" % {"word": "heard", "bread": "given", "stand": "opened", "clear": "cleared"}[String(opt["way"])]
	u.check(left == 0 and standing(sid).is_empty() and town(sid).working.is_empty() and (TownRiot.doc()[kind] as Array).has(after), "TR5 they have gone home, F5 and F9 leave it so, and it is spoken of as his doing", [left, standing(sid).size(), after])


# ------------------------------------------------------------------ his own town

func _arrive() -> bool:
	D = TD.new(self, "town_riot")
	var j := await _begin(String(opt["preset"]), int(opt["seed"]), int(opt["years"]))
	D.v = v
	if not bool(j.get("ok", false)) or v == null or v.world.region == null:
		return false
	v.world.arrival_timeout_s = 300.0
	v.session.game_session.config_overrides["travel.encounter_rate"] = 0.0
	var orient := ValleyOrientation.of(v)
	if orient != null:
		orient.choose("skip")
	await D.frames(20)
	LJ.dry_sky(v)
	return true


func _before(f: Dictionary) -> void:
	var away: Vector2 = RiotHome.place(v.ai_director.nav)["face"]
	var at: Vector2 = f["pos"]
	LJ.stand(v, Vector3(at.x + away.x * 1.2, 0, at.y + away.y * 1.2), Vector3(at.x, 0, at.y))
	await D.frames(40)
	LJ.face(v, Vector3(at.x, 0, at.y))
	await D.frames(10)


func _at_home() -> void:
	if not await _arrive():
		u.check(false, "TR6 New Journey lays the valley")
		return
	await hour_to(7.0)
	var home := int(v.session.active_settlement_id)
	var days := 0
	while not TownRiot.lasts(riot().of_town(v, home)) and days < 240:
		ValleyOrientation.pass_minutes(v, 1440)
		await D.frames(2)
		days += 1
	var r := riot().of_town(v, home)
	if not TownRiot.lasts(r):
		u.check(false, "TR6 his own town rises within 240 days", opt)
		return
	print("NOTE after %d days his own town rises: %s" % [days, str(r)])
	var told := riot().word_of(v, home, Vector2.ZERO, 0)
	await hour_to(20.0)
	riot().look(v)
	var eve := riot().folk_at(v, TownLife.VALLEY_SID).size()
	await hour_to(10.0)
	LJ.dry_sky(v)
	await D.frames(90)
	var folk := riot().folk_at(v, TownLife.VALLEY_SID)
	var cast := v.ai_director.residents.agents.map(func(a: ValleyResidents.Agent) -> String: return a.speaker.get_slice(" ", 0))
	var near := INF
	var stuck := 0
	var known := 0
	for i in folk.size():
		stuck += int(v.ai_director.nav.box_index_at(folk[i]["pos"], 0.3) >= 0)
		known += int(cast.has(TownRiot.first(folk[i])))
		for k in i:
			near = minf(near, (folk[i]["pos"] as Vector2).distance_to(folk[k]["pos"]))
	var guard := folk.filter(func(f: Dictionary) -> bool: return bool(f["watch"])).size()
	print("NOTE %s" % str(folk.map(func(f: Dictionary) -> String: return "%s (%s%s)" % [f["name"], f["age"], ", watch" if bool(f["watch"]) else ""])))
	u.check((TownRiot.doc()["here"] as Array).has(told) and eve == 0 and guard == 3 and folk.size() >= 13 and near > 0.7 and stuck == 0 and known == 0, "TR6 told, and %d of the town stand there by day" % folk.size(), [told, eve, guard, near, stuck, known])
	if folk.is_empty():
		return
	# ---- another of them says a word; the speaker has the page
	var last: Dictionary = folk[-1]
	await _before(last)
	var p1 := v.interact_prompt()
	await D.press(&"interact")
	await D.frames(6)
	var b1 := body()
	await D.click("leave")
	await D.frames(10)
	v.session.surfaces.credit_goods(TownLife._slot(v), &"grain", 6)
	await _before(riot().voice(v, TownLife.VALLEY_SID))
	var prompt := v.interact_prompt()
	await D.press(&"interact")
	await D.frames(6)
	var ids := Array(D.card_ids())
	var body0 := body().replace("the third day", "three days")
	print("NOTE card: %s | %s | %s" % [b1, body(), str(ids)])
	u.check(p1.contains("Speak with") and b1 != "" and prompt.contains(TownRiot.first(riot().voice(v, TownLife.VALLEY_SID))) and ids.has("riot:food") and ids.has("riot:stand") and body0.contains("three days"), "TR7a one says a word, the speaker has more, and until when", [p1, b1, prompt, ids])
	if String(opt["way"]) in ["stand", "clear"]:
		await _blows_at_home(folk.size())
	else:
		for _k in 6:
			var hit: bool = await D.click("riot:food")
			await D.frames(6)
			print("NOTE sack %d: %s, he has %d, given %d: %s" % [_k, str(hit), v.session.surfaces.goods_of(TownLife._slot(v), &"grain"), TownRiot.given(v, r), body().left(60)])
		await D.click("leave")
	r = riot().of_town(v, home)
	var want: String = {"bread": "given", "stand": "opened", "clear": "cleared"}[String(opt["way"])]
	await D.frames(120)
	u.check(r["end"] == want and (r["by"] as Array).has(TownRiot.person_of(v)) and riot().folk_at(v, TownLife.VALLEY_SID).is_empty(), "TR7 ended by him, and they have gone home", r)
	await D.press(&"quick_save")
	await D.frames(120)
	await D.press(&"quick_load")
	await D.frames(200)
	var after := riot().word_of(v, home, Vector2.ZERO, 0)
	print("NOTE after: %s" % after)
	u.check((TownRiot.doc()["end_%s_you" % want] as Array).has(after) and riot().folk_at(v, TownLife.VALLEY_SID).is_empty(), "TR8 F5 and F9 leave it so, and it is spoken of as his doing", after)


func _blows_at_home(were: int) -> void:
	await D.click("riot:" + String(opt["way"]))
	await D.frames(10)
	var f: Dictionary = riot().fight.duplicate()
	if f.is_empty():
		u.check(false, "TR7 it comes to blows", D.card_ids())
		return
	var shown := riot().folk_at(v, TownLife.VALLEY_SID).size()
	await _strike_till_over(f)
	u.check(were - shown == (f["foes"] as Array).size(), "TR7b who fights is not in the crowd as well", [were, shown, f["foes"]])
