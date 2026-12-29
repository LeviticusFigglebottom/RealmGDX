class_name MagicSystem
extends RefCounted
## Casting on MatterSim (GAME_PLAN §4.7, MAGIC.md): a spell is Form x Substance compiled into the ops in
## data/magic/spells.json; the ops run on the MatterRegion under the caster's blame slot, and everything else
## (spread, soak, conduction, steam, a door burning away) is MatterSim's own rules. There is no combo code.
##
## Entry: a BUBBLE command `cast` (core/commands CommandOps) executed for an actor:
##     magic.execute(cmd)                      # cmd: GameCommand {actor_id, op = &"cast", args}
##     args: {spell: String, dir: Vector3 (aim, optional), target: int (actor, optional), point: Vector3 (optional),
##            origin: Vector3 (hand, optional)}
## Players and NPC brains use the same path (MULTIPLAYER_READY rule 2). Call `tick(dt)` once per matter tick.
##
## Lifecycle: validate (spell known, school enabled, rank, Will) -> windup (form.windup_s; longer when the
## per-second Bubble budget is spent, never a silent failure) -> release (touch: contact now; bolt: projectile
## at form.speed_mps, ray-marched through cells and bodies) -> impact: acquire a BlameTable slot
## (actor, spell.act_tag), run the ops, apply the matching body ops to a body that was hit, emit the Direct
## deed (Assault for harmful classes) and the tells.

signal cast_started(actor_id: int, spell: String, windup_s: float)
signal cast_released(actor_id: int, spell: String, origin: Vector3, dir: Vector3)
signal cast_refused(actor_id: int, spell: String, reason: String)
signal bolt_moved(bolt_id: int, from: Vector3, to: Vector3, substance: String)
signal impact(actor_id: int, spell: String, point: Vector3, hit_actor: int, substance: String)
signal impulse_requested(actor_id: int, impulse: Vector3)
signal tell(kind: StringName, pos: Vector3, substance: String)
signal backlash(actor_id: int, substance: String)

const HAND_Y := 1.4
const TRAIL_M := 1.5             # trail ops (count > 1) are spread over the last metres before impact
const HARMFUL := ["harmful", "destructive", "feared", "forbidden"]
const SUPPORTED_OPS := ["paint", "add_heat", "discharge", "add_wetness", "impulse"]

var data: MagicData
var region: MatterRegion
var actors: MatterActors
var deeds: MatterDeeds
var knobs := {
	"magic.schools": ["heat", "cold", "charge", "water", "earth", "sanctity"],
	"magic.cost_scale": 1.0, "magic.backlash": 1.0, "magic.cell_cap": 20000,
	"magic.cells_per_second": 60000, "magic.burning_cells_cap": 6000, "magic.cast_variance": 1.0,
	"magic.will_regen": 1.0,
}
var legality: Callable           # (actor_id, spell row) -> bool forbidden here (IllegalCasting); default none
var locator: Callable            # (actor_id) -> {pos, dir}; default MatterActors position + facing +z
var ranks: Dictionary = {}       # actor_id -> rank 1..5 (default 5 until progression lands, M7/M9)
var will: Dictionary = {}        # actor_id -> {cur, max, last_cast}
var casts: Array[Dictionary] = []   # in windup
var bolts: Array[Dictionary] = []   # in flight
var log: Array[Dictionary] = []     # impacts (tests, debug)
## Degrade ladder (budgets.json degrade_ladder, rung 1: "radius x0.8 on new casts"): scales the radius of paint and
## heat ops at impact. The host sets it from its matter cost (ValleyMatterLadder); 1.0 = as written.
var radius_scale := 1.0
var _window := {t = 0.0, cells = 0, discharges = 0, ignitions = 0}
var _bolt_seq := 0
var _time := 0.0
var _rng := RandomNumberGenerator.new()   # stream magic.local (Bubble only; not in the contract)


func _init(p_data: MagicData, p_region: MatterRegion, p_actors: MatterActors, p_deeds: MatterDeeds) -> void:
	data = p_data
	region = p_region
	actors = p_actors
	deeds = p_deeds
	_rng.seed = 0x4D41474943


## Read knob values from a config Dictionary (schema keys); unknown keys are ignored.
func apply_knobs(cfg: Dictionary) -> void:
	for k: String in knobs:
		if cfg.has(k):
			knobs[k] = cfg[k]


func will_of(actor_id: int) -> Dictionary:
	if not will.has(actor_id):
		will[actor_id] = {cur = 74.0, max = 74.0, last_cast = -1e9}
	return will[actor_id]


## BUBBLE executor for `cast` commands (the actor's executor forwards it here).
func execute(cmd: GameCommand) -> String:
	if cmd.op != &"cast":
		return "not a cast"
	return cast(cmd.actor_id, cmd.args)


func cast(actor_id: int, args: Dictionary) -> String:
	var id := String(args.get("spell", ""))
	var s := data.spell(id)
	var why := _validate(actor_id, s)
	if why != "":
		cast_refused.emit(actor_id, id, why)
		return why
	var f := data.form(s.form)
	var windup := float(f.get("windup_s", 0.4))
	# Will: spend now; overcast into debt up to 50 %, backlash chance on the overspend. A host that charges Will itself
	# (ValleySpellCaster: every cast costs Will, on a matter site or not) passes the overspend as args.will_over.
	var w := will_of(actor_id)
	var cost := float(s.will_cost) * float(knobs["magic.cost_scale"])
	var over := maxf(0.0, cost - float(w.cur))
	if args.has("will_over"):
		over = float(args.will_over)
	else:
		if float(w.cur) - cost < -0.5 * float(w.max):
			cast_refused.emit(actor_id, id, "not enough will")
			return "not enough will"
		w.cur = float(w.cur) - cost
		w.last_cast = _time
	var c := {actor = actor_id, spell = id, row = s, form = f, t = windup, args = args,
		backlash = over > 0.0 and _rng.randf() < over / float(w.max) * 2.0 * float(knobs["magic.backlash"])}
	# per-second Bubble budget: over budget -> the windup stretches (visible), never a silent fail
	var cells := _cells_of(s)
	if _window.cells + cells > int(knobs["magic.cells_per_second"]):
		c.t += 1.0 - _window.t
	casts.append(c)
	cast_started.emit(actor_id, id, c.t)
	if legality.is_valid() and bool(legality.call(actor_id, s)):
		deeds.emit(MatterDeeds.Kind.ILLEGAL_CASTING, StringName(s.act_tag), actor_id, [], _origin(actor_id, args), 1.0,
			[], "Direct", float(f.get("witness_radius_m", 25.0)))
	return ""


func _validate(actor_id: int, s: Dictionary) -> String:
	if s.is_empty():
		return "unknown spell"
	if not (knobs["magic.schools"] as Array).has(s.substance):
		return "school disabled"
	if int(s.rank) > int(ranks.get(actor_id, 5)):
		return "rank too low"
	for op: Dictionary in s.ops:
		if not SUPPORTED_OPS.has(op.op):
			return "op %s not available yet (%s)" % [op.op, s.rollout]
	var cap := mini(int(knobs["magic.cell_cap"]), data.rank_cap(int(ranks.get(actor_id, 5))))
	if _cells_of(s) > cap:
		return "too many cells (%d > %d)" % [_cells_of(s), cap]
	var b := actors.body(actor_id)
	if not b.is_empty() and bool(b.dead):
		return "caster is down"
	return ""


func _cells_of(s: Dictionary) -> int:
	return int(s.get("cells_touched", 0))


func _origin(actor_id: int, args: Dictionary) -> Vector3:
	if args.has("origin"):
		return args.origin
	if locator.is_valid():
		return ((locator.call(actor_id) as Dictionary).pos as Vector3) + Vector3(0, HAND_Y, 0)
	return actors.position_of(actor_id) + Vector3(0, HAND_Y, 0)


func _aim(actor_id: int, args: Dictionary, origin: Vector3) -> Vector3:
	if args.has("target") and actors.bodies.has(int(args.target)):
		var t := actors.position_of(int(args.target)) + Vector3(0, 1.0, 0)
		return (t - origin).normalized()
	if args.has("point"):
		return ((args.point as Vector3) - origin).normalized()
	if args.has("dir"):
		return (args.dir as Vector3).normalized()
	if locator.is_valid():
		return (locator.call(actor_id) as Dictionary).get("dir", Vector3.FORWARD)
	return Vector3(0, 0, 1)


# ------------------------------------------------------------------ per tick

func tick(dt: float) -> void:
	_time += dt
	_window.t = float(_window.t) + dt
	if float(_window.t) >= 1.0:
		_window = {t = 0.0, cells = 0, discharges = 0, ignitions = 0}
	for id: int in will:
		var w: Dictionary = will[id]
		if _time - float(w.last_cast) >= 3.0 and float(w.cur) < float(w.max):
			w.cur = minf(float(w.max), float(w.cur) + float(w.max) * 0.015 * float(knobs["magic.will_regen"]) * dt)
	var still: Array[Dictionary] = []
	for c in casts:
		c.t = float(c.t) - dt
		if float(c.t) <= 0.0:
			_release(c)
		else:
			still.append(c)
	casts = still
	var flying: Array[Dictionary] = []
	for b in bolts:
		if not _fly(b, dt):
			flying.append(b)
	bolts = flying
	var spilt := _spilt
	_spilt = []
	for sp in spilt:
		_impact(sp, sp.point, Vector3.DOWN, 0, [])


## What is spilt or thrown by hand and not cast (a flask of burning oil): the same ops under the same caps and the same blame.
## `row` as a spell's: {ops, act_tag, substance, legality_class}. Done on the next tick, between two steps of the matter.
var _spilt: Array[Dictionary] = []
func spill(actor: int, what: String, row: Dictionary, point: Vector3) -> void:
	_spilt.append({actor = actor, spell = what, row = row, form = {}, point = point})


func _release(c: Dictionary) -> void:
	var origin := _origin(c.actor, c.args)
	var dir := _aim(c.actor, c.args, origin)
	var spread := 0.01 * float(knobs["magic.cast_variance"])
	dir = (dir + Vector3(_rng.randf_range(-spread, spread), _rng.randf_range(-spread, spread), _rng.randf_range(-spread, spread))).normalized()
	cast_released.emit(c.actor, c.spell, origin, dir)
	tell.emit(&"cast", origin, c.row.substance)
	if c.backlash:
		_backlash(c)
	var f: Dictionary = c.form
	if str(f.id) == "touch":
		var reach := float(f.get("range_m", 1.5))
		var hit := _trace(origin, origin + dir * reach, c.actor)
		_impact(c, hit.point if not hit.is_empty() else origin + dir * reach, dir, int(hit.get("actor", 0)), [origin])
	else:
		_bolt_seq += 1
		bolts.append({id = _bolt_seq, c = c, pos = origin, dir = dir, travelled = 0.0, speed = float(f.get("speed_mps", 24.0)),
			range = float(f.get("range_m", 30.0)), trail = [origin]})


## Moves a bolt one tick. Returns true when it has landed (or expired).
func _fly(b: Dictionary, dt: float) -> bool:
	var step := minf(float(b.speed) * dt, float(b.range) - float(b.travelled))
	var a: Vector3 = b.pos
	var to := a + (b.dir as Vector3) * step
	var hit := _trace(a, to, b.c.actor)
	bolt_moved.emit(b.id, a, hit.point if not hit.is_empty() else to, b.c.row.substance)
	(b.trail as Array).append(hit.point if not hit.is_empty() else to)
	if not hit.is_empty():
		_impact(b.c, hit.point, b.dir, int(hit.get("actor", 0)), b.trail)
		return true
	b.pos = to
	b.travelled = float(b.travelled) + step
	if float(b.travelled) >= float(b.range) - 1e-4:
		_impact(b.c, to, b.dir, 0, b.trail)   # spends itself at range (a fizzle at the end of its flight)
		return true
	return false


## First thing along a segment: a body (capsule) or a non-gas cell. {point, actor} or {}.
func _trace(a: Vector3, b: Vector3, caster: int) -> Dictionary:
	var best := {}
	var hits := actors.ray_hits(a, b, [caster])
	if not hits.is_empty():
		best = {point = hits[0].point, actor = int(hits[0].id), t = float(hits[0].t)}
	var len := a.distance_to(b)
	var n := int(ceil(len / region.voxel_m))
	for k in range(1, n + 1):
		var t := float(k) / float(n)
		if not best.is_empty() and t >= float(best.t):
			break
		var p := a.lerp(b, t)
		var cell := region.cell_of(p)
		if not region.inside_cell(cell):
			continue
		var m: int = region.sim.get_cell(cell)
		if m != 0 and region.phase_of[m] != MatterRegion.PHASE_GAS:
			var back := a.lerp(b, float(k - 1) / float(n))   # the last open point in front of the surface
			return {point = back, actor = 0, t = t, surface = cell}
	return best


func _impact(c: Dictionary, point: Vector3, dir: Vector3, hit_actor: int, trail: Array) -> void:
	var s: Dictionary = c.row
	var slot := region.begin_act(c.actor, StringName(s.act_tag))
	var cause := {actor = c.actor, act = StringName(s.act_tag), slot = slot}
	var cells := 0
	var heat_scale := 1.0
	var burning_est := 0.0
	for h: Dictionary in region.hot_spots(64):
		burning_est += float(h.w) / 0.6
	if burning_est > float(knobs["magic.burning_cells_cap"]) * 0.5:
		heat_scale = 0.7    # soft cap: the air is already thick with fire (guttering tell)
		tell.emit(&"gutter", point, s.substance)
	var hard_cap := burning_est > float(knobs["magic.burning_cells_cap"])
	for op: Dictionary in s.ops:
		var count := maxi(1, int(op.get("count", 1)))
		match str(op.op):
			"paint":
				var r := float(op.radius_cells) * radius_scale
				var mat := String(op.material)
				if hard_cap and _paints_fire(mat):
					tell.emit(&"fizzle", point, s.substance)   # hot motes would light what they land on: refused too
					continue
				for k in count:
					var at := point - dir * (r + 1.0) * region.voxel_m     # in the open, in front of the surface
					if count > 1:
						at = _trail_point(trail, point, float(k) / float(count - 1) if count > 1 else 0.0)
					cells += region.paint(slot, at, r, mat, bool(op.get("replace_solids", false)))
			"add_heat":
				if hard_cap:
					tell.emit(&"fizzle", point, s.substance)
					continue
				var r := float(op.radius_cells) * heat_scale * radius_scale
				for k in count:
					cells += region.add_heat(slot, point + dir * region.voxel_m, r, float(op.degrees))
				_window.ignitions = int(_window.ignitions) + 1
				if hit_actor != 0:
					actors.inject_heat(hit_actor, float(op.degrees), cause)
			"discharge":
				cells += region.discharge(slot, point, float(op.power), float(op.seconds))
				_window.discharges = int(_window.discharges) + 1
				if hit_actor != 0:
					actors.inject_charge(hit_actor, clampi(int(op.power), 1, 255), float(op.seconds), cause)
			"add_wetness":
				var rm := float(op.get("radius_m", 0.5))
				for id: int in actors.bodies:
					if id == hit_actor or actors.position_of(id).distance_to(point) <= rm + 0.4:
						actors.inject_soak(id, 0.6, _liquid_electric(s), cause)
			"impulse":
				if hit_actor != 0:
					impulse_requested.emit(hit_actor, dir * float(op.mps))
	if float(hit_actor) != 0 and str(s.substance) == "water":
		actors.inject_soak(hit_actor, 0.8, _liquid_electric(s), cause)
	_window.cells = int(_window.cells) + cells
	var rec := {actor = c.actor, spell = c.spell, point = point, hit = hit_actor, slot = slot, cells = cells, tick = region.tick}
	log.append(rec)
	impact.emit(c.actor, c.spell, point, hit_actor, s.substance)
	tell.emit(&"impact", point, s.substance)
	if hit_actor != 0 and HARMFUL.has(String(s.legality_class)):
		deeds.emit(MatterDeeds.Kind.ASSAULT, StringName(s.act_tag), c.actor, [hit_actor], point, 1.0, [], "Direct",
			float(c.form.get("witness_radius_m", 25.0)))


## True when painting `mat` sets things alight: it is born hotter than IGNITING_PAINT_C (ember motes, flame).
const IGNITING_PAINT_C := 200.0
func _paints_fire(mat: String) -> bool:
	if not region.ids.has(mat):
		return false
	var d: Variant = region.sim.call(&"get_material", int(region.ids[mat]))
	return d is Dictionary and float((d as Dictionary).get("spawn_temp", 0.0)) >= IGNITING_PAINT_C


func _liquid_electric(s: Dictionary) -> float:
	for op: Dictionary in s.ops:
		if str(op.op) == "paint" and region.ids.has(op.material):
			return region.electric_of[int(region.ids[op.material])]
	return 0.3


func _trail_point(trail: Array, end: Vector3, u: float) -> Vector3:
	# a point u in [0, 1] along the last TRAIL_M metres of the trail (0 = furthest back, 1 = impact)
	var back := end
	var need := TRAIL_M * (1.0 - u)
	for i in range(trail.size() - 1, -1, -1):
		var p: Vector3 = trail[i]
		var d := back.distance_to(p)
		if d >= need:
			return back.move_toward(p, need)
		need -= d
		back = p
	return back


## Overcast backlash: the substance lands on the caster (costs.json backlash). Same ops, the caster's body.
func _backlash(c: Dictionary) -> void:
	var s: Dictionary = c.row
	var cause := {actor = c.actor, act = StringName(String(s.act_tag) + ".backlash")}
	match String(s.substance):
		"heat": actors.inject_heat(c.actor, 300.0, cause)
		"charge": actors.inject_charge(c.actor, 80, 0.3, cause)
		"water": actors.inject_soak(c.actor, 1.0, 0.3, cause)
	backlash.emit(c.actor, s.substance)
	tell.emit(&"backlash", actors.position_of(c.actor), s.substance)
