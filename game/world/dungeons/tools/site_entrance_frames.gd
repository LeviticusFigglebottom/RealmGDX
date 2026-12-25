extends SceneTree
## Pictures of the site dungeon entrance pieces (docs/slice/site-dungeons/ENTRANCES.md): a CPU renderer that splats
## every exposed voxel face of the piece's volume, in its palette colours, from a 3/4 outdoor view (perspective camera
## in front and to the right, sun with shadows, sky ambient with occlusion, a ground plane round the volume, sky
## behind). 480x320, drawn at 2x and filtered down. 3 variants per entrance id (tiers 1/3/5, the biome families the
## kind is most often found in, the kind's builder cultures):
##   docs/slice/site-dungeons/entrances/<entrance_id>_<n>.png
## godot --headless --path game --script res://world/dungeons/tools/site_entrance_frames.gd -- [--id x] [--out dir]
##   [--seed n --tier t --family f --culture c --n k] (one picture) [--look 2] (as later journeys have it)

const IW := 480
const IH := 320
const SS := 2
const FOV := 38.0

var _out := ""


func _initialize() -> void:
	call_deferred("_run")


## The variants a picture sheet shows for an entrance id: [{seed, tier, family, culture}] x 3.
static func variants(eid: String) -> Array:
	var TH := SiteDungeonPlanner.theme_kinds()
	var kinds: Dictionary = TH.get("kinds", {})
	var kind := ""
	var ks: Array = kinds.keys()
	ks.sort()
	for k: String in ks:
		if String((kinds[k] as Dictionary).get("entrance", "")) == eid:
			kind = k
			break
	var fams: Array = []
	var bias: Dictionary = TH.get("family_kind_bias", {})
	var fk: Array = bias.keys()
	fk.sort_custom(func(a: String, b: String) -> bool:
		var wa := float((bias[a] as Dictionary).get(kind, 0.0))
		var wb := float((bias[b] as Dictionary).get(kind, 0.0))
		return wa > wb if wa != wb else a < b)
	for f: String in fk:
		if float((bias[f] as Dictionary).get(kind, 0.0)) >= 1.0:
			fams.append(f)
	for f: String in ["temperate", "highland", "cold", "arid"]:
		if not f in fams:
			fams.append(f)
	var rec: Dictionary = (SiteDungeonEntrance.data().get("entrances", {}) as Dictionary).get(eid, {})
	fams = rec.get("found_in", fams)              # a place of the open country says itself where it is found
	var cults: Array = ((kinds.get(kind, {}) as Dictionary).get("builder_cultures", {"": 1}) as Dictionary).keys()
	cults.sort()
	var out: Array = []
	for n in 3:
		out.append({seed = 5101 + n * 7919 + eid.length() * 13, tier = [1, 3, 5][n], family = String(fams[n % fams.size()]),
			culture = String(cults[n % cults.size()])})
	return out


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var only := ""
	_out = ProjectSettings.globalize_path("res://").path_join("../docs/slice/site-dungeons/entrances")
	var one := {}
	var look_n := 1
	for i in args.size():
		var nxt := args[i + 1] if i + 1 < args.size() else ""
		match args[i]:
			"--id": only = nxt
			"--out": _out = nxt
			"--seed": one["seed"] = int(nxt)
			"--tier": one["tier"] = int(nxt)
			"--family": one["family"] = nxt
			"--culture": one["culture"] = nxt
			"--n": one["n"] = int(nxt)
			"--look": look_n = int(nxt)
	DirAccess.make_dir_recursive_absolute(_out)
	var ED := SiteDungeonEntrance.data()
	var ids: Array = (ED.get("entrances", {}) as Dictionary).keys()
	ids.sort()
	for eid: String in ids:
		if only != "" and eid != only:
			continue
		var vs := variants(eid)
		if one.has("seed"):
			vs = [{seed = one.seed, tier = one.get("tier", 3), family = one.get("family", "temperate"), culture = one.get("culture", "")}]
		for n in vs.size():
			var v: Dictionary = vs[n]
			var t0 := Time.get_ticks_msec()
			var b := SiteDungeonEntrance.build({entrance_piece = eid, seed = v.seed, tier = v.tier, family = v.family,
				era_layers = [{era = "builder", culture = v.culture}], look = look_n})
			if not (b.get("hill", {}) as Dictionary).is_empty():      # its hill is no voxels (MouthGround): the skin, as voxels for this picture
				var own := MouthGround.shape(MouthGround.pack(b.hill), Transform3D.IDENTITY, int(v.seed), func(_x: float, _z: float) -> float: return 0.0, 0)
				var sz: Vector3i = b.size
				var turf := int((b.pal as VoxelPalette).groups[&"grass"][0])
				for z in sz.z:
					for x in sz.x:
						var y := own.local_y((x + 0.5 - sz.x / 2) / 16.0, (z + 0.5 - sz.z / 2) / 16.0) if own != null else OwnGround.GONE
						if y > 0.0:
							var top := int(b.ground_y) + int(y * 16.0) - 1
							for h in range(top - 1, top + 1):
								if (b.volume as VoxelVolume).get_voxel(x, h, z) == 0:
									(b.volume as VoxelVolume).set_voxel(x, h, z, turf)
			var cam := camera(b)
			var img := render(b, cam)
			var k := int(one.get("n", n + 1)) if one.has("seed") else n + 1
			var path := _out.path_join("%s_%d.png" % [eid, k])
			img.save_png(path)
			var dp := Vector3(b.door_pos)
			var eye: Vector3 = (Vector3(cam.pos) - dp) / 16.0
			var look: Vector3 = (Vector3(cam.target) - dp) / 16.0
			var walk_eye := Vector3(0.0, (int(b.ground_y) - dp.y) / 16.0 + 1.34, ((b.size as Vector3i).z - 10 - dp.z) / 16.0)
			print("%s_%d | seed %d | tier %d | %s | %s | size %s G %d door %s | eye %s m | look %s m | approach eye %s m | %d ms" % [eid, k, v.seed, v.tier, v.family,
				v.culture if v.culture != "" else "-", b.size, b.ground_y, b.door_pos, _v(eye), _v(look), _v(walk_eye), Time.get_ticks_msec() - t0])
	quit(0)


static func _v(p: Vector3) -> String:
	return "(%.1f, %.1f, %.1f)" % [p.x, p.y, p.z]


## The camera of a piece: {pos, target} in volume-local voxels (also the in-game photo place, ENTRANCES.md).
static func camera(b: Dictionary) -> Dictionary:
	var sz: Vector3i = b.size
	var G := int(b.ground_y)
	var dp: Vector3i = b.door_pos
	var vol: VoxelVolume = b.volume
	var top := G
	var lo := Vector2i(sz.x, sz.z)
	var hi := Vector2i(0, 0)
	for z in range(0, sz.z, 2):
		for x in range(0, sz.x, 2):
			var t := vol.get_column_top(x, z)
			top = maxi(top, t)
			if t >= G + 3:
				lo = Vector2i(mini(lo.x, x), mini(lo.y, z))
				hi = Vector2i(maxi(hi.x, x), maxi(hi.y, z))
	lo = Vector2i(mini(lo.x, dp.x - 30), mini(lo.y, dp.z))
	hi = Vector2i(maxi(hi.x, dp.x + 30), maxi(hi.y, sz.z - 24))
	var tgt := Vector3((lo.x + hi.x) * 0.5, G + (top - G) * 0.3, (lo.y + hi.y) * 0.5 + 6.0)
	var az := deg_to_rad(30.0)
	var el := deg_to_rad(17.0)
	var dir := Vector3(sin(az) * cos(el), sin(el), cos(az) * cos(el))
	var corners: Array = []
	for cxx: float in [float(lo.x), float(hi.x)]:
		for cy: float in [float(G - 2), float(top + 1)]:
			for czz: float in [float(lo.y), float(hi.y)]:
				corners.append(Vector3(cxx, cy, czz))
	var dist := maxf(sz.x, sz.z) * 1.6
	var tf := tan(deg_to_rad(FOV * 0.5))
	for it in 6:
		var pos := tgt + dir * dist
		var f := (tgt - pos).normalized()
		var r := f.cross(Vector3.UP).normalized()
		var u := r.cross(f)
		var need := 0.0
		for c: Vector3 in corners:
			var p: Vector3 = c - pos
			var zc := p.dot(f)
			need = maxf(need, absf(p.dot(r)) / zc / (tf * IW / IH))
			need = maxf(need, absf(p.dot(u)) / zc / tf)
		dist *= lerpf(1.0, need / 0.86, 0.8)
	return {pos = tgt + dir * dist, target = tgt}


static func render(b: Dictionary, cam: Dictionary = {}) -> Image:
	var vol: VoxelVolume = b.volume
	var pal: VoxelPalette = b.pal
	var sz: Vector3i = b.size
	var G := int(b.ground_y)
	var mood := String(b.get("mood", "plain"))
	var data := vol.get_data()
	var sx := sz.x
	var sy := sz.y
	var szz := sz.z
	var w := IW * SS
	var h := IH * SS
	if cam.is_empty():
		cam = camera(b)
	var cpos: Vector3 = cam.pos
	var f: Vector3 = (Vector3(cam.target) - cpos).normalized()
	var r := f.cross(Vector3.UP).normalized()
	var u := r.cross(f)
	var focal := (h * 0.5) / tan(deg_to_rad(FOV * 0.5))
	# light by mood
	var sun := Vector3(-0.5, 0.78, 0.42).normalized()
	var sun_c := Color(1.0, 0.93, 0.8) * 1.2
	var amb_c := Color(0.5, 0.6, 0.75) * 0.5
	var sky_top := Color("#7f9fbe")
	var sky_hor := Color("#d6dde0")
	if mood == "dark":
		sun = Vector3(-0.62, 0.5, 0.35).normalized()
		sun_c = Color(0.98, 0.78, 0.58) * 0.85
		amb_c = Color(0.42, 0.46, 0.58) * 0.55
		sky_top = Color("#5c6878")
		sky_hor = Color("#b8a898")
	elif mood == "grand":
		sun = Vector3(-0.42, 0.8, 0.45).normalized()
		sun_c = Color(1.0, 0.95, 0.84) * 1.1
		sky_top = Color("#6f94c0")
		sky_hor = Color("#e4e2d8")
	# palette in linear light
	var lin: Array[Color] = []
	var glow: Array[bool] = []
	lin.resize(256)
	glow.resize(256)
	for i in range(1, 256):
		lin[i] = pal.color_of(i).srgb_to_linear()
		glow[i] = i < pal._entries.size() and bool(pal._entries[i][2])
	# top map
	var top := PackedInt32Array()
	top.resize(sx * szz)
	for z in szz:
		for x in sx:
			top[x + sx * z] = vol.get_column_top(x, z)
	# pass 1: surface voxels and the shadow map
	var la := sun.cross(Vector3.UP if absf(sun.y) < 0.95 else Vector3.RIGHT).normalized()
	var lb := sun.cross(la)
	var smin := Vector2(INF, INF)
	var smax := Vector2(-INF, -INF)
	for c: Vector3 in [Vector3(0, 0, 0), Vector3(sx, 0, 0), Vector3(0, sy, 0), Vector3(0, 0, szz), Vector3(sx, sy, 0), Vector3(sx, 0, szz), Vector3(0, sy, szz), Vector3(sx, sy, szz)]:
		var uv := Vector2(c.dot(la), c.dot(lb))
		smin = Vector2(minf(smin.x, uv.x), minf(smin.y, uv.y))
		smax = Vector2(maxf(smax.x, uv.x), maxf(smax.y, uv.y))
	var smw := int(smax.x - smin.x) + 3
	var smh := int(smax.y - smin.y) + 3
	var smap := PackedFloat32Array()
	smap.resize(smw * smh)
	smap.fill(-INF)
	var surf := PackedInt32Array()
	var plane := sx * szz
	for y in sy:
		for z in szz:
			var base := sx * (z + szz * y)
			for x in sx:
				var id := data[base + x]
				if id == 0:
					continue
				var m := 0
				if x + 1 >= sx or data[base + x + 1] == 0:
					m |= 1
				if x == 0 or data[base + x - 1] == 0:
					m |= 2
				if y + 1 >= sy or data[base + x + plane] == 0:
					m |= 4
				if y > 0 and data[base + x - plane] == 0:
					m |= 8
				if z + 1 >= szz or data[base + x + sx] == 0:
					m |= 16
				if z == 0 or data[base + x - sx] == 0:
					m |= 32
				if m == 0:
					continue
				if y < G:
					if x + 1 >= sx:
						m &= ~1
					if x == 0:
						m &= ~2
					if z + 1 >= szz:
						m &= ~16
					if z == 0:
						m &= ~32
					if m == 0:
						continue
				surf.append(x + sx * (z + szz * y))
				surf.append(m)
				var c := Vector3(x + 0.5, y + 0.5, z + 0.5)
				var su := int(c.dot(la) - smin.x)
				var sv := int(c.dot(lb) - smin.y)
				var d := c.dot(sun)
				for o: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
					var k := (su + o.x) + smw * (sv + o.y)
					if d > smap[k]:
						smap[k] = d
	var shadow := func(q: Vector3) -> float:
		var su := int(q.dot(la) - smin.x)
		var sv := int(q.dot(lb) - smin.y)
		if su < 0 or sv < 0 or su >= smw or sv >= smh:
			return 1.0
		return 0.0 if smap[su + smw * sv] > q.dot(sun) + 1.6 else 1.0
	# background: sky and the ground plane round the volume
	var col := PackedColorArray()
	col.resize(w * h)
	var zb := PackedFloat32Array()
	zb.resize(w * h)
	zb.fill(INF)
	var gname := &"grass"
	var rim := vol.get_voxel(1, G - 1, 1)
	for g: StringName in pal.groups:
		if rim in (pal.groups[g] as Array):
			gname = g
	var gmean := Color(0, 0, 0)
	var gn := 0
	for k in range(0, sx, 3):
		for zz: int in [0, szz - 1]:
			var gid := vol.get_voxel(k, G - 1, zz)
			if gid > 0:
				gmean += lin[gid]
				gn += 1
	gmean = gmean / float(maxi(gn, 1))
	for py in h:
		for px in w:
			var dir := (f * focal + r * (px + 0.5 - w * 0.5) - u * (py + 0.5 - h * 0.5)).normalized()
			if dir.y < -0.0005:
				var t := (G - cpos.y) / dir.y
				var hp := cpos + dir * t
				if hp.x >= 0.0 and hp.z >= 0.0 and hp.x < sx and hp.z < szz:
					col[px + w * py] = gmean
					continue
				var gc: Color = lin[pal.ppick(gname, int(floor(hp.x)), G - 1, int(floor(hp.z)))]
				var sh: float = shadow.call(Vector3(hp.x, G + 0.3, hp.z))
				var lit := gc * (sun_c * maxf(sun.y, 0.0) * sh + amb_c)
				var fog := clampf((t - 400.0) / 2600.0, 0.0, 0.85)
				col[px + w * py] = lit.lerp(sky_hor.srgb_to_linear(), fog)
				zb[px + w * py] = t * f.dot(dir) + 1.5
			else:
				var k := clampf(dir.y * 2.2, 0.0, 1.0)
				col[px + w * py] = sky_hor.srgb_to_linear().lerp(sky_top.srgb_to_linear(), pow(k, 0.7))
	# pass 2: shade and splat the faces that look at the camera
	var normals := [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, -1, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]
	var corner_offs := [
		[Vector3(1, 0, 0), Vector3(1, 1, 0), Vector3(1, 1, 1), Vector3(1, 0, 1)],
		[Vector3(0, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 1), Vector3(0, 1, 0)],
		[Vector3(0, 1, 0), Vector3(0, 1, 1), Vector3(1, 1, 1), Vector3(1, 1, 0)],
		[Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(1, 0, 1), Vector3(0, 0, 1)],
		[Vector3(0, 0, 1), Vector3(1, 0, 1), Vector3(1, 1, 1), Vector3(0, 1, 1)],
		[Vector3(0, 0, 0), Vector3(0, 1, 0), Vector3(1, 1, 0), Vector3(1, 0, 0)],
	]
	var tang := [[Vector3i(0, 1, 0), Vector3i(0, 0, 1)], [Vector3i(0, 1, 0), Vector3i(0, 0, 1)], [Vector3i(1, 0, 0), Vector3i(0, 0, 1)],
		[Vector3i(1, 0, 0), Vector3i(0, 0, 1)], [Vector3i(1, 0, 0), Vector3i(0, 1, 0)], [Vector3i(1, 0, 0), Vector3i(0, 1, 0)]]
	var solid := func(x: int, y: int, z: int) -> bool:
		if y < 0:
			return true
		if y >= sy:
			return false
		if x < 0 or z < 0 or x >= sx or z >= szz:
			return y < G
		return data[x + sx * (z + szz * y)] != 0
	var sxs := PackedFloat32Array([0, 0, 0, 0])
	var sys := PackedFloat32Array([0, 0, 0, 0])
	var dirs8 := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]
	for si in range(0, surf.size(), 2):
		var idx := surf[si]
		var m := surf[si + 1]
		var x := idx % sx
		var z := (idx / sx) % szz
		var y := idx / (sx * szz)
		var id := data[idx]
		for fi in 6:
			if (m & (1 << fi)) == 0:
				continue
			var n: Vector3 = normals[fi]
			var vb := Vector3(x, y, z)
			var fc := vb + Vector3(0.5, 0.5, 0.5) + n * 0.5
			if (cpos - fc).dot(n) <= 0.0:
				continue
			# project the four corners
			var minx := INF
			var maxx := -INF
			var miny := INF
			var maxy := -INF
			var behind := false
			for k in 4:
				var p: Vector3 = vb + (corner_offs[fi][k] as Vector3) - cpos
				var zc := p.dot(f)
				if zc < 1.0:
					behind = true
					break
				sxs[k] = w * 0.5 + focal * p.dot(r) / zc
				sys[k] = h * 0.5 - focal * p.dot(u) / zc
				minx = minf(minx, sxs[k])
				maxx = maxf(maxx, sxs[k])
				miny = minf(miny, sys[k])
				maxy = maxf(maxy, sys[k])
			if behind or maxx < 0 or maxy < 0 or minx >= w or miny >= h:
				continue
			var depth := (fc - cpos).dot(f)
			var x0 := maxi(int(floor(minx)), 0)
			var x1 := mini(int(ceil(maxx)), w - 1)
			var y0 := maxi(int(floor(miny)), 0)
			var y1 := mini(int(ceil(maxy)), h - 1)
			# visible at all? (any pixel of the box nearer than the buffer)
			var any := false
			for py in range(y0, y1 + 1):
				for px in range(x0, x1 + 1):
					if depth < zb[px + w * py]:
						any = true
						break
				if any:
					break
			if not any:
				continue
			# shade
			var c: Color = lin[id]
			var out: Color
			if glow[id]:
				out = c * 1.6
			else:
				var ni := Vector3i(n)
				var o := Vector3i(x, y, z) + ni
				var t1: Vector3i = tang[fi][0]
				var t2: Vector3i = tang[fi][1]
				var occ := 0
				for a in [-1, 0, 1]:
					for bb in [-1, 0, 1]:
						if (a != 0 or bb != 0) and solid.call(o.x + t1.x * a + t2.x * bb, o.y + t1.y * a + t2.y * bb, o.z + t1.z * a + t2.z * bb):
							occ += 1
				var ao := 1.0 - occ * 0.075
				var sky := 0.0
				var tops := func(xx: int, zz: int) -> int:
					if xx < 0 or zz < 0 or xx >= sx or zz >= szz:
						return G - 1
					return top[xx + sx * zz]
				if o.y > tops.call(o.x, o.z):
					sky += 2.0
				for d8: Vector2i in dirs8:
					var ok := true
					for kk: int in [5, 14, 30]:
						if o.y + kk * 0.8 <= tops.call(o.x + d8.x * kk, o.z + d8.y * kk):
							ok = false
							break
					if ok:
						sky += 0.75
				sky = clampf(sky / 8.0, 0.0, 1.0)
				var ndl := maxf(n.dot(sun), 0.0)
				var sh: float = shadow.call(fc + n * 0.1) if ndl > 0.0 else 0.0
				var amb := amb_c * (0.18 + 0.82 * sky) * ao * (1.0 if n.y >= 0 else 0.6)
				out = c * (sun_c * ndl * sh * (0.7 + 0.3 * ao) + amb)
				if n.y > 0.5:
					out = out * 1.04
				elif absf(n.x) > 0.5:
					out = out * 0.96
			var fog := clampf((depth - 400.0) / 2600.0, 0.0, 0.85)
			out = out.lerp(sky_hor.srgb_to_linear(), fog)
			# fill the quad: two triangles' edge tests with a small epsilon
			for py in range(y0, y1 + 1):
				var cy := py + 0.5
				for px in range(x0, x1 + 1):
					var pi := px + w * py
					if depth >= zb[pi]:
						continue
					var cxp := px + 0.5
					var inside := true
					var sgn := 0.0
					for k in 4:
						var k2 := (k + 1) % 4
						var e := (sxs[k2] - sxs[k]) * (cy - sys[k]) - (sys[k2] - sys[k]) * (cxp - sxs[k])
						if absf(e) < 0.6 * maxf(absf(sxs[k2] - sxs[k]), absf(sys[k2] - sys[k])):
							continue
						if sgn == 0.0:
							sgn = signf(e)
						elif signf(e) != sgn:
							inside = false
							break
					if inside:
						zb[pi] = depth
						col[pi] = out
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	for py in h:
		for px in w:
			var c: Color = col[px + w * py]
			img.set_pixel(px, py, Color(c.r, c.g, c.b).linear_to_srgb())
	img.resize(IW, IH, Image.INTERPOLATE_CUBIC)
	return img
