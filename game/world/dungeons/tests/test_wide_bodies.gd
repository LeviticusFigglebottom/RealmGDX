extends SceneTree
## A body goes only where it has room for its shoulders (DungeonPaths.width_of of its own radius, DungeonBestiary._move_clamped),
## and none is shut in by it. For every kind of site dungeon, `--seeds=N` plans each, every level, every room that has a
## pack: each species that kind can field there (guard, lair or boss of any of its factions) is walked by the bestiary's
## own steps from its place to the door of the level, once as narrow as a man (the old rule) and once as wide as it is.
##   WB1  the width comes from the body's own figure: every figure of the kit has one, a man's body the narrowest, wider never less
##   WB2  whoever came out of its room, or to the door of the level, by the old rule does so by the new one (else: named)
##   WB3  walked against the walls to eight sides, a wide body stops where it has room for itself
##   WB4  one that stands in a tight place (an old save, a shove) walks out of it to where it has room
##   WB5  the bodies the level really fields: each stands where it has room, or is named in `cramped`
##   WB6  a door that opens in play before one too wide for what lies behind: it is told apart anew, there and then, and
##        gets to the door of the level as a man would. Put in with every door shut, then each is opened as
##        ValleySiteDungeons opens it; and in a hall drawn for it, whose door is narrower than he is (no made or generated
##        level seen so far has a great body behind one). (`--plant=deaf`: the bodies are not told of the door; WB6 must go red)
## Told: how much of a way each squeezed through a corner narrower than itself (DungeonBestiary._along).
## Plants: `-- --plant=narrow`, every body as narrow as a man: WB3 must go red. `-- --plant=stood`, the wide ones of the level
## shoved against a wall by the old rule before they are looked at: WB5 must go red.
##   godot --headless --path game --script res://world/dungeons/tests/test_wide_bodies.gd [-- --seeds=1 --only=cave,mine --plant=narrow]

const S := 1.0 / 16.0
const PACE := 2.5
const GREAT := 1.13                    # the widest body made to be a boss so far (creatures' pillar troll): walked in every boss room
const TICKS := 900                    # a minute and a half at ten a second

var _p := 0
var _f := 0
var plant := ""
var out_lost: Dictionary = {}         # species -> [places]
var door_lost: Dictionary = {}
var into_wall: Array[String] = []
var stays: Array[String] = []
var bad_stand: Array[String] = []
var named: Array[String] = []
var walks := 0
var pushed := 0
var freed := 0
var fielded := 0
var wide_fielded := 0
var build_ms := 0.0
var toggle_us := 0
var no_place: Dictionary = {}
var doors := 0
var behind := 0
var refit := 0
var kept_in: Array[String] = []
var squeezed: Dictionary = {}         # "species place" -> [steps in a tight place, steps]


func _initialize() -> void:
	_run.call_deferred()


func _arg(n: String, d: String) -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % n):
			return a.substr(n.length() + 3)
	return d


func _ok(id: String, ok: bool, what: String) -> void:
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", id, what])
	_p += int(ok)
	_f += int(not ok)


func _run() -> void:
	plant = _arg("plant", "")
	var only := Array(_arg("only", "").split(",", false))
	var seeds := int(_arg("seeds", "1"))
	_widths()
	_ok("WB1", DungeonPaths.width_of(GREAT) > DungeonPaths.TIGHT, "a boss of %.2f m asks for %d cells" % [GREAT, DungeonPaths.width_of(GREAT)])
	var th: Dictionary = ThemeData.table("dungeons/kinds.json")
	var levels := 0
	for kind: String in (th.kinds as Dictionary):
		if not only.is_empty() and not only.has(kind):
			continue
		for s in range(1, seeds + 1):
			var rec := SiteDungeonRecord.from_dict({site_id = "wide_%s_%d" % [kind, s], seed = 7000 + s * 131, kind = kind, tier = 1 + s % 3})
			var p := SiteDungeonPlanner.plan(rec, DungeonRoster.resolve_knobs({}))
			for lv in (p.levels as Array).size():
				_level("%s/s%d/L%d" % [kind, s, lv], p, lv, _pool(th, kind))
				_doors("%s/s%d/L%d" % [kind, s, lv], p, lv)
				levels += 1
	print("levels %d, walks %d, longest graph %.0f ms, longest change of width %.2f ms" % [levels, walks, build_ms, toggle_us / 1000.0])
	for sp: String in no_place:
		print("  TOO TIGHT for its width, goes narrower: %s in %s" % [sp, no_place[sp]])
	for sp2: String in out_lost:
		print("  SHUT IN its room: %s in %s" % [sp2, out_lost[sp2]])
	for sp3: String in door_lost:
		print("  NO MORE TO THE DOOR of the level: %s from %s" % [sp3, door_lost[sp3]])
	for sq: String in squeezed:
		print("  SQUEEZED %s: %d of %d steps" % [sq, squeezed[sq][0], squeezed[sq][1]])
	for n: String in named:
		print("  CRAMPED %s" % n)
	_ok("WB2", walks > 0 and out_lost.is_empty() and door_lost.is_empty(), "%d walks: %d species shut in, %d no more to the door" % [walks, out_lost.size(), door_lost.size()])
	_ok("WB3", pushed > 0 and into_wall.is_empty(), "%d pushes against the walls, %d ended too near %s" % [pushed, into_wall.size(), into_wall.slice(0, 6)])
	_ok("WB4", freed > 0 and stays.is_empty(), "%d put in tight places, %d stayed there %s" % [freed, stays.size(), stays.slice(0, 6)])
	_ok("WB5", wide_fielded > 0 and bad_stand.is_empty(), "%d bodies fielded, %d wide ones, %d stand too near a wall and are not named %s" % [fielded, wide_fielded, bad_stand.size(), bad_stand.slice(0, 6)])
	_narrow_door()
	_ok("WB6", doors > 0 and kept_in.is_empty(), "%d doors opened before %d wide bodies, %d told apart anew, %d kept in by their width %s" % [doors, behind, refit, kept_in.size(), kept_in.slice(0, 6)])
	print("SUMMARY: %d passed, %d failed" % [_p, _f])
	quit(0 if _f == 0 else 1)


func _widths() -> void:
	var by := {}
	var none: Array[String] = []
	for f in DirAccess.get_files_at(DataRoot.dir().path_join("creatures")):
		var id := f.get_basename()
		var st := MonsterLook.stature(id) if f.ends_with(".json") and MonsterLook.has(id) else {}
		if st.is_empty():
			continue
		if not st.has("radius"):
			none.append(id)
			continue
		var w := DungeonPaths.width_of(clampf(float(st.radius), 0.22, 2.2))
		(by.get_or_add(w, []) as Array).append(id)
	var last := 0
	var rising := true
	for r in range(1, 23):
		var w2 := DungeonPaths.width_of(r * 0.1)
		rising = rising and w2 >= last
		last = w2
	var n := 0
	for k: int in by:
		n += (by[k] as Array).size()
		if k > DungeonPaths.TIGHT:
			print("  width %d cells: %s" % [k, by[k]])
	_ok("WB1", n > 50 and none.is_empty() and rising and DungeonPaths.width_of(0.36) == DungeonPaths.TIGHT and by.size() > 2, "%d figures in %d widths, %s without a radius" % [n, by.size(), none])


## role -> the species any faction of this kind can put there.
func _pool(th: Dictionary, kind: String) -> Dictionary:
	var out := {"guard": {}, "lair": {}, "boss": {}}
	for f: String in ((th.kinds as Dictionary)[kind].get("factions", {}) as Dictionary):
		var fac: Dictionary = (th.factions as Dictionary).get(f, {})
		var sets: Array = [fac]
		sets.append_array((fac.get("biome_swap", {}) as Dictionary).values())
		for s: Dictionary in sets:
			for role: String in out:
				for sp: Variant in s.get(role, []):
					out[role][String(sp)] = true
	return out


func _width(sp: String) -> int:
	var st := MonsterLook.stature(DungeonBestiary.creature_of(sp)) if MonsterLook.has(DungeonBestiary.creature_of(sp)) else {}
	return DungeonPaths.width_of(float(DungeonBestiary.RADIUS_M.get(sp, clampf(float(st.get("radius", 0.4)), 0.22, 2.2))))


func _level(label: String, p: Dictionary, lv: int, pool: Dictionary) -> void:
	var built := SiteDungeonBuilder.build_level(p, lv)
	for bk: Dictionary in built.get("blockers", []):
		ValleySiteDungeons.clear_blocker(built, String(bk.id))      # (what is shut keeps wide and narrow alike)
	var reach: Dictionary = SiteDungeonWalk.lint(built, p, lv, {keep_reach = true}).get("reach", {})
	var occ: Array = SiteDungeonOccupants.plan(p, lv, built, reach).get("occupants", [])
	if occ.is_empty():
		return
	var roster: Array = ValleySiteDungeons.field_roster(occ, []).roster
	var pre := DungeonBestiary.plan_data(built, reach, 1, roster)
	pre["layout"] = ValleySiteDungeons.layout_of(occ, [], pre["monster_data"])
	var b := DungeonBestiary.new()
	root.add_child(b)
	b.pre_planned = pre
	b.by_width = plant != "narrow"
	b.setup(built, reach, 1, Vector3.ZERO, Vector3.ZERO, false, roster)
	build_ms = maxf(build_ms, b.paths.build_ms)
	var t0 := Time.get_ticks_usec()
	b.paths.roomy(Vector3.ZERO, DungeonPaths.WIDEST)
	b.paths.roomy(Vector3.ZERO)
	toggle_us = maxi(toggle_us, (Time.get_ticks_usec() - t0) / 2)
	for c: Dictionary in b.cramped:
		named.append("%s %s" % [label, c])
	for r: Dictionary in b.occupants:
		fielded += 1
		var w := DungeonPaths.width_of(float(r.radius))
		if w > DungeonPaths.TIGHT and not bool(r.lurk):
			wide_fielded += 1
			if plant == "stood":
				var old := {cell = r.cell, yaw = 0.0, room_c = DungeonPaths.TIGHT}
				for t in 200:
					old.cell = b._move_clamped(old, Vector3(old.cell), Vector3(old.cell) + Vector3(3.0, 0.0, 0.0))
				r.cell = old.cell
			if not b.paths.room_at(Vector3(r.cell), w) and not b.cramped.any(func(c2: Dictionary) -> bool: return String(c2.id) == String(r.id)):
				bad_stand.append("%s %s" % [label, r.id])
	var o: Vector3i = built.get("origin", Vector3i.ZERO)
	var door := Vector3((built.get("entrance_pos", Vector3i.ZERO) as Vector3i) - o)
	var done := {}
	for r3: Dictionary in occ:
		var role := String(r3.role)
		var rid := String(r3.room_id)
		if done.has(rid + role):
			continue
		done[rid + role] = true
		var rm: Dictionary = (built.rooms as Dictionary)[rid]
		var box := [Vector3((rm.lo as Vector3i) - o), Vector3((rm.hi as Vector3i) - o)]
		var by := {}                       # width -> the species that wide
		for sp: String in pool["guard" if role == "wander" else role]:
			(by.get_or_add(_width(sp), []) as Array).append(sp)
		if role == "boss":
			(by.get_or_add(DungeonPaths.width_of(GREAT), []) as Array).append("a boss of %.2f m" % GREAT)
		for w2: int in by:
			if w2 > DungeonPaths.TIGHT:
				_walk_out("%s %s" % [label, rid], b, Vector3(r3.cell as Vector3i), box, door, w2, by[w2])
	b.free()


## A hall, a passage nine cells wide that begins with a shut door, and the way out beyond it.
func _narrow_door() -> void:
	var cols := {}
	for z in 200:
		for x in 80:
			if z < 80 or z >= 120 or (x >= 36 and x < 45):
				cols[Vector2i(x, z)] = PackedInt32Array([24])
	var b := DungeonBestiary.new()
	b.paths = DungeonPaths.build(cols)
	b._stand_cols = cols
	b._door_c = Vector3(40, 24, 180)
	b.paths.shut_door("drawn", Vector3i(34, 24, 88), Vector3i(47, 60, 92))
	var me := {id = "behind the narrow door", species = "a body", room_id = "hall", cell = Vector3(40, 24, 40), home = Vector3(40, 24, 40), lurk = false, alive = true, radius = GREAT}
	b._give_room(me)
	b.occupants.append(me)
	var had := int(me.room_c)
	var box := [Vector3.ZERO, Vector3(80, 60, 80)]
	var shut_in := _to(b, Vector3(me.cell), b._door_c, had, box)
	if plant == "deaf":
		b.paths.open_door("drawn")
	else:
		b.door_opened("drawn")
	var goes := int(me.room_c)
	var end := _to(b, Vector3(me.cell), b._door_c, goes, box)
	_ok("WB6", had == DungeonPaths.width_of(GREAT) and not bool(shut_in.out) and goes < had and float(end.left) < 2.0,
		"a door narrower than he is opens: he went as %d cells, now as %d, and comes to %.1f m of the way out" % [had, goes, float(end.left)])
	b.free()


## The level as a new save has it, every door shut; two great bodies in every room that has a pack; then the doors open.
func _doors(label: String, p: Dictionary, lv: int) -> void:
	var built := SiteDungeonBuilder.build_level(p, lv)
	if (built.get("blockers", []) as Array).is_empty():
		return
	var reach: Dictionary = SiteDungeonWalk.lint(built, p, lv, {keep_reach = true}).get("reach", {})
	var occ: Array = SiteDungeonOccupants.plan(p, lv, built, reach).get("occupants", [])
	if occ.is_empty():
		return
	var roster: Array = ValleySiteDungeons.field_roster(occ, []).roster
	var pre := DungeonBestiary.plan_data(built, reach, 1, roster)
	pre["layout"] = ValleySiteDungeons.layout_of(occ, [], pre["monster_data"])
	var b := DungeonBestiary.new()
	root.add_child(b)
	b.pre_planned = pre
	b.setup(built, reach, 1, Vector3.ZERO, Vector3.ZERO, false, roster)
	var o: Vector3i = built.get("origin", Vector3i.ZERO)
	var door := Vector3((built.get("entrance_pos", Vector3i.ZERO) as Vector3i) - o)
	var mine: Array[Dictionary] = []
	var done := {}
	for r: Dictionary in occ:
		var rid := String(r.room_id)
		if done.has(rid):
			continue
		done[rid] = true
		var rm: Dictionary = (built.rooms as Dictionary)[rid]
		for m: float in [0.7, GREAT]:
			var me := {id = "%s %s %.2f m" % [label, rid, m], species = "a body", room_id = rid, cell = Vector3(r.cell as Vector3i), home = Vector3(r.cell as Vector3i),
				lurk = false, alive = true, radius = m, box = [Vector3((rm.lo as Vector3i) - o), Vector3((rm.hi as Vector3i) - o)]}
			b._give_room(me)
			me["had"] = int(me.room_c)
			b.occupants.append(me)
			mine.append(me)
	for bk: Dictionary in built.blockers:
		doors += 1
		ValleySiteDungeons.clear_blocker(built, String(bk.id))
		if plant == "deaf":
			b.paths.open_door(String(bk.id))
		else:
			b.door_opened(String(bk.id))
	for me2: Dictionary in mine:
		if int(me2.had) <= DungeonPaths.TIGHT:
			continue
		behind += 1
		var goes := int(me2.room_c)
		if goes < int(me2.had):
			refit += 1
			print("  TOLD APART ANEW: %s, %d cells and then %d" % [me2.id, int(me2.had), goes])
		var old := _to(b, Vector3(me2.cell), door, DungeonPaths.TIGHT, me2.box)
		var new := _to(b, Vector3(me2.cell), door, goes, me2.box)
		if float(old.left) < 2.0 and float(new.left) > 3.5:
			kept_in.append("%s (as one of %d cells, %.1f m before the door of the level)" % [me2.id, goes, new.left])
	b.free()


func _to(b: DungeonBestiary, from: Vector3, to: Vector3, w: int, box: Array) -> Dictionary:
	var rec := {cell = from, yaw = 0.0, room_c = w}
	var way := {way = b.paths.way(from, to, w), i = 0}
	var out := false
	var tight := 0
	var steps := 0
	for t in TICKS:
		if not b._along(rec, way, PACE):
			break
		var c: Vector3 = rec.cell
		steps += 1
		tight += int(w > DungeonPaths.TIGHT and not b.paths.room_at(c, w))
		out = out or c.x < box[0].x or c.z < box[0].z or c.x > box[1].x or c.z > box[1].z
	return {left = Vector3(rec.cell).distance_to(to) * S, out = out, cell = rec.cell, tight = tight, steps = steps}


func _walk_out(label: String, b: DungeonBestiary, from: Vector3, box: Array, door: Vector3, w: int, who: Array) -> void:
	var paths := b.paths
	var known := b.cramped.size()
	var me := {id = label, species = ", ".join(PackedStringArray(who)), room_id = "", cell = from, home = from, lurk = false, alive = true,
		radius = (float(w) + DungeonPaths.MAN_R + 1.0) * S}
	b._give_room(me)
	var at := Vector3(me.cell)
	var goes := int(me.room_c)
	if b.cramped.size() > known:
		var c := b.cramped[known]
		(no_place.get_or_add(String(me.species), []) as Array).append("%s (goes as one of %d cells, wants %d)" % [label, int(c.has), int(c.wants)])
		w = goes
		if w <= DungeonPaths.TIGHT:
			return
	walks += 1
	var old := _to(b, at, door, DungeonPaths.TIGHT, box)
	var new := _to(b, at, door, goes, box)
	if int(new.tight) > 0:
		squeezed["%s %s" % [label, who]] = [new.tight, new.steps]
	for sp2: String in who:
		if bool(old.out) and not bool(new.out):
			(out_lost.get_or_add(sp2, []) as Array).append("%s (%.1f m before the door)" % [label, new.left])
		elif float(old.left) < 2.0 and float(new.left) > 3.5:
			(door_lost.get_or_add(sp2, []) as Array).append("%s (%.1f m before it, at %s)" % [label, new.left, Vector3i(new.cell)])
	for k in 8:
		var rec := {cell = at, yaw = 0.0, room_c = goes}
		var dir := Vector3(cos(TAU * k / 8.0), 0.0, sin(TAU * k / 8.0))
		for t in 60:
			rec.cell = b._move_clamped(rec, Vector3(rec.cell), Vector3(rec.cell) + dir * 3.0)
		pushed += 1
		if not paths.room_at(Vector3(rec.cell), w):
			into_wall.append("%s %s to side %d at %s" % [label, who[0], k, Vector3i(rec.cell)])
		# now as the old rule leaves it: shoved against that wall, and then on its way
		var shoved := {cell = at, yaw = 0.0, room_c = DungeonPaths.TIGHT}
		for t2 in 60:
			shoved.cell = b._move_clamped(shoved, Vector3(shoved.cell), Vector3(shoved.cell) + dir * 3.0)
		if paths.room_at(Vector3(shoved.cell), w):
			continue
		freed += 1
		var end := _to(b, Vector3(shoved.cell), at, w, box)
		if not paths.room_at(Vector3(end.cell), w):
			stays.append("%s %s from %s, ends at %s" % [label, who[0], Vector3i(shoved.cell), Vector3i(end.cell)])
