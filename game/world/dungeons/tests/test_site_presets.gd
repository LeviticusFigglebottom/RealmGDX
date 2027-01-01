extends SceneTree
## The dungeons laid out by hand (SitePreset, docs/cloud/db/HANDMADE.md), each proved to the same rules as a generated one
## and to its author's promises (SitePresetProof):
##   P0  the index and every document load; ids, kinds and sizes: one den, two holds, two delves, one deep delve, six kinds
##   P1  the plan lint, the judge, the ways' sizes, a loop for every pack, the puzzles by the solver, fair clues, the boss
##       meant, the relic in the hoard, every room furnished, words for every line, over several seeds and biomes
##   P2  every level builds; the walk lint, room to fight, the end seen from the beginning
##   PS  the four whose story goes down are come down into: the way into the boss's room lies 24 to 40 voxels over the
##       floor he is fought on, by steps 48 or wider with risers of 4, 44 clear over them; the clear disc of 96 beside
##       them; no place in the room, on foot or by a jump, out of his reach; no room above cut into. The other two are level
##   P3  played from the mouth to the boss and out with every door shut until it is opened, then every secret, then saved
##       and loaded; the way out from the boss is short
##   P4  no two are alike in plan
##   P5  the same record gives the same plan; worker threads give the same plan; a record without a preset is untouched
##   P6  over many worlds: at most one of each in a world, only where it fits, the same every time, a site's choice never
##       changed by a site after it, generated dungeons fill the rest, the region plan's own digest untouched
##   P7  on no list before it is spoken of; spoken of near by; then known; its relic works through the existing hooks
##   P8  another way round (one step of the main way or more without a key, two in a delve, four in the deep one), and one
##       thing it is remembered by, that has something to do there (SiteOwnThings)
##   P9  a journey saved before 2026-12-23 (when P8's ways and things were laid in) stands on the same rooms, locks, hidden
##       doors and packs: every id of then is the same thing now
##   F*  a planted fault for each check, and each is caught
## `-- --ids=a,b` proves only those; `-- --quick` leaves out P2 and P3 (the voxels).

const RegionPlanner := preload("res://world/region/region_planner.gd")
const RegionPlan := preload("res://world/region/region_plan.gd")
const RegionPlanInputs := preload("res://world/region/region_plan_inputs.gd")
const GO_DOWN := ["tower_downward", "last_shift", "drowned_choir", "house_that_counts"]
const WATCHDOG_S := 1500.0

var _pass := 0
var _fail := 0
var _t0 := 0


func _ok(ok: bool, id: String, what: String, got := "") -> void:
	print("  [%s] [%s] %s%s" % ["PASS" if ok else "FAIL", id, what, (" -- " + got) if got != "" else ""])
	if ok:
		_pass += 1
	else:
		_fail += 1


func _initialize() -> void:
	_t0 = Time.get_ticks_msec()
	create_timer(WATCHDOG_S).timeout.connect(func() -> void:
		print("  [FAIL] watchdog: the test did not end")
		quit(1))
	call_deferred("_run")


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var ids: Array = SitePreset.ids()
	for a: String in args:
		if a.begins_with("--ids="):
			ids = Array(a.substr(6).split(","))
	print("=== DUNGEONS LAID OUT BY HAND (%d) ===" % ids.size())
	_documents()
	var plans := {}
	for id: String in ids:
		plans[id] = SitePresetProof.plan_for(id)
	_plans(ids)
	var built_first: Array = []
	if not args.has("--quick"):
		for id2: String in ids:
			var b := _voxels(id2, plans[id2])
			if built_first.is_empty():
				built_first = b
	_alike(ids, plans)
	_same(ids, plans)
	_ways_and_things(ids, plans)
	_worlds()
	_ways()
	_heard(ids, plans)
	_planted(plans[ids[0]], built_first)
	print("SUMMARY: %d/%d PASS, %d FAIL, %.1f s" % [_pass, _pass + _fail, _fail, (Time.get_ticks_msec() - _t0) / 1000.0])
	quit(1 if _fail > 0 else 0)


func _documents() -> void:
	var sizes := {}
	var kinds := {}
	var miss: Array = []
	for id: String in SitePreset.ids():
		var D := SitePreset.doc(id)
		if String(D.get("id", "")) != id or String(D.get("format", "")) != "realm-site-preset":
			miss.append(id)
			continue
		sizes[String(D.size)] = int(sizes.get(String(D.size), 0)) + 1
		kinds[String(D.kind)] = true
	_ok(miss.is_empty() and SitePreset.ids().size() == 6, "P0a", "six documents load by their ids", str(miss))
	_ok(sizes == {"den": 1, "hold": 2, "delve": 2, "deep_delve": 1}, "P0b", "one den, two holds, two delves, one deep delve", str(sizes))
	_ok(kinds.size() == SitePreset.ids().size(), "P0c", "every one of another kind", str(kinds.keys()))


func _plans(ids: Array) -> void:
	for id: String in ids:
		var bad: Array = []
		for s: Array in [[4242, "mixed_forest"], [7, "taiga"], [900001, "witchwood"], [31337, "highland_moor"]]:
			for f: Variant in SitePresetProof.plan_faults(SitePresetProof.plan_for(id, int(s[0]), String(s[1]))):
				bad.append("%d: %s" % [int(s[0]), str(f)])
		_ok(bad.is_empty(), "P1:" + id, "lint, judge, ways, loops, puzzles, clues, boss, relic, furnishing and words, four seeds", str(bad.slice(0, 5)))


func _voxels(id: String, p: Dictionary) -> Array:
	var t := Time.get_ticks_msec()
	var built := SitePresetProof.build(p)
	var w := SitePresetProof.walk_faults(p, built)
	_ok(w.is_empty(), "P2a:" + id, "every level builds and walks, every dweller stands in his own room", str(w.slice(0, 5)))
	var s := SitePresetProof.space_faults(p, built)
	_ok(s.is_empty(), "P2b:" + id, "room to fight, clear height, ways wide enough, after dressing", str(s.slice(0, 5)))
	_ok(SitePresetProof.view_faults(p, built).is_empty(), "P2c:" + id, "the boss's room is seen from the way in", "%d places" % SitePresetProof.sight(p, built[0]))
	var st := SitePresetProof.steps_of(p, built)
	var said := "%d down, %d wide, risers %d, %d high, disc %d, %d stands (%d off the walked floor), %d out of his reach" % [int(st.fall), int(st.w), int(st.riser), int(st.head),
		int(st.disc), int(st.stands), int(st.jumped), int(st.safe)]
	if GO_DOWN.has(id):
		_ok((st.faults as Array).is_empty(), "PSa:" + id, "one comes down into the boss's room by steps, and nobody is out of his reach", "%s %s" % [said, str(st.faults) if not (st.faults as Array).is_empty() else ""])
		_steps_planted(id, p, built, st)
	else:
		_ok(int(st.fall) == 0 and int(st.safe) == 0, "PSb:" + id, "this one is gone into level, and nobody is out of his reach", "%d stands (%d off the walked floor)" % [int(st.stands), int(st.jumped)])
	var r := SitePresetProof.play(p, built)
	_ok(bool(r.ok), "P3a:" + id, "played from the mouth to the boss and out behind shut doors, puzzles by their own moves, then every secret, saved and loaded",
		str((r.why as Array).slice(0, 5)) if not bool(r.ok) else "%d locks, puzzle moves %s, %d rounds, %.1f s" % [int(r.locks), str((r.puzzles as Dictionary).values()), int(r.rounds), (Time.get_ticks_msec() - t) / 1000.0])
	var k := SiteJudge.walks(p)
	_ok(int(k.out) == 1, "P3b:" + id, "one door from the boss back to the way in", "rooms in %d, out %d, all the way back %d" % [int(k["in"]), int(k.out), int(k.back)])
	return built


func _alike(ids: Array, plans: Dictionary) -> void:
	var worst := 0.0
	var pair := ""
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var a := SitePresetProof.alike(plans[ids[i]], plans[ids[j]])
			if a > worst:
				worst = a
				pair = "%s / %s" % [ids[i], ids[j]]
	_ok(worst < 0.35, "P4", "no two are alike in plan", "nearest pair %s, %.2f" % [pair, worst])


func _same(ids: Array, plans: Dictionary) -> void:
	var same := true
	for id: String in ids:
		same = same and String(SitePresetProof.plan_for(id).digest) == String((plans[id] as Dictionary).digest)
	var res: Array = []
	res.resize(ids.size())
	var grp := WorkerThreadPool.add_group_task(func(j: int) -> void:
		res[j] = String(SitePresetProof.plan_for(String(ids[j])).digest), ids.size(), -1, true, "preset plans")
	WorkerThreadPool.wait_for_group_task_completion(grp)
	for j in ids.size():
		same = same and res[j] == String((plans[ids[j]] as Dictionary).digest)
	_ok(same, "P5a", "the same record gives the same plan, on the main thread and on workers")
	var knobs := DungeonRoster.resolve_knobs({})
	var rec := SiteDungeonRecord.from_dict({site_id = "g", seed = 77, kind = "cave", tier = 2, biome = "mixed_forest"})
	var g0 := SiteDungeonPlanner.plan(rec, knobs)
	rec["preset"] = "no_such_place"
	var g1 := SiteDungeonPlanner.plan(rec, knobs)
	_ok(not g0.has("preset") and String(g0.digest) == String(g1.digest), "P5b", "a record with no preset, or one the theme does not have, is planned as ever")


func _worlds() -> void:
	var knobs := DungeonRoster.resolve_knobs({})
	var seen := {}
	var most := 0
	var gen := 0
	var laid := 0
	var bad: Array = []
	for ws in range(1, 9):
		var region: Dictionary = RegionPlanner.plan(RegionPlanInputs.build(ws, RegionPlanInputs.demo_settlements(), 0, {}))
		var before := String(region.get("digest", ""))
		var r := SiteDungeonRoster.from_region_plan(region, knobs)
		if String(region.get("digest", "")) != before or not RegionPlan.verify_digest(region):
			bad.append("world %d: the region plan's digest moved" % ws)
		if String(SiteDungeonRoster.from_region_plan(region, knobs).digest) != String(r.digest):
			bad.append("world %d: not the same twice" % ws)
		var n := _count(r, seen, bad, ws)
		most = maxi(most, n[0])
		laid += n[1]
		gen += n[2]
	_ok(bad.is_empty(), "P6a", "eight real regions: at most one of each a world, only where it fits, the same twice, the region's own digest untouched",
		str(bad.slice(0, 4)) if not bad.is_empty() else "%d laid by hand, %d generated, seen %s" % [laid, gen, str(seen)])
	_ok(gen > laid and laid > 0, "P6b", "generated dungeons fill the rest", "%d of %d" % [gen, gen + laid])
	# many made-up rosters: every POI the presets name, every depth
	var pois := {}
	for id: String in SitePreset.ids():
		for q: Variant in (SitePreset.doc(id).place as Dictionary).pois:
			pois[String(q)] = true
	var pl: Array = pois.keys()
	pl.sort()
	var stood := {}
	var twice := 0
	var moved := 0
	for ws2 in range(1, 61):
		var recs: Array = []
		var R := SiteRng.new(ws2, 0x77)
		for i in 9:
			recs.append(SiteDungeonRecord.from_dict({site_id = "w%d_%d" % [ws2, i], seed = R.i(1, 1 << 28), poi = R.pick(pl), tier = R.i(1, 3), biome = "mixed_forest"}))
		var c := SitePreset.choose(recs, ws2)
		var got := {}
		for v: Variant in c.values():
			twice += int(got.has(v))
			got[v] = true
			stood[v] = int(stood.get(v, 0)) + 1
		var part := SitePreset.choose(recs.slice(0, 5), ws2)
		for i2 in 5:
			moved += int(c.get("w%d_%d" % [ws2, i2], "") != part.get("w%d_%d" % [ws2, i2], ""))
	_ok(twice == 0 and moved == 0 and stood.size() == SitePreset.ids().size(), "P6c", "sixty worlds of nine mouths: never two of one, a later site never changes an earlier one's, every one stands somewhere", str(stood))


## From number 5 on the near dungeons are the easy ones; a plan without ways is dealt as ever.
func _ways() -> void:
	var knobs := DungeonRoster.resolve_knobs({})
	var near := 0.0
	var far := 0.0
	var strong := 0
	var bad: Array = []
	var bare := 0
	for ws in range(1, 13):
		var region: Dictionary = RegionPlanner.plan(RegionPlanInputs.build(ws, RegionPlanInputs.demo_settlements(), 0, {}))
		var was := SiteDungeonRoster.from_region_plan(region, knobs)
		var told := region.duplicate(true)
		SiteDungeonRoster.tell_ways(told)
		var r := SiteDungeonRoster.from_region_plan(told, knobs)
		var recs: Array = (r.records_by_site_id as Dictionary).values()
		recs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("way_rank", -1)) < int(b.get("way_rank", -1)))
		var drawn: Array = (was.records_by_site_id as Dictionary).values().map(func(x: Dictionary) -> int: return int(x.tier))
		var dealt: Array = recs.map(func(x: Dictionary) -> int: return int(x.tier))
		drawn.sort()
		var sorted := dealt.duplicate()
		sorted.sort()
		if drawn != sorted:
			bad.append("world %d: other tiers than were drawn" % ws)
		bare += int((was.records_by_site_id as Dictionary).values().any(func(x: Dictionary) -> bool: return x.has("way_rank")))
		var last := -9
		for i in recs.size():
			var t := int((r.plans_by_site_id[String(recs[i].site_id)] as Dictionary).tier)
			if t >= SitePreset.STRONG:
				strong += 1
				if i * 2 < recs.size() or i - last <= SitePreset.STRONG_APART:
					bad.append("world %d: a tier %d as number %d of %d by the way, the last strong one number %d" % [ws, t, i + 1, recs.size(), last + 1])
				last = i
			if i * 2 < recs.size():
				near += float(dealt[i])
			else:
				far += float(dealt[i])
	_ok(bad.is_empty() and strong > 0, "P6d", "twelve worlds dealt by the way from home: the tiers drawn, no strong place in the nearer half, no two together", "%d strong; %s" % [strong, str(bad.slice(0, 4))])
	_ok(far > near * 1.3 and bare == 0, "P6e", "the far half is the deeper one, and a plan without ways is dealt as ever", "near %.0f far %.0f" % [near, far])
	var D := SitePreset.doc("drowned_choir")
	var rec := SiteDungeonRecord.from_dict({poi = "sunken_temple", tier = 3, biome = "mixed_forest"})
	var as_ever := SitePreset.fit(D, rec)
	rec["way_of"] = 12
	rec["way_rank"] = 5
	var at_near := SitePreset.fit(D, rec)
	rec["way_rank"] = 6
	_ok(as_ever > 0.0 and at_near == 0.0 and SitePreset.fit(D, rec) == as_ever, "P6f", "planted: the sixth of twelve by the way never takes the strong place, the seventh may")


## [most of one preset, laid, generated] of a roster; what does not fit goes to `bad`.
func _count(r: Dictionary, seen: Dictionary, bad: Array, ws: int) -> Array:
	var here := {}
	var laid := 0
	var gen := 0
	for sid: String in r.plans_by_site_id.keys():
		var id := String((r.plans_by_site_id[sid] as Dictionary).get("preset", ""))
		if id == "":
			gen += 1
			continue
		laid += 1
		here[id] = int(here.get(id, 0)) + 1
		seen[id] = int(seen.get(id, 0)) + 1
		if int(here[id]) > 1:
			bad.append("world %d: two of %s" % [ws, id])
		var rec: Dictionary = (r.records_by_site_id[sid] as Dictionary).duplicate()
		if SitePreset.fit(SitePreset.doc(id), rec) <= 0.0:
			bad.append("world %d: %s stands where it does not fit (%s, tier %d)" % [ws, id, String(rec.poi), int(rec.tier)])
	return [here.values().max() if not here.is_empty() else 0, laid, gen]


class _Sess extends RefCounted:
	var game_session: GameSession = GameSession.new()
	var site_dungeon_roster: Dictionary = {}
	var quest_log: PlayerQuestLog = PlayerQuestLog.new()
	var chronicle: Object = null
	var world_seed := 1

	func ensure_site_dungeon_roster(_rp: Dictionary = {}) -> Dictionary:
		return site_dungeon_roster


func _heard(ids: Array, plans: Dictionary) -> void:
	var s := _Sess.new()
	var by_id := {}
	var near := {}
	var slots := {}
	for i in ids.size():
		var p: Dictionary = plans[ids[i]]
		by_id[String(p.site_id)] = p
		near[String(p.site_id)] = {settlement_id = 7, settlement = "7", name = "Ashby"}
		slots[String(p.site_id)] = i + 1
	s.site_dungeon_roster = {source = "region_plan", plans_by_site_id = by_id, near_by_site_id = near, slots_by_site_id = slots}
	var before := SiteDungeonModel.new(s, 0).site_cards().size()
	s.quest_log.on_join_slot(0)
	var n := DelveLive.seed_rumours(s, 0, 7)
	var after := SiteDungeonModel.new(s, 0).site_cards().size()
	_ok(before == 0 and after == ids.size(), "P7a", "on no list before it is spoken of, on the list after", "%d, then %d of %d; %d heard" % [before, after, ids.size(), n])
	var said := 0
	var dashes := 0
	var rows: Array = s.quest_log.get_rumors(0)
	for id: String in ids:
		for line: String in SiteDungeonStory.rumours(plans[id], near[String((plans[id] as Dictionary).site_id)]):
			for row: Dictionary in rows:
				if String(row.text) == line:
					said += 1
					break
		var file := FileAccess.get_file_as_string(DataRoot.path(ThemeData.resolve_rel(SitePreset.DOC_SUB % id)))
		dashes += file.count(char(0x2014)) + file.count(char(0x2013))
	_ok(said > 0, "P7b", "people of the nearest settlement speak of it in the author's words", "%d lines kept" % said)
	_ok(dashes == 0, "P7c", "no em-dash in the words")
	var save := SiteDungeonSave.of(s)
	var s2 := SiteDungeonSave.new()
	s2.from_dict(0, save.to_dict(0))
	_ok(SiteLootBook.in_list(s2, 0, "charted", String((plans[ids[0]] as Dictionary).site_id)), "P7d", "what he has heard of is kept with the save")
	var cat := SiteLootCatalog.get_default()
	var hooks: Array = []
	for id2: String in SitePreset.ids():
		var row2 := cat.row("uniques", cat.relic_of(id2))
		var what := "none"
		if row2.has("tool"):
			what = String(row2.tool)
		elif row2.has("feeds"):
			what = "feeds"
		elif row2.has("quiet"):
			var prof := {"wits": {}, "quiet": [row2.quiet]}
			what = "quiets %.2f" % DelveWits.quiet_k(prof, String((row2.quiet.species as Array)[0]))
			if DelveWits.quiet_k(prof, "wolf") != 1.0 or DelveWits.quiet_k(prof, String((row2.quiet.species as Array)[0])) >= 1.0:
				what = "none"
		hooks.append("%s: %s" % [String(row2.get("name", "?")), what])
	_ok(not str(hooks).contains(": none"), "P7e", "every relic opens play through a hook that exists", str(hooks))
	var talk: Array = []
	for id3: String in ids:
		var p3: Dictionary = plans[id3]
		var stairs: Dictionary = {}
		for lk: Dictionary in p3.links:
			if int(lk.from_level) >= 0 and not bool(lk.shortcut):
				stairs[SitePreset.link_prompt(p3, String(lk.id), int(lk.from_level))] = true
				if not SitePreset.link_prompt(p3, String(lk.id), int(lk.to_level)).begins_with("[@interact] Climb to the"):
					talk.append("%s %s" % [id3, String(lk.id)])
		for lk2: Dictionary in p3.links:             # the way out of the deep goes up
			if bool(lk2.shortcut) and not SitePreset.link_prompt(p3, String(lk2.id), int(lk2.from_level)).begins_with("[@interact] Climb to the"):
				talk.append("%s %s the way out's words" % [id3, String(lk2.id)])
		if stairs.has("") or SiteDungeonStory.name(p3) != SitePreset.word(p3, "name") or not SiteJudge.way_out_prompt(p3).begins_with("[@interact]") \
				or SiteJudge.moment_line({plan = p3, level = int(p3.mission.moment.level)}, String(p3.mission.moment.room)) != SitePreset.word(p3, "moment"):
			talk.append(id3)
		for L: Dictionary in p3.levels:
			for rid: String in (L.rooms as Dictionary).keys():
				if SiteDungeonStory.room_label(p3, rid) == "" or SitePreset.room_word(p3, String((L.rooms[rid] as Dictionary).name)) == "":
					talk.append("%s %s has no name" % [id3, rid])
	_ok(talk.is_empty(), "P7g", "its own name, rooms, stairs, moment and way out are said", str(talk))
	var generated := true
	for kind: String in (SiteDungeonPlanner.theme_kinds().kinds as Dictionary).keys():
		for u: Variant in cat.boss_uniques(kind, 6) + cat.candidates("unique", kind, 6, "", ""):
			generated = generated and not cat.row("uniques", String(u)).has("laid_in")
	_ok(generated, "P7f", "no generated dungeon gives a relic made for one of these")


# ------------------------------------------------------------------ planted faults

func _bad_doc(id: String, change: Callable) -> Dictionary:
	var D := SitePreset.doc(id).duplicate(true)
	change.call(D)
	var rec := SiteDungeonRecord.from_dict({site_id = "bad", seed = 4242, biome = "mixed_forest"})
	return SitePreset.plan_of(D, rec, DungeonRoster.resolve_knobs({}), SiteDungeonPlanner.rules(), SiteDungeonPlanner.theme_kinds())


## Each fault of the steps set into the voxels of a level and taken out again.
func _steps_planted(id: String, p: Dictionary, built: Array, st: Dictionary) -> void:
	if id != GO_DOWN[0]:
		return                                     # once is enough: the checks are the same
	var b0: Dictionary = built[0]
	var o: Vector3i = b0.get("origin", Vector3i.ZERO)
	var vol: VoxelVolume = b0.volume
	var rm: Dictionary = (p.levels[0] as Dictionary).rooms[String(p.mission.boss.room)]
	var lo: Vector3i = rm.lo
	var hi: Vector3i = rm.hi
	var fy := int(rm.floor_y)
	var has := func(v: Array, what: String) -> bool:
		for x: Variant in v:
			if str(x).begins_with(what):
				return true
		return false
	# a level entry: the same document without its steps
	var D := SitePreset.doc(id).duplicate(true)
	for nm: String in ["sanctum", "ante"]:
		(D.levels[0].rooms[nm] as Dictionary).erase("steps")
		(D.levels[0].rooms[nm] as Dictionary).floor = fy
	var rec := SiteDungeonRecord.from_dict({site_id = "bad", seed = 4242, biome = "mixed_forest"})
	var p1 := SitePreset.plan_of(D, rec, DungeonRoster.resolve_knobs({}), SiteDungeonPlanner.rules(), SiteDungeonPlanner.theme_kinds())
	var s1 := SitePresetProof.steps_of(p1, [SiteDungeonBuilder.build_level(p1, 0)])
	_ok(has.call(s1.faults, "ENTRY_LEVEL"), "PS-F1", "a level way in is caught", str(s1.faults))
	# one tread two voxels too high: a riser of 6 (the one after it 2)
	var link := {}
	for x: Dictionary in b0.stair_links:
		if String(x.id).ends_with(":steps"):
			link = x
	var foot := ((link.foot as Vector3i) - o).x + 5
	var tread := foot + 3 * 6
	vol.fill_box(Vector3i(tread, fy + 16, lo.z), Vector3i(tread + 5, fy + 17, hi.z - 1), 1)
	var s2 := SitePresetProof.steps_of(p, built)
	vol.fill_box(Vector3i(tread, fy + 16, lo.z), Vector3i(tread + 5, fy + 17, hi.z - 1), 0)
	_ok(has.call(s2.faults, "RISER:6"), "PS-F2", "a riser of 6 is caught", str(s2.faults))
	# a ledge a hero jumps up to and the boss does not: 9 high, 80 deep, on the fight's own floor
	var c := Vector2i((lo.x + hi.x) / 2, (lo.z + hi.z) / 2)
	vol.fill_box(Vector3i(c.x + 12, fy, c.y - 40), Vector3i(c.x + 90, fy + 8, c.y + 40), 1)
	var s3 := SitePresetProof.steps_of(p, built)
	vol.fill_box(Vector3i(c.x + 12, fy, c.y - 40), Vector3i(c.x + 90, fy + 8, c.y + 40), 0)
	_ok(has.call(s3.faults, "OUT_OF_HIS_REACH") and has.call(s3.faults, "DISC"), "PS-F3", "a ledge nobody follows him onto is caught, and the floor it takes", str(s3.faults))
	var s4 := SitePresetProof.steps_of(p, built)
	_ok((s4.faults as Array).is_empty() and int(s4.fall) == int(st.fall), "PS-F4", "with the faults taken out it is sound again", str(s4.faults))


const WAYS := {"den": 1, "hold": 1, "delve": 2, "deep_delve": 4}

## Rooms (level by level, in the order that gives them their ids), the locks, hidden and one-way doors with their edge
## ids, and the packs, as they were before P8's ways and things were laid in: what a save of then names.
const THEN := {
	"borrowed_supper": ["stair,pegs,ring,seats,hall,bower",
		"lock0@L0E01",
		"lock1@L0E04",
		"way@L0E05",
		"sec0@L0E06",
		"packs:hall/huldra,ring/hedge_goblin,seats/pixie_swarm"],
	"widows_light": ["sea_door,store,quay,basin,net_hole,rope_stair,rig_foot,wreck",
		"sec0@L0E05",
		"lock0@L0E06",
		"lamp_foot,loft,keeper,take,beacon,rigging",
		"lock1@L1E04",
		"lock2@L1E05",
		"packs:basin/smugglers,loft/wreckers,store/wreckers,wreck/smugglers"],
	"house_that_counts": ["chapel,lodge,ante,heir,tomb",
		"lock1@L0E01",
		"sec0@L0E02",
		"elder_stair,elders,loculi,court,embalm,child,younger,effigies,younger_stair",
		"sec1@L1E05",
		"lock0@L1E06",
		"packs:elders/skeleton,loculi/restless_ghost,tomb/skeleton,younger/ghoul"],
	"last_shift": ["gate,guard,gate_stair,mark,windlass,ante,forge",
		"sec0@L0E03",
		"lock3@L0E04",
		"brew_stair,hall,tally,brew,bellows,store,chain,vault,chain_stair",
		"sec1@L1E05",
		"lock0@L1E06",
		"lock1@L1E08",
		"smelt_stair,smelter,names,casting,pay,forge_stair",
		"lock2@L2E03",
		"packs:brew/giant_rat,casting/wolf,forge/hill_troll,guard/goblin_tribe,hall/goblin_tribe,smelter/hedge_goblin"],
	"tower_downward": ["vestibule,first_turn,west,study,east,ante,sanctum",
		"sec0@L0E02",
		"lock2@L0E03",
		"book_stair,hub,library,pupil,lab,still,cache,gallery_stair",
		"sec1@L1E06",
		"lock0@L1E08",
		"star_stair,glass,beds,lens,orrery,star_out",
		"lock1@L2E05",
		"deep_stair,calling,closet,circle,shut,mirrors,burnt,mirror_stair",
		"sec2@L3E04",
		"packs:beds/ghoul,calling/bone_cult,circle/shard_wraith,glass/arcane_wisp,hub/bone_cult,lab/bone_cult,library/restless_ghost,orrery/crystal_golem,sanctum/lich"],
	"drowned_choir": ["portico,west_steps,vestry,loft,loft_steps,sump,sump_steps,treasury,altar",
		"sec0@L0E01",
		"lock4@L0E05",
		"upper_steps,ablution,cells,priest,offering,psalm_steps,idol",
		"lock0@L1E06",
		"sec1@L1E07",
		"alto_steps,sluices,scribes,refectory,alms,tenor_steps",
		"lock1@L2E06",
		"echo_steps,colonnade,lamps,shrine,penance,singers,crypt,echo_cell,bass_steps",
		"lock2@L3E05",
		"sec2@L3E07",
		"lock3@L3E08",
		"still_steps,drowned,stalls,bier,relic,nave_steps",
		"packs:ablution/drowned_dead,altar/hag,bier/giant_leech,cells/giant_leech,drowned/drowned_dead,offering/bog_body,refectory/nixie,scribes/drowned_dead,shrine/bog_body,stalls/naga"],
}


static func _then_faults(id: String, p: Dictionary) -> Array:
	var bad: Array = []
	var names: Array = []
	for L: Dictionary in p.levels:
		var ids: Array = (L.rooms as Dictionary).keys()
		ids.sort()
		names.append(",".join(PackedStringArray(ids.map(func(r: String) -> String: return String(L.rooms[r].name)))))
	var doors := {}
	for l: Dictionary in p.mission.locks:
		doors["%s@%s" % [l.id, l.edge]] = true
	for s: Dictionary in p.mission.secrets:
		doors["%s@%s" % [s.id, s.edge]] = true
	for L: Dictionary in p.levels:
		for e: Dictionary in L.edges:
			if String(e.kind) == "oneway":
				doors["way@%s" % e.id] = true
	var lv := 0
	for row: String in THEN[id]:
		if row.contains("@"):
			if not doors.has(row):
				bad.append(row)
		elif row.begins_with("packs:"):
			var packs: Array = p.occupants.packs.map(func(k: Dictionary) -> String: return "%s/%s" % [String(SiteMission.room(p, String(k.room)).name), String(k.species)])
			packs.sort()
			if row != "packs:" + ",".join(PackedStringArray(packs)):
				bad.append(row)
		else:
			if not (String(names[lv]) + ",").begins_with(row + ","):
				bad.append(row)
			lv += 1
	return bad


func _ways_and_things(ids: Array, plans: Dictionary) -> void:
	for id: String in ids:
		var p: Dictionary = plans[id]
		var n := SitePresetProof.ways(p)
		var o := SiteOwnThings.of(p)
		var props: Dictionary = RoomBlueprints.library().get("props", {})
		var wrong: Array = SiteOwnThings.row_faults(o, props) if not o.is_empty() else ["none"]
		_ok(n >= int(WAYS[String(p.size)]) and wrong.is_empty() and SiteOwnThings.fits(p, String(o.get("room", "")), o), "P8:" + id,
			"another way round, and a thing of its own that has something to do", "%d ways; %s %s" % [n, String(o.get("id", "")), str(wrong)])
		var t := _then_faults(id, p)
		_ok(t.is_empty(), "P9:" + id, "a journey saved before stands on the same rooms, doors and packs", str(t))
	var kept: Dictionary = (plans.get("last_shift", SitePresetProof.plan_for("last_shift")) as Dictionary).duplicate(true)      # as a save of then keeps it
	kept.mission.erase("own")
	kept.digest = SiteDungeonPlanner.digest(kept)
	var had: Array = (SiteLive.site(kept).puzzles as Dictionary).puzzles
	_ok(had.size() == 2 and String(had[1].authored) == "tally" and SiteOwnThings.of(kept).is_empty(), "P9b", "a kept plan of before has the two riddles it had, and nothing of its own", str(had.map(func(z: Dictionary) -> String: return String(z.authored))))
	var bare := _bad_doc("last_shift", func(D: Dictionary) -> void:
		for L: Dictionary in D.levels:
			L.edges = (L.edges as Array).filter(func(e: Dictionary) -> bool: return not bool(e.get("loop", false))))
	_ok(SitePresetProof.ways(bare) == 0, "F-P8a", "a place without its loops has no way round")
	var idle := _bad_doc("drowned_choir", func(D: Dictionary) -> void: D.mission.traps = [])
	_ok(not SiteOwnThings.fits(idle, String(idle.mission.own.room), SiteOwnThings.of(idle)), "F-P8b", "a thing with nothing to do there is caught")
	var moved := _bad_doc("last_shift", func(D: Dictionary) -> void:
		var L: Dictionary = D.levels[1]
		(L.edges as Array).push_front((L.edges as Array).pop_back()))
	_ok(not _then_faults("last_shift", moved).is_empty(), "F-P9", "a way laid in before the old ones, so that a save's doors are others, is caught")


func _planted(p0: Dictionary, built0: Array) -> void:
	var L := SiteDungeonPlanner.rules()
	var has := func(v: Array, what: String) -> bool:
		for x: Variant in v:
			if str(x).contains(what):
				return true
		return false
	var p := _bad_doc("widows_light", func(D: Dictionary) -> void: (((D.levels[0] as Dictionary).rooms as Dictionary).basin as Dictionary).at = [250, 300])
	_ok(has.call(SiteDungeonLint.lint(p, L).violations, "ROOMS_OVERLAP"), "F1", "two rooms in one place are caught")
	p = _bad_doc("widows_light", func(D: Dictionary) -> void:
		for e: Dictionary in (D.levels[1] as Dictionary).edges:
			if e.has("lock") and String(e.lock.id) == "lock1":
				e.lock.key = "rigging")
	_ok(has.call(SiteDungeonLint.lint(p, L).violations, "KEY_BEHIND_OWN_LOCK"), "F2", "a key behind its own door is caught")
	p = _bad_doc("last_shift", func(D: Dictionary) -> void: (D.levels[1] as Dictionary).edges = ((D.levels[1] as Dictionary).edges as Array).filter(func(e: Dictionary) -> bool: return not (String(e.a) == "hall" and String(e.b) in ["brew", "bellows"] and bool(e.get("loop", false)))))
	_ok(has.call(SitePresetProof.way_faults(p), "PACK_WITHOUT_LOOP"), "F3", "a pack with one door is caught")
	p = _bad_doc("last_shift", func(D: Dictionary) -> void:
		for e: Dictionary in (D.levels[1] as Dictionary).edges:
			if String(e.a) == "brew_stair":
				e.w = 40)
	_ok(has.call(SitePresetProof.way_faults(p), "SPINE_NARROW"), "F4", "a main way too narrow to fight in is caught")
	p = _bad_doc("house_that_counts", func(D: Dictionary) -> void: D.mission.way_out = "")
	p.links = (p.links as Array).filter(func(k: Dictionary) -> bool: return not bool(k.shortcut))
	p.mission.erase("way_out")
	p.mission.shortcut = {}
	_ok(has.call(SiteJudge.check(p), "NO_WAY_OUT"), "F5", "no way out after the boss is caught")
	p = _bad_doc("tower_downward", func(D: Dictionary) -> void:
		for k: Dictionary in D.packs:
			if String(k.role) == "boss":
				k.species = "crystal_golem")
	_ok(String(DbBossBook.pick(p).get("id", "")) != String(SitePreset.doc("tower_downward").boss_id), "F6", "the wrong boss is caught")
	# a puzzle with no answer: the bells of a note nobody has
	var pz: Dictionary = (SiteLive.site(p0).puzzles as Dictionary).puzzles[1].duplicate(true)
	(pz.params.melody as Array)[1] = 9
	_ok(not bool(SitePuzzleSolver.prove(pz).ok), "F7", "a puzzle that cannot be solved is caught")
	var sec: Dictionary = (SiteLive.site(p0).secrets as Dictionary).duplicate(true)
	sec.clues = []
	_ok(not bool(SiteSecrets.check(p0, sec).ok), "F8", "a hidden door with no clue is caught")
	_ok(SitePresetProof.alike(p0, SitePresetProof.plan_for(String(p0.preset), 99)) > 0.99, "F9", "one plan twice reads as alike")
	var D1 := SitePreset.doc(String(p0.preset))
	_ok(SitePreset.fit(D1, SiteDungeonRecord.from_dict({poi = "abandoned_mine", tier = 1})) == 0.0 and SitePreset.fit(D1, SiteDungeonRecord.from_dict({poi = "cave_mouth", tier = 3})) == 0.0
		and SitePreset.fit(D1, SiteDungeonRecord.from_dict({poi = "cave_mouth", tier = 1})) > 0.0, "F10", "a mouth of the wrong kind or depth never takes it")
	_ok(not SitePresetProof.crowded(p0, {a = {pos = Vector3i(10, 0, 10)}, b = {pos = Vector3i(14, 0, 12)}}).is_empty(), "F13", "two notes on one spot are caught")
	if built0.is_empty():
		return
	# the voxels: a hidden door that cannot be found, then the window walled up
	var b2: Dictionary = (built0[0] as Dictionary).duplicate()
	b2.mission_points = (b2.mission_points as Dictionary).duplicate()
	for k: String in (b2.mission_points as Dictionary).keys():
		if k.begins_with("secret:"):
			b2.mission_points.erase(k)
	var bad := built0.duplicate()
	bad[0] = b2
	_ok(not bool(SitePresetProof.play(p0, bad).ok), "F11", "a secret nobody can find is caught by the play")
	var v0: Dictionary = ((p0.levels as Array)[0] as Dictionary).views[0]
	((built0[0] as Dictionary).volume as VoxelVolume).fill_box(v0.lo, (v0.hi as Vector3i) - Vector3i.ONE, 1)
	_ok(not SitePresetProof.view_faults(p0, built0).is_empty(), "F12", "a view walled up is caught")
