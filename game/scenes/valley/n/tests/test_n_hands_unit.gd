extends SceneTree
## Lane N (docs/cloud/n/reach/hands.md): the hired hands' rules, no valley, instant (ValleyHands).
##   WHO      one is slow and honest, one quick and light-fingered; each is somebody's kin in the town
##   WAGE     who is paid on the day stays; unpaid he asks, says it plainly, and goes; the wage grows by the day
##   MOOD     ill treated he warns before he leaves; well treated he speaks for a cousin, once
##   STEAL    the honest one never does; the other the likelier the worse he is treated, and never without end
##   BENCH    at most three faces, never one who works for him or left him; who was spoken for sits there; the kin of one
##            who left will not come
##   SAVE     the record goes through the save and back, byte for byte; who never hired keeps his old bytes
##   DATA     every word the code asks for is there
##   PLANTED  a master who never pays and is never told; a thief without end; half a day in a save
## Exit code = failures. Run: godot --headless --path game --script res://scenes/valley/n/tests/test_n_hands_unit.gd

var _passed := 0
var _failed := 0


func _initialize() -> void:
	_run()
	print("test_n_hands_unit: %d passed, %d failed" % [_passed, _failed])
	quit(_failed)


func _ok(gate: String, label: String, cond: bool, detail: String = "") -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
	print("  [%s] %s :: %s%s" % ["PASS" if cond else "FAIL", gate, label, (" -- " + detail) if detail != "" else ""])


static func traits(key: String) -> Array:
	return ValleyHands.person_row(key)["traits"]


## `days` of a hand's life; paid every seventh day when `pays`; `each` (Callable(h, d)) may treat him in some way. `live`
## is the day's rule. Returns [the hand, [[day, event], ...]].
static func life(key: String, days: int, pays: bool, each: Callable, live: Callable) -> Array:
	var h := ValleyHands.new_hand(key, "land", false)
	var evs: Array = []
	for d in range(1, days + 1):
		var got: Array = live.call(h, traits(key), func(salt: int, p: float) -> bool: return RealmRng.draw_chance(1, 5, ValleyLand.STREAM, d, salt, p))
		for e: String in got:
			evs.append([d, e])
		if evs.any(func(x: Array) -> bool: return String(x[1]).begins_with("left")):
			break
		if pays and int(h["since"]) >= 7:
			h["since"] = 0
			h["account"] = 0
			ValleyHands._mood(h, 6)
		each.call(h, d)
	return [h, evs]


static func day_of(evs: Array, what: String) -> int:
	for e: Array in evs:
		if String(e[1]) == what:
			return int(e[0])
	return -1


## What is wrong with how an unpaid hand behaves under the rule `live`.
static func unpaid_faults(live: Callable) -> Array[String]:
	var out: Array[String] = []
	for p: Dictionary in ValleyHands.data()["people"]:
		var key := String(p["key"])
		var r := life(key, 40, false, func(_h: Dictionary, _d: int) -> void: pass, live)
		var due := day_of(r[1], "due")
		var late := day_of(r[1], "late")
		var gone := maxi(day_of(r[1], "left_unpaid"), day_of(r[1], "left"))
		if due != 7 or gone < 0 or gone > 16 or (late < 0 and day_of(r[1], "warn") < 0) or maxi(late, day_of(r[1], "warn")) >= gone:
			out.append("%s: %s" % [key, str(r[1])])
	return out


## The most a hand has kept untold over 60 days, by `chance_of` (Callable(traits, h) -> float).
static func kept_back(key: String, mood: int, chance_of: Callable) -> int:
	var h := ValleyHands.new_hand(key, "land", false)
	for d in 60:
		h["mood"] = mood
		if RealmRng.draw_f01(1, 9, ValleyLand.STREAM, d, 3) < float(chance_of.call(traits(key), h)):
			h["taken"] = int(h["taken"]) + 1
	return int(h["taken"])


func _run() -> void:
	print("test_n_hands_unit: hired hands")
	var fresh := ValleyHands.new_hand("hand_wat", "land", false)
	var wat := ValleyHands.minutes(traits("hand_wat"), fresh)
	var pell := ValleyHands.minutes(traits("hand_pell"), fresh)
	var need: Dictionary = ValleyHands.rule("tasks_min")
	_ok("WHO", "Wat is slow, Pell is quick; the slow one still waters and feeds every day, only the quick one also turns the strip", wat < pell and wat >= int(need["water"]) + int(need["feed"]) and wat < int(need["feed"]) + int(need["collect"]) + int(need["till"]) + int(need["sow"])
		and pell >= int(need["feed"]) + int(need["collect"]) + int(need["till"]) + int(need["sow"]), "Wat %d min, Pell %d" % [wat, pell])
	var cast: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://people/data/valley_cast.json"))
	var keys := (cast["people"] as Array).map(func(p: Dictionary) -> String: return String(p["key"]))
	var kin_bad: Array[String] = []
	for p: Dictionary in ValleyHands.data()["people"]:
		var c := String(p["cousin"])
		if not (String(p["kin"]) in keys) or (p["traits"] as Array).size() != 8 or (c != "" and String(ValleyHands.person_row(c).get("cousin", "")) != String(p["key"])):
			kin_bad.append(String(p["key"]))
	_ok("WHO", "each is kin or close to somebody of the town, and cousins are cousins both ways", kin_bad.is_empty(), str(kin_bad))

	var live := Callable(ValleyHands, &"live_day")
	var nothing := func(_h: Dictionary, _d: int) -> void: pass
	var good := life("hand_wat", 60, true, nothing, live)
	_ok("WAGE", "paid on the day for two months, he stays", day_of(good[1], "left") < 0 and day_of(good[1], "left_unpaid") < 0 and int((good[0] as Dictionary)["mood"]) >= 50, "mood %d" % int((good[0] as Dictionary)["mood"]))
	var f := unpaid_faults(live)
	_ok("WAGE", "unpaid, everyone asks on the seventh day, says it plainly, and is gone by the sixteenth", f.is_empty(), str(f))
	var h7 := ValleyHands.new_hand("hand_joan", "land", false)
	h7["since"] = 7
	h7["account"] = 9
	var h3 := ValleyHands.new_hand("hand_joan", "land", true)
	h3["since"] = 3
	_ok("WAGE", "a week is the wage and what he laid out; three days are three sevenths; a cousin spoken for asks less", ValleyHands.owed(h7) == 79 and ValleyHands.owed(h3) == 63 * 3 / 7, "%d, %d" % [ValleyHands.owed(h7), ValleyHands.owed(h3)])

	var autumn: Array = ["wheat", "turnip", "moonherb"]
	var strip := ValleyHands.new_record()
	strip["crop"] = "moonherb"
	var bears: Array[String] = []
	for wish: String in ["", "grain", "grain", "", ""]:      # a promise of grain stands through two sowings
		var c := ValleyHands.crop_for(autumn, String(strip["crop"]), String(strip.get("usual", "")), wish)
		ValleyHands.sown(strip, c, wish)
		bears.append(c)
	_ok("CROP", "the strip bears what his master promised a neighbour, the quickest that will do, and then what it bore before", bears == (["moonherb", "turnip", "turnip", "moonherb", "moonherb"] as Array[String]) and not strip.has("usual"), str(bears))
	_ok("PLANTED", "a hand who hears of no promise is caught", ValleyHands.crop_for(autumn, "moonherb", "", "") != "turnip")
	var half := ValleyHands.new_record()
	half["crop"] = "turnip"
	half["usual"] = "moonherb"
	half["shed"] = {"grain": 1}
	var bytes := {}
	ValleyHands.put(bytes, {"hands": half})
	var kept := {}
	ValleyHands.take(kept, JSON.parse_string(JSON.stringify(bytes)))
	_ok("CROP", "and a save in between keeps both", ValleyHands.validate(bytes) == "" and String((kept["hands"] as Dictionary)["usual"]) == "moonherb", str(bytes))

	var ill := life("hand_tibb", 40, true, func(h: Dictionary, d: int) -> void:
		if d % 3 == 0:
			ValleyHands._mood(h, -10), live)
	_ok("MOOD", "a harsh word every third day: he warns, and some days later he goes", day_of(ill[1], "warn") > 0 and day_of(ill[1], "left") >= day_of(ill[1], "warn") + 3, str(ill[1]))
	var well := life("hand_tibb", 40, true, func(h: Dictionary, d: int) -> void:
		if d % 4 == 0:
			ValleyHands._mood(h, int(ValleyHands.rule("praise_mood")))
		if d % 7 == 0:
			ValleyHands._mood(h, int(ValleyHands.rule("bonus_mood"))), live)
	_ok("MOOD", "paid, praised and given something over, he speaks for a cousin, once", (well[1] as Array).filter(func(e: Array) -> bool: return String(e[1]) == "cousin").size() == 1 and day_of(well[1], "cousin") >= 9, "day %d, mood %d" % [day_of(well[1], "cousin"), int((well[0] as Dictionary)["mood"])])

	var real := Callable(ValleyHands, &"steal_chance")
	var most := int(ValleyHands.rule("steal_max_untold"))
	_ok("STEAL", "Wat never, however he is treated; Pell does, and stops while it lies untold", kept_back("hand_wat", 0, real) == 0 and kept_back("hand_pell", 50, real) > 0 and kept_back("hand_pell", 0, real) <= most, "Wat %d, Pell %d" % [kept_back("hand_wat", 0, real), kept_back("hand_pell", 0, real)])
	var nan_ill := ValleyHands.new_hand("hand_nan", "stall", false)
	var nan_well := nan_ill.duplicate()
	nan_ill["mood"] = 20
	nan_well["mood"] = 80
	_ok("STEAL", "Nan is tempted when she is treated badly, hardly when she is treated well", ValleyHands.steal_chance(traits("hand_nan"), nan_ill) >= 0.2 and ValleyHands.steal_chance(traits("hand_nan"), nan_well) <= 0.02)

	var rec := ValleyHands.new_record()
	(rec["list"] as Array).append(ValleyHands.new_hand("hand_wat", "land", false))
	rec["gone"]["hand_nan"] = 9
	rec["vouched"]["hand_joan"] = "hand_wat"
	var weeks := {}
	var bench_bad: Array[String] = []
	for w in 12:
		var b := ValleyHands.seekers(rec, func(salt: int) -> int: return RealmRng.draw_int_range(1, 3, ValleyLand.STREAM, w, salt, 0, 1 << 20))
		weeks[str(b)] = true
		if b.size() > 3 or b.has("hand_wat") or b.has("hand_nan") or b[0] != "hand_joan":
			bench_bad.append(str(b))
	_ok("BENCH", "three faces at most, never his own hand nor one who left; the cousin spoken for sits there every week, the others change", bench_bad.is_empty() and weeks.size() >= 2, "%s; %d different weeks" % [str(bench_bad), weeks.size()])
	_ok("BENCH", "the kin of one who left will not come; others will", ValleyHands.refuses(rec, "hand_tibb") == "hand_nan" and ValleyHands.refuses(rec, "hand_joan") == "")

	ValleyHands.extra_rows = [{"key": "settler_1", "name": "Ulf Moss", "first": "Ulf", "sex": "m", "age_band": "adult", "traits": [0, 0, 40, 0, 0, 0, 20, 0], "wage_week": 58, "kin": "", "kin_word": "from your own place", "cousin": "", "says": "", "folk": ""}]
	var sits := false
	for w2 in 40:
		sits = sits or ValleyHands.seekers(rec, func(salt: int) -> int: return RealmRng.draw_int_range(1, 3, ValleyLand.STREAM, w2, salt, 0, 1 << 20)).has("settler_1")
	_ok("BENCH", "somebody of another place (extra_rows) comes to the bench too, with his own wage", sits and ValleyHands.wage_of("settler_1", false) == 58)
	ValleyHands.extra_rows = []

	rec["shed"] = {"grain": 5}
	rec["n"] = 14
	((rec["list"] as Array)[0] as Dictionary)["hurt"] = 4
	var sv := ValleyLandSave.make_slot({"hands": rec})
	var parsed: Variant = JSON.parse_string(JSON.stringify(sv))
	var back := ValleyLandSave.read_slot(parsed)
	_ok("SAVE", "the hands go through the save and back, byte for byte", ValleyLandSave.validate_slot(parsed) == "" and JSON.stringify(ValleyLandSave.make_slot(back)) == JSON.stringify(sv) and int(((back["hands"]["list"] as Array)[0] as Dictionary)["hurt"]) == 4)
	_ok("SAVE", "who never hired anybody keeps his old bytes", not ValleyLandSave.make_slot({"sold": {}}).has("hands") and not ValleyLandSave.make_slot({"hands": ValleyHands.new_record()}).has("hands"))

	var src := FileAccess.get_file_as_string("res://scenes/valley/n/valley_hands.gd")
	var words: Dictionary = ValleyHands.data()["words"]
	var missing: Array[String] = []
	for m: RegExMatch in RegEx.create_from_string("(?:word\\(|add\\.call\\(\"[a-z_]+\", )\"([a-z_]+)\"[,)]").search_all(src):
		if not words.has(m.get_string(1)):
			missing.append(m.get_string(1))
	for ev: String in ["due", "late", "warn", "well", "left", "left_unpaid", "cousin", "tell"]:
		if not words.has("news_" + ev):
			missing.append("news_" + ev)
	for b2: String in ["brought_land", "brought_stall", "fact_land", "fact_stall", "hire_land", "hire_stall"]:
		if not words.has(b2):
			missing.append(b2)
	for t: String in need.keys() + ["short", "stock"]:
		if not words.has("did_" + t):
			missing.append("did_" + t)
	_ok("DATA", "every word the code asks for is there", missing.is_empty(), str(missing))

	var deaf := func(h: Dictionary, tr: Array, chance: Callable) -> Array[String]:
		h["since"] = 0
		return ValleyHands.live_day(h, tr, chance)
	_ok("PLANTED", "a hand who never asks for his wage is caught", not unpaid_faults(deaf).is_empty())
	var endless := func(_t: Array, _h: Dictionary) -> float: return 0.4
	_ok("PLANTED", "a thief without end, honest or not, is caught", kept_back("hand_wat", 50, endless) > most)
	((parsed["hands"]["list"] as Array)[0] as Dictionary)["hurt"] = 1.5
	_ok("PLANTED", "half a day of a wound in a save is refused", ValleyLandSave.validate_slot(parsed) != "")
