extends SceneTree
## Cloud CT, row A48: what a prayer gives (TownBlessing, pure: a log, a slot, a minute). No world.
##   BL1  every blessing of the theme has a name, words, hours, and a number something reads; planted: a number nothing
##        reads, and a blessing that changes nothing, are caught
##   BL2  the road's: the wind comes back faster by its number until the minute it names, and not a minute after
##   BL3  a second prayer the same day is refused at any shrine and changes nothing; the next day it is given again and
##        takes the place of the last (they do not add up)
##   BL4  the altar's: a keeper's price is a tenth less by TownModel.price_of; at the edge of the price band no lower
##   BL5  another player's slot has none of it
##   BL6  a save's JSON brings back the blessing, its end and the day it was given
##   BL7  its words name the number and the hour, "tomorrow" when it ends past midnight; no {token} is left
##   BL8  the temple's act is off the day a blessing was had at the road's shrine, and says why; the others stay
## Run: godot --headless --path game --script res://world/townlife/tests/test_town_blessing.gd

const DAY := 1440.0

var _n := 0
var _fails := 0


func _initialize() -> void:
	_run()
	print("TOWN BLESSING: %d/%d passed" % [_n - _fails, _n])
	quit(1 if _fails > 0 else 0)


func _ok(id: String, ok: bool, what: String, detail := "") -> void:
	_n += 1
	_fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _run() -> void:
	var d := TownBlessing.doc()
	var bad := TownBlessing.faults(d)
	var p1: Dictionary = d.duplicate(true)
	p1["kinds"]["road"]["luck_bp"] = 500
	var p2: Dictionary = d.duplicate(true)
	p2["kinds"]["altar"].erase("price_bp")
	_ok("BL1", (d["kinds"] as Dictionary).size() >= 4 and bad.is_empty(), "every blessing has a number something reads", str(bad))
	_ok("BL1p", TownBlessing.faults(p1).size() == 1 and TownBlessing.faults(p2).size() == 1, "planted: a number nothing reads and an empty blessing are caught", str(TownBlessing.faults(p1) + TownBlessing.faults(p2)))

	var log := TownLifeLog.new()
	var now := 9.0 * DAY + 600.0
	var hours := int(TownBlessing.row("road")["hours"])
	var none := TownBlessing.bp(log, 0, now, "stamina_bp")
	var g := TownBlessing.give(log, 0, "road", now)
	var end := now + hours * 60.0
	_ok("BL2", none == 0 and bool(g["ok"]) and TownBlessing.bp(log, 0, now, "stamina_bp") == int(TownBlessing.row("road")["stamina_bp"])
		and TownBlessing.bp(log, 0, end - 1.0, "stamina_bp") > 0 and TownBlessing.bp(log, 0, end, "stamina_bp") == 0, "it runs until its end and no longer", "%d bp, %s" % [int(TownBlessing.row("road")["stamina_bp"]), g["text"]])

	log = TownLifeLog.new()
	TownBlessing.give(log, 0, "road", now)
	var was := RealmRng.canonical_json(log.to_dict(0))
	var again := TownBlessing.give(log, 0, "altar", now + 60.0)
	_ok("BL3", not bool(again["ok"]) and String(again["refused"]) == "today" and String(again["text"]) != "" and RealmRng.canonical_json(log.to_dict(0)) == was, "a second prayer that day is refused, whichever shrine", String(again["text"]))
	var late := 9.0 * DAY + 1430.0
	var l2 := TownLifeLog.new()
	TownBlessing.give(l2, 0, "road", late)
	var next := TownBlessing.give(l2, 0, "altar", late + 20.0)
	_ok("BL3b", bool(next["ok"]) and TownBlessing.running(l2, 0, late + 20.0) == "altar" and TownBlessing.bp(l2, 0, late + 20.0, "stamina_bp") == 0, "past midnight another is given and takes its place")

	var shop := {"kind": "general_shop", "wealth": 1, "culture": "", "sid": "x", "bid": "x:general_shop"}
	var row := {"id": "r", "words": "r", "price": 40}
	var off := int(TownBlessing.row("altar")["price_bp"])
	var full := TownModel.price_of(shop, row)
	var less := TownModel.price_of(shop, row, [], 0, [], off)
	var floor_p := TownModel.price_of(shop, row, [], 40, ["haggled"], -9000)
	_ok("BL4", full - less == roundi(full * 0.1) and floor_p == roundi(40 * float((TownCatalog.top()["price_band"] as Array)[0])), "a keeper asks a tenth less, never below the band", "%d -> %d, band %d" % [full, less, floor_p])

	_ok("BL5", TownBlessing.running(log, 1, now) == "" and not TownBlessing.had_today(log, 1, now), "another player has none of it")

	var back := TownLifeLog.new()
	var r := back.from_dict(0, JSON.parse_string(JSON.stringify(log.to_dict(0))))
	_ok("BL6", bool(r["ok"]) and TownBlessing.line(back, 0, now) == TownBlessing.line(log, 0, now) and TownBlessing.line(back, 0, now) != "" and not bool(TownBlessing.give(back, 0, "road", now + 5.0)["ok"]),
		"a save brings back the blessing and that it was had", TownBlessing.line(back, 0, now))

	var l3 := TownLifeLog.new()
	var eve := TownBlessing.give(l3, 0, "road", 9.0 * DAY + 20.0 * 60.0 + 5.0)
	_ok("BL7", String(g["text"]).contains("15%") and String(g["text"]).contains("until 22:00") and String(eve["text"]).contains("08:05 tomorrow") and not (String(g["text"]) + String(eve["text"])).contains("{"), "the words name the number and the end", String(eve["text"]))

	var temple := {"kind": "temple", "wealth": 1, "culture": "", "sid": "x", "bid": "x:temple"}
	var rows := {}
	for bl: bool in [false, true]:
		for e: Dictionary in TownModel.acts_for(temple, {"open": true, "money": 100, "minute": 600, "day": 9, "done": {}, "blessed": bl}):
			rows["%s:%s" % [bl, e["act"]["id"]]] = e
	_ok("BL8", bool(rows["false:pray"]["enabled"]) and not bool(rows["true:pray"]["enabled"]) and String(rows["true:pray"]["why"]) == "blessed" and bool(rows["true:alms"]["enabled"]), "the temple's prayer is off after a blessing elsewhere; giving alms is not")
