extends SceneTree
## Cloud SK magic, what a spell leaves in the country (game/magic/spell_traces.gd): the rules, without a world.
##   ST1  the burnt shapes: whole numbers in, the same columns out; a fan and a line lie ahead of him, none behind
##   ST2  it greens from the edge inward and is gone on its last day (planted: a patch that never greens is seen)
##   ST3  the carpet's plants over burnt columns go, the others stay
##   ST4  a watch-fire lit after dark burns until morning, one lit by day some hours
##   ST5  what a save says is read back the same; rows that are not whole are left out
##   ST6  every kind has its words in both themes, a claim at each level, and somebody who tells of it
## Run: godot --headless --path game --script res://tests/sk/test_sk_traces.gd

var checks := 0
var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	fails += 0 if ok else 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _left(cols: Dictionary, days: float) -> int:
	return cols.values().filter(func(d: float) -> bool: return SpellTraces.still_black(d, days)).size()


func _run() -> void:
	var shapes: Dictionary = SpellTraces.rules("scorch")["shapes"]
	var ok := shapes.size() == 4
	var said := []
	for form: String in shapes:
		var r := {"x_cm": 1234, "z_cm": -5678, "yaw_mrad": 0}
		var a := SpellTraces.columns(r, shapes[form])
		var behind := a.keys().filter(func(c: Vector2i) -> bool: return (float(c.y) + 0.5) * 0.25 < -56.78 - 0.3).size()
		ok = ok and a.size() > 12 and a == SpellTraces.columns(r, shapes[form]) and (behind == 0) == (form in ["cone", "wave"])
		said.append("%s %d, behind %d" % [form, a.size(), behind])
	_gate("ST1", ok, "the shapes of burnt ground", str(said))

	var cols := SpellTraces.columns({"x_cm": 0, "z_cm": 0}, shapes["bolt"])
	var days := SpellTraces.num("scorch", "days", 0.0)
	var over: Array[int] = []
	for i in 5:
		over.append(_left(cols, days * float(i) / 4.0))
	var falls: bool = over[0] == cols.size() and over[4] <= 1 and range(4).all(func(i: int) -> bool: return over[i + 1] <= over[i]) and over[2] < over[0]
	var rule: Dictionary = SpellTraces.rules("scorch")
	rule["days"] = 9999.0                                   # planted: it never greens
	var planted := _left(cols, days)
	rule["days"] = days
	_gate("ST2", falls and planted > over[4], "it greens from the edge inward", "columns %s, planted %d" % [over, planted])

	var buf := PackedFloat32Array()
	for x: float in [0.1, 5.1]:
		buf.append_array(PackedFloat32Array([1, 0, 0, x, 0, 1, 0, 0, 0, 0, 1, 0.1, 0, 0, 0, 0]))
	var kept := GroundCarpet.thin(buf, GroundCarpet.STRIDE, cols)
	_gate("ST3", kept.size() == GroundCarpet.STRIDE and is_equal_approx(kept[3], 5.1), "the plant over the burnt ground goes, its neighbour stays", str(kept.size()))

	var day := SpellTraces.MINUTES_PER_DAY
	var evening := SpellTraces.burns_until(3 * day + 21 * 60)
	var small := SpellTraces.burns_until(3 * day + 2 * 60)
	var noon := SpellTraces.burns_until(3 * day + 12 * 60)
	var late := SpellTraces.burns_until(3 * day + 5 * 60 + 30)
	_gate("ST4", evening == 4 * day + 360 and small == 3 * day + 360 and noon == 3 * day + 15 * 60 and late > 3 * day + 360, "until morning, or some hours by day", str([evening, small, noon, late]))

	var rows := [{"kind": "scorch", "slot": 0, "tick": 5, "since": 4, "x_cm": 1, "z_cm": 2, "form": "bolt", "yaw_mrad": 3}, {"kind": "ford", "slot": 1, "tick": 5, "since": 5, "x_cm": 1, "z_cm": 2, "casts": 2},
		{"kind": "beacon", "slot": 0, "tick": 5, "since": 5, "x_cm": 1, "z_cm": 2, "y_cm": 9, "place": "p", "until": 99, "nights": 1}]
	var back := SpellTraces.read(JSON.parse_string(JSON.stringify(rows)))
	var bad := SpellTraces.read([{"kind": "scorch", "slot": 0, "tick": 5, "x_cm": 1, "z_cm": 2}, {"kind": "flood"}, 7, {"kind": "ford", "slot": 0, "casts": 1}])
	var br := ValleyM9SpellBridge.new()
	var without: Dictionary = br.export_state_dict()
	br.world_traces = rows.duplicate(true)
	var state: Dictionary = JSON.parse_string(JSON.stringify(br.export_state_dict()))
	br.world_traces = []
	var took: Dictionary = br.import_state_dict(state)
	var held := br.world_traces.duplicate(true)
	br.import_state_dict(without)
	_gate("ST5", back == rows and bad.is_empty() and bool(took["ok"]) and held == rows and not without.has("traces") and br.world_traces.is_empty(),
		"the save keeps them, an older one has none", "read %d, bad %d, bridge %s" % [back.size(), bad.size(), held.size()])

	var d: Dictionary = RumourMill.load_data()
	var lacks := []
	for kind: String in ["scorch", "ford", "beacon"]:
		var c: Dictionary = (d["claims"] as Dictionary).get("spell_" + kind, {})
		for l: String in ["1", "2", "3"]:
			if String(c.get(l, "")) == "" or String((c.get("truth", {}) as Dictionary).get(l, "")) == "":
				lacks.append(kind + l)
		if not (d["tellers"] as Dictionary).values().any(func(t: Variant) -> bool: return t is Dictionary and float((t.get("topics", {}) as Dictionary).get("spell_" + kind, 0.0)) > 0.0):
			lacks.append(kind + " teller")
		for th: String in ["fantasy", "prehistoric"]:
			var w: Dictionary = (DataRoot.load_json("themes/%s/magic/walked.json" % th) as Dictionary).get("traces", {})
			for id: String in ["name_" + kind, "said", "burning", "lit", "rained", "fire"]:
				if String(w.get(id, "")) == "":
					lacks.append(th + "." + id)
	_gate("ST6", lacks.is_empty(), "words, claims and tellers", str(lacks))
	print("sk_traces: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 or checks < 6 else 0)
