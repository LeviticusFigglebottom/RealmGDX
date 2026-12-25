class_name CoopSessionClient
extends RefCounted
## Deterministic Co-op Multiplayer Client driving a local `GameSession` + `PlayerSlots`
## + `CommandBus` + live C++ `Chronicle` + `SaveGame` Format-3 `.rlmsav` over `NetWire`
## & `LoopbackTransport` (`docs/MULTIPLAYER_READY.md`, `SIM_CONTRACT` §15.3 / §20).
##
## Features:
##   - `HELLO` -> `WELCOME` handshake supporting both tick-0 genesis join and mid-epoch late join
##   - Chunked CRC-verified Format-3 `.rlmsav` snapshot reassembly + SHA-256 verification + queued
##     post-snapshot `CMD_BATCH` / `DLT2_SYNC` catch-up to bit-identical parity
##   - Real-time per-tick `TICK_ACK` SHA-256 reporting + `DESYNC_REPORT` automatic resync recovery
##   - Independent per-player `ClientPrefsStore` (`MULTIPLAYER_READY` Rule 10) with host-pref read-only guard
##   - Explicit test-only 1-bit tamper hook (`inject_state_tamper_for_test`) for negative-control verification
##   - ZERO player singletons, ZERO raw RNG, ZERO `var_to_bytes`.

var peer_id: int = 1
var transport: LoopbackTransport
var scratch_dir: String = ""
var display_name: String = "Co-op Peer"
var culture: String = "hearthfolk"
var threads: int = 2

var assigned_slot: int = -1
var connected: bool = false
var ready: bool = true
var sync_state: String = "DISCONNECTED"   # DISCONNECTED | HANDSHAKE | SNAPSHOT_XFER | SYNCED | RESYNCING
var invite_code: String = ""
var world_seed: int = 0
var world_id: String = ""
var preset_name: String = "old_empire"
var config_overrides: Dictionary = {}
var spawn_settlement_id: int = 0
var roster: Array[Dictionary] = []

var session: GameSession = null
var sim: CoopSimState = null
var prefs: ClientPrefsStore = null

var _tx_seq: int = 0
var _rx_seq: int = 0
var _local_cmd_seq: int = 0
var _buffered_batches: Dictionary = {}     # tick (int) -> CMD_BATCH meta Dictionary
var _buffered_dlt2: Dictionary = {}        # tick (int) -> unpacked DLT2 delta Dictionary
var _digest_by_tick: Dictionary = {}       # tick (int) -> SHA-256 hex (for verifying late retransmitted DLT2 frames)
var _snapshot_rx: Dictionary = {}          # active chunked Format-3 .rlmsav reassembly state
var _completed_transfer_ids: Dictionary = {} # transfer_id (int) -> true (guards jittered out-of-order DESYNC_REPORT)

var dlt2_frames_verified: int = 0
var dlt2_hash_matches: int = 0
var snapshots_applied: int = 0
var snapshot_history: Array[Dictionary] = []
var desync_reports: Array[Dictionary] = []
var bad_frames_rejected: int = 0
var last_error: String = ""


func _init(
	p_peer_id: int,
	p_transport: LoopbackTransport,
	p_scratch_dir: String,
	p_display_name: String = "",
	p_culture: String = "hearthfolk",
	p_threads: int = 2
) -> void:
	peer_id = p_peer_id
	transport = p_transport
	scratch_dir = p_scratch_dir
	display_name = p_display_name if p_display_name != "" else ("Peer %d" % p_peer_id)
	culture = p_culture
	threads = p_threads
	DirAccess.make_dir_recursive_absolute(scratch_dir)
	sim = CoopSimState.new()
	CoopSimState.ensure_ops_registered()
	prefs = ClientPrefsStore.new(true, "", scratch_dir.path_join("prefs_peer_%d" % peer_id))
	transport.register_peer(peer_id, display_name)


func coop_tick() -> int:
	return sim.coop_tick


func state_digest() -> String:
	return sim.last_state_digest


func chronicle_hash() -> String:
	return sim.last_chronicle_hash


func actor_person_id() -> int:
	if session == null or assigned_slot < 0:
		return 0
	return session.slots.person_of(assigned_slot)


## Sets a local per-player preference on this peer's independent ClientPrefsStore (Rule 10).
## Remote clients are strictly blocked from mutating `host`-scoped preferences (`code == "host_only"`).
func set_local_pref(key: String, value: Variant) -> Dictionary:
	var slot_key := assigned_slot if assigned_slot >= 0 else peer_id
	return prefs.set_pref(slot_key, key, value, true, false)


func get_local_pref(key: String) -> Variant:
	var slot_key := assigned_slot if assigned_slot >= 0 else peer_id
	return prefs.get_pref(slot_key, key)


func _apply_host_prefs_authoritative(host_prefs: Dictionary) -> void:
	for k in host_prefs.keys():
		var ks := String(k)
		if prefs.has_pref(ks):
			prefs.set_host_pref(ks, host_prefs[k], true)


func _send_to_host(kind: int, sender_slot: int, meta: Dictionary, blob: PackedByteArray = PackedByteArray(), reliable: bool = true) -> bool:
	_tx_seq += 1
	var packed := NetWire.pack_frame(kind, sender_slot, _tx_seq, _rx_seq, sim.coop_tick, meta, blob)
	if not bool(packed["ok"]):
		last_error = String(packed["error"])
		return false
	return transport.send_frame(peer_id, LoopbackTransport.HOST_PEER_ID, packed["bytes"], reliable) > 0


## Initiates `HELLO` handshake to join the authoritative host session.
func connect_to_host(want_slot: int = -1) -> bool:
	sync_state = "HANDSHAKE"
	return _send_to_host(NetWire.Kind.HELLO, NetWire.UNASSIGNED_SLOT, {
		"protocol": NetWire.PROTOCOL_TAG,
		"peer_id": peer_id,
		"display_name": display_name,
		"culture": culture,
		"want_slot": want_slot,
	}, PackedByteArray(), true)


## Submits a validated float-free GameCommand for this client's assigned slot over `LoopbackTransport`.
func submit_command(op: StringName, args: Dictionary = {}) -> Dictionary:
	if not connected or assigned_slot < 0 or session == null:
		return {"ok": false, "code": "not_connected", "error": "client not joined to a live session"}
	var actor_id := session.slots.person_of(assigned_slot)
	if actor_id == 0:
		return {"ok": false, "code": "no_actor", "error": "slot %d actor not yet spawned" % assigned_slot}
	var next_seq := _local_cmd_seq + 1
	var cmd := GameCommand.make(actor_id, op, args.duplicate(true), assigned_slot, next_seq)
	var packed := NetWire.pack_command_dict(cmd)
	if not bool(packed["ok"]):
		return packed
	var arg_err := CommandOps.check_args(cmd.op, cmd.args)
	if arg_err != "":
		return {"ok": false, "code": "bad_args", "error": arg_err}
	_local_cmd_seq = next_seq
	var sent := _send_to_host(NetWire.Kind.CMD_BATCH, assigned_slot, {
		"slot": assigned_slot,
		"commands": [packed["value"]],
	}, PackedByteArray(), true)
	return {"ok": sent, "code": "" if sent else "send_failed", "error": "" if sent else "transport send failed", "seq": next_seq}


## Negative-control helper: crafts and sends a spoofed CMD_BATCH claiming another slot/actor_id.
func send_spoofed_command_for_test(claimed_slot: int, claimed_actor_id: int, op: StringName, args: Dictionary = {}, spoof_header_slot: int = -1) -> bool:
	var hdr_slot := spoof_header_slot if spoof_header_slot >= 0 else assigned_slot
	var cmd := GameCommand.make(claimed_actor_id, op, args.duplicate(true), claimed_slot, _local_cmd_seq + 1)
	var packed := NetWire.pack_command_dict(cmd)
	if not bool(packed["ok"]):
		return false
	return _send_to_host(NetWire.Kind.CMD_BATCH, hdr_slot, {
		"slot": claimed_slot,
		"commands": [packed["value"]],
	}, PackedByteArray(), true)


func send_heartbeat(p_ready: bool = true) -> bool:
	ready = p_ready
	if assigned_slot < 0:
		return false
	return _send_to_host(NetWire.Kind.HEARTBEAT, assigned_slot, {
		"slot": assigned_slot,
		"ready": ready,
		"coop_tick": sim.coop_tick,
	}, PackedByteArray(), false)


func send_leave() -> bool:
	if assigned_slot < 0:
		return false
	var ok := _send_to_host(NetWire.Kind.LEAVE, assigned_slot, {"slot": assigned_slot}, PackedByteArray(), true)
	connected = false
	sync_state = "DISCONNECTED"
	return ok


## Negative-control helper: flips 1 bit in this client's deterministic bubble state so the next
## `TICK_ACK` triggers immediate Host `DESYNC_REPORT` detection and automatic Format-3 snapshot resync!
func inject_state_tamper_for_test() -> Dictionary:
	if assigned_slot < 0 or session == null:
		return {"ok": false, "error": "client not synced"}
	var sk := str(assigned_slot)
	if not sim.actors.has(sk):
		return {"ok": false, "error": "actor slot %d missing" % assigned_slot}
	var before_digest := sim.last_state_digest
	var rec: Dictionary = sim.actors[sk]
	rec["x_mm"] = int(rec["x_mm"]) ^ 1
	sim.last_state_digest = sim.compute_state_digest(session)
	return {
		"ok": true,
		"tick": sim.coop_tick,
		"before_digest": before_digest,
		"tampered_digest": sim.last_state_digest,
	}


## Polls LoopbackTransport inbox, validates incoming frames, reassembles snapshots, applies ticks, and sends TICK_ACK.
func poll_network() -> int:
	var inbox := transport.poll_inbox(peer_id)
	var processed := 0
	for pkt: Dictionary in inbox:
		var raw: PackedByteArray = pkt["bytes"]
		var u := NetWire.unpack_frame(raw)
		if not bool(u["ok"]):
			bad_frames_rejected += 1
			last_error = String(u["error"])
			continue
		var frame: Dictionary = u["frame"]
		_rx_seq = maxi(_rx_seq, int(frame["seq"]))
		processed += 1

		match int(frame["kind"]):
			NetWire.Kind.WELCOME:
				_handle_welcome(frame)
			NetWire.Kind.CMD_BATCH:
				_handle_host_cmd_batch(frame)
			NetWire.Kind.DLT2_SYNC:
				_handle_dlt2_sync(frame)
			NetWire.Kind.SNAPSHOT_CHUNK:
				_handle_snapshot_chunk(frame)
			NetWire.Kind.DESYNC_REPORT:
				_handle_desync_report(frame)
	_drain_ready_ticks()
	return processed


func _handle_welcome(frame: Dictionary) -> void:
	var meta: Dictionary = frame["meta"]
	assigned_slot = int(meta.get("assigned_slot", -1))
	world_seed = int(meta.get("world_seed", 0))
	world_id = String(meta.get("world_id", ""))
	preset_name = String(meta.get("preset_name", "old_empire"))
	config_overrides = (meta.get("config_overrides", {}) as Dictionary).duplicate(true)
	spawn_settlement_id = int(meta.get("spawn_settlement_id", 0))
	invite_code = String(meta.get("invite_code", ""))
	if meta.get("host_prefs") is Dictionary:
		_apply_host_prefs_authoritative(meta["host_prefs"] as Dictionary)
	roster.clear()
	if meta.get("roster") is Array:
		for r_v in (meta["roster"] as Array):
			if r_v is Dictionary:
				roster.append((r_v as Dictionary).duplicate(true))

	session = GameSession.new(world_seed, world_id)
	session.set_threads(threads)
	sim.reset_state()
	connected = true

	var join_mode := String(meta.get("join_mode", "genesis"))
	if join_mode == "genesis":
		var cw := session.create_world(world_seed, preset_name, config_overrides)
		if bool(cw["ok"]):
			sim.bind_session(session)
			sync_state = "SYNCED"
		else:
			last_error = String(cw["error"])
			sync_state = "DISCONNECTED"
	else:
		# Mid-epoch late join: wait for chunked Format-3 .rlmsav snapshot
		var tid := int(meta.get("transfer_id", 0))
		_init_snapshot_rx(
			tid,
			int(meta.get("snapshot_tick", 0)),
			String(meta.get("snapshot_sha256", "")),
			int(meta.get("snapshot_total_bytes", 0)),
			int(meta.get("chunk_count", 0)),
			"late_join"
		)
		sync_state = "SNAPSHOT_XFER"


func _init_snapshot_rx(
	transfer_id: int,
	snap_tick: int,
	expected_sha256: String,
	total_bytes: int,
	chunk_count: int,
	reason: String
) -> void:
	if _snapshot_rx.has("transfer_id") and int(_snapshot_rx["transfer_id"]) == transfer_id:
		# Already started receiving chunks before WELCOME/DESYNC_REPORT arrived (jitter reordering!)
		_snapshot_rx["snapshot_tick"] = snap_tick
		_snapshot_rx["expected_sha256"] = expected_sha256
		_snapshot_rx["total_bytes"] = total_bytes
		_snapshot_rx["chunk_count"] = chunk_count
		_snapshot_rx["reason"] = reason
		_try_complete_snapshot_rx()
		return
	_snapshot_rx = {
		"transfer_id": transfer_id,
		"snapshot_tick": snap_tick,
		"expected_sha256": expected_sha256,
		"total_bytes": total_bytes,
		"chunk_count": chunk_count,
		"reason": reason,
		"chunks": {},
		"bytes_received": 0,
	}


func _handle_snapshot_chunk(frame: Dictionary) -> void:
	var meta: Dictionary = frame["meta"]
	var blob: PackedByteArray = frame["blob"]
	var tid := int(meta.get("transfer_id", 0))
	var idx := int(meta.get("chunk_index", -1))
	var cnt := int(meta.get("chunk_count", 0))
	var want_crc := int(meta.get("chunk_crc32", 0))
	if tid <= 0 or idx < 0 or idx >= cnt:
		bad_frames_rejected += 1
		return
	if _completed_transfer_ids.has(tid):
		return
	if SaveGame.crc32(blob) != want_crc:
		bad_frames_rejected += 1
		return

	if _snapshot_rx.is_empty() or int(_snapshot_rx.get("transfer_id", -1)) != tid:
		# Chunk may arrive before WELCOME/DESYNC_REPORT under jitter! Pre-initialize cleanly.
		_snapshot_rx = {
			"transfer_id": tid,
			"snapshot_tick": int(meta.get("snapshot_tick", 0)),
			"expected_sha256": String(meta.get("snapshot_sha256", "")),
			"total_bytes": int(meta.get("total_bytes", 0)),
			"chunk_count": cnt,
			"reason": String(meta.get("reason", "snapshot")),
			"chunks": {},
			"bytes_received": 0,
		}
		if sync_state != "RESYNCING":
			sync_state = "SNAPSHOT_XFER"

	var chunks: Dictionary = _snapshot_rx["chunks"]
	if not chunks.has(idx):
		chunks[idx] = blob
		_snapshot_rx["bytes_received"] = int(_snapshot_rx["bytes_received"]) + blob.size()
	_try_complete_snapshot_rx()


func _try_complete_snapshot_rx() -> void:
	if _snapshot_rx.is_empty():
		return
	var cnt := int(_snapshot_rx.get("chunk_count", 0))
	var chunks: Dictionary = _snapshot_rx.get("chunks", {})
	if cnt <= 0 or chunks.size() < cnt:
		return
	if session == null:
		# Wait until WELCOME creates the GameSession container
		return

	var full := PackedByteArray()
	for idx in cnt:
		if not chunks.has(idx):
			return
		full.append_array(chunks[idx] as PackedByteArray)

	var want_total := int(_snapshot_rx.get("total_bytes", 0))
	var want_sha := String(_snapshot_rx.get("expected_sha256", ""))
	if want_total > 0 and full.size() != want_total:
		bad_frames_rejected += 1
		last_error = "reassembled snapshot size %d != expected %d" % [full.size(), want_total]
		return
	var actual_sha := NetWire.sha256_bytes(full)
	if want_sha != "" and actual_sha != want_sha:
		bad_frames_rejected += 1
		last_error = "reassembled snapshot SHA-256 mismatch"
		return

	var res := sim.restore_v3_snapshot_bytes(session, full, scratch_dir)
	if not bool(res["ok"]):
		last_error = String(res["error"])
		return

	# Sync local outbound command seq to authoritative slot bus_seq
	if assigned_slot >= 0:
		var arec := sim.get_actor_state(assigned_slot)
		_local_cmd_seq = int(arec.get("bus_seq", _local_cmd_seq))

	var snap_tick := sim.coop_tick
	_digest_by_tick[snap_tick] = sim.last_state_digest
	var done_tid := int(_snapshot_rx["transfer_id"])
	_completed_transfer_ids[done_tid] = true
	snapshots_applied += 1
	snapshot_history.append({
		"transfer_id": done_tid,
		"reason": String(_snapshot_rx["reason"]),
		"snapshot_tick": snap_tick,
		"total_bytes": full.size(),
		"chunk_count": cnt,
		"sha256": actual_sha,
		"restored_digest": sim.last_state_digest,
	})
	_snapshot_rx.clear()
	sync_state = "SYNCED"

	# Discard stale buffered batches <= snapshot_tick; keep post-snapshot batches for catch-up!
	var stale_ticks: Array[int] = []
	for t_v in _buffered_batches.keys():
		if int(t_v) <= snap_tick:
			stale_ticks.append(int(t_v))
	for st: int in stale_ticks:
		_buffered_batches.erase(st)
		_buffered_dlt2.erase(st)

	# Send immediate TICK_ACK for restored snapshot tick, then drain any queued post-snapshot ticks!
	_send_tick_ack()
	_drain_ready_ticks()


func _handle_desync_report(frame: Dictionary) -> void:
	var meta: Dictionary = frame["meta"]
	desync_reports.append(meta.duplicate(true))
	var tid := int(meta.get("transfer_id", 0))
	if tid > 0 and _completed_transfer_ids.has(tid):
		return
	sync_state = "RESYNCING"
	if tid > 0:
		_init_snapshot_rx(
			tid,
			int(meta.get("resync_tick", 0)),
			String(meta.get("snapshot_sha256", "")),
			int(meta.get("snapshot_total_bytes", 0)),
			int(meta.get("chunk_count", 0)),
			"desync_resync"
		)


func _handle_host_cmd_batch(frame: Dictionary) -> void:
	var meta: Dictionary = frame["meta"]
	var tick := int(meta.get("tick", frame["sim_tick"]))
	if tick <= sim.coop_tick and sync_state == "SYNCED":
		return
	_buffered_batches[tick] = meta.duplicate(true)


func _handle_dlt2_sync(frame: Dictionary) -> void:
	var meta: Dictionary = frame["meta"]
	var blob: PackedByteArray = frame["blob"]
	var tick := int(meta.get("tick", frame["sim_tick"]))
	if not blob.is_empty():
		var u := NetWire.unpack_dlt2_bytes(blob)
		if not bool(u["ok"]):
			bad_frames_rejected += 1
			last_error = String(u["error"])
			return
		dlt2_frames_verified += 1
		var delta: Dictionary = u["delta"]
		if _digest_by_tick.has(tick):
			if int(delta["target_hash"]) == NetWire.digest_to_u64(String(_digest_by_tick[tick])):
				dlt2_hash_matches += 1
		else:
			_buffered_dlt2[tick] = delta


func _drain_ready_ticks() -> void:
	if sync_state != "SYNCED" or session == null or not session.is_chronicle_ready():
		return
	var next_t := sim.coop_tick + 1
	while _buffered_batches.has(next_t):
		var meta: Dictionary = _buffered_batches[next_t]
		_buffered_batches.erase(next_t)
		var tick_ops: Array = meta.get("tick_ops", [])
		var cmds: Array = meta.get("commands", [])
		var res := sim.execute_lockstep_tick(session, next_t, tick_ops, cmds, false)
		if not bool(res["ok"]):
			last_error = String(res["error"])
			break
		_digest_by_tick[next_t] = sim.last_state_digest
		if _buffered_dlt2.has(next_t):
			var delta: Dictionary = _buffered_dlt2[next_t]
			_buffered_dlt2.erase(next_t)
			if int(delta["target_hash"]) == NetWire.digest_to_u64(sim.last_state_digest):
				dlt2_hash_matches += 1
		_send_tick_ack()
		next_t = sim.coop_tick + 1


func _send_tick_ack() -> void:
	if assigned_slot < 0:
		return
	_send_to_host(NetWire.Kind.TICK_ACK, assigned_slot, {
		"slot": assigned_slot,
		"tick": sim.coop_tick,
		"state_digest": sim.last_state_digest,
		"chronicle_hash": sim.last_chronicle_hash,
	}, PackedByteArray(), true)


func emit_tick_ack_now() -> void:
	_send_tick_ack()
