extends SceneTree
## A ride across the whole paged valley, without a rider: the pager's focus point is swept east to west along the
## highroad's line and then corner to corner, and the streaming is held to what PAGING.md promises:
##   the ground under the focus and 250 m ahead of it is always live (blocks load ahead);
##   nothing stays live far behind it (blocks unload), and live blocks and held page fields never pass the numbers
##     the radii allow;
##   after the sweep everything is let go, no node is left, and static memory is back near where it began, but for the
##     stores that fill once (ONCE_MB), each within its own bound; and the second and third ride leave nothing more behind;
##   no error is printed on the way.
## godot --headless --path game --script res://world/region/tests/test_region_sweep.gd [-- speed=33]
## speed: metres a second of the focus point (a gallop is 11; the default is three times that, to keep the run short).

const D := preload("res://world/region/region_design.gd")

## What the first ride past a kind of house or plant makes once and keeps: MB it may add over the first visit.
const ONCE_MB := {"houses": 14.0, "houses' solid shapes": 7.0, "plants' boxes": 10.0, "set pieces of the woods": 6.0, "town furniture": 5.0}
const BOX_SHAPE_BYTES := 2840.0           # a BoxShape3D with its place in the store and the physics server, weighed by emptying 2,620 of them
const MORE_MB := 2.0                      # the third ride over the second

var fails := 0
var errors := 0


class ErrCount extends Logger:
	var owner_ref: WeakRef
	var n := 0
	var first := ""

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		n += 1
		if first == "":
			first = "%s:%d %s %s %s" % [file, line, function, code, rationale]


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var speed := 33.0
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("speed="):
			speed = maxf(a.get_slice("=", 1).to_float(), 1.0)
	var counter := ErrCount.new()
	OS.add_logger(counter)
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(null, 0, {"region": true, "build_visuals": false, "build_dungeon": false, "build_nav": false})
	var rg: RegionPager = vw.region
	_ok(rg != null, "region opened")
	if rg == null:
		quit(1)
		return
	var design := rg.design
	var at := [Vector3(1.0e6, 5, 0)]
	rg.focus_fn = func() -> Array[Vector3]: return [at[0]]
	# What the radii allow. A block is wanted inside load_m and let go beyond unload_m: the blocks that touch a disc of
	# unload_m, plus a ring's worth still in flight. A field is started inside FIELD_M and dropped beyond FIELD_DROP_M.
	var block_cap := _most_rects(128.0, rg.unload_m) + 8
	var field_cap := _most_rects(512.0, RegionPager.FIELD_DROP_M)
	print("     calculated bounds: %d live blocks (%.0f m), %d page fields (%.0f m); focus at %.0f m/s" % [block_cap, rg.unload_m, field_cap, RegionPager.FIELD_DROP_M, speed])
	# A first visit and a let-go, so that what is made once (shared shapes, script caches) is in the baseline.
	var ext := design.playable()
	var start := Vector3(ext.end.x - 12.0, 5.0, 0.0)
	at[0] = start
	await _settle(rg, start, 240000)
	at[0] = Vector3(1.0e6, 5, 0)
	await _empty(rg, 120000)
	# Nothing is drawn here, so no house goes to disk and none is let go (test_country_holds judges that, drawn): the baseline
	# is taken once every kind of the country has grown.
	rg.hold_all = true
	var tw := Time.get_ticks_msec()
	while not rg.site_prefabs_ready() and Time.get_ticks_msec() - tw < 300000:
		await process_frame
	print("     the sites' prefabs all grown %d ms after the first visit's let-go (%d prefabs)" % [Time.get_ticks_msec() - tw, rg.sites_kit._prefabs.size()])
	var nodes0 := _count_nodes(rg)
	var once0 := _once(rg)
	var mem0 := OS.get_static_memory_usage()
	var legs: Array = [
		["east to west", Vector3(ext.end.x - 12.0, 5.0, 0.0), Vector3(ext.position.x + 12.0, 5.0, 40.0)],
		["corner to corner", Vector3(ext.position.x + 12.0, 5.0, ext.position.y + 12.0), Vector3(ext.end.x - 12.0, 5.0, ext.end.y - 12.0)],
	]
	var peak_mem := mem0
	var frame_ms := PackedFloat32Array()    # the pager's main-thread time in each frame of the legs (STREAMING.md)
	rg.stats["commit_us_max"] = 0
	for leg: Array in legs:
		var a: Vector3 = leg[1]
		var b: Vector3 = leg[2]
		var dir := (b - a).normalized()
		var length := a.distance_to(b)
		at[0] = a
		await _settle(rg, a, 240000)
		var t0 := Time.get_ticks_msec()
		var under_miss := 0
		var ahead_miss := 0
		var samples := 0
		var far_live := 0
		var max_live := 0
		var max_fields := 0
		var max_behind := 0.0
		var last_sample := -1000
		var loaded0 := int(rg.stats["loaded"])
		var unloaded0 := int(rg.stats["unloaded"])
		while true:
			var gone := float(Time.get_ticks_msec() - t0) / 1000.0 * speed
			if gone >= length:
				break
			var p := a + dir * gone
			at[0] = p
			await process_frame
			frame_ms.append(rg.frame_us / 1000.0)
			if Time.get_ticks_msec() - last_sample < 200:
				continue
			last_sample = Time.get_ticks_msec()
			samples += 1
			if not rg.ground_live(p.x, p.z) and not RegionGrid.page_rect(Vector2i.ZERO).has_point(Vector2(p.x, p.z)):
				under_miss += 1
			var q := p + dir * 250.0
			if design.extent().has_point(Vector2(q.x, q.z)) and not RegionGrid.page_rect(Vector2i.ZERO).has_point(Vector2(q.x, q.z)) and not rg.ground_live(q.x, q.z):
				ahead_miss += 1
			var live := 0
			for blk in rg._all_blocks:
				if blk.state == RegionPager.LIVE:
					live += 1
					var d := RegionGrid.rect_distance(blk.rect, p.x, p.z)
					max_behind = maxf(max_behind, d)
					if d > rg.unload_m + speed * 4.0 + 64.0:
						far_live += 1
			max_live = maxi(max_live, live)
			var fields := 0
			for pg: RegionPager.Page in rg.pages.values():
				if pg.field != null:
					fields += 1
			max_fields = maxi(max_fields, fields)
			peak_mem = maxi(peak_mem, OS.get_static_memory_usage())
		var secs := float(Time.get_ticks_msec() - t0) / 1000.0
		_ok(under_miss == 0 and ahead_miss == 0, "%s (%.0f m in %.0f s): the ground under the focus was live at every one of %d looks (%d misses) and so was the ground 250 m ahead (%d misses)" % [leg[0], length, secs, samples, under_miss, ahead_miss])
		_ok(far_live == 0 and int(rg.stats["unloaded"]) > unloaded0, "%s: blocks were let go behind: %d loaded and %d let go on the way; the farthest live block was %.0f m from the focus (none left beyond %.0f m)" % [leg[0], int(rg.stats["loaded"]) - loaded0, int(rg.stats["unloaded"]) - unloaded0, max_behind, rg.unload_m + speed * 4.0 + 64.0])
		_ok(max_live <= block_cap and max_fields <= field_cap, "%s: at most %d blocks live (bound %d) and %d page fields held (bound %d)" % [leg[0], max_live, block_cap, max_fields, field_cap])
	at[0] = Vector3(1.0e6, 5, 0)
	await _empty(rg, 180000)
	for _k in 10:
		await process_frame
	var mem1 := OS.get_static_memory_usage()
	var nodes1 := _count_nodes(rg)
	_ok(int(rg.stats["blocks_live"]) == 0 and nodes1 == nodes0, "after the sweep everything is let go: %d blocks live, %d nodes under the pager (%d before)" % [int(rg.stats["blocks_live"]), nodes1, nodes0])
	var once1 := _once(rg)
	var named := 0.0
	var told := PackedStringArray()
	var over := PackedStringArray()
	for k: String in ONCE_MB:
		var more := float(once1[k]) - float(once0[k])
		named += more
		told.append("%s %.1f" % [k, more])
		if more > float(ONCE_MB[k]):
			over.append("%s %.1f of %.0f" % [k, more, ONCE_MB[k]])
	_ok(over.is_empty(), "what is made once and kept stays within its bounds, MB: %s%s" % [", ".join(told), "" if over.is_empty() else "; over: " + ", ".join(over)])
	var rest := (mem1 - mem0) / 1048576.0 - named
	_ok(absf(rest) < 48.0, "static memory is back where it began: %.0f MB before, %.0f MB at the peak of the sweep, %.0f MB after; without what is made once %+.0f MB" % [mem0 / 1048576.0, peak_mem / 1048576.0, mem1 / 1048576.0, rest])
	# Twice more: what fills once has filled, and what grows with every ride shows.
	var after: Array[float] = [mem1 / 1048576.0]
	for _r in 2:
		for leg: Array in legs:
			at[0] = leg[1]
			await _settle(rg, leg[1], 240000)
			var t1 := Time.get_ticks_msec()
			var far := (leg[1] as Vector3).distance_to(leg[2])
			while (Time.get_ticks_msec() - t1) / 1000.0 * speed < far:
				at[0] = (leg[1] as Vector3).lerp(leg[2], (Time.get_ticks_msec() - t1) / 1000.0 * speed / far)
				await process_frame
		at[0] = Vector3(1.0e6, 5, 0)
		await _empty(rg, 180000)
		for _k in 10:
			await process_frame
		after.append(OS.get_static_memory_usage() / 1048576.0)
	_ok(after[2] - after[1] < MORE_MB, "three rides leave %.1f, %.1f and %.1f MB: the third %+.2f MB over the second" % [after[0], after[1], after[2], after[2] - after[1]])
	var fs := frame_ms.duplicate()
	fs.sort()
	print("     the pager's main-thread time a frame on the legs (%d frames): worst %.2f ms, 99th percentile %.2f ms, median %.2f ms; worst step %d us (%s); %d blocks loaded in all" % [
		fs.size(), fs[fs.size() - 1] if not fs.is_empty() else 0.0, fs[int(fs.size() * 0.99)] if not fs.is_empty() else 0.0, fs[fs.size() / 2] if not fs.is_empty() else 0.0, rg.stats["commit_us_max"], rg.stats["step_max"], int(rg.stats["loaded"])])
	var jobs: Array = rg.stats["block_job_ms"]
	if not jobs.is_empty():
		var sorted := jobs.duplicate()
		sorted.sort()
		print("     block job on a worker: median %.0f ms, slowest %.0f ms" % [sorted[sorted.size() / 2], sorted[sorted.size() - 1]])
	vw.queue_free()
	await process_frame
	await process_frame
	OS.remove_logger(counter)
	_ok(counter.n == 0, "no error was printed (%d; first: %s)" % [counter.n, counter.first])
	print("REGION SWEEP: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)


## The most squares of side `side` (a lattice of them) that a disc of radius `r` can touch, wherever it stands.
static func _most_rects(side: float, r: float) -> int:
	var best := 0
	for oy in 8:
		for ox in 8:
			var cx := float(ox) / 8.0 * side
			var cz := float(oy) / 8.0 * side
			var n := 0
			var reach := int(ceil(r / side)) + 1
			for j in range(-reach, reach + 1):
				for i in range(-reach, reach + 1):
					if RegionGrid.rect_distance(Rect2(float(i) * side, float(j) * side, side, side), cx, cz) <= r:
						n += 1
			best = maxi(best, n)
	return best


## What each store of ONCE_MB weighs now, in MB.
static func _once(rg: RegionPager) -> Dictionary:
	var seen := {}
	var out := {
		"houses": _weigh(rg.sites_kit._prefabs, seen),
		"houses' solid shapes": _weigh(rg.sites_kit._shapes, seen),
		"plants' boxes": rg._shapes.size() * BOX_SHAPE_BYTES,
		"set pieces of the woods": _weigh(rg.places._known, seen) if is_instance_valid(rg.places) else 0.0,
		"town furniture": _weigh(SettlementDress._prefabs, seen),
	}
	for k: String in out:
		out[k] = float(out[k]) / 1048576.0
	return out


static func _weigh(v: Variant, seen: Dictionary, deep := 0) -> float:
	if deep > 24:
		return 0.0
	match typeof(v):
		TYPE_PACKED_BYTE_ARRAY: return v.size()
		TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_FLOAT32_ARRAY: return v.size() * 4.0
		TYPE_PACKED_INT64_ARRAY, TYPE_PACKED_FLOAT64_ARRAY, TYPE_PACKED_VECTOR2_ARRAY: return v.size() * 8.0
		TYPE_PACKED_VECTOR3_ARRAY: return v.size() * 12.0
		TYPE_PACKED_COLOR_ARRAY, TYPE_PACKED_VECTOR4_ARRAY: return v.size() * 16.0
		TYPE_PACKED_STRING_ARRAY: return v.size() * 48.0
		TYPE_STRING: return (v as String).length() * 4.0
		TYPE_ARRAY:
			var n := (v as Array).size() * 24.0
			for x: Variant in v:
				n += _weigh(x, seen, deep + 1)
			return n
		TYPE_DICTIONARY:
			var d := (v as Dictionary).size() * 80.0
			for k: Variant in v:
				d += _weigh(k, seen, deep + 1) + _weigh(v[k], seen, deep + 1)
			return d
		TYPE_OBJECT:
			if not is_instance_valid(v) or seen.has(v.get_instance_id()):
				return 0.0
			seen[v.get_instance_id()] = true
			if v is ConcavePolygonShape3D:
				return _weigh(v.get_faces(), seen)
			if v is ArrayMesh:
				var m := 0.0
				for i in v.get_surface_count():
					m += _weigh(v.surface_get_arrays(i), seen)
				return m
			var o := 0.0
			for p: Dictionary in (v as Object).get_property_list():
				if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
					o += _weigh(v.get(p["name"]), seen, deep + 1)
			return o
	return 0.0


## Waits until every block wanted round `p` is live.
func _settle(rg: RegionPager, p: Vector3, limit_ms: int) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < limit_ms:
		var missing := 0
		for b in rg._all_blocks:
			if RegionGrid.rect_distance(b.rect, p.x, p.z) < rg.load_m and b.state != RegionPager.LIVE:
				missing += 1
		if missing == 0:
			return
		await process_frame


## Waits until no block is live and no page field is held.
func _empty(rg: RegionPager, limit_ms: int) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < limit_ms:
		var busy := rg._all_blocks.any(func(b: RegionPager.Block) -> bool: return b.state != RegionPager.IDLE)
		if not busy and not rg.pages.values().any(func(pg: RegionPager.Page) -> bool: return pg.field != null or pg.task >= 0):
			return
		await process_frame


static func _count_nodes(n: Node) -> int:
	var c := 1
	for k in n.get_children():
		if not k.is_queued_for_deletion():
			c += _count_nodes(k)
	return c
