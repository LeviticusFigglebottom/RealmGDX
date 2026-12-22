extends Node
## Lane prod-motion: what the eye sees of a walker, frame by frame. Add it to the tree, `watch()` rigs, let the game run,
## read `report()`. It samples after everything else in the frame has run (deferred), so root, hips and feet are
## the ones about to be drawn: the body's interpolated place and the bones the skin skeleton holds.
##
## Faults, all against the speed the system itself says it walks at (the gait's), per frame of dt:
##   lurch  the body moved more than 1.6 x speed x dt + 1 cm        (blips forward)
##   stall  the body moved less than 0.3 x speed x dt               (pauses in mid step)
##   back   the body moved backward along its own way by over 3 mm, and then went on (turning back is no fault)
##   pop    the body moved over 5 cm + 1.6 x speed x dt at all, walking or not
##   snap   the body turned at over 12 rad/s for a frame of more than 0.12 rad
## Measures: `match` metres travelled / metres the gait claims (1 = the stride fits the speed), `jitter` rms of
## (step / expected - 1), `slide` how fast the standing foot moves over the ground against the body's speed (0 = planted,
## 1 = skating), `foot_pop` frames in which a foot moved over 9 m/s against its own body (a pose that jumps).

const LURCH_K := 1.6
const STALL_K := 0.3
const POP_M := 0.05
const FOOT_POP_MPS := 9.0
const WALKING := 0.35              # m/s: what counts as walking


class Track extends RefCounted:
	var name := ""
	var rig: VoxelRig = null
	var body: Node3D = null         # what is drawn moving (the rig, or a horse)
	var speed_of := Callable()      # () -> m/s the gait plays at
	var dist_of := Callable()       # () -> metres to the eye (NAN: not known)
	var alive := Callable()         # () -> false: not drawn now, the track breaks
	var t := PackedFloat64Array()
	var dt := PackedFloat64Array()
	var root := PackedVector3Array()
	var hips := PackedVector3Array()
	var fr := PackedVector3Array()
	var fl := PackedVector3Array()
	var yaw := PackedFloat64Array()
	var speed := PackedFloat64Array()
	var dist := PackedFloat64Array()
	var cut := PackedByteArray()    # 1: not continuous with the frame before
	var broken := false

	func cut_next() -> void:
		broken = true


var tracks: Array[Track] = []
var on := true
var _t := 0.0


func _init() -> void:
	name = "MotionProbe"
	process_priority = 100000
	process_mode = Node.PROCESS_MODE_ALWAYS


func watch(p_name: String, rig: VoxelRig, speed_of: Callable, opts := {}) -> Track:
	var tr := Track.new()
	tr.name = p_name
	tr.rig = rig
	tr.body = opts.get("body", rig)
	tr.speed_of = speed_of
	tr.dist_of = opts.get("dist", Callable())
	tr.alive = opts.get("alive", Callable())
	tracks.append(tr)
	return tr


func _process(delta: float) -> void:
	if on:
		sample.call_deferred(delta)      # after every _process of the frame, whatever its order; before the draw


## Takes this frame. (Public for a test that steps a system by hand.)
func sample(delta: float) -> void:
	_t += delta
	for tr: Track in tracks:
		if tr.body == null or not is_instance_valid(tr.body) or not tr.body.is_inside_tree():
			tr.cut_next()
			continue
		if not tr.body.is_visible_in_tree() or (tr.alive.is_valid() and not bool(tr.alive.call())):
			tr.cut_next()
			continue
		var x := drawn_at(tr.body)
		var h := x.origin
		var a := x.origin
		var b := x.origin
		if tr.rig != null:
			# (headless the rig does not keep its skin up by itself: here it does, by this frame's time)
			var by_hand := VoxelRig.by_hand
			VoxelRig.by_hand = true
			tr.rig.sync_skin(0.0 if tr.rig._skeleton.is_valid() else delta)
			VoxelRig.by_hand = by_hand
			var rx := x if tr.rig == tr.body else drawn_at(tr.rig)
			h = skin_at(tr.rig, rx, &"hips")
			a = skin_at(tr.rig, rx, &"foot_r")
			b = skin_at(tr.rig, rx, &"foot_l")
		push(tr, delta, _t, x.origin, h, a, b, x.basis.get_euler().y, float(tr.speed_of.call()), float(tr.dist_of.call()) if tr.dist_of.is_valid() else NAN)


## Where a body or the rig on it is drawn (TickSmooth: between its last two ticks).
static func drawn_at(n: Node3D) -> Transform3D:
	if TickSmooth.smooths(n):
		return TickSmooth.at(n)
	var par := n.get_parent() as Node3D
	if TickSmooth.smooths(par):
		return TickSmooth.at(par) * par.global_transform.affine_inverse() * n.global_transform
	return n.global_transform


## A bone as it is drawn: what the skin's skeleton holds; headless there is none, so the same blend of its last two poses.
static func skin_at(rig: VoxelRig, rx: Transform3D, bone: StringName) -> Vector3:
	var i := RigParts.BONES.find(bone)
	if rig._fb != null:
		return rx * rig.drawn_bone(i).origin
	if rig._skin_last.size() > i:
		return rx * (rig._skin_last[i] as Transform3D).origin
	var n := rig._bone_list.size()
	var f := TickSmooth.fraction(rig, rig._tick_posed) if rig._tick_was.size() == n + 1 else 1.0
	var x := Transform3D.IDENTITY
	while i >= 0:
		x = (rig._bone_list[i].transform if f >= 1.0 else rig._tick_was[i].interpolate_with(rig._bone_list[i].transform, f)) * x
		i = rig._parent_idx[i]
	var body := rig._body.transform if f >= 1.0 else rig._tick_was[n].interpolate_with(rig._body.transform, f)
	return rx * (body * x).origin


## One frame of one walker (public: the planted-fault checks feed made-up walkers).
static func push(tr: Track, delta: float, now: float, root: Vector3, hips: Vector3, fr: Vector3, fl: Vector3, yaw: float, speed: float, dist := NAN) -> void:
	tr.t.append(now)
	tr.dt.append(delta)
	tr.root.append(root)
	tr.hips.append(hips)
	tr.fr.append(fr)
	tr.fl.append(fl)
	tr.yaw.append(yaw)
	tr.speed.append(speed)
	tr.dist.append(dist)
	tr.cut.append(1 if tr.t.size() == 1 or tr.broken else 0)
	tr.broken = false


## `band`: only the frames with the eye that far off (metres, from x up to y); the default takes them all.
static func analyse(tr: Track, from := 0, band := Vector2(-1.0, INF)) -> Dictionary:
	var r := {"name": tr.name, "frames": 0, "walk_frames": 0, "walk_s": 0.0, "lurch": 0, "stall": 0, "back": 0, "pop": 0, "snap": 0, "foot_pop": 0,
		"worst_jump_m": 0.0, "worst_back_m": 0.0, "longest_stall_s": 0.0, "match": NAN, "jitter": NAN, "slide": NAN, "slide_p95": NAN,
		"dist_min": NAN, "faults": []}
	var trav := 0.0
	var claim := 0.0
	var sq := 0.0
	var stall_s := 0.0
	var slides: Array[float] = []
	for i in range(maxi(1, from), tr.t.size()):
		var dt := tr.dt[i]
		if tr.cut[i] == 1 or dt <= 0.0 or (band.x >= 0.0 and not (tr.dist[i] >= band.x and tr.dist[i] < band.y)):
			stall_s = 0.0
			continue
		r["frames"] += 1
		if not is_nan(tr.dist[i]):
			r["dist_min"] = tr.dist[i] if is_nan(r["dist_min"]) else minf(r["dist_min"], tr.dist[i])
		var d := tr.root[i] - tr.root[i - 1]
		var flat := Vector2(d.x, d.z)
		var step := flat.length()
		var v := maxf(tr.speed[i], tr.speed[i - 1])
		var lo := minf(tr.speed[i], tr.speed[i - 1])
		var want := v * dt
		if step > POP_M + LURCH_K * want:
			r["pop"] += 1
			_fault(r, "pop", tr, i, step)
		var turned := absf(angle_difference(tr.yaw[i - 1], tr.yaw[i]))
		if turned > 0.12 and turned / dt > 12.0:
			r["snap"] += 1
			_fault(r, "snap", tr, i, turned)
		for f: PackedVector3Array in [tr.fr, tr.fl]:
			var rel := (f[i] - tr.root[i]) - (f[i - 1] - tr.root[i - 1])
			if rel.length() > FOOT_POP_MPS * dt + 0.02:
				r["foot_pop"] += 1
		if lo < WALKING:
			stall_s = 0.0
			continue
		r["walk_frames"] += 1
		r["walk_s"] += dt
		trav += step
		claim += (tr.speed[i] + tr.speed[i - 1]) * 0.5 * dt
		sq += pow(step / maxf(want, 1e-6) - 1.0, 2.0)
		r["worst_jump_m"] = maxf(r["worst_jump_m"], step - want)
		if step > LURCH_K * want + 0.01:
			r["lurch"] += 1
			_fault(r, "lurch", tr, i, step)
		if step < STALL_K * lo * dt:
			r["stall"] += 1
			stall_s += dt
			r["longest_stall_s"] = maxf(r["longest_stall_s"], stall_s)
		else:
			stall_s = 0.0
		# backward: against the way it went over the last quarter second (its own path, not its facing)
		var j := i - 1
		while j > 0 and tr.cut[j] == 0 and tr.t[i - 1] - tr.t[j] < 0.25:
			j -= 1
		var way := Vector2(tr.root[i - 1].x - tr.root[j].x, tr.root[i - 1].z - tr.root[j].z)
		if way.length() > 0.02:
			var along := flat.dot(way.normalized())
			if along < -0.003 and _goes_on(tr, i, way.normalized()):
				r["back"] += 1
				r["worst_back_m"] = maxf(r["worst_back_m"], -along)
				_fault(r, "back", tr, i, -along)
		# the standing foot is the lower one; it should not move over the ground
		var low := tr.fr if (tr.fr[i].y + tr.fr[i - 1].y) <= (tr.fl[i].y + tr.fl[i - 1].y) else tr.fl
		var fs := Vector2(low[i].x - low[i - 1].x, low[i].z - low[i - 1].z).length()
		slides.append(fs / maxf(want, 1e-6))
	if int(r["walk_frames"]) > 0:
		r["match"] = trav / maxf(claim, 1e-6)
		r["jitter"] = sqrt(sq / float(r["walk_frames"]))
		var sum := 0.0
		for s: float in slides:
			sum += s
		r["slide"] = sum / slides.size()
		slides.sort()
		r["slide_p95"] = slides[mini(slides.size() - 1, int(slides.size() * 0.95))]
	return r


## Whether the body is on its old way again a moment after frame `i` (a blip), not walking back for good (a turn).
static func _goes_on(tr: Track, i: int, way: Vector2) -> bool:
	var j := i
	while j < tr.t.size() - 1 and tr.cut[j + 1] == 0 and tr.t[j] - tr.t[i] < 0.2:
		j += 1
	return Vector2(tr.root[j].x - tr.root[i].x, tr.root[j].z - tr.root[i].z).dot(way) > 0.01


static func _fault(r: Dictionary, kind: String, tr: Track, i: int, how: float) -> void:
	if (r["faults"] as Array).size() < 8:
		(r["faults"] as Array).append("%s %.3f at %.2f s, %s" % [kind, how, tr.t[i], str(tr.root[i].snapped(Vector3.ONE * 0.01))])


func report() -> Array:
	var out: Array = []
	for tr: Track in tracks:
		out.append(analyse(tr))
	return out


## Everything of `rows` (analyse) as one row, weighted by walking frames.
static func total(p_name: String, rows: Array) -> Dictionary:
	var r := {"name": p_name, "walkers": 0, "frames": 0, "walk_frames": 0, "walk_s": 0.0, "lurch": 0, "stall": 0, "back": 0, "pop": 0, "snap": 0, "foot_pop": 0,
		"worst_jump_m": 0.0, "worst_back_m": 0.0, "longest_stall_s": 0.0, "match": 0.0, "jitter": 0.0, "slide": 0.0}
	for q: Dictionary in rows:
		r["frames"] += q["frames"]
		for k: String in ["pop", "snap", "foot_pop"]:
			r[k] += q[k]
		if int(q["walk_frames"]) == 0:
			continue
		r["walkers"] += 1
		for k: String in ["lurch", "stall", "back", "walk_s"]:
			r[k] += q[k]
		for k: String in ["worst_jump_m", "worst_back_m", "longest_stall_s"]:
			r[k] = maxf(r[k], q[k])
		for k: String in ["match", "jitter", "slide"]:
			r[k] += float(q[k]) * int(q["walk_frames"])
		r["walk_frames"] += q["walk_frames"]
	for k: String in ["match", "jitter", "slide"]:
		r[k] = r[k] / maxf(1.0, r["walk_frames"])
	return r


static func line(r: Dictionary) -> String:
	return "%-26s walkers %2d  walk %6.1f s  lurch %4d  stall %4d (longest %.2f s)  back %3d (%.3f m)  pop %2d  snap %2d  foot_pop %3d  worst jump %.3f m  match %.2f  jitter %.2f  slide %.2f" % [
		r["name"], int(r.get("walkers", 1)), r["walk_s"], r["lurch"], r["stall"], r["longest_stall_s"], r["back"], r["worst_back_m"], r["pop"], r["snap"], r["foot_pop"],
		r["worst_jump_m"], r["match"], r["jitter"], r["slide"]]
