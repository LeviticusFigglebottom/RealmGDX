extends SceneTree
## Overhaul ground-confetti probe: dumps each world's voxels and terrain heights to <out>/terrain/<target>.rvxd
## for tools/overhaul_checks/ground_confetti.py. Read-only: builds into scratch volumes and quits.
## Format: one JSON header line, then the terrain height per column (int32 LE, index x + nx*z), then the
## volume bytes exactly as VoxelVolume.get_data() returns them (index x + nx*(z + nz*y)), gzip-compressed with
## PackedByteArray.compress (not FileAccess.open_compressed, whose container Python can't read).
## A world without voxel terrain (the valley's heightfield today) gets a header-only file with
## terrain_kind "heightfield", which the check reports as a failure: the overhaul wants voxel ground there.
## Run: godot --headless --path game --script res://tests/overhaul_checks/terrain_dump_probe.gd -- out=<dir> [hamlet] [region] [valley]

var _out := "user://overhaul_checks"


func _initialize() -> void:
	var targets: Array[String] = []
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a in ["hamlet", "region", "valley"]:
			targets.append(a)
	if targets.is_empty():
		targets = ["hamlet", "region", "valley"]
	DirAccess.make_dir_recursive_absolute(_out.path_join("terrain"))
	for t in targets:
		match t:
			"hamlet":
				_hamlet()
			"region":
				_region()
			"valley":
				_valley()
	quit()


func _hamlet() -> void:
	var site := SiteSource.from_chronicle({preset = "old_empire", seed = 1, settlement = 4, years = 40, auto_hamlet = false})
	if site.is_empty():
		push_error("terrain_dump_probe: hamlet site failed")
		return
	var h := HamletStamper.new().stamp(site)
	if h.is_empty() or bool(h.get("refused", false)):
		push_error("terrain_dump_probe: hamlet stamp refused")
		return
	_dump("hamlet", h.volume, h.palette, h.ground, int(h.nx), int(h.ny), int(h.nz))


func _region() -> void:
	var r := RegionBuilder.new()
	r.build()
	_dump("region", r.volume, r.pal, r.ground, int(r.nx), int(r.ny), int(r.nz))


func _valley() -> void:
	var s := ValleySession.new()
	s.boot({preset = "old_empire", seed = 1, player_slots = [0]})
	var w := ValleyWorld.new()
	root.add_child(w)
	w.build_valley(s, 0, {build_visuals = false, enable_streamer = false, build_dungeon = false, build_collision = false, build_nav = false})
	var size: Vector3i = w.volume.get_size() if w.volume != null else Vector3i.ZERO
	if w.ground.size() != size.x * size.z or size.x * size.z <= 16 * 16:
		_header_only("valley", "heightfield", {nx = ValleyWorld.NX, ny = ValleyWorld.NY, nz = ValleyWorld.NZ,
			note = "ValleyWorld volume is %s; terrain is a heightfield mesh" % str(size)})
		return
	_dump("valley", w.volume, w.pal, w.ground, size.x, size.y, size.z)


func _groups(pal: Object) -> Dictionary:
	var out := {}
	var g: Variant = pal.get("groups") if pal != null else null
	if g is Dictionary:
		for k in g:
			var ids: Array = []
			for i in g[k]:
				ids.append(int(i))
			out[String(k)] = ids
	return out


func _dump(target: String, vol: VoxelVolume, pal: Object, ground: Variant, nx: int, ny: int, nz: int) -> void:
	var g := PackedInt32Array()
	g.resize(nx * nz)
	for i in nx * nz:
		g[i] = int(ground[i])
	var header := {format = "rvxd/1", target = target, nx = nx, ny = ny, nz = nz, voxel_m = 1.0 / 16.0,
		terrain_kind = "voxel", groups = _groups(pal)}
	var body := (JSON.stringify(header) + "\n").to_utf8_buffer()
	body.append_array(g.to_byte_array())
	body.append_array(vol.get_data())
	_save(target, body)


func _header_only(target: String, kind: String, extra: Dictionary) -> void:
	var header := {format = "rvxd/1", target = target, voxel_m = 1.0 / 16.0, terrain_kind = kind}
	header.merge(extra)
	_save(target, (JSON.stringify(header) + "\n").to_utf8_buffer())


func _save(target: String, body: PackedByteArray) -> void:
	var path := _out.path_join("terrain/%s.rvxd" % target)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_error("terrain_dump_probe: cannot write %s" % path)
		return
	f.store_buffer(body.compress(FileAccess.COMPRESSION_GZIP))
	f.close()
	print("terrain_dump_probe: %s (%d bytes raw) -> %s" % [target, body.size(), path])
