extends SceneTree
## How many houses grow at once while he rides (RegionPager.riding_growers), 800 m before the country's city:
##   RG1  what is near him has every grower, on the way as standing
##   RG2  near him all is there: for what lies ahead and for the horizon no more than two work while he rides ...
##   RG3  ... and all of them again as soon as he stands
## -- --planted: as many on the way as standing (RG2 is red).
## godot --headless --path game --script res://world/region/tests/test_riding_growers.gd [-- seed=1]

const AT_M := 800.0
const MOST_MS := 240000
const ALL := 4                         # as on the owner's chip, wherever this runs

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
	var at := [Vector3(p.x, rg.ground_y(p.x, p.y), p.y), true, 0.0]
	rg.growers = ALL
	rg.held_growers = ALL
	if OS.get_cmdline_user_args().has("--planted"):
		rg.riding_growers = ALL
	var one := func() -> Array[Vector3]:             # a ring of 40 m at 9 m/s, or he stands
		if at[1]:
			at[2] = Time.get_ticks_msec() * 0.009 / 40.0
		return [at[0] + Vector3(cos(at[2]), 0.0, sin(at[2])) * 40.0]
	rg.focus_fn = one
	rg.bodies_fn = one
	var near := {}
	for r: RegionPager.SiteRun in rg.site_runs:
		if RegionGrid.rect_distance(r.rect, p.x, p.y) <= rg.load_m + RegionPager.HOLD_MORE_M - 41.0:
			for k: String in r.keys:
				near[k] = true
	var most_near := 0
	var t0 := Time.get_ticks_msec()
	while not rg.site_prefabs_ready() and Time.get_ticks_msec() - t0 < MOST_MS:
		await process_frame
		if rg._grow.size() > 0 and rg._grow.all(func(g: Array) -> bool: return near.has(g[1])):
			most_near = maxi(most_near, rg._grow.size())
	_ok(most_near == ALL, "RG1 near him, while he rides", "%d at once of %d kinds, all there after %.1f s: %s" % [most_near, near.size(), (Time.get_ticks_msec() - t0) / 1000.0, rg.site_prefabs_ready()])
	await _watch(rg, 2000)                           # those begun for his sake end
	var on_way: Array = await _watch(rg, 12000)
	_ok(rg._rides() and on_way[0] >= 1 and on_way[0] <= 2, "RG2 what lies ahead, while he rides", "at most %d at once, %d kinds in 12 s" % on_way)
	at[1] = false
	await _watch(rg, 2500)
	var stands: Array = await _watch(rg, 12000)
	_ok(not rg._rides() and stands[0] == ALL, "RG3 and while he stands", "at most %d at once, %d kinds in 12 s" % stands)
	print("SUMMARY %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)


## [the most that grew at once, how many kinds were begun] in so many ms.
func _watch(rg: RegionPager, ms: int) -> Array:
	var most := 0
	var had := rg._key_t0.size()
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < ms:
		await process_frame
		most = maxi(most, rg._grow.size())
	return [most, rg._key_t0.size() - had]


func _off(its: Array, p: Vector2) -> float:
	var d := INF
	for r: RegionPager.SiteRun in its:
		d = minf(d, RegionGrid.rect_distance(r.rect, p.x, p.y))
	return d
