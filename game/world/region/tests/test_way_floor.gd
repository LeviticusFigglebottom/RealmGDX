extends SceneTree
## Only a way's own cells are graded in the collision (RegionPager._grade_ways); the land beside it is walked on where it is drawn.
##   W1 in every block of the first pages with a way, a node whose four cells are natural ground stands at its drawn height;
##      planted: natural ground taken for a way, as when it first came to bend: many stand off it;
##   W2 the way itself is still graded.
## godot --headless --path game --script res://world/region/tests/test_way_floor.gd

const PAGES := 3
var fails := 0


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	fails += int(not c)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(null, 0, {"region": true, "build_visuals": false, "build_dungeon": false, "build_nav": false})
	var rg: RegionPager = vw.region
	rg.focus_fn = func() -> Array[Vector3]: return [Vector3(260.0, 5.0, 0.0)]
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 200000 and rg.pages.values().filter(func(p: RegionPager.Page) -> bool: return p.ready).size() < PAGES:
		await process_frame
	rg.set_process(false)
	var natural := 0
	var off := 0
	var worst := 0.0
	var graded := 0
	var blocks := 0
	var slowest := 0
	var planted := 0
	for p: RegionPager.Page in rg.pages.values():
		if not p.ready:
			continue
		var f := p.field
		for b in p.blocks:
			var t := Time.get_ticks_usec()
			var col := rg._collision_heights(f, b.at)
			slowest = maxi(slowest, Time.get_ticks_usec() - t)
			var way := 0
			for j in RegionPager.NODES:
				for i in RegionPager.NODES:
					var a := (b.at.x * 256 + i) * 2
					var c := (b.at.y * 256 + j) * 2
					var r := PackedInt32Array([f.cell_r(a - 1, c - 1), f.cell_r(a, c - 1), f.cell_r(a - 1, c), f.cell_r(a, c)])
					var own := f.node_height(b.at.x * 256 + i, b.at.y * 256 + j) * 2.0
					var by := absf(col[j * RegionPager.NODES + i] - own)
					if r.count(VoxelTerrainField.LIES_WAY) == 4:
						way += 1
						graded += int(by > 0.002)
					elif r[0] >= VoxelTerrainField.LIES_BENT and r[1] >= VoxelTerrainField.LIES_BENT and r[2] >= VoxelTerrainField.LIES_BENT and r[3] >= VoxelTerrainField.LIES_BENT:
						natural += 1
						off += int(by > 0.002)
						worst = maxf(worst, by * 0.5)
						if i > 3 and j > 3 and i < 253 and j < 253:
							var m := 0.0                    # what a grade over three metres would make of it
							for d: Vector2i in [Vector2i(-2, 0), Vector2i(2, 0), Vector2i(0, -2), Vector2i(0, 2)]:
								m += col[(j + d.y) * RegionPager.NODES + i + d.x] * 0.25
							planted += int(absf(m - own) > 0.002)
			blocks += int(way > 0)
			if blocks >= 6:
				break
		if blocks >= 6:
			break
	_ok(blocks > 0 and natural > 1000 and off == 0, "W1 %d natural nodes in and round %d blocks with a way: %d stand off the drawn ground, %.3f m at worst" % [natural, blocks, off, worst])
	_ok(planted > natural / 20, "W1 planted, graded like a way: %d would" % planted)
	_ok(graded > 100, "W2 %d nodes of the ways are graded" % graded)
	print("     a block's heights took %.0f ms at most" % (slowest / 1000.0))
	print("WAY FLOOR: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)
