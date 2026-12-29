class_name Brace
extends RefCounted
## A spear set against a charge. Whoever stands still behind his guard with a polearm for a moment has set its point; what
## runs onto it is stopped, hurt by its own speed and staggered. From the side, too late or on the move it is only a guard.
## Every number: data/combat/brace.json. Who charges asks meets() as it comes: the wolves (ValleyCombatEncounters), a dungeon's
## and the wilds' bodies (DungeonBestiary), a horse (stop_horse). Foes with a polearm set it for a rider: watch(), throw_back().

static var on := true                  # false: nobody can (the tests' planted fault)
static var _arms: Dictionary = {}      # weapon id or archetype -> of its row what a brace needs, {} when it cannot


static func doc() -> Dictionary:
	return CombatData.combat("brace")


static func num(key: String) -> float:
	return float(doc().get(key, 0.0))


static func foe(key: String) -> float:
	return float((doc().get("foe", {}) as Dictionary).get(key, 0.0))


static func word(key: String) -> String:
	return String((doc().get("words", {}) as Dictionary).get(key, ""))


## {thrust, reach, lugs} of a weapon that can be braced (by its id, else what its archetype usually is), or {}.
static func arms(archetype: String, weapon_id := "") -> Dictionary:
	if not on:
		return {}
	var key := weapon_id if weapon_id != "" else archetype
	if not _arms.has(key):
		var w := CombatData.weapon(weapon_id if weapon_id != "" else String(WeaponLoadoutController.ARCHETYPE_DEFAULT_WEAPON_ID.get(archetype, "")))
		var out := {}
		if (w.get("verbs", []) as Array).has("brace"):
			var thrust := 0.0
			for t: String in (w.get("thrust", {}) as Dictionary):
				thrust += float(w.thrust[t])
			out = {"thrust": thrust, "reach": float(w.get("reach_m", 2.0)), "lugs": (w.get("tags", []) as Array).has("lugs")}
		_arms[key] = out
	return _arms[key]


static func held(a: RigActor) -> Dictionary:
	if a.weapon == null or not is_instance_valid(a.weapon) or GearHolds.model(a.weapon) == "javelin":
		return {}
	return arms(String(a.weapon.get_meta(&"archetype", "")), String(a.weapon.get_meta(&"weapon_id", "")))


## One tick of a body: how long its point has been set, and the wind that costs while a charge is on its way.
static func tick(a: RigActor, dt: float) -> void:
	a.charge_t = maxf(0.0, a.charge_t - dt)
	if a.fsm.state != ActionFSM.State.BLOCK or a.carrier != null or a.is_swimming or a.vitals.is_winded() or a.move_dir.length_squared() > 0.01 \
			or Vector2(a.velocity.x, a.velocity.z).length() > num("still_mps") or held(a).is_empty():
		a.brace_t = 0.0
		return
	a.brace_t += dt
	if a.charge_t > 0.0 and firm(a):
		a.vitals.spend(num("drain_per_s") * dt)


static func firm(a: RigActor) -> bool:
	return a.brace_t >= num("hold_s") - 0.0001


## Something is about to charge him. The first time his spear is not set for it he is told what it is for.
static func coming(a: RigActor) -> void:
	if a == null or not is_instance_valid(a) or a.carrier != null or held(a).is_empty():
		return
	a.charge_t = 0.25
	if not a.brace_told and not firm(a):
		a.brace_told = true
		a.brace_wanted.emit()


static func speed_k(mps: float) -> float:
	var k: Array = doc().get("speed_k", [1.0, 1.0])
	return clampf(mps / maxf(num("ref_mps"), 0.1), float(k[0]), float(k[1]))


## Does what comes from `from` along `way` at `mps` run onto his point, now or in the next `step` metres? {} no, else what that
## does to it: {damage, poise, stagger_s}. `girth`: from its middle to its breast; `what`: its name in brace.json weight.
static func meets(a: RigActor, from: Vector3, way: Vector3, mps: float, girth: float, step := 0.0, what := "", beast := true) -> Dictionary:
	if a == null or not is_instance_valid(a) or a.is_down() or mps < num("min_mps") or not firm(a):
		return {}
	var spear := held(a)
	if spear.is_empty():
		return {}
	var to := (a.global_position - from) * Vector3(1, 0, 1)
	var dir := (way * Vector3(1, 0, 1)).normalized()
	var along := to.dot(dir)
	if along <= 0.0 or (to - dir * along).length() > num("line_m") or to.length() - girth - step > float(spear.reach) + num("arm_m"):
		return {}
	var faces := (a.global_transform.basis.z * Vector3(1, 0, 1)).normalized()
	if faces.dot(-to.normalized()) < cos(deg_to_rad(num("arc_deg") * 0.5)):
		return {}
	var lugs: Dictionary = doc().get("lugs", {}) if bool(spear.lugs) and beast else {}
	return {"damage": float(spear.thrust) * float(lugs.get("mult", num("mult"))) * speed_k(mps) * float((doc().get("weight", {}) as Dictionary).get(what, 1.0)),
		"poise": num("poise"), "stagger_s": float(lugs.get("stagger_s", num("stagger_s")))}


## It has run onto his point: he feels it, and the point must be set again.
static func caught(a: RigActor, way: Vector3) -> void:
	a.vitals.spend(num("catch"))
	a.brace_t = 0.0
	a.anim.block_impact(1.4)
	a.noise.emit(&"block", a.global_position)
	a.emit_anim_event(&"block_impact", {result = &"braced", point = a.global_position + Vector3.UP * 1.1 - way.normalized() * 1.2, heavy = true})


# ------------------------------------------------------------------ a horse

## A ridden horse against a body's point: true when it stopped her.
static func stop_horse(hb: HorseBody, a: RigActor) -> bool:
	var m := meets(a, hb.global_position, hb.forward(), hb.speed, HorseBody.BODY_HALF, 0.0, "horse")
	if m.is_empty():
		return false
	var way := hb.forward()
	caught(a, way)
	throw_back(hb, float(m.damage), {"actor": a, "name": String(a.name), "id": String(a.name)})
	return true


## She has run onto a point: stopped dead, her wind knocked out, and her rider struck through her (which may throw him:
## ValleySaddle). Returns the blow on him as receive_hit had it, with `result` and `hp_lost`; {} when she was riderless.
static func throw_back(hb: HorseBody, damage: float, by: Dictionary) -> Dictionary:
	var way := hb.forward()
	hb.struck(-way, true)
	hb.checked(0.0)
	hb.stamina = maxf(0.0, hb.stamina - foe("horse_wind"))
	var r := hb.rider
	if r == null or not is_instance_valid(r):
		return {}
	var at := r.global_position + Vector3.UP * 0.9
	var info := {attacker = by.get("actor"), attacker_id = 0, target = r, target_id = r.actor_id, zone = &"torso", bone = &"", point = at,
		local_point = r.global_transform.affine_inverse() * at, zone_gap = 0.0, from = hb.global_position + way * 2.0, dir = -way, push = -way, swing = &"thrust",
		heavy = true, family = &"heavy", kind = &"swing", style = &"simple", stance = &"guard", from_back = false,
		damage = minf(damage * foe("rider_share"), foe("rider_max")), dtype = "pierce", knock = 0.8, guard_break = true, poise = 20.0, riposte = false, clip_t = 0.0,
		attack_id = "brace", attacker_name = String(by.get("name", "")), foe_id = String(by.get("id", ""))}
	var had := r.hp
	info.result = r.receive_hit(info)
	info.hp_lost = maxf(0.0, had - r.hp)
	return info


## A foe on foot at `at`, with a point of `reach` metres, looks out for a rider. Counts who.brace_t while one comes at him.
## {} nobody does; else {horse, yaw: where to face, met: she is on the point}.
static func watch(who: Dictionary, at: Vector3, yaw: float, reach: float, rows: Array, dt: float) -> Dictionary:
	for row: Dictionary in rows:
		var a := row.get("actor") as RigActor
		if a == null or not is_instance_valid(a) or bool(row.get("untouchable", false)):
			continue
		var hb := a.carrier as HorseBody
		if hb == null or not is_instance_valid(hb) or hb.speed < num("min_mps"):
			continue
		var to := (at - hb.global_position) * Vector3(1, 0, 1)
		var d := to.length()
		if d > foe("see_m") or d < 0.1 or absf(at.y - hb.global_position.y) > 2.0 or hb.forward().dot(to / d) < cos(deg_to_rad(foe("line_deg"))):
			continue
		who["brace_t"] = float(who.get("brace_t", 0.0)) + dt
		var face := atan2(-to.x, -to.z)
		return {"horse": hb, "yaw": face, "met": float(who["brace_t"]) >= foe("react_s") + num("hold_s") and d - HorseBody.BODY_HALF <= reach + num("arm_m")
			and absf(angle_difference(yaw, face)) <= deg_to_rad(num("arc_deg") * 0.5)}
	who["brace_t"] = 0.0
	return {}
