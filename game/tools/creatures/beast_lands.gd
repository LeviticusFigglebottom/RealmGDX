extends SceneTree
## Which wild beasts a region of a seed has, and where the nearest group of each is: the plan alone, no window.
##   REALM_REGION=1 godot --headless --path game --script res://tools/creatures/beast_lands.gd -- seeds=1,2,3 kinds=seal,crab climates=temperate,hot

func _initialize() -> void:
	var seeds: PackedStringArray = ["1"]
	var kinds: PackedStringArray = []
	var climates: PackedStringArray = ["temperate"]
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seeds="):
			seeds = a.substr(6).split(",", false)
		elif a.begins_with("kinds="):
			kinds = a.substr(6).split(",", false)
		elif a.begins_with("climates="):
			climates = a.substr(9).split(",", false)
	for sc: String in climates:
		for sd: String in seeds:
			_one(sd, sc, kinds)
	quit()


func _one(s: String, climate: String, kinds: PackedStringArray) -> void:
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(int(s), &"temperate_meadow", false)
	var d := RegionDesign.new()
	d.setup(bel, int(s), RegionDesign.make_plan(int(s), [], 0, {"world.climate": climate}), true)
	var lk := RegionBiomeLook.new()
	lk.start(d, true, {})
	var f := RegionFauna.new()
	f.setup(d, lk, int(s))
	var out := {}
	var c0 := f.cell_at(-d.half, -d.half)
	var c1 := f.cell_at(d.half, d.half)
	for cz in range(c0.y, c1.y + 1):
		for cx in range(c0.x, c1.x + 1):
			for g: Dictionary in f.cell_plan(Vector2i(cx, cz)):
				var k := String(g["kind"])
				if not kinds.is_empty() and not kinds.has(k):
					continue
				var at := g["c"] as Vector2 if g.has("c") else Vector2.INF
				var row: Array = out.get(k, [0, Vector2.INF])
				out[k] = [int(row[0]) + 1, at if at.length() < (row[1] as Vector2).length() else row[1]]
	print("SEED %s %s lands %s" % [s, climate, d.biome_ids])
	for k: String in out:
		print("  %s: %d groups, nearest %s" % [k, out[k][0], out[k][1]])
