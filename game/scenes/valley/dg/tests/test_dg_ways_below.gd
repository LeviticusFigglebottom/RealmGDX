extends SceneTree
## Lane DG ways, underground (docs/cloud/dg/WAYS.md (c)): the wall of a cell dug through, on real generated levels with a
## real session, bus and save, in the bots' small world (the walked valley: test_dg_ways_below_e2e).
##   BP    where: over many plans, which rooms are cells, and that from every one there is a way out by hand from within
##   BR    the rule: never past a key, to the boss or to a treasure; planted: with the keys not looked at it would be
##   BA    an open cell: refused in words with bare hands, with a pick through to a room it had no way to, the presses the
##         data says; a man's body fits through the collision, before it did not
##   BW    the walk (closed_blockers) and the occupants' ways lead through afterwards and did not before
##   BS    a tag of its own in SiteDungeonSave, through JSON into a new session: there after the load; planted: without
##         the tag it is not; a save in which nothing was dug has no row
##   BH    shut in with nothing: slow bare hands let him out
##   BN    a wall behind which a treasure lies is refused in words, with the pick in hand, and stands
##   BT    the main thread's milliseconds for each press, with the level drawn; and for a pick at the mine's heap
## Planted (`-- --plant=<name>`), each must turn the suite red: `greedy` (the rule is not asked) BN; `forget` (the save
## loses the tag) BS; `deaf` (the occupants are not told) BW.
## godot --headless --path game --script res://scenes/valley/dg/tests/test_dg_ways_below.gd

const SLOT := 1
const Rig := preload("res://world/dungeons/tests/ws8b_barrow_rig.gd")
const PRESS_MS := 25.0

var _passed := 0
var _failed := 0
var _plant := ""


class Valley extends Node3D:
	var player_actor: RigActor = null
	var player_ctrl: Object = null
	var local_slot := 0
	var hud: Object = null
	var sound_bank: SoundBank = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--plant="):
			_plant = a.substr(8)
	create_timer(1200.0).timeout.connect(func() -> void:
		print("FAIL watchdog: the test ran past 1200 s")
		quit(2))
	_run.call_deferred()


func ok(gate: String, what: String, cond: bool, detail := "") -> void:
	_passed += int(cond)
	_failed += int(not cond)
	print("  [%s] %s :: %s%s" % ["PASS" if cond else "FAIL", gate, what, "  (%s)" % detail if detail != "" else ""])


static func plan_of(size: String, s: int) -> Dictionary:
	var rec := SiteDungeonRecord.from_dict({site_id = "ob_%s_%d" % [size, s], seed = 7000 + s * 131, kind = "oubliette", tier = {"den": 1, "hold": 1, "delve": 3, "deep_delve": 5}[size], size = size})
	rec["size"] = size
	return SiteDungeonPlanner.plan(rec, DungeonRoster.resolve_knobs({}))


func _run() -> void:
	_plans()
	_rule()
	await _open_cell(plan_of("deep_delve", 3), 0, "L0R03")
	await _shut_cell(plan_of("delve", 3), 0, "L0R03")
	await _refused(plan_of("deep_delve", 1), 0, "L0R08")
	await _heap_cost()
	print("SUMMARY test_dg_ways_below: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


# ------------------------------------------------------------------ where, and the rule

## How one gets out of `id` from within with nothing in his hands: "open", "search" (the hidden wall is searched from this
## side too), "own side" (a one-way door), "" when every way is locked from here.
static func way_out_by_hand(plan: Dictionary, level: int, id: String) -> String:
	var got := ""
	for k: Dictionary in plan.links:
		if String(k.from_room) == id and int(k.to_level) >= 0 or String(k.to_room) == id and not bool(k.get("oneway", false)):
			got = "stair"
	for e: Dictionary in (plan.levels[level] as Dictionary).edges:
		if String(e.a) != id and String(e.b) != id or String(e.kind) == "walled" or String(e.lock) != "":
			continue
		if String(e.kind) == "oneway":
			got = "own side" if String(e.get("from", e.a)) == id and got == "" else got
		elif String(e.kind) == "secret":
			got = "search" if got != "open" else got
		else:
			got = "open"
	return got


func _plans() -> void:
	var by := {}
	var cells := 0
	var stuck: Array[String] = []
	for size: String in ["hold", "delve", "deep_delve"]:
		for s in 24:
			var p := plan_of(size, s)
			for li in (p.levels as Array).size():
				for id: String in EarthWaysHole.rooms_of(p, li):
					cells += 1
					var w := way_out_by_hand(p, li, id)
					by[w] = int(by.get(w, 0)) + 1
					if w == "":
						stuck.append("%s %d %s" % [size, s, id])
	ok("BP", "cells in 72 plans, and out of each of them one comes by hand", cells >= 20 and stuck.is_empty(), "%d cells: %s; none: %s" % [cells, str(by), str(stuck)])


func _rule() -> void:
	var p := plan_of("deep_delve", 0)
	var shut := {locks = [], secrets = [], oneways = []}
	var way := EarthWaysHole._way_to_it(p, "L2R05", true)
	var boss := String((p.mission as Dictionary).boss.room)
	var to_boss := EarthWaysHole.verdict(p, way, "L2R05", boss)
	ok("BR", "not to the boss while his door is shut", not bool(to_boss.ok) and String(to_boss.why) == "boss", str(to_boss))
	var skipped: Array[String] = []
	var n := 0
	for l: Dictionary in (p.mission as Dictionary).locks:             # each lock in turn, from its near side to its far one
		var e := SiteDungeonLint._edge(p, String(l.edge))
		var doors := EarthWaysHole._way_to_it(p, String(e.a), true)
		(doors.locks as Array).erase(String(l.id))
		var have := EarthWaysHole.open_rooms(p, String(p.levels[0].entry), doors)
		var near := String(e.a) if have.has(String(e.a)) else String(e.b)
		var far := String(e.b) if near == String(e.a) else String(e.a)
		if not have.has(near) or have.has(far):
			continue
		n += 1
		if bool(EarthWaysHole.verdict(p, doors, near, far).ok):
			skipped.append(String(l.id))
	ok("BR", "round no lock whose key is not found", n >= 2 and skipped.is_empty(), "%d locks, skipped %s" % [n, str(skipped)])
	var all := {locks = ((p.mission as Dictionary).locks as Array).map(func(q: Dictionary) -> String: return String(q.id)), secrets = [], oneways = []}
	ok("BR", "planted: with every lock counted open the way to the boss would be free", bool(EarthWaysHole.verdict(p, all, "L2R05", boss).ok))
	var v := EarthWaysHole.verdict(p, shut, String(p.levels[0].entry), String(p.levels[0].entry))
	ok("BR", "to where he can go already it is free", bool(v.ok) and not bool(v.shut_in))


# ------------------------------------------------------------------ a small world

func _place(vs: ValleySession, plan: Dictionary, level: int, drawn := false) -> Dictionary:
	var v := Valley.new()
	root.add_child(v)
	var w := DelveBotWorld.new()
	v.add_child(w)
	w.setup(vs)
	w.build_visuals_enabled = drawn
	w.set_sites([{site_id = plan.site_id, plan = plan, slot = SLOT}])
	w.mount(SLOT, level)
	var hero := Rig.hero(v, 0, 9001)
	v.player_actor = hero
	hero.set_physics_process(false)
	return {v = v, w = w, sd = w.site_dungeons, hero = hero, plan = plan, vs = vs, level = level}


func _end(x: Dictionary) -> void:
	(x.w as DelveBotWorld).release()
	(x.v as Node).queue_free()
	for _i in 3:
		await process_frame


static func give(vs: ValleySession, slot: int, tool: String) -> bool:
	var led := EarthWays.ledger_of(vs)
	if led == null:
		return false
	if not led.is_slot_active(slot):
		led.join_player(slot, 1 + slot, "tester")
	var thing := String((EarthWays.cfg("tools").get(tool, {}) as Dictionary).thing)
	return bool((led.add_item(slot, GearMaker.make(led.data, "kit." + thing, {"seed": 5, "person": 1, "biome": "temperate_meadow", "place": "", "wealth": "poor", "salt": 0, "culture": "hearthfolk", "year": 100, "tick": 0})) as Dictionary).get("ok", true))


static func bare(vs: ValleySession, slot: int) -> void:
	var led := EarthWays.ledger_of(vs)
	for t: String in ["pick", "spade"]:
		while led != null and EarthWays.tool_item(led, slot, t) != null:
			led.remove_item(slot, EarthWays.tool_item(led, slot, t).item_id)


func _hole(x: Dictionary, id: String) -> Dictionary:
	for b: Dictionary in ((x.sd as ValleySiteDungeons).state(SLOT).built as Dictionary).blockers:
		if String(b.id) == EarthWaysHole.ID + id:
			return b
	return {}


## The places of a hole's middle where a man's body does not fit into the collision, of how many.
func _stuck(x: Dictionary, path: Array) -> Vector2i:
	await physics_frame
	await physics_frame
	var cap := CapsuleShape3D.new()
	cap.radius = 0.26
	cap.height = 1.5
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.collision_mask = 1
	var n := 0
	for p: Vector3i in path:
		q.transform = Transform3D(Basis.IDENTITY, (x.sd as ValleySiteDungeons)._stand_world(SLOT, p) + Vector3(0.0, 0.75 + 0.28, 0.0))
		n += 0 if (x.v as Node3D).get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty() else 1
	return Vector2i(n, path.size())


## Whether the walk, with every door as the save has it, comes from the cell through the hole.
func _walks(x: Dictionary, path: Array) -> bool:
	var st: Dictionary = (x.sd as ValleySiteDungeons).state(SLOT)
	var closed := SiteDungeonPlay.closed_blockers(SiteDungeonSave.of(x.vs), String(st.site_id), st.built)
	var reach: Dictionary = SiteDungeonWalk.lint(st.built, x.plan, int(x.level), {keep_reach = true, closed = closed, from = [path[0]]}).reach
	return EarthWaysHole.walked({path = path}, (st.built as Dictionary).get("origin", Vector3i.ZERO), reach)


## How far the occupants' way is from one end of the hole to the other (cells); INF when there is none.
func _their_way(x: Dictionary, path: Array) -> float:
	var best: DungeonBestiary = (x.sd as ValleySiteDungeons).state(SLOT).bestiary
	if best == null or best.paths == null:
		return -1.0
	var w := best.paths.way(Vector3(path[0] as Vector3i), Vector3(path[-1] as Vector3i))
	return DungeonPaths.length_of(w) if not w.is_empty() and w[-1].distance_to(Vector3(path[-1] as Vector3i)) < 12.0 else INF


func _stand_at(x: Dictionary, b: Dictionary) -> Dictionary:
	var sd: ValleySiteDungeons = x.sd
	var at := sd._stand_world(SLOT, b.at as Vector3i)
	(x.hero as RigActor).global_position = at
	return sd.nearest_use(SLOT, at)


## Presses until the hole is open: {n, last, ms: [each press]}.
func _set_down(x: Dictionary, ms: Array) -> void:
	for _i in 600:
		if not EarthWaysHole.is_remaking(x.sd, SLOT):
			return
		await physics_frame
		var t := Time.get_ticks_usec()
		(x.sd as ValleySiteDungeons).advance(0)
		ms.append((Time.get_ticks_usec() - t) / 1000.0)


func _press(x: Dictionary, id: String, who: int, most: int) -> Dictionary:
	var out := {n = 0, last = {}, ms = []}
	while int(out.n) < most and not ((x.sd as ValleySiteDungeons).state(SLOT).cleared as Dictionary).has(EarthWaysHole.ID + id):
		var t := Time.get_ticks_usec()
		out.last = (x.sd as ValleySiteDungeons).use_point(SLOT, "d|" + id, who)
		(out.ms as Array).append((Time.get_ticks_usec() - t) / 1000.0)
		out.n += 1
		await _set_down(x, out.ms as Array)
	return out


func _reload(vs: ValleySession, forget := false) -> ValleySession:
	var shared: Dictionary = JSON.parse_string(JSON.stringify(SiteDungeonSave.of(vs).save_shared_dict()))
	if forget:
		for id: Variant in (shared.get("sites", {}) as Dictionary):
			((shared.sites as Dictionary)[id] as Dictionary).erase("moment")
	var vs2 := DelveBotRun.boot("")
	SiteDungeonSave.of(vs2).load_shared_dict(shared)
	return vs2


# ------------------------------------------------------------------ the cells

func _open_cell(plan: Dictionary, level: int, id: String) -> void:
	var vs := DelveBotRun.boot("")
	var x := _place(vs, plan, level, true)
	var sd: ValleySiteDungeons = x.sd
	var b := _hole(x, id)
	if b.is_empty():
		ok("BA", "the cell has a place to dig", false)
		return
	var path: Array = b.path
	bare(vs, 0)
	var u := _stand_at(x, b)
	var said := sd.use_prompt(SLOT, u)
	var none := sd.use_point(SLOT, String(u.get("id", "")), 0)
	ok("BA", "with bare hands it is refused in words where a door stands open", String(u.get("id", "")) == "d|" + id and not bool(none.ok) and String(none.text) != "", "\"%s\": \"%s\"" % [said, none.text])
	ok("BA", "from the other side of the wall there is nothing to press", String(sd.nearest_use(SLOT, sd._stand_world(SLOT, path[-1] as Vector3i)).get("kind", "")) != "d")
	ok("BS", "nothing dug: the save has no such row", not JSON.stringify(SiteDungeonSave.of(vs).save_shared_dict()).contains("moment"))
	var st0: Vector2i = await _stuck(x, path)
	var walk0 := _walks(x, path)
	var their0 := _their_way(x, path)
	ok("BA", "he has a pick", give(vs, 0, "pick") and EarthWaysHole.tool(sd, 0) == "pick", sd.use_prompt(SLOT, u))
	if _plant == "deaf":
		var best: DungeonBestiary = sd.state(SLOT).bestiary
		best.paths._cut[EarthWaysHole.ID + id] = []
	var r: Dictionary = await _press(x, id, 0, 40)
	var st1: Vector2i = await _stuck(x, path)
	var tags := SiteDungeonSave.of(vs).moment_tags(String(plan.site_id))
	ok("BA", "through from %s to %s by the presses the data says" % [id, b.to], int(r.n) == EarthWaysHole.presses(b, "pick") and tags == ["hole:" + id] and (r.last.opened as Array) == [EarthWaysHole.ID + id], "%d presses for %.1f m, tags %s, \"%s\"" % [r.n, int(b.deep) / 16.0, str(tags), r.last.text])
	ok("BA", "a man fits through the collision, and did not", st0.x > 5 and st1.x == 0, "%d of %d places shut before, %d after" % [st0.x, st0.y, st1.x])
	ok("BW", "the walk goes through it, and did not", not walk0 and _walks(x, path))
	var their1 := _their_way(x, path)
	ok("BW", "so do the ways of those who live there", their1 < their0 and their1 < float(b.deep) * 2.0, "%.0f cells round, then %.0f through" % [their0, their1])
	var ms: Array = r.ms
	ms.sort()
	var o: Vector3i = (sd.state(SLOT).built as Dictionary).origin
	var t1 := Time.get_ticks_usec()
	sd._rebuild_chunks(SLOT, ValleySiteDungeons.chunks_of((b.lo as Vector3i) - o, (b.hi as Vector3i) - o))
	var at_once := (Time.get_ticks_usec() - t1) / 1000.0
	ok("BT", "no frame costs the main thread more than %.0f ms, the level drawn" % PRESS_MS, float(ms[-1]) <= PRESS_MS, "worst of %d frames %.1f, %.1f, %.1f ms; by kind [n, all, worst]: shapes %s, meshes %s" % [ms.size(), ms[-1], ms[-2], ms[-3], sd.step_ms.get("hole shape"), sd.step_ms.get("hole mesh")])
	ok("BT", "planted: made at once as a door's chunks are, one frame would", at_once > PRESS_MS, "%.1f ms" % at_once)
	ok("BT", "and the levels were drawn", (sd.state(SLOT).node as Node).get_node_or_null(^"DungeonVisuals") != null)

	var y := _place(_reload(vs, _plant == "forget"), plan, level)
	var in_y: Vector2i = await _stuck(y, path)
	print("     after the load: walk %s, theirs %.0f, use %s" % [_walks(y, path), _their_way(y, path), _stand_at(y, b).get("id", "-")])
	ok("BS", "after a load it is there: open to a body, the walk and them, and nothing to press", in_y.x == 0 and _walks(y, path) and _their_way(y, path) < float(b.deep) * 2.0 and String(_stand_at(y, b).get("kind", "")) != "d", "%d of %d places shut" % [in_y.x, in_y.y])
	await _end(y)
	var z := _place(_reload(vs, true), plan, level)
	var in_z: Vector2i = await _stuck(z, path)
	ok("BS", "planted: with the tag lost it is shut again", in_z.x == st0.x)
	await _end(z)
	await _end(x)


func _shut_cell(plan: Dictionary, level: int, id: String) -> void:
	var vs := DelveBotRun.boot("")
	var x := _place(vs, plan, level)
	bare(vs, 0)
	var sd: ValleySiteDungeons = x.sd
	var b := _hole(x, id)
	var by := way_out_by_hand(plan, level, id)
	var edge := ""
	for s: Dictionary in (plan.mission as Dictionary).secrets:
		if String(s.room) == id:
			edge = String(s.id)
	# the hidden wall itself, from within: today's way out
	var wall := {}
	for bk: Dictionary in (sd.state(SLOT).built as Dictionary).blockers:
		if String(bk.id) == "secret:" + edge:
			wall = bk
	var mid := ((wall.lo as Vector3i) + (wall.hi as Vector3i)) / 2
	var from_in := Vector3(((x.sd as ValleySiteDungeons).state(SLOT).built.rooms[id].lo as Vector3i) + ((x.sd as ValleySiteDungeons).state(SLOT).built.rooms[id].hi as Vector3i)) * 0.5 - Vector3(mid)
	var step := Vector3i(signi(int(from_in.x)) * 8, 0, 0) if absf(from_in.x) > absf(from_in.z) else Vector3i(0, 0, signi(int(from_in.z)) * 8)
	var near := sd.nearest_use(SLOT, sd._stand_world(SLOT, Vector3i(mid.x, (wall.lo as Vector3i).y, mid.z) + step))
	ok("BH", "the hidden wall can be searched from within too: nobody was shut in there", by == "search" and String(near.get("id", "")) == "secret:" + edge, "%s, %s" % [by, near.get("id", "-")])
	var u := _stand_at(x, b)
	var said := sd.use_prompt(SLOT, u)
	var r : Dictionary = await _press(x, id, 0, 80)
	var left: Vector2i = await _stuck(x, b.path)
	ok("BH", "shut in with nothing, his hands get him out, slowly", int(r.n) == EarthWaysHole.presses(b, "") and int(r.n) >= 4 * EarthWaysHole.presses(b, "pick") and left.x == 0, "\"%s\", %d presses; \"%s\"" % [said, r.n, r.last.get("text", "")])
	await _end(x)
	# a spade in between, and the spoon from the lock-up
	ok("BH", "slower with a spade than a pick, slower still with a spoon", EarthWaysHole.presses(b, "pick") < EarthWaysHole.presses(b, "spade") and EarthWaysHole.presses(b, "spade") < EarthWaysHole.presses(b, "spoon") and EarthWaysHole.presses(b, "spoon") < EarthWaysHole.presses(b, ""),
		"%d, %d, %d, %d" % [EarthWaysHole.presses(b, "pick"), EarthWaysHole.presses(b, "spade"), EarthWaysHole.presses(b, "spoon"), EarthWaysHole.presses(b, "")])


func _refused(plan: Dictionary, level: int, id: String) -> void:
	var vs := DelveBotRun.boot("")
	var x := _place(vs, plan, level)
	bare(vs, 0)
	give(vs, 0, "pick")
	var sd: ValleySiteDungeons = x.sd
	var b := _hole(x, id)
	if _plant == "greedy":
		b["judged"] = "0|0|0"
		b["verdict"] = {ok = true, why = "", shut_in = false}
	var u := _stand_at(x, b)
	var r : Dictionary = await _press(x, id, 0, 8)
	var left: Vector2i = await _stuck(x, b.path)
	ok("BN", "a pick in his hand, a hidden treasure behind the wall: refused in words, and the wall stands", String(u.get("id", "")) == "d|" + id and String(r.last.why) == "hole_treasure" and String(r.last.text) == EarthWays.word("hole_no_treasure") and left.x > 5
		and SiteDungeonSave.of(vs).moment_tags(String(plan.site_id)).is_empty(), "to %s: %s, \"%s\"" % [b.to, r.last.why, r.last.text])
	# once he has found it by its own door, the wall is only a wall
	for s: Dictionary in (plan.mission as Dictionary).secrets:
		vs.submit_sim_command(0, &"site_dungeon_progress", {site_id = String(plan.site_id), action = "find_secret", arg = String(s.id)})
	sd.sync_blockers(SLOT)
	var r2 : Dictionary = await _press(x, id, 0, 40)
	ok("BN", "found by its own door, it may be dug to as well", bool(r2.last.get("ok", false)) and (sd.state(SLOT).cleared as Dictionary).has(String(b.id)), "%d presses" % r2.n)
	await _end(x)


## The dungeons lane's heap in a mine: one pull by hand, and one press with a pick that does four.
func _heap_cost() -> void:
	var rec := SiteDungeonRecord.from_dict({site_id = "below_mine", seed = 7000, kind = "mine", tier = 1, size = "hold"})
	rec["size"] = "hold"
	var plan := SiteDungeonPlanner.plan(rec, DungeonRoster.resolve_knobs({}))
	var vs := DelveBotRun.boot("")
	SiteDungeonSave.of(vs).mark_moment("below_mine", "begun:0")
	var x := _place(vs, plan, int(plan.mission.moment.level), true)
	var sd: ValleySiteDungeons = x.sd
	bare(vs, 0)
	var t := Time.get_ticks_usec()
	sd.use_point(SLOT, "m|dig", 0)
	var hand := (Time.get_ticks_usec() - t) / 1000.0
	give(vs, 0, "pick")
	var ms: Array = []
	t = Time.get_ticks_usec()
	sd.use_point(SLOT, "m|dig", 0)
	ms.append((Time.get_ticks_usec() - t) / 1000.0)
	await _set_down(x, ms)
	print("     the heap: a pull by hand %.1f ms; the pick's press %.1f ms, the frames after it at most %.1f ms" % [hand, ms[0], (ms.slice(1) as Array).max() if ms.size() > 1 else -1.0])
	ok("BT", "a pick at the mine's heap costs no more than one pull by hand", SiteDungeonSave.of(vs).moment_tags("below_mine") == ["begun:0", "dug"] and float(ms.max()) <= maxf(hand * 1.5, PRESS_MS), "%d frames" % ms.size())
	await _end(x)
