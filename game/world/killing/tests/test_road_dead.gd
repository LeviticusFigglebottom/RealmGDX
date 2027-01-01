extends SceneTree
## Cloud U, a killing counts everywhere: the book of the road's dead (RoadDead), pure.
##   RD1  a party struck is no party any more, and the dead tell nobody
##   RD2  the book goes through the country's save (LandDead) as it is, and a broken row falls out. PLANTED: unread, they walk again
##   RD3  the word: only where somebody got away, not before its time, and once
##   RD4  the body is taken up in its time (a lone one a day later), a cairn stays
##   RD5  the road speaks of it: at once where one got away, else from the next morning, and not for ever; nobody tells of their own party
##   RD7  when it is known in town, in words
##   RD6  an older save of LandDead without the part loads, and an empty book writes nothing
## Run: godot --headless --path game --script res://world/killing/tests/test_road_dead.gd

const DAY := 1440
var checks := 0
var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	fails += 0 if ok else 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _kill(b: RoadDead, p: Dictionary, i: int, tick: int) -> void:
	var key := "road_%s_%d" % [p["sid"], i]
	b.fallen[key] = {"name": p["names"][i], "pos": [1.0, 2.5, 3.0], "yaw": 0.5, "day": 0, "searched": false}
	b.died(p["sid"], str(i), key, p["names"][i], {"sid": p["sid"], "i": i, "id": str(p["id"]), "role": "merchant", "kind": p["kind"], "to": p["to"], "tick": tick})


func _run() -> void:
	var b := RoadDead.new()
	var two := {"id": 41000007, "sid": "41000007", "kind": "carter", "road": "east", "to": "Ashdown", "names": ["Oda Hale", "Wil Hale"]}
	var lone := {"id": 41000009, "sid": "41000009", "kind": "pedlar", "road": "north", "to": "Redmere", "names": ["Tam Reeve"]}
	var t0 := 3 * DAY + 600
	b.break_up(two, t0, 0, {"0": "Oda Hale", "1": "Wil Hale"}, 0, t0 + 90)
	b.deed("41000007", 77, true)
	_kill(b, two, 0, t0)
	b.break_up(lone, t0 + 5, 0, {"0": "Tam Reeve"}, 216172782113783841, t0 + 60)
	_kill(b, lone, 0, t0 + 5)
	_gate("RD1", b.has("41000007") and b.broken["41000007"]["away"] == {"1": "Wil Hale"} and (b.broken["41000009"]["away"] as Dictionary).is_empty() and not b.has("1"), "both parties are none any more; one of them has somebody left to tell")
	var land := LandDead.new()
	land.road = b
	var saved: Dictionary = JSON.parse_string(JSON.stringify(land.save_shared_dict()))
	var back := LandDead.new()
	var ok := bool(back.load_shared_dict(saved)["ok"])
	_gate("RD2", ok and back.road.broken["41000009"]["town"] == "216172782113783841" and str(back.road.to_save()) == str(b.to_save()), "through the save and back it is the same, the town's long number too", str(back.road.to_save()).left(200))
	saved["road"]["fallen"]["x"] = {"pos": "here"}
	saved["road"]["broken"]["y"] = 7
	saved["road"]["graves"] = "none"
	back.load_shared_dict(saved)
	_gate("RD2", str(back.road.to_save()) == str(b.to_save()), "rows that are none fall out")
	RoadDead.planted_walk_again = true
	_gate("RD2", not b.has("41000007"), "planted: unread, they are on the road again")
	RoadDead.planted_walk_again = false
	var early := b.advance(t0 + 80)
	var word := b.advance(t0 + 95).filter(func(x: Dictionary) -> bool: return x["what"] == "word")
	_gate("RD3", early.is_empty() and word.size() == 1 and word[0]["sid"] == "41000007", "the word comes when the one who got away is there, and of the lone pedlar never", str(word).left(160))
	word[0]["d"]["told"] = true
	_gate("RD3", b.advance(t0 + 200).is_empty(), "and once")
	var on_road := b.told("5", "east", t0 + 70)
	_gate("RD5", on_road.contains("Oda Hale") and on_road.contains("Ashdown") and b.told("41000007", "east", t0 + 70) != on_road and b.told("5", "east", t0 + 5) == "", "the road speaks of it", on_road)
	b.broken["41000007"]["tick"] = t0 - 20 * DAY
	_gate("RD5", b.told("5", "north", t0 + 70) == "" and b.told("5", "north", 4 * DAY + 8 * 60).contains("Tam Reeve") and b.told("5", "north", t0 + 9 * DAY) == "", "of the lone one from the next morning on, and not for ever")
	b.advance(4 * DAY + 11 * 60)
	_gate("RD4", b.fallen.size() == 1 and b.graves.size() == 1 and b.graves[0]["name"] == "Oda Hale", "the next noon there is a cairn for the one", str(b.graves))
	b.advance(5 * DAY + 11 * 60)
	_gate("RD4", b.fallen.is_empty() and b.graves.size() == 2, "a day later for the other")
	saved.erase("road")
	_gate("RD6", bool(back.load_shared_dict(saved)["ok"]) and back.road.is_empty() and not LandDead.new().save_shared_dict().has("road"), "an older save has none, and an empty book writes nothing")
	# from ten in the morning, and once from ten at night
	var said := [[600, 660], [600, 900], [600, 1300], [600, DAY + 60], [1320, DAY + 20]].map(func(x: Array) -> String: return RoadFighters.by_when(3 * DAY + int(x[0]), 3 * DAY + int(x[1])))
	_gate("RD7", said == ["Within the hour", "Before evening", "Before midnight", "By tomorrow", "By tomorrow"], "how long he has is said as the book knows it", str(said))
	print("SUMMARY %d/%d" % [checks - fails, checks])
	quit(0 if fails == 0 else 1)
