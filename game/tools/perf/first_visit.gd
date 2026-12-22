extends SceneTree
## How long the card of a first visit stands (headless): a new valley, `wait` seconds in Belorgard, then a journey to a
## settlement: until its ground is live, until the houses in reach stand, and what had to be grown for it.
##   godot --headless --path game --script res://tools/perf/first_visit.gd -- [tier=5] [hamlet=0] [wait=10] [hint=0]
## hint=1: the destination is known from the first second (RegionPager.expect). Run it with an empty user folder: a prefab is
## kept on the disk once it has grown. Only an idle PC gives times to compare.

var _at := Vector3.ZERO
var _first: Array[Vector3] = []
var _said := ""


func _initialize() -> void:
	_main.call_deferred()


func _main() -> void:
	var opt := {"tier": 5, "hamlet": 0, "wait": 10, "hint": 0}
	for a: String in OS.get_cmdline_user_args():
		if opt.has(a.get_slice("=", 0)):
			opt[a.get_slice("=", 0)] = a.get_slice("=", 1).to_int()
	SettlementPlanner.tool_tiers = [opt["tier"], opt["tier"], opt["tier"]]
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(null, 0, {"region": true, "build_visuals": true, "build_dungeon": false, "build_nav": false, "seed": 1})
	var rg := vw.region
	rg.focus_fn = func() -> Array[Vector3]: return [_at] as Array[Vector3]
	rg.priority_fn = func() -> Array[Vector3]: return _first
	rg.hurry_fn = func() -> bool: return not _first.is_empty()
	var rec: Dictionary = rg.design.settlement_recs[opt["hamlet"]]
	var q: Vector2 = rec["arrival"]
	var to := Vector3(q.x, vw.ground_y_at(q.x, q.y), q.y)
	if int(opt["hint"]) == 1 and rg.has_method(&"expect"):
		rg.call(&"expect", to)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(opt["wait"]) * 1000:
		await process_frame
	var known := {}
	for k: String in rg.sites_kit.grow_ms:
		known[k] = true
	var lines := rg.log_lines.size()
	_at = to
	_first = [to]
	t0 = Time.get_ticks_msec()
	print("FIRST_VISIT leaves at %d ms; the page there is %s" % [t0, "ready" if rg.page_field(to.x, to.z) != null else "not ready"])
	var ground := -1
	var stand := {}
	while Time.get_ticks_msec() - t0 < 180000 and stand.size() < 3:
		await process_frame
		var ms := Time.get_ticks_msec() - t0
		for run in rg.site_runs:              # what stands in the way of being set down: the site the arrival is on
			if ground < 0 and run.rect.has_point(Vector2(to.x, to.z)):
				var missing: Array = run.keys.filter(func(k: String) -> bool: return int(rg._key_state.get(k, 0)) != 3)
				var say := "%s: %d parts, %d of %d prefabs missing (%d growing, %d read), state %d" % [run.st["id"], (run.st["parts"] as Array).size(), missing.size(), run.keys.size(),
					missing.filter(func(k: String) -> bool: return int(rg._key_state.get(k, 0)) == 1).size(), missing.filter(func(k: String) -> bool: return int(rg._key_state.get(k, 0)) == 2).size(), run.state]
				if say != _said:
					_said = say
					print("FIRST_VISIT   %5d ms  %s; %d steps wait, %d grow" % [ms, say, rg._misc_steps.size(), rg._grow.size()])
		if ground < 0 and rg.collision_live(to.x, to.z):
			ground = ms
			for l: String in rg.log_lines.slice(lines):
				if not l.contains("prefab"):
					print("FIRST_VISIT   log %s" % l.left(230))
			print("FIRST_VISIT   prefabs that came in while waiting for the ground: %d" % rg.log_lines.slice(lines).filter(func(l: String) -> bool: return l.contains("prefab")).size())
		for r: int in [40, 80, 130]:
			if ground >= 0 and not stand.has(r) and rg.houses_stand(to.x, to.z, float(r)):
				stand[r] = ms
	var grown: Array[float] = []
	var sum := 0.0
	for k2: String in rg.sites_kit.grow_ms:
		if not known.has(k2):
			grown.append(float(rg.sites_kit.grow_ms[k2]))
			sum += grown[-1]
	grown.sort()
	print("FIRST_VISIT %s tier %d, %d buildings, %d s in Belorgard first, hint %d: ground after %d ms, houses within 40 / 80 / 130 m stand after %s ms" % [
		rec["hamlet_id"], opt["tier"], (rec["buildings"] as Array).size(), opt["wait"], opt["hint"], ground, str(stand.values())])
	print("FIRST_VISIT   %d prefabs before, %d grown meanwhile: %.1f s of work, median %.0f ms, longest %.0f ms; %d growers" % [known.size(), grown.size(),
		sum / 1000.0, grown[grown.size() / 2] if not grown.is_empty() else 0.0, grown[-1] if not grown.is_empty() else 0.0, rg.growers])
	var big := {}
	for k3: String in rg.sites_kit._zipped:
		big[k3.get_slice("|", k3.get_slice_count("|") - 1) if k3.ends_with("|shell") or k3.ends_with("|coarse") or k3.ends_with("|shade") else "whole"] = int(big.get(k3.get_slice("|", k3.get_slice_count("|") - 1) if k3.ends_with("|shell") or k3.ends_with("|coarse") or k3.ends_with("|shade") else "whole", 0)) + var_to_bytes(rg.sites_kit._zipped[k3]).size() / 1024
	for fn: String in DirAccess.get_files_at("user://cache"):
		if fn.begins_with("crafttown_"):
			var v: Array = bytes_to_var(FileAccess.get_file_as_bytes("user://cache/" + fn).slice(12))
			var meta: Dictionary = bytes_to_var((v[1] as PackedByteArray).decompress(int(v[0]), FileAccess.COMPRESSION_ZSTD))
			print("FIRST_VISIT   a kept house: what it says of itself %d KB packed (%d plain), its forms %s KB; largest: %s" % [(v[1] as PackedByteArray).size() / 1024, int(v[0]) / 1024,
				str((v[2] as Dictionary).values().map(func(z: Variant) -> int: return var_to_bytes(z).size() / 1024)), str(meta.keys().map(func(k5: Variant) -> Array: return [var_to_bytes(meta[k5]).size() / 1024, k5]).filter(func(e: Array) -> bool: return e[0] > 20))])
			break
	print("FIRST_VISIT   packed surfaces by form, KB: %s" % str(big))
	quit()
