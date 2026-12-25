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
## hearing, awake, clear line), omniscient (everyone at the place).
## Realistic is what the player can read off the street: whoever is within earshot, or within SURE_RANGE and facing the
## act (the lenient cone), sees it, always. Only the doubtful edge, farther off or out of the corner of an eye, is a
## notice roll per deed falling with distance.

const R := preload("res://people/people_rng.gd")
const E := preload("res://people/people_enums.gd")

const HEAR_RANGE := 4.0
const SURE_RANGE := 10.0
const FACING_COS := 0.5          # a 60° half-cone

## Tests only (test_crime_notice, the planted fault): true throws the notice die once per person and hour, as before.
static var planted_one_die := false


static func witnesses(store: Object, agent: int, victim: int, act_pos: Vector3, observers: Array,
		los: Callable = Callable(), mode: String = "") -> Array:
	var zzt := Time.get_ticks_usec()
	if mode == "":
		mode = String(store.knob("player.crime_witnesses", "realistic"))
	zzt = LoadTrace.zz(zzt, "crime_witness.gd witnesses:37")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "crime_witness.gd witnesses:38")
	var obs := observers.duplicate()
	zzt = LoadTrace.zz(zzt, "crime_witness.gd witnesses:39")
	var nth := -1
	zzt = LoadTrace.zz(zzt, "crime_witness.gd witnesses:40")
	obs.sort_custom(func(a, b): return int(a.id) < int(b.id))
	zzt = LoadTrace.zz(zzt, "crime_witness.gd witnesses:41")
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
		if p < 1000:
			if nth < 0:
				nth = 0 if planted_one_die else deeds_this_tick(store)
			var cur := R.Cursor.new(store.seed, id, R.PPL_WITNESS, store.tick)
			cur.n = nth
			if not cur.chance_pm(p):
				continue
		out.append(id)
		if out.size() >= 8:
			break
	zzt = LoadTrace.zz(zzt, "crime_witness.gd witnesses:61")
	return out


## How many deeds the Chronicle holds for this very tick. The store's tick moves an hour at a time in the valley, so
## without it each person had one throw of the notice die for the whole hour: whoever missed the first theft was blind
## to every other one till the next hour, at arm's length too, and a spree of six could go unseen. The n-th deed of a
## tick takes the n-th number of the same cursor; asking again before the deed is done gives the same answer.
static func deeds_this_tick(store: Object) -> int:
	var zzt := Time.get_ticks_usec()
	var n := 0
	zzt = LoadTrace.zz(zzt, "crime_witness.gd deeds_this_tick:70")
	var kind: int = E.event_kind(&"Deed")
	zzt = LoadTrace.zz(zzt, "crime_witness.gd deeds_this_tick:71")
	var evs: Dictionary = store.events
	zzt = LoadTrace.zz(zzt, "crime_witness.gd deeds_this_tick:72")
	for ev: Dictionary in evs.values():
		if int(ev.tick) == int(store.tick) and int(ev.kind) == kind:
			n += 1
	zzt = LoadTrace.zz(zzt, "crime_witness.gd deeds_this_tick:75")
	return n


## Who would have seen the act on a clear day and did not, for the weather or the dark (ids in id order).
static func hidden_from(store: Object, agent: int, victim: int, act_pos: Vector3, observers: Array,
		los: Callable = Callable(), mode: String = "") -> Array:
	var zzt := Time.get_ticks_usec()
	if not observers.any(func(o: Dictionary) -> bool: return float(o.get("sight", 1.0)) < float(o.get("clear", 1.0))):
		return []
	zzt = LoadTrace.zz(zzt, "crime_witness.gd hidden_from:83")
	var clear := observers.map(func(o: Dictionary) -> Dictionary: return o.merged({"sight": float(o.get("clear", 1.0))}, true))
	zzt = LoadTrace.zz(zzt, "crime_witness.gd hidden_from:84")
	var saw := witnesses(store, agent, victim, act_pos, observers, los, mode)
	zzt = LoadTrace.zz(zzt, "crime_witness.gd hidden_from:85")
	return witnesses(store, agent, victim, act_pos, clear, los, mode).filter(func(id: int) -> bool: return not id in saw)


## How likely (per mille) the observer `o` notices an act at `act_pos`: 0 when he cannot (asleep, too far, turned away,
## a wall between), 1000 where the mode leaves nothing to chance. The one rule: `witnesses` rolls against it, and the
## awareness eye on the HUD (Awareness) shows it.
static func notice_pm(o: Dictionary, act_pos: Vector3, los: Callable, mode: String) -> int:
	var zzt := Time.get_ticks_usec()
	if mode == "omniscient":
		return 1000
	zzt = LoadTrace.zz(zzt, "crime_witness.gd notice_pm:94")
	if not bool(o.get("awake", true)):
		return 0
	zzt = LoadTrace.zz(zzt, "crime_witness.gd notice_pm:96")
	var pos: Vector3 = o.pos
	zzt = LoadTrace.zz(zzt, "crime_witness.gd notice_pm:97")
	var to := act_pos - pos
	zzt = LoadTrace.zz(zzt, "crime_witness.gd notice_pm:98")
	var dist := to.length()
	zzt = LoadTrace.zz(zzt, "crime_witness.gd notice_pm:99")
	var max_d := (SURE_RANGE if mode == "lenient" else 18.0) * float(o.get("sight", 1.0))
	zzt = LoadTrace.zz(zzt, "crime_witness.gd notice_pm:100")
	var heard := mode == "realistic" and dist <= HEAR_RANGE * float(o.get("hear", 1.0))
	zzt = LoadTrace.zz(zzt, "crime_witness.gd notice_pm:101")
	if dist > max_d and not heard:
		return 0
	zzt = LoadTrace.zz(zzt, "crime_witness.gd notice_pm:103")
	var facing: Vector3 = o.get("facing", Vector3.FORWARD)
	zzt = LoadTrace.zz(zzt, "crime_witness.gd notice_pm:104")
	var flat := Vector3(to.x, 0.0, to.z).normalized() if dist > 0.01 else facing
	zzt = LoadTrace.zz(zzt, "crime_witness.gd notice_pm:105")
	var cosang := Vector3(facing.x, 0.0, facing.z).normalized().dot(flat)
	zzt = LoadTrace.zz(zzt, "crime_witness.gd notice_pm:106")
	var in_cone := cosang >= (FACING_COS if mode == "lenient" else -0.17)
	zzt = LoadTrace.zz(zzt, "crime_witness.gd notice_pm:107")
	if not in_cone and not heard:
		return 0
	zzt = LoadTrace.zz(zzt, "crime_witness.gd notice_pm:109")
	if los.is_valid() and not bool(los.call(pos, act_pos)) and not heard:
		return 0
	zzt = LoadTrace.zz(zzt, "crime_witness.gd notice_pm:111")
	if mode != "realistic" or heard or (dist <= SURE_RANGE and cosang >= FACING_COS):
		return 1000
	zzt = LoadTrace.zz(zzt, "crime_witness.gd notice_pm:113")
	return clampi(980 - int(dist * 30.0), 300, 980)


## Cloud X B2 law: of the witnesses `ids`, those who could tell who did it while the agent wore a disguise. A fixed,
## chance-free rule: only someone within `identify_m` of the act (eye to act, on the ground plane) sees the face under
## the hood. Ids in id order.
static func identifying(observers: Array, act_pos: Vector3, ids: Array, identify_m: float) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "crime_witness.gd identifying:121")
	for o: Dictionary in observers:
		var id := int(o.get("id", 0))
		if not ids.has(id):
			continue
		var p: Vector3 = o.get("pos", Vector3.INF)
		if Vector2(p.x - act_pos.x, p.z - act_pos.z).length() <= identify_m:
			out.append(id)
	zzt = LoadTrace.zz(zzt, "crime_witness.gd identifying:128")
	out.sort()
	zzt = LoadTrace.zz(zzt, "crime_witness.gd identifying:129")
	return out


## A line-of-sight test against box occluders (walls, the bar, a partition): false if the segment hits any box.
static func los_boxes(boxes: Array) -> Callable:
	var zzt := Time.get_ticks_usec()
	return func(from: Vector3, to: Vector3) -> bool:
		for b: AABB in boxes:
			if b.intersects_segment(from, to):
				return false
		return true


## Builds a Deed dictionary for PersonStore/Chronicle.submit_deed (§10.1). magnitude is a float here; it is
## converted to fx at the journaling boundary.
static func deed(kind: String, agent: int, targets: Array, place: int, magnitude: float, witnesses: Array,
		trace: int = 1, payload: Array = [0, 0], slot: int = -1, subkind: String = "", bubble_seq: int = 0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"kind": kind, "subkind": subkind, "agent": agent, "targets": targets.slice(0, 3), "place": place,
		"magnitude": magnitude, "payload": payload, "witnesses": witnesses.slice(0, 8), "trace": trace,
		"attribution": 0, "slot": slot, "bubble_seq": bubble_seq}
