extends SceneTree
## How many houses grow at once while he rides (RegionPager.riding_growers), 800 m before the country's city:
##   RG1  what is near him has every grower, on the way as standing
##   RG2  near him all is there: for what lies ahead and for the horizon no more than two work while he rides ...
##   RG3  ... and all of them again as soon as he stands
##   RG4  planted: as many on the way as standing, and four are at work for what lies ahead
## The houses are held in the making (their locks are the test's until it has counted), so that what is counted is whom the pager
## sets to work, and not how fast this machine is or how many cores it has.
## godot --headless --path game --script res://world/region/tests/test_riding_growers.gd [-- seed=1]

const AT_M := 800.0
const MOST_MS := 240000
const ALL := 4                         # as on the owner's chip, wherever this runs
const ASKED := 12                      # so many times over he is asked what he wants (ten times a second) before a count stands
const RING_M := 40.0

var fails := 0
var _held := {}                        # prefab key -> its lock, ours for now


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
	var one := func() -> Array[Vector3]:             # a ring of RING_M at 9 m/s, or he stands
		if at[1]:
			at[2] = Time.get_ticks_msec() * 0.009 / RING_M
		return [at[0] + Vector3(cos(at[2]), 0.0, sin(at[2])) * RING_M]
	rg.focus_fn = one
	rg.bodies_fn = one
	# Near him somewhere on the ring, and ahead of him wherever he is on it.
	var near := {}
	var ahead := {}
	for r: RegionPager.SiteRun in rg.site_runs:
		var d := RegionGrid.rect_distance(r.rect, p.x, p.y)
		for k: String in r.keys:
			if d <= rg.load_m + RegionPager.HOLD_MORE_M + RING_M + 1.0:
				near[k] = true
			else:
				ahead[k] = true
	for k: String in near:
		ahead.erase(k)
	_ok(near.size() >= ALL and ahead.size() >= ALL * 2, "RG0 there is enough to grow", "%d kinds near him, %d farther on" % [near.size(), ahead.size()])
	_hold(rg, near)
	_hold(rg, ahead)
	var most_near := await _at_work(rg, near, ALL, true)
	_ok(most_near[0] == ALL, "RG1 near him, while he rides", "%d at once of %d kinds" % [most_near[0], near.size()])
	_let_go(near.keys())
	var t0 := Time.get_ticks_msec()
	while not near.keys().all(func(k: String) -> bool: return not rg._want.has(k) and not rg._key_state.has(k) or int(rg._key_state.get(k, 0)) == 3) and Time.get_ticks_msec() - t0 < MOST_MS:
		await process_frame
	var on_way := await _at_work(rg, ahead, rg.riding_growers, true)
	_ok(on_way[0] == rg.riding_growers and rg.riding_growers == 2 and on_way[1] > 2, "RG2 what lies ahead, while he rides", "%d at once, %d kinds wanted" % on_way)
	at[1] = false
	var stands := await _at_work(rg, ahead, ALL, false)
	_ok(stands[0] == ALL, "RG3 and while he stands", "%d at once, %d kinds wanted" % stands)
	# Planted: he rides again, those at work are let go, and the next are set to work as if he stood.
	at[1] = true
	rg.riding_growers = ALL
	while not rg._rides() and Time.get_ticks_msec() - t0 < MOST_MS:
		await process_frame
	_let_go(rg._grow.map(func(g: Array) -> String: return g[1]))
	while rg._grow.any(func(g: Array) -> bool: return not _held.has(g[1])) and Time.get_ticks_msec() - t0 < MOST_MS:
		await process_frame
	var planted := await _at_work(rg, ahead, ALL, true)
	_ok(planted[0] > 2, "RG4 planted: as many on the way as standing, and more than two are found", "%d at once, %d kinds wanted" % planted)
	_let_go(_held.keys())                            # nobody may be left waiting when the game ends
	print("SUMMARY %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)


## Whoever begins one of these kinds stays at work on it until _let_go (RegionSites.prefab takes the kind's lock first).
func _hold(rg: RegionPager, kinds: Dictionary) -> void:
	for k: String in kinds:
		var m := Mutex.new()
		m.lock()
		rg.sites_kit._mutex.lock()
		rg.sites_kit._key_locks[k] = m
		rg.sites_kit._mutex.unlock()
		_held[k] = m


func _let_go(kinds: Array) -> void:
	for k: String in kinds:
		if _held.has(k):
			(_held[k] as Mutex).unlock()
			_held.erase(k)


## [the most of `kinds` at work at once, how many of them are wanted]: once `want` of them are at work, and the pager has been asked ASKED times
## over since with nobody finishing. Counted only while he rides (or stands), as `riding` says.
func _at_work(rg: RegionPager, kinds: Dictionary, want: int, riding: bool) -> Array:
	var most := 0
	var wanted := 0
	var asked := 0
	var at := rg._want_at
	var t0 := Time.get_ticks_msec()
	while asked < ASKED and Time.get_ticks_msec() - t0 < MOST_MS:
		await process_frame
		if rg._rides() != riding:
			continue
		var n := rg._grow.filter(func(g: Array) -> bool: return kinds.has(g[1])).size()
		most = maxi(most, n)
		wanted = maxi(wanted, rg._want.keys().filter(func(k: String) -> bool: return kinds.has(k)).size())
		if n >= want and rg._want_at != at:
			asked += 1
		at = rg._want_at
	return [most, wanted]


func _off(its: Array, p: Vector2) -> float:
	var d := INF
	for r: RegionPager.SiteRun in its:
		d = minf(d, RegionGrid.rect_distance(r.rect, p.x, p.y))
	return d
