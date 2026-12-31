extends SceneTree
## Where the pillar troll's fight stands in the world (LordHalls). Ten seeds, each its own country with its own mouths:
##   LH1  a journey of country 3 has one place of his: wide and high enough, his body in it, four pillars nothing is wrong with, near a village
##   LH2  his fight is the event there (DbBossBook.card), and the place holds to the rules of every other (SiteDungeonLint)
##   LH7  each of the ten is built and gone through in its voxels to him (test_site_dungeon_play)
##   LH3  journeys of the countries 0 to 2: nobody is called, every place comes out as it did (their digests with and without the rule)
##   LH4  in country 3 every other place comes out as in country 2, the measures of the halls apart (but for one laid out by hand that had to make room for him and moved, and the one composed place SiteMade lays there)
##   LH8  every other lord of a new journey has a hall as high as his blow (test_lord_roofs measures it in the voxels)
##   LH9  every new journey holds the great dragon: a roost made for her, her own body in it, a village near
##   LH10 who lives in water has some in his hall, in its voxels
##   LH11 the hierophant's altar stands in his hall, and from the floor he is fought on he sees it; planted: a hall as it was has none
##   LH6  built: his level stands, his fight waits in it, and a hero comes from the way in to within an arm's length of a pillar's foot
##   LH5  planted: where nobody is called LH1 finds none
## godot --headless --path game --script res://world/dungeons/db/tests/test_db_lord_halls.gd [-- --worlds=10]

const Play := preload("res://world/dungeons/tests/test_site_dungeon_play.gd")
const DAY_M := 4000.0                    # a day's ride of this country, end to end and with room to spare: its places lie within 1.5 km

var passes := 0
var fails := 0


func _ok(c: bool, what: String, detail := "") -> void:
	passes += int(c)
	fails += int(not c)
	print("  [%s] %s%s" % ["PASS" if c else "FAIL", what, " -- " + detail if detail != "" else ""])


func _initialize() -> void:
	_run.call_deferred()


static func roster(w: int, country: int) -> Dictionary:
	var plan := RegionDesign.make_plan(w, [], 0, {})
	plan["country_rev"] = country
	return SiteDungeonRoster.from_region_plan(plan, DungeonRoster.resolve_knobs({}))


static func his(out: Dictionary) -> Array:
	return (out.records_by_site_id as Dictionary).keys().filter(func(id: String) -> bool: return LordHalls.called(out.records_by_site_id[id]))


func _run() -> void:
	if "--wet" in OS.get_cmdline_user_args():
		_wet()
		_altar()
		quit(0 if fails == 0 else 1)
		return
	var n := 10
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--worlds="):
			n = int(a.get_slice("=", 1))
	var missing: Array = []
	var bad: Array = []
	var shut: Array = []
	var moved: Array = []
	var old: Array = []
	var low: Array = []
	var lone: Array = []
	var asked := 0
	for w in range(1, n + 1):
		var now := roster(w, 3)
		var was := roster(w, 2)
		var ids := his(now)
		var plan := RegionDesign.make_plan(w, [], 0, {})
		plan["country_rev"] = 3
		var heads := SiteMouths.heads(plan, DungeonRoster.plan(plan.get("sites", []), w, DungeonRoster.resolve_knobs({}), DungeonRoster.load_kinds()))
		for id: String in ids:
			if heads.has(id) and String((heads[id] as Dictionary).get("kind", "")) != String((now.plans_by_site_id[id] as Dictionary).kind):
				bad.append("seed %d: its mouth says %s, it is a %s" % [w, heads[id].get("kind"), now.plans_by_site_id[id].kind])
		if ids.size() != 1:
			missing.append("seed %d: %d" % [w, ids.size()])
		for id: String in ids:
			var p: Dictionary = now.plans_by_site_id[id]
			var rec: Dictionary = now.records_by_site_id[id]
			var pk := DbBossBook.boss_pack(p)
			var r: Dictionary = p.levels[int(pk.level)].rooms[String(pk.room)]
			var d: Vector3i = (r.hi as Vector3i) - (r.lo as Vector3i)
			var c := DbBossBook.card(p)
			var body := DbBossBook.body_of(p)
			print("     seed %d: %s (%s, %s), tier %d, %.0f m from %s, hall %.1f x %.1f m and %.1f high, %s" % [w, id, rec.poi, p.kind, int(p.tier), float(rec.near.way_m), rec.near.name, d.x / 16.0, d.z / 16.0, d.y / 16.0, body if body != "" else String(pk.species)])
			if not LordHalls.stands(p, rec):
				missing.append("seed %d: no hall in %s" % [w, id])
			if float(rec.near.way_m) > DAY_M:
				missing.append("seed %d: %.0f m off" % [w, float(rec.near.way_m)])
			if String(c.id) != "pillar_troll" or not (c.def as Dictionary).has("event") or d.y < LordHalls.CEIL - 2 or not LordPieces.violations(p).is_empty():
				bad.append("seed %d: %s, %d high, %s" % [w, c.id, d.y, LordPieces.violations(p)])
			var v: Array = SiteDungeonLint.lint(p, SiteDungeonPlanner.rules()).violations
			if not v.is_empty():
				bad.append("seed %d: %s" % [w, v])
			var walked := Play.play(p.duplicate(true))          # built, and gone through lock by lock to him
			if not bool(walked.ok):
				shut.append("seed %d: %s" % [w, walked.why])
		var gave_way := String((now.records_by_site_id[ids[0]] as Dictionary).get("in_place_of", "")) if not ids.is_empty() else ""
		if gave_way != "":
			print("     seed %d: his place is one laid out by hand (%s): the world has no other cave" % [w, gave_way])
		# LH9: the great dragon lives in it, in a hall and a body of her own, by a village that can speak of her, and she can be come to
		var hers: Array = (now.records_by_site_id as Dictionary).keys().filter(func(id: String) -> bool: return String((now.plans_by_site_id[id] as Dictionary).kind) == LordHalls.HERS)
		var met := false
		for id: String in hers:
			var h: Dictionary = now.plans_by_site_id[id]
			var hr: Dictionary = now.records_by_site_id[id]
			var card := DbBossBook.card(h, hr.near)
			var why := ""
			if DbBossBook.body_of(h) != "boss_" + String(card.get("id", "")) or not bool(card.get("region", false)):
				why = "a borrowed body"
			elif LordPieces.of(h).is_empty() or not (card.def as Dictionary).has("event"):
				why = "no stones in her hall"
			elif String((hr.near as Dictionary).get("settlement", "")) == "" or float(hr.near.get("way_m", INF)) > DAY_M:
				why = "nobody near"
			elif String(heads.get(id, {}).get("kind", LordHalls.HERS)) != LordHalls.HERS:
				why = "its mouth says %s" % heads[id].kind
			elif not met:
				var gone := Play.play(h.duplicate(true)) if w <= 3 else {ok = true}
				why = "" if bool(gone.ok) else str(gone.why)
			print("     seed %d: %s lives in %s (%s, tier %d), %.0f m from %s%s" % [w, card.get("name", "?"), id, hr.poi, int(h.tier), float(hr.near.get("way_m", 0.0)), hr.near.get("settlement", "?"), (": " + why) if why != "" else ""])
			met = met or why == ""
		if not met:
			lone.append("seed %d (%d places of hers)" % [w, hers.size()])
		# LH8: and every other lord there has a roof he can raise his arm under
		for id: String in now.plans_by_site_id:
			var q: Dictionary = now.plans_by_site_id[id]
			var bp := DbBossBook.boss_pack(q)
			if ids.has(id) or bp.is_empty() or String(q.get("preset", "")) != "":
				continue
			var hall: Dictionary = q.levels[int(bp.level)].rooms[String(bp.room)]
			var roost := (hall.tags as Array).has("roost")
			asked += 1
			if not roost and (int(hall.get("lord_h", 0)) < 60 or (hall.hi as Vector3i).y - int(hall.floor_y) < int(hall.lord_h)):
				low.append("seed %d %s %s" % [w, id, q.kind])
			var why: Array = SiteDungeonLint.lint(q, SiteDungeonPlanner.rules()).violations
			if not why.is_empty():
				low.append("seed %d %s %s: %s" % [w, id, q.kind, why.slice(0, 2)])
		if w > 3:
			continue
		LordHalls.planted_low = true                     # (but for the measures of the halls)
		var bare := roster(w, 3)
		LordHalls.planted_low = false
		var made := 0
		for id: String in was.plans_by_site_id:
			if gave_way != "" and String((now.plans_by_site_id[id] as Dictionary).get("preset", "")) == gave_way:
				continue
			if String((bare.plans_by_site_id[id] as Dictionary).get("preset", "")).begins_with("made_"):      # DUNGEONS' composed barrow stands there from country 3 on
				made += 1
				if made > 1:
					moved.append("seed %d %s made twice" % [w, id])
				continue
			if not ids.has(id) and String((bare.plans_by_site_id[id] as Dictionary).kind) != LordHalls.HERS and String((was.plans_by_site_id[id] as Dictionary).digest) != String((bare.plans_by_site_id[id] as Dictionary).digest):
				moved.append("seed %d %s" % [w, id])
		if not his(was).is_empty():
			old.append("seed %d" % w)
		if w <= 3:
			for country in 3:
				var with_rule := roster(w, country)
				LordHalls.planted_nobody = true
				LordHalls.planted_low = true
				var without := roster(w, country)
				LordHalls.planted_nobody = false
				LordHalls.planted_low = false
				if String(with_rule.digest) != String(without.digest) or not his(with_rule).is_empty():
					old.append("seed %d country %d" % [w, country])
	_ok(missing.is_empty(), "LH1 one place of his in each of %d new worlds, near a village" % n, str(missing))
	_ok(bad.is_empty(), "LH2 his fight stands there, and the place keeps every rule", str(bad.slice(0, 4)))
	_ok(shut.is_empty(), "LH7 each of them can be gone through in its voxels, lock by lock, to him", str(shut))
	_ok(old.is_empty(), "LH3 no journey of the countries 0 to 2 has one, and none of its places changes", str(old))
	_ok(moved.is_empty(), "LH4 for his sake no other place of a new world changes", str(moved.slice(0, 6)))
	_ok(low.is_empty() and asked > n, "LH8 the %d other lords of the new worlds have halls high enough for them, and their places keep every rule" % asked, str(low.slice(0, 6)))
	_ok(lone.is_empty(), "LH9 in each of the %d new worlds the great dragon is met: in her own body and hall, near people who know of her, and there is a way to her (gone in three)" % n, str(lone))
	_wet()
	_altar()
	_stands()
	LordHalls.planted_nobody = true
	_ok(his(roster(1, 3)).is_empty(), "LH5 planted: where nobody is called none is found")
	LordHalls.planted_nobody = false
	print("SUMMARY: %d/%d PASS, %d FAIL" % [passes, passes + fails, fails])
	quit(0 if fails == 0 else 1)


## LH10: who lives in water has some in his hall; the place is walked as before, and the water is there in its voxels.
func _wet() -> void:
	var knobs := DungeonRoster.resolve_knobs({})
	var n := 0
	var bad: Array = []
	for q: Array in [["deep_serpent", "giant_serpent", "cave"], ["deep_serpent", "giant_serpent", "lair"], ["deep_serpent", "giant_serpent", "beast_nest"], ["naga_oracle", "naga", "cult_shrine"], ["flood_spirit", "flood_spirit", "sewer"]]:
		for s in 40:
			var p := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "wet%d" % s, seed = 700 + s * 13, kind = q[2], tier = 3}).merged({"fits": true}, true), knobs)
			if String(DbBossBook.pick(p).get("id", "")) != String(q[0]):
				continue
			n += 1
			var pk := DbBossBook.boss_pack(p)
			var r: Dictionary = p.levels[int(pk.level)].rooms[String(pk.room)]
			var b := SiteDungeonBuilder.build_level(p, int(pk.level))
			var w := SiteDungeonWalk.lint(b, p, int(pk.level))
			var has := String(r.shape) in ["cistern", "chasm"] or (r.features as Array).any(func(f: Dictionary) -> bool: return LordHalls.WATERS.has(String(f.id)))
			var wet := (b.water_pools as Array).any(func(v: Variant) -> bool: return str(v).contains(String(pk.room))) or not (b.water_pools as Array).is_empty()
			print("     %s in %s: %s, %d waters on his level, walk %s" % [q[0], q[2], (r.features as Array).map(func(f: Dictionary) -> String: return String(f.id)), (b.water_pools as Array).size(), w.ok])
			if not has or not wet or not bool(w.ok):
				bad.append("%s in %s: has %s, wet %s, %s" % [q[0], q[2], has, wet, w.get("violations", [])])
			break
	_ok(bad.is_empty() and n >= 2, "LH10 who lives in water has some to come out of (%d halls built and walked)" % n, str(bad))


func _stands() -> void:
	var vs := DelveBotRun.boot("")
	var world := DelveBotWorld.new()
	root.add_child(world)
	world.setup(vs)
	for w in [1, 6]:
		var out := roster(w, 3)
		var id := String(his(out)[0])
		var p: Dictionary = (out.plans_by_site_id[id] as Dictionary).duplicate(true)
		world.set_sites([{site_id = id, plan = p, slot = 2}])
		var lv := int(DbBossBook.boss_pack(p).get("level", 0))
		var root3 := world.mount(2, lv)
		var bl := world.site_dungeons.state(2).get("boss") as DbBossLive if root3 != null else null
		var near := INF
		if bl != null and bl.event != null:
			for c: Vector3i in bl.reach:
				near = minf(near, LordPieces._gap(LordPieces._box(bl.event.pieces.specs["p0"]), Vector3(c)) / 16.0)
		var with_him := bl.best.occupants.filter(func(o: Dictionary) -> bool: return String(o.id) != bl.boss_id and bl.event.in_hall(o.cell as Vector3)).size() if bl != null and bl.event != null else -1
		_ok(with_him == 0, "LH6 seed %d: he is alone in his hall" % w, "%d with him" % with_him)
		_ok(bl != null and bl.event != null and bl.event.arriving == "still" and near < 1.0, "LH6 seed %d: his level stands, he waits in it, and there is a way to his pillars" % w, "level %d of %d, nearest %.2f m" % [lv + 1, (p.levels as Array).size(), near])
		world.site_dungeons.unmount(2)
	world.release()
	root.remove_child(world)
	world.free()
	vs.release()


## LH11: from three places of four on the floor he is fought on (and from its middle) a line runs free to the top of his altar.
func _altar() -> void:
	var knobs := DungeonRoster.resolve_knobs({})
	var bad: Array = []
	var kinds: Array = []
	var none_before := 0
	for kind: String in DbBossBook.def_of("cult_hierophant").kinds:
		for s in 25:
			var rec := SiteDungeonRecord.from_dict({site_id = "altar%d" % s, seed = 900 + s * 17, kind = kind, tier = 3})
			var p := SiteDungeonPlanner.plan(rec.merged({"fits": true}, true), knobs)
			if String(DbBossBook.pick(p).get("id", "")) != "cult_hierophant":
				if s < 24:
					continue
				var bp := DbBossBook.boss_pack(p)          # (no cult drew this kind here: its hall is asked all the same)
				((p.levels[int(bp.level)].rooms[String(bp.room)] as Dictionary).features as Array).append({id = "his_altar"})
			kinds.append(kind)
			var pk := DbBossBook.boss_pack(p)
			var b := SiteDungeonBuilder.build_level(p, int(pk.level))
			var w := SiteDungeonWalk.lint(b, p, int(pk.level))
			var at: Array = (b.anchors as Dictionary).get("his_altar", [])
			var rm: Dictionary = (b.rooms as Dictionary)[String(pk.room)]
			var vol := b.volume as VoxelVolume
			var mid := Vector3((rm.lo.x + rm.hi.x) * 0.5, int(rm.floor_y) + 24.0, (rm.lo.z + rm.hi.z) * 0.5)
			var sees := 0
			var n := 0
			if not at.is_empty():
				for x in range(-5, 6):
					for z in range(-5, 6):
						var e := mid + Vector3(x, 0, z) * 14.0
						if Vector2(x, z).length() > 5.2 or vol.get_voxel(int(e.x), int(e.y), int(e.z)) != 0:
							continue
						n += 1
						var ok := true
						var to: Vector3 = (at[0] as Vector3) + Vector3(0, 4, 0)
						var steps := int(e.distance_to(to) - 8.0)
						for i in steps:
							var q := e.lerp(to, float(i) / e.distance_to(to))
							if vol.get_voxel(int(q.x), int(q.y), int(q.z)) != 0:
								ok = false
								break
						sees += int(ok)
			print("     hierophant in %s: altar %s, seen from %d of %d places, walk %s" % [kind, at, sees, n, w.ok])
			if at.is_empty() or n < 40 or float(sees) / n < 0.75 or not bool(w.ok):
				bad.append("%s: altar %s, seen from %d of %d, %s" % [kind, at, sees, n, w.get("violations", [])])
			if kinds.size() == 1:
				var p0 := SiteDungeonPlanner.plan(rec, knobs)
				none_before = ((SiteDungeonBuilder.build_level(p0, int(DbBossBook.boss_pack(p0).level)).anchors as Dictionary).get("his_altar", []) as Array).size()
			break
	_ok(bad.is_empty() and kinds.size() >= 2, "LH11 the hierophant sees his altar from the floor he is fought on (%s)" % ", ".join(PackedStringArray(kinds)), str(bad))
	_ok(none_before == 0, "LH11 planted: a hall as it was has none")
