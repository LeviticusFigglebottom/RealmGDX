extends SceneTree
## Cloud CT, P50 in the country: a village's ordinary houses answer the door, let the player in while somebody is home,
## and are what their records say (region on, seed 3, Quenuven of the imperial).
##   HC0  the journey boots with the country; the village has ordinary houses no business keeps
##   per house (six of them):
##   HC1  every door has a prompt that names the house, and a card that names its household; open only as SettlementDoors says
##   HC2  asked in, he stands inside on the floor, can walk on, and nobody fell
##   HC3  the room is looked round with the key, and says how many live there
##   HC4  the key at the door sets him outside
##   HC5  no house answers for a business's door
##   HC7  an empty house of the village answers with its sale card alone (cloud X roles), never with a knock
##   HC6  planted: at midnight the same door offers no way in
##   godot --headless --path game --script res://tests/townlife/test_town_home_country.gd

const TD := preload("res://tests/townlife/town_drive.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const TOWN := "Quenuven"

var checks := 0
var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _run() -> void:
	var D: RefCounted = TD.new(self, "town_home_country")
	await D.boot("", 3, (TD.COUNTRY as Dictionary).merged({"culture.count": 8}))
	var v: LivingValley = D.v
	var hv := ValleyLife.of(v).provider("home_visits") as HomeVisits
	var design: RegionDesign = v.world.region.design
	var rec: Dictionary = {}
	for r: Dictionary in design.settlement_recs:
		if String(r["name"]) == TOWN:
			rec = r
	var free: Array = (rec.get("buildings", []) as Array).filter(func(b: Dictionary) -> bool: return String(b.get("role", "")) == "home" and not hv._is_shop(v, String(b["id"])) and not SettlementPeople.vacant_homes(rec).has(String(b["id"])))
	_gate("HC0", free.size() >= 6, "%s has %d ordinary houses" % [TOWN, free.size()])
	var shop_doors := 0
	var bad1: Array = []
	var bad2: Array = []
	var bad3: Array = []
	var bad4: Array = []
	var asked_in := 0
	var said: Array = []
	var falls := v.world.fall_net.respawns
	var one := ""
	# Lane N: on a feast the whole village is on its green and no door has anybody behind it (this journey begins on one): the day after.
	var life := ValleyLife.of(v).provider("townlife") as TownLife
	for _d in 5:
		if String(TownCity.rhythm_on(life, v, "s%d" % int(rec["settlement_id"]), TownCity.day_index(TownLife.now_min(v)), []).get("feast", "")) == "":
			break
		ValleyOrientation.pass_minutes(v, 1440)
		await D.frames(6)
	for b: Dictionary in free.slice(0, 6):
		var bid := String(b["id"])
		await D.run_to(LJ.ground(v, Vector3((b["pos"] as Vector2).x, 0.0, (b["pos"] as Vector2).y) + Vector3(b["front"].x, 0, b["front"].y) * 9.0 if b.has("front") else Vector3((b["door"] as Vector2).x, 0.0, (b["door"] as Vector2).y)))
		await D.frames(90)
		var dr: Dictionary = hv.town_house(v, bid)["door"]
		for _w in 40:
			if bool(dr["walk_in"]):
				break
			await D.frames(30)
			dr = hv.town_house(v, bid)["door"]
		await D.run_to((dr["door"] as Vector3) + (dr["out_dir"] as Vector3) * 1.3, dr["door"])
		await D.frames(3)
		var vv := hv._town_vars(v, hv.town_house(v, bid))
		var pr: String = D.prompt()
		await D.press(&"interact")
		await D.frames(2)
		var op := SettlementDoors.open_for(dr, TownCity.household_today(v, rec, bid, SettlementServices.cast_of(rec, design.seed_val)), int(TownLife.hour_of(v)))
		var ids: Array = (hv.last_card.get("choices", []) as Array).map(func(c: Dictionary) -> String: return String(c["id"]))
		if not pr.contains(String(vv["name"])) or not hv.card_open() or not str(hv.last_card["facts"]).contains(String(vv["people"])) or ids.has("go_in") != bool(op["open"]):
			bad1.append("%s: '%s' %s %s" % [bid, pr, op, ids])
		if not ids.has("go_in"):
			hv._card.choice_selected.emit("leave")
			await D.frames(4)
			continue
		one = bid
		asked_in += 1
		hv._card.choice_selected.emit("go_in")
		await D.frames(40)
		var at := v.player_actor.global_position
		var o: Vector3 = dr["out_dir"]
		for _i in 16:
			v.player_actor.move_and_collide(-o * 0.05)
		var deep := -(v.player_actor.global_position - (dr["door"] as Vector3)).dot(o)
		if absf(at.y - float(dr["floor_y"])) > 0.6 or deep < 1.2:
			bad2.append("%s: %.2f over the floor, %.2f m in" % [bid, at.y - float(dr["floor_y"]), deep])
		await D.frames(6)
		hv.last_text = ""
		var p2: String = D.prompt()
		await D.press(&"interact")
		if hv.last_text == "":
			bad3.append("%s: '%s'" % [bid, p2])
		else:
			said.append(hv.last_text)
		v.world.teleport_player(v.player_actor, (dr["door"] as Vector3) - o * 0.5 + Vector3(0, 0.1, 0))
		await D.frames(6)
		await D.press(&"interact")
		await D.frames(20)
		if (v.player_actor.global_position - (dr["door"] as Vector3)).dot(o) < 0.5:
			bad4.append("%s: '%s'" % [bid, D.prompt()])
	_gate("HC1", bad1.is_empty(), "six doors name their house and household, and open as the records say", str(bad1))
	_gate("HC2", bad2.is_empty() and asked_in >= 2 and v.world.fall_net.respawns == falls, "%d asked him in; he stands inside and walks on" % asked_in, str(bad2))
	_gate("HC3", bad3.is_empty() and said.size() == asked_in, "the room is looked round", "%s %s" % [str(said.slice(0, 2)), str(bad3)])
	_gate("HC4", bad4.is_empty(), "the key at the door sets him outside", str(bad4))
	for e: Dictionary in (ValleyLife.of(v).provider("townlife") as TownLife).towns(v):
		for z: Dictionary in e["businesses"]:
			if String((e["town"] as Dictionary)["name"]) == TOWN:
				for c: Dictionary in hv._town_candidates(v, z["pos"]):
					shop_doors += int(String(c["id"]).ends_with(":" + String(z["building_id"])))
	_gate("HC5", shop_doors == 0, "no business's door is a house's")
	var sale := 0
	var knocks := 0
	for id: String in SettlementPeople.vacant_homes(rec):
		var ed: Dictionary = hv.town_house(v, id)["door"]
		var before := (ed["door"] as Vector3) + (ed["out_dir"] as Vector3) * 1.0
		for c2: Dictionary in ValleyLife.of(v).candidates(v, before, -(ed["out_dir"] as Vector3)):
			sale += int(String(c2["id"]).begins_with("home:") and String(c2["id"]).ends_with(id))
			knocks += int(String(c2["id"]) == HomeVisits.ID_TOWN + id)
	_gate("HC7", sale == SettlementPeople.vacant_homes(rec).size() and sale > 0 and knocks == 0, "an empty house answers with its sale card alone", "%d for sale, %d knocks" % [sale, knocks])
	if one != "":
		var h := hv.town_house(v, one)
		var night := SettlementDoors.open_for(h["door"], hv._cast(v, h), 0)
		for _i in 24:
			if TownLife.hour_of(v) < 5.0 or TownLife.hour_of(v) >= 22.0:
				break
			ValleyOrientation.pass_minutes(v, 60)
			await D.frames(30)
		hv.knock_town(v, one)
		_gate("HC6", not bool(night["open"]) and (hv.last_card["choices"] as Array).size() == 1, "planted: at %.1f h the same door offers no way in" % TownLife.hour_of(v))
	print("TOWN HOME COUNTRY: %d/%d passed" % [checks - fails, checks])
	await D.finish()
	quit(1 if fails > 0 else 0)
