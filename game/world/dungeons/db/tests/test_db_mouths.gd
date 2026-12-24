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


func _prompt(d: RegionDesign) -> void:
	var bad: Array = []
	for e: Dictionary in d.entrances:
		var m: Vector2 = e["mouth"]
		var door: Vector3 = e["door"]
		if String(SettlementEntrances.nearest(d.entrances, Vector3(m.x, float(e.y), m.y)).get("id", "")) != String(e.id):
			bad.append("%s: not at its mouth" % e.poi)
		if String(SettlementEntrances.nearest(d.entrances, door).get("id", "")) != String(e.id):
			bad.append("%s: not at the foot of its stair" % e.poi)
		var o: Vector2 = e["out"]
		var far := m + o * (SettlementEntrances.REACH_M + 0.5)
		if not SettlementEntrances.nearest([e], Vector3(far.x, float(e.y), far.y)).is_empty():
			bad.append("%s: from the road already" % e.poi)
	_ok(bad.is_empty() and not d.entrances.is_empty(), "MO5 the prompt is at the mouth and at the foot of the stair, not on the road", str(bad) if not bad.is_empty() else "")
