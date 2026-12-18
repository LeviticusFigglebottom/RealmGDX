extends SceneTree
## P1 perf (round five): the valley's embedded dungeon (BarrowHalls) build, step by step, on one thread.
##   godot --headless --path game --script res://tools/perf/barrow_bench.gd

const W := preload("res://world/dungeons/dungeon_walkability.gd")


func _initialize() -> void:
	for k in 2:
		var t := Time.get_ticks_usec()
		var plan := BarrowHalls.plan_for(4001, &"lakeland", &"reliquary")
		var t1 := Time.get_ticks_usec()
		var built := DungeonGrammar.build(plan, null, Vector3i.ZERO)
		var t2 := Time.get_ticks_usec()
		var walk := DungeonWalkability.lint(built, {keep_reach = true})
		var t3 := Time.get_ticks_usec()
		var dvol: VoxelVolume = built["volume"]
		var dsz := dvol.get_size()
		var g := W._WalkGrid.new(dvol, W._solid_table(built.pal), Vector3i(0, 12, 0), Vector3i(dsz.x, mini(dsz.y - W.CAP_H - 1, 56), dsz.z), W._disc_offsets())
		var t4 := Time.get_ticks_usec()
		var reach := g.flood((built.entrance_pos as Vector3i) - (built.get("origin", Vector3i.ZERO) as Vector3i))
		var t5 := Time.get_ticks_usec()
		var _m := dvol.build_mesh(Vector2i(0, 0), Vector2i(dsz.x, dsz.z), 1.0 / 16.0, Vector3.ZERO)
		var t6 := Time.get_ticks_usec()
		var h := HashingContext.new()
		h.start(HashingContext.HASH_SHA256)
		h.update(var_to_str(walk).to_utf8_buffer())
		print("BARROW size %s plan %.0f build %.0f lint %.0f (grid %.0f flood %.0f) mesh %.0f ms; stands %d reach %d lint %s" % [str(dsz),
			(t1 - t) / 1000.0, (t2 - t1) / 1000.0, (t3 - t2) / 1000.0, (t4 - t3) / 1000.0, (t5 - t4) / 1000.0, (t6 - t5) / 1000.0,
			g.stands.size(), reach.size(), h.finish().hex_encode().substr(0, 16)])
		# Round six: DungeonBestiary.setup's parts, in its order (valley_world: dungeon.bestiary, 435-476 ms in play).
		var d_reach: Dictionary = walk.get("reach", {})
		var be := DungeonBestiary.new()
		root.add_child(be)
		var b0 := Time.get_ticks_usec()
		be.monster_data = MonsterData.new()
		be.monster_data.load_all()
		var b1 := Time.get_ticks_usec()
		for p_v: Variant in d_reach.keys():
			var p: Vector3i = p_v
			var col := Vector2i(p.x, p.z)
			var ys: PackedInt32Array = be._stand_cols.get(col, PackedInt32Array())
			ys.append(p.y)
			be._stand_cols[col] = ys
		var b2 := Time.get_ticks_usec()
		be.layout = DungeonOccupants.plan(built, d_reach, 4001, be.monster_data)
		var b3 := Time.get_ticks_usec()
		var pal := MonsterPalette.new(be.monster_data.palette_groups)
		be._build_arenas(built, pal)
		var b4 := Time.get_ticks_usec()
		be._spawn_occupants()
		var b5 := Time.get_ticks_usec()
		be._build_visuals(pal)
		var b6 := Time.get_ticks_usec()
		print("BESTIARY data %.0f stand_cols %.0f plan %.0f arenas %.0f spawn %.0f visuals %.0f ms; reach %d occupants %d" % [
			(b1 - b0) / 1000.0, (b2 - b1) / 1000.0, (b3 - b2) / 1000.0, (b4 - b3) / 1000.0, (b5 - b4) / 1000.0, (b6 - b5) / 1000.0,
			d_reach.size(), be.occupants.size()])
		be.free()
	quit(0)
