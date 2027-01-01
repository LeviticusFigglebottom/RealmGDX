class_name RigActor
extends CharacterBody3D
## A rigged voxel character that moves on the voxel collision and fights through the shared ActionFSM.
## Players and NPCs are both RigActors and differ only in WHO SENDS THE COMMANDS: a PlayerController (input),
## a scripted source (tests, a network peer) or an NPC brain (NpcDummy). The actor executes GameCommands
## (execute()); nothing else sets its intents (MULTIPLAYER_READY rule 2: there is no player singleton and no
## presentation path that mutates it). It is identified by `actor_id` (a 64-bit EntityId), never a node path.
##
## Scale: 1 voxel = 1/16 m; the villager figure is 26 voxels (1.625 m). Physics layers: 1 world,
## 2 actors, 5 hurtboxes (HitSweeper.HURT_LAYER).
##
## Combat (COMBAT.md): stamina / poise / guard (Vitals, CombatRules), stances, parry + riposte, guard break,
## hit zones with side effects, swing arcs SUB-STEPPED between physics ticks with the blade frozen at the
## actual contact pose (BACKLOG rig item), defeat -> Deeds (CombatDeeds) -> the sim's Defeat situation.

signal hit_taken(info: Dictionary)
signal hit_dealt(info: Dictionary)
signal died
## Asked before a player goes down: (info) -> bool; true: he does not (it has set his health itself). cloud SK, PlaceMagic.
var spared := Callable()
signal downed(info: Dictionary)          # 0 hp without dying; info.preview = DefeatRules.preview() for players
signal noise(kind: StringName, at: Vector3)
signal executed(cmd: GameCommand)
signal landed(impact: float, fall_speed: float)
## Animation timing hooks (docs/prod/combat-anim/README.md "Hooks"): one signal for every beat of an action that
## feel, VFX and audio hang off. `kind` is one of RigCombatMotion.EVENTS; `info` always carries actor, actor_id,
## slot, family, stance (the weapon stance), dir, heavy, swing_id, clock and tip (the weapon tip, world), plus the
## kind's own fields. Emitted only on real ticks (never from the swing sub-steps), in the FSM's own order.
signal anim_event(kind: StringName, info: Dictionary)

const _JourneyKnobs := preload("res://core/journey_knobs.gd")
const S := 1.0 / 16.0
const ACTOR_LAYER := 1 << 1
const HEIGHT := 26.0 * S
const CROUCH_HEIGHT := 17.0 * S
const RADIUS := 4.5 * S
const GRAVITY := 9.8
const STOOP_SEC := 0.6                 # a stoop of his own under a low roof in the water lasts so long, or he bobs up at every pace
const JUMP_V := 3.6           # m/s: about 0.65 m (10 voxels)
const MAX_FALL := 15.0        # m/s terminal fall speed: 0.25 m a 60 Hz tick, under the capsule radius (fall-through fix)
const MAX_STEP := 4           # voxels climbed without jumping (smoothly)
const AIR_STEP := 8           # voxels mantled when in the air against a ledge
## Cloud SK act (athletics.act_climb), over what everybody climbs (_seek_ledge, _begin_climb):
const WALL_MORE_M := 0.5      # m higher he reaches, standing and in the jump (a wall over his head, not a house)
const WALL_HASTE := 0.55      # of the time another man takes; and it costs him no wind
const LEAP_OVER := 1.0        # m: a jump from the water takes him onto an edge so high over it,
const LEAP_UP := 3.3          # and so high over his feet (from the bed, or afloat; the millpond's bent bed lies 3.27 under its bank)
const LEAP_FAR: Array[float] = [0.45, 0.8]      # m ahead of him where there must be room to stand
const LEAP_TURN: Array[float] = [0.0, 0.6, -0.6]     # rad: past goods that stand on the edge right before him
const LEAP_SPEED := 2.2       # m/s towards it
const LEAP_S := 2.2           # s at most
const LEAP_BACK: Array[float] = [0.0, 0.35, 0.7, 1.1, 1.5]     # m he goes back first, from under a landing's lip
const SCRAMBLE := 1.6         # m/s up a bank under water that is too steep to walk
const WALK := 2.8
const SPRINT := 5.0
const CROUCH := 1.3
const BACKPEDAL := 0.75
const GROUND_ACCEL := 10.5      # responsive yet grounded ground acceleration
const GROUND_DECEL := 14.5      # crisp foot-plant deceleration when stopping or reversing
const AIR_CONTROL := 3.5        # controllable yet weighty airborne steering
const SPRINT_RAMP_SEC := 0.35   # smooth ease-in/out duration from walk to full sprint
const COYOTE_TIME := 0.11       # grace jump window after stepping off a ledge (s)
const JUMP_BUFFER_TIME := 0.12  # pre-landing jump input buffer window (s)
const LANDING_ABSORB_SEC := 0.08 # brief horizontal velocity absorption after hard landings (s)
const SLOPE_MAX_ANGLE_DEG := 48.0
const FLOOR_SNAP_LEN := 0.35
const STAIR_M := 0.56          # two steps: with a floor so near under him he goes down a stair, he does not fall
const FRONT_ARC_COS := 0.5    # blocks cover a 120 degree front arc (vitals.guard.back_and_flanks)
const STATE_VERSION := 1      # snapshot / delta encoder version
const CHAIN_RESET := 1.2      # simple: idle this long and the family's cut chain starts over

## Cloud X: what earlier falls of the same day add to a blow's overkill when an NPC goes down (ValleyWarBand sets it).
var fall_wear := 0.0
var actor_id := 0             # EntityId (Person id for players; promoted/local ids for NPCs)
var slot := -1                # PlayerSlot that drives this actor (-1 = NPC); set by the host / tests
var rig: VoxelRig
var anim: RigAnimator
var fsm: ActionFSM
var style: RigStyle
var vitals: Vitals
var sweeper := HitSweeper.new()
var family := &"blade"        # weapon family in hand (&"" unarmed)
var weapon: Node3D
## What this body wears turns part of a blow: func(zone: StringName, dtype: String) -> share 0..1 (items lane, PlayerGear.turned).
var armour_turn := Callable()
var stance := &"guard"        # guard / flow / press (data/combat/stances.json)
var input_style := &"simple"  # the issuing player's combat.style (prefs op); NPCs: simple
var victor_kind := &"brawl"   # what this actor counts as when it defeats someone (defeat.json victor_kinds)
var traits := {}              # personality (lower-case trait -> -1..1), for defeat weights and NPC choices
var config := {}              # knob values (CombatData.knob_defaults() merged with overrides)
var deeds: CombatDeeds        # shared per Bubble (the host sets it); a private one otherwise
var standalone := true        # ticks itself in _physics_process; a host sets false and ticks in order
var between_ticks := true     # moved on the physics tick: drawn between two ticks (TickSmooth); false: its owner moves it every frame
var handlers := {}            # op -> Callable(actor, cmd): ops other systems add (cast, dig, build_piece...)
var dead := false
var downed_t := -1.0          # seconds downed (-1 = not downed)
var yielded := false
var max_hp: float:
	get: return vitals.max_hp if vitals else 100.0
var hp: float:
	get: return vitals.hp if vitals else 0.0
	set(v):
		if vitals:
			vitals.hp = v

# ---- intents (set only by execute()) ----
var move_dir := Vector3.ZERO  # world, horizontal, length <= 1
var move_speed := 0.0
var sprint := false
var want_jump := false
var want_crouch := false
var ahead := false           # the forward key, not the back key, asks for move_dir: a horse tells "turn round" from "back up" by it
var face_yaw := 0.0           # the yaw the body turns toward (forward = +z rotated by yaw)
var turn_rate := 12.0         # rad/s
const SWIM_TURN := Vector2(7.0, 4.2)         # the fastest he comes round in the water, upright and lying flat (rad/s)
var aim_pitch := 0.0
var sitting := &""
var borne_bob := 0.0          # m of the mount's bounce that is in his place now: a lens that follows him leaves it out
var carrier: Node = null:     # lane prod-mount: a mount carrying this body (HorseBody): it places the body, _move steps aside
	set(v):
		carrier = v
		borne_bob = 0.0
		if v == null and anim != null:
			anim.ride_lift = 0.0
		if v == null and saddle != null:
			saddle.drop()
			saddle = null
var saddle: SaddleFight = null   # astride and allowed to fight there (whoever holds the rules sets it: ValleySaddle); null: a rider only rides
## Directional style against several: the side of the guard is asked for only by the one he is fighting (the locked target, else
## whoever struck at him first, until that one has left him alone for RIVAL_S). A raised guard meets the others' blows from in
## front whatever its side, for the assisted block's stamina: one weapon cannot stand on two sides at once.
const RIVAL_S := 2.5
const RIVAL_NEAR_M := 0.8
## The host says whether this press throws what is in his hand (LivingValley: nobody is near enough to strike). Unset: never.
var throw_judge: Callable = Callable()
var throwing := -1              # the swing_id of the throw in hand; -1 none
var _throw_next := {}           # a throw asked for while the last blow ran: {held, t}; it waits for the next one like it in his hand
const THROW_WAIT_S := 0.6
var rival_at := Vector3.INF     # where the locked target stands (PlayerController, every tick); not finite = nobody is locked
var _rival_seen := ""
var _rival_clock := -INF
var guard_assist := -1.0        # directional: how often a guard on the wrong side turns to the blow (prefs op); below 0 the journey's knob
var block_dir := &""          # the guarded direction (directional blocks); &"" = any
var swim_vertical := 0.0      # -1 dive .. +1 surface (set via &"swim" command)
var swim_controller: SwimController = null   # optional SwimController keyed by player_slot (no singleton)
var is_swimming := false
var in_water := false
var leap_out := true          # (a test plants false: the jump from the water as it was, which the water's drag eats)
var _leap_left := 0.0         # s left of a jump out of the water; its way and the edge's height
var _leap_wait := 0.0
var _leap_dir := Vector3.ZERO
var _leap_top := 0.0
var _leap_back := 0.0
var _leap_from := Vector3.ZERO

# ---- state ----
var crouched := false
var stoops := true                      # under a roof too low for him in the water he stoops by himself (_move); a test plants the fault here
var _stoop_t := 0.0           # so long he stays stooped of himself
var step_smooth := 0.0        # visual offset (m) that eases the body over steps
var step_behind := Vector3.ZERO      # ... and how far the figure is still behind it along the ground (the world's m): _step_up sets a body forward by 0.19 m
static var steps_eased_along := true      # the planted fault of test_tpose_detector STAIR: up it goes smoothly, forward in one tick
var knock := Vector3.ZERO
var last_hit := {}            # the last hit this actor took
var hits_log: Array = []      # every hit this actor dealt [{target, zone, dir, heavy, result, damage, ...}]
var slip_look_m := 0.05       # _slip_out: so far the way must be free, more than the margin, or he would creep into every wall; 0: off (tests)
var _nowhere := 0              # ticks in which he wanted to go and got nowhere
const SLIP_AFTER := 10
static var steps_ask := true  # _step_up takes only ground he can stand on (tests set it false to show what it was: he stepped his way up any hillside)
static var bank_asks := true   # ... but the side of a low bank is a step all the same (tests set it false: he stood before two dungeon mouths in twelve)
const BANK_M := 1.15           # so high a bank's side may be ...
const BANK_REACH_M := 1.5      # ... and so far off its top
static var others_ask := true  # ... and so does he who is no player (tests set it false: he leapt his way up a cleft)
var ground_steps := 0         # how many times _step_up climbed from the floor (MAX_STEP branch)
var wall_steps := 0           # cloud SK act: ledges he climbed that only the climber reaches
var air_steps := 0            # how many times it mantled from the air (AIR_STEP branch)
var stepped_m := 0.0          # metres his feet have carried him up: stairs, steps, a bank (floor to floor, not in a jump)
var _foot_y := INF            # the height of the floor he last stood on; INF: he came up by a jump, by his hands, out of the water
var hauled_m := 0.0           # metres his hands have: mantles and ledges. Metres, not times: the same at any frame rate
var _slid := false            # the last _step_over slid along a side wall or took a short step
var step_over := false        # a player's body (set by PlayerController.attach; slot >= 0 counts too): _step_over
var fall_guards := 0          # how many times _fall_guard put the feet back on a floor they passed
var substep_swing := true     # sub-step active swing arcs and freeze hitstop at actual contact pose (false = legacy 1-tick negative control)
var substeps_log: Array = []  # per active tick: sub-steps used (tests)
var rng := RandomNumberGenerator.new()   # combat.local: seeded from actor_id, never the global stream
var _hurt_rids: Array[RID] = []
var _seg_prev := []           # [base, tip] last tick
var _edge_tip := Vector3.ZERO  # the weapon tip (actor space) at the last posed clip time, for the edge roll
var _edge_ct := -1.0
var _edge_clip := &""
var _edge_dir := Vector3.ZERO  # actor space: where the tip travels through the live swing
## The way of an edge is planned once a cut (24 poses of the whole body). The sub-steps begin by going back in clip time, twice a tick;
## taken for a new cut, that had it planned anew each time: more than half of the 90 to 140 ms frame every sword's swing cost (test_swing_cost).
static var slip_most := 0.0    # the most a blade has turned in the fist beyond what the wrist gives (swing_table)
static var edge_once := true  # (false: as it was)
var _edge_planning := false    # _plan_haft is posing ahead: no edge roll on those poses
var _face_on := -1.0           # the war hammer: state_t (WINDUP) when this blow was known to be heavy; -1 not yet
var _hit_ids := {}            # swing_id -> {actor: true}
var _capsule: CapsuleShape3D
var _shape: CollisionShape3D
var _prev_yaw := 0.0
var _yaw_rate := 0.0
var _dodge_v := Vector3.ZERO
var _dodge_from := Vector3.ZERO
var _dodge_room := INF           # m to what stands in this dodge's way
var _fx_mat: StandardMaterial3D
var _mat: Material
var _glow: Material
var _auto_swing := false      # simple style: this swing was an attack_press {dir: auto}
var _chain := 0
var _last_attack_clock := -10.0
var _paid_swing := -1         # swing_id whose base light stamina cost was paid
var _paid_heavy := -1         # swing_id whose heavy stamina surcharge was paid
const MERCY_S := 0.6          # a body that fell this short a while ago is not struck again
var finish_wear := 0.0        # what edged blows have done to him since he went down, and how many (finishing)
var finish_cuts := 0
## B2 skills (cloud X): what this body's skill with the weapon in hand changes (WeaponSkills.felt_combat_mods, set by
## the host for its own player only; {} = untrained, nothing changes). Read here (stamina_mult) and by DungeonFight
## (reach_add_m, poise_mult, pierce_add).
var skill_mods: Dictionary = {}
## Cloud SK: the athletics perks felt on the player's own body (put by game/scenes/valley/sk/hooks/sk_hooks_grit.gd;
## {} = none): "sprint_mult" (top sprint speed), "wind_mult" (stamina regen), "swim_mult" (stroke), "land_mult" (how
## much a hard landing checks the stride).
var athletic_mods: Dictionary = {}
var heat_wind := 1.0           # cloud WE: the share of his wind he gets back in the heat (ValleyOpenSky sets it)
var ground_pace := 1.0         # cloud WE: the share of the pace the ground leaves on foot (mud, lying snow; ValleyWeRoads sets it)
var _block_t := 99.0          # seconds since the guard went up (parry window)
var _guard_broken_row := 0      # his guard beaten down so often without his having answered a blow or landed one
var _guard_broken_at := -1e9    # when last
var _guard_kept := false      # it came up by itself, the button still down
var _riposte := 0.0           # seconds left of the riposte window after a parry
## The one parry authority for a player body (P3 combat-feel ruling, docs/prod/combat-feel/README.md): when the host
## sets it (LivingValley: CombatSys.parry_open for this slot: profiles.json frames x stance, no re-raise mashing),
## receive_hit asks it instead of the stance window below. Unset (NPC duels, rig tests): CombatRules.parry_window.
var parry_judge: Callable = Callable()
## cloud SK magic: Callable(info) -> what is left of a blow or an arrow once a ward has had it (SpellField). A hit whose
## sender has already asked the ward says so with `warded` = true.
var ward_judge: Callable = Callable()
## A host that resolves this body's melee blows itself (the valley's hero, P3 combat-feel MeleeContact): called on every
## physics tick of the strike's active frames with (actor, clip time before, clip time now, end of the active frames),
## so the blow is decided when the blade gets there and the hit-stop holds that pose. Unset: nothing.
var strike_host: Callable = Callable()
## cloud SK: (actor) on a shove's active frames: what the hand does by the skill trees' acts (SkActs)
var shove_host: Callable = Callable()
var _stance_switch := 0.0     # seconds left of a stance change (no attacks)
var _pending_knock := Vector3.ZERO
var _pending_react := []      # [local_dir, strength] applied when the hit-stop ends
var _clock := 0.0             # local seconds (damage-share window)
var _damage_by := {}          # attacker actor_id -> [[clock, dmg], ...]
var _last_hitter := 0
var _last_hitter_at := -1000000
const YIELD_FOE_FRAMES := 1800         # half a minute: whoever struck him since is the one he yields to
# ---- Phase 5 fluid locomotion, landing & damped turning state ----
var sprint_ramp := 0.0        # linear 0..1 ramp between walk and sprint
var sprint_blend := 0.0       # smoothstep-eased 0..1 sprint blend
var coyote_t := 0.0           # remaining ledge coyote time (s)
var jump_buffer_t := 0.0      # remaining pre-landing jump input buffer (s)
var landing_impact := 0.0     # last landing severity [0..1] = clampf(fall_speed / 10.0, 0, 1)
var landing_dip := 0.0        # critically-damped camera/body dip spring (m, <= 0)
var turn_velocity := 0.0      # angular velocity (rad/s) of critically-damped yaw turning
var move_bank_rad := 0.0      # subtle lateral banking angle into turns & strafes (rad)
var torso_lead_rad := 0.0     # subtle torso yaw lead toward target heading during turns (rad)
var _jumped_this_air := false
var work_pose := &""          # a ResidentPoses loop laid over the stance while he works at a place (the anvil); "" none
var work_t := 0.0             # that loop's own time (s)
var work_at := Vector3.INF    # what his hands work on, in the world (the iron on the anvil)
var led: LedWalk = null        # he goes somewhere by himself (lead_to)
var bench: BenchSeat = null    # on a bench, or on his way onto it or off it (take_seat)
var held_still := false       # kept on its spot without move_and_slide (a seated regular): never "in the air"
## In the air (the jump's and the fall's pose, arms out) is who jumped, or has come down further than a step's edge. The engine alone
## calls it no floor too where a body is jammed on a bench's rim or against a man; its fall is asked for every tick there and never
## comes, so his speed says nothing: only the way he has really gone does.
const FALLS_M := 0.12          # m he has come down since a floor bore him
const RESTS_S := 0.2           # held at one height so long, something bears him (at the top of a jump it is 0.13 s)
const RESTS_M := 0.015
const SET_DOWN_M := 0.27       # more in a tick than any fall or step: somebody put him there
static var air_by := &""       # planted faults: &"floor" whatever the engine calls no floor is a fall; &"speed" by his speed, as on 26 December
var aloft := false             # what _animate made of it last
var _off_t := 0.0
var _left_y := INF             # the highest he was since a floor bore him
var _rest_y := INF
var _rest_t := 0.0
var _was_y := INF
var _peak_fall_speed := 0.0
var _landing_dip_v := 0.0
var _landing_absorb_t := 0.0
var _landing_absorb_k := 0.0
var _beat_idle_clock := -1.0     # clock of the last RECOVER -> IDLE (a chained windup starts on the same tick)


func setup(rig_desc: Dictionary, s: RigStyle, mat: Material, glow: Material, weapon_family := &"blade", id := 0) -> void:
	style = s
	_mat = mat
	_glow = glow
	if id != 0:
		actor_id = id
	if actor_id == 0:
		actor_id = get_instance_id()          # local-only fallback; hosts assign EntityIds
	rng.seed = hash([actor_id, &"combat.local"])
	config = CombatData.knob_defaults().duplicate()
	_JourneyKnobs.merge_combat(self)       # the journey's combat knobs (c-config, core/journey_knobs.gd)
	vitals = Vitals.new()
	if deeds == null:
		deeds = CombatDeeds.new()
	add_to_group(&"rig_actors")
	collision_layer = ACTOR_LAYER
	collision_mask = 1 | ACTOR_LAYER
	floor_snap_length = FLOOR_SNAP_LEN
	floor_max_angle = deg_to_rad(SLOPE_MAX_ANGLE_DEG)
	floor_stop_on_slope = true
	safe_margin = 0.01
	_capsule = CapsuleShape3D.new()
	_capsule.radius = RADIUS
	_capsule.height = HEIGHT
	_shape = CollisionShape3D.new()
	_shape.shape = _capsule
	_shape.position.y = HEIGHT * 0.5
	add_child(_shape)
	rig = VoxelRig.new()
	rig.name = "Rig"
	add_child(rig)
	rig.build(rig_desc, mat, glow)
	fsm = ActionFSM.new(s)
	fsm.can_start_attack = _can_chain_attack
	anim = RigAnimator.new(s, fsm)
	anim.authored = rig_desc.get("authored_pose", {})
	anim.fit(rig)
	fsm.state_changed.connect(_on_fsm_state)
	anim.event.connect(_on_anim_beat)
	hit_dealt.connect(func(i: Dictionary) -> void: emit_anim_event(&"contact", {result = i.get("result", &"hit"),
		point = i.get("point", Vector3.ZERO), zone = i.get("zone", &""), target_id = i.get("target_id", 0)}))
	_build_hurtboxes()
	set_family(weapon_family)
	_set_stance(stance, true)
	face_yaw = rotation.y
	_prev_yaw = rotation.y
	turn_velocity = 0.0
	move_bank_rad = 0.0
	torso_lead_rad = 0.0
	sprint_ramp = 0.0
	sprint_blend = 0.0
	coyote_t = 0.0
	jump_buffer_t = 0.0
	landing_impact = 0.0
	landing_dip = 0.0
	_landing_dip_v = 0.0
	_landing_absorb_t = 0.0
	_landing_absorb_k = 0.0
	_peak_fall_speed = 0.0
	_jumped_this_air = false


func set_family(f: StringName) -> void:
	family = f
	fsm.family = f if f != &"" else &"blade"
	anim.family = f
	if weapon:
		weapon.queue_free()
		weapon = null
	if f != &"":
		weapon = WeaponKit.make(f, _mat, _glow)
		rig.hold(&"weapon_r", weapon)
	if rig != null:
		rig.sling(&"heavy_2h" if f == &"heavy" else &"")
	_seg_prev = []


## Sets an explicit 3rd-person upper-body weapon-family stance on RigAnimator (Phase 5/6 hook).
func set_weapon_stance(st: StringName) -> void:
	if anim != null:
		anim.set_weapon_stance(st)


func set_swim_controller(sc: SwimController) -> void:
	swim_controller = sc
	if sc == null:
		is_swimming = false
		in_water = false
		_leap_left = 0.0
		swim_vertical = 0.0
		floor_snap_length = FLOOR_SNAP_LEN


func is_player() -> bool:
	return slot >= 0


func is_down() -> bool:
	return dead or downed_t >= 0.0


## Knocked out, alive, and at the mercy of a player's blade. Not a fellow player (DefeatRules has him), and not a body an
## encounter runs (EncounterActor): whoever is struck down there, a companion above all, gets up again by its rules.
func finishable() -> bool:
	return downed_t >= 0.0 and not dead and not is_player() and may_die()


## Whether a blow may be the death of him at all (InnNpc: whom the journey still needs is struck down and no more).
func may_die() -> bool:
	return true


## A player's edge on him where he lies: what it does adds up. Whether he is dead of it: 30 past his health (15 on the head) as
## defeat.json has it, or the second cut, however light.
func finishing(damage: float, dtype: String, zone: StringName, fam: StringName) -> bool:
	finish_wear += damage
	finish_cuts += 1
	return finish_cuts >= 2 or CombatRules.npc_falls(dtype, zone, finish_wear, fam, false) == &"dead"


## Whether a blow of this body's may land on `t` at all. One who is down is struck only by a player, with an edge, once he
## has lain a moment (the rest of the flurry that felled him is not meant for him); of several the one he means, and in the
## midst of a fight nobody he does not look down at: else a cut at the next man would kill the one between them.
func _may_strike(t: RigActor) -> bool:
	if t.dead:
		return false
	if not t.is_down():
		return true
	return is_player() and t.finishable() and t.downed_t >= MERCY_S and fsm.state != ActionFSM.State.SHOVE \
			and not (family in [&"", &"unarmed", &"blunt"]) and pick_fallen(_beset()) == t


var fallen_judge := Callable()     # (body) -> how far from the middle of his view he lies, INF: not looked at (PlayerController)
var _fallen_at := -1
var _fallen: Array = [null, null]  # this tick: whom he looks down at, and who lies nearest


## Who of those that lie at his mercy a cut is for: the one he looks down at; with `beset` false, looking at none, the nearest.
func pick_fallen(beset: bool) -> RigActor:
	if _fallen_at != Engine.get_physics_frames():
		_fallen_at = Engine.get_physics_frames()
		_fallen = [null, null]
		var off := INF
		var near := INF
		if is_inside_tree():
			for n: Node in get_tree().get_nodes_in_group(&"rig_actors"):
				var a := n as RigActor
				if a == null or a == self or not a.finishable() or a.downed_t < MERCY_S or a.global_position.distance_to(global_position) > 4.0:
					continue
				var o: float = fallen_judge.call(a) if fallen_judge.is_valid() else INF
				if o < off:
					off = o
					_fallen[0] = a
				for hb: Hurtbox in a._hurt_areas():
					var d := hb.centre().distance_to(global_position)
					if d < near:
						near = d
						_fallen[1] = a
	return _fallen[0] if _fallen[0] != null or beset else _fallen[1]


const UNDERFOOT_M := 0.95             # nearer than this to the fallen one's middle a long axe comes down beyond him,
const FALLEN_NEAR_M := 1.25          # from farther off than this he steps in to strike him
const UNDERFOOT_BLADE_M := 0.6       # and a one-handed weapon passes over him


static func _middle_of(a: RigActor) -> Vector3:
	for hb: Hurtbox in a._hurt_areas():
		if hb.zone == &"torso":
			return hb.centre()
	return a.global_position


## He looks down at one who lies at his mercy, with an edge in his hand.
func _looks_at_fallen() -> bool:
	if not is_player() or family in [&"", &"unarmed", &"blunt"]:
		return false
	pick_fallen(true)
	return _fallen[0] != null


## Somebody on his feet is fighting him within a sword's reach.
func _beset() -> bool:
	if is_inside_tree():
		for n: Node in get_tree().get_nodes_in_group(&"rig_actors"):
			var a := n as RigActor
			if a != null and a != self and not a.is_down() and a.get(&"foe") == self and a.global_position.distance_to(global_position) < 2.6:
				return true
	return false


func _build_hurtboxes() -> void:
	var zones := {&"head": &"head", &"torso": &"torso", &"hips": &"torso",
		&"upper_arm_r": &"arm", &"lower_arm_r": &"arm", &"upper_arm_l": &"arm", &"lower_arm_l": &"arm",
		&"upper_leg_r": &"leg", &"lower_leg_r": &"leg", &"upper_leg_l": &"leg", &"lower_leg_l": &"leg"}
	for b: StringName in zones:
		var part: Dictionary = rig.desc.parts.get(b, {})
		if part.is_empty():
			continue
		var box := RigPhysique.hurt_box(b, part)
		var hb := Hurtbox.make(self, zones[b], box)
		hb.set_meta(&"bone", b)
		(rig.bones[b] as Node3D).add_child(hb)
		_hurt_rids.append(hb.get_rid())


func _enter_tree() -> void:
	if between_ticks:
		TickSmooth.ask(self)


func _physics_process(delta: float) -> void:
	if fsm == null or not standalone:
		return
	tick(delta)


# ---------- commands ----------

## Executes one command addressed to this actor (the bus already validated slot ownership and seq).
func execute(cmd: GameCommand) -> void:
	var a := cmd.args
	if bench != null and (cmd.op in [&"jump", &"attack_press", &"dodge", &"shove"] or cmd.op == &"block" and bool(a.get("on", false)) or cmd.op == &"sit"):
		leave_seat()                           # first onto his feet
		executed.emit(cmd)
		return
	if anim.getting_on != null and carrier is HorseBody and cmd.op in [&"attack_press", &"dodge", &"shove"]:
		(carrier as HorseBody).let_off.call()       # getting on, he is called to a fight: beside her first, then the act
	if led != null and cmd.op in [&"jump", &"attack_press", &"dodge", &"shove", &"sit", &"block"]:
		led = null                            # he thinks better of it
	match cmd.op:
		&"move":
			var d: Vector3 = a.get("dir", Vector3.ZERO)
			d.y = 0.0
			move_dir = d.limit_length(1.0)
			_asked_dir = move_dir
			sprint = bool(a.get("sprint", false))
			ahead = bool(a.get("ahead", false))
		&"look":
			face_yaw = float(a.get("yaw", face_yaw))
			_asked_yaw = face_yaw
			aim_pitch = clampf(float(a.get("pitch", aim_pitch)), -1.5, 1.5)
			if saddle != null:
				saddle.look(face_yaw, aim_pitch)      # (the horse says where he faces; this is where he looks)
			if a.has("rate"):
				turn_rate = float(a.rate)
		&"jump":
			forget_roll(&"newer")
			want_jump = true
			jump_buffer_t = JUMP_BUFFER_TIME
		&"crouch":
			want_crouch = bool(a.get("on", false))
		&"sit":
			if not is_down() and not is_riding():      # a rider is astride, not sitting (dismount to sit)
				var pose := StringName(a.get("pose", &""))
				if bench == null and (pose == &"") != (sitting == &""):      # (a bench is heard from BenchSeat)
					noise.emit(&"rises" if pose == &"" else &"sits", global_position)
				sitting = pose
		&"attack_press":
			_press_attack(StringName(a.get("dir", &"auto")))
		&"attack_release":
			fsm.release_attack()
			if not _throw_next.is_empty():
				_throw_next["held"] = false
		&"attack_retarget":
			fsm.retarget(StringName(a.get("dir", fsm.dir)))
		&"block":
			_set_block(bool(a.get("on", false)), StringName(a.get("dir", &"")), bool(a.get("kept", false)))
		&"dodge":
			ask_dodge(a.get("dir", Vector3.ZERO))
		&"shove":
			forget_roll(&"newer")
			_shove()
		&"stance":
			_set_stance(StringName(a.get("stance", &"guard")))
		&"equip":
			if not fsm.is_busy():
				set_family(StringName(a.get("family", &"")))
		&"prefs":
			input_style = StringName(a.get("style", input_style))
			guard_assist = float(a.get("assist", guard_assist))
		&"yield":
			if bool(a.get("rise", false)):
				rise()
			else:
				yield_to(int(a.get("to", 0)))
		&"spare":
			spare(int(a.get("target", 0)))
		&"finish":
			finish(int(a.get("target", 0)))
		&"swim":
			var v := float(a.get("vertical", 0.0))
			swim_vertical = clampf(v, -1.0, 1.0) if is_finite(v) else 0.0
		_:
			var h: Callable = handlers.get(cmd.op, Callable())
			if h.is_valid():
				h.call(self, cmd)
	executed.emit(cmd)


## Convenience for tools and tests that drive an actor without a bus: executes a local command.
func command(op: StringName, args := {}) -> void:
	execute(GameCommand.make(actor_id, op, args))


func _can_start_swing(d: StringName, _is_heavy := false) -> bool:
	if is_down() or yielded or sitting != &"" or _stance_switch > 0.0 or vitals.is_winded() or climbing():
		return false
	if not fsm.tuning.is_empty():
		var cost := fsm.tuned_stamina(false)
		return vitals.can_start(cost, float(CombatProfiles.shared_value("stamina_gate_share", 0.5)))
	return vitals.stamina > 0.0


## A host that starts a swing itself (a cast from the staff) asks first; out of breath, the body shakes its head.
func may_swing() -> bool:
	return _can_chain_attack(&"thrust", false)


func _can_chain_attack(d: StringName, is_heavy: bool) -> bool:
	if not _can_start_swing(d, is_heavy):
		anim.hit_react(Vector3(0.0, 0.0, -0.2), 0.25)
		noise.emit(&"winded", global_position)
		return false
	return true


func _press_attack(d: StringName) -> void:
	forget_roll(&"newer")
	if is_down() or yielded or sitting != &"" or _stance_switch > 0.0 or vitals.is_winded() or climbing():
		return
	var throws := throw_judge.is_valid() and Throwing.model(weapon) != "" and bool(throw_judge.call())
	if fsm.state in [ActionFSM.State.ACTIVE, ActionFSM.State.RECOVER] and (throws or throwing == fsm.swing_id):
		# The empty hand strikes nobody: the press waits until the next one like it is in it. (Buffered as a blow, a second quick press
		# made him stab the air with his javelins from there on, at full cost.)
		_throw_next = {"held": true, "t": THROW_WAIT_S}
		return
	if throws:
		d = &"overhead"
	elif saddle != null:
		if saddle.press():
			return                             # the couched lance is braced
		d = saddle.pick_dir(d)
	elif _looks_at_fallen():
		d = &"overhead"                        # every other cut goes over one who lies on the ground
		var off: Vector3 = _middle_of(_fallen[0]) - global_position
		off.y = 0.0
		var room := UNDERFOOT_M if family == &"heavy" else UNDERFOOT_BLADE_M
		if off.length() < room and is_on_floor() and not fsm.is_attack():
			# He stands over him: a step back first.
			knock -= (off.normalized() if off.length() > 0.05 else global_transform.basis.z) * (room - off.length()) / 0.19
		elif off.length() > FALLEN_NEAR_M and is_on_floor() and not fsm.is_attack():
			# He is looked at and a hand's breadth too far: a step in, as far as the room lets him.
			knock += off.normalized() * minf(off.length() - FALLEN_NEAR_M, 0.6) / 0.19
	_auto_swing = d == &"auto"
	if _auto_swing:
		var chain := CombatData.simple_chain(_chain_family())
		if _clock - _last_attack_clock > CHAIN_RESET:
			_chain = 0
		d = chain[_chain % chain.size()] if not chain.is_empty() else &"right"
		_chain += 1
	var cost := CombatRules.attack_stamina(family, d, false, stance)
	var starts_now := fsm.state in [ActionFSM.State.IDLE, ActionFSM.State.BLOCK] or (fsm.state == ActionFSM.State.RECOVER and fsm._chain_open())
	if not fsm.tuning.is_empty():
		# A profiles.json table is in use: its stamina, behind the 50% gate (spec 4.4 item 2).
		cost = fsm.tuned_stamina(false)
		if starts_now and not vitals.can_start(cost, float(CombatProfiles.shared_value("stamina_gate_share", 0.5))):
			anim.hit_react(Vector3(0.0, 0.0, -0.2), 0.25)      # the "winded" shake
			noise.emit(&"winded", global_position)
			return
	elif starts_now and vitals.stamina <= 0.0:
		anim.hit_react(Vector3(0.0, 0.0, -0.2), 0.25)
		noise.emit(&"winded", global_position)
		return
	if fsm.begin_attack(d, true):
		throwing = fsm.swing_id if throws else -1
		fsm.patient = throws
		_paid_swing = fsm.swing_id
		vitals.spend(cost * float(skill_mods.get("stamina_mult", 1.0)))
		_last_attack_clock = _clock
	elif fsm.state in [ActionFSM.State.RECOVER, ActionFSM.State.ACTIVE]:
		_last_attack_clock = _clock      # buffered into the combo window


func _throw_on(dt: float) -> void:
	_throw_next["t"] = float(_throw_next["t"]) - dt
	var held := bool(_throw_next["held"])
	if fsm.state != ActionFSM.State.IDLE or float(_throw_next["t"]) <= 0.0:
		_throw_next = {}
	elif Throwing.model(weapon) != "" and weapon.visible:
		_throw_next = {}
		_press_attack(&"auto")
		if not held:
			fsm.release_attack()


## Whose chain of simple blows the weapon in hand follows: a spear leads with the thrust (movesets.json, polearm), in
## both views; its timing, cost and reach stay those of the family it is armed as.
func _chain_family() -> StringName:
	if weapon != null and is_instance_valid(weapon) and (String(weapon.get_meta(&"archetype", "")) == "ash_spear" or GearHolds.model(weapon) in ["javelin", "rapier", "stiletto"]):
		return &"polearm"
	return family


## `kept`: the button was down all along and the guard comes up again after a blow, a roll or a stagger: it guards, and is
## no parry (that is a guard raised to meet a blow).
func _set_block(on: bool, d: StringName, kept := false) -> void:
	if is_down() or yielded:
		return
	if on and saddle != null and not saddle.has_board():
		saddle.refused.emit(&"no_shield")    # with one hand on the reins only a shield guards
		return
	if on and fsm.state == ActionFSM.State.WINDUP and input_style == &"directional":
		vitals.spend(6.0)                # feint: RMB during windup (+6 stamina)
	var was := fsm.state == ActionFSM.State.BLOCK
	block_dir = d
	fsm.set_block(on)
	if fsm.state == ActionFSM.State.BLOCK and not was:
		_block_t = 0.0
		_guard_kept = kept


func _set_stance(s: StringName, instant := false) -> void:
	if not s in CombatData.stance_ids():
		return
	if s != stance and not instant:
		_stance_switch = CombatData.stance_switch_time()
	stance = s
	anim.stance = s
	fsm.speed = float(CombatRules.stance_mods(s).attack_speed) * float(CombatData.weapon_for(family).get("speed", 1.0))
	fsm.stance_speed = float(CombatRules.stance_mods(s).attack_speed)


func _shove() -> void:
	if is_down() or yielded or vitals.is_winded() or climbing() or saddle != null:
		return
	if fsm.shove():
		vitals.spend(float(CombatData.shove().get("stamina", 14.0)))


## A roll asked for by a player's press. Where he cannot yet (his blow is not over, the last roll is) the press is kept for ROLL_HELD_S
## and he rolls at the first moment he can, the way the keys point THEN. The newest press counts: it puts out a blow that waits for its
## turn, and a blow, a leap or a shove asked for after it puts it out. Thrown down, it is forgotten; so it is when a page opens.
## `roll_said` tells what became of each: rolled, breath, late, newer, down, page.
const ROLL_HELD_S := 0.65         # from any weapon's blow landing to where it may be broken off: 0.18 (dagger) .. 0.62 (great axe)
static var hold_s := ROLL_HELD_S  # tests: 0 = as it was, an early press is lost
signal roll_said(what: StringName, waited: float)
var _roll_t := 0.0
var _roll_away := Vector3.ZERO    # where to, with no key held

func ask_dodge(dir: Vector3) -> void:
	forget_roll(&"newer")
	if is_down() or yielded or climbing() or saddle != null:
		roll_said.emit(&"down", 0.0)
		return
	if not _breath_to_roll():
		_out_of_breath()
		roll_said.emit(&"breath", 0.0)
		return
	if dodge(dir):
		roll_said.emit(&"rolled", 0.0)
		return
	if hold_s <= 0.0:
		roll_said.emit(&"late", 0.0)
		return
	fsm.drop_queued()
	_throw_next = {}
	_roll_t = hold_s
	_roll_away = dir


func forget_roll(why: StringName) -> void:
	if _roll_t > 0.0:
		roll_said.emit(why, hold_s - _roll_t)
	_roll_t = 0.0


func _held_roll(dt: float) -> void:
	if _roll_t <= 0.0:
		return
	if is_down() or yielded or climbing() or saddle != null:
		forget_roll(&"down")
		return
	_roll_t = maxf(0.0, _roll_t - dt)
	var waited := hold_s - _roll_t
	if fsm.may_dodge():
		_roll_t = 0.0
		if not _breath_to_roll():
			_out_of_breath()
			roll_said.emit(&"breath", waited)
		else:
			roll_said.emit(&"rolled" if dodge(_asked_dir if _asked_dir.length() > 0.1 else _roll_away) else &"late", waited)
	elif _roll_t <= 0.0:
		roll_said.emit(&"late", waited)


## His knees give for a tenth of a second, he gasps, and his breath's bar flashes and shakes (ValleyHud.refuse_stamina, by the noise).
func _out_of_breath() -> void:
	anim.sag()
	noise.emit(&"winded", global_position)


func _dodge_cost() -> float:
	var base := float(CombatData.dodge().get("stamina", 18.0)) if fsm.tuning.is_empty() else float(fsm.tuning_shared.get("dodge_stamina", 18.0))
	return base * float(CombatRules.stance_mods(stance).dodge_stamina)


func _breath_to_roll() -> bool:
	return not vitals.is_winded() and (fsm.tuning.is_empty() or vitals.can_start(_dodge_cost(), float(CombatProfiles.shared_value("stamina_gate_share", 0.5))))


## Start a dodge toward a world direction (defaults to backwards), now or not at all.
func dodge(dir: Vector3) -> bool:
	if is_down() or yielded or climbing() or saddle != null or not _breath_to_roll():
		return false
	var dodge_cost := _dodge_cost()
	if dir.length() < 0.1:
		dir = -global_transform.basis.z
	var local := global_transform.basis.inverse() * dir
	var was_dir := anim.dodge_dir
	anim.dodge_dir = Vector3(local.x, 0.0, local.z).normalized()   # before the FSM's dodge_start beat reads it
	var how := dodge_how()
	var was_kind := anim.dodge_as
	anim.dodge_as = how.kind
	if not fsm.dodge(float(how.time)):
		anim.dodge_dir = was_dir
		anim.dodge_as = was_kind
		return false
	vitals.spend(dodge_cost)
	# The hop covers 4.2 x 1.6 x 0.42 / 2 = 1.41 m; a table scales it to its roll or step distance.
	_dodge_far = float(how.far)
	_dodge_v = Vector3(dir.x, 0, dir.z).normalized() * _dodge_far / (0.336 if how.kind != &"roll" else ROLL_SHARE * float(how.time))
	var hits := KinematicCollision3D.new()
	_dodge_from = global_position
	_dodge_room = hits.get_travel().length() if is_inside_tree() and test_move(global_transform.translated(Vector3.UP * 0.1), _dodge_v.normalized() * _dodge_far, hits) else INF
	noise.emit(&"dodge", global_position)
	# The dodge's body (RigCombatMotion): a roll toward the dodge in third person, a sidestep or hop-back in first.
	anim.begin_dodge(Vector3(local.x, 0.0, local.z))
	return true


var _dodge_far := 1.41
var bears_kg := -1.0              # what he wears and carries on him, kg (its host tells it); under 0: asked of whoever knows how he swims in it
const ROLL_SHARE := 0.735         # of a roll's time at its full speed: what _roll_pace comes to


## How he gets out of a blow's way now: {kind, time, far (m)}. In the third person's table a roll, over the shoulder: the more he bears the
## shorter it goes and the longer it takes (data/combat/movesets.json, dodge.roll); with his eyes on one foe and little on him a quick
## step. The first person's table has its step; nobody is turned head over heels behind his own eyes.
func dodge_how() -> Dictionary:
	var kind := anim.table_dodge()
	var far := fsm.tuned_dodge_distance()
	if kind != &"roll":
		return {kind = kind, time = 0.0, far = far if far > 0.0 else 4.2 * 0.336}
	var r: Dictionary = CombatData.dodge().get("roll", {}) as Dictionary
	var k := burden()
	if rival_at.is_finite() and k < float(r.get("step_under", 0.35)):
		return {kind = &"quick", time = 0.0, far = far * lerpf(1.0, 0.68, smoothstep(0.0, 0.6, anim.dodge_dir.z))}      # (at his foe a shorter one: his feet keep up)
	var time: Array = r.get("time", [0.58, 0.84])
	var goes: Array = r.get("far", [1.55, 1.1])
	return {kind = kind, time = lerpf(float(time[0]), float(time[1]), k), far = far * lerpf(float(goes[0]), float(goes[1]), k)}


## How heavy he is in what he wears: 0 a shirt and a sword .. 1 full plate.
func burden() -> float:
	var r: Dictionary = CombatData.dodge().get("roll", {}) as Dictionary
	var kg: Array = r.get("kg", [6.0, 34.0])
	var has := bears_kg
	if has < 0.0 and slot >= 0 and swim_controller != null:
		has = float(swim_controller.state_of(SwimController.actor_key(slot, actor_id)).get("armour_mass_kg", 0.0))
	return float(r.get("others", 0.4)) if has < 0.0 and slot < 0 else clampf((maxf(has, 0.0) - float(kg[0])) / (float(kg[1]) - float(kg[0])), 0.0, 1.0)


## A roll's pace over its time (0..1): off at once, as far as his back on the floor bears him, and up onto his feet.
static func _roll_pace(u: float) -> float:
	return smoothstep(0.0, 0.10, u) * (1.0 - smoothstep(0.60, 0.97, u))


## One simulation step (public so hosts and tests can step deterministically).
func tick(dt: float) -> void:
	_clock += dt
	vitals.tick(dt, float(CombatRules.stance_mods(stance).stamina_regen) * float(athletic_mods.get("wind_mult", 1.0)) * float(skill_mods.get("stamina_regen_mult", 1.0)) * heat_wind * (swim_rest if is_swimming and slot >= 0 else 1.0))  # cloud SK; X: Maren's bond; WE: heat
	_stance_switch = maxf(0.0, _stance_switch - dt)
	_riposte = maxf(0.0, _riposte - dt)
	if fsm.state == ActionFSM.State.BLOCK:
		_block_t += dt
	if saddle != null:
		saddle.tick(dt)
	# Simple style: a held auto swing turns into the family's heavy direction.
	if _auto_swing and fsm.state == ActionFSM.State.WINDUP and fsm.charging and fsm.hold >= ActionFSM.HOLD_T:
		fsm.retarget(CombatData.simple_heavy(_chain_family()))
	fsm.tick(dt)
	_held_roll(dt)
	if not _throw_next.is_empty() and not fsm.is_attack():
		_throw_on(dt)
	if fsm.is_attack() and _paid_swing != fsm.swing_id:
		_paid_swing = fsm.swing_id
		if not (fsm.planted_free_chain and fsm._popped_queued):
			var sk_l := float(skill_mods.get("stamina_mult", 1.0))
			var base_cost := fsm.tuned_stamina(false) if not fsm.tuning.is_empty() else CombatRules.attack_stamina(family, fsm.dir, false, stance)
			vitals.spend(base_cost * sk_l)
		_last_attack_clock = _clock
	if fsm.heavy and fsm.is_attack() and _paid_heavy != fsm.swing_id:
		_paid_heavy = fsm.swing_id      # the heavy surcharge, once per swing
		var sk_m := float(skill_mods.get("stamina_mult", 1.0))
		if not fsm.tuning.is_empty():
			vitals.spend(maxf(0.0, fsm.tuned_stamina(true) - fsm.tuned_stamina(false)) * sk_m)
		else:
			var light := CombatRules.attack_stamina(family, fsm.dir, false, stance)
			vitals.spend((CombatRules.attack_stamina(family, fsm.dir, true, stance) - light) * sk_m)
	if fsm.hitstop <= 0.0:
		if _pending_knock != Vector3.ZERO:
			knock += _pending_knock
			_pending_knock = Vector3.ZERO
		if not _pending_react.is_empty():
			anim.hit_react(_pending_react[0], _pending_react[1])
			_pending_react = []
	if downed_t >= 0.0:
		downed_t += dt
	_move(dt)
	_animate(dt)
	_combat(dt)


# ---------- movement ----------

## He walks the `way` by himself; `then` is told whether he came to its end. The player's own step, an act or a blow ends it untold.
func lead_to(way: Array[Vector3], then: Callable) -> void:
	led = LedWalk.new(self, way, then) if not way.is_empty() else null


## He sits down on a bench: `at` is the floor under the seat (the people's own origin there), `yaw` the way he looks. False
## where he cannot now: down, riding, in the water, climbing, in the middle of a blow. By a seat that is not as high as the
## people's (7 voxels), `at` is 7 voxels under its top and `floor_y` the floor's height: his legs bend to that.
func take_seat(at: Vector3, yaw: float, floor_y := NAN) -> bool:
	if is_down() or dead or yielded or is_riding() or is_swimming or climbing() or on_line != null or bench != null or not is_inside_tree() \
			or fsm.state not in [ActionFSM.State.IDLE, ActionFSM.State.BLOCK]:
		return false
	if fsm.state == ActionFSM.State.BLOCK:
		fsm.set_block(false)
	sitting = &""
	bench = BenchSeat.new(self, at, yaw, floor_y)
	return true


## Onto his feet again, where there is room. A step, a jump, a blow (his or one he takes), a dodge do it too.
func leave_seat() -> void:
	if bench != null:
		bench.rise(self)


func on_seat() -> bool:
	return bench != null and bench.phase != BenchSeat.GOES


## Where he stands, or would stand if he got up now: what a save writes.
func stand_place() -> Vector3:
	if is_riding() and carrier.has_method(&"stand_place"):      # borne through the air (the upward falls): what bears him knows the ground
		return carrier.call(&"stand_place")
	return bench.stand_place(self) if bench != null else global_position


var _asked_dir := Vector3.ZERO     # what he was last told to do, while getting off holds him
var _asked_yaw := 0.0
var _held_down := false


func _move(dt: float) -> void:
	if carrier != null and is_instance_valid(carrier):
		if step_smooth != 0.0:                 # (got on from a stair's edge: what was left of that step stayed on him for the whole ride)
			step_smooth = 0.0 if absf(step_smooth) < 0.001 else step_smooth * exp(-14.0 * dt)
			rig.position.y = step_smooth
		carrier.call(&"carry", self, dt)      # lane prod-mount: in the saddle the horse moves the body
		knock = Vector3.ZERO                   # (a blow does not push him about up there, nor all at once when he gets down)
		return
	if on_line != null:
		_line_step(dt)
		return
	if climbing():
		_climb_step(dt)
		return
	if led != null:
		if led.step(self, dt):
			want_jump = false
			return
		led = null
	if bench != null:
		if bench.step(self, dt):
			want_jump = false
			_yaw_rate = 0.0
			_prev_yaw = rotation.y
			turn_velocity = 0.0
			return
		bench = null
	if anim != null and anim.getting_down != null:      # one foot is in the iron yet
		if anim.down_u() > GettingOn.LANDED:
			move_dir = Vector3.ZERO
			face_yaw = anim.getting_down.bearing      # (nor does he turn under it, wherever he looks)
			want_jump = false
			_held_down = true
		else:
			if _held_down:
				_held_down = false
				move_dir = _asked_dir            # (a key held all the way is told once, when it is pressed)
				face_yaw = _asked_yaw
			if move_dir.length_squared() > 0.01:
				anim.down_walks = true
	var on_floor := is_on_floor()
	# Bed under his feet and a roof on his head (a jetty's boards where the river shoals): he stoops by himself, or no step and no
	# stroke moves him. He stands up again where there is room (_crouch).
	# So too before a step of the bed that he could climb but for the roof: in plate he stood there under the boards for good.
	_stoop_t = maxf(0.0, _stoop_t - dt)
	if stoops and in_water and on_floor and move_dir.length_squared() > 0.01 \
			and (is_on_ceiling() or (is_on_wall() and test_move(global_transform, Vector3(0, MAX_STEP * S, 0)))):
		_stoop_t = STOOP_SEC
	_crouch(((_stoop_t > 0.0 and in_water) or (want_crouch and not is_swimming)) and not is_down())
	var sm := CombatRules.stance_mods(stance)
	var fwd := global_transform.basis.z
	var md := move_dir.normalized() if move_dir.length_squared() > 0.0001 else Vector3.ZERO
	var forwardish := md.dot(fwd) > 0.3
	var can_sprint := sprint and forwardish and not crouched and not vitals.is_winded() and not is_down() and sitting == &"" and move_dir.length_squared() > 0.01 \
		and not (is_swimming and slot >= 0 and vitals.stamina < CRAWL_LEAVES * vitals.max_stamina)      # the last of his wind is for the bank
	if can_sprint:
		sprint_ramp = minf(1.0, sprint_ramp + dt / SPRINT_RAMP_SEC)
	else:
		var dec_t := SPRINT_RAMP_SEC * (0.55 if (crouched or move_dir.length_squared() <= 0.01) else 0.75)
		sprint_ramp = maxf(0.0, sprint_ramp - dt / maxf(dec_t, 0.01))
	sprint_blend = sprint_ramp * sprint_ramp * (3.0 - 2.0 * sprint_ramp)
	move_speed = CROUCH if crouched else lerpf(WALK, SPRINT * float(athletic_mods.get("sprint_mult", 1.0)), sprint_blend)  # cloud SK
	if md.dot(fwd) < -0.3:
		move_speed *= BACKPEDAL
	if fsm.is_attack() or fsm.state == ActionFSM.State.BLOCK or anim.ready:
		move_speed *= float(sm.move_speed) * (float(sm.get("forward_speed", 1.0)) if forwardish else 1.0)
	if vitals.limp > 0.0:
		move_speed *= 0.8
	var busy_slow := 1.0
	if fsm.state in [ActionFSM.State.WINDUP, ActionFSM.State.ACTIVE]:
		busy_slow = 0.55 if fsm.heavy else 0.75
		if fsm.tuned_move_mult() >= 0.0:
			busy_slow = fsm.tuned_move_mult()      # planted in third person, walking in first (spec 4.1)
	elif fsm.state in [ActionFSM.State.STAGGER, ActionFSM.State.HITSTUN, ActionFSM.State.DEAD, ActionFSM.State.YIELDED]:
		busy_slow = 0.0
	elif fsm.state == ActionFSM.State.DOWNED:
		busy_slow = 0.3 / maxf(move_speed, 0.01)          # crawl (defeat.json downed_state.crawl_mps)
	elif fsm.state == ActionFSM.State.BLOCK:
		busy_slow = 0.6
	if sitting != &"":
		busy_slow = 0.0
	if _landing_absorb_t > 0.0:
		var absorb_w := clampf(_landing_absorb_t / LANDING_ABSORB_SEC, 0.0, 1.0)
		busy_slow *= lerpf(1.0, 1.0 - 0.28 * _landing_absorb_k, absorb_w)
		_landing_absorb_t = maxf(0.0, _landing_absorb_t - dt)
	var way := move_dir
	if slot >= 0 and goes_round():
		way = _way.step(self, move_dir, move_speed, dt)
	else:
		_way.bend = 0.0
		if _shun_t > 0.0:
			way = _past_notch(dt)
	var want := way * move_speed * busy_slow
	if is_swimming:
		want *= float(athletic_mods.get("swim_mult", 1.0))  # cloud SK: the stroke
		want *= lerpf(1.0, STROKE_PLATE, SwimController.load_of(float(_swim_info.get("armour_mass_kg", 0.0))))      # (on the bed as well)
	else:
		want *= ground_pace
	# Dodge: a quick hop along the chosen direction, decaying.
	if fsm.state == ActionFSM.State.DODGE:
		if anim.dodge_as == &"roll":
			var u := clampf(fsm.state_t / fsm.dodge_time(), 0.0, 1.0)
			want = (_dodge_v * _roll_pace(u)).lerp(want, smoothstep(0.80, 1.0, u))      # (up out of it into his next step)
			anim.dodge_dir = (global_basis.orthonormalized().inverse() * _dodge_v).normalized()      # (he may be turned to his foe meanwhile)
		else:
			want = _dodge_v * (1.0 - clampf(fsm.state_t / 0.42, 0.0, 1.0)) * 1.6
	# Distinct ground accel vs crisp foot-plant decel vs weighty air control.
	var accel := AIR_CONTROL
	if on_floor:
		if fsm.state == ActionFSM.State.DODGE:
			accel = GROUND_DECEL
		else:
			var cur_h := Vector2(velocity.x, velocity.z)
			var want_h := Vector2(want.x, want.z)
			var cur_len := cur_h.length()
			var want_len := want_h.length()
			var braking := want_len < 0.01 or want_len < cur_len - 0.05
			if not braking and cur_len > 0.2 and want_len > 0.01:
				if cur_h.normalized().dot(want_h.normalized()) < 0.0:
					braking = true
			accel = GROUND_DECEL if braking else GROUND_ACCEL
	var blend_k := 1.0 - exp(-accel * dt)
	velocity.x = lerpf(velocity.x, want.x, blend_k)
	velocity.z = lerpf(velocity.z, want.z, blend_k)
	if on_floor and want.length_squared() < 0.0001 and Vector2(velocity.x, velocity.z).length() < 0.025:
		velocity.x = 0.0
		velocity.z = 0.0
	velocity.x += knock.x
	velocity.z += knock.z
	knock *= exp(-8.0 * dt)
	if knock.length() < 0.02:
		knock = Vector3.ZERO
	var swim_info := {}
	if is_swimming:
		want *= _stroke(dt)
	var vy_dry := velocity.y
	if swim_controller != null:
		var slot_key := SwimController.actor_key(slot, actor_id)
		swim_controller.set_wind(slot_key, 0.0 if vitals.is_winded() else vitals.stamina / maxf(vitals.max_stamina, 1.0))
		swim_info = swim_controller.step_actor(slot_key, self, want, swim_vertical, want_jump, dt)
	in_water = bool(swim_info.get("in_water", false))
	is_swimming = bool(swim_info.get("swimming", false))
	if is_swimming and is_down():             # nothing bears him up any more: he goes down slowly, in plate faster
		var sinks := lerpf(LIMP_SINK, LIMP_SINK_PLATE, smoothstep(15.0, 40.0, float(swim_info.get("armour_mass_kg", 0.0))))
		velocity.y = lerpf(vy_dry, -sinks, 1.0 - exp(-2.5 * dt))
	if _leap(md, want_jump or swim_vertical > 0.5, float(swim_info.get("water_y", -INF)), dt):
		is_swimming = false                   # in the air above all: the jump's pose, and the water does not brake it
		floor_snap_length = 0.0
		coyote_t = 0.0
		jump_buffer_t = 0.0
		_jumped_this_air = true
		_peak_fall_speed = 0.0
	elif is_swimming:
		_swim_info = swim_info
		_scramble(md, want_jump or swim_vertical > 0.5)
		floor_snap_length = 0.0
		coyote_t = 0.0
		jump_buffer_t = 0.0
		_jumped_this_air = false
		_peak_fall_speed = 0.0
	else:
		floor_snap_length = FLOOR_SNAP_LEN
		if want_jump:
			jump_buffer_t = maxf(jump_buffer_t, JUMP_BUFFER_TIME)
		if on_floor:
			coyote_t = COYOTE_TIME
			_jumped_this_air = false
		else:
			coyote_t = maxf(0.0, coyote_t - dt)
		var can_jump := (on_floor or (coyote_t > 0.0 and not _jumped_this_air)) and not crouched and not is_down() and sitting == &"" and not yielded
		if jump_buffer_t > 0.0 and can_jump:
			velocity.y = JUMP_V
			coyote_t = 0.0
			jump_buffer_t = 0.0
			_jumped_this_air = true
			_peak_fall_speed = 0.0
			noise.emit(&"jump", global_position)
		elif not on_floor:
			velocity.y = maxf(velocity.y - GRAVITY * dt, -MAX_FALL)
			_peak_fall_speed = maxf(_peak_fall_speed, maxf(0.0, -velocity.y))
		jump_buffer_t = maxf(0.0, jump_buffer_t - dt)
	var jumps := want_jump or swim_vertical > 0.5
	want_jump = false
	var before := global_position
	var was_floor := on_floor
	var vy_before := velocity.y
	# The river's pull is not his own movement: added for the step only, as a knock is (cloud WE, docs/cloud/we/water.md).
	var drift := swim_info.get("drift", Vector3.ZERO) as Vector3 if not leaping() else Vector3.ZERO
	velocity += drift
	move_and_slide()
	if was_floor and not is_swimming and not leaping():
		_slip_out(before, want, dt)
	if not is_swimming:
		_work_free(vy_before, dt)
		_fall_guard(before)
	if fsm.state == ActionFSM.State.DODGE and anim.dodge_as != &"roll":   # how far it has carried him and how far it will: his feet are set by it
		var along := _dodge_v.normalized()
		var wide := maxf(rig.scale.y, 0.01)
		anim.dodge_gone += (global_position - before).dot(along) / wide
		var full := _dodge_v.length() * 0.336
		var to_go := maxf(0.42 - fsm.state_t, 0.0)
		var comes := maxf(velocity.dot(along), 0.0) * (to_go * 0.5 + 0.045)      # what is still to come, by his speed
		if to_go > 0.29:
			comes = maxf(comes, full - anim.dodge_gone * wide)
		anim.dodge_left = clampf(comes, 0.0, maxf(_dodge_room - (global_position - _dodge_from).dot(along), 0.0)) / wide
	# Undo the knock we added so it doesn't accumulate into the smoothed velocity.
	velocity.x -= knock.x + drift.x
	velocity.z -= knock.z + drift.z
	if is_swimming:
		# Water exit assist: step cleanly onto a low bank when swimming into shore.
		if is_on_wall() and bool(swim_info.get("near_surface", false)):
			_step_up(before, want, dt, true)
	elif not leaping():
		# A 1-tick riser-corner graze while walking on a stair (never jumped, floor right under centre)
		# stays a ground step rather than a mid-air mantle.
		var grounded_step := was_floor or (not _jumped_this_air and coyote_t >= COYOTE_TIME - dt * 1.5 and absf(vy_before) < 0.25 and _floor_under_centre())
		_step_up(before, want, dt, grounded_step)
	if swim_controller != null and climb_out:
		_seek_edge(before, want, jumps, dt)
	if climb_ledges and slot >= 0 and not climbing():
		_seek_ledge(want, jumps)
	_line_wait = maxf(0.0, _line_wait - dt)
	if slot >= 0 and _line_wait <= 0.0 and not climbing():
		_seek_line()
	# Floor snapping down a voxel step: ease the visible body instead of popping,
	# while keeping feet glued smoothly on continuous sculpted rolling slopes.
	if is_swimming or _jumped_this_air or climbing():
		_foot_y = INF
	elif is_on_floor():
		# By the floors he stood on, not by his steps: his round foot slides over a low tread without one (SPEC_LEDGER S08).
		if _foot_y < INF and global_position.y - _foot_y < (MAX_STEP + 1) * S:
			stepped_m += maxf(global_position.y - _foot_y, 0.0)
		_foot_y = global_position.y
	var dy := global_position.y - before.y
	var flat_tread := is_on_floor() and get_floor_normal().y > 0.98
	if was_floor and flat_tread and dy < -0.5 * S and dy > -(MAX_STEP + 1) * S:
		step_smooth -= dy
	step_smooth = clampf(step_smooth, -0.4, 0.4) * exp(-14.0 * dt)
	rig.position.y = step_smooth
	if step_behind != Vector3.ZERO:
		step_behind = step_behind.limit_length(0.4) * exp(-14.0 * dt)
		if step_behind.length() < 0.002:
			step_behind = Vector3.ZERO
		var lags := global_basis.inverse() * step_behind
		rig.position.x = lags.x
		rig.position.z = lags.z
	if not is_swimming and is_on_floor() and not was_floor:
		var fall_speed := maxf(_peak_fall_speed, maxf(0.0, -vy_before))
		landing_impact = clampf(fall_speed / 10.0, 0.0, 1.0)
		if fall_speed > 1.2:
			_landing_dip_v -= landing_impact * 2.4
			_landing_absorb_t = LANDING_ABSORB_SEC
			_landing_absorb_k = landing_impact * float(athletic_mods.get("land_mult", 1.0))  # cloud SK
		_peak_fall_speed = 0.0
		landed.emit(landing_impact, fall_speed)
		noise.emit(&"land", global_position)
	elif not is_swimming and not is_on_floor():
		_peak_fall_speed = maxf(_peak_fall_speed, maxf(0.0, -velocity.y))
	# Critically-damped landing dip spring (omega=12, zeta=1).
	if absf(landing_dip) > 0.0001 or absf(_landing_dip_v) > 0.0001:
		var dip_acc := -144.0 * landing_dip - 24.0 * _landing_dip_v
		_landing_dip_v += dip_acc * dt
		landing_dip = clampf(landing_dip + _landing_dip_v * dt, -0.25, 0.08)
		if absf(landing_dip) < 0.0002 and absf(_landing_dip_v) < 0.0005:
			landing_dip = 0.0
			_landing_dip_v = 0.0
	# Critically-damped angular spring turning (unconditionally stable analytical step).
	if not is_down() and sitting == &"" and not yielded:
		var yaw_err := angle_difference(rotation.y, face_yaw)
		var omega := clampf(turn_rate * 1.15, 4.0, 48.0)
		if strike_host.is_valid() and fsm != null and fsm.state == ActionFSM.State.WINDUP:
			omega = maxf(omega, 30.0)           # P3: the hero has turned to his aim before the strike leaves
		var x := -yaw_err
		var e := exp(-omega * dt)
		var c1 := x
		var c2 := turn_velocity + omega * x
		var next_x := (c1 + c2 * dt) * e
		var next_v := (c2 - omega * (c1 + c2 * dt)) * e
		if is_swimming:                          # a body lying in the water comes round, it does not spin on the spot
			var most := lerpf(SWIM_TURN.x, SWIM_TURN.y, anim.swim_flat)
			next_x = x + clampf(next_x - x, -most * dt, most * dt)
			next_v = clampf(next_v, -most, most)
		rotation.y = wrapf(rotation.y + (next_x - x), -PI, PI)
		turn_velocity = next_v
		if absf(next_x) < 0.0005 and absf(turn_velocity) < 0.001:
			rotation.y = wrapf(face_yaw, -PI, PI)
			turn_velocity = 0.0
	else:
		turn_velocity = 0.0
	_yaw_rate = angle_difference(_prev_yaw, rotation.y) / maxf(dt, 0.0001)
	_prev_yaw = rotation.y
	# Subtle strafe & turn banking + torso heading lead.
	var target_bank := 0.0
	var target_lead := 0.0
	if not is_down() and sitting == &"" and not yielded:
		if is_on_floor():
			var local_h := global_transform.basis.inverse() * Vector3(velocity.x, 0.0, velocity.z)
			var strafe_frac := clampf(local_h.x / maxf(WALK, 0.1), -1.0, 1.0)
			var spd_frac := clampf(Vector2(velocity.x, velocity.z).length() / SPRINT, 0.0, 1.0)
			var turn_bank := clampf(_yaw_rate * 0.04 * spd_frac, -0.10, 0.10)
			target_bank = clampf(-strafe_frac * 0.11 - turn_bank, -0.15, 0.15)
		target_lead = clampf(angle_difference(rotation.y, face_yaw) * 0.35 + clampf(_yaw_rate * 0.03, -0.18, 0.18), -0.26, 0.26)
	move_bank_rad = lerpf(move_bank_rad, target_bank, 1.0 - exp(-10.0 * dt))
	if absf(move_bank_rad) < 0.0004 and absf(target_bank) < 0.0004:
		move_bank_rad = 0.0
	torso_lead_rad = lerpf(torso_lead_rad, target_lead, 1.0 - exp(-12.0 * dt))
	if absf(torso_lead_rad) < 0.0004 and absf(target_lead) < 0.0004:
		torso_lead_rad = 0.0
	anim.vy = vy_before if not is_on_floor() else velocity.y
	if is_on_floor() and not was_floor:
		anim.vy = vy_before


## Out of the water (lane prod-motion, 12-22): a body that goes at a bank, a wall, a landing or a jetty from the water and is
## stopped pulls itself onto its edge, after a short push, or at once with jump (SwimController.edge_over says where one can).
## From wading depth as well: most of the river's banks hold a man who already stands. The body goes up along the wall and
## then over the edge, in the open and with its own collision all the way; what comes into the way ends the climb. Armour
## makes it slower and costs wind; it never forbids it.
const CLIMB_PUSH_S := 0.22
const CLIMB_WET_M := 12.0            # so far from where he last was in the water its level still counts as his
var climb_out := true               # false: only a test's planted case
var _way := HeroWay.new()
var climb_ledges := true             # he pulls himself onto a ledge on dry land (_seek_ledge)
var climb := {}                      # {from, land, edge, dir, rise, t, dur, held}
var _push_t := 0.0
var _push_from := Vector3.ZERO      # where the push began, and the wall it goes against
var _push_wall := Vector3.ZERO
var _wet_level := -INF               # the water he is in, or came from and still stands lower than
var _wet_at := Vector3.ZERO


## Cloud SK act (athletics.act_climb).
func climbs_well() -> bool:
	return bool(athletic_mods.get("climb", false))


func climbing() -> bool:
	return not climb.is_empty() or on_line != null


## Somebody set him down elsewhere while he climbed (a wake, a load, a journey, a rescue): he is there, and has let go. The
## edge or the ladder he was at used to draw him back to it, however far that was.
const TAKEN_AWAY := 0.8              # m, more than a climb moves him in a tick
var _climb_at := Vector3.INF         # where his last tick of climbing left him

func _taken_away() -> bool:
	return _climb_at.is_finite() and global_position.distance_to(_climb_at) > TAKEN_AWAY


var on_line: LineClimb = null           # the ladder or the rope he is on
var _line_wait := 0.0
var _line_was: LineClimb = null
var _line_fade := 0.0                  # what is left of his hold on the one he just left
const LINE_FADE_S := 0.22


func _seek_line() -> void:
	if yielded or is_down() or saddle != null or sitting != &"" or fsm.is_attack() or fsm.state in [ActionFSM.State.BLOCK, ActionFSM.State.DODGE, ActionFSM.State.HITSTUN, ActionFSM.State.STAGGER]:
		return
	if move_dir.length_squared() < 0.01 and is_on_floor():
		return
	var l := LineClimb.seek(self, move_dir)
	if l == null:
		return
	var leg := ((rig.rest[&"lower_leg_l"] as Vector3).length() + (rig.rest[&"foot_l"] as Vector3).length()) * rig.scale.y
	l.stride = l.line.rung * maxf(1.0, floorf(0.9 * leg / l.line.rung)) if l.line.kind != &"rope" else 0.3
	l.kg = swim_controller.armour_of(SwimController.actor_key(slot, actor_id)) if swim_controller != null else 0.0
	on_line = l
	velocity = Vector3.ZERO
	knock = Vector3.ZERO
	noise.emit(&"land", global_position)
	_climb_at = global_position
	l.line.taken.emit(self)


func _line_step(dt: float) -> void:
	var l := on_line
	if _taken_away():
		_leave_line(&"fell")
		_line_fade = 0.0
		return
	var jumps := want_jump
	want_jump = false
	jump_buffer_t = 0.0
	velocity = Vector3.ZERO
	knock = Vector3.ZERO
	if swim_controller != null:
		in_water = bool(swim_controller.step_actor(SwimController.actor_key(slot, actor_id), self, Vector3.ZERO, 0.0, false, dt).get("in_water", false))
		velocity = Vector3.ZERO
	is_swimming = false
	_peak_fall_speed = 0.0
	if not is_instance_valid(l.line) or not l.line.is_inside_tree() or is_down() or dead or fsm.state == ActionFSM.State.STAGGER:
		_leave_line(&"fell")
		return
	var out := Vector3(l.line.global_basis.z.x, 0.0, l.line.global_basis.z.z).normalized()
	var push := -move_dir.dot(out) * 1.3
	push = clampf(push, -1.0, 1.0) if absf(push) > 0.3 else 0.0
	if jumps and l.t > 0.2:
		_leave_line(&"let_go")
		velocity = out * 1.8 + Vector3.UP * 2.0
		return
	var was := l.s
	var slid := l.slides
	var ended := l.step(push, want_crouch, vitals.is_winded(), dt)
	if l.caught and l.line.stuff != &"":
		noise.emit(StringName("rung_%s" % l.line.stuff), global_position + Vector3.UP)
	if l.slides != slid and ended == &"":
		noise.emit(&"slide_on" if l.slides else &"slide_off", global_position)
	elif slid and ended != &"":
		l.slides = true                              # (`_leave_line` ends it)
	vitals.spend(minf(vitals.stamina, (maxf(l.s - was, 0.0) * float(LineClimb.WIND[l.line.kind]) + float(LineClimb.HOLD_WIND[l.line.kind]) * dt) * (1.0 + l.kg / 45.0)))
	var to := l.where()
	if l.held() < 1.0:
		global_position = to
	else:
		move_and_collide(to - global_position)
		if global_position.distance_to(to) > 0.05:       # something is in his way: he stays where he is
			l.s = clampf(l.line.of(global_position).x, l.lowest(), l.highest())
			l.goes = 0.0
	rotation.y = lerp_angle(rotation.y, l.faces(), 1.0 - exp(-12.0 * dt))
	turn_velocity = 0.0
	_prev_yaw = rotation.y
	_yaw_rate = 0.0
	step_smooth *= exp(-14.0 * dt)
	rig.position.y = step_smooth
	_climb_at = global_position
	if ended == &"top":
		var e := SwimController.edge_over(self, -out, -INF, RADIUS)
		if e.is_empty():
			return                                   # a trapdoor shut, somebody standing there: he waits under it
		_leave_line(&"top")
		_begin_climb(e, -out)
	elif ended != &"":
		_leave_line(ended)


func _leave_line(how: StringName) -> void:
	var c := on_line.line
	if on_line.slides:
		on_line.slides = false
		noise.emit(&"slide_off", global_position)
	_line_was = on_line
	_line_fade = on_line.held()
	on_line = null
	_line_wait = LineClimb.AGAIN_S if how in [&"let_go", &"fell"] else 0.2
	if is_instance_valid(c):
		c.left.emit(self, how)


## A roll goes over the floor, not through it: whatever of him is lowest (sole, knee, seat, shoulder, hand) lies on it.
const ROLL_CLEAR := {&"foot_l": 0.09, &"foot_r": 0.09, &"lower_leg_l": 0.08, &"lower_leg_r": 0.08, &"hips": 0.20, &"torso": 0.18,
	&"head": 0.14, &"upper_arm_l": 0.10, &"upper_arm_r": 0.10, &"hand_l": 0.05, &"hand_r": 0.05}


func _roll_on_floor() -> void:
	var deep := -INF
	var inv := rig.global_transform.affine_inverse()
	for b: StringName in ROLL_CLEAR:
		deep = maxf(deep, float(ROLL_CLEAR[b]) - (inv * (rig.bones[b] as Node3D).global_position).y)
	# ... and through the whole of it something of him is on it: he goes round over his back, he does not somersault through the air.
	var u := clampf(fsm.clip_t / fsm.dodge_time(), 0.0, 1.0)
	rig.raise_body(maxf(deep, 0.0) if deep > 0.0 else deep * smoothstep(0.04, 0.16, u) * (1.0 - smoothstep(0.86, 1.0, u)))


## Each fist on its rung (or round the rope), where LineClimb says that hand is; it comes a hand's breadth off on its way.
func _hands_on_line(l: LineClimb, w: float) -> void:
	var c := l.line
	var across := c.global_basis.x
	for side: StringName in [&"_l", &"_r"]:
		var turn := 0.5 if side == &"_l" else 0.0
		var sgn := -1.0 if side == &"_l" else 1.0          # (he faces it: his left is at its -x)
		var aside := sgn * clampf(c.wide * 0.5 - 0.07, 0.0, 0.2) if c.kind != &"rope" else 0.0
		var on := c.at(l.s + l.hold(turn, 1.08), 0.03 + 0.07 * l.lifted(turn), aside)
		var upper := rig.bones[StringName("upper_arm" + side)] as Node3D
		var hand := rig.bones[StringName("hand" + side)] as Node3D
		var now := hand.global_transform * Vector3(0.0, -2.0 * S, 0.0)
		var sh := (upper.get_parent() as Node3D).global_transform * (rig.rest[StringName("upper_arm" + side)] as Vector3)
		rig.reach(side, now.lerp(on, w), sh + across * sgn * 0.5 + c.global_basis.z * 0.4 - Vector3(0.0, 0.5, 0.0), 2.0 * S, GRIP_ROLL)


func _seek_edge(before: Vector3, want: Vector3, jumps: bool, dt: float) -> void:
	if in_water:
		var key := SwimController.actor_key(slot, actor_id)
		_wet_level = float((swim_controller.state_of(key) if slot >= 0 else swim_controller.npc_state_of(actor_id)).get("water_y", -INF))
		_wet_at = global_position
	elif _wet_level > -INF and (is_on_floor() and global_position.y > _wet_level + SwimController.CLIMB_EDGE or global_position.distance_to(_wet_at) > CLIMB_WET_M):
		_wet_level = -INF
	var flat := Vector3(want.x, 0.0, want.z)
	var low := _wet_level > -INF and global_position.y < _wet_level + SwimController.CLIMB_EDGE
	if not low or flat.length() < 0.1 or is_down() or swim_vertical < -0.05:
		_push_t = 0.0
		return
	var dir := flat.normalized()
	# What stands in his way: a wall, or a deck's edge that takes him at the shoulder or the head (the engine calls that a
	# ceiling, and he would go on under the jetty).
	var lip := false
	for i in get_slide_collision_count():
		var n := get_slide_collision(i).get_normal()
		var flat_n := -Vector3(n.x, 0.0, n.z)
		if n.y < 0.7 and flat_n.length() > 0.25 and flat_n.normalized().dot(dir) > 0.4:
			_push_wall = flat_n.normalized()
			lip = n.y < -0.3 and in_water
			if _push_t <= 0.0:
				_push_from = before
				_push_t = 0.0001
			break
	# Against a steep bank he slides up and down and touches it only now and then: what counts is that he gets no further.
	if _push_t <= 0.0 or (global_position - _push_from).dot(dir) > 0.15 or _push_wall.dot(dir) < 0.4:
		_push_t = 0.0
		return
	_push_t += dt
	var wall := _push_wall
	if not jumps and not lip and _push_t < CLIMB_PUSH_S:     # a lip over the water: now, or he is under it
		return
	var e := SwimController.edge_over(self, wall, _wet_level, RADIUS)
	if e.is_empty():
		e = SwimController.edge_over(self, dir, _wet_level, RADIUS)
		wall = dir
	_push_t = 0.0
	if e.is_empty():
		return
	_begin_climb(e, wall)


func _begin_climb(e: Dictionary, wall: Vector3) -> void:
	var kg := swim_controller.armour_of(SwimController.actor_key(slot, actor_id)) if swim_controller != null else 0.0
	climb = e
	climb.from = global_position
	_climb_at = global_position
	climb.dir = wall
	climb.t = 0.0
	climb.held = 0.0
	climb.over = maxf((e.land as Vector3).y, (e.edge as Vector3).y) + 0.03
	climb.dur = lerpf(0.75, 1.5, clampf(float(e.rise) / 1.6, 0.0, 1.0)) * (1.0 + minf(kg, 60.0) / 60.0)
	if climbs_well():
		climb.dur = float(climb.dur) * WALL_HASTE
	else:
		vitals.spend(minf(vitals.stamina, float(e.rise) * (4.0 + 0.35 * kg)))
	_find_grips()
	velocity = Vector3.ZERO
	knock = Vector3.ZERO
	noise.emit(&"land", global_position)


## Whether he goes round what he walks at (HeroWay): out of a fight, on his feet, on land.
func goes_round() -> bool:
	return not in_water and saddle == null and sitting == &"" and not yielded and not is_down() and not fsm.is_busy() and fsm.state != ActionFSM.State.BLOCK and not rival_at.is_finite()


## On dry land the same climb, asked for with jump: at a wall he stands before he takes its edge at once, up to CLIMB_STAND
## over his feet; a higher one he catches in the jump, as long as he keeps going at it. What a jump clears by itself is
## jumped, and walking against a wall is never a climb. In a blow or behind his shield his hands are not free.
const LEDGE_LOW := 0.68              # m over his feet: no higher is a jump (JUMP_V)
const LEDGE_CATCH_V := 1.6           # m/s upward: still faster than that he is on his way up

func _seek_ledge(want: Vector3, jumps: bool) -> void:
	var flat := Vector3(want.x, 0.0, want.z)
	if in_water or crouched or yielded or is_down() or saddle != null or flat.length() < 0.1 or fsm.is_attack() or fsm.state in [ActionFSM.State.BLOCK, ActionFSM.State.DODGE, ActionFSM.State.HITSTUN, ActionFSM.State.STAGGER]:
		return
	var catching := not is_on_floor() and _jumped_this_air and velocity.y < LEDGE_CATCH_V
	if not jumps and not catching:
		return
	var dir := flat.normalized()
	var wall := Vector3.ZERO
	for i in get_slide_collision_count():
		var n := get_slide_collision(i).get_normal()
		var flat_n := -Vector3(n.x, 0.0, n.z)
		if absf(n.y) < 0.3 and flat_n.normalized().dot(dir) > 0.6:
			wall = flat_n.normalized()
			break
	if wall == Vector3.ZERO:
		return
	var e := SwimController.edge_over(self, wall, -INF, RADIUS, WALL_MORE_M if climbs_well() else 0.0)
	if e.is_empty() or float(e.rise) < (0.35 if catching else LEDGE_LOW):
		return
	if float(e.rise) > SwimController.CLIMB_STAND + 0.1:
		wall_steps += 1
	_begin_climb(e, wall)


## Up along the wall first, over the edge when his feet are clear of it.
func _climb_step(dt: float) -> void:
	velocity = Vector3.ZERO
	if _taken_away():
		climb = {}
		_peak_fall_speed = 0.0
		return
	var state := {}
	if swim_controller != null:
		state = swim_controller.step_actor(SwimController.actor_key(slot, actor_id), self, Vector3.ZERO, 0.0, false, dt)
		velocity = Vector3.ZERO
	in_water = bool(state.get("in_water", false))
	is_swimming = false
	want_jump = false
	jump_buffer_t = 0.0
	climb.t = float(climb.t) + dt
	var u := clampf(float(climb.t) / float(climb.dur), 0.0, 1.0)
	var from: Vector3 = climb.from
	var land: Vector3 = climb.land
	var over := smoothstep(0.6, 0.96, u)
	if over > 0.0:
		from += (climb.aside as Vector3) - (climb.dir as Vector3) * float(climb.lean)
	var to := Vector3(lerpf(from.x, land.x, over), lerpf(from.y, float(climb.over), smoothstep(0.12, 0.62, u)), lerpf(from.z, land.z, over))
	if over <= 0.0:
		to += ((climb.aside as Vector3) - (climb.dir as Vector3) * float(climb.lean)) * smoothstep(0.0, 0.12, u)
	move_and_collide(to - global_position)
	_climb_at = global_position
	climb.held = float(climb.held) + dt if global_position.distance_to(to) > 0.12 else 0.0
	rotation.y = lerp_angle(rotation.y, atan2((climb.dir as Vector3).x, (climb.dir as Vector3).z), 1.0 - exp(-12.0 * dt))
	turn_velocity = 0.0
	_prev_yaw = rotation.y
	_yaw_rate = 0.0
	step_smooth *= exp(-14.0 * dt)
	rig.position.y = step_smooth
	if u >= 1.0 or float(climb.held) > 0.25 or is_down() or dead or fsm.state in [ActionFSM.State.STAGGER, ActionFSM.State.HITSTUN]:
		_foot_y = INF
		if u >= 1.0:
			hauled_m += maxf(float(climb.rise), 0.0)
		climb = {}
		_peak_fall_speed = 0.0
		if u >= 1.0:
			apply_floor_snap()


static func _by_edge(at: Vector3, edge: Vector3, dir: Vector3) -> Vector2:
	return Vector2((at - edge).dot(dir), at.y - edge.y)


## Where each hand can lie on the edge, found once as he begins: the edge as it is drawn at that very place (a slanting bank's
## edge is not as far off at the left hand as at the right; the ground's collider is smoother than its blocks), with room over
## it for the fist and before it for the forearm. A hand that finds no such place does not grip.
const GRIP_WIDE: Array[float] = [0.24, 0.17, 0.32]
const GRIP_IN := Vector2(0.03, 0.035)        # the middle of the fist from the edge: over it, up
const GRIP_ROLL := 1.0 * S                   # the most a shoulder gives toward a hold; what is further is not reached yet


func _find_grips() -> void:
	var dir: Vector3 = climb.dir
	var across := Vector3.UP.cross(dir)
	climb.grips = {}
	for side: StringName in [&"_l", &"_r"]:
		for wide in GRIP_WIDE:
			var g := _grip_at((climb.edge as Vector3) + across * wide * (1.0 if side == &"_l" else -1.0), dir)
			if g.is_finite():
				climb.grips[side] = g
				break


func _top_at(p: Vector3, up := 0.22) -> float:
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * up, p + Vector3.DOWN * 0.22, 1, [get_rid()]))
	return (h.position as Vector3).y if not h.is_empty() and (h.normal as Vector3).y > 0.7 else -INF


func _grip_at(near: Vector3, dir: Vector3) -> Vector3:
	var at := Vector3.INF
	for i in 15:
		var p := near + dir * (0.05 * float(i) - 0.35)
		if _top_at(p) == -INF:
			continue
		var clear := p - dir * 0.05
		for _k in 4:
			var mid := (clear + p) * 0.5
			if _top_at(mid) == -INF:
				clear = mid
			else:
				p = mid
		at = Vector3(p.x, _top_at(p), p.z)
		break
	if not at.is_finite():
		return Vector3.INF
	var drawn: Callable = swim_controller.drawn_ground if swim_controller != null else Callable()
	if drawn.is_valid() and absf(float(drawn.call(at.x + dir.x * 0.4, at.z + dir.z * 0.4)) - _top_at(at + dir * 0.4)) < 0.2:      # (a landing is drawn where it is hit)
		var lip := Vector3.INF
		for i in 28:
			var p := at + dir * (0.04 * float(i) - 0.5)
			if absf(float(drawn.call(p.x, p.z)) - at.y) >= 0.2:
				continue
			var clear := p - dir * 0.04
			for _k in 3:
				var mid := (clear + p) * 0.5
				if absf(float(drawn.call(mid.x, mid.z)) - at.y) < 0.2:
					p = mid
				else:
					clear = mid
			lip = Vector3(p.x, float(drawn.call(p.x, p.z)), p.z)
			break
		if not lip.is_finite():
			return Vector3.INF
		at = lip
	var room := PhysicsShapeQueryParameters3D.new()
	var fist := SphereShape3D.new()
	fist.radius = 0.05
	room.shape = fist
	room.collision_mask = 1
	room.exclude = [get_rid()]
	room.transform.origin = at + dir * GRIP_IN.x + Vector3(0.0, 0.09, 0.0)
	var space := get_world_3d().direct_space_state
	if not space.intersect_shape(room, 1).is_empty():
		return Vector3.INF
	var arm := PhysicsRayQueryParameters3D.create(at - dir * 0.09 + Vector3(0.0, 0.05, 0.0), at - dir * 0.16 + Vector3(0.0, -0.22, 0.0), 1, [get_rid()])
	return at if space.intersect_ray(arm).is_empty() else Vector3.INF


## Each fist on its place on the edge, as long as his arm reaches it from a shoulder that stays in its socket.
func _hands_on_edge() -> void:
	var u := float(climb.t) / float(climb.dur)
	var w := smoothstep(0.0, 0.12, u) * (1.0 - smoothstep(0.7, 0.86, u)) * smoothstep(0.35, 0.8, float(climb.rise))
	if w <= 0.0:
		return
	var dir: Vector3 = climb.dir
	var across := Vector3.UP.cross(dir)
	for side: StringName in climb.grips:
		var sgn := 1.0 if side == &"_l" else -1.0
		var upper := rig.bones[StringName("upper_arm" + side)] as Node3D
		var hand := rig.bones[StringName("hand" + side)] as Node3D
		var now := hand.global_transform * Vector3(0.0, -2.0 * S, 0.0)
		var on := (climb.grips[side] as Vector3) + dir * GRIP_IN.x + Vector3(0.0, GRIP_IN.y, 0.0)
		var sh := (upper.get_parent() as Node3D).global_transform * (rig.rest[StringName("upper_arm" + side)] as Vector3)
		var arm := (rig.rest[StringName("lower_arm" + side)] as Vector3).length() + (rig.rest[StringName("hand" + side)] as Vector3).length() + 2.0 * S
		var holds := w * (1.0 - smoothstep(0.0, 0.16, sh.distance_to(on) - arm - GRIP_ROLL))
		if holds <= 0.0:
			continue
		var pole := sh + across * sgn * 0.6 - dir * 0.5 + Vector3(0.0, 0.1, 0.0)
		rig.reach(side, now.lerp(on, holds), pole, 2.0 * S, GRIP_ROLL)


## Continuous-collision backstop for falls (fall-through fix): if this tick moved the feet down past a
## walkable world surface straight below the body (a vertical ray from last tick's waist height to the
## new feet hits an upward face above the feet), the capsule went through it: put the feet back on top.
func _fall_guard(before: Vector3) -> void:
	if is_on_floor() or global_position.y > before.y - 0.02:
		return
	var from := Vector3(global_position.x, before.y + HEIGHT * 0.5, global_position.z)
	var q := PhysicsRayQueryParameters3D.create(from, global_position, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or (hit.normal as Vector3).y < 0.7 or (hit.position as Vector3).y <= global_position.y + 0.01:
		return
	global_position.y = (hit.position as Vector3).y + 0.01
	velocity.y = 0.0
	fall_guards += 1
	apply_floor_snap()


## Out of the water with the ordinary jump: with the stick at an edge he cannot walk up, and jump pressed or held, it carries until
## his feet are over the edge, never faster than JUMP_V. True while it lasts.
func _leap(dir: Vector3, asked: bool, water_y: float, dt: float) -> bool:
	if _leap_left <= 0.0:
		_leap_wait = maxf(0.0, _leap_wait - dt)
		if not leap_out or not asked or not in_water or _leap_wait > 0.0 or dir == Vector3.ZERO or crouched or yielded or is_down() or sitting != &"":
			return false
		_leap_wait = 0.1                      # (held, he looks for an edge ten times a second)
		for turn in LEAP_TURN:
			_leap_dir = dir.rotated(Vector3.UP, turn)
			_leap_top = _edge_over(_leap_dir, water_y)
			if _leap_top != INF:
				break
		if _leap_top == INF or climb_out and not SwimController.edge_over(self, _leap_dir, water_y, RADIUS).is_empty():
			return false                      # (where his hands find an edge he climbs: _seek_edge, as he touches it)
		_leap_left = LEAP_S
		_leap_from = global_position
		noise.emit(&"jump", global_position)
	_leap_left -= dt
	if _leap_left <= 0.0 or is_down() or (is_on_floor() and global_position.y > _leap_top - 2.0 * S):
		_leap_left = 0.0
		return false
	var up := _leap_top + 1.5 * S - global_position.y
	if _leap_back > 0.0 and up > 0.1:         # out from under the lip, then up before it, then over it
		var gone := (_leap_from - global_position).dot(_leap_dir)
		velocity = _leap_dir * (-LEAP_SPEED if gone < _leap_back - 0.02 else 0.0) + Vector3.UP * (JUMP_V if gone > _leap_back - 0.05 else 0.0)
		return true
	if up < S:                               # he is over the edge: with floor under him the jump is done (it bore him on, over a dyke and off its far side)
		var under := KinematicCollision3D.new()
		if test_move(global_transform, Vector3.DOWN * (3.0 * S), under) and under.get_normal().y > cos(deg_to_rad(SLOPE_MAX_ANGLE_DEG)):
			_leap_left = 0.0
			return false
	velocity.y = minf(JUMP_V, sqrt(2.0 * GRAVITY * up)) if up > 0.0 else maxf(velocity.y, -MAX_FALL) - GRAVITY * dt
	velocity.x = _leap_dir.x * LEAP_SPEED
	velocity.z = _leap_dir.z * LEAP_SPEED
	return true


## Under water a bank is no wall. One he could walk on land he walks (in plate his weight drove him into it, and 45 degrees held him
## fast); a steeper one, up to about 78 degrees, he goes up with hands and feet while jump is held, until a jump takes him out or it lies dry.
func _scramble(dir: Vector3, asked: bool) -> void:
	if not leap_out or not (asked or is_on_floor()) or not in_water or dir == Vector3.ZERO or crouched or yielded or is_down() or sitting != &"":
		return
	var kc := KinematicCollision3D.new()
	if test_move(global_transform.translated(Vector3.UP * 1.5 * S), dir * 0.2, kc):      # (not the bed he stands on)
		var n := kc.get_normal()
		var along := dir - n * n.dot(dir)
		if n.y > (0.2 if asked else cos(deg_to_rad(SLOPE_MAX_ANGLE_DEG))) and along.y > 0.0:
			velocity = along.normalized() * SCRAMBLE


func leaping() -> bool:
	return _leap_left > 0.0


## The height of the lowest floor he can stand on just beyond what stops him, or INF: nothing stops him, nothing within reach, no room.
## Under a landing's lip it is looked for from a little further back (_leap_back).
func _edge_over(dir: Vector3, water_y: float) -> float:
	var kc := KinematicCollision3D.new()
	var steep := cos(deg_to_rad(SLOPE_MAX_ANGLE_DEG))
	var here := global_transform
	var step := Vector3.UP * (MAX_STEP * S)
	var foot := here if test_move(here, step) else here.translated(step)       # (what he can step up needs no jump)
	if not test_move(foot, dir * LEAP_FAR[-1], kc) or kc.get_normal().y > steep:
		return INF
	var reach := minf(LEAP_UP, water_y + LEAP_OVER - here.origin.y) + S
	if reach < S:
		return INF
	for back in LEAP_BACK:
		if back > 0.0 and test_move(here, -dir * back):
			break
		var from := here.translated(-dir * back)
		var most := reach
		if test_move(from, Vector3.UP * most, kc):
			most = kc.get_travel().y              # a deck over his head
		for h in range(MAX_STEP, int(most / S) + 1):
			for far in LEAP_FAR:
				var up := from.translated(Vector3.UP * (h * S))
				if test_move(up, dir * far):
					break
				up.origin += dir * far
				if not test_move(up, Vector3.DOWN * (h * S), kc) or kc.get_normal().y < steep:
					continue
				var top := up.origin.y + kc.get_travel().y
				if top > water_y - 0.3 and top > here.origin.y + 2.0 * S:
					_leap_back = back
					return top
	return INF


## Up a 1..MAX_STEP voxel ledge without jumping: if we were stopped by a wall while trying to move, try
## the same move from 1..MAX_STEP voxels higher; if that is clear, go there and settle onto the step.
## The jump in height is hidden by step_smooth (the rig and camera glide up over ~0.15 s).
## Under something that leans over him (a cactus pad, a crystal, a boulder's flank) floor and overhang both reach into the margin that
## move_and_slide() keeps: it cannot give both their due, and each of its moves ends where it began, whichever way he turns, for good.
## If he got nowhere although the way is free to a finer margin, he goes that way (test_plant_bodies PB6, PB7).
func _slip_out(before: Vector3, want: Vector3, dt: float) -> void:
	var flat := Vector3(want.x, 0, want.z)
	var step := flat * dt
	if slip_look_m <= 0.0 or flat.length() < 0.05 or Vector2(global_position.x - before.x, global_position.z - before.z).length() > step.length() * 0.1:
		_nowhere = maxi(_nowhere - 1, 0)
		return
	_nowhere = mini(_nowhere + 1, SLIP_AFTER)           # (a crowd at a wall asks six times a second each, not sixty)
	if _nowhere < SLIP_AFTER:
		return
	var along := flat.slide(get_floor_normal()).normalized() if is_on_floor() else flat.normalized()
	# From a little over the floor he may be pressed into, and up a slope as it runs: whatever is met then is in his way.
	if test_move(global_transform.translated(Vector3.UP * slip_look_m * 0.5), along * maxf(step.length(), slip_look_m), null, 0.001):
		_nowhere = 0
		return
	global_position += along * step.length()


## Between two faces both too steep to stand on (a notch in a crag) nothing bears him and nothing lets him fall: not on a floor he cannot
## jump either, and he hung there for good. So he works himself out of it: over the notch's lip, no higher than a jump, to where he comes
## down lower than he hangs, or stands; hand over hand, not in a leap. Never over a lip higher than a jump from where he last stood: out of a true
## pit it is no way, and no way up a crag.
const WEDGE_S := 0.5                 # so long he hangs, touching the faces that hold him, before he does something (longer than a jump up a wall)
const WEDGE_PLAYER_S := 0.9          # a player presses into walls on purpose: longer than a jump up one
var wedge_wait := 0.0                # tests: another wait
var wedge_again := 0.0               # after a look that found nothing he looks again so soon (0: he waits the whole time anew)
const WEDGE_ROOM := 0.35             # m: who twitches and hops within it, never on a floor, hangs (pressed against a wall he never lay still)
const WEDGE_LIFT := [0.12, 0.25, 0.4, 0.6]
const WEDGE_FAR := [0.3, 0.6, 1.0, 1.4]
const WEDGE_V := 1.4                 # m/s
const WEDGE_FOOT_S := 0.15           # so long he has a floor under him before he stands: in a notch it comes and goes by the tick
var freed := 0                       # how often he worked himself out (tests)
static var works_free := true        # tests plant the fault with it
var _wedge_at := Vector3.INF
var _wedge_t := 0.0
var _wedge_fell := 0.0               # m/s: how fast he truly fell before something held him
var _floor_t := 0.0
var _wedge_low := INF                # the lowest his feet were in this hanging
var _wedge_way: Array[Vector3] = []
var _stood_y := INF
const SHUN_S := 2.0
var _shun_t := 0.0                   # so long yet he keeps out of the notch he left
var _shun := Vector3.ZERO

func _work_free(vy: float, dt: float) -> void:
	if works_free and (leaping() or climbing()):
		_wedge_way.clear()
		_wedge_at = Vector3.INF
		return
	var on_ground := is_on_floor()
	# Pressed against one of the two faces he "has a floor" (their pushes add up to one that stands upright), and hung there all the same.
	if on_ground and works_free and move_dir.length_squared() > 0.01 and get_position_delta().length() < 0.2 * dt and not _ground_about():
		on_ground = false
	_floor_t = _floor_t + dt if on_ground else 0.0
	if not works_free or in_water or saddle != null or sitting != &"" or _floor_t > WEDGE_FOOT_S:
		if _floor_t > WEDGE_FOOT_S or in_water:
			_stood_y = global_position.y
		_wedge_at = Vector3.INF
		_wedge_way.clear()
		return
	if not _wedge_way.is_empty():
		var to: Vector3 = _wedge_way[0]
		var step := (to - global_position).limit_length(WEDGE_V * dt)
		if test_move(global_transform, step, null, 0.001):           # something has come into his way since
			_wedge_way.clear()
			return
		global_position += step
		velocity = Vector3.ZERO
		_peak_fall_speed = 0.0
		if global_position.distance_to(to) < 0.01:
			_wedge_way.remove_at(0)
			if _wedge_way.is_empty() and slot < 0:
				_shun_t = SHUN_S
		return
	# He hangs who gets neither aside nor down, whatever he does upward: every jump out of a notch that fell back into it had begun it anew.
	if not _wedge_at.is_finite() or Vector2(_wedge_at.x - global_position.x, _wedge_at.z - global_position.z).length() > WEDGE_ROOM or global_position.y < _wedge_low - WEDGE_ROOM:
		_wedge_at = global_position
		_wedge_low = global_position.y
		_wedge_t = 0.0
		_wedge_fell = _peak_fall_speed
		return
	if get_slide_collision_count() > 0:
		_wedge_t += dt
		# What holds him has taken his fall: it went on growing to 15 m/s while he hung, and drove him down into the rock itself.
		if _wedge_t > 0.1 and velocity.y < -1.0 and get_position_delta().y > velocity.y * dt * 0.25:
			velocity.y = -1.0
			_peak_fall_speed = minf(_peak_fall_speed, _wedge_fell)      # nor does he land with a speed he never had
	elif _wedge_t == 0.0:
		_wedge_fell = _peak_fall_speed
	_wedge_low = minf(_wedge_low, global_position.y)
	var wait := wedge_wait if wedge_wait > 0.0 else (WEDGE_PLAYER_S if slot >= 0 else WEDGE_S)
	if _wedge_t < wait or vy > 0.0:
		return
	_wedge_t = wait - wedge_again if wedge_again > 0.0 else 0.0
	var firm := cos(floor_max_angle)
	var best := -0.08                                                # so much lower at least, or it is no way out
	var most := WEDGE_LIFT[-1] as float + minf(_stood_y, _wedge_low) - global_position.y      # (he never stood: he was let down here)
	var kc := KinematicCollision3D.new()
	# One who jumps against a wall, or stays pressed to it, touches no floor for long either, but he comes down on ground: he hangs nowhere.
	if _firm_under(global_position, firm, WEDGE_ROOM + WEDGE_LIFT[-1]):
		_wedge_at = Vector3.INF
		return
	for step_up: float in WEDGE_LIFT:
		var lift := minf(step_up, most)                                  # (a lip a finger under the most he may was refused: he had sunk by that much)
		var up := Vector3.UP * lift
		if lift < 0.05 or test_move(global_transform, up, null, 0.001):
			break
		for k in 16:
			var dir := Vector3.RIGHT.rotated(Vector3.UP, TAU * float(k) / 16.0)
			for far: float in WEDGE_FAR:
				if test_move(global_transform.translated(up), dir * far, null, 0.001):
					break
				var ends := global_transform.translated(up + dir * far)
				var lands := test_move(ends, Vector3.DOWN * 2.5, kc)
				if not lands:                                                # over a drop: he may walk off it, nobody sets him there
					continue
				var dy := lift + kc.get_travel().y + global_position.y - _wedge_low
				var worth := dy + far * 0.1
				if kc.get_normal().y > firm:                                # where he can stand is out: the nearest such place; else what lies lower
					worth = (-100.0 if _firm_under(ends.origin + kc.get_travel(), firm) else -50.0) + far + absf(dy) * 0.5
				if worth < best:
					best = worth
					_wedge_way = [global_position + up, ends.origin]
		if not _wedge_way.is_empty():
			freed += 1
			_shun = global_position
			return                                                   # the lowest lip that serves
		if lift >= most:
			break


## A townsman whose way leads on over the notch he has just left does not walk back into it at once: a step away from it, and he goes along it.
func _past_notch(dt: float) -> Vector3:
	_shun_t -= dt
	var off := Vector3(global_position.x - _shun.x, 0.0, global_position.z - _shun.z)
	if off.length() < 0.01 or off.length() > 1.5 or move_dir.dot(off) >= 0.0:
		return move_dir
	var out := off.normalized()
	if off.length() < 0.75:
		return out * 0.6 if _firm_under(global_position + out * 0.35, cos(floor_max_angle)) else Vector3.ZERO
	return move_dir - out * move_dir.dot(out)


## Whether anything he could stand on lies under him: under his middle, or under the round of his foot (on a rim, on a beam).
func _ground_about() -> bool:
	var firm := cos(floor_max_angle)
	if _firm_under(global_position, firm):
		return true
	for k in 8:
		if _firm_under(global_position + Vector3.RIGHT.rotated(Vector3.UP, TAU * float(k) / 8.0) * RADIUS * 0.9, firm):
			return true
	return false


## Whether there is ground to stand on under his middle: on a lip's edge his round foot holds as well, with him over the notch yet.
func _firm_under(foot: Vector3, firm: float, deep := 0.3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(foot + Vector3.UP * 0.3, foot + Vector3.DOWN * deep, collision_mask, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return not hit.is_empty() and (hit["normal"] as Vector3).y > firm


func _step_up(before: Vector3, want: Vector3, dt: float, was_floor: bool) -> void:
	var flat := Vector3(want.x, 0, want.z)
	if flat.length() < 0.05 or not is_on_wall():
		return
	var moved := Vector3(global_position.x - before.x, 0, global_position.z - before.z)
	if moved.length() > flat.length() * dt * 0.8:
		return                                    # we got where we wanted; nothing to climb
	# Only a wall in the way is climbed: one behind the body (it was carried back into it, falling off a
	# stair's foot walking backwards) is not a ledge to step onto. Without this a body landing against a
	# wall behind it hopped 3 voxels toward where it wanted to go, counted as a mantle (test_houses, 2005;
	# game/: actors/player/tests/test_house_back.gd).
	if get_wall_normal().dot(flat.normalized()) > 0.3:
		return
	var reach := MAX_STEP if was_floor else AIR_STEP
	var xf := Transform3D(global_transform.basis, before)
	# The spike's step-over (slides along a side wall, short steps onto narrow treads, a step must land) is for
	# player bodies (slot >= 0, or driven by a PlayerController). The inn's regulars keep the reference step: with the new one their straight-line
	# walks to the fire wedged at the stair foot and the door (gate_run G3: 0 throws in 90 s; 1 throw in 10 s
	# with the reference step).
	var player := slot >= 0 or step_over
	# A player's shortest step is a voxel. On the floor he may also slide along what he meets aslant (_step_over): there the heights are
	# tried; straight at a wall, or in the air, no step of his gets past what bars the shortest (tests/perf/test_wall_step.gd).
	var ahead := flat.normalized()
	if steps_known and (not player or not was_floor or get_wall_normal().dot(ahead) < -HEAD_ON) and _barred(before, ahead * (S if player else maxf(flat.length() * dt, 3.0 * S)), reach):
		return
	for h in range(1, reach + 1):
		var up := Vector3(0, h * S, 0)
		if test_move(xf, up):
			return                                # head hits something: no room to step
		var step: Vector3
		if player:
			step = _step_over(Transform3D(xf.basis, before + up), flat, dt, was_floor)
			if step == Vector3.INF:
				continue
		else:
			_slid = false
			step = flat.normalized() * maxf(flat.length() * dt, 3.0 * S)
			if test_move(Transform3D(xf.basis, before + up), step):
				continue
		# Clear at this height: move there and settle down onto the tread.
		var slid := _slid                     # a slide along a wall or a short (narrow-tread) step
		var was := global_position
		global_position = before + up + step
		var kc := KinematicCollision3D.new()
		var landed := test_move(global_transform, Vector3(0, -h * S, 0), kc)
		if landed:
			global_position += kc.get_travel()
		var rise := global_position.y - before.y
		# A step must land: from the floor on something higher, from the air on anything. (proto-0.1 kept
		# a lift that landed on nothing: a player grazing a wall at a stair head walked on air, a voxel up
		# a frame.) A slide or a short step must also have floor under the body, or rubbing a wall (its
		# braces, sills, rails) would climb it.
		if player and (not landed or (was_floor and rise < 0.25 * S) or (slid and not _floor_under_centre())):
			global_position = was
			continue
		if player and landed and steps_ask and not _could_stand(kc, flat.normalized()):
			global_position = was
			continue
		# Everybody else keeps the reference step (above), but he too wants ground under the foot he sets: a leap against a wall came
		# down on nothing, or on a face nobody stands on, and the next one began there. So he went up a cleft of 66 degrees.
		if not player and others_ask and (not landed and not was_floor or landed and not _could_stand(kc, flat.normalized())):
			global_position = was
			continue
		if rise > 0.0:
			step_smooth -= rise
			if not player and steps_eased_along:
				step_behind -= step - flat * dt
		if velocity.y < 0.0:
			velocity.y = 0.0
		apply_floor_snap()
		if was_floor:
			ground_steps += 1
		else:
			air_steps += 1
			hauled_m += maxf(rise, 0.0)
			_foot_y = INF
		return


## Whether the `step` ends in something at every height up to `reach` voxels: what of his body is in the same place at all of them (the
## capsule less the heights between) would stand in it. Two questions for up to eight moves tried in vain, each tick, by everybody who
## presses against a wall, a table or another man: a third of what a brawl in the Flagon cost. Held in by more than the margins a tried
## move is pushed out by; and who stands IN something is pushed out of it by a tried move, further than that, so for him it is false.
## It bars no step that a tried move finds clear (test_brawl_cost). False: the heights are tried.
const STEP_PUSHED := 0.01
const HEAD_ON := 0.7                  # (cosine) so straight at a wall that no slide along it is tried
static var barred_in := 0.03
static var steps_known := true        # (false: every height is tried, as it was: the tests hold the two against each other)
var _bar_ask: PhysicsShapeQueryParameters3D = null


func _barred(before: Vector3, step: Vector3, reach: int) -> bool:
	var tall := _capsule.height - (reach - 1) * S - 2.0 * barred_in
	var wide := _capsule.radius - barred_in
	if wide <= 0.0 or tall <= 2.0 * wide:
		return false
	if _bar_ask == null:
		_bar_ask = PhysicsShapeQueryParameters3D.new()
		_bar_ask.shape = CapsuleShape3D.new()
	_bar_ask.collision_mask = collision_mask
	var but: Array[RID] = [get_rid()]
	for b: PhysicsBody3D in get_collision_exceptions():
		but.append(b.get_rid())
	_bar_ask.exclude = but
	var mid := before + Vector3.UP * (reach + 1) * 0.5 * S
	return _stands_in(mid + step, wide, tall) and not _stands_in(before, _capsule.radius - STEP_PUSHED, _capsule.height - 2.0 * STEP_PUSHED)


## Whether a capsule of this size would stand in something with his feet at `at`.
func _stands_in(at: Vector3, wide: float, tall: float) -> bool:
	var cap := _bar_ask.shape as CapsuleShape3D
	cap.radius = minf(wide, cap.radius)              # (a capsule keeps its height over twice its radius: narrow first)
	cap.height = tall
	cap.radius = wide
	var xf := Transform3D(global_transform.basis, at) * _shape.transform
	_bar_ask.transform = xf
	return not get_world_3d().direct_space_state.intersect_shape(_bar_ask, 1).is_empty()


## The horizontal move onto a step from a raised transform, or Vector3.INF if none is clear. Tries the
## usual reach (one tick's travel, at least 3 voxels) and then shorter ones, so a tread shallower than
## the capsule's radius past the nose still takes the foot (scale fix: 2-deep reference door steps and
## stair treads). Where the move grazes a side wall or balustrade (a hit whose normal is mostly across the
## move, not against it), the move slides along that wall instead: a player climbing a stair while
## rubbing its side wall used to stop dead on the flight. Slides only from the floor (slide_ok), and the
## caller keeps a slid or short step only if it lands on something higher with floor under the body (a
## short step that lands on nothing would let a body pressed to a wall levitate up it, a mantle a frame).
func _step_over(from: Transform3D, flat: Vector3, dt: float, slide_ok: bool) -> Vector3:
	var dir := flat.normalized()
	var kc := KinematicCollision3D.new()
	_slid = false
	var first := true
	for dist: float in [maxf(flat.length() * dt, 3.0 * S), 2.0 * S, 1.0 * S]:
		var step := dir * dist
		if not test_move(from, step, kc):
			_slid = not first                     # a short step: kept only if it lands (see _step_up)
			return step
		first = false
		var n := kc.get_normal()
		n.y = 0.0
		if not slide_ok or n.length() < 0.5:
			continue
		n = n.normalized()
		if absf(n.dot(dir)) > 0.5:
			continue                              # the riser itself (or a wall ahead): try shorter
		var slide := step - n * minf(step.dot(n), 0.0) + n * 0.15 * S
		if slide.length() > 0.5 * S and not test_move(from, slide):
			_slid = true
			return slide
	return Vector3.INF


## Whether the ground a step came down on is no steeper than he can stand on. The touch itself does not tell: on a stair's edge
## the round foot meets it as steeply as on a hillside. The face just past it does: a tread is level, a hillside is not.
func _could_stand(kc: KinematicCollision3D, dir: Vector3) -> bool:
	var least := cos(floor_max_angle + 0.01)
	if kc.get_normal().y >= least:
		return true
	var at := kc.get_position() + dir * 0.04
	var q := PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.3, 0), at - Vector3(0, 0.2, 0), 1, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit.is_empty() or (hit["normal"] as Vector3).y >= least or bank_asks and _low_bank(kc.get_position(), dir, least)


## Whether the steep ground at `at` is only the side of a low bank: within BANK_REACH_M on, and no more than BANK_M up, lies ground he can
## stand on. A hillside has none; the bank before a dungeon's mouth, a ditch's edge and a terrace have, and he goes up them as he did.
func _low_bank(at: Vector3, dir: Vector3, least: float) -> bool:
	var space := get_world_3d().direct_space_state
	for k in range(1, 7):
		var p := at + dir * (BANK_REACH_M / 6.0 * float(k))
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, BANK_M, 0), p - Vector3(0, 0.2, 0), 1, [get_rid()]))
		if not hit.is_empty() and (hit["normal"] as Vector3).y >= least:
			return true
	return false


## A walkable surface under the capsule's centre within a step and a bit below the feet (a stair tread
## or the tread just below it), not only under the rim (a wall's proud brace or a balustrade rail).
func _floor_under_centre(down := (MAX_STEP + 1.5) * S) -> bool:
	var from := global_position + Vector3(0, S, 0)
	var to := global_position - Vector3(0, down, 0)
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))
	return not hit.is_empty() and (hit.normal as Vector3).y > 0.7


func _crouch(want: bool) -> void:
	if want and not crouched:
		crouched = true
		_capsule.height = CROUCH_HEIGHT
		_shape.position.y = CROUCH_HEIGHT * 0.5
	elif not want and crouched:
		if test_move(global_transform, Vector3(0, HEIGHT - CROUCH_HEIGHT, 0)):
			return                                # no headroom to stand
		crouched = false
		_capsule.height = HEIGHT
		_shape.position.y = HEIGHT * 0.5


# ---------- animation timing hooks ----------

## Emits one anim_event with the common fields filled in (see the signal). Hosts that resolve a blow outside
## the rig (the valley's player melee against encounter fighters) call notify_contact() instead.
func emit_anim_event(kind: StringName, extra := {}) -> void:
	var info := {actor = self, actor_id = actor_id, slot = slot, family = family,
		stance = anim.get_effective_weapon_stance() if anim else &"", dir = fsm.dir if fsm else &"",
		heavy = fsm.heavy if fsm else false, swing_id = fsm.swing_id if fsm else 0, clock = _clock,
		tip = _segment()[1] if rig != null else global_position}
	info.merge(extra, true)
	anim_event.emit(kind, info)


## A host resolved this actor's blow itself (valley melee vs encounter fighters): the contact beat.
## How often his guard has been beaten down running (see _pressed_home).
func guard_broken_row() -> int:
	return _guard_broken_row


## His guard is beaten down once more. True when that is once too often: the player's own guard, `in_row` times with no
## blow blocked, parried, rolled from or landed between, none longer than `forget_s` after the last.
func _pressed_home() -> bool:
	if not is_player():
		return false
	var ph: Dictionary = (CombatData.vitals().get("guard", {}) as Dictionary).get("press_home", {})
	_guard_broken_row = _guard_broken_row + 1 if _clock - _guard_broken_at <= float(ph.get("forget_s", 12.0)) else 1
	_guard_broken_at = _clock
	if _guard_broken_row < int(ph.get("in_row", 3)):
		return false
	_guard_broken_row = 0
	return true


func notify_contact(result: StringName, point: Vector3, target_id: Variant = 0) -> void:
	_guard_broken_row = 0
	emit_anim_event(&"contact", {result = result, point = point, target_id = target_id})


func _on_fsm_state(from: ActionFSM.State, to: ActionFSM.State) -> void:
	var S_ := ActionFSM.State
	var ranged := anim != null and anim.get_effective_weapon_stance() in [&"bow_draw", &"staff_channel"]
	if to == S_.WINDUP:
		emit_anim_event(&"windup_start", {chained = from == S_.RECOVER or (from == S_.IDLE and _beat_idle_clock == _clock),
			windup_s = fsm.windup_sec(), ranged = ranged})
	elif from == S_.WINDUP and to == S_.ACTIVE:
		if ranged:
			emit_anim_event(&"release", {draw = anim.bow_draw_weight, charge = anim.cast_charge, spell = anim.spell_gesture})
		emit_anim_event(&"strike", {ranged = ranged})
	elif from == S_.ACTIVE and to == S_.RECOVER:
		emit_anim_event(&"follow_through", {})
	elif from == S_.RECOVER and to == S_.IDLE:
		_beat_idle_clock = _clock
		emit_anim_event(&"recover_end", {})
	elif from == S_.WINDUP and to == S_.BLOCK:
		emit_anim_event(&"feint", {})
	if to == S_.BLOCK and from != S_.BLOCK:
		emit_anim_event(&"block_raise", {})
	elif from == S_.BLOCK and to != S_.BLOCK:
		emit_anim_event(&"block_lower", {})
	if to == S_.DODGE:
		emit_anim_event(&"dodge_start", {local_dir = anim.dodge_dir, kind = anim.dodge_kind()})
	elif from == S_.DODGE:
		emit_anim_event(&"dodge_end", {})
	if to == S_.STAGGER:
		forget_roll(&"down")
	if to == S_.HITSTUN:
		emit_anim_event(&"hitstun", {})
	elif to == S_.STAGGER:
		emit_anim_event(&"knockdown" if fsm.stagger_len >= RigCombatMotion.KNOCKDOWN_T else &"stagger", {length = fsm.stagger_len})
	elif to in [S_.DEAD, S_.DOWNED] and not (from in [S_.DEAD, S_.DOWNED]):
		emit_anim_event(&"death_start", {downed = to == S_.DOWNED, weight = anim.death_weight})


## Beats only the animator knows (the coil reached, full draw, full charge, the body hitting the ground).
func _on_anim_beat(kind: StringName, extra: Dictionary) -> void:
	emit_anim_event(kind, extra)


# ---------- animation ----------

func _in_the_air(stands: bool, dt: float) -> bool:
	var y := global_position.y
	var put := absf(y - _was_y) > SET_DOWN_M
	_was_y = y
	_off_t = 0.0 if stands else _off_t + dt
	if air_by == &"floor":
		return not stands
	if air_by == &"speed":
		return not stands and (velocity.y > 1.2 or velocity.y < -1.8 or (_off_t > 0.24 and absf(velocity.y) > 0.35))
	if stands or put or absf(y - _rest_y) > RESTS_M:
		_rest_y = y
		_rest_t = 0.0
	else:
		_rest_t += dt
	if stands or put or _rest_t >= RESTS_S:
		_left_y = y
		return false
	_left_y = maxf(_left_y, y)
	if aloft or _jumped_this_air or leaping():
		return true
	return _left_y - y > FALLS_M and not _floor_under_centre(STAIR_M)      # (over the edge of a stair the next steps are under him)


func _animate(dt: float) -> void:
	if fsm.hitstop > 0.0:
		return
	var hv := Vector3(velocity.x, 0, velocity.z)
	var borne := carrier != null or held_still or climbing() or is_swimming or sitting != &""
	aloft = _in_the_air(borne or is_on_floor(), dt)
	anim.speed = hv.length() if is_on_floor() or not (aloft or borne) else 0.0      # (over a step's edge his legs go on)
	anim.local_vel = global_transform.basis.inverse() * hv
	anim.on_floor = not aloft
	_line_fade = maxf(0.0, _line_fade - dt / LINE_FADE_S)
	anim.line_w = on_line.held() if on_line != null else smoothstep(0.0, 1.0, _line_fade)
	if on_line != null:
		var sc := maxf(rig.scale.y, 0.01)
		anim.line_goes = on_line.goes
		anim.line_sway = sin(on_line.s / on_line.stride * TAU)
		for i in 2:                                  # the right foot goes with the left hand
			var turn := 0.5 if i == 0 else 0.0
			anim.line_soles[i] = Vector3((LineClimb.OFF - 0.13 - 0.06 * on_line.lifted(turn)) / sc, on_line.hold(turn, 0.12) / sc, -6.0)
	anim.climb = float(climb.t) / float(climb.dur) if not climb.is_empty() else -1.0
	if not climb.is_empty():
		var edge: Vector3 = climb.edge
		var dir: Vector3 = climb.dir
		var k := maxf(rig.scale.y, 0.01)
		anim.climb_rise = climb.rise
		anim.climb_at = _by_edge(global_position, edge, dir) / k
		anim.climb_from = _by_edge(climb.from as Vector3, edge, dir) / k
		anim.climb_to = _by_edge(climb.land as Vector3, edge, dir) / k
	anim.guard_side = block_dir if fsm.state == ActionFSM.State.BLOCK else &""
	anim.crouch = crouched
	anim.sit = sitting
	anim.sit_to = bench.k if on_seat() else -1.0
	anim.ride = is_riding()
	_put_away(dt)
	anim.saddle = saddle
	anim.throwing = Throwing.row(Throwing.model(weapon)).get("pose", &"") if throwing == fsm.swing_id and fsm.is_attack() else &""
	anim.yaw_rate = _yaw_rate if is_on_floor() or is_swimming else 0.0
	anim.heading = rotation.y
	_swim_look(dt)
	anim.aim_pitch = aim_pitch
	_aim_along(dt)
	anim.move_bank_rad = move_bank_rad
	anim.torso_lead_rad = torso_lead_rad
	anim.sprint_blend = sprint_blend
	anim.landing_impact = landing_impact
	_step_room()
	anim.tired = 1.0 if vitals.is_winded() else smoothstep(0.45, 0.1, vitals.stamina / maxf(vitals.max_stamina, 1.0))
	var pose := anim.evaluate(dt)
	if work_pose != &"":
		var trunk := (rig.bones[&"torso"] as Node3D).global_position
		var iron := (global_basis.orthonormalized().inverse() * (work_at - trunk)) / (rig.global_basis.get_scale().y / 16.0) if work_at.is_finite() else Vector3(-1.0, 0.0, 11.5)
		ResidentPoses.apply(pose, work_pose, work_t, 0.5, iron)
	if carrier != null and is_instance_valid(carrier):
		carrier.call(&"rider_pose", pose)      # lane prod-mount: seated astride
	if on_seat() and not is_down():           # (who dies on it falls from there: held to the seat a while longer, his hips leapt as it let go)
		bench.lay(pose, rig)
	_ill_pose(pose, dt)
	_pose(pose)


## Cloud WE: how sick he looks to others (0 hale .. 1; ValleySickness sets it from the shown stage of what he has): stooped,
## pale, coughing into his fist. Looks only: in a fight, in the water, in the saddle or lying down it is not laid over.
var illness := 0.0
var ill_upright := false      # seen through his own eyes: pale, but the head is held still
var _ill_t := 0.0
var _ill_k := 0.0


func _ill_pose(pose: Dictionary, dt: float) -> void:
	rig.set_pallor(ResidentPoses.ILL_PALLOR * illness)
	if illness <= 0.0 and _ill_k <= 0.0:
		return
	var at_ease := not ill_upright and fsm.state == ActionFSM.State.IDLE and carrier == null and is_on_floor() and anim.ready_w < 0.1 and not sprint
	_ill_t += dt
	_ill_k = move_toward(_ill_k, illness if at_ease else 0.0, dt * 2.0)
	if _ill_k > 0.0:
		ResidentPoses.ill(pose, _ill_t, weapon == null or anim.ready_w < 0.1 and anim.weapon_stance == &"fists", _ill_k)


## The way his shot, his cast or his throw goes, told by whoever looses it (a world direction; not set or ZERO = where he looks).
var shot_way := Callable()
var shot_dir := Vector3.ZERO          # ... or simply written here each tick (a foe's archer)


const AIM_TURN := 18.0                # rad/s: how fast a drawn shot is brought round: a flick of the lens is a swing of the bow, not a jump
const AIM_ON := deg_to_rad(3.0)
const AIM_SLIDE := deg_to_rad(60.0)   # rad/s, and AIM_EASE of what is left a tick: when the mark leaps (the edge of a trunk crosses
const AIM_EASE := 0.10                # the crosshair) and the lens did not turn, the bow is swung over to it in a few frames, not thrown
const AIM_DRAWN := Vector2(0.75, 0.95)      # ... once it is drawn: while he still raises it the lens comes over his shoulder, and it goes along
static var aim_owes := false          # a planted fault: every turn of the lens stays owed until the bow is on the mark to a hair
static var aim_leaps := false         # a planted fault: as it was, the whole leap in one frame (test_shot_as_drawn)
var shot_look := Vector3.ZERO         # the way the lens looks as `shot_way` is asked: what it turns by, the bow follows at once
var _aim_yaw := 0.0
var _aim_up := 0.0
var _aim_look := Vector2.ZERO
var _aim_owed := Vector2.ZERO         # turned by the lens, not yet by the bow


func _aim_along(dt: float) -> void:
	var w := shot_way.call() as Vector3 if shot_way.is_valid() and (anim.aim_w > 0.0 or fsm.is_attack()) else shot_dir
	var yaw := face_yaw if saddle == null else saddle.look_yaw
	var up := aim_pitch
	if w.length_squared() > 1e-6:
		yaw = atan2(w.x, w.z)
		up = asin(clampf(w.normalized().y, -1.0, 1.0))
	var fp := String(fsm.tuning.get("profile", "tp")) == "fp"
	var turn := yaw if fp else rotate_toward(_aim_yaw, yaw, AIM_TURN * dt)
	var look := Vector2(atan2(shot_look.x, shot_look.z), asin(clampf(shot_look.y, -1.0, 1.0)))
	if anim.aim_w <= 0.0 or not shot_way.is_valid() or aim_leaps:
		_aim_yaw = yaw if anim.aim_w <= 0.0 else turn
		_aim_up = up
		_aim_owed = Vector2.ZERO
	else:
		_aim_owed += Vector2(absf(angle_difference(_aim_look.x, look.x)), absf(look.y - _aim_look.y))
		var left := Vector2(absf(angle_difference(_aim_yaw, yaw)), absf(up - _aim_up))
		var drawn := smoothstep(AIM_DRAWN.x, AIM_DRAWN.y, anim.bow_draw_weight) if fsm.is_ranged_draw() else 0.0
		var share := lerpf(1.0, AIM_EASE, drawn)
		var slide := Vector2(maxf(AIM_SLIDE * dt, left.x * share), maxf(AIM_SLIDE * dt, left.y * share))
		var was := _aim_yaw
		_aim_yaw = rotate_toward(_aim_yaw, yaw, minf(absf(angle_difference(_aim_yaw, turn)), _aim_owed.x + slide.x))
		_aim_up = move_toward(_aim_up, up, _aim_owed.y + slide.y)
		_aim_owed.x = 0.0 if is_equal_approx(_aim_yaw, yaw) else maxf(0.0, _aim_owed.x + slide.x - absf(angle_difference(was, _aim_yaw)))
		_aim_owed.y = 0.0
		# no more is owed than he is behind by. (Turned across the north the bow's angle counts past PI and never equals the mark's: what was
		# owed grew by a slide with every tick, and the next leap was paid at once.)
		if not aim_owes:
			_aim_owed.x = minf(_aim_owed.x, absf(angle_difference(_aim_yaw, yaw)))
	_aim_look = look
	# He looses when the arrow is on its way, never across it: the string waits the tenth of a second the bow needs.
	fsm.astray = anim.aim_w > 0.0 and fsm.is_ranged_draw() and maxf(absf(angle_difference(_aim_yaw, yaw)), absf(up - _aim_up)) > AIM_ON
	anim.aim_off = Vector2(angle_difference(global_rotation.y, _aim_yaw), _aim_up)


## The room before the body for a blow's drawn step (VoxelRig.step_room): the capsule does not move with the lunge,
## so the drawn hips stop short of a wall or a foe in front (the lead, 12-17). One ray at the waist while attacking.
const STEP_CAST := 0.45
func _step_room() -> void:
	if rig == null:
		return
	if fsm == null or not fsm.is_attack() or not is_inside_tree():
		rig.step_room = INF
		return
	var fwd := global_basis.z.normalized()
	var from := global_position + Vector3.UP * HEIGHT * 0.45
	var q := PhysicsRayQueryParameters3D.create(from, from + fwd * (RADIUS + STEP_CAST), 1 | ACTOR_LAYER, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		rig.step_room = INF
		return
	# Rig frame metres: the hit's distance past the capsule's front, less a skin, in the rig's own scale.
	var k := rig.global_basis.get_scale().z
	rig.step_room = maxf(0.0, from.distance_to(hit.position as Vector3) - RADIUS - 0.03) / maxf(k, 1e-3)


## Astride a mount (lane prod-mount's carrier). Not `sitting`: a rider claims no bench and is posed by the
## animator's ride layer (combat-anim round two).
func is_riding() -> bool:
	return carrier != null and is_instance_valid(carrier)


# ---------- in the water ----------

## The stroke's clock (SwimPose): it runs here, on the tick, because each stroke's push is felt in the speed; the pose, the
## splash and the sound all read it. `stroked` tells the instant a hand goes in: where, and how hard (0..1).
signal stroked(at: Vector3, strength: float)
const STROKE_TREAD_S := 2.1
const STROKE_BREAST_S := 1.35
const STROKE_CRAWL_S := 0.95
const STROKE_PLATE := 0.68           # what plate leaves of his way
const STROKE_WIND := 4.5             # what one arm's stroke of the crawl costs
var stroke_ph := 0.0
var swims_lying := true              # false: the body stays as on land (test_swim_pose's planted fault)
var stroke_n := 0                    # hands that went in so far; the last one's place and strength
var stroke_at := Vector3.ZERO
var stroke_k := 0.0
var _swim_info := {}
var swim_rest := 1.0             # how much of his wind comes back while he swims (the valley's rule: ValleyWater)
var _beat_was := 0.0
const CRAWL_LEAVES := 0.25
var _wake: SwimWake = null


## With little wind left in the water he is heard to fight for air, the less he has the faster.
var _pant_t := 0.0

func _pants(dt: float, spent: float) -> void:
	_pant_t = maxf(0.0, _pant_t - dt)
	if spent > 0.35 and _pant_t <= 0.0:
		_pant_t = lerpf(3.4, 1.2, spent)
		noise.emit(&"panting", global_position)


func _stroke(dt: float) -> float:
	var under := bool(_swim_info.get("head_under", false))
	var going := smoothstep(0.3, 1.2, Vector3(velocity.x, velocity.y if under else 0.0, velocity.z).length())
	var fast := smoothstep(0.35, 0.8, sprint_blend)
	var kg := float(_swim_info.get("armour_mass_kg", 0.0))
	var was := stroke_ph
	stroke_ph += dt / lerpf(STROKE_TREAD_S * (1.0 - 0.28 * anim.swim_spent), lerpf(STROKE_BREAST_S, STROKE_CRAWL_S, fast), going) * (1.0 + 0.25 * smoothstep(15.0, 45.0, kg))
	var crawls := fast > 0.5 and going > 0.5
	var enters := SwimPose.ENTERS_CRAWL if crawls else SwimPose.ENTERS_BREAST
	for i in enters.size():
		if floorf(stroke_ph - enters[i]) <= floorf(was - enters[i]):
			continue
		var side := 1.0 - 2.0 * float(i) if crawls else 0.0
		if crawls:
			vitals.spend(minf(vitals.stamina, STROKE_WIND * (1.0 + SwimController.load_of(kg))))
		if not under and anim.swim_drown < 0.5:
			stroke_n += 1
			stroke_k = lerpf(0.15, lerpf(0.55, 1.0, fast), going)
			# where that hand is (treading water, the one that is further ahead): ring, drops and sound are one with it
			var l := (rig.bones[&"hand_l"] as Node3D).global_position
			var r := (rig.bones[&"hand_r"] as Node3D).global_position
			if side == 0.0 and going <= 0.5:
				side = signf((l - r).dot(global_transform.basis.z) + 1e-4)
			var at := (l + r) * 0.5 if side == 0.0 else (l if side > 0.0 else r)
			stroke_at = Vector3(at.x, float(_swim_info.get("water_y", global_position.y)), at.z)
			stroked.emit(stroke_at, stroke_k)
			if _wake != null and is_instance_valid(_wake):
				_wake.hand_in(stroke_at, stroke_k)
	_beats()
	_surfaces(dt)
	if _wake != null and is_instance_valid(_wake) and not under and going > 0.5:
		_kicks(was, crawls)
	stroke_ph = fposmod(stroke_ph, 1.0)
	var away := smoothstep(0.2, 0.7, -global_transform.basis.z.dot(velocity))
	return lerpf(1.0, lerpf(SwimPose.push(stroke_ph, fast), 0.82 + 0.36 * SwimPose.bump(stroke_ph, 0.36, 0.3), away), going)


## One who goes under strikes the water with one hand after the other (SwimPose.beating): white water and noise at each blow.
func _beats() -> void:
	var was := _beat_was
	_beat_was = anim.swim_beat
	if anim.swim_drown < 0.5 or anim.swim_gone > 0.3:
		return
	for i in 2:
		var at := SwimPose.BEAT_HITS + 0.5 * float(i)
		if floorf(_beat_was - at) <= floorf(was - at):
			continue
		var p := (rig.bones[&"hand_l" if i == 0 else &"hand_r"] as Node3D).global_position
		if p.y < float(_swim_info.get("water_y", global_position.y)) - 0.3:      # (too deep to reach the air)
			continue
		stroke_n += 1
		stroke_k = lerpf(1.0, 0.45, anim.swim_fade)
		stroke_at = Vector3(p.x, float(_swim_info.get("water_y", global_position.y)), p.z)
		stroked.emit(stroke_at, stroke_k)
		if _wake != null and is_instance_valid(_wake):
			_wake.hand_in(stroke_at, stroke_k)
			_wake.kick(stroke_at, stroke_k)


## As he comes up the water breaks white round his shoulders, the faster he comes the more.
var _surf_t := 0.0
var _surf_n := 0

func _surfaces(dt: float) -> void:
	_surf_t = maxf(0.0, _surf_t - dt)
	var level := float(_swim_info.get("water_y", global_position.y))
	var deep := level - (rig.bones[&"head"] as Node3D).global_position.y
	if _wake == null or not is_instance_valid(_wake) or _surf_t > 0.0 or velocity.y < 0.25 or deep < -0.25 or deep > 0.15:
		return
	_surf_t = 0.07
	_surf_n += 1
	var way := Vector2.from_angle(float(_surf_n) * 2.4) * (0.22 + 0.06 * float(_surf_n % 3))
	_wake.kick(Vector3(global_position.x + way.x, level, global_position.z + way.y), clampf(velocity.y * 0.7, 0.3, 1.0))


## Out of the water it runs off his hands and the hem of what he wears, fast at first, for half a minute.
const DRIP_S := 30.0
var _drip_left := 0.0
var _drip_t := 0.0
var _drip_n := 0

func _drips(dt: float) -> void:
	if is_swimming:
		_drip_left = DRIP_S
		return
	if _drip_left <= 0.0 or not is_inside_tree() or DisplayServer.get_name() == "headless":
		return
	_drip_left -= dt
	_drip_t -= dt
	if _drip_t > 0.0:
		return
	_drip_t = lerpf(0.7, 0.05, _drip_left / DRIP_S)
	_drip_n += 1
	if _wake == null or not is_instance_valid(_wake):
		_wake = SwimWake.of(get_parent())
	var from: StringName = [&"hand_l", &"lower_leg_r", &"hand_r", &"lower_leg_l"][posmod(_drip_n, 4)]
	var off := Vector2.from_angle(float(_drip_n) * 2.4) * (0.05 if posmod(_drip_n, 2) == 0 else 0.13)
	_wake.drip((rig.bones[from] as Node3D).global_position + Vector3(off.x, -0.05, off.y))


## Put on the bank by somebody who had him out: wet to the skin, as if he had walked out of it himself.
func soaked_through() -> void:
	rig.wetness = 1.0
	rig.soak(false, 0.0)
	_drip_left = DRIP_S


## White water where the feet are: at each beat of the crawl, once behind the kick of the breast stroke and less of it.
func _kicks(was: float, crawls: bool) -> void:
	var beats := 6.0 if crawls else 1.0
	var at := 0.0 if crawls else 0.62
	var n := floorf(stroke_ph * beats - at)
	if n <= floorf(was * beats - at):
		return
	var foot := rig.bones[&"foot_l" if fposmod(n, 2.0) < 0.5 or not crawls else &"foot_r"] as Node3D
	var level := float(_swim_info.get("water_y", global_position.y))
	var p := foot.global_position
	if not crawls:                                       # both feet together
		p = (p + (rig.bones[&"foot_r"] as Node3D).global_position) * 0.5
	_wake.kick(Vector3(p.x, level, p.z), 1.0 if crawls else 0.35)


func _swim_look(dt: float) -> void:
	anim.swim = is_swimming and swims_lying and (not is_down() or anim.swim_limp > 0.0) or anim.swim_limp > 0.0 and in_water
	anim.swim_bed = is_on_floor()
	rig.cloth_wet = move_toward(rig.cloth_wet, 1.0 if anim.swim else 0.0, dt * 2.0)
	if is_swimming or rig.wetness > 0.0:
		rig.soak(is_swimming, dt)
		_drips(dt)
	if not anim.swim:
		return
	# the cloak lies along the water he goes through (his way, in the trunk's own frame), and each kick lifts it
	rig.cloth_flow = velocity
	rig.cloth_roof = float(_swim_info.get("water_y", INF))
	rig.cloth_kick = SwimPose.bump(stroke_ph, 0.62, 0.2) if anim.swim_fast < 0.5 else 0.5 + 0.5 * sin(stroke_ph * TAU * 6.0)
	anim.swim_v = global_transform.basis.inverse() * velocity
	anim.swim_ph = stroke_ph
	anim.swim_top = (float(_swim_info.get("water_y", global_position.y + 1.07)) - global_position.y) / maxf(rig.scale.y, 0.01)
	anim.swim_fast = sprint_blend
	anim.swim_low = SwimController.load_of(float(_swim_info.get("armour_mass_kg", 0.0)))
	var air := float(_swim_info.get("breath", 100.0)) / maxf(float(_swim_info.get("max_breath", 100.0)), 1.0)
	anim.swim_spent = maxf(1.0 if vitals.is_winded() else smoothstep(0.35, 0.05, vitals.stamina / maxf(vitals.max_stamina, 1.0)), smoothstep(0.5, 0.15, air))
	var fight := float(_swim_info.get("fight", 0.0))
	_pants(dt, anim.swim_spent if is_swimming and not is_down() and not bool(_swim_info.get("head_under", false)) else 0.0)
	anim.swim_drown = maxf(smoothstep(0.12, 0.0, air), smoothstep(0.0, 0.08, fight))
	anim.swim_fade = fight
	anim.swim_gone = move_toward(anim.swim_gone, 1.0 if fight >= 1.0 else 0.0, dt / 1.6)
	anim.swim_beat += dt * lerpf(1.7, 0.55, fight) * (1.0 - anim.swim_gone)
	var hv := Vector3(velocity.x, 0.0, velocity.z)
	if _wake == null and is_inside_tree() and DisplayServer.get_name() != "headless":
		_wake = SwimWake.of(get_parent())
	if _wake != null and is_instance_valid(_wake) and not bool(_swim_info.get("head_under", false)):
		_wake.goes(get_instance_id(), Vector3(global_position.x, float(_swim_info.get("water_y", 0.0)), global_position.z) + hv.normalized() * 0.18, Vector2(hv.x, hv.z))
	anim.swim_room = INF
	if hv.length() > 0.3 and is_inside_tree():               # a bank before him: he comes upright to it
		var from := global_position + Vector3.UP * HEIGHT * 0.6
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + hv.normalized() * 1.3, 1, [get_rid()]))
		if not hit.is_empty():
			anim.swim_room = from.distance_to(hit.position as Vector3) - RADIUS


## Out of a fight his weapons are put away (the owner, 23 December: "by the side/put away"): the blade in its scabbard on
## the belt, the long thing across the back, the shield over it. The hand goes to the belt or over the shoulder for it, and
## again when a foe comes near (CombatReadiness says `ready`). A blow or a guard asked of him meanwhile has no time for
## that: it is simply out, on the same tick (test_relaxed_no_cost). A haft or a staff stays in his hand, upright: that is how
## a spear is carried. A rider puts them away too, before his foot goes to the stirrup; a shaft and a lance he keeps
## (SaddleFight.wants_weapon). `rests_arms`: only for a body somebody plays; whoever stands watch keeps his spear.
const PUT_AWAY_AFTER_S := 6.0
const AT_EASE_AFTER_S := 2.0         # on foot, after CombatReadiness has let go of the fight
var rests_arms := false
var _fought_t := INF
var _armed_with: Node3D
const LIMP_SINK := 0.30              # m/s a limp body goes down in cloth, and in plate
const LIMP_SINK_PLATE := 1.1
const DRY_HANDS_S := 0.45            # so long after the water his hands are still empty
var _wet_s := 0.0


## His hands are for the water: they swim, or they are on an edge or a ladder. Climbing out there is no hand to reach with, so
## what was not put away yet simply is; he draws again once he stands on land.
func hands_wet() -> bool:
	return _wet_s > 0.0


func _sheathes() -> bool:
	if dead or is_down():
		return false
	if weapon != null and is_instance_valid(weapon):
		return weapon.has_meta(&"gear_voxel")
	var off := rig.held(&"weapon_l")
	return off != null and off.get_meta(&"family", &"") == &"shield"


## Does he carry it in the hand when he is at peace?
static func carried_in_hand(item: Node3D) -> bool:
	return String(item.get_meta(&"archetype", "")) in CombatReadiness.UPRIGHT or item.get_meta(&"archetype", "") == "spell_staff"


func _put_away(dt: float) -> void:
	if dead or is_down():                # what he falls with stays where it was
		return
	var fighting := fsm != null and (fsm.is_attack() or fsm.state == ActionFSM.State.BLOCK) or saddle != null and saddle.wants_weapon()
	if weapon != _armed_with:            # another weapon chosen: he has it in his hand to begin with
		if _armed_with != null:
			_fought_t = 0.0
		_armed_with = weapon
	_fought_t = 0.0 if fighting else _fought_t + dt
	_wet_s = DRY_HANDS_S if (is_swimming or climbing()) and not fighting else maxf(0.0, _wet_s - dt) if not fighting else 0.0
	var at_ease := rests_arms and not anim.ready and not is_riding() and _fought_t > AT_EASE_AFTER_S \
		and not (weapon != null and is_instance_valid(weapon) and carried_in_hand(weapon))
	if rests_arms and anim.ready:
		_fought_t = minf(_fought_t, 0.0)
	var want := _sheathes() and not fighting and (_wet_s > 0.0 or at_ease or sitting == &"sit_ground" or bench != null or is_riding() and _fought_t > PUT_AWAY_AFTER_S or anim.mount_active())
	if want != rig.stowed:
		if fighting or climbing() or dt <= 0.0 or not _sheathes():
			rig.stowed = want and dt > 0.0
			anim.reach_t = -1.0
		elif anim.reach_t < 0.0:
			anim.reach_t = 0.0
			anim.reach_back = weapon == null or ArmsWorn.on_back(weapon)
			anim.reach_draws = not want
			anim.reach_left = weapon != null and (weapon.get_meta(&"in_hand_at") if weapon.has_meta(&"in_hand_at") else weapon.get_parent().name) == &"weapon_l"
		elif anim.reach_t >= anim.reach_s() * 0.5:
			rig.stowed = want
	anim.stowed = rig.stowed
	var over := anim.reach_w if anim.reach_t >= 0.0 and anim.reach_back and not anim.reach_plain else 0.0
	rig.reaching = Vector2(0.0, over) if anim.reach_left else Vector2(over, 0.0)
	anim.long_skirt = rig.long_skirt
	anim.hilt_by_hand = rig.long_skirt and rig.hilt_at_left()


## Plays getting on or off a mount (RigAnimator.begin_mount) after the host has already moved the body: the hips
## start from `hips_world` (where they stood beside her, or sat in the saddle) and travel to their new place.
## `looked`: the way he faced (a body's yaw) until now; he turns with the clip, not in one frame.
## `off`: the horse he gets off.
func begin_mount_clip(kind: StringName, hips_world: Vector3, looked := NAN, off: HorseBody = null) -> void:
	if rig == null or anim == null:
		return
	var hips := rig.bones[&"hips"] as Node3D
	var from: Vector3 = (hips.get_parent() as Node3D).global_transform.affine_inverse() * hips_world - (rig.rest[&"hips"] as Vector3)
	anim.begin_mount(kind, from, kind == &"mount" and _sheathes() and not rig.stowed, wrapf(looked - global_rotation.y, -PI, PI) if is_finite(looked) else 0.0)
	if anim.getting_on != null:
		_beside_her(anim.getting_on, hips.get_parent() as Node3D, carrier as HorseBody)
	elif kind == &"dismount" and off != null and anim.begin_down() != null:
		_beside_her(anim.getting_down, hips.get_parent() as Node3D, off)
		anim.getting_down.bearing = rotation.y
		_asked_dir = move_dir
		_asked_yaw = face_yaw
		_held_down = false
		turn_velocity = 0.0
	# The body is at its new place already: its pose with it, or one frame shows the old pose there (lane prod-motion).
	_animate(0.0)
	rig._tick_posed = -1
	TickSmooth.reset(self)


## What his feet have to know to get on her: the floor where he stood and by her side, and where her iron hangs.
func _beside_her(on: GettingOn, body: Node3D, hb: HorseBody) -> void:
	var hips: Vector3 = rig.rest[&"hips"]
	var est := on.from.y + (anim.leg_at["_l"] as Vector3).y - (anim.leg_long.x + anim.leg_long.y) * 0.985
	on.floor_from = est
	on.floor_by = est
	if hb == null:
		return
	var inv := body.global_transform.affine_inverse()
	var floors: Array[float] = []
	for q: Vector3 in [on.from, Vector3(on.near * GettingOn.BESIDE, 0.0, -GettingOn.BEHIND)]:
		var at := body.global_transform * (q + hips + on.seat_at)
		at.y = hb.foot_y(at.x, at.z)
		floors.append((inv * at).y + anim.ankle_rest - hips.y - on.seat_at.y)
	if absf(floors[0] - est) < 0.25:             # (a jetty, a stair: what he stood on is not her ground)
		on.floor_from = floors[0]
	on.floor_by = floors[1] if absf(floors[1] - est) < 0.6 else on.floor_from
	if hb.rig != null:
		var tread := inv * (hb.rig.global_transform * hb.iron_hangs("l" if on.near > 0.0 else "r"))
		on.iron = tread - hips - on.seat_at + Vector3(0.0, anim.ankle_rest, -HorseBody.BALL * S)


## A one-off gesture on the body (`whistle`), relayed as the anim_event of the same name.
func play_gesture(kind: StringName) -> void:
	if anim != null and not is_down() and not dead:
		anim.play_gesture(kind)


func _pose(pose: Dictionary) -> void:
	# The pose carries gear_ik: VoxelRig closes the left hand on a two-handed haft and the right on a bowstring.
	anim.shooter = StringName(GearHolds.model(weapon)) if weapon != null and GearHolds.model(weapon) in ["crossbow", "sling"] else &""
	rig.fists = anim.weapon_stance == &"fists" and maxf(anim.ready_w, maxf(anim.block_w, anim.attack_w)) > 0.5
	rig.slide_l = anim.slide_l
	if climbing():
		pose.erase(&"gear_ik")                     # the hands are on the edge
	rig.haft_out = saddle.haft_out() if saddle != null else 0.0
	rig.slack((1.0 - anim.ready_w) * (1.0 - anim.block_w) * (1.0 - anim.attack_w))
	rig.set_pose(pose)
	if pose.has(&"root_rot") and fsm.state == ActionFSM.State.DODGE:
		_roll_on_floor()
	if on_line != null:
		_hands_on_line(on_line, on_line.held())
	elif _line_fade > 0.0 and is_instance_valid(_line_was.line):
		_hands_on_line(_line_was, smoothstep(0.0, 1.0, _line_fade))
	if on_line == null and climbing():
		_hands_on_edge()
	rig.set_thrust_grip(anim.thrust_grip)   # the weapons lane's hand side of the thrust grip (VoxelGear.grip_frame)
	_face_turn()
	_edge_roll()
	_point_off_ground()
	# A buckler is held in the fist, not strapped: the animator guards with it differently (next frame on).
	var off := rig.held(&"weapon_l")
	anim.buckler = off != null and String(off.get_meta(&"shield_kind", "")) == "buckler"

## At ease with it drawn, the point stays off the ground he stands on, uphill too: the hand gives upward.
const POINT_OFF_M := 0.11
const STEPS_EDGE := 0.88              # steeper than this under his feet is the edge of a step, no slope
var ground_up := Vector3.UP


func _point_off_ground() -> void:
	if weapon == null or not is_instance_valid(weapon) or weapon.has_meta(&"in_hand") or anim.ready_w > 0.99 or anim.attack_w > 0.01:
		return
	if is_inside_tree() and is_on_floor():
		var n := get_floor_normal()
		ground_up = ground_up.lerp(n if n.y > STEPS_EDGE else Vector3.UP, 0.15).normalized()
	var tip := weapon.get_node_or_null(^"Tip") as Node3D
	var hand := rig.bones[&"hand_r"] as Node3D
	if tip == null or not weapon.is_inside_tree() or not hand.is_ancestor_of(weapon):
		return
	var way := tip.global_position - hand.global_position
	var low := (tip.global_position - global_position).dot(ground_up)
	if low >= POINT_OFF_M or way.length() < 0.2:
		return
	var up := asin(clampf((way.dot(ground_up) + POINT_OFF_M - low) / way.length(), -1.0, 1.0)) - asin(clampf(way.dot(ground_up) / way.length(), -1.0, 1.0))
	var axis := way.cross(ground_up)
	if axis.length_squared() > 1e-6:
		hand.global_basis = Basis(axis.normalized(), up * (1.0 - anim.ready_w)) * hand.global_basis


## Which gear leads with one edge, either or none, which round hafts roll in the hands (a wrist cannot follow a cut through a
## quarter turn and more; the fingers let a round haft through) and which hammers land heavy blows with the beak: GearHolds.
const FACE_TURN_S := 0.3


## Every pose starts from the weapon's own place in the hand (the edge roll of a round haft turns it from there). And the
## war hammer's haft is rolled half round in the hands as a heavy blow is wound up, and back as it is recovered: the hands
## stay as they are (no wrist turns), the head comes round. Against clip time, as the edge roll.
func _face_turn() -> void:
	if _slipped != null and not is_instance_valid(_slipped):
		_slipped = null
	if anim != null and anim.shooter == &"sling" and weapon != null:
		# The cords hang from the hand at rest and stream round it as it is whirled: they turn, the hand does not.
		GearHolds.stream(weapon, global_basis.orthonormalized(), anim.sling_out(), anim.whirl)
		return
	if _slipped != null and _slipped == weapon:
		weapon.basis = weapon.basis * Basis(Vector3.UP, -_slip)         # a blade back to its own place in the fist
	_slipped = null
	if weapon == null or weapon.has_meta(&"in_hand") or not GearHolds.rolls(weapon):
		return
	if not weapon.has_meta(&"face_base"):
		weapon.set_meta(&"face_base", weapon.basis)
	var turn := 0.0
	# Round nine (the lead: the hammer snapped half round at the commit of a held heavy): a held swing is heavy from the
	# tick its hold passes ActionFSM.HOLD_T (the heavy_commit beat), and the clip is then already at its held coil, so the
	# turn runs on real time from that tick (FACE_TURN_S), not on clip time.
	var committed := fsm != null and fsm.is_attack() and fsm.clip != &"" and (fsm.heavy or (fsm.charging and fsm.hold >= ActionFSM.HOLD_T))
	if GearHolds.turns(weapon) and committed:
		var c := style.clip(fsm.clip)
		var a1 := float(c.active[1])
		var tin := 1.0
		if fsm.state == ActionFSM.State.WINDUP:
			if _face_on < 0.0 or fsm.state_t < _face_on:
				_face_on = fsm.state_t
			tin = smoothstep(_face_on, _face_on + FACE_TURN_S, fsm.state_t)
		turn = tin * (1.0 - smoothstep(lerpf(a1, float(c.length), 0.5), float(c.length), fsm.clip_t))
	else:
		_face_on = -1.0
	# The carry's roll (weapons lane, VoxelGear.REST_ROLL: degrees about the item's length, relaxed and on guard) so the
	# head shows its face, not its edge, out of a blow; it is let go as a swing starts (attack_w), before the live frames.
	var rest_roll := 0.0
	if weapon.has_meta(&"rest_roll") and anim != null:
		var rr: Dictionary = weapon.get_meta(&"rest_roll")
		rest_roll = deg_to_rad(lerpf(float(rr.get("relaxed", 0.0)), float(rr.get("ready", 0.0)), anim.ready_w)) * (1.0 - anim.attack_w)
	weapon.basis = (weapon.get_meta(&"face_base") as Basis) * Basis(Vector3.UP, PI * turn + rest_roll)


## Through a cut's live frames the fist rolls the weapon about its own line so the edge leads the tip's travel
## (item +Z onto the travel; weapons lane 12-17, the same roll the first-person `_place` makes). The hand turns
## about the grip's axis, so the blade's line and its tip (and so every contact) are unchanged. The travel is
## taken against clip time, so a sub-stepped or re-posed tick reads the same direction as the frame.
func _edge_roll() -> void:
	if _edge_planning:
		return
	if weapon == null or fsm == null or not fsm.is_attack() or fsm.dir == &"thrust" or fsm.clip == &"":
		_edge_ct = -1.0
		return
	var tip_n := weapon.get_node_or_null("Tip") as Node3D
	var sock := rig.sockets.get(&"weapon_r", null) as Node3D
	if tip_n == null or sock == null or weapon.get_parent() != sock:
		return
	var edge := GearHolds.edge(weapon)
	if edge == &"none":
		return
	if GearHolds.rolls(weapon):
		_haft_roll()
		return
	if edge != &"one":
		_blade_roll(sock)
		return
	var tip := global_transform.affine_inverse() * tip_n.global_position
	var ct := fsm.clip_t
	if _edge_clip == fsm.clip and _edge_ct >= 0.0 and absf(ct - _edge_ct) > 1e-5:
		var v := (tip - _edge_tip) / (ct - _edge_ct)
		if v.length() > 0.05:
			_edge_dir = v.normalized()
	if absf(ct - _edge_ct) > 1e-5 or _edge_clip != fsm.clip:
		_edge_tip = tip
		_edge_ct = ct
		_edge_clip = fsm.clip
	var c := style.clip(fsm.clip)
	var a0 := float(c.active[0])
	var a1 := float(c.active[1])
	var ramp := maxf(0.02, (a1 - a0) * 0.2)
	var w := smoothstep(a0 - ramp, a0, ct) * (1.0 - smoothstep(a1, a1 + ramp * 2.0, ct))
	if w <= 0.001 or _edge_dir == Vector3.ZERO:
		return
	var b := weapon.global_transform.basis.orthonormalized()
	var axis := b.y
	var want := global_transform.basis * _edge_dir
	want -= axis * want.dot(axis)
	if want.length_squared() < 1e-4:
		return
	want = want.normalized()
	var ang := b.z.signed_angle_to(want, axis)
	var hand := rig.bones[&"hand_r"] as Node3D
	_wrist_roll(hand, sock, axis, _wrist_kept(hand, axis, ang * w))


## Two edges: either may lead, so the roll that lays one on the travel is planned as one unbroken turn through the cut (_planned_roll),
## and never by more than a quarter from one place to the next. Chosen tick by tick, the edge that leads was changed two and three times
## in a cut from the left, each time the wrist came to its end, and the blade was seen to flip. What the wrist lacks the grip gives: the
## blade turns in the fist, as a haft does.
func _blade_roll(sock: Node3D) -> void:
	var ang := _planned_roll()
	if is_nan(ang):
		return
	var hand := rig.bones[&"hand_r"] as Node3D
	var axis := weapon.global_transform.basis.orthonormalized().y
	var roll := _wrist_eased(hand, axis, ang)
	slip_most = maxf(slip_most, absf(ang - roll))
	_let_slip(ang - roll)
	_wrist_roll(hand, sock, axis, roll)


func _wrist_roll(hand: Node3D, sock: Node3D, axis: Vector3, roll: float) -> void:
	if absf(roll) < 1e-5:
		return
	# The arm follows the hand (VoxelRig.arm_after_hand). What of the roll the wrist cannot make even so, the grip makes in the
	# fist, as a haft does (_haft_roll): the edge leads by the whole of it either way.
	var up := rig.bones[&"upper_arm_r"] as Node3D
	var lo := rig.bones[&"lower_arm_r"] as Node3D
	var was: Array[Transform3D] = [up.transform, lo.transform, hand.transform]
	var most := cos(deg_to_rad(FIST_WRIST_DEG))
	var share := 1.0
	var good := 0.0
	var bad := 1.0
	var best := -INF
	var best_share := 0.0
	for i in 8:
		if i > 0:
			up.transform = was[0]
			lo.transform = was[1]
			hand.transform = was[2]
		var p := sock.global_position
		var r := Transform3D(Basis(axis, roll * share), Vector3.ZERO)
		hand.global_transform = Transform3D(Basis.IDENTITY, p) * r * Transform3D(Basis.IDENTITY, -p) * hand.global_transform
		rig.arm_after_hand(&"_r")
		var straight := lo.global_basis.y.normalized().dot(hand.global_basis.y.normalized())
		var clear := not eased or _arm_in_body(up, lo, hand) <= ARM_IN_VOX
		if straight > best:
			best = straight
			best_share = share
		if straight >= most and clear:
			if i == 0 or i == 7:
				break
			good = share
		else:
			bad = share
		share = (good if best >= most or not eased else best_share) if i == 6 else (good + bad) * 0.5      # (none is sound: the least bent)
	if share < 1.0:
		_let_slip(roll * (1.0 - share))            # (taken back before the next pose, _face_turn: it was left, and blow by blow the blade lay further round)


## How deep the line of the right arm (shoulder to elbow to wrist) lies in the body's box, in voxels; the first of it, at the
## shoulder, is the joint. The elbow follows the hand's roll, and in the bastard longsword's heavy cut from the left it went in.
const ARM_IN_VOX := 0.9           # (test_arm_clear allows 1.0)

func _arm_in_body(up: Node3D, lo: Node3D, hand: Node3D) -> float:
	var tm := rig.meshes.get(&"torso", null) as MeshInstance3D
	if tm == null or tm.mesh == null:
		return 0.0
	var inv := tm.global_transform.affine_inverse()
	var bb := tm.mesh.get_aabb()
	var mid := bb.get_center()
	var half := bb.size * 0.5
	var vox := 0.0625 * rig.global_transform.basis.get_scale().y
	var sh := up.global_position
	var el := lo.global_position
	var deep := 0.0
	for i in 12:
		var p := sh.lerp(el, float(i) / 5.0) if i < 6 else el.lerp(hand.global_position, float(i - 6) / 5.0)
		if p.distance_to(sh) < 2.5 * vox:
			continue
		var q := (inv * p - mid).abs()
		if q.x < half.x and q.y < half.y and q.z < half.z:
			deep = maxf(deep, minf(half.x - q.x, minf(half.y - q.y, half.z - q.z)))
	return deep / vox


const PLAN_DT := 0.004


## A round haft's roll through a blow, planned once and then followed (weapons, stage four: rolled tick by tick from the
## travel just made, the Dane axe came out of its wind-up back first and spun half round inside one tick). The body is
## posed through the live frames ahead of time, the roll that lays the edge on the travel is read at each and evened
## out, the haft turns in the hands to the first of them while the blow is wound up, follows them through the cut and
## is let go over the first half of the recovery. The hands and the haft's line do not move.
const HAFT_STEPS := 12
var _haft_key := ""
var _haft_plan := PackedFloat32Array()
var _haft_ct := -1.0
var _slipped: Node3D = null         # the blade that has turned in his fist this pose, and by how much
var _slip := 0.0


func _let_slip(by: float) -> void:
	weapon.basis = weapon.basis * Basis(Vector3.UP, by)
	if not GearHolds.rolls(weapon):
		_slip = by + (_slip if _slipped == weapon else 0.0)
		_slipped = weapon


func _haft_roll() -> void:
	var roll := _planned_roll()
	if not is_nan(roll):
		weapon.basis = weapon.basis * Basis(Vector3.UP, roll)              # (set anew from its base each pose, _face_turn)


## The planned roll at this clip time; NAN when there is none, or when the plan was only just made and the body has been posed by it.
func _planned_roll() -> float:
	var c := style.clip(fsm.clip)
	var a0 := float(c.active[0])
	var a1 := float(c.active[1])
	var ct := fsm.clip_t
	var key := "%d|%s|%s" % [fsm.swing_id, fsm.clip, fsm.heavy]
	var back := not edge_once and ct < _haft_ct - 1e-5
	_haft_ct = ct
	if key != _haft_key or back:
		_haft_key = key
		_haft_plan = _plan_haft(a0, a1)
		_haft_ct = ct
		_pose_at(ct)                           # back to this tick's pose, rolled by the plan (nested call)
		return NAN
	if _haft_plan.is_empty():
		return NAN
	var roll := 0.0
	if ct <= a0:
		roll = _haft_plan[0] * smoothstep(a0 * 0.3, a0, ct)
	elif ct < a1:
		var x := (ct - a0) / (a1 - a0) * float(HAFT_STEPS - 1)
		var i := mini(int(x), HAFT_STEPS - 2)
		roll = lerpf(_haft_plan[i], _haft_plan[i + 1], x - float(i))
	else:
		roll = _haft_plan[HAFT_STEPS - 1] * (1.0 - smoothstep(a1, lerpf(a1, float(c.length), 0.6), ct))
	return roll


func _plan_haft(a0: float, a1: float) -> PackedFloat32Array:
	_edge_planning = true
	var was := fsm.state
	fsm.state = ActionFSM.State.ACTIVE             # (a held or telegraphed wind-up is posed by its own clock)
	var fade := anim._xfade                        # the cross-fade out of the pose before the blow is over by its live frames
	anim._xfade = 0.0
	var reach := anim.reach_t                      # so is the hand that is still drawing it, or a gesture (planned with the hand at his hip,
	var gesture := anim._gesture                   # a light blow just after the draw led with the flat)
	anim.reach_t = -1.0
	anim._gesture = &""
	var tip_y := (weapon.get_node("Tip") as Node3D).position.y
	var turn := PI if GearHolds.edge(weapon) != &"one" else TAU        # with two edges half a turn is none
	var near := PI if GearHolds.rolls(weapon) else turn * 0.5
	var raw: Array[float] = []
	for i in HAFT_STEPS:
		var t := clampf(lerpf(a0, a1, float(i) / float(HAFT_STEPS - 1)), a0 + PLAN_DT * 2.0, a1 - PLAN_DT * 2.0)
		_pose_at(t + PLAN_DT)
		var v := weapon.global_transform * Vector3(0.0, tip_y, 0.0)      # on the haft's own line: the roll does not move it
		_pose_at(t - PLAN_DT)
		v -= weapon.global_transform * Vector3(0.0, tip_y, 0.0)
		var b := (weapon.get_parent() as Node3D).global_transform.basis.orthonormalized() * (weapon.get_meta(&"face_base", weapon.basis) as Basis)
		var want := v - b.y * v.dot(b.y)
		var ang := b.z.signed_angle_to(want.normalized(), b.y) if want.length() > 0.004 else (raw[-1] if not raw.is_empty() else INF)
		raw.append(ang if raw.is_empty() or raw[-1] == INF or ang == INF else raw[-1] + wrapf(ang - raw[-1], -near, near))
	fsm.state = was
	anim._xfade = fade
	anim.reach_t = reach
	anim._gesture = gesture
	_edge_planning = false
	for i in range(HAFT_STEPS - 2, -1, -1):
		if raw[i] == INF:
			raw[i] = raw[i + 1]
	var out := PackedFloat32Array()
	if raw[0] == INF:
		return out
	# A spear's leaf has two edges: the nearer one leads. Then the turn is counted the short way.
	var shift := -roundf(raw[0] / turn) * turn
	for pass_n in (2 if GearHolds.rolls(weapon) else 0):
		var soft := raw.duplicate()
		for i in range(1, HAFT_STEPS - 1):
			soft[i] = (raw[i - 1] + 2.0 * raw[i] + raw[i + 1]) * 0.25
		raw = soft
	for r: float in raw:
		out.append(r + shift)
	return out


## The edge roll as far as the wrist allows (the lead's limit, 12-17: no hand more than 80 degrees from its forearm on
## any tick): the hand turns about the weapon's axis, so its own axis sweeps round; past EDGE_WRIST_DEG from the forearm
## the roll stops there, and a roll that would only make a bad wrist worse is not made.
const EDGE_WRIST_DEG := 74.0
const FIST_WRIST_DEG := 78.0        # as the arm is drawn, after it has followed the hand


func _wrist_kept(hand: Node3D, axis: Vector3, roll: float) -> float:
	var fore := (rig.bones[&"lower_arm_r"] as Node3D).global_basis.y.normalized()
	var hy := hand.global_basis.y.normalized()
	var fp := fore - axis * fore.dot(axis)
	var hp := hy - axis * hy.dot(axis)
	var r := fp.length() * hp.length()
	if r < 1e-4:
		return roll
	var t0 := fp.signed_angle_to(hp, axis)                       # where the hand's axis is, from the forearm's
	var t1 := wrapf(t0 + roll, -PI, PI)
	# The handle lies slanted in the palm, so the hand's axis is not square to the weapon's: the share of both along the
	# weapon stays through the roll and counts for or against the limit.
	var c := (cos(deg_to_rad(EDGE_WRIST_DEG)) - fore.dot(axis) * hy.dot(axis)) / r
	if c >= 1.0:
		return roll if absf(t1) < absf(t0) else 0.0
	var room := acos(maxf(c, -1.0))
	if absf(t1) <= room:
		return roll
	if absf(t0) > room:
		return roll if absf(t1) < absf(t0) else 0.0
	return wrapf(clampf(t1, -room, room) - t0, -PI, PI)


## The wrist's own part of a planned roll `ang` for a blade that may turn in the fist: _wrist_kept, and where the keyed pose has
## the wrist beyond its limit, as far back as brings it within. The blade lies as planned either way (the grip gives the rest):
## with that, and with the least bent share when none is sound (_wrist_roll), the bastard longsword's cut from the left is within
## it: it kept the keyed wrist, 118 degrees.
func _wrist_eased(hand: Node3D, axis: Vector3, ang: float) -> float:
	var kept := _wrist_kept(hand, axis, ang)
	var c0 := style.clip(fsm.clip)
	var a0 := float(c0.active[0])
	var a1 := float(c0.active[1])
	var w := smoothstep(a0 * 0.3, a0, fsm.clip_t) * (1.0 - smoothstep(a1, lerpf(a1, float(c0.length), 0.6), fsm.clip_t))      # (as _planned_roll)
	if not eased or w <= 0.0:
		return kept
	var fore := (rig.bones[&"lower_arm_r"] as Node3D).global_basis.y.normalized()
	var hy := hand.global_basis.y.normalized()
	var fp := fore - axis * fore.dot(axis)
	var hp := hy - axis * hy.dot(axis)
	var r := fp.length() * hp.length()
	if r < 1e-4:
		return kept
	var t0 := fp.signed_angle_to(hp, axis)
	var c := (cos(deg_to_rad(EDGE_WRIST_DEG)) - fore.dot(axis) * hy.dot(axis)) / r
	var room := acos(clampf(c, -1.0, 1.0))
	var free := signf(t0) * room - t0 if absf(t0) > room else clampf(t0 + ang, -room, room) - t0
	return lerpf(kept, free, w)


static var eased := true        # (test_hand_grip keyed=1 and cut_frames.gd old=1 set false: the wrist as the keys have it)
var poses_made := 0             # how often, for test_swing_cost


## Poses the body at clip time `ct` of the current clip without advancing anything (dt = 0), for the
## swing sub-steps and the contact freeze.
func _pose_at(ct: float) -> void:
	poses_made += 1
	fsm.clip_t = ct
	_pose(anim.evaluate(0.0))


# ---------- combat ----------

func _segment() -> Array:
	if family == &"" or weapon == null:
		# (the hook is the left hand's: RigStances fist_left_*)
		var hook := anim != null and anim.weapon_stance == &"fists" and fsm != null and fsm.is_attack() and fsm.dir == &"left"
		var h: Node3D = rig.bones[&"hand_l" if hook else &"hand_r"]
		return [h.global_position, h.global_transform * Vector3(0, -0.12, 0.05)]
	return [(weapon.get_node("Base") as Node3D).global_position, (weapon.get_node("Tip") as Node3D).global_position]


func _is_rival(info: Dictionary) -> bool:
	if rival_at.is_finite():
		var by: Variant = info.get("attacker")
		var from: Vector3 = (by as Node3D).global_position if by is Node3D else info.get("from", Vector3.INF)
		return not from.is_finite() or Vector2(from.x - rival_at.x, from.z - rival_at.z).length() < RIVAL_NEAR_M
	var who := String(info.get("foe_id", str(info.get("attacker_id", 0))))
	if who != _rival_seen and _clock - _rival_clock < RIVAL_S:
		return false
	_rival_seen = who
	_rival_clock = _clock
	return true


## The weapon's hitting segment (world) right now: [base, tip].
func weapon_segment() -> Array:
	return _segment()


func _fam_geom() -> Dictionary:
	return WeaponKit.FAMILY.get(family if family != &"" else &"fist")


func _combat(_dt: float) -> void:
	var space := get_world_3d().direct_space_state
	if fsm.is_attack() and fsm.clip != &"" and fsm.hitstop <= 0.0:
		var c := style.clip(fsm.clip)
		var a0 := float(c.active[0])
		var a1 := float(c.active[1])
		var t0 := fsm.clip_t_prev
		var t1 := fsm.clip_t
		if t1 > t0 and t1 > a0 and t0 < a1:
			if substep_swing:
				if not _sweep_substeps(space, maxf(t0, a0 - 0.0001), minf(t1, a1), a1):
					_pose_at(t1)
			else:
				_sweep_legacy_tick(space)
			if strike_host.is_valid() and fsm.hitstop <= 0.0:
				strike_host.call(self, t0, t1, a1)
	elif fsm.state == ActionFSM.State.SHOVE and fsm.is_active():
		var sh := CombatData.shove()
		var chest := global_transform * Vector3(0, 1.0, float(sh.get("reach", 0.55)))
		for r: Dictionary in sweeper.overlap_sphere(space, chest, float(sh.get("radius", 0.28)), _hurt_rids):
			_try_hit(r, {}, _segment(), space)
		if shove_host.is_valid():
			shove_host.call(self)
	_seg_prev = _segment()


## Legacy single-tick sweep without sub-stepping or contact-pose rewind (negative control for tests).
func _sweep_legacy_tick(space: PhysicsDirectSpaceState3D) -> void:
	var fam := _fam_geom()
	var radius := float(fam.radius)
	var seg := _segment()
	var prev: Array = _seg_prev if not _seg_prev.is_empty() else seg
	substeps_log.append(1)
	var by_actor := {}
	for r: Dictionary in sweeper.sweep(space, prev[0], prev[1], seg[0], seg[1], radius, _hurt_rids):
		var hb: Hurtbox = r.hurtbox
		var tgt := hb.actor as RigActor
		if tgt == null or tgt == self or not _may_strike(tgt):
			continue
		if (_hit_ids.get(fsm.swing_id, {}) as Dictionary).has(tgt):
			continue
		if not by_actor.has(tgt):
			by_actor[tgt] = []
		(by_actor[tgt] as Array).append(hb)
	for tgt in by_actor:
		var cc := HitSweeper.contact(by_actor[tgt], prev[0], prev[1], seg[0], seg[1], radius)
		if cc.is_empty():
			var hb0: Hurtbox = by_actor[tgt][0]
			cc = {hurtbox = hb0, point = Geometry3D.get_closest_point_to_segment(hb0.centre(), seg[0], seg[1]), t = 1.0}
		_try_hit(cc, fam, seg, space, prev)


## Closest point on a weapon segment [base, tip] to `hb`, returning [signed_distance, point].
static func _seg_hb_dist(seg: Array, hb: Hurtbox) -> Array:
	var a: Vector3 = seg[0]
	var b: Vector3 = seg[1]
	var best_d := 999.0
	var best_p := b
	for k in 17:
		var p := a.lerp(b, float(k) / 16.0)
		var d := hb.signed_distance(p)
		if d < best_d:
			best_d = d
			best_p = p
	return [best_d, best_p]


## Refines an initial radius-shell contact time `t_init` to the actual hurtbox-surface contact pose so
## hitstop freezes the blade right on the struck hurtbox (<= 0.05 m, typically ~0.000 m) instead of at
## the outer sweep radius shell or past the body.
func _refine_contact_pose(hb: Hurtbox, ct_prev: float, t_init: float, tb: float, a1: float) -> float:
	_pose_at(t_init)
	var d0 := float(_seg_hb_dist(_segment(), hb)[0])
	if d0 < 0.0:
		# Already inside the hurtbox: bisect back to the entry surface if ct_prev was outside.
		_pose_at(ct_prev)
		if float(_seg_hb_dist(_segment(), hb)[0]) > 0.0:
			var lo := ct_prev
			var hi := t_init
			for _k in 8:
				var mid := (lo + hi) * 0.5
				_pose_at(mid)
				if float(_seg_hb_dist(_segment(), hb)[0]) > 0.0:
					lo = mid
				else:
					hi = mid
			return hi
		return t_init
	if d0 <= 0.005:
		return t_init
	# Scan forward along the swing arc to find surface touch (d <= 0) or the closest grazing point.
	var t_lim := minf(maxf(tb, minf(tb + 0.016, a1)), a1)
	const STEPS := 24
	var prev_t := t_init
	var best_t := t_init
	var best_d := d0
	for j in range(1, STEPS + 1):
		var tj := lerpf(t_init, t_lim, float(j) / STEPS)
		_pose_at(tj)
		var dj := float(_seg_hb_dist(_segment(), hb)[0])
		if dj <= 0.0:
			var lo := prev_t
			var hi := tj
			for _k in 8:
				var mid := (lo + hi) * 0.5
				_pose_at(mid)
				if float(_seg_hb_dist(_segment(), hb)[0]) > 0.0:
					lo = mid
				else:
					hi = mid
			return hi
		if dj < best_d:
			best_d = dj
			best_t = tj
		elif dj > best_d + 0.005:
			break
		prev_t = tj
	return best_t


## Of the target's boxes the sweep overlapped, the one the blade's own segment reaches first (refined
## contact distance <= 5 mm, earliest clip time); if the blade only grazes them all with its radius
## shell, the box it passes closest to. Returns [hurtbox, clip time of the contact pose].
func _blade_contact(boxes: Array, ct_prev: float, t_init: float, tb: float, a1: float, sub_dt: float) -> Array:
	var touch_hb: Hurtbox = null
	var touch_t := INF
	var graze_hb: Hurtbox = null
	var graze_t := t_init
	var graze_d := INF
	for hb: Hurtbox in boxes:
		var t := _refine_contact_pose(hb, ct_prev, t_init, tb, a1)
		_pose_at(t)
		var d := float(_seg_hb_dist(_segment(), hb)[0])
		if d <= 0.005:
			if t < touch_t:
				touch_t = t
				touch_hb = hb
		elif d < graze_d:
			graze_d = d
			graze_hb = hb
			graze_t = t
	if touch_hb != null:
		return [touch_hb, touch_t]
	# Only the shell grazed: follow the arc on (sub-step sized steps) while the shell stays on the body;
	# if the blade meets one of the target's boxes in that span, that is where the blow lands.
	var tgt := graze_hb.actor as RigActor if graze_hb != null else null
	if tgt != null and a1 > graze_t:
		var radius := float(_fam_geom().radius)
		var step := maxf(sub_dt * 0.5, 0.0005)
		var all_boxes := tgt._hurt_areas()
		var t_prev := graze_t
		var t := graze_t
		while t < a1:
			t = minf(t + step, a1)
			_pose_at(t)
			var seg := _segment()
			var near := INF
			var hit_hb: Hurtbox = null
			for hb: Hurtbox in all_boxes:
				var d := float(_seg_hb_dist(seg, hb)[0])
				near = minf(near, d)
				if d <= 0.0 and hit_hb == null:
					hit_hb = hb
			if hit_hb != null:
				var lo := t_prev
				var hi := t
				for _k in 8:
					var mid := (lo + hi) * 0.5
					_pose_at(mid)
					if float(_seg_hb_dist(_segment(), hit_hb)[0]) > 0.0:
						lo = mid
					else:
						hi = mid
				return [hit_hb, hi]
			if near > radius:
				break
			t_prev = t
	return [graze_hb, graze_t]


## Sweeps the swing from clip time ta to tb in sub-steps small enough that the blade's tip moves at most
## ~4 cm per step (a one-tick overhead can sweep > 1 m), so the swept volume follows the real arc. On
## contact the body is refined and re-posed to the actual hurtbox contact time and hit-stop freezes it there.
func _sweep_substeps(space: PhysicsDirectSpaceState3D, ta: float, tb: float, a1: float = -1.0) -> bool:
	var fam := _fam_geom()
	var radius := float(fam.radius)
	var t_end := fsm.clip_t
	var act_end := a1 if a1 > 0.0 else tb
	_pose_at(ta)
	var prev := _segment()
	_pose_at(tb)
	var tip_travel := (prev[1] as Vector3).distance_to(_segment()[1]) + (prev[0] as Vector3).distance_to(_segment()[0]) * 0.5
	var n := clampi(int(ceil(tip_travel / 0.04)), 1, 32)
	substeps_log.append(n)
	var ct_prev := ta
	# Only where the way comes near a body is it gone through step by step: the whole tick is asked first, then WAY_STRETCH steps at a time.
	# (Not where one tick holds a great part of the cut: then the blade may have gone round between.)
	var live: Array = style.clip(fsm.clip).active
	var fine := 0 if way_known and n > 3 and tb - ta <= (float(live[1]) - float(live[0])) * TICK_PART else n       # up to this step the way is gone through
	if fine == 0 and not _somebody_in_way(space, prev, _segment(), radius):
		_pose_at(lerpf(ta, tb, float(n - 1) / n))      # (the blade's own way at the end, for _edge_roll)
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
			if not _somebody_in_way(space, prev, far, radius):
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
		var by_actor := {}
		for r: Dictionary in sweeper.sweep(space, prev[0], prev[1], seg[0], seg[1], radius, _hurt_rids):
			var hb: Hurtbox = r.hurtbox
			var tgt := hb.actor as RigActor
			if tgt == null or tgt == self or not _may_strike(tgt):
				continue
			if (_hit_ids.get(fsm.swing_id, {}) as Dictionary).has(tgt):
				continue
			if not by_actor.has(tgt):
				by_actor[tgt] = []
			(by_actor[tgt] as Array).append(hb)
		if not by_actor.is_empty():
			# The earliest contact among the actors overlapped in this sub-step decides the freeze pose.
			var best_t := 2.0
			var primary_cc: Dictionary = {}
			var primary_tgt: RigActor = null
			var hits := []
			for tgt in by_actor:
				var cc := HitSweeper.contact(by_actor[tgt], prev[0], prev[1], seg[0], seg[1], radius)
				if cc.is_empty():
					var hb0: Hurtbox = by_actor[tgt][0]
					cc = {hurtbox = hb0, point = Geometry3D.get_closest_point_to_segment(hb0.centre(), seg[0], seg[1]), t = 1.0}
				hits.append(cc)
				if float(cc.t) < best_t:
					best_t = float(cc.t)
					primary_cc = cc
					primary_tgt = tgt
			var tc := lerpf(ct_prev, ct, clampf(best_t, 0.0, 1.0))
			if primary_tgt != null:
				# The swept radius shell can touch one box (a hanging forearm) a moment before the blade itself
				# meets another (the hips): the blow is where the blade lands, not where its shell first grazed.
				var pick := _blade_contact(by_actor[primary_tgt], ct_prev, tc, tb, act_end, ct - ct_prev)
				primary_cc.hurtbox = pick[0]
				tc = float(pick[1])
			_pose_at(tc)
			var cseg := _segment()
			for cc: Dictionary in hits:
				var dp := _seg_hb_dist(cseg, cc.hurtbox as Hurtbox)
				cc.point = dp[1]
			var landed := false
			for cc: Dictionary in hits:
				if _try_hit(cc, fam, cseg, get_world_3d().direct_space_state, prev):
					landed = true
			if landed:
				return true                         # frozen at the contact pose (fsm.hitstop > 0)
			_pose_at(ct)
		prev = seg
		ct_prev = ct
	fsm.clip_t = t_end
	return false


## Whether anybody he may strike, and has not struck in this swing, could be met between two places of the weapon. The blade's ends go in
## arcs between them, less far aside than half the way (a half circle's height; test_swing_cost measures it for every arm and blow): so
## much wider is asked. Those who lie, the mounted and the beasts are bodies like any other here: whoever has hurtboxes.
const WAY_STRETCH := 4
const TICK_PART := 0.4
static var wide_mult := 1.0         # (the test's planted fault)
static var way_known := true         # (false: every step is gone through, as it was)


func _somebody_in_way(space: PhysicsDirectSpaceState3D, from: Array, to: Array, radius: float) -> bool:
	var wide := swings_aside(from, to) * wide_mult
	var a := ((from[1] as Vector3) - (from[0] as Vector3)).normalized() * wide
	var b := ((to[1] as Vector3) - (to[0] as Vector3)).normalized() * wide
	var there := sweeper.sweep(space, (from[0] as Vector3) - a, (from[1] as Vector3) + a, (to[0] as Vector3) - b, (to[1] as Vector3) + b, (radius + wide) * 1.5, _hurt_rids)
	if there.size() >= 32:
		return true                                   # (more than a question tells of)
	var seen: Dictionary = _hit_ids.get(fsm.swing_id, {})
	var asked := {}
	for r: Dictionary in there:
		var tgt := (r.hurtbox as Hurtbox).actor as RigActor
		if tgt == null or tgt == self or asked.has(tgt) or seen.has(tgt):
			continue
		asked[tgt] = true
		if _may_strike(tgt):
			return true
	return false


## How far aside of the straight way between two places the weapon may have been.
static func swings_aside(from: Array, to: Array) -> float:
	return maxf((from[0] as Vector3).distance_to(to[0]), (from[1] as Vector3).distance_to(to[1])) * 0.5 + 0.05


static var over_tables := true      # (false: the test's planted fault)

## One who lies beside a table or a bench: the line from the shoulder to him runs through its edge, but the arm goes over it and
## the blade comes down before it. What counts is the way the weapon itself has: shoulder to hand, and hand to his body; or that
## he sees the struck part with his own eyes, over the edge.
func _reaches_over(space: PhysicsDirectSpaceState3D, shoulder: Vector3, hand: Vector3, hb: Hurtbox, at: Vector3) -> bool:
	if not over_tables:
		return false
	var eye := (rig.bones[&"head"] as Node3D).global_position + Vector3(0.0, 0.1, 0.0)
	return not HitSweeper.world_blocks(space, eye, hb.centre()) or not HitSweeper.world_blocks(space, eye, at) \
			or (not HitSweeper.world_blocks(space, shoulder, hand) and not HitSweeper.world_blocks(space, hand, hb.centre()))


func _try_hit(r: Dictionary, fam: Dictionary, seg: Array, space: PhysicsDirectSpaceState3D, prev_seg: Array = []) -> bool:
	var hb: Hurtbox = r.hurtbox
	var target := hb.actor as RigActor
	if target == null or target == self or not _may_strike(target):
		return false
	var seen: Dictionary = _hit_ids.get(fsm.swing_id, {})
	if seen.has(target):
		return false
	# A swing does not cut through walls between the shoulder and the hit.
	var shoulder := (rig.bones[&"upper_arm_r"] as Node3D).global_position
	if HitSweeper.world_blocks(space, shoulder, r.point) and not (target.is_down() and _reaches_over(space, shoulder, seg[0], hb, r.point)):
		return false
	seen[target] = true
	_hit_ids = {fsm.swing_id: seen}
	var shove := fsm.state == ActionFSM.State.SHOVE
	var ps: Array = prev_seg if not prev_seg.is_empty() else _seg_prev
	var travel: Vector3 = ((seg[1] as Vector3) - (ps[1] as Vector3)) if not ps.is_empty() else -global_transform.basis.z
	var to_attacker := (global_position - target.global_position) * Vector3(1, 0, 1)
	var from_back := to_attacker.length() > 0.01 and target.global_transform.basis.z.dot(to_attacker.normalized()) < -0.707
	var fh := CombatData.family_heavy(family)
	var a := {family = family, dir = fsm.dir, heavy = fsm.heavy, stance = stance, style = input_style,
		is_player = is_player(), shove = shove, riposte = _riposte > 0.0}
	var v := float(CombatData.knob_value("combat.difficulty", config.get("combat.difficulty", "normal")))
	var dmg := CombatRules.damage(a, hb.zone, target.is_player(), from_back, v, rng)
	var kb: Dictionary = CombatData.combat("feedback").get("knockback_mps", {})
	var knock_v := float(kb.get("shove", 3.4)) if shove else (float(fam.knock[1 if fsm.heavy else 0]) if not fam.is_empty() else 1.2)
	var info := {
		attacker = self, attacker_id = actor_id, target = target, target_id = target.actor_id, zone = hb.zone,
		bone = hb.get_meta(&"bone", &""), point = r.point,
		local_point = target.global_transform.affine_inverse() * (r.point as Vector3),   # where on the body (target frame)
		zone_gap = hb.signed_distance(r.point),   # contact point to the zone's box at the moment of the hit
		from = global_position, dir = (travel if travel.length() > 0.001 else global_transform.basis.z).normalized(),
		push = (target.global_position - global_position) * Vector3(1, 0, 1),
		swing = fsm.dir, heavy = fsm.heavy, family = family, kind = &"shove" if shove else &"swing",
		style = input_style, stance = stance, from_back = from_back,
		damage = float(dmg.amount), dtype = dmg.type,
		knock = knock_v,
		guard_break = fsm.heavy and bool(fh.get("guard_break", false)),
		poise = CombatRules.poise_damage(family, fsm.dir, fsm.heavy, stance, shove),
		riposte = _riposte > 0.0,
		clip_t = fsm.clip_t,
	}
	var result := target.receive_hit(info)
	info.result = result
	hits_log.append(info)
	if result == &"parried":
		stagger_for(float((CombatData.vitals().get("parry", {}).get("result", {}) as Dictionary).get("attacker_recoil", 0.45)))
	else:
		fsm.hitstop = _hitstop_for(result, fsm.heavy)
	_riposte = 0.0
	_puff(r.point, result)
	hit_dealt.emit(info)
	return true


func _hitstop_for(result: StringName, heavy: bool) -> float:
	var hs: Dictionary = CombatData.combat("feedback").get("hit_stop_ms", {})
	var ms := float(hs.get("heavy" if heavy else "light", 85 if heavy else 45))
	match result:
		&"blocked":
			ms = float(hs.get("block", 30))
		&"guard_break":
			ms = float(hs.get("guard_break", 120))
		&"parried":
			ms = float(hs.get("parry", 110))
		&"killed", &"downed":
			ms = float(hs.get("kill", 90))
	return ms / 1000.0 * float(config.get("combat.hit_stop", 1.0))


func stagger_for(t: float) -> void:
	fsm.stagger(t)


## The row (shields.json) of the shield on his arm, {} with none: what a raised guard meets the blow with.
func arm_shield() -> Dictionary:
	var off: Node3D = rig.held(&"weapon_l") if rig != null else null
	if off == null or String(off.get_meta(&"shield_kind", "")) == "":
		return {}
	if off.get_parent() == rig.sockets.get(&"shield_back") or off.get_parent() == rig.sockets.get(&"buckler_belt"):
		return {}                          # slung (a bow or a staff in hand)
	return WeaponLoadoutController.get_shield_entry(String(off.get_meta(&"shield_id",
		WeaponLoadoutController.SHIELD_KIND_DEFAULT_ID.get(String(off.get_meta(&"shield_kind")), "shd.heater"))))


## What his raised guard catches a blow on: the shield, else the weapon in his hand by its own row; {} lets the family stand
## for it.
func caught_on() -> Dictionary:
	var sh := arm_shield()
	if not sh.is_empty() or weapon == null or not is_instance_valid(weapon):
		return sh
	var id := String(weapon.get_meta(&"weapon_id", WeaponLoadoutController.ARCHETYPE_DEFAULT_WEAPON_ID.get(String(weapon.get_meta(&"archetype", "")), "")))
	return CombatData.weapon(id) if id != "" else {}


## Resolves a blow against this actor. Returns &"hit", &"blocked", &"guard_break", &"parried", &"dodged",
## &"downed", &"killed", or &"dead" (already down).
func receive_hit(info: Dictionary) -> StringName:
	if is_down():
		# B1: a player's edge on somebody who lies knocked out. What it does adds up, and the measure is the one that says
		# who dies at 0 health (defeat.json: 30 past it, 15 on the head): one light cut that strays is not a killing, a
		# second is. Nobody else's blow finishes him, nor lightning or a foe's spell that passes over him.
		var att_d: RigActor = info.get("attacker")
		var dtype_d := String(info.get("dtype", "cut"))
		var fam_d: StringName = info.get("family", &"")
		if finishable() and att_d != null and att_d.is_player() and info.get("kind", &"swing") != &"shove" \
				and not (fam_d in [&"", &"unarmed", &"blunt"]) and dtype_d in ["cut", "pierce", "heat", "charge"]:
			var ends := finishing(float(info.get("damage", 0.0)), dtype_d, info.get("zone", &"torso"), fam_d)
			last_hit = info
			var ag_d := att_d.actor_id
			var push_d: Vector3 = info.get("push", Vector3.ZERO)
			if not ends:
				noise.emit(&"hit_" + String(info.get("zone", &"torso")), global_position)
				hit_taken.emit(info)
				return &"hit"
			die(push_d)
			var share_d := _damage_share(ag_d)
			deeds.emit(CombatDeeds.KILL, ag_d, [actor_id], global_position, {witnesses = _witnesses([ag_d]), instruments = share_d,
				attribution = &"DamageShare" if not share_d.is_empty() else &"Direct",
				payload = [0, CombatDeeds.FLAG_DISHONOUR], magnitude = maxf(float(info.get("damage", 20.0)), 20.0)})
			hit_taken.emit(info)
			return &"killed"
		return &"dead"
	if fsm.invulnerable():
		_guard_broken_row = 0
		return &"dodged"
	if ward_judge.is_valid() and not bool(info.get("warded", false)) and info.kind in [&"swing", &"shove", &"arrow"]:
		info.damage = float(ward_judge.call(info))   # cloud SK magic
		if float(info.damage) <= 0.0:
			return &"blocked"
	last_hit = info
	var push: Vector3 = info.push
	push = push.normalized() if push.length() > 0.001 else -global_transform.basis.z
	var to_attacker := -push
	var faces := global_transform.basis.z if saddle == null else global_transform.basis.z.rotated(Vector3.UP, saddle.twist)   # a rider guards where he has turned to
	var front := faces.dot(to_attacker) > FRONT_ARC_COS
	var attacker: RigActor = info.get("attacker")
	var flags := CombatDeeds.FLAG_DISHONOUR if yielded else 0
	if armour_turn.is_valid():
		info.turned = clampf(float(armour_turn.call(info.get("zone", &"torso"), String(info.get("dtype", "cut")))), 0.0, 0.9)
		info.damage = float(info.damage) * (1.0 - float(info.turned))
	if fsm.state == ActionFSM.State.BLOCK and front and info.kind != &"shove":
		# Directional rules apply when the defending player chose them, or an NPC faces a directional player.
		var needs_match: bool = (input_style == &"directional") if is_player() else (info.get("style", &"simple") == &"directional")
		# An arrow or a beast's leap has no side to match: a raised guard meets it.
		var sided: bool = info.kind != &"arrow" and (info.get("family", &"") != &"fist" or bool(info.get("sided", false)))
		var matched: bool = block_dir == &"" or not sided or block_dir == (CombatRules.guard_side(info.swing) if is_player() else info.swing)
		var mode := &"simple" if not needs_match else &"directional"
		if needs_match and not matched and sided and is_player() and not _is_rival(info):
			matched = true             # the side is a matter between him and the man he is fighting
			mode = &"assist"
		if needs_match and not matched and is_player():
			var assist := guard_assist if guard_assist >= 0.0 else float(config.get("combat.directional_assist", 0.5))
			if rng.randf() < assist:
				matched = true
				mode = &"assist"
		if not needs_match or matched:
			var in_window := false if _guard_kept else bool(parry_judge.call()) if parry_judge.is_valid() else _block_t <= CombatRules.parry_window(family, stance)
			if in_window and not info.get("guard_break", false):
				_guard_broken_row = 0
				_riposte = float((CombatData.vitals().get("parry", {}).get("result", {}) as Dictionary).get("riposte_window", 0.6))
				noise.emit(&"parry", global_position)
				anim.block_impact(1.2)
				emit_anim_event(&"block_impact", {result = &"parried", point = info.get("point", global_position), heavy = info.heavy})
				hit_taken.emit(info)
				return &"parried"
			var bc := CombatRules.block_cost(float(info.damage), family, stance, mode, caught_on())
			bc.cost = float(bc.cost) * float(skill_mods.get("block_stamina_mult", 1.0))   # X: Alden's bond
			var breaks: bool = info.get("guard_break", false) or vitals.is_winded() or float(bc.cost) > vitals.stamina
			if breaks and _pressed_home():
				# A guard beaten down again and again, and nothing done about it: this one comes through it and shoves him
				# aside, out of the corner he stood in (vitals.json guard.press_home).
				var ph: Dictionary = (CombatData.vitals().get("guard", {}) as Dictionary).get("press_home", {})
				vitals.spend(float(bc.cost))
				push = push.rotated(Vector3.UP, deg_to_rad(float(ph.get("aside_deg", 60.0))) * (1.0 if actor_id % 2 == 0 else -1.0))
				info.knock = float(info.knock) + float(ph.get("knock_add", 1.6))
				info.pressed = true
				noise.emit(&"guard_break", global_position)
			elif breaks:
				vitals.spend(float(bc.cost))
				fsm.stagger(float((CombatData.vitals().get("guard", {}).get("guard_break", {}) as Dictionary).get("time", 0.9)))
				_pending_knock += push * float(info.knock) * 0.8
				noise.emit(&"guard_break", global_position)
				emit_anim_event(&"block_impact", {result = &"guard_break", point = info.get("point", global_position), heavy = info.heavy})
				hit_taken.emit(info)
				return &"guard_break"
			else:
				_guard_broken_row = 0
				vitals.spend(float(bc.cost))
				vitals.hp -= float(info.damage) * float(bc.pass_frac)
				info.passed = float(info.damage) * float(bc.pass_frac)
				fsm.blocked_hit()
				if stance == &"guard":
					fsm.next_windup = 0.6             # Guard: after a block the next windup is x0.6 (counter)
				_pending_knock += push * float(info.knock) * 0.35
				_pending_react = [global_transform.basis.inverse() * push, 0.35]
				anim.block_impact(1.4 if info.heavy else 0.8)
				emit_anim_event(&"block_impact", {result = &"blocked", point = info.get("point", global_position), heavy = info.heavy})
				noise.emit(&"block", global_position)
				hit_taken.emit(info)
				if vitals.hp <= 0.0:
					_fall(info, push, flags)
				return &"blocked"
	var dmg := float(info.damage)
	var before := vitals.hp
	vitals.hp -= dmg
	if attacker:
		deeds.assault(attacker.actor_id, actor_id, global_position, _witnesses([attacker.actor_id]), flags)
		var lst: Array = _damage_by.get(attacker.actor_id, [])
		lst.append([_clock, minf(dmg, maxf(before, 0.0))])
		_damage_by[attacker.actor_id] = lst
		_last_hitter = attacker.actor_id
		_last_hitter_at = Engine.get_physics_frames()
	var local := global_transform.basis.inverse() * (push + (info.dir as Vector3) * 0.5)
	_pending_react = [local, 0.6 if not info.heavy else 1.2]
	_pending_knock += push * float(info.knock)
	noise.emit(&"hit_" + String(info.zone), global_position)
	_zone_effects(info, dmg)
	if vitals.hp <= 0.0:
		var r := _fall(info, push, flags)
		hit_taken.emit(info)
		return r
	var hyper := float(CombatData.family_heavy(family).get("hyper_armour_active", 1.5)) if fsm.hyper_armour() else 1.0
	var pr := vitals.poise_hit(float(info.get("poise", 10.0)) * float(skill_mods.get("poise_taken_mult", 1.0)), hyper)   # X: Bram's bond
	if pr == &"knockdown":
		fsm.stagger(vitals.knockdown_time)
	elif info.heavy or info.kind == &"shove" or pr == &"stagger":
		fsm.stagger(0.85 if info.heavy or info.kind == &"shove" else vitals.stagger_time)
	elif hyper <= 1.0:
		fsm.hitstun()                      # any landed hit interrupts a windup unless hyper-armoured
	fsm.hitstop = _hitstop_for(&"hit", info.heavy)
	hit_taken.emit(info)
	return &"hit"


## Hit-zone side effects (data/combat/hit_zones.json): limp, daze, disarm (combat.local draws).
func _zone_effects(info: Dictionary, dmg: float) -> void:
	match info.zone:
		&"leg":
			if dmg >= 12.0:
				vitals.limp = 4.0
		&"head":
			if info.dtype == "crush" or info.heavy:
				vitals.daze = 1.2
		&"arm":
			var bone: StringName = info.get("bone", &"")
			if dmg >= 15.0 and String(bone).ends_with("_r") and family != &"" and rng.randf() < 0.12:
				noise.emit(&"disarm", global_position)
				set_family(&"")
		&"torso":
			if info.dtype == "crush" and info.heavy:
				vitals.stamina = maxf(0.0, vitals.stamina - 25.0)


## 0 hp: a player is downed (unless combat.permadeath), an NPC dies only on a lethal killing blow
## (defeat.json), otherwise it is knocked out. Emits the Deeds the sim needs for the defeat situation.
func _fall(info: Dictionary, push: Vector3, flags: int) -> StringName:
	if spared.is_valid() and is_player() and bool(spared.call(info)):
		return &"hit"
	var overkill := maxf(0.0, -vitals.hp)
	var attacker: RigActor = info.get("attacker")
	var agent := attacker.actor_id if attacker else 0
	var vk: StringName = (&"brawl" if info.family == &"" else attacker.victor_kind) if attacker else StringName(info.get("victor_kind", &"environment"))
	var wits := _witnesses([agent])
	if is_player():
		if bool(config.get("combat.permadeath", false)):
			die(push)
			deeds.emit(CombatDeeds.KILL, agent, [actor_id], global_position, {witnesses = wits, payload = [0, flags]})
			return &"killed"
		_down(push)
		var d := deeds.emit(CombatDeeds.DEFEAT, agent, [actor_id], global_position,
				{subkind = vk, payload = [1 if yielded else 0, int(overkill)], witnesses = wits, magnitude = overkill})
		var pv := DefeatRules.preview(vk, attacker.traits if attacker else {}, config.get("combat.defeat_outcomes", []), hash([actor_id, d.bubble_seq]), config)
		downed.emit({deed = d, preview = pv, victor_kind = vk, attacker_id = agent})
		return &"downed"
	var how := CombatRules.npc_falls(String(info.get("dtype", "cut")), info.zone, overkill + fall_wear, info.family, info.kind == &"shove")
	if how == &"dead" and may_die():
		die(push)
		var share := _damage_share(agent)
		deeds.emit(CombatDeeds.KILL, agent, [actor_id], global_position, {witnesses = wits, instruments = share,
			attribution = &"DamageShare" if not share.is_empty() else &"Direct", payload = [0, flags], magnitude = overkill})
		return &"killed"
	_down(push)
	var dd := deeds.emit(CombatDeeds.DEFEAT, agent, [actor_id], global_position,
			{subkind = vk, payload = [1 if yielded else 0, int(overkill)], witnesses = wits, magnitude = overkill})
	downed.emit({deed = dd, victor_kind = vk, attacker_id = agent})
	return &"downed"


## Attackers other than the killer with >= 30 % of the damage in the last 60 s (SIM_CONTRACT §10.2).
func _damage_share(killer: int) -> Array:
	var total := 0.0
	var per := {}
	for a: int in _damage_by:
		for e: Array in _damage_by[a]:
			if _clock - float(e[0]) <= 60.0:
				per[a] = float(per.get(a, 0.0)) + float(e[1])
				total += float(e[1])
	var out: Array = []
	for a: int in per:
		if a != killer and total > 0.0 and float(per[a]) / total >= 0.3:
			out.append(a)
	out.sort()
	return out


## Actors within CombatDeeds.WITNESS_RANGE that are up (excluding `skip` ids and this actor).
func _witnesses(skip: Array) -> Array:
	var out: Array = []
	if not is_inside_tree():
		return out
	for n in get_tree().get_nodes_in_group(&"rig_actors"):
		var a := n as RigActor
		if a == null or a == self or a.is_down() or a.actor_id in skip:
			continue
		if a.global_position.distance_to(global_position) <= CombatDeeds.WITNESS_RANGE:
			out.append(a.actor_id)
	out.sort()
	return out


## Looks an actor up by id among the rig actors in the tree.
func find_actor(id: int) -> RigActor:
	if not is_inside_tree():
		return null
	for n in get_tree().get_nodes_in_group(&"rig_actors"):
		if (n as RigActor) and (n as RigActor).actor_id == id:
			return n
	return null


# ---------- yield, spare, finish, down, die ----------

## Asks for quarter (defeat.json yield_rules): kneel, weapon lowered; a Yield deed to `to` (the foe; 0: whoever struck him
## last). Kneeling with no foe there is no fight lost: nobody hears of it.
func yield_to(to: int) -> void:
	if is_down() or yielded:
		return
	if fsm.yield_():
		yielded = true
		noise.emit(&"yield", global_position)
		if to == 0 and Engine.get_physics_frames() - _last_hitter_at <= YIELD_FOE_FRAMES:
			var foe := find_actor(_last_hitter)
			to = _last_hitter if foe != null and not foe.is_down() else 0
		if to == 0:
			return
		deeds.emit(CombatDeeds.YIELD, actor_id, [to] if to != 0 else [], global_position, {witnesses = _witnesses([to])})


## Takes the surrender back: on his feet again, and whoever fought him may go on.
func rise() -> void:
	if yielded and not dead:
		yielded = false
		noise.emit(&"rises", global_position)
		fsm.revive()


## Spares a downed or yielded actor: a Spared deed; a yielded one gets back up.
func spare(target_id: int) -> void:
	var t := find_actor(target_id)
	if t == null or not (t.yielded or t.downed_t >= 0.0) or t.dead:
		return
	deeds.emit(CombatDeeds.SPARED, actor_id, [target_id], t.global_position, {witnesses = _witnesses([target_id])})
	deeds.reset_encounter(actor_id, target_id)
	if t.yielded:
		t.yielded = false
		t.fsm.revive()


## Finishes a downed or yielded actor: a Kill deed flagged dishonour (they were helpless).
func finish(target_id: int) -> void:
	var t := find_actor(target_id)
	if t == null or t.dead or not (t.yielded or t.downed_t >= 0.0):
		return
	t.die(t.global_position - global_position)
	deeds.emit(CombatDeeds.KILL, actor_id, [target_id], t.global_position,
		{witnesses = _witnesses([target_id]), payload = [0, CombatDeeds.FLAG_DISHONOUR]})


func _down(push := Vector3.ZERO) -> void:
	if is_down():
		return
	downed_t = 0.0
	finish_wear = 0.0
	finish_cuts = 0
	vitals.hp = 0.0
	fsm.down()
	_topple(push)


## Struck down and not killed, by whoever keeps count of this body's health elsewhere (the encounters).
func knock_down(push := Vector3.ZERO) -> void:
	_down(push)


func die(push := Vector3.ZERO) -> void:
	if dead:
		return
	dead = true
	vitals.hp = 0.0
	fsm.die()
	if downed_t < 0.0:
		_topple(push)
	for hb in _hurt_areas():
		hb.monitorable = false
	downed_t = -1.0
	died.emit()


func _topple(push: Vector3) -> void:
	var local := global_transform.basis.inverse() * push
	# The weight of the blow that felled the body picks the fall (RigCombatMotion: a light blow crumples it at
	# the knees, a heavy one throws it back off its feet).
	var w := anim.last_hit_strength
	if not last_hit.is_empty() and bool(last_hit.get("heavy", false)):
		w = maxf(w, 1.2)
	if is_swimming and swims_lying:
		anim.swim_limp = 1.0                    # in the water nobody topples: he goes limp and sinks
	else:
		anim.lies_as = absi(hash(actor_id * 7919 + roundi(global_position.x * 4.0)))
		anim.lies_left = local.x < 0.0 if absf(local.x) > 0.15 * local.length() else bool(anim.lies_as >> 6 & 1)
		anim.hips_drawn = (rig.bones[&"hips"] as Node3D).position - (rig.rest[&"hips"] as Vector3)
		anim.begin_death(Vector3(local.x, 0, local.z).normalized() if local.length() > 0.01 else Vector3(0, 0, -1), w)
		FallRoom.turn(anim, self)
	collision_layer = 0                         # the body no longer blocks; the world still holds it up
	if not finishable():
		for hb in _hurt_areas():
			hb.monitorable = false


## Back on the feet after being downed (the host / sim decides when: rescued, woke up, recovered).
func get_up(hp_frac := 0.1) -> void:
	revive(global_position, rotation.y)
	vitals.hp = vitals.max_hp * hp_frac


func revive(at: Vector3, yaw: float) -> void:
	dead = false
	downed_t = -1.0
	yielded = false
	vitals.reset()
	global_position = at
	rotation.y = yaw
	face_yaw = yaw
	velocity = Vector3.ZERO
	knock = Vector3.ZERO
	swim_vertical = 0.0
	is_swimming = false
	in_water = false
	climb = {}
	if on_line != null:
		_leave_line(&"fell")
	_wet_level = -INF
	_leap_left = 0.0
	sprint_ramp = 0.0
	sprint_blend = 0.0
	coyote_t = 0.0
	jump_buffer_t = 0.0
	landing_impact = 0.0
	landing_dip = 0.0
	turn_velocity = 0.0
	move_bank_rad = 0.0
	torso_lead_rad = 0.0
	_jumped_this_air = false
	_peak_fall_speed = 0.0
	_landing_dip_v = 0.0
	_landing_absorb_t = 0.0
	_landing_absorb_k = 0.0
	_prev_yaw = yaw
	_pending_knock = Vector3.ZERO
	_pending_react = []
	collision_layer = ACTOR_LAYER
	for hb in _hurt_areas():
		hb.monitorable = true
	fsm.revive()
	anim.reset_death()


func _hurt_areas() -> Array:
	var out := []
	for b in rig.bones.values():
		for c in (b as Node3D).get_children():
			if c is Hurtbox:
				out.append(c)
	return out


## A small puff where a blow lands: a dark puff for flesh at gore=low (STYLE_RULES: nothing persists),
## pale sparks for a block.
func _puff(at: Vector3, result: StringName) -> void:
	if not is_inside_tree() or DisplayServer.get_name() == "headless":
		return
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = true
	p.amount = 10
	p.lifetime = 0.35
	p.explosiveness = 1.0
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 0.4
	p.initial_velocity_max = 1.2
	p.gravity = Vector3(0, -2.0, 0)
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * S * 0.9
	if _fx_mat == null:
		_fx_mat = StandardMaterial3D.new()
		_fx_mat.vertex_color_use_as_albedo = true
		_fx_mat.roughness = 1.0
	cube.material = _fx_mat
	p.mesh = cube
	p.color = Color("#efe2bc") if result != &"hit" else Color("#3a1a14")
	p.top_level = true
	add_child(p)
	p.global_position = at
	get_tree().create_timer(0.6).timeout.connect(p.queue_free)


# ---------- state snapshot / delta encoder (MULTIPLAYER_READY rule 6) ----------

## Everything about this actor that changes at runtime, as plain data (version STATE_VERSION).
func snapshot() -> Dictionary:
	var f := fsm.snapshot()
	return {v = STATE_VERSION, id = actor_id, pos = global_position, yaw = rotation.y, vel = velocity,
		hp = vitals.hp, stamina = vitals.stamina, poise = vitals.poise, state = f.state, clip = f.clip,
		clip_t = f.clip_t, dir = f.dir, heavy = f.heavy, family = family, stance = stance, crouched = crouched,
		sitting = sitting, dead = dead, downed = downed_t >= 0.0, yielded = yielded, block_dir = block_dir}


const _FIELDS := ["pos", "yaw", "vel", "hp", "stamina", "poise", "state", "clip", "clip_t", "dir", "heavy",
	"family", "stance", "crouched", "sitting", "dead", "downed", "yielded", "block_dir"]


## Delta against a previous snapshot: {v, id, mask, values} with one mask bit per changed field.
static func encode_delta(prev: Dictionary, cur: Dictionary) -> Dictionary:
	var mask := 0
	var vals := []
	for i in _FIELDS.size():
		var k: String = _FIELDS[i]
		if not prev.has(k) or prev[k] != cur[k]:
			mask |= 1 << i
			vals.append(cur[k])
	return {v = STATE_VERSION, id = cur.id, mask = mask, values = vals}


static func apply_delta(prev: Dictionary, delta: Dictionary) -> Dictionary:
	var out := prev.duplicate()
	var j := 0
	for i in _FIELDS.size():
		if int(delta.mask) & (1 << i):
			out[_FIELDS[i]] = delta.values[j]
			j += 1
	out.v = delta.v
	out.id = delta.id
	return out


## A hash of the snapshot quantised to 1 mm / 1 mrad (determinism checks).
func state_hash() -> int:
	var s := snapshot()
	var q := []
	for k: String in _FIELDS:
		var v: Variant = s[k]
		if v is Vector3:
			q.append(Vector3i((v as Vector3 * 1000.0).round()))
		elif v is float:
			q.append(int(round(float(v) * 1000.0)))
		else:
			q.append(v)
	return hash([s.id, q])
