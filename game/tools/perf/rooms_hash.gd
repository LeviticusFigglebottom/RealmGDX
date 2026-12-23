extends SceneTree
## The furnishing, secrets and puzzles of eight dungeons of every kind as one number: the same before and after a change that
## is only about types, locks or speed.
##   godot --headless --path game --script res://tools/perf/rooms_hash.gd


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var kinds: Dictionary = SiteDungeonPlanner.theme_kinds().get("kinds", {})
	var ids: Array = kinds.keys()
	ids.sort()
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	var n := 0
	var pz := 0
	var kn := DungeonRoster.resolve_knobs({})
	for k: Variant in ids:
		for s in 8:
			var rec := SiteDungeonRecord.from_dict({site_id = "d%d" % s, seed = 1000 + s * 77, kind = String(k), tier = 1 + s % 6, biome = "mixed_forest"})
			var plan := SiteDungeonPlanner.plan(rec, kn)
			var out := SiteLive.site(plan)
			h.update(var_to_str(out).to_utf8_buffer())
			n += 1
			pz += ((out.puzzles as Dictionary).get("puzzles", []) as Array).size()
	print("ROOMS %d kinds, %d plans, %d puzzles, %s" % [ids.size(), n, pz, h.finish().hex_encode()])
	quit()
