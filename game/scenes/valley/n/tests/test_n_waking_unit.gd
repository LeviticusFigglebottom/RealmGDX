extends SceneTree
## Lane N waking, the rules (docs/cloud/n/reach/waking.md; ValleyWaking, ValleyWakingSave, data/ai/night_waking.json).
##   WU01 RATE     400 nights on each of ten worlds with a party always near: about one in ten breaks
##   WU02 FIRST    the first night never does, on 500 worlds
##   WU03 ROW      never two in a row
##   WU04 NOBODY   nobody near: no night breaks
##   WU05 ROAD     on the road's own model (RoadParties, a camp 20 m from an arterial road): who wakes him is on the road,
##                 in hearing, at that very minute; about one in ten of the nights somebody is
##   WU06 SEEDED   the same world, slot and night give the same; another slot has its own nights
##   WU07 HOURS    he has slept a while before it and a part of the night is left after it, in the dark
##   WU08 HIDE     the hiding chance answers distance, light, hound, horse, weather and skill, within bounds
##   WU09 MEND     sleep mends by the hours: two halves are the whole, a part is a part
##   WU10 SAVE     the record survives JSON; thirteen broken ones are refused
##   WU11 WORDS    every party of the road has its words and its chance; no long dash
##   PLANTED       the faults (first, row, stranger, mend) each turn their own check red
## Exit code = failures. Run: godot --headless --path game --script res://scenes/valley/n/tests/test_n_waking_unit.gd

const W := preload("res://scenes/valley/n/valley_waking.gd")
const DUSK := 20 * 60
const NIGHT := 11 * 60
const SOMEBODY := [{"src": "road", "sid": "7", "kind": "carter", "grp": "cart", "dist": 12.0}]

var _passed := 0
var _failed := 0


func _initialize() -> void:
	_run()
	print("test_n_waking_unit: %d passed, %d failed" % [_passed, _failed])
	quit(_failed)


func _ok(gate: String, label: String, cond: bool, detail: String = "") -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
	print("  [%s] %s :: %s%s" % ["PASS" if cond else "FAIL", gate, label, (" -- " + detail) if detail != "" else ""])


## `n` nights from the journey's first, slept from 20:00 to 07:00: the plans, {} for a whole night.
func _nights(seed_v: int, slot: int, n: int, near: Callable) -> Array:
	var rec := {"first": 100, "last": -1}
	var out: Array = []
	for i in n:
		var now := (100 + i) * 1440 + DUSK
		var p: Dictionary = W.plan(seed_v, slot, now, now + NIGHT, rec, near)
		if not p.is_empty():
			rec["last"] = W.night_of(now)
		out.append(p)
	return out


static func _broken(ns: Array) -> int:
	return ns.filter(func(p: Dictionary) -> bool: return not p.is_empty()).size()


func _rates() -> Array:
	var each: Array = []
	for sd in 10:
		each.append(_broken(_nights(1000 + sd * 77, 0, 400, func(_m: int) -> Array: return SOMEBODY)) / 400.0)
	return each


func _firsts() -> int:
	var n := 0
	for sd in 500:
		n += _broken(_nights(sd, 0, 1, func(_m: int) -> Array: return SOMEBODY))
	return n


func _rows() -> int:
	var n := 0
	for sd in 10:
		var ns := _nights(1000 + sd * 77, 0, 400, func(_m: int) -> Array: return SOMEBODY)
		for i in range(1, ns.size()):
			n += int(not (ns[i] as Dictionary).is_empty() and not (ns[i - 1] as Dictionary).is_empty())
	return n


func _strangers() -> int:
	return _broken(_nights(1000, 0, 2000, func(_m: int) -> Array: return []))


## The road's people as RoadLife asks them, 20 m from the middle of a 400 m arterial road.
static func _on_road(seed_v: int, m: int) -> Array:
	var road := {"id": "t", "key": RoadParties.road_key("t"), "klass": "arterial", "len": 400.0, "s0": 30.0, "s1": 392.0, "tags": ["settlement", "mill", "hamlet", "waypost"],
		"inner_words": "here", "outer": [{"tag": "settlement", "words": "there", "dist_m": 5000.0}, {"tag": "waypost", "words": "the post", "dist_m": 600.0}]}
	var out: Array = []
	for p: Dictionary in RoadParties.parties_on(RoadLifeMix.doc(), road, {"seed": seed_v, "T": float(m), "knob": 1.0, "facts": {}, "market_every": 7, "market_offset": 6}):
		var d := Vector2(float(p["s"]) - 200.0, 20.0).length()
		if d <= W.num("hear_m"):
			out.append({"src": "road", "sid": String(p["sid"]), "kind": String(p["kind"]), "grp": "cart", "dist": d})
	return out


func _run() -> void:
	var rates := _rates()
	var mean := 0.0
	for r: float in rates:
		mean += r / rates.size()
	_ok("WU01", "about one night in ten breaks with somebody near", mean > 0.08 and mean < 0.12 and rates.min() > 0.05 and rates.max() < 0.15, "mean %.3f, worlds %s" % [mean, str(rates)])
	_ok("WU02", "never the first night, on 500 worlds", _firsts() == 0)
	_ok("WU03", "never two in a row, in 4000 nights", _rows() == 0)
	_ok("WU04", "nobody near, no waking, in 2000 nights", _strangers() == 0)

	var had := 0
	var broke := 0
	var wrong := 0
	for sd in 2:
		var near := func(m: int) -> Array: return _on_road(500 + sd, m)
		var ns := _nights(500 + sd, 0, 400, near)
		for i in ns.size():
			var now := (100 + i) * 1440 + DUSK
			var somebody := false
			for m: int in W.minutes_to_try(500 + sd, 0, now, now + NIGHT):
				if not (near.call(m) as Array).is_empty():
					somebody = true
					break
			had += int(somebody)
			var p: Dictionary = ns[i]
			if p.is_empty():
				continue
			broke += 1
			if not (near.call(int(p["minute"])) as Array).any(func(q: Dictionary) -> bool: return String(q["sid"]) == String(p["sid"])):
				wrong += 1
	_ok("WU05", "on the road's own model whoever wakes him is there at that minute", broke > 0 and wrong == 0, "800 nights: somebody in hearing on %d, broken %d (%.3f of them)" % [had, broke, float(broke) / maxf(1.0, had)])
	_ok("WU05", "about one in ten of the nights that somebody is", float(broke) / maxf(1.0, had) > 0.06 and float(broke) / maxf(1.0, had) < 0.14)

	var a := JSON.stringify(_nights(5, 0, 300, func(_m: int) -> Array: return SOMEBODY))
	_ok("WU06", "the same world and slot, the same nights", a == JSON.stringify(_nights(5, 0, 300, func(_m: int) -> Array: return SOMEBODY)))
	_ok("WU06", "another slot, other nights; another world, other nights", a != JSON.stringify(_nights(5, 1, 300, func(_m: int) -> Array: return SOMEBODY)) and a != JSON.stringify(_nights(6, 0, 300, func(_m: int) -> Array: return SOMEBODY)))

	var bad := 0
	var hours: Dictionary = {}
	for sd in 40:
		for start: int in [18 * 60, DUSK, 23 * 60 + 50, 1440 + 60]:
			var now := 200 * 1440 + start
			var target := 201 * 1440 + 7 * 60
			for m: int in W.minutes_to_try(sd, 0, now, target):
				var h := posmod(m, 1440) / 60.0
				hours[int(h)] = true
				bad += int(m < now + 45 or m > target - 45 or (h > 5.5 and h < 20.5))
	_ok("WU07", "some sleep before, some night after, in the dark", bad == 0 and hours.size() >= 8, str(hours.keys()))
	_ok("WU07", "an hour waited is never broken", W.plan(1, 0, 300 * 1440 + 1380, 300 * 1440 + 1440, {"first": 0, "last": -1}, func(_m: int) -> Array: return SOMEBODY).is_empty() and _short_waits() == 0)

	var base := {"grp": "watch", "dist": 10.0, "hour": 1.0}
	var c0 := W.hide_chance(base)
	var hide_ok := W.hide_chance(base.merged({"dist": 40.0}, true)) > c0 and W.hide_chance(base.merged({"hour": 5.2}, true)) < c0 and W.hide_chance(base.merged({"hound": true}, true)) < c0 \
		and W.hide_chance(base.merged({"horse": true}, true)) < c0 and W.hide_chance(base.merged({"weather": true}, true)) > c0 and W.hide_chance(base.merged({"awake": true}, true)) > c0 \
		and W.hide_chance(base.merged({"sneak": 0.2}, true)) > c0
	_ok("WU08", "the hiding chance answers what a man would think of", hide_ok, "base %.2f" % c0)
	_ok("WU08", "never sure, never hopeless", W.hide_chance({"grp": "rider", "dist": 200.0, "hour": 1.0, "sneak": 5.0}) <= 0.95 and W.hide_chance({"grp": "band", "dist": 0.0, "hour": 5.2, "hound": true, "horse": true, "sneak": -3.0}) >= 0.1)

	_ok("WU09", "a part of the night mends its part", _mends(), "%.1f" % W.mended(20.0, 100.0, 80.0, 330, 660))

	_save()

	var missing: Array = []
	var words: Dictionary = W.doc()["words"]
	var kinds: Array = (RoadLifeMix.doc()["kinds"] as Dictionary).keys() + ["caravan", "army"]
	for k: Variant in kinds:
		var g := String((W.doc()["groups"] as Dictionary).get(String(k), ""))
		if not (g in ValleyWakingSave.GROUPS):
			missing.append(k)
	for g: String in ValleyWakingSave.GROUPS:
		for t: String in ["title", "body", "talk_hint"]:
			if not (words[t] as Dictionary).has(g):
				missing.append("%s.%s" % [t, g])
		if not ((W.doc()["hide"] as Dictionary)["base"] as Dictionary).has(g):
			missing.append("hide." + g)
	_ok("WU11", "everybody on the road has words and a chance", missing.is_empty(), str(missing))
	_ok("WU11", "no long dash in the words", not JSON.stringify(words).contains("\u2014") and not JSON.stringify(words).contains("\u2013"))

	W.planted = "first"
	_ok("PLANTED", "first: the first night breaks too, WU02 is red", _firsts() > 0, str(_firsts()))
	W.planted = "row"
	_ok("PLANTED", "row: two in a row, WU03 is red", _rows() > 0, str(_rows()))
	W.planted = "stranger"
	_ok("PLANTED", "stranger: somebody out of nowhere, WU04 is red", _strangers() > 0, str(_strangers()))
	W.planted = "mend"
	_ok("PLANTED", "mend: a part mends the whole, WU09 is red", not _mends())
	W.planted = ""


func _short_waits() -> int:
	var n := 0
	for i in 400:
		var now := (300 + i) * 1440 + 1380
		n += int(not W.plan(9, 0, now, now + 60, {"first": 0, "last": -1}, func(_m: int) -> Array: return SOMEBODY).is_empty())
	return n


func _mends() -> bool:
	var half := W.mended(20.0, 100.0, 80.0, 330, 660)
	return is_equal_approx(half, 60.0) and is_equal_approx(W.mended(half, 100.0, 80.0, 330, 660), 100.0) and is_equal_approx(W.mended(half, 100.0, 80.0, 0, 660), half) \
		and is_equal_approx(W.mended(95.0, 100.0, 80.0, 330, 660), 100.0)


func _save() -> void:
	var o := {"stage": "woken", "mode": "sleep", "src": "road", "grp": "watch", "sid": "432345564227567617", "kind": "patrol", "name": "Aldous Ashby", "what": "the watch on patrol", "from": "here",
		"to": "there", "text": "", "found": 1, "hound": 1, "horse": 0, "dist": 30, "count": 3, "woke": 1038960, "wake": 1039320, "slept": 200, "total": 660, "miss": 4050, "miss_s": 0, "food": 0}
	var sv := ValleyWakingSave.make_slot({"first": 721, "last": 725, "over": o})
	var parsed: Dictionary = JSON.parse_string(JSON.stringify(sv))
	_ok("WU10", "the record survives JSON", ValleyWakingSave.validate(parsed) == "" and JSON.stringify(ValleyWakingSave.read_slot(parsed)) == JSON.stringify(sv), ValleyWakingSave.validate(parsed))
	_ok("WU10", "with nobody over him too; an empty slot writes nothing", ValleyWakingSave.validate(ValleyWakingSave.make_slot({"first": 3, "last": -1, "over": {}})) == "" and ValleyWakingSave.make_slot({}).is_empty())
	var ad := ValleyWakingSave.Adapter.new()
	_ok("WU10", "the road's day too; an old save has none, half a day is refused", bool(ad.load_shared_dict({"schema_version": 1, "road_day": 12.0})["ok"]) and ad.road_day == 12
		and bool(ad.load_shared_dict({"schema_version": 1})["ok"]) and ad.road_day == -1 and not bool(ad.load_shared_dict({"road_day": 1.5})["ok"]))
	var let_in: Array = []
	for f: Array in [["", "first", 1.5], ["", "last", -2], ["", "over", []], ["", "schema_version", 9], ["over", "stage", "dead"], ["over", "mode", 3], ["over", "src", "sky"], ["over", "grp", "x"],
			["over", "dist", -4], ["over", "sid", 7], ["over", "text", "x".repeat(700)], ["over", "slept", 700], ["over", "wake", 1038960]]:
		var d: Dictionary = parsed.duplicate(true)
		if String(f[0]) == "":
			d[f[1]] = f[2]
		else:
			(d["over"] as Dictionary)[f[1]] = f[2]
		if ValleyWakingSave.validate(d) == "":
			let_in.append(f)
	_ok("WU10", "thirteen broken records are refused", let_in.is_empty(), str(let_in).left(300))
