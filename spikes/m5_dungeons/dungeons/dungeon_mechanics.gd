class_name DungeonMechanics
extends RefCounted
## Interactive M5 Dungeon Mechanics Runtime (Locks & Lockpicking, Traps, Puzzles, Ladders & Rope).
##
## Strictly MULTIPLAYER_READY (docs/MULTIPLAYER_READY.md):
##   - ZERO player singletons; all per-player state (keys, lockpicks, ropes, hp, statuses,
##     detected traps, position, climbs) is keyed strictly by `player_slot: int`.
##   - Shared dungeon world state (gate open/locked, key picked up, trap armed/disarmed/consumed,
##     puzzle switch toggles, placed ropes) updates cleanly and deterministically across all slots.
##   - Determinism: ZERO randf()/randi()/RandomNumberGenerator! Uses integer counter-hashed rolls.
##   - Full JSON save/load snapshot + canonical 64-bit state hash & per-slot hash.

const SCHEMA_VERSION := 1

var world_seed := 0
var tick := 0
var _action_seq := 0
var _volume: VoxelVolume = null
var _origin := Vector3i.ZERO

var _players: Dictionary = {}       # player_slot (int) -> Dictionary
var _gates: Dictionary = {}         # gate_id (StringName) -> Dictionary
var _keys: Dictionary = {}          # key_id (StringName) -> Dictionary
var _puzzles: Dictionary = {}       # puzzle_id (StringName) -> Dictionary
var _traps: Dictionary = {}         # trap_id (StringName) -> Dictionary
var _ladders: Dictionary = {}       # ladder_id (StringName) -> Dictionary
var _events: Array = []             # deterministic chronological mechanics event log


func _init(plan: DungeonPlan = null, vol: VoxelVolume = null, origin := Vector3i.ZERO) -> void:
	_volume = vol
	_origin = origin
	if plan != null:
		bind_plan(plan, vol, origin)


func bind_plan(plan: DungeonPlan, vol: VoxelVolume = null, origin := Vector3i.ZERO) -> void:
	_volume = vol
	_origin = origin
	tick = 0
	_action_seq = 0
	_players.clear()
	_gates.clear()
	_keys.clear()
	_puzzles.clear()
	_traps.clear()
	_ladders.clear()
	_events.clear()
	if plan == null:
		world_seed = 0
		return
	world_seed = plan.seed

	for d: Dictionary in plan.doors:
		var gid: StringName = d.id
		_gates[gid] = {
			id = gid,
			gate_kind = d.get("gate_kind", &"open_door"),
			room_a = d.room_a,
			room_b = d.room_b,
			base = (d.base as Vector3i) + origin,
			locked = bool(d.locked),
			open = bool(d.open),
			required_key = d.get("required_key", &""),
			required_puzzle = d.get("required_puzzle", &""),
			lock_tier = int(d.get("lock_tier", 0)),
			pick_attempts = 0,
			unlocked_by = -1,
			unlock_method = &"",
		}

	for ky: Dictionary in plan.keys:
		var kid: StringName = ky.id
		_keys[kid] = {
			id = kid,
			name = str(ky.get("name", String(kid))),
			room = ky.room,
			pos = (ky.pos as Vector3i) + origin,
			unlocks_gate = ky.unlocks_gate,
			picked_up = false,
			holder_slot = -1,
		}

	for pz: Dictionary in plan.puzzles:
		var pid: StringName = pz.id
		var sw_map := {}
		for sw: Dictionary in pz.get("switches", []):
			var sid: StringName = sw.id
			sw_map[sid] = {
				id = sid,
				kind = sw.kind,
				room = sw.room,
				pos = (sw.pos as Vector3i) + origin,
				active = false,
				toggled_by = -1,
			}
		_puzzles[pid] = {
			id = pid,
			kind = pz.get("kind", &"dual_counterweight_lever"),
			room = pz.room,
			unlocks_gate = pz.unlocks_gate,
			required_count = int(pz.get("required_count", 2)),
			solved = false,
			switches = sw_map,
		}

	for tr: Dictionary in plan.traps:
		var tid: StringName = tr.id
		_traps[tid] = {
			id = tid,
			kind = tr.kind,
			room = tr.room,
			pos = (tr.pos as Vector3i) + origin,
			detect_dc = int(tr.detect_dc),
			disarm_dc = int(tr.disarm_dc),
			damage = int(tr.damage),
			status = tr.status,
			matter_effect = tr.matter_effect,
			repeatable = bool(tr.repeatable),
			state = &"armed",         # armed | disarmed | consumed
			trigger_count = 0,
			disarmed_by = -1,
		}

	for ld: Dictionary in plan.ladder_links:
		var lid: StringName = ld.id
		_ladders[lid] = {
			id = lid,
			kind = ld.get("kind", &"ladder_rope"),
			room_a = ld.room_a,
			room_b = ld.room_b,
			bottom_pos = (ld.bottom_pos as Vector3i) + origin,
			top_pos = (ld.top_pos as Vector3i) + origin,
			rail_pos = (ld.rail_pos as Vector3i) + origin,
			facing = ld.facing,
			height = int(ld.height),
			climb_lo = (ld.climb_lo as Vector3i) + origin,
			climb_hi = (ld.climb_hi as Vector3i) + origin,
			has_rope = bool(ld.get("has_rope", false)),
			is_mezzanine = bool(ld.get("is_mezzanine", false)),
		}


# ---------- deterministic counter RNG (ZERO randf/randi) ----------

static func _mix64(a: int, b: int, c: int) -> int:
	var a_hi: int = (a >> 32) & 0xFFFFFFFF
	var af: int = a ^ ((a_hi * 0x9E3779B9) & 0xFFFFFFFF)
	var x: int = ((af * 0x9E3779B1) ^ (b * 0x85EBCA77) ^ (c * 0xC2B2AE3D) ^ 0x27D4EB2F) & 0xFFFFFFFF
	x = ((x ^ (x >> 15)) * 0x85EBCA6B) & 0xFFFFFFFF
	x = ((x ^ (x >> 13)) * 0xC2B2AE35) & 0xFFFFFFFF
	return (x ^ (x >> 16)) & 0x7FFFFFFF


static func _str_hash(s: String) -> int:
	var h := 2166136261
	for i in s.length():
		h = ((h ^ s.unicode_at(i)) * 16777619) & 0x7FFFFFFF
	return h


func _roll_d20(stream_tag: String, seq: int) -> int:
	return 1 + (_mix64(world_seed, _str_hash(stream_tag), seq) % 20)


func _roll_pct(stream_tag: String, seq: int) -> int:
	return _mix64(world_seed ^ 0x517CC1B7, _str_hash(stream_tag), seq) % 100


# ---------- per-slot player lifecycle (MULTIPLAYER_READY) ----------

func join_player(player_slot: int, opts: Dictionary = {}) -> Dictionary:
	if player_slot < 0:
		return {ok = false, error = "invalid_slot"}
	if _players.has(player_slot):
		return {ok = false, error = "slot_already_active"}
	var start_pos := DungeonPlan._dec_v3i(opts.get("pos", Vector3i.ZERO))
	var max_hp_v := maxi(1, DungeonPlan._dec_int(opts.get("max_hp", 100), 100))
	var hp_v := clampi(DungeonPlan._dec_int(opts.get("hp", max_hp_v), max_hp_v), 0, max_hp_v)
	_players[player_slot] = {
		player_slot = player_slot,
		hp = hp_v,
		max_hp = max_hp_v,
		lockpicking = DungeonPlan._dec_int(opts.get("lockpicking", 6), 6),
		perception = DungeonPlan._dec_int(opts.get("perception", 6), 6),
		disarm = DungeonPlan._dec_int(opts.get("disarm", 6), 6),
		lockpicks = maxi(0, DungeonPlan._dec_int(opts.get("lockpicks", 3), 3)),
		broken_picks = 0,
		ropes = maxi(0, DungeonPlan._dec_int(opts.get("ropes", 1), 1)),
		keys = [],                  # Array[StringName] owned strictly by this slot
		statuses = [],              # Array[StringName] active statuses on this slot
		detected_traps = {},        # trap_id -> true (per-player perception knowledge)
		pos = start_pos,
		climbs = 0,
		noise_emitted = 0,
		traps_triggered = 0,
		traps_disarmed = 0,
		gates_unlocked = 0,
	}
	return {ok = true, player_slot = player_slot}


func leave_player(player_slot: int) -> Dictionary:
	if not _players.has(player_slot):
		return {ok = false, error = "slot_not_active"}
	_players.erase(player_slot)
	return {ok = true, player_slot = player_slot}


func active_slots() -> Array[int]:
	var out: Array[int] = []
	for k in _players:
		out.append(int(k))
	out.sort()
	return out


func slot_state(player_slot: int) -> Dictionary:
	if not _players.has(player_slot):
		return {}
	return (_players[player_slot] as Dictionary).duplicate(true)


func gate_state(gate_id: StringName) -> Dictionary:
	return (_gates.get(gate_id, {}) as Dictionary).duplicate(true)


func trap_state(trap_id: StringName) -> Dictionary:
	return (_traps.get(trap_id, {}) as Dictionary).duplicate(true)


func puzzle_state(puzzle_id: StringName) -> Dictionary:
	return (_puzzles.get(puzzle_id, {}) as Dictionary).duplicate(true)


func ladder_state(ladder_id: StringName) -> Dictionary:
	return (_ladders.get(ladder_id, {}) as Dictionary).duplicate(true)


func events() -> Array:
	return _events.duplicate(true)


func _record_event(kind: StringName, player_slot: int, target_id: StringName, detail: Dictionary = {}) -> void:
	tick += 1
	_events.append({
		tick = tick,
		kind = kind,
		player_slot = player_slot,
		target_id = target_id,
		detail = detail.duplicate(true),
	})


# ---------- Keys, Locks & Lockpicking ----------

func pickup_key(player_slot: int, key_id: StringName) -> Dictionary:
	if not _players.has(player_slot):
		return {ok = false, error = "slot_not_active"}
	if not _keys.has(key_id):
		return {ok = false, error = "unknown_key"}
	var ky: Dictionary = _keys[key_id]
	if bool(ky.picked_up):
		return {ok = false, error = "already_picked_up"}
	ky.picked_up = true
	ky.holder_slot = player_slot
	var ps: Dictionary = _players[player_slot]
	(ps.keys as Array).append(key_id)
	_record_event(&"pickup_key", player_slot, key_id, {room = ky.room})
	return {ok = true, key_id = key_id, player_slot = player_slot}


func unlock_with_key(player_slot: int, gate_id: StringName) -> Dictionary:
	if not _players.has(player_slot):
		return {ok = false, error = "slot_not_active"}
	if not _gates.has(gate_id):
		return {ok = false, error = "unknown_gate"}
	var g: Dictionary = _gates[gate_id]
	if not bool(g.locked):
		return {ok = true, already_unlocked = true, gate_id = gate_id}
	var req_key: StringName = g.required_key
	if req_key == &"":
		return {ok = false, error = "gate_not_key_locked"}
	var ps: Dictionary = _players[player_slot]
	if not (req_key in (ps.keys as Array)):
		return {ok = false, error = "missing_key", required_key = req_key}
	g.locked = false
	g.open = true
	g.unlocked_by = player_slot
	g.unlock_method = &"key"
	ps.gates_unlocked = int(ps.gates_unlocked) + 1
	_record_event(&"unlock_key", player_slot, gate_id, {key_id = req_key})
	return {ok = true, gate_id = gate_id, method = &"key"}


func attempt_lockpick(player_slot: int, gate_id: StringName, forced_roll := -1) -> Dictionary:
	if not _players.has(player_slot):
		return {ok = false, error = "slot_not_active"}
	if not _gates.has(gate_id):
		return {ok = false, error = "unknown_gate"}
	var g: Dictionary = _gates[gate_id]
	if not bool(g.locked):
		return {ok = true, already_unlocked = true, gate_id = gate_id}
	if g.gate_kind == &"puzzle_gate":
		return {ok = false, error = "puzzle_gate_unpickable"}
	var ps: Dictionary = _players[player_slot]
	if int(ps.lockpicks) <= 0:
		return {ok = false, error = "no_lockpicks"}

	_action_seq += 1
	g.pick_attempts = int(g.pick_attempts) + 1
	var dc := 10 + int(g.lock_tier) * 4
	var roll := forced_roll if forced_roll > 0 else _roll_d20("lockpick:" + String(gate_id), _action_seq)
	var total := roll + int(ps.lockpicking)
	if total >= dc:
		g.locked = false
		g.open = true
		g.unlocked_by = player_slot
		g.unlock_method = &"lockpick"
		ps.gates_unlocked = int(ps.gates_unlocked) + 1
		ps.noise_emitted = int(ps.noise_emitted) + 15
		_record_event(&"lockpick_success", player_slot, gate_id, {roll = roll, total = total, dc = dc, noise = 15})
		return {ok = true, unlocked = true, roll = roll, total = total, dc = dc, pick_broken = false, noise = 15}

	# Failed pick: louder clink + deterministic breakage risk (breaks if margin >= 4 or pct < 55).
	var break_pct := _roll_pct("pick_break:" + String(gate_id), _action_seq)
	var broke := (dc - total >= 4) or (break_pct < 55)
	if broke:
		ps.lockpicks = maxi(0, int(ps.lockpicks) - 1)
		ps.broken_picks = int(ps.broken_picks) + 1
	var noise := 45 if broke else 25
	ps.noise_emitted = int(ps.noise_emitted) + noise
	_record_event(&"lockpick_fail", player_slot, gate_id, {roll = roll, total = total, dc = dc, pick_broken = broke, noise = noise})
	return {ok = false, unlocked = false, error = "lockpick_failed", roll = roll, total = total, dc = dc, pick_broken = broke, noise = noise}


# ---------- Traps (Detect / Disarm / Trigger) ----------

func detect_trap(player_slot: int, trap_id: StringName, forced_roll := -1) -> Dictionary:
	if not _players.has(player_slot):
		return {ok = false, error = "slot_not_active"}
	if not _traps.has(trap_id):
		return {ok = false, error = "unknown_trap"}
	var tr: Dictionary = _traps[trap_id]
	var ps: Dictionary = _players[player_slot]
	_action_seq += 1
	var roll := forced_roll if forced_roll > 0 else _roll_d20("detect:" + String(trap_id), _action_seq)
	var total := roll + int(ps.perception)
	var detected := total >= int(tr.detect_dc)
	if detected:
		(ps.detected_traps as Dictionary)[trap_id] = true
	_record_event(&"trap_detect", player_slot, trap_id, {detected = detected, roll = roll, total = total, dc = int(tr.detect_dc)})
	return {ok = true, detected = detected, roll = roll, total = total, dc = int(tr.detect_dc)}


func disarm_trap(player_slot: int, trap_id: StringName, forced_roll := -1) -> Dictionary:
	if not _players.has(player_slot):
		return {ok = false, error = "slot_not_active"}
	if not _traps.has(trap_id):
		return {ok = false, error = "unknown_trap"}
	var tr: Dictionary = _traps[trap_id]
	if tr.state != &"armed":
		return {ok = false, error = "trap_not_armed", state = tr.state}
	var ps: Dictionary = _players[player_slot]
	_action_seq += 1
	var roll := forced_roll if forced_roll > 0 else _roll_d20("disarm:" + String(trap_id), _action_seq)
	var total := roll + int(ps.disarm)
	if total >= int(tr.disarm_dc):
		tr.state = &"disarmed"
		tr.disarmed_by = player_slot
		ps.traps_disarmed = int(ps.traps_disarmed) + 1
		_record_event(&"trap_disarm", player_slot, trap_id, {roll = roll, total = total, dc = int(tr.disarm_dc)})
		return {ok = true, disarmed = true, roll = roll, total = total, dc = int(tr.disarm_dc)}
	# Failed disarm by >= 5 triggers the trap on this player!
	var triggered := (int(tr.disarm_dc) - total) >= 5
	if triggered:
		var trig_res := trigger_trap(player_slot, trap_id)
		return {ok = false, disarmed = false, triggered = true, trigger_result = trig_res, roll = roll, total = total, dc = int(tr.disarm_dc)}
	_record_event(&"trap_disarm_fail", player_slot, trap_id, {roll = roll, total = total, dc = int(tr.disarm_dc)})
	return {ok = false, disarmed = false, triggered = false, roll = roll, total = total, dc = int(tr.disarm_dc)}


func trigger_trap(player_slot: int, trap_id: StringName) -> Dictionary:
	if not _players.has(player_slot):
		return {ok = false, error = "slot_not_active"}
	if not _traps.has(trap_id):
		return {ok = false, error = "unknown_trap"}
	var tr: Dictionary = _traps[trap_id]
	if tr.state != &"armed":
		return {ok = false, error = "trap_not_armed", state = tr.state}
	var ps: Dictionary = _players[player_slot]
	var dmg := int(tr.damage)
	ps.hp = maxi(0, int(ps.hp) - dmg)
	var st_name: StringName = tr.status
	if st_name != &"" and not (st_name in (ps.statuses as Array)):
		(ps.statuses as Array).append(st_name)
	ps.traps_triggered = int(ps.traps_triggered) + 1
	tr.trigger_count = int(tr.trigger_count) + 1
	if not bool(tr.repeatable):
		tr.state = &"consumed"
	_record_event(&"trap_trigger", player_slot, trap_id, {
		damage = dmg,
		status = st_name,
		matter_effect = tr.matter_effect,
		new_state = tr.state,
	})
	return {
		ok = true,
		damage = dmg,
		hp_after = int(ps.hp),
		status = st_name,
		matter_effect = tr.matter_effect,
		trap_state = tr.state,
	}


# ---------- Environmental Puzzles ----------

func toggle_switch(player_slot: int, puzzle_id: StringName, switch_id: StringName) -> Dictionary:
	if not _players.has(player_slot):
		return {ok = false, error = "slot_not_active"}
	if not _puzzles.has(puzzle_id):
		return {ok = false, error = "unknown_puzzle"}
	var pz: Dictionary = _puzzles[puzzle_id]
	var sws: Dictionary = pz.switches
	if not sws.has(switch_id):
		return {ok = false, error = "unknown_switch"}
	var sw: Dictionary = sws[switch_id]
	sw.active = not bool(sw.active)
	sw.toggled_by = player_slot

	var active_count := 0
	for k: StringName in sws:
		if bool((sws[k] as Dictionary).active):
			active_count += 1

	var newly_solved := false
	var gate_id: StringName = pz.unlocks_gate
	if not bool(pz.solved) and active_count >= int(pz.required_count):
		pz.solved = true
		newly_solved = true
		if _gates.has(gate_id):
			var g: Dictionary = _gates[gate_id]
			g.locked = false
			g.open = true
			g.unlocked_by = player_slot
			g.unlock_method = &"puzzle"
			var ps: Dictionary = _players[player_slot]
			ps.gates_unlocked = int(ps.gates_unlocked) + 1

	_record_event(&"puzzle_switch", player_slot, switch_id, {
		puzzle_id = puzzle_id,
		active = bool(sw.active),
		active_count = active_count,
		solved = bool(pz.solved),
		unlocked_gate = gate_id if newly_solved else &"",
	})
	return {
		ok = true,
		switch_id = switch_id,
		active = bool(sw.active),
		active_count = active_count,
		solved = bool(pz.solved),
		gate_unlocked = newly_solved,
		gate_id = gate_id,
	}


# ---------- Ladders & Rope ----------

func climb_ladder(player_slot: int, ladder_id: StringName, direction: StringName = &"up") -> Dictionary:
	if not _players.has(player_slot):
		return {ok = false, error = "slot_not_active"}
	if not _ladders.has(ladder_id):
		return {ok = false, error = "unknown_ladder"}
	if direction != &"up" and direction != &"down":
		return {ok = false, error = "invalid_direction"}
	var ld: Dictionary = _ladders[ladder_id]

	# Strict 3D shaft bounds/clearance validation when bound to a VoxelVolume!
	if _volume != null:
		var clear_check := validate_ladder_clearance(_volume, ld, _origin)
		if not bool(clear_check.ok):
			return {ok = false, error = "ladder_shaft_blocked", detail = clear_check.reason}

	var dest: Vector3i = (ld.top_pos as Vector3i) if direction == &"up" else (ld.bottom_pos as Vector3i)
	var ps: Dictionary = _players[player_slot]
	var prev_pos: Vector3i = ps.pos
	ps.pos = dest
	ps.climbs = int(ps.climbs) + 1
	_record_event(&"ladder_climb", player_slot, ladder_id, {direction = direction, from = prev_pos, to = dest})
	return {ok = true, ladder_id = ladder_id, direction = direction, pos = dest}


func place_rope(player_slot: int, ladder_id: StringName) -> Dictionary:
	if not _players.has(player_slot):
		return {ok = false, error = "slot_not_active"}
	if not _ladders.has(ladder_id):
		return {ok = false, error = "unknown_ladder"}
	var ps: Dictionary = _players[player_slot]
	if int(ps.ropes) <= 0:
		return {ok = false, error = "no_rope"}
	var ld: Dictionary = _ladders[ladder_id]
	if bool(ld.has_rope):
		return {ok = false, error = "rope_already_attached"}
	ps.ropes = int(ps.ropes) - 1
	ld.has_rope = true
	_record_event(&"place_rope", player_slot, ladder_id, {})
	return {ok = true, ladder_id = ladder_id, ropes_left = int(ps.ropes)}


static func validate_ladder_clearance(vol: VoxelVolume, ld: Dictionary, origin := Vector3i.ZERO) -> Dictionary:
	if vol == null:
		return {ok = false, reason = "null_volume"}
	if not (ld is Dictionary) or not (ld.get("bottom_pos") is Vector3i) or not (ld.get("top_pos") is Vector3i):
		return {ok = false, reason = "invalid_ladder"}
	var sz := vol.get_size()
	var bot: Vector3i = (ld.bottom_pos as Vector3i) - origin
	var top: Vector3i = (ld.top_pos as Vector3i) - origin
	if top.y < bot.y:
		return {ok = false, reason = "inverted_ladder"}
	if bot.x < 4 or bot.z < 4 or bot.x >= sz.x - 4 or bot.z >= sz.z - 4:
		return {ok = false, reason = "bottom_out_of_bounds"}
	if top.x < 4 or top.z < 4 or top.x >= sz.x - 4 or top.z >= sz.z - 4:
		return {ok = false, reason = "top_out_of_bounds"}
	# Check climb column directly above bottom_pos up through top_pos.y + 26 (capsule clearance) & top landing headroom >= 32!
	for y in range(bot.y, top.y + 26):
		if y < 0 or y >= sz.y:
			return {ok = false, reason = "shaft_y_oob"}
		for dz in range(-3, 4):
			for dx in range(-3, 4):
				if dx * dx + dz * dz <= 9:
					if vol.get_voxel(bot.x + dx, y, bot.z + dz) != 0:
						return {ok = false, reason = "climb_column_blocked@%s" % Vector3i(bot.x + dx, y, bot.z + dz)}
	for y in range(top.y, top.y + 32):
		if y >= sz.y or vol.get_voxel(top.x, y, top.z) != 0:
			return {ok = false, reason = "top_landing_headroom_low@%d" % (y - top.y)}
	return {ok = true, reason = "ok"}


# ---------- Canonical Deterministic Hashing & JSON Save/Load ----------

static func _canonical_hash_variant(v: Variant, seed_h := 1469598103934665603) -> int:
	var h := seed_h
	match typeof(v):
		TYPE_NIL:
			h = hash([h, 0])
		TYPE_BOOL:
			h = hash([h, 1, 1 if bool(v) else 0])
		TYPE_INT:
			h = hash([h, 2, int(v)])
		TYPE_FLOAT:
			var fv: float = v
			if is_finite(fv) and fv == floor(fv) and absf(fv) < 9007199254740992.0:
				h = hash([h, 2, int(fv)])
			elif is_finite(fv):
				h = hash([h, 3, int(round(fv * 10000.0))])
			else:
				h = hash([h, 3, 0])
		TYPE_STRING, TYPE_STRING_NAME:
			h = hash([h, 4, String(v)])
		TYPE_VECTOR3I:
			var vi: Vector3i = v
			h = hash([h, 5, vi.x, vi.y, vi.z])
		TYPE_ARRAY:
			h = hash([h, 6, (v as Array).size()])
			for item in v:
				h = _canonical_hash_variant(item, h)
		TYPE_DICTIONARY:
			var d: Dictionary = v
			var ks := d.keys()
			ks.sort_custom(func(a: Variant, b: Variant) -> bool: return str(a) < str(b))
			h = hash([h, 7, ks.size()])
			for k in ks:
				h = hash([h, str(k)])
				h = _canonical_hash_variant(d[k], h)
		_:
			h = hash([h, 9, str(v)])
	return h


static func _to_hex64(val: int) -> String:
	var lo := val & 0xFFFFFFFF
	var hi := (val >> 32) & 0xFFFFFFFF
	return "%08x%08x" % [hi, lo]


func slot_hash(player_slot: int) -> String:
	if not _players.has(player_slot):
		return "0000000000000000"
	return _to_hex64(_canonical_hash_variant(_players[player_slot]))


func state_hash() -> String:
	var snap := save_snapshot(false)
	return _to_hex64(_canonical_hash_variant(snap))


func save_snapshot(include_hash := true) -> Dictionary:
	var snap := {
		schema_version = SCHEMA_VERSION,
		world_seed = str(world_seed),
		tick = tick,
		action_seq = _action_seq,
		players = DungeonPlan._enc_v(_players),
		gates = DungeonPlan._enc_v(_gates),
		keys = DungeonPlan._enc_v(_keys),
		puzzles = DungeonPlan._enc_v(_puzzles),
		traps = DungeonPlan._enc_v(_traps),
		ladders = DungeonPlan._enc_v(_ladders),
		events = DungeonPlan._enc_v(_events),
	}
	if include_hash:
		snap["state_hash"] = _to_hex64(_canonical_hash_variant(snap))
	return snap


func save_json() -> String:
	return JSON.stringify(save_snapshot(true))


static func load_snapshot(plan: DungeonPlan, snap_v: Variant, vol: VoxelVolume = null, origin := Vector3i.ZERO) -> Dictionary:
	if plan == null:
		return {ok = false, error = "null_plan"}
	if not (snap_v is Dictionary):
		return {ok = false, error = "invalid_snapshot"}
	var snap: Dictionary = snap_v
	var ver_v: Variant = snap.get("schema_version", null)
	if not (ver_v is int or (ver_v is float and is_finite(ver_v))) or int(ver_v) != SCHEMA_VERSION:
		return {ok = false, error = "bad_schema_version"}
	var sh_v: Variant = snap.get("state_hash", null)
	if not (sh_v is String) or (sh_v as String).strip_edges().is_empty():
		return {ok = false, error = "missing_checksum"}
	var expected_hash: String = sh_v
	var verify_copy := snap.duplicate(true)
	verify_copy.erase("state_hash")
	var actual_hash := _to_hex64(_canonical_hash_variant(verify_copy))
	if actual_hash != expected_hash:
		return {ok = false, error = "checksum_mismatch", expected = expected_hash, actual = actual_hash}

	# Validate world_seed (lossless int64 decimal string or finite integer number).
	var parsed_seed := plan.seed
	if snap.has("world_seed"):
		var ws_v: Variant = snap["world_seed"]
		if ws_v is String or ws_v is StringName:
			var ws_s := String(ws_v).strip_edges()
			if not ws_s.is_valid_int():
				return {ok = false, error = "invalid_world_seed"}
			parsed_seed = ws_s.to_int()
		elif ws_v is int:
			parsed_seed = int(ws_v)
		elif ws_v is float and is_finite(ws_v) and ws_v == floor(ws_v):
			parsed_seed = int(ws_v)
		else:
			return {ok = false, error = "invalid_world_seed"}

	# Validate required structural container types before hydrating state.
	for req_d: String in ["players", "gates", "keys", "puzzles", "traps", "ladders"]:
		if not snap.has(req_d) or not (snap[req_d] is Dictionary):
			return {ok = false, error = "malformed_snapshot:%s" % req_d}
	if not snap.has("events") or not (snap["events"] is Array):
		return {ok = false, error = "malformed_snapshot:events"}

	var m := DungeonMechanics.new(plan, vol, origin)
	m.world_seed = parsed_seed
	m.tick = maxi(0, DungeonPlan._dec_int(snap.get("tick", 0), 0))
	m._action_seq = maxi(0, DungeonPlan._dec_int(snap.get("action_seq", 0), 0))

	m._players = {}
	var raw_p: Dictionary = snap["players"]
	for pk in raw_p:
		var pk_s := str(pk).strip_edges()
		if not pk_s.is_valid_int():
			return {ok = false, error = "malformed_snapshot:player_slot"}
		var slot_i := pk_s.to_int()
		if slot_i < 0:
			return {ok = false, error = "malformed_snapshot:negative_slot"}
		if not (raw_p[pk] is Dictionary):
			return {ok = false, error = "malformed_snapshot:player_entry"}
		var rp: Dictionary = raw_p[pk]
		var raw_keys: Variant = rp.get("keys", [])
		var raw_statuses: Variant = rp.get("statuses", [])
		var raw_det: Variant = rp.get("detected_traps", {})
		if not (raw_keys is Array) or not (raw_statuses is Array) or not (raw_det is Dictionary):
			return {ok = false, error = "malformed_snapshot:player_fields"}
		var keys_arr: Array = []
		for ky in (raw_keys as Array):
			keys_arr.append(StringName(str(ky)))
		var st_arr: Array = []
		for st in (raw_statuses as Array):
			st_arr.append(StringName(str(st)))
		var det_map := {}
		var det_d: Dictionary = raw_det
		for dk in det_d:
			det_map[StringName(str(dk))] = bool(det_d[dk])
		m._players[slot_i] = {
			player_slot = slot_i,
			hp = DungeonPlan._dec_int(rp.get("hp", 100), 100),
			max_hp = maxi(1, DungeonPlan._dec_int(rp.get("max_hp", 100), 100)),
			lockpicking = DungeonPlan._dec_int(rp.get("lockpicking", 6), 6),
			perception = DungeonPlan._dec_int(rp.get("perception", 6), 6),
			disarm = DungeonPlan._dec_int(rp.get("disarm", 6), 6),
			lockpicks = maxi(0, DungeonPlan._dec_int(rp.get("lockpicks", 3), 3)),
			broken_picks = maxi(0, DungeonPlan._dec_int(rp.get("broken_picks", 0), 0)),
			ropes = maxi(0, DungeonPlan._dec_int(rp.get("ropes", 1), 1)),
			keys = keys_arr,
			statuses = st_arr,
			detected_traps = det_map,
			pos = DungeonPlan._dec_v3i(rp.get("pos", [0, 0, 0])),
			climbs = maxi(0, DungeonPlan._dec_int(rp.get("climbs", 0), 0)),
			noise_emitted = maxi(0, DungeonPlan._dec_int(rp.get("noise_emitted", 0), 0)),
			traps_triggered = maxi(0, DungeonPlan._dec_int(rp.get("traps_triggered", 0), 0)),
			traps_disarmed = maxi(0, DungeonPlan._dec_int(rp.get("traps_disarmed", 0), 0)),
			gates_unlocked = maxi(0, DungeonPlan._dec_int(rp.get("gates_unlocked", 0), 0)),
		}

	m._gates = {}
	var raw_gates: Dictionary = snap["gates"]
	for gk in raw_gates:
		if not (raw_gates[gk] is Dictionary):
			return {ok = false, error = "malformed_snapshot:gate_entry"}
		var g: Dictionary = raw_gates[gk]
		var gsn := StringName(str(gk))
		m._gates[gsn] = DungeonPlan._dec_record(
			g,
			["id", "gate_kind", "room_a", "room_b", "required_key", "required_puzzle", "unlock_method"],
			["lock_tier", "pick_attempts", "unlocked_by"],
			["base"],
			["locked", "open"]
		)

	m._keys = {}
	var raw_keys_map: Dictionary = snap["keys"]
	for kk in raw_keys_map:
		if not (raw_keys_map[kk] is Dictionary):
			return {ok = false, error = "malformed_snapshot:key_entry"}
		var ky: Dictionary = raw_keys_map[kk]
		var ksn := StringName(str(kk))
		m._keys[ksn] = DungeonPlan._dec_record(
			ky,
			["id", "room", "unlocks_gate"],
			["holder_slot"],
			["pos"],
			["picked_up"]
		)
		m._keys[ksn]["name"] = str(ky.get("name", String(ksn)))

	m._puzzles = {}
	var raw_puzzles: Dictionary = snap["puzzles"]
	for pzk in raw_puzzles:
		if not (raw_puzzles[pzk] is Dictionary):
			return {ok = false, error = "malformed_snapshot:puzzle_entry"}
		var pz: Dictionary = raw_puzzles[pzk]
		var pzsn := StringName(str(pzk))
		var raw_sws: Variant = pz.get("switches", {})
		if not (raw_sws is Dictionary):
			return {ok = false, error = "malformed_snapshot:puzzle_switches"}
		var sw_dec := {}
		var sw_d: Dictionary = raw_sws
		for swk in sw_d:
			if not (sw_d[swk] is Dictionary):
				return {ok = false, error = "malformed_snapshot:switch_entry"}
			var swsn := StringName(str(swk))
			sw_dec[swsn] = DungeonPlan._dec_record(
				sw_d[swk],
				["id", "kind", "room"],
				["toggled_by"],
				["pos"],
				["active"]
			)
		var p_out := DungeonPlan._dec_record(
			pz,
			["id", "kind", "room", "unlocks_gate"],
			["required_count"],
			[],
			["solved"]
		)
		p_out["switches"] = sw_dec
		m._puzzles[pzsn] = p_out

	m._traps = {}
	var raw_traps: Dictionary = snap["traps"]
	for trk in raw_traps:
		if not (raw_traps[trk] is Dictionary):
			return {ok = false, error = "malformed_snapshot:trap_entry"}
		var tr: Dictionary = raw_traps[trk]
		var trsn := StringName(str(trk))
		m._traps[trsn] = DungeonPlan._dec_record(
			tr,
			["id", "kind", "room", "status", "matter_effect", "state"],
			["detect_dc", "disarm_dc", "damage", "trigger_count", "disarmed_by"],
			["pos"],
			["repeatable"]
		)

	m._ladders = {}
	var raw_ladders: Dictionary = snap["ladders"]
	for ldk in raw_ladders:
		if not (raw_ladders[ldk] is Dictionary):
			return {ok = false, error = "malformed_snapshot:ladder_entry"}
		var ld: Dictionary = raw_ladders[ldk]
		var ldsn := StringName(str(ldk))
		m._ladders[ldsn] = DungeonPlan._dec_record(
			ld,
			["id", "kind", "room_a", "room_b"],
			["height"],
			["bottom_pos", "top_pos", "rail_pos", "facing", "climb_lo", "climb_hi"],
			["has_rope", "is_mezzanine"]
		)

	m._events = []
	for ev in (snap["events"] as Array):
		if not (ev is Dictionary):
			return {ok = false, error = "malformed_snapshot:event_entry"}
		var evc := (ev as Dictionary).duplicate(true)
		evc["tick"] = DungeonPlan._dec_int(evc.get("tick", 0), 0)
		evc["player_slot"] = DungeonPlan._dec_int(evc.get("player_slot", -1), -1)
		evc["kind"] = StringName(str(evc.get("kind", "")))
		evc["target_id"] = StringName(str(evc.get("target_id", "")))
		m._events.append(evc)

	return {ok = true, mechanics = m, state_hash = m.state_hash()}


static func load_json(plan: DungeonPlan, raw_json: String, vol: VoxelVolume = null, origin := Vector3i.ZERO) -> Dictionary:
	var j := JSON.new()
	if j.parse(raw_json) != OK:
		return {ok = false, error = "invalid_json"}
	var parsed: Variant = j.data
	if not (parsed is Dictionary):
		return {ok = false, error = "invalid_json"}
	return load_snapshot(plan, parsed as Dictionary, vol, origin)
