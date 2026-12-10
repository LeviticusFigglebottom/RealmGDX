extends SceneTree
## Golden ORACLE: runs inside the untouched reference project (ours/game) and dumps what the ORIGINAL
## builders produce. Launched by game/tools/golden.gd:
##   godot --headless --path ours/game --script <abs>/game/tools/golden/oracle.gd -- <out_dir> [items...]
## This folder has a .gdignore, so the game project never parses this file (it uses the old signatures).
## The serialisation below must stay identical to golden.gd's `_pack*` functions.

const ITEMS := ["cottage", "slice", "region", "region_r1", "region_r2", "dungeon", "villager_overworld", "villager_dungeon",
		"innkeeper", "trader", "priest", "prisoner", "patrons", "skeleton_slumped", "skeleton_hung"]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	var want: Array = ITEMS if args.size() < 2 else args.slice(1)
	DirAccess.make_dir_recursive_absolute(out)
	var dungeon: DungeonBuilder = null
	for item: String in want:
		var t := Time.get_ticks_msec()
		var rec := {}
		var kind := "region" if item.begins_with("region") else item   # region, region_r1, region_r2 ... (repeat runs)
		match kind:
			"cottage":
				var pal := VoxelPalette.new()
				var vol := VoxelVolume.new()
				vol.create(Vector3i(110, 130, 100))
				pal.apply_to(vol)
				var c := CottageBuilder.new(vol, pal, {x0 = 20, x1 = 85, z0 = 24, z1 = 73}, 20)
				c.build()
				rec = {vol = _pack_vol(vol), pal = _pack_pal(pal), anchors = var_to_str(c.anchors)}
			"slice":
				var s := SliceBuilder.new()
				s.build()
				rec = {vol = _pack_vol(s.volume), pal = _pack_pal(s.pal), anchors = var_to_str(s.anchors), pad_h = s.pad_h}
			"region":
				var r := RegionBuilder.new()
				r.build()
				rec = {vol = _pack_vol(r.volume), pal = _pack_pal(r.pal), anchors = var_to_str(r.anchors), water = var_to_bytes(r.water)}
			"dungeon":
				dungeon = DungeonBuilder.new()
				dungeon.build()
				rec = {vol = _pack_vol(dungeon.volume), pal = _pack_pal(dungeon.pal), anchors = var_to_str(dungeon.anchors)}
			"villager_overworld":
				var pal := VoxelPalette.new()
				rec = {vol = _pack_vol(VillagerBuilder.new(pal).build()), pal = _pack_pal(pal)}
			"villager_dungeon":
				var pal := VoxelPalette.new(&"dungeon")
				rec = {vol = _pack_vol(VillagerBuilder.new(pal).build()), pal = _pack_pal(pal)}
			"innkeeper":
				rec = _pack_kit(InnkeeperBuilder.new(VoxelPalette.new(&"dungeon")))
			"trader":
				rec = _pack_kit(TraderBuilder.new(VoxelPalette.new(&"dungeon")))
			"priest":
				rec = _pack_kit(GoblinPriestBuilder.new(VoxelPalette.new(&"dungeon")))
			"prisoner":
				rec = _pack_kit(PrisonerBuilder.new(VoxelPalette.new(&"dungeon")))
			"patrons":
				# The recipes exactly as the inn seats them (needs the dungeon's anchors).
				if dungeon == null:
					dungeon = DungeonBuilder.new()
					dungeon.build()
				var i := 0
				for spot: Dictionary in dungeon.anchors.patrons:
					_save(out, "patron_%02d" % i, _pack_kit(PatronBuilder.new(spot.recipe)))
					i += 1
				print("ORACLE patrons n=", i, " ms=", Time.get_ticks_msec() - t)
				continue
			"skeleton_slumped":
				rec = _pack_kit(SkeletonBuilder.new(&"slumped"))
			"skeleton_hung":
				rec = _pack_kit(SkeletonBuilder.new(&"hung"))
			_:
				push_error("oracle: unknown item " + item)
				continue
		_save(out, item, rec)
		print("ORACLE ", item, " ms=", Time.get_ticks_msec() - t)
	print("ORACLE DONE")
	quit()


func _save(out: String, item: String, rec: Dictionary) -> void:
	var f := FileAccess.open_compressed(out.path_join(item + ".golden"), FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	f.store_var(rec)
	f.close()


func _pack_vol(v: VoxelVolume) -> Dictionary:
	return {size = v.get_size(), data = v.get_data()}


func _pack_pal(p: VoxelPalette) -> Dictionary:
	return {entries = var_to_str(p._entries), groups = var_to_str(p.groups)}


func _pack_kit(k: CharacterKit) -> Dictionary:
	k.build()
	var parts: Dictionary = k.parts()
	var rec := {pal = _pack_pal(k.pal)}
	for key: String in parts:
		var val: Variant = parts[key]
		rec["part_" + key] = _pack_vol(val) if val is VoxelVolume else var_to_str(val)
	return rec
