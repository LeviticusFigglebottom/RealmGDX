extends SceneTree
## The seat of a realm, one a people (cloud CT, docs/cloud/ct/SEATS.md; SeatPlan). A capital of each of ten peoples is laid by the planner:
##   SE1  each has its seat: one compound of its own people, and no common castle ward or palace court beside it
##   SE2  every house of the seat stands, in the body its row names, and rule, council, guard, holy and store are houses of the record
##   SE3  its wall closes: from outside one comes in by its gates alone; and from the front gate one walks to every door
##   SE9  no tower stands in a gate
##   SE4  where the realm's arms hang nothing stands, and one gets there
##   SE5  no two peoples have the same line of wall or the same hall
##   SE6  no second castle in the town: palace, citadel and keep stand in the seat or nowhere
##   SE8  who lives near whom: a capital's noble houses stand nearer the seat than its poor do, and nearer than its houses do on the whole
##        small=1: the same of a village and a town where a small realm's ruler sits (the Chronicle's fact "seat"): SE1 to SE4, SE6
##   SE7  a town that is no capital, and a country without seats, is laid as it was to the last house
##   planted: a wall with a gap, a wall without its gate, a house before the gate, arms inside a house, and rules without seats are all seen
##   godot --headless --path game --script res://world/settlement/tests/test_seats.gd [-- part=0..3] [seed=1] [small=1] [rev=3]     (three peoples a part; rev: the number of the country)

const D := preload("res://world/region/region_design.gd")
const Lab := preload("res://world/settlement/tools/town_lab.gd")
const PEOPLES := ["hearthfolk", "fjordfolk", "imperial", "clanfolk", "fenfolk", "wellfolk", "steppe_riders", "canopy_kin", "hedgefolk", "forgefolk"]      # theme-lint: ok, ids of peoples
const M := 0.5                          # the walked grid
const OUT := 9.0                        # metres of ground round the seat that belong to the walk

var fails := 0
static var rev := RegionSwitch.GROUNDED


func _ok(id: String, ok: bool, what: String, detail := "") -> void:
	fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _initialize() -> void:
	_run.call_deferred()


static var small := false


static func laid(bel: ValleyLandscapeBuilder, s: int, places: Array, seats: bool) -> Array:
	SettlementPlanner.tool_facts = places.map(func(p: String) -> Dictionary: return Lab.facts_of(p).merged({"seat": true} if small else {}))
	SeatPlan.tool_on = seats
	var d := RegionDesign.new()
	d.country_rev = rev
	d.setup(bel, s, D.make_plan(s, [], 0, {}, "?", rev), true)
	SeatPlan.tool_on = false
	return d.settlement_recs.filter(func(r: Dictionary) -> bool: return r.has("tier") and String(r["tier"]) in ["capital", "town", "village"])


static func seat_of(rec: Dictionary) -> Dictionary:
	for c: Dictionary in rec["compounds"]:
		if String(c["id"]) == SeatPlan.ID:
			return c
	return {}


## The ground of the seat as one walks it: houses (`body` 0.3 m wider: his shoulders) and walls stand in it. {at: Callable, reach: from a point}
class Walk:
	var rect: Rect2
	var nx := 0
	var ny := 0
	var full := PackedByteArray()

	func _init(rec: Dictionary, seat: Dictionary) -> void:
		rect = (seat["rect"] as Rect2).grow(OUT)
		nx = int(ceil(rect.size.x / M))
		ny = int(ceil(rect.size.y / M))
		full.resize(nx * ny)
		for b: Dictionary in rec["buildings"]:
			if String(b.get("compound", "")) == SeatPlan.ID:
				_put(b["pos"], SettlementPlanner.in_world(b, Vector2(0, 1)), SettlementPlanner.own_half(b) + Vector2(0.2, 0.2), 1)
		for w: Dictionary in seat["walls"]:
			if not bool(w["gate"]):
				var tower := not is_equal_approx(float(w["sx"]), 1.0) or String(w["type"]).contains("wall") and not String(w["type"]).contains("tower")
				_put(w["pos"], w["dir"], Vector2(4.0 * float(w["sx"]) + 0.3, 0.5) if tower or String(w["type"]) == "palisade" else Vector2(0.6, 0.6), 2)

	func _put(p: Vector2, dir: Vector2, h: Vector2, what: int) -> void:
		var x := Vector2(dir.y, -dir.x)
		var r := h.length()
		for i in range(maxi(0, int((p.x - r - rect.position.x) / M)), mini(nx, int((p.x + r - rect.position.x) / M) + 2)):
			for j in range(maxi(0, int((p.y - r - rect.position.y) / M)), mini(ny, int((p.y + r - rect.position.y) / M) + 2)):
				var q := rect.position + Vector2(float(i) + 0.5, float(j) + 0.5) * M - p
				if absf(q.dot(x)) < h.x and absf(q.dot(dir)) < h.y:
					full[j * nx + i] = what

	func cell(p: Vector2) -> int:
		var i := int((p.x - rect.position.x) / M)
		var j := int((p.y - rect.position.y) / M)
		return -1 if i < 0 or j < 0 or i >= nx or j >= ny else j * nx + i

	## Every cell one comes to from `from`; `barred`: cells round these points are shut.
	func reach(from: Vector2, barred: Array = []) -> PackedByteArray:
		var shut := full.duplicate()
		for b: Array in barred:
			var g: Vector2 = b[0]
			for i in range(-10, 11):
				for j in range(-10, 11):
					var q := Vector2(i, j) * M
					if absf(q.dot(b[1])) < 1.2 and absf(q.cross(b[1])) < 4.4 and cell(g + q) >= 0:
						shut[cell(g + q)] = 3
		var seen := PackedByteArray()
		seen.resize(nx * ny)
		var c0 := cell(from)
		if c0 < 0 or shut[c0] != 0:
			return seen
		var todo: Array[int] = [c0]
		seen[c0] = 1
		while not todo.is_empty():
			var c: int = todo.pop_back()
			var x := c % nx
			for n: int in [c - 1 if x > 0 else -1, c + 1 if x < nx - 1 else -1, c - nx, c + nx]:
				if n >= 0 and n < nx * ny and seen[n] == 0 and shut[n] == 0:
					seen[n] = 1
					todo.append(n)
		return seen

	## Its plan in letters: H a house, # a wall, . where one comes to, a blank where nobody does.
	func drawn(seen: PackedByteArray) -> String:
		var out := ""
		for j in range(0, ny, 2):
			for i in nx:
				out += "H" if full[j * nx + i] == 1 else "#" if full[j * nx + i] == 2 else "." if seen[j * nx + i] == 1 else " "
			out += "\n"
		return out

	func near(seen: PackedByteArray, p: Vector2, m: float) -> bool:
		var k := int(ceil(m / M))
		for i in range(-k, k + 1):
			for j in range(-k, k + 1):
				var c := cell(p + Vector2(i, j) * M)
				if c >= 0 and seen[c] == 1:
					return true
		return false


## Everything that is wrong with the seat of `rec`: [[row, what], ..]
static func faults(rec: Dictionary, r: Dictionary) -> Array:
	var out: Array = []
	var people := String(rec["culture"])
	var seat := seat_of(rec)
	if seat.is_empty():
		return [["SE1", people + " has no seat"]]
	if String(seat["seat"]) != people or (rec["compounds"] as Array).any(func(c: Dictionary) -> bool: return String(c["id"]) in ["castle", "palace_court"]):      # theme-lint: ok (ids of the rules)
		out.append(["SE1", people + " has the common ward too"])
	var rule := SeatPlan.of(r, people, String(rec["tier"]) in SeatPlan.SMALL)
	var mine: Array = (rec["buildings"] as Array).filter(func(b: Dictionary) -> bool: return String(b.get("compound", "")) == SeatPlan.ID)
	var swap: Dictionary = SettlementCity.culture_rules(r, people, String(rec["tier"])).get("swap", {})
	var want: Array = (rule["items"] as Array).map(func(it: Array) -> String: return String((rule["forms"] as Dictionary).get(it[0], swap.get(it[0], it[0]))))
	var got: Array = mine.map(func(b: Dictionary) -> String: return String(b["model"]))
	want.sort()
	got.sort()
	if want != got:
		out.append(["SE2", "%s: wanted %s, stands %s" % [people, str(want), str(got)]])
	for k: String in ["rule", "council", "guard", "holy", "store"]:
		if not mine.any(func(b: Dictionary) -> bool: return b["id"] == (seat["serves"] as Dictionary).get(k, "")):
			out.append(["SE2", "%s: nobody to %s" % [people, k]])
	var w := Walk.new(rec, seat)
	var rot := int(seat["rot"])
	var mid := (seat["rect"] as Rect2).get_center()
	var front := mid + SettlementPlanner.SitePlan.turn(rot, Vector2(0.0, float(rule["half"][1]) + 3.0))
	var seen := w.reach(front)
	for b: Dictionary in mine:
		var door: Vector2 = (b["pos"] as Vector2) + SettlementPlanner.in_world(b, Vector2(0, 1)) * (SettlementPlanner.own_half(b).y + 0.7)
		if not w.near(seen, door, 0.75):
			out.append(["SE3", "%s: no way to the door of %s" % [people, b["type"]]])
	if not (rule["ring"] as Array).is_empty() and (rule.get("open", []) as Array).is_empty():
		var halls := mine.filter(func(b: Dictionary) -> bool: return b["id"] == (seat["serves"] as Dictionary).get("rule", ""))
		var hall: Dictionary = halls[0] if not halls.is_empty() else {}
		if not hall.is_empty():
			var door2: Vector2 = (hall["pos"] as Vector2) + SettlementPlanner.in_world(hall, Vector2(0, 1)) * (SettlementPlanner.own_half(hall).y + 0.7)
			if w.near(w.reach(front, seat["gates"]), door2, 0.75):
				out.append(["SE3", people + ": one walks in past its gates"])
	for tw: Dictionary in seat["walls"]:
		if String(tw["type"]).contains("tower") and (seat["gates"] as Array).any(func(g: Array) -> bool: return (g[0] as Vector2).distance_to(tw["pos"]) < SeatPlan.GATE_CLEAR_M - 0.5):
			out.append(["SE9", "%s: a tower stands in its gate at %s" % [people, tw["pos"]]])
	for a: Array in seat["arms"]:
		if w.full[w.cell(a[0])] != 0:
			out.append(["SE4", "%s: something stands where its arms hang, %s" % [people, a[0]]])
		elif not w.near(seen, a[0], 1.0):
			out.append(["SE4", "%s: nobody comes to its arms at %s" % [people, a[0]]])
	for b2: Dictionary in rec["buildings"]:
		if String(b2["type"]) in ["palace", "citadel", "concentric_castle", "stone_keep"] and String(b2.get("compound", "")) != SeatPlan.ID:      # theme-lint: ok (ids of building types)
			out.append(["SE6", "%s: a second %s in the town" % [people, b2["type"]]])
	if String(rec["tier"]) == "capital":
		var near := {}
		for b3: Dictionary in rec["buildings"]:
			if String(b3["role"]) == "home":
				var dn := String(b3.get("district", ""))
				for k3: String in ["all", "noble" if dn == "palace" else dn]:            # the court's own houses are noble ones
					(near.get_or_add(k3, []) as Array).append((b3["pos"] as Vector2).distance_to(mid))
		var mean := func(id: String) -> float: return (near[id] as Array).reduce(func(x: float, y: float) -> float: return x + y, 0.0) / float((near[id] as Array).size()) if near.has(id) else -1.0
		var nb: float = mean.call("noble")
		var sl: float = mean.call("slum")
		if nb < 0.0 or nb > float(mean.call("all")) or (sl >= 0.0 and nb > sl):
			out.append(["SE8", "%s: homes stand %d m from the seat, the noble ones %d, the poor %d" % [people, mean.call("all"), nb, sl]])
	return out


## A place as text without what the seat's record adds: for "as it was".
static func bones(rec: Dictionary) -> String:
	return str((rec["buildings"] as Array).map(func(b: Dictionary) -> Array: return [b["id"], b["type"], b["model"], b["pos"], b["rot"]])) + str((rec["walls"] as Array).map(func(w: Dictionary) -> Array: return [w["type"], w["pos"]])) \
		+ str((rec["compounds"] as Array).map(func(c: Dictionary) -> Array: return [c["id"], c["rect"], c["rot"]]))


func _run() -> void:
	var some: Array = PEOPLES
	var s := 1
	var part := -1
	var draw := OS.get_cmdline_user_args().has("draw=1")      # each seat in letters, its gates shut
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("part="):
			part = a.get_slice("=", 1).to_int()
			some = PEOPLES.slice(part * 3, part * 3 + 3) if part < 3 else ["forgefolk", "imperial"]      # theme-lint: ok, ids of peoples
		if a.begins_with("seed="):
			s = a.get_slice("=", 1).to_int()
		if a == "small=1":
			small = true
		if a.begins_with("rev="):
			rev = a.get_slice("=", 1).to_int()
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(s)
	var of := RegionDesign.new()
	of.country_rev = rev
	var r := SeatPlan.laid_over(SettlementPlanner.rules_of(of))
	var bad: Array = []
	var n := 0
	var kept := {}
	for k in range(0, some.size(), 3):
		var three: Array = some.slice(k, k + 3)
		for rec: Dictionary in laid(bel, s, three.map(func(p: String) -> String: return ("capital:" if not small else "village:" if PEOPLES.find(p) % 2 == int(s % 2 == 0) else "town:") + p), true):
			n += 1
			var f := faults(rec, r)
			var seat := seat_of(rec)
			print("  %s: %d houses, seat %s, misses %s" % [rec["culture"], (rec["buildings"] as Array).size(), str(seat.get("rect", "none")), str(rec["misses"])])
			bad.append_array(f)
			kept[String(rec["culture"])] = rec
			if draw and not seat.is_empty():
				var w := Walk.new(rec, seat)
				var half: Array = SeatPlan.of(r, String(rec["culture"]), small)["half"]
				print(w.drawn(w.reach((seat["rect"] as Rect2).get_center() + SettlementPlanner.SitePlan.turn(int(seat["rot"]), Vector2(0.0, float(half[1]) + 3.0)), seat["gates"])))
	for row: String in ["SE1", "SE2", "SE3", "SE4", "SE6", "SE8", "SE9"]:
		var those := bad.filter(func(f: Array) -> bool: return f[0] == row).map(func(f: Array) -> String: return f[1])
		_ok(row, those.is_empty() and n == some.size(), "%d of %d seats" % [n, some.size()], "; ".join(PackedStringArray(those)))
	var lines := {}
	for p: String in SeatPlan.table()["seats"]:
		var row2: Dictionary = SeatPlan.table()["seats"][p]
		lines[str(row2["ring"]) + str(row2.get("open", []))] = true
		var serve := String(row2["serves"]["rule"])
		lines["hall " + String((row2["forms"] as Dictionary).get(serve, serve))] = true
	_ok("SE5", lines.size() == 20, "ten lines of wall and ten halls", str(lines.size()))
	if part <= 0 and not small:
		var with := laid(bel, s, ["town:hearthfolk", "town:clanfolk"], true).map(bones)
		var without := laid(bel, s, ["town:hearthfolk", "town:clanfolk"], false).map(bones)
		_ok("SE7", with == without and with.size() >= 2, "a town is laid as it was", str(with.size()))
	_planted(kept, r)
	print("test_seats: %s" % ("PASS" if fails == 0 else "FAIL (%d)" % fails))
	quit(int(fails > 0))


func _planted(kept: Dictionary, r: Dictionary) -> void:
	var rec: Dictionary = {}
	for p: String in kept:                             # one with a whole ring, and one ring only
		if rec.is_empty() and not seat_of(kept[p]).is_empty() and not SeatPlan.of(r, p).has("inner") and not (SeatPlan.of(r, p)["ring"] as Array).is_empty() and (SeatPlan.of(r, p).get("open", []) as Array).is_empty():
			rec = kept[p]
	if rec.is_empty():
		_ok("planted", false, "no seat to plant a fault in")
		return
	_ok("planted", faults(rec, r).is_empty(), "the seat they are planted in has none of its own", str(faults(rec, r)))
	var says := func(x: Dictionary, row: String) -> bool: return faults(x, r).any(func(f: Array) -> bool: return f[0] == row)
	var gap := rec.duplicate(true)
	var runs: Array = (seat_of(gap)["walls"] as Array).filter(func(w: Dictionary) -> bool: return not bool(w["gate"]) and w["dir"] != SettlementPlanner.SitePlan.turn(int(seat_of(rec)["rot"]), Vector2(0, 1)))
	for w: Dictionary in runs.slice(0, 3):
		(seat_of(gap)["walls"] as Array).erase(w)
	_ok("planted", says.call(gap, "SE3"), "a gap in the wall is seen")
	var shut := rec.duplicate(true)
	for g: Array in seat_of(shut)["gates"]:
		(seat_of(shut)["walls"] as Array).append({"type": "curtain_wall", "pos": g[0], "dir": g[1], "sx": 1.2, "side": "ward", "gate": false})      # theme-lint: ok (id of a building type)
	_ok("planted", says.call(shut, "SE3"), "a wall across the gates is seen")
	var crowd := rec.duplicate(true)
	(seat_of(crowd)["walls"] as Array).append({"type": "wall_tower", "pos": (seat_of(crowd)["gates"][0][0] as Vector2) + Vector2(3, 0), "dir": Vector2(0, 1), "sx": 1.0, "side": "ward", "gate": false})      # theme-lint: ok (id of a building type)
	_ok("planted", says.call(crowd, "SE9"), "a tower in the gate is seen")
	var arms := rec.duplicate(true)
	var hall: Dictionary = (arms["buildings"] as Array).filter(func(b: Dictionary) -> bool: return String(b.get("compound", "")) == SeatPlan.ID)[0]
	seat_of(arms)["arms"][0][0] = hall["pos"]
	_ok("planted", says.call(arms, "SE4"), "arms inside a house are seen")
	var less := rec.duplicate(true)
	(less["buildings"] as Array).erase((less["buildings"] as Array).filter(func(b: Dictionary) -> bool: return b["id"] == seat_of(less)["serves"]["rule"])[0])
	_ok("planted", says.call(less, "SE2"), "a seat without its hall is seen")
	var twice := rec.duplicate(true)
	(twice["buildings"] as Array).append({"id": "x", "type": "palace", "model": "palace", "compound": "", "role": "work", "pos": Vector2.ZERO})      # theme-lint: ok (id of a building type)
	_ok("planted", says.call(twice, "SE6"), "a second castle is seen")
	if not small:
		var swapped := rec.duplicate(true)
		for b: Dictionary in swapped["buildings"]:
			b["district"] = {"noble": "slum", "palace": "slum", "slum": "noble"}.get(b.get("district", ""), b.get("district", ""))
		_ok("planted", says.call(swapped, "SE8"), "the poor at the castle's foot are seen")
	var bare := rec.duplicate(true)
	bare["compounds"] = [{"id": "castle", "rect": Rect2(), "rot": 0}]      # theme-lint: ok (id of the rules)
	_ok("planted", says.call(bare, "SE1"), "the common ward is seen")
