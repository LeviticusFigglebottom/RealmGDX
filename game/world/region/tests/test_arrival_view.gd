extends SceneTree
## What a held arrival waits for, and what must never come to stand before his eyes (RegionPager._in_view, houses_stand, _shy_of):
##   V1 no place taken to be behind a hill shows a corner of its silhouette over the real ground, from many eyes round the
##      country (planted: a place taken to be flat, and some do);
##   V2 the hold lasts while a place before him has no silhouette, and ends though those behind him have none (planted: with no
##      view told, those behind him hold him too);
##   V3 he turns round at once: what is ready then waits until he looks elsewhere, and then comes (planted: shy = false, and it
##      comes before his eyes);
##   V4 whoever walks up to such a place finds it standing.
## The silhouettes are taken out of the tree and handed back by the pager's own step, so that the test says when each is ready.
## godot --headless --path game --script res://world/region/tests/test_arrival_view.gd

var fails := 0
var passes := 0
var vw: ValleyWorld = null
var rg: RegionPager = null
var cam: Camera3D = null
var aside := {}                           # page -> its silhouette, out of the tree
var _held_was := false
var popped: Array[String] = []            # what came to stand in the picture
var _was := {}
var _roofs := {}                          # SiteRun -> its silhouette's highest corners


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	if c:
		passes += 1
	else:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _until(what: Callable, ms := 240000) -> bool:
	var t0 := Time.get_ticks_msec()
	while not what.call():
		if Time.get_ticks_msec() - t0 > ms:
			return false
		await process_frame
	return true


func _d(run: RegionPager.SiteRun, p: Vector3) -> float:
	return RegionGrid.rect_distance(run.rect, p.x, p.z)


func _stands(run: RegionPager.SiteRun) -> bool:
	return run.state == RegionPager.LIVE or rg.far_sites.has(run.block.page.id)


func _look_to(eye: Vector3, to: Vector2) -> void:
	cam.look_at_from_position(eye, Vector3(to.x, eye.y - 0.1, to.y))


func _eye(p: Vector2) -> Vector3:
	return Vector3(p.x, vw.ground_y_at(p.x, p.y) + 3.0, p.y)


## Whether any of `corners` (a silhouette's own) is seen from `eye` over the ground as it is.
func _shows(eye: Vector3, corners: PackedVector3Array) -> bool:
	for c in corners:
		var n := maxi(int(Vector2(c.x - eye.x, c.z - eye.z).length() / 4.0), 2)
		var free := true
		for k in range(1, n):
			var q := eye.lerp(c, float(k) / float(n))
			if rg.design.sample_height(q.x, q.z) > q.y:
				free = false
				break
		if free:
			return true
	return false


## Each site's highest corners, one in every 8 m of it.
func _tops() -> Dictionary:
	var out := {}
	for run in rg.site_runs:
		var mi: MeshInstance3D = rg.far_sites.get(run.block.page.id)
		if mi == null:
			continue
		var best := {}
		var vs: PackedVector3Array = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
		for i in vs.size():
			if int(uv[i].x + 0.5) != run.slot:
				continue
			var cell := Vector2i(floori(vs[i].x / 8.0), floori(vs[i].z / 8.0))
			if not best.has(cell) or (best[cell] as Vector3).y < vs[i].y:
				best[cell] = vs[i]
		out[run] = PackedVector3Array(best.values())
	return out


func _take_aside() -> void:
	for p: Vector2i in rg.far_sites.keys():
		aside[p] = rg.far_sites[p]
		rg.remove_child(aside[p])
		rg.far_sites.erase(p)


## The silhouette of page `p` is ready: into the pager's line, as its worker's end does.
func _ready_now(p: Vector2i) -> void:
	if aside.has(p):
		rg._site_far_pending += 1
		rg._misc_steps.append(rg._step_far_sites.bind({"node": aside[p], "verts": 0, "ms": 0.0}, p))
		aside.erase(p)


## Every frame: what stands now, did not a frame ago, and shows in the picture over the real ground, further off than HOUSES_WHOLE_M.
func _watch() -> void:
	var held := not vw.held_points().is_empty()          # (while he is held the card is before his eyes, and in the frame that lets him go
	var hidden := held or _held_was                      # it all stood before the first picture: the two come between the same two looks)
	_held_was = held
	for run in rg.site_runs:
		var now := _stands(run)
		if now and not bool(_was.get(run, true)) and not hidden:
			var d := _d(run, cam.global_position)
			var c := run.rect.get_center()
			if d > RegionPager.HOUSES_WHOLE_M and d <= rg.load_m and cam.is_position_in_frustum(Vector3(c.x, rg.design.design_height(c.x, c.y) + 4.0, c.y)) and _shows(cam.global_position, _roofs.get(run, PackedVector3Array())):
				popped.append("%s %.0f m off" % [run.st["id"], d])
		_was[run] = now


func _run() -> void:
	vw = ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(null, 0, {"region": true, "build_visuals": true, "build_dungeon": false, "build_nav": false})
	rg = vw.region
	if rg == null:
		_ok(false, "region opened")
		quit(1)
		return
	cam = Camera3D.new()
	cam.fov = 52.0
	vw.add_child(cam)
	cam.make_current()
	cam.global_position = Vector3(0, 60, 0)
	var home := Vector3(0, 5, 0)
	rg.focus_fn = func() -> Array[Vector3]: return vw.held_points() if not vw.held_points().is_empty() else ([home] as Array[Vector3])
	_ok(await _until(func() -> bool: return rg.far_sites_ready(), 1500000), "every silhouette stands: %d places on %d pages" % [rg.site_runs.size(), rg.far_sites.size()])

	# V1
	var tops := _tops()
	_roofs = tops
	var highest := 0.0
	for run: RegionPager.SiteRun in tops:
		var rc := run.rect.get_center()
		for c: Vector3 in tops[run]:
			highest = maxf(highest, c.y - rg.design.design_height(rc.x, rc.y))
	var ext := rg.design.playable()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var eyes: Array[Vector3] = []
	while eyes.size() < 900:
		var p := Vector2(rng.randf_range(ext.position.x + 20.0, ext.end.x - 20.0), rng.randf_range(ext.position.y + 20.0, ext.end.y - 20.0))
		eyes.append(_eye(p))
	var hidden := 0
	var asked := 0
	var wrong: Array[String] = []
	var us := 0
	var worst_us := 0
	for eye in eyes:
		for run: RegionPager.SiteRun in tops:
			var d := _d(run, eye)
			if d <= RegionPager.HOUSES_WHOLE_M or d > rg.load_m:
				continue
			asked += 1
			var c2 := run.rect.get_center()
			var t0 := Time.get_ticks_usec()
			var seen := rg._in_view(run, [eye, Vector3(c2.x - eye.x, 0, c2.y - eye.z).normalized(), 0.7])
			us += Time.get_ticks_usec() - t0
			worst_us = maxi(worst_us, Time.get_ticks_usec() - t0)
			if not seen:
				hidden += 1
				if _shows(eye, tops[run]):
					wrong.append("%s from %s, %.0f m" % [run.st["id"], eye.round(), d])
	_ok(wrong.is_empty() and hidden > 20, "V1 of %d places looked at from %d eyes %d lie behind a hill, and %d of these show (%s); the highest roof is %.1f m up; %.0f us each, %d at most" % [
		asked, eyes.size(), hidden, wrong.size(), "; ".join(wrong.slice(0, 5)), highest, float(us) / maxi(asked, 1), worst_us])
	var flat := 0
	for eye2 in eyes.slice(0, 160):
		for run2: RegionPager.SiteRun in tops:
			var d2 := _d(run2, eye2)
			var c3 := run2.rect.get_center()
			if d2 > RegionPager.HOUSES_WHOLE_M and d2 <= rg.load_m and not rg._line_open(eye2, Vector3(c3.x, rg.design.design_height(c3.x, c3.y), c3.y)) and _shows(eye2, tops[run2]):
				flat += 1
	_ok(flat > 0, "V1 planted, each place taken to be flat and a point: %d show" % flat)

	# A spot with a place before him, another opposite and in the open, on another page, and none so near that it must stand whole.
	var spot := Vector3.INF
	var before: RegionPager.SiteRun = null
	var behind: RegionPager.SiteRun = null
	for _try in 4000:
		var p2 := Vector2(rng.randf_range(ext.position.x + 40.0, ext.end.x - 40.0), rng.randf_range(ext.position.y + 40.0, ext.end.y - 40.0))
		if rg.site_runs.any(func(r: RegionPager.SiteRun) -> bool: return RegionGrid.rect_distance(r.rect, p2.x, p2.y) <= RegionPager.HOUSES_WHOLE_M + 10.0):
			continue
		if rg.site_runs.any(func(r: RegionPager.SiteRun) -> bool: return RegionGrid.rect_distance(r.rect, p2.x, p2.y) <= rg.load_m and _d(r, home) <= rg.unload_m + 10.0):
			continue                              # (home holds what is round it whole)
		var under := rg.block_at(p2.x, p2.y)
		if under == null or RegionGrid.rect_distance(under.rect, home.x, home.z) <= rg.unload_m + 10.0:
			continue                              # (nor is anyone held where home has the ground live)
		var e := _eye(p2)
		var near := rg.site_runs.filter(func(r: RegionPager.SiteRun) -> bool: return _d(r, e) < rg.load_m - 20.0)
		for a: RegionPager.SiteRun in near:
			for b: RegionPager.SiteRun in near:
				var va := (a.rect.get_center() - p2).normalized()
				var vb := (b.rect.get_center() - p2).normalized()
				if a.block.page != b.block.page and va.dot(vb) < -0.9 and rg._in_view(a, [e, Vector3(va.x, 0, va.y), 0.7]) and rg._in_view(b, [e, Vector3(vb.x, 0, vb.y), 0.7]) \
						and not near.any(func(o: RegionPager.SiteRun) -> bool: return o.block.page == b.block.page and rg._in_view(o, [e, Vector3(va.x, 0, va.y), 0.7])):
					before = a
					behind = b
		if before != null:
			spot = e
			break
	if before == null:
		_ok(false, "no spot between two places")
		return _end()
	print("     at %s: %s before him %.0f m off, %s behind him %.0f m off" % [spot.round(), before.st["id"], _d(before, spot), behind.st["id"], _d(behind, spot)])
	process_frame.connect(_watch)
	var body := CharacterBody3D.new()
	vw.add_child(body)
	for bold: bool in [false, true]:
		var name := "planted, not shy" if bold else "shy"
		rg.shy = not bold
		body.global_position = Vector3(0, vw.ground_y_at(0, 0) + 1.0, 0)
		await _until(func() -> bool: return not rg.site_runs.any(func(r: RegionPager.SiteRun) -> bool: return r.state == RegionPager.LIVE and _d(r, spot) <= rg.load_m), 60000)
		_take_aside()
		rg._late.clear()
		popped.clear()
		_was.clear()
		_look_to(spot, before.rect.get_center())
		var feet := spot - Vector3(0, 2.0, 0)
		# ---- V2
		var held := bool(vw.arrive(body, feet)["held"])
		await _until(func() -> bool: return rg.ground_live(spot.x, spot.z), 120000)
		for _i in 90:
			await process_frame
		var waits := vw.is_held(body)
		for run3 in rg.site_runs:
			if run3 != behind and run3.block.page != behind.block.page:
				_ready_now(run3.block.page.id)
		if not bold:
			var f := rg.view_fn
			await _until(func() -> bool: return rg.far_sites.has(before.block.page.id), 60000)
			rg.view_fn = Callable()
			_ok(not rg.houses_stand(feet), "V2 planted, no view told: what is behind him holds him too")
			rg.view_fn = f
		var let_go := await _until(func() -> bool: return not vw.is_held(body), 60000)
		_ok(held and waits and let_go and not _stands(behind) and rg._late.has(behind.block.page.id),
			"V2 %s: held while %s has no silhouette, let go while %s behind him has none (%s)" % [name, before.st["id"], behind.st["id"], [held, waits, let_go, not _stands(behind), rg._late.has(behind.block.page.id)]])
		# ---- V3
		_look_to(spot, behind.rect.get_center())
		await process_frame
		_ready_now(behind.block.page.id)
		for _i in 120:
			await process_frame
		var came := _stands(behind)
		if bold:
			_ok(came and not popped.is_empty(), "V3 planted, not shy: it came before his eyes (%s)" % ", ".join(popped))
			break
		_ok(not came and popped.is_empty(), "V3 he looks where it will be: for 120 frames it does not come (%s)" % ", ".join(popped))
		_look_to(spot, before.rect.get_center())
		_ok(await _until(func() -> bool: return _stands(behind), 5000) and popped.is_empty(), "V3 he looks elsewhere, and it is there")
		# ---- V4: once more taken away, and he walks up to it with his eyes on it
		await _until(func() -> bool: return behind.block.state == RegionPager.IDLE and behind.state != RegionPager.LIVE, 60000)
		_take_aside()
		rg._late[behind.block.page.id] = true
		_look_to(spot, behind.rect.get_center())
		_ready_now(behind.block.page.id)
		for _i in 30:
			await process_frame
		var shy_far := not _stands(behind) and rg._shy_of(behind)
		var c4 := behind.rect.get_center()
		var to := Vector2(spot.x, spot.z)
		while RegionGrid.rect_distance(behind.rect, to.x, to.y) > RegionPager.HOUSES_WHOLE_M - 5.0:
			to = to.move_toward(c4, 5.0)
			_look_to(_eye(to), c4)
			await process_frame
		_ok(shy_far and not rg._shy_of(behind), "V4 he walks up to it, and it may stand %.0f m before him, not before (%s)" % [RegionGrid.rect_distance(behind.rect, to.x, to.y), [shy_far, rg._shy_of(behind)]])
		for p3: Vector2i in aside.keys():
			_ready_now(p3)
		_look_to(Vector3(0, 2000, 0), Vector2(1, 1))
		await _until(func() -> bool: return rg._site_far_pending == 0, 60000)
	for p4: Vector2i in aside:
		(aside[p4] as Node).free()
	_end()


func _end() -> void:
	print("ARRIVAL VIEW: %s (%d checks)" % ["PASS" if fails == 0 else "FAIL (%d)" % fails, passes + fails])
	quit(0 if fails == 0 else 1)
