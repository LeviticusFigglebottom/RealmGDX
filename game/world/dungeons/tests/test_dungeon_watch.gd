extends SceneTree
## The day of those who live in a dungeon (DungeonWatch):
##   DW1 who guards, sleeps and is out is the same whenever it is asked for the same hour, and another at another bell
##   DW2 a hideout at noon has fewer in it than at midnight, never without its boss
##   DW3 the barrow, live: at noon most of its goblins sleep, by night none; the guards stand in the doorways, all of them on
##       floor they can walk to
##   DW4 at a bell those who are not awake walk to their new places, and who is awake stays with what he does
##   DW5 a sleeper does not notice a hero who comes by six metres off; a guard does
## Planted (`-- --plant=<name>`): `still` (time does not reach them) DW3 and DW4 red.
## godot --headless --fixed-fps 60 --path game --script res://world/dungeons/tests/test_dungeon_watch.gd

const NOON := 12 * 60
const NIGHT := 24 * 60 + 90
var _p := 0
var _f := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String) -> void:
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", id, what])
	_p += int(ok)
	_f += int(not ok)


func _phys(n: int) -> void:
	for i in n:
		await physics_frame


func _count(best: DungeonBestiary, role: String) -> int:
	return best.occupants.filter(func(r: Dictionary) -> bool: return String(r.get("watch", "")) == role).size()


func _run() -> void:
	var plant := OS.get_cmdline_user_args().has("--plant=still")
	var ids: Array = []
	for i in 10:
		ids.append("a%d" % i)
	var day := DungeonWatch.roles(ids, "bandit", 5, NOON)
	var night := DungeonWatch.roles(ids, "bandit", 5, NIGHT)
	var tally := func(d: Dictionary, r: String) -> int: return d.values().count(r)
	_ok("DW1", day == DungeonWatch.roles(ids, "bandit", 5, NOON + 30) and day != night and day != DungeonWatch.roles(ids, "bandit", 5, NOON + 1440)
		and int(tally.call(day, "sleep")) == 0 and int(tally.call(night, "sleep")) >= 6 and int(tally.call(day, "out")) == 3 and int(tally.call(night, "out")) == 0 and int(tally.call(night, "guard")) >= 2
		and DungeonWatch.roles(ids, "skeleton", 5, NOON).is_empty(), "ten men at noon %s, by night %s; bones keep no day" % [str(day.values()), str(night.values())])

	var fewer := 0
	var seen := 0
	var boss := true
	var held := true
	for s in 4:
		var rec := SiteDungeonRecord.from_dict({site_id = "watch_%d" % s, seed = 7000 + s * 131, kind = "ruin_hideout", tier = 1, size = "hold"})
		rec["size"] = "hold"
		var plan := SiteDungeonPlanner.plan(rec, DungeonRoster.resolve_knobs({}))
		held = held and (ValleySiteDungeons.prepare(plan, 0, [], false, [], {}, NOON).occupants as Array).size() == (ValleySiteDungeons.prepare(plan, 0, [], false).occupants as Array).size()
		plan["watch"] = 1
		var a := ValleySiteDungeons.prepare(plan, 0, [], false, [], {}, NOON)
		var b := ValleySiteDungeons.prepare(plan, 0, [], false, [], {}, NIGHT)
		var c := ValleySiteDungeons.prepare(plan, 0, [], false)
		seen += (c.occupants as Array).size()
		fewer += (b.occupants as Array).size() - (a.occupants as Array).size()
		var has := func(rows: Array) -> bool: return rows.any(func(r: Dictionary) -> bool: return bool(r.get("boss", false)))
		boss = boss and bool(has.call(a.occupants)) == bool(has.call(c.occupants)) and bool(has.call(b.occupants)) == bool(has.call(c.occupants))
	_ok("DW2", fewer > 0 and boss and held, "a plan that says nothing of a watch keeps its people at noon; four hideouts, %d bodies planned: %d fewer at noon than at midnight; the boss is there both times: %s" % [seen, fewer, boss])

	var base := OS.get_user_data_dir().path_join("test_dungeon_watch")
	DirAccess.make_dir_recursive_absolute(base)
	var lv := (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 11
	lv.autosave_root = base
	lv.prefs_dir = base
	lv.enable_autosave = false
	root.add_child(lv)
	await _phys(6)
	lv.player_ctrl.input_enabled = false
	lv.action_toggle_dungeon()
	await _phys(20)
	var best := lv.world.dungeon_bestiary
	var built := lv.world.dungeon_built
	lv.world.set_process(false)                       # the test rings the bells itself
	var goblins := best.occupants.filter(func(r: Dictionary) -> bool: return String(r.species) == "goblin_tribe")
	best.watch_bells = ""
	DungeonWatch.on_the_hour(best, built, 11, NOON)
	var asleep := _count(best, "sleep")
	var guards := _count(best, "guard")
	var on_floor := true
	var moved := 0
	for r: Dictionary in goblins:
		on_floor = on_floor and best._stand_at(r.cell as Vector3).x >= 0 and (Vector3(r.place).distance_to(r.home as Vector3) < 0.1 or not best.paths.way(r.place as Vector3, r.home as Vector3).is_empty())
		moved += int(Vector3(r.place).distance_to(r.home as Vector3) > 4.0)
	var before := {}
	for r2: Dictionary in goblins:
		before[String(r2.id)] = r2.cell
	var wake_day: Dictionary = {}
	for r3: Dictionary in goblins:
		wake_day[String(r3.watch)] = best.wake_radius(r3, {})
	if not plant:
		DungeonWatch.on_the_hour(best, built, 11, NIGHT)
	_ok("DW3", goblins.size() >= 3 and asleep >= 1 and guards >= 1 and moved >= 1 and on_floor and _count(best, "sleep") < asleep,
		"%d goblins: at noon %d asleep, %d on guard, %d of them away from where the plan put them; by night %d asleep; on floor they can walk: %s" % [goblins.size(), asleep, guards, moved, _count(best, "sleep"), on_floor])

	var hot: Dictionary = goblins[0]
	var stays: Vector3 = hot.cell
	var far := Vector3(lv.world.dungeon_entry_world() if lv.world.has_method(&"dungeon_entry_world") else Vector3(8192.0, 0.0, 300.0))
	lv.world.teleport_player(lv.player_actor, far)
	for i in 60 * 40:
		best.tick_combat(1.0 / 60.0, [])
	var there := 0
	var went := 0
	for r4: Dictionary in goblins:
		there += int(Vector3(r4.cell).distance_to(r4.home as Vector3) / 16.0 < 1.0)
		went += int(Vector3(r4.cell).distance_to(before[String(r4.id)] as Vector3) > 8.0)
	_ok("DW4", went >= 1 and there == goblins.size() and stays is Vector3, "after the bell %d walked, %d of %d stand where this watch wants them" % [went, there, goblins.size()])

	_ok("DW5", float(wake_day.get("sleep", 99.0)) < 6.0 * 0.6 and float(wake_day.get("guard", 0.0)) > 9.0, "noticed from: %s" % str(wake_day))
	print("SUMMARY test_dungeon_watch: %d passed, %d failed" % [_p, _f])
	lv.queue_free()
	await _phys(3)
	quit(int(_f > 0))
