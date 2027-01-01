extends SceneTree
## A dragon's roost, the hand-laid last level a kind asks for with "last_style": "roost" (SiteLayouts._roost,
## SiteDressingRoost). The lair stands in for whichever kind asks. Over SEEDS plans:
##   RO1  the plan lints clean, only its last level is a roost, and a kind below its "min_tier" is not drawn
##   RO2  the level walks clean and keeps its sizes: 26 m of clear floor, the ways a dungeon keeps
##   RO3  18 m of air over the middle and the sky over that; a ledge to sleep on 5 to 8 m up, with room over it
##   RO4  two boulders or more between the way in and the open floor, 2 to 3.5 m high, and gold under the ledge
##   RO5  planted: a post in the middle of the floor is reported, and so is a beam across the lens
##   RO6  nobody is posted where the way in comes down, and the dens beside it are held; planted: without its "quiet" somebody is
##   RO7  who has slain it need not walk back: a lift goes up from the roost to the way in (that it is reached on foot is RO2's walk)
##   RO8  a riddle's great thing in the middle of a room leaves the room's marked spot beside it, where a man can come (planted: buried)
## godot --headless --path game --script res://world/dungeons/tests/test_dungeon_roost.gd [-- seeds=8]

var _p := 0
var _f := 0


func _ok(id: String, ok: bool, what: String) -> void:
	print("  [%s] [%s] %s" % ["PASS" if ok else "FAIL", id, what])
	_p += int(ok)
	_f += int(not ok)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var seeds := 8
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seeds="):
			seeds = int(a.trim_prefix("seeds="))
	var th: Dictionary = SiteDungeonPlanner.theme_kinds().duplicate(true)
	(th.kinds.lair as Dictionary)["last_style"] = "roost"
	(th.kinds.lair as Dictionary)["min_tier"] = 3
	var knobs := DungeonRoster.resolve_knobs({})
	var low := 0
	var high := 0
	for i in 60:
		for tier: int in [1, 4]:
			var q := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "k%d" % i, seed = 40 + i, kind = "", poi = "monster_lair", tier = tier, biome = "mixed_forest"}),
				knobs, SiteDungeonPlanner.rules(), th)
			low += int(tier == 1 and String(q.kind) == "lair")
			high += int(tier == 4 and String(q.kind) == "lair")
	_ok("RO1", low == 0 and high > 0, "of 60 monster lairs %d are the kind at tier 1 (it asks for 3), %d at tier 4" % [low, high])
	# a roost is never the whole place: the smallest one has a way to it, and where only one level is asked for there is none
	for one: bool in [false, true]:
		var kn: Dictionary = knobs.duplicate(true)
		if one:
			kn["depth"] = [1, 1]
		var small := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "s", seed = 1000, kind = "lair", size = "hold", tier = 1, biome = "badlands"}),
			kn, SiteDungeonPlanner.rules(), th)
		var fine := SiteDungeonLint.lint(small, SiteDungeonPlanner.rules())
		var sts: Array = (small.levels as Array).map(func(l: Dictionary) -> String: return String(l.style))
		_ok("RO1", bool(fine.ok) and sts.size() == (1 if one else 2) and sts.has("roost") != one, "tier 1%s: %s %s" % [", one level at most" if one else "", str(sts), str(fine.violations)])
	_landing(knobs, th)
	_spot_beside(knobs)
	for s in seeds:
		var p := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "r%d" % s, seed = 700 + s * 37, kind = "lair", tier = 3 + s % 4, biome = "badlands"}),
			knobs, SiteDungeonPlanner.rules(), th)
		var n: int = (p.levels as Array).size() - 1
		var lint := SiteDungeonLint.lint(p, SiteDungeonPlanner.rules())
		var styles: Array = (p.levels as Array).map(func(l: Dictionary) -> String: return String(l.style))
		_ok("RO1", bool(lint.ok) and styles[n] == "roost" and styles.count("roost") == 1, "seed %d tier %d: %s %s" % [s, int(p.tier), str(styles), str(lint.violations)])
		var t0 := Time.get_ticks_msec()
		var b := SiteDungeonBuilder.build_level(p, n)
		var ms := Time.get_ticks_msec() - t0
		var walk := SiteDungeonWalk.lint(b, p, n)
		var sp := DungeonSpace.check(b, p, n)
		var boss := String(p.mission.boss.room)
		var row: Dictionary = (sp.rooms as Dictionary).get(boss, {})
		_ok("RO2", bool(walk.ok) and (sp.violations as Array).is_empty() and int(row.get("clear", 0)) >= DungeonSpace.ROOST_R,
			"seed %d: clear %.1f m across, built in %d ms, walk %s space %s" % [s, float(int(row.get("clear", 0))) / 8.0, ms, str(walk.get("violations", [])).left(200), str(sp.violations).left(200)])
		var vol: VoxelVolume = b.volume
		var rm: Dictionary = b.rooms[boss]
		var fy := int(rm.floor_y) - (b.get("origin", Vector3i.ZERO) as Vector3i).y
		var an: Dictionary = b.anchors
		var mid := Vector3i((an.crater[0] as Vector3).x, fy, (an.crater[0] as Vector3).z)
		var bed := Vector3i(an.ledge[0] as Vector3)
		var litter := 0                        # (stones of the fallen roof lie about the middle, none over half a metre)
		while litter < 8 and vol.get_voxel(mid.x, mid.y + litter, mid.z) != 0:
			litter += 1
		var air := _air(vol, mid + Vector3i(0, litter, 0)) + litter
		var over := _air(vol, bed + Vector3i(0, 1, 0))
		var up := float(_floor(vol, bed + Vector3i(0, 20, 0)) - fy) / 16.0
		_ok("RO3", air >= DungeonSpace.ROOST_H and air >= vol.get_size().y - fy - 2 and up >= 5.0 and up <= 8.0 and over >= 80,
			"seed %d: %.1f m of air to the sky; the ledge %.1f m up with %.1f m over it" % [s, float(air) / 16.0, up, float(over) / 16.0])
		var tall: Array = (an.cover as Array).map(func(v: Vector3) -> float: return float(_top(vol, Vector3i(v), fy) - fy) / 16.0)
		var gold: Array = (b.pal as VoxelPalette).groups[&"gold"]
		var coins := 0
		for z in range(int((an.hoard[0] as Vector3).z) - 40, int((an.hoard[0] as Vector3).z) + 40, 3):
			for x in range(mid.x - 160, mid.x + 160, 3):
				coins += int(gold.has(vol.get_voxel(x, fy + 2, z)))
		_ok("RO4", tall.size() >= 2 and tall.all(func(h: float) -> bool: return h >= 2.0 and h <= 3.6) and coins > 200, "seed %d: boulders %s m high, %d of the hoard's columns gold" % [s, str(tall), coins])
		var out: Dictionary = p.mission.shortcut
		var points: Dictionary = b.link_points
		var link := String(out.get("link", "-"))
		_ok("RO7", String(out.get("from_room", "")) == boss and String(out.get("to_room", "")) == String((p.levels as Array)[0].entry) and points.has(link),
			"seed %d: from the roost a %s goes up to the way in, at %s from its middle" % [s, str(out.get("kind", "nothing")), str(Vector3i(points.get(link, Vector3i.ZERO)) - mid)])
		if s == 0:
			vol.fill_box(mid + Vector3i(40, 0, 40), mid + Vector3i(52, 60, 52), 1)
			var post := DungeonSpace.check(b, p, n)
			vol.fill_box(mid + Vector3i(40, 0, 40), mid + Vector3i(52, 60, 52), 0)
			vol.fill_box(mid + Vector3i(-240, 34, 0), mid + Vector3i(240, 38, 6), 1)
			var beam := DungeonSpace.check(b, p, n)
			_ok("RO5", not (post.violations as Array).is_empty() and not (beam.violations as Array).is_empty(), "planted: %s; %s" % [str(post.violations).left(120), str(beam.violations).left(120)])
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_p, _p + _f, _f])
	quit(1 if _f > 0 else 0)


func _landing(knobs: Dictionary, th: Dictionary) -> void:
	var met := 0
	var held := 0
	var planted := 0
	for i in 40:
		var p := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "q%d" % i, seed = 2000 + i * 13, kind = "lair", tier = 1 + i % 6, biome = "badlands"}),
			knobs, SiteDungeonPlanner.rules(), th)
		var last: Dictionary = (p.levels as Array).back()
		if String(last.style) != "roost":
			continue
		var at := func(packs: Array, own: bool) -> int:
			return packs.filter(func(k: Dictionary) -> bool: return int(k.level) == int(last.index) and (String(k.room) == String(last.entry)) == own and String(k.role) != "boss").size()
		met += int(at.call(p.occupants.packs, true))
		held += int(at.call(p.occupants.packs, false))
		(last.rooms[String(last.entry)].tags as Array).clear()
		SiteDungeonPlanner._occupants(p, th.kinds.lair, th, SiteRng.new(i, 7), SiteDungeonPlanner.rules())
		planted += int(at.call(p.occupants.packs, true))
	_ok("RO6", met == 0 and held > 0, "40 roosts: %d packs on the landing, %d in the dens beside it" % [met, held])
	_ok("RO6", planted > 0, "planted: without its \"quiet\", %d packs on the landing" % planted)


func _air(vol: VoxelVolume, at: Vector3i) -> int:
	var n := 0
	while at.y + n < vol.get_size().y and vol.get_voxel(at.x, at.y + n, at.z) == 0:
		n += 1
	return n


func _floor(vol: VoxelVolume, at: Vector3i) -> int:
	var y := at.y
	while y > 0 and vol.get_voxel(at.x, y - 1, at.z) == 0:
		y -= 1
	return y


func _top(vol: VoxelVolume, at: Vector3i, fy: int) -> int:
	var y := fy
	for dz in range(-12, 13, 4):
		for dx in range(-12, 13, 4):
			var q := fy
			while vol.get_voxel(at.x + dx, q, at.z + dz) != 0:
				q += 1
			y = maxi(y, q)
	return y


## The great dragon's own place in the first world (site_11): the hall of the burnt army has a riddle in its middle.
func _spot_beside(knobs: Dictionary) -> void:
	for planted: bool in [false, true]:
		SitePuzzlePieces.planted_buried = planted
		var p := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "site_11", seed = 95128562, kind = "dragon_roost", tier = 3}), knobs)
		var b := SiteDungeonBuilder.build_level(p, 0)
		SitePuzzlePieces.lay(b, p, 0)
		var why: Array = SiteDungeonWalk.lint(b, p, 0).violations
		_ok("RO8", why.is_empty() != planted, "%s %s" % ["planted: the spot lies under it" if planted else "every marked spot can be come to", str(why).left(200)])
	SitePuzzlePieces.planted_buried = false
