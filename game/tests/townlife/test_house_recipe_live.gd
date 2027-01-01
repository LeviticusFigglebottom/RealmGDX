extends SceneTree
## Cloud CT (docs/cloud/ct/RECIPE.md): a home's own things in the journey, by the keys: New Journey, a country of number 5, the street, a door.
##   RL1  before he comes near nothing of it is there; near the door the home has its things, where the grown house has room for them
##   RL2  by the door's card into the house; he stands before each thing and the key's line names it, and it says what it says
##   RL3  the work place offers its one thing to do while the head of the house is in; it takes its minutes of the day, and once a day is enough
##   RL4  at the door they know him by it from then on; saved and loaded, they still do
##   RL5  the house next door has other things; planted: one thing for everybody is seen
##   RL7  the head of the house stands by the work while the day has them in, and is spoken to; planted: an empty house is seen; at night nobody stands
##   RL6  out of the street nothing is left standing
##   godot --headless --path game --script res://tests/townlife/test_house_recipe_live.gd [-- preset=old_empire] [seed=1]

const TD := preload("res://tests/townlife/town_drive.gd")
const LJ := preload("res://tests/life/life_journey.gd")

var fails := 0
var v: LivingValley


func _initialize() -> void:
	OS.set_environment("REALM_REGION", "1")
	OS.set_environment("REALM_COUNTRY", "towns")
	_run.call_deferred()


func _ok(id: String, good: bool, what: String, detail: Variant = "") -> void:
	print("%s %s %s  [%s]" % ["PASS" if good else "FAIL", id, what, detail])
	fails += 0 if good else 1


## Homes with a trade of the table whose head works at home, and is not a business: [{rec, b, r}], the nearest first.
func _homes(hv: HomeVisits, near: Vector2) -> Array:
	var out: Array = []
	var d := SettlementServices.design_of(v)
	for rec: Dictionary in d.settlement_recs:
		var cast := SettlementServices.cast_of(rec, d.seed_val)
		var empty := SettlementPeople.vacant_homes(rec)
		for b: Dictionary in rec["buildings"]:
			if not b.has(HouseRecipe.ODD) or String(b["role"]) != "home" or empty.has(String(b["id"])) or hv._is_shop(v, String(b["id"])):
				continue
			var r := HouseRecipe.of(rec, b, cast)
			if String(r["craft"]) != "" and HouseRecipe.away(String(r["craft"])).is_empty() and String((r["keeper"] as Dictionary).get("trade", "")) == String(r["trade"]):
				out.append({"rec": rec, "b": b, "r": r})
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return (x["b"]["pos"] as Vector2).distance_to(near) < (y["b"]["pos"] as Vector2).distance_to(near))
	return out


func _door(b: Dictionary) -> Dictionary:
	return SettlementDoors.find(SettlementServices.design_of(v), String(b["id"]), v.world.region)


func _run() -> void:
	var opt := {"preset": "old_empire", "seed": "1"}
	for a: String in OS.get_cmdline_user_args():
		opt[a.get_slice("=", 0)] = a.get_slice("=", 1)
	TD.FD.rooms = RoomsSwitch.NEW_JOURNEYS
	var drive: RefCounted = TD.new(self, "house_recipe")
	await drive.boot("", int(opt["seed"]), {"preset": opt["preset"]})
	v = drive.v
	var hv := ValleyLife.of(v).provider("home_visits") as HomeVisits
	var all := _homes(hv, Vector2(v.player_actor.global_position.x, v.player_actor.global_position.z))
	_ok("RL1", all.size() > 5 and v.get_node_or_null(HomeThings.ROOT_NODE) == null or v.get_node(HomeThings.ROOT_NODE).get_child_count() == 0, "%d homes of the table's trades; at the start nothing of it stands" % all.size())
	var done := false
	for h: Dictionary in all.slice(0, 10):
		var b: Dictionary = h["b"]
		var bid := String(b["id"])
		var front := SettlementPlanner.in_world(b, Vector2(0, 1))
		var at: Vector2 = (b["door"] as Vector2) + front * 2.4
		await drive.run_to(LJ.ground(v, Vector3(at.x, 0.0, at.y)), Vector3((b["door"] as Vector2).x, 0.0, (b["door"] as Vector2).y))
		for _i in 80:
			await drive.frames(15)
			if not hv.things.things_of(bid).is_empty():
				break
		if not hv.things.things_of(bid).has("work"):
			print("     %s (%s): %s" % [bid, h["r"]["trade"], hv.things.things_of(bid).keys()])
			continue
		done = true
		await _home(drive, hv, h)
		break
	_ok("RL1", done, "one of the nearest has room for its work place")
	print("HOUSE RECIPE LIVE: %s" % ("PASS" if fails == 0 else "FAIL (%d)" % fails))
	await drive.finish()
	quit(0 if fails == 0 else 1)


func _home(drive: RefCounted, hv: HomeVisits, h: Dictionary) -> void:
	var b: Dictionary = h["b"]
	var bid := String(b["id"])
	var r: Dictionary = h["r"]
	var things := hv.things.things_of(bid)
	_ok("RL1", things.size() >= 2, "%s, a %s, %s: %s" % [bid, r["trade"], r["kin"], things.values().map(func(t: Dictionary) -> String: return t["name"])], r["odd"])
	var who := String((r["keeper"] as Dictionary)["name"]).replace("~", "").replace("  ", " ")
	var crowd := SettlementTalk.crowd_of(v)
	for tw: SettlementCrowd.Town in crowd.towns:
		for ri in (tw.cast["residents"] as Array).size():
			if String(tw.cast["residents"][ri]["id"]) == String((r["keeper"] as Dictionary)["id"]) and not tw.ctx.is_empty():
				var st := {}
				for k: String in tw.day:
					if not (tw.day[k] is Dictionary and (tw.day[k] as Dictionary).is_empty()) and str(tw.day[k]) not in ["false", "[]"]:
						st[k] = str(tw.day[k]).left(60)
				print("     their day: %s; the town's: %s; village %s" % [CityDay.hours_of_day(tw.cast["residents"][ri], ri, tw.ctx, tw.day).map(func(x: Array) -> String: return String(x[0])), st, tw.ctx.has("village")])
	# by day, when the head of the house is in
	for _i in 30:
		if hv._keeper_in(v, {"rec": h["rec"], "b": b}, r):
			break
		ValleyOrientation.pass_minutes(v, 30)
		await drive.frames(4)
	_ok("RL3", hv._keeper_in(v, {"rec": h["rec"], "b": b}, r), "%s is in at %.1f" % [who, TownLife.hour_of(v)])
	var dr := _door(b)
	var step: Vector3 = (dr["door"] as Vector3) + (dr["out_dir"] as Vector3) * 1.0
	await drive.run_to(LJ.ground(v, step), dr["door"])
	await drive.press(&"interact")
	await drive.frames(4)
	var first_words := String(hv.last_card.get("body", ""))
	var went: bool = await drive.click("go_in")
	await drive.frames(20)
	var inside: float = ((dr["door"] as Vector3) - v.player_actor.global_position).dot(dr["out_dir"])
	_ok("RL2", went and inside > 0.3, "by the door's card he goes in", "%.2f m past the sill, card %s" % [inside, hv.last_card.get("choices", []).map(func(c: Dictionary) -> String: return c["id"])])
	var head := String((r["keeper"] as Dictionary)["id"])
	await drive.frames(60)
	var folk: Dictionary = hv.things.folk().get(bid, {})
	_ok("RL7", folk.has(head) and bool(folk[head]["head"]), "%d of the house stand in it, the head by the work" % folk.size(), folk.values().map(func(f: Dictionary) -> String: return f["name"]))
	if folk.has(head):
		var hp: Vector3 = folk[head]["pos"]
		_ok("RL7", hp.distance_to(things["work"]["pos"]) < 2.0 and folk.values().all(func(f: Dictionary) -> bool: return things.values().all(func(t: Dictionary) -> bool: return (f["pos"] as Vector3).distance_to(t["pos"]) > 0.35)), "nobody stands in a thing, and the head is %.2f m from it" % hp.distance_to(things["work"]["pos"]))
		var to_him := hp - v.player_actor.global_position
		LJ.face(v, hp)
		if Vector2(to_him.x, to_him.z).length() > 1.8:
			v.player_actor.global_position = (things["work"]["pos"] as Vector3) + (things["work"]["out"] as Vector3) * 1.2 + Vector3(0.0, 0.1, 0.0)
			LJ.face(v, hp)
		await drive.frames(12)
		var line0: String = drive.prompt()
		_ok("RL7", line0.contains(String(folk[head]["name"])), "looked at, the key's line names them", line0)
		await drive.press(&"interact")
		await drive.frames(4)
		_ok("RL7", drive.card_ids().has("lend_a_hand"), "spoken to, they offer the work", drive.card_ids())
		await drive.click("leave")
	HomeThings.planted_empty = true
	await drive.frames(60)
	_ok("RL7", not hv.things.folk().has(bid), "PLANTED: a house with nobody in it is seen")
	HomeThings.planted_empty = false
	for slot: String in ["odd", "kin", "work"]:
		if not things.has(slot):
			continue
		var t: Dictionary = things[slot]
		var at: Vector3 = (t["pos"] as Vector3) + (t["out"] as Vector3) * 0.95
		v.player_actor.global_position = at + Vector3(0.0, 0.1, 0.0)
		v.player_actor.velocity = Vector3.ZERO
		LJ.face(v, t["pos"])
		await drive.frames(12)
		var line: String = drive.prompt()
		_ok("RL2", line.contains(String(t["name"])), "before the %s the key's line names it" % t["name"], line)
		await drive.press(&"interact")
		await drive.frames(4)
		_ok("RL2", hv.last_text == TownModel.fill(String(t["look"]), {"keeper": who}), "and it says: %s" % hv.last_text)
		if slot != "work":
			continue
		_ok("RL3", drive.card_ids().has("lend_a_hand"), "the work place offers: %s" % (r["act"] as Dictionary)["text"], drive.card_ids())
		var was := TownLife.now_min(v)
		var took: bool = await drive.click("lend_a_hand")
		await drive.frames(10)
		var mins := TownLife.now_min(v) - was
		_ok("RL3", took and mins >= int((r["act"] as Dictionary)["minutes"]) and mins < int((r["act"] as Dictionary)["minutes"]) + 15, "done in %.0f minutes of his day: %s" % [mins, hv.last_text])
		await drive.press(&"interact")
		await drive.frames(4)
		_ok("RL3", drive.card_ids().has("lend_a_hand") and not await drive.click("lend_a_hand"), "a second time the same day it is not offered")
		await drive.click("leave")
	var again := TownModel.fill(String((r["act"] as Dictionary)["again"]), {"keeper": who})
	await _knock(drive, dr, h, hv)
	_ok("RL4", String(hv.last_card.get("body", "")) == again and first_words != again, "at the door they say from then on: %s" % hv.last_card.get("body", ""))
	await drive.click("leave")
	var log_sub := TownLifeLog.of(v.session)
	var kept: Variant = JSON.parse_string(JSON.stringify(log_sub.to_dict(v.local_slot)))
	(HomeThings.helped(v) as Dictionary).clear()
	await _knock(drive, dr, h, hv)
	_ok("RL4", String(hv.last_card.get("body", "")) != again, "PLANTED: with the record lost they do not know him")
	await drive.click("leave")
	log_sub.from_dict(v.local_slot, kept)
	await _knock(drive, dr, h, hv)
	_ok("RL4", String(hv.last_card.get("body", "")) == again, "the record read back from the save's own form, they do")
	await drive.click("leave")
	for _n in 40:
		if HomeVisits.is_night(TownLife.hour_of(v)):
			break
		ValleyOrientation.pass_minutes(v, 30)
		await drive.frames(4)
	await drive.frames(60)
	_ok("RL7", not hv.things.folk().has(bid), "at %.1f nobody stands in it: they are asleep" % TownLife.hour_of(v))
	var beside: Array = (h["rec"]["buildings"] as Array).filter(func(o: Dictionary) -> bool: return o.has(HouseRecipe.ODD) and o["id"] != b["id"] and (o["pos"] as Vector2).distance_to(b["pos"]) < HouseRecipe.NEAR_M)
	_ok("RL5", beside.all(func(o: Dictionary) -> bool: return o[HouseRecipe.ODD] != b[HouseRecipe.ODD]), "%d next door, none with the same odd thing" % beside.size(), beside.map(func(o: Dictionary) -> String: return o[HouseRecipe.ODD]))
	var away: Vector3 = (dr["door"] as Vector3) + (dr["out_dir"] as Vector3) * 45.0
	await drive.run_to(LJ.ground(v, away))
	await drive.frames(90)
	_ok("RL6", hv.things.things_of(bid).is_empty(), "45 m off nothing is left standing in it")


func _knock(drive: RefCounted, dr: Dictionary, h: Dictionary, hv: HomeVisits) -> void:
	for _i in 48:                                     # (on a market day they go to the square when the work is done: he comes when somebody is in)
		if hv._somebody_in(v, h) and not HomeVisits.is_night(TownLife.hour_of(v)):
			break
		ValleyOrientation.pass_minutes(v, 30)
		await drive.frames(4)
	var step: Vector3 = (dr["door"] as Vector3) + (dr["out_dir"] as Vector3) * 1.0
	await drive.run_to(LJ.ground(v, step), dr["door"])
	hv.last_card = {}
	await drive.press(&"interact")
	await drive.frames(4)
