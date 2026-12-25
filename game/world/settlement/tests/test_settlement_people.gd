extends SceneTree
## Gates for the settlements' people (docs/slice/b1/SETTLEMENTS.md step 4): deterministic cast, every home a household,
## every work building staffed, schedules inside the record, notables placed, an inn with a bed, stalls selling the
## settlement's goods, prices that differ by trade, talk that names a neighbour, level of detail, cost.
## godot --headless --path game --script res://world/settlement/tests/test_settlement_people.gd

const D := preload("res://world/region/region_design.gd")
const SEEDS: Array[int] = [1, 2, 3]

var fails := 0
var checks := 0


func _ok(c: bool, what: String) -> void:
	checks += 1
	print(("ok   " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


class FakeChronicle extends RefCounted:
	func get_settlement_prices(_sid: int) -> Dictionary:
		return {"goods": [{"core_token": "Grain", "price": 150.0, "base": 100.0}, {"core_token": "iron", "price": 70.0, "base": 100.0}]}


func _run() -> void:
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(1)
	var recs_all: Array = []
	var designs: Array = []
	for s in SEEDS:
		var d := RegionDesign.new()
		d.setup(bel, s, D.make_plan(s, [], 0, {}), true)
		designs.append(d)
	_ok(not (designs[0] as RegionDesign).settlement_recs.is_empty(), "the design has settlements")
	var det := true
	var homes_ok := true
	var work_ok := true
	var sched_ok := true
	var inn_ok := true
	var stall_ok := true
	var talk_ok := true
	var talk_n := true
	var n_res := 0
	var n_inn := 0
	var idle: Array[String] = []
	for d: RegionDesign in designs:
		var recs: Array = d.settlement_recs
		for rec: Dictionary in recs:
			var c1 := SettlementPeople.cast(rec, 7)
			var c2 := SettlementPeople.cast(rec, 7)
			det = det and c1["hash"] == c2["hash"] and c1["hash"] != 0
			n_res += (c1["residents"] as Array).size()
			var ids := {}
			for b: Dictionary in rec["buildings"]:
				ids[String(b["id"])] = true
			var pieces := {}
			for p: Dictionary in rec["centre_pieces"]:
				pieces[String(p["type"])] = true
			var hh_b := {}
			for h: Dictionary in c1["households"]:
				hh_b[String(h["building"])] = true
			var worked := {}
			for r: Dictionary in c1["residents"]:
				if String(r["work"]) != "":
					worked[String(r["work"])] = true
				for e: Array in r["schedule"]:
					var kind := String(e[1])
					var pid := String(e[2])
					sched_ok = sched_ok and (pieces.has(pid) if kind == "centre" else ids.has(pid))
				sched_ok = sched_ok and String(r["name"]) != "" and ids.has(String(r["home"]))
			if not (rec["buildings"] as Array).any(func(wb: Dictionary) -> bool: return String(wb["role"]) == "work"):
				idle.append("seed %d %s (%s, %s) %s" % [d.seed_val, rec["id"], rec["tier"], rec["trade"], rec["misses"]])
			for b: Dictionary in rec["buildings"]:
				if String(b["role"]) == "home":
					# Cloud X roles: up to three stand empty for sale; those and only those have nobody.
					homes_ok = homes_ok and hh_b.has(String(b["id"])) != (c1["vacant"] as Array).has(String(b["id"])) and (c1["vacant"] as Array).size() <= 3
				elif String(b["role"]) == "work":
					work_ok = work_ok and worked.has(String(b["id"]))
				elif String(b["role"]) == "inn":
					n_inn += 1
					var bed := false
					for sv: Dictionary in c1["services"]:
						bed = bed or (String(sv["kind"]) == "bed" and String(sv["building"]) == String(b["id"]))
					inn_ok = inn_ok and bed
			for st: Dictionary in c1["stalls"]:
				for g: Variant in st["goods"]:
					stall_ok = stall_ok and g in rec["goods"]
				stall_ok = stall_ok and (st.has("building") or st.has("piece")) and int(st["price_source"]) == int(rec["settlement_id"])
			var lines := SettlementPeople.talk(rec, recs, 7)
			talk_n = talk_n and lines.size() >= 4 and lines.size() <= 8 and lines == SettlementPeople.talk(rec, recs, 7)
			if recs.size() > 1:
				var nb: Dictionary = SettlementPeople.nearest(rec, recs, 1)[0]
				var lab := SettlementPeople.neighbour_label(rec, nb)
				var hit := false
				for l: String in lines:
					hit = hit or l.contains(lab)
				talk_ok = talk_ok and hit and not lab.contains("#")
			for l: String in lines:
				talk_n = talk_n and not l.contains("#")
	_ok(det, "cast is deterministic (same hash twice), %d residents over %d valleys" % [n_res, designs.size()])
	_ok(homes_ok, "every home building has a household, but for the few that are for sale")
	_ok(work_ok, "every work building has at least one worker")
	_ok(idle.is_empty(), "every place has its trade's own workplace %s" % " | ".join(idle))
	_ok(sched_ok, "every schedule place exists in the record; every resident is named and housed")
	_ok(inn_ok, "every inn offers a bed (%d inns)" % n_inn)
	_ok(stall_ok, "stalls sell only the settlement's goods and name their price source")
	_ok(talk_n, "talk gives 4 to 8 finished lines, repeatable")
	_ok(talk_ok, "talk names the nearest neighbour (by name or trade and direction)")

	# Notables.
	var rec0: Dictionary = (designs[0] as RegionDesign).settlement_recs[0]
	var nots := [
		{"id": 9001, "name": "Maud Ashby", "role": "innkeep", "residence": 1, "age": 52, "office": "reeve"},
		{"id": 9002, "name": "Dorn Vale", "role": "smith", "residence": 1, "age": 30, "office": ""}]
	var cn := SettlementPeople.cast(rec0, 7, nots)
	var found := {}
	for r: Dictionary in cn["residents"]:
		if int(r["person"]) != 0:
			found[int(r["person"])] = r
	_ok(found.has(9001) and found.has(9002) and found[9001]["name"] == "Maud Ashby", "notables are placed with their Chronicle person id and name")
	var homes: Array = []
	for b: Dictionary in rec0["buildings"]:
		if b["role"] == "home":
			homes.append(String(b["id"]))
	_ok(found.has(9001) and String(found[9001]["home"]) == homes[0], "the first notable takes the first home")
	_ok(cn["hash"] != SettlementPeople.cast(rec0, 7)["hash"], "notables change the cast")

	# An inn (the sweep may have none): make one of the record's buildings a tavern.
	var rec_inn: Dictionary = rec0.duplicate(true)
	for bi in (rec_inn["buildings"] as Array).size():
		if rec_inn["buildings"][bi]["role"] == "home":
			rec_inn["buildings"][bi]["role"] = "inn"
			rec_inn["buildings"][bi]["type"] = "tavern"
			break
	var ci := SettlementPeople.cast(rec_inn, 7)
	var keeper := false
	for r: Dictionary in ci["residents"]:
		keeper = keeper or String(r["role"]) == "innkeep"
	var bed2 := false
	for sv: Dictionary in ci["services"]:
		bed2 = bed2 or String(sv["kind"]) == "bed"
	_ok(keeper and bed2, "an inn gets an innkeeper household and a bed service")
	var sample := SettlementPeople.talk(rec0, (designs[0] as RegionDesign).settlement_recs, 7)
	print("talk sample: ", sample)
	var r0: Dictionary = ci["residents"][0]
	print("resident sample: ", r0["name"], " ", r0["role"], " ", r0["schedule"])

	# Prices.
	var recs0: Array = (designs[0] as RegionDesign).settlement_recs
	var a: Dictionary = recs0[0]
	var b2: Dictionary = {}
	for r: Dictionary in recs0:
		if String(r["trade"]) != String(a["trade"]):
			b2 = r
			break
	var pa := SettlementPeople.prices_for(a)
	var pb := SettlementPeople.prices_for(b2)
	_ok(not b2.is_empty() and pa != pb, "fallback prices differ between trades (%s vs %s)" % [a["trade"], b2.get("trade", "?")])
	var own: String = a["goods"][0]
	var other := ""
	for g: String in pa:
		if not g in a["goods"]:
			other = g
			break
	_ok(pa[own] < pa[other], "a settlement's own goods are cheaper (%s %.2f < %s %.2f)" % [own, pa[own], other, pa[other]])
	var pc := SettlementPeople.prices_for(a, FakeChronicle.new())
	_ok(is_equal_approx(float(pc.get("grain", 0.0)), 1.5) and is_equal_approx(float(pc.get("iron", 0.0)), 0.7), "Chronicle prices win when given")

	# Level of detail.
	var c: Vector2 = a["pos"]
	_ok(SettlementPeople.lod(a, [c + Vector2(100, 0)]) == "live" and SettlementPeople.lod(a, [c + Vector2(900, 0)]) == "far", "lod follows a viewer position")
	_ok(SettlementPeople.lod(a, [c + Vector2(900, 0), Vector3(c.x, 5.0, c.y + 20.0)]) == "live" and SettlementPeople.lod(a, []) == "far", "lod: any viewer counts, none is far")

	# Timing.
	SettlementPeople.cast(a, 7)
	var worst := 0.0
	for d: RegionDesign in designs:
		var t0 := Time.get_ticks_usec()
		for rec: Dictionary in d.settlement_recs:
			SettlementPeople.cast(rec, 7)
		worst = maxf(worst, (Time.get_ticks_usec() - t0) / 1000.0)
	_ok(worst < 50.0, "cast of every settlement of a valley: %.1f ms (limit 50)" % worst)

	print("PASS" if fails == 0 else "FAILED (%d)" % fails)
	print("SUMMARY %d/%d" % [checks - fails, checks])
	quit(0 if fails == 0 else 1)
