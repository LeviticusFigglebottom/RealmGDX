extends SceneTree
## Cloud Y (owner's order 2026-12-22 item 2): the pure parts of the country's places, headless, in seconds.
##   CD1  sight: a place on open ground, faced, is seen; one behind a hill is not
##        (planted fault: a sight that ignores the ground finds the hidden one, and the check says so)
##   CD2  sight: a place behind a wall (the physics ray) is not seen (planted fault: the ray ignored)
##   CD3  sight: a place behind your back is not seen until you turn; one at your feet is (planted fault: no cone)
##   CD4  nature_acts.json: exactly the ten kinds that invite a hand have an act; the fifteen others are quiet; the 25
##        are the nature lane's KINDS; every act kind has, at every hour, a free act with a consequence
##        (planted fault: a hive whose only act talks is caught)
##   CD5  the adapter (duck-typed): a source with items_in gives rows for the ten kinds only, with their prompts; a
##        source without items_in, or none, gives nothing (planted fault: a quiet kind slipped into `kinds` is caught)
##   CD6  the country planner on a made-up country: bounded, deterministic, never on Belorgard's page, in a town's
##        radius, by a dungeon mouth or off the playable land, spaced; places along each road at the stated step; the
##        farmstead is a place with the work card (planted fault: no town clearing puts a place in a town, caught)
##   CD7  risk, drink and trace reach the outcome (hives: risk; well: drink; ashes: trace) and the farmstead's work
##        card pays by day
##
## Run: godot --headless --path game --script res://tests/wild/test_wild_country_data.gd

const NATURE_KINDS: Array[String] = ["mushroom_ring", "fallen_giant", "boulders", "root_arch", "old_tree", "stump_ring",
	"ant_hill", "old_well", "old_wall", "standing_stones", "pool", "camp_ashes", "cairn", "orchard", "hives", "hedgerow",
	"bones", "burnt", "battle", "thorn_arch", "glow_ring", "blossom_ring", "shrine", "dolmen", "brook"]   # nature_pieces.gd KINDS on claude/prod-nature

var checks := 0
var fails := 0


class FakeNature extends RefCounted:
	var items: Array = []
	func items_in(r: Rect2) -> Array:
		var out: Array = []
		for it: Dictionary in items:
			if r.has_point(it["pos"]):
				out.append(it)
		return out


class NoApi extends RefCounted:
	var places := []


class MadeCountry extends WildCountry.CountryTerrain:
	## A flat country 2 km across: a road east from Belorgard's gate to a hamlet at (700, 0) and on to the edge, one
	## south to the edge past a dungeon mouth at (0, 800), a farmstead at (500, 300).
	var roads_a: Array = [{"id": "east", "points": PackedVector2Array([Vector2(256, 0), Vector2(700, 0), Vector2(980, 0)])},
		{"id": "south", "points": PackedVector2Array([Vector2(0, 256), Vector2(0, 980)])}]
	func height(x: float, z: float) -> float:
		return 0.002 * x + 0.001 * z
	func road_edge(x: float, z: float) -> float:
		var best := 999.0
		for rd: Dictionary in roads_a:
			var pts: PackedVector2Array = rd["points"]
			for i in range(1, pts.size()):
				best = minf(best, Geometry2D.get_closest_point_to_segment(Vector2(x, z), pts[i - 1], pts[i]).distance_to(Vector2(x, z)) - 3.0)
		return best
	func river_edge(_x: float, _z: float) -> float:
		return 999.0
	func biome(_x: float, _z: float) -> String:
		return "temperate_meadow"
	func roads() -> Array:
		return roads_a
	func towns() -> Array:
		return [{"pos": Vector2.ZERO, "radius": 54.0, "hub": true}, {"pos": Vector2(700, 0), "radius": 50.0, "hub": false}]
	func keep_outs() -> Array:
		return [{"pos": Vector2(0, 800), "kind": "entrance", "id": "entrance_site_1"}, {"pos": Vector2(500, 300), "kind": "farmstead", "id": "farmstead_500_300"}]
	func pages() -> Array:
		var out: Array = []
		for pz in range(-2, 3):
			for px in range(-2, 3):
				if px != 0 or pz != 0:
					out.append(Rect2(px * 512.0 - 256.0, pz * 512.0 - 256.0, 512.0, 512.0))
		return out


func _initialize() -> void:
	_run()
	print("WILD COUNTRY DATA: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _hill(x: float, _z: float) -> float:
	return 6.0 * exp(-pow((x - 10.0) / 3.0, 2.0))      # a rise 6 m high at x = 10


func _flat(_x: float, _z: float) -> float:
	return 0.0


## The check of CD1: on flat ground the place 20 m east is seen; behind the rise it is not.
func _hill_check(ground_hidden: Callable) -> bool:
	var eye := Vector3(0, 1.6, 0)
	var east := Vector3(1, 0, 0)
	var open := WildSight.sees(eye, east, Vector3(20, 0, 0), _flat, {"sight_m": 32.0})
	var hid := WildSight.sees(eye, east, Vector3(20, 0, 0), ground_hidden, {"sight_m": 32.0})
	return bool(open["seen"]) and not bool(hid["seen"])



func _run() -> void:
	# CD1
	var ok1 := _hill_check(_hill)
	var fault1 := _hill_check(_flat)    # a sight that ignores the ground
	_gate("CD1", ok1 and not fault1, "a place behind a rise is not seen; on open ground it is (planted fault: ground ignored is caught)",
		"real %s, fault %s" % [str(ok1), str(fault1)])
	# CD2
	var wall := func(a: Vector3, b: Vector3) -> bool: return a.x < 8.0 and b.x > 8.0     # a wall at x = 8
	var through := WildSight.sees(Vector3(0, 1.6, 0), Vector3(1, 0, 0), Vector3(14, 0, 0), _flat, {}, wall)
	var no_ray := WildSight.sees(Vector3(0, 1.6, 0), Vector3(1, 0, 0), Vector3(14, 0, 0), _flat, {})
	_gate("CD2", not bool(through["seen"]) and String(through["why"]) == "hidden" and bool(no_ray["seen"]),
		"a place behind a wall is not seen (planted fault: without the ray it would be)", "%s / %s" % [str(through), str(no_ray)])
	# CD3
	var behind := WildSight.sees(Vector3(0, 1.6, 0), Vector3(1, 0, 0), Vector3(-12, 0, 0), _flat)
	var turned := WildSight.sees(Vector3(0, 1.6, 0), Vector3(-1, 0, 0), Vector3(-12, 0, 0), _flat)
	var feet := WildSight.sees(Vector3(0, 1.6, 0), Vector3(1, 0, 0), Vector3(-2, 0, 0), _flat)
	var no_cone := WildSight.sees(Vector3(0, 1.6, 0), Vector3(1, 0, 0), Vector3(-12, 0, 0), _flat, {"cone_deg": 180.0})
	_gate("CD3", not bool(behind["seen"]) and bool(turned["seen"]) and bool(feet["seen"]) and bool(no_cone["seen"]),
		"behind your back: not seen until you turn; at your feet: seen (planted fault: no cone would find it)", "%s %s %s %s" % [behind, turned, feet, no_cone])
	# CD4
	var acts: Dictionary = WildPlaces.load_json(ValleyPlaces.ACTS_REL)
	var kinds: Array = acts.get("kinds", [])
	var quiet: Array = acts.get("quiet", [])
	var all := {}
	for k: Variant in kinds + quiet:
		all[String(k)] = int(all.get(String(k), 0)) + 1
	var same := all.size() == NATURE_KINDS.size() and kinds.size() + quiet.size() == NATURE_KINDS.size()
	for k: String in NATURE_KINDS:
		same = same and all.has(k)
	var merged := WildPlaces.new(WildPlaces.with_acts(WildPlaces.load_json(WildPlaces.DATA_REL), acts))
	var ids: Array[String] = []
	var missing: Array[String] = []
	for k: Variant in kinds:
		ids.append("n:" + String(k))
		var e: Dictionary = merged.places.get("n:" + String(k), {})
		if e.is_empty() or not merged.templates.has(String(e.get("template", ""))) or String(e.get("prompt", "")) == "":
			missing.append(String(k))
	ids.append("site:farmstead")
	var gaps := merged.consequence_gaps(ids)
	var mute := WildPlaces.with_acts(WildPlaces.load_json(WildPlaces.DATA_REL), acts)
	var tpls: Dictionary = (mute["templates"] as Dictionary).duplicate()
	tpls["n_hives"] = {"choices": [{"id": "look", "text": "Watch the bees", "effect": {"lore": "story"}, "result": "{lore_text}"}, {"id": "leave", "text": "Go", "effect": {}}]}
	mute["templates"] = tpls
	var gaps2 := WildPlaces.new(mute).consequence_gaps(ids)
	_gate("CD4", kinds.size() == 10 and quiet.size() == 15 and same and missing.is_empty() and gaps.is_empty() and merged.places.has("wayshrine")
		and gaps2.size() == 4 and String(gaps2[0]).begins_with("n:hives"),
		"ten kinds act, fifteen are quiet, all 25 nature kinds named; every act has a free consequence at every hour (planted fault: a talking hive caught)",
		"kinds %d quiet %d same %s missing %s gaps %s fault %s" % [kinds.size(), quiet.size(), str(same), str(missing), str(gaps), str(gaps2)])
	# CD5
	var pl := ValleyPlaces.new()
	var fake := FakeNature.new()
	var n := 0
	for k: String in NATURE_KINDS:
		fake.items.append({"kind": k, "pos": Vector2(float(n % 5) * 3.0, float(n / 5) * 3.0), "yaw": 0.0, "radius": 3.0, "key": 1000 + n, "biome": "temperate_meadow"})
		n += 1
	pl.nature_source = fake
	var rows := pl.nature_near(null, Vector3(6, 0, 6))
	var got := {}
	var prompts_ok := true
	for r: Dictionary in rows:
		got[String(r["poi"]).trim_prefix("n:")] = true
		prompts_ok = prompts_ok and pl.interact_prompt(null, {"id": "places:" + String(r["id"])}).begins_with("[E] ")
	var only_ten := got.size() == 10
	for k: Variant in kinds:
		only_ten = only_ten and got.has(String(k))
	pl.nature_source = null
	var none := pl.nature_near(null, Vector3.ZERO).is_empty()
	pl.nature_source = NoApi.new()
	var no_api_rows: Array = []
	if pl.nature_source.has_method(&"items_in"):
		no_api_rows = pl.nature_near(null, Vector3.ZERO)
	pl.nature_source = null
	var leak := ValleyPlaces.new()
	leak.acts = leak.acts.duplicate()
	leak.acts["kinds"] = (leak.acts["kinds"] as Array) + ["boulders"]
	leak.wp.places["n:boulders"] = {"template": "n_cairn", "title": "boulders", "prompt": "Climb the boulders", "line": "-"}
	leak.nature_source = fake
	var leak_got := {}
	for r: Dictionary in leak.nature_near(null, Vector3(6, 0, 6)):
		leak_got[String(r["poi"])] = true
	var caught := leak_got.size() != 10 or leak_got.has("n:boulders")
	_gate("CD5", only_ten and prompts_ok and none and no_api_rows.is_empty() and caught,
		"the adapter offers the ten kinds only, each with its prompt; nothing without the API (planted fault: a quiet kind in the list is caught)",
		"rows %d kinds %s prompts %s none %s fault caught %s" % [rows.size(), str(got.keys()), str(prompts_ok), str(none), str(caught)])
	# CD6
	var t := MadeCountry.new()
	var wc := WildCountry.new(merged)
	var a := wc.plan(11, t)
	var stats_a := wc.stats.duplicate(true)
	var b := wc.plan(11, t)
	var c := wc.plan(12, t)
	var bad := _country_faults(wc, t, a)
	var on_road := 0
	var farm := false
	for r: Dictionary in a:
		if String(r.get("how", "")) == "road":
			on_road += 1
		if String(r["poi"]) == "site:farmstead":
			farm = true
	var step := wc.mean_gap_m()
	var want_road := maxi(2, int(floor(float(stats_a["roads_m"]) / step)) - 2)   # the hamlet and the mouth take a step each
	var faulty := WildCountry.new(merged)
	faulty.rules = faulty.rules.duplicate()
	faulty.rules["town_clear_m"] = -1000.0             # no town clearing: the ring round the hamlet falls inside it
	faulty.rules["hamlet_ring_m"] = [-40.0, -20.0]
	faulty.rules["spacing_m"] = 1.0
	faulty.rules["repeat_m"] = 1.0
	var fa := faulty.plan(11, t)
	var fbad := _country_faults(wc, t, fa)
	_gate("CD6", a.size() >= 6 and a.size() <= int(wc.rules.get("max_places", 40)) and str(a) == str(b) and str(a) != str(c) and bad.is_empty()
		and on_road >= want_road and farm and not fbad.is_empty(),
		"the country planner: bounded, deterministic, clear of towns, mouths, the basin and the edge, a place every road step, the farmstead (planted fault caught)",
		"n %d (%s) road places %d >= %d over %.0f m, %.1f ms, faults %s, planted %s" % [a.size(), str(stats_a["by_source"]), on_road, want_road,
			float(stats_a["roads_m"]), float(stats_a["ms"]), str(bad.slice(0, 3)), str(fbad.slice(0, 2))])
	# CD6b: the gaps between road places are uneven on purpose
	var steps := {}
	for k in 24:
		steps[wc._gap(11, k)] = true
	var even := WildCountry.new(merged)
	even.rules = even.rules.duplicate()
	even.rules["road_gaps_m"] = [[320.0, 1.0]]
	var uneven_not := {}
	for k in 24:
		uneven_not[even._gap(11, k)] = true
	_gate("CD6b", steps.size() >= 3 and float(steps.keys().max()) >= 3.0 * float(steps.keys().min()) and wc.mean_gap_m() >= 500.0 and uneven_not.size() == 1,
		"road places come at uneven gaps, some long and empty (planted fault: one fixed step has one gap)", "%s mean %.0f m" % [str(steps.keys()), wc.mean_gap_m()])
	# CD6c: no kind twice in the country, nor one the valley already has
	var known := [{"poi": String(a[a.size() - 1]["poi"])}]
	var ak := wc.plan(11, t, known)
	var kinds_k := {}
	var twice := false
	for r: Dictionary in ak:
		twice = twice or kinds_k.has(String(r["poi"]))
		kinds_k[String(r["poi"])] = true
	var had := false
	for r: Dictionary in a:
		had = had or String(r["poi"]) == String(known[0]["poi"])
	_gate("CD6c", not twice and not kinds_k.has(String(known[0]["poi"])) and had and ak.size() >= 4,
		"no kind stands twice in the country, nor one the valley has (planted fault: without the valley's list it would)", "%s barred %s" % [str(kinds_k.keys()), String(known[0]["poi"])])
	# CD7
	var ctx := {"day": 3, "hour": 12.0, "money": 50, "st": {}, "slot_st": {"used": {}}, "facts": {}}
	var hv := merged.resolve("n:hives", "honey", ctx)
	var wl := merged.resolve("n:old_well", "draw", ctx)
	var ash := merged.resolve("n:camp_ashes", "search", ctx)
	var fm := merged.resolve("site:farmstead", "help", ctx)
	var fm_night := merged.resolve("site:farmstead", "help", {"day": 3, "hour": 23.0, "money": 50, "st": {}, "slot_st": {"used": {}}, "facts": {}})
	_gate("CD7", bool(hv["ok"]) and String(hv["item"]) == "honey" and float((hv["risk"] as Dictionary).get("p", 0.0)) > 0.0 and float(wl["drink"]) > 0.0
		and bool(ash["trace"]) and bool(fm["ok"]) and int(fm["pay_cp"]) > 0 and not bool(fm_night["ok"]),
		"risk, drink and trace reach the outcome; the farmstead pays a day's help and not at night",
		"hives %s | well drink %s | ashes trace %s | farm %s / night %s" % [str(hv["risk"]), str(wl["drink"]), str(ash["trace"]), str(fm["pay_cp"]), str(fm_night["refused"])])


## Every rule a country place must keep; [] = none broken.
static func _country_faults(wc: WildCountry, t: WildCountry.CountryTerrain, rows: Array) -> Array:
	var out: Array = []
	for r: Dictionary in rows:
		var p := Vector2((r["pos"] as Vector3).x, (r["pos"] as Vector3).z)
		if String(r["poi"]).begins_with("site:"):
			continue
		var why := wc.ground_ok(t, p.x, p.y)
		if why != "":
			out.append("%s %s" % [r["id"], why])
		for o: Dictionary in rows:
			if o != r and p.distance_to(Vector2((o["pos"] as Vector3).x, (o["pos"] as Vector3).z)) < float(wc.rules.get("spacing_m", 150.0)) - 0.01 and not String(o["poi"]).begins_with("site:"):
				out.append("%s crowds %s" % [r["id"], o["id"]])
	return out
