extends SceneTree
## A journey begun on an older ground (ValleySession.home_land_rev 1 to 3) opens on the very cells it had: heights, covers, ways and the
## heights one stands on, summed up for two seeds and held against sums taken of the ground as it was before the falls' cliff was worked on.
##   OG1 each sum is as it was
##   OG2 planted: one cell raised by a quarter of a metre, one cover changed: each is told
##   OG3 on the newest ground what may be switched (VoxelTerrainField.rock_foot, green_shelf) changes covers by the falls alone, and no height
##   OG4 the bank of the falls' pool bends (VoxelTerrainField.soft_pads): no cell and no cover moves, and what is walked on only there
## godot --headless --path game --script res://world/grammar/tests/test_old_ground.gd [-- sums]

const F := preload("res://world/grammar/voxel_terrain_field.gd")
const OLD := {
	"1/1": "817a143ffb18c646 999f14bb216b839b 79c2cad085240103 ed393acb15141b53",
	"1/2": "5af3bb3e90ec6bdf 3d6d7dec4d192fbc c0c4a092679b4312 93ee3cdafc34677c",
	"1/3": "4f6b83a703723197 7d92d4e27bccab7c fe0ba6fb44bbea1c f33691b7b4418301",
	"7/1": "b284566876ff84ce 74e2b353d213836a 32d458e48630fbae d77a1213f438de5c",
	"7/2": "9e4f534fa6b19978 b4a91aeb12676cfa 94c41786acc67d9f c030db0f82de329d",
	"7/3": "e2b9d2b16636ebe2 df5fa23402b37ff7 1fe47b9283dbfc00 9f667fde4b657adc",
}

var fails := 0


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	fails += int(not c)


func _initialize() -> void:
	OS.set_environment("REALM_NO_FIELD_CACHE", "1")
	_run.call_deferred()


static func _sum(parts: Array) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	for p: Variant in parts:
		ctx.update(p.to_byte_array() if not p is PackedByteArray else p)
	return ctx.finish().hex_encode().left(16)


static func _field(s: int, rev: int) -> F:
	var b := ValleyLandscapeBuilder.new()
	b.prepare(s, &"temperate_meadow", false, rev)
	return b.voxel_field


static func _sums(f: F) -> String:
	return "%s %s %s %s" % [_sum(f.tiles_h), _sum(f.tiles_m), _sum(f.tiles_r.filter(func(t: Variant) -> bool: return not t.is_empty())), _sum([f.collision_heights()])]


func _run() -> void:
	var take := OS.get_cmdline_user_args().has("sums")
	for s: int in [1, 7]:
		for rev: int in [1, 2, 3]:
			var f := _field(s, rev)
			var got := _sums(f)
			var key := "%d/%d" % [s, rev]
			if take:
				print("SUM \"%s\": \"%s\"," % [key, got])
				continue
			_ok(got == OLD.get(key, ""), "OG1 seed %d on ground %d: its cells are as they were (%s)" % [s, rev, got])
			if s == 1 and rev == 3:
				var h: PackedInt32Array = f.tiles_h[9]
				h[77] += 1
				f.tiles_h[9] = h
				var higher := _sums(f)
				h[77] -= 1
				f.tiles_h[9] = h
				var m: PackedByteArray = f.tiles_m[9]
				m[77] = m[77] ^ 4
				f.tiles_m[9] = m
				_ok(higher != got and _sums(f) != got and _sums(f) != higher, "OG2 planted: a cell a quarter higher, a cover changed: each is told")
	if not take:
		_switches()
	print("test_old_ground: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(1 if fails > 0 else 0)


func _switches() -> void:
	var now := _field(1, F.NEWEST_REV)
	F.rock_foot = false
	F.green_shelf = false
	var was := _field(1, F.NEWEST_REV)
	F.rock_foot = true
	F.green_shelf = true
	var other := 0
	var far := 0
	for t in now.tiles_m.size():
		var a: PackedByteArray = now.tiles_m[t]
		var b: PackedByteArray = was.tiles_m[t]
		if a == b:
			continue
		for k in a.size():
			if a[k] == b[k]:
				continue
			other += 1
			var x := now.x0 + float((t % F.TILES) * F.TILE + k % F.TILE) * 0.25
			var z := now.z0 + float((t / F.TILES) * F.TILE + k / F.TILE) * 0.25
			far += int(Vector2(x + 82.0, z + 165.0).length() > 48.0)
	_ok(now.tiles_h == was.tiles_h and now.collision_heights() == was.collision_heights() and other > 50 and far == 0, "OG3 the newest ground: no height changed, %d covers by the falls, %d elsewhere" % [other, far])
	# The pool's bank bends (soft_pads): its cells keep their heights, and what is walked on changes there alone.
	F.soft_pads = false
	var hard := _field(1, F.NEWEST_REV)
	F.soft_pads = true
	var walked := now.collision_heights()
	var walked_was := hard.collision_heights()
	var by_pool := 0
	var off := 0
	var most := 0.0
	for k in walked.size():
		if absf(walked[k] - walked_was[k]) < 0.001:
			continue
		by_pool += 1
		most = maxf(most, absf(walked[k] - walked_was[k]))
		off += int(not Rect2(-108.0, -166.0, 52.0, 20.0).has_point(Vector2(now.x0 + float(k % 1025) * 0.5, now.z0 + float(k / 1025) * 0.5)))
	_ok(now.tiles_h == hard.tiles_h and now.tiles_m == hard.tiles_m and by_pool > 10 and off == 0, "OG4 the pool's bank: no cell and no cover changed, what is walked on at %d places by it (at most %.2f m), at %d elsewhere" % [by_pool, most, off])
