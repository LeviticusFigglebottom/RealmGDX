extends SceneTree
## Lane creatures (docs/prod/creatures/README.md): the animals as data.
##   BUILD   every species and outfit builds: one surface, every bone and clip found, at most 16 clips, 3000 triangles
##   MIRROR  left and right are the same size and shape: each mirrored part is its twin's reflection, vertex for vertex
##   TACK    nothing of the body stands proud of what is worn over it (every wrap lies outside the loft it covers)
##   PLANT   a foot on the ground stays where it is: the slide of every planted sole, in the world, at the gait's speed
##   FLOOR   in no clip does the trunk, the head or the tail of an animal go into the ground it stands, sits or lies on
##   BEAT    the horse's hooves land on HorseBody.BEATS, so what is heard is what is seen
##   REACH   no leg is asked to go further than it can (the foot joint gets to where the clip puts it)
##   CROWD   the herd's sampled poses are the rig's poses; a model built twice is the same
##   BAKED   what is baked for the game matches its data (tools/creatures/bake_creatures.gd)
##   NAMES   no part of an outfit has the name of a part of the animal that wears it (they would be merged into one: the pack
##           mule's pannier lids hung from her eyelids); one that means to change a part says "over": true
##   PACK    a species and an outfit from another folder load and build like the game's own
##   SEAM    a horse on a skeleton is one skin: no crack where a smooth part goes from bone to bone
##   ORPHANS none
## Run: godot --headless --path game --script res://creatures/tests/test_creatures.gd

const S := 1.0 / 16.0
const OFF_GROUND := [&"swim", &"dive", &"climb", &"cling", &"takeoff", &"swing", &"hang", &"float"]      # in the water, on a trunk, under a branch
const FLOOR_M := 0.035            # what may press into the turf: a belly, a rooting snout, a grazing muzzle

var _passed := 0
var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(gate: String, label: String, cond: bool, detail := "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s :: %s%s" % [gate, label, (" - " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s :: %s%s" % [gate, label, (" - " + detail) if detail != "" else ""])


func _run() -> void:
	print("== creatures ==")
	for id in CreatureSpec.species_ids():
		_species(id)
	_beat()
	_crowd()
	_baked()
	_names()
	_pack()
	_seams()
	var rig := CreatureRig.new()
	rig.setup("horse", [], "bramble")
	root.add_child(rig)
	for way: Array in [[1.1, 0.0], [-0.8, 0.0], [0.0, 0.7], [-0.8, 0.4]]:
		var slip := _slips(rig, float(way[0]), float(way[1]))
		_ok("BACK", "a horse at %.1f m/s, turning %.1f: its planted feet stay where they are" % way, slip < 0.2, "a foot on the ground goes %.2f m/s over it" % slip)
	var wrong := _slips(rig, 0.8, 0.0, -0.8)              # planted: feet that walk on while the horse goes back
	_ok("BACK", "feet stepping the wrong way are seen", wrong > 1.0, "%.2f m/s" % wrong)
	await process_frame
	rig.queue_free()
	await process_frame
	await process_frame
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_ok("ORPHANS", "no orphan nodes", orphans == 0, "orphans=%d" % orphans)
	print("SUMMARY %d/%d" % [_passed, _passed + _failed])
	quit(_failed)


## The horse as her skeleton draws her: what is one point at rest stays one point in every clip.
func _seams() -> void:
	for outfits: Array in [[], ["riding_tack"]]:
		var rig := CreatureRig.new()
		rig.setup("horse", outfits, "bramble")
		var made := CreatureModel.skin_arrays(rig.model.arrays, rig._rest)
		_ok("SEAM", "horse %s: her skin has no crack in any clip" % [outfits], rig.model.bends() and _crack(rig, made) < 0.002, "widest %.1f mm" % (_crack(rig, made) * 1000.0))
		var one := made.duplicate()                       # planted: every point on one bone only, as it once was
		var w := (made[Mesh.ARRAY_WEIGHTS] as PackedFloat32Array).duplicate()
		for i in w.size():
			w[i] = float(i % 4 == 0)
		one[Mesh.ARRAY_WEIGHTS] = w
		_ok("SEAM", "horse %s: skin on one bone is seen to crack" % [outfits], _crack(rig, one) > 0.01, "%.1f mm" % (_crack(rig, one) * 1000.0))
		rig.free()


static func _crack(rig: CreatureRig, a: Array) -> float:
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var bi: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var bw: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var cu: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
	var ends := {}                        # [bone, place]: where a smooth stretch has wholly come to that bone, and what goes on from there
	for i in vs.size():
		if fposmod(cu[i * 4 + 3] + 0.0005, 1.0) > 0.95:
			var at := [int(cu[i * 4 + 3] + 0.0005), Vector3i((vs[i] * 2000.0).round())]
			if not ends.has(at):
				ends[at] = PackedInt32Array()
			ends[at].append(i)
	var met := 0
	for i in vs.size():
		var at := [bi[i * 4], Vector3i((vs[i] * 2000.0).round())]
		if ends.has(at):
			ends[at].append(i)
			met += 1
	if met < 20:
		return INF                          # nothing was looked at
	var worst := 0.0
	for c in rig.motion.clip_list:
		for t in 8:
			rig.motion.begin()
			rig.motion.add(c, t / 8.0)
			rig.motion.solve()
			for at: Array in ends:
				var first := Vector3.INF
				for i: int in ends[at]:
					var p := rig._for_skin(bi[i * 4], rig.motion.xf[bi[i * 4]]) * vs[i] * bw[i * 4] + rig._for_skin(bi[i * 4 + 1], rig.motion.xf[bi[i * 4 + 1]]) * vs[i] * bw[i * 4 + 1]
					if first == Vector3.INF:
						first = p
					worst = maxf(worst, p.distance_to(first))
	return worst


## How fast (m/s) the planted feet of a walking rig go over the ground at worst, on the mean of the steps.
static func _slips(rig: CreatureRig, speed: float, turn: float, goes := INF) -> float:
	rig.speed = speed
	rig.turn_rate = turn
	rig.play("walk", 0.0, 0.3, true)
	var dt := 1.0 / 60.0
	var sum := 0.0
	var n := 0
	var c: CreatureMotion.Clip = rig.motion.clips["walk"]
	rig.advance(dt)
	for i in 180:
		var was: Array[Vector3] = []
		var down: Array[bool] = []
		for li in rig.motion.legs.size():
			was.append(rig.motion.sole_at(li))
			down.append(fposmod(rig.clip_phase() - c.contact[li], 1.0) > c.duty * 0.1 and fposmod(rig.clip_phase() - c.contact[li], 1.0) < c.duty * 0.8)
		rig.advance(dt)
		for li in was.size():
			var on := fposmod(rig.clip_phase() - c.contact[li], 1.0)
			if down[li] and on > c.duty * 0.1 and on < c.duty * 0.8:
				var now := rig.motion.sole_at(li).rotated(Vector3.UP, turn * dt) + Vector3(0.0, 0.0, (speed if goes == INF else goes) * dt)
				sum += Vector2(now.x - was[li].x, now.z - was[li].z).length() / dt
				n += 1
	return sum / maxf(1.0, n)


func _outfits_of(id: String) -> Array:
	return CreatureSpec.load_species(id).get("outfits", []) as Array


func _species(id: String) -> void:
	for outfits: Array in [[]] + _outfits_of(id).map(func(o: Variant) -> Array: return [o]):
		var spec := CreatureLibrary.spec_of(id, outfits)
		var cm := CreatureMesh.new(spec)
		var tris := (cm.arrays(CreatureLibrary.KINDS)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		var mo := CreatureMotion.new(spec)
		var key := CreatureLibrary.key_of(id, outfits)
		# A monster's mesh carries every look's own pieces (a band's hoods, helms and weapons), one draw for them all.
		var monster := spec.has("stature")
		_ok("BUILD", "%s builds" % key, tris > 60 and tris < ((24000 if bool(spec.get("grand", false)) else (14000 if cm.is_fine() else 4200)) if monster else 3000) and cm.size <= ((896 if bool(spec.get("grand", false)) else 448) if monster else 384) and mo.clip_list.size() <= CreatureLibrary.MAX_CLIPS and not mo.clip_list.is_empty(),
			"%d triangles, %d bones, atlas %d, %d clips, %.2f m high" % [tris, cm.bones.size(), cm.size, mo.clip_list.size(), cm.bounds().end.y])
		_mirror(key, cm, spec)
		_tack(key, cm, spec)
	var sp := CreatureLibrary.spec_of(id)
	var m := CreatureMotion.new(sp)
	_plant(id, m)
	_floor(id, sp, m)


func _mirror(key: String, cm: CreatureMesh, spec: Dictionary) -> void:
	var by := {}
	for st in cm.strips:
		if not by.has(st["part"]):
			by[st["part"]] = []
		(by[st["part"]] as Array).append(st)
	var worst := 0.0
	var pairs := 0
	for part: Dictionary in (spec.get("parts", []) as Array):
		if not bool(part.get("mirror", false)):
			continue
		var l := String(part["name"])
		var r := CreatureSpec.other(l) if CreatureSpec.other(l) != l else l + "_r"
		if not by.has(l):
			continue
		pairs += 1
		for i in (by[l] as Array).size():
			var a: Dictionary = by[l][i]
			var b: Dictionary = by[r][i]
			for k: String in ["a", "b"]:
				for j in (a[k] as PackedVector3Array).size():
					var p: Vector3 = a[k][j]
					worst = maxf(worst, p.distance_to((b[k][j] as Vector3) * Vector3(-1, 1, 1)))
	var off := 0.0
	for b in cm.bones:
		var n := String(b["name"])
		if CreatureSpec.other(n) != n and cm.bone_index.has(CreatureSpec.other(n)):      # a hand that opens may have no fellow
			off = maxf(off, (b["at"] as Vector3).distance_to((cm.bones[int(cm.bone_index[CreatureSpec.other(n)])]["at"] as Vector3) * Vector3(-1, 1, 1)))
	# The middle of the body is as wide to the left as to the right.
	var lop := 0.0
	for st in cm.strips:
		if bool((_part_named(spec, String(st["part"]))).get("lopsided", false)) or String(st["part"]).ends_with("_l") or String(st["part"]).ends_with("_r"):
			continue
		var mn := INF
		var mx := -INF
		for s2 in cm.strips:
			if s2["part"] == st["part"]:
				for v: Vector3 in (s2["a"] as PackedVector3Array):
					mn = minf(mn, v.x)
					mx = maxf(mx, v.x)
				for v: Vector3 in (s2["b"] as PackedVector3Array):
					mn = minf(mn, v.x)
					mx = maxf(mx, v.x)
		lop = maxf(lop, absf(mn + mx))
	_ok("MIRROR", "%s: left and right are one shape reflected" % key, worst < 1e-3 and off < 1e-4 and lop < 1e-3, "%d pairs, worst vertex %.5f, joint %.5f, middle parts off centre %.4f voxels" % [pairs, worst, off, lop])


func _part_named(spec: Dictionary, n: String) -> Dictionary:
	for p: Dictionary in (spec.get("parts", []) as Array):
		if String(p["name"]) == n:
			return p
	return {}


func _tack(key: String, cm: CreatureMesh, spec: Dictionary) -> void:
	var worst := INF
	var n := 0
	for part: Dictionary in (spec.get("parts", []) as Array):
		if not part.has("wrap"):
			continue
		n += 1
		var rings: Array = cm.part_rings[String(part["wrap"])]
		for st in cm.strips:
			if String(st["part"]) != String(part["name"]):
				continue
			for k: String in ["a", "b"]:
				for j in (st[k] as PackedVector3Array).size():
					var p: Vector3 = st[k][j]
					var c: Vector3 = (st["inner"] as PackedVector3Array)[j]
					# How far the point lies outside the body's own section there.
					var s := lerpf(float((part["s"] as Array)[0]), float((part["s"] as Array)[1]), 0.0)
					var best := INF
					for q in 24:
						s = lerpf(float((part["s"] as Array)[0]), float((part["s"] as Array)[1]), q / 23.0)
						var r := CreatureMesh._ring_at(rings, s)
						if (r["c"] as Vector3).distance_to(c) < 0.3:
							best = minf(best, _outside(p, r["p"], c))
					if best < INF:
						worst = minf(worst, best)
	if n > 0:
		_ok("TACK", "%s: every wrap lies outside the body under it" % key, worst > 0.02, "%d wraps, least clearance %.3f voxels" % [n, worst])


## How far outside the closed section `ring` a point is (negative inside), measured from the section's middle.
static func _outside(p: Vector3, ring: PackedVector3Array, c: Vector3) -> float:
	var out := -INF
	for i in ring.size():
		var a := ring[i]
		var b := ring[(i + 1) % ring.size()]
		if a.distance_to(b) < 0.01:
			continue
		var axis := (ring[0] - c).cross(ring[2] - c).normalized()
		var n := (b - a).cross(axis).normalized()
		if n.dot((a + b) * 0.5 - c) < 0.0:
			n = -n
		out = maxf(out, (p - a).dot(n))
	return out


func _plant(id: String, m: CreatureMotion) -> void:
	for c in m.clip_list:
		if c.duty <= 0.0 or c.stride <= 0.0:
			continue
		var worst := 0.0
		var sunk := 0.0
		var short := 0.0
		var n := 240
		for li in m.legs.size():
			var lo := INF
			var hi := -INF
			for i in n:
				var ph := float(i) / n
				m.begin()
				m.add(c, ph)
				m.solve()
				var p := m.sole_at(li)
				sunk = maxf(sunk, -p.y)
				var l := m.legs[li]
				var want := (l.rest + m.foot[li]) * S * m.size
				if m.attach > 0.0:                      # a foot that hangs is sent to a place on the body (_solve_leg)
					var px := m.xf[l.parent] if l.parent >= 0 else Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * m.size), Vector3.ZERO)
					want = want.lerp(px.origin + px.basis * (l.hip + (l.rest - m._rest_hip(l)) + m.foot[li]) * S, m.attach)
				short = maxf(short, p.distance_to(want))
				var s := fposmod(ph - c.contact[li], 1.0)
				if s < c.duty * 0.94:
					var along := p.z + s * c.stride        # where the sole is on the ground it walks over
					lo = minf(lo, along)
					hi = maxf(hi, along)
			worst = maxf(worst, hi - lo)
		if not OFF_GROUND.has(c.name):
			_ok("PLANT", "%s %s: a planted foot does not slide" % [id, c.name], worst < 0.02, "slides %.1f mm in a %.2f m stance, sinks %.1f mm" % [worst * 1000.0, c.stride * c.duty, sunk * 1000.0])
		_ok("REACH", "%s %s: every foot gets where it is sent" % [id, c.name], short < 0.03, "short by %.1f mm" % (short * 1000.0))


## How high a point is drawn: smooth skin bends between two bones, as creature_body.gdshaderinc does it with CUSTOM0.
static func _drawn_y(m: CreatureMotion, p: Vector3, bone: int, cu: PackedFloat32Array, v: int) -> float:
	var y := (m.xf[bone] * p).y
	if cu.is_empty():
		return y
	var to := cu[v * 4 + 3]
	var share := fposmod(to + 0.0005, 1.0) / 0.96
	return lerpf(y, (m.xf[int(to + 0.0005)] * (p + Vector3(cu[v * 4], cu[v * 4 + 1], cu[v * 4 + 2]))).y, share) if share > 0.01 else y


## Every vertex but the legs', in every clip done on the ground (a bat's are not), against the ground at 0. Legs are left
## out: a toe rolls under as it leaves the ground, and a beast that lies down has its legs folded beneath it.
func _floor(id: String, spec: Dictionary, m: CreatureMotion) -> void:
	if id == "bat":
		return
	var arr: Array = CreatureMesh.new(spec).arrays({})
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var bi: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var cu: PackedFloat32Array = arr[Mesh.ARRAY_CUSTOM0] if arr[Mesh.ARRAY_CUSTOM0] != null else PackedFloat32Array()
	var deep: Array[String] = []
	var worst := 0.0
	# A monster (it states its `stature`): what its fist holds may touch the ground, a hem may lie on it, a big one presses
	# deeper.
	var monster := spec.has("stature")
	var allow := FLOOR_M * (maxf(1.0, float((spec["stature"] as Dictionary)["height"]) / 1.4) * 1.6 if monster else 1.0)
	var arm := {}
	var sinks := bool(spec.get("sinks", false))
	var burrows := bool(spec.get("burrows", false))
	for st: Dictionary in (spec.get("parts", []) as Array):
		# Held: on a hand and on that one only. What is mirrored is the hand itself: fists, thumbs, claws.
		if String(st.get("bone", "")).begins_with("hand_") and not bool(st.get("mirror", false)):
			arm[String(st["name"])] = true
	var held := _held_vertices(spec, arm) if monster else {}
	# What only some looks wear (each coat cuts it from the others) may be crushed under a body that lies: a hat, a pouch.
	var worn := _held_vertices(spec, _some_wear(spec)) if monster else {}
	var crush := 0.2 * float((spec["stature"] as Dictionary)["height"]) / 1.8 if monster else 0.0
	var aloft := monster and not sinks
	var from := 12 if bool(spec.get("hovers", false)) else 6      # one that flew has till its end to come down
	var hangs := ""
	for c in m.clip_list:
		if burrows and c.name in [&"rest", &"notice"]:         # it lies in the ground and gets up out of it
			continue
		if c.name in ([&"fly", &"glide"] + OFF_GROUND) or (sinks and c.name == "dead") or bool(spec.get("afloat", false)):      # in the air, in the water, on a trunk; `afloat`: y 0 is the water's face
			continue
		var lo := INF
		var at := 0
		var lies := c.name in [&"dead", &"rest"]
		for i in 13:
			var touch := INF                  # the lowest of the shared body at this moment
			m.begin()
			m.add(c, i / 12.0)
			m.solve()
			for v in vs.size():
				if aloft and c.name == "dead" and i >= from and not held.has(v) and not worn.has(v):
					touch = minf(touch, _drawn_y(m, vs[v], bi[v * 4], cu, v))
				if m.leg_bone[bi[v * 4]] == 1 or held.has(v) or (monster and (m.names[bi[v * 4]].begins_with("sway") or m.names[bi[v * 4]].begins_with("thread") or m.names[bi[v * 4]].ends_with("bone"))):
					continue
				var y := _drawn_y(m, vs[v], bi[v * 4], cu, v) + (crush if lies and worn.has(v) else 0.0)
				if y < lo:
					lo = y
					at = bi[v * 4]
			if touch < INF and touch > maxf(0.06, 0.05 * float((spec["stature"] as Dictionary)["height"])) and hangs == "":
				hangs = "%.0f mm up at %.2f of its fall" % [touch * 1000.0, i / 12.0]
		worst = minf(worst, lo)
		if lo < -allow:
			deep.append("%s: %s %.0f mm" % [c.name, m.names[at], -lo * 1000.0])
	_ok("FLOOR", "%s: no part of it is in the ground" % id, deep.is_empty(), "lowest %.1f mm %s" % [worst * 1000.0, deep])
	if aloft:
		_ok("FLOOR", "%s: it falls to the ground, not over it" % id, hangs == "", hangs)


## The pieces not every look has: what a coat cuts out whole.
static func _some_wear(spec: Dictionary) -> Dictionary:
	var out := {}
	for n: String in (spec.get("coats", {}) as Dictionary):
		if n in ["taken", "alone"]:                       # what is left of a lord is no look (LordShow)
			continue
		for q: Dictionary in ((spec["coats"][n] as Dictionary).get("paint", []) as Array):
			if q.get("mode", "") == "cut" and q.size() == 2:
				for p: Dictionary in (spec.get("parts", []) as Array):
					for g: String in (q["parts"] as Array):
						if String(p["name"]).match(g):
							out[String(p["name"])] = true
	return out


func _beat() -> void:
	var m := CreatureMotion.new(CreatureLibrary.spec_of("horse"))
	for g: StringName in HorseBody.BEATS:
		var c: CreatureMotion.Clip = m.clips[String(HorseBody.CLIP_OF[g])]
		var lands := {}
		for v in c.contact:
			lands[snappedf(v, 0.001)] = true
		var want := {}
		for v: float in (HorseBody.BEATS[g] as Array):
			want[snappedf(v, 0.001)] = true
		var a := lands.keys()
		var b := want.keys()
		a.sort()
		b.sort()
		_ok("BEAT", "%s: hooves land on the beats that sound" % g, a == b and absf(c.stride - float(MountData.gait(g).get("stride_m", 0.0))) < 1e-4, "hooves %s, sound %s, stride %.2f m" % [a, b, c.stride])


func _crowd() -> void:
	var md := CreatureLibrary.get_model("horse", ["riding_tack"])
	var m := CreatureMotion.new(md.spec)
	var worst := 0.0
	var im := md.clip_image()
	for c in m.clip_list:
		for i in [0, 9, 23]:
			m.begin()
			m.add(c, float(i) / float(CreatureLibrary.SAMPLES if c.loop else CreatureLibrary.SAMPLES - 1))
			m.solve()
			for b in m.xf.size():
				var row: int = c.index * CreatureLibrary.SAMPLES + int(i)
				worst = maxf(worst, m.xf[b].origin.distance_to(Vector3(im.get_pixel(b * 3, row).a, im.get_pixel(b * 3 + 1, row).a, im.get_pixel(b * 3 + 2, row).a)))
	_ok("CROWD", "the sampled poses are the rig's", worst < 4e-3 and im.get_height() == m.clip_list.size() * CreatureLibrary.SAMPLES, "worst %.6f m" % worst)


func _baked() -> void:
	var stale := CreatureLibrary.stale_bakes()
	var n := CreatureSpec.species_ids().size()
	_ok("BAKED", "no number too long to be read back alike by every build", _long_numbers().is_empty(), "%s (tools/creatures/tidy.py rounds them)" % str(_long_numbers()))
	_ok("BAKED", "every creature is baked from its present data", stale.is_empty(), "%d kinds, stale %s (run tools/creatures/bake_creatures.gd)" % [n, stale])
	var spec := CreatureLibrary.spec_of("horse").duplicate(true)
	var fresh := not CreatureLibrary.stale_bakes(["horse"]).has("horse")
	CreatureLibrary._specs["horse"] = spec
	spec["size"] = float(spec.get("size", 1.0)) + 0.01
	_ok("BAKED", "planted: one number changed in its data, and it is told", fresh and CreatureLibrary.stale_bakes(["horse"]).has("horse"), "")
	CreatureLibrary.clear_cache()


## Files of data/creatures with a number of more than five decimals: read a last digit apart on another system, such a one
## calls a good bake stale there (shard_wraith, 2026-12-22).
func _long_numbers() -> Array:
	var rx := RegEx.create_from_string("(?<![\\w#\".])-?\\d+\\.\\d{6,}")
	var bad: Array = []
	for sub: String in ["creatures", "creatures/outfits"]:
		var dir := DataRoot.dir().path_join(sub)
		for f: String in DirAccess.get_files_at(dir):
			if f.ends_with(".json"):
				var m := rx.search(FileAccess.get_file_as_string(dir.path_join(f)))
				if m != null:
					bad.append("%s %s" % [f, m.get_string()])
	return bad


func _names() -> void:
	var clash: Array = []
	var pairs := 0
	for id: String in CreatureSpec.species_ids():
		for o: Variant in (CreatureSpec.load_species(id).get("outfits", []) as Array):
			pairs += 1
			for n: String in shared_names(CreatureSpec.load_species(id), CreatureSpec.load_outfit(String(o))):
				clash.append("%s + %s: %s" % [id, o, n])
	_ok("NAMES", "no outfit's part takes the name of a part of the animal's own", pairs > 0 and clash.is_empty(), "%d outfits on animals, shared: %s" % [pairs, clash])
	var bad := shared_names(CreatureSpec.load_species("mule"), {"parts": [{"name": "lid_l", "mirror": true}, {"name": "cover_l", "mirror": true}, {"name": "mane_x", "drop": true}]})
	_ok("NAMES", "the planted clash (pannier lids named as the eyelids are) is caught", bad == ["lid_l"], str(bad))


static func shared_names(species: Dictionary, outfit: Dictionary) -> Array:
	var own := {}
	for p: Dictionary in species.get("parts", []):
		own[String(p["name"])] = true
		if bool(p.get("mirror", false)):
			own[String(p["name"]).trim_suffix("_l") + "_r"] = true
	var out: Array = []
	for p: Dictionary in outfit.get("parts", []):
		var n := String(p["name"])
		if not bool(p.get("drop", false)) and not bool(p.get("over", false)) and (own.has(n) or (bool(p.get("mirror", false)) and own.has(n.trim_suffix("_l") + "_r"))):
			out.append(n)
	return out


func _pack() -> void:
	var dir := OS.get_user_data_dir().path_join("creature_pack_test")
	DirAccess.make_dir_recursive_absolute(dir.path_join("outfits"))
	var f := FileAccess.open(dir.path_join("test_unicorn.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"id": "test_unicorn", "extends": "horse", "parts": [
		{"name": "horn", "on": "head", "bone": "head", "mat": "hoof", "tube": [[0, 2.2, 1.2, 0.4], [0, 8.0, 3.0, 0.08]]}, {"name": "forelock", "drop": true}],
		"coats": {"moon": {"colors": {"coat": "#e8e4da"}}}}))
	f.close()
	var g := FileAccess.open(dir.path_join("outfits/test_cover.json"), FileAccess.WRITE)
	g.store_string(JSON.stringify({"id": "test_cover", "parts": [{"name": "cover", "mat": "cover", "wrap": "torso", "s": [-12, 10], "grow": 0.4}], "mats": {"cover": {"color": "#204080"}}}))
	g.close()
	CreatureSpec.add_dir(dir)
	CreatureLibrary.clear_cache()
	var md := CreatureLibrary.get_model("test_unicorn", ["test_cover"])
	var ok := md != null and md.coats.has("moon") and md.coats.has("bramble") and md.clip_names.has("gallop")
	var has := {}
	for p: Dictionary in (md.spec["parts"] as Array):
		has[p["name"]] = true
	_ok("PACK", "a pack's horned horse in a pack's cover builds from its own folder", ok and has.has("horn") and has.has("cover") and not has.has("forelock"), "%d triangles" % (md.triangles() if md != null else 0))
	CreatureSpec.remove_dir(dir)
	CreatureLibrary.clear_cache()
	for p: String in ["test_unicorn.json", "outfits/test_cover.json"]:
		DirAccess.remove_absolute(dir.path_join(p))


## The vertices of what a fist holds, by the order CreatureMesh writes its strips.
static func _held_vertices(spec: Dictionary, parts: Dictionary) -> Dictionary:
	var out := {}
	var at := 0
	for st in CreatureMesh.new(spec).strips:
		var n := CreatureMesh.vertices_of(st)
		if parts.has(st["part"]) or parts.has(CreatureSpec.other(String(st["part"]))):
			for i in n:
				out[at + i] = true
		at += n
	return out
