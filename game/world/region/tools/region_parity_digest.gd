extends SceneTree
## Digests of the region world, to compare one machine with another (Linux against Windows, one kernel build
## against another). Same seed and plan must print the same lines everywhere.
##   godot --headless --path game --script res://world/region/tools/region_parity_digest.gd [-- pages=1,0;-1,1 gd=1]
## Lines: `region_parity: <part> <sha256 prefix>`.
##   plan            the region plan as the design holds it (var_to_bytes)
##   design_gd       design heights on a 16 m lattice over the open pages, GDScript arithmetic (doubles)
##   design_native   the same lattice through the kernel, when it is loaded (must equal design_gd)
##   sites           the site list (kind, place, yaw, pads)
##   bel             Belorgard's own field, region on
##   page x,z        a page field built with its borders (the kernel if loaded)
##   page_gd x,z     with gd=1: the same page with every native step off (slow: minutes a page)
## The last line, `region_parity: ALL`, covers every line above it.

const SIDES: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

var rg: RegionPager
var bel: VoxelTerrainField
var _all := HashingContext.new()


func _initialize() -> void:
	call_deferred(&"_run")


static func _sha(bytes: PackedByteArray) -> String:
	var c := HashingContext.new()
	c.start(HashingContext.HASH_SHA256)
	c.update(bytes)
	return c.finish().hex_encode().substr(0, 16)


func _line(part: String, value: String) -> void:
	print("region_parity: %s %s" % [part, value])
	_all.update(("%s %s\n" % [part, value]).to_utf8_buffer())


func _strip(page: Vector2i, side: Vector2i) -> Array:
	if page == Vector2i.ZERO:
		return RegionPager._strip_of(bel, side)
	var f := RegionPageField.new()
	f.setup_page(rg.design, page, rg.seed_val, rg.use_native)
	f.high_priority = true
	return f.border_strip(side)


func _page(p: Vector2i, native: bool) -> RegionPageField:
	var f := RegionPageField.new()
	f.setup_page(rg.design, p, rg.seed_val, native)
	f.high_priority = true
	if not native:
		f.native_design = false
		f.native_pads = false
		f.native_bumps = false
	for side in SIDES:
		var q := p + side
		if q == Vector2i.ZERO or q in rg.open_pages:
			f.border[side] = _strip(q, -side)
	RegionPager.close_corners(f.border)
	f.build_page()
	return f


## The design's own height point by point (without site pads where the design tells the two apart).
func _heights(d: RegionDesign, xs: PackedFloat64Array, zs: PackedFloat64Array) -> PackedFloat64Array:
	var fn := &"design_height" if d.has_method(&"design_height") else &"sample_height"
	var out := PackedFloat64Array()
	out.resize(xs.size())
	for k in xs.size():
		out[k] = d.call(fn, xs[k], zs[k])
	return out


func _run() -> void:
	_all.start(HashingContext.HASH_SHA256)
	var pages: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 1), Vector2i(2, 2), Vector2i(-2, -1)]
	var with_gd := false
	for a: String in OS.get_cmdline_user_args():
		if a == "gd=1":
			with_gd = true
		elif a.begins_with("pages="):
			pages.clear()
			for s: String in a.substr(6).split(";", false):
				var xy := s.split(",")
				pages.append(Vector2i(int(xy[0]), int(xy[1])))
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(null, 0, {"region": true, "build_visuals": false, "build_dungeon": false, "build_nav": false})
	rg = vw.region
	if rg == null:
		print("region_parity: no region")
		quit(1)
		return
	bel = vw.landscape.voxel_field
	var d := rg.design
	print("region_parity: seed %d, kernel %s, open pages %d, extent %.0f m" % [rg.seed_val, rg.use_native and RegionPageField.kernel_ok(), rg.open_pages.size(), d.ext])
	_line("plan", _sha(var_to_bytes(d.plan)))
	var xs := PackedFloat64Array()
	var zs := PackedFloat64Array()
	var n := int(d.ext / 8.0)
	for j in range(-n, n + 1):
		for i in range(-n, n + 1):
			xs.append(i * 16.0 + 0.5)
			zs.append(j * 16.0 + 0.5)
	var keep: Object = d.native
	d.native = null
	_line("design_gd", _sha(_heights(d, xs, zs).to_byte_array()))
	d.native = keep
	if keep != null:
		_line("design_native", _sha(_heights(d, xs, zs).to_byte_array()))
	_line("sites", _sha(var_to_bytes([d.sites, d.site_pads])))
	_line("bel", bel.digest())
	for p in pages:
		_line("page %d,%d" % [p.x, p.y], _page(p, rg.use_native).digest())
		if with_gd:
			_line("page_gd %d,%d" % [p.x, p.y], _page(p, false).digest())
	print("region_parity: ALL %s" % _all.finish().hex_encode().substr(0, 16))
	quit(0)
