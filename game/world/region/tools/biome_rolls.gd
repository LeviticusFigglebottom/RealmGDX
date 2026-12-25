extends SceneTree
## Which biomes a country gets, over many seeds, from the plan alone: how often each comes, its share, and how far from Belorgard's middle
## its nearest ground lies. "ROLL" lines a variant, then the biomes that never came in any.
## godot --headless --path game --script res://world/region/tools/biome_rolls.gd -- seeds=10 "variants=usual:;more:biomes.overlay_rate:2;hot:world.climate:hot"

const RegionPlanInputs := preload("res://world/region/region_plan_inputs.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var seeds := 10
	var variants := "usual:"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seeds="):
			seeds = int(a.trim_prefix("seeds="))
		elif a.begins_with("variants="):
			variants = a.trim_prefix("variants=")
	var ever := {}
	for part: String in variants.split(";", false):
		var bits := part.split(":")
		var over := {}
		if bits.size() > 2:
			over[bits[1]] = float(bits[2]) if bits[2].is_valid_float() else bits[2]
		var rows := {}                      # id -> [times, share summed, nearest summed, farthest nearest]
		var t0 := Time.get_ticks_msec()
		for s in range(1, seeds + 1):
			var plan := RegionDesign.make_plan(s, [], 0, over)
			if plan.has("error"):
				print("ROLL %s seed %d: %s" % [bits[0], s, plan["error"]])
				continue
			var b: Dictionary = plan["biomes"]
			var n := int(b["n"])
			var k := (b["ids"] as Array).size()
			var near := {}
			var count := {}
			for j in n:
				for i in n:
					var o := (j * n + i) * k
					var top := 0
					for q in k:
						if b["data"][o + q] > b["data"][o + top]:
							top = q
					var dist := Vector2(float(b["origin"]) + i * float(b["cell_m"]), float(b["origin"]) + j * float(b["cell_m"])).length()
					near[top] = minf(float(near.get(top, INF)), dist)
					count[top] = int(count.get(top, 0)) + 1
			for q2: int in count:
				var id := String(b["ids"][q2])
				var r: Array = rows.get_or_add(id, [0, 0.0, 0.0, 0.0])
				r[0] += 1
				r[1] += float(count[q2]) / float(n * n)
				r[2] += float(near[q2])
				r[3] = maxf(r[3], float(near[q2]))
				ever[id] = true
		var ids := rows.keys()
		ids.sort_custom(func(x: String, y: String) -> bool: return rows[x][0] > rows[y][0] or (rows[x][0] == rows[y][0] and x < y))
		print("ROLL %s: %d seeds in %d ms" % [part, seeds, Time.get_ticks_msec() - t0])
		for id2: String in ids:
			var e: Array = rows[id2]
			print("ROLL %s %s: %d of %d, %.1f%% of the land where it comes, nearest %.0f m on average (at worst %.0f)" % [bits[0], id2, e[0], seeds, 100.0 * e[1] / e[0], e[2] / e[0], e[3]])
	var all: Array = RegionPlanInputs.load_biomes().map(func(d: Dictionary) -> String: return String(d["id"])) + RegionPlanInputs.load_overlays().map(func(o2: Dictionary) -> String: return String(o2["def"]["id"]))
	print("ROLL never came: %s" % [all.filter(func(i2: String) -> bool: return not ever.has(i2))])
	quit()
