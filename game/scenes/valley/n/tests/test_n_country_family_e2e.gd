extends "res://scenes/valley/n/tests/test_n_known_e2e.gd"
## Lane N: courting, wedding and marriage in a village of the country, by keys (docs/cloud/n/reach/country_family.md). From New Journey; he is set
## down beside whom he looks for (code), the days go by (code: a night is test_n_time_e2e's); E, the talk's rows, the card's buttons, F5, F9 are his.
##   CW1 FIRST    nobody is to be courted in the first talk nor the second; once they know each other somebody free is, and no husband or wife is
##   CW2 COURT    a walk and a gift a day, once each; after some days the question may be asked, and is answered
##   CW3 WED      the next morning before all the village: the prompt names the place, the card, the vows; the one store knows them as wed
##   CW4 KEPT     after F5 and F9 the talk with husband or wife has "Our family"; nobody else is to be courted
##   CW5 CHILD    in the days after a child is born to them, or taken in where husband or wife is old
##   CW6 HOUSE    he buys the empty house of that village at its door: husband or wife lives there now, goes in there by night, keeps their work,
##                and stands in its room when he comes in; the town is told once
##   CW7 KEPT     the same after F5 and F9
##   CW8 SEIZED   the house shut for upkeep: they sleep in the old house again; paid, and they are back (the notice of the bailiff is set by code)
## Planted: N_COUNTRY_PLANT=stays (husband or wife stays where they were): CW6 to CW8 red.
## Planted: N_COUNTRY_PLANT=couples (nobody asks who is wed): CW1 red. =young, with seed=2 (the row is offered to one of 22 who then refuses for being no adult): CW1 red
##   godot --headless --path game --script res://scenes/valley/n/tests/test_n_country_family_e2e.gd [-- seed=1]

var vf: ValleyFamily = null
var rec := {}


func _run() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.get_slice("=", 1)
	ValleyFamily.planted = OS.get_environment("N_COUNTRY_PLANT")
	D = TD.new(self, "n_cfam_%d" % OS.get_process_id())
	var j := await LJ.begin(self, "n_cfam_%d" % OS.get_process_id(), String(args.get("preset", "old_empire")), int(args.get("seed", "1")))
	v = j.get("v")
	D.v = v
	launcher = j.get("launcher")
	if not bool(j.get("ok", false)) or v.world.region == null:
		_ok("CW0", false, "New Journey lays a country", str(j.get("error", "")))
		await _end()
		return
	v.world.arrival_timeout_s = 300.0
	v.session.game_session.config_overrides["travel.encounter_rate"] = 0.0
	var orient := ValleyOrientation.of(v)
	if orient != null:
		orient.choose("skip")
	await D.frames(20)
	LJ.dry_sky(v)
	v.session.surfaces.credit_coin(v.local_slot, 900)
	v.session.purse.reconcile(v.local_slot)
	_take()
	vf = ValleyFamily.of(v)
	for r: Dictionary in v.world.region.design.settlement_recs:
		var cast := SettlementPeople.cast(r, v.session.world_seed) if VillageDay.has_day(r) else {}      # (in a hamlet of a few houses there may be nobody free)
		if rec.is_empty() and not cast.is_empty() and (cast["residents"] as Array).any(func(x: Dictionary) -> bool: return ValleyFamily.free_to_wed(cast, x)) and int(r["settlement_id"]) != 0 and VillageDay.has_day(r) and (r["buildings"] as Array).any(func(b: Dictionary) -> bool: return String(b.get("role", "")) == "inn"):
			rec = r
	print("NOTE he looks in %s" % rec.get("name", "no village"))
	if rec.is_empty() or not await go(rec):
		_ok("CW0", false, "a village with an inn")
		await _end()
		return
	await _play()
	ValleyFamily.planted = ""
	await _end()


## E beside `key`: the talk stays open. True when it is with them.
func speak(key: String) -> bool:
	for _t in 5:
		await shut()
		var a := SettlementTalk.crowd_of(v).agent(key)
		if a == null:
			return false
		if a.drawn or ev.seated.has(key):
			var at: Vector3 = ev.seated[key]["pos"] if ev.seated.has(key) else a.pos
			await D.run_to(Vector3(at.x, 0.0, at.z), at, 1.0)
			await D.frames(8)
			await D.press(&"interact")
			await D.frames(10)
			if SettlementTalk.of(v).is_open() and SettlementTalk.of(v).talking_key == key:
				return true
		await D.frames(30)
	return false


## The same, at whatever hour of the day they are out of doors.
func find(key: String) -> bool:
	for h: float in [8.0, 10.0, 12.2, 14.0, 17.0, 18.6]:
		if TownLife.hour_of(v) > h + 0.5:
			continue
		await shut()
		await hour_to(h)
		var a := SettlementTalk.crowd_of(v).agent(key)
		if a != null and a.pos2.distance_to(Vector2(v.player_actor.global_position.x, v.player_actor.global_position.z)) > 60.0:
			LJ.stand(v, Vector3(a.pos2.x + 3.0, 0.0, a.pos2.y))
			await D.frames(60)
		if await speak(key):
			return true
	return false


func rows() -> Array:
	return (SettlementTalk.of(v).last_response.get("menu", []) as Array).map(func(m: Dictionary) -> String: return String(m["id"]))


## A row of the talk, by the panel's own signal (its button's).
func pick(id: String) -> Dictionary:
	var t := SettlementTalk.of(v)
	if not rows().has(id):
		return {}
	t.panel.choice_selected.emit(t.talking, id)
	await D.frames(6)
	return t.last_response


func morrow(h := 8.0) -> void:
	await shut()
	ValleyOrientation.pass_minutes(v, roundi((24.0 - TownLife.hour_of(v) + h) * 60.0))
	await D.frames(60)


func _play() -> void:
	var slot := v.local_slot
	var tw := town(rec)
	var at_first := PackedStringArray()
	var wrong := PackedStringArray()
	var love := ""
	var not_looking := 0
	var second := 0
	await hour_to(10.0)
	var tried := 0
	for a: SettlementCrowd.Agent in tw.agents:
		var free := ValleyFamily.free_to_wed(tw.cast, a.r)
		if a.age == "child" or (love != "" and tried >= 3) or (not free and tried >= 3):
			continue
		if not await find(a.key):
			print("NOTE not met: %s, %s of %d, free %s, his day %s" % [a.name, a.age, int(a.r["age"]), str(free), " ".join(PackedStringArray(Array(a.hours).slice(6, 22).map(func(e: int) -> String: return String(a.spots[e]["kind"]).left(5))))])
			await morrow()
			continue
		if rows().has("family:court"):
			at_first.append(a.name)
		if not await speak(a.key):
			continue
		second += int(rows().has("family:court"))
		for _t in (5 if free else 2):         # once they know each other a little, not at the second talk (who is wed: three talks will do)
			if rows().has("family:court") or not await speak(a.key):
				break
		var offered := rows().has("family:court")
		var hh: Dictionary = (tw.cast["households"] as Array).filter(func(h: Dictionary) -> bool: return String(h["id"]) == String(a.r["household"]))[0]
		var is_wed := (hh["members"] as Array).find(a.key) < 2 and not bool(a.r.get("lodger", false))
		print("NOTE %s, %s of %d, wed %s: courted %s" % [a.name, a.age, int(a.r["age"]), str(is_wed), str(offered)])
		tried += int(is_wed)
		if offered and is_wed:
			wrong.append(a.name)
		if offered and not is_wed and love == "":
			var r := await pick("family:court")
			if not rows().has("family:walk") and String(r.get("outcome", "")) != "refused":
				wrong.append("%s, offered and then turned away: %s" % [a.name, str(r.get("lines", [])).left(120)])
			elif String(r.get("outcome", "")) == "refused":
				not_looking += 1
			else:
				love = a.key
	_ok("CW1", love != "" and tried > 0 and at_first.is_empty() and second == 0 and wrong.is_empty(), "not in the first talk; then somebody free is to be courted, and no husband or wife", "%s; %d not looking; at the second talk %d; at first: %s; wed: %s" % [love, not_looking, second, ", ".join(at_first), ", ".join(wrong)])
	if love == "":
		return
	var days := 0
	var twice := 0
	var asked := false
	while days < 14 and not asked:
		if await find(love):
			await pick("family:court")
			if rows().has("family:propose"):
				asked = String((await pick("family:propose")).get("outcome", "")) == "betrothed"
				break
			var w := await pick("family:walk")
			var g := await pick("family:gift:" + vf.favorite_gift(vf.person_of(SettlementTalk.of(v))))
			twice += int(String((await pick("family:walk")).get("outcome", "")) == "refused")
			print("NOTE day %d: %s; %s; so far %s" % [days, str((w.get("lines", [{}]) as Array)[0].get("text", "")), str((g.get("lines", [{}]) as Array)[0].get("text", "")), str((vf.state(slot)["suitors"] as Dictionary).values().map(func(s: Dictionary) -> int: return int(s["approval"])))])
		days += 1
		await morrow()
	var b := vf.betrothed(slot)
	_ok("CW2", asked and twice > 0 and String(b.get("key", "")) == love and int(b.get("town", 0)) == int(rec["settlement_id"]), "a walk and a gift a day, once each; then the question, and yes", "%d days, %s" % [days, str(b).left(200)])
	if not asked:
		return
	await morrow(9.0)
	var wp := vf.wedding_place(slot)
	var said := ""
	for side: Vector3 in [Vector3(3.5, 0, 0), Vector3(-3.5, 0, 0), Vector3(0, 0, 3.5), Vector3(0, 0, -3.5), Vector3(5.5, 0, 5.5)]:      # somebody at the well may have the key: he goes round it
		await shut()
		await D.run_to((wp["pos"] as Vector3) + side, wp["pos"])
		await D.frames(20)
		said = v.interact_prompt()
		if v.hud.prompt_text().contains(String(wp["town"])):
			said = v.hud.prompt_text()
			await D.press(&"interact")
			await D.frames(6)
			if vf.card_open():
				break
	var card := vf.card_open()
	var vows: bool = await D.click("vows")
	await D.frames(20)
	var sp: Dictionary = vf.state(slot).get("spouse", {})
	var id := int(sp.get("npc_id", 0))
	var store: Object = v.session.deeds.store
	_ok("CW3", card and vows and String(sp.get("key", "")) == love and int((store.call(&"person", id) as Dictionary).get("spouse", 0)) == v.session.deeds.person_of(slot), "wed the next morning before all the village", "'%s'; %s; %s" % [said, vf.last_toast, str(sp).left(160)])
	await reload()
	vf = ValleyFamily.of(v)
	var home := await find(love)
	var fam := rows().has("family:household")
	var hello := str((SettlementTalk.of(v).last_response.get("lines", []) as Array).map(func(l: Dictionary) -> String: return String(l["text"])))
	var folk := await pick("family:household") if fam else {}
	var others := 0
	for a2: SettlementCrowd.Agent in out_of_doors(rec).slice(0, 3):
		for _k in 2:
			if a2.key != love and await speak(a2.key):
				others += int(rows().has("family:court"))
	_ok("CW4", home and fam and not (folk.get("lines", []) as Array).is_empty() and others == 0 and not to_stranger([["greet", hello]]), "after F5 and F9 they are husband and wife, and nobody else is to be courted", "%s | %s" % [hello.left(200), str(folk.get("lines", [])).left(160)])
	for _d in 3:
		await morrow()
		await D.frames(30)
	var old := String((v.session.deeds.store.call(&"person", int((vf.state(slot)["spouse"] as Dictionary)["npc_id"])) as Dictionary).get("age_band", "")) == "elder"
	var told := v.session.notice_feed != null and str(v.session.notice_feed.to_dict(slot)).contains(String(ValleyFamily.word("notice_child_taken" if old else "notice_child")).get_slice("%s", 1).strip_edges())
	_ok("CW5", (vf.state(slot).get("children", []) as Array).size() == 1 and told and vf.takes_in(slot) == old, "a child comes to them in the days after: born, or taken in where one of them is old (%s)" % str(old), str(vf.state(slot).get("children", [])).left(200))
	await _own_house(slot, love)


## Their house by the crowd's own answer at `hour`: [building he or she is under a roof in, kind].
func where_at(key: String, hour: float) -> Array:
	var w := SettlementTalk.crowd_of(v).whereabouts(int(rec["settlement_id"]), key, hour)
	return [String(w.get("building", "")) if bool(w.get("indoors", false)) else "", String(w.get("kind", ""))]


## E at the door of the house `h`; the words of the card that opens.
func home_door(h: Dictionary) -> String:
	await shut()
	for back: float in [0.4, 0.9, 1.4]:
		await D.run_to(ValleyHomesLife.door_point(h) + (h["out"] as Vector3) * back, h["door"])
		await D.frames(20)
		await D.press(&"interact")
		await D.frames(6)
		if not LJ.card_ids(v).is_empty():
			break
	var out := PackedStringArray()
	for kind: String in ["Label", "RichTextLabel"]:
		for n: Node in v.hud_orchestrator.interaction_card.find_children("*", kind, true, false):
			out.append(String(n.get(&"text")))
	return " | ".join(out)


## How often the town was told since the journey was opened, when what it was told says `part` (0 else).
func told_times(part: String) -> int:
	return ValleyWeave.find(v).moved_in if v.session.notice_feed != null and str(v.session.notice_feed.to_dict(v.local_slot)).contains(part) else 0


## He lives there: `yes` whether husband or wife should be of the house `bid` tonight and by their own words.
func _lives(key: String, bld: String) -> Array:
	var tw := town(rec)
	var r: Dictionary = (tw.cast["residents"] as Array).filter(func(x: Dictionary) -> bool: return String(x["id"]) == key)[0]
	var a: SettlementCrowd.Agent = tw.by_key.get(key)
	return [String(r["home"]) == bld and where_at(key, 2.0) == [bld, "home"], String(r["home"]), where_at(key, 2.0), String(r["work"]), a != null]


func _own_house(slot: int, key: String) -> void:
	var homes := ValleyHomes.of(v.session)
	var rows := TownDuties.homes_of(v, int(rec["settlement_id"]))
	if rows.is_empty():
		_ok("CW6", false, "the village has an empty house", rec["name"])
		return
	var h: Dictionary = rows[0]
	var bld := String((h["building"] as Dictionary)["id"])
	var bid := int(h["bid"])
	var before := _lives(key, bld)
	v.session.surfaces.credit_coin(slot, 1500)          # STAGED: the price is not earned here
	v.session.purse.reconcile(slot)
	await hour_to(11.0)
	await home_door(h)
	var bought: bool = await D.click("home_buy")
	await D.frames(60)
	var after := _lives(key, bld)
	var town_name := String(h["town"])
	var words := vf.home_label(slot)
	_ok("CW6", bought and homes.owner_of(bid) == slot and not bool(before[0]) and bool(after[0]) and after[3] == before[3] and words == String(h["label"]),
		"he buys %s, and husband or wife lives there now and keeps their work" % h["label"], str([before, after, words]))
	var tells := told_times("have made their home in %s, in %s" % [h["label"], town_name])
	await hour_to(22.5)                                  # they walk home to it on their own feet, or are in already
	await D.frames(240)
	var w := SettlementTalk.crowd_of(v).whereabouts(int(rec["settlement_id"]), key)
	var on_way := str(w)
	var late := 0                                        # they may still be on the way at half past ten: how long is told, and a minute of ours is the end of it
	while not bool(w.get("indoors", false)) and late < 60:
		await D.frames(60)
		late += 1
		w = SettlementTalk.crowd_of(v).whereabouts(int(rec["settlement_id"]), key)
	# The house has a room now (reach/wishes.md): the key at its door is the way in, and whoever lives there stands within (before: a card at the door).
	var room := (ValleyLife.of(v).provider("property") as ValleyHomesLife).room
	var f := {}
	for _i in 900:
		f = room.frame(v, String(h["site"]))
		if not f.is_empty():
			break
		await physics_frame
	var within := false
	for _t in 5:
		await shut()
		await D.run_to((f.get("door", h["door"]) as Vector3) + (h["out"] as Vector3) * 0.9, h["door"], 0.3)
		await D.frames(20)
		await D.press(&"interact")
		await D.frames(60)
		var at := SettlementTalk.crowd_of(v).agent(key)
		within = not f.is_empty() and ValleyHouseRoom.in_house(f, v.player_actor.global_position) and at != null and ValleyHouseRoom.in_house(f, at.pos)
		if within:
			break
	_ok("CW6", String(w.get("building", "")) == bld and bool(w.get("indoors", false)) and within and tells == 1,
		"by night they are in it, and stand in its room when he comes in; the town is told once", str([w.get("building", ""), w.get("indoors", ""), tells, within, "in after %d s more, till %.2f h; first %s" % [late, TownLife.hour_of(v), on_way]]))
	var same := ValleyWeave.find(v).get_instance_id()
	await reload()
	vf = ValleyFamily.of(v)
	homes = ValleyHomes.of(v.session)
	var so_far := tells if ValleyWeave.find(v).get_instance_id() == same else 0      # (its count goes on where the valley is the same one)
	await D.frames(90)
	var kept := _lives(key, bld)
	_ok("CW7", bool(kept[0]) and told_times("have made their home in") == so_far, "the same after F5 and F9, and not told again", str([kept, told_times("have made their home in")]))
	homes.home_state(slot, bid)["seized"] = true         # HARNESS: weeks of upkeep owed are test_life_home_country's
	await D.frames(90)
	var out := _lives(key, bld)
	homes.home_state(slot, bid)["seized"] = false
	await D.frames(90)
	var back := _lives(key, bld)
	_ok("CW8", not bool(out[0]) and out[1] == before[1] and out[2] == before[2] and bool(back[0]), "a house shut for its upkeep: they sleep in the old one, and come back when it is open", str([out, back]))
