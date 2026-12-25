class_name BlameTable
extends RefCounted
## SIM_CONTRACT §10.3 BlameTable: MatterSim blame slot -> {actor, act, event, tick, live_cells, generation}.
##
## Slot 0 = environment/none, 255 = untraceable (lost), 1..254 = live. One slot per act (a cast, a torch, a
## bucket throw). Every MatterSim op made for the act runs under `MatterSim.set_op_blame(slot)`, and the
## native propagation rules (gdx/src/matter_sim.cpp: ignition copies the igniter, flame/smoke/steam/fumes copy
## their source, moves swap, absorb/wick and charge floods carry it) keep the slot on every cell the act
## caused. `census()` refreshes live_cells from MatterSim.blame_histogram once per real second.
## Recycling when full: evict the oldest slot whose actor is 0 or already has a newer slot, else the oldest;
## its cells are remapped to 255 BEFORE reuse, so a slot never silently changes owner.
## Non-contract BUBL data: `encode()/decode()` and `encode_delta()/apply_delta()` (MULTIPLAYER_READY rule 6).

const NONE := 0
const LOST := 255
const FIRST := 1
const LAST := 254
const VERSION := 1

var slots: Dictionary = {}        # slot -> {actor, act, event, tick, live_cells, generation, pinned}
var generations := PackedInt32Array()
var _dirty: Dictionary = {}       # slot -> true since the last encode_delta
var sim: Object = null            # MatterSim (for remap_blame on eviction); may be null in pure tests
var evictions := 0


func _init(p_sim: Object = null) -> void:
	sim = p_sim
	generations.resize(256)
	generations.fill(0)


## Returns the lowest free slot for (actor, act), recycling one when all 254 are live.
func acquire(actor: int, act: StringName, tick: int, event: int = 0) -> int:
	var s := FIRST
	while s <= LAST and slots.has(s):
		s += 1
	if s > LAST:
		s = _evict()
	generations[s] += 1
	slots[s] = {actor = actor, act = act, event = event, tick = tick, live_cells = 0, generation = generations[s],
		pinned = false, fresh = true}
	_dirty[s] = true
	return s


## Pins a slot (armed runes, wards): the census never frees it.
func pin(slot: int, on: bool = true) -> void:
	if slots.has(slot):
		slots[slot].pinned = on
		_dirty[slot] = true


func resolve(slot: int) -> Dictionary:
	if slot == NONE:
		return {actor = 0, act = &"environment", slot = 0}
	if slot == LOST or not slots.has(slot):
		return {actor = 0, act = &"untraceable", slot = slot}
	var r: Dictionary = (slots[slot] as Dictionary).duplicate()
	r.slot = slot
	return r


func actor_of(slot: int) -> int:
	return int(resolve(slot).actor)


## Refreshes live_cells from a 256-entry histogram (MatterSim.blame_histogram over the sim) and frees slots
## with no cells left (unless pinned, or acquired since the last census: their ops may not have run yet).
func census(hist: PackedInt32Array) -> void:
	for s: int in slots.keys():
		var r: Dictionary = slots[s]
		r.live_cells = hist[s] if s < hist.size() else 0
		if float(r.live_cells) == 0 and not bool(r.pinned) and not bool(r.fresh):
			slots.erase(s)
			_dirty[s] = true
		else:
			r.fresh = false


func live_count() -> int:
	return slots.size()


func _evict() -> int:
	var newest_by_actor := {}
	for s: int in slots:
		var r: Dictionary = slots[s]
		newest_by_actor[r.actor] = maxi(int(newest_by_actor.get(r.actor, -1)), int(r.tick))
	var best := -1
	var best_t := 1 << 62
	for pass_i in 2:
		for s: int in slots:
			var r: Dictionary = slots[s]
			if r.pinned:
				continue
			var eligible: bool = pass_i == 1 or int(r.actor) == 0 or int(newest_by_actor[r.actor]) > int(r.tick)
			if eligible and int(r.tick) < best_t:
				best_t = int(r.tick)
				best = s
		if best >= 0:
			break
	if best < 0:
		best = FIRST            # everything pinned: steal the first (logged)
		push_warning("BlameTable: every slot pinned; stealing slot 1")
	if is_instance_valid(sim):
		sim.remap_blame(best, LOST)
	slots.erase(best)
	evictions += 1
	return best


# ------------------------------------------------------------------ serialisation (BUBL, non-contract)

func encode() -> PackedByteArray:
	return var_to_bytes({v = VERSION, slots = slots, gen = generations})


func decode(b: PackedByteArray) -> void:
	var d: Dictionary = bytes_to_var(b)
	slots = d.slots
	generations = d.gen
	_dirty.clear()


## Rows changed since the last call: {slot: row or null (freed)}.
func encode_delta() -> PackedByteArray:
	var rows := {}
	for s: int in _dirty:
		rows[s] = slots.get(s, null)
	_dirty.clear()
	return var_to_bytes({v = VERSION, rows = rows})


func apply_delta(b: PackedByteArray) -> void:
	var d: Dictionary = bytes_to_var(b)
	for s: int in d.rows:
		if d.rows[s] == null:
			slots.erase(s)
		else:
			slots[s] = d.rows[s]
			generations[s] = int(d.rows[s].generation)
