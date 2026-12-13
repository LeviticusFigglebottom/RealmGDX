class_name CoopSessionHost
extends RefCounted
## Authoritative Co-op Multiplayer Host driving real `GameSession` + `PlayerSlots` + `CommandBus`
## + live C++ `Chronicle` + `SaveGame` Format-3 `.rlmsav` over `NetWire` & `LoopbackTransport`
## (`docs/MULTIPLAYER_READY.md`, `SIM_CONTRACT` §15.3 / §20).
##
## Responsibilities:
##   - Authoritative 2..4 player slot allocation (`0..3`, Host = slot 0)
##   - Anti-spoof verification on every incoming remote frame (`NetWire.validate_sender_slot`)
##   - Deterministic canonical command batching sorted by `(slot, client_seq, actor_id)` ->
##     100% arrival-order invariant across jittered/reordered links
##   - Per-tick `CMD_BATCH` + `SIM_CONTRACT §20.5` `DLT2_SYNC` broadcast
##   - Mid-epoch late-join via chunked CRC-verified Format-3 `.rlmsav` snapshot transfer + live catch-up
##   - Real-time SHA-256 `TICK_ACK` desync detector -> `DESYNC_REPORT` + automatic snapshot resync
##   - Authoritative world config & host `ClientPrefsStore` policies while keeping per-player prefs isolated
##   - ZERO player singletons, ZERO raw RNG, ZERO `var_to_bytes`.

const MAX_SLOTS := 4
const HOST_SLOT := 0

var transport: LoopbackTransport
var scratch_dir: String = ""
var world_seed: int = 1337
var preset_name: String = "old_empire"
var config_overrides: Dictionary = {}
var host_display_name: String = "Warden Aldric"
var host_culture: String = "imperial"
var invite_code: String = ""
var max_slots: int = MAX_SLOTS

var session: GameSession = null
var sim: CoopSimState = null
var prefs: ClientPrefsStore = null
var spawn_settlement_id: int = 0

var peers: Dictionary = {}              # peer_id (int) -> peer info Dictionary
var _peer_to_slot: Dictionary = {}      # peer_id (int) -> assigned slot (int)
var _slot_to_peer: Dictionary = {}      # slot (int) -> peer_id (int)
var _tx_seq: Dictionary = {}            # to_peer (int) -> monotonic packet seq
var _rx_seq: Dictionary = {}            # from_peer (int) -> last received packet seq
var _local_cmd_seq: int = 0
var _next_transfer_id: int = 1

var _pending_tick_ops: Array[Dictionary] = []
var _pending_slot_cmds: Dictionary = {}     # slot (int) -> {client_seq: cmd_dict}
var _last_dispatched_seq: Dictionary = {}   # slot (int) -> int
var _pending_snapshot_joins: Array[Dictionary] = []

var _digest_by_tick: Dictionary = {}        # tick (int) -> SHA-256 hex
var _chron_hash_by_tick: Dictionary = {}    # tick (int) -> Chronicle 0x.. hex
var sync_timeline: Array[Dictionary] = []   # deterministic audit log for telemetry / showcase
var desync_reports: Array[Dictionary] = []
var security_log: Array[Dictionary] = []
var hostile_packets_rejected: int = 0
var spoof_attempts_blocked: int = 0
var snapshots_sent: int = 0
var snapshot_transfers: Array[Dictionary] = []


func _init(
	p_transport: LoopbackTransport,
	p_scratch_dir: String,
	p_seed: int = 1337,
	p_preset: String = "old_empire",
	p_overrides: Dictionary = {}
) -> void:
	transport = p_transport
	scratch_dir = p_scratch_dir
	world_seed = p_seed
	preset_name = p_preset
	config_overrides = p_overrides.duplicate(true)
	if not config_overrides.has("world.size"):
		config_overrides["world.size"] = "small"
	sim = CoopSimState.new()
	CoopSimState.ensure_ops_registered()
	transport.register_peer(LoopbackTransport.HOST_PEER_ID, "Host")
	invite_code = "RLM-%s" % RealmRng.to_hex64(RealmRng.draw_u64(world_seed, 0, RealmRng.STREAM_SYS_ID_SALT, 1, 0)).substr(0, 8).to_upper()


func boot_world(p_display_name: String = "Warden Aldric", p_culture: String = "imperial", threads: int = 2) -> Dictionary:
	host_display_name = p_display_name
	host_culture = p_culture
	DirAccess.make_dir_recursive_absolute(scratch_dir)
	prefs = ClientPrefsStore.new(true, "", scratch_dir.path_join("prefs_host"))
	session = GameSession.new(world_seed, "coop-%s" % RealmRng.to_hex64(world_seed).substr(0, 8))
	session.set_threads(threads)
	var cw := session.create_world(world_seed, preset_name, config_overrides)
	if not bool(cw["ok"]):
		return cw

	var setls: Array = session.chronicle.call(&"get_settlements")
	spawn_settlement_id = int((setls[0] as Dictionary)["id"]) if not setls.is_empty() else 0
	sim.reset_state()
	sim.bind_session(session)

	# Register Host as peer 0, slot 0
	_peer_to_slot[LoopbackTransport.HOST_PEER_ID] = HOST_SLOT
	_slot_to_peer[HOST_SLOT] = LoopbackTransport.HOST_PEER_ID
	_last_dispatched_seq[HOST_SLOT] = 0
	_pending_slot_cmds[HOST_SLOT] = {}
	peers[LoopbackTransport.HOST_PEER_ID] = {
		"peer_id": LoopbackTransport.HOST_PEER_ID,
		"slot": HOST_SLOT,
		"display_name": host_display_name,
		"culture": host_culture,
		"is_host": true,
		"ready": true,
		"connected": true,
		"sync_state": "SYNCED",
		"last_acked_tick": 0,
		"last_acked_digest": "",
		"resync_count": 0,
		"active_resync_tid": 0,
		"resync_target_tick": 0,
		"joined_mode": "host",
	}
	_pending_tick_ops.append({
		"op": "join_slot",
		"slot": HOST_SLOT,
		"settlement_id": spawn_settlement_id,
		"adopt_person": 0,
		"display_name": host_display_name,
		"culture": host_culture,
	})
	return {"ok": true, "error": "", "settlement_id": spawn_settlement_id, "invite_code": invite_code}


func coop_tick() -> int:
	return sim.coop_tick


func state_digest() -> String:
	return sim.last_state_digest


func chronicle_hash() -> String:
	return sim.last_chronicle_hash


func slot_person_id(slot: int) -> int:
	return session.slots.person_of(slot) if session != null else 0


func set_local_pref(key: String, value: Variant) -> Dictionary:
	return prefs.set_pref(HOST_SLOT, key, value, true, true)


func get_local_pref(key: String) -> Variant:
	return prefs.get_pref(HOST_SLOT, key)


func set_ready(ready_flag: bool) -> void:
	if peers.has(LoopbackTransport.HOST_PEER_ID):
		(peers[LoopbackTransport.HOST_PEER_ID] as Dictionary)["ready"] = ready_flag


## Queues a local command for Host (slot 0), validated strictly as float-free canonical command data.
func submit_local_command(op: StringName, args: Dictionary = {}) -> Dictionary:
	if session == null or not session.slots.is_active(HOST_SLOT):
		return {"ok": false, "error": "host slot 0 not active yet (advance tick 1 first)"}
	var actor_id := session.slots.person_of(HOST_SLOT)
	var next_seq := _local_cmd_seq + 1
	var cmd := GameCommand.make(actor_id, op, args.duplicate(true), HOST_SLOT, next_seq)
	var packed := NetWire.pack_command_dict(cmd)
	if not bool(packed["ok"]):
		return packed
	var arg_err := CommandOps.check_args(cmd.op, cmd.args)
	if arg_err != "":
		return {"ok": false, "code": "bad_args", "error": arg_err}
	_local_cmd_seq = next_seq
	if not _pending_slot_cmds.has(HOST_SLOT):
		_pending_slot_cmds[HOST_SLOT] = {}
	(_pending_slot_cmds[HOST_SLOT] as Dictionary)[next_seq] = packed["value"]
	return {"ok": true, "error": "", "seq": next_seq}


## Processes all arrived packets from LoopbackTransport (HELLO, CMD_BATCH, TICK_ACK, HEARTBEAT, LEAVE).
func poll_network() -> int:
	var inbox := transport.poll_inbox(LoopbackTransport.HOST_PEER_ID)
	var processed := 0
	for pkt: Dictionary in inbox:
		var from_peer := int(pkt["from_peer"])
		var raw: PackedByteArray = pkt["bytes"]
		var u := NetWire.unpack_frame(raw)
		if not bool(u["ok"]):
			hostile_packets_rejected += 1
			security_log.append({
				"tick": sim.coop_tick,
				"from_peer": from_peer,
				"code": String(u["code"]),
				"error": String(u["error"]),
			})
			continue

		var frame: Dictionary = u["frame"]
		var seq := int(frame["seq"])
		_rx_seq[from_peer] = maxi(int(_rx_seq.get(from_peer, 0)), seq)
		var kind := int(frame["kind"])
		processed += 1

		match kind:
			NetWire.Kind.HELLO:
				_handle_hello(from_peer, frame)
			NetWire.Kind.CMD_BATCH:
				_handle_client_cmd_batch(from_peer, frame)
			NetWire.Kind.TICK_ACK:
				_handle_tick_ack(from_peer, frame)
			NetWire.Kind.HEARTBEAT:
				_handle_heartbeat(from_peer, frame)
			NetWire.Kind.LEAVE:
				_handle_leave(from_peer, frame)
			_:
				hostile_packets_rejected += 1
				security_log.append({
					"tick": sim.coop_tick,
					"from_peer": from_peer,
					"code": "unexpected_kind",
					"error": "host rejected unexpected packet kind %s" % NetWire.kind_name(kind),
				})
	return processed


func _next_seq_for(to_peer: int) -> int:
	var s := int(_tx_seq.get(to_peer, 0)) + 1
	_tx_seq[to_peer] = s
	return s


func _send_to_peer(to_peer: int, kind: int, meta: Dictionary, blob: PackedByteArray = PackedByteArray(), reliable: bool = true) -> bool:
	var seq := _next_seq_for(to_peer)
	var ack := int(_rx_seq.get(to_peer, 0))
	var packed := NetWire.pack_frame(kind, HOST_SLOT, seq, ack, sim.coop_tick, meta, blob)
	if not bool(packed["ok"]):
		return false
	return transport.send_frame(LoopbackTransport.HOST_PEER_ID, to_peer, packed["bytes"], reliable) > 0


func _allocate_slot(want_slot: int) -> int:
	if want_slot >= 1 and want_slot < max_slots and not _slot_to_peer.has(want_slot):
		return want_slot
	for s in range(1, max_slots):
		if not _slot_to_peer.has(s):
			return s
	return -1


func _handle_hello(from_peer: int, frame: Dictionary) -> void:
	var meta: Dictionary = frame["meta"]
	if String(meta.get("protocol", "")) != NetWire.PROTOCOL_TAG:
		hostile_packets_rejected += 1
		security_log.append({"tick": sim.coop_tick, "from_peer": from_peer, "code": "bad_protocol", "error": "protocol mismatch"})
		return
	var dname := String(meta.get("display_name", "Peer %d" % from_peer))
	var cult := String(meta.get("culture", "hearthfolk"))
	var want_slot := int(meta.get("want_slot", -1))

	var assigned := int(_peer_to_slot.get(from_peer, -1))
	if assigned < 0:
		assigned = _allocate_slot(want_slot)
	if assigned < 0:
		hostile_packets_rejected += 1
		security_log.append({"tick": sim.coop_tick, "from_peer": from_peer, "code": "lobby_full", "error": "no free player slots"})
		return

	_peer_to_slot[from_peer] = assigned
	_slot_to_peer[assigned] = from_peer
	_last_dispatched_seq[assigned] = 0
	if not _pending_slot_cmds.has(assigned):
		_pending_slot_cmds[assigned] = {}

	var is_late_join := sim.coop_tick > 0
	peers[from_peer] = {
		"peer_id": from_peer,
		"slot": assigned,
		"display_name": dname,
		"culture": cult,
		"is_host": false,
		"ready": true,
		"connected": true,
		"sync_state": "SNAPSHOT_XFER" if is_late_join else "SYNCED",
		"last_acked_tick": 0,
		"last_acked_digest": "",
		"resync_count": 0,
		"active_resync_tid": 0,
		"resync_target_tick": 0,
		"joined_mode": "late_snapshot" if is_late_join else "genesis",
	}

	_pending_tick_ops.append({
		"op": "join_slot",
		"slot": assigned,
		"settlement_id": spawn_settlement_id,
		"adopt_person": 0,
		"display_name": dname,
		"culture": cult,
	})

	if not is_late_join:
		# Lobby / tick-0 genesis join: send WELCOME immediately so client creates identical world at tick 0
		_send_to_peer(from_peer, NetWire.Kind.WELCOME, {
			"assigned_slot": assigned,
			"join_mode": "genesis",
			"world_seed": world_seed,
			"world_id": session.world_id,
			"preset_name": preset_name,
			"config_overrides": config_overrides,
			"host_prefs": prefs.get_host_prefs(),
			"spawn_settlement_id": spawn_settlement_id,
			"coop_tick": 0,
			"invite_code": invite_code,
			"roster": _roster_summary(),
		})
	else:
		# Mid-epoch late join: wait for next advance_tick() to join slot in Chronicle, then snapshot & stream!
		_pending_snapshot_joins.append({
			"peer_id": from_peer,
			"slot": assigned,
			"display_name": dname,
			"culture": cult,
		})


func _handle_client_cmd_batch(from_peer: int, frame: Dictionary) -> void:
	if not _peer_to_slot.has(from_peer):
		hostile_packets_rejected += 1
		security_log.append({"tick": sim.coop_tick, "from_peer": from_peer, "code": "unauthenticated_peer", "error": "CMD_BATCH from unknown peer"})
		return
	var auth_slot := int(_peer_to_slot[from_peer])
	var auth_actor := session.slots.person_of(auth_slot)
	var vchk := NetWire.validate_sender_slot(frame, auth_slot, auth_actor)
	if not bool(vchk["ok"]):
		spoof_attempts_blocked += 1
		hostile_packets_rejected += 1
		security_log.append({
			"tick": sim.coop_tick,
			"from_peer": from_peer,
			"auth_slot": auth_slot,
			"code": String(vchk["code"]),
			"error": String(vchk["error"]),
		})
		return

	var meta: Dictionary = frame["meta"]
	var cmds_v: Variant = meta.get("commands", [])
	if not (cmds_v is Array):
		hostile_packets_rejected += 1
		security_log.append({"tick": sim.coop_tick, "from_peer": from_peer, "code": "bad_command", "error": "commands must be Array"})
		return

	if not _pending_slot_cmds.has(auth_slot):
		_pending_slot_cmds[auth_slot] = {}
	var slot_buf: Dictionary = _pending_slot_cmds[auth_slot]
	var min_seq := int(_last_dispatched_seq.get(auth_slot, 0))

	for cd_v in (cmds_v as Array):
		var uc := NetWire.unpack_command_dict(cd_v)
		if not bool(uc["ok"]):
			hostile_packets_rejected += 1
			security_log.append({"tick": sim.coop_tick, "from_peer": from_peer, "code": String(uc["code"]), "error": String(uc["error"])})
			continue
		var cmd: GameCommand = uc["command"]
		var arg_err := CommandOps.check_args(cmd.op, cmd.args)
		if arg_err != "":
			hostile_packets_rejected += 1
			security_log.append({"tick": sim.coop_tick, "from_peer": from_peer, "code": "bad_args", "error": arg_err})
			continue
		if cmd.client_seq <= min_seq or slot_buf.has(cmd.client_seq):
			security_log.append({
				"tick": sim.coop_tick,
				"from_peer": from_peer,
				"code": "stale_or_dup_seq",
				"error": "slot %d seq %d already dispatched (last=%d)" % [auth_slot, cmd.client_seq, min_seq],
			})
			continue
		slot_buf[cmd.client_seq] = (cd_v as Dictionary).duplicate(true)


func _handle_tick_ack(from_peer: int, frame: Dictionary) -> void:
	if not _peer_to_slot.has(from_peer):
		hostile_packets_rejected += 1
		return
	var auth_slot := int(_peer_to_slot[from_peer])
	var vchk := NetWire.validate_sender_slot(frame, auth_slot)
	if not bool(vchk["ok"]):
		spoof_attempts_blocked += 1
		hostile_packets_rejected += 1
		security_log.append({"tick": sim.coop_tick, "from_peer": from_peer, "code": String(vchk["code"]), "error": String(vchk["error"])})
		return

	var meta: Dictionary = frame["meta"]
	var ack_tick := int(meta.get("tick", frame["sim_tick"]))
	var client_digest := String(meta.get("state_digest", ""))
	var client_chash := String(meta.get("chronicle_hash", ""))
	var pinfo: Dictionary = peers[from_peer]

	# Ignore stale ACKs from ticks before an in-flight resync target
	if int(pinfo.get("active_resync_tid", 0)) > 0 and ack_tick < int(pinfo.get("resync_target_tick", 0)):
		return

	var expected_digest := String(_digest_by_tick.get(ack_tick, ""))
	if expected_digest == "":
		return

	if client_digest == expected_digest:
		pinfo["last_acked_tick"] = maxi(int(pinfo["last_acked_tick"]), ack_tick)
		pinfo["last_acked_digest"] = client_digest
		pinfo["sync_state"] = "SYNCED"
		pinfo["active_resync_tid"] = 0
		pinfo["resync_target_tick"] = 0
		return

	# REAL-TIME DESYNC DETECTED!
	var report := {
		"tick": ack_tick,
		"peer_id": from_peer,
		"slot": auth_slot,
		"expected_digest": expected_digest,
		"actual_digest": client_digest,
		"expected_chronicle_hash": String(_chron_hash_by_tick.get(ack_tick, "")),
		"actual_chronicle_hash": client_chash,
		"resync_tick": sim.coop_tick,
	}
	desync_reports.append(report)
	pinfo["sync_state"] = "RESYNCING"
	pinfo["resync_count"] = int(pinfo["resync_count"]) + 1

	var tid := _next_transfer_id
	_next_transfer_id += 1
	pinfo["active_resync_tid"] = tid
	pinfo["resync_target_tick"] = sim.coop_tick

	var snap := sim.capture_v3_snapshot_bytes(session, scratch_dir)
	if not bool(snap["ok"]):
		return
	var raw_bytes: PackedByteArray = snap["bytes"]
	var chunk_count := maxi(1, (raw_bytes.size() + CoopSimState.SNAPSHOT_CHUNK_SIZE - 1) / CoopSimState.SNAPSHOT_CHUNK_SIZE)

	_send_to_peer(from_peer, NetWire.Kind.DESYNC_REPORT, {
		"slot": auth_slot,
		"desync_tick": ack_tick,
		"expected_digest": expected_digest,
		"actual_digest": client_digest,
		"resync_tick": sim.coop_tick,
		"transfer_id": tid,
		"snapshot_sha256": String(snap["sha256"]),
		"snapshot_total_bytes": raw_bytes.size(),
		"chunk_count": chunk_count,
	})
	_stream_snapshot_chunks(from_peer, auth_slot, tid, sim.coop_tick, raw_bytes, String(snap["sha256"]), "desync_resync")


func _handle_heartbeat(from_peer: int, frame: Dictionary) -> void:
	if not _peer_to_slot.has(from_peer):
		return
	var auth_slot := int(_peer_to_slot[from_peer])
	if int(frame["sender_slot"]) != auth_slot:
		spoof_attempts_blocked += 1
		hostile_packets_rejected += 1
		return
	var meta: Dictionary = frame["meta"]
	if meta.has("ready") and peers.has(from_peer):
		(peers[from_peer] as Dictionary)["ready"] = bool(meta["ready"])


func _handle_leave(from_peer: int, frame: Dictionary) -> void:
	if not _peer_to_slot.has(from_peer):
		return
	var auth_slot := int(_peer_to_slot[from_peer])
	var vchk := NetWire.validate_sender_slot(frame, auth_slot)
	if not bool(vchk["ok"]):
		spoof_attempts_blocked += 1
		hostile_packets_rejected += 1
		return
	if peers.has(from_peer):
		(peers[from_peer] as Dictionary)["connected"] = false
		(peers[from_peer] as Dictionary)["sync_state"] = "DISCONNECTED"
	_pending_tick_ops.append({"op": "leave_slot", "slot": auth_slot})


func _stream_snapshot_chunks(
	to_peer: int,
	slot: int,
	transfer_id: int,
	snap_tick: int,
	raw_bytes: PackedByteArray,
	sha256_hex: String,
	reason: String
) -> void:
	var csize := CoopSimState.SNAPSHOT_CHUNK_SIZE
	var total := raw_bytes.size()
	var chunk_count := maxi(1, (total + csize - 1) / csize)
	for idx in chunk_count:
		var start := idx * csize
		var end := mini(total, start + csize)
		var chunk_bytes := raw_bytes.slice(start, end)
		_send_to_peer(to_peer, NetWire.Kind.SNAPSHOT_CHUNK, {
			"transfer_id": transfer_id,
			"slot": slot,
			"reason": reason,
			"snapshot_tick": snap_tick,
			"snapshot_sha256": sha256_hex,
			"total_bytes": total,
			"chunk_index": idx,
			"chunk_count": chunk_count,
			"chunk_crc32": SaveGame.crc32(chunk_bytes),
		}, chunk_bytes, true)
	snapshots_sent += 1
	snapshot_transfers.append({
		"transfer_id": transfer_id,
		"peer_id": to_peer,
		"slot": slot,
		"reason": reason,
		"snapshot_tick": snap_tick,
		"total_bytes": total,
		"chunk_count": chunk_count,
		"sha256": sha256_hex,
	})


## Advances one authoritative lockstep simulation tick on Host, broadcasts canonical `CMD_BATCH`
## + `DLT2_SYNC` to all connected clients, and streams Format-3 `.rlmsav` snapshots to late joiners.
func advance_tick() -> Dictionary:
	poll_network()
	var target_tick := sim.coop_tick + 1

	# Drain pending lifecycle ops
	var tick_ops: Array[Dictionary] = _pending_tick_ops.duplicate(true)
	_pending_tick_ops.clear()

	# Drain contiguous pending commands in strict canonical slot order (0..max_slots-1)
	var batch_cmds: Array[Dictionary] = []
	for s in range(0, max_slots):
		if not _pending_slot_cmds.has(s):
			continue
		var sbuf: Dictionary = _pending_slot_cmds[s]
		var expected := int(_last_dispatched_seq.get(s, 0)) + 1
		while sbuf.has(expected):
			var cd: Dictionary = sbuf[expected]
			cd["arrival"] = target_tick
			batch_cmds.append(cd)
			sbuf.erase(expected)
			_last_dispatched_seq[s] = expected
			expected += 1

	# Execute authoritative lockstep tick on Host
	var res := sim.execute_lockstep_tick(session, target_tick, tick_ops, batch_cmds, true)
	if not bool(res["ok"]):
		return res

	var dig := String(res["state_digest"])
	var chash := String(res["chronicle_hash"])
	var dlt2_bytes: PackedByteArray = res["dlt2_bytes"]
	_digest_by_tick[target_tick] = dig
	_chron_hash_by_tick[target_tick] = chash

	var hp: Dictionary = peers[LoopbackTransport.HOST_PEER_ID]
	hp["last_acked_tick"] = target_tick
	hp["last_acked_digest"] = dig
	hp["sync_state"] = "SYNCED"

	# Determine which peers are mid-epoch late joiners taking a snapshot right after this tick
	var snap_join_peers: Dictionary = {}
	for sj: Dictionary in _pending_snapshot_joins:
		snap_join_peers[int(sj["peer_id"])] = sj

	# Broadcast CMD_BATCH + DLT2_SYNC to all already-joined remote peers
	var pkeys := peers.keys()
	pkeys.sort()
	for pid_v in pkeys:
		var pid := int(pid_v)
		if pid == LoopbackTransport.HOST_PEER_ID:
			continue
		if snap_join_peers.has(pid):
			continue
		var pinfo: Dictionary = peers[pid]
		if not bool(pinfo.get("connected", false)):
			continue
		_send_to_peer(pid, NetWire.Kind.CMD_BATCH, {
			"tick": target_tick,
			"tick_ops": tick_ops,
			"commands": batch_cmds,
			"expected_digest": dig,
			"chronicle_hash": chash,
		})
		_send_to_peer(pid, NetWire.Kind.DLT2_SYNC, {
			"tick": target_tick,
			"base_tick": target_tick - 1,
			"expected_digest": dig,
			"chronicle_hash": chash,
		}, dlt2_bytes, true)

	# Stream Format-3 .rlmsav snapshots to late joiners whose join_slot just executed on `target_tick`
	if not _pending_snapshot_joins.is_empty():
		var snap := sim.capture_v3_snapshot_bytes(session, scratch_dir)
		if bool(snap["ok"]):
			var raw_bytes: PackedByteArray = snap["bytes"]
			var sha_hex := String(snap["sha256"])
			var chunk_count := maxi(1, (raw_bytes.size() + CoopSimState.SNAPSHOT_CHUNK_SIZE - 1) / CoopSimState.SNAPSHOT_CHUNK_SIZE)
			for sj: Dictionary in _pending_snapshot_joins:
				var pid := int(sj["peer_id"])
				var slot := int(sj["slot"])
				var tid := _next_transfer_id
				_next_transfer_id += 1
				var pinfo: Dictionary = peers[pid]
				pinfo["active_resync_tid"] = tid
				pinfo["resync_target_tick"] = target_tick
				_send_to_peer(pid, NetWire.Kind.WELCOME, {
					"assigned_slot": slot,
					"join_mode": "snapshot",
					"world_seed": world_seed,
					"world_id": session.world_id,
					"preset_name": preset_name,
					"config_overrides": config_overrides,
					"host_prefs": prefs.get_host_prefs(),
					"spawn_settlement_id": spawn_settlement_id,
					"coop_tick": target_tick,
					"transfer_id": tid,
					"snapshot_tick": target_tick,
					"snapshot_sha256": sha_hex,
					"snapshot_total_bytes": raw_bytes.size(),
					"chunk_count": chunk_count,
					"invite_code": invite_code,
					"roster": _roster_summary(),
				})
				_stream_snapshot_chunks(pid, slot, tid, target_tick, raw_bytes, sha_hex, "late_join")
		_pending_snapshot_joins.clear()

	sync_timeline.append({
		"tick": target_tick,
		"digest_short": dig.substr(0, 12),
		"chronicle_hash": chash,
		"cmd_count": batch_cmds.size(),
		"dlt2_bytes": dlt2_bytes.size(),
		"active_slots": session.active_slot_ids().size(),
	})
	return res


func _roster_summary() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var pkeys := peers.keys()
	pkeys.sort()
	for pid_v in pkeys:
		var p: Dictionary = peers[int(pid_v)]
		out.append({
			"peer_id": int(p["peer_id"]),
			"slot": int(p["slot"]),
			"display_name": String(p["display_name"]),
			"culture": String(p["culture"]),
			"is_host": bool(p["is_host"]),
			"ready": bool(p["ready"]),
			"sync_state": String(p["sync_state"]),
		})
	return out


func all_connected_peers_synced_at(target_tick: int) -> bool:
	for pid_v in peers.keys():
		var p: Dictionary = peers[int(pid_v)]
		if not bool(p.get("connected", false)):
			continue
		if String(p.get("sync_state", "")) != "SYNCED":
			return false
		if int(p.get("last_acked_tick", 0)) < target_tick:
			return false
		if String(p.get("last_acked_digest", "")) != String(_digest_by_tick.get(target_tick, "")):
			return false
	return true


## Exports a structured HUD/telemetry view snapshot (used by CoopLobbyHud & showcase renderer).
func export_lobby_telemetry() -> Dictionary:
	var net_tel := transport.export_telemetry()
	var net_peers: Dictionary = net_tel.get("peers", {})
	var slot_cards: Array[Dictionary] = []
	var all_synced := true

	for s in range(0, max_slots):
		if _slot_to_peer.has(s):
			var pid := int(_slot_to_peer[s])
			var p: Dictionary = peers[pid]
			var pt: Dictionary = net_peers.get(str(pid), {})
			var st := String(p.get("sync_state", "SYNCED"))
			if bool(p.get("connected", false)) and st != "SYNCED":
				all_synced = false
			var actor_rec := sim.get_actor_state(s)
			slot_cards.append({
				"slot": s,
				"occupied": true,
				"peer_id": pid,
				"is_host": bool(p.get("is_host", false)),
				"display_name": String(p.get("display_name", "Player %d" % s)),
				"culture": String(p.get("culture", "neutral")),
				"ready": bool(p.get("ready", false)),
				"connected": bool(p.get("connected", false)),
				"sync_state": st,
				"last_acked_tick": int(p.get("last_acked_tick", 0)),
				"digest_short": String(p.get("last_acked_digest", "")).substr(0, 12),
				"resync_count": int(p.get("resync_count", 0)),
				"joined_mode": String(p.get("joined_mode", "genesis")),
				"rtt_ms": int(pt.get("avg_rtt_ms", 0)),
				"jitter_ms": int(pt.get("jitter_ms", 0)),
				"drop_permille": int(pt.get("drop_permille", 0)),
				"tx_bps": int(pt.get("tx_bps", 0)),
				"rx_bps": int(pt.get("rx_bps", 0)),
				"bandwidth_budget_bps": int(pt.get("bandwidth_budget_bps", 65536)),
				"person_id_hex": RealmRng.to_hex64(int(actor_rec.get("person_id", 0))),
				"deeds_done": int(actor_rec.get("deeds_done", 0)),
				"notices_pushed": int(actor_rec.get("notices_pushed", 0)),
			})
		else:
			slot_cards.append({
				"slot": s,
				"occupied": false,
				"peer_id": -1,
				"is_host": false,
				"display_name": "Open Co-op Slot",
				"culture": "neutral",
				"ready": false,
				"connected": false,
				"sync_state": "OPEN",
				"last_acked_tick": 0,
				"digest_short": "",
				"resync_count": 0,
				"joined_mode": "",
				"rtt_ms": 0,
				"jitter_ms": 0,
				"drop_permille": 0,
				"tx_bps": 0,
				"rx_bps": 0,
				"bandwidth_budget_bps": 65536,
				"person_id_hex": "",
				"deeds_done": 0,
				"notices_pushed": 0,
			})

	return {
		"world_id": session.world_id if session != null else "",
		"world_seed": world_seed,
		"preset_name": preset_name,
		"invite_code": invite_code,
		"coop_tick": sim.coop_tick,
		"chronicle_tick": int(session.chronicle.call(&"get_tick")) if session != null and session.is_chronicle_ready() else 0,
		"chronicle_date": String(session.chronicle.call(&"get_date")) if session != null and session.is_chronicle_ready() else "",
		"state_digest": sim.last_state_digest,
		"chronicle_hash": sim.last_chronicle_hash,
		"all_synced": all_synced,
		"total_commands_applied": sim.total_commands_applied,
		"total_deeds_applied": sim.total_deeds_applied,
		"hostile_packets_rejected": hostile_packets_rejected,
		"spoof_attempts_blocked": spoof_attempts_blocked,
		"desync_reports_count": desync_reports.size(),
		"snapshots_sent": snapshots_sent,
		"slots": slot_cards,
		"transport": net_tel,
		"snapshot_transfers": snapshot_transfers.duplicate(true),
		"desync_reports": desync_reports.duplicate(true),
		"timeline": sync_timeline.duplicate(true),
	}
