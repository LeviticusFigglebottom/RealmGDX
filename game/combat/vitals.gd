class_name Vitals
extends RefCounted
## Health, stamina and poise of one actor in the Bubble (COMBAT §6, data/combat/vitals.json). Local
## (non-deterministic) state: it reaches the sim only through Deeds. Numbers come from vitals.json.
##
## Stamina: 100, regenerates 24/s after 0.6 s without spending (x stance regen). At 0 the actor is
## winded for 1.2 s: no attacks or dodges, and a block that is hit counts as a guard break.
## Poise: 30 + 0.4 x body mass (+ armour); regenerates 30/s after 1.5 s. At 0: stagger 0.6 s, poise reset
## to 50 %. One hit worth > 60 % of max poise: knockdown (1.4 s).

var max_hp := 100.0
var hp := 100.0
var max_stamina := 100.0
var stamina := 100.0
var max_poise := 58.0
var poise := 58.0
var regen_per_s := 24.0
var regen_delay := 0.6
var winded_time := 1.2
var poise_regen := 30.0
var poise_delay := 1.5
var stagger_time := 0.6
var knockdown_time := 1.4
var knockdown_frac := 0.6
var winded := 0.0             # seconds left winded
var limp := 0.0               # seconds left limping (legs hit >= 12): move x0.8
var daze := 0.0               # seconds left dazed (head: crush or any heavy)
var _since_spend := 99.0
var _since_poise := 99.0


func _init(body_mass_kg := 70.0, armour_poise := 0.0) -> void:
	var v := CombatData.vitals()
	max_hp = float((v.get("health", {}) as Dictionary).get("base", 100.0))
	var st: Dictionary = v.get("stamina", {})
	max_stamina = float(st.get("base", 100.0))
	regen_per_s = float(st.get("regen_per_s", 24.0))
	regen_delay = float(st.get("regen_delay", 0.6))
	winded_time = float((st.get("winded", {}) as Dictionary).get("time", 1.2))
	var po: Dictionary = v.get("poise", {})
	poise_regen = float(po.get("regen_per_s", 30.0))
	poise_delay = float(po.get("regen_delay", 1.5))
	stagger_time = float((po.get("stagger", {}) as Dictionary).get("time", 0.6))
	knockdown_time = float((po.get("knockdown", {}) as Dictionary).get("time", 1.4))
	max_poise = 30.0 + 0.4 * body_mass_kg + armour_poise
	reset()


func reset() -> void:
	hp = max_hp
	stamina = max_stamina
	poise = max_poise
	winded = 0.0
	limp = 0.0
	daze = 0.0


func is_winded() -> bool:
	return winded > 0.0


## The stamina gate (COMBAT_CONTROLS_AUDIT_SPEC 4.4 item 2, profiles.json shared.stamina_gate_share): an
## attack, dodge or blocked hit may start only with at least `share` of its cost in hand. Used by actors
## whose FSM runs a profiles.json table; the old rule (anything above 0) stays for everyone else.
func can_start(cost: float, share := 0.5) -> bool:
	return winded <= 0.0 and stamina >= cost * clampf(share, 0.0, 1.0) and stamina > 0.0


## Spends stamina. Returns false (and spends nothing) while winded. Hitting 0 winds the actor.
func spend(cost: float) -> bool:
	if winded > 0.0:
		return false
	stamina = maxf(0.0, stamina - cost)
	_since_spend = 0.0
	if stamina <= 0.0:
		winded = winded_time
	return true


func tick(dt: float, regen_mult := 1.0) -> void:
	var zzt := Time.get_ticks_usec()
	_since_spend += dt
	zzt = LoadTrace.zz(zzt, "vitals.gd tick:82")
	_since_poise += dt
	zzt = LoadTrace.zz(zzt, "vitals.gd tick:83")
	winded = maxf(0.0, winded - dt)
	zzt = LoadTrace.zz(zzt, "vitals.gd tick:84")
	limp = maxf(0.0, limp - dt)
	zzt = LoadTrace.zz(zzt, "vitals.gd tick:85")
	daze = maxf(0.0, daze - dt)
	zzt = LoadTrace.zz(zzt, "vitals.gd tick:86")
	if _since_spend >= regen_delay and winded <= 0.0:
		stamina = minf(max_stamina, stamina + regen_per_s * regen_mult * dt)
	zzt = LoadTrace.zz(zzt, "vitals.gd tick:88")
	if _since_poise >= poise_delay:
		poise = minf(max_poise, poise + poise_regen * dt)


## Applies poise damage. Returns &"" (absorbed), &"stagger" (poise broke) or &"knockdown".
## `hyper` multiplies the poise the hit is taken against (heavy-family heavies in active frames).
func poise_hit(amount: float, hyper := 1.0) -> StringName:
	_since_poise = 0.0
	if amount > max_poise * knockdown_frac * hyper:
		poise = max_poise * 0.5
		return &"knockdown"
	poise -= amount / maxf(hyper, 0.01)
	if poise <= 0.0:
		poise = max_poise * 0.5
		return &"stagger"
	return &""


func snapshot() -> Dictionary:
	return {hp = hp, stamina = stamina, poise = poise, winded = winded, limp = limp, daze = daze}
