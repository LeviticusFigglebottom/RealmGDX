class_name FireResponse
extends RefCounted
## Visible remediation (owner decision 8; SIM_CONTRACT §12 "inside the Bubble NPCs perform the same roles
## physically"). Two layers:
##   1. The API the minds agent calls for any NPC (or a player's bucket): throw_water, wet_area, fires(),
##      nearest_fire, add_water_source. Every action is an attributed MatterSim op (blame slot per throw),
##      so putting a fire out is an Extinguish deed for whoever did it.
##   2. A minimal default brain (`default_brain = true`): residents who see a fire raise the alarm; the Bold
##      (trait bold >= 50, or role fire_warden) fetch water from the nearest source and throw it; the rest flee.
##      A water source has a stand point (open floor beside the butt or well): fetchers walk there and fill
##      within FETCH_REACH_M of it; a throw needs the fire within THROW_RANGE_M across and THROW_RISE_M up/down.
##      It writes `intents[actor_id]` = {kind: alarm|fetch|throw|flee|idle, target: Vector3} and, with
##      `drive_bodies` (headless tests only), moves the bodies itself. The minds agent replaces the brain and
##      keeps the API.
## Knobs: sim.fire_response (none|basic|organised), sim.fire_response_delay_s.
##   none       nobody fights fires: everyone who sees one flees (no alarm).
##   basic      residents within BASIC_RADIUS_M of the fire fight it (Bold) or flee; no alarm is raised.
##   organised  the alarm is raised (alarm_raised) and every resident who sees the fire responds.

signal alarm_raised(actor_id: int, fire: Dictionary)
signal water_thrown(actor_id: int, at: Vector3, cells: int)
signal extinguished(fire: Dictionary, credit: Dictionary)

const BUCKET_CELLS_R := 2.2       # ~10 litres at 1/16 m cells
const THROW_RANGE_M := 2.5
const SEE_RADIUS_M := 22.0
const FETCH_S := 1.5              # time at the well filling a bucket
const THROW_S := 0.8              # time between throws while carrying
const WALK_MPS := 3.0
const FETCH_REACH_M := 0.6        # filling a bucket: this close to the source's stand point
const THROW_RISE_M := 2.2         # the fire may be this far above / below the thrower's feet
const UNDER_S := 1.0              # so long he stands under a fire he cannot reach before he throws at what he can
const BASIC_RADIUS_M := 10.0      # sim.fire_response basic: only residents this near respond

var region: MatterRegion
var watch: MatterWatch
var actors: MatterActors
var deeds: MatterDeeds
var mode := &"organised"          # sim.fire_response
var response_delay_s := 20.0      # sim.fire_response_delay_s (schema default 20): seconds from first sight to action
var knob_settlement_firebreak_density := 1.0  # settlement.firebreak_density [0.0, 2.0]
var default_brain := true
var drive_bodies := false
var water_sources: Array[Vector3] = []
var water_stands: Array[Vector3] = []   # where a fetcher stands to fill (same index as water_sources)
var responders: Dictionary = {}   # actor_id -> {bold, role, state, t, carrying, fire}
var intents: Dictionary = {}      # actor_id -> {kind, target}
var throw_log: Array[Dictionary] = []   # {actor, pos, tick, cells}: Extinguish credit by place, not fire id
var throws := 0
## Cloud WE: where sparks are landing on this building's own roof, not alight yet (ValleyFireWind sets it, INF when
## none are): with no fire to fight, the Bold wet it down (wet_area). `wettings` counts what was thrown there.
var ward := Vector3.INF
var wettings := 0
var _t := 0.0


func _init(p_region: MatterRegion, p_watch: MatterWatch, p_actors: MatterActors, p_deeds: MatterDeeds) -> void:
	region = p_region
	watch = p_watch
	actors = p_actors
	deeds = p_deeds
	watch.fire_out.connect(_on_fire_out)


## Tolerant runtime config ingestion for FireResponse (`settlement.firebreak_density` in [0.0, 2.0]).
## At default `1.0`, every fetch/throw cadence, throw volume, and firebreak radius is 100% bit-identical.
func apply_knobs(overrides: Dictionary) -> Dictionary:
	if not overrides.is_empty() and overrides.has("settlement.firebreak_density"):
		var raw: Variant = overrides["settlement.firebreak_density"]
		if (raw is float or raw is int) and not (raw is bool) and is_finite(float(raw)):
			knob_settlement_firebreak_density = clampf(float(raw), 0.0, 2.0)
	return {
		"ok": true,
		"settlement.firebreak_density": knob_settlement_firebreak_density,
	}


## Effective bucket-fill time at water sources: scarce wells (0.0) take 2x longer; dense firebreaks/wells (2.0) halve fill time.
func effective_fetch_s() -> float:
	if is_equal_approx(knob_settlement_firebreak_density, 1.0):
		return FETCH_S
	var mult := (2.0 - knob_settlement_firebreak_density) if knob_settlement_firebreak_density < 1.0 \
		else (1.0 - (knob_settlement_firebreak_density - 1.0) * 0.5)
	return FETCH_S * clampf(mult, 0.5, 2.0)


## Effective throw cadence while carrying water (`1.0` = canonical `THROW_S`).
func effective_throw_s() -> float:
	if is_equal_approx(knob_settlement_firebreak_density, 1.0):
		return THROW_S
	var mult := (1.5 - 0.5 * knob_settlement_firebreak_density) if knob_settlement_firebreak_density < 1.0 \
		else (1.0 - (knob_settlement_firebreak_density - 1.0) * 0.45)
	return THROW_S * clampf(mult, 0.55, 1.5)


## Effective firebreak containment & dousing factor (`0.5` at 0.0, `1.0` at 1.0, `1.5` at 2.0).
func firebreak_containment_factor() -> float:
	if is_equal_approx(knob_settlement_firebreak_density, 1.0):
		return 1.0
	return clampf(0.5 + 0.5 * knob_settlement_firebreak_density, 0.5, 1.5)


## Number of wells/cisterns and stone firebreak strips provisioned per `block_count` settlement blocks.
func effective_water_source_quota(block_count: int = 4) -> int:
	var blocks := maxi(0, block_count)
	if blocks == 0 or knob_settlement_firebreak_density <= 0.0:
		return 0
	return maxi(1, int(round(float(blocks) * knob_settlement_firebreak_density)))


func firebreak_profile(block_count: int = 4) -> Dictionary:
	return {
		"density": knob_settlement_firebreak_density,
		"fetch_s": effective_fetch_s(),
		"throw_s": effective_throw_s(),
		"containment_factor": firebreak_containment_factor(),
		"water_source_quota": effective_water_source_quota(block_count),
	}


## A water source at `p`; `stand` is the open floor a fetcher walks to (default: the source itself).
func add_water_source(p: Vector3, stand := Vector3.INF) -> void:
	water_sources.append(p)
	water_stands.append(p if stand == Vector3.INF else stand)


## Registers a resident who may respond. info: {bold: 0..100, role: StringName}
func add_responder(actor_id: int, info: Dictionary = {}) -> void:
	responders[actor_id] = {bold = int(info.get("bold", 50)), role = StringName(info.get("role", &"")),
		state = &"idle", t = 0.0, carrying = false, fire = -1, seen_t = -1.0}


func fires() -> Array:
	return watch.fires.values()


func nearest_fire(p: Vector3, radius_m := 1e9) -> Dictionary:
	return watch.nearest_fire(p, radius_m)


## Nearest fire within vertical throw reach (THROW_RISE_M), falling back to nearest_fire when none is at this level
## (e.g. while still on the floor below a balcony fire, before climbing the stair). Prevents responders on the
## balcony from stalling under an unreachable ceiling/rafter fire while a reachable fire burns nearby.
func _throw_target(p: Vector3, radius_m := SEE_RADIUS_M) -> Dictionary:
	var best := {}
	var bd := radius_m
	for id: int in watch.fires:
		var cand: Dictionary = watch.fires[id]
		if absf((cand.pos as Vector3).y - p.y) > THROW_RISE_M:
			continue
		var d := (cand.pos as Vector3).distance_to(p)
		if d <= bd:
			bd = d
			best = cand
	if not best.is_empty():
		return best
	return watch.nearest_fire(p, radius_m)


## Throws a bucket of water at a world point (a person's act: attributed, an Extinguish when it helps).
func throw_water(actor_id: int, at: Vector3, litres := 10.0) -> int:
	var eff_litres := litres if is_equal_approx(knob_settlement_firebreak_density, 1.0) \
		else litres * firebreak_containment_factor()
	var r := BUCKET_CELLS_R * pow(maxf(eff_litres, 1.0) / 10.0, 1.0 / 3.0)
	var slot := region.begin_act(actor_id, &"fire.bucket")
	var cells := region.paint(slot, at + Vector3(0, r * region.voxel_m, 0), r, "water")
	var f := watch.nearest_fire(at, 4.0)
	if not f.is_empty():
		f.fought_by[actor_id] = true
	throw_log.append({actor = actor_id, pos = at, tick = region.tick, cells = cells})
	throws += 1
	water_thrown.emit(actor_id, at, cells)
	return cells


## Wets an area ahead of a fire (roofs, the next house): a thin water layer, attributed (firebreak by wetting).
func wet_area(actor_id: int, center: Vector3, radius_m := 1.0) -> int:
	var slot := region.begin_act(actor_id, &"fire.wetting")
	wettings += 1
	var n := 0
	var eff_radius_m := radius_m if is_equal_approx(knob_settlement_firebreak_density, 1.0) \
		else radius_m * firebreak_containment_factor()
	var r := eff_radius_m / region.voxel_m
	for k in 5:
		var a := TAU * k / 5.0
		n += region.paint(slot, center + Vector3(cos(a), 0.15, sin(a)) * eff_radius_m * 0.6, maxf(r * 0.35, 1.5), "water")
	return n


## The stand point of the nearest water source.
func _nearest_water(p: Vector3) -> Vector3:
	var best := p
	var bd := INF
	for i in water_stands.size():
		var d := water_stands[i].distance_to(p)
		if d < bd:
			bd = d
			best = water_stands[i]
	return best


func step(dt: float) -> void:
	_t += dt
	if not default_brain:
		return
	for id: int in responders:
		var r: Dictionary = responders[id]
		var b := actors.body(id)
		if b.is_empty() or b.dead:
			continue
		var p := actors.position_of(id)
		var f := watch.nearest_fire(p, SEE_RADIUS_M)
		r.t = float(r.t) + dt
		match StringName(str(r.state)):
			&"idle":
				r.erase("looks")
				if not f.is_empty():
					if float(r.seen_t) < 0.0:
						r.seen_t = _t
					if _t - float(r.seen_t) < response_delay_s:
						r["looks"] = f.pos                 # he stands and looks: his day's walk took him out of sight of it before he could act
						continue
					if mode == &"basic" and p.distance_to(f.pos) > BASIC_RADIUS_M:
						continue
					watch.detect_fire(f.id, id)
					if mode == &"organised":
						alarm_raised.emit(id, f)
					r.fire = f.id
					var fights: bool = str(mode) != "none" and (float(r.bold) >= 50 or str(r.role) == "fire_warden") and not water_sources.is_empty()
					r.state = &"fetch" if fights else &"flee"
					r.t = 0.0
				elif ward != Vector3.INF and _would_ward(r, p):
					if float(r.seen_t) < 0.0:
						r.seen_t = _t
					if _t - float(r.seen_t) >= response_delay_s:
						r.state = &"fetch"
						r.t = 0.0
			&"fetch":
				var w := _nearest_water(p)
				_intent(id, &"fetch", w)
				if _move(id, p, w, dt, FETCH_REACH_M):
					if float(r.t) >= effective_fetch_s():
						r.carrying = true
						r.state = &"throw"
						r.t = 0.0
				else:
					r.t = 0.0
			&"throw":
				var tf := _throw_target(p, SEE_RADIUS_M)
				if tf.is_empty() and ward != Vector3.INF:
					_intent(id, &"throw", ward)
					var away_m := Vector2(ward.x - p.x, ward.z - p.z)
					if away_m.length() > THROW_RANGE_M:
						_move(id, p, Vector3(ward.x, p.y, ward.z), dt)
					elif r.carrying and float(r.t) >= effective_throw_s():
						wet_area(id, ward)
						r.carrying = false
						r.state = &"fetch"
						r.t = 0.0
					continue
				if tf.is_empty():
					r.state = &"idle"
					r.seen_t = -1.0
					_intent(id, &"idle", p)
					continue
				var tgt: Vector3 = tf.pos
				_intent(id, &"throw", tgt)
				var stand := tgt + (p - tgt).normalized() * (THROW_RANGE_M * 0.8)
				stand.y = p.y
				var near := p.distance_to(Vector3(tgt.x, p.y, tgt.z)) <= THROW_RANGE_M
				r["under"] = float(r.get("under", 0.0)) + dt if near and tgt.y - p.y > THROW_RISE_M else 0.0
				if r.carrying and float(r.under) >= UNDER_S:      # a roof over his reach: the wall under it gets the water, and he goes for more
					throw_water(id, Vector3(tgt.x, p.y + THROW_RISE_M, tgt.z))
					r.carrying = false
					r["under"] = 0.0
					r.state = &"fetch" if water_sources.size() > 0 else &"idle"
					r.t = 0.0
				elif not near or absf(tgt.y - p.y) > THROW_RISE_M:
					_move(id, p, stand, dt)
				elif r.carrying and float(r.t) >= effective_throw_s():
					throw_water(id, tgt)
					r.carrying = false
					r.state = &"fetch" if water_sources.size() > 0 else &"idle"
					r.t = 0.0
			&"flee":
				var away: Vector3 = p + (p - ((f.pos as Vector3) if not f.is_empty() else p)).normalized() * 6.0
				_intent(id, &"flee", away)
				_move(id, p, away, dt)
				if f.is_empty() or p.distance_to(f.pos) > SEE_RADIUS_M * 0.8:
					r.state = &"idle"


func _would_ward(r: Dictionary, p: Vector3) -> bool:
	return mode != &"none" and (float(r.bold) >= 50 or str(r.role) == "fire_warden") and not water_sources.is_empty() \
		and Vector2(ward.x - p.x, ward.z - p.z).length() <= SEE_RADIUS_M


func _intent(id: int, kind: StringName, target: Vector3) -> void:
	intents[id] = {kind = kind, target = target}


## Moves a body toward `to` when drive_bodies is on (headless default). Returns true when within `arrive_m`.
func _move(id: int, p: Vector3, to: Vector3, dt: float, arrive_m := 0.4) -> bool:
	var flat := Vector3(to.x - p.x, 0.0, to.z - p.z)
	if flat.length() < arrive_m:
		return true
	if drive_bodies:
		actors.set_position(id, p + flat.normalized() * minf(WALK_MPS * dt, flat.length()))
	return false


func _on_fire_out(f: Dictionary) -> void:
	# everyone who threw water within reach of this fire while it burned shares the Extinguish
	var c := {}
	for t: Dictionary in throw_log:
		if int(t.tick) >= int(f.started) and (t.pos as Vector3).distance_to(f.pos) <= MatterWatch.FIRE_MERGE_M + 2.0:
			c[t.actor] = int(c.get(t.actor, 0)) + int(t.cells)
	if c.is_empty():
		return
	var ranked := []
	for a: int in c:
		ranked.append([c[a], a])
	ranked.sort()
	ranked.reverse()
	var ins := []
	for e in ranked.slice(1):
		ins.append(e[1])
	deeds.emit(MatterDeeds.Kind.EXTINGUISH, &"fire.bucket", ranked[0][1], [], f.pos, float(f.get("w", 1.0)), ins,
		"Blame", 30.0)
	extinguished.emit(f, c)
