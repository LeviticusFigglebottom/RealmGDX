class_name VaultBow
extends Node
## A bow, a sling and a crossbow shoot in the Sunken Vault as they do everywhere: the draw is worth what BowDraw says, each
## shot is one out of the quiver (ArrowStock), it flies as RangedArrowProjectile and strikes the bones, the lodgers, the crypt
## and the Warden through DungeonBestiary's own doors. Nothing here has a number of its own. Until now a bow drawn in the
## vault loosed nothing. No wind down here, and nobody shoots from the saddle.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const MUZZLE_M := 0.55

var fight: VaultFight
var arrows: ArrowStock
var gear: PlayerGear:                    # (ArrowStock asks its gear for these two)
	get: return fight.dungeon.get(&"vault_gear") as PlayerGear
var host: Object:
	get: return fight
var loosed := 0
var _draw := 0.0
var _done := -1                          # the swing that has loosed
var _asked := -1
var _reload_t := 0.0
var _reload_s := 0.0


static func mount(p_fight: VaultFight) -> VaultBow:
	var b := VaultBow.new()
	b.fight = p_fight
	b.name = "VaultBow"
	p_fight.add_child(b)
	b.arrows = ArrowStock.new().bind(b)
	b.add_child(b.arrows)
	for part: DungeonBestiary in p_fight.foes.parts:
		part.combat_hit.connect(b._on_hit)
	return b


func _say(text: String) -> void:
	fight._tell(int(fight.dungeon.get(&"local_slot")), text, "")


func _on_hit(info: Dictionary) -> void:
	arrows.on_hit(info)
	var src := String(info.get("source", ""))
	if fight.feel != null and src in ["arrow", "bodkin", "bolt", "sling_stone"]:
		fight.feel.on_player_hit(info, {"archetype": "recurve_bow", "dir": info.get("hit_dir", Vector3.FORWARD)})


func _process(dt: float) -> void:
	tick(dt)


func tick(dt: float) -> void:
	var sl := int(fight.dungeon.get(&"local_slot"))
	var a := fight.fight_actor(sl)
	var pc := fight.fight_ctrl(sl)
	if a == null or a.fsm == null:
		return
	if fight.fight_archetype(sl) != "recurve_bow":
		if _draw > 0.0:
			_show(a, pc, 0.0)
		if pc != null and pc.ranged_aiming:
			pc.ranged_aiming = false
			pc.ranged_draw = 0.0
		return
	var fsm := a.fsm
	var model := GearHolds.model(a.weapon) if is_instance_valid(a.weapon) else ""
	var crossbow := model == "crossbow"
	if crossbow:
		_reload_t = maxf(0.0, _reload_t - dt)
	if a.anim != null:
		a.anim.wind_w = 1.0 - _reload_t / _reload_s if crossbow and _reload_t > 0.0 and _reload_s > 0.0 else 0.0
	var drawing := fsm.state == ActionFSM.State.WINDUP
	if drawing and fsm.swing_id != _asked:
		_asked = fsm.swing_id
		if not _has_shot(false) and fsm.feint():
			fsm.set_block(false)
			drawing = false
	if drawing and crossbow and _reload_t > 0.0 and fsm.feint():
		fsm.set_block(false)
		drawing = false
		_say(ScreenWords.w("valley.living.you_are_still_winding_the"))
	if drawing:
		if not crossbow:
			BowDraw.hold(a, dt)
		_show(a, pc, fsm.draw_amount() if not fsm.tuning.is_empty() else clampf(_draw + dt * 1.4, 0.0, 1.0))
	elif fsm.state in [ActionFSM.State.ACTIVE, ActionFSM.State.RECOVER] and fsm.swing_id != _done:
		_done = fsm.swing_id
		_loose(a, pc, sl, model)
	if pc != null:
		pc.ranged_aiming = drawing
		pc.ranged_draw = _draw if drawing else 0.0


func _show(a: RigActor, pc: PlayerController, amount: float) -> void:
	_draw = amount
	if a.anim != null:
		a.anim.bow_draw_weight = amount
	var seen: Variant = pc.vm.get(&"weapon") if pc != null and pc.vm != null and is_instance_valid(pc.vm) else null
	if is_instance_valid(seen) and (seen as Object).has_method(&"set_draw_amount"):
		(seen as Object).call(&"set_draw_amount", amount)


func _has_shot(spend: bool) -> bool:
	var g := gear
	var n := ArrowStock.left(g)
	if n < 0:
		return true
	if n == 0 or (spend and not ArrowStock.spend(g)):
		_say(ArrowStock.none_left(ArrowStock.feeds(g.in_hand().base_id)))
		return false
	return true


func _loose(a: RigActor, pc: PlayerController, sl: int, model: String) -> void:
	if not _has_shot(true):
		_show(a, pc, 0.0)
		return
	var lo := fight.fight_loadout(sl)
	var mv := lo.get_active_moveset()
	var crossbow := model == "crossbow"
	var draw := BowDraw.counted(_draw, crossbow)
	var speed := lerpf(12.0, 35.0, draw) if model == "sling" else BowDraw.speed_mps(draw, maxf(46.0, float(mv.get("projectile_speed_mps", 58.0))))
	var ray := fight.fight_aim_ray(sl)
	var fwd := (ray["forward"] as Vector3).normalized()
	var space := a.get_world_3d().direct_space_state
	var skip := fight.fight_shot_exclude(sl)
	var chest := a.global_position + Vector3(0.0, 1.20, 0.0)
	var at: Vector3 = AimSolver.aim_point(space, ray["origin"] as Vector3, fwd, skip, chest)["point"]
	var bare := fight.foes.sweep(ray["origin"] as Vector3, at)      # (the bones have no colliders: the crosshair on one is on him)
	if not bare.is_empty():
		at = bare["position"]
	elif pc != null and pc.lock != null and pc.aim_assist > 0.0:
		if pc.is_locked() and pc.view == &"tp":
			at = pc.lock.target_point()
		else:
			var row := pc.lock.soft_lock(get_tree(), ray["origin"] as Vector3, fwd, space, skip, LockOnTargeter.SOFT_LOCK_DEG * pc.aim_assist)
			if not row.is_empty():
				at = row["point"]
	var there := Vector3(at.x - chest.x, 0.0, at.z - chest.z)
	var face := there.normalized() if there.length() > 0.05 else Vector3(fwd.x, 0.0, fwd.z).normalized()
	var hand := AimSolver.clear_muzzle(space, chest, chest + face * clampf(there.length() - 0.3, 0.0, MUZZLE_M) + Vector3(0.0, 0.12, 0.0), skip)
	var vel := AimSolver.launch_velocity(hand, at, speed, RangedArrowProjectile.GRAVITY)
	if not crossbow:
		vel = BowDraw.astray(vel, BowDraw.stray_deg(draw, BowDraw.over_s(a.fsm), a.vitals.stamina), hash([a.actor_id, a.fsm.swing_id]))
	var p := RangedArrowProjectile.create_launched(hand, vel, "sling_stone" if model == "sling" else ("bolt" if crossbow else "arrow"),
			String(lo.get_active_loadout().get("material_tier", "steel")), snappedf(float(mv.get("base_damage", 28.0)) * BowDraw.damage_mult(draw), 0.1),
			float(mv.get("armor_pierce", 0.25)), a.actor_id)
	p.poise = BowDraw.poise(a.fsm, draw)
	p.exclude_rids.append_array(skip)
	fight.dungeon.add_child(p)
	if is_instance_valid(a.weapon):
		p.show_from(a.weapon.global_position)
	loosed += 1
	var shooter := gear.in_hand() if gear != null else null
	var winding := float(WeaponLoadoutController.get_weapon_entry(shooter.base_id).get("reload", 0.0)) if shooter != null else 0.0
	if winding > 0.0:
		_reload_t = winding
		_reload_s = winding
	_show(a, pc, 0.0)
