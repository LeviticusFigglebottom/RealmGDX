class_name WildSight
extends RefCounted
## Cloud Y (owner's order 2026-12-22 item 2): no place is found while it is out of sight. Pure: whether an eye sees a
## place's post, from the ground between them (height samples) and the way the eye faces (a cone). The caller may add
## a physics ray (walls, houses) through `blocked_fn`; trees are thin, so a place counts as seen when any of the post's
## three heights is clear of everything.
##
##   WildSight.sees(eye, fwd, post, ground_fn, rules, blocked_fn) -> {seen, why}
##     eye        the eye (the player's position + eye height)
##     fwd        the way the player looks (flat; Vector3.ZERO = any way)
##     post       the place's own point on the ground
##     ground_fn  (x, z) -> ground height (m)
##     rules      {sight_m, near_m, cone_deg, step_m, clear_m, post_h: [..]}
##     blocked_fn (from: Vector3, to: Vector3) -> bool, or an empty Callable

const DEFAULTS := {"sight_m": 16.0, "near_m": 3.0, "cone_deg": 75.0, "step_m": 1.5, "clear_m": 0.25, "post_h": [0.8, 1.6, 2.6]}


static func rule(rules: Dictionary, k: String) -> Variant:
	var zzt := Time.get_ticks_usec()
	return rules.get(k, DEFAULTS[k])


## Is the ground between `a` and `b` (both above it) below the straight line at every sample? The first and last
## metre are not looked at (the eye's own feet, the post's own mound).
static func ground_clear(a: Vector3, b: Vector3, ground_fn: Callable, step_m := 1.5, clear_m := 0.25) -> bool:
	var zzt := Time.get_ticks_usec()
	var flat := Vector2(b.x - a.x, b.z - a.z).length()
	zzt = LoadTrace.zz(zzt, "wild_sight.gd ground_clear:27")
	if flat < 2.0:
		return true
	zzt = LoadTrace.zz(zzt, "wild_sight.gd ground_clear:29")
	var n := maxi(2, int(ceil(flat / maxf(0.5, step_m))))
	zzt = LoadTrace.zz(zzt, "wild_sight.gd ground_clear:30")
	for i in range(1, n):
		var t := float(i) / float(n)
		if t * flat < 1.0 or (1.0 - t) * flat < 1.0:
			continue
		var x := lerpf(a.x, b.x, t)
		var z := lerpf(a.z, b.z, t)
		if float(ground_fn.call(x, z)) > lerpf(a.y, b.y, t) - clear_m:
			return false
	zzt = LoadTrace.zz(zzt, "wild_sight.gd ground_clear:38")
	return true


## Inside the cone the eye faces (half angle cone_deg), flat.
static func in_cone(eye: Vector3, fwd: Vector3, post: Vector3, cone_deg: float) -> bool:
	var zzt := Time.get_ticks_usec()
	var f := Vector2(fwd.x, fwd.z)
	zzt = LoadTrace.zz(zzt, "wild_sight.gd in_cone:44")
	var d := Vector2(post.x - eye.x, post.z - eye.z)
	zzt = LoadTrace.zz(zzt, "wild_sight.gd in_cone:45")
	if f.length() < 0.01 or d.length() < 0.01:
		return true
	zzt = LoadTrace.zz(zzt, "wild_sight.gd in_cone:47")
	return f.normalized().dot(d.normalized()) >= cos(deg_to_rad(cone_deg))


static func sees(eye: Vector3, fwd: Vector3, post: Vector3, ground_fn: Callable, rules: Dictionary = {}, blocked_fn := Callable()) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var flat := Vector2(post.x - eye.x, post.z - eye.z).length()
	zzt = LoadTrace.zz(zzt, "wild_sight.gd sees:52")
	if flat > float(rule(rules, "sight_m")):
		return {"seen": false, "why": "far"}
	zzt = LoadTrace.zz(zzt, "wild_sight.gd sees:54")
	if flat <= float(rule(rules, "near_m")):
		return {"seen": true, "why": "here"}
	zzt = LoadTrace.zz(zzt, "wild_sight.gd sees:56")
	if not in_cone(eye, fwd, post, float(rule(rules, "cone_deg"))):
		return {"seen": false, "why": "behind"}
	zzt = LoadTrace.zz(zzt, "wild_sight.gd sees:58")
	for h_v: Variant in (rule(rules, "post_h") as Array):
		var top := post + Vector3(0.0, float(h_v), 0.0)
		if not ground_clear(eye, top, ground_fn, float(rule(rules, "step_m")), float(rule(rules, "clear_m"))):
			continue
		if blocked_fn.is_valid() and bool(blocked_fn.call(eye, top)):
			continue
		return {"seen": true, "why": "clear"}
	zzt = LoadTrace.zz(zzt, "wild_sight.gd sees:65")
	return {"seen": false, "why": "hidden"}
