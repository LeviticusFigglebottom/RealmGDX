extends SceneTree
## Cloud U, a killing counts everywhere: the book of the country's dead (LandDead), without a scene. A hamlet and a village of twenty are cast from
## a plan laid by hand; the days are walked by the hour and in one leap.
##   LD1  whoever is killed is nowhere from that hour; nobody else is touched
##   LD2  found at first light when nobody saw it, taken up in the morning, buried at noon, a grave with the name
##   LD3  after a save and a load they are still dead. PLANTED: nobody reads the book, and they stand in the street again
##   LD4  a hamlet whose dead smith leaves nobody of the house has no smith again; with a grown one of the house without a trade it has
##   LD5  a village's smith is followed: another name, the same post and key. PLANTED: no heirs
##   LD6  the heir can be killed too, and is followed by a third
##   LD7  hour by hour and in one leap give the same book
##   LD8  a journey loaded from before the killing has the old smith back in the same crowd
##   LD11 one evening of killing: two are dead and the place is on its guard, enough and the rest leave in the night, nobody takes over anything
##        meanwhile; they come home; a year on every house has its people. PLANTED: nobody leaves and nobody settles, and it stands empty
##   LD10 the forge says why nobody is there
##   LD9  who got away wounded is out again after some days
##   godot --headless --path game --script res://world/killing/tests/test_land_dead.gd

const DAY := 1440
var fails := 0


func ok(id: String, cond: bool, what: String, detail: Variant = "") -> void:
	fails += int(not cond)
	print("%s %s %s  %s" % ["PASS" if cond else "FAIL", id, what, detail])


func _initialize() -> void:
	_run.call_deferred()


## A place of `homes` houses and a smithy.
func _rec(tier: String, homes: int) -> Dictionary:
	var bs: Array = []
	for i in homes:
		bs.append({"id": "t_b%d" % i, "type": "cottage", "role": "home", "pos": Vector2(i * 12.0, 0.0), "y": 0.0})
	bs.append({"id": "t_smithy", "type": "smithy", "role": "work", "pos": Vector2(0.0, 20.0), "y": 0.0})
	return {"id": "t", "settlement_id": 77, "tier": tier, "wealth": 1, "culture": "hearthfolk", "buildings": bs, "centre_pieces": [], "goods": []}


func _smith(cast: Dictionary) -> Dictionary:
	for r: Dictionary in cast["residents"]:
		if String(r["work"]) == "t_smithy":
			return r
	return {}


func _kill(b: LandDead, rec: Dictionary, cast: Dictionary, r: Dictionary, tick: int, seen := true) -> void:
	b.fallen[String(r["id"])] = {"name": r["name"], "pos": [1.0, 2.0, 3.0], "yaw": 0.5, "day": tick / DAY, "searched": false}
	b.enter(rec, cast, r, tick, 5, seen, seen)


func _walk(b: LandDead, from: int, to: int, step: int) -> Array:
	var out: Array = []
	var t := from
	while t < to:
		t = mini(to, t + step)
		out.append_array(b.advance(t, 5))
	return out


func _run() -> void:
	var rec := _rec("village", 20)
	var cast := SettlementPeople.cast(rec, 5)
	var smith := _smith(cast)
	var key := String(smith["id"])
	var old := String(smith["name"])
	var t0 := 100 * DAY + 13 * 60
	var b := LandDead.new()
	_kill(b, rec, cast, smith, t0, false)
	ok("LD1", b.gone_of(cast["residents"], 100).keys() == [key], "the smith is nowhere, and only the smith", b.gone_of(cast["residents"], 100))
	var day2 := _walk(b, t0, 101 * DAY + 5 * 60, 30)
	ok("LD2", day2.is_empty() and b.fallen.has(key) and b.mourned(77, 101 * DAY).is_empty(), "until first light nobody knows", day2)
	var at := _walk(b, 101 * DAY + 5 * 60, 101 * DAY + 13 * 60, 30).map(func(x: Dictionary) -> String: return x["what"])
	ok("LD2", at == ["found", "taken", "buried"] and not b.fallen.has(key) and String(b.graves[0]["name"]) == old and b.mourned(77, 101 * DAY + 700).size() == 1, "found, taken up, buried under their name, and mourned", at)
	var text := JSON.stringify(b.save_shared_dict(), "", true, true)
	var c := LandDead.new()
	var got := c.load_shared_dict(JSON.parse_string(text))
	ok("LD3", bool(got["ok"]) and JSON.stringify(c.save_shared_dict(), "", true, true) == text and c.is_dead(_smith(SettlementPeople.cast(rec, 5))), "after a save and a load the smith is dead")
	LandDead.planted_walks_again = true
	ok("LD3", c.gone_of(SettlementPeople.cast(rec, 5)["residents"], 101).is_empty(), "planted: nobody reads the book, and the smith is in the street")
	LandDead.planted_walks_again = false
	var hd := int(c.dead[key]["heir_day"])
	_walk(c, 101 * DAY + 780, (hd + 1) * DAY, 30)
	c.dress(cast["residents"])
	ok("LD5", String(smith["name"]) != old and String(smith["work"]) == "t_smithy" and String(smith["id"]) == key and c.gone_of(cast["residents"], hd + 1).is_empty(), "somebody else keeps the forge", "%s, then %s, day %d" % [old, smith["name"], hd])
	LandDead.planted_no_heir = true
	ok("LD5", LandDead.heir_day(rec, cast, smith, 5) == -1, "planted: nobody ever does")
	LandDead.planted_no_heir = false
	var second := String(smith["name"])
	_kill(c, rec, cast, smith, (hd + 2) * DAY + 600)
	ok("LD6", c.gone_of(cast["residents"], hd + 2).has(key), "the heir is dead too")
	_walk(c, (hd + 2) * DAY + 600, (hd + 20) * DAY, 60)
	c.dress(cast["residents"])
	ok("LD6", not String(smith["name"]) in [old, second] and int(smith["gen"]) == 2 and c.graves.size() == 2, "and a third keeps it", smith["name"])
	var one := LandDead.new()
	var two := LandDead.new()
	var fresh := SettlementPeople.cast(rec, 5)
	for x: LandDead in [one, two]:
		_kill(x, rec, fresh, _smith(fresh), t0, false)
	_walk(one, t0, t0 + 30 * DAY, 17)
	two.advance(t0 + 30 * DAY, 5)
	ok("LD7", JSON.stringify(one.save_shared_dict()) == JSON.stringify(two.save_shared_dict()), "step by step and in one leap: the same book")
	c._clear()
	var back := c.dress(cast["residents"])
	ok("LD8", back == [key] and String(smith["name"]) == old and int(smith["gen"]) == 0, "loaded from before it, the old smith is back", smith["name"])
	c.wound(key, 200)
	var in_bed := c.gone_of(cast["residents"], 200).has(key)
	c.advance(210 * DAY, 5)
	ok("LD9", in_bed and c.gone_of(cast["residents"], 210).is_empty(), "wounded, then out again")
	# LD4: hamlets
	var with := 0
	var without := 0
	var wrong := 0
	for s in 40:
		var hr := _rec("hamlet", 5)
		hr["id"] = "t%d" % s
		var hc := SettlementPeople.cast(hr, s)
		var hs := _smith(hc)
		var free: Array = (hc["residents"] as Array).filter(func(x: Dictionary) -> bool: return x != hs and x["household"] == hs["household"] and int(x["age"]) >= 16 and String(x["work"]) == "")
		var d := LandDead.heir_day(hr, hc, hs, 9)
		with += int(d > 9)
		without += int(d == -1)
		wrong += int(d != -1 and free.is_empty())
	ok("LD4", wrong == 0 and with >= 12 and without >= 6, "a hamlet's forge goes on only with somebody of the house", "%d go on, %d stay cold, %d wrong" % [with, without, wrong])
	# LD10: the cold forge
	var x2 := LandDead.new()
	var c2 := SettlementPeople.cast(rec, 5)
	var open := x2.shut_line(c2, "t_smithy")
	_kill(x2, rec, c2, _smith(c2), t0)
	ok("LD10", open == "" and x2.shut_line(c2, "t_smithy").contains(String(_smith(c2)["name"])) and x2.shut_line(c2, "t_b1") == "", "the forge says why it is cold, and no other door does", x2.shut_line(c2, "t_smithy"))
	for plant: bool in [false, true]:
		LandDead.planted_stay = plant
		var e := LandDead.new()
		var hr2 := _rec("hamlet", 9)
		var hc2 := SettlementPeople.cast(hr2, 5)
		var folk: Array = hc2["residents"]
		var grown := folk.filter(func(x: Dictionary) -> bool: return String(x["age_band"]) in ["adult", "elder"])
		_kill(e, hr2, hc2, grown[0], t0)
		var calm := e.on_guard("t", hc2, 100)
		_kill(e, hr2, hc2, grown[1], t0 + 5)
		var guard := e.on_guard("t", hc2, 100)
		var stay := e.gone_of(folk, 101).size()
		for i in range(2, 8):
			_kill(e, hr2, hc2, grown[i], t0 + 5 + i)
		_walk(e, t0 + 20, 103 * DAY, 30)
		var next := e.gone_of(folk, 103).size()
		var e2 := LandDead.new()
		e2.load_shared_dict(JSON.parse_string(JSON.stringify(e.save_shared_dict(), "", true, true)))
		var kept := e2.gone_of(folk, 103).size() == next
		_walk(e, 103 * DAY, 220 * DAY, 240)
		var home := e.gone_of(folk, 220).size()
		_walk(e, 220 * DAY, 460 * DAY, 240)
		var year := e.gone_of(folk, 460).size()
		if plant:
			ok("LD11", next == 8 and year > 0, "planted: nobody leaves, and houses stand empty for ever", "%d gone, a year on %d" % [next, year])
		else:
			ok("LD11", not calm and guard and stay == 2 and next > folk.size() / 2 and next < folk.size() and kept and home <= 8 and year == 0,
				"on guard at two, left at %d dead, home again, whole after a year" % 8, "%d souls; gone: %d, %d, %d, %d" % [folk.size(), stay, next, home, year])
	LandDead.planted_stay = false
	print("LAND DEAD: %d failed" % fails)
	quit(1 if fails > 0 else 0)
