class_name DungeonFight
extends RefCounted
## The hero's melee swing against whatever answers get_lock_on_candidates / apply_player_melee_hit (DungeonBestiary,
## ValleyCombatEncounters): one component for the valley (its barrow and its open world) and the Sunken Vault
## (docs/prod/scenes/DUNGEON_FIGHT.md). Moved out of LivingValley unchanged (lane scenes, round seven): the target
## pick, the swing's two halves (begin: combo step, whoosh, trail, lunge; land: the blow, its feel, hit-stop), and the
## strike host that joins them on the blade's contact (MeleeContact).
##
## Every number comes from where it came before: data/combat/profiles.json through CombatProfiles, the weapon's
## moveset, impact_feel.json through CombatFeelHooks. This file owns none (combat-feel owns the profiles).
##
## The scene supplies a host (any Object) answering, per player slot:
##   fight_actor(slot) -> RigActor            fight_ctrl(slot) -> PlayerController (may be null)
##   fight_loadout(slot) -> WeaponLoadoutController
##   fight_foes(slot) -> Object (null: nobody to fight)
##   fight_profile(slot) -> String ("fp"/"tp")  fight_archetype(slot) -> String
##   fight_aim_ray(slot) -> {origin, forward}  fight_shot_exclude(slot) -> Array[RID]
##   fight_feel(slot) -> CombatFeelHooks or null (one per scene: the owning slot's, null for others)
##   fight_trail(slot) -> WeaponTrailVfx or null  fight_weapons(slot) -> [view-model weapon, world weapon]
##   fight_combat_sys() -> CombatSys or null    fight_audio(slot) -> WorldAudioBridge or null
##   fight_hitstop(slot, seconds)              (the scene's own freeze, when no CombatFeelHooks takes the blow)
## and, where a blow may break the place itself (SiteBreak), also:
##   fight_things(slot, reach) -> row of the nearest door, crate or barrel before him, {} = none
##   fight_break(slot, row, weapon id, swing dir, heavy, point) -> {bites, broken, ...}
## State is per slot (swing in flight, its contact record, the last swing's report).

const LUNGE_TO_FOE_M := 0.3
const LANCE_STOP_MS := 150

var host: Object = null
var _slots: Dictionary = {}          # slot -> {ctx, rec, resolved, last}


func _init(p_host: Object = null) -> void:
	host = p_host


func _st(slot: int) -> Dictionary:
	if not _slots.has(slot):
		_slots[slot] = {"ctx": {}, "rec": {}, "resolved": -1, "last": {}}
	return _slots[slot]


## The last swing's report for `slot` (the same dictionary each time: callers may write into it).
func last_of(slot: int) -> Dictionary:
	return _st(slot).last


func set_last(slot: int, d: Dictionary) -> void:
	_st(slot).last = d


func swing_ctx(slot: int) -> Dictionary:
	return _st(slot).ctx


func swing_rec(slot: int) -> Dictionary:
	return _st(slot).rec


func last_swing_id_resolved(slot: int) -> int:
	return int(_st(slot).resolved)


func set_last_swing_id_resolved(slot: int, id: int) -> void:
	_st(slot).resolved = id


## Which target a swing reaches: inside the weapon's reach (capsule centre to tip, plus the target's radius), inside
## the swing arc in front of the hero, and with no wall between (HitSweeper). The locked target wins when it
## qualifies; otherwise the nearest. {} = the swing hits air.
func pick_target(slot: int, reach: float, arc_cos: float) -> Dictionary:
	var foes: Variant = host.call(&"fight_foes", slot)
	var actor: RigActor = host.call(&"fight_actor", slot)
	if actor == null or foes == null:
		return {}
	var ctrl: PlayerController = host.call(&"fight_ctrl", slot)
	var hero := actor.global_position
	var chest := hero + Vector3(0.0, 1.10, 0.0)
	# Where the blade goes: the way the body points during its strike (the aim, before that).
	var striking := actor.fsm != null and actor.fsm.state == ActionFSM.State.ACTIVE
	var yaw := actor.rotation.y if striking else actor.face_yaw
	var face := Vector3(sin(yaw), 0.0, cos(yaw))
	var fp := ctrl != null and ctrl.view == &"fp"
	if fp:
		var cf: Vector3 = (host.call(&"fight_aim_ray", slot) as Dictionary)["forward"]
		cf.y = 0.0
		if cf.length_squared() > 0.0001:
			face = cf.normalized()
	var space: PhysicsDirectSpaceState3D = actor.get_world_3d().direct_space_state if actor.is_inside_tree() else null
	var locked_id := ctrl.lock.target_id if (ctrl != null and ctrl.lock != null) else ""
	if actor.saddle != null:
		face = actor.saddle.strike_face()        # down to the side he cuts at, not where the horse goes
	var sight_excl: Array[RID] = host.call(&"fight_shot_exclude", slot)
	var best: Dictionary = {}
	var best_d := INF
	var edge := Blood.way_of(String(host.call(&"fight_archetype", slot))) in ["cut", "chop", "pierce"]
	var beset := false
	var fallen: Array[Dictionary] = []
	for row_v: Variant in foes.get_lock_on_candidates(slot, false):
		var row: Dictionary = row_v
		var lying := bool(row.get("lying", false))      # one who lies at his mercy: nothing locks him, an edge may meet him
		if not bool(row.get("valid", false)) and not (lying and edge):
			continue
		var feet: Vector3 = row.get("feet", row["point"])
		var to := Vector3(feet.x - hero.x, 0.0, feet.z - hero.z)
		var dist := to.length()
		beset = beset or (bool(row.get("aggro", false)) and not lying and dist < 2.6)
		if dist > reach + float(row.get("radius", 0.45)):
			continue
		if absf(feet.y - hero.y) > 1.8:
			continue
		if dist > 0.25 and (to / dist).dot(face) < arc_cos:
			continue
		# (the target's own radius is its body, not a wall: a yard's straw men are drawn and collided as world)
		if space != null and HitSweeper.world_blocks(space, chest, row["point"] as Vector3, sight_excl, float(row.get("radius", 0.45))):
			# (over the edge of a table the arm still reaches one who lies behind it: the blade comes down from before his breast)
			var over := hero + Vector3(0.0, 1.45, 0.0) + face * minf(0.55, dist * 0.6)
			if not lying or HitSweeper.world_blocks(space, chest, over, sight_excl) \
					or HitSweeper.world_blocks(space, over, row["point"] as Vector3, sight_excl, float(row.get("radius", 0.45))):
				continue
		if lying:
			fallen.append(row)
			continue
		if String(row["id"]) == locked_id:
			return row
		# Somebody who has no part in it (a `bystander` row) is met only where no foe is.
		var aside := bool(row.get("bystander", false))
		if not best.is_empty() and aside != bool(best.get("bystander", false)):
			if aside:
				continue
			best_d = INF
		if dist < best_d:
			best_d = dist
			best = row
	# A foe on his feet is always met first; after him the one on the ground whom he means (RigActor.pick_fallen).
	if not fallen.is_empty() and (best.is_empty() or bool(best.get("bystander", false))):
		var who := actor.pick_fallen(beset)
		for row: Dictionary in fallen:
			if row.get("node") == who:
				return row
	return best


## One swing begun and landed in one call (tools and tests that have no swing playing).
func perform_swing(slot: int, heavy: bool) -> Dictionary:
	var sw := begin_swing(slot, heavy)
	if sw.is_empty():
		return {"hit": false}
	var row := pick_target(slot, float(sw["reach"]), float(sw["arc_cos"]))
	return land_swing(slot, sw, row, (row.get("point", Vector3.ZERO) as Vector3) if not row.is_empty() else Vector3.ZERO)


## RigActor.strike_host: one physics tick of the hero's strike. The whoosh, the trail and the step in belong to the
## first tick; the damage, the hit-stop and everything the blow feels like wait for the steel.
func on_strike(slot: int, actor: RigActor, t0: float, t1: float, a1: float) -> void:
	var st := _st(slot)
	var fsm := actor.fsm
	if fsm.swing_id != int(st.resolved):
		st.resolved = fsm.swing_id
		st.ctx = begin_swing(slot, fsm.heavy)
		st.rec = MeleeContact.record(fsm.swing_id, fsm.heavy)
	var ctx: Dictionary = st.ctx
	var rec: Dictionary = st.rec
	if ctx.is_empty() or int(rec.get("swing_id", -1)) != fsm.swing_id or bool(rec["landed"]) or bool(rec["over"]):
		return
	var row := pick_target(slot, float(ctx["reach"]), float(ctx["arc_cos"]))
	if row.is_empty() and actor.saddle == null and host.has_method(&"fight_things"):
		row = host.call(&"fight_things", slot, float(ctx["reach"]))      # nobody there: the door, the crate
	var ctrl: PlayerController = host.call(&"fight_ctrl", slot)
	# (From the saddle a cut goes down to the side, not to the crosshair: the body's own blade says when, in either view.)
	var fp := ctrl != null and is_instance_valid(ctrl) and ctrl.view == &"fp" and actor.saddle == null
	if MeleeContact.step(actor, rec, row, t0, t1, a1, fp):
		var last: Dictionary = st.last
		last["contact_gap_m"] = float(rec["gap"])
		last["contact_clip_t"] = float(rec["ct"])
		if not row.is_empty():
			var t_feet: Vector3 = row.get("feet", row["point"])
			var off := Vector2(t_feet.x - actor.global_position.x, t_feet.z - actor.global_position.z)
			last["contact_dist_m"] = off.length()
			last["contact_off_deg"] = rad_to_deg(angle_difference(actor.rotation.y, atan2(off.x, off.y)))
		if row.has("thing"):
			land_on_thing(slot, ctx, row, rec["point"] as Vector3)
		else:
			land_swing(slot, ctx, row, rec["point"] as Vector3)


## The blow meets wood: what it does to it is the host's (SiteBreak), how it feels is any blow's on wood. One that does
## not bite is thrown back as a shield throws it.
func land_on_thing(slot: int, sw: Dictionary, row: Dictionary, contact: Vector3) -> Dictionary:
	var actor: RigActor = host.call(&"fight_actor", slot)
	var feel: CombatFeelHooks = host.call(&"fight_feel", slot)
	var mv: Dictionary = sw["mv"]
	var heavy := bool(sw["heavy"])
	var res: Dictionary = host.call(&"fight_break", slot, row, String(mv.get("weapon_id", "")), StringName(sw["swing_dir"]), heavy, contact)
	var bites := bool(res.get("bites", false))
	actor.notify_contact(&"hit" if bites else &"blocked", contact, String(row["id"]))
	var face := Vector3(sin(actor.face_yaw), 0.0, cos(actor.face_yaw))
	if feel != null:
		feel.on_player_hit({"hit": true, "blocked": not bites, "impact_material": "wood", "spark_pos": contact, "defeated": bool(res.get("broken", false))},
			{"archetype": String(sw["arch"]), "weapon_id": String(mv.get("weapon_id", "")), "heavy": heavy, "dir": face, "swing_dir": Vector3.UP})
	else:
		host.call(&"fight_hitstop", slot, 0.06)
		actor.fsm.hitstop = 0.06
	var last: Dictionary = _st(slot).last
	last["hit"] = false                    # (no foe was struck)
	last["thing"] = String(row["id"])
	last["thing_blow"] = res
	return res


## A couched lance has gone home (SaddleFight): the same blow, feel and all, at the speed she came. `mult`: what the charge
## is worth; `poise`: what it takes from his footing (18 = one light blow).
func land_lance(slot: int, row: Dictionary, contact: Vector3, mult: float, poise: float) -> Dictionary:
	var actor: RigActor = host.call(&"fight_actor", slot)
	var ctx := begin_swing(slot, true, true)
	if ctx.is_empty() or actor == null:
		return {"hit": false, "target_id": "", "damage": 0.0}
	var mv: Dictionary = ctx["swing_mv"]
	mv["dmg_mult"] = mult
	mv["guard_break"] = true
	ctx["swing_dir"] = &"thrust"
	ctx["reach"] = 5.0
	ctx["lance"] = true
	var tuned: Dictionary = (ctx["tuned"] as Dictionary).duplicate(true)
	tuned["poise"] = {"light": poise, "heavy": poise}
	tuned["arc_deg"] = 200.0
	tuned["hitstop_ms"] = {"light": LANCE_STOP_MS, "heavy": LANCE_STOP_MS}
	ctx["tuned"] = tuned
	return land_swing(slot, ctx, row, contact)


## A swing's first half: the combo step, the whoosh, the trail, the step in. Reach, the hit cone, the lunge, poise
## damage and hit-stop come from data/combat/profiles.json for the weapon and the view; walls block it. {} = no
## weapon or nobody to fight.
func begin_swing(slot: int, heavy: bool, lance := false) -> Dictionary:
	var actor: RigActor = host.call(&"fight_actor", slot)
	var loadout: WeaponLoadoutController = host.call(&"fight_loadout", slot)
	if actor == null or loadout == null or host.call(&"fight_foes", slot) == null:
		return {}
	var ctrl: PlayerController = host.call(&"fight_ctrl", slot)
	var mv := loadout.get_active_moveset()
	var step := loadout.advance_combo()
	CombatSysLiveBridge.swing(host.call(&"fight_combat_sys"), slot, heavy, step)
	var swing_mv := mv.duplicate(true)
	swing_mv["dmg_mult"] = float(step.get("dmg_mult", 1.0)) * (1.35 if heavy else 1.0)
	# (combat-feel) a family whose listed damage is its missile's strikes for less with the wood: profiles.json `blow`
	var blow_x: Dictionary = CombatProfiles.family_extras(String(host.call(&"fight_archetype", slot)), String(host.call(&"fight_profile", slot))).get("blow", {})
	swing_mv["dmg_mult"] = float(swing_mv["dmg_mult"]) * float(blow_x.get("damage_mult", 1.0))
	var swing_dir := StringName(String(step.get("direction", "right")))
	if actor.fsm != null and actor.fsm.is_attack():
		swing_dir = actor.fsm.dir           # the cut the body is playing
	if actor.input_style == &"directional":
		# combat.style = directional: the side matters (input_modes direction_bias; a foe's guard must meet it).
		var wid := String(mv.get("weapon_id", ""))
		var kin := StringName(String(CombatData.weapon(wid).get("family", mv.get("audio_family", "blade")))) if wid != "" else StringName(String(mv.get("audio_family", "blade")))
		swing_mv["dmg_mult"] = float(swing_mv["dmg_mult"]) * CombatData.direction_bias(kin, swing_dir)
		swing_mv["style"] = "directional"
		swing_mv["swing"] = String(swing_dir)
		swing_mv["windup_s"] = actor.fsm.windup_sec()

	var trail: WeaponTrailVfx = host.call(&"fight_trail", slot)
	if trail != null and is_instance_valid(trail):
		var weapons: Array = host.call(&"fight_weapons", slot)
		var vm_w: Variant = weapons[0]
		var in_hand := ctrl != null and is_instance_valid(ctrl) and ctrl.first_person_picture() and is_instance_valid(vm_w)
		trail.near_fade = WeaponTrailVfx.NEAR_FADE_HAND if in_hand else WeaponTrailVfx.NEAR_FADE_WORLD
		trail.lens = ctrl.cam if in_hand else null      # first person: the ribbon is laid out where the drawn blade is seen
		var steel: Variant = vm_w if in_hand else weapons[1]
		if is_instance_valid(steel):
			trail.attach_to_weapon(steel)      # the one this view shows
		trail.begin_swing(swing_mv.get("trail_color", WeaponTrailVfx.TRAIL_PRESETS["steel"]) as Color)
	if ctrl != null and ctrl.vm != null and is_instance_valid(ctrl.vm):
		ctrl.vm.trigger_swing_impulse(swing_dir, heavy)
	if swing_dir == &"thrust":
		swing_mv["dmg_mult"] = float(swing_mv["dmg_mult"]) * WeaponLoadoutController.point_mult(String(mv.get("weapon_id", "")))
	var prof := String(host.call(&"fight_profile", slot))
	var arch := String(host.call(&"fight_archetype", slot))
	var feel: CombatFeelHooks = host.call(&"fight_feel", slot)
	var audio: WorldAudioBridge = host.call(&"fight_audio", slot)
	if feel != null:
		feel.on_swing_start(arch, heavy, actor.global_position + Vector3(0.0, 1.2, 0.0), String(mv.get("weapon_id", "")))
	elif audio != null and is_instance_valid(audio):
		audio.on_weapon_swing(StringName(String(swing_mv.get("audio_family", "blade"))), actor.global_position, heavy, slot, actor.actor_id)
	var tuned := CombatProfiles.resolve(CombatProfiles.held_key(arch, String(mv.get("weapon_id", ""))), prof)
	var rules := CombatProfiles.view_rules(prof)
	var reach := float(mv.get("reach_m", 1.0)) + float(CombatProfiles.doc().get("reach_offset_m", 0.55))
	if tuned.get("reach_m", null) != null:
		reach = float(tuned["reach_m"])
	if swing_dir == &"thrust" and tuned.get("thrust_reach_m", null) != null:
		reach = float(tuned["thrust_reach_m"])     # a thrust reaches farther than a cut (measure_weapon_reach.gd)
	reach += float(rules.get("forgiveness_capsule_m", 0.0))
	# Third person: the hero steps into the swing (lunge_m) during ACTIVE; half of that step is reach.
	var lunge := float(tuned.get("lunge_m", 0.0)) if prof == "tp" else 0.0
	reach += lunge * 0.5
	# B2 skills (cloud X): a trained hand reaches a little farther (RigActor.skill_mods, bounded by WeaponSkills).
	var skill_reach := float(actor.skill_mods.get("reach_add_m", 0.0))
	reach += skill_reach
	var arc_cos := cos(deg_to_rad(float(tuned.get("arc_deg", 120.0)) * 0.5))
	var row := pick_target(slot, reach, arc_cos)
	var last := {"hit": false, "skill_reach_add_m": skill_reach, "reach_m": reach, "arc_deg": float(tuned.get("arc_deg", 120.0)), "lunge_m": 0.0, "heavy": heavy, "profile": prof, "archetype": arch, "target_id": ""}
	_st(slot).last = last
	# The step in: the full lunge at air, less when the target is already close (never into its body). It is an
	# impulse on the actor's own knock channel (about 0.19 m per m/s), so walls and ledges stop it as usual.
	if lunge > 0.0 and actor.is_on_floor() and not actor.is_riding():
		var step_m := lunge
		if not row.is_empty():
			var t_feet: Vector3 = row.get("feet", row["point"])
			var gap := Vector2(t_feet.x - actor.global_position.x, t_feet.z - actor.global_position.z).length()
			# A foe at the edge of reach draws the hero a little further in: the steel must meet the body.
			step_m = clampf(gap - float(row.get("radius", 0.45)) - 0.55, 0.0, lunge + LUNGE_TO_FOE_M)
		if step_m > 0.01:
			actor.knock += Vector3(sin(actor.face_yaw), 0.0, cos(actor.face_yaw)) * (step_m / 0.19)
			last["lunge_m"] = step_m
	var ctx := {"heavy": heavy, "mv": mv, "swing_mv": swing_mv, "swing_dir": swing_dir, "tuned": tuned, "prof": prof, "arch": arch,
		"reach": reach, "arc_cos": arc_cos}
	if actor.saddle != null and not lance:
		actor.saddle.on_swing(ctx)
	return ctx


## cloud SK: a long weapon's point-blank damage multiplier (profiles.json point_blank) eased by the tree's
## "<family>.close_add" for the weapon in hand (e.g. polearm Short Grip), never past 1.
static func point_blank_mult(p_host: Object, slot: int, base_mult: float) -> float:
	return minf(1.0, base_mult + SkWeaponFx.fx(p_host, slot, ".close_add"))


## A swing's second half: the blow lands on `row` (a lock-on candidate; {} = air) with the edge at `contact`.
func land_swing(slot: int, sw: Dictionary, row: Dictionary, contact: Vector3) -> Dictionary:
	if row.is_empty():
		return {"hit": false, "target_id": "", "damage": 0.0, "hit_stop_ms": 0}
	var actor: RigActor = host.call(&"fight_actor", slot)
	var feel: CombatFeelHooks = host.call(&"fight_feel", slot)
	var last: Dictionary = _st(slot).last
	var heavy := bool(sw["heavy"])
	var mv: Dictionary = sw["mv"]
	var swing_mv: Dictionary = sw["swing_mv"]
	var swing_dir: StringName = sw["swing_dir"]
	var tuned: Dictionary = sw["tuned"]
	var prof := String(sw["prof"])
	var arch := String(sw["arch"])
	var reach := float(sw["reach"])
	var kind := "heavy" if heavy else "light"
	var hit_stop_ms := int((tuned.get("hitstop_ms", {}) as Dictionary).get(kind, mv.get("hit_stop_ms", 60)))
	var hero := actor.global_position
	var feet: Vector3 = row.get("feet", row["point"])
	var to := Vector3(feet.x - hero.x, 0.0, feet.z - hero.z)
	var dist := to.length()
	var dir := to / dist if dist > 0.01 else Vector3(sin(actor.face_yaw), 0.0, cos(actor.face_yaw))
	# Family rules: a dagger in the back doubles, a polearm point-blank halves (spec 4.3 C and D).
	var extras := CombatProfiles.family_extras(arch, prof)
	if extras.has("backstab"):
		var bs: Dictionary = extras["backstab"]
		var t_face := Vector3(sin(float(row.get("yaw", 0.0))), 0.0, cos(float(row.get("yaw", 0.0))))
		var sb := short_blade_rule(_book(), slot, row, t_face.dot(dir), bs)   # cloud SK: the short-blade tree
		var bond := float(actor.skill_mods.get("backstab_mult", 1.0)) if bool(sb["backstab"]) else 1.0   # X: Vespera's bond
		swing_mv["dmg_mult"] = float(swing_mv["dmg_mult"]) * float(sb["mult"]) * bond
		last["backstab"] = bool(sb["backstab"])
		last["finish"] = bool(sb["finish"])
	if extras.has("point_blank") and not sw.has("lance"):      # (a couched lance is never too near)
		var pb: Dictionary = extras["point_blank"]
		if dist < float(pb.get("within_m", 1.0)):
			# cloud SK: <family>.close_add (e.g. polearm Short Grip) eases the point-blank penalty, never past 1.
			var pb_mult := point_blank_mult(host, slot, float(pb.get("damage_mult", 0.5)))
			swing_mv["dmg_mult"] = float(swing_mv["dmg_mult"]) * pb_mult
			last["point_blank_mult"] = pb_mult
	if tuned.has("poise"):
		swing_mv["poise_damage"] = float((tuned["poise"] as Dictionary).get(kind, 14)) / 18.0
	# P3: a blow on a reeling enemy (parried, guard broken, poise broken) or inside the parry's riposte window is a
	# riposte: it hits harder and breaks more poise (data/combat/impact_feel.json riposte).
	var feel_ctx := feel.riposte_context(row) if feel != null else {}
	if bool(feel_ctx.get("riposte", false)):
		swing_mv["riposte"] = true                 # cloud SK: the foes read it (<family>.riposte_through_guard)
		swing_mv["dmg_mult"] = float(swing_mv["dmg_mult"]) * float(feel_ctx.get("damage_mult", 1.0))
		swing_mv["poise_damage"] = float(swing_mv.get("poise_damage", 1.0)) * float(feel_ctx.get("poise_mult", 1.0))
	swing_mv["hit_stop_ms"] = hit_stop_ms
	# B2 skills (cloud X): the trained hand breaks more poise and finds the gaps in armour (RigActor.skill_mods).
	var sk: Dictionary = actor.skill_mods
	swing_mv["poise_damage"] = float(swing_mv.get("poise_damage", 1.0)) * float(sk.get("poise_mult", 1.0))
	swing_mv["armor_pierce"] = clampf(float(swing_mv.get("armor_pierce", 0.10)) + float(sk.get("pierce_add", 0.0)), 0.0, 0.90)
	last["skill_poise_mult"] = float(sk.get("poise_mult", 1.0))
	last["skill_pierce_add"] = float(sk.get("pierce_add", 0.0))
	# The reach, arc and wall test above already chose: the foes are told which target, and the same resolved reach
	# and arc, so the two can never disagree.
	swing_mv["target_id"] = String(row["id"])
	swing_mv["reach_total_m"] = reach
	swing_mv["arc_deg"] = float(sw.get("arc_deg", tuned.get("arc_deg", 120.0)))
	swing_mv["contact_point"] = contact
	swing_mv["heavy"] = heavy
	swing_mv["intent"] = intent_of(host.call(&"fight_ctrl", slot), String(row["id"]), heavy, actor.fsm.swing_id, Blood.way_of(arch), arch)
	var foes: Variant = host.call(&"fight_foes", slot)
	var res: Dictionary = foes.apply_player_melee_hit(hero + Vector3(0.0, 1.10, 0.0), dir, swing_mv, hero, slot)
	if bool(res.get("hit", false)):
		# The rig's contact beat (P2 combat-anim), on the frame the blow is decided, with what it met.
		var contact_res := &"hit"
		if bool(res.get("guard_broken", false)):
			contact_res = &"guard_break"
		elif bool(res.get("blocked", false)):
			contact_res = &"blocked"
		elif bool(res.get("defeated", false)):
			contact_res = &"killed"
		var contact_at: Vector3 = res.get("spark_pos", feet + Vector3(0.0, 1.1, 0.0))
		actor.notify_contact(contact_res, contact_at, String(res.get("target_id", "")))
		if feel != null:
			# Hit-stop (both sides hold the frame, spec 4.4 item 4), kick, shake, impact VFX, layered audio, knockback
			# and the target bar's word, by the weight of the blow (data/combat/impact_feel.json).
			var side := {"right": -1.0, "left": 1.0}.get(String(swing_dir), 0.0) as float
			var face := Vector3(sin(actor.face_yaw), 0.0, cos(actor.face_yaw))
			var fr := feel.on_player_hit(res, {"archetype": arch, "weapon_id": String(mv.get("weapon_id", "")), "heavy": heavy, "riposte": bool(feel_ctx.get("riposte", false)),
				"dir": dir, "swing_side": side, "swing_dir": face.cross(Vector3.UP) * side if side != 0.0 else Vector3.UP})
			last["feel"] = fr
			last["riposte"] = bool(feel_ctx.get("riposte", false))
		else:
			var hs := clampf(float(hit_stop_ms) / 1000.0, 0.02, 0.16)
			host.call(&"fight_hitstop", slot, hs)
			if actor.fsm != null:
				actor.fsm.hitstop = hs            # the attacker freezes too (spec 4.4 item 4)
	last["hit"] = bool(res.get("hit", false))
	last["target_id"] = String(res.get("target_id", ""))
	last["hit_stop_ms"] = hit_stop_ms
	if actor.saddle != null and actor.fsm.is_attack() and not sw.has("lance"):
		actor.saddle.on_landed(res)
	last["bound"] = SpellBinding.on_blow(host, slot, res, dir)   # cloud SK magic: the spell bound to the blade
	return res


## What the hero did, told with every blow of his (apply_player_melee_hit `moveset.intent`, combat_hit `intent`), so that whoever
## stands for a townsman can say whether it was meant: {locked: on this very one, by the button, heavy, swing: the swing's
## number (one swing is one deed, however many it meets), way: cut | chop | pierce | crush | "" (Blood.way_of), fists}.
static func intent_of(ctrl: PlayerController, target_id: String, heavy: bool, swing: int, way: String, arch: String) -> Dictionary:
	var on := ctrl != null and is_instance_valid(ctrl) and ctrl.lock != null and ctrl.lock.target_id != "" and ctrl.lock.target_id == target_id
	return {"locked": on, "heavy": heavy, "swing": swing, "way": way, "fists": arch == "unarmed"}


# ------------------------------------------------------------------ cloud SK: the short-blade tree

## The scene's skill book (SkillBook.of its session), or null where there is none (a test host, the Sunken Vault).
func _book() -> SkillBook:
	var sess: Variant = host.get(&"session") if host != null else null
	return SkillBook.of(sess as Object) if sess is Object else null


## A short blade's blow (the family whose profile has a `backstab` row): the stab in the back (`behind_dot` = the
## foe's facing . the blow's direction; inside the profile's arc_deg, widened by short.backstab_arc_deg, it is in the
## back: x damage_mult x short.backstab_mult) and the finishing stroke (a living foe at or below short.finish_frac of
## his health: x3). {mult, backstab, finish}. With no book or no perk: the profile's rule alone, as before.
static func short_blade_rule(b: SkillBook, slot: int, row: Dictionary, behind_dot: float, bs: Dictionary) -> Dictionary:
	var arc := float(bs.get("arc_deg", 60.0)) + (b.fx(slot, "short.backstab_arc_deg") if b != null else 0.0)
	var mult := 1.0
	var back := behind_dot >= cos(deg_to_rad(minf(arc, 179.0)))
	if back:
		mult *= float(bs.get("damage_mult", 2.0)) * (b.fx(slot, "short.backstab_mult") if b != null else 1.0)
	var fin_at := b.fx(slot, "short.finish_frac") if b != null else 0.0
	var hp := float(row.get("hp", 0.0))
	var fin := fin_at > 0.0 and hp > 0.0 and String(row.get("kind", "")) != "dummy" \
		and hp <= fin_at * maxf(1.0, float(row.get("max_hp", 1.0)))
	if fin:
		mult *= 3.0
	return {"mult": mult, "backstab": back, "finish": fin}
