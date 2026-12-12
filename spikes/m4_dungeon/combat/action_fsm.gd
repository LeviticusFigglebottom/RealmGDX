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

signal swing_started(dir: StringName, heavy: bool)
signal state_changed(from: State, to: State)

enum State { IDLE, WINDUP, ACTIVE, RECOVER, BLOCK, DODGE, SHOVE, HITSTUN, STAGGER, DEAD, DOWNED, YIELDED }

const HOLD_T := 0.22          # held longer than this: a heavy (movesets.heavy_mods.hold_threshold)
const MAX_CHARGE := 1.1       # a heavy fires by itself after this long held
const COMBO_AT := 0.45        # fraction of the recover after which the next attack may start
const HITSTUN_T := 0.28       # vitals.poise.hitstun.time
const DODGE_IFRAMES := 0.28   # movesets.dodge.iframes
const BLOCK_STUN := 0.16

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
var speed := 1.0              # attack speed (stance attack_speed x weapon speed); divides clip time
var stagger_len := 0.85       # how long the current stagger lasts (guard break 0.9, recoil 0.45, ...)
var next_windup := 1.0        # one-shot windup multiplier for the next attack (guard stance counter: 0.6)
var _queued: Array = []       # [dir, heavy] started during a combo window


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
	return state == State.DODGE and state_t < DODGE_IFRAMES


## Heavy-family heavies have hyper-armour in their active frames (movesets heavy.hyper_armour_active).
func hyper_armour() -> bool:
	return heavy and state == State.ACTIVE and family == &"heavy"


## Start a swing. charging = the button is still down (release_attack() lets it go).
func begin_attack(d: StringName, is_charging := false, is_heavy := false) -> bool:
	if state == State.RECOVER and _recover_frac() >= COMBO_AT:
		pass
	elif state != State.IDLE and state != State.BLOCK:
		if state == State.RECOVER or state == State.ACTIVE:
			_queued = [d, is_heavy]          # buffered: starts when the combo window opens
			return false
		return false
	_queued = []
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
	if on and (state == State.IDLE or state == State.WINDUP):
		_end_clip()
		_enter(State.BLOCK)
	elif not on and state == State.BLOCK and block_stun <= 0.0:
		_enter(State.IDLE)


func dodge() -> bool:
	if state in [State.IDLE, State.WINDUP, State.BLOCK]:
		clip = &"dodge"
		clip_t = 0.0
		_enter(State.DODGE)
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
	clip = &"stagger"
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
	var k := 1.0 / maxf(speed, 0.05)
	if is_attack():
		var c := style.clip(clip)
		if state == State.WINDUP and clip_t < float(c.windup):
			k *= next_windup
	if not heavy or not is_attack():
		return k
	var c := style.clip(clip)
	if clip_t < float(c.windup):
		return k * style.t(&"heavy_windup", 1.8)
	if clip_t < float(c.active[1]):
		return k * style.t(&"heavy_active", 1.15)
	return k * style.t(&"heavy_recover", 1.35)


func tick(dt: float) -> void:
	clip_t_prev = clip_t
	if hitstop > 0.0:
		hitstop -= dt
		return
	state_t += dt
	block_stun = maxf(0.0, block_stun - dt)
	if charging:
		hold += dt
		if hold >= MAX_CHARGE:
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
					var min_hold := w * style.t(&"heavy_windup", 1.8) / maxf(speed, 0.05) if heavy else 0.0
					if clip_t >= w and state_t < min_hold:
						pass
					else:
						clip_t = minf(clip_t + adv, w)
						if clip_t >= w and state_t >= min_hold:
							next_windup = 1.0
							_enter(State.ACTIVE)
			else:
				clip_t += adv
				var a1 := float(c.active[1])
				if state == State.ACTIVE and clip_t >= a1:
					_enter(State.RECOVER)
				if state == State.RECOVER:
					if not _queued.is_empty() and _recover_frac() >= COMBO_AT:
						var q: Array = _queued
						_queued = []
						_enter(State.IDLE)
						begin_attack(q[0], false, q[1])
					elif clip_t >= float(c.length):
						_end_clip()
						_enter(State.IDLE)
		State.SHOVE, State.DODGE:
			clip_t += dt
			if clip_t >= float(style.clip(clip).length):
				_end_clip()
				_enter(State.IDLE)
		State.STAGGER:
			# The stagger clip plays at a rate that fits the stagger's length.
			clip_t += dt * float(style.clip(&"stagger").get("length", 0.85)) / maxf(stagger_len, 0.05)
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
