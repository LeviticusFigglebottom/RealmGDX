extends SceneTree
## What the card waits for comes before what it does not wait for (RegionPager._note_awaited, _block_soon), on three lands, for one set
## down in the middle and by the roads who looks each of eight ways:
##   CW1  each place the card waits for (houses_stand) stands on ground that comes before every block beyond HOUSES_WHOLE_M that
##        holds none, and on a page whose field comes before every such page; there are such places, or the row says nothing. Planted: by distance alone some come after such ground
##   CW2  once nobody is held the ground comes in the order of its distance again
## Run: godot --headless --path game --script res://world/region/tests/test_card_waits.gd

var fails := 0


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	fails += 0 if c else 1


func _initialize() -> void:
	_run.call_deferred()


## The ground a place still waited for stands on, and how much ground that nobody waits for comes before it.
func _late_ones(rg: RegionPager, at: Vector3, view: Array) -> Array:
	rg.view_fn = func() -> Array: return view
	rg.priority_fn = func() -> Array[Vector3]: return [at] as Array[Vector3]
	rg._first = [at]
	rg._heading([at] as Array[Vector3])
	rg._want_at = -100000
	rg._wanted_keys([at] as Array[Vector3], rg._first)
	var here: Array[Vector3] = [at]
	var waits := {}
	for run in rg.site_runs:
		var d := rg._distance(run.rect, here)
		if d > RegionPager.HOUSES_WHOLE_M and d <= rg.load_m and rg._in_view(run, view):
			waits[run.block] = run
	var first_idle := INF                       # the soonest far ground nobody waits for
	for b in rg._all_blocks:
		if not waits.has(b) and rg._distance(b.rect, here) > RegionPager.HOUSES_WHOLE_M and rg._distance(b.rect, here) <= rg.load_m:
			first_idle = minf(first_idle, rg._block_soon(b))
	var page_idle := INF                        # the same of the pages: none of whose places is waited for
	var held_pages := {}
	for b1: RegionPager.Block in waits:
		held_pages[b1.page.id] = true
	for p: Vector2i in rg.pages:
		var pd := rg._distance(RegionGrid.page_rect(p), here)
		if not held_pages.has(p) and pd > RegionPager.HOUSES_WHOLE_M and pd <= rg.load_m:
			page_idle = minf(page_idle, rg._page_soon(p))
	var late: Array[String] = []
	for b2: RegionPager.Block in waits:
		if rg._block_soon(b2) > first_idle or rg._page_soon(b2.page.id) > page_idle:
			late.append("%s %.0f m" % [(waits[b2] as RegionPager.SiteRun).st["id"], rg._distance((waits[b2] as RegionPager.SiteRun).rect, here)])
	return [waits.size(), late]


func _run() -> void:
	for land in [1, 2, 3]:
		var vw := ValleyWorld.new()
		root.add_child(vw)
		vw.build_valley(null, 0, {"region": true, "build_visuals": false, "build_dungeon": false, "build_nav": false, "seed": land})
		var rg := vw.region
		if rg == null:
			_ok(false, "land %d opened" % land)
			break
		rg.set_process(false)
		rg.visuals = true                       # (the card waits for houses only where they are drawn)
		var spots: Array[Vector2] = [Vector2(0, 0), Vector2(-52.6, 174.7)]
		for rec: Dictionary in rg.design.settlement_recs:
			spots.append((rec["pos"] if rec.has("pos") else rec["centre"]) as Vector2)
		var waited := 0
		var late: Array = []
		var plant: Array = []
		for s in spots:
			var at := Vector3(s.x, rg.design.design_height(s.x, s.y), s.y)
			for k in 8:
				var a := k * TAU / 8.0
				var view := [at + Vector3.UP * 3.0, Vector3(sin(a), 0.0, cos(a)), 0.7]
				rg.awaited_first = true
				var got := _late_ones(rg, at, view)
				waited += int(got[0])
				late.append_array(got[1])
				rg.awaited_first = false
				plant.append_array(_late_ones(rg, at, view)[1])
		_ok(waited > 0 and late.is_empty() and not plant.is_empty(), "CW1 land %d: %d places waited for from %d spots, behind other ground %s; planted, by distance alone %d of them (%s)" % [land, waited, spots.size(), late.slice(0, 4), plant.size(), "; ".join(plant.slice(0, 3))])
		rg.awaited_first = true
		var home := Vector3(0, 2, 0)
		rg._first = []
		rg._want_at = -100000
		rg._wanted_keys([home] as Array[Vector3], rg._first)
		_ok(rg._awaited.is_empty() and rg._all_blocks.all(func(b: RegionPager.Block) -> bool: return rg._block_soon(b) == rg._soon(b.rect)), "CW2 land %d: nobody is held, and the ground comes by its distance" % land)
		rg.visuals = false
		vw.queue_free()
		await process_frame
		await process_frame
	print("CARD WAITS: %s" % ("PASS" if fails == 0 else "FAIL (%d)" % fails))
	quit(0 if fails == 0 else 1)
