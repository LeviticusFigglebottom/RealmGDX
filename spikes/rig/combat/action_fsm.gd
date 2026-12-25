class_name ActionFSM
extends RefCounted
## One Action FSM for every actor, the player included (GAME_PLAN §4.6):
##   idle -> windup -> active (hitbox live) -> recover -> idle
## plus block, dodge, shove, hitstun, stagger and dead. Cancels into block or dodge only during windup.
## Timings come from the RigStyle clips (data), scaled for heavies by the style's tuning.
##
## Attacks are started by begin_attack(); `charging` attacks (a held button) hold at the end of the windup
## until release_attack(). Held past HOLD_T the attack becomes heavy (slower, deeper windup, more damage,
## staggers, breaks a heavy-family block). Both combat.style input layers (CombatInput) drive this API.

signal swing_started(dir: StringName, heavy: bool)
signal state_changed(from: State, to: State)

enum State { IDLE, WINDUP, ACTIVE, RECOVER, BLOCK, DODGE, SHOVE, HITSTUN, STAGGER, DEAD }

const HOLD_T := 0.22          # held longer than this: a heavy
const MAX_CHARGE := 1.1       # a heavy fires by itself after this long held
const COMBO_AT := 0.45        # fraction of the recover after which the next attack may start
const HITSTUN_T := 0.28
const DODGE_IFRAMES := 0.28
const BLOCK_STUN := 0.16

var style: RigStyle
var family := &"blade"
var state := State.IDLE
var clip := &""               # current clip in style.clips (&"" = none)
var clip_t := 0.0             # time in the clip's authored seconds
var dir := &"right"
var heavy := false
var charging := false
var hold := 0.0               # seconds the attack button has been held
var swing_id := 0             # +1 per swing: hit de-duplication key
var hitstop := 0.0            # freeze-frames after a hit lands (seconds left)
var state_t := 0.0            # real seconds in the current state
var block_stun := 0.0
var _queued: Array = []       # [dir, heavy] started during a combo window


func _init(s: RigStyle) -> void:
	style = s


func is_busy() -> bool:
	return state in [State.WINDUP, State.ACTIVE, State.RECOVER, State.SHOVE, State.HITSTUN, State.STAGGER, State.DODGE, State.DEAD]


func is_active() -> bool:
	return state == State.ACTIVE or (state == State.SHOVE and _in_active())


func is_attack() -> bool:
	return state in [State.WINDUP, State.ACTIVE, State.RECOVER]


func invulnerable() -> bool:
	return state == State.DODGE and state_t < DODGE_IFRAMES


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
		swing_id += 1
		heavy = false
		dir = &"shove"
		_enter(State.SHOVE)
		return true
	return false


func hitstun() -> void:
	if state == State.DEAD:
		return
	_end_clip()
	_enter(State.HITSTUN)


func stagger() -> void:
	if state == State.DEAD:
		return
	clip = &"stagger"
	clip_t = 0.0
	_enter(State.STAGGER)


func blocked_hit() -> void:
	block_stun = BLOCK_STUN


func die() -> void:
	clip = &"death"
	clip_t = 0.0
	_enter(State.DEAD)


func revive() -> void:
	_end_clip()
	_enter(State.IDLE)


## Time scale of the clip's current segment (heavies are slower to wind and to recover).
func _scale() -> float:
	if not heavy or not is_attack():
		return 1.0
	var c := style.clip(clip)
	if clip_t < float(c.windup):
		return style.t(&"heavy_windup", 1.8)
	if clip_t < float(c.active[1]):
		return style.t(&"heavy_active", 1.15)
	return style.t(&"heavy_recover", 1.35)


func tick(dt: float) -> void:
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
					var min_hold := w * style.t(&"heavy_windup", 1.8) if heavy else 0.0
					if clip_t >= w and state_t < min_hold:
						pass
					else:
						clip_t = minf(clip_t + adv, w)
						if clip_t >= w and state_t >= min_hold:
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
		State.SHOVE, State.DODGE, State.STAGGER:
			clip_t += dt
			if clip_t >= float(style.clip(clip).length):
				_end_clip()
				_enter(State.IDLE)
		State.HITSTUN:
			if state_t >= HITSTUN_T:
				_enter(State.IDLE)
		State.DEAD:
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
