class_name DungeonMechanics
extends RefCounted
## Interactive M5 Dungeon Mechanics Runtime (Locks & Lockpicking, Traps, Puzzles, Ladders & Rope).
##
## Integrated with Step 0 canonical architecture:
##   - Determinism: canonical Step 0 `RealmRng` (`STREAM_CNT_DUNGEON_PLAN`); ZERO unseeded RNG.
##   - Commands: dynamically registers dungeon BUBBLE interaction ops with `CommandOps` at load time
##     (without editing `game/core/commands/command_ops.gd`) and dispatches via `execute_command(cmd)`.
##   - Persistence: full `SaveGame` `DUNG` mixed-scope chunk support (section 255 = shared per-site
##     dungeon state; slot sections 0..254 = per-player keyrings, detected traps, resources & stats),
##     plus lossless `$i64` JSON `to_save_dict()` / `from_save_dict()` / `save_json()` / `load_json()`.
##   - Multiplayer: strictly MULTIPLAYER_READY (`docs/MULTIPLAYER_READY.md`) — ZERO player singletons;
##     all per-player state is keyed strictly by `player_slot: int`.

const SCHEMA_VERSION := 1
const SAVE_CHUNK_TAG := "DUNG"

const COMMAND_OPS: Array[Dictionary] = [
	{"op": &"pickup_key",    "required": ["key_id"]},
	{"op": &"unlock_door",   "required": ["gate_id"]},
	{"op": &"lockpick_door", "required": ["gate_id"]},
	{"op": &"detect_trap",   "required": ["trap_id"]},
	{"op": &"disarm_trap",   "required": ["trap_id"]},
	{"op": &"trigger_trap",  "required": ["trap_id"]},
	{"op": &"use_lever",     "required": ["puzzle_id", "switch_id"]},
	{"op": &"solve_puzzle",  "required": ["puzzle_id"]},
	{"op": &"climb_ladder",  "required": ["ladder_id"]},
	{"op": &"place_rope",    "required": ["ladder_id"]},
]

static var _ops_registered := false

var world_seed := 0
var site_id := 1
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


static func register_command_ops() -> bool:
	if _ops_registered:
		var all_ok := true
		for spec: Dictionary in COMMAND_OPS:
			if not CommandOps.has(spec["op"]):
				all_ok = false
				break
		if all_ok:
			return true
	var ok := true
	for spec: Dictionary in COMMAND_OPS:
		var r := CommandOps.register(spec["op"], CommandOps.Route.BUBBLE, spec["required"])
		if not r:
			ok = false
	_ops_registered = ok
	return ok


func _init(plan: MissionGraph.Plan = null, vol: VoxelVolume = null, origin := Vector3i.ZERO, p_site_id := 1) -> void:
	register_command_ops()
	_volume = vol
	_origin = origin
	site_id = p_site_id
	if plan != null:
		bind_plan(plan, vol, origin, p_site_id)


func save_chunk_tag() -> String:
	return SAVE_CHUNK_TAG


func bind_plan(plan: MissionGraph.Plan, vol: VoxelVolume = null, origin := Vector3i.ZERO, p_site_id := -1) -> void:
	_volume = vol
	_origin = origin
	if p_site_id >= 0:
		site_id = p_site_id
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


# ---------- canonical Step 0 RealmRng rolls (ZERO unseeded RNG) ----------

func _roll_d20(stream_tag: String, seq: int) -> int:
	var tag_salt := RealmRng.hash_string(stream_tag) & 0x7FFFFFFF
	return RealmRng.draw_int_range(world_seed, tag_salt, RealmRng.STREAM_CNT_DUNGEON_PLAN, seq, 0, 1, 20)


func _roll_pct(stream_tag: String, seq: int) -> int:
	var tag_salt := RealmRng.hash_string(stream_tag) & 0x7FFFFFFF
	return RealmRng.draw_int_range(world_seed, tag_salt, RealmRng.STREAM_CNT_DUNGEON_PLAN, seq, 1, 0, 99)


# ---------- CommandBus / CommandOps BUBBLE execution ----------

func execute_command(cmd: GameCommand) -> Dictionary:
	if cmd == null:
		return {ok = false, error = "null_command"}
	var slot := cmd.slot
	var p: Dictionary = cmd.args
	match cmd.op:
		&"pickup_key":
			return pickup_key(slot, StringName(str(p.get("key_id", ""))))
		&"unlock_door":
			return unlock_with_key(slot, StringName(str(p.get("gate_id", ""))))
		&"lockpick_door":
			var fr := MissionGraph.Plan._dec_int(p.get("forced_roll", -1), -1)
			return attempt_lockpick(slot, StringName(str(p.get("gate_id", ""))), fr)
		&"detect_trap":
			var fr := MissionGraph.Plan._dec_int(p.get("forced_roll", -1), -1)
			return detect_trap(slot, StringName(str(p.get("trap_id", ""))), fr)
		&"disarm_trap":
			var fr := MissionGraph.Plan._dec_int(p.get("forced_roll", -1), -1)
			return disarm_trap(slot, StringName(str(p.get("trap_id", ""))), fr)
		&"trigger_trap":
			return trigger_trap(slot, StringName(str(p.get("trap_id", ""))))
		&"use_lever":
			return toggle_switch(slot, StringName(str(p.get("puzzle_id", ""))), StringName(str(p.get("switch_id", ""))))
		&"solve_puzzle":
			return solve_puzzle_all_switches(slot, StringName(str(p.get("puzzle_id", ""))))
		&"climb_ladder":
			var dir_sn := StringName(str(p.get("direction", "up")))
			return climb_ladder(slot, StringName(str(p.get("ladder_id", ""))), dir_sn)
		&"place_rope":
			return place_rope(slot, StringName(str(p.get("ladder_id", ""))))
		_:
			return {ok = false, error = "unsupported_dungeon_op:%s" % String(cmd.op)}


# ---------- per-slot player lifecycle (MULTIPLAYER_READY) ----------

func join_player(player_slot: int, opts: Dictionary = {}) -> Dictionary:
	if player_slot < 0 or player_slot >= SaveGame.SHARED_SECTION:
		return {ok = false, error = "invalid_slot"}
	if _players.has(player_slot):
		return {ok = false, error = "slot_already_active"}
	var start_pos := MissionGraph.Plan._dec_v3i(opts.get("pos", Vector3i.ZERO))
	var max_hp_v := maxi(1, MissionGraph.Plan._dec_int(opts.get("max_hp", 100), 100))
	var hp_v := clampi(MissionGraph.Plan._dec_int(opts.get("hp", max_hp_v), max_hp_v), 0, max_hp_v)
	_players[player_slot] = {
		player_slot = player_slot,
		hp = hp_v,
		max_hp = max_hp_v,
		lockpicking = MissionGraph.Plan._dec_int(opts.get("lockpicking", 6), 6),
		perception = MissionGraph.Plan._dec_int(opts.get("perception", 6), 6),
		disarm = MissionGraph.Plan._dec_int(opts.get("disarm", 6), 6),
		lockpicks = maxi(0, MissionGraph.Plan._dec_int(opts.get("lockpicks", 3), 3)),
		broken_picks = 0,
		ropes = maxi(0, MissionGraph.Plan._dec_int(opts.get("ropes", 1), 1)),
		keys = [],                  # Array[StringName] owned strictly by this slot
		statuses = [],              # Array[StringName] active statuses on this slot
		detected_traps = {},        # trap_id -> true (per-player perception knowledge)
		discovered_rooms = [],      # Array[StringName] discovered strictly by this slot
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


func mark_room_discovered(player_slot: int, room_id: StringName) -> Dictionary:
	if not _players.has(player_slot):
		return {ok = false, error = "slot_not_active"}
	var ps: Dictionary = _players[player_slot]
	var disc: Array = ps.discovered_rooms
	if not (room_id in disc):
		disc.append(room_id)
		disc.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return {ok = true, player_slot = player_slot, room_id = room_id}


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


func solve_puzzle_all_switches(player_slot: int, puzzle_id: StringName) -> Dictionary:
	if not _players.has(player_slot):
		return {ok = false, error = "slot_not_active"}
	if not _puzzles.has(puzzle_id):
		return {ok = false, error = "unknown_puzzle"}
	var pz: Dictionary = _puzzles[puzzle_id]
	var sws: Dictionary = pz.switches
	var sw_keys := sws.keys()
	sw_keys.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	var last_res := {ok = true, solved = bool(pz.solved), gate_id = pz.unlocks_gate}
	for swk: StringName in sw_keys:
		if not bool((sws[swk] as Dictionary).active):
			last_res = toggle_switch(player_slot, puzzle_id, swk)
			if bool(pz.solved):
				break
	return last_res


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


# ---------- Canonical Step 0 Hashing, Lossless $i64 Save/Load & SaveGame DUNG Chunk ----------

func slot_hash(player_slot: int) -> String:
	if not _players.has(player_slot):
		return "0000000000000000"
	return RealmRng.hash_variant(MissionGraph.Plan._enc_v(_players[player_slot])).substr(0, 16)


func state_hash() -> String:
	var snap := to_save_dict()
	return RealmRng.hash_variant(snap).substr(0, 16)


## Shared dungeon world state (SaveGame DUNG section 255 payload — ZERO player-private fields!).
func save_shared_dict() -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"site_id": site_id,
		"world_seed": world_seed,
		"tick": tick,
		"action_seq": _action_seq,
		"gates": MissionGraph.Plan._enc_v(_gates),
		"keys": MissionGraph.Plan._enc_v(_keys),
		"puzzles": MissionGraph.Plan._enc_v(_puzzles),
		"traps": MissionGraph.Plan._enc_v(_traps),
		"ladders": MissionGraph.Plan._enc_v(_ladders),
		"events": MissionGraph.Plan._enc_v(_events),
	}


## Per-player slot dungeon state (SaveGame DUNG slot section 0..254 payload — strictly per-slot!).
func to_slot_save_dict(player_slot: int, p_site_id := -1) -> Dictionary:
	var sid := site_id if p_site_id < 0 else p_site_id
	var enc_player: Dictionary = MissionGraph.Plan._enc_v(_players[player_slot]) if _players.has(player_slot) else {}
	return {
		"schema_version": SCHEMA_VERSION,
		"player_slot": player_slot,
		"site_id": sid,
		"player": enc_player,
	}


## Full lossless $i64-safe save dictionary (shared world state + all per-slot player states).
## Drops legacy decimal-string seed wrappers: `world_seed` and `site_id` are exact `int` values
## encoded losslessly via `RealmRng.canonical_json` / `SaveGame.encode_json_payload` (`$i64`).
func to_save_dict() -> Dictionary:
	var d := save_shared_dict()
	d["players"] = MissionGraph.Plan._enc_v(_players)
	return d


func save_snapshot(include_hash := true) -> Dictionary:
	var snap := to_save_dict()
	if include_hash:
		snap["state_hash"] = RealmRng.hash_variant(snap).substr(0, 16)
	return snap


func save_json() -> String:
	return RealmRng.canonical_json(save_snapshot(true))


## Builds SaveGame `DUNG` mixed-scope sections:
##   - Section 255 (`SaveGame.SHARED_SECTION`): per-site shared dungeon state (`sites[str(site_id)]`)
##   - Sections `0..254`: strictly per-slot player dungeon state (keyrings, detected traps, stats)
func to_dung_sections(p_site_id := -1) -> Array:
	var sid := site_id if p_site_id < 0 else p_site_id
	var shared_payload := {
		"schema_version": SCHEMA_VERSION,
		"sites": {
			str(sid): save_shared_dict(),
		},
	}
	var secs: Array = [SaveGame.slot_section(SaveGame.SHARED_SECTION, shared_payload)]
	for sl: int in active_slots():
		if sl >= 0 and sl < SaveGame.SHARED_SECTION:
			var slot_payload := {
				"schema_version": SCHEMA_VERSION,
				"player_slot": sl,
				"sites": {
					str(sid): MissionGraph.Plan._enc_v(_players[sl]),
				},
			}
			secs.append(SaveGame.slot_section(sl, slot_payload))
	return secs


## Builds a ready-to-write SaveGame Format-3 `DUNG` chunk (`SaveGame.make_sectioned_chunk`).
func to_dung_chunk(p_site_id := -1) -> Dictionary:
	return SaveGame.make_sectioned_chunk(SAVE_CHUNK_TAG, to_dung_sections(p_site_id))


## Hydrates shared world state from a `save_shared_dict()` payload (in-place).
func load_shared_dict(d: Dictionary) -> Dictionary:
	if not (d is Dictionary):
		return {ok = false, error = "invalid_shared_dict"}
	var ver_v: Variant = d.get("schema_version", null)
	if (ver_v is bool) or not (ver_v is int or (ver_v is float and is_finite(ver_v))) or int(ver_v) != SCHEMA_VERSION:
		return {ok = false, error = "bad_schema_version"}
	var parsed_seed := world_seed
	if d.has("world_seed"):
		var ws_v: Variant = d["world_seed"]
		if ws_v is bool:
			return {ok = false, error = "invalid_world_seed"}
		elif ws_v is int:
			parsed_seed = int(ws_v)
		elif ws_v is float and is_finite(ws_v) and ws_v == floor(ws_v):
			parsed_seed = int(ws_v)
		else:
			return {ok = false, error = "invalid_world_seed"}
	for req_d: String in ["gates", "keys", "puzzles", "traps", "ladders"]:
		if not d.has(req_d) or not (d[req_d] is Dictionary):
			return {ok = false, error = "malformed_snapshot:%s" % req_d}
	if not d.has("events") or not (d["events"] is Array):
		return {ok = false, error = "malformed_snapshot:events"}

	var new_gates := {}
	var raw_gates: Dictionary = d["gates"]
	for gk in raw_gates:
		if not (raw_gates[gk] is Dictionary):
			return {ok = false, error = "malformed_snapshot:gate_entry"}
		var g: Dictionary = raw_gates[gk]
		var gsn := StringName(str(gk))
		new_gates[gsn] = MissionGraph.Plan._dec_record(
			g,
			["id", "gate_kind", "room_a", "room_b", "required_key", "required_puzzle", "unlock_method"],
			["lock_tier", "pick_attempts", "unlocked_by"],
			["base"],
			["locked", "open"]
		)

	var new_keys := {}
	var raw_keys_map: Dictionary = d["keys"]
	for kk in raw_keys_map:
		if not (raw_keys_map[kk] is Dictionary):
			return {ok = false, error = "malformed_snapshot:key_entry"}
		var ky: Dictionary = raw_keys_map[kk]
		var ksn := StringName(str(kk))
		new_keys[ksn] = MissionGraph.Plan._dec_record(
			ky,
			["id", "room", "unlocks_gate"],
			["holder_slot"],
			["pos"],
			["picked_up"]
		)
		new_keys[ksn]["name"] = str(ky.get("name", String(ksn)))

	var new_puzzles := {}
	var raw_puzzles: Dictionary = d["puzzles"]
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
			sw_dec[swsn] = MissionGraph.Plan._dec_record(
				sw_d[swk],
				["id", "kind", "room"],
				["toggled_by"],
				["pos"],
				["active"]
			)
		var p_out := MissionGraph.Plan._dec_record(
			pz,
			["id", "kind", "room", "unlocks_gate"],
			["required_count"],
			[],
			["solved"]
		)
		p_out["switches"] = sw_dec
		new_puzzles[pzsn] = p_out

	var new_traps := {}
	var raw_traps: Dictionary = d["traps"]
	for trk in raw_traps:
		if not (raw_traps[trk] is Dictionary):
			return {ok = false, error = "malformed_snapshot:trap_entry"}
		var tr: Dictionary = raw_traps[trk]
		var trsn := StringName(str(trk))
		new_traps[trsn] = MissionGraph.Plan._dec_record(
			tr,
			["id", "kind", "room", "status", "matter_effect", "state"],
			["detect_dc", "disarm_dc", "damage", "trigger_count", "disarmed_by"],
			["pos"],
			["repeatable"]
		)

	var new_ladders := {}
	var raw_ladders: Dictionary = d["ladders"]
	for ldk in raw_ladders:
		if not (raw_ladders[ldk] is Dictionary):
			return {ok = false, error = "malformed_snapshot:ladder_entry"}
		var ld: Dictionary = raw_ladders[ldk]
		var ldsn := StringName(str(ldk))
		new_ladders[ldsn] = MissionGraph.Plan._dec_record(
			ld,
			["id", "kind", "room_a", "room_b"],
			["height"],
			["bottom_pos", "top_pos", "rail_pos", "facing", "climb_lo", "climb_hi"],
			["has_rope", "is_mezzanine"]
		)

	var new_events: Array = []
	for ev in (d["events"] as Array):
		if not (ev is Dictionary):
			return {ok = false, error = "malformed_snapshot:event_entry"}
		var evc := (ev as Dictionary).duplicate(true)
		evc["tick"] = MissionGraph.Plan._dec_int(evc.get("tick", 0), 0)
		evc["player_slot"] = MissionGraph.Plan._dec_int(evc.get("player_slot", -1), -1)
		evc["kind"] = StringName(str(evc.get("kind", "")))
		evc["target_id"] = StringName(str(evc.get("target_id", "")))
		new_events.append(evc)

	world_seed = parsed_seed
	if d.has("site_id") and not (d["site_id"] is bool):
		site_id = MissionGraph.Plan._dec_int(d["site_id"], site_id)
	tick = maxi(0, MissionGraph.Plan._dec_int(d.get("tick", 0), 0))
	_action_seq = maxi(0, MissionGraph.Plan._dec_int(d.get("action_seq", 0), 0))
	_gates = new_gates
	_keys = new_keys
	_puzzles = new_puzzles
	_traps = new_traps
	_ladders = new_ladders
	_events = new_events
	return {ok = true, error = ""}


static func _decode_player_entry(slot_i: int, rp: Dictionary) -> Dictionary:
	var raw_keys: Variant = rp.get("keys", [])
	var raw_statuses: Variant = rp.get("statuses", [])
	var raw_det: Variant = rp.get("detected_traps", {})
	var raw_disc: Variant = rp.get("discovered_rooms", [])
	if not (raw_keys is Array) or not (raw_statuses is Array) or not (raw_det is Dictionary) or not (raw_disc is Array):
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
	var disc_arr: Array = []
	for rm in (raw_disc as Array):
		disc_arr.append(StringName(str(rm)))
	return {
		ok = true,
		entry = {
			player_slot = slot_i,
			hp = MissionGraph.Plan._dec_int(rp.get("hp", 100), 100),
			max_hp = maxi(1, MissionGraph.Plan._dec_int(rp.get("max_hp", 100), 100)),
			lockpicking = MissionGraph.Plan._dec_int(rp.get("lockpicking", 6), 6),
			perception = MissionGraph.Plan._dec_int(rp.get("perception", 6), 6),
			disarm = MissionGraph.Plan._dec_int(rp.get("disarm", 6), 6),
			lockpicks = maxi(0, MissionGraph.Plan._dec_int(rp.get("lockpicks", 3), 3)),
			broken_picks = maxi(0, MissionGraph.Plan._dec_int(rp.get("broken_picks", 0), 0)),
			ropes = maxi(0, MissionGraph.Plan._dec_int(rp.get("ropes", 1), 1)),
			keys = keys_arr,
			statuses = st_arr,
			detected_traps = det_map,
			discovered_rooms = disc_arr,
			pos = MissionGraph.Plan._dec_v3i(rp.get("pos", [0, 0, 0])),
			climbs = maxi(0, MissionGraph.Plan._dec_int(rp.get("climbs", 0), 0)),
			noise_emitted = maxi(0, MissionGraph.Plan._dec_int(rp.get("noise_emitted", 0), 0)),
			traps_triggered = maxi(0, MissionGraph.Plan._dec_int(rp.get("traps_triggered", 0), 0)),
			traps_disarmed = maxi(0, MissionGraph.Plan._dec_int(rp.get("traps_disarmed", 0), 0)),
			gates_unlocked = maxi(0, MissionGraph.Plan._dec_int(rp.get("gates_unlocked", 0), 0)),
		},
	}


func from_slot_save_dict(player_slot: int, d: Dictionary, p_site_id := -1) -> Dictionary:
	if player_slot < 0 or player_slot >= SaveGame.SHARED_SECTION:
		return {ok = false, error = "invalid_slot"}
	if not (d is Dictionary):
		return {ok = false, error = "invalid_slot_dict"}
	var rp: Variant = null
	var sid := site_id if p_site_id < 0 else p_site_id
	if d.has("sites") and d["sites"] is Dictionary:
		var sites_d: Dictionary = d["sites"]
		var sk := str(sid)
		if sites_d.has(sk) and sites_d[sk] is Dictionary:
			rp = sites_d[sk]
		else:
			return {ok = true, error = ""}
	elif d.has("player") and d["player"] is Dictionary:
		rp = d["player"]
	else:
		rp = d
	if not (rp is Dictionary) or (rp as Dictionary).is_empty():
		return {ok = true, error = ""}
	var dec := _decode_player_entry(player_slot, rp as Dictionary)
	if not bool(dec["ok"]):
		return dec
	_players[player_slot] = dec["entry"]
	return {ok = true, error = ""}


## In-place restore from a full `to_save_dict()` or `save_snapshot()` dictionary.
func from_save_dict(d: Dictionary, require_checksum := false) -> Dictionary:
	if not (d is Dictionary):
		return {ok = false, error = "invalid_snapshot"}
	if require_checksum or d.has("state_hash"):
		var sh_v: Variant = d.get("state_hash", null)
		if not (sh_v is String) or (sh_v as String).strip_edges().is_empty():
			return {ok = false, error = "missing_checksum"}
		var expected_hash: String = sh_v
		var verify_copy := d.duplicate(true)
		verify_copy.erase("state_hash")
		var actual_hash := RealmRng.hash_variant(verify_copy).substr(0, 16)
		if actual_hash != expected_hash:
			return {ok = false, error = "checksum_mismatch", expected = expected_hash, actual = actual_hash}
	if not d.has("players") or not (d["players"] is Dictionary):
		return {ok = false, error = "malformed_snapshot:players"}

	var new_players := {}
	var raw_p: Dictionary = d["players"]
	for pk in raw_p:
		var pk_s := str(pk).strip_edges()
		if not pk_s.is_valid_int():
			return {ok = false, error = "malformed_snapshot:player_slot"}
		var slot_i := pk_s.to_int()
		if slot_i < 0 or slot_i >= SaveGame.SHARED_SECTION:
			return {ok = false, error = "malformed_snapshot:negative_slot"}
		if not (raw_p[pk] is Dictionary):
			return {ok = false, error = "malformed_snapshot:player_entry"}
		var dec := _decode_player_entry(slot_i, raw_p[pk] as Dictionary)
		if not bool(dec["ok"]):
			return dec
		new_players[slot_i] = dec["entry"]

	var sh_res := load_shared_dict(d)
	if not bool(sh_res["ok"]):
		return sh_res
	_players = new_players
	return {ok = true, error = "", state_hash = state_hash()}


static func load_snapshot(plan: MissionGraph.Plan, snap_v: Variant, vol: VoxelVolume = null, origin := Vector3i.ZERO) -> Dictionary:
	if plan == null:
		return {ok = false, error = "null_plan"}
	if not (snap_v is Dictionary):
		return {ok = false, error = "invalid_snapshot"}
	var m := DungeonMechanics.new(plan, vol, origin)
	var res := m.from_save_dict(snap_v as Dictionary, true)
	if not bool(res["ok"]):
		return res
	return {ok = true, mechanics = m, state_hash = m.state_hash()}


static func load_json(plan: MissionGraph.Plan, raw_json: String, vol: VoxelVolume = null, origin := Vector3i.ZERO) -> Dictionary:
	var parsed_res := RealmRng.parse_json_safe(raw_json)
	if not bool(parsed_res["ok"]):
		return {ok = false, error = "invalid_json"}
	var parsed: Variant = parsed_res["value"]
	if not (parsed is Dictionary):
		return {ok = false, error = "invalid_json"}
	return load_snapshot(plan, parsed as Dictionary, vol, origin)


## Restores a `DungeonMechanics` instance from a decoded SaveGame `DUNG` chunk OR parsed Format-3 envelope!
static func from_dung_chunk(
	plan: MissionGraph.Plan,
	chunk_or_env: Dictionary,
	p_site_id := 1,
	vol: VoxelVolume = null,
	origin := Vector3i.ZERO
) -> Dictionary:
	if plan == null:
		return {ok = false, error = "null_plan"}
	if not (chunk_or_env is Dictionary):
		return {ok = false, error = "invalid_dung_chunk"}
	var chunk: Dictionary = chunk_or_env
	if chunk_or_env.has("chunks_by_tag") and chunk_or_env["chunks_by_tag"] is Dictionary:
		var cbt: Dictionary = chunk_or_env["chunks_by_tag"]
		if not cbt.has(SAVE_CHUNK_TAG):
			return {ok = false, error = "missing_DUNG_chunk"}
		chunk = cbt[SAVE_CHUNK_TAG]

	var decoded_map := {}
	if chunk.has("decoded_sections") and chunk["decoded_sections"] is Dictionary:
		decoded_map = chunk["decoded_sections"]
	elif chunk.has("sections") and chunk["sections"] is Array:
		for sec: Dictionary in (chunk["sections"] as Array):
			var dec := SaveGame.decode_json_payload(sec.get("payload", PackedByteArray()))
			if not bool(dec["ok"]):
				return {ok = false, error = "DUNG_section_decode:%s" % dec["error"]}
			decoded_map[str(int(sec["key"]))] = dec["value"]
	elif chunk.has("payload") and chunk["payload"] is PackedByteArray:
		var unp := SaveGame.unpack_sections(chunk["payload"] as PackedByteArray)
		if not bool(unp["ok"]):
			return {ok = false, error = "DUNG_unpack:%s" % unp["error"]}
		for sec: Dictionary in (unp["sections"] as Array):
			var dec := SaveGame.decode_json_payload(sec.get("payload", PackedByteArray()))
			if not bool(dec["ok"]):
				return {ok = false, error = "DUNG_section_decode:%s" % dec["error"]}
			decoded_map[str(int(sec["key"]))] = dec["value"]
	else:
		return {ok = false, error = "DUNG_missing_sections"}

	var m := DungeonMechanics.new(plan, vol, origin, p_site_id)
	var shared_key := str(SaveGame.SHARED_SECTION)
	if not decoded_map.has(shared_key) or not (decoded_map[shared_key] is Dictionary):
		return {ok = false, error = "DUNG_missing_shared_section_255"}
	var shared_sec: Dictionary = decoded_map[shared_key]
	var site_shared: Dictionary = shared_sec
	if shared_sec.has("sites") and shared_sec["sites"] is Dictionary:
		var sites_d: Dictionary = shared_sec["sites"]
		var sk := str(p_site_id)
		if not sites_d.has(sk) or not (sites_d[sk] is Dictionary):
			return {ok = false, error = "DUNG_missing_site:%s" % sk}
		site_shared = sites_d[sk]
	var sh_res := m.load_shared_dict(site_shared)
	if not bool(sh_res["ok"]):
		return sh_res

	m._players.clear()
	for sk in decoded_map.keys():
		var sks := String(sk)
		if sks == shared_key or not sks.is_valid_int():
			continue
		var sl := sks.to_int()
		if sl < 0 or sl >= SaveGame.SHARED_SECTION:
			continue
		if decoded_map[sk] is Dictionary:
			var sl_res := m.from_slot_save_dict(sl, decoded_map[sk] as Dictionary, p_site_id)
			if not bool(sl_res["ok"]):
				return sl_res
	return {ok = true, mechanics = m, state_hash = m.state_hash(), error = ""}
