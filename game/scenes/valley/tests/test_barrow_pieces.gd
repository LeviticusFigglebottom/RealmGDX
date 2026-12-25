extends SceneTree
## The barrow's drawn pieces (ValleySiteDungeons.vis_mesh, glow_piece): what sways is one surface with the stone, what glows is one piece
## for the whole level, and nothing of the picture is lost by it.
##   BP1 every triangle the mesher makes is drawn, corner for corner, and none twice (planted: a level with one crumb more);
##   BP2 a piece is one surface, a glow surface keeps its name (the material is told by it), and a site's own piece keeps its glow.
##   BP3 the valley's flat ground: small blocks go into a neighbour's mesh, each tile stays in exactly one, only neighbours are joined,
##      and a large block is left alone (planted: a block with no neighbour stays by itself, however small).
## godot --headless --path game --script res://scenes/valley/tests/test_barrow_pieces.gd

const V := preload("res://scenes/valley/valley_site_dungeons.gd")

var fails := 0


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _initialize() -> void:
	_run()
	print("BARROW PIECES: %s" % ("PASS" if fails == 0 else "FAIL (%d)" % fails))
	quit(0 if fails == 0 else 1)


## Every triangle of `m`'s surfaces of one kind into `into`: {its three corners with all they carry: how often}.
static func _count(m: ArrayMesh, glows: bool, into: Dictionary, step: int) -> void:
	if m == null:
		return
	for si in m.get_surface_count():
		if (m.surface_get_name(si) == "glow") != glows:
			continue
		var a := m.surface_get_arrays(si)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
		var u: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		var u2: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for t in range(0, ix.size(), 3):
			var h := 17
			for k in 3:
				var i := ix[t + k]
				h = hash([h, v[i], n[i], c[i], u[i], u2[i]])
			into[h] = int(into.get(h, 0)) + step


static func _off(d: Dictionary) -> int:
	return d.values().filter(func(x: int) -> bool: return x != 0).size()


func _run() -> void:
	var built := DungeonGrammar.build(BarrowHalls.plan_for(4001, &"lakeland", &"reliquary", &"low", []), null, Vector3i.ZERO)
	var vol: VoxelVolume = built["volume"]
	var sz := vol.get_size()
	var off := V.local_off_of(sz)
	var stone := {}
	var glow := {}
	var was := 0
	var now := 0
	var single := true
	var named := true
	var glows := V.MeshKit.Batch.new()
	for cz in range(0, sz.z, V.VIS_CHUNK):
		for cx in range(0, sz.x, V.VIS_CHUNK):
			var at := Vector2i(cx, cz)
			var old: ArrayMesh = vol.build_mesh_merged(at, Vector2i(mini(sz.x, cx + V.VIS_CHUNK), mini(sz.z, cz + V.VIS_CHUNK)), V.S, off)
			var piece := V.vis_mesh(vol, at, off, glows)
			var own := V.vis_mesh(vol, at, off)
			_count(old, false, stone, 1)
			_count(old, true, glow, 1)
			_count(piece, false, stone, -1)
			was += old.get_surface_count()
			now += piece.get_surface_count() if piece != null else 0
			single = single and (piece == null or (piece.get_surface_count() == 1 and piece.surface_get_name(0) == "solid"))
			var had := range(old.get_surface_count()).any(func(i: int) -> bool: return old.surface_get_name(i) == "glow")
			var has := own != null and range(own.get_surface_count()).any(func(i: int) -> bool: return own.surface_get_name(i) == "glow")
			named = named and had == has
	var g := V.glow_piece(glows)
	_count(g, true, glow, -1)
	_ok(not stone.is_empty() and not glow.is_empty() and _off(stone) == 0 and _off(glow) == 0, "BP1 %d different triangles of stone and %d that glow, all drawn once: %d and %d are not" % [stone.size(), glow.size(), _off(stone), _off(glow)])
	_count(g, true, glow, -1)
	_ok(_off(glow) > 0, "BP1 planted, the glow drawn twice: %d are not right" % _off(glow))
	_ok(single and g != null and g.surface_get_name(0) == "glow", "BP2 each piece is one surface and the glow a piece of its own: %d surfaces, %d before" % [now + 1, was])
	_ok(named, "BP2 a site's own piece keeps its glow in it")
	_flat_ground()


func _flat_ground() -> void:
	var out: Array = []
	var tris: Array[int] = [1000, 2000, 40000, 30000, 500]
	for n: int in tris:
		var a: Array = []
		a.resize(Mesh.ARRAY_MAX)
		var ix := PackedInt32Array()
		ix.resize(n * 3)
		a[Mesh.ARRAY_INDEX] = ix
		out.append(a)
	var blocks := {Vector2i(0, 0): [0], Vector2i(1, 0): [1], Vector2i(1, 1): [2], Vector2i(1, 2): [3], Vector2i(5, 5): [4]}
	VoxelOverworld._join_small(blocks, out)
	var tiles: Array = []
	for ts: Array in blocks.values():
		tiles.append_array(ts)
	tiles.sort()
	var together: bool = blocks.values().any(func(ts: Array) -> bool: return ts == [0, 1, 2])
	_ok(tiles == [0, 1, 2, 3, 4] and together and blocks.values().has([3]) and blocks.values().has([4]), "BP3 five blocks of flat ground are %s" % [blocks.values()])
