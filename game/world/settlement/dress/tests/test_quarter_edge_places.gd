extends SceneTree
## The edges of the quarters in the country as it is planned (rec.quarters, SettlementDress._quarters), ten seeds.
##   QP1  every quarter of a kind with a line has it; nobody leaves it but by its ways in, and each is reached; no street cuts it
##   QP2  no yard of a house in such a quarter has a fence of its own beside it
##   QP3  the whole dressing's rule holds there as elsewhere (SettlementDress.audit)
## godot --headless --path game --script res://world/settlement/dress/tests/test_quarter_edge_places.gd [-- seeds=1,2 dump=1]
## dump=1 prints each quarter as a line of JSON, for a plan drawn elsewhere.

const D := preload("res://world/region/region_design.gd")

var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, c: bool, what: String) -> void:
	fails += 0 if c else 1
	print("%s %s %s" % ["PASS" if c else "FAIL", id, what])


static func _pts(a: PackedVector2Array) -> Array:
	return Array(a).map(func(p: Vector2) -> Array: return [snappedf(p.x, 0.01), snappedf(p.y, 0.01)])


func _run() -> void:
	var args := {}
	for a: String in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.get_slice("=", 1)
	Quarter.tool_on = true
	SettlementPlanner.tool_tiers = [0, 0, 0]
	var n := 0
	var lined := 0
	var metres := 0.0
	var ways := 0
	var wide := 0
	var bad: Array[String] = []
	var twice: Array[String] = []
	var rule: Array[String] = []
	for sv: String in String(args.get("seeds", "1,2,3,4,5,6,7,8,9,10")).split(",", false):
		var bel := ValleyLandscapeBuilder.new()
		bel.prepare(int(sv))
		var d := D.new()
		d.setup(bel, int(sv), D.make_plan(int(sv), [], 0, {}), true)
		var told := SettlementDress.audit(d)
		for rec: Dictionary in d.settlement_recs:
			for q: Dictionary in rec.get("quarters", []):
				n += 1
				var pl: Dictionary = q.get("line", {})
				if args.has("dump"):
					print("DUMP ", JSON.stringify({"seed": sv, "place": rec["id"], "q": q["id"], "kind": q["kind"], "people": q["people"], "form": pl.get("form", {}), "ring": _pts(pl.get("ring", PackedVector2Array())),
						"runs": (pl.get("runs", []) as Array).map(_pts), "gates": (pl.get("gates", []) as Array).map(func(g: Dictionary) -> Array: return _pts(PackedVector2Array([g["a"], g["b"]])) + [g["street"]]),
						"edge": _pts(q["edge"]), "ways": q["way_streets"], "faults": pl.get("faults", []),
						"streets": (rec["streets"] as Array).map(func(s: Dictionary) -> Array: return [s["half_width"], _pts(s["points"])]),
						"houses": (rec["buildings"] as Array).map(func(b: Dictionary) -> Array: return [b.get("quarter", ""), b["type"], _pts(PackedVector2Array([Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)].map(func(c: Vector2) -> Vector2: return (b["pos"] as Vector2) + SettlementPlanner.in_world(b, c * SettlementPlanner.own_half(b))))), _pts(PackedVector2Array([b["door"]]))[0]])}))
				if pl.is_empty() or String((pl["form"] as Dictionary)["line"]) == "none":
					continue
				lined += 1
				ways += (pl["gates"] as Array).size()
				wide += (pl.get("open", []) as Array).size()
				for run: PackedVector2Array in pl["runs"]:
					metres += SettlementPlanner.poly_len(run)
				var ids := (rec["buildings"] as Array).filter(func(b: Dictionary) -> bool: return String(b.get("quarter", "")) == String(q["id"])).map(func(b: Dictionary) -> String: return String(b["id"]))
				for y: Dictionary in rec["dress"]["yards"]:
					if ids.has(String(y["building"])):
						twice.append("seed %s: %s" % [sv, y["building"]])
		for line: String in told:
			if line.contains("open at") or line.contains("way in") or line.contains("its edge") or line.contains("no house"):
				bad.append("seed %s %s" % [sv, line])
			else:
				rule.append("seed %s %s" % [sv, line])
	for b: String in bad + rule.slice(0, 20):
		print("     " + b)
	_ok("QP1", bad.is_empty() and lined > 0 and ways + wide >= lined, "%d quarters, %d with a line, %.0f m of it, %d ways in, %d open on a side; %d faults" % [n, lined, metres, ways, wide, bad.size()] + (": " + "; ".join(bad.slice(0, 40)) if not bad.is_empty() else ""))
	_ok("QP2", twice.is_empty(), "%d homes fenced twice %s" % [twice.size(), str(twice.slice(0, 4))])
	_ok("QP3", rule.is_empty(), "%d breaches of the dressing's rule" % rule.size() + (": " + "; ".join(rule.slice(0, 10)) if not rule.is_empty() else ""))
	print("SUMMARY test_quarter_edge_places: %d failed" % fails)
	quit(0 if fails == 0 else 1)
