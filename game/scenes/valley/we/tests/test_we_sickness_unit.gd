extends SceneTree
## Cloud WE, sickness, the fast part (docs/cloud/we/sickness.md; no valley). Each check has a planted fault beside it
## that it must catch, marked (fault).
##   SU1  the day's sick: a few, the same for the same day, others as they recover, everybody in turn, never the spared
##   SU2  a plague fills lane N's outbreak only while it is on: dearer draughts, the small fever waits, nothing of it saved
##   SU3  the winter fever: chilled, told, hours later sick; warm clothes keep it off; by a fire it goes
##   SU4  it is saved: the hours count on after a load, and an old save without them opens
##   SU5  whoever is sick still does his trade for a part of the day; the idle sit out at noon and are in before and after
##   SU6  in a plague the market thins and stays open
##   SU7  every line fits a caption beside the longest name; eight and more to a sick man; the healer by trade, not by name
##   SU8  a sick body: stooped at all times, a cough every few seconds
##   SU9  the way to the healer in words
##   godot --headless --path game --script res://scenes/valley/we/tests/test_we_sickness_unit.gd

const SEED := 4242

var checks := 0
var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	fails += 0 if ok else 1
	print("%s %s %s  [%s]" % ["PASS" if ok else "FAIL", id, what, str(detail)])


func _run() -> void:
	_beds()
	_outbreak()
	_chill()
	_days()
	_words()
	_body()
	print("WE SICKNESS UNIT: %d/%d passed" % [checks - fails, checks])
	quit(mini(fails, 1))


# ------------------------------------------------------------------ SU1

func _judge_beds(keys: Array, most: int) -> Array:
	var bad: Array = []
	var ever := {}
	var changes := 0
	var was := {}
	for day in range(1000, 1060):
		var now := ValleySickness.sick_today(SEED, 7, day, keys, most)
		if now.is_empty() or now.size() > most:
			bad.append("day %d: %d sick" % [day, now.size()])
		if now != ValleySickness.sick_today(SEED, 7, day, keys, most):
			bad.append("day %d differs from itself" % day)
		for k: String in now:
			ever[k] = true
			if int(now[k]) <= day or int(now[k]) > day + 4:
				bad.append("%s well on %d, asked on %d" % [k, now[k], day])
			if was.has(k) and int(was[k]) != int(now[k]):
				bad.append("%s falls sick again the day he is well" % k)
		changes += int(not was.is_empty() and was.keys() != now.keys())
		was = now
	if ever.size() < keys.size():
		bad.append("only %d of %d ever" % [ever.size(), keys.size()])
	if changes < 20:
		bad.append("%d changes in 60 days" % changes)
	return bad


func _beds() -> void:
	var t := ResidentScheduleTable.new(SEED, true)
	var keys: Array = []
	for p: Dictionary in t.people:
		if ValleySickness.may_be_sick(String(p["key"]), String(p["role"]), "adult"):
			keys.append(String(p["key"]))
	var bad := _judge_beds(keys, 3)
	_ok("SU1", bad.is_empty() and keys.size() >= 8, "%d may fall sick, at most 3 at once, in turn" % keys.size(), bad if not bad.is_empty() else ValleySickness.sick_today(SEED, 7, 1000, keys, 3))
	_ok("SU1", not keys.has("edyth_barrow") and not keys.has("torwald_reed") and keys.has("orin_forge"), "never the healer nor the watch", keys)
	ValleySickness.planted = "all"
	_ok("SU1", not _judge_beds(keys, 3).is_empty(), "(fault) everybody sick at once is caught")
	ValleySickness.planted = ""
	_ok("SU1", ValleySickness.sick_today(SEED, 7, 1000, [], 3).is_empty() and ValleySickness.sick_today(SEED, 7, 1000, ["a", "b"], 3).size() == 1, "a handful of people is not emptied")


# ------------------------------------------------------------------ SU2

func _outbreak() -> void:
	var keys := ["a", "b", "c", "d"]
	var ob := NeedsOutbreak.new()
	ob.plan(11, 100)
	var fresh := ob.to_dict()
	ob.going_round = {"b": 105, "c": 103}
	_ok("SU2", ob.is_active() and ob.is_sick("b") and not ob.is_sick("a") and ob.sick_keys() == ["b", "c"] and ob.to_dict() == fresh, "the plague's sick are the healer's business and not in the save")
	var ev := ob.advance(130, keys, 11)
	_ok("SU2", ev.is_empty() and ob.phase == "waiting" and ob.start_day == 131, "the small fever waits for it to end", [ev, ob.start_day])
	ob.going_round = {}
	_ok("SU2", not ob.is_active() and ob.sick_keys().is_empty() and ob.advance(131, keys, 11) == ["started"], "and comes after")
	_ok("SU2", TownPressure.from_settlement({"plague": true}, false)["reasons"] == ["plague"] and TownPressure.from_settlement({}, false)["reasons"] == [], "the town feels it")


# ------------------------------------------------------------------ SU3, SU4

## Hours in the open at `chill`, one at a time: {told, fever} the hour of each, -1: never.
func _out(sim: FullNeedsDiseaseSim, chill: float, hours: int, plain := false) -> Dictionary:
	var out := {"told": -1, "fever": -1}
	var heard: Array = [0]
	sim.warning_emitted.connect(func(_s: int, kind: StringName, _t: String) -> void: heard[0] += int(kind == &"chill"))
	for h in hours:
		var env := {"wet_cold_dt_sec": 0.0, "tick": 5000 + h * 60}
		if not plain:
			env["chill"] = chill
		sim.tick_hours(0, 1.0, env)
		if out["told"] < 0 and heard[0] > 0:
			out["told"] = h
		if out["fever"] < 0 and (sim.state_of(0)["diseases"] as Dictionary).has("chill_fever"):
			out["fever"] = h
	return out


func _sim(seed_v: int) -> FullNeedsDiseaseSim:
	var sim := FullNeedsDiseaseSim.new(FullNeedsDiseaseSim.MODE_FULL, seed_v)
	sim.register_slot(0)
	return sim


static func _sudden(r: Dictionary) -> bool:
	return int(r["fever"]) >= 0 and (int(r["told"]) < 0 or int(r["fever"]) - int(r["told"]) < 3)


func _chill() -> void:
	var thin := NeedsSim.chill_level(100.0, 5.0, 0.0, 0.15)
	var warm := NeedsSim.chill_level(100.0, 5.0, 0.0, 0.5)
	var snow := NeedsSim.chill_level(30.0, -2.0, 0.0, 0.15)
	var fur := NeedsSim.chill_level(30.0, -2.0, 0.0, 0.5)
	_ok("SU3", thin >= FullNeedsDiseaseSim.CHILL_FROM and warm < FullNeedsDiseaseSim.CHILL_FROM and snow >= FullNeedsDiseaseSim.CHILL_FROM and fur < FullNeedsDiseaseSim.CHILL_FROM,
		"rain at 5 C and snow at -2 C go through thin clothes, not through warm ones", [thin, warm, snow, fur])
	_ok("SU3", NeedsSim.chill_level(0.0, 12.0, 0.0, 0.15) < 10.0 and NeedsSim.chill_level(100.0, 24.0, 0.0, 0.0) == 0.0, "a mild dry day and summer rain chill nobody")
	var fell := 0
	var sudden := 0
	for sd in 12:
		var r := _out(_sim(sd + 1), thin, 48)
		fell += int(int(r["fever"]) >= 0)
		sudden += int(_sudden(r))
	_ok("SU3", fell >= 6 and sudden == 0, "two days out in it bring the fever to most, to nobody before he was told hours ago", "%d of 12, %d sudden" % [fell, sudden])
	var dry := _out(_sim(3), warm, 200)
	_ok("SU3", int(dry["told"]) < 0 and int(dry["fever"]) < 0, "in warm clothes nothing comes of it", dry)
	var old := FullNeedsDiseaseSim.new(FullNeedsDiseaseSim.MODE_FULL, 3)
	old.register_slot(0)
	old.needs_sim.chill(0, 70.0)
	(old.needs_sim.ensure_slot(0) as Dictionary)["wetness"] = 80.0
	var hit := false
	for sd in 12:
		old.world_seed = sd + 1
		hit = hit or _sudden(_out(old, 0.0, 12, true))
	_ok("SU3", hit, "(fault) the old rule, sick without a word, is caught")
	var sim := _sim(5)
	_out(sim, thin, 3)
	var h3 := float(sim.state_of(0)["chill_h"])
	var snap := sim.to_dict(0)
	var back := _sim(5)
	var lr := back.from_dict(0, snap)
	_ok("SU4", h3 == 3.0 and bool(lr["ok"]) and float(back.state_of(0)["chill_h"]) == 3.0 and bool((back.state_of(0)["warning_flags"] as Dictionary).get("chilled", false)),
		"three hours of it are saved, and that he was told", lr)
	snap.erase("chill_h")
	var bare := _sim(5)
	_ok("SU4", bool(bare.from_dict(0, snap)["ok"]) and float(bare.state_of(0)["chill_h"]) == 0.0 and not _sim(6).to_dict(0).has("chill_h"), "an old save opens; a warm man's save has no such field")
	_out(sim, 0.0, 2)
	_ok("SU3", float(sim.state_of(0)["chill_h"]) == 0.0, "dry and warm it is gone in two hours")


# ------------------------------------------------------------------ SU5, SU6

const POSTS := ["smith_hammering", "innkeeper_tending", "stall_front", "watch_patrol", "drilling_recruits", "tallying"]


## Minutes of `act` for `key` over an ordinary day.
func _minutes(t: ResidentScheduleTable, key: String, acts: Array, from := 0, to := 1440) -> int:
	var n := 0
	for p: Dictionary in t.people:
		if String(p["key"]) == key:
			for m in range(from, to, 5):
				n += 5 * int(String(t.at_person(p, m)["activity"]) in acts)
	return n


func _judge_posts(t: ResidentScheduleTable) -> Array:
	var bad: Array = []
	for p: Dictionary in t.people:
		var key := String(p["key"])
		t.sick = {}
		var hale := _minutes(t, key, POSTS)
		t.sick = {key: 1}
		if hale > 60 and _minutes(t, key, POSTS) < 60:
			bad.append("%s: %d min at the post, %d when sick" % [key, hale, _minutes(t, key, POSTS)])
	t.sick = {}
	return bad


func _days() -> void:
	var t := ResidentScheduleTable.new(SEED, true)
	var market0 := 0
	for k: String in ["maelis_coin", "vela_loom", "dain_copper", "tessa_road"]:
		market0 += _minutes(t, k, ["stall_front"])
	var calm := _keepers(t)
	t.town_reasons = ["plague"]
	var bad := _judge_posts(t)
	_ok("SU5", bad.is_empty(), "nobody is kept from the trade all day by a sickness", bad)
	var keep: Array = t._town_rules
	t._town_rules = keep.duplicate(true)
	for r: Dictionary in t._town_rules:
		if String(r["reason"]) == "sick":
			r["from"] = "00:00"
			r["to"] = "23:59"
	_ok("SU5", not _judge_posts(t).is_empty(), "(fault) a keeper kept in bed all day is caught", _judge_posts(t))
	t._town_rules = keep
	t.sick = {"wendel_marsh": 1}
	_ok("SU5", _minutes(t, "wendel_marsh", ["seated_home_door"], 11 * 60, 15 * 60) >= 200 and _minutes(t, "wendel_marsh", ["farmer_rows", "seated_drinking"]) == 0,
		"the farmer sits by his door at noon, not in the rows")
	t.sky_turned(["weather_wet"], 0, true)
	_ok("SU5", _minutes(t, "wendel_marsh", ["seated_home_door", "sheltering"]) == 0, "and in the rain he stays in")
	t.sky_turned([], 0, true)
	t.sick = {}
	var market1 := 0
	t.sick = {"vela_loom": 1, "tessa_road": 1, "orin_forge": 1}
	var ill := _keepers(t)
	t.sick = {}
	var shut: Array = range(calm.size()).filter(func(i: int) -> bool: return int(calm[i]) > 0 and int(ill[i]) == 0)
	for k: String in ["maelis_coin", "vela_loom", "dain_copper", "tessa_road"]:
		market1 += _minutes(t, k, ["stall_front"])
	_ok("SU6", market1 < market0 - 300 and shut.is_empty(), "two stalls shut at noon, never all of them, with two keepers sick on top", "%d min of trade, %d in the plague; nobody at %s" % [market0, market1, shut])
	t.sick = {"vela_loom": 1, "maelis_coin": 1}
	var none := _keepers(t)
	_ok("SU6", range(calm.size()).any(func(i: int) -> bool: return int(calm[i]) > 0 and int(none[i]) == 0), "(fault) with the spared keeper sick too the market would shut: caught")
	t.sick = {}


## How many keepers stand at the market, every ten minutes of the trading day.
func _keepers(t: ResidentScheduleTable) -> Array:
	var out: Array = []
	for m in range(9 * 60, 17 * 60 + 30, 10):
		var n := 0
		for p: Dictionary in t.people:
			n += int(String(t.at_person(p, m)["activity"]) == "stall_front")
		out.append(n)
	return out


# ------------------------------------------------------------------ SU7

static func _bad_lines(d: Dictionary, names: Array) -> Array:
	var bad: Array = []
	var ways: Array = d["ways"]
	for k: String in ["cough", "back", "kind", "kind_plain", "child"]:
		for l: String in d[k]:
			for nm: String in names:
				if l.contains(nm):
					bad.append(l)
			if "Marta Quillfeather: ".length() + l.length() > 48 + (8 if l.contains("{where}") else 0):      # a long way ("north-east") is left out beside a long name
				bad.append(l)
	if (d["back"] as Array).size() < 9 or not (d["back"] as Array).has("Stay back!") or ways.size() != 8:
		bad.append("too few")
	return bad


func _words() -> void:
	var d := ValleySickness.doc()
	var names := ["Edyth", "Barrow", "Matron"]
	_ok("SU7", _bad_lines(d, names).is_empty(), "the lines fit and name nobody", _bad_lines(d, names))
	var worse := d.duplicate(true)
	(worse["kind"] as Array).append("Go and see Matron Edyth.")
	(worse["back"] as Array).append("Kindly remove yourself to a decent distance from me.")
	_ok("SU7", _bad_lines(worse, names).size() >= 2, "(fault) a named healer and a line too long are caught", _bad_lines(worse, names))


# ------------------------------------------------------------------ SU8, SU9

static func _judge_ill(k: float) -> Array:
	var bad: Array = []
	var least := INF
	var coughs := 0
	for i in 300:
		var p := ResidentPoses.ill({}, i * 0.05, true, k)
		least = minf(least, rad_to_deg((p.get(&"torso", Vector3.ZERO) as Vector3).x))
		coughs += int(p.has(&"upper_arm_r"))
	if least < 8.0:
		bad.append("upright (%.1f degrees)" % least)
	if coughs < 30 or coughs > 150:
		bad.append("%d of 300 poses coughing" % coughs)
	return bad


func _body() -> void:
	_ok("SU8", _judge_ill(1.0).is_empty(), "stooped, and coughing a quarter of the time", _judge_ill(1.0))
	_ok("SU8", not _judge_ill(0.0).is_empty(), "(fault) a hale body is caught")
	_ok("SU8", not ResidentPoses.ill({}, 0.9, false).has(&"upper_arm_r"), "a hand that holds a hammer keeps it")
	_ok("SU9", ValleySickness.way(Vector3.ZERO, Vector3(0, 0, -5)) == "north" and ValleySickness.way(Vector3.ZERO, Vector3(5, 0, 5)) == "south-east" and ValleySickness.way(Vector3.ZERO, Vector3(-5, 0, 0.2)) == "west", "north is up the map")
