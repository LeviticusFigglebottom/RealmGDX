extends SceneTree
## Are the villages of one country different, whole and lived in? Journeys begun by the game's own way (ValleySession.boot, plan_for,
## journey_inputs), or, with `shapes=1`, every outlying place made a village so that each shape is met. By numbers:
##   how often each shape comes; two of one country alike in shape and size; doors nobody can walk to from the road; what a day needs
##   (well, fields, stall, bench, inn) and a place has not.
##   godot --headless --path game --script res://world/settlement/tools/village_numbers.gd -- [seeds=1,2,3] [shapes=1] [preset=old_empire]
const Planner := preload("res://world/region/region_planner.gd")
const NEEDS := {"well": ["village_well", "roadside_well", "market_fountain", "holy_well", "water_trough", "pump"], "stall": ["market_stall", "fish_stall", "stall"],
	"bench": ["bench", "tree_bench", "log_bench"]}
const CELL := 0.5

var made := {}
var alike: Array[String] = []
var shut: Array[String] = []
var lacks := {}
var places := {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	var args := {}
	for a: String in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	var all := args.has("shapes")
	for sv: String in String(args.get("seeds", "1,2,3,4,5,6,7,8,9,10")).split(",", false):
		if all:
			SettlementPlanner.tool_tiers = [1, 1, 1, 1, 1, 1, 1, 1]
			Planner.tool_villages = range(8)
		var s := ValleySession.new()
		s.boot({"seed": int(sv), "jump_in_year": 2, "player_slots": [0], "preset": String(args.get("preset", "old_empire"))})
		var plan := RegionDesign.plan_for(s, s.active_settlement_id, s.world_seed, {})
		var given: Dictionary = SettlementPlanner.journey_inputs(s, plan, RegionLay.key_of(s.world_seed, s.active_settlement_id))
		var bel := ValleyLandscapeBuilder.new()
		bel.prepare(s.home_land_seed, &"temperate_meadow", false, s.home_land_rev)
		var d := RegionDesign.new()
		d.country_rev = s.country_rev
		d.settlement_facts = given.get("facts", {})
		d.settlement_knobs = given.get("knobs", {})
		d.variant_of = given.get("variant_of", Callable())
		d.ruined = given.get("ruined", {})
		d.setup(bel, s.world_seed, plan, true)
		_look(int(sv), d)
	print("SHAPES ", made)
	print("ALIKE ", alike)
	print("SHUT %d" % shut.size())
	for t: String in shut:
		print("SHUT ", t)
	print("LACKS of ", places, ": ", lacks)
	print("VILLAGE_NUMBERS: done")
	quit()


func _look(sv: int, d: RegionDesign) -> void:
	var seen: Array = []
	for rec: Dictionary in d.settlement_recs:
		var tier := String(rec.get("tier", ""))
		var shape := String(rec.get("shape", ""))
		var sig: Dictionary = rec["signature"]
		var form := shape if shape != "" else "%s|%s|%s" % [tier, rec["pattern"], rec["centre"]]
		made[shape if shape != "" else tier] = int(made.get(shape if shape != "" else tier, 0)) + 1
		places[tier] = int(places.get(tier, 0)) + 1
		var way := "%d %s" % [sv, rec["hamlet_id"]]
		var types := {}
		for st: Dictionary in d.sites:
			if String(st.get("settlement", "")) == String(rec["id"]):
				for p: Dictionary in st.get("parts", []):
					types[String(p["type"])] = int(types.get(String(p["type"]), 0)) + 1
		var no: Array = []
		for need: String in NEEDS:
			if not (NEEDS[need] as Array).any(func(t: String) -> bool: return types.has(t)):
				no.append(need)
		if (rec["fields"] as Array).is_empty():
			no.append("fields")
		if String(rec.get("inn", "")) == "" or not (rec["buildings"] as Array).any(func(b: Dictionary) -> bool: return String(b.get("role", "")) == "inn" or String(b["type"]) in ["inn", "tavern"]):
			no.append("inn")
		for n: String in no:
			lacks["%s %s" % [tier, n]] = int(lacks.get("%s %s" % [tier, n], 0)) + 1
		var out := _shut(d, rec)
		for t: String in out:
			shut.append(way + " " + t)
		print("PLACE %s %s %-11s %-28s houses %2d, m from the middle %5.1f, aspect %.2f, streets %4.0f m, bounds %.0f | %s | misses %s" % [way, rec["culture"], tier, form, int(sig["buildings"]),
			float(sig["mean_dist"]), float(sig["aspect"]), float(sig["street_m"]), float(rec["max_reach"]), no, rec["misses"]])
		for o: Array in seen:
			var size := absf(float(sig["buildings"]) - float(o[1]["buildings"])) <= 2.0 and absf(float(sig["mean_dist"]) - float(o[1]["mean_dist"])) < 4.0
			if o[0] == form and (size or shape != ""):
				alike.append("%s with %s: %s%s" % [way, o[2], form, ", as large" if size else ""])
		seen.append([form, sig, rec["hamlet_id"]])


## Doors (and why) that a walker who came by the road does not reach: over the ground that no house, wall, fold or pen stands on, half a
## metre by half a metre, a body's width clear.
func _shut(d: RegionDesign, rec: Dictionary) -> Array[String]:
	var c: Vector2 = rec["pos"]
	var half := int(ceilf((float(rec["max_reach"]) + 20.0) / CELL))
	var w := half * 2 + 1
	var no := PackedByteArray()
	no.resize(w * w)
	for st: Dictionary in d.sites:
		if (st["pos"] as Vector2).distance_to(c) > half * CELL + 40.0:
			continue
		for p: Dictionary in st.get("parts", []):
			if String(p["kind"]) != "structure" and not String(p["type"]) in ["shepherd_fold", "market_stall", "village_well", "tree_ring"] or String(p["type"]) == "gatehouse":
				continue
			var h := SettlementAudit.half_of(String(p["type"]), int(p["rot"]))
			var at: Vector2 = p["pos"]
			for z in range(int(floorf((at.y - h.y - c.y) / CELL)), int(ceilf((at.y + h.y - c.y) / CELL)) + 1):
				for x in range(int(floorf((at.x - h.x - c.x) / CELL)), int(ceilf((at.x + h.x - c.x) / CELL)) + 1):
					var q := c + Vector2(x, z) * CELL
					if absi(x) <= half and absi(z) <= half and absf(q.x - at.x) < h.x + 0.2 and absf(q.y - at.y) < h.y + 0.2:
						no[(z + half) * w + x + half] = 1
	# from every road that comes in, where it is free (its arrival alone lay in a pen once, and the whole place counted as shut)
	var q2: Array[int] = []
	for rs: Dictionary in rec["streets"]:
		if not bool(rs["real"]):
			continue
		var L := SettlementPlanner.poly_len(rs["points"])
		var k := 0.0
		while k <= L:
			var f0: Vector2 = ((SettlementPlanner.poly_at(rs["points"], k)[0] as Vector2) - c) / CELL
			k += 2.0
			var x3 := int(roundf(f0.x)) + half
			var z3 := int(roundf(f0.y)) + half
			if x3 >= 0 and x3 < w and z3 >= 0 and z3 < w and no[z3 * w + x3] == 0:
				no[z3 * w + x3] = 2
				q2.append(z3 * w + x3)
	var i := 0
	while i < q2.size():
		var o := q2[i]
		i += 1
		for n: int in [o + 1, o - 1, o + w, o - w]:
			if n >= 0 and n < no.size() and absi(n % w - o % w) <= 1 and no[n] == 0:
				no[n] = 2
				q2.append(n)
	var out: Array[String] = []
	for b: Dictionary in rec["buildings"]:
		var dr: Vector2 = ((b["door"] as Vector2) - c) / CELL
		var got := false
		for dz in range(-3, 4):
			for dx in range(-3, 4):
				var x2 := int(roundf(dr.x)) + dx + half
				var z2 := int(roundf(dr.y)) + dz + half
				got = got or x2 >= 0 and x2 < w and z2 >= 0 and z2 < w and no[z2 * w + x2] == 2
		if not got:
			out.append("%s %s at %s" % [b["id"], b["type"], (b["pos"] as Vector2).snappedf(0.1)])
	for f: Variant in SettlementAudit.faults(d, rec):
		if String(f).begins_with("house"):
			out.append(String(f))
	return out
