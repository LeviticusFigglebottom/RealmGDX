class_name CrimeWitness
extends RefCounted
## Bubble-side witness resolution for Deeds (SIM_CONTRACT §10.1 `witnesses[8]`, knob `player.crime_witnesses`,
## stream `crime.witness` = PPL_Witness). Positions are [local] Bubble state, so this runs on the host's Bubble and
## its result is frozen into the journaled Deed; the sim never re-derives it.
##
## observers: [{id, pos: Vector3 (eye), facing: Vector3 (unit, y ignored), awake: bool, sight (optional)}]
## `sight` (0..1, default 1.0: nothing changes): the share of their sight the weather and the dark leave them now
## (WeatherActs.sight, put on the rows by whoever draws the people). It shortens how far they see, never how they hear.
## los: Callable(from: Vector3, to: Vector3) -> bool (true = clear). In game: a physics or VoxelWorld ray; in tests:
## `los_boxes([...AABB])`. Default: always clear.
##
## Modes: lenient (≤10 m, 60° half-cone, awake, clear line), realistic (≤18 m in a 100° half-cone or ≤4 m by
## hearing, awake, clear line, a notice roll falling with distance), omniscient (everyone at the place).

const R := preload("res://people/people_rng.gd")

const HEAR_RANGE := 4.0


static func witnesses(store: Object, agent: int, victim: int, act_pos: Vector3, observers: Array,
		los: Callable = Callable(), mode: String = "") -> Array:
	if mode == "":
		mode = String(store.knob("player.crime_witnesses", "realistic"))
	var out: Array = []
	var obs := observers.duplicate()
	obs.sort_custom(func(a, b): return int(a.id) < int(b.id))
	for o: Dictionary in obs:
		var id := int(o.id)
		if id == agent or id == victim:
			continue
		if mode == "omniscient":
			out.append(id)
			continue
		if not bool(o.get("awake", true)):
			continue
		var pos: Vector3 = o.pos
		var to := act_pos - pos
		var dist := to.length()
		var max_d := (10.0 if mode == "lenient" else 18.0) * float(o.get("sight", 1.0))
		if dist > max_d and (mode != "realistic" or dist > HEAR_RANGE):
			continue
		var facing: Vector3 = o.get("facing", Vector3.FORWARD)
		var flat := Vector3(to.x, 0.0, to.z).normalized() if dist > 0.01 else facing
		var cosang := Vector3(facing.x, 0.0, facing.z).normalized().dot(flat)
		var in_cone := cosang >= (0.5 if mode == "lenient" else -0.17)
		var heard := mode == "realistic" and dist <= HEAR_RANGE
		if not in_cone and not heard:
			continue
		if los.is_valid() and not bool(los.call(pos, act_pos)) and not heard:
			continue
		if mode == "realistic":
			var p := clampi(980 - int(dist * 30.0), 300, 980)
			var cur := R.Cursor.new(store.seed, id, R.PPL_WITNESS, store.tick)
			if not cur.chance_pm(p):
				continue
		out.append(id)
		if out.size() >= 8:
			break
	return out


## Who would have seen the act on a clear day and did not, for the weather or the dark (ids in id order).
static func hidden_from(store: Object, agent: int, victim: int, act_pos: Vector3, observers: Array,
		los: Callable = Callable(), mode: String = "") -> Array:
	if not observers.any(func(o: Dictionary) -> bool: return float(o.get("sight", 1.0)) < 1.0):
		return []
	var clear := observers.map(func(o: Dictionary) -> Dictionary: return o.merged({"sight": 1.0}, true))
	var saw := witnesses(store, agent, victim, act_pos, observers, los, mode)
	return witnesses(store, agent, victim, act_pos, clear, los, mode).filter(func(id: int) -> bool: return not id in saw)


## Cloud X B2 law: of the witnesses `ids`, those who could tell who did it while the agent wore a disguise. A fixed,
## chance-free rule: only someone within `identify_m` of the act (eye to act, on the ground plane) sees the face under
## the hood. Ids in id order.
static func identifying(observers: Array, act_pos: Vector3, ids: Array, identify_m: float) -> Array:
	var out: Array = []
	for o: Dictionary in observers:
		var id := int(o.get("id", 0))
		if not ids.has(id):
			continue
		var p: Vector3 = o.get("pos", Vector3.INF)
		if Vector2(p.x - act_pos.x, p.z - act_pos.z).length() <= identify_m:
			out.append(id)
	out.sort()
	return out


## A line-of-sight test against box occluders (walls, the bar, a partition): false if the segment hits any box.
static func los_boxes(boxes: Array) -> Callable:
	return func(from: Vector3, to: Vector3) -> bool:
		for b: AABB in boxes:
			if b.intersects_segment(from, to):
				return false
		return true


## Builds a Deed dictionary for PersonStore/Chronicle.submit_deed (§10.1). magnitude is a float here; it is
## converted to fx at the journaling boundary.
static func deed(kind: String, agent: int, targets: Array, place: int, magnitude: float, witnesses: Array,
		trace: int = 1, payload: Array = [0, 0], slot: int = -1, subkind: String = "", bubble_seq: int = 0) -> Dictionary:
	return {"kind": kind, "subkind": subkind, "agent": agent, "targets": targets.slice(0, 3), "place": place,
		"magnitude": magnitude, "payload": payload, "witnesses": witnesses.slice(0, 8), "trace": trace,
		"attribution": 0, "slot": slot, "bubble_seq": bubble_seq}
