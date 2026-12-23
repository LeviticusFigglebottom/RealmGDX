extends "res://world/settlement/tools/settlement_photos.gd"
## Who makes the slowest frames (a window, the real game): at a settlement's entrance and square, frame by frame, every node with a
## script _process or _physics_process is called and timed from here instead of by the engine, in the engine's order, so a slow
## frame has names.
##   REALM_REGION=1 godot --path game --script res://tools/perf/slow_frames.gd -- out=<dir> --saves-root=<dir> --prefs-dir=<dir> hours=12 only=hamlet_1 [frames=2500]
## Prints SLOW lines: the middle, 99th and longest frame; each frame 1.4 times the middle with its dearest nodes, the card's and the
## render thread's time and what is left over; then who stood first in those frames, how often. Every frame of a driven pass goes to
## <dir>/frames_<place>.csv with its wall clock (side by side with a log of the PC's other load), the HUD and the people's part split
## into their own pieces, and `yard`: the same small sum worked out each frame. When that is slow too, the PC was busy, not the game.

var _many := 2500
var _row := {}                 # name -> us, this frame
var _steps := 0
var _place := ""


class Driver extends Node:
	var on: Array[Node] = []
	var physics := false
	var host: Object

	func _process(dt: float) -> void:
		if not physics:
			_all(dt, &"_process")

	func _physics_process(dt: float) -> void:
		if physics:
			host.set("_steps", int(host.get("_steps")) + 1)
			_all(dt, &"_physics_process")

	func _all(dt: float, f: StringName) -> void:
		var row: Dictionary = host.get("_row")
		for n: Variant in on:
			if not is_instance_valid(n) or not (n as Node).is_inside_tree() or not (n as Node).can_process():
				continue
			var nd := n as Node
			if nd.is_processing() if not physics else nd.is_physics_processing():
				continue                      # the game has switched it on again itself: the engine calls it
			var t := Time.get_ticks_usec()
			if nd is ValleyHUD and not physics:              # its _process, piece by piece (valley_hud.gd)
				for piece: Array in [[&"tick_hud_effects", [dt]], [&"_sync_compass_and_prompt_from_parent", []], [&"_update_lock_marker", []]]:
					var th := Time.get_ticks_usec()
					nd.callv(piece[0], piece[1])
					row["screen:" + String(piece[0])] = Time.get_ticks_usec() - th
			else:
				nd.call(f, dt)
			var us := Time.get_ticks_usec() - t
			if us > 40 and is_instance_valid(n):
				var sc := nd.get_script() as Script
				var k := "%s %s" % [f, sc.resource_path.get_file() if sc != null and sc.resource_path != "" else String(nd.name)]
				row[k] = int(row.get(k, 0)) + us


func _run() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("frames="):
			_many = a.get_slice("=", 1).to_int()
	_views.assign(["a_entrance", "b_square"])
	await super()


func _save(name: String) -> void:
	if DisplayServer.get_name() != "headless":              # a trial without a window draws nothing
		await super(name)
	await _seconds(2.0)
	var vr := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vr, true)
	print("SLOW at %s" % name)
	_place = name
	var many := _many
	_many = mini(many, 600)               # the engine's own way of calling them: a short look, to see that driving them costs nothing
	await _pass("as it is", vr)
	_many = many
	var d := [Driver.new(), Driver.new()]
	var saved: Array = [[], []]
	for k in 2:
		d[k].physics = k == 1
		d[k].host = self
		var all: Array[Node] = []
		for n: Node in root.find_children("*", "", true, false):
			var sc := n.get_script() as Script
			if sc == null or n == d[0] or n == d[1]:
				continue
			if (n.is_processing() if k == 0 else n.is_physics_processing()) and n.has_method(&"_process" if k == 0 else &"_physics_process"):
				all.append(n)
		var at := {}
		for i in all.size():
			at[all[i]] = i
		var physics: bool = k == 1
		all.sort_custom(func(x: Node, y: Node) -> bool:
			var px := x.process_physics_priority if physics else x.process_priority
			var py := y.process_physics_priority if physics else y.process_priority
			return px < py if px != py else int(at[x]) < int(at[y]))
		for n2: Node in all:
			if k == 0:
				n2.set_process(false)
			else:
				n2.set_physics_process(false)
		saved[k] = all
		d[k].on = all
		root.add_child(d[k])
	print("SLOW   driven from here: %d nodes a frame, %d a step" % [saved[0].size(), saved[1].size()])
	await _pass("driven", vr)
	for k in 2:
		d[k].queue_free()
		for n3: Variant in saved[k]:
			if is_instance_valid(n3):
				if k == 0:
					(n3 as Node).set_process(true)
				else:
					(n3 as Node).set_physics_process(true)


func _pass(what: String, vr: RID) -> void:
	var lv := _valley()
	var rg: RegionPager = (lv.get("world") as ValleyWorld).region
	var dir: AiDirector = lv.get("ai_director")
	var rows: Array = []
	await process_frame
	var prev := Time.get_ticks_usec()
	for i in _many:
		_row = {}
		_steps = 0
		var ty := Time.get_ticks_usec()
		var sum_y := 0
		for y in 3000:
			sum_y += (y * 7) ^ i
		var yard := Time.get_ticks_usec() - ty
		await process_frame
		var now := Time.get_ticks_usec()
		# `process_frame` comes before the nodes' _process: what this row holds is the frame that has just ended.
		rows.append([(now - prev) / 1000.0, _row, RenderingServer.viewport_get_measured_render_time_gpu(vr), RenderingServer.viewport_get_measured_render_time_cpu(vr),
			RenderingServer.get_frame_setup_time_cpu(), _steps, rg.frame_us / 1000.0 if rg != null else 0.0, str(rg.get("_frame_top")) if rg != null else "", str(dir.last_parts) if dir != null else "", i, yard, Time.get_unix_time_from_system()])
		prev = now
	if what == "driven" and DirAccess.dir_exists_absolute(_out):
		var csv := FileAccess.open(_out.path_join("frames_%s.csv" % _place), FileAccess.WRITE)
		csv.store_line("frame;ms;yard_us;unix;card;render;setup;steps;pager;pager_top;parts;nodes")
		for r: Array in rows:
			csv.store_line(";".join([r[9], r[0], r[10], "%.3f" % r[11], r[2], r[3], r[4], r[5], r[6], r[7], r[8], JSON.stringify(r[1])].map(func(v: Variant) -> String: return str(v))))
	var t: Array = rows.map(func(r: Array) -> float: return r[0])
	t.sort()
	print("SLOW   %s, %d frames: middle %.2f, 99th %.2f, 99.9th %.2f, longest %.2f ms" % [what, _many, t[_many / 2], t[int(_many * 0.99)], t[int(_many * 0.999)], t[_many - 1]])
	var first := {}
	var shown := 0
	var n := 0
	for r: Array in rows:
		if float(r[0]) < float(t[_many / 2]) * 1.4:
			continue
		n += 1
		var ks: Array = (r[1] as Dictionary).keys()
		ks.sort_custom(func(x: String, y: String) -> bool: return int(r[1][x]) > int(r[1][y]))
		var sum := 0
		ks = ks.filter(func(k: String) -> bool: return not k.begins_with("screen:"))       # pieces of a node already counted
		for k: String in ks:
			sum += int(r[1][k])
		if not ks.is_empty():
			first[ks[0]] = int(first.get(ks[0], 0)) + 1
		if shown < 25:
			shown += 1
			print("SLOW     frame %4d %5.1f ms: scripts %.1f (%s); card %.1f, render thread %.1f + %.1f, steps %d, pager %.1f %s; people's parts %s" % [r[9], r[0], sum / 1000.0,
				", ".join(ks.slice(0, 5).map(func(k: String) -> String: return "%s %.1f" % [k, int(r[1][k]) / 1000.0])), r[2], r[3], r[4], r[5], r[6], r[7], r[8]])
	print("SLOW   %s: %d frames over 1.4 times the middle; first among the nodes in them: %s" % [what, n, first])
