extends SceneTree
## Interior blueprints (docs/cloud/s/INTERIORS.md): the active theme's interiors/blueprints.json loads and passes every
## rule (I01-I12) of InteriorBlueprints.validate, the clear-floor shares agree with the Python lint's parity fixture,
## every blueprint realises at its smallest and largest size in every variant, change, mirror and turn with its props
## inside the walls, picks and room programmes are deterministic and cover every programme, and a planted fault for
## every rule is caught. Pure data (no voxels).
## godot --headless --path game --script res://world/interiors/tests/test_interior_blueprints.gd

const PARITY := "res://world/interiors/tests/fixtures/interior_parity.json"

var _pass := 0
var _fail := 0


func _ok(id: String, ok: bool, what: String, got: String = "") -> void:
	print("  [%s] [%s] %s%s" % ["PASS" if ok else "FAIL", id, what, (" -- " + got) if got != "" else ""])
	if ok:
		_pass += 1
	else:
		_fail += 1


func _initialize() -> void:
	call_deferred("_run")


func _rules(findings: Array) -> Dictionary:
	var out := {}
	for s: String in findings:
		out[s.substr(0, 3)] = int(out.get(s.substr(0, 3), 0)) + 1
	return out


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	print("=== INTERIOR BLUEPRINTS ===")
	var D := InteriorBlueprints.data(true)
	var doc: Dictionary = D.doc
	var props: Dictionary = D.props
	var bps: Array = doc.get("blueprints", [])
	var cov: Dictionary = doc.get("coverage", {})
	_ok("L0", not doc.is_empty() and not props.is_empty() and not (D.play as Dictionary).is_empty(),
			"blueprints, props and play bands load", "%d blueprints, %d props" % [bps.size(), props.size()])
	_ok("L1", bps.size() >= int(cov.get("blueprints_min", 40)) and bps.size() >= 40, "at least 40 blueprints", str(bps.size()))

	# ---- every rule on the shipped data
	var t1 := Time.get_ticks_msec()
	var res := InteriorBlueprints.lint()
	var findings: Array = res.findings
	_ok("V1", findings.is_empty(), "the shipped blueprints pass I01-I12",
			("%d findings, first: %s" % [findings.size(), str(findings.slice(0, 4))]) if not findings.is_empty() else "%d ms" % (Time.get_ticks_msec() - t1))

	# ---- parity with the Python lint
	var raw := FileAccess.get_file_as_string(PARITY)
	var par: Variant = JSON.parse_string(raw)
	var bad := 0
	var n := 0
	var first := ""
	if par is Dictionary:
		var want: Dictionary = (par as Dictionary).get("share", {})
		var got: Dictionary = res.share
		for bid: String in want:
			for label: String in want[bid]:
				n += 1
				var g: float = float((got.get(bid, {}) as Dictionary).get(label, -1.0))
				if absf(g - float(want[bid][label])) > 0.0015:
					bad += 1
					if first == "":
						first = "%s %s: gd %.4f py %.4f" % [bid, label, g, float(want[bid][label])]
		_ok("P1", bad == 0 and n > 0 and want.size() == got.size(), "clear-floor shares agree with the Python lint (parity fixture)",
				first if first != "" else "%d realisations of %d blueprints" % [n, want.size()])
	else:
		_ok("P1", false, "parity fixture readable", PARITY)

	# ---- realisation: every size, variant, change, mirror and turn
	var r_bad := 0
	var r_n := 0
	var r_first := ""
	for bp: Dictionary in bps:
		var sz: Dictionary = bp.size
		var sizes := [Vector2(float(sz.w[0]), float(sz.d[0])), Vector2(float(sz.w[1]), float(sz.d[1]))]
		var mods: Array = [["", ""]]
		for v: Dictionary in bp.variants:
			mods.append([String(v.id), ""])
		for c: String in (doc.vocab as Dictionary).changes:
			mods.append(["", c])
		for s: Vector2 in sizes:
			for m: Array in mods:
				for xf: Dictionary in [{}, {"mirror": true}, {"turn": 90}, {"turn": 180, "mirror": true}, {"turn": 270}]:
					r_n += 1
					var r := InteriorBlueprints.realize(bp, s, String(m[0]), String(m[1]), xf)
					var r2 := InteriorBlueprints.realize(bp, s, String(m[0]), String(m[1]), xf)
					var w := float(r.w)
					var dd := float(r.d)
					var turned := int(xf.get("turn", 0)) in [90, 270]
					var ok := absf(w - (s.y if turned else s.x)) < 0.0001 and absf(dd - (s.x if turned else s.y)) < 0.0001
					ok = ok and JSON.stringify(r) == JSON.stringify(r2) and not (r.props as Array).is_empty()
					for p: Dictionary in r.props:
						var hw := float(p.w) / 2.0
						var hd := float(p.d) / 2.0
						if float(p.x) - hw < -0.02 or float(p.x) + hw > w + 0.02 or float(p.z) - hd < -0.02 or float(p.z) + hd > dd + 0.02:
							ok = false
					for key: String in ["work", "sleep", "loot"]:
						for q: Vector2 in r[key]:
							if q.x < -0.6 or q.x > w + 0.6 or q.y < -0.6 or q.y > dd + 0.6:
								ok = false
					var main_ok := false
					for e: Dictionary in r.entrances:
						if bool(e.main):
							var want_side: String = {0: "s", 90: "w", 180: "n", 270: "e"}[int(xf.get("turn", 0))]
							main_ok = String(e.side) == want_side
					ok = ok and main_ok
					if not ok:
						r_bad += 1
						if r_first == "":
							r_first = "%s %s %s %s" % [bp.id, s, m, xf]
	_ok("R1", r_bad == 0, "every blueprint realises at min/max size x every variant and change x mirror/turn, props inside, deterministic",
			r_first if r_first != "" else "%d realisations" % r_n)

	# ---- picking and programmes
	var progs: Dictionary = doc.buildings
	var order: Array = (doc.wealth as Dictionary).order
	var miss := ""
	var picks := 0
	for pid: String in progs:
		var pg: Dictionary = progs[pid]
		for t: String in pg.types:
			for wv: String in pg.wealth:
				var tr: String = "" if (pg.trades as Array).has("*") else String(pg.trades[0])
				for r: Dictionary in pg.rooms:
					if r.has("wealth") and not (r.wealth as Array).has(wv):
						continue
					var bp := InteriorBlueprints.pick(t, wv, String(r.purpose), Vector2.ZERO, 7, tr)
					picks += 1
					if bp.is_empty() and miss == "":
						miss = "%s %s %s %s" % [pid, t, wv, r.purpose]
	_ok("K1", miss == "", "every programme's every room at every wealth picks a blueprint", miss if miss != "" else "%d picks" % picks)

	var det := true
	var spread := {}
	for s in 60:
		var a := InteriorBlueprints.pick(String((progs.home_poor as Dictionary).types[0]), order[0], "home_room", Vector2.ZERO, 1000 + s)
		var b := InteriorBlueprints.pick(String((progs.home_poor as Dictionary).types[0]), order[0], "home_room", Vector2.ZERO, 1000 + s)
		det = det and String(a.get("id", "")) == String(b.get("id", "")) and not a.is_empty()
		spread[String(a.get("id", ""))] = true
	_ok("K2", det and spread.size() >= 2, "picks are deterministic per seed and vary over seeds", str(spread.keys()))

	var fits := true
	var fit_first := ""
	for bp: Dictionary in bps:
		var sz: Dictionary = bp.size
		var mid := Vector2((float(sz.w[0]) + float(sz.w[1])) / 2.0, (float(sz.d[0]) + float(sz.d[1])) / 2.0)
		var pg_id := String((bp.buildings as Array)[0])
		if pg_id == "*" or not progs.has(pg_id):
			continue
		var pg: Dictionary = progs[pg_id]
		var wv: String = String(bp.wealth[0]) if String(bp.wealth[0]) != "*" else String(pg.wealth[0])
		if not (pg.wealth as Array).has(wv):
			continue
		var tr: String = "" if (pg.trades as Array).has("*") else String(pg.trades[0])
		var got := InteriorBlueprints.pick(String(pg.types[0]), wv, String(bp.purposes[0]), mid, 3, tr)
		var gs: Dictionary = got.get("size", {})
		var inside: bool = not got.is_empty() and float(gs.w[0]) <= mid.x + 0.0001 and mid.x <= float(gs.w[1]) + 0.0001 \
				and float(gs.d[0]) <= mid.y + 0.0001 and mid.y <= float(gs.d[1]) + 0.0001
		if not inside:
			fits = false
			if fit_first == "":
				fit_first = "%s at %s -> %s" % [bp.id, mid, got.get("id", "")]
	_ok("K3", fits, "a pick at a blueprint's middle size returns a blueprint whose size range holds it", fit_first)

	var rf := InteriorBlueprints.rooms_for(String((progs.home_rich as Dictionary).types[0]), order[3], "", 11)
	var rf2 := InteriorBlueprints.rooms_for(String((progs.home_rich as Dictionary).types[0]), order[3], "", 11)
	var req_ok := not rf.is_empty()
	if req_ok:
		for r: Dictionary in (progs[rf.programme] as Dictionary).rooms:
			if bool(r.get("required", false)):
				var found := false
				for got_r: Dictionary in rf.rooms:
					found = found or String(got_r.purpose) == String(r.purpose)
				req_ok = req_ok and found
	_ok("K4", req_ok and JSON.stringify(rf) == JSON.stringify(rf2), "rooms_for draws every required room, deterministically",
			"%s: %d rooms" % [rf.get("programme", ""), (rf.get("rooms", []) as Array).size()])
	var al_ok := InteriorBlueprints.wealth_name(0) == String(order[0]) and InteriorBlueprints.wealth_name(3) == String(order[3])
	for k: String in ((doc.wealth as Dictionary).get("aliases", {}) as Dictionary):
		al_ok = al_ok and order.has(InteriorBlueprints.wealth_name(k))
	_ok("K5", al_ok, "wealth ints and the game's wealth words map onto the tiers")
	var roles_ok := true
	for t: String in (doc.trades as Dictionary):
		for role: String in ((doc.trades as Dictionary)[t] as Dictionary).roles:
			roles_ok = roles_ok and InteriorBlueprints.trade_of_role(role) != ""
	_ok("K6", roles_ok and InteriorBlueprints.trade_of_role("no_such_role") == "", "every trade role maps back to a trade")

	# ---- planted faults: one per rule
	_faults(doc, props, D.play)
	print("=== %d passed, %d failed (%d ms) ===" % [_pass, _fail, Time.get_ticks_msec() - t0])
	quit(1 if _fail > 0 else 0)


## A one-blueprint document (the first blueprint, or `id`) with the coverage minimum off.
func _one(doc: Dictionary, id: String = "") -> Dictionary:
	var d := doc.duplicate(true)
	var pick: Dictionary = (d.blueprints as Array)[0]
	if id != "":
		pick = InteriorBlueprints.blueprint(id, d)
	d["blueprints"] = [pick]
	(d.coverage as Dictionary)["blueprints_min"] = 0
	return d


## The one-blueprint document with the blueprint's furniture replaced by `props` only (spots, variants and changes
## made plain), so a fault planted with those props is not hidden behind another rule.
func _bare(base: Dictionary, doc: Dictionary, props: Array) -> Dictionary:
	var d := base.duplicate(true)
	var bp: Dictionary = d.blueprints[0]
	bp["props"] = props
	bp["work"] = []
	bp["sleep"] = []
	bp["lights"] = []
	bp["sight"] = []
	bp["loot"] = [{"kind": String(((doc.vocab as Dictionary).loot_kinds as Array)[0]), "at": [0.5, 0.75]}]
	bp["purposes"] = (bp.purposes as Array).duplicate()
	bp["variants"] = [{"id": "a", "weight": 1}, {"id": "b", "weight": 1}]
	var ch := {}
	for c: String in (doc.vocab as Dictionary).changes:
		ch[c] = {}
	bp["change"] = ch
	bp.erase("customer")
	bp.erase("public")
	return d


func _faults(doc: Dictionary, props: Dictionary, play: Dictionary) -> void:
	var base := _one(doc)
	var base_rules := _rules(InteriorBlueprints.validate(base, props, play))
	var bp0: Dictionary = (base.blueprints as Array)[0]
	var wmin := float(bp0.size.w[0])
	var dmin := float(bp0.size.d[0])
	# A small blocking prop and a tall one from the vocabulary (sorted, so the same every run).
	var ids: Array = props.keys()
	ids.sort()
	var small := ""
	var tall := ""
	var eye := float(((play.get("interior", {}) as Dictionary).get("eye_h", 1.34)))
	for k: String in ids:
		var rec: Dictionary = props[k]
		if bool(rec.blocks) and float(rec.size[0]) <= 1.0 and float(rec.size[1]) <= 1.0 and float(rec.size[2]) > 0.3 and small == "":
			small = k
		if bool(rec.blocks) and float(rec.size[2]) > eye + 0.2 and float(rec.size[2]) < 2.2 and float(rec.size[0]) >= 0.8 and tall == "":
			tall = k
	var cases: Array = []
	var d1 := base.duplicate(true)
	(d1.blueprints[0] as Dictionary).erase("props")
	cases.append(["I01", d1, play, "a blueprint without props"])
	var d2 := base.duplicate(true)
	d2.blueprints[0]["sight"] = [[[0.5, 1.4], [0.5, 0.2]]]
	cases.append(["I02", d2, play, "a sight end outside the room"])
	var d3 := base.duplicate(true)
	d3.blueprints[0].size["h"] = [1.9, 2.0]
	cases.append(["I03", d3, play, "a 1.9 m ceiling"])
	var d4 := base.duplicate(true)
	(d4.blueprints[0].entrances[0] as Dictionary)["w"] = 0.6
	cases.append(["I04", d4, play, "a 0.6 m doorway"])
	var d5 := base.duplicate(true)
	(d5.blueprints[0].work as Array).append({"kind": "x", "at": [0.0, 0.0]})
	cases.append(["I05", d5, play, "a work spot in the corner, inside the wall's reach"])
	var d6 := base.duplicate(true)
	(d6.blueprints[0].work as Array).append({"kind": "x", "at": [0.0, 0.0]})
	cases.append(["I06", d6, play, "the same spot has no way wide enough"])
	var d7 := _bare(base, doc, [{"id": small, "at": [(0.7 + float(props[small].size[0]) / 2.0) / wmin, 0.5], "facing": "s"}])
	cases.append(["I07", d7, play, "%s 0.7 m off the west wall" % small])
	var d8 := base.duplicate(true)
	(d8.blueprints[0].props as Array).append({"id": small, "at": [0.5, 0.45], "facing": "s"})
	(d8.blueprints[0].props as Array).append({"id": small, "at": [0.5, 0.45], "facing": "s"})
	cases.append(["I08", d8, play, "two pieces in one place"])
	var p9 := play.duplicate(true)
	(p9.interior as Dictionary)["clear_share_min"] = 0.99
	(p9.interior as Dictionary)["clear_share_store"] = 0.99
	cases.append(["I09", base, p9, "a 99% clear-floor band"])
	var d10 := base.duplicate(true)
	(d10.coverage as Dictionary)["blueprints_min"] = 9999
	cases.append(["I10", d10, play, "coverage asks for more blueprints"])
	var d11 := base.duplicate(true)
	d11.blueprints[0]["variants"] = [(d11.blueprints[0].variants as Array)[0]]
	cases.append(["I11", d11, play, "a single variant"])
	var d12 := _bare(base, doc, [{"id": tall, "at": [0.5, 0.5], "facing": "s"}])
	d12.blueprints[0]["sight"] = [[[0.5, 0.95], [0.5, 0.05]]]
	cases.append(["I12", d12, play, "%s across the sight line" % tall])
	for c: Array in cases:
		var rule := String(c[0])
		var got := _rules(InteriorBlueprints.validate(c[1], props, play if rule != "I09" else c[2]))
		_ok("F:" + rule, int(got.get(rule, 0)) > int(base_rules.get(rule, 0)), "planted fault caught: " + String(c[3]), str(got))
