extends SceneTree
## Lane N, an evening in each place of the near country, by keys (docs/cloud/n/VILLAGE_EVENING.md). From New Journey; he is set down before
## each inn (code: the road is other suites'), and from then on E, the card's buttons, F5 and F9 are his. The clock is moved to each hour.
##   EV1 TABLE    at 18, 20 and 22 in every place with an inn: E at its door, the row, the table's card: at least three things to do at each hour,
##                and people of the place there at 20 and 22. Printed as a table
##   EV2 BENCH    whoever is in the inn has a place in its room, inside its walls, no two in one; E beside one opens his talk; he himself sits on
##                the seat left for him while the table's card is open, in nobody's lap, and walks off it
##   EV3 TOLD     how the day went: every telling has a teller who sits there, and the number in the fields is the true one
##   EV4 ROAD     news of the road names a place that is there, puts it on his map, and nothing told is false
##   EV5 DICE     a round of One and Out by its buttons: his purse has moved by what the card said
##   EV6 MORE     a song, a drink for all, the old story: each once a night
##   EV7 KEPT     F5 and F9 at the table: the same night, nothing told twice
##   EV8 MORNING  he takes the word of one to show him the way, goes up to bed, and the one stands by the door at half past seven; E: the place is
##                pinned on his map, and his day is his own again
## Planted: N_EVENING_PLANT=green (they stand on the green, as it was): EV1 red. =blind (no bench is seen): EV2 red.
##   REALM_REGION=1 godot --headless --path game --script res://scenes/valley/n/tests/test_n_evening_e2e.gd [-- seed=1 only=table,night place=Evebrook preset=old_empire]

const LJ := preload("res://tests/life/life_journey.gd")
const TD := preload("res://tests/townlife/town_drive.gd")

var D: RefCounted = null
var v: LivingValley = null
var tl: TownLife = null
var ev: TownEvening = null
var launcher: Object = null
var place := ""                    # only the place of this name
var days := 0
var passed := 0
var failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func _ok(gate: String, cond: bool, label: String, detail := "") -> void:
	passed += 1 if cond else 0
	failed += 0 if cond else 1
	print("  [%s] %s :: %s%s" % ["PASS" if cond else "FAIL", gate, label, "" if detail == "" else " -- " + detail])


func purse() -> int:
	return v.session.surfaces.coin_of(v.local_slot)


func hour_to(h: float) -> void:
	for _i in 60:
		var d := fposmod(h - TownLife.hour_of(v), 24.0)
		if d < 0.02 or d > 23.9:
			break
		ValleyOrientation.pass_minutes(v, mini(60, maxi(1, roundi(d * 60.0))))
		await D.frames(3)
	await D.frames(90)


func town(rec: Dictionary) -> SettlementCrowd.Town:
	return TownEvening._town(v, "s%d" % int(rec["settlement_id"]))


## The house of an evening `i` of a place: its inn, then the taverns of a town's quarters.
func biz_of(rec: Dictionary, i := 0) -> Dictionary:
	var taps := TownEvening.taps_of(town(rec))
	for b: Dictionary in tl.businesses(v):
		if i < taps.size() and String(b["sid"]) == "s%d" % int(rec["settlement_id"]) and String(b.get("building_id", "")) == String(taps[i]):
			return b
	return {}


## Before the inn's door, once its place is awake.
func go(rec: Dictionary) -> bool:
	var c: Vector2 = rec["pos"]
	LJ.stand(v, Vector3(c.x, 0, c.y))
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 300000 and (v.world.is_held(v.player_actor) or town(rec) == null or not town(rec).live or town(rec).ctx.is_empty()):
		await physics_frame
	var bz := biz_of(rec)
	if bz.is_empty():
		return false
	await at_door(rec, bz)
	return true


func at_door(rec: Dictionary, bz: Dictionary) -> void:
	for _k in 3:                                    # the watch may have stopped him on the way, where the realm has a curfew: he says that he is going home
		if Array(D.card_ids()).has("home"):
			await D.click("home")
			await D.frames(6)
	var tw := town(rec)
	for _i in 900:                                  # the inn's own doorway, once it has grown
		if String((tw.doors.get(String(bz["building_id"]), {}) as Dictionary).get("source", "")) == "prefab":
			break
		await physics_frame
	var dr: Dictionary = tw.doors[String(bz["building_id"])]
	var o: Vector3 = dr["outside"]
	LJ.stand(v, Vector3(o.x, 0, o.z))
	await D.frames(30)
	await _off_the_seat()
	await D.run_to(o, dr["door"])
	await D.frames(10)


## Off the seat, as a player goes: a step, and the bench lets him go, whether he sat, was sitting down or was still on his way to it (a card
## shut early leaves him walking there, and set down beside somebody he walked back to his seat; waiting alone never gets him up).
func _off_the_seat() -> void:
	var a := LJ.action_event(&"move_forward", true)
	for _i in 180:
		if v.player_actor.bench == null:
			break
		Input.parse_input_event(a)
		await physics_frame
	Input.parse_input_event(LJ.action_event(&"move_forward", false))
	await physics_frame


## E at the door until the house's card is up, then its row to the table. Which rows are there to press.
func to_table() -> Array:
	await D.press(&"interact")
	await D.frames(6)
	if not Array(D.card_ids()).has("evening:sit"):
		print("NOTE no row at %.2f: prompt \"%s\", card %s" % [TownLife.hour_of(v), v.interact_prompt(), str(D.card_ids())])
		return []
	await D.click("evening:sit")
	await D.frames(6)
	return on_now()


func on_now() -> Array:
	return (tl.last_card.get("choices", []) as Array).filter(func(c: Dictionary) -> bool: return bool(c["enabled"]) and String(c["id"]).begins_with("evening:")).map(func(c: Dictionary) -> String: return String(c["id"]).trim_prefix("evening:"))


func stamp(tag: String) -> void:
	var tick := int(v.session.chronicle.call(&"get_tick"))
	print("NOTE clock %s: day %d, hour %.2f, the Chronicle's tick at %.2f, night %d" % [tag, TownLife.today(v), TownLife.hour_of(v), float(tick % 1440) / 60.0, TownEvening.night_of(v)])


func leave() -> void:
	if Array(D.card_ids()).has("leave"):
		await D.click("leave")
	await D.frames(4)


func _end() -> void:
	print("N_EVENING_E2E_SUMMARY: passed=%d failed=%d" % [passed, failed])
	VillageDay.planted = ""
	InnRoom.planted = ""
	if launcher != null and is_instance_valid(launcher):
		(launcher as Node).queue_free()
	await process_frame
	await process_frame
	quit(0 if failed == 0 else 1)


func _run() -> void:
	print("test_n_evening_e2e: an evening at the inn")
	var plant := OS.get_environment("N_EVENING_PLANT")
	VillageDay.planted = plant if plant == "green" else ""
	InnRoom.planted = plant if plant == "blind" else ""
	var args := {}
	for a in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.get_slice("=", 1)
	D = TD.new(self, "n_evening")
	var j := await LJ.begin(self, "n_evening", String(args.get("preset", "old_empire")), int(args.get("seed", "1")))
	v = j.get("v")
	D.v = v
	launcher = j.get("launcher")
	if not bool(j.get("ok", false)) or v.world.region == null:
		_ok("EV0", false, "New Journey lays the country", str(j.get("error", "")))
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
	days = int(args.get("days", "0"))
	place = String(args.get("place", ""))
	var only := String(args.get("only", "table,night"))
	var with_inn: Array = []
	for r: Dictionary in v.world.region.design.settlement_recs:
		if int(r["settlement_id"]) != 0 and (r["buildings"] as Array).any(func(b: Dictionary) -> bool: return String(b.get("role", "")) == "inn"):
			with_inn.append(r)
	if only.contains("table"):
		await _table(with_inn)
	if only.contains("night") and not with_inn.is_empty():
		var small := with_inn.filter(func(r: Dictionary) -> bool: return VillageDay.has_day(r))
		await _night(small[0] if not small.is_empty() else with_inn[0])
	await _end()


func _take() -> void:
	tl = ValleyLife.of(v).provider("townlife") as TownLife
	ev = tl.handlers["evening"]


func _table(recs: Array) -> void:
	var poor := PackedStringArray()
	var squeezed := PackedStringArray()
	var told_wrong := PackedStringArray()
	for _d in days:                                       # so many days go by first
		ValleyOrientation.pass_minutes(v, 1440)
		await D.frames(6)
	for rec: Dictionary in recs:
		if place != "" and String(rec["name"]) != place:
			continue
		if not await go(rec):
			poor.append("%s: no card at its inn" % rec["name"])
			continue
		var bz := biz_of(rec)
		print("NOTE day in %s: %s" % [rec["name"], str(town(rec).day).left(400)])
		for h: float in [18.5, 20.0, 22.0]:
			await hour_to(h)
			await at_door(rec, bz)
			var ids := await to_table()
			var who := TownEvening.sitters(town(rec), String(bz["building_id"]))
			print("TABLE | %s (%s) | %s | %02d:00 | %d there | %s" % [rec["name"], rec["tier"], bz["name"], int(h), who.size(), ", ".join(PackedStringArray(ids))])
			if who.size() < 2 and h >= 20.0:
				var t9 := town(rec)
				var where := {}
				for a9: SettlementCrowd.Agent in t9.agents:
					var k9 := "%s %s" % [a9.phase, a9.place_kind]
					where[k9] = int(where.get(k9, 0)) + 1
				print("NOTE few in %s: tap %s, regulars %s, laid %d of %d, rev %d, sky %s, %s" % [rec["name"], t9.ctx.get("tap", "-"), str(t9.ctx.get("regulars", [])), t9.laid.size(), t9.agents.size(), t9.day_rev, SettlementTalk.crowd_of(v).sky_asks, str(where)])
				for a8: SettlementCrowd.Agent in t9.agents:
					if a8.key in (t9.ctx.get("regulars", []) as Array):
						print("NOTE   %s: %s; as laid %s, as lived %s, rev %d" % [a8.name, str(CityDay.hours_of_day(a8.r, a8.ri, t9.ctx, t9.day).slice(16, 24)), str(Array(a8.by_hour).slice(16, 24).map(func(e: int) -> String: return String(a8.spots[e]["kind"]))), str(Array(a8.hours).slice(16, 24).map(func(e: int) -> String: return String(a8.spots[e]["kind"]))), a8.day_rev])
			if ids.size() < 3 or who.is_empty() or (h >= 20.0 and bool(who[0]["keeper"]) and (h < 21.5 or int(town(rec).day.get("law_from", -1)) < 0)):
				poor.append("%s at %.1f: %d there, %s" % [rec["name"], h, who.size(), str(ids)])
			if CityDay.has_day(rec):
				print("NOTE   %s" % String(tl.last_card.get("body", "")).replace("\n", " / "))
			if h == 20.0:
				await _sat(rec, squeezed)
				await leave()
				await _bench(rec, bz, squeezed)
			else:
				await leave()
		for i in range(1, TownEvening.taps_of(town(rec)).size()):      # and the common rooms of a town's other quarters
			var bz2 := biz_of(rec, i)
			if bz2.is_empty():
				poor.append("%s: its house %d has no card" % [rec["name"], i])
				continue
			await hour_to(20.0)
			await at_door(rec, bz2)
			var ids2 := await to_table()
			var who2 := TownEvening.sitters(town(rec), String(bz2["building_id"]))
			print("TABLE | %s (%s) | %s | 20:00 | %d there | %s" % [rec["name"], rec["tier"], bz2["name"], who2.size(), ", ".join(PackedStringArray(ids2))])
			print("NOTE   %s" % String(tl.last_card.get("body", "")).replace("\n", " / "))
			if ids2.size() < 3 or who2.size() < 3 or who2.any(func(s2: Dictionary) -> bool: return TownEvening.sitters(town(rec)).any(func(s1: Dictionary) -> bool: return s1["key"] == s2["key"])):
				poor.append("%s, %s: %d there, %s" % [rec["name"], bz2["name"], who2.size(), str(ids2)])
			await _sat(rec, squeezed)
			await leave()
			await _bench(rec, bz2, squeezed)
		var tw := town(rec)
		var n := 0
		for ri in (tw.cast["residents"] as Array).size():
			n += int(tw.ctx.has("village") and TavernEvening.did(CityDay.hours_of_day(tw.cast["residents"][ri], ri, tw.ctx, tw.day), "field"))
		var sit := TownEvening.sitters(tw, String(bz["building_id"]))
		for t: Dictionary in ev.told(tl, v, bz, tw, sit, 3):
			if String(t["id"]).begins_with("field") and not String(t["text"]).contains(str(n)):
				told_wrong.append("%s: %s, true %d" % [rec["name"], t["text"], n])
			if not sit.any(func(s: Dictionary) -> bool: return String(t["text"]).contains(String(s["name"]))):
				told_wrong.append("%s: nobody there says \"%s\"" % [rec["name"], t["text"]])
	_ok("EV1", poor.is_empty() and not recs.is_empty(), "in %d places there is something to do at 18, 20 and 22, and somebody to do it with" % recs.size(), "; ".join(poor))
	_ok("EV2", squeezed.is_empty(), "whoever is in the inn has a place in its room, and E beside one opens his talk", "; ".join(squeezed))
	_ok("EV3", told_wrong.is_empty(), "what is told of the day is so, and somebody at the table tells it", "; ".join(told_wrong))


## With the table's card open he sits on the seat that is left for him, and in nobody's lap. (That he gets up again: _bench walks him off.)
func _sat(rec: Dictionary, bad: PackedStringArray) -> void:
	var seats: Array = ev.room.get("seats", [])
	if seats.is_empty():
		print("NOTE %s: no bench, he stands" % rec["name"])
		return
	var pc: RigActor = v.player_actor
	var saw := PackedStringArray()                      # what became of the way to it, told when he does not sit
	for i in 420:
		if pc.bench != null and pc.bench.phase == BenchSeat.SITS:
			break
		var now := "%s, waits for %s, at %s" % ["no seat" if pc.bench == null else "phase %d to %s" % [pc.bench.phase, pc.bench.spot.snappedf(0.01)], ev._sit_in, pc.global_position.snappedf(0.5)]
		if saw.is_empty() or not saw[-1].ends_with(now):
			saw.append("%d: %s" % [i, now])
		await physics_frame
	var s: Dictionary = seats[seats.size() - 1]
	var off := Vector2(pc.global_position.x - (s["at"] as Vector3).x, pc.global_position.z - (s["at"] as Vector3).z).length()
	var up := pc.global_position.y - float(ev.room["floor"])
	print("NOTE %s: he sits %s, %.2f m from his seat (%.2f high), %.2f over the floor" % [rec["name"], pc.on_seat(), off, float(s["h"]), up])
	if not pc.on_seat() or off > 0.15 or absf(angle_difference(pc.rotation.y, float(s["yaw"]))) > 0.2:
		bad.append("%s: he does not sit on his seat (%s, %.2f m off)" % [rec["name"], pc.on_seat(), off])
		print("NOTE %s: %s; card %s, state %d, room of %s" % [rec["name"], "; ".join(saw), str(D.card_ids()), pc.fsm.state, ev._room_of])
	for key: String in ev.seated:
		if (ev.seated[key]["pos"] as Vector3).distance_to(pc.global_position) < 0.5:
			bad.append("%s: he sits in %s's lap" % [rec["name"], ev.seated[key]["name"]])


func _bench(rec: Dictionary, bz: Dictionary, bad: PackedStringArray) -> void:
	for _i in 600:
		if not ev.room.is_empty() and not ev.seated.is_empty():
			break
		await process_frame
	var tw := town(rec)
	var b := TownEvening._building(tw, String(bz["building_id"]))
	var half: Vector2 = b["half"]
	var keys := ev.seated.keys()
	var sitting := 0
	for i in keys.size():
		var p: Vector3 = ev.seated[keys[i]]["pos"]
		sitting += int(ev.seated[keys[i]]["sit"])
		if Vector2(p.x, p.z).distance_to(b["pos"]) > maxf(half.x, half.y) * 1.5 + 1.0:
			bad.append("%s: %s sits outside the house" % [rec["name"], ev.seated[keys[i]]["name"]])
		for k in i:
			if p.distance_to(ev.seated[keys[k]]["pos"]) < 0.5:
				bad.append("%s: two in one place" % rec["name"])
	var there := TownEvening.sitters(tw, String(bz["building_id"])).size()
	print("NOTE %s: %d there, %d placed, %d on benches (%d seats, %d stands)" % [rec["name"], there, keys.size(), sitting, (ev.room.get("seats", []) as Array).size(), (ev.room.get("stands", []) as Array).size()])
	if keys.size() < mini(there, 6) or sitting == 0:
		bad.append("%s: %d there, %d have a place, %d sit" % [rec["name"], there, keys.size(), sitting])
	for key: String in keys:
		if TownEvening._keeps(tw.agents.filter(func(a: SettlementCrowd.Agent) -> bool: return a.key == key)[0], String(bz["building_id"])):
			continue
		# in at the door by the table's own way, then up to him
		await to_table()
		await leave()
		await _off_the_seat()
		var q: Vector3 = ev.seated[key]["pos"]
		await D.run_to(Vector3(q.x, 0.0, q.z), q, 1.0)
		await D.frames(20)
		var said := v.interact_prompt()
		await D.press(&"interact")
		await D.frames(10)
		var talk := SettlementTalk.of(v)
		if not talk.is_open():
			bad.append("%s: E beside %s says \"%s\" and opens no talk" % [rec["name"], ev.seated.get(key, {}).get("name", "?"), said])
		for _i in 5:
			if v._is_any_modal_open() or v.back_is_taken():
				await D.press(&"menu_back")
				await D.frames(8)
		break


func _night(rec: Dictionary) -> void:
	if not await go(rec):
		_ok("EV3", false, "the inn has a card")
		return
	var bz := biz_of(rec)
	await hour_to(12.5)                                   # a new night
	await hour_to(19.1)
	await at_door(rec, bz)
	await to_table()
	stamp("at the table")
	# ---- how the day went
	var said: Array = []
	while on_now().has("hear") and said.size() < 12:
		await D.click("evening:hear")
		await D.frames(4)
		said.append(ev.last_said)
	var uniq := {}
	for s: String in said:
		uniq[s] = true
	_ok("EV3", not said.is_empty() and uniq.size() == said.size() and not said.has(""), "%d things of the day are told, none twice" % said.size(), " / ".join(PackedStringArray(said)))
	# ---- the road
	var mk := MapKnowledge.of(v.session)
	var before: int = (mk.slot(v.local_slot)["marks"] as Dictionary).size() if mk.slot(v.local_slot).get("marks") is Dictionary else (mk.slot(v.local_slot).get("marks", []) as Array).size()
	var roads: Array = []
	var offered := false
	while on_now().has("road") and roads.size() < 8:
		await D.click("evening:road")
		await D.frames(4)
		roads.append(ev.last_said)
		offered = offered or on_now().has("guide")
	var after: int = (mk.slot(v.local_slot)["marks"] as Dictionary).size() if mk.slot(v.local_slot).get("marks") is Dictionary else (mk.slot(v.local_slot).get("marks", []) as Array).size()
	var rb := (ValleyLife.of(v).provider("rumours") as ValleyRumours).book(v)
	var lies := rb.open_rumours(v.local_slot).filter(func(r: Dictionary) -> bool: return String(r.get("teller_id", "")).begins_with("evening:") and String(r.get("intended", "true")) != "true").size()
	_ok("EV4", not roads.is_empty() and after > before and lies == 0 and offered, "%d pieces of news from the road, %d more marks on his map, none false, and one would show him the way" % [roads.size(), after - before], " / ".join(PackedStringArray(roads)))
	# ---- a word given: while the one who told it still sits there
	var word_ := ""
	if on_now().has("guide"):
		await D.click("evening:guide")
		await D.frames(4)
		word_ = ev.last_said
	# ---- the dice
	var p0 := purse()
	await D.click("evening:play")
	await D.frames(4)
	var g := 0
	while (on_now().has("throw")) and g < 40:
		g += 1
		var game: Dictionary = TownEvening._rec(v)["game"]
		var sum := TavernEvening.so_far(TavernEvening.mine(game))
		await D.click("evening:hold" if sum > TavernEvening.best(game) and sum >= 12 else "evening:throw")
		await D.frames(3)
	var net := int(TownEvening._rec(v)["won"])
	_ok("EV5", purse() - p0 == net and int(TownEvening._rec(v)["rounds"]) == 1 and on_now().has("table"), "a round of dice is played to its end, and his purse moved by %d" % net, ev.last_said.replace("\n", " / "))
	await D.click("evening:table")
	await D.frames(4)
	# ---- a song, a drink
	await D.click("evening:song")
	await D.frames(4)
	var sung := ev.last_said
	var p1 := purse()
	await D.click("evening:drinks")
	await D.frames(4)
	var stood := p1 - purse()
	var mind: Dictionary = TownMemory.of(v.session).town(TownLife._slot(v), int(String(bz["sid"]).trim_prefix("s")))
	_ok("EV6m", stood > 0 and mind.has(String(bz["keeper"])) and not mind.has(TownMemory.ALL) and not ev.last_said.is_empty(), "who drank with him will know him, the keeper too, and nobody who was not there", "%s of %s" % [str(mind.keys()), str(bz["keeper"])])
	var again := on_now().has("song") or on_now().has("drinks")
	stamp("before the save")
	# ---- F5, F9
	var guide0 := String((TownEvening._rec(v)["guide"] as Dictionary).get("key", ""))
	print("NOTE before the save: %s" % str(TownEvening._rec(v)))
	var heard0 := str(TownEvening._rec(v)["heard"])
	var road0 := str(TownEvening._rec(v)["road"])
	await leave()
	await D.press(&"quick_save")
	await D.frames(120)
	await hour_to(22.0)
	await D.press(&"quick_load")
	await D.frames(5)
	for _i in 9000:
		await physics_frame
		var w: Variant = launcher.get(&"active_world")
		if not (w is LivingValley) or (w as LivingValley).world == null or (w as LivingValley).world.region == null:
			continue
		v = w
		D.v = v
		if town(rec) != null and town(rec).live and not town(rec).ctx.is_empty() and not v.world.is_held(v.player_actor) and TownLife.hour_of(v) < 21.9:
			break
	await D.frames(120)
	_take()
	var rk := TownEvening._rec(v)
	stamp("after the load")
	print("NOTE after the load: %s" % str(rk))
	_ok("EV7", String((rk["guide"] as Dictionary).get("key", "")) == guide0 and str(rk["heard"]) == heard0 and str(rk["road"]) == road0 and bool(rk["song"]) and bool(rk["drinks"]), "saved and loaded, it is the same night, and the word given stands", "%s, %s" % [str(rk["heard"]), str(rk["road"])])
	# ---- the last table
	if TownLife.hour_of(v) < 21.2:                         # what he heard and did has taken its time; later than this it is late by itself
		await hour_to(21.6)
	await at_door(rec, bz)
	await to_table()
	await D.click("evening:tale")
	await D.frames(4)
	var tale := ev.last_said
	_ok("EV6", sung.length() > 80 and stood > 0 and not again and tale.length() > 30 and not on_now().has("tale"), "a song, a drink for all (%d) and the old story, each once" % stood, "%s / %s" % [sung.replace("\n", " | "), tale])
	stamp("before bed")
	# ---- a bed, the morning
	await D.click("evening:bed")
	await D.frames(10)
	if Array(D.card_ids()).has("service:bed:sleep"):       # a hamlet's bench, its own card
		await D.click("service:bed:sleep")
	for _i in 1200:
		await process_frame
		if TownLife.hour_of(v) >= 6.5 and TownLife.hour_of(v) < 12.0 and not v._is_any_modal_open():
			break
	var woke := TownLife.hour_of(v)
	stamp("awake")
	await hour_to(7.5)
	await D.frames(240)
	var gd: Dictionary = TownEvening._rec(v)["guide"]
	var at := ev._waiting(v)
	var pinned := false
	var prompt := ""
	if at.is_empty():
		var a0 := SettlementTalk.crowd_of(v).agent(String(gd.get("key", "")))
		print("NOTE nobody waits at %.2f on day %d: guide %s, asked %s, called %s, he is %s %s at %s" % [TownLife.hour_of(v), TownLife.today(v), str(gd), str(town(rec).asked), str(town(rec).day.get("called", {})),
			a0.phase if a0 != null else "?", a0.place_kind if a0 != null else "?", str(a0.pos2) if a0 != null else "?"])
	if not at.is_empty():
		await D.run_to(Vector3(at["at"].x, 0.0, at["at"].y), Vector3.INF, 1.2)
		await D.frames(20)
		prompt = v.interact_prompt()
		await D.press(&"interact")
		await D.frames(6)
		pinned = bool(gd["done"])
		await leave()
	await D.frames(120)
	_ok("EV8", woke >= 6.5 and woke < 9.0 and not at.is_empty() and pinned and town(rec).asked.is_empty(), "he slept, %s stood by the door in the morning and showed him the way to %s" % [gd.get("name", "?"), gd.get("place", "?")],
		"\"%s\"; woke %.1f, prompt \"%s\", \"%s\"" % [word_, woke, prompt, ev.last_said])
