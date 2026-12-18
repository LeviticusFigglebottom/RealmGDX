extends SceneTree
## Gates for SettlementPlaces (docs/slice/b1/SETTLEMENTS.md step 5): a Chronicle settlement id, a person in it and an
## hour lead to a real spot (their home door, their place at that hour, the centre), and every dungeon site of the plan
## to its entrance's mouth.
## godot --headless --path game --script res://world/settlement/tests/test_settlement_places.gd

const D := preload("res://world/region/region_design.gd")
const Inputs := preload("res://world/region/region_plan_inputs.gd")

var fails := 0
var checks := 0


func _ok(c: bool, what: String) -> void:
	checks += 1
	print(("ok   " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(1)
	var d := RegionDesign.new()
	var setl := Inputs.demo_settlements()
	d.setup(bel, 1, D.make_plan(1, setl, int(setl[0]["id"])), true)
	var rec: Dictionary = {}
	for r: Dictionary in d.settlement_recs:
		if int(r["settlement_id"]) != 0:
			rec = r
			break
	_ok(not rec.is_empty(), "a settlement of the plan stands for a Chronicle settlement (%s, id %d)" % [rec.get("name", "?"), int(rec.get("settlement_id", 0))])
	if rec.is_empty():
		quit(1)
		return
	var sid := int(rec["settlement_id"])
	var centre := SettlementPlaces.where(d, sid)
	_ok(bool(centre.get("ok", false)) and (centre["pos"] as Vector2) == (rec["pos"] as Vector2), "the settlement alone leads to its centre")
	var notables := [{"id": 9001, "name": "Test Notable", "role": "headman", "residence": sid, "age": 50}]
	var home := SettlementPlaces.where(d, sid, 9001, notables)
	var b_ok := false
	for b: Dictionary in rec["buildings"]:
		if String(b["id"]) == String(home.get("building", "")) and (b["door"] as Vector2) == (home["pos"] as Vector2):
			b_ok = true
	_ok(b_ok and String(home["kind"]) == "home", "a notable of it leads to their home door (%s, %s)" % [home.get("building", ""), home.get("label", "")])
	var noon := SettlementPlaces.where(d, sid, 9001, notables, 12.0)
	_ok(bool(noon.get("ok", false)) and String(noon["kind"]) != "", "at noon they are at their %s (%s)" % [noon.get("kind", "?"), noon.get("building", "")])
	_ok(SettlementPlaces.where(d, 424242).is_empty() and SettlementPlaces.where(d, 0).is_empty(), "a settlement the region does not hold leads nowhere")
	var n_ent := 0
	for ps: Dictionary in d.plan["sites"]:
		if not SettlementPlaces.entrance_of(d, String(ps["id"])).is_empty():
			n_ent += 1
	_ok(n_ent == d.entrances.size() and n_ent > 0, "%d of %d dungeon sites lead to an entrance" % [n_ent, (d.plan["sites"] as Array).size()])
	# start.place: Belorgard by default, any settlement by its hamlet id, one by the seed for "any".
	var first := SettlementPlanner.start_record(d, String(rec["hamlet_id"]))
	var anyr := SettlementPlanner.start_record(d, "any")
	_ok(SettlementPlanner.start_record(d, "").is_empty() and SettlementPlanner.start_record(d, "hub").is_empty() and String(first.get("id", "")) == String(rec["id"]) and not anyr.is_empty() and String(anyr["id"]) == String(SettlementPlanner.start_record(d, "any")["id"]), "start.place: default and hub stay at Belorgard, %s starts there, any picks %s (repeatably)" % [rec["hamlet_id"], anyr.get("hamlet_id", "?")])
	var arr: Vector2 = rec["arrival"]
	_ok(arr.distance_to(rec["pos"]) < float(rec["radius"]) and arr.distance_to(rec["pos"]) > float(rec["radius"]) * 0.55, "the start is on the road just inside the settlement's edge, %.0f m from its centre (radius %.0f m)" % [arr.distance_to(rec["pos"]), float(rec["radius"])])
	print("SETTLEMENT PLACES: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	print("SUMMARY %d/%d" % [checks - fails, checks])
	quit(0 if fails == 0 else 1)
