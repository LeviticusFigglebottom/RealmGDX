class_name MatterActors
extends RefCounted
## Bodies in the matter layer (MAGIC.md §13 Q2: actors are not MatterSim cells). Each body reads the sim
## where it stands and gets the SAME physics the cells get, from the same numbers:
##   - soak:   liquid around the body soaks it (like a porous cell absorbing a liquid neighbour);
##   - heat:   soak pins heat at boiling until it boils off (the cell soak-boil rule); a dry body takes heat
##             damage and its clothes ignite at CLOTH_IGNITE when an oxidiser is around (the cell ignite rule);
##   - charge: a body's conductance = max(FLESH_ELECTRIC, soak x liquid.electric) (MatterSim::_conductance);
##             charge reaching it (cells it stands in, a direct strike, a touching conductive body) hurts by
##             level x conductance, and conductive bodies pass it on with the cell flood's loss
##             L' = L - int((1 - c) x 22) - 1 per hop.
## There is no "soaked + shocked" rule: a soaked body simply conducts better, exactly as a soaked cell does.
##
## Attribution: every status keeps who caused it (resolved from the cell's blame slot at the time, or the
## direct op's actor). Harm credits the cause as agent and the setter of any status that changed the result
## (the soak that made a body conductive) as instrument (MAGIC.md §7 "combos credit the setup").
##
## Positions: the owner of the body (rig/NPC/minds) calls set_position each tick, or registers a getter.

signal harmed(actor_id: int, amount: float, kind: StringName, agent: int, act: StringName, instruments: Array)
signal status_changed(actor_id: int, status: StringName, value: float)
signal arc(from: Vector3, to: Vector3)   # body-to-body conduction, for VFX

const FLESH_ELECTRIC := 0.08
const CLOTH_IGNITE := 250.0
const HEAT_SAFE := 60.0
const HEAT_DPS_PER_DEG := 1.0 / 25.0
const HEAT_DPS_MAX := 20.0
const BURN_DPS := 3.0
const BURN_SECONDS := 4.0
const SHOCK_DPS := 300.0            # x (level/255) x conductance
const SOAK_GAIN := 2.0              # per second at liquid fraction 1
const SOAK_DRY := 0.01              # per second, dry air
const SOAK_BOIL := 1.0 / 400.0      # soak lost per (deg over boiling x second)
const ARC_JUMP_M := 0.25            # MatterSim arc jump reach (2..4 cells)
const SAMPLE_R := 0.3               # half-size of each body sample cube, m
const SAMPLE_Y := [0.25, 0.85, 1.45]
const CAUSE_CACHE_S := 0.5

var region: MatterRegion = null
var bodies: Dictionary = {}         # actor_id -> body dict
var track_hp := true                # local hp (tests / until the vitals owner binds `damage_sink`)
var damage_sink: Callable           # (actor_id, amount, kind, attribution) -> void
var time := 0.0


func _init(p_region: MatterRegion = null) -> void:
	region = p_region


func register(actor_id: int, pos: Vector3, info: Dictionary = {}) -> void:
	bodies[actor_id] = {id = actor_id, pos = pos, getter = info.get("getter", Callable()), hp = float(info.get("hp", 100.0)),
		radius = float(info.get("radius", 0.3)), height = float(info.get("height", 1.75)), traits = info.get("traits", {}),
		soak = 0.0, soak_electric = 0.0, soak_by = {}, burning = 0.0, burn_by = {}, charge_in = 0, charge_by = {},
		next_charge = 0, next_charge_by = {}, next_charge_seconds = 0.0, hottest = 0.0, charge = 0, dead = false,
		damage_by = {}, by_kind = {}, last_cause = {}}


func unregister(actor_id: int) -> void:
	bodies.erase(actor_id)


func set_position(actor_id: int, pos: Vector3) -> void:
	if bodies.has(actor_id):
		bodies[actor_id].pos = pos


func position_of(actor_id: int) -> Vector3:
	var b: Dictionary = bodies.get(actor_id, {})
	if b.is_empty():
		return Vector3.INF
	if (b.getter as Callable).is_valid():
		b.pos = b.getter.call()
	return b.pos


func body(actor_id: int) -> Dictionary:
	return bodies.get(actor_id, {})


func conductance(b: Dictionary) -> float:
	return maxf(FLESH_ELECTRIC, float(b.soak) * float(b.soak_electric))


## Witnesses: living bodies within `radius_m` of a point, excluding `exclude`, at most `cap` (nearest first).
func witnesses(p: Vector3, radius_m: float, exclude: Array, cap := 8) -> Array:
	var near := []
	for id: int in bodies:
		if exclude.has(id) or bodies[id].dead:
			continue
		var d := position_of(id).distance_to(p)
		if d <= radius_m:
			near.append([d, id])
	near.sort()
	var out := []
	for e in near.slice(0, cap):
		out.append(e[1])
	return out


## Bodies whose capsule a segment passes through (for bolt impacts). Returns [{id, t, point}] sorted by t.
func ray_hits(a: Vector3, b: Vector3, exclude: Array = []) -> Array:
	var out := []
	var ab := b - a
	var len2 := ab.length_squared()
	for id: int in bodies:
		if exclude.has(id) or bodies[id].dead:
			continue
		var p := position_of(id)
		var bd: Dictionary = bodies[id]
		# capsule as a vertical segment p .. p + height, radius r
		for k in 5:
			var cy := p + Vector3(0, float(bd.height) * (0.1 + 0.2 * k), 0)
			var t := 0.0 if len2 == 0.0 else clampf((cy - a).dot(ab) / len2, 0.0, 1.0)
			var q := a + ab * t
			if q.distance_to(cy) <= float(bd.radius) + 0.1:
				out.append({id = id, t = t, point = q})
				break
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x.t) < float(y.t))
	return out


# ------------------------------------------------------------------ actor-level ops (MAGIC.md §1: impulse, status)

## Direct charge into a body (a bolt or touch that lands on it). `cause` = {actor, act}.
func inject_charge(actor_id: int, level: int, seconds: float, cause: Dictionary) -> void:
	var b: Dictionary = bodies.get(actor_id, {})
	if b.is_empty():
		return
	if level > int(b.next_charge):
		b.next_charge = clampi(level, 0, 255)
		b.next_charge_by = cause
	b.next_charge_seconds = maxf(float(b.next_charge_seconds), seconds)


## Direct heat into a body (degrees at the contact point).
func inject_heat(actor_id: int, degrees: float, cause: Dictionary) -> void:
	var b: Dictionary = bodies.get(actor_id, {})
	if b.is_empty():
		return
	b.hottest = maxf(float(b.hottest), degrees)
	_apply_heat(b, degrees, 1.0 / 30.0, cause)


## Soaks a body directly (water bolt / touch, a bucket over the head). `electric` of the liquid.
func inject_soak(actor_id: int, amount: float, electric: float, cause: Dictionary) -> void:
	var b: Dictionary = bodies.get(actor_id, {})
	if b.is_empty():
		return
	_soak(b, amount, electric, cause)


func _soak(b: Dictionary, amount: float, electric: float, cause: Dictionary) -> void:
	var was: float = b.soak
	b.soak = clampf(was + amount, 0.0, 1.0)
	b.soak_electric = maxf(float(b.soak_electric) if was > 0.02 else 0.0, electric)
	if not cause.is_empty() and int(cause.get("actor", 0)) != 0:
		b.soak_by = cause
	elif b.soak_by.is_empty():
		b.soak_by = cause
	if float(b.burning) > 0.0 and float(b.soak) > 0.2:
		b.burning = 0.0
		status_changed.emit(b.id, &"burning", 0.0)
	if absf(float(b.soak) - was) > 0.05:
		status_changed.emit(b.id, &"wet", b.soak)


# ------------------------------------------------------------------ the per-tick body physics

## Reads the sim at every body and applies soak, heat, burning and charge. Call once per matter tick.
func step(dt: float) -> void:
	time += dt
	if not is_instance_valid(region):
		return
	# 1. charge carried over from contacts / direct strikes last tick
	for id: int in bodies:
		var b: Dictionary = bodies[id]
		b.charge_in = b.next_charge
		b.charge_by = b.next_charge_by
		b.next_charge_seconds = maxf(0.0, float(b.next_charge_seconds) - dt)
		if float(b.next_charge_seconds) <= 0.0:
			b.next_charge = 0
			b.next_charge_by = {}
	# 2. read the matter where each body stands
	for id: int in bodies:
		var b: Dictionary = bodies[id]
		if b.dead:
			continue
		var p := position_of(id)
		if not region.inside_world(p):
			continue
		var hottest := -1e9
		var ch := 0
		var liquid := 0.0
		var liquid_mat := -1
		var hot_y := 0.85
		var ch_y := 0.85
		for y: float in SAMPLE_Y:
			var s: Dictionary = region.sample_world(p + Vector3(0, y, 0), SAMPLE_R)
			if float(s.hottest) > hottest:
				hottest = float(s.hottest)
				hot_y = y
			if int(s.charge) > ch:
				ch = int(s.charge)
				ch_y = y
			if float(s.liquid) > liquid:
				liquid = float(s.liquid)
				liquid_mat = int(s.liquid_material)
		b.hottest = hottest
		b.charge = ch
		# soak
		if liquid > 0.0 and liquid_mat >= 0:
			var cause: Dictionary = b.soak_by
			if float(b.soak) < 0.05 or cause.is_empty():
				var sc := region.scan(p + Vector3(0, 0.6, 0), 0.9, "liquid", 2)
				cause = _cause(int(sc.get("slot", 0)))
			_soak(b, liquid * SOAK_GAIN * dt, region.electric_of[liquid_mat], cause)
		elif float(b.soak) > 0.0:
			b.soak = maxf(0.0, float(b.soak) - SOAK_DRY * dt)
		# heat
		if hottest > HEAT_SAFE:
			var hc := _cause_at(b, p + Vector3(0, hot_y, 0), "temperature")
			_apply_heat(b, hottest, dt, hc)
		if float(b.burning) > 0.0:
			b.burning = maxf(0.0, float(b.burning) - dt)
			_harm(b, BURN_DPS * dt, &"burn", b.burn_by, [])
			if float(b.burning) == 0.0:
				status_changed.emit(id, &"burning", 0.0)
		# charge from the cells it stands in
		if ch > int(b.charge_in):
			b.charge_in = ch
			b.charge_by = _cause_at(b, p + Vector3(0, ch_y, 0), "charge")
	# 3. conduction (the cell flood rule): a body passes charge to what it touches with c >= 0.05, losing
	#    int((1 - c) x 22) + 1; across a small air gap only to c >= 0.3 at L >= 141 (the sim's arc jump, -30/cell)
	for id: int in bodies:
		var b: Dictionary = bodies[id]
		if b.dead or int(b.charge_in) <= 0:
			continue
		var k := conductance(b)
		var L := int(b.charge_in)
		_harm(b, float(L) / 255.0 * k * SHOCK_DPS * dt, &"shock", b.charge_by, _instruments(b, k))
		if k < 0.05:
			continue
		var p := position_of(id)
		for oid: int in bodies:
			if oid == id or bodies[oid].dead:
				continue
			var o: Dictionary = bodies[oid]
			var ko := conductance(o)
			var gap := Vector2(position_of(oid).x - p.x, position_of(oid).z - p.z).length() - float(b.radius) - float(o.radius)
			var nl := -1
			if gap <= 0.0 and ko >= 0.05:
				nl = L - int((1.0 - ko) * 22.0) - 1
			elif gap <= ARC_JUMP_M and ko >= 0.3 and L >= 141:
				nl = L - 30 * maxi(2, int(ceil(gap / region.voxel_m)))
			if nl > int(o.next_charge):
				o.next_charge = nl
				o.next_charge_by = b.charge_by
				o.next_charge_seconds = maxf(float(o.next_charge_seconds), dt * 1.5)
				arc.emit(p + Vector3(0, 1.0, 0), position_of(oid) + Vector3(0, 1.0, 0))
		# into the ground it stands on, if that conducts (a soaked floor, a puddle, iron)
		var kg := _ground_conductance(p)
		if kg >= 0.05 and not bool(b.get("grounded_this", false)):
			var gl := L - int((1.0 - kg) * 22.0) - 1
			if gl > 0:
				region.discharge(int(b.charge_by.get("slot", 0)), p + Vector3(0, -0.5 * region.voxel_m, 0), gl, dt * 1.5)
				b.grounded_this = true
	for id: int in bodies:
		bodies[id].grounded_this = false


## Conductance of the cells under a body's feet (MatterSim::_conductance via probe).
func _ground_conductance(p: Vector3) -> float:
	var c := region.cell_of(p)
	var best := 0.0
	for dy in [0, -1, -2]:
		var q := c + Vector3i(0, dy, 0)
		if region.inside_cell(q):
			best = maxf(best, float((region.sim.probe(q) as Dictionary).get("conducts", 0.0)))
	return best


func _apply_heat(b: Dictionary, deg: float, dt: float, cause: Dictionary) -> void:
	if deg <= HEAT_SAFE:
		return
	if float(b.soak) > 0.02:
		# soak pins the body at boiling until it boils off (cell rule: soak boil)
		var was: float = b.soak
		b.soak = maxf(0.0, was - maxf(deg - 100.0, 0.0) * SOAK_BOIL * dt - 0.02 * dt)
		if float(was) > 0.05 and float(b.soak) <= 0.05:
			status_changed.emit(b.id, &"wet", b.soak)
		return
	_harm(b, minf((deg - HEAT_SAFE) * HEAT_DPS_PER_DEG, HEAT_DPS_MAX) * dt, &"heat", cause, [])
	if deg >= CLOTH_IGNITE and float(b.burning) <= 0.0:
		b.burning = BURN_SECONDS
		b.burn_by = cause
		status_changed.emit(b.id, &"burning", BURN_SECONDS)


func _instruments(b: Dictionary, k: float) -> Array:
	# the soak raised this body's conductance above flesh: whoever soaked it is an instrument
	if k > FLESH_ELECTRIC and not bool(b.soak_by.is_empty()):
		return [int(b.soak_by.get("actor", 0))]
	return []


func _cause(slot: int) -> Dictionary:
	var r := region.blame.resolve(slot)
	return {actor = int(r.actor), act = r.act, slot = slot}


## Who caused the heat/charge in a body's sample cube: a full-resolution scan of that cube (the blamed cell
## may be a single struck cell), cached per body and field for CAUSE_CACHE_S.
func _cause_at(b: Dictionary, centre: Vector3, field: String) -> Dictionary:
	var cache: Dictionary = b.get("cause_cache", {})
	var hit: Dictionary = cache.get(field, {})
	if not hit.is_empty() and time - float(hit.t) < CAUSE_CACHE_S and int(hit.cause.get("actor", 0)) != 0:
		return hit.cause
	var sc := region.scan(centre, SAMPLE_R + region.voxel_m, field, 1)
	var c := _cause(int(sc.get("slot", 0)))
	cache[field] = {t = time, cause = c}
	b.cause_cache = cache
	return c


func _harm(b: Dictionary, amount: float, kind: StringName, cause: Dictionary, instruments: Array) -> void:
	if amount <= 0.0 or b.dead:
		return
	var agent := int(cause.get("actor", 0))
	var act: StringName = cause.get("act", &"environment")
	var share: Dictionary = b.damage_by
	share[agent] = float(share.get(agent, 0.0)) + amount
	b.by_kind[kind] = float(b.by_kind.get(kind, 0.0)) + amount
	b.last_cause = {agent = agent, act = act, kind = kind, instruments = instruments, time = time}
	if damage_sink.is_valid():
		var taken: Variant = damage_sink.call(b.id, amount, kind, b.last_cause)
		if taken is bool and not taken:       # the vitals' owner took no harm: nobody is told of any
			return
	if track_hp:
		b.hp = float(b.hp) - amount
		if float(b.hp) <= 0.0:
			b.dead = true
	harmed.emit(b.id, amount, kind, agent, act, instruments)


## DamageShare attribution for a body (SIM_CONTRACT §10.2): last cause is the agent, anyone with >= 30 % of
## the damage, plus the last cause's instruments, are instruments.
func attribution_for(actor_id: int) -> Dictionary:
	var b: Dictionary = bodies.get(actor_id, {})
	if b.is_empty() or b.last_cause.is_empty():
		return {}
	var total := 0.0
	for a in b.damage_by:
		total += float(b.damage_by[a])
	var ins: Array = (b.last_cause.instruments as Array).duplicate()
	for a: int in b.damage_by:
		if a != 0 and a != int(b.last_cause.agent) and float(b.damage_by[a]) >= 0.3 * total and not ins.has(a):
			ins.append(a)
	return {agent = int(b.last_cause.agent), act = b.last_cause.act, kind = b.last_cause.kind, instruments = ins}
