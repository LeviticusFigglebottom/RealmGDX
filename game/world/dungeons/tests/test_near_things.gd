extends SceneTree
## A whole thing in the way of the third-person lens goes whole (InteriorView.blocks), and nothing else does.
##   NT1 a board on the line to his head, chest or hands, and one that fills the lens beside the line, are gone; what hangs on
##       them with them; the shader has their boxes
##   NT2 the thing he works at (before him), one behind the lens and one across the room stay; so does all in his own view
##   NT3 it comes back when he has passed, and one gone level takes its things with it
##   NT5 one the shader's tube only grazes is handed over as whole (no speckled edge)
##   NT6 at the very limit, with the lens breathing, a thing is gone or there, never half (planted: without the margin)
##   NT7 every voxel of a puzzle's thing is in its box, whichever way it faces (planted: boxes four voxels aside)
##   NT4 the pillars and puzzle things of real levels have boxes round solid rock or their own hosts, none as large as a room
## Planted (`-- --plant=tube`): the boxes are not handed over. NT1 red.
##   godot --headless --path game --script res://world/dungeons/tests/test_near_things.gd

const LENS := Vector3(0.0, 1.9, 3.0)
const FEET := Vector3.ZERO             # he looks toward -z, the lens is behind him
var _p := 0
var _f := 0
var _plant := false


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String) -> void:
	_p += int(ok)
	_f += int(not ok)
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", id, what])


func _board(x: float, z: float, host: Node3D = null) -> Dictionary:
	return {box = AABB(Vector3(x - 0.45, 0.0, z - 0.15), Vector3(0.9, 2.1, 0.3)), host = host, gone = 0.0}


func _gone(v: InteriorView, b: Dictionary, on := true) -> float:
	b.gone = 0.0
	v.blocks[1] = [] if _plant else [b]
	v.near_things(LENS, FEET, on, 0.0)
	return float(b.gone)


## A board just at the near limit, the lens going to and fro by a centimetre: in how many of 120 pictures it is half gone.
func _wavers(v: InteriorView) -> int:
	var b := _board(-1.0, LENS.z + 0.15 - InteriorView.BLOCK_NEAR_M)
	var edge := LENS.clamp((b.box as AABB).position, (b.box as AABB).end)
	var at := LENS + (LENS - edge).normalized() * (InteriorView.BLOCK_NEAR_M - LENS.distance_to(edge))      # exactly at the limit
	b.gone = 0.0
	v.blocks[1] = [b]
	var n := 0
	for i in 135:
		v.near_things(at + Vector3(0.0, 0.0, 0.01 if i % 2 == 0 else -0.01), FEET, true, 1.0 / 60.0)
		n += int(i >= 15 and float(b.gone) > 0.0 and float(b.gone) < 1.0)
	return n


## The things of the puzzles of three hand-made places: [voxels higher than a step, those in no box, whose they are and how
## far off, those in no box when the boxes stand four voxels aside].
func _outside() -> Array:
	var out := [0, 0, {}, 0]
	for id: String in ["borrowed_supper", "widows_light", "drowned_choir"]:
		var q := SitePresetProof.plan_for(id)
		for lv in (q.levels as Array).size():
			var built := SiteDungeonBuilder.build_level(q, lv)
			var vol: VoxelVolume = built.volume
			var before := vol.get_data()
			built["works"] = SitePuzzlePieces.lay(built, q, lv)
			var after := vol.get_data()
			var size := vol.get_size()
			var boxes: Array = ValleySiteDungeons._whole_things({works = built.works}, Vector3.ZERO, Transform3D.IDENTITY, null).map(
				func(b: Dictionary) -> AABB: return AABB((b.box as AABB).position * 16.0, (b.box as AABB).size * 16.0))
			for w: Dictionary in built.works:
				for p: Dictionary in w.pieces:
					var at := Vector3i((p.at as Vector3).floor())
					for z in range(maxi(at.z - 14, 0), mini(at.z + 15, size.z)):
						for x in range(maxi(at.x - 14, 0), mini(at.x + 15, size.x)):
							for y in range(at.y + 4, mini(at.y + int(p.high) + 12, size.y)):
								var i := x + size.x * (z + size.z * y)
								if after[i] == 0 or before[i] != 0:
									continue
								var mine := true                    # the nearest thing's
								for q2: Dictionary in w.pieces:
									if Vector2((q2.at as Vector3).x - x, (q2.at as Vector3).z - z).length() < Vector2((p.at as Vector3).x - x, (p.at as Vector3).z - z).length():
										mine = false
										break
								if not mine:
									continue
								out[0] += 1
								if w.has("board") and SitePuzzlePieces.cell_under(w.board, Vector3(x + 0.5, y, z + 0.5), 0.0) != Vector2i(-1, -1):
									continue                            # (the field they stand on, not a thing)
								var in_one := false                     # its faces too: strictly inside
								var aside := false
								for b: AABB in boxes:
									in_one = in_one or b.encloses(AABB(Vector3(x - 0.1, y, z - 0.1), Vector3(1.2, 1.1, 1.2)))
									aside = aside or b.encloses(AABB(Vector3(x + 3.9, y, z - 0.1), Vector3(1.2, 1.1, 1.2)))
								out[3] += int(not aside)
								if not in_one:
									out[1] += 1
									var who := String(p.get("shape", p.kind))
									var d := Vector3(Vector3i(x, y, z) - at)
									out[2][who] = (out[2].get(who, AABB(d, Vector3.ZERO)) as AABB).expand(d)
	return out


func _run() -> void:
	_plant = OS.get_cmdline_user_args().has("--plant=tube")
	var v := InteriorView.new()
	var mat := v.material()
	var host := Node3D.new()
	var hung := MeshInstance3D.new()
	host.add_child(hung)
	root.add_child(host)
	var line := _gone(v, _board(0.0, 1.5, host))
	var boxes := int(mat.get_shader_parameter(&"blocks")) if mat.get_shader_parameter(&"blocks") != null else 0
	var lo: Variant = mat.get_shader_parameter(&"block_lo")
	var first := (lo as PackedVector4Array)[0] if lo is PackedVector4Array and (lo as PackedVector4Array).size() == InteriorView.BLOCKS else Vector4.ZERO
	var shown := hung.transparency
	var hand := _gone(v, _board(0.7, 1.2))
	var beside := _gone(v, _board(-1.0, 2.3))
	_ok("NT1", line == 1.0 and boxes == 1 and first.is_equal_approx(Vector4(-0.45, 0.0, 1.35, 1.0)) and shown == 1.0 and hand == 1.0 and beside == 1.0,
		"on the line %.0f (boxes %d, first %s, what hangs on it %.0f), before a hand %.0f, beside the lens %.0f" % [line, boxes, str(first), shown, hand, beside])
	var works := _gone(v, _board(0.0, -0.6))
	var at_side := _gone(v, _board(1.2, -0.3))
	var behind := _gone(v, _board(0.0, 3.6))
	var across := _gone(v, _board(-4.0, 0.5))
	var own := _gone(v, _board(0.0, 1.5), false)
	_ok("NT2", works + at_side + behind + across + own == 0.0, "before him %.0f, at his side %.0f, behind the lens %.0f, across the room %.0f, his own view %.0f" % [works, at_side, behind, across, own])
	# the tube brushes its edge and it stands in nobody's way: it is handed over as whole, so that no part of it is speckled
	var graze := _gone(v, _board(-1.1, 1.0))
	var kept := int(mat.get_shader_parameter(&"blocks"))
	var kept_lo: Variant = mat.get_shader_parameter(&"block_lo")
	var w := (kept_lo as PackedVector4Array)[0].w if kept_lo is PackedVector4Array else -1.0
	_ok("NT5", graze == 0.0 and kept == 1 and w == 0.0, "grazed: gone %.0f, boxes %d, share gone %.1f" % [graze, kept, w])
	# he breathes, and a board stands at the very limit: it goes, or it stays; it does not stand there half dissolved
	var half_way := [_wavers(v), 0]
	InteriorView.planted_no_hold = true
	half_way[1] = _wavers(v)
	InteriorView.planted_no_hold = false
	_ok("NT6", half_way[0] == 0 and int(half_way[1]) > 20, "half gone after the first quarter second: %d of 120 pictures; planted, without the margin: %d" % half_way)
	var b := _board(0.0, 1.5, host)
	v.blocks[1] = [b]
	v.near_things(LENS, FEET, true, 0.0)
	v.near_things(LENS, FEET + Vector3(6.0, 0.0, 0.0), false, 0.05)
	var half := float(b.gone)
	v.near_things(LENS, FEET + Vector3(6.0, 0.0, 0.0), false, 1.0)
	_ok("NT3", half > 0.0 and half < 1.0 and float(b.gone) == 0.0 and hung.transparency == 0.0 and int(mat.get_shader_parameter(&"blocks")) == 0,
		"on the way back %.2f, then %.0f, what hangs on it %.0f, boxes %s" % [half, float(b.gone), hung.transparency, str(mat.get_shader_parameter(&"blocks"))])
	var n := 0
	var bad: Array[String] = []
	for kind: String in ["delve_hold", "sunken_temple", "catacomb"]:
		var q := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "near_%s" % kind, seed = 91, kind = kind, tier = 3}), DungeonRoster.resolve_knobs({}))
		for lv in (q.levels as Array).size():
			var built := SiteDungeonBuilder.build_level(q, lv)
			SitePuzzlePieces.lay(built, q, lv)
			var vol: VoxelVolume = built.volume
			for c: Array in built.columns:
				var a: Vector3i = c[0]
				var e: Vector3i = c[1]
				var m := (a + e) / 2
				if vol.get_voxel(m.x, m.y, m.z) == 0:
					bad.append("%s %d: a pillar's box without its pillar at %s" % [kind, lv, str(m)])
			for d: Dictionary in ValleySiteDungeons._whole_things(built, Vector3.ZERO, Transform3D.IDENTITY, null):
				n += 1
				var size := (d.box as AABB).size
				if minf(size.x, size.z) > 1.6 or size.y <= 0.5:
					bad.append("%s %d: a box of %s" % [kind, lv, str(size)])
	_ok("NT4", n > 40 and bad.is_empty(), "%d things in three places; %s" % [n, str(bad.slice(0, 5))])
	var out := _outside()
	_ok("NT7", int(out[0]) > 2000 and int(out[1]) == 0 and int(out[3]) > 0, "%d voxels of things, %d outside their boxes %s; planted, four voxels aside: %d" % [out[0], out[1], str(out[2]), out[3]])
	host.free()
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_p, _p + _f, _f])
	quit(int(_f > 0))
