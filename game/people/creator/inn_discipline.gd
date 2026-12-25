class_name InnDiscipline
extends Node
## P5 creator, round two: the inn honours the discipline. The Sunken Flagon's combat is the RigActor's own (blade
## and axe, Q swaps); this puts the character's slot-1 weapon in hand at the door instead (the loadout the valley
## gives: a recurve bow, a spell staff, or a sword and heater shield) and, for the bow and the staff, makes the
## attack a shot: hold to draw or charge (the RigActor's FSM bound to the weapon's CombatProfiles table, as in the
## valley), release to loose an arrow or a bolt (RangedArrowProjectile) at the crosshair. A shot that strikes a
## RigActor's hurtbox is a hit like a swing (`receive_hit`, `hit_dealt`), so the inn's witnesses, the crime chain and
## the deeds see it. Q (swap_weapon) still swaps to the inn's blade and axe; the shot stops with the bow out of hand.
## Per player slot: one node per player actor; no singletons, no RNG.

const BOW := "recurve_bow"
const STAFF := "spell_staff"
const BOW_SPEED := 52.0
const BOLT_SPEED := 34.0
const BOLT_GRAVITY := 1.2
## What the HUD calls the weapon in hand (player words, not ids).
const WEAPON_WORDS := {
	"arming_sword": "Arming sword", "recurve_bow": "Recurve bow", "spell_staff": "Spell staff",
	"rondel_dagger": "Rondel dagger", "great_dane_axe": "Dane axe", "bearded_axe": "Bearded axe",
}
const SHIELD_WORDS := {"heater_shield": "heater shield", "buckler": "buckler", "round_shield": "round shield"}

var actor: RigActor
var slot := 0
var archetype := ""
var tier := "iron"
var shield := ""
var shots: Array = []            # every shot loosed: {variant, at, velocity, damage}
var hits: Array = []             # every RigActor a shot struck: {target_id, zone, damage, result}
var _loadout: WeaponLoadoutController
var _wpn: Node3D
var _last_swing := -1
var _draw := 0.0
var _vm_bound := false
var vm_weapon: Node3D            # what first person holds (the same weapon as the body)


## The weapon family the inn should spawn `slot`'s body with, from the slot's creator (&"blade" without one).
static func spawn_family(slot_id: int) -> StringName:
	var zzt := Time.get_ticks_usec()
	var c := HeroLook.creator_for_slot(slot_id)
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd spawn_family:42")
	var rows: Array = (c.get("derived", {}) as Dictionary).get("loadout", []) if c.get("derived") is Dictionary else []
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd spawn_family:43")
	if rows.is_empty():
		return &"blade"
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd spawn_family:45")
	return &"heavy" if String((rows[0] as Array)[0]) in ["great_dane_axe", "bearded_axe"] else &"blade"


## Mounts the discipline on a freshly spawned player body. Returns the node (null when the slot has no creator, so
## the inn is exactly as before).
static func mount(player_actor: RigActor, slot_id: int) -> InnDiscipline:
	var zzt := Time.get_ticks_usec()
	var c := HeroLook.creator_for_slot(slot_id)
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd mount:52")
	if player_actor == null or not (c.get("derived") is Dictionary):
		return null
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd mount:54")
	var d := InnDiscipline.new()
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd mount:55")
	d.name = "InnDiscipline"
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd mount:56")
	d.actor = player_actor
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd mount:57")
	d.slot = slot_id
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd mount:58")
	player_actor.add_child(d)
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd mount:59")
	d.equip(c)
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd mount:60")
	return d


func equip(creator: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	_loadout = SceneGear.loadout(SceneGear.for_slot(slot))
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd equip:65")
	var st := _loadout.get_active_loadout()
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd equip:66")
	var mv := _loadout.get_active_moveset()
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd equip:67")
	archetype = String(st.get("archetype", ""))
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd equip:68")
	tier = String(st.get("material_tier", "iron"))
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd equip:69")
	shield = String(st.get("shield_kind", ""))
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd equip:70")
	var fam := SceneGear.family_of(_loadout)
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd equip:71")
	actor.family = fam
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd equip:72")
	if actor.fsm != null:
		actor.fsm.family = fam if fam != &"" else &"blade"
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd equip:74")
	if actor.anim != null:
		actor.anim.family = fam
		actor.anim.bow_draw_weight = 0.0
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd equip:77")
	actor.set_weapon_stance(StringName(String(mv.get("stance_id", "blade_1h"))))
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd equip:78")
	if actor.weapon != null and is_instance_valid(actor.weapon):
		actor.weapon.queue_free()
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd equip:80")
	_wpn = _loadout.build_active_weapon_node()
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd equip:81")
	var sh := _loadout.build_active_shield_node()
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd equip:82")
	if actor.rig != null:
		actor.rig.hold(&"weapon_r", _wpn)
		actor.rig.hold(&"weapon_l", sh)
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd equip:85")
	actor.weapon = _wpn


## True while the discipline's weapon is the one in hand (Q to the inn's blade or axe ends it).
func in_hand() -> bool:
	var zzt := Time.get_ticks_usec()
	return _wpn != null and is_instance_valid(_wpn) and actor != null and actor.weapon == _wpn


## The weapon in hand as the HUD names it ("Arming sword and heater shield"); "" once Q has swapped it away.
func hud_line() -> String:
	var zzt := Time.get_ticks_usec()
	if not in_hand():
		return ""
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd hud_line:97")
	var w := String(WEAPON_WORDS.get(archetype, archetype.replace("_", " ").capitalize()))
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd hud_line:98")
	if shield != "":
		w += " and " + String(SHIELD_WORDS.get(shield, shield.replace("_", " ")))
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd hud_line:100")
	return w


func is_ranged() -> bool:
	var zzt := Time.get_ticks_usec()
	return archetype == BOW or archetype == STAFF


func _physics_process(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if actor == null or not is_instance_valid(actor) or actor.fsm == null or not in_hand():
		return
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd _physics_process:110")
	if not _vm_bound:
		_bind_vm()
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd _physics_process:112")
	var view := &"tp"
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd _physics_process:113")
	var cam := get_viewport().get_camera_3d() if get_viewport() != null else null
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd _physics_process:114")
	if CombatProfiles.has_archetype(archetype):
		CombatProfiles.bind(actor.fsm, archetype, view)
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd _physics_process:116")
	if not is_ranged():
		return
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd _physics_process:118")
	var fsm := actor.fsm
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd _physics_process:119")
	if actor.anim != null:
		actor.anim.casting = archetype == STAFF and fsm.is_attack()
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd _physics_process:121")
	if fsm.is_attack():
		actor.shot_dir = _way(maxf(0.45, _draw), cam).velocity        # he draws along the way it will fly (RigAim)
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd _physics_process:123")
	if fsm.state == ActionFSM.State.WINDUP:
		_draw = fsm.draw_amount() if fsm.is_ranged_draw() else clampf(_draw + dt * 1.8, 0.0, 1.0)
		_set_draw(_draw)
	elif fsm.state == ActionFSM.State.ACTIVE and fsm.swing_id != _last_swing:
		_last_swing = fsm.swing_id
		shoot(maxf(0.45, _draw), cam)
		_draw = 0.0
		_set_draw(0.0)
	elif fsm.state != ActionFSM.State.ACTIVE:
		_draw = 0.0 if fsm.state != ActionFSM.State.WINDUP else _draw


func _set_draw(amount: float) -> void:
	var zzt := Time.get_ticks_usec()
	if _wpn != null and is_instance_valid(_wpn):
		if archetype == BOW and _wpn.has_method(&"set_draw_amount"):
			_wpn.call(&"set_draw_amount", amount)
		elif archetype == STAFF and _wpn.has_method(&"set_charge_amount"):
			_wpn.call(&"set_charge_amount", amount)
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd _set_draw:141")
	if archetype == BOW and actor.anim != null:
		actor.anim.bow_draw_weight = amount


## First person carries what the body carries: the player's controller (whoever drives this actor) gets the same
## weapon and shield on its view model.
func _bind_vm() -> void:
	var zzt := Time.get_ticks_usec()
	_vm_bound = true
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd _bind_vm:149")
	if get_tree() == null or _loadout == null:
		return
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd _bind_vm:151")
	for n: Node in get_tree().root.find_children("*", "", true, false):
		if not (n is PlayerController):
			continue
		var pc := n as PlayerController
		if pc.actor == actor and pc.vm != null and is_instance_valid(pc.vm):
			vm_weapon = _loadout.build_active_weapon_node()
			PlayerController._layer_all(_wpn, PlayerController.FP_HIDE_LAYER)
			pc._weapon_seen = _wpn
			pc.vm.set_weapon(vm_weapon, actor.family)
			if pc.vm.has_method(&"set_shield"):
				pc.vm.set_shield(_loadout.build_active_shield_node())
			return


## Where a shot loosed now would leave, and how: {muzzle, velocity}. At the crosshair of `cam`, without one where he faces.
func _way(amount: float, cam: Camera3D) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var bow := archetype == BOW
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd _way:168")
	var face := Vector3(sin(actor.face_yaw), 0.0, cos(actor.face_yaw))
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd _way:169")
	var chest := actor.global_position + Vector3(0.0, 1.2, 0.0)
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd _way:170")
	var space := actor.get_world_3d().direct_space_state if actor.is_inside_tree() else null
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd _way:171")
	var excl: Array[RID] = _exclude()
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd _way:172")
	var aim := chest + face * 30.0
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd _way:173")
	if cam != null and cam.is_inside_tree():
		aim = AimSolver.aim_point(space, cam.global_position, -cam.global_transform.basis.z, excl, chest).point
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd _way:175")
	var muzzle := AimSolver.clear_muzzle(space, chest, chest + face * 0.55 + Vector3(0.0, 0.15, 0.0), excl)
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd _way:176")
	return {"muzzle": muzzle, "velocity": AimSolver.launch_velocity(muzzle, aim, lerpf(28.0, BOW_SPEED, amount) if bow else BOLT_SPEED,
		RangedArrowProjectile.GRAVITY if bow else BOLT_GRAVITY)}


## Looses an arrow (bow) or a bolt (staff) at the crosshair of `cam` (the body's facing without one).
func shoot(amount: float, cam: Camera3D = null) -> RangedArrowProjectile:
	var zzt := Time.get_ticks_usec()
	var bow := archetype == BOW
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd shoot:183")
	var grav := RangedArrowProjectile.GRAVITY if bow else BOLT_GRAVITY
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd shoot:184")
	var mv := _loadout.get_active_moveset() if _loadout != null else {}
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd shoot:185")
	var dmg := snappedf(float(mv.get("base_damage", 26.0 if bow else 24.0)) * lerpf(0.65 if bow else 0.8, 1.25, amount), 0.1)
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd shoot:186")
	var excl: Array[RID] = _exclude()
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd shoot:187")
	var way := _way(amount, cam)
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd shoot:188")
	var muzzle: Vector3 = way.muzzle
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd shoot:189")
	var vel: Vector3 = way.velocity
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd shoot:190")
	var proj := RangedArrowProjectile.create_launched(muzzle, vel, "arrow" if bow else "spell_bolt", tier, dmg,
		0.25 if bow else 0.30, actor.actor_id, "fire" if not bow else "arcane")
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd shoot:192")
	proj.gravity = grav
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd shoot:193")
	for rid: RID in excl:
		proj.exclude_rids.append(rid)
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd shoot:195")
	proj.impacted.connect(_on_impact)
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd shoot:196")
	var host := actor.get_parent() if actor.get_parent() != null else actor
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd shoot:197")
	host.add_child(proj)
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd shoot:198")
	shots.append({"variant": proj.variant, "at": muzzle, "velocity": vel, "damage": dmg})
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd shoot:199")
	return proj


func _exclude() -> Array[RID]:
	var zzt := Time.get_ticks_usec()
	var out: Array[RID] = []
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd _exclude:204")
	out.append(actor.get_rid())
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd _exclude:205")
	for a: Node in actor.find_children("*", "Area3D", true, false):
		out.append((a as Area3D).get_rid())
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd _exclude:207")
	return out


## A shot that struck a body: the hit the swing would have made (the inn's witnesses and deeds read hit_dealt).
func _on_impact(hit_info: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var col: Variant = hit_info.get("collider", null)
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd _on_impact:213")
	if not (col is Hurtbox) or not is_instance_valid(col):
		return
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd _on_impact:215")
	var target := (col as Hurtbox).actor as RigActor
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd _on_impact:216")
	if target == null or target == actor or not is_instance_valid(target) or not is_instance_valid(actor):
		return
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd _on_impact:218")
	var at: Vector3 = hit_info.get("position", target.global_position)
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd _on_impact:219")
	var push := (target.global_position - actor.global_position) * Vector3(1, 0, 1)
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd _on_impact:220")
	var info := {
		attacker = actor, attacker_id = actor.actor_id, target = target, target_id = target.actor_id,
		zone = (col as Hurtbox).zone, bone = (col as Hurtbox).get_meta(&"bone", &""), point = at,
		local_point = target.global_transform.affine_inverse() * at, zone_gap = 0.0,
		from = actor.global_position, dir = push.normalized() if push.length() > 0.001 else Vector3.FORWARD, push = push,
		swing = &"thrust", heavy = false, family = &"ranged", kind = &"swing", style = actor.input_style,
		stance = actor.stance, from_back = false, damage = float(hit_info.get("damage", 20.0)),
		dtype = &"pierce" if archetype == BOW else &"burn", knock = 1.0, guard_break = false, poise = 1.0,
		riposte = false, clip_t = 0.0, ranged = true,
	}
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd _on_impact:230")
	var result := target.receive_hit(info)
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd _on_impact:231")
	info.result = result
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd _on_impact:232")
	actor.hits_log.append(info)
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd _on_impact:233")
	actor.hit_dealt.emit(info)
	zzt = LoadTrace.zz(zzt, "inn_discipline.gd _on_impact:234")
	hits.append({"target_id": target.actor_id, "zone": info.zone, "damage": info.damage, "result": result})
