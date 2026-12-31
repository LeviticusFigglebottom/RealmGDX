class_name ActionFSM
extends RefCounted
## One Action FSM for every actor, the player included (GAME_PLAN §4.6, COMBAT §3):
##   idle -> windup -> active (hitbox live) -> recover -> idle
## plus block, dodge, shove, hitstun, stagger, dead, and (M2) downed and yielded. Cancels into block or
## dodge only during windup. Timings come from the RigStyle clips, which are generated from
## data/combat/movesets.json, scaled for heavies by heavy_mods and by the stance's attack_speed.
##
## Attacks are started by begin_attack(); `charging` attacks (a held button) hold at the end of the windup
## until release_attack(). Held past HOLD_T the attack becomes heavy (slower, deeper windup, more damage,
## staggers; a heavy-family heavy breaks a guard and has hyper-armour in its active frames).
## Only RigActor.execute() (commands) and the actor's own hit resolution call this API.
##
## Tuning (docs/COMBAT_CONTROLS_AUDIT_SPEC.md section 4): when `set_tuning()` has given the FSM a table from
## data/combat/profiles.json (CombatProfiles.resolve), every duration, cancel window, dodge i-frame count,
## chain point and hyper-armour rule comes from that table, in 60 fps frames, and the clip is stretched to
## fit. The player's FSM gets the "tp" table in third person (Souls-like: committed windups, late cancels,
## long roll i-frames) and the "fp" table in first person (Skyrim-like: cancel any frame, short step). A new
## table takes effect at the next state entry, never mid-swing. NPC actors use "tp" and their windups are
## clamped up to `telegraph_min` (feedback.json telegraph_min_ms, 0.40 s). With no table the FSM behaves
## exactly as before (RigStyle clip timings), which is what NPC RigActors and the old tests use.

signal swing_started(dir: StringName, heavy: bool)
signal state_changed(from: State, to: State)

enum State { IDLE, WINDUP, ACTIVE, RECOVER, BLOCK, DODGE, SHOVE, HITSTUN, STAGGER, DEAD, DOWNED, YIELDED }

const LAID_OUT_T := 2.0       # struck down for this long or longer: flat on his back (clip `laid_out`), not sat down
const HOLD_T := 0.22          # held longer than this: a heavy (movesets.heavy_mods.hold_threshold)
const MAX_CHARGE := 1.1       # a heavy fires by itself after this long held
const COMBO_AT := 0.45        # fraction of the recover after which the next attack may start
const HITSTUN_T := 0.28       # vitals.poise.hitstun.time
const DODGE_IFRAMES := 0.28   # movesets.dodge.iframes
const BLOCK_STUN := 0.16
const FRAME := 1.0 / 60.0     # profiles.json counts in 60 fps frames
const BOW_NOCK_F := 12        # a tapped bow shot still takes this long to nock and loose
const EPS := 0.00001

var style: RigStyle
var family := &"blade"
var state := State.IDLE
var clip := &""               # current clip in style.clips (&"" = none)
var clip_t := 0.0             # time in the clip's authored seconds
var clip_t_prev := 0.0        # clip_t at the start of the last tick (the swing sub-steps between the two)
var dir := &"right"
var heavy := false
var charging := false
var hold := 0.0               # seconds the attack button has been held
var swing_id := 0             # +1 per swing: hit de-duplication key
var hitstop := 0.0            # freeze-frames after a hit lands (seconds left)
var state_t := 0.0            # real seconds in the current state
var block_stun := 0.0
var drop_guard := false        # the guard was let go while a blow still held it up: it comes down when that is over
var speed := 1.0              # attack speed (stance attack_speed x weapon speed); divides clip time
var stagger_len := 0.85       # how long the current stagger lasts (guard break 0.9, recoil 0.45, ...)
var next_windup := 1.0        # one-shot windup multiplier for the next attack (guard stance counter: 0.6)
var _queued: Array = []       # [dir, heavy] started during a combo window
var _queued_held := false     # ... and its button is still down: the next draw goes on for as long as it is
var _popped_queued := false   # true when the current swing was started from _queued
var can_start_attack: Callable = Callable()   # optional Callable(dir: StringName, is_heavy: bool) -> bool gate for queued chains
## Tests only (planted fault for A1): true restores the old bug where queued follow-up swings bypass stamina checks and cost.
var planted_free_chain := false
var tuning: Dictionary = {}   # CombatProfiles.resolve() table in use; empty = clip timings (legacy)
var tuning_key := ""          # "archetype|profile" of the table in use or pending
var tuning_shared: Dictionary = {}   # profiles.json shared.<profile> (dodge cooldown and stamina, shove, swap)
## B2 skills (cloud X): how much faster than the table this body draws a bow (WeaponSkills.felt_combat_mods draw_mult,
## 1.0..1.6; the host sets it for its own player only).
var draw_speed_mult := 1.0
var is_npc := false           # NPC actors: third-person table and the telegraph floor
var telegraph_min := 0.0      # seconds; windups shorter than this are stretched (NPCs only)
var patient := false          # the wind-up is held as long as the button is down (a throw being aimed)
var stay := false             # hold the wound-up pose though the button is up (SaddleFight: the foe is not alongside yet)
var haste := 1.0              # a wind-up cut short: 1 as the table has it, less is quicker (SaddleFight: the foe is alongside too soon)
var astray := false           # ... or because the drawn arrow is still coming round to the mark after a sharp turn (RigActor._aim_along)
var stance_speed := 1.0       # stance attack speed while a table is in use (weapon speed is in the table)
var dodge_cd := 0.0           # seconds until the next dodge may start
var _pending_tuning: Array = []      # [table, shared, telegraph] waiting for the next state entry


func _init(s: RigStyle) -> void:
	style = s


func is_busy() -> bool:
	return state in [State.WINDUP, State.ACTIVE, State.RECOVER, State.SHOVE, State.HITSTUN, State.STAGGER, State.DODGE, State.DEAD, State.DOWNED, State.YIELDED]


func is_active() -> bool:
	return state == State.ACTIVE or (state == State.SHOVE and _in_active())


func is_attack() -> bool:
	return state in [State.WINDUP, State.ACTIVE, State.RECOVER]


func is_down() -> bool:
	return state in [State.DEAD, State.DOWNED]


func invulnerable() -> bool:
	return state == State.DODGE and state_t < iframes_sec()


## Dodge i-frames in seconds: the table's value for this weapon and view, else movesets.dodge.iframes.
func iframes_sec() -> float:
	if tuning.has("dodge"):
		return float((tuning["dodge"] as Dictionary).get("iframes_ms", DODGE_IFRAMES * 1000.0)) / 1000.0
	return DODGE_IFRAMES


## Heavy-family heavies have hyper-armour in their active frames (movesets heavy.hyper_armour_active).
## With a table: the family's rule (two-handed heavy in third person: ACTIVE of light and heavy, and the
## heavy windup from a set frame; nothing in first person).
func hyper_armour() -> bool:
	if not tuning.is_empty():
		var ha: Dictionary = tuning.get("hyper_armour", {})
		if ha.is_empty():
			return false
		if state == State.ACTIVE and (ha.get("active", []) as Array).has("heavy" if heavy else "light"):
			return true
		return heavy and state == State.WINDUP and ha.has("heavy_windup_from_f") and state_t >= float(ha["heavy_windup_from_f"]) * FRAME - EPS
	return heavy and state == State.ACTIVE and family == &"heavy"


## Gives the FSM a resolved profiles.json table (see the class comment). Applied now when idle, otherwise at
## the next state entry.
func set_tuning(table: Dictionary, key := "", shared := {}, telegraph_floor := 0.0) -> void:
	tuning_key = key
	if state == State.IDLE or state == State.BLOCK:
		_pending_tuning = []
		tuning = table
		tuning_shared = shared
		telegraph_min = telegraph_floor
	else:
		_pending_tuning = [table, shared, telegraph_floor]


func clear_tuning() -> void:
	tuning = {}
	tuning_shared = {}
	tuning_key = ""
	telegraph_min = 0.0
	_pending_tuning = []


func is_ranged_draw() -> bool:
	return tuning.has("draw_full_f")


## Bow: how far the string is drawn, 0..1 (hold time over the table's draw-to-full time).
func draw_amount() -> float:
	if not is_ranged_draw():
		return 0.0
	return clampf(hold * draw_speed_mult / maxf(float(tuning["draw_full_f"]) * FRAME, 0.05), 0.0, 1.0)


## The table's [windup, active, recovery] frames for the swing in progress ({} with no table).
func attack_frames() -> Dictionary:
	if tuning.is_empty():
		return {}
	if is_ranged_draw():
		return {"w": BOW_NOCK_F, "a": int(tuning.get("release_a_f", 1)), "r": int(tuning.get("recovery_f", 18))}
	return tuning.get("heavy" if heavy else "light", {}) as Dictionary


## Windup seconds the current swing plays (after the NPC telegraph floor).
func windup_sec() -> float:
	var row := attack_frames()
	if row.is_empty():
		var c := style.clip(clip)
		return float(c.get("windup", 0.2)) * (style.t(&"heavy_windup", 1.8) if heavy else 1.0) / maxf(speed, 0.05)
	return maxf(float(row.get("w", 12)) * FRAME, telegraph_min)


## Stamina the table charges for a light or heavy swing (-1 with no table: the caller uses CombatRules).
func tuned_stamina(is_heavy: bool) -> float:
	if tuning.is_empty():
		return -1.0
	var st: Dictionary = tuning.get("stamina", {})
	if is_ranged_draw():
		return float(st.get("draw", 12))
	return float(st.get("heavy" if is_heavy else "light", 10))


## Movement multiplier while attacking (-1 with no table).
## Metres the attacker steps into a swing during ACTIVE (third person only; 0 with no table or in first
## person, where the player walks instead).
func tuned_lunge_m() -> float:
	if tuning.is_empty() or is_ranged_draw() or String(tuning.get("profile", "tp")) != "tp":
		return 0.0
	return float(tuning.get("lunge_m", 0.0))


func tuned_move_mult() -> float:
	if tuning.is_empty():
		return -1.0
	if is_ranged_draw():
		return 0.40 if tuning.get("profile", "tp") == "tp" else 0.50
	return float(tuning.get("move_mult", 0.75))


## Dodge travel in metres (-1 with no table).
func tuned_dodge_distance() -> float:
	if not tuning.has("dodge"):
		return -1.0
	return float((tuning["dodge"] as Dictionary).get("distance_m", 1.4))


## Frames of recovery played so far (table frames).
func recover_frames() -> float:
	var row := attack_frames()
	return _recover_frac() * float(row.get("r", 0)) if not row.is_empty() else 0.0


## May the swing in progress be cancelled into `into` (&"dodge" or &"block") this tick?
func can_cancel(into: StringName) -> bool:
	if tuning.is_empty():
		return state == State.WINDUP
	if not tuning.has("cancel"):
		return state in [State.WINDUP, State.RECOVER]        # bow: any frame (the draw resets)
	var cancel: Dictionary = tuning["cancel"]
	if state == State.WINDUP:
		var wc: Variant = cancel.get("windup", "none")
		if wc is Array:
			if cancel.has("windup_by") and String(cancel["windup_by"]) != String(into):
				return false
			var f := state_t / FRAME
			return f >= float((wc as Array)[0]) - EPS and f <= float((wc as Array)[1]) + EPS
		return String(wc) == "all"
	if state == State.RECOVER:
		var rf: Variant = cancel.get("recovery_from", null)
		if rf == null:
			return false
		return recover_frames() >= float(rf) - 0.001
	return false


func _chain_open() -> bool:
	if tuning.has("chain_from_f"):
		return recover_frames() >= float(tuning["chain_from_f"]) - 0.001
	return _recover_frac() >= COMBO_AT


## Start a swing. charging = the button is still down (release_attack() lets it go).
func begin_attack(d: StringName, is_charging := false, is_heavy := false) -> bool:
	if state == State.RECOVER and _chain_open():
		pass
	elif state != State.IDLE and state != State.BLOCK:
		# (The arrow just let go is still on the string: the press that comes then is for the next one. It was lost, and he stood there
		# with the button held.)
		if state == State.RECOVER or state == State.ACTIVE or (state == State.WINDUP and not charging and is_ranged_draw()):
			_queued = [d, is_heavy]          # buffered: starts when the combo window opens
			_queued_held = is_charging
			return false
		return false
	_queued = []
	_popped_queued = false
	dir = d
	heavy = is_heavy
	charging = is_charging
	hold = 0.0
	clip = StringName("%s_%s" % [family, d])
	clip_t = 0.0
	clip_t_prev = 0.0
	swing_id += 1
	_enter(State.WINDUP)
	swing_started.emit(dir, heavy)
	return true


## Change the direction while still winding up (simple style: a hold turns the swing into an overhead).
func retarget(d: StringName) -> void:
	if state == State.WINDUP and d != dir:
		dir = d
		clip = StringName("%s_%s" % [family, d])


func release_attack() -> void:
	_queued_held = false
	if state == State.WINDUP and charging:
		charging = false
		heavy = heavy or hold >= HOLD_T


## Feint (directional): cancel a windup into block. Returns true if it cancelled.
func feint() -> bool:
	if state == State.WINDUP:
		_end_clip()
		_enter(State.BLOCK)
		return true
	return false


func set_block(on: bool) -> void:
	drop_guard = not on and state == State.BLOCK and block_stun > 0.0
	if on and (state == State.IDLE or (state in [State.WINDUP, State.RECOVER] and can_cancel(&"block"))):
		_end_clip()
		_enter(State.BLOCK)
	elif not on and state == State.BLOCK and block_stun <= 0.0:
		_enter(State.IDLE)


## How long the dodge under way takes: a roll in plate is longer than one in a shirt (RigActor.dodge tells it).
var dodge_s := 0.0


func dodge_time() -> float:
	return dodge_s if dodge_s > 0.0 else float(style.clip(&"dodge").get("length", 0.42))


func may_dodge() -> bool:
	return dodge_cd <= 0.0 and (state in [State.IDLE, State.BLOCK] or (state in [State.WINDUP, State.RECOVER] and can_cancel(&"dodge")))


## A blow that waits for its turn is not struck any more.
func drop_queued() -> void:
	_queued = []


func dodge(takes := 0.0) -> bool:
	if may_dodge():
		_queued = []
		charging = false
		heavy = false
		clip = &"dodge"
		clip_t = 0.0
		dodge_s = takes
		_enter(State.DODGE)
		if not tuning.is_empty():
			# The cooldown runs from the end of the dodge (profiles.json shared.dodge_cooldown_f).
			dodge_cd = dodge_time() + float(tuning_shared.get("dodge_cooldown_f", 15)) * FRAME
		return true
	return false


func shove() -> bool:
	if state in [State.IDLE, State.BLOCK]:
		clip = StringName("%s_shove" % family)
		clip_t = 0.0
		clip_t_prev = 0.0
		swing_id += 1
		heavy = false
		dir = &"shove"
		_enter(State.SHOVE)
		return true
	return false


func hitstun() -> void:
	if state in [State.DEAD, State.DOWNED]:
		return
	_end_clip()
	_enter(State.HITSTUN)


## Stagger for `t` seconds (poise break 0.6, guard break 0.9, parry recoil 0.45; heavy hits 0.85).
func stagger(t := 0.85) -> void:
	if state in [State.DEAD, State.DOWNED]:
		return
	_queued = []
	charging = false
	heavy = false
	# A long stagger (a knockdown) plays the fall-and-rise clip when the style has one (combat-anim).
	clip = &"knockdown" if t >= RigCombatMotion.KNOCKDOWN_T and style.clips.has(&"knockdown") else &"stagger"
	if t >= LAID_OUT_T and style.clips.has(&"laid_out"):
		clip = &"laid_out"
	clip_t = 0.0
	stagger_len = t
	_enter(State.STAGGER)


func blocked_hit() -> void:
	block_stun = BLOCK_STUN


func die() -> void:
	clip = &"death"
	clip_t = 0.0
	_enter(State.DEAD)


## Downed (0 hp, not dead): the same topple as death, but the actor can be spared, bound, finished, or
## get up after the recover time (defeat.json downed_state).
func down() -> void:
	clip = &"death"
	clip_t = 0.0
	charging = false
	_enter(State.DOWNED)


func yield_() -> bool:
	if state in [State.DEAD, State.DOWNED, State.YIELDED]:
		return false
	_end_clip()
	_enter(State.YIELDED)
	return true


func revive() -> void:
	_end_clip()
	_enter(State.IDLE)


## Time scale of the clip's current segment (heavies are slower to wind and to recover; the stance's
## attack speed and a guard counter shorten it).
func _scale() -> float:
	if not tuning.is_empty() and is_attack():
		return _tuned_scale()
	var k := 1.0 / maxf(speed, 0.05)
	if is_attack():
		var c := style.clip(clip)
		if state == State.WINDUP and clip_t < float(c.windup):
			k *= next_windup * haste
	if not heavy or not is_attack():
		return k
	var c := style.clip(clip)
	if clip_t < float(c.windup):
		return k * style.t(&"heavy_windup", 1.8)
	if clip_t < float(c.active[1]):
		return k * style.t(&"heavy_active", 1.15)
	return k * style.t(&"heavy_recover", 1.35)


## With a table: seconds of real time per second of clip for the segment the swing is in, so that windup,
## active and recovery last exactly the table's frames (x 1 / stance speed, x the guard counter).
func _tuned_scale() -> float:
	var c := style.clip(clip)
	var row := attack_frames()
	var w := float(c.windup)
	var a1 := float(c.active[1])
	var k := 1.0 / maxf(stance_speed, 0.05)
	if clip_t < w - EPS:
		return k * next_windup * haste * maxf(float(row.get("w", 12)) * FRAME, telegraph_min) / maxf(w, 0.001)
	if clip_t < a1 - EPS:
		return k * float(row.get("a", 6)) * FRAME / maxf(a1 - w, 0.001)
	return k * float(row.get("r", 12)) * FRAME / maxf(float(c.length) - a1, 0.001)


func _heavy_min_hold() -> float:
	if not heavy:
		return 0.0
	if not tuning.is_empty():
		return windup_sec() / maxf(stance_speed, 0.05) - EPS
	return float(style.clip(clip).windup) * style.t(&"heavy_windup", 1.8) / maxf(speed, 0.05)


## Seconds until the wind-up in hand is done, at the table's own pace.
func windup_left() -> float:
	if state != State.WINDUP:
		return 0.0
	return maxf((float(style.clip(clip).windup) - clip_t) * _scale() / maxf(haste, 0.05), _heavy_min_hold() - state_t)


func tick(dt: float) -> void:
	clip_t_prev = clip_t
	if hitstop > 0.0:
		hitstop -= dt
		return
	state_t += dt
	block_stun = maxf(0.0, block_stun - dt)
	if drop_guard and block_stun <= 0.0:
		drop_guard = false
		if state == State.BLOCK:
			_enter(State.IDLE)
	dodge_cd = maxf(0.0, dodge_cd - dt)
	if charging:
		hold += dt
		# A drawn bow is held as long as the player likes (spec 4.3 E); everything else auto-releases.
		if hold >= MAX_CHARGE and not is_ranged_draw() and not patient:
			release_attack()
	match state:
		State.WINDUP, State.ACTIVE, State.RECOVER:
			var c := style.clip(clip)
			var w := float(c.windup)
			var adv := dt / _scale()
			if state == State.WINDUP:
				if charging:
					clip_t = minf(clip_t + adv, w)          # hold the wound-up pose
				else:
					# A heavy keeps winding for at least the heavy windup time.
					var min_hold := _heavy_min_hold()
					if clip_t >= w - EPS and state_t < min_hold:
						pass
					elif (stay or astray) and clip_t + adv >= w - EPS:
						clip_t = w
					else:
						clip_t = minf(clip_t + adv, w)
						if clip_t >= w - EPS and state_t >= min_hold:
							next_windup = 1.0
							_enter(State.ACTIVE)
			else:
				clip_t += adv
				var a1 := float(c.active[1])
				if state == State.ACTIVE and clip_t >= a1 - EPS:
					_enter(State.RECOVER)
				if state == State.RECOVER:
					if not _queued.is_empty() and _chain_open():
						var q: Array = _queued
						_queued = []
						if planted_free_chain or not can_start_attack.is_valid() or bool(can_start_attack.call(q[0], q[1])):
							_enter(State.IDLE)
							if begin_attack(q[0], _queued_held and is_ranged_draw(), q[1]):
								_popped_queued = true
					elif clip_t >= float(c.length) - EPS:
						_end_clip()
						_enter(State.IDLE)
		State.SHOVE, State.DODGE:
			clip_t += dt
			if clip_t >= (dodge_time() if state == State.DODGE else float(style.clip(clip).length)):
				_end_clip()
				_enter(State.IDLE)
		State.STAGGER:
			# The stagger clip plays at a rate that fits the stagger's length. A fall takes the time a fall takes: what it
			# lasts longer than its clip, he lies there.
			var full := float(style.clip(clip).get("length", 0.85))
			var lie := float(style.clip(clip).get("lie", 0.0))
			if lie > 0.0 and stagger_len > full:
				clip_t = state_t if state_t < lie else maxf(lie, state_t - (stagger_len - full))
			else:
				clip_t += dt * full / maxf(stagger_len, 0.05)
			if state_t >= stagger_len:
				_end_clip()
				_enter(State.IDLE)
		State.HITSTUN:
			if state_t >= HITSTUN_T:
				_enter(State.IDLE)
		State.DEAD, State.DOWNED:
			clip_t = minf(clip_t + dt, float(style.clip(&"death").length))


func _recover_frac() -> float:
	var c := style.clip(clip)
	var a1 := float(c.active[1])
	return clampf((clip_t - a1) / maxf(float(c.length) - a1, 0.001), 0.0, 1.0)


func _in_active() -> bool:
	var c := style.clip(clip)
	return c.has("active") and clip_t >= float(c.active[0]) and clip_t <= float(c.active[1])


func _end_clip() -> void:
	clip = &""
	clip_t = 0.0
	clip_t_prev = 0.0
	charging = false
	heavy = false


## How far a held swing has charged beyond the light windup (0..1), for the animator's deeper windup.
func charge() -> float:
	if state != State.WINDUP:
		return 1.0 if heavy and is_attack() else 0.0
	return clampf((hold - HOLD_T * 0.5) / (MAX_CHARGE * 0.6), 0.0, 1.0) if (charging or heavy) else 0.0


func _enter(s: State) -> void:
	if s == state and s != State.WINDUP:
		return
	if not _pending_tuning.is_empty() and s != State.ACTIVE and s != State.RECOVER:
		tuning = _pending_tuning[0]
		tuning_shared = _pending_tuning[1]
		telegraph_min = float(_pending_tuning[2])
		_pending_tuning = []
	var from := state
	state = s
	state_t = 0.0
	state_changed.emit(from, s)


static func name_of(s: State) -> String:
	return State.keys()[s]


## Plain snapshot for delta encoding / state hashing (RigActor.snapshot()).
func snapshot() -> Dictionary:
	return {state = state, clip = clip, clip_t = clip_t, dir = dir, heavy = heavy, charging = charging, hold = hold,
		swing_id = swing_id, hitstop = hitstop, state_t = state_t, family = family}
