class_name CrimeWitness
extends RefCounted
## Bubble-side witness resolution for Deeds (SIM_CONTRACT §10.1 `witnesses[8]`, knob `player.crime_witnesses`,
## stream `crime.witness` = PPL_Witness). Positions are [local] Bubble state, so this runs on the host's Bubble and
## its result is frozen into the journaled Deed; the sim never re-derives it.
##
## observers: [{id, pos: Vector3 (eye), facing: Vector3 (unit, y ignored), awake: bool, sight (optional)}]
## `sight` (0..1, default 1.0: nothing changes): the share of their sight the weather and the dark leave them now
## (WeatherActs.sight) times what his own body leaves to be seen (ValleyStealth.share: crouched, he is seen from less
## far). Put on the rows by whoever draws the people. It shortens how far they see, never how they hear.
## `hear` (default 1.0) does the same for hearing: creeping is heard from less far, running from farther. `clear`
## (default 1.0) is what `sight` would be on a clear day, for `hidden_from` to tell the weather's doing from his own.
## los: Callable(from: Vector3, to: Vector3) -> bool (true = clear). In game: a physics or VoxelWorld ray; in tests:
## `los_boxes([...AABB])`. Default: always clear.
##
## Modes: lenient (≤10 m, 60° half-cone, awake, clear line), realistic (≤18 m in a 100° half-cone or ≤4 m by
## hearing, awake, clear line, a notice roll per deed falling with distance), omniscient (everyone at the place).

const R := preload("res://people/people_rng.gd")
const E := preload("res://people/people_enums.gd")

const HEAR_RANGE := 4.0

## Tests only (test_crime_notice, the planted fault): true throws the notice die once per person and hour, as before.
static var planted_one_die := false


static func witnesses(store: Object, agent: int, victim: int, act_pos: Vector3, observers: Array,
		los: Callable = Callable(), mode: String = "") -> Array:
	if mode == "":
		mode = String(store.knob("player.crime_witnesses", "realistic"))
	var out: Array = []
	var obs := observers.duplicate()
	var nth := -1
	obs.sort_custom(func(a, b): return int(a.id) < int(b.id))
	for o: Dictionary in obs:
		var id := int(o.id)
		if id == agent or id == victim:
			continue
		if mode == "omniscient":
			out.append(id)
			continue
		var p := notice_pm(o, act_pos, los, mode)
		if p <= 0:
			continue
		if mode == "realistic":
			if nth < 0:
				nth = 0 if planted_one_die else deeds_this_tick(store)
			var cur := R.Cursor.new(store.seed, id, R.PPL_WITNESS, store.tick)
			cur.n = nth
			if not cur.chance_pm(p):
				continue
		out.append(id)
		if out.size() >= 8:
			break
	return out


## The chance (per mille) that `o` notices the act: 0 when they cannot see or hear it from where they stand. `stretch`:
## as if they saw and heard this much farther (the HUD's eye asks who nearly does).
static func notice_pm(o: Dictionary, act_pos: Vector3, los: Callable, mode: String, stretch := 1.0) -> int:
	if not bool(o.get("awake", true)):
		return 0
	var pos: Vector3 = o.pos
	var to := act_pos - pos
	var dist := to.length()
	var max_d := (10.0 if mode == "lenient" else 18.0) * float(o.get("sight", 1.0)) * stretch
	var heard := mode == "realistic" and dist <= HEAR_RANGE * float(o.get("hear", 1.0)) * stretch
	if dist > max_d and not heard:
		return 0
	var facing: Vector3 = o.get("facing", Vector3.FORWARD)
	var flat := Vector3(to.x, 0.0, to.z).normalized() if dist > 0.01 else facing
	var cosang := Vector3(facing.x, 0.0, facing.z).normalized().dot(flat)
	if cosang < (0.5 if mode == "lenient" else -0.17) and not heard:
		return 0
	if los.is_valid() and not heard and not bool(los.call(pos, act_pos)):
		return 0
	return clampi(980 - int(dist * 30.0), 300, 980) if mode == "realistic" else 1000


enum {UNSEEN, HALF_SEEN, SEEN}
const NEARLY := 1.35          # whoever would notice from this much nearer half notices now


## What the HUD's eye shows: SEEN when a deed done here and now would have a witness (the very answer of `witnesses`,
## its notice die too), HALF_SEEN when somebody could notice and does not just now, or nearly could, else UNSEEN.
static func eye(store: Object, agent: int, act_pos: Vector3, observers: Array, los: Callable = Callable(), mode: String = "") -> int:
	if mode == "":
		mode = String(store.knob("player.crime_witnesses", "realistic"))
	if not witnesses(store, agent, 0, act_pos, observers, los, mode).is_empty():
		return SEEN
	for o: Dictionary in observers:
		if int(o.id) != agent and notice_pm(o, act_pos, los, mode, NEARLY) > 0:
			return HALF_SEEN
	return UNSEEN


## How many deeds the Chronicle holds for this very tick. The store's tick moves an hour at a time in the valley, so
## without it each person had one throw of the notice die for the whole hour: whoever missed the first theft was blind
## to every other one till the next hour, at arm's length too, and a spree of six could go unseen. The n-th deed of a
## tick takes the n-th number of the same cursor; asking again before the deed is done gives the same answer.
static func deeds_this_tick(store: Object) -> int:
	var n := 0
	var kind: int = E.event_kind(&"Deed")
	var evs: Dictionary = store.events
	for ev: Dictionary in evs.values():
		if int(ev.tick) == int(store.tick) and int(ev.kind) == kind:
			n += 1
	return n


## Who would have seen the act on a clear day and did not, for the weather or the dark (ids in id order).
static func hidden_from(store: Object, agent: int, victim: int, act_pos: Vector3, observers: Array,
		los: Callable = Callable(), mode: String = "") -> Array:
	if not observers.any(func(o: Dictionary) -> bool: return float(o.get("sight", 1.0)) < float(o.get("clear", 1.0))):
		return []
	var clear := observers.map(func(o: Dictionary) -> Dictionary: return o.merged({"sight": float(o.get("clear", 1.0))}, true))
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
