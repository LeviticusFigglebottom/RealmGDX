extends SceneTree
## Where a frame of the walked valley goes, with nothing happening and with foes about him: the frame cut into what the game's own thread
## does in its steps, in its turn, in the drawing it hands over, and what is left (the wait for the card or the screen), beside the
## card's own time. No waiting for the screen's beat. A build with clocks in its functions (tools/perf/pf.gd) also tells who took the turn.
##   godot --path game --script res://tools/perf/tick_split.gd -- [secs=12] [foes=0,6] [weather=1] [beat=1: keep the screen's beat]
##   ab=all,rest,ask,road,doll: the savings one by one and together, switched off and on every 90 frames in the one journey, so that whatever
##   else weighs on the machine weighs on both alike

const LJ := preload("res://tests/life/life_journey.gd")

var v: LivingValley
var on := false
var rows: Array = []                      # [whole, steps' time, turn, drawing, steps, card, clocks]
var _pf: Script = load("res://tools/perf/pf.gd") if ResourceLoader.exists("res://tools/perf/pf.gd") else null
var _from := 0
var _step_at := 0
var _step_us := 0
var _steps := 0
var _turn_at := 0
var _turn_us := 0
var _draw_at := 0
var _draw_us := 0
var _vr: RID


class Late extends Node:
	var host: Object

	func _process(_d: float) -> void:
		host.call(&"_turn_over")

	func _physics_process(_d: float) -> void:
		host.call(&"_step_over")


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _physics_process(_d: float) -> bool:
	_step_at = Time.get_ticks_usec()
	return false


func _step_over() -> void:
	_step_us += Time.get_ticks_usec() - _step_at
	_steps += 1


func _process(_d: float) -> bool:
	var t := Time.get_ticks_usec()
	if on and _from > 0:
		rows.append([(t - _from) / 1000.0, _step_us / 1000.0, _turn_us / 1000.0, _draw_us / 1000.0, _steps, RenderingServer.viewport_get_measured_render_time_gpu(_vr), (_pf.get(&"F") as Dictionary).duplicate() if _pf != null else {}])
	if _pf != null:
		(_pf.get(&"F") as Dictionary).clear()
	_from = t
	_turn_at = t
	_step_us = 0
	_steps = 0
	_draw_us = 0
	return false


func _turn_over() -> void:
	_turn_us = Time.get_ticks_usec() - _turn_at


func _mid(a: Array) -> float:
	var b := a.duplicate()
	b.sort()
	return b[b.size() / 2]


func _tell(what: String) -> void:
	var cols: Array = []
	for i in 6:
		cols.append(rows.map(func(r: Array) -> float: return float(r[i])))
	var rest := rows.map(func(r: Array) -> float: return r[0] - r[1] - r[2] - r[3])
	var mean := func(a: Array) -> float: return a.reduce(func(x: float, y: float) -> float: return x + y, 0.0) / maxi(1, a.size())
	print("TS %s: %d frames, whole %.1f (mean %.1f, longest %.0f) | steps' own %.1f mean, %.2f steps a frame, %.1f each | turn %.1f mean %.1f longest %.0f | drawing %.1f mean %.1f | left %.1f mean %.1f | card %.1f mean %.1f" % [what, rows.size(),
		_mid(cols[0]), mean.call(cols[0]), cols[0].max(), mean.call(cols[1]), mean.call(cols[4]), mean.call(cols[1]) / maxf(0.01, mean.call(cols[4])),
		_mid(cols[2]), mean.call(cols[2]), cols[2].max(), _mid(cols[3]), mean.call(cols[3]), _mid(rest), mean.call(rest), _mid(cols[5]), mean.call(cols[5])])
	if _pf != null:
		var p: Dictionary = _pf.get(&"P")
		var ks := p.keys()
		for by: int in [1, 0]:
			ks.sort_custom(func(a: String, b: String) -> bool: return p[a][by] > p[b][by])
			for k: String in ks.slice(0, 30):
				print("TS   %s %-52s %7.3f ms a frame, whole %7.3f, %6.2f calls" % ["own  " if by == 1 else "whole", k, p[k][1] / 1000.0 / rows.size(), p[k][0] / 1000.0 / rows.size(), float(p[k][2]) / rows.size()])
	var worst := rows.duplicate()
	worst.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for r: Array in worst.slice(0, 6):
		var f: Dictionary = r[6]
		var fk := f.keys()
		fk.sort_custom(func(a: String, b: String) -> bool: return f[a] > f[b])
		print("TS   long %.0f ms: steps %.1f (%d), turn %.1f, drawing %.1f, card %.1f; %s" % [r[0], r[1], r[4], r[2], r[3], r[5], ", ".join(fk.slice(0, 9).map(func(k: String) -> String: return "%s %.1f" % [k, f[k] / 1000.0]))])


func _watch(what: String, secs: float, fight: Callable = Callable()) -> void:
	rows = []
	if _pf != null:
		(_pf.get(&"P") as Dictionary).clear()
	on = true
	var end := Time.get_ticks_msec() + int(secs * 1000.0)
	while Time.get_ticks_msec() < end:
		if fight.is_valid():
			fight.call()
		for i in 6:
			await physics_frame
	on = false
	_tell(what)


func _as_before(what: String, yes: bool) -> void:
	if what in ["all", "rest"]:
		VoxelRig.as_before = yes
	if what in ["all", "ask"]:
		v.hud.get_script().set(&"ask_whole", yes)
	if what in ["all", "road"]:
		(ValleyLife.of(v).provider("roadlife") as RoadLife).one_a_frame = not yes
	if what in ["all", "doll"]:
		(load("res://scenes/menu/creator/hero_preview.gd") as Script).set(&"planted_always", yes)


func _ab(what: String, secs: float) -> void:
	var side := [[], []]
	var end := Time.get_ticks_msec() + int(secs * 1000.0)
	var k := 0
	while Time.get_ticks_msec() < end or k % 2 != 0:
		_as_before(what, k % 2 == 0)
		on = false
		for i in 8:                       # (what was owed at the change is paid)
			await process_frame
		rows = []
		on = true
		for i in 90:
			await process_frame
		(side[k % 2] as Array).append_array(rows)
		k += 1
	on = false
	_as_before(what, false)
	for s in 2:
		var line := "TS AB %-5s %s %5d frames" % [what, ["before", "after "][s], (side[s] as Array).size()]
		for c: Array in [["whole", 0], ["turn", 2]]:
			var a: Array = (side[s] as Array).map(func(r: Array) -> float: return r[c[1]])
			a.sort()
			var n := a.size()
			line += " | %s mean %.2f middle %.2f 90th %.2f 99th %.2f longest %.1f" % [c[0], a.reduce(func(x: float, y: float) -> float: return x + y, 0.0) / n, a[n / 2], a[n * 9 / 10], a[n * 99 / 100], a[-1]]
		print(line)


func _run() -> void:
	var o := {"secs": "12", "foes": "0,6", "weather": "1", "beat": "0"}
	for a: String in OS.get_cmdline_user_args():
		if a.contains("="):
			o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var j: Dictionary = await LJ.begin(self, "tick_split")
	v = j.get("v")
	if v == null:
		print("TS FAIL ", j.get("error"))
		quit(1)
		return
	var late := Late.new()
	late.host = self
	late.process_priority = 1 << 30
	late.process_physics_priority = 1 << 30
	root.add_child(late)
	_vr = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_vr, true)
	RenderingServer.frame_pre_draw.connect(func() -> void: _draw_at = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func() -> void: _draw_us = Time.get_ticks_usec() - _draw_at)
	for i in 900:
		await process_frame
	for i in 12:                          # the opening card and the talk are over before anything is measured
		if not v.card_hold() and not v._is_any_modal_open():
			break
		for down: bool in [true, false]:
			var e := InputEventKey.new()
			e.keycode = KEY_ESCAPE
			e.physical_keycode = KEY_ESCAPE
			e.pressed = down
			Input.parse_input_event(e)
			for k in 20:
				await process_frame
	if v.card_hold():
		print("TS FAIL a card still holds the world")
		quit(1)
		return
	if o["beat"] == "0":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	v.player_ctrl.set(&"force_captured_input_for_test", true)
	v.player_ctrl.set(&"mouse_owner", null)
	print("TS begins: residents %d, a page open %s, screen's beat %d, fps cap %d" % [v.ai_director.residents.agents.size(), v._is_any_modal_open(), DisplayServer.window_get_vsync_mode(), Engine.max_fps])
	var enc := v.combat_encounters
	var here := v.player_actor.global_position
	var secs := float(o["secs"])
	for ns: String in String(o["foes"]).split(","):
		var n := int(ns)
		LJ.stand(v, here)
		for k in n:
			var way := Vector3(sin(TAU * k / n), 0.0, cos(TAU * k / n))
			enc.spawn_battle_fighter({"id": "ts_%d" % k, "display_name": "Outlaw", "kind": "bandit", "faction": "x", "archetype": ["arming_sword", "ash_spear", "flanged_mace"][k % 3],
				"material_tier": "iron", "shield_kind": "", "hp": 4000.0, "poise": 400.0, "armor_dr": 0.0, "attack_damage": 4.0, "attack_poise": 1.0,
				"windup_sec": 0.45, "active_sec": 0.15, "recover_sec": 0.5, "move_speed": 3.0, "pos": LJ.ground(v, here + way * 3.0), "side": "b",
				"brain_id": "bandit_skirmisher", "with_trail": false})
			var man: Dictionary = enc._fighters[-1]
			man["aggro"] = true
			man["state"] = "chase"
		for i in 120:
			await physics_frame
		var a := v.player_actor
		await _watch("%d foes" % n, secs, (func() -> void:
			a.vitals.hp = a.vitals.max_hp
			a.vitals.stamina = a.vitals.max_stamina
			if a.fsm.is_attack():
				Input.action_release(&"attack")
			else:
				Input.action_press(&"attack")) if n > 0 else Callable())
		Input.action_release(&"attack")
		for k in n:
			enc.remove_battle_fighter("ts_%d" % k)
		for i in 60:
			await physics_frame
	if o.has("ab"):
		for what: String in String(o["ab"]).split(","):
			await _ab(what, float(o.get("absecs", "30")))
	if o.has("who"):                      # the bodies there are, by whose they are: how many, shown, seen by nobody, casting, near
		var by := {}
		for n: Node in get_nodes_in_group(&"voxel_rig"):
			var r := n as VoxelRig
			if r == null:
				continue
			var par := r.get_parent()
			var ps: Variant = par.get_script() if par != null else null
			var k := "%s<%s" % [(r.get_script() as Script).resource_path.get_file(), (ps as Script).resource_path.get_file() if ps is Script else String(par.name).rstrip("0123456789") if par != null else "-"]
			var e: Array = by.get_or_add(k, [0, 0, 0, 0, 0, 0])
			var d := r.global_position.distance_to(here)
			var shown := r.is_visible_in_tree()
			for t: Array in [[0, true], [1, shown], [2, shown and r.overlooked], [3, shown and r.get(&"_casts") != false], [4, shown and d < 14.0], [5, shown and FigureModel.out_of_sight(self, r.global_position)]]:
				e[t[0]] += int(t[1])
		for k: String in by:
			print("TS who %-60s all %d, shown %d, overlooked %d, casting %d, within 14 m %d, out of the picture %d" % ([k] + by[k]))
	if o.has("asks"):                     # what the interact key's words cost, asked over and over
		if _pf != null:
			(_pf.get(&"P") as Dictionary).clear()
		rows = []
		var us := 0
		for i in int(o["asks"]):
			var t := Time.get_ticks_usec()
			v.interact_prompt()
			us += Time.get_ticks_usec() - t
			rows.append([0.0, 0.0, 0.0, 0.0, 0, 0.0, {}])
			await process_frame
		print("TS asked %s times: %.2f ms each; the clocks below hold the frames between as well" % [o["asks"], us / 1000.0 / int(o["asks"])])
		_tell("asks")
	if o["weather"] == "1":
		for i in 3:
			var t := Time.get_ticks_usec()
			v.apply_live_weather_to_scene()
			print("TS weather laid on the scene afresh: %.1f ms" % ((Time.get_ticks_usec() - t) / 1000.0))
			await process_frame
	var sh: Object = v.hud_orchestrator.screens_host
	print("TS pages built (ms): ", sh.get(&"page_build_ms") if sh != null else "-")
	print("TS DONE")
	OS.kill(OS.get_process_id())
