extends SceneTree
## Lane DG alive: what its end-to-end suites share. The real launcher from New Journey, a player with a mallet, a saw and
## goods (given by code), and a house set piece by piece through ValleyWorks' own rules (record_for, set_piece: what the
## click does; the click itself is test_dg_works_e2e's). Every check is asked twice: as it is, and with a planted fault.

const Clock := preload("res://scenes/valley/dg/tests/dg_clock.gd")
const SCENE_LAUNCHER := "res://scenes/launcher.tscn"
const HOUSES: Array[Vector2] = [Vector2(-12, -2), Vector2(8, -2), Vector2(-2, -14)]      # a place's three houses: north-west corners from its hearth

var passed := 0
var failed := 0
var temp_root := ""
var launcher: Node = null
var lv: LivingValley = null
var w: ValleyWorks = null
var slot := 0
var _shut := {}                     # ground that turned out to have something on it


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_main.call_deferred()


func suite_name() -> String:
	return "DG_ALIVE"


## The suite's own rows; the valley stands.
func play() -> void:
	pass


func undo_faults() -> void:
	pass


## The world setup's own choices, before the journey is begun.
func set_up(_menu: Node) -> void:
	pass


func ok(gate: String, label: String, good: bool, bad: bool, detail := "") -> void:
	if good and not bad:
		passed += 1
		print("  [PASS] %s :: %s; fault caught%s" % [gate, label, (" -- " + detail) if detail != "" else ""])
	else:
		failed += 1
		printerr("  [FAIL] %s :: %s (holds %s, with the fault %s)%s" % [gate, label, good, bad, (" -- " + detail) if detail != "" else ""])


func frames(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func orphans() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))


static func rm_tree(path: String) -> void:
	var d := DirAccess.open(path)
	if d == null:
		return
	for f in d.get_files():
		DirAccess.remove_absolute(path.path_join(f))
	for s in d.get_directories():
		rm_tree(path.path_join(s))
	DirAccess.remove_absolute(path)


func valley() -> LivingValley:
	var a: Variant = launcher.get("active_world") if launcher != null else null
	return a as LivingValley if (a is LivingValley and is_instance_valid(a) and (a as Node).is_inside_tree()) else null


func wait_valley(timeout_s: float) -> bool:
	var end := Time.get_ticks_msec() + int(timeout_s * 1000.0)
	while Time.get_ticks_msec() < end:
		var v := valley()
		if v != null and String(launcher.get("active_scene_id")) == "valley" and bool(v.get("_ready_done")):
			return true
		await process_frame
	return false


func wait_title(timeout_s: float) -> bool:
	var end := Time.get_ticks_msec() + int(timeout_s * 1000.0)
	while Time.get_ticks_msec() < end:
		var m: Variant = launcher.get("menu_node")
		if valley() == null and String(launcher.get("active_scene_id")) == "menu" and m is Node and String((m as Node).get("current_screen")) == "title":
			return true
		await process_frame
	return false


func bind() -> void:
	lv = valley()
	slot = lv.local_slot
	w = ValleyWorks.of(lv)


func _main() -> void:
	print("%s (New Journey)" % suite_name())
	temp_root = ProjectSettings.globalize_path("user://%s_%d" % [suite_name().to_lower(), OS.get_process_id()])
	DirAccess.make_dir_recursive_absolute(temp_root.path_join("saves"))
	DirAccess.make_dir_recursive_absolute(temp_root.path_join("prefs"))
	await frames(2)
	var base := orphans()
	launcher = (ResourceLoader.load(SCENE_LAUNCHER) as PackedScene).instantiate()
	for kv: Array in [["parse_cli_on_ready", false], ["auto_quit_on_exit", false], ["enable_menu_backdrop", false], ["saves_root", temp_root.path_join("saves")],
			["prefs_dir", temp_root.path_join("prefs")], ["slot", 0]]:
		launcher.set(kv[0], kv[1])
	root.add_child(launcher)
	await frames(6)
	set_up(launcher.get("menu_node") as Node)
	var nj: Dictionary = (launcher.get("menu_node") as Node).call(&"launch_new_world")
	if not await wait_valley(400.0):
		ok("START", "New Journey reaches the valley", false, false, str(nj))
	else:
		bind()
		stock()
		await play()
	undo_faults()
	if valley() != null:
		valley().request_return_to_menu()
		await wait_title(120.0)
	launcher.queue_free()
	launcher = null
	lv = null
	w = null
	await frames(10)
	rm_tree(temp_root)
	var left := orphans() - base
	var stray := Node.new()                       # planted: a node nobody frees
	var caught := orphans() - base != left
	stray.free()
	ok("ORPHANS", "the whole of it leaves no orphan nodes", left == 0, not caught, "orphans=%d" % left)
	print("%s_SUMMARY: passed=%d failed=%d total=%d" % [suite_name(), passed, failed, passed + failed])
	quit(0 if failed == 0 else 1)


## Save, title, Continue. True when he is back.
func round_trip() -> bool:
	var sv: Dictionary = lv.action_quick_save(true)
	await frames(2)
	lv.request_return_to_menu()
	if not await wait_title(120.0):
		return false
	var cont: Dictionary = (launcher.get("menu_node") as Node).call(&"trigger_continue")
	if not (bool(sv.get("ok", false)) and bool(cont.get("ok", false))) or not await wait_valley(400.0):
		printerr("    round trip: save %s, continue %s" % [sv, cont])
		return false
	bind()
	await frames(10)
	return true


func stock(n := 400) -> void:
	for g: String in ["timber", "stone"]:
		w._credit(slot, {g: n}, 1)
	lv.session.surfaces.credit_coin(slot, 400)
	w._reconcile(slot)
	if not w.has_tool(slot):
		print("  the tool: %s" % str(w.buy_tool(slot).get("line", "")))


func stand(p: Vector3) -> void:
	var a := lv.player_actor
	lv.world.teleport_player(a, Vector3(p.x, lv.world.ground_y_at(p.x, p.z) + 0.05, p.z))
	a.velocity = Vector3.ZERO
	await frames(4)


## Level open ground of `sx` x `sz` metres on the piece grid that the land's own rules allow.
func find_ground(sx := 4.0, sz := 4.0, rim := 1.25, from_ring := 20, road_m := 999.0) -> Vector3:
	for ring in range(from_ring, 130, 3):
		for k in 24:
			var a := TAU * float(k) / 24.0
			var p := Vector2(roundf(cos(a) * ring), roundf(sin(a) * ring))
			w._keep_at = Vector2(INF, INF)
			w._gather_keep(p + Vector2(sx, sz) * 0.5)
			var y := lv.world.terrain_y_at(p.x + sx * 0.5, p.y + sz * 0.5)
			var good := lv.world.road_edge_at(p.x + sx * 0.5, p.y + sz * 0.5) < road_m
			var x := -rim
			while good and x < sx + rim:
				var z := -rim
				while good and z < sz + rim:
					var q := p + Vector2(x + 0.125, z + 0.125)
					good = absf(lv.world.terrain_y_at(q.x, q.y) - y) < 0.3 and w.land_why(slot, q) == ""
					z += 0.5
				x += 0.5
			if good and not _shut.has(p) and nothing_on(Vector3(p.x, y, p.y), sx, sz, rim):
				return Vector3(p.x, y, p.y)
	return Vector3.INF


## Whether the land's rules still allow all of that ground, asked on the spot: a place of the country is known when one
## comes near, and what is kept is gathered round one point, so a long ground is asked in pieces.
func still_free(o: Vector3, sx: float, sz: float) -> bool:
	for i in ceili(sx / 2.0) + 1:
		for j in ceili(sz / 2.0) + 1:
			var p := Vector2(o.x + minf(2.0 * i, sx), o.z + minf(2.0 * j, sz))
			w._keep_at = Vector2(INF, INF)
			w._gather_keep(p)
			if w.land_why(slot, p) != "":
				return false
	return true


## Level, free ground of `size` x `size` metres from `p`, at the height `y`.
func level_at(p: Vector2, size: float, y: float, tol := 0.3) -> bool:
	var x := -1.0
	while x < size + 1.0:
		var z := -1.0
		while z < size + 1.0:
			var q := p + Vector2(x + 0.125, z + 0.125)
			if absf(lv.world.terrain_y_at(q.x, q.y) - y) > tol or w.land_why(slot, q) != "":
				return false
			z += 0.5
		x += 0.5
	var probe := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(size + 2.5, 2.4, size + 2.5)
	probe.shape = box
	probe.transform.origin = Vector3(p.x + size * 0.5, y + 1.7, p.y + size * 0.5)
	probe.collision_mask = 1
	return lv.world.get_world_3d().direct_space_state.intersect_shape(probe, 1).is_empty()


## Whether nothing solid stands on that ground now.
func nothing_on(o: Vector3, sx: float, sz: float, rim: float) -> bool:
	var probe := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(sx + rim * 2.0, 2.4, sz + rim * 2.0)
	probe.shape = box
	probe.transform.origin = Vector3(o.x + sx * 0.5, o.y + 1.7, o.z + sz * 0.5)
	probe.collision_mask = 1
	return lv.world.get_world_3d().direct_space_state.intersect_shape(probe, 1).is_empty()


## Room for a hearth at `c` and HOUSES round it. `tol`: how far the ground may lie off a house's middle; on a natural slope
## it is the works' own rule (stands_level) that judges.
func room_for_three(c: Vector2, tol := 0.3) -> bool:
	w._keep_at = Vector2(INF, INF)
	w._gather_keep(c)
	if not level_at(c - Vector2(1, 1), 2.0, lv.world.terrain_y_at(c.x, c.y), tol):
		return false
	for o in HOUSES:
		if not level_at(c + o, 4.0, lv.world.terrain_y_at(c.x + o.x + 2.0, c.y + o.y + 2.0), tol) or not stands_level(c + o):
			return false
	return true


## Whether raise() can set a house of two by two squares at `p`: the first wall gives the level, and the ground under
## every other wall and the door has to suit it (ValleyWorks' own rule, asked before anything is built).
func stands_level(p: Vector2) -> bool:
	var o := Vector3(p.x, lv.world.terrain_y_at(p.x, p.y), p.y)
	var level := 0
	for r: Array in [["wall", 1, 0, 2], ["wall", 0, 1, 3], ["wall", 4, 1, 1], ["door", 1, 4, 0], ["wall", 3, 0, 2], ["wall", 0, 3, 3], ["wall", 4, 3, 1], ["wall", 3, 4, 0]]:
		var rec := w.record_for(slot, r[0], r[3], o + Vector3(r[1], 0, r[2]))
		if level == 0:
			level = int(rec["y"])
		rec["y"] = level
		if w._level_why(rec) != "":
			return false
	return true


## find_ground, and gone there to see: trees and rocks far from the player have no bodies yet.
func clear_ground(sx: float, sz: float, rim: float, from_ring: int, road_m := 999.0) -> Vector3:
	for _i in 12:
		var o := find_ground(sx, sz, rim, from_ring, road_m)
		if not o.is_finite():
			return o
		await stand(o + Vector3(sx * 0.5, 0.0, sz * 0.5))
		await frames(40)
		lv.player_actor.global_position.y += 40.0              # he is a body too
		await frames(1)
		var open := nothing_on(o, sx, sz, rim) and still_free(o, sx, sz)
		await stand(o + Vector3(sx * 0.5, 0.0, sz * 0.5))
		if open:
			return o
		_shut[Vector2(o.x, o.z)] = true
	return Vector3.INF


## Sets one piece as the click does: the record the ghost would have, by the works' own rules. Its id, or 0.
func put(piece: String, at: Vector3, rot: int) -> int:
	lv.player_actor.global_position = at + Vector3(3.3, 0.05, 0.6)      # within reach of it, and not in it
	var rec := w.record_for(slot, piece, rot, at)
	var r := w.set_piece(slot, rec)
	if not bool(r.get("ok", false)):
		printerr("    not set: %s at %s rot %d: %s" % [piece, at, rot, str(r)])
		return 0
	return int((w.here(slot)[-1] as Dictionary)["id"])


## A house of `n` x `n` squares with its north-west corner at `o`, a door in the south wall's first bay. True when it is
## one house. `inside`: hearth and bed too.
func raise(o: Vector3, n := 2, wall := "wall", inside := false, north := "") -> bool:
	var ln := float(n) * 2.0
	for i in n:
		var u := 1.0 + 2.0 * float(i)
		if put(north if north != "" else wall, o + Vector3(u, 0, 0), 2) == 0 or put(wall, o + Vector3(0, 0, u), 3) == 0 or put(wall, o + Vector3(ln, 0, u), 1) == 0 \
				or put("door" if i == 0 else wall, o + Vector3(u, 0, ln), 0) == 0:
			return false
	for i in n:
		for j in n:
			if put("roof", o + Vector3(1.0 + 2.0 * i, 0, 1.0 + 2.0 * j), 0) == 0:
				return false
	if inside:
		if put("hearth", o + Vector3(ln - 1.0, 0, 1.0), 0) == 0 or put("bed", o + Vector3(1.0, 0, 1.0), 0) == 0:
			return false
	return not w.buildings(slot).is_empty()


## The footprints of every piece one cannot go through, as the pieces' own solid boxes have them (not HandBars' word).
func footprints() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for r: Dictionary in w.here(slot):
		if String(r["kind"]) == "roof":
			continue
		var y := float(int(r["y"])) * 0.25
		for b: AABB in WorksCraft.boxes_of(r):
			if b.end.y > y + 0.4 and b.position.y < y + 1.7:
				out.append(Rect2(b.position.x, b.position.z, b.size.x, b.size.z))
	return out


## Whether a body whose middle is at `p` is in one of them.
static func inside_one(rects: Array[Rect2], p: Vector2, deep := 0.16) -> bool:
	for r in rects:
		if r.grow(deep).has_point(p):
			return true
	return false
