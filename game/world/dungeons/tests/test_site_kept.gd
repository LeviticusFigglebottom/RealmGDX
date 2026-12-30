extends SceneTree
## A dungeon somebody has been in keeps its rooms, doors and chests, whatever the planner has learnt since (SiteKept):
##   KE1 the planners of the playtests of 21 and 23 December, kept in site/first and site/second, still make the very plans they
##       made (their digests were taken from those builds: first_plans.json, second_plans.json)
##   KE2 a plan goes into a save and comes out the same, to the last value; a damaged one is not taken for a plan
##   KE3 a save of either playtest with a hold half done: the rooms are those of that planner, what is opened is open, what is
##       emptied is empty, the level mounts and he stands where he stood; a place he never entered has today's plan
##   KE6 today's builder makes a level one can walk through of every one of those old plans
##   KE4 saved again and loaded: the same plan, now out of the save itself
##   KE5 a place entered today keeps today's plan, also under a later planner
##   KE8 a plan of a kind nobody knows (a mod's, and the mod is off) gives way to today's, and the save keeps it; known again, it
##       is back (planted_strange: laid all the same). Whoever was down there is told apart once each way: his spot is another level's
## Plant `-- --plant=ignore` (nobody asks the record by which planner it was made): KE3, KE4 and KE5 must go red;
## `wide` (the old rooms cleared as wide as today's): KE6 red.
## godot --headless --path game --script res://world/dungeons/tests/test_site_kept.gd

const GOLD := ["res://world/dungeons/tests/first_plans.json", "res://world/dungeons/tests/second_plans.json"]
const SLOT := 1
var _p := 0
var _f := 0
var _plant := ""


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--plant="):
			_plant = a.substr(8)
	create_timer(600.0).timeout.connect(func() -> void:
		print("FAIL watchdog")
		quit(2))
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String) -> void:
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", id, what])
	_p += int(ok)
	_f += int(not ok)


func _run() -> void:
	for rev: int in [1, 2]:
		_gold(rev)
	_packed()
	for rev2: int in [1, 2]:
		_walked(rev2)
		await _playtest(rev2)
	_marks()
	_gone()
	print("SUMMARY test_site_kept: %d passed, %d failed" % [_p, _f])
	quit(int(_f > 0))


func _gold(rev: int) -> void:
	var want: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GOLD[rev - 1]))
	var bad: Array[String] = []
	var knobs := DungeonRoster.resolve_knobs({})
	for key: String in want:
		var k := key.split("|")
		var rec := {}
		if k[0] == "any":
			var i := int(k[1])
			rec = SiteDungeonRecord.from_dict({site_id = "gold_any_%d" % i, seed = 5000 + i * 31, poi = ["ruin", "cave", "barrow", "mine", "shrine"][i % 5], origin_story = "", tier = 1 + i % 6})
		else:
			var s := int(k[2])
			rec = SiteDungeonRecord.from_dict({site_id = "gold_%s_%s_%d" % [k[0], k[1], s], seed = 100 + s * 7919, kind = k[0], tier = int(k[1]), biome = ["temperate_forest", "alpine"][s], culture = "", poi = "cave"})
		if String((SiteKept.First if rev == 1 else SiteKept.Second).plan(rec, knobs).digest) != String(want[key]):
			bad.append(key)
	_ok("KE1", want.size() > 100 and bad.is_empty(), "rev %d: %d plans of that playtest, %d others: %s" % [rev, want.size(), bad.size(), ", ".join(bad.slice(0, 8))])


func _packed() -> void:
	var bad: Array[String] = []
	var most := 0
	var n := 0
	var knobs := DungeonRoster.resolve_knobs({})
	for kind: String in (SiteDungeonPlanner.theme_kinds().kinds as Dictionary):
		for t: int in [1, 3, 6]:
			var p := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "pack_%s_%d" % [kind, t], seed = 77 + t, kind = kind, tier = t}), knobs)
			var s := SiteKept.pack(p)
			var q := SiteKept.unpack(s)
			n += 1
			most = maxi(most, s.length())
			if q != p or SiteDungeonPlanner.digest(q) != String(p.digest):
				bad.append("%s %d" % [kind, t])
	_ok("KE2", bad.is_empty() and SiteKept.unpack("").is_empty() and SiteKept.unpack("12:AAAA").is_empty() and SiteKept.unpack("999999999999:AAAA").is_empty(),
		"%d plans, the largest %d letters in the save; not the same: %s" % [n, most, str(bad)])


func _walked(rev: int) -> void:
	var bad: Array[String] = []
	var n := 0
	for kind: String in (SiteKept.First.theme_kinds().kinds as Dictionary):
		for t: int in [1, 2, 3, 5]:
			for s in 2:
				var p := SiteKept.of_rev(rev, SiteDungeonRecord.from_dict({site_id = "gold_%s_%d_%d" % [kind, t, s], seed = 100 + s * 7919, kind = kind, tier = t, biome = ["temperate_forest", "alpine"][s], poi = "cave"}), DungeonRoster.resolve_knobs({}))
				if _plant == "wide" and rev == 1:
					p.erase("snug")
				for lv in (p.levels as Array).size():
					n += 1
					var v: Array = SiteDungeonWalk.lint(SiteDungeonBuilder.build_level(p, lv), p, lv, {}).violations
					if not v.is_empty():
						bad.append("%s %d %d L%d %s" % [kind, t, s, lv, str(v).left(160)])
	_ok("KE6", n > 200 and bad.is_empty(), "rev %d: %d levels, %d with a fault: %s" % [rev, n, bad.size(), "; ".join(bad.slice(0, 6))])


# ------------------------------------------------------------------ a save of the playtest

func _records() -> Array:
	var out: Array = []
	for i in 3:
		out.append(SiteDungeonRecord.from_dict({site_id = "kept_%d" % i, seed = 9100 + i * 77, kind = ["barrow", "mine", "catacomb"][i], tier = [1, 2, 1][i], biome = "temperate_forest"}))
	return out


## The roster of the land, as ValleySession makes it.
func _roster(vs: ValleySession) -> Dictionary:
	var out := {source = "region_plan", plans_by_site_id = {}, slots_by_site_id = {}, near_by_site_id = {}, records_by_site_id = {}}
	var n := 0
	for rec: Dictionary in _records():
		n += 1
		SiteDungeonRoster._add(out, rec, n, DungeonRoster.resolve_knobs({}), {})
	vs.site_dungeon_roster = out
	if _plant == "ignore":
		out["kept"] = {"kept_0": true, "kept_1": true, "kept_2": true}
	return vs.ensure_site_dungeon_roster()


func _again(vs: ValleySession) -> ValleySession:
	var save := SiteDungeonSave.of(vs)
	var shared: Variant = JSON.parse_string(JSON.stringify(save.save_shared_dict()))
	var mine: Variant = JSON.parse_string(JSON.stringify(save.to_dict(0)))
	return _loaded(shared, mine)


func _loaded(shared: Variant, mine: Variant) -> ValleySession:
	var vs := DelveBotRun.boot("")
	var a: Dictionary = SiteDungeonSave.of(vs).load_shared_dict(shared)
	var b: Dictionary = SiteDungeonSave.of(vs).from_dict(0, mine)
	if not bool(a.ok) or not bool(b.ok):
		print("  load: %s %s" % [a, b])
	return vs


## Which build wrote a save.
func _marks() -> void:
	_ok("KE7", SiteKept.rev_of({"world_seed": 5}) == 1 and SiteKept.rev_of({"home_land_seed": 1}) == 2 and SiteKept.rev_of({"home_land_seed": 1, "site_plans_rev": 1}) == 1, "a save of the 21st, of the 23rd, and one of the 21st saved again since are told apart")


func _gone() -> void:
	var vs := DelveBotRun.boot("")
	var save := SiteDungeonSave.of(vs)
	var p := SiteDungeonPlanner.plan(_records()[0], DungeonRoster.resolve_knobs({}))
	p["kind"] = "no_such_kind"
	save.visit_level(0, "kept_0", 0)
	save.kept["kept_0"] = {"rev": SiteKept.REV, "plan": SiteKept.pack(p)}
	var off := String((_roster(vs).plans_by_site_id["kept_0"] as Dictionary).kind)
	var told := save.moved.has("kept_0")
	var vs2 := _again(vs)
	var again := String((_roster(vs2).plans_by_site_id["kept_0"] as Dictionary).kind)
	var save2 := SiteDungeonSave.of(vs2)
	_ok("KE8", off == "barrow" and told and again == "barrow" and save2.moved.is_empty() and String(save2.kept["kept_0"].plan) == String(save.kept["kept_0"].plan),
		"a kind nobody knows: a %s stands there, told once (%s); saved and loaded a %s, not told again (%s), the plan still kept" % [off, told, again, save2.moved])
	var vs3 := _again(vs2)
	SiteKept.planted_strange = true
	var back := String((_roster(vs3).plans_by_site_id["kept_0"] as Dictionary).kind)
	SiteKept.planted_strange = false
	var save3 := SiteDungeonSave.of(vs3)
	_ok("KE8", back == "no_such_kind" and save3.moved.has("kept_0") and not (save3.kept["kept_0"] as Dictionary).has("away"), "its kind is known again: its own plan is back (%s), and told once" % back)


func _playtest(rev: int) -> void:
	# what that build wrote for a mine half done: a lock opened, a chest emptied, a pack slain; and no word of plans
	var rec: Dictionary = _records()[1]
	var was := SiteKept.of_rev(rev, rec, DungeonRoster.resolve_knobs({}))
	var m: Dictionary = was.mission
	var lock := String((m.locks[0] as Dictionary).id) if not (m.locks as Array).is_empty() else ""
	var chest := String((m.rewards[0] as Dictionary).room)
	var pack := SiteDungeonSave.pack_key((was.occupants.packs as Array)[0])
	var old := SiteDungeonSave.new()
	old.open_lock(0, "kept_1", lock)
	old.visit_level(0, "kept_1", 0)
	old.loot_reward(0, "kept_1", chest, was)
	old.slay(0, "kept_1", pack, was)
	var shared: Dictionary = JSON.parse_string(JSON.stringify(old.save_shared_dict()))
	shared.erase("plans")
	var mine: Variant = JSON.parse_string(JSON.stringify(old.to_dict(0)))

	var vs := _loaded(shared, mine)
	vs.site_plans_rev = rev
	var ro := _roster(vs)
	var p: Dictionary = ro.plans_by_site_id["kept_1"]
	var today := SiteDungeonPlanner.plan(rec, DungeonRoster.resolve_knobs({}))
	var rooms_same := str((p.levels[0] as Dictionary).rooms) == str((was.levels[0] as Dictionary).rooms) and str((p.levels[0] as Dictionary).edges) == str((was.levels[0] as Dictionary).edges)
	var fresh := String((ro.plans_by_site_id["kept_0"] as Dictionary).digest) != String(SiteKept.of_rev(rev, _records()[0], DungeonRoster.resolve_knobs({})).digest)
	_ok("KE3", rooms_same and String(p.digest) == String(was.digest) and String(today.digest) != String(was.digest) and fresh, "rev %d: the mine is that of that playtest: %s (today's would be another: %s); the barrow never entered is today's: %s" % [rev, rooms_same, String(today.digest) != String(was.digest), fresh])

	# the level stands, and he in it, where he was
	var w := DelveBotWorld.new()
	root.add_child(w)
	w.setup(vs)
	var node := w.mount(2, 0)
	var st: Dictionary = w.site_dungeons.state(2)
	var built: Dictionary = st.get("built", {})
	var old_built := SiteDungeonBuilder.build_level(was, 0)
	var walk: Array = SiteDungeonWalk.lint(SiteDungeonBuilder.build_level(p, 0), p, 0, {}).violations
	var stands := 0
	for id: String in old_built.rooms:
		var c: Vector3i = (old_built.rooms[id] as Dictionary).lo
		stands += int((built.get("rooms", {}) as Dictionary).has(id) and ((built.rooms as Dictionary)[id] as Dictionary).lo == c)
	var open_ids: Array = ValleySiteDungeons.open_ids(SiteDungeonSave.of(vs), "kept_1")
	var rows: Array = st.get("occupants", [])
	var gone := rows.filter(func(r: Dictionary) -> bool: return String(r.get("pack_key", "")) == pack).size()
	var best: DungeonBestiary = st.get("bestiary", null)
	var stand := best.occupants.size() if best != null else 0
	var due := rows.filter(func(r: Dictionary) -> bool: return String(r.get("species", "")) != "").size() - gone
	var sv := SiteDungeonSave.of(vs)
	_ok("KE3", node != null and stands == (old_built.rooms as Dictionary).size() and walk.is_empty(), "it mounts; %d of %d rooms stand where they stood; the walk finds %s" % [stands, (old_built.rooms as Dictionary).size(), str(walk)])
	_ok("KE3", sv.is_lock_open("kept_1", lock) and (sv.site_state("kept_1").rewards_looted as Array).has(chest) and gone > 0 and stand == due and SiteMission.room(p, chest).has("role"),
		"lock %s is open, the chest of %s empty, of the pack of %d that fell nobody stands again (%d stand, %d due); open: %s" % [lock, chest, gone, stand, due, str(open_ids)])

	# saved by this build, and loaded: out of the save itself
	var vs2 := _again(vs)
	var row: Dictionary = SiteDungeonSave.of(vs2).kept.get("kept_1", {})
	var p2: Dictionary = _roster(vs2).plans_by_site_id["kept_1"]
	_ok("KE4", row.has("plan") and SiteKept.unpack(String(row.get("plan", ""))) == p and p2 == p, "the save has the plan (%d letters), and it is the one he gets" % String(row.get("plan", "")).length())

	# entered today; and a planner that makes something else tomorrow
	SiteDungeonSave.of(vs2).visit_level(0, "kept_2", 0)
	var now: Dictionary = vs2.ensure_site_dungeon_roster().plans_by_site_id["kept_2"]
	var vs3 := _again(vs2)
	var ro3 := {source = "region_plan", plans_by_site_id = {}, slots_by_site_id = {}, near_by_site_id = {}, records_by_site_id = {}}
	var other: Dictionary = _records()[2].duplicate()
	other["seed"] = 4
	SiteDungeonRoster._add(ro3, other, 3, DungeonRoster.resolve_knobs({}), {})
	var later := String((ro3.plans_by_site_id["kept_2"] as Dictionary).digest)
	if _plant == "ignore":
		ro3["kept"] = {"kept_2": true}
	vs3.site_dungeon_roster = ro3
	var got: Dictionary = vs3.ensure_site_dungeon_roster().plans_by_site_id["kept_2"]
	_ok("KE5", got == now and later != String(now.digest), "the catacomb entered today is the same under another planner: %s" % (got == now))
	w.release()
	w.queue_free()
	await process_frame
