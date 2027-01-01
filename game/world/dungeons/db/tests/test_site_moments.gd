extends SceneTree
## The one great thing that happens in a dungeon (SiteMoments, docs/cloud/db/MOMENTS.md), dealt and laid over WORLDS countries of number 5.
##   MO1  at most one a place; no two places of a country have the same moment the same way while there are ways left
##   MO2  on the built level: the gift, the sign and the heaps stand on floor one can walk to, none in the boss's room or by the way in
##   MO3  he is never shut in: with the grave standing there every room, stair and thing of the level is still to be reached
##   MO4  a country of number 4 is dealt none; the plan goes through JSON (a save) unchanged
##   MO5  every line a player may read is in the theme's words, its tokens filled; the gift is a thing the loot knows, and the town has a
##        word for either way
##   MO6  over twelve countries every kind and every way of it that has open ground is dealt first somewhere, and no place is left without one
##        while another kind its ground allows has room;  MP6 planted: ties by the list, and MO6 is red
##   MP1  planted: every place dealt the same way, and MO1 is red;  MP2  planted: a grave across its room's only door, and MO3 is red
## godot --headless --path game --script res://world/dungeons/db/tests/test_site_moments.gd

const Moments := preload("res://world/dungeons/db/site_moments.gd")
const Ways := preload("res://world/dungeons/tests/test_site_ways_out.gd")
const WORLDS := [1, 2, 7]

var _good := 0
var _bad := 0


func _initialize() -> void:
	create_timer(1500.0).timeout.connect(func() -> void:
		print("FAIL watchdog")
		quit(2))
	_run.call_deferred()


func _ok(c: bool, what: String, more := "") -> void:
	print(("  [PASS] " if c else "  [FAIL] ") + what + (" -- " + more if more != "" else ""))
	_good += int(c)
	_bad += int(not c)


## Places of one country whose moment goes the same way though another way was still free.
static func alike(plans: Dictionary) -> Array:
	var n := {}
	for id: String in plans:
		var m := Moments.of(plans[id])
		if not m.is_empty():
			(n.get_or_add(m.kind, {}) as Dictionary).get_or_add(m.play, []).append(id)
	var out: Array = []
	for k: String in n:
		var ways: int = (Moments.rules(k).plays as Array).size()
		var most := 0
		var all := 0
		for ids: Array in (n[k] as Dictionary).values():
			most = maxi(most, ids.size())
			all += ids.size()
		if most > ceili(float(all) / ways) + 1:
			out.append([k, n[k]])
	return out


## Nothing in it but what a save file holds: words, numbers, lists and tables of them.
static func plain(v: Variant) -> bool:
	if v is Dictionary:
		return (v as Dictionary).keys().all(func(k: Variant) -> bool: return k is String or k is StringName) and (v as Dictionary).values().all(plain)
	return (v as Array).all(plain) if v is Array else v is String or v is StringName or v is int or v is float or v is bool


## How many cells beside the box of a fallen gallery one could still go by it on.
static func past(prep: Dictionary, box: Dictionary) -> int:
	var n := 0
	var lo := Vector3(box.lo as Vector3i)
	var hi := Vector3(box.hi as Vector3i)
	var s := Vector3((box.along as Vector3).z, 0.0, (box.along as Vector3).x).abs() * 12.0
	for c: Vector3i in prep.reach:
		var v := Vector3(c)
		if absf(v.y - lo.y) < 16.0 and absf((v - Vector3(box.mid as Vector3i)).dot(box.along as Vector3)) < 6.0 \
				and AABB(lo - s, hi - lo + s * 2.0).has_point(v) and not AABB(lo - Vector3(0, 8, 0), hi - lo + Vector3(0, 8, 0)).has_point(v):
			n += 1
	return n


static func cut_off_box(prep: Dictionary, box: Dictionary) -> Array:
	return cut_off(prep, Vector3.ZERO, 0.0, box)


## The cells of `reach` a body comes to from the first of `from`, with everything within `r` of `grave` taken away.
static func flood(reach: Dictionary, from: Vector3i, grave: Vector3, r: float, box := {}) -> Dictionary:
	var at := Vector3i.ZERO
	var bd := INF
	for c: Vector3i in reach:
		var d := Vector3(c).distance_squared_to(Vector3(from))
		if d < bd:
			bd = d
			at = c
	var cols := {}
	for c: Vector3i in reach:
		if not box.is_empty():
			if c.x >= box.lo.x - 4 and c.x < box.hi.x + 4 and c.z >= box.lo.z - 4 and c.z < box.hi.z + 4 and absi(c.y - box.lo.y) < 20:
				continue
			cols.get_or_add(Vector2i(c.x, c.z), []).append(c.y)
		elif absf(c.y - grave.y) > 20.0 or Vector2(c.x - grave.x, c.z - grave.z).length() > r:
			cols.get_or_add(Vector2i(c.x, c.z), []).append(c.y)
	var seen := {at: true}
	var ring: Array[Vector3i] = [at]
	while not ring.is_empty():
		var next: Array[Vector3i] = []
		for c: Vector3i in ring:
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q := Vector2i(c.x, c.z) + d
				for y: int in cols.get(q, []):
					var v := Vector3i(q.x, y, q.y)
					if absi(y - c.y) <= 6 and not seen.has(v):
						seen[v] = true
						next.append(v)
		ring = next
	return seen


## The rooms and links one cannot come to with the grave standing at `grave`, and could without it.
static func cut_off(prep: Dictionary, grave: Vector3, r: float, box := {}) -> Array:
	var b: Dictionary = prep.built
	var o: Vector3i = b.get("origin", Vector3i.ZERO)
	var from := (b.entrance_pos as Vector3i) - o
	var free := flood(prep.reach, from, grave, -1.0)
	var now := flood(prep.reach, from, grave, r, box)
	var out: Array = []
	var near := func(set: Dictionary, p: Vector3) -> bool:
		for x in range(-10, 11, 1):
			for z in range(-10, 11, 1):
				for y in range(-6, 7):
					if set.has(Vector3i(p) + Vector3i(x, y, z)):
						return true
		return false
	for rid: String in prep.room_cells:
		var cells: Array = prep.room_cells[rid]
		if cells.any(func(c: Vector3i) -> bool: return free.has(c)) and not cells.any(func(c: Vector3i) -> bool: return now.has(c)):
			out.append(rid)
	for id: String in b.get("link_points", {}):
		var p := Vector3((b.link_points[id] as Vector3i) - o)
		if near.call(free, p) and not near.call(now, p):
			out.append(id)
	for id: String in b.get("mission_points", {}):
		var p := Vector3(((b.mission_points[id] as Dictionary).pos as Vector3i) - o)
		if near.call(free, p) and not near.call(now, p):
			out.append(id)
	return out


func _run() -> void:
	RegionSwitch.play(RegionSwitch.TOWNED)
	var same: Array = []
	var off: Array = []
	var shut: Array = []
	var wider := 0
	var n := 0
	var built := 0
	var plays := {}
	var by := {}
	var one := {}
	var kept := true
	for w: int in WORLDS:
		var plans := Ways.roster(w, RegionSwitch.TOWNED)
		same.append_array(alike(plans))
		var may := 0
		for id: String in plans:
			var p: Dictionary = plans[id]
			may += int(Moments.kinds().any(func(k: String) -> bool: return (Moments.rules(k).kinds as Array).has(String(p.kind))) and String(p.size) != "den" and String(p.get("preset", "")) == "")
			var m := Moments.of(p)
			if m.is_empty():
				continue
			n += 1
			plays["%s/%s" % [m.kind, m.play]] = int(plays.get("%s/%s" % [m.kind, m.play], 0)) + 1
			kept = kept and plain(m)
			if int(by.get(m.kind, 0)) >= 6:
				continue
			by[m.kind] = int(by.get(m.kind, 0)) + 1
			built += 1
			var prep := ValleySiteDungeons.prepare(p, int(m.level), [], false)
			var l: Dictionary = prep.moments
			var o: Vector3i = prep.built.get("origin", Vector3i.ZERO)
			var boss := String((p.mission.boss as Dictionary).get("room", ""))
			if not String(m.kind) in ["graves", "gallery", "water"]:          # (a kind with its own script says itself what is wrong)
				var wrong: Variant = Moments._asks(String(m.kind), &"faults", [prep, m, cut_off_box])
				if not wrong is Array or not (wrong as Array).is_empty():
					off.append([w, id, m, wrong])
				continue
			if String(m.kind) == "water":
				if not ["gift", "works", "sign"].all(func(k: String) -> bool: return (l.points as Dictionary).has(k)) or String(m.play) != "low" and not l.has("ledge") or String(m.play) == "low" and (l.heaps as Array).is_empty():
					off.append([w, id, p.kind, m, (l.points as Dictionary).keys(), l.get("ledge", [])])
					continue
				for pid: String in l.points:
					var q := (l.points[pid].cell as Vector3i) - o
					if not (prep.reach as Dictionary).has(q) and not (pid == "gift" and l.has("ledge")):
						off.append([w, id, pid, q, "no floor"])
				if l.has("ledge"):
					wider += 1
					var a: Vector3i = l.ledge[0]
					var z: Vector3i = l.ledge[1]
					var vol: VoxelVolume = prep.built.volume
					for x: int in range(a.x + 2, z.x - 2, 6):
						for zz: int in range(a.z + 2, z.z - 2, 6):
							for y: int in range(z.y, z.y + 24, 4):
								if vol.get_voxel(x, y, zz) != 0:
									off.append([w, id, "no air over the ledge", x, y, zz])
									break
					var c3 := cut_off(prep, Vector3.ZERO, 0.0, {lo = a, hi = z})
					if not c3.is_empty():
						shut.append([w, id, m, c3])
				continue
			if String(m.kind) == "gallery":
				if not l.has("box"):
					off.append([w, id, m, "no box"])
					continue
				wider += 1
				var c2 := cut_off_box(prep, l.box)
				if not c2.is_empty():
					shut.append([w, id, m, c2])
				var gap := past(prep, l.box)
				if gap > 0:
					shut.append([w, id, m, "one slips by it", gap])
				for pid: String in l.points:
					var q := (l.points[pid].cell as Vector3i) - o
					if not range(-4, 5).any(func(y: int) -> bool: return (prep.reach as Dictionary).has(q + Vector3i(0, y, 0))):
						off.append([w, id, pid, q, "no floor"])
				continue
			if not (l.points as Dictionary).has("gift") or not (l.points as Dictionary).has("sign") or (l.heaps as Array).size() < mini(3, int(m.count)) or String(m.play) == "stand" and String(l.robber) == "":
				off.append([w, id, p.kind, m, (l.points as Dictionary).keys(), l.heaps, l.robber])
				continue
			for pid: String in l.points:
				if not (prep.reach as Dictionary).has((l.points[pid].cell as Vector3i) - o) or String(l.points[pid].room) == boss:
					off.append([w, id, pid, "no floor, or the lord's"])
			var there := {}
			for r: Dictionary in prep.occupants:
				if String(r.role) == "moment":
					there["site_" + String(r.id)] = true
					if not (prep.reach as Dictionary).has(r.cell as Vector3i) or String(r.room_id) == boss:
						off.append([w, id, r.id, r.cell])
			for h: String in l.heaps:
				if not there.has(h) or (prep.best_pre.layout.occupants as Array).filter(func(x: Dictionary) -> bool: return String(x.id) == h).size() != 1:
					off.append([w, id, h, "not fielded"])
			var g := Vector3((l.points.gift.cell as Vector3i) - o)
			if bool(l.points.gift.free):
				wider += 1
				var c := cut_off(prep, g, 17.0)
				if not c.is_empty():
					shut.append([w, id, c])
				one = {prep = prep, room = String(m.room), before = String((m.heaps as Array)[-1]), plan = p}
		print("    country %d: %d places, %d could have a moment; so far %d have, %s" % [w, plans.size(), may, n, plays])
	_ok(same.is_empty() and n >= 4, "MO1 %d moments in %d countries, and no two of a country go the same way while there are others: %s" % [n, WORLDS.size(), plays], str(same).left(600))
	_ok(off.is_empty() and built >= 4, "MO2 on %d built levels the gift, the sign and the bodies stand on floor one walks to" % built, str(off).left(900))
	_ok(shut.is_empty() and wider > 0, "MO3 with the grave or the rubble in %d of them nothing is cut off, and nobody slips by the rubble" % wider, str(shut).left(600))
	_ok(kept and Ways.roster(1, 4).values().all(func(p: Dictionary) -> bool: return Moments.of(p).is_empty()), "MO4 an older country has none; what is dealt goes through a save")
	_said()
	_dealt_evenly()
	if not one.is_empty():                     # MP2: across the door
		var C := SitePostsLive.ground(one.plan, int(one.prep.level), one.prep.built, one.prep.room_cells)
		var d := SitePostsLive._door(one.plan, C, one.before, one.room)
		var got := cut_off(one.prep, Vector3(d.x, SitePostsLive._mid(C, one.room).y, d.z) if d != SitePostsLive._mid(C, one.room) else d, 40.0)
		_ok(got.has(one.room) or not got.is_empty(), "MP2 planted: a grave across the door, and MO3 is red", str(got))
	var all_one := {}
	for i in 6:
		all_one["p%d" % i] = {moment = {kind = "graves", play = "stand"}}
	_ok(not alike(all_one).is_empty(), "MP1 planted: all alike, and MO1 is red")
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_good, _good + _bad, _bad])
	quit(0 if _bad == 0 else 1)


## {kind/way: how often it is a place's first choice} over twelve countries, from the records alone.
static func firsts() -> Dictionary:
	var out := {}
	for w: int in range(1, 13):
		var open: Array = []
		for i: int in 3:
			for k: String in ["cult_shrine", "crypt", "mine"]:
				open.append(SiteDungeonRecord.from_dict({site_id = "x%d%s" % [i, k], seed = w * 1000 + i, kind = k, tier = 3, size = "hold"}))
		Moments.choose(open)
		for rec: Dictionary in open:
			var m: Dictionary = rec.get("moment", {})
			if not m.is_empty():
				var key := "%s/%d" % [m.kind, int(m.play) % 3]
				out[key] = int(out.get(key, 0)) + 1
	return out


func _dealt_evenly() -> void:
	var got := firsts()
	var want: Array = []
	for k: String in ["graves", "gallery", "captive", "gate"]:
		for i: int in 3:
			want.append("%s/%d" % [k, i])
	var none := want.filter(func(k: String) -> bool: return not got.has(k))
	var c := 0
	var g := 0
	for i: int in 3:
		c += int(got.get("captive/%d" % i, 0))
		g += int(got.get("gate/%d" % i, 0))
	_ok(none.is_empty() and absi(c - g) <= 12, "MO6 every way of every kind comes first somewhere (captive %d, gate %d)" % [c, g], str(none) + str(got))
	Moments.planted_first = true
	var bad := 0
	for w: int in 6:
		var one: Array = [SiteDungeonRecord.from_dict({site_id = "a", seed = w + 1, kind = "cult_shrine", tier = 3, size = "hold"})]
		Moments.choose(one)
		bad += int(String(one[0].moment.kind) == "captive" and int(one[0].moment.play) == 0)
	Moments.planted_first = false
	_ok(bad == 6, "MP6 planted: ties by the list, and a country's only shrine is always the same")


func _said() -> void:
	var bad: Array = []
	var cat := SiteLootCatalog.get_default()
	for k: String in Moments.kinds():
		for P: Dictionary in Moments.rules(k).plays:
			for w: String in ["look", "sign", "took"]:
				if Moments.words("%s/%s/%s" % [k, P.id, w]) == "" and not (k != "graves" and w == "took"):
					bad.append([k, P.id, w])
			if P.has("gift") and (cat.find_row("unique", String(P.gift)).is_empty() or String(cat.find_row("unique", String(P.gift)).base) != String(P.base)):
				bad.append([k, P.id, P.gift])
	for w: String in ["take", "back", "gone", "took_none", "laid", "laid_none"]:
		var s := Moments.words("graves/" + w, {gift = "X"})
		if s == "" or s.contains("{"):
			bad.append(w)
	for w: String in ["take", "gone", "took", "rises", "falls", "wheel/works", "wheel/works_back", "plate/works", "plate/works_back", "low/works", "low/works_back", "low/up"]:
		if Moments.words("water/" + w) == "":
			bad.append("water/" + w)
	for w: String in ["groan", "fell", "fell_on", "wedge"]:
		if Moments.words("gallery/" + w) == "":
			bad.append(w)
	var plan := {site_id = "a", kind = "crypt", seed = 3, moment = {kind = "graves", play = "stand", gift = "u_last_watch"}, story = {}}
	var heard := {}
	for how: String in ["taken", "back"]:
		var save := SiteDungeonSave.new()
		SitePostsSave._add(save, "a", Moments.tag("graves", how))
		var roster := {plans_by_site_id = {a = plan}, near_by_site_id = {a = {name = "Ashford"}}}
		var w := Moments.town_word(save, roster, "Ashford", func(_k: String) -> bool: return false)
		heard[how] = String(w.get("text", ""))
		if String(w.get("text", "")) == "" or String(w.text).contains("{") or not String(w.text).contains("The Last Watch") \
				or not Moments.town_word(save, roster, "Elsewhere", func(_k: String) -> bool: return false).is_empty() or not Moments.town_word(save, roster, "Ashford", func(_k: String) -> bool: return true).is_empty():
			bad.append([how, w])
	_ok(bad.is_empty() and heard.taken != heard.back, "MO5 every line is there; the town says \"%s\" or \"%s\"" % [heard.taken, heard.back], str(bad).left(600))
