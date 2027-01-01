extends SceneTree
## Cloud CT: what each town of the country is proud of (TownPride, towns/prides.json), pure: the towns of twelve near countries and one
## wide one, planned as a journey plans them.
##   PR1  every town of a near country has one, and no two of a country the same; in the wide one, whoever has none of his own is still
##        known for something else than the others
##   PR2  the three places of a near country are of three sorts, in at least nine of ten countries
##   PR3  over the twelve countries at least fifteen different ones are met, of all six sorts
##   PR4  what is asked for is there: its trade, its houses, its walls; and a house looks after it, with the acts filled
##   PR5  each stands on its square: at most 24 m from the middle, in no house, no door, on no piece of the square, no stall, pen or street
##   PR6  what a journey had it keeps, also when the town's trade is another; a new row in the file turns nobody over
##   PR7  its own people say it in three ways, by age; the neighbour names the town and says another thing; the first asked says it,
##        each line once
##   planted: PR1p all may have the same; PR5p in the middle of the square it is found; PR6p without what was kept the town changes
##   godot --headless --path game --script res://world/townlife/tests/test_town_pride.gd [-- show]

const D := preload("res://world/region/region_design.gd")

var _fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String, detail := "") -> void:
	_fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


static func rows_of(d: RegionDesign, seed: int) -> Array:
	var out: Array = []
	for i in d.settlement_recs.size():
		var rec: Dictionary = d.settlement_recs[i]
		if int(rec.get("settlement_id", 0)) == 0:              # a plan without a Chronicle names nobody
			rec["settlement_id"] = seed * 100 + i + 1
			rec["name"] = "Testham" + ["ford", "wick", "stead", "mere"][i % 4]
		var t := TownSizes.from_record(rec)
		t["own_people"] = true
		t["people"] = TownSizes.people_of(SettlementPeople.cast(rec, d.seed_val))
		out.append({"town": t, "businesses": TownModel.plan_town(seed, t)})
	return out


static func prides(rows: Array) -> Array:
	return rows.map(func(e: Dictionary) -> String: return String((e["town"]["identity"] as Dictionary).get("pride", "")))


## Why a thing at `s` stands badly, "" when it stands well.
static func badly(rec: Dictionary, s: Dictionary, half: float, solids: Array, deep: float) -> String:
	if s.is_empty():
		return "nowhere"
	var at: Vector2 = s["pos"]
	if at.distance_to(rec["pos"]) > 24.0:
		return "%.0f m from the middle" % at.distance_to(rec["pos"])
	for p: Vector2 in TownPride.along(at, rec["pos"], half, deep):
		for b: Dictionary in rec["buildings"]:
			if (b["door"] as Vector2).distance_to(p) < deep + 0.9:
				return "before the door of %s" % b["id"]
		if not ValleyLawTowns._clear_of(rec, p, deep):
			return "in a house or on a piece"
		for v: Vector3 in solids:
			if Vector2(v.x, v.y).distance_to(p) < deep + v.z:
				return "on the dress or in a pen"
		for st: Dictionary in rec.get("streets", []):
			if SettlementPlanner.poly_dist(p, st["points"]) < float(st["half_width"]):
				return "on the street"
	return ""


func _run() -> void:
	var show := OS.get_cmdline_user_args().has("show")
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(1)
	var none: Array = []
	var three := 0
	var countries := 0
	var met := {}
	var sorts := {}
	var bad: Array = []
	var unfit: Array = []
	var far := 0.0
	var first: Array = []
	var middle := 0
	for s in range(1, 13):
		var d := RegionDesign.new()
		d.country_rev = RegionSwitch.GROUNDED         # near countries, whatever a journey begun today gets
		d.setup(bel, s, D.make_plan(s, [], 0, {}, "?", RegionSwitch.GROUNDED), true)
		var rows := rows_of(d, s)
		TownIdentity.decorate(rows, s)
		var ids := prides(rows)
		if first.is_empty() and rows.size() >= 3:
			first = [d, rows, s]
		if ids.has("") or _uniq(ids) != ids.size():
			none.append("seed %d: %s" % [s, ids])
		var so := {}
		for i in rows.size():
			var t: Dictionary = rows[i]["town"]
			var r := TownPride.of_town(t)
			var rec: Dictionary = d.settlement_recs[i]
			if r.is_empty():
				continue
			met[r["id"]] = true
			so[r["sort"]] = true
			sorts[r["sort"]] = int(sorts.get(r["sort"], 0)) + 1
			var kinds: Array = (rows[i]["businesses"] as Array).map(func(b: Dictionary) -> String: return b["kind"])
			var nd: Dictionary = r["needs"]
			var hosts: Array = (rows[i]["businesses"] as Array).filter(func(b: Dictionary) -> bool: return b["bid"] == t["identity"]["host"])
			if (nd.has("trades") and not t["trades"][0] in nd["trades"]) or (nd.has("kinds") and not (nd["kinds"] as Array).any(func(k: Variant) -> bool: return kinds.has(k))) \
					or (nd.has("facts") and not bool(t["facts"].get(nd["facts"][0], false))) or hosts.is_empty() or JSON.stringify(hosts[0].get("local_acts", ["{"])).contains("{town}") \
					or JSON.stringify(hosts[0]["local_acts"]).contains("{keeper}"):
				unfit.append("%s of seed %d: %s" % [t["name"], s, r["id"]])
			var half := float(r["thing"]["half"])
			var deep := float(r["thing"].get("deep", half))
			var solids := TownPride.solids_of(d, rec)
			var sp := TownPride.spot(rec, half, solids, deep)
			var why := badly(rec, sp, half, solids, deep)
			if why != "":
				bad.append("%s of seed %d, %s: %s" % [t["name"], s, r["id"], why])
			else:
				far = maxf(far, (sp["pos"] as Vector2).distance_to(rec["pos"]))
			middle += int(badly(rec, {"pos": rec["pos"]}, half, solids, deep) != "")
			if show:
				print("  %d | %s | %s | %s | %s | %s | %s | %.0f m" % [s, t["name"], rec.get("tier", ""), rec["culture"], t["trades"], r["id"], r["sort"], (sp.get("pos", Vector2.INF) as Vector2).distance_to(rec["pos"])])
		countries += 1
		three += int(so.size() == mini(3, rows.size()))
	_ok("PR1", none.is_empty(), "in %d near countries every town has its own pride, no two the same" % countries, str(none))
	_ok("PR2", three * 10 >= countries * 9, "three places, three sorts, in %d of %d countries" % [three, countries])
	_ok("PR3", met.size() >= 15 and sorts.size() == 6, "%d different prides met" % met.size(), str(sorts))
	_ok("PR4", unfit.is_empty(), "each fits its town, and a house there looks after it", str(unfit))
	var ends := TownPride.along(Vector2(0.0, 9.0), Vector2.ZERO, 2.75, 1.0)
	_ok("PR5a", ends.size() == 3 and is_equal_approx(absf(ends[0].x), 1.75) and is_equal_approx(ends[0].x, -ends[2].x) and ends[0].y == 9.0 and TownPride.along(Vector2(0.0, 9.0), Vector2.ZERO, 1.5, 1.5) == [Vector2(0.0, 9.0)],
		"a long thing takes its own length across, a round one its round", str(ends))
	_ok("PR5", bad.is_empty() and middle > 0, "each has a free place on its square, the farthest %.1f m from the middle (planted: on the middle itself %d are found)" % [far, middle], str(bad.slice(0, 6)))
	_kept(first)
	_said(first)
	_wide(bel)
	print("RESULT town_pride %s" % ("ALL_PASS" if _fails == 0 else "%d FAILED" % _fails))
	quit(int(_fails > 0))


static func _uniq(a: Array) -> int:
	var d := {}
	for x: Variant in a:
		d[x] = true
	return d.size()


func _kept(first: Array) -> void:
	var rows: Array = first[1]
	var had := prides(rows)
	var kept := {}
	for i in rows.size():
		kept[rows[i]["town"]["sid"]] = had[i]
	var other := rows.duplicate(true)
	for e: Dictionary in other:                    # another age: other trades, no walls, richer
		e["town"]["trades"] = ["trade"]
		e["town"]["wealth"] = 3
	var planted := other.duplicate(true)
	TownIdentity.decorate(other, int(first[2]), kept)
	TownIdentity.decorate(planted, int(first[2]))
	var again := rows.duplicate(true)
	var doc: Dictionary = TownPride.doc()
	var was: Array = doc["prides"]
	doc["prides"] = [was[0].merged({"id": "new_row", "needs": {"trades": ["nothing"]}}, true)] + was
	TownIdentity.decorate(again, int(first[2]))
	doc["prides"] = was
	_ok("PR6", prides(other) == had and prides(again) == had and prides(planted) != had, "what a town was proud of it stays proud of (planted: without the record it changes)", "%s, planted %s" % [had, prides(planted)])


func _said(first: Array) -> void:
	var d: RegionDesign = first[0]
	var rows: Array = first[1]
	var wrong: Array = []
	for i in rows.size():
		var t: Dictionary = rows[i]["town"]
		var near := TownIdentity.neighbours(t, rows, 2)
		var vs := TownPride.voices(t, near)
		var rec: Dictionary = d.settlement_recs[i]
		var cast := SettlementPeople.cast(rec, d.seed_val)
		var facts := SettlementVoice.town_facts(rec, cast, d.settlement_recs, rows[i]["businesses"], [], [], {}, vs)
		var own: Array = vs.slice(0, 3).map(func(x: Dictionary) -> String: return x["t"])
		var theirs: Array = vs.slice(3).map(func(x: Dictionary) -> String: return x["t"])
		var said := {}
		var heard := {}
		var told: Array = []
		var folk: Array = cast["residents"]
		for k in mini(folk.size(), 24):
			told.append(String(SettlementVoice.pick(facts, folk[k], {"hour": 11.0, "wet": false}, 3, said, 1, heard).get("text", "")))
		var of_own := told.filter(func(x: String) -> bool: return own.has(x)).size()
		var of_near := told.filter(func(x: String) -> bool: return theirs.has(x)).size()
		if own.size() != 3 or theirs.size() != 4 or not theirs.all(func(x: String) -> bool: return near.any(func(n: Dictionary) -> bool: return x.contains(n["name"]))) \
				or not own.has(told[0]) or of_own < 1 or of_own + of_near < 3 or _uniq(told) != told.size() or vs.any(func(x: Dictionary) -> bool: return String(x["t"]).contains("{")):
			wrong.append("%s: first '%s', own %d, near %d of %d" % [t["name"], told[0], of_own, of_near, told.size()])
		var ab := TownIdentity.about(t, rows, 0, false)
		if not String(ab[0]).contains(String(TownPride.of_town(t)["known"])) or not ab.any(func(l: String) -> bool: return theirs.has(l)):
			wrong.append("%s: the keeper says %s" % [t["name"], ab])
	_ok("PR7", wrong.is_empty(), "its people say it, its neighbours say it otherwise, nobody twice", str(wrong))


func _wide(bel: ValleyLandscapeBuilder) -> void:
	var rows: Array = []
	for i in 40:
		var rec := TownSizes.synth(7, ["hamlet", "village", "town", "city"][i % 4], i, {})
		var t := TownSizes.from_record(rec, {})
		t["sid"] = "s%d" % (i + 1)
		t["own_people"] = true
		t["centre"] = Vector2(i * 700.0, (i % 5) * 900.0)
		rows.append({"town": t, "businesses": TownModel.plan_town(7, t)})
	TownIdentity.decorate(rows, 7)
	var ids := prides(rows).filter(func(x: String) -> bool: return x != "")
	TownPride.planted_same = true
	var same := rows.duplicate(true)
	TownIdentity.decorate(same, 7)
	TownPride.planted_same = false
	var ids2 := prides(same).filter(func(x: String) -> bool: return x != "")
	_ok("PR1w", ids.size() >= 20 and _uniq(ids) == ids.size() and _uniq(ids2) < ids2.size(), "forty towns: %d with a pride of their own, no two the same (planted: the same allowed, %d of %d)" % [ids.size(), _uniq(ids2), ids2.size()])
