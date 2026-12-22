extends "res://scenes/valley/tests/test_foes_come.gd"
## What the first blow that lands on the hero costs, and the two after it: in a dungeon of the live valley a foe's own
## attack_hit goes through the bestiary (DungeonBestiary._consume_events), with every listener of it timed and named, the
## sounds it had to read, and the 40 frames after it (in a window: shader pipelines show only there).
##   cold       leaves the sounds on the disk until they are needed (without SoundBank.warm)
##   star=<dir> saves the star of a landed blow 1.2 m before the lens, and as it was before it was held in as one
##   still      deals no first blow at all: is a long frame after it the blow's, or only due at that time?
##   name       runs every scripted _process and _physics_process from here, timed, and names what a long frame was made of
## godot [--headless] --path game --script res://tools/perf/first_blow_perf.gd -- slots=1 [cold] [star=<dir>]

const LONG_MS := 45.0

var _ms: Dictionary = {}
var _drv: Driver = null


## Calls the scripted _process and _physics_process of the whole tree in its order, each behind a clock.
class Driver extends Node:
	var took: Dictionary = {}
	var born: Array[String] = []
	var own: Dictionary = {}              # node id -> [process, physics] taken over

	func take(top: Node) -> void:
		process_priority = -1000
		var stack: Array[Node] = [top]
		while not stack.is_empty():
			var n: Node = stack.pop_back()
			stack.append_array(n.get_children())
			if n == self or n.get_script() == null or own.has(n.get_instance_id()):
				continue
			var p := n.is_processing() and n.has_method(&"_process")
			var f := n.is_physics_processing() and n.has_method(&"_physics_process")
			if p or f:
				own[n.get_instance_id()] = [p, f]
				if p: n.set_process(false)
				if f: n.set_physics_process(false)

	func _all(which: int, dt: float) -> void:
		var rows: Array[Node] = []
		for id: int in own.keys():
			if is_instance_id_valid(id) and own[id][which]:
				var n := instance_from_id(id) as Node
				if n.is_inside_tree() and n.can_process():
					rows.append(n)
		var pr := &"process_priority" if which == 0 else &"process_physics_priority"
		rows.sort_custom(func(x: Node, y: Node) -> bool: return int(x.get(pr)) < int(y.get(pr)) if x.get(pr) != y.get(pr) else y.is_greater_than(x))
		for n: Node in rows:
			if not is_instance_valid(n):
				continue
			var who := "%s.%s" % [(n.get_script() as Script).resource_path.get_file(), "_process" if which == 0 else "_physics"]
			var t := Time.get_ticks_usec()
			if which == 0: n._process(dt)
			else: n._physics_process(dt)
			took[who] = float(took.get(who, 0.0)) + (Time.get_ticks_usec() - t) / 1000.0

	func _process(dt: float) -> void:
		_all(0, dt)

	func _physics_process(dt: float) -> void:
		_all(1, dt)


func _initialize() -> void:
	if OS.get_cmdline_user_args().has("cold"):
		OS.set_environment("REALM_COLD_COMBAT", "1")
	super._initialize()


func _frames_after(n: int) -> Array:
	var out: Array = []
	var t := Time.get_ticks_usec()
	for i in n:
		if _drv != null:
			_drv.took.clear()
			_drv.born.clear()
		await process_frame
		var now := Time.get_ticks_usec()
		out.append(snappedf((now - t) / 1000.0, 0.1))
		if _drv != null and (now - t) / 1000.0 > LONG_MS:
			var by: Array = _drv.took.keys()
			by.sort_custom(func(x: String, y: String) -> bool: return float(_drv.took[x]) > float(_drv.took[y]))
			print("  HIT LONG frame %d, %.1f ms: %s; nodes born %d %s" % [i, (now - t) / 1000.0, by.slice(0, 5).map(func(k: String) -> String: return "%s %.1f" % [k, _drv.took[k]]), _drv.born.size(), _drv.born.slice(0, 12)])
		t = now
	return out


## Every listener of `sig` is put behind a clock.
func _clock(sig: Signal, argc: int) -> void:
	for cn: Dictionary in sig.get_connections():
		var c: Callable = cn.callable
		var who := "%s > %s.%s" % [sig.get_name(), c.get_object().get_script().resource_path.get_file() if c.get_object() != null and c.get_object().get_script() != null else "?", c.get_method()]
		sig.disconnect(c)
		var timed := func(args: Array) -> void:
			var t := Time.get_ticks_usec()
			c.callv(args)
			_ms[who] = float(_ms.get(who, 0.0)) + (Time.get_ticks_usec() - t) / 1000.0
		match argc:
			1: sig.connect(func(x: Variant) -> void: timed.call([x]))
			2: sig.connect(func(x: Variant, y: Variant) -> void: timed.call([x, y]))


func _level(slot: int) -> void:
	lv.world.ensure_dungeon(slot, lv.world.roster_spec(slot))
	var b := await _enter(slot)
	if b == null:
		print("  HIT no foes in slot %d" % slot)
		return
	b.hold_still = true
	var r: Dictionary = b.occupants.filter(func(x: Dictionary) -> bool: return bool(x.alive) and not bool(x.get("lurk", false)))[0]
	_clock(a.noise, 2)
	_clock(a.hit_taken, 1)
	_clock(b.enemy_attack_resolved, 1)
	if OS.get_cmdline_user_args().has("name"):
		_drv = Driver.new()
		root.add_child(_drv)
		_drv.take(lv)
		node_added.connect(func(n: Node) -> void: _drv.born.append("%s<%s" % [n.name, n.get_parent().name if n.get_parent() != null else &""]))
	await _frames_after(60)
	print("  HIT resting frames ms ", await _frames_after(20), " sounds ready ", lv.sound_bank.cache_size())
	if OS.get_cmdline_user_args().has("still"):
		print("  HIT frames without a blow ms ", await _frames_after(130))
	for round in 3:
		r.cell = b.world_to_cell(a.global_position + a.global_basis.z * 1.1)
		(r.ai as MonsterAI).events_log.append({"kind": "attack_hit", "slot": lv.local_slot, "dmg": 2.0})
		var had: Array = lv.sound_bank._stream_cache.keys()
		var out := {"events": [], "player_damage_applied": 0.0}
		_ms.clear()
		var t := Time.get_ticks_usec()
		b._consume_events(r, [{"slot": lv.local_slot, "actor": a, "untouchable": false}], out, null, Vector3.ZERO)
		var whole := (Time.get_ticks_usec() - t) / 1000.0
		var read: Array = lv.sound_bank._stream_cache.keys().filter(func(k: Variant) -> bool: return not had.has(k))
		print("  HIT blow %d: %s, %.1f ms, by listener %s, sounds read now %s" % [round + 1, (out.events as Array).map(func(e: Dictionary) -> String: return String(e.get("result", ""))), whole, _ms, read])
		print("  HIT frames after ms ", await _frames_after(40))
		_heal()
		await _frames_after(90)
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("star="):
			for was: bool in [false, true]:
				var cam := lv.player_ctrl.cam
				var fx: CombatFeedbackVfx = lv.combat_feedback_vfx
				fx._flash_star(cam.global_position - cam.global_basis.z * 1.2 - cam.global_basis.y * 0.3, CombatFeedbackVfx.IMPACT_STAR_SCREEN, 1.0)
				if was:
					for c: Dictionary in fx._cubes:
						c.erase("mid")
				await _frames_after(3)
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(arg.trim_prefix("star=").path_join("star_%s.png" % ("was" if was else "now")))
				fx.clear_all()
				await _frames_after(3)
