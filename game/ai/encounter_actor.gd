class_name EncounterActor
extends RigActor
## A valley enemy (bandit, Ser Aldric, a recruit) on the shared combat stack: a RigActor whose swings are ActionFSM
## clips swept by the weapon's own Base..Tip segment, landing through RigActor.receive_hit on whoever they touch. So
## the hero's block arc, parry window, guard break, dodge i-frames, hit-stop, stagger and downed state answer an enemy
## blow exactly as they answer another player's.
##
## What differs from a walking RigActor:
##   - The encounter moves it (place()): patrols, strafing rings and leashes are AI decisions over open ground, so
##     the body is put where the brain says and never runs move_and_slide. It ticks through encounter_tick().
##   - Its own hurtboxes are off the physics layers: the hero's swings against valley enemies are resolved by the
##     encounter (armour, poise, loot, spar rules live there), and a second swept hit would count twice.
##   - Each attack row of data/ai/combat_enemies.json becomes the FSM's tuning for that swing (wind-up, active and
##     recovery in 60 fps frames over the weapon's profiles.json table), with the telegraph floor under it.
##   - The sweep tests the hurtboxes of the actors in `targets` with HitSweeper.contact (pure geometry on the boxes'
##     transforms), not a physics query: the encounter is also ticked by tests and captures between physics frames,
##     when the physics server's copy of a hurtbox is a frame old.

const SEG_SHIELD := &"shield"
const SEG_FOOT := &"foot"

var encounter_id := ""
var archetype := ""
var targets: Array = []            # RigActors this one may strike (the encounter fills it every tick)
var untouchable: Dictionary = {}   # RigActor -> true: getting up; a blow passes through it and nothing is reported
var spec: Dictionary = {}          # the attack in progress: {id, damage, poise, guard_break, kind, seg, ranged}
var base_table: Dictionary = {}    # the weapon's resolved third-person table
var shared_table: Dictionary = {}
var move_speed_now := 0.0          # set by the encounter: how fast it was moved this tick
var windup_clock := 0.0            # seconds the current wind-up has played
var last_windup_s := 0.0           # the length of the last wind-up that reached ACTIVE
var figure_height := 1.6875
var shield: Node3D = null
var overlay: Dictionary = {}       # bone -> Euler radians laid over the pose while no attack plays (alert, flee, yield)
var _lunge_dir := Vector3.ZERO
var _was_at := Vector3.INF         # where the last step left it: the legs play how it really moved, sideways and back too
var _went := Vector3.ZERO


func _init() -> void:
	between_ticks = false              # the encounter moves it every frame

var _lunge_left := 0.0


## Builds the body in its kit with its weapon in hand. `desc` is NpcAssembler.build_rig_desc(look).
func setup_fighter(desc: Dictionary, p_style: RigStyle, arch: String, tier: String, shield_kind: String, id: int, weapon_id := "") -> void:
	standalone = false
	archetype = arch
	ArmsWorn.strip(desc, arch, shield_kind)       # no second shield on his back, no dirk he does not fight with
	setup(desc, p_style, RigBake.material(), null, &"", id)
	collision_mask = 0                     # placed, never slid
	anim.walk = WalkStyle.of(null, id)
	for hb_v: Variant in _hurt_areas():
		(hb_v as Hurtbox).collision_layer = 0
	_hurt_rids.clear()
	figure_height = rig.height
	var mv := WeaponLoadoutController.get_moveset_profile(arch, "", not shield_kind.is_empty(), tier)
	var fam: StringName = &"" if arch == "unarmed" else (&"heavy" if int(mv.get("hands", 1)) >= 2 else &"blade")
	family = fam
	fsm.family = fam if fam != &"" else &"blade"       # (as RigActor.set_family: bare hands swing by the blade's clips)
	anim.family = fam
	# (items lane) the thing in his hand is his own kind of it: a pitchfork is fought with as a spear and looks like a fork
	weapon = WeaponMeshFactory.build_item(WeaponMeshFactory.model_of(weapon_id, arch) if weapon_id != "" else "", arch, tier) if arch != "unarmed" else null
	if weapon != null:
		rig.hold(&"weapon_r", weapon)
		ArmsWorn.hang(rig, [], weapon)
	if not shield_kind.is_empty():
		shield = WeaponKit.make_shield(shield_kind, tier)
		if shield != null:
			rig.hold(&"weapon_l", shield)
	anim.set_weapon_stance(StringName(String(mv.get("stance_id", "blade_1h"))))
	anim.on_floor = true
	CombatProfiles.bind(fsm, arch, &"tp", true)
	base_table = fsm.tuning
	shared_table = fsm.tuning_shared
	fsm.speed = 1.0
	fsm.stance_speed = 1.0                 # a stance must never shorten a telegraph
	input_style = &"simple"
	victor_kind = &"brawl"
	_pose(anim.evaluate(0.016))


func is_ranged() -> bool:
	return base_table.has("draw_full_f")


## Reach of the weapon in hand, capsule centre to tip, as profiles.json measured it.
func reach_m() -> float:
	var r: Variant = base_table.get("reach_m", null)
	return float(r) if r != null else 1.25


## Starts an attack. `p_spec`: {id, windup_s, active_s, recover_s, dir, heavy, damage, poise, guard_break, kind
## (&"swing" | &"shove"), seg (&"" weapon | SEG_SHIELD | SEG_FOOT), ranged}. False if the FSM is busy.
func begin(p_spec: Dictionary) -> bool:
	if is_down() or not (fsm.state in [ActionFSM.State.IDLE, ActionFSM.State.BLOCK]):
		return false
	var floor_s := CombatProfiles.telegraph_min_sec()
	var heavy := bool(p_spec.get("heavy", false))
	var ranged := bool(p_spec.get("ranged", false))
	if ranged and is_ranged():
		fsm.set_tuning(base_table, archetype + "|tp", shared_table, floor_s)
	else:
		var t := base_table.duplicate()
		t.erase("draw_full_f")
		t["profile"] = "tp"
		t["heavy" if heavy else "light"] = {
			# One frame over: the tick that starts the swing also plays its first frame, and the telegraph a player
			# sees must never be a frame short of the floor.
			"w": maxf(float(p_spec.get("windup_s", floor_s)), floor_s) * 60.0 + 1.0,
			"a": maxf(float(p_spec.get("active_s", 0.15)), 0.05) * 60.0,
			"r": maxf(float(p_spec.get("recover_s", 0.5)), 0.1) * 60.0,
		}
		fsm.set_tuning(t, archetype + "|tp|" + String(p_spec.get("id", "")), shared_table, floor_s)
	fsm.next_windup = 1.0
	fsm.stance_speed = 1.0
	if not fsm.begin_attack(StringName(String(p_spec.get("dir", "right"))), ranged and is_ranged(), heavy):
		return false
	spec = p_spec
	# combat-anim: the wind-up reads from the body alone (RigAnimator.telegraph): a two-handed fighter's or a
	# heavy blow's coil is the deep, slow, straining one.
	anim.telegraph = not (ranged and is_ranged())
	anim.telegraph_heavy = heavy or family == &"heavy"
	windup_clock = 0.0
	_lunge_left = 0.0
	return true


## Lets a drawn bow go (the arrow leaves when the FSM reaches ACTIVE).
func loose() -> void:
	fsm.release_attack()


## Is there nothing to fight for? Then the blade is in its scabbard, what is long on the back, a spear upright in the hand; when
## there is, they are drawn again with a reach of the hand, or at once for a blow or a guard (RigActor._put_away).
## `at_once`: they stood like that before anybody saw them.
func at_peace(on: bool, at_once := false) -> void:
	rests_arms = true
	anim.ready = not on
	if on and at_once and _sheathes() and not (weapon != null and is_instance_valid(weapon) and carried_in_hand(weapon)):
		rig.stowed = true
		anim.stowed = true


## A bare blade in the hand, for whoever looks (the row "nobody walks the square with a drawn blade").
func bares_blade() -> bool:
	return not dead and not rig.stowed and weapon != null and is_instance_valid(weapon) and String(weapon.get_meta(&"archetype", "")) in ArmsWorn.BLADES


func place(pos: Vector3, yaw: float) -> void:
	global_position = pos
	rotation.y = yaw
	face_yaw = yaw
	_prev_yaw = yaw


const STAND_FULL_M := 60.0          # as near as this whoever sees him sees him move in every frame
const STAND_FAR_S := 0.097          # further off ten times a second (ValleyResidents.pose_step)
const STAND_NONE_M := 400.0         # a man is no more than a few dots there
var stood := 0                      # how often he has been posed by stand_tick (tests)
var _stand_due := 0.0
var _stand_seen := false


## encounter_tick for a body that only stands at its place (a camp's captain, a levy in line, a serjeant at his post): it fights nobody and
## goes nowhere, so where no eye is on it, it lives on in longer breaths. Whoever turns to it finds it, in that same frame, as it should stand.
func stand_tick(dt: float) -> void:
	_stand_due += dt
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var to := global_position + Vector3.UP - cam.global_position if cam != null else Vector3.ZERO
	var far := to.length()
	# (seen: well past the picture's edge, 78 degrees off its middle)
	var seen := cam == null or far < 6.0 or (far < STAND_NONE_M and to.dot(-cam.global_basis.z) > 0.2 * far)
	var came := seen and not _stand_seen
	_stand_seen = seen
	var every := (0.0 if far <= STAND_FULL_M else STAND_FAR_S) if seen else ValleyResidents.OVERLOOKED_S
	if not came and _stand_due < every:
		return
	targets = []
	move_speed_now = 0.0
	stood += 1
	encounter_tick(_stand_due)
	if rig != null:
		rig.may_rest = true            # (nothing hangs on the drawn body of one who fights nobody)
	_stand_due = 0.0


## Water under him (set by whoever placed him in the world: func(world_pos) -> surface height, -INF dry). He is carried by
## the encounter, not by his own legs, so the encounter asks `afloat` where he is to be: over deep water he swims, no
## faster than a body can, with the hero's own strokes; dry, this is one test every eighth step.
var water_at := Callable()
const AFLOAT_M := 0.95                 # chest deep: his feet leave the bed
const SWIM_MPS := 2.1
var _wet_y := -INF
var _wet_ask := 0


func afloat(pos: Vector3, dt: float) -> Vector3:
	if not water_at.is_valid():
		return pos
	_wet_ask += 1
	if is_swimming or (_wet_ask + actor_id) % 8 == 0:
		_wet_y = float(water_at.call(pos))
	var bed := pos.y
	if not is_finite(_wet_y) or _wet_y - bed < (AFLOAT_M - 0.15 if is_swimming else AFLOAT_M) or is_down():
		is_swimming = false
		if _wet_s <= 0.0:
			return pos
		pos.y = move_toward(maxf(global_position.y, bed), bed, 2.0 * dt)      # his feet find the bed again
		return pos
	if not is_swimming:
		is_swimming = true
		_swim_info = {"armour_mass_kg": 0.0, "breath": 100.0, "max_breath": 100.0, "head_under": false}
	_swim_info["water_y"] = _wet_y
	var from := Vector2(global_position.x, global_position.z)
	var to := from + (Vector2(pos.x, pos.z) - from).limit_length(SWIM_MPS * SwimPose.push(stroke_ph, 0.0) * dt)
	return Vector3(to.x, maxf(bed, move_toward(global_position.y, _wet_y - 1.07, 2.0 * dt)), to.y)


## One step: clocks, the FSM, the pose, then the swept hit. Returns the metres the swing stepped forward (the
## encounter adds it to where it keeps the fighter).
func encounter_tick(dt: float) -> Vector3:
	if rig != null:
		rig.may_rest = false
	_clock += dt
	vitals.tick(dt, 1.0)
	_riposte = 0.0
	var was := fsm.state
	if fsm.state == ActionFSM.State.BLOCK:
		_block_t += dt
	fsm.tick(dt)
	if fsm.state == ActionFSM.State.WINDUP or (was == ActionFSM.State.WINDUP and fsm.state == ActionFSM.State.ACTIVE):
		windup_clock += dt
	var step := Vector3.ZERO
	if was == ActionFSM.State.WINDUP and fsm.state == ActionFSM.State.ACTIVE:
		last_windup_s = windup_clock
		_lunge_dir = Vector3(sin(rotation.y), 0.0, cos(rotation.y))
		_lunge_left = fsm.tuned_lunge_m() if not bool(spec.get("ranged", false)) else 0.0
	if fsm.state == ActionFSM.State.ACTIVE and _lunge_left > 0.0 and fsm.hitstop <= 0.0:
		# The step into the swing (profiles.json lunge_m), spread over the active frames, never into the target.
		var row := fsm.attack_frames()
		var per_s := fsm.tuned_lunge_m() / maxf(float(row.get("a", 6)) * ActionFSM.FRAME, 0.05)
		var d := minf(per_s * dt, _lunge_left)
		for t_v: Variant in targets:
			var t := t_v as RigActor
			if t != null and is_instance_valid(t):
				var gap := Vector2(t.global_position.x - global_position.x, t.global_position.z - global_position.z)
				if gap.length() < 0.95 and gap.normalized().dot(Vector2(_lunge_dir.x, _lunge_dir.z)) > 0.3:
					d = 0.0
		_lunge_left -= d
		step = _lunge_dir * d
		global_position += step
	if fsm.hitstop <= 0.0:
		if not _pending_react.is_empty():
			anim.hit_react(_pending_react[0], _pending_react[1])
			_pending_react = []
		_pending_knock = Vector3.ZERO
		var went := Vector3(global_position.x - _was_at.x, 0.0, global_position.z - _was_at.z) if _was_at != Vector3.INF else Vector3.ZERO
		if dt > 0.0 and went.length() < 1.0:
			_went = _went.lerp(went / dt, 1.0 - exp(-18.0 * dt))
		anim.speed = _went.length() if _went.length() > 0.06 else 0.0
		anim.local_vel = global_transform.basis.inverse() * _went
		anim.on_floor = true
		if is_swimming or _wet_s > 0.0:
			velocity = _went
			if is_swimming:
				_stroke(dt)
			_put_away(dt)
			_swim_look(dt)
			if is_swimming:
				anim.speed = 0.0
			else:
				velocity = Vector3.ZERO
		elif rig.wetness > 0.0:
			rig.soak(false, dt)
		if is_ranged():
			var draw := fsm.draw_amount() if (fsm.state == ActionFSM.State.WINDUP and bool(spec.get("ranged", false))) else 0.0
			anim.bow_draw_weight = draw
			if weapon != null and weapon.has_method(&"set_draw_amount"):
				weapon.call(&"set_draw_amount", draw)
		if rests_arms:
			_put_away(dt)
		_aim_along(dt)
		_pose(anim.evaluate(dt))
		_ease_over(dt)
	_was_at = global_position
	if downed_t >= 0.0:
		downed_t += dt
	_combat(dt)
	return step


## Whoever they were a moment ago stands in this body now (TownFighters: a townsman whose drawn figure was a CrowdRig): it
## starts in that figure's very pose and goes over into its own within TAKE_OVER_S.
const TAKE_OVER_S := 0.3
var _was_posed: Dictionary = {}        # bone -> Transform3D of the figure it took over from
var _was_body := Transform3D.IDENTITY
var _over_t := 0.0
var _over_s := TAKE_OVER_S


## `from` may be its own rig too: what it does next begins in the pose it has now (up from the ground, `secs` long).
func take_over(from: VoxelRig, secs := TAKE_OVER_S) -> void:
	_over_s = secs
	_was_body = from._body.transform
	_was_posed = {}
	for b: Variant in from.bones:
		_was_posed[b] = (from.bones[b] as Node3D).transform
	_over_t = 0.0
	if from != rig:
		_ease_over(0.0)


func _ease_over(dt: float) -> void:
	if _was_posed.is_empty():
		return
	_over_t += dt
	var k := smoothstep(0.0, _over_s, _over_t)
	if k >= 1.0 or fsm.is_attack() or is_down():
		_was_posed = {}
		return
	rig._body.transform = _was_body.interpolate_with(rig._body.transform, k)
	for b: Variant in _was_posed:
		var n := rig.bones.get(b) as Node3D
		if n != null:
			n.transform = (_was_posed[b] as Transform3D).interpolate_with(n.transform, k)


## A shield bash and a kick are the same FSM swing with the limb that strikes posed over the clip.
func _pose(pose: Dictionary) -> void:
	var seg := StringName(String(spec.get("seg", "")))
	if seg != &"" and fsm.is_attack() and fsm.clip != &"":
		var c := style.clip(fsm.clip)
		var w := maxf(float(c.get("windup", 0.2)), 0.001)
		var a1 := float((c.get("active", [w, w + 0.1]) as Array)[1])
		var D := PI / 180.0
		var k := clampf(fsm.clip_t / w, 0.0, 1.0)
		k = 1.0 - (1.0 - k) * (1.0 - k)                      # fast first, then held: readable early
		var u := clampf((fsm.clip_t - w) / maxf(a1 - w, 0.001), 0.0, 1.0)
		var back := clampf((fsm.clip_t - a1) / maxf(float(c.get("length", a1 + 0.3)) - a1, 0.001), 0.0, 1.0)
		var out := 1.0 - back
		if seg == SEG_SHIELD:
			# Shield arm cocked back at the shoulder, body turned behind it; then driven straight out.
			pose[&"upper_arm_l"] = Vector3(lerpf(-50.0 * k, -85.0, u) * out, lerpf(40.0 * k, -10.0, u) * out, 30.0 * k * (1.0 - u) * out) * D
			pose[&"lower_arm_l"] = Vector3(lerpf(-95.0 * k, -20.0, u) * out, 0.0, 0.0) * D
			pose[&"torso"] = Vector3(lerpf(-6.0 * k, 10.0, u) * out, lerpf(28.0 * k, -18.0, u) * out, 0.0) * D
			pose[&"upper_arm_r"] = Vector3(-20.0, 0.0, -14.0) * D
			pose[&"lower_arm_r"] = Vector3(-30.0, 0.0, 0.0) * D
		else:
			pose.erase(&"step_w")                 # the kick has the legs
			pose[&"upper_leg_r"] = Vector3(lerpf(-70.0 * k, -88.0, u) * out, 0.0, 0.0) * D
			pose[&"lower_leg_r"] = Vector3(lerpf(95.0 * k, 6.0, u) * out, 0.0, 0.0) * D
			pose[&"torso"] = Vector3(lerpf(-12.0 * k, -16.0, u) * out, 0.0, 0.0) * D
	if not overlay.is_empty() and not fsm.is_attack() and fsm.state != ActionFSM.State.STAGGER and not is_down():
		for b: Variant in overlay.keys():
			pose[b] = overlay[b]
	rig.set_pose(pose)


## Whether a player may kill him where he lies. The encounter says what becomes of its fallen (a companion or a hired blade gets
## up again; an outlaw is dead), so nobody, unless its spec says `mortal`: a townsman who was struck down.
var mortal := false


func finishable() -> bool:
	return mortal and super()


func _segment() -> Array:
	match StringName(String(spec.get("seg", ""))):
		SEG_SHIELD:
			var el := (rig.bones[&"lower_arm_l"] as Node3D).global_position
			var hand := rig.bones[&"hand_l"] as Node3D
			return [el, hand.global_transform * Vector3(0.0, -0.10, 0.10)]
		SEG_FOOT:
			var knee := (rig.bones[&"lower_leg_r"] as Node3D).global_position
			var foot := rig.bones[&"foot_r"] as Node3D
			return [knee, foot.global_transform * Vector3(0.0, -0.06, 0.12)]
	if weapon == null or not weapon.has_node(^"Base") or not weapon.has_node(^"Tip"):
		var h: Node3D = rig.bones[&"hand_r"]
		return [h.global_position, h.global_transform * Vector3(0, -0.12, 0.05)]
	return [(weapon.get_node(^"Base") as Node3D).global_position, (weapon.get_node(^"Tip") as Node3D).global_position]


func _fam_geom() -> Dictionary:
	if StringName(String(spec.get("seg", ""))) != &"":
		return WeaponKit.FAMILY[&"shield"]
	return WeaponKit.FAMILY.get(family if family != &"" else &"fist")


func _combat(_dt: float) -> void:
	if fsm.is_attack() and fsm.clip != &"" and fsm.hitstop <= 0.0 and not bool(spec.get("ranged", false)):
		var c := style.clip(fsm.clip)
		var a0 := float(c.active[0])
		var a1 := float(c.active[1])
		var t0 := fsm.clip_t_prev
		var t1 := fsm.clip_t
		if t1 > t0 and t1 > a0 and t0 < a1:
			if not _sweep_targets(maxf(t0, a0 - 0.0001), minf(t1, a1), a1):
				_pose_at(t1)
		_seg_prev = _segment()
	elif fsm.state == ActionFSM.State.WINDUP:
		_seg_prev = _segment()


## RigActor._sweep_substeps against the hurtboxes of `targets`: the blade's arc from clip time ta to tb in steps of at
## most about 4 cm of tip travel; on contact the body is posed at the contact time and hit-stop holds it there.
func _sweep_targets(ta: float, tb: float, a1: float) -> bool:
	var fam := _fam_geom()
	var radius := float(fam.radius)
	var seen: Dictionary = _hit_ids.get(fsm.swing_id, {})
	var cand: Array = []                  # [[actor, hurt areas, feet, head]]
	for t_v: Variant in targets:
		var t := t_v as RigActor
		if t == null or not is_instance_valid(t) or t == self or t.is_down() or seen.has(t):
			continue
		var tp := t.global_position
		if Vector2(tp.x - global_position.x, tp.z - global_position.z).length() > 4.0:
			continue
		cand.append([t, t._hurt_areas(), tp, tp + Vector3(0.0, 1.75, 0.0)])
	if cand.is_empty():
		return false
	var t_end := fsm.clip_t
	_pose_at(ta)
	var prev := _segment()
	_pose_at(tb)
	var now := _segment()
	var tip_travel := (prev[1] as Vector3).distance_to(now[1]) + (prev[0] as Vector3).distance_to(now[0]) * 0.5
	var n := clampi(int(ceil(tip_travel / 0.04)), 1, 32)
	substeps_log.append(n)
	if substeps_log.size() > 64:
		substeps_log = substeps_log.slice(32)
	var ct_prev := ta
	# As the hero's (RigActor._sweep_substeps): step by step only where the way comes near one of them.
	var live: Array = style.clip(fsm.clip).active
	var fine := 0 if way_known and n > 3 and tb - ta <= (float(live[1]) - float(live[0])) * TICK_PART else n
	if fine == 0 and not _comes_near(cand, seen, prev, now, radius):
		_pose_at(lerpf(ta, tb, float(n - 1) / n))
		_pose_at(tb)
		fsm.clip_t = t_end
		return false
	var i := 0
	while i < n:
		i += 1
		if i > fine:
			fine = mini(i - 1 + WAY_STRETCH, n)
			var ct_far := lerpf(ta, tb, float(fine) / n)
			_pose_at(ct_far)
			var far := _segment()
			if not _comes_near(cand, seen, prev, far, radius):
				if fine == n:
					_pose_at(lerpf(ta, tb, float(n - 1) / n))
					_pose_at(tb)
				i = fine
				prev = far
				ct_prev = ct_far
				continue
		var ct := lerpf(ta, tb, float(i) / n)
		_pose_at(ct)
		var seg := _segment()
		var hits := []
		var best_t := 2.0
		var primary_hb: Hurtbox = null
		for cd: Array in cand:
			if seen.has(cd[0]):
				continue
			# Cheap reject: the blade is nowhere near this body's column.
			var near := Geometry3D.get_closest_points_between_segments(seg[0], seg[1], cd[2], cd[3])
			if (near[0] as Vector3).distance_to(near[1]) > 0.62 + radius:
				continue
			var cc := HitSweeper.contact(cd[1], prev[0], prev[1], seg[0], seg[1], radius)
			if cc.is_empty():
				continue
			hits.append(cc)
			if float(cc.t) < best_t:
				best_t = float(cc.t)
				primary_hb = cc.hurtbox
		if not hits.is_empty():
			var tc := lerpf(ct_prev, ct, clampf(best_t, 0.0, 1.0))
			if primary_hb != null:
				tc = _refine_contact_pose(primary_hb, ct_prev, tc, tb, a1)
			_pose_at(tc)
			var cseg := _segment()
			for cc: Dictionary in hits:
				cc.point = _seg_hb_dist(cseg, cc.hurtbox as Hurtbox)[1]
			var landed := false
			for cc: Dictionary in hits:
				if _try_hit(cc, fam, cseg, null, prev):
					landed = true
			if landed:
				return true
			_pose_at(ct)
		prev = seg
		ct_prev = ct
	fsm.clip_t = t_end
	return false


## Whether the blade, between two places of it, can come as near to one of `cand` as _sweep_targets asks. On the straight way between them
## it is never nearer than half of what both places are off, less the way; and it may swing aside of that (RigActor.swings_aside).
func _comes_near(cand: Array, seen: Dictionary, from: Array, to: Array, radius: float) -> bool:
	var way := maxf((from[0] as Vector3).distance_to(to[0]), (from[1] as Vector3).distance_to(to[1]))
	var most := 0.62 + radius + swings_aside(from, to) * wide_mult
	for cd: Array in cand:
		if not seen.has(cd[0]):
			var a := Geometry3D.get_closest_points_between_segments(from[0], from[1], cd[2], cd[3])
			var b := Geometry3D.get_closest_points_between_segments(to[0], to[1], cd[2], cd[3])
			if ((a[0] as Vector3).distance_to(a[1]) + (b[0] as Vector3).distance_to(b[1]) - way) * 0.5 <= most:
				return true
	return false


## One blow on one body. Damage and poise are the attack row's (combat_enemies.json), times the zone the edge landed
## on; everything after that is the target's RigActor.receive_hit.
func _try_hit(r: Dictionary, fam: Dictionary, seg: Array, _space: PhysicsDirectSpaceState3D, prev_seg: Array = []) -> bool:
	var hb: Hurtbox = r.hurtbox
	var target := hb.actor as RigActor
	if target == null or target == self or target.is_down():
		return false
	var seen: Dictionary = _hit_ids.get(fsm.swing_id, {})
	if seen.has(target):
		return false
	if is_inside_tree() and get_world_3d() != null:
		var space := get_world_3d().direct_space_state
		var shoulder := (rig.bones[&"upper_arm_r"] as Node3D).global_position
		if space != null and HitSweeper.world_blocks(space, shoulder, r.point):
			return false
	seen[target] = true
	_hit_ids = {fsm.swing_id: seen}
	if untouchable.has(target):
		return false
	var shove := StringName(String(spec.get("kind", "swing"))) == &"shove"
	var ps: Array = prev_seg if not prev_seg.is_empty() else _seg_prev
	var travel: Vector3 = ((seg[1] as Vector3) - (ps[1] as Vector3)) if not ps.is_empty() else global_transform.basis.z
	var to_attacker := (global_position - target.global_position) * Vector3(1, 0, 1)
	var from_back := to_attacker.length() > 0.01 and target.global_transform.basis.z.dot(to_attacker.normalized()) < -0.707
	var dmg := float(spec.get("damage", 12.0)) * hb.multiplier()
	var counter := EncounterTuning.counter_mult(target, EncounterTuning.attack_age(fsm))   # P3: the hero caught mid-swing
	dmg *= counter
	var kb: Dictionary = CombatData.combat("feedback").get("knockback_mps", {})
	var knock_v := float(kb.get("shove", 3.4)) if shove else (float(fam.knock[1 if fsm.heavy else 0]) if fam.has("knock") else 1.2)
	var hp_before := target.hp
	var info := {
		attacker = self, attacker_id = actor_id, target = target, target_id = target.actor_id, zone = hb.zone,
		bone = &"",                                   # no disarm draw: the valley's loadout owns the hero's weapon
		point = r.point,
		local_point = target.global_transform.affine_inverse() * (r.point as Vector3),
		zone_gap = hb.signed_distance(r.point),
		from = global_position, dir = (travel if travel.length() > 0.001 else global_transform.basis.z).normalized(),
		push = (target.global_position - global_position) * Vector3(1, 0, 1),
		swing = fsm.dir, heavy = fsm.heavy, family = family, kind = &"shove" if shove else &"swing",
		style = &"simple", stance = stance, from_back = from_back,
		damage = dmg, dtype = "crush" if (shove or family == &"heavy") else "cut",
		knock = knock_v,
		guard_break = bool(spec.get("guard_break", false)),
		poise = float(spec.get("poise", 10.0)) * (EncounterTuning.counter_poise_mult() if counter > 1.0 else 1.0),
		riposte = false,
		clip_t = fsm.clip_t,
		counter = counter > 1.0,
		attack_id = String(spec.get("id", "")),
		encounter_id = encounter_id,
	}
	var result := target.receive_hit(info)
	info.result = result
	info.hp_lost = maxf(0.0, hp_before - target.hp)
	# A parried fighter's reel is the encounter's to set (ValleyCombatEncounters._report_blow: impact_feel.json
	# stagger.parry_s, one authority, P3); no generic recoil here first.
	if result != &"parried" and result != &"dodged" and result != &"dead":
		fsm.hitstop = _hitstop_for(result, fsm.heavy)
	hit_dealt.emit(info)
	return fsm.hitstop > 0.0


## A blow the encounter resolved against this fighter (the hero's swing, an arrow): the body reacts.
func react_hit(push: Vector3, strength: float) -> void:
	if is_down():
		return
	var local := global_transform.basis.inverse() * push
	anim.hit_react(local, strength)


# ---------- what he held falls from his hand ----------
const LET_GO_S := 0.24                 # he has begun to fall
const LIES_OVER_M := 0.015
var _lets_go: Tween = null
var _held_at := Transform3D.IDENTITY


func _topple(push: Vector3) -> void:
	super(push)
	if weapon == null or not is_instance_valid(weapon) or not weapon.is_inside_tree() or rig.stowed or is_swimming or weapon.has_meta(&"let_go"):
		return
	_lets_go = create_tween()
	_lets_go.tween_interval(LET_GO_S)
	_lets_go.tween_callback(_let_go.bind(push))


## It leaves the hand, turns over flat on its way down and lies beside him, pointing away from him.
func _let_go(push: Vector3) -> void:
	if weapon == null or not is_instance_valid(weapon) or not is_down() or not is_inside_tree():
		return
	_held_at = weapon.transform
	var from := weapon.global_transform
	weapon.set_meta(&"let_go", true)
	weapon.top_level = true                # still his (it goes when he does), no longer moved by his hand
	weapon.global_transform = from
	rig._hands_due = true
	var to := _lying(from, push)
	var h := maxf(from.origin.y - to.origin.y, 0.05)
	_lets_go = create_tween()
	_lets_go.tween_method(_falls.bind(from, to), 0.0, 1.0, sqrt(2.0 * h / 9.8))
	_lets_go.tween_method(_rocks.bind(to), 0.0, 1.0, 0.22)


func _falls(u: float, from: Transform3D, to: Transform3D) -> void:
	if weapon == null or not is_instance_valid(weapon):
		return
	var q := from.basis.get_rotation_quaternion().slerp(to.basis.get_rotation_quaternion(), smoothstep(0.0, 1.0, u))
	var at := from.origin.lerp(to.origin, u)
	at.y = lerpf(from.origin.y, to.origin.y, u * u)
	weapon.global_transform = Transform3D(Basis(q).scaled(to.basis.get_scale()), at)


func _rocks(u: float, to: Transform3D) -> void:
	if weapon == null or not is_instance_valid(weapon):
		return
	var tilt := sin(u * PI) * 0.07 * (1.0 - u * 0.5)
	weapon.global_transform = Transform3D(to.basis.rotated(to.basis.orthonormalized() * _long_axis(), tilt), to.origin + Vector3.UP * tilt * 0.3)


func _long_axis() -> Vector3:
	var a := Vector3.ZERO
	a[RangedArrowProjectile.local_box(weapon).size.max_axis_index()] = 1.0
	return a


func _lying(from: Transform3D, push: Vector3) -> Transform3D:
	var box := RangedArrowProjectile.local_box(weapon)
	var li := box.size.max_axis_index()
	var ti := box.size.min_axis_index()
	if li == ti:
		ti = (li + 1) % 3
	var hips := (rig.bones[&"hips"] as Node3D).global_position
	var fall := Vector3(push.x, 0.0, push.z)
	fall = fall.normalized() if fall.length() > 0.05 else -global_basis.z
	var side := Vector3(fall.z, 0.0, -fall.x)
	var hand := from.origin - hips
	hand.y = 0.0
	if side.dot(hand) < 0.0:
		side = -side
	# The end that was furthest from the grip points away from him.
	var c := box.get_center()
	var far := 1.0 if c[li] >= 0.0 else -1.0
	var l := (from.basis[li] * far)
	l.y = 0.0
	l = l.normalized() if l.length() > 0.2 else side
	l = (side * maxf(l.dot(side), 0.55) + fall * l.dot(fall) * 0.6).normalized()
	var size := from.basis.get_scale()
	var grip := hips + side * maxf(hand.dot(side), 0.42) + fall * hand.dot(fall)
	var mid := grip + l * absf(c[li]) * size[li]
	var half := box.size[li] * size[li] * 0.4
	var ya := _under(mid - l * half)
	var yb := _under(mid + l * half)
	var along := (Vector3(0.0, yb - ya, 0.0) + l * half * 2.0).normalized()
	var n := along.cross(Vector3.UP).cross(along).normalized()
	var b := Basis()
	b[li] = along * far
	b[ti] = n * (1.0 if from.basis[ti].y >= 0.0 else -1.0)
	var oi := 3 - li - ti
	b[oi] = b[(oi + 1) % 3].cross(b[(oi + 2) % 3])
	b = b.scaled_local(size)
	mid.y = (ya + yb) * 0.5
	mid += n * (box.size[ti] * size[ti] * 0.5 + LIES_OVER_M)
	return Transform3D(b, mid - b * c)


func _under(p: Vector3) -> float:
	var space := get_world_3d().direct_space_state
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, global_position.y + 1.2, p.z), Vector3(p.x, global_position.y - 2.0, p.z), HitSweeper.WORLD_LAYER))
	return (hit["position"] as Vector3).y if not hit.is_empty() else global_position.y


## Somebody has gone through his things: it does not lie there any more.
func weapon_taken() -> void:
	if weapon != null and is_instance_valid(weapon) and weapon.has_meta(&"let_go"):
		weapon.visible = false


func _take_up() -> void:
	if _lets_go != null:
		_lets_go.kill()
		_lets_go = null
	if weapon != null and is_instance_valid(weapon) and weapon.has_meta(&"let_go"):
		weapon.remove_meta(&"let_go")
		weapon.top_level = false
		weapon.transform = _held_at
		weapon.visible = true
		rig._hands_due = true


func revive(at: Vector3, yaw: float) -> void:
	_take_up()
	super(at, yaw)


## Topples and stays down (the encounter hides the body after the fall).
func fall(push: Vector3) -> void:
	if dead:
		return
	die(push)


## Back on the feet at full health (a leashed bandit that reset, Ser Aldric after a duel).
func stand_up(at: Vector3, yaw: float) -> void:
	revive(at, yaw)
	for hb_v: Variant in _hurt_areas():
		(hb_v as Hurtbox).collision_layer = 0
	spec = {}
