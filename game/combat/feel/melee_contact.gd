class_name MeleeContact
extends RefCounted
## P3 combat-feel round four: WHEN the hero's melee blow lands. The valley chooses the target (reach, arc, walls,
## lock: LivingValley._pick_melee_target) and resolves the blow itself; this decides the moment: the clip time at
## which the steel in the hero's hand meets that body. Wind-up, strike, blade meets body, then damage, hit-stop on
## that very pose, sparks and sound, then the follow-through.
##
## Third person: the weapon's Base..Tip segment is posed along the strike (RigActor._pose_at, the rig's own curve)
## and tested against the target's hurtboxes (a fighter) or its body capsule (beasts, posts, the barrow's dead).
## The blow lands when the edge is BITE_M deep. A strike the valley's reach rule counts as a hit but whose edge only
## passes near (a target a little off the line) lands where the edge passes closest; a strike that never came near in
## time lands on its last active frame. First person: the player sees the view-model, not the body's arm, so the blow
## lands on the frame the view-model's blade crosses the crosshair (the swing's middle key; a thrust near full
## extension).
##
## Pure but for posing the hero (and posing him back); no RNG, no state kept here: the caller owns the swing record.

const BITE_M := 0.06            # how deep the edge is in the body when the blow lands (the pose the hit-stop holds)
const SAMPLES := 6              # poses tested per physics tick of the strike
const PASSED_M := 0.04          # the edge has drawn this much away from its closest pass: it has gone by
const MISS_M := 0.30            # a strike whose edge never came nearer than this is a miss, whatever the reach rule says
const STOOP_M := 1.05           # a fighter bends to what lies low: a body is met by the edge as if it stood this tall
static var stoop_m := STOOP_M   # (tests set it to 0 to show what it was: every swing passed over a rat, a leech, a drake)
const NEAR_M := 0.10            # nearer than this the edge is in him, and nothing better is waited for
static var looks_on := true     # (tests set it false to show what it was: a rider's raised sword struck the man as it passed over his head)
const FP_MID := 0.5             # share of the strike's arc (RigCombatMotion.key_at) at the middle key
const FP_THRUST := 0.8          # ... a thrust lands near full extension


## A fresh record for one swing.
static func record(swing_id: int, heavy: bool) -> Dictionary:
	return {"swing_id": swing_id, "heavy": heavy, "landed": false, "over": false, "target": "", "gap": INF, "ct": -1.0,
		"point": Vector3.ZERO}


## The clip time at which the first-person strike crosses the crosshair.
static func fp_contact_t(c: Dictionary, dir: StringName) -> float:
	var w := float(c.get("windup", 0.2))
	var a1 := float((c.get("active", [w, w + 0.1]) as Array)[1])
	var s := FP_THRUST if dir == &"thrust" else FP_MID
	return w + (1.0 - pow(1.0 - s, 1.0 / RigCombatMotion.STRIKE_POW)) * (a1 - w)


## Signed distance (m, negative inside) and nearest point of the blade `seg` to the body in lock-on row `row`.
static func blade_gap(seg: Array, row: Dictionary, boxes: Array) -> Array:
	if not boxes.is_empty():
		var best := INF
		var at: Vector3 = seg[1]
		for hb: Hurtbox in boxes:
			var r := RigActor._seg_hb_dist(seg, hb)
			if float(r[0]) < best:
				best = float(r[0])
				at = r[1]
		return [best, at]
	var feet: Vector3 = row.get("feet", row.get("pos", Vector3.ZERO))
	var rad := float(row.get("radius", 0.45)) * 0.8
	var h := maxf(float(row.get("height", 1.6)), maxf(0.4, stoop_m))
	var lo := feet + Vector3(0.0, minf(rad, h * 0.4), 0.0)
	var hi := feet + Vector3(0.0, maxf(h - rad, h * 0.6), 0.0)
	var pair := Geometry3D.get_closest_points_between_segments(seg[0], seg[1], lo, hi)
	return [(pair[0] as Vector3).distance_to(pair[1]) - rad, pair[0]]


## The target's hurtboxes when it is a rigged fighter, else [].
static func boxes_of(row: Dictionary) -> Array:
	var n: Variant = row.get("node", null)
	return (n as RigActor)._hurt_areas() if (n is RigActor and is_instance_valid(n)) else []


## One physics tick of the strike, from clip time t0 to t1 (a1 = the end of the active frames), against `row` (the
## target the valley's rule picks now; {} = nobody in reach). Returns true on the tick the blow lands: `rec.ct` is the
## clip time of the contact pose and `rec.point` where the edge is; the actor is left posed there.
static func step(actor: RigActor, rec: Dictionary, row: Dictionary, t0: float, t1: float, a1: float, fp: bool) -> bool:
	var zzt := Time.get_ticks_usec()
	if bool(rec.landed) or bool(rec.over):
		return false
	zzt = LoadTrace.zz(zzt, "melee_contact.gd step:76")
	var last := t1 >= a1 - 0.0005
	zzt = LoadTrace.zz(zzt, "melee_contact.gd step:77")
	if row.is_empty():
		rec.gap = INF
		rec.over = last
		return false
	zzt = LoadTrace.zz(zzt, "melee_contact.gd step:81")
	var c := actor.style.clip(actor.fsm.clip)
	zzt = LoadTrace.zz(zzt, "melee_contact.gd step:82")
	var w := float(c.get("windup", 0.2))
	zzt = LoadTrace.zz(zzt, "melee_contact.gd step:83")
	var ta := clampf(t0, w, a1)
	zzt = LoadTrace.zz(zzt, "melee_contact.gd step:84")
	var tb := clampf(t1, ta, a1)
	zzt = LoadTrace.zz(zzt, "melee_contact.gd step:85")
	if String(row.get("id", "")) != String(rec.target):
		rec.target = String(row.get("id", ""))
		rec.gap = INF
	zzt = LoadTrace.zz(zzt, "melee_contact.gd step:88")
	var boxes := boxes_of(row)
	zzt = LoadTrace.zz(zzt, "melee_contact.gd step:89")
	if fp:
		var tc := fp_contact_t(c, actor.fsm.dir)
		if tb < tc and not last:
			return false
		var ct := clampf(tc, ta, tb)
		actor._pose_at(ct)
		rec.ct = ct
		rec.point = _on_body(row, blade_gap(actor.weapon_segment(), row, boxes)[1])
		rec.landed = true
		return true
	zzt = LoadTrace.zz(zzt, "melee_contact.gd step:99")
	var best_ct := -1.0
	zzt = LoadTrace.zz(zzt, "melee_contact.gd step:100")
	for i in range(1, SAMPLES + 1):
		var ct := lerpf(ta, tb, float(i) / SAMPLES)
		actor._pose_at(ct)
		var g := blade_gap(actor.weapon_segment(), row, boxes)
		var d := float(g[0])
		if d <= -BITE_M:
			rec.gap = d
			rec.ct = ct
			rec.point = _on_body(row, g[1])
			rec.landed = true
			return true
		if d < float(rec.gap):
			rec.gap = d
			rec.point = g[1]
			best_ct = ct
		elif d > float(rec.gap) + PASSED_M:
			if looks_on and actor.saddle != null and float(rec.gap) > NEAR_M and _comes_nearer(actor, row, boxes, ct, a1, float(rec.gap)):
				continue                      # (from the saddle the blade goes up over him before it comes down)
			last = true                       # gone by: the blow lands where it passed closest
			break
	zzt = LoadTrace.zz(zzt, "melee_contact.gd step:120")
	if not last:
		actor._pose_at(tb)
		return false
	# From the saddle he sees his blade pass: what it did not come to is missed (on foot the lunge brings the two together).
	zzt = LoadTrace.zz(zzt, "melee_contact.gd step:124")
	if float(rec.gap) > (NEAR_M if actor.saddle != null and looks_on else MISS_M):
		actor._pose_at(tb)
		rec.over = true
		return false
	zzt = LoadTrace.zz(zzt, "melee_contact.gd step:128")
	rec.ct = best_ct if best_ct >= 0.0 else ta       # closest pass on an earlier tick: hold the pose nearest to it
	zzt = LoadTrace.zz(zzt, "melee_contact.gd step:129")
	actor._pose_at(float(rec.ct))
	zzt = LoadTrace.zz(zzt, "melee_contact.gd step:130")
	rec.point = _on_body(row, rec.point)
	zzt = LoadTrace.zz(zzt, "melee_contact.gd step:131")
	rec.landed = true
	zzt = LoadTrace.zz(zzt, "melee_contact.gd step:132")
	return true


## Whether a rider's stroke, from clip time `ct` to its end, still brings the edge nearer than `gap`, she going on as she goes.
static func _comes_nearer(actor: RigActor, row: Dictionary, boxes: Array, ct: float, a1: float, gap: float) -> bool:
	var hb := actor.saddle.hb
	var on := hb.forward() * hb.speed if hb != null and is_instance_valid(hb) else Vector3.ZERO
	for i in range(1, SAMPLES + 1):
		var t := lerpf(ct, a1, float(i) / SAMPLES)
		actor._pose_at(t)
		var seg := actor.weapon_segment()
		var by := on * (t - ct)
		if float(blade_gap([(seg[0] as Vector3) + by, (seg[1] as Vector3) + by], row, boxes)[0]) < gap - 0.02:
			return true
	return false


## Where the sparks go: the edge's point, brought to the near side of the target's body when the edge only passed by.
static func _on_body(row: Dictionary, p: Vector3) -> Vector3:
	var feet: Vector3 = row.get("feet", row.get("pos", p))
	var h := float(row.get("height", 1.6))
	var out := Vector3(p.x - feet.x, 0.0, p.z - feet.z)
	var r := float(row.get("radius", 0.45)) * 0.8
	if out.length() > r:
		out = out.normalized() * r
	return Vector3(feet.x + out.x, clampf(p.y, feet.y + minf(0.2, h * 0.5), feet.y + h * 0.95), feet.z + out.z)
