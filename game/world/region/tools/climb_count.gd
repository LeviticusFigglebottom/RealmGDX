extends SceneTree
## How many trees and shrubs the slopes take, by kind, with the ground's old limit and with `climbs` (biome_flora.json); and what the
## planting of a page costs either way.
## godot --headless --path game --script res://world/region/tools/climb_count.gd -- at=-700:-910,290:-610

const FloraSet := preload("res://world/foliage/biome_flora_set.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var at := "-700:-910,290:-610"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("at="):
			at = a.trim_prefix("at=")
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(null, 0, {"region": false, "build_visuals": false, "build_dungeon": false, "build_nav": false})
	var plan := RegionDesign.make_plan(1, [], 0, {"biomes.enabled": ["temperate_meadow", "mixed_forest", "pine_upland", "lakeland", "birch_hills", "deepwood"]})
	var design := RegionDesign.new()
	design.setup(vw.landscape, 1, plan, true)
	for s: String in at.split(","):
		var p := Vector2(float(s.get_slice(":", 0)), float(s.get_slice(":", 1)))
		var page := Vector2i.ZERO
		for q: Vector2i in design.open_pages():
			if RegionGrid.page_rect(q).has_point(p):
				page = q
		var f := RegionPageField.new()
		f.setup_page(design, page, 1, true)
		f.build_page()
		for mode in 2:
			var all := {}
			var trees := 0
			var low := 0
			var t0 := Time.get_ticks_usec()
			for bz in RegionGrid.BLOCKS:
				for bx in RegionGrid.BLOCKS:
					var br := RegionGrid.block_rect(page, Vector2i(bx, bz))
					var gen := VoxelOverworld.new()
					gen.setup_page(design, f, vw.overworld, 1 + page.x * 7919 + page.y * 104729)
					if gen.page_flora == null:
						print("CLIMB no flora")
						quit(1)
						return
					gen.page_flora.set(&"_climbs", (gen.page_flora.get(&"data") as Dictionary)["climbs"] if mode == 1 else {})
					var ko := RegionSites.keep_outs(design.sites, br)
					gen.keep_rects = ko[0]
					gen.keep_clear = ko[1]
					var buckets := {}
					var n := gen.scatter_flora(buckets, br)
					gen.free()
					trees += n.x
					low += n.y
					for key: String in buckets:
						var v := key.get_slice("|", 2)
						all[v] = int(all.get(v, 0)) + (buckets[key] as Array).size()
			print("CLIMB page %s %s: %d trees, %d of undergrowth, %.0f ms; %s" % [page, "by kind " if mode == 1 else "as it was", trees, low, float(Time.get_ticks_usec() - t0) / 1000.0, all])
	vw.free()
	quit(0)
