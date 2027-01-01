extends SceneTree
## Cloud WE: who runs from a beast of the wild (BeastFear, docs/cloud/we/fear.md), the rules without a world, in a second.
##   BF1  bears arms: stands; a child: goes with its elder; everybody else runs. Planted: a list without the watch has the watch run
##   BF2  which way along his road leads from it
##   BF3  the numbers: startled before he runs, heard nearer than seen, over farther than seen (or he would turn back into it)
##   BF4  every kind of the road, at seven hours, either way: when it stops running it goes on from where it stands, to the metre, and the next
##        hour it is where its pace takes it. BF4p planted: without the lost minutes it is somewhere else
##   BF5  a second flight on top of the first
## godot --headless --path game --script res://tests/we/test_we_beast_fear.gd

const LEN := 2400.0
var checks := 0
var fails := 0


func _initialize() -> void:
	var B := BeastFear
	_gate("BF1", B.answer("guard") == B.STAND and B.answer("hunter") == B.STAND and B.answer("merchant") == B.RUN and B.answer("priest") == B.RUN and B.answer("guard", "child") == B.WITH, "who stands, who runs, who goes with his own")
	var was: Variant = B.doc()["stand"]
	B.doc()["stand"] = []
	_gate("BF1p", B.answer("guard") == B.RUN, "planted: a list without the watch")
	B.doc()["stand"] = was
	_gate("BF2", B.away(Vector3.ZERO, Vector3(0, 0, 1), Vector3(1, 0, 9)) == -1.0 and B.away(Vector3.ZERO, Vector3(0, 0, 1), Vector3(1, 0, -9)) == 1.0, "back when it is before him, on when it is behind")
	_gate("BF3", B.num("startled_s") > 0.3 and B.num("heard_m") < B.num("seen_m") and B.num("clear_m") > B.num("seen_m") + 10.0 and B.num("run_mps") > 2.6 and B.num("lamp_m") < B.num("clear_m"), "the numbers fit together")
	_way()
	print("BEAST FEAR: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	fails += 0 if ok else 1
	print("%s %s %s  [%s]" % ["PASS" if ok else "FAIL", id, what, str(detail).left(900)])


func _find(sd: int, T: float, sid: String, fled: Dictionary) -> Dictionary:
	for q: Dictionary in _all(sd, T, fled):
		if String(q["sid"]) == sid:
			return q
	return {}


func _all(sd: int, T: float, fled := {}) -> Array:
	var road := {"id": "t", "klass": "arterial", "key": RoadParties.road_key("t"), "len": LEN, "s0": 0.0, "s1": LEN, "tags": ["*"], "inner_words": "A", "outer": [{"tag": "*", "words": "B", "dist_m": LEN}]}
	return RoadParties.parties_on(RoadLifeMix.doc(), road, {"seed": sd, "T": T, "knob": 1.0, "facts": {"war": 0.0, "armies_near": 0.0, "storm": 0.0, "season_summer": 1.0}, "market_every": 7, "market_offset": 6,
		"danger": [], "pauses": [], "rain_now": false, "halts": {}, "fled": fled, "chronicle": []})


func _way() -> void:
	var n := 0
	var ends := 0
	var bad: Array = []
	var twice: Array = []
	var off := 0
	var kinds := {}
	for h: float in [6.0, 9.0, 12.0, 15.0, 17.5, 20.5, 23.0]:
		for sd in 10:
			var T := 3.0 * 1440.0 + h * 60.0
			for p: Dictionary in _all(sd, T):
				for on: float in [1.0, -1.0]:
					var fd := {"road": "t", "t": T, "s": p["s"], "heading": float(p["heading"]) * on, "mps": 3.8, "beast": "wolf", "lost": 0.0}
					var one := _flight(sd, String(p["sid"]), fd, 14.0)
					if one.is_empty():
						ends += 1                          # at the end of its road by then, by foot or by fright
						continue
					n += 1
					kinds[p["kind"]] = true
					var then := _find(sd, T + 14.0, String(p["sid"]), {p["sid"]: fd})
					if then.is_empty() or absf(float(then["s"]) - float(one["ran"])) > 1.0 or String(then["state"]) == "flee":
						bad.append([p["kind"], h, on, one["ran"], then.get("s"), then.get("state")])
						continue
					var as_was := _find(sd, T + 14.0, String(p["sid"]), {p["sid"]: fd.merged({"lost": 0.0}, true)})
					off += int(as_was.is_empty() or absf(float(as_was["s"]) - float(one["ran"])) > 5.0)
					var f2 := {"road": "t", "t": T + 20.0, "s": _find(sd, T + 20.0, String(p["sid"]), {p["sid"]: fd}).get("s", -1.0), "heading": float(p["heading"]) * -on, "mps": 3.8, "beast": "wolf", "lost": fd["lost"]}
					if float(f2["s"]) < 0.0:
						continue
					var two := _flight(sd, String(p["sid"]), f2, 9.0)
					if two.is_empty():
						continue
					var q := _find(sd, T + 29.0, String(p["sid"]), {p["sid"]: f2})
					if q.is_empty() or absf(float(q["s"]) - float(two["ran"])) > 1.0:
						twice.append([p["kind"], h, on, two["ran"], q.get("s")])
	_gate("BF4", n > 200 and kinds.size() >= 9 and bad.is_empty(), "it goes on from where it stands", "%d flights of %d kinds, %d ended with the road; wrong %d: %s" % [n, kinds.size(), ends, bad.size(), bad.slice(0, 5)])
	_gate("BF4p", off > n / 2, "planted: without the lost minutes it stands somewhere else", "%d of %d" % [off, n])
	_gate("BF5", twice.is_empty(), "and so after a second one", twice.slice(0, 5))


## Runs the flight `fd` to its end after `mins` (its record gets turn and lost, as RoadLife gives them): {ran}, {} when the road was done.
func _flight(sd: int, sid: String, fd: Dictionary, mins: float) -> Dictionary:
	var T := float(fd["t"]) + mins
	var running := _find(sd, T, sid, {sid: fd})
	if running.is_empty():
		return {}
	var ran := float(running["s"])
	fd["turn"] = T
	var q := _find(sd, T, sid, {sid: fd})
	if q.is_empty():
		return {}
	fd["lost"] = float(fd["lost"]) + RoadParties.lost_min(q, ran)
	return {"ran": ran}
