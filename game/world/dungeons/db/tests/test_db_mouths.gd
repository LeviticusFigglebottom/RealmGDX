extends SceneTree
## The mouths of the site dungeons in the open country (SiteMouths, docs/cloud/db/MOUTHS.md).
##   MO1 the table (dungeons/mouth_pieces.json) is of today's pieces: one of every entrance id, grown and measured again; its size
##       hangs on no land and no people (they give stone and moss, not form)
##   MO2 what stands outside is what lies below: SiteMouths.heads and the planned dungeon agree on kind, size, tier, builders and
##       entrance, seeds 1 to 4
##   MO3 seeds 1 to 4: every mouth of the plan has a piece of its own on its pads, at most two of them alike
##   MO4 he can walk in: from the mouth to the foot of the way in there is ground or stair under every step, no step higher
##       than RISER, headroom over it, and the land is under the piece's own floor wherever it is cut
##   MO5 the prompt is at the mouth and at the foot of the stair, and not over the stair on the piece's roof
##   MO6 what has become of a place is seen at its mouth: every state of SiteAfter has its own things, each model exists, none
##       stands in the way in; as a place's state changes its things change with it, and far from it they are taken down
##   MO10 the land about the great dragon's mouth in a new journey shows whose it is: burnt trees and bones off the way, the water and the
##       yards, on ground that bears them, the same at every visit; no other mouth and no older journey has them
##   MO7 every kind of the 88 that promises an inside has one: a place the country calls an `entrance` (surfacing/wild_places.json),
##       DB's fifteen and all that is tagged leads below (dungeon_entry) into a kind of its own row (poi_kind), by a piece that exists
##   MO8 a kind whose own body has the mouth in it (PoiBody.holds_mouth): the region lays its ground and builds no piece there, the
##       body gets a row of its own, the way out leads out of it, and its hook `mouth` is where its row says in twenty seeds
##   MO9 each of the fifteen is there to be found: in sixty countries every one of them stands somewhere (the blight's heart stood in none
##       until 25 December: only a land no country has offered it)
##   F*  planted: a row out of date, a head that names another kind, land left uncut, a floor taken out: each is caught
## godot --headless --path game --script res://world/dungeons/db/tests/test_db_mouths.gd

const SitePlan := preload("res://world/grammar/valley_site_plan.gd")
const SEEDS := [1, 2, 3, 4]
const RISER := 0.45                    # what a walker steps up (player step height, data/combat locomotion)

var _pass := 0
var _fail := 0


func _ok(ok: bool, label: String, detail := "") -> void:
	print("  [%s] %s%s" % ["PASS" if ok else "FAIL", label, "" if detail == "" else " -- " + detail])
	if ok:
		_pass += 1
	else:
		_fail += 1


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	_table()
	_promises()
	_found()
	var designs := {}
	for s: int in SEEDS:
		var bel := ValleyLandscapeBuilder.new()
		bel.prepare(s)
		var d := RegionDesign.new()
		d.setup(bel, s, RegionDesign.make_plan(s, [], 0, {}), true)
		designs[s] = d
	_heads(designs)
	_stand(designs)
	_walk(designs)
	_prompt(designs[1])
	_signs(designs[1])
	_bodies()
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_pass, _pass + _fail, _fail])
	quit(0 if _fail == 0 else 1)


static func _same(a: Dictionary, b: Dictionary) -> bool:
	return JSON.stringify(JSON.parse_string(JSON.stringify(a, "", true)), "", true) == JSON.stringify(JSON.parse_string(JSON.stringify(b, "", true)), "", true)


func _table() -> void:
	var T := SiteMouths.table()
	var eids: Array = (SiteDungeonEntrance.data().entrances as Dictionary).keys()
	eids.sort()
	var stale: Array = []
	var absent: Array = []
	var lands := [["volcanic", ""], ["arid", "imperial"], ["cold", "forgefolk"]]
	var last := {}
	for i in eids.size():
		var eid := String(eids[i])
		for band: String in SiteMouths.BANDS:
			for tier in range(int(SiteMouths.BANDS[band][0]), int(SiteMouths.BANDS[band][1]) + 1):
				for k in SiteMouths.KS:
					if not T.has(SiteMouths.row_key(eid, band, tier, k)):
						absent.append(SiteMouths.row_key(eid, band, tier, k))
		var b2: String = SiteMouths.BANDS.keys()[i % 4]
		var t2 := int(SiteMouths.BANDS[b2][0])
		var land: Array = lands[i % 3]
		var m := SiteMouths.measure(SiteMouths.grow({entrance_piece = eid, seed = SiteMouths.seed_of(eid, b2, t2, i % 3), tier = t2, family = land[0], culture = land[1], size = b2}))
		var row: Dictionary = T.get(SiteMouths.row_key(eid, b2, t2, i % 3), {})
		# (a land's trees may reach half a metre further out; the way, the door and the cut are the same in all)
		var near := row.duplicate()
		if not row.is_empty() and absf(float(row.half[0]) - float(m.half[0])) <= 8.0 and absf(float(row.half[1]) - float(m.half[1])) <= 8.0:
			near.half = m.half
		if not _same(near, m):
			stale.append("%s: %s is %s" % [SiteMouths.row_key(eid, b2, t2, i % 3), JSON.stringify(row), JSON.stringify(m)])
		last = m
	_ok(absent.is_empty(), "MO1 the table has every entrance, size, tier and variant (%d ids)" % eids.size(), str(absent.slice(0, 4)) if not absent.is_empty() else "")
	_ok(stale.is_empty(), "MO1 and is of today's pieces, whatever land and people they stand among (else run tools/bake_mouths.gd)", str(stale.slice(0, 3)) if not stale.is_empty() else "")
	var off := last.duplicate(true)
	off.mouth = int(off.mouth) + 1
	_ok(not _same(last, off), "F1 planted: a row one voxel out is caught")


## The fifteen kinds of place whose bodies and dungeons are DB's (docs/cloud/PLACE_BODIES.md), and what lies below each most
## often: said here a second time, so that a wrong row in kinds.json cannot vouch for itself.
const FIFTEEN := {"abandoned_mine": "mine", "cave_mouth": "cave", "ice_cave": "ice_cavern", "lava_tube": "lava_depth", "sinkhole": "flooded_depth",
	"buried_city": "sewer", "sunken_temple": "sunken_temple", "overgrown_ziggurat": "ziggurat", "geode_grotto": "geode", "crypt": "crypt",
	"ossuary": "catacomb", "barrow": "barrow", "necromancer_tower": "spire", "sacrificial_altar": "cult_shrine", "blight_heart": "blight"}


func _found() -> void:
	var tool: GDScript = load("res://world/dungeons/db/tools/run_db_fifteen.gd")
	var got: Dictionary = tool.places(FIFTEEN.keys() + ["no_such_place"], 1, 60)
	var none: Array = got.keys().filter(func(p: String) -> bool: return (got[p] as Array).is_empty())
	_ok(none == ["no_such_place"], "MO9 each of the fifteen stands in one of sixty countries (planted: a kind no land offers is missed)", str(none))


static func _json(rel: String) -> Dictionary:
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../data/" + rel)))
	return v if v is Dictionary else {}


## What is broken of the promises: {of: how many kinds promise, bad: [words]}. `pois` {id: tags}, `places` wild_places' rows.
static func _broken(pois: Dictionary, places: Dictionary, TH: Dictionary) -> Dictionary:
	var bad: Array = []
	var of := 0
	var pieces: Dictionary = SiteDungeonEntrance.data().get("entrances", {})
	for id: String in pois:
		var tagged: bool = (pois[id] as Array).has("dungeon_entry")
		if not (tagged or FIFTEEN.has(id) or String((places.get(id, {}) as Dictionary).get("template", "")) == "entrance"):
			continue
		of += 1
		if not tagged:
			bad.append("%s promises an inside and has no mouth" % id)
			continue
		var row: Dictionary = (TH.poi_kind as Dictionary).get(id, {})
		if row.is_empty():
			bad.append("%s leads nowhere of its own" % id)
		var most := ""
		for kind: String in row:
			if most == "" or float(row[kind]) > float(row[most]):
				most = kind
			if not (TH.kinds as Dictionary).has(kind):
				bad.append("%s leads into an unknown kind %s" % [id, kind])
			elif not pieces.has(SiteDungeonPlanner.entrance_of(TH, kind, id)):
				bad.append("%s into %s has no piece" % [id, kind])
		if FIFTEEN.has(id) and most != String(FIFTEEN[id]):
			bad.append("%s leads most often into a %s, not a %s" % [id, most, FIFTEEN[id]])
		for s in 6:
			var h := SiteDungeonPlanner.head(SiteDungeonRecord.from_dict({site_id = "mo7", poi = id, seed = 7001 + 977 * s, tier = 1 + s, biome = "mixed_forest"}))
			if not row.is_empty() and not row.has(String(h.kind)):
				bad.append("%s, seed %d, leads into a %s" % [id, s, h.kind])
	return {of = of, bad = bad}


func _promises() -> void:
	var doc: Dictionary = _json("biomes/_pois.json")
	var pois := {}
	for p: Dictionary in doc.pois:
		pois[String(p.id)] = p.get("tags", [])
	var places: Dictionary = _json("surfacing/wild_places.json").get("places", {})
	var TH := SiteDungeonPlanner.theme_kinds()
	var now := _broken(pois, places, TH)
	_ok(pois.size() == 88 and int(now.of) >= FIFTEEN.size() and (now.bad as Array).is_empty(), "MO7 of %d kinds of place %d promise an inside, and each has its mouth into its own kind" % [pois.size(), now.of], str((now.bad as Array).slice(0, 6)) if not (now.bad as Array).is_empty() else "")
	var untagged := pois.duplicate(true)
	(untagged["geode_grotto"] as Array).erase("dungeon_entry")
	_ok((_broken(untagged, places, TH).bad as Array).size() == 1, "F7 planted: a kind without the tag is caught")
	var astray: Dictionary = TH.duplicate(true)
	(astray.poi_kind as Dictionary)["crypt"] = {"mine": 1}
	_ok(not (_broken(pois, places, astray).bad as Array).is_empty(), "F7 planted: a crypt whose row says mine is caught")


func _heads(designs: Dictionary) -> void:
	var bad: Array = []
	var n := 0
	var one := {}
	for s: int in designs:
		var d: RegionDesign = designs[s]
		var heads := SiteMouths.heads(d.plan, d.dungeon_roster)
		var ro := SiteDungeonRoster.from_region_plan(d.plan, DungeonRoster.resolve_knobs({}), {}, {})
		for id: String in (ro.plans_by_site_id as Dictionary):
			var p: Dictionary = ro.plans_by_site_id[id]
			n += 1
			var h: Dictionary = heads.get(id, {})
			var why := _differs(h, p)
			if why != "":
				bad.append("seed %d %s: %s" % [s, id, why])
			one = {h = h, p = p}
	_ok(bad.is_empty() and n > 4, "MO2 %d mouths know what lies below them" % n, str(bad.slice(0, 4)) if not bad.is_empty() else "")
	var other: Dictionary = (one.h as Dictionary).duplicate()
	other.kind = "lair" if String(other.kind) != "lair" else "mine"
	_ok(_differs(other, one.p) != "", "F2 planted: a mouth of another kind than its dungeon is caught")


static func _differs(h: Dictionary, p: Dictionary) -> String:
	if h.is_empty():
		return "no head"
	for k: Array in [["kind", "kind"], ["size", "size"], ["tier", "tier"]]:
		if str(h[k[0]]) != str(p.get(k[1], "")):
			return "%s %s, below it is %s" % [k[0], h[k[0]], p.get(k[1], "")]
	if String(h.culture) != SiteDungeonEntrance.builder_culture(p):
		return "builders %s, below %s" % [h.culture, SiteDungeonEntrance.builder_culture(p)]
	return ""


static func _site(d: RegionDesign, id: String) -> Dictionary:
	for st: Dictionary in d.sites:
		if String(st.id) == id:
			return st
	return {}


func _stand(designs: Dictionary) -> void:
	var bad: Array = []
	var n := 0
	for s: int in designs:
		var d: RegionDesign = designs[s]
		var seen := {}
		for e: Dictionary in d.entrances:
			n += 1
			var st := _site(d, String(e.id))
			if e.has("body"):                          # its own body stands there (MO8)
				if not (st.get("parts", []) as Array).is_empty() or String(e.body) != String(e.poi):
					bad.append("seed %d %s: a piece in its body" % [s, e.poi])
				continue
			var part: Dictionary = (st.get("parts", [{}]) as Array)[0]
			if String(part.get("kind", "")) != "mouth" or not part.has("spec"):
				bad.append("seed %d %s: %s" % [s, e.poi, part.get("type", "nothing")])
			seen[RegionSites.part_key(part)] = int(seen.get(RegionSites.part_key(part), 0)) + 1
		for k: String in seen:
			if int(seen[k]) > 2:
				bad.append("seed %d: %d of %s" % [s, seen[k], k])
	_ok(bad.is_empty() and n > 4, "MO3 %d mouths, each with the piece of its own place" % n, str(bad.slice(0, 4)) if not bad.is_empty() else "")


## Walks the way in on the piece's voxels and the land's pads: [] or what stops him.
static func _way_in(d: RegionDesign, e: Dictionary, vol: VoxelVolume, b: Dictionary, uncut := false) -> Array:
	var out: Array = []
	var st := _site(d, String(e.id))
	var S := SiteMouths.S
	var c: Vector2 = e["pos"]
	var rot := int(e["rot"])
	var y0 := float(e["y"])
	var G := int(b.ground_y)
	var door: Vector3 = e["door"]
	var m: Vector2 = e["mouth"]
	var back := (4 - rot) & 3
	var steps := int(ceil(m.distance_to(Vector2(door.x, door.z)) / 0.1))
	var was := y0
	for i in steps + 1:
		var p := m.lerp(Vector2(door.x, door.z), float(i) / float(steps))
		var land := y0 if uncut else d.pads_height(p.x, p.y, d.sample_height(p.x, p.y))
		var l := SitePlan.turn(back, p - c)
		var x := int(floor(l.x / S)) + int(b.size.x) / 2
		var z := int(floor(l.y / S)) + int(b.size.z) / 2
		var floor_y := -INF
		if x >= 0 and z >= 0 and x < int(b.size.x) and z < int(b.size.z):
			var from := clampi(int((was - y0) / S) + G + 7, 1, int(b.size.y) - 1)
			for y in range(from, -1, -1):
				if vol.get_voxel(x, y, z) != 0:
					floor_y = y0 + float(y + 1 - G + SiteMouths.LIFT) * S
					break
		var on := maxf(floor_y, land)
		if on - was > RISER:
			out.append("a step of %.2f m, %.1f m in" % [on - was, i * 0.1])
			return out
		if was - on > 0.8:
			out.append("a drop of %.2f m, %.1f m in" % [was - on, i * 0.1])
			return out
		if on > floor_y + 0.02 and floor_y > -INF and floor_y < y0 - 0.3:
			out.append("the land stands over the stair, %.1f m in" % (i * 0.1))
			return out
		was = on
	if absf(was - door.y) > 0.4:
		out.append("he ends at %.2f, the door is at %.2f" % [was, door.y])
	if st.is_empty():
		out.append("no site")
	return out


func _walk(designs: Dictionary) -> void:
	var bad: Array = []
	var n := 0
	var kept := []
	for s: int in designs:
		var d: RegionDesign = designs[s]
		for e: Dictionary in d.entrances:
			if e.has("body"):
				continue                               # walked by the hero himself (test_db_mouths_walk MW4)
			var part: Dictionary = (_site(d, String(e.id)).parts as Array)[0]
			if not part.has("spec"):
				continue
			var b := SiteMouths.grow(part.spec)
			SiteMouths.strip(b)
			n += 1
			var why := _way_in(d, e, b.volume, b)
			if not why.is_empty():
				bad.append("seed %d %s %s: %s" % [s, e.poi, part.type, why[0]])
			elif (e.door as Vector3).y < float(e.y) - 1.0:
				kept = [d, e, b]
	_ok(bad.is_empty() and n > 4, "MO4 %d ways in are walked from the mouth to the foot of the stair" % n, str(bad.slice(0, 6)) if not bad.is_empty() else "")
	_ok(not kept.is_empty() and not _way_in(kept[0], kept[1], (kept[2] as Dictionary).volume, kept[2], true).is_empty(), "F3 planted: land left uncut over a stair is caught")
	if not kept.is_empty():
		var b3: Dictionary = kept[2]
		(b3.volume as VoxelVolume).fill_box(Vector3i(0, 0, int(b3.size.z) / 2 - 8), Vector3i(int(b3.size.x) - 1, int(b3.ground_y) - 1, int(b3.size.z) / 2 + 8), 0)
		_ok(not _way_in(kept[0], kept[1], b3.volume, b3).is_empty(), "F4 planted: a stair with its floor out is caught")


## What the key picks (the game's own rule) from `at`, looking along `fwd`, of a mouth said to be at `spot`.
static func _picked(spot: Vector3, at: Vector3, fwd: Vector3) -> Dictionary:
	return InteractPick.choose([{"id": "mouth", "pos": Vector3(spot.x, at.y, spot.z), "reach": SettlementEntrances.REACH_M, "fixed": true}], at, fwd)


func _prompt(d: RegionDesign) -> void:
	var bad: Array = []
	var stood_off := 0
	for e: Dictionary in d.entrances:
		var m: Vector2 = e["mouth"]
		var door: Vector3 = e.get("door", Vector3(m.x, float(e.y), m.y))
		if String(SettlementEntrances.nearest(d.entrances, Vector3(m.x, float(e.y), m.y)).get("id", "")) != String(e.id):
			bad.append("%s: not at its mouth" % e.poi)
		if String(SettlementEntrances.nearest(d.entrances, door).get("id", "")) != String(e.id):
			bad.append("%s: not at the foot of its stair" % e.poi)
		var inward := Vector3(-(e["out"] as Vector2).x, 0.0, -(e["out"] as Vector2).y)
		if _picked(SettlementEntrances.spot(e, door), door, inward).is_empty():
			bad.append("%s: the key finds nothing at the foot of its stair" % e.poi)
		stood_off += 1 if _picked(Vector3(m.x, float(e.y), m.y), door, inward).is_empty() else 0
		var o: Vector2 = e["out"]
		var far := m + o * (SettlementEntrances.REACH_M + 0.5)
		if not SettlementEntrances.nearest([e], Vector3(far.x, float(e.y), far.y)).is_empty():
			bad.append("%s: from the road already" % e.poi)
	_ok(stood_off > 0, "F5 planted: a mouth said to be at its forecourt only leaves him without a key at the foot of %d stairs" % stood_off)
	_ok(bad.is_empty() and not d.entrances.is_empty(), "MO5 the prompt is at the mouth and at the foot of the stair, not on the road", str(bad) if not bad.is_empty() else "")


## Things of `rows` that stand in the way in, or that no model is drawn for.
## How far the hook `mouth` of a kind's body lies from where its row says, at the worst of `n` seeds.
static func _hook_off(kind: String, at: Vector2, n: int) -> float:
	var worst := 0.0
	for i in n:
		var spec := PoiBody.spec_of(kind, 900 + 131 * i, "redrock_canyon" if i % 2 == 0 else "badlands")
		spec["only_canvas"] = true
		var hs: Array = (PoiBody.make(spec, false)["hooks"] as Array).filter(func(h: Dictionary) -> bool: return String(h["kind"]) == "mouth")
		if hs.size() != 1:
			return INF
		var p: Vector3 = hs[0]["pos"]
		worst = maxf(worst, Vector2(p.x, p.z).distance_to(at))
	return worst


func _bodies() -> void:
	var held := PoiBody.rows().keys().filter(func(k: Variant) -> bool: return PoiBody.holds_mouth(String(k)))
	held.sort()
	var off := {}
	for k: String in held:
		off[k] = _hook_off(k, PoiBody.mouth_of(k), 20)
	_ok(not held.is_empty() and off.values().all(func(o: float) -> bool: return o < 0.3), "MO8 %d bodies hold their mouth, each where its row says, in 20 seeds" % held.size(), str(off))
	if held.is_empty():
		return
	_ok(_hook_off(String(held[0]), PoiBody.mouth_of(String(held[0])) + Vector2(0, 1), 2) > 0.3, "F8 planted: a row a metre off its hook is caught")
	# a country in which each of them has a dungeon: the plan's first sites are made such places
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(1)
	var plan := RegionDesign.make_plan(1, [], 0, {})
	for i in held.size():
		plan["sites"][i]["poi"] = held[i]
		plan["sites"][i]["in_body"] = true
	var d := RegionDesign.new()
	d.setup(bel, 1, plan, true)
	var bad: Array = []
	var stood: Array = d.entrances.filter(func(e: Dictionary) -> bool: return e.has("body"))
	for e: Dictionary in stood:
		var st := _site(d, String(e.id))
		var m: Vector2 = e.mouth
		var o: Vector2 = e.out
		if not (st.parts as Array).is_empty():
			bad.append("%s: a piece stands in it" % e.poi)
		var there := (e.pos as Vector2) + o * PoiBody.mouth_of(String(e.body)).y
		if m.distance_to(there) > 0.1 or absf(d.sample_height(m.x, m.y) - float(e.y)) > 0.3:
			bad.append("%s: its mouth %s is not in its body (%s), or its ground is not laid" % [e.poi, m, there])
		var step := SettlementEntrances.exit_point(e)
		if (Vector2(step.x, step.z) - m).dot(o) <= 0.0:
			bad.append("%s: the way out leads into its rock" % e.poi)
		var g: Vector2 = st.gate
		if (g - (e.pos as Vector2)).dot(o) < PoiBody.half_of(String(e.body)).y:
			bad.append("%s: its road ends in it" % e.poi)
	var laid := plan.duplicate(true)                  # a country laid out before the plan said so: its ground is what it was
	for s2: Dictionary in laid["sites"]:
		s2.erase("in_body")
	var d2 := RegionDesign.new()
	d2.setup(bel, 1, laid, true)
	_ok(not d2.entrances.any(func(e: Dictionary) -> bool: return e.has("body")), "MO8 a country laid out before has the entrance piece there still")
	var rows := ValleyPlaces.mouth_rows(d.entrances)
	for r in rows:
		if PoiBody.planned(r).is_empty() or not PoiBody.has_body(String(r["poi"])):
			bad.append("%s: no ground for it" % r["poi"])
	# (a wide country may have a place of such a kind of its own besides the one put there)
	var kinds := {}
	for e2: Dictionary in stood:
		kinds[String(e2.poi)] = true
	_ok(kinds.size() == held.size() and held.all(func(k2: String) -> bool: return kinds.has(k2)) and rows.size() == stood.size() and bad.is_empty(),
		"MO8 %d kinds of %d stand in a country, %d in all, no piece in them, the way out leads out" % [kinds.size(), held.size(), stood.size()], str(bad))


static func _in_the_way(state: String, rows: Array) -> Array:
	var out: Array = []
	for t: Dictionary in rows:
		if not AiVoxelModels.has_model(String(t.model)):
			out.append("%s: no model %s" % [state, t.model])
			continue
		var half := maxf(AiVoxelModels.size_m(String(t.model)).x, AiVoxelModels.size_m(String(t.model)).z) * 0.5
		if absf(float(t.at[0])) - minf(half, 0.6) < float(SiteMouthSigns.data().way_clear_m) - 0.6:
			out.append("%s: %s in the way" % [state, t.model])
	return out


class Kept extends RefCounted:            # the session's record keeper, as SiteDungeonSave.of asks it
	var save := SiteDungeonSave.new()
	func get_subsystem(_name: Variant) -> Object:
		return save


class Told extends RefCounted:
	var game_session := Kept.new()


func _signs(d: RegionDesign) -> void:
	var bad: Array = []
	var looks := {}
	var states: Dictionary = SiteMouthSigns.data().states
	for st: String in (SiteAfter.rules().get("states", {}) as Dictionary):
		if not states.has(st) or (states[st] as Array).is_empty():
			bad.append("nothing for " + st)
			continue
		bad.append_array(_in_the_way(st, states[st]))
		var look := JSON.stringify(states[st])
		if looks.has(look):
			bad.append("%s looks as %s" % [st, looks[look]])
		looks[look] = st
	_ok(bad.is_empty() and looks.size() >= 9, "MO6 %d states of a place, each seen at its mouth" % looks.size(), str(bad) if not bad.is_empty() else "")
	_ok(not _in_the_way("planted", [{model = "crate", at = [0.2, 0.0]}]).is_empty() and not _in_the_way("planted", [{model = "no_such", at = [3.0, 0.0]}]).is_empty(),
		"F6 planted: a crate in the way in, and a thing nobody has drawn, are caught")
	var n := SiteMouthSigns.new()
	root.add_child(n)
	var e: Dictionary = d.entrances[0]
	var told := Told.new()
	var at := Vector3((e.mouth as Vector2).x, float(e.y), (e.mouth as Vector2).y)
	var ground := func(_x: float, _z: float) -> float: return float(e.y)
	var seen: Array = []
	for st2: String in ["", "cleared", "guarded", "retaken"]:
		told.game_session.save.after = {"sites": {}} if st2 == "" else {"sites": {String(e.plan_site): SiteAfter.new_row(st2, 3)}}
		n.refresh([e], at, told, ground)
		var node: Node3D = (n.standing.get(String(e.id), {}) as Dictionary).get("node", null)
		seen.append(node.get_children().filter(func(c: Node) -> bool: return c is MeshInstance3D).size() if node != null else -1)
	var want: Array = ["new", "cleared", "guarded", "retaken"].map(func(s3: String) -> int: return (states[s3] as Array).size())
	n.refresh([e], at + Vector3(500, 0, 0), told, ground)
	_ok(seen == want and n.standing.is_empty(), "MO6 they change with the place, and are taken down when he is far", "%s, wanted %s, left %d" % [seen, want, n.standing.size()])
	n.free()
	_warned(e)
	_land(e)


## MO11 a place beyond him says so with things: the post and the last who tried from "beyond you" upwards, none below; nothing of it in the
## way or in another's ground, all gone when the place is won, none in a journey of an older country, and it stays while he looks.
func _warned(e: Dictionary) -> void:
	var was := RegionSwitch.number()
	RegionSwitch.play(RegionSwitch.TOWNED)
	var flat := func(_x: float, _z: float) -> float: return float(e.y)
	var bad: Array = []
	var many: Array = []
	for band in 5:
		var rows := SiteMouthSigns.warned("new", band, String(e.plan_site))
		many.append(rows.size())
		for id in 40:
			var r2 := SiteMouthSigns.warned("new", band, "site_%d" % id)
			bad.append_array(_in_the_way("band %d" % band, r2))
			for i in r2.size():
				for k in i:
					var gap := Vector2(float(r2[i].at[0]) - float(r2[k].at[0]), float(r2[i].at[1]) - float(r2[k].at[1])).length()
					var need := 0.5 * (minf(AiVoxelModels.size_m(r2[i].model).x, AiVoxelModels.size_m(r2[i].model).z) + minf(AiVoxelModels.size_m(r2[k].model).x, AiVoxelModels.size_m(r2[k].model).z))
					if gap < need:
						bad.append("%s in %s" % [r2[i].model, r2[k].model])
	_ok(many[0] == 0 and many[1] == 0 and many[2] == 0 and many[3] == 2 and many[4] == 4 and bad.is_empty(), "MO11 beyond him stand a post and the last who tried, and four where death waits", "%s %s" % [many, bad.slice(0, 4)])
	_ok(SiteMouthSigns.warned("cleared", 4, "x").is_empty(), "MO11 a place that is won warns nobody")
	RegionSwitch.play(RegionSwitch.QUARTERED)
	_ok(SiteMouthSigns.warned("new", 4, "x").is_empty(), "MO11 a journey of an older country finds its mouths as they were")
	RegionSwitch.play(RegionSwitch.TOWNED)
	var n := SiteMouthSigns.new()
	root.add_child(n)
	var at := Vector3((e.mouth as Vector2).x, float(e.y), (e.mouth as Vector2).y)
	var told := Told.new()
	var band_now := [4]
	var reads := func(_e: Dictionary) -> int: return band_now[0]
	n.refresh([e], at, told, flat, Callable(), reads)
	var first: Node3D = (n.standing[String(e.id)] as Dictionary).node
	var solid := first.get_children().filter(func(c: Node) -> bool: return c is StaticBody3D).size()
	band_now[0] = 1
	n.refresh([e], at, told, flat, Callable(), reads)
	var same: bool = (n.standing[String(e.id)] as Dictionary).node == first
	n.refresh([e], at + Vector3(500, 0, 0), told, flat, Callable(), reads)
	n.refresh([e], at, told, flat, Callable(), reads)
	var after := ((n.standing[String(e.id)] as Dictionary).node as Node3D).get_child_count()
	_ok(solid == 2 and same and after == 0, "MO11 they stay while he looks; grown past it, he finds the mouth bare", "%d solid, same %s, then %d" % [solid, same, after])
	n.free()
	RegionSwitch.play(was)


func _land(e: Dictionary) -> void:
	var hers := {kind = "dragon_roost", mission = {boss = {lord = {pieces = [{id = "s0"}]}}}}
	var older := {kind = "dragon_roost", mission = {boss = {}}}
	_ok(LordHalls.hers(hers) and not LordHalls.hers(older) and not LordHalls.hers({kind = "lair", mission = hers.mission}), "MO10 hers is a roost laid out for her, no older one and no other kind")
	var m: Vector2 = e.mouth
	var flat := func(x: float, _z: float) -> float: return 0.0 if x < m.x + 20.0 else (x - m.x - 20.0) * 2.0      # (a cliff to one side)
	var bare := func(x: float, z: float) -> bool: return absf(z - m.y - 30.0) > 5.0                                # (a brook)
	var one := SiteMouthSigns.land("dragon_roost", e, flat, bare)
	var two := SiteMouthSigns.land("dragon_roost", e, flat, bare)
	var wrong: Array = []
	var kinds := {}
	for t: Dictionary in one:
		var p := Vector2((t.xf as Transform3D).origin.x, (t.xf as Transform3D).origin.z)
		kinds[t.model] = int(kinds.get(t.model, 0)) + 1
		if p.x > m.x + 22.0 or not bool(bare.call(p.x, p.y)) or rad_to_deg(absf((e.out as Vector2).angle_to(p - m))) < 14.0 or p.distance_to(m) < 7.9 or not AiVoxelModels.has_model(String(t.model)):
			wrong.append([t.model, p - m])
	_ok(one.size() >= 24 and kinds.size() == 4 and wrong.is_empty() and str(one) == str(two) and SiteMouthSigns.land("lair", e, flat, bare).is_empty(),
		"MO10 the land about her mouth: %s, the same at every visit" % str(kinds), str(wrong.slice(0, 3)))
	_ok(SiteMouthSigns.land("dragon_roost", e, flat, func(_x: float, _z: float) -> bool: return false).is_empty(), "MO10 planted: where all is water nothing stands")
