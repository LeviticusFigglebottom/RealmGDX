extends SceneTree
## A body goes only where it has room for its shoulders (DungeonPaths.width_of of its own radius, DungeonBestiary._move_clamped),
## and none is shut in by it. For every kind of site dungeon, `--seeds=N` plans each, every level, every room that has a
## pack: each species that kind can field there (guard, lair or boss of any of its factions) is walked by the bestiary's
## own steps from its place to the door of the level, once as narrow as a man (the old rule) and once as wide as it is.
##   WB1  the width comes from the body's own figure: every figure of the kit has one, a man's body the narrowest, wider never less
##   WB2  whoever came out of its room, or to the door of the level, by the old rule does so by the new one (else: named)
##   WB3  walked against the walls to eight sides, a wide body stops where it has room for itself
##   WB4  one that stands in a tight place (an old save, a shove) walks out of it to where it has room
##   WB6  the same walks at the step of a lord who gives ground (a frame's, 3.6 m a second): none slides to and fro before a corner for
##        ever, and with the rule against it taken out (DungeonBestiary.planted_to_and_fro) some do
##   WB5  the bodies the level really fields: each stands where it has room, or is named in `cramped`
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
var fine_stuck: Array[String] = []
var fine_was := 0
var pushed := 0
var freed := 0
var fielded := 0
var wide_fielded := 0
var build_ms := 0.0
var toggle_us := 0
var no_place: Dictionary = {}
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
				levels += 1
	if only.is_empty() or only.has("lair"):
		_pillared()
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
	_ok("WB6", fine_stuck.is_empty() and (fine_was > 0 or not only.is_empty() and not only.has("lair")), "at a frame's step %d ways go to and fro for ever (%d with the rule taken out) %s" % [fine_stuck.size(), fine_was, fine_stuck.slice(0, 6)])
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


## The hall in which a troll that owed his charge stood before the man for twenty seconds: great pillars, and corners between them and
## the rock that he does not fit into. From places all over it to places all over it.
func _pillared() -> void:
	const FIGHT := preload("res://tools/visual_audit/lord_fight.gd")
	var p := FIGHT.hall_of("lair", "wide_pillars", 3, "badlands", 240)
	if p.is_empty():
		_ok("WB6", false, "the pillared hall is not planned any more")
		return
	var pk := DbBossBook.boss_pack(p)
	var built := SiteDungeonBuilder.build_level(p, int(pk.level))
	var reach: Dictionary = SiteDungeonWalk.lint(built, p, int(pk.level), {keep_reach = true}).get("reach", {})
	var b := DungeonBestiary.new()
	root.add_child(b)
	b.setup(built, reach, 1, Vector3.ZERO, Vector3.ZERO, false, [])
	var w := DungeonPaths.width_of(GREAT)
	var o: Vector3i = built.get("origin", Vector3i.ZERO)
	var rm: Dictionary = (built.rooms as Dictionary)[String(pk.room)]
	var at: Array[Vector3] = []
	for x in range(int(rm.lo.x) - o.x + 20, int(rm.hi.x) - o.x - 20, 44):
		for z in range(int(rm.lo.z) - o.z + 20, int(rm.hi.z) - o.z - 20, 44):
			var c := b.paths.roomy(Vector3(x, float(pk.get("y", int(rm.lo.y) - o.y)), z), w)
			if c.is_finite() and not at.has(c):
				at.append(c)
	var n := 0
	for planted: bool in [false, true]:
		DungeonBestiary.planted_to_and_fro = planted
		for i in at.size():
			for k in [3, 7, 12]:
				# from a step beside the place too: he stands where the fight has brought him
				var from := b._move_clamped({cell = at[i], yaw = 0.0, room_c = w}, at[i], at[i] + Vector3(2.0, 0.0, -3.0))
				var fine := _fine(b, from, at[(i + k) % at.size()], w)
				n += 1
				if fine != "":
					fine_was += int(planted)
					if not planted:
						fine_stuck.append("pillared hall, from %s: %s" % [Vector3i(from), fine])
	DungeonBestiary.planted_to_and_fro = false
	print("  the pillared hall: %d places, %d walks" % [at.size(), n])
	b.free()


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


## Small steps along the way: "" when it got there or honestly stands still before it, else where it goes to and fro.
func _fine(b: DungeonBestiary, from: Vector3, to: Vector3, w: int) -> String:
	var rec := {cell = from, yaw = 0.0, room_c = w}
	var way := {way = b.paths.way(from, to, w), i = 0}
	var was := from
	for t in 9000:
		if not b._along(rec, way, 3.6 / 60.0 * DungeonBestiary.AI_HZ):
			return ""
		if t % 300 == 299:                        # five seconds: 18 m of steps
			if Vector3(rec.cell).distance_to(was) * S < 0.6:
				var pts: PackedVector3Array = way.way
				return "%.1f m before its end, at %s (place %d of %d: %s; fro %.0f, anew %d, room %s)" % [Vector3(rec.cell).distance_to(to) * S, Vector3i(rec.cell), way.i, pts.size(),
					Vector3i(pts[int(way.i)]) if not pts.is_empty() else null, way.get("fro", 0.0), way.get("anew", 0), b.paths.room_at(Vector3(rec.cell), w)]
			was = rec.cell
	return ""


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
	for planted: bool in [false, true]:
		DungeonBestiary.planted_to_and_fro = planted
		for turn in 2:
			var fine := _fine(b, at if turn == 0 else door, door if turn == 0 else at, goes)
			if fine != "":
				fine_was += int(planted)
				if not planted:
					fine_stuck.append("%s %s: %s" % [label, who[0], fine])
	DungeonBestiary.planted_to_and_fro = false
	for sp2: String in who:
		if bool(old.out) and not bool(new.out):
			(out_lost.get_or_add(sp2, []) as Array).append("%s (%.1f m before the door)" % [label, new.left])
		elif float(old.left) < 2.0 and float(new.left) > 3.5:
			(door_lost.get_or_add(sp2, []) as Array).append("%s (%.1f m before it, at %s)" % [label, new.left, Vector3i(new.cell)])
	var pace := DungeonBestiary.STRIDE_CELLS      # (the game's own longest step: one of 3 cells hopped a wall one cell thin into a pocket nobody walks into)
	for k in 8:
		var rec := {cell = at, yaw = 0.0, room_c = goes}
		var dir := Vector3(cos(TAU * k / 8.0), 0.0, sin(TAU * k / 8.0))
		for t in 60:
			rec.cell = b._move_clamped(rec, Vector3(rec.cell), Vector3(rec.cell) + dir * pace)
		pushed += 1
		if not paths.room_at(Vector3(rec.cell), w):
			into_wall.append("%s %s to side %d at %s" % [label, who[0], k, Vector3i(rec.cell)])
		# now as the old rule leaves it: shoved against that wall, and then on its way
		var shoved := {cell = at, yaw = 0.0, room_c = DungeonPaths.TIGHT}
		for t2 in 60:
			shoved.cell = b._move_clamped(shoved, Vector3(shoved.cell), Vector3(shoved.cell) + dir * pace)
		if paths.room_at(Vector3(shoved.cell), w):
			continue
		freed += 1
		var end := _to(b, Vector3(shoved.cell), at, w, box)
		if not paths.room_at(Vector3(end.cell), w):
			stays.append("%s %s from %s, ends at %s" % [label, who[0], Vector3i(shoved.cell), Vector3i(end.cell)])
