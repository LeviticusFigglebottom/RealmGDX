extends SceneTree
## An axe fells a tree (TreeFelling), in the real valley, by the hero's own blows.
##   TF1  the table: what fells, and in how many blows a thin, a middling and a thick bole
##   TF2  a sword goes by a tree as by air; with an axe he strikes it, it comes down away from him and harms him not; the
##        standing timber has it no more, and the trunk lies on the ground, solid
##   TF3  a wolf under it takes its weight; planted: one six metres beside does not
##   TF4  walled in on every side it stands, and he is told; planted: without the walls there is a way
##   TF5  the interact key gives its timber length by length, for time and sweat, till only the stump is left; without an axe he is told
##   TF6  saved and loaded it lies as it lay; a save without the section has every tree standing
##   TF7  in a fight a tree is nothing to his swing
##   godot --headless --path game --script res://scenes/valley/tests/test_tree_felling.gd

const TreeStock := preload("res://world/nature/tree_stock.gd")
const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"

var _p := 0
var _f := 0
var lv: LivingValley
var a: RigActor
var tf: TreeFelling
var heard: Array = []                 # [cue, pitch, s of the tree's own time] of every deed and every layer under a blow
var _clock := 0.0


func _ok(id: String, c: bool, what: String) -> void:
	print("  [%s] [%s] %s" % ["PASS" if c else "FAIL", id, what])
	_p += int(c)
	_f += int(not c)


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(900.0).timeout.connect(func() -> void:
		print("FAIL watchdog: the test ran past 900 s")
		quit(2))
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame


func _give(base: String) -> void:
	var g := PlayerGear.of(lv.session, lv.local_slot)
	var it := GearMaker.make(g.ledger.data, base, GearMaker.context(lv.session, int(g.ledger.slot_state(lv.local_slot)["person_id"])))
	var r := g.take_new(it)
	g.equip(int(r["item_id"]))
	lv.valley_gear.sync()
	await _frames(4)


## A tree about so thick, with a way to fall and level ground to stand on.
func _tree(least_r: float, most_r: float) -> Dictionary:
	for t: Dictionary in TreeStock.near(lv.world, a.global_position, 110.0):
		if float(t["radius_m"]) < least_r or float(t["radius_m"]) > most_r or float(t["height_m"]) < 3.0:
			continue
		for i in 12:
			var d := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 12.0)
			var at := (t["pos"] as Vector3) - d * (float(t["radius_m"]) + 0.9)
			at.y = lv.world.ground_y_at(at.x, at.z)
			if absf(at.y - (t["pos"] as Vector3).y) < 0.3 and tf._free(t["pos"], -d, 1.6) and tf.lane(t, d).is_finite():
				t["stand"] = at
				t["face"] = d
				return t
	return {}


func _stand(t: Dictionary) -> void:
	lv.world.teleport_player(a, (t["stand"] as Vector3) + Vector3(0.0, 0.05, 0.0))
	await _frames(8)
	_face(t)
	await _frames(2)


func _face(t: Dictionary) -> void:
	var to: Vector3 = (t["pos"] as Vector3) - a.global_position
	a.face_yaw = atan2(to.x, to.z)
	a.rotation.y = a.face_yaw


func _swing(t: Dictionary, most: int) -> int:
	var n := 0
	while n < most and not tf.lying.has(String(t["id"])):
		_face(t)
		a.vitals.reset()
		(lv.dungeon_fight()._st(lv.local_slot).last as Dictionary).erase("thing_blow")
		a.command(&"attack_press", {"dir": &"auto"})
		await _frames(2)
		a.command(&"attack_release")
		for i in 150:
			await physics_frame
			if i > 20 and a.fsm.state == ActionFSM.State.IDLE:
				break
		n += 1
	return n


func _fallen(id: String) -> bool:
	for i in 900:
		await physics_frame
		if tf.lying.has(id) and not bool(tf.lying[id].falling):
			return true
	return false


static func _stands(world: ValleyWorld, t: Dictionary) -> bool:
	return TreeStock.near(world, t["pos"], 0.1).any(func(r: Dictionary) -> bool: return r["id"] == t["id"])


func _timber() -> int:
	return int((lv.session.surfaces.player_state(lv.local_slot).get("inventory", {}) as Dictionary).get(&"timber", 0))


func _table() -> void:
	var some: Array[String] = []
	var good := true
	for wid: String in TreeFelling.rules()["edges"]:
		var row: Array[int] = []
		for r: float in [0.12, 0.3, 0.45]:
			row.append(ceili(TreeFelling.whole(r) / SiteBreak.work(wid, &"swing", "timber") - 0.001))
		good = good and row[0] >= 2 and row[1] > row[0] and row[2] <= 26
		some.append("%s %s" % [wid.get_slice(".", 2), row])
	_ok("TF1", good, "light blows for a bole 0.12, 0.3 and 0.45 m in radius: " + ", ".join(some))
	_ok("TF1", not TreeFelling.fells("wpn.blade.great") and not TreeFelling.fells("wpn.blunt.maul") and not TreeFelling.fells(""), "neither a sword nor a hammer nor a fist fells")


func _run() -> void:
	print("== test_tree_felling ==")
	_table()
	OS.set_environment("REALM_REGION", "1")
	lv = (ResourceLoader.load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	var tmp := OS.get_user_data_dir().path_join("tree_felling_tmp")
	lv.valley_seed = 1
	lv.autosave_root = tmp.path_join("saves")
	lv.prefs_dir = tmp.path_join("prefs")
	lv.enable_autosave = false
	lv.world_visuals = true                                 # (without them no tree is laid)
	root.add_child(lv)
	await _frames(20)
	a = lv.player_actor
	tf = TreeFelling.of(lv)
	lv.audio_bridge.bridge_event.connect(_on_heard)
	process_frame.connect(_on_frame)
	var out := Vector3(-480.0, 0.0, -440.0)
	out.y = lv.world.ground_y_at(out.x, out.z)
	lv.world.teleport_player(a, out)
	var since := Time.get_ticks_msec()
	while Time.get_ticks_msec() - since < 240000:      # (by the clock: the ground is made on workers, a slow machine has more frames to it, not fewer)
		await process_frame
		if lv.world.region.ground_live(out.x, out.z) and TreeStock.near(lv.world, out, 90.0).size() > 3:
			break
	var t := _tree(0.1, 0.6)
	_ok("TF2", not t.is_empty(), "there is a tree to fell among %d: %s" % [TreeStock.near(lv.world, out, 90.0).size(), t])
	if t.is_empty():
		_end()
		return
	var id := String(t["id"])
	await _stand(t)
	await _give("wpn.blade.arming")
	var n0 := await _swing(t, 2)
	_ok("TF2", _stands(lv.world, t) and tf._hewn.is_empty() and lv.fight_things(0, 2.2).is_empty(), "a sword, %d swings: nothing there for it" % n0)
	await _give("wpn.heavy.woodaxe")
	_face(t)
	_ok("TF2", String(lv.fight_things(0, 2.2).get("id", "")) == id, "with an axe it is what stands before him")
	var hp := a.vitals.hp
	var n := await _swing(t, 40)
	var down := await _fallen(id)
	var rec: Dictionary = tf.lying.get(id, {})
	_ok("TF2", down and not _stands(lv.world, t), "it comes down after %d blows of the axe (bole %.2f m, %.1f m tall)" % [n, t["radius_m"], t["height_m"]])
	if not down:
		_end()
		return
	_sound_rows(n, float(t["height_m"]), float(rec.end))
	var b := (rec.pivot as Node3D).global_transform
	var tip := b * Vector3(0.0, float(t["height_m"]) * 0.6, 0.0)
	_ok("TF2", (rec.way as Vector3).dot(t["face"]) > -0.36 and a.vitals.hp >= hp - 0.01, "away from him (%.2f), and he is whole" % (rec.way as Vector3).dot(t["face"]))
	_ok("TF2", absf(b.origin.y - lv.world.ground_y_at(b.origin.x, b.origin.z)) < 0.8 and tip.y - lv.world.ground_y_at(tip.x, tip.z) > -0.2, "the butt %.2f m over the ground, the thin end %.2f" % [b.origin.y - lv.world.ground_y_at(b.origin.x, b.origin.z), tip.y - lv.world.ground_y_at(tip.x, tip.z)])
	await _frames(3)
	var mid := b * Vector3(0.0, tf.keep_m(rec) * 0.4, 0.0)
	var hit := lv.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(mid + Vector3.UP * 3.0, mid, 1))
	_ok("TF2", not hit.is_empty() and (hit["collider"] as Node).has_meta(&"felled"), "one bumps into it")

	await _timber_rows(id, rec)
	await _save_rows(id)
	await _wolf_rows()
	await _walls()
	_end()


func _on_frame() -> void:
	_clock += minf(root.get_process_delta_time(), 0.05)          # (as TreeFelling counts)


func _on_heard(r: Dictionary) -> void:
	if r.get("cue") is StringName:
		heard.append([r["cue"], float(r.get("pitch", 1.0)), _clock])


## How far the end of the sound of its going is from the landing (s).
func _off(goes: Array, lands: Array, pitch: float) -> float:
	return absf(float(goes[2]) + float((TreeFelling.rules()["sounds"] as Dictionary)["goes_s"]) / pitch - float(lands[2]))


## The blows, the creak before the last, its going, its landing: each once, in this order, and the going ends as it lands.
func _sound_rows(blows: int, height: float, end: float) -> void:
	var of := func(cue: StringName) -> Array: return heard.filter(func(h: Array) -> bool: return h[0] == cue)
	var axe: Array = of.call(&"axe_tree")
	var creaks: Array = of.call(&"tree_creaks")
	var goes: Array = of.call(&"tree_goes")
	var lands: Array = of.call(&"tree_crash")
	_ok("TF8", axe.size() == blows and of.call(&"groan").is_empty(), "%d blows, %d sounds of the axe in green wood, and nobody groans as the last one lands" % [blows, axe.size()])
	_ok("TF8", goes.size() == 1 and lands.size() == 1, "it goes and lands once: %s %s" % [goes, lands])
	if goes.size() != 1 or lands.size() != 1:
		return
	_ok("TF8", not creaks.is_empty() and creaks.all(func(h: Array) -> bool: return float(h[2]) < float(goes[0][2]) and float(h[2]) >= float(axe[0][2])), "%d creaks, not before the first blow and before it goes" % creaks.size())
	var off := _off(goes[0], lands[0], float(goes[0][1]))
	_ok("TF8", off < 0.12, "%.1f m tall, %.2f s down: the sound of its going, at pitch %.2f, ends %.2f s from the landing" % [height, TreeFelling.fall_s(height, end), goes[0][1], off])
	_ok("TF8", _off(goes[0], lands[0], 3.6 / TreeFelling.fall_s(height * 1.5, end)) > 0.12, "planted: pitched for a tree half as tall again it would miss it")


func _timber_rows(id: String, rec: Dictionary) -> void:
	var b := (rec.pivot as Node3D).global_transform
	var side := (rec.way as Vector3).cross(Vector3.UP)
	var at := b * Vector3(0.0, 1.0, 0.0) + side * (float(rec.radius) + 0.8)
	at.y = lv.world.ground_y_at(at.x, at.z) + 0.05
	lv.world.teleport_player(a, at)
	await _frames(8)
	var c := tf.interact_candidates(a.global_position)
	var had := _timber()
	var tick := int(lv.session.chronicle.call(&"get_tick"))
	var all := int(rec.left)
	_ok("TF5", c.size() == 1 and lv.pick_words(c[0]).contains(str(all)), "\"%s\"" % (lv.pick_words(c[0]) if not c.is_empty() else ""))
	if c.is_empty():
		return
	a.vitals.reset()
	var st0 := a.vitals.stamina
	lv.use_interact_target(c[0])
	_ok("TF8", heard.back()[0] == &"tree_trim", "a length taken is heard: %s" % [heard.back()])
	_ok("TF5", _timber() == had + 1 and int(rec.left) == all - 1 and a.vitals.stamina < st0, "one length: %d timber more, %d of %d lie there still, breath %.0f of %.0f" % [_timber() - had, rec.left, all, a.vitals.stamina, st0])
	var g := PlayerGear.of(lv.session, lv.local_slot)
	await _give("wpn.blade.arming")
	var c2 := tf.interact_candidates(a.global_position)
	_ok("TF5", (c2.is_empty() if all == 1 else lv.pick_words(c2[0]) == TreeFelling.text("want_axe") and not tf.interact(c2[0])), "without an axe: \"%s\"" % (lv.pick_words(c2[0]) if not c2.is_empty() else "nothing lies there"))
	await _give("wpn.heavy.woodaxe")
	await _frames(60)
	print("    the clock went on %d minutes; %s in hand" % [int(lv.session.chronicle.call(&"get_tick")) - tick, g.in_hand().base_id if g.in_hand() != null else "nothing"])


func _save_rows(id: String) -> void:
	var path := OS.get_user_data_dir().path_join("tree_felling_tmp/one.realm")
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var row: Dictionary = (TreeFellingSave.of(lv.session).felled[id] as Dictionary).duplicate()
	var saved := lv.session.save_valley(path)
	TreeFellingSave.of(lv.session).felled.clear()
	TreeFellingSave.of(lv.session).load_seq += 1
	tf.build(lv.world)
	await _frames(2)
	_ok("TF6", tf.lying.is_empty() and TreeStock.taken(lv.world).is_empty(), "with no row every tree stands")
	var got := lv.session.load_valley(path)
	tf.build(lv.world)
	var t0 := Time.get_ticks_msec()                        # (dressed twice a second, and its page may still be coming)
	while not tf.lying.has(id) and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	_ok("TF6", bool(saved.get("ok", false)) and bool(got.get("ok", false)) and (TreeFellingSave.of(lv.session).felled.get(id, {}) as Dictionary) == row and TreeStock.taken(lv.world) == PackedStringArray([id]),
		"saved and loaded: %s" % [TreeFellingSave.of(lv.session).felled])
	_ok("TF6", tf.lying.has(id) and not bool(tf.lying[id].falling) and is_equal_approx(float(tf.lying[id].angle), float(tf.lying[id].end)), "it lies as it lay, after %.1f s, %d lengths of it" % [0.001 * (Time.get_ticks_msec() - t0), int(tf.lying[id].left) if tf.lying.has(id) else -1])
	# the rest of it
	while tf.lying.has(id) and int(tf.lying[id].left) > 0:
		a.vitals.reset()
		if not tf.interact({"ref": id}):
			break
		await _frames(4)
	await _frames(40)
	_ok("TF5", tf.lying.has(id) and int(tf.lying[id].left) == 0 and tf.lying[id].get("trunk") == null and not is_instance_valid(tf.lying[id].get("body")) and not tf.interact({"ref": id}), "to the last length: only the stump, and no more timber")


func _wolf_rows() -> void:
	var t := _tree(0.1, 0.6)
	if t.is_empty():
		_ok("TF3", false, "no second tree")
		return
	await _stand(t)
	var ce := lv.combat_encounters
	var away: Vector3 = ((t["pos"] as Vector3) - a.global_position) * Vector3(1.0, 0.0, 1.0)
	var way := tf.lane(t, away.normalized())
	var under: Dictionary = ce._wolves[0]
	var by: Dictionary = ce._wolves[1]
	for w: Dictionary in ce._wolves:
		w["aggro"] = false
	var p := (t["pos"] as Vector3) + way * float(t["height_m"]) * 0.5
	under["pos"] = Vector3(p.x, lv.world.ground_y_at(p.x, p.z), p.z)
	p += way.cross(Vector3.UP) * 6.0
	by["pos"] = Vector3(p.x, lv.world.ground_y_at(p.x, p.z), p.z)
	# (they come for him: a tree is nothing to his swing then)
	under["aggro"] = true
	_ok("TF7", lv.fight_things(0, 2.2).is_empty(), "with a wolf after him the tree is nothing to his swing")
	under["aggro"] = false
	_ok("TF7", String(lv.fight_things(0, 2.2).get("id", "")) == String(t["id"]), "planted: with none it is")
	ce.set_physics_process(false)
	ce.set_process(false)
	var rec := {slot = 0, way = way, butt = t["pos"], height = t["height_m"]}
	var hp0 := float(under["hp"])
	var hp1 := float(by["hp"])
	tf._crush(rec)
	_ok("TF3", float(under["hp"]) < hp0 - 20.0 and float(by["hp"]) == hp1, "the wolf under it: %.0f to %.0f; the one beside: %.0f to %.0f" % [hp0, under["hp"], hp1, by["hp"]])
	by["aggro"] = false                                    # (they stay still: with one after him the next tree is nothing to his swing)


func _walls() -> void:
	var t := _tree(0.1, 0.6)
	if t.is_empty():
		_ok("TF4", false, "no tree to wall in")
		return
	var ring := StaticBody3D.new()
	for i in 8:
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(3.2, 5.0, 0.3)
		cs.shape = bx
		cs.transform = Transform3D(Basis(Vector3.UP, TAU * i / 8.0), Vector3(0.0, 1.0, 0.0) + Vector3(sin(TAU * i / 8.0), 0.0, cos(TAU * i / 8.0)) * 3.0)
		ring.add_child(cs)
	lv.add_child(ring)
	ring.global_position = t["pos"]
	for i in 4:                                            # (a body is there for a ray from the next step of the physics on)
		await physics_frame
	var none := tf.lane(t, t["face"])
	await _stand(t)
	await _swing(t, 1)
	_ok("TF4", not none.is_finite() and tf.last_words == TreeFelling.text("no_room") and _stands(lv.world, t) and not tf._hewn.has(String(t["id"])), "walls on every side: \"%s\"" % tf.last_words)
	ring.free()
	for i in 4:
		await physics_frame
	_ok("TF4", tf.lane(t, t["face"]).is_finite(), "planted: the walls away, there is room")


func _end() -> void:
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_p, _p + _f, _f])
	lv.prepare_for_teardown()
	lv.queue_free()
	await _frames(4)
	quit(0 if _f == 0 else 1)
