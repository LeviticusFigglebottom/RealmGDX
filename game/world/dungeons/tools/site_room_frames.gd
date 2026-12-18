extends SceneTree
## Headless frames of site dungeon rooms: a CPU raycaster over the built VoxelVolume (palette colours, a lamp at the
## eye plus a soft key light, glow ids self-lit, torch and brazier anchors as point lights, distance fog), 480x270,
## for each kind four rooms (the entrance, a typical room, a set piece or hall, the boss room) of one fixed plan,
## written to docs/slice/site-dungeons/frames/<kind>_<n>.png with a cameras.json of every eye (CAMERAS.md).
## godot --headless --path game --script res://world/dungeons/tools/site_room_frames.gd -- [--kinds a,b]
##     [--seed 4242] [--tier 4] [--w 480] [--h 270] [--biome mixed_forest] [--out DIR]

const OUT_REL := "../docs/slice/site-dungeons/frames"
var W := 480
var H := 270
var SEED := 4242
var TIER := 4
var KINDS: Array = []
var BIOME := "mixed_forest"
var OUT := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size() - 1:
		match args[i]:
			"--kinds": KINDS = Array(args[i + 1].split(","))
			"--seed": SEED = int(args[i + 1])
			"--tier": TIER = int(args[i + 1])
			"--w": W = int(args[i + 1])
			"--h": H = int(args[i + 1])
			"--biome": BIOME = String(args[i + 1])
			"--out": OUT = String(args[i + 1])
	call_deferred("_run")


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	var TH := SiteDungeonPlanner.theme_kinds()
	var knobs := DungeonRoster.resolve_knobs({"dungeon.depth": [1, 6]})
	var kinds: Array = (TH.kinds as Dictionary).keys() if KINDS.is_empty() else KINDS
	kinds.sort()
	var out_dir := OUT if OUT != "" else ProjectSettings.globalize_path("res://").path_join(OUT_REL).simplify_path()
	DirAccess.make_dir_recursive_absolute(out_dir)
	var cams := {}
	for kind: String in kinds:
		var p := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "frames", seed = SEED, kind = kind, tier = TIER, biome = BIOME}), knobs)
		var shots := pick_rooms(p)
		var built_cache := {}
		var list: Array = []
		for i in shots.size():
			var sh: Dictionary = shots[i]
			var li := int(sh.level)
			if not built_cache.has(li):
				built_cache.clear()
				built_cache[li] = SiteDungeonBuilder.build_level(p, li)
			var b: Dictionary = built_cache[li]
			var cam := camera_for(b, String(sh.room))
			var img := render(b, cam.eye, cam.look)
			var path := out_dir.path_join("%s_%d.png" % [kind, i + 1])
			img.save_png(path)
			var eye: Vector3 = cam.eye
			var look: Vector3 = cam.look
			list.append({n = i + 1, what = String(sh.what), level = li, room = String(sh.room), style = String(b.style),
				purpose = String(((b.rooms as Dictionary)[sh.room] as Dictionary).get("purpose", "")),
				eye_vox = [snappedf(eye.x, 0.1), snappedf(eye.y, 0.1), snappedf(eye.z, 0.1)],
				look_vox = [snappedf(look.x, 0.1), snappedf(look.y, 0.1), snappedf(look.z, 0.1)],
				eye_m = [snappedf(eye.x / 16.0, 0.01), snappedf(eye.y / 16.0, 0.01), snappedf(eye.z / 16.0, 0.01)],
				look_m = [snappedf(look.x / 16.0, 0.01), snappedf(look.y / 16.0, 0.01), snappedf(look.z / 16.0, 0.01)]})
			print("%s %d L%d %s -> %s" % [kind, i + 1, li, sh.room, path])
		cams[kind] = {seed = SEED, tier = TIER, levels = (p.levels as Array).size(), shots = list}
	var f := FileAccess.open(out_dir.path_join("cameras.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(cams, "  ", true))
	f.close()
	print("frames done in %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	quit(0)


## Four rooms of a plan: the entrance (level 0), a typical room, a set piece or hall, the boss room (last level).
static func pick_rooms(p: Dictionary) -> Array:
	var levels: Array = p.levels
	var L0: Dictionary = levels[0]
	var out: Array = [{what = "entrance", level = 0, room = String(L0.entry)}]
	var typical := {}
	var grand := {}
	for li in levels.size():
		var L: Dictionary = levels[li]
		var ids: Array = (L.rooms as Dictionary).keys()
		ids.sort()
		for id: String in ids:
			var r: Dictionary = L.rooms[id]
			if typical.is_empty() and String(r.role) in ["room", "junction", "key", "reward", "side"] and id != String(L.entry) and li <= 2:
				typical = {what = "room", level = li, room = id}
			if grand.is_empty() and ("set_piece" in (r.tags as Array) or String(r.role) == "set_piece"):
				grand = {what = "set_piece", level = li, room = id}
	if grand.is_empty():
		for li in levels.size():
			var L: Dictionary = levels[li]
			for id: String in (L.rooms as Dictionary).keys():
				if grand.is_empty() and String((L.rooms[id] as Dictionary).role) == "hall":
					grand = {what = "hall", level = li, room = id}
	if typical.is_empty():
		var ids0: Array = (L0.rooms as Dictionary).keys()
		ids0.sort()
		typical = {what = "room", level = 0, room = String(ids0[mini(1, ids0.size() - 1)])}
	if grand.is_empty():
		var ids1: Array = (L0.rooms as Dictionary).keys()
		ids1.sort()
		grand = {what = "room", level = 0, room = String(ids1[ids1.size() - 1])}
	out.append(typical)
	out.append(grand)
	var boss: Dictionary = p.mission.get("boss", {})
	out.append({what = "boss", level = int(boss.get("level", levels.size() - 1)), room = String(boss.get("room", ""))})
	return out


## An eye inside the room, toward one of its doors, looking across the room past its centre.
static func camera_for(b: Dictionary, rid: String) -> Dictionary:
	var r: Dictionary = b.rooms[rid]
	var vol: VoxelVolume = b.volume
	var c: Vector3i = r.centre
	var fy := int(r.floor_y)
	var lo: Vector3i = r.lo
	var hi: Vector3i = r.hi
	var exits: Array = r.get("exits", [])
	var dir := Vector2(1, 0.35)
	if not exits.is_empty():
		var e: Vector3i = exits[0]
		dir = Vector2(e.x - c.x, e.z - c.z)
	if dir.length() < 1.0:
		dir = Vector2(1, 0.35)
	dir = dir.normalized()
	var half := minf(float(hi.x - lo.x), float(hi.z - lo.z)) * 0.5
	var eye := Vector3(c.x, fy + 26, c.z)
	for k in range(int(half * 0.8), 0, -2):
		var q := Vector3(c.x + dir.x * k, fy + 26, c.z + dir.y * k)
		if _clear(vol, q, 3):
			eye = q
			break
	var look := Vector3(c.x - dir.x * half * 0.6, fy + 12, c.z - dir.y * half * 0.6)
	return {eye = eye, look = look}


static func _clear(vol: VoxelVolume, q: Vector3, r: int) -> bool:
	for dz in range(-r, r + 1):
		for dx in range(-r, r + 1):
			for dy in range(-r, r + 1):
				if vol.get_voxel(int(q.x) + dx, int(q.y) + dy, int(q.z) + dz) != 0:
					return false
	return true


## Renders the view from `eye` toward `look` (voxel coordinates).
func render(b: Dictionary, eye: Vector3, look: Vector3) -> Image:
	var vol: VoxelVolume = b.volume
	var pal: VoxelPalette = b.pal
	var R := Raycaster.new(vol, pal, b.anchors)
	var fwd := (look - eye).normalized()
	var right := fwd.cross(Vector3.UP).normalized()
	var up := right.cross(fwd).normalized()
	var fov := deg_to_rad(72.0)
	var th := tan(fov * 0.5)
	var aspect := float(W) / float(H)
	var rows: Array = []
	rows.resize(H)
	var grp := WorkerThreadPool.add_group_task(func(y: int) -> void:
		var row := PackedByteArray()
		row.resize(W * 3)
		var v := (1.0 - 2.0 * (float(y) + 0.5) / float(H)) * th
		for x in W:
			var u := (2.0 * (float(x) + 0.5) / float(W) - 1.0) * th * aspect
			var d := (fwd + right * u + up * v).normalized()
			var col := R.trace(eye, d)
			row[x * 3] = clampi(int(col.r * 255.0), 0, 255)
			row[x * 3 + 1] = clampi(int(col.g * 255.0), 0, 255)
			row[x * 3 + 2] = clampi(int(col.b * 255.0), 0, 255)
		rows[y] = row, H, -1, true, "site frames")
	WorkerThreadPool.wait_for_group_task_completion(grp)
	var data := PackedByteArray()
	for y in H:
		data.append_array(rows[y])
	return Image.create_from_data(W, H, false, Image.FORMAT_RGB8, data)


class Raycaster extends RefCounted:
	var data: PackedByteArray
	var sx := 0
	var sy := 0
	var sz := 0
	var cols: Array = []           # sRGB colour per id
	var glow := PackedByteArray()
	var water := {}
	var lights: Array = []         # [Vector3 pos, Color]
	const FOG := Color(0.035, 0.03, 0.028)
	const MAX_T := 260.0

	func _init(vol: VoxelVolume, pal: VoxelPalette, anchors: Dictionary) -> void:
		data = vol.get_data()
		var s := vol.get_size()
		sx = s.x
		sy = s.y
		sz = s.z
		var e: Array = pal.get("_entries")
		cols.resize(256)
		glow.resize(256)
		glow.fill(0)
		for i in 256:
			cols[i] = Color(0, 0, 0)
		for i in range(1, mini(256, e.size())):
			cols[i] = pal.color_of(i)
			glow[i] = 1 if bool(e[i][2]) else 0
		for w: Variant in anchors.get("water", []):
			var v: Vector3i = w
			water[v.x + sx * (v.z + sz * v.y)] = true
		for k: String in ["torches", "braziers", "hearth", "candles", "lamps", "fungus", "lava"]:
			for a: Variant in anchors.get(k, []):
				if a is Vector3:
					var c := Color(1.0, 0.62, 0.3) if k != "fungus" else Color(0.3, 0.9, 0.85)
					if k == "lava":
						c = Color(1.0, 0.35, 0.1)
					lights.append([a as Vector3, c, 2.6 if k in ["braziers", "hearth", "lava"] else 1.6])
		for a: Variant in anchors.get("sky", []):
			if a is Vector3:
				lights.append([(a as Vector3) + Vector3(0, 40, 0), Color(0.75, 0.8, 0.9), 4.0])

	## Amanatides-Woo through the voxel grid; shades the first hit.
	func trace(o: Vector3, d: Vector3) -> Color:
		var x := int(floor(o.x))
		var y := int(floor(o.y))
		var z := int(floor(o.z))
		var stx := 1 if d.x > 0 else -1
		var sty := 1 if d.y > 0 else -1
		var stz := 1 if d.z > 0 else -1
		var tdx := absf(1.0 / d.x) if d.x != 0.0 else 1e30
		var tdy := absf(1.0 / d.y) if d.y != 0.0 else 1e30
		var tdz := absf(1.0 / d.z) if d.z != 0.0 else 1e30
		var tmx := ((x + 1 - o.x) if d.x > 0 else (o.x - x)) * tdx
		var tmy := ((y + 1 - o.y) if d.y > 0 else (o.y - y)) * tdy
		var tmz := ((z + 1 - o.z) if d.z > 0 else (o.z - z)) * tdz
		var t := 0.0
		var face := 0
		var layer := sx * sz
		var wet := false
		while t < MAX_T:
			if tmx < tmy and tmx < tmz:
				x += stx
				t = tmx
				tmx += tdx
				face = 0
			elif tmy < tmz:
				y += sty
				t = tmy
				tmy += tdy
				face = 1
			else:
				z += stz
				t = tmz
				tmz += tdz
				face = 2
			if x < 0 or y < 0 or z < 0 or x >= sx or y >= sy or z >= sz:
				return FOG.lerp(Color(0.5, 0.55, 0.62), 0.4) if y >= sy else FOG
			var idx := x + sx * (z + sz * y)
			var v := data[idx]
			if v == 0:
				if not wet and water.has(idx) and not water.has(idx + layer):
					wet = true
				continue
			var n := Vector3.ZERO
			match face:
				0: n = Vector3(-stx, 0, 0)
				1: n = Vector3(0, -sty, 0)
				_: n = Vector3(0, 0, -stz)
			var base: Color = cols[v]
			var p := o + d * t
			var lit := Color(0.16, 0.15, 0.15)
			if glow[v] == 1:
				lit = Color(1.6, 1.6, 1.6)
			else:
				# a lamp at the eye (the player's light) and a soft key from above, then the anchor lights
				var lamp := maxf(0.0, n.dot(-d)) * 1.25 / (1.0 + t * t * 0.00012)
				var key := maxf(0.0, n.dot(Vector3(0.35, 0.85, 0.4).normalized())) * 0.22
				lit += Color(lamp, lamp * 0.95, lamp * 0.88) + Color(key, key, key * 1.05)
				for L: Array in lights:
					var lp: Vector3 = L[0]
					var dv := lp - p
					var dist2 := dv.length_squared()
					if dist2 > 6400.0:
						continue
					var nd := maxf(0.0, n.dot(dv.normalized()))
					var att := float(L[2]) * 160.0 / (dist2 + 160.0)
					var lc: Color = L[1]
					lit += lc * (nd * att)
			var col := Color(base.r * lit.r, base.g * lit.g, base.b * lit.b)
			if wet:
				col = col.lerp(Color(0.12, 0.28, 0.3), 0.55)
			var fog := clampf(1.0 - exp(-t * 0.008), 0.0, 1.0)
			return col.lerp(FOG, fog)
		return FOG
