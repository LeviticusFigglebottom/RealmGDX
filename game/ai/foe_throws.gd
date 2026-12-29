class_name FoeThrows
extends RefCounted
## A foe with a net or a flask of burning oil (data/ai/foe_tempers.json `throws`). He has one, now and then, and throws it once
## when he stands off from the hero: the blade goes to the other hand, the arm comes up with the thing in it, he shouts, and it
## flies in an arc to where the hero stood as it left his hand. What it does there is ThrownWorks'. A blow breaks it off.
## Kept in the fighter's own record: throws {name, left, at}, throw_node (the thing in his hand). Only melee fighters.

const ATTACK := "throw"
const KEY_THROWS := 33
const OUT_M := 0.45
const UP_M := 1.55


static func doc() -> Dictionary:
	return AiData.load_doc("foe_tempers").get("throws", {}) as Dictionary


## What he carries: always the one written down for him, else by the chance of his kind of fighter.
static func give(f: Dictionary, spec: Dictionary, world_seed: int) -> void:
	if bool(f.get("ranged", false)) or not bool(f.get("hostile", true)):
		return
	var id := String(spec.get("id", ""))
	var name := String((doc().get("always", {}) as Dictionary).get(id, ""))
	if name == "":
		var brain := String(spec.get("brain_id", id))
		var key := int((f.get("temper", {}) as Dictionary).get("key", RealmRng.hash_string("throws|" + id)))
		var r := RealmRng.draw_f01(world_seed, key, RealmRng.STREAM_MON_RESPONSE, KEY_THROWS, 0)
		var by: Dictionary = (doc().get("chance", {}) as Dictionary).get(brain, {})
		for n: String in by:
			r -= float(by[n])
			if r < 0.0:
				name = n
				break
	if name != "":
		f["throws"] = {"name": name, "left": 1, "at": -1.0}


## He is after his mark and his hands are free: does he throw now? True when the wind-up has begun.
static func begin(enc: ValleyCombatEncounters, f: Dictionary, mark: Dictionary, dist: float, pool: CombatBrain.TokenPool) -> bool:
	var t: Dictionary = f.get("throws", {})
	if t.is_empty() or int(t.left) <= 0:
		return false
	var d := doc()
	if float(t.at) < 0.0:
		t.at = enc.sim_time + float(d.get("first_s", 1.0))
	if enc.sim_time < float(t.at) or dist < float(d.get("near_m", 4.0)) or dist > float(d.get("far_m", 9.0)) or FoeTemper.unready(f):
		return false
	var who := mark.get("actor", null) as RigActor
	if who == null or not is_instance_valid(who) or who.net_t > 0.0 or bool(mark.get("untouchable", false)) or bool(mark.get("held", false)) or who.is_down():
		return false
	t.at = enc.sim_time + 0.5
	if not FoeCaster.line_clear(enc, f, mark) or (Throwing.work(String(t.name)) == &"fire" and _friend_near(enc, f, mark.pos, float(d.get("spare_friends_m", 2.5)))):
		return false
	var before := {}
	for k: String in ["attack_id", "attack_token", "windup_sec", "active_sec", "recover_sec", "attack_damage", "attack_poise", "guard_break", "attack_heavy"]:
		if f.has(k):
			before[k] = f[k]
	f["attack_id"] = ATTACK
	f["attack_token"] = "ranged"
	f["windup_sec"] = maxf(float(d.get("windup_s", 1.2)), CombatProfiles.telegraph_min_sec())
	f["active_sec"] = 0.15
	f["recover_sec"] = float(d.get("recover_s", 0.9))
	f["attack_damage"] = 0.0
	f["attack_poise"] = 0.0
	f["guard_break"] = false
	f["attack_heavy"] = false
	if not enc._brain_begin_windup(f, pool):
		for k: String in before:
			f[k] = before[k]
		return false
	var actor := f["actor"] as EncounterActor
	actor.throws_model = String(t.name)
	actor.throwing = actor.fsm.swing_id
	_take_up(f, actor, String(t.name))
	enc.foe_shouts(f, String((d.get("shouts", {}) as Dictionary).get(String(t.name), "")))
	return true


static func _friend_near(enc: ValleyCombatEncounters, f: Dictionary, at: Vector3, m: float) -> bool:
	for o: Dictionary in enc._fighters:
		if not is_same(o, f) and bool(o["alive"]) and bool(o.get("hostile", true)) == bool(f.get("hostile", true)) and at.distance_to(o["pos"]) < m:
			return true
	return false


## The thing in his hand; his weapon is out of the way until it has flown.
static func _take_up(f: Dictionary, actor: EncounterActor, name: String) -> void:
	_put_down(f)
	if actor.rig == null or DisplayServer.get_name() == "headless":
		return
	var sock := actor.rig.sockets.get(&"weapon_r", null) as Node3D
	if sock == null:
		return
	var thing := GearHolds.make(name, "iron")
	Throwing.kindle_rag(name, thing)
	if not thing.has_meta(&"gear_voxel"):
		thing.transform = Transform3D(sock.basis.inverse(), Vector3.ZERO) * thing.transform
	sock.add_child(thing)
	f["throw_node"] = thing
	if actor.weapon != null and is_instance_valid(actor.weapon):
		actor.weapon.visible = false


static func _put_down(f: Dictionary) -> void:
	var thing: Variant = f.get("throw_node", null)
	if thing is Node3D and is_instance_valid(thing):
		(thing as Node3D).queue_free()
	f.erase("throw_node")


## Every tick: knocked out of it he has his weapon again, and so he has when it has flown and the arm is down.
static func tick(f: Dictionary, actor: EncounterActor) -> void:
	if actor.throws_model == "":
		return
	var st := String(f["state"]) if String(f.get("attack_id", "")) == ATTACK else ""
	if st != "windup":
		_put_down(f)
	if not (st in ["windup", "active"]):
		actor.throws_model = ""
		actor.throwing = -1
		if actor.weapon != null and is_instance_valid(actor.weapon):
			actor.weapon.visible = true


## The arm has come over: it leaves his hand for where the mark stands now.
static func loose(enc: ValleyCombatEncounters, f: Dictionary, mark: Dictionary) -> void:
	var t: Dictionary = f.get("throws", {})
	_put_down(f)
	if t.is_empty() or mark.is_empty() or enc._projectiles_root == null or not is_instance_valid(enc._projectiles_root):
		return
	t.left = int(t.left) - 1
	var name := String(t.name)
	var works := enc.get_parent()
	if works == null or not works.has_method(&"thrown_works"):
		return
	works.call(&"thrown_works")                      # (it must be there to hear where the thing comes down)
	var from: Vector3 = (f["pos"] as Vector3) + Vector3(sin(float(f["yaw"])) * OUT_M, UP_M, cos(float(f["yaw"])) * OUT_M)
	var to: Vector3 = (mark["pos"] as Vector3) + Vector3(0.0, 0.9 if Throwing.work(name) == &"net" else 0.1, 0.0)
	var p := Throwing.missile(name, "iron", false, from, way(from, to, float(Throwing.force(name, true).speed_mps)), 1.0, ThrownWorks.FOE_ID + enc._fighters.find(f))
	p.base_damage = 0.0
	var col := f.get("collider", null) as StaticBody3D
	if col != null and is_instance_valid(col):
		p.exclude_rids.append(col.get_rid())
	p.exclude_rids.append((f["actor"] as EncounterActor).get_rid())
	p.ready.connect(p.set_physics_process.bind(false))     # (the encounters step it: twice as fast otherwise)
	enc._projectiles_root.add_child(p)
	enc._enemy_arrows.append({"node": p, "attacker_id": String(f["id"]), "throw": name})


## The velocity that carries it from `from` to `to`: the flat arc at `mps`, or as fast as the distance needs.
static func way(from: Vector3, to: Vector3, mps: float) -> Vector3:
	var g := RangedArrowProjectile.GRAVITY
	var flat := Vector3(to.x - from.x, 0.0, to.z - from.z)
	var d := maxf(flat.length(), 0.1)
	var h := to.y - from.y
	var v2 := maxf(mps * mps, g * (h + sqrt(h * h + d * d)) * 1.02)
	var tan_a := (v2 - sqrt(maxf(0.0, v2 * v2 - g * (g * d * d + 2.0 * h * v2)))) / (g * d)
	var a := atan(tan_a)
	return (flat / d * cos(a) + Vector3.UP * sin(a)) * sqrt(v2)


## One step of what he threw: a body it meets stops it (one that rolls away under it does not).
static func step(proj: RangedArrowProjectile, dt: float, space: PhysicsDirectSpaceState3D, rows: Array) -> void:
	if not proj.is_flying():
		return
	proj.step_ballistic(dt, space)
	if not proj.is_flying():
		return
	var at := proj.global_position if proj.is_inside_tree() else proj.position
	for row: Dictionary in rows:
		var who := row.get("actor", null) as RigActor
		if bool(row["down"]) or bool(row["untouchable"]) or who == null or who.fsm.invulnerable() or at.distance_to((row["pos"] as Vector3) + Vector3(0.0, 1.1, 0.0)) > 0.72:
			continue
		proj.lodge_at(at, Vector3.UP, null, "flesh", false)
		proj._notify_targets()
		return
