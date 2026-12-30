extends "res://scenes/valley/n/tests/test_n_known_e2e.gd"
## Lane N: courting, wedding and marriage in a village of the country, by keys (docs/cloud/n/reach/country_family.md). From New Journey; he is set
## down beside whom he looks for (code), the days go by (code: a night is test_n_time_e2e's); E, the talk's rows, the card's buttons, F5, F9 are his.
##   CW1 FIRST    nobody is to be courted in the first talk; from the second on somebody free is, and no husband or wife is
##   CW2 COURT    a walk and a gift a day, once each; after some days the question may be asked, and is answered
##   CW3 WED      the next morning before all the village: the prompt names the place, the card, the vows; the one store knows them as wed
##   CW4 KEPT     after F5 and F9 the talk with husband or wife has "Our family"; nobody else is to be courted
##   CW5 CHILD    in the days after a child is born to them, or taken in where husband or wife is old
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
	_ok("CW1", love != "" and tried > 0 and at_first.is_empty() and wrong.is_empty(), "not in the first talk; then somebody free is to be courted, and no husband or wife", "%s; %d not looking; at first: %s; wed: %s" % [love, not_looking, ", ".join(at_first), ", ".join(wrong)])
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
