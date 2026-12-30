class_name BowDraw
extends RefCounted
## What a hero's arrow is worth at the draw it was loosed at (data/combat/profiles.json families.bow.shot): a tap of the button
## is a snap shot, weak, slow and astray; a full draw is the bow's own, and holding it costs breath. Every scene in which he
## looses an arrow asks here (LivingValley with its dungeons, InnDiscipline). A crossbow does not ask how long the trigger was
## held (`mechanical`); what it costs is the winding.

static var planted_old := false       # (tests) as it was: a tap counted as 45 of a hundred, went true, and a held string cost nothing


static func row() -> Dictionary:
	return ((CombatProfiles.doc().get("families", {}) as Dictionary).get("bow", {}) as Dictionary).get("shot", {})


## The draw a shot counts for.
static func counted(draw: float, mechanical := false) -> float:
	if mechanical:
		return 1.0
	return clampf(maxf(0.45, draw) if planted_old else draw, 0.0, 1.0)


## Share of the weapon's damage; `snap_add`: the bow tree's, on the short end.
static func damage_mult(draw: float, snap_add := 0.0) -> float:
	var d: Dictionary = row().get("damage", {})
	var full := float(d.get("full", 1.25))
	if planted_old:
		return lerpf(minf(full, 0.65 + snap_add), full, draw)
	return lerpf(minf(full, float(d.get("snap", 0.2)) + snap_add), full, pow(clampf(draw, 0.0, 1.0), float(d.get("curve", 1.6))))


static func speed_mps(draw: float, top: float) -> float:
	return lerpf(28.0 if planted_old else float(row().get("speed_snap_mps", 20.0)), top, clampf(draw, 0.0, 1.0))


## Seconds the string is held past the time a steady arm has.
static func over_s(fsm: ActionFSM) -> float:
	if fsm == null or not fsm.is_ranged_draw():
		return 0.0
	var full := float(fsm.tuning["draw_full_f"]) * ActionFSM.FRAME / maxf(fsm.draw_speed_mult, 0.05)
	return maxf(0.0, fsm.hold - full - float(fsm.tuning.get("hold_before_sway_f", 90)) * ActionFSM.FRAME)


## Half the cone (degrees) the arrow may leave the mark by.
static func stray_deg(draw: float, held_over_s := 0.0, breath := 100.0) -> float:
	if planted_old:
		return 0.0
	var r := row()
	var out := float(r.get("stray_deg", 5.0)) * pow(1.0 - clampf(draw / float(r.get("stray_none_from", 0.9)), 0.0, 1.0), 1.5)
	out += minf(held_over_s * float(r.get("shake_deg_s", 0.6)), float(r.get("tired_deg", 3.0)))
	return maxf(out, float(r.get("tired_deg", 3.0))) if breath <= 1.0 else out


## `vel` turned off by up to `deg`, always the same for the same `key` (the shooter and his shot's number).
static func astray(vel: Vector3, deg: float, key: int) -> Vector3:
	if deg <= 0.01 or vel.length_squared() < 1e-6:
		return vel
	var a := float(key & 0xFFFF) / 65536.0 * TAU
	var off := deg_to_rad(deg) * sqrt(float((key >> 16) & 0xFFFF) / 65536.0)
	var side := vel.cross(Vector3.UP)
	side = side.normalized() if side.length_squared() > 1e-6 else Vector3.RIGHT
	return vel.rotated(side.rotated(vel.normalized(), a).normalized(), off)


## Each tick while he draws: the held string takes his breath (it never winds him: his arm shakes instead).
static func hold(a: RigActor, dt: float) -> void:
	if planted_old or a == null or not a.fsm.charging or a.fsm.draw_amount() < 1.0:
		return
	a.vitals.strain(float((a.fsm.tuning.get("stamina", {}) as Dictionary).get("per_s_held", 0.0)) * dt)


## What the arrow takes from the footing of whom it strikes.
static func poise(fsm: ActionFSM, draw: float) -> float:
	return 16.0 if planted_old else float(fsm.tuning.get("poise_full_draw", 16.0)) * draw if fsm != null else 16.0 * draw
