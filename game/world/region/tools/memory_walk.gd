extends "res://world/settlement/tools/tier_frames.gd"
## What the country costs in memory, one place a process: at home, in the place once it is whole, and 40 s after leaving it.
##
##   REALM_REGION=1 godot [--headless] --path game --script res://world/region/tools/memory_walk.gd -- --saves-root=<dir> \
##       --prefs-dir=<dir> place=home|village:hearthfolk|town:fjordfolk|city:imperial [quit_s=280] [min_free_mb=1000]
##
## place=home is an untouched journey, no place visited; with REALM_REGION=0 the home valley alone. Lines begin with "M".
## Without a window the engine keeps the card's buffers in its own static memory: subtract "card buffers found" there.
## It ends itself when the machine has less than min_free_mb left.
var _peak := {"static": 0, "video": 0}
var _min_free_mb := 1000

func _mb(v: float) -> int:
	return int(v / 1048576.0)

func _look() -> void:
	_peak["static"] = maxi(_peak["static"], OS.get_static_memory_usage())
	_peak["video"] = maxi(_peak["video"], int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)))
	if int(OS.get_memory_info()["free" if OS.get_name() == "Windows" else "available"]) < _min_free_mb << 20:
		print("M stopped: under %d MB free on this machine" % _min_free_mb)
		OS.kill(OS.get_process_id())

func _size(v: Variant, seen: Dictionary, deep := 0) -> int:
	if deep > 12:
		return 0
	match typeof(v):
		TYPE_DICTIONARY:
			var n := 0
			for k: Variant in v:
				n += 40 + _size(v[k], seen, deep + 1)
			return n
		TYPE_ARRAY:
			var n2 := 0
			for x: Variant in v:
				n2 += 24 + _size(x, seen, deep + 1)
			return n2
		TYPE_PACKED_BYTE_ARRAY: return v.size()
		TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_FLOAT32_ARRAY: return v.size() * 4
		TYPE_PACKED_INT64_ARRAY, TYPE_PACKED_FLOAT64_ARRAY, TYPE_PACKED_VECTOR2_ARRAY: return v.size() * 8
		TYPE_PACKED_VECTOR3_ARRAY: return v.size() * 12
		TYPE_PACKED_COLOR_ARRAY, TYPE_PACKED_VECTOR4_ARRAY: return v.size() * 16
		TYPE_STRING: return (v as String).length() * 4
		TYPE_OBJECT:
			if not is_instance_valid(v) or seen.has((v as Object).get_instance_id()):
				return 0
			seen[(v as Object).get_instance_id()] = true
			if v is ConcavePolygonShape3D:
				return (v as ConcavePolygonShape3D).get_faces().size() * 12
			if v is Node or v is Mesh:
				return 0
			var n3 := 0
			for p: Dictionary in (v as Object).get_property_list():
				if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
					n3 += _size((v as Object).get(p["name"]), seen, deep + 1)
			return n3
	return 16

func _mesh_bytes(m: Mesh) -> int:
	if not (m is ArrayMesh):
		return 0
	var a := m as ArrayMesh
	var n := 0
	for i in a.get_surface_count():
		var f := int(a.surface_get_format(i))
		var v := a.surface_get_array_len(i)
		n += v * (RenderingServer.mesh_surface_get_format_vertex_stride(f, v) + RenderingServer.mesh_surface_get_format_normal_tangent_stride(f, v) + RenderingServer.mesh_surface_get_format_attribute_stride(f, v) + RenderingServer.mesh_surface_get_format_skin_stride(f, v))
		n += a.surface_get_array_index_len(i) * (2 if v <= 65536 else 4)
	return n

func _bare(s0: String) -> String:
	var o := ""
	for ch in s0:
		if not ch in "0123456789-@":
			o += ch
	return o.rstrip("_")

func _census(rg: RegionPager) -> void:
	var by := {}
	var seen := {}
	if rg != null:
		for k: String in rg.sites_kit._prefabs:
			var pm: Variant = (rg.sites_kit._prefabs[k] as Dictionary).get("mesh")
			if pm is ArrayMesh and not seen.has(pm):
				seen[pm] = true
				var what := "site kit: prefab meshes not let go"
				by[what] = int(by.get(what, 0)) + _mesh_bytes(pm)
	for n: Node in root.find_children("*", "GeometryInstance3D", true, false):
		var ms: Array = []
		if n is MeshInstance3D:
			ms = [(n as MeshInstance3D).mesh]
		var path: Array = []
		var q: Node = n
		while q != null and q != root:
			path.push_front(_bare(String(q.name)))
			q = q.get_parent()
		var key := "/".join(PackedStringArray(path.slice(maxi(path.size() - 3, 0)))) + "  [%s]" % (path[2] if path.size() > 2 else "")
		if n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null:
			var mm := (n as MultiMeshInstance3D).multimesh
			ms = [mm.mesh]
			if not seen.has(mm):
				seen[mm] = true
				by["instances of " + key] = int(by.get("instances of " + key, 0)) + mm.instance_count * (48 + (16 if mm.use_colors else 0) + (16 if mm.use_custom_data else 0))
		for m: Variant in ms:
			if m is ArrayMesh and not seen.has(m):
				seen[m] = true
				by[key] = int(by.get(key, 0)) + _mesh_bytes(m)
	var ks: Array = by.keys()
	ks.sort_custom(func(a: String, b: String) -> bool: return by[a] > by[b])
	var tot := 0
	for k2: String in ks:
		tot += by[k2]
	print("M    card buffers found %d MB: %s" % [_mb(tot), str(ks.slice(0, 16).map(func(k3: String) -> String: return "%d %s" % [_mb(by[k3]), k3]))])

func _say(what: String, rg: RegionPager) -> void:
	_look()
	var out: Array = []
	var pid := OS.get_process_id()
	if OS.get_name() != "Windows":
		var st := FileAccess.get_file_as_string("/proc/self/status")
		var said := PackedStringArray()
		for line: String in st.split("\n"):
			for key: String in ["VmRSS:", "VmHWM:", "RssAnon:", "VmData:"]:
				if line.begins_with(key):
					said.append("%s %d" % [key.trim_suffix(":"), line.trim_prefix(key).strip_edges().to_int() / 1024])
		out.append(" ".join(said))
	else: OS.execute("powershell", ["-NoProfile", "-Command", "$p=Get-Process -Id %d; $g=(Get-Counter '\\GPU Process Memory(pid_%d_*)\\Dedicated Usage','\\GPU Process Memory(pid_%d_*)\\Shared Usage' -EA SilentlyContinue).CounterSamples; 'private {0} peak_private {1} resident {2} gpu_ded {3} gpu_shared {4}' -f [int]($p.PrivateMemorySize64/1MB),[int]($p.PeakPagedMemorySize64/1MB),[int]($p.WorkingSet64/1MB),[int](($g|?{$_.Path -like '*dedicated*'}|measure CookedValue -Sum).Sum/1MB),[int](($g|?{$_.Path -like '*shared*'}|measure CookedValue -Sum).Sum/1MB)" % [pid, pid, pid]], out)
	print("M %s | %s | static %d (peak so far %d) video %d (peak %d) buffers %d textures %d | nodes %d objects %d" % [what, String(out[0]).strip_edges() if not out.is_empty() else "?", _mb(OS.get_static_memory_usage()), _mb(_peak["static"]),
		_mb(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)), _mb(_peak["video"]), _mb(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED)),
		_mb(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)), int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), int(Performance.get_monitor(Performance.OBJECT_COUNT))])
	_census(rg)
	if rg == null:
		return
	for who: Array in [["pager", rg], ["sites_kit", rg.sites_kit], ["overworld", rg.overworld], ["design", rg.design]]:
		var big: Array = []
		for p: Dictionary in (who[1] as Object).get_property_list():
			if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
				var v: Variant = (who[1] as Object).get(p["name"])
				if v is RegionDesign or v is RegionSites or v is VoxelOverworld:
					continue
				var s := _size(v, {})
				if s > 4 << 20:
					big.append([_mb(s), p["name"]])
		big.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		print("M    %s keeps (MB): %s" % [who[0], str(big.slice(0, 10))])
	var meshes := 0
	for k: String in rg.sites_kit._prefabs:
		if (rg.sites_kit._prefabs[k] as Dictionary).get("mesh") != null:
			meshes += 1
	var ms: Array = rg.sites_kit.grow_ms.values()
	ms.sort()
	var all_kinds := {}
	var near_kinds := {}
	var here: Array = (rg.focus_fn.call() as Array) if rg.focus_fn.is_valid() else []
	for run: Object in rg.site_runs:
		var d := INF
		for f: Vector3 in here:
			d = minf(d, ((run.get("rect") as Rect2).get_center()).distance_to(Vector2(f.x, f.z)))
		for k0: String in run.get("keys"):
			all_kinds[k0] = true
			if d < 600.0:
				near_kinds[k0] = true
	if not ms.is_empty():
		print("M    kinds: %d in the country's plan, %d within 600 m of the player, %d grown; growth or cache read median %.0f ms, one in ten over %.0f, worst %.0f; packed away %d MB" % [all_kinds.size(), near_kinds.size(), ms.size(),
			float(ms[ms.size() / 2]), float(ms[ms.size() * 9 / 10]), float(ms[-1]), _mb(_size(rg.sites_kit._zipped, {}))])
	var whole := 0
	for pf: Dictionary in rg.sites_kit._prefabs.values():
		whole += 0 if pf.has("dropped") else 1
	print("M    houses held whole now: %d of %d known" % [whole, rg.sites_kit._prefabs.size()])
	print("M    prefabs %d, with their own mesh still %d; live blocks %d" % [rg.sites_kit._prefabs.size(), meshes, int(rg.stats["blocks_live"])])

func _run() -> void:
	var args := {}
	for a: String in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	if String(args["place"]).contains(":"):
		SettlementPlanner.tool_facts = [Lab.facts_of(String(args["place"]))]
	_min_free_mb = String(args.get("min_free_mb", "1000")).to_int()
	create_timer(String(args.get("quit_s", "280")).to_float()).timeout.connect(func() -> void:
		print("M stopped: watchdog")
		OS.kill(OS.get_process_id()))
	process_frame.connect(_look)
	await _set_res(Vector2i(1920, 1080))
	_launcher = (load("res://scenes/launcher.tscn") as PackedScene).instantiate()
	root.add_child(_launcher)
	await _seconds(3.0)
	_say("menu", null)
	var menu := _menu()
	menu.call("start_new_game_flow", 1)
	await _seconds(0.5)
	menu.call("set_world_seed", 1)
	menu.call("launch_new_world")
	while _valley() == null:
		await process_frame
	await _seconds(15.0)
	var lv := _valley()
	var world: ValleyWorld = lv.get("world")
	var rg: RegionPager = world.region
	var rider := lv.get("player_actor") as RigActor
	var home := rider.global_position
	if rg != null:                                       # the houses at home and in reach have grown, or this long has passed
		await _until(func() -> bool: return (rg.get("_grow") as Array).is_empty() and (rg.get("_misc_steps") as Array).is_empty(), String(args.get("home_s", "20")).to_float())
	(lv.get("player_ctrl") as PlayerController).set("input_enabled", false)
	load("res://polish/graphics_quality.gd").call("apply_preset", "High", lv, root)
	await _seconds(3.0)
	_say("before (home)", rg)
	if not String(args["place"]).contains(":"):
		OS.kill(OS.get_process_id())
		return
	var rec: Dictionary = rg.design.settlement_recs[0]
	var c: Vector2 = rec["pos"]
	print("M place %s %s %s, %d buildings, %d m from home" % [args["place"], rec["culture"], rec.get("tier"), (rec["buildings"] as Array).size(), int(c.length())])
	world.teleport_player(rider, Vector3(c.x + 3.0, world.ground_y_at(c.x + 3.0, c.y) + 0.3, c.y))
	var sid := String(rec["id"])
	await _until(func() -> bool: return rg.site_runs.all(func(run: Object) -> bool:
		var rs: Dictionary = run.get("st")
		return String(rs.get("settlement", "")) != sid or int(run.get("state")) == RegionPager.LIVE), String(args.get("wait_s", "130")).to_float())
	print("M whole: ", rg.site_runs.all(func(run: Object) -> bool: return String((run.get("st") as Dictionary).get("settlement", "")) != sid or int(run.get("state")) == RegionPager.LIVE))
	await _seconds(8.0)
	_say("in the place", rg)
	world.teleport_player(rider, home + Vector3(0, 0.3, 0))
	if "keep_ms" in rg:                         # what a place leaves behind once its houses' time is up, not while it runs
		rg.set("keep_ms", 15000)
	await _seconds(40.0)
	_say("after leaving", rg)
	OS.kill(OS.get_process_id())
