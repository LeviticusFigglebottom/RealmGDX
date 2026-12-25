class_name CombatSysLiveBridge
extends RefCounted
## Feeds the live valley and barrow into CombatSys (lane b-combat-sys) so the feel, VFX, audio and animation lanes
## attach to one set of hooks whether the fight is headless or live. LivingValley calls these five functions; each is
## a no-op when `sys` is null. Per player_slot throughout: the valley passes its local_slot, a split-screen or
## co-op host calls them once per slot.
##
## The live game stays the authority for its own outcomes (RigActor.receive_hit decides blocks, parries and
## dodges; Vitals holds stamina): the bridge mirrors stamina and poise from Vitals, records swings and rolls with
## `mirror`, reports blows with report_blow, and announces wind-ups with note_live_telegraph. The one rule it
## supplies back is the parry window (CombatSys.parry_open: profiles.json frames, stance scale, no-mash lockout),
## which the valley hands to the encounters.

const MAX_TICKS_PER_FRAME := 6


## One frame for `slot`: registers the fighter, follows weapon, view and stance, mirrors Vitals, the guard and a
## new roll, and advances the clock by the frame's whole ticks. Returns the new tick accumulator.
static func feed(sys: CombatSys, slot: int, actor: RigActor, archetype: String, profile: String, dt: float, accum: float) -> float:
	if sys == null or actor == null:
		return accum
	var f := sys.player(slot)
	if f == null:
		f = sys.add_player(slot, archetype, actor.stance, profile)
	f.profile = profile
	sys.set_weapon(slot, archetype)
	sys.set_stance(slot, actor.stance)
	if actor.vitals != null:
		f.max_stamina = actor.vitals.max_stamina
		f.stamina = actor.vitals.stamina
		f.max_poise = actor.vitals.max_poise
		f.poise = actor.vitals.poise
	var fsm := actor.fsm
	var blocking := fsm != null and fsm.state == ActionFSM.State.BLOCK
	sys.set_guard(slot, blocking)
	var rolling := fsm != null and fsm.state == ActionFSM.State.DODGE
	if rolling and not f.live_rolling:
		sys.dodge(slot, true)
	f.live_rolling = rolling
	accum += maxf(dt, 0.0) * float(CombatSysData.tick_hz())
	var n := mini(int(floor(accum)), MAX_TICKS_PER_FRAME)
	accum = minf(accum - float(n), 1.0)
	if n > 0:
		sys.step(n)
	return accum


## Seconds left in the parry window of `slot` (0 when closed): what the encounters are told.
static func parry_left_sec(sys: CombatSys, slot: int) -> float:
	if sys == null:
		return 0.0
	return float(sys.parry_ticks_left(slot)) / float(CombatSysData.tick_hz())


## A swing of the player's began (LivingValley.action_perform_melee_swing): `step` is WeaponLoadoutController's step.
static func swing(sys: CombatSys, slot: int, heavy: bool, step: Dictionary) -> Dictionary:
	if sys == null or sys.player(slot) == null:
		return {}
	return sys.attack(slot, heavy, int(step.get("step_index", -1)), true)


## An enemy blow was resolved (ValleyCombatEncounters / DungeonBestiary enemy_attack_resolved).
static func report(sys: CombatSys, slot: int, event_info: Dictionary) -> void:
	if sys == null:
		return
	var res := String(event_info.get("result", ""))
	var target := int(event_info.get("target_slot", slot))
	sys.report_blow(String(event_info.get("attacker_id", "")), target if target >= 0 else slot, res, event_info)
	# P3 ruling (docs/prod/combat-feel/README.md "One authority per rule"): live, the riposte is CombatFeelHooks'
	# (impact_feel.json riposte: window, x damage, x poise, reeling targets too). The mirror's window is set to the same
	# length so its combo_step `riposte` flag tells the same story; the mirror applies no damage of its own.
	if res in ["parry", "parried"]:
		var f := sys.player(target if target >= 0 else slot)
		if f != null:
			f.riposte_until = sys.tick + CombatSysData.sec_to_ticks(float(CombatImpactFeel.riposte_rule().get("riposte_window_s", 1.25)))


## An enemy row entered its wind-up (LivingValley._tick_combat_feedback, once per wind-up).
static func telegraph(sys: CombatSys, slot: int, row: Dictionary) -> void:
	if sys == null:
		return
	var id := String(row.get("id", ""))
	var kind := id if CombatSysData.has_enemy(id) else String(row.get("species", row.get("kind", "")))
	var target := int(row.get("target_slot", -1))
	sys.note_live_telegraph(id, kind, String(row.get("attack_id", "")), target if target >= 0 else slot,
		CombatSysData.sec_to_ticks(float(row.get("windup_sec", 0.0))))
