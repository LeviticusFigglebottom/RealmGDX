extends SceneTree
## A city's houses grow before a rider is near it (RegionPager._want_ahead), after everything nearer:
##   HA1  he waits AT_M from the city: every kind it needs is grown, without his coming nearer; how long that took is said
##   HA2  no kind of the city's own was begun before the last kind of what lies nearer
##   HA3  planted: with `ahead` off, nothing of it has grown after as long
## godot --headless --path game --script res://world/region/tests/test_houses_ahead.gd [-- seed=1]

const AT_M := 800.0                    # from the nearest of its sites: beyond the hold (566 m), and all of the city within AHEAD_M of that
const MOST_MS := 240000

var fails := 0


func _ok(c: bool, what: String, detail := "") -> void:
	print("%s %s  [%s]" % ["PASS" if c else "FAIL", what, detail])
	fails += 0 if c else 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var sd := 1
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seed="):
			sd = int(a.get_slice("=", 1))
	var s := ValleySession.new()
	s.boot({"preset": "old_empire", "seed": sd, "jump_in_year": 0, "player_slots": [0], "country_rev": 1})
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(s, 0, {"region": true, "build_visuals": false, "build_dungeon": false, "build_nav": false})
	var rg: RegionPager = vw.region
	var city := {}
	for h: Dictionary in rg.design.plan["hamlets"]:
		if String(h.get("part", "")) == "city":
			city = h
	_ok(not city.is_empty(), "the country has its great place", str(city.get("name", "")))
	var c: Vector2 = RegionPlaces.hamlet_pos(city)
	var its: Array = rg.site_runs.filter(func(r: RegionPager.SiteRun) -> bool: return r.rect.get_center().distance_to(c) < 260.0)
	# on the line home, so far out that the nearest of its sites is AT_M away
	var p := c
	while _off(its, p) < AT_M and p.length() > 10.0:
		p -= c.normalized() * 5.0
	var at := [Vector3(p.x, rg.ground_y(p.x, p.y), p.y)]
	var one := func() -> Array[Vector3]: return [at[0]]
	rg.focus_fn = one
	rg.bodies_fn = one
	var near := {}
	for r: RegionPager.SiteRun in rg.site_runs:
		if RegionGrid.rect_distance(r.rect, p.x, p.y) <= rg.load_m + RegionPager.HOLD_MORE_M:
			for k: String in r.keys:
				near[k] = true
	var own := {}
	for r2: RegionPager.SiteRun in its:
		for k2: String in r2.keys:
			if not near.has(k2):
				own[k2] = true
	var grown := func() -> int: return own.keys().filter(func(k: String) -> bool: return int(rg._key_state.get(k, 0)) == 3).size()
	var t0 := Time.get_ticks_msec()
	while not rg.site_prefabs_ready() and Time.get_ticks_msec() - t0 < MOST_MS:
		await process_frame
	var near_ms := Time.get_ticks_msec() - t0
	var had: int = grown.call()
	print("  what is nearer: %d kinds, %.1f s, all there: %s" % [near.size(), near_ms / 1000.0, rg.site_prefabs_ready()])
	t0 = Time.get_ticks_msec()
	while int(grown.call()) < own.size() and Time.get_ticks_msec() - t0 < MOST_MS:
		await process_frame
	var ms := Time.get_ticks_msec() - t0
	_ok(own.size() > 40 and grown.call() == own.size(), "HA1 the city's houses grow while he is still %d m off" % int(_off(its, p)), "%d of %d kinds in %.1f s, %d ms a kind; what is nearer took %.1f s" % [grown.call(), own.size(), ms / 1000.0, ms / maxi(own.size() - had, 1), near_ms / 1000.0])
	var last_near := 0
	var first_own := 1 << 60
	for k3: String in rg._key_t0:
		if near.has(k3):
			last_near = maxi(last_near, int(rg._key_t0[k3]))
		elif own.has(k3):
			first_own = mini(first_own, int(rg._key_t0[k3]))
	_ok(first_own > last_near, "HA2 nothing of it was begun before what lies nearer", "%d ms after" % (first_own - last_near))
	var st: Array = (rg.stats.get("steps", {}) as Dictionary).get("_want_ahead", [1, 0, 0])
	print("  the look ahead: %d times, %.2f ms on average, %.2f ms at worst" % [st[0], int(st[2]) / 1000.0 / maxi(int(st[0]), 1), int(st[1]) / 1000.0])
	rg.ahead = false
	await process_frame
	for k4: String in own:
		rg.sites_kit.forget(k4)
		rg._key_state.erase(k4)
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 15000:
		await process_frame
	_ok(grown.call() == 0, "HA3 planted: without it none grows again in 15 s", "%d" % grown.call())
	print("SUMMARY %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)


func _off(its: Array, p: Vector2) -> float:
	var d := INF
	for r: RegionPager.SiteRun in its:
		d = minf(d, RegionGrid.rect_distance(r.rect, p.x, p.y))
	return d
