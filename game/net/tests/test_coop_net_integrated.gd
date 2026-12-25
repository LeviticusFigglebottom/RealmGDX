extends SceneTree
## Post-M14 Deterministic Co-op Multiplayer Integrated Headless Gate Suite
## (`docs/GAME_PLAN.md` §6, `docs/MULTIPLAYER_READY.md`, `SIM_CONTRACT` §15.3 / §20).
##
## Verifies:
##   1. NetWire RLMNET/1 framing + lossless $i64 + DLT2 codec + hostile packet rejection
##   2. 3-player lockstep convergence under latency + jitter + 15% packet loss + retransmit + anti-spoof + per-slot NoticeFeed
##   3. Arrival-order invariance across normal vs reversed packet delivery orders
##   4. Late-join Client 3 mid-epoch (tick 56+) via chunked Format-3 .rlmsav snapshot + DLT2 catch-up -> 4-peer parity
##   5. Negative control: 1-bit client tamper -> exact-tick DESYNC_REPORT -> automatic snapshot resync -> 4-peer parity
##   6. Per-player ClientPrefsStore isolation vs authoritative Host world/save knobs (MULTIPLAYER_READY Rule 10)
##   7. Live UiSkin CoopLobbyHud telemetry binding + static hygiene lint over game/net/**
##
## Run:
##   godot --headless --path game --script res://net/tests/test_coop_net_integrated.gd

var _passed := 0
var _failed := 0
var _digest_records: Array[String] = []


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		printerr("FAIL [%s]%s" % [label, (": " + detail) if detail != "" else ""])


func _rec(key: String, val: String) -> void:
	_digest_records.append("%s=%s" % [key, val])


func _clear_dir(abs_dir: String) -> void:
	if not DirAccess.dir_exists_absolute(abs_dir):
		return
	for fn: String in DirAccess.get_files_at(abs_dir):
		DirAccess.remove_absolute(abs_dir.path_join(fn))
	for sub: String in DirAccess.get_directories_at(abs_dir):
		_clear_dir(abs_dir.path_join(sub))
		DirAccess.remove_absolute(abs_dir.path_join(sub))


func _pump(transport: LoopbackTransport, host: CoopSessionHost, clients: Array, max_steps: int = 120) -> int:
	var steps := 0
	for _i in max_steps:
		transport.step_network()
		steps += 1
		host.poll_network()
		for c_v in clients:
			(c_v as CoopSessionClient).poll_network()
		if not transport.has_pending_traffic():
			break
	return steps


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	var scratch_dir := ProjectSettings.globalize_path("user://coop_net_test_tmp")
	_clear_dir(scratch_dir)
	DirAccess.make_dir_recursive_absolute(scratch_dir)

	_test_wire_and_hostile_packets()
	_test_arrival_order_invariance(scratch_dir.path_join("order_inv"))
	_test_full_coop_lifecycle(scratch_dir.path_join("lifecycle"))
	_test_static_net_hygiene()

	_clear_dir(scratch_dir)

	var det_digest := RealmRng.hash_variant({"records": _digest_records})
	print("COOP_NET_TESTS: passed=%d failed=%d" % [_passed, _failed])
	print("DETERMINISTIC_DIGEST=%s" % det_digest)
	quit(0 if _failed == 0 else 1)


# ---- 1. NetWire RLMNET/1 Framing, Lossless $i64, DLT2 & Hostile Packet Rejection ----

func _test_wire_and_hostile_packets() -> void:
	var kinds := [
		NetWire.Kind.HELLO, NetWire.Kind.WELCOME, NetWire.Kind.CMD_BATCH,
		NetWire.Kind.TICK_ACK, NetWire.Kind.DLT2_SYNC, NetWire.Kind.SNAPSHOT_CHUNK,
		NetWire.Kind.DESYNC_REPORT, NetWire.Kind.HEARTBEAT, NetWire.Kind.LEAVE,
	]
	var big_eid := (1 << 56) | 0xBEEF42
	for k: int in kinds:
		var meta := {
			"slot": 1,
			"entity_id": big_eid,
			"min_i64": RealmRng.INT64_MIN,
			"max_i64": RealmRng.INT64_MAX,
			"tag": NetWire.kind_name(k),
		}
		var blob := PackedByteArray([0xDE, 0xAD, 0xBE, 0xEF, k]) if k == NetWire.Kind.SNAPSHOT_CHUNK else PackedByteArray()
		var p := NetWire.pack_frame(k, 1, 7 + k, 3, 42, meta, blob)
		_check(bool(p["ok"]), "wire.pack_%s" % NetWire.kind_name(k), String(p["error"]))
		var u := NetWire.unpack_frame(p["bytes"])
		_check(bool(u["ok"]), "wire.unpack_%s" % NetWire.kind_name(k), String(u["error"]))
		if bool(u["ok"]):
			var fr: Dictionary = u["frame"]
			var m: Dictionary = fr["meta"]
			_check(int(fr["kind"]) == k and int(fr["sender_slot"]) == 1 and int(fr["seq"]) == 7 + k and int(fr["sim_tick"]) == 42,
				"wire.header_rt_%s" % NetWire.kind_name(k))
			_check(int(m["entity_id"]) == big_eid and int(m["min_i64"]) == RealmRng.INT64_MIN and int(m["max_i64"]) == RealmRng.INT64_MAX,
				"wire.i64_lossless_%s" % NetWire.kind_name(k))
			_check((fr["blob"] as PackedByteArray) == blob, "wire.blob_rt_%s" % NetWire.kind_name(k))

	# ZERO floats in canonical CMD_BATCH payloads (top-level, nested dict, Vector3)
	var float_cmd := NetWire.pack_frame(NetWire.Kind.CMD_BATCH, 1, 1, 0, 1, {
		"slot": 1,
		"commands": [{"actor_id": big_eid, "slot": 1, "client_seq": 1, "op": "coop_move_mm", "args": {"dx_mm": 1.5}}],
	})
	_check(not bool(float_cmd["ok"]) and String(float_cmd["code"]) == "float_forbidden", "wire.reject_float_in_cmd_batch")

	var vec_cmd := GameCommand.make(big_eid, &"move", {"dir": Vector3(1.0, 0.0, 0.0)}, 1, 1)
	var vec_pack := NetWire.pack_command_dict(vec_cmd)
	_check(not bool(vec_pack["ok"]) and String(vec_pack["code"]) == "float_forbidden", "wire.reject_vec3_float_in_cmd")

	# Hostile packet rejection suite
	var good := NetWire.pack_frame(NetWire.Kind.CMD_BATCH, 1, 10, 9, 12, {
		"slot": 1,
		"commands": [{"actor_id": big_eid, "slot": 1, "client_seq": 1, "op": "jump", "args": {}}],
	}, PackedByteArray([1, 2, 3, 4]))
	var good_bytes: PackedByteArray = good["bytes"]
	_rec("wire_good_crc", "%08x" % int(good["crc32"]))

	# Bad magic
	var bad_magic := good_bytes.duplicate()
	bad_magic[0] = 0x58
	_check(String(NetWire.unpack_frame(bad_magic)["code"]) == "bad_magic", "wire.hostile_bad_magic")

	# Bad version
	var bad_ver := good_bytes.duplicate()
	bad_ver[8] = 99
	_check(String(NetWire.unpack_frame(bad_ver)["code"]) == "bad_version", "wire.hostile_bad_version")

	# Bad kind
	var bad_kind := good_bytes.duplicate()
	bad_kind[10] = 250
	_check(String(NetWire.unpack_frame(bad_kind)["code"]) == "bad_kind", "wire.hostile_bad_kind")

	# Truncated header & truncated body & trailing byte
	_check(String(NetWire.unpack_frame(good_bytes.slice(0, 12))["code"]) == "truncated", "wire.hostile_short_header")
	_check(String(NetWire.unpack_frame(good_bytes.slice(0, good_bytes.size() - 3))["code"]) == "truncated", "wire.hostile_truncated_body")
	var trailing := good_bytes.duplicate()
	trailing.append(0x00)
	_check(String(NetWire.unpack_frame(trailing)["code"]) == "truncated", "wire.hostile_trailing_byte")

	# Corrupted CRC (header bit flip, meta bit flip, blob bit flip)
	var flip_hdr := good_bytes.duplicate()
	flip_hdr[12] = flip_hdr[12] ^ 0x01
	_check(String(NetWire.unpack_frame(flip_hdr)["code"]) == "bad_crc", "wire.hostile_crc_header_flip")
	var flip_meta := good_bytes.duplicate()
	flip_meta[NetWire.HEADER_BYTES + 2] = flip_meta[NetWire.HEADER_BYTES + 2] ^ 0x01
	_check(String(NetWire.unpack_frame(flip_meta)["code"]) == "bad_crc", "wire.hostile_crc_meta_flip")
	var flip_blob := good_bytes.duplicate()
	flip_blob[flip_blob.size() - 1] = flip_blob[flip_blob.size() - 1] ^ 0x80
	_check(String(NetWire.unpack_frame(flip_blob)["code"]) == "bad_crc", "wire.hostile_crc_blob_flip")

	# Oversized frame
	var huge := PackedByteArray()
	huge.resize(NetWire.MAX_FRAME_BYTES + 16)
	_check(String(NetWire.unpack_frame(huge)["code"]) == "oversized", "wire.hostile_oversized_frame")
	var huge_blob := PackedByteArray()
	huge_blob.resize(NetWire.MAX_BLOB_BYTES + 1)
	_check(String(NetWire.pack_frame(NetWire.Kind.SNAPSHOT_CHUNK, 0, 1, 0, 1, {}, huge_blob)["code"]) == "oversized", "wire.hostile_oversized_blob")

	# Slot spoof & actor spoof validation
	var parsed_good: Dictionary = NetWire.unpack_frame(good_bytes)["frame"]
	_check(bool(NetWire.validate_sender_slot(parsed_good, 1, big_eid)["ok"]), "wire.auth_slot_ok")
	_check(String(NetWire.validate_sender_slot(parsed_good, 2, big_eid)["code"]) == "slot_spoof", "wire.reject_slot_spoof")
	_check(String(NetWire.validate_sender_slot(parsed_good, 1, big_eid + 1)["code"]) == "actor_spoof", "wire.reject_actor_spoof")

	# DLT2 binary delta round-trip + version-mismatch refusal (SIM_CONTRACT §20.5)
	var dlt_ok := NetWire.pack_dlt2_bytes(10, 11, 0x1122334455667788, 0x2233445566778899, [
		{"tag": "PSLT", "chunk_version": 1, "rows": [{"key": 0, "mode": NetWire.DM_FULL, "bytes": PackedByteArray([1, 2])}]},
		{"tag": "JRNL", "chunk_version": 2, "rows": [{"key": 1, "mode": NetWire.DM_FULL, "bytes": PackedByteArray([3, 4, 5])}]},
		{"tag": "BUBL", "chunk_version": 1, "rows": [{"key": 0, "mode": NetWire.DM_PATCH, "bytes": PackedByteArray([6])}]},
	])
	_check(bool(dlt_ok["ok"]), "dlt2.pack_ok", String(dlt_ok["error"]))
	var dlt_u := NetWire.unpack_dlt2_bytes(dlt_ok["bytes"])
	_check(bool(dlt_u["ok"]) and int(dlt_u["delta"]["base_tick"]) == 10 and int(dlt_u["delta"]["target_tick"]) == 11, "dlt2.unpack_ok")
	# Version mismatch MUST refuse cleanly
	var dlt_bad_ver := NetWire.pack_dlt2_bytes(10, 11, 1, 2, [
		{"tag": "PSLT", "chunk_version": 9, "rows": [{"key": 0, "mode": NetWire.DM_FULL, "bytes": PackedByteArray([1])}]},
	])
	var dlt_refuse := NetWire.unpack_dlt2_bytes(dlt_bad_ver["bytes"])
	_check(not bool(dlt_refuse["ok"]) and String(dlt_refuse["code"]) == "dlt2_version_mismatch", "dlt2.refuse_chunk_version_mismatch")
	# Bad DLT2 magic MUST refuse
	var dlt_bad_magic: PackedByteArray = (dlt_ok["bytes"] as PackedByteArray).duplicate()
	dlt_bad_magic[0] = 0x00
	_check(String(NetWire.unpack_dlt2_bytes(dlt_bad_magic)["code"]) == "dlt2_magic", "dlt2.refuse_bad_magic")


# ---- 2. Arrival-Order Invariance Across Reversed Delivery Orders ----

func _run_order_invariance_trial(base_dir: String, reverse_order: bool) -> Dictionary:
	var tr := LoopbackTransport.new(9001)
	var host := CoopSessionHost.new(tr, base_dir.path_join("host"), 4242, "old_empire", {"world.size": "small"})
	var bres := host.boot_world("Host Aldric", "imperial", 2)
	_check(bool(bres["ok"]), "order_inv.boot_%s" % ("rev" if reverse_order else "fwd"), String(bres["error"]))

	var c1 := CoopSessionClient.new(1, tr, base_dir.path_join("c1"), "Bram", "hearthfolk", 2)
	var c2 := CoopSessionClient.new(2, tr, base_dir.path_join("c2"), "Sera", "fjordfolk", 2)
	tr.configure_all_links({
		"base_latency_ticks": 1,
		"jitter_ticks": 0,
		"drop_rate_bps": 0,
		"reverse_delivery_order": reverse_order,
	})

	if reverse_order:
		c2.connect_to_host(2)
		c1.connect_to_host(1)
	else:
		c1.connect_to_host(1)
		c2.connect_to_host(2)
	_pump(tr, host, [c1, c2])

	# Tick 1 spawns slots 0, 1, 2
	host.advance_tick()
	_pump(tr, host, [c1, c2])

	var sid := host.spawn_settlement_id
	var setls: Array = host.session.chronicle.call(&"get_settlements")
	var sid2 := int((setls[1] as Dictionary)["id"]) if setls.size() > 1 else sid

	# 8 ticks of simultaneous multi-peer commands sent in opposite orders!
	for step in range(1, 9):
		if reverse_order:
			c2.submit_command(&"coop_move_mm", {"dx_mm": -125 * step, "dz_mm": 300})
			c2.submit_command(&"sell", {"item": 0, "place": sid, "qty": 1})
			c1.submit_command(&"coop_move_mm", {"dx_mm": 250 * step, "dz_mm": -100})
			c1.submit_command(&"buy", {"item": 0, "place": sid, "qty": 1})
			host.submit_local_command(&"coop_move_mm", {"dx_mm": 100, "dz_mm": 150 * step})
			if step == 4:
				c2.submit_command(&"coop_deed", {"action": "DEED_DELIVER_GOODS", "place": sid, "good": 1, "amount": 5})
				c1.submit_command(&"travel_to", {"place": sid2})
		else:
			host.submit_local_command(&"coop_move_mm", {"dx_mm": 100, "dz_mm": 150 * step})
			c1.submit_command(&"coop_move_mm", {"dx_mm": 250 * step, "dz_mm": -100})
			c1.submit_command(&"buy", {"item": 0, "place": sid, "qty": 1})
			c2.submit_command(&"coop_move_mm", {"dx_mm": -125 * step, "dz_mm": 300})
			c2.submit_command(&"sell", {"item": 0, "place": sid, "qty": 1})
			if step == 4:
				c1.submit_command(&"travel_to", {"place": sid2})
				c2.submit_command(&"coop_deed", {"action": "DEED_DELIVER_GOODS", "place": sid, "good": 1, "amount": 5})
		# Deliver client commands to host BEFORE host advances tick so both orders enter the exact same tick!
		_pump(tr, host, [c1, c2])
		host.advance_tick()
		_pump(tr, host, [c1, c2])

	return {
		"host_digest": host.state_digest(),
		"c1_digest": c1.state_digest(),
		"c2_digest": c2.state_digest(),
		"chron_hash": host.chronicle_hash(),
		"journal_hash": host.session.bus.journal_hash(),
	}


func _test_arrival_order_invariance(base_dir: String) -> void:
	var fwd := _run_order_invariance_trial(base_dir.path_join("fwd"), false)
	var rev := _run_order_invariance_trial(base_dir.path_join("rev"), true)
	_check(fwd["host_digest"] == fwd["c1_digest"] and fwd["host_digest"] == fwd["c2_digest"], "order_inv.fwd_3peer_equal")
	_check(rev["host_digest"] == rev["c1_digest"] and rev["host_digest"] == rev["c2_digest"], "order_inv.rev_3peer_equal")
	_check(fwd["host_digest"] == rev["host_digest"], "order_inv.fwd_equals_rev_sha256",
		"fwd=%s rev=%s" % [fwd["host_digest"], rev["host_digest"]])
	_check(fwd["chron_hash"] == rev["chron_hash"], "order_inv.fwd_equals_rev_chronicle")
	_check(int(fwd["journal_hash"]) == int(rev["journal_hash"]), "order_inv.fwd_equals_rev_journal_hash")
	_rec("order_inv_digest", String(fwd["host_digest"]))


# ---- 3, 4, 5, 6, 7. Full Co-op Lifecycle (Lossy 3P Lockstep -> Late-Join P3 -> 1-Bit Tamper Resync -> Prefs Rule 10 -> HUD) ----

func _test_full_coop_lifecycle(base_dir: String) -> void:
	var tr := LoopbackTransport.new(202612)
	var host := CoopSessionHost.new(tr, base_dir.path_join("host"), 1337, "old_empire", {"world.size": "small", "time.days_per_season": 90})
	var boot := host.boot_world("Warden Aldric", "imperial", 2)
	_check(bool(boot["ok"]), "coop.host_boot", String(boot["error"]))

	# Authoritative host save policy (Rule 10)
	var hp_res := host.set_local_pref("save.autosave_slots", 5)
	_check(bool(hp_res["ok"]) and int(host.get_local_pref("save.autosave_slots")) == 5, "prefs.host_sets_autosave_slots")

	# Clients 1 and 2 connect under realistic latency + jitter + 15% packet loss!
	var c1 := CoopSessionClient.new(1, tr, base_dir.path_join("c1"), "Bram the Mason", "hearthfolk", 2)
	var c2 := CoopSessionClient.new(2, tr, base_dir.path_join("c2"), "Sera of Oakhaven", "fjordfolk", 2)
	tr.configure_link(1, {"base_latency_ticks": 2, "jitter_ticks": 2, "drop_rate_bps": 1500, "retransmit_ticks": 5})
	tr.configure_link(2, {"base_latency_ticks": 3, "jitter_ticks": 2, "drop_rate_bps": 1500, "retransmit_ticks": 6})

	c1.connect_to_host(1)
	c2.connect_to_host(2)
	_pump(tr, host, [c1, c2], 160)
	_check(c1.connected and c1.assigned_slot == 1 and c2.connected and c2.assigned_slot == 2, "coop.3p_handshake_slots")

	# Tick 1: spawns slots 0, 1, 2 in live Chronicle across all 3 peers
	host.advance_tick()
	_pump(tr, host, [c1, c2], 160)
	_check(host.slot_person_id(0) != 0 and host.slot_person_id(1) != 0 and host.slot_person_id(2) != 0, "coop.3p_chronicle_persons_spawned")
	_check(c1.actor_person_id() == host.slot_person_id(1) and c2.actor_person_id() == host.slot_person_id(2), "coop.3p_person_ids_match")

	var setls: Array = host.session.chronicle.call(&"get_settlements")
	var sid0 := int((setls[0] as Dictionary)["id"])
	var sid1 := int((setls[1] as Dictionary)["id"]) if setls.size() > 1 else sid0
	var provs: Array = host.session.chronicle.call(&"get_provinces")
	var prov1 := int((provs[1] as Dictionary)["id"]) if provs.size() > 1 else int((provs[0] as Dictionary)["id"])

	# Anti-spoof & hostile-frame enforcement LIVE on Host:
	# 1) Client 1 claims slot 0 & slot 0's actor_id (with honest header slot 1)
	# 2) Client 1 claims slot 0 with forged header slot 0
	# 3) Client 2 injects a CRC-corrupted raw frame
	var s0_actor := host.slot_person_id(0)
	var s0_before := host.sim.get_actor_state(0)
	c1.send_spoofed_command_for_test(0, s0_actor, &"coop_move_mm", {"dx_mm": 99999, "dz_mm": 0}, 1)
	c1.send_spoofed_command_for_test(0, s0_actor, &"coop_move_mm", {"dx_mm": 88888, "dz_mm": 0}, 0)
	var corrupt_raw := NetWire.pack_frame(NetWire.Kind.CMD_BATCH, 2, 999, 0, 1, {"slot": 2, "commands": []})["bytes"] as PackedByteArray
	corrupt_raw[corrupt_raw.size() - 1] = corrupt_raw[corrupt_raw.size() - 1] ^ 0xFF
	tr.inject_raw_frame(2, LoopbackTransport.HOST_PEER_ID, corrupt_raw)
	_pump(tr, host, [c1, c2], 120)
	_check(host.spoof_attempts_blocked >= 2, "coop.anti_spoof_blocked_2", "blocked=%d" % host.spoof_attempts_blocked)
	_check(host.hostile_packets_rejected >= 3, "coop.hostile_packets_rejected_3", "rejected=%d" % host.hostile_packets_rejected)
	_check(host.sim.get_actor_state(0) == s0_before, "coop.anti_spoof_slot0_untouched")

	# Run Ticks 2..55 (54 ticks, 55 total!) with commands, deeds, and per-slot NoticeFeed routing under 15% loss + jitter!
	for t in range(2, 56):
		if t % 5 == 0:
			host.submit_local_command(&"coop_move_mm", {"dx_mm": 350, "dz_mm": 120})
			c1.submit_command(&"coop_move_mm", {"dx_mm": -200, "dz_mm": 400})
			c2.submit_command(&"coop_move_mm", {"dx_mm": 180, "dz_mm": -240})
		if t == 10:
			host.submit_local_command(&"buy", {"item": 0, "place": sid0, "qty": 2})
			c1.submit_command(&"sell", {"item": 1, "place": sid0, "qty": 1})
			c2.submit_command(&"stance", {"stance": "flow"})
		if t == 18:
			host.submit_local_command(&"coop_deed", {
				"action": "DEED_DELIVER_GOODS", "place": sid0, "good": 0, "amount": 4,
				"notice_kind": "Arson", "witnessed": true, "event_id": (1 << 56) | 7001,
				"notice_text": "Host slot 0 private beacon",
			})
			c1.submit_command(&"coop_notice", {
				"deed_kind": "Arson", "settlement_id": sid0, "event_id": (1 << 56) | 7002,
				"witnessed": true, "text": "Slot 1 private report",
			})
		if t == 26:
			c1.submit_command(&"coop_deed", {"action": "DEED_SETTLE_DEBT", "place": sid0, "amount": 3})
			c2.submit_command(&"coop_deed", {"action": "DEED_MEDIATE_FEUD", "place": sid0})
		if t == 34:
			c2.submit_command(&"travel_to", {"place": sid1})
			c1.submit_command(&"coop_focus", {"province_id": prov1})
		if t == 42:
			host.submit_local_command(&"request_compression", {"factor": 4})
			c1.submit_command(&"request_compression", {"factor": 2})
			c2.submit_command(&"request_compression", {"factor": 3})
		if t == 48:
			host.submit_local_command(&"jump", {})
			c1.submit_command(&"crouch", {"on": true})
			c2.submit_command(&"rest", {})

		# Advance network a few ticks between host ticks to exercise realistic concurrent flight & jitter
		tr.step_network()
		host.poll_network()
		c1.poll_network()
		c2.poll_network()
		host.advance_tick()
		tr.step_network()
		c1.poll_network()
		c2.poll_network()

	# Drain all remaining retransmits & ACKs
	_pump(tr, host, [c1, c2], 240)

	var net_mid := tr.export_telemetry()
	_check(int(net_mid["total_dropped"]) > 0, "coop.loss_exercised", "dropped=%d" % int(net_mid["total_dropped"]))
	_check(int(net_mid["total_retransmitted"]) > 0, "coop.retransmit_exercised", "retrans=%d" % int(net_mid["total_retransmitted"]))
	_check(int(net_mid["total_reordered"]) > 0, "coop.reorder_exercised", "reordered=%d" % int(net_mid["total_reordered"]))
	_check(host.coop_tick() == 55 and c1.coop_tick() == 55 and c2.coop_tick() == 55, "coop.3p_at_tick_55",
		"ticks=%d/%d/%d" % [host.coop_tick(), c1.coop_tick(), c2.coop_tick()])
	_check(host.state_digest() == c1.state_digest() and host.state_digest() == c2.state_digest(), "coop.3p_lossy_sha256_equal",
		"h=%s c1=%s c2=%s" % [host.state_digest(), c1.state_digest(), c2.state_digest()])
	_check(host.chronicle_hash() == c1.chronicle_hash() and host.chronicle_hash() == c2.chronicle_hash(), "coop.3p_chronicle_hash_equal")
	_check(host.all_connected_peers_synced_at(55), "coop.3p_host_acks_all_synced")
	_check(c1.dlt2_frames_verified == 55 and c2.dlt2_frames_verified == 55, "coop.3p_dlt2_verified",
		"c1=%d c2=%d" % [c1.dlt2_frames_verified, c2.dlt2_frames_verified])
	_check(c1.dlt2_hash_matches == 55 and c2.dlt2_hash_matches == 55, "coop.3p_dlt2_hash_matches",
		"c1=%d c2=%d" % [c1.dlt2_hash_matches, c2.dlt2_hash_matches])

	# Verify per-slot NoticeFeed routing isolation (no cross-slot bleed!)
	var j0 := host.session.notice_feed.get_journal(0)
	var j1 := host.session.notice_feed.get_journal(1)
	var j2 := host.session.notice_feed.get_journal(2)
	_check(j0.size() == 1 and int((j0[0] as Dictionary)["event_id"]) == ((1 << 56) | 7001), "coop.notice_slot0_isolated")
	_check(j1.size() == 1 and int((j1[0] as Dictionary)["event_id"]) == ((1 << 56) | 7002), "coop.notice_slot1_isolated")
	_check(j2.is_empty(), "coop.notice_slot2_no_bleed", "j2=%d" % j2.size())
	_check(int(host.session.chronicle.call(&"compression_factor")) == 2, "coop.compression_agreement_min_2")
	_rec("tick55_3p_digest", host.state_digest())

	# ---- 4. LATE-JOIN CLIENT 3 MID-EPOCH VIA CHUNKED FORMAT-3 .rlmsav SNAPSHOT + DLT2 CATCH-UP ----
	var c3 := CoopSessionClient.new(3, tr, base_dir.path_join("c3"), "Toren Ironhand", "forgefolk", 2)
	tr.configure_link(3, {"base_latency_ticks": 2, "jitter_ticks": 2, "drop_rate_bps": 1500, "retransmit_ticks": 5})
	c3.connect_to_host(3)
	_pump(tr, host, [c1, c2, c3], 80)

	# Tick 56 joins slot 3 & triggers chunked Format-3 .rlmsav snapshot capture + streaming!
	host.advance_tick()
	# Validate host's captured Format-3 .rlmsav directly via SaveGame + tools/save_audit/envelope.py!
	var snap_check := host.sim.capture_v3_snapshot_bytes(host.session, base_dir.path_join("audit"))
	_check(bool(snap_check["ok"]), "latejoin.format3_snap_capture_ok")
	var env_check := SaveGame.read_envelope(snap_check["bytes"])
	_check(bool(env_check["ok"]) and int(env_check["envelope"]["format_version"]) == 3, "latejoin.format3_envelope_valid")
	var audit_path := base_dir.path_join("audit_t56.rlmsav")
	SaveGame.atomic_write(audit_path, snap_check["bytes"], false)
	var repo_root := ProjectSettings.globalize_path("res://").path_join("..").simplify_path()
	var env_py := repo_root.path_join("tools/save_audit/envelope.py")
	var py_out: Array = []
	var py_rc := OS.execute("python", [env_py, "validate", audit_path], py_out, true)
	_check(py_rc == 0, "latejoin.format3_envelope_py_valid", "\n".join(py_out))

	# Keep world ticking LIVE (Ticks 57..62) while Client 3's chunked snapshot is in flight!
	for t in range(57, 63):
		if t == 58:
			host.submit_local_command(&"coop_move_mm", {"dx_mm": 500, "dz_mm": 500})
			c1.submit_command(&"buy", {"item": 2, "place": sid0, "qty": 1})
		if t == 60:
			c2.submit_command(&"coop_deed", {"action": "DEED_DELIVER_GOODS", "place": sid1, "good": 2, "amount": 2})
		tr.step_network()
		host.poll_network()
		c1.poll_network()
		c2.poll_network()
		c3.poll_network()
		host.advance_tick()

	_pump(tr, host, [c1, c2, c3], 400)

	_check(c3.connected and c3.assigned_slot == 3, "latejoin.c3_slot3_assigned")
	_check(c3.snapshots_applied == 1 and c3.snapshot_history.size() == 1, "latejoin.c3_snapshot_applied")
	if not c3.snapshot_history.is_empty():
		var sh: Dictionary = c3.snapshot_history[0]
		_check(int(sh["chunk_count"]) >= 2, "latejoin.c3_multi_chunk_transfer", "chunks=%d bytes=%d" % [int(sh["chunk_count"]), int(sh["total_bytes"])])
	_check(c3.coop_tick() == 62, "latejoin.c3_caught_up_to_tick_62", "c3_tick=%d" % c3.coop_tick())
	_check(
		host.state_digest() == c1.state_digest()
		and host.state_digest() == c2.state_digest()
		and host.state_digest() == c3.state_digest(),
		"latejoin.all_4_peers_bit_identical_after_catchup",
		"h=%s c3=%s" % [host.state_digest(), c3.state_digest()]
	)

	# Client 3 now actively participates with its OWN Slot 3 commands (Ticks 63..66)!
	c3.submit_command(&"coop_move_mm", {"dx_mm": 777, "dz_mm": -333})
	c3.submit_command(&"coop_deed", {
		"action": "DEED_DELIVER_GOODS", "place": sid0, "good": 0, "amount": 3,
		"notice_kind": "Arson", "witnessed": true, "event_id": (1 << 56) | 7003,
	})
	_pump(tr, host, [c1, c2, c3], 120)
	for _t in range(63, 67):
		host.advance_tick()
		_pump(tr, host, [c1, c2, c3], 120)

	_check(host.coop_tick() == 66 and c3.coop_tick() == 66, "latejoin.all_4_at_tick_66")
	_check(
		host.state_digest() == c1.state_digest()
		and host.state_digest() == c2.state_digest()
		and host.state_digest() == c3.state_digest(),
		"latejoin.all_4_bit_identical_after_c3_commands"
	)
	_check(int(host.sim.get_actor_state(3)["deeds_done"]) == 1 and int(c3.sim.get_actor_state(3)["deeds_done"]) == 1, "latejoin.c3_deed_synced")
	_check(host.session.notice_feed.get_journal(3).size() == 1 and c3.session.notice_feed.get_journal(3).size() == 1, "latejoin.c3_notice_synced")
	_rec("tick66_4p_digest", host.state_digest())

	# ---- 5. NEGATIVE CONTROL: 1-BIT CLIENT TAMPER -> DESYNC_REPORT -> AUTOMATIC SNAPSHOT RESYNC ----
	var tamper := c2.inject_state_tamper_for_test()
	_check(bool(tamper["ok"]) and String(tamper["before_digest"]) != String(tamper["tampered_digest"]), "desync.tamper_mutated_digest")
	_check(c2.state_digest() != host.state_digest(), "desync.c2_diverged_from_host")

	# Advance Tick 67: c2 executes tick 67 from tampered state & sends TICK_ACK -> Host catches exact tick 67!
	host.advance_tick()
	_pump(tr, host, [c1, c2, c3], 400)

	_check(host.desync_reports.size() == 1, "desync.host_detected_exact_1_report", "count=%d" % host.desync_reports.size())
	if not host.desync_reports.is_empty():
		var rep: Dictionary = host.desync_reports[0]
		_check(int(rep["tick"]) == 67 and int(rep["peer_id"]) == 2 and int(rep["slot"]) == 2, "desync.exact_tick_peer_slot", str(rep))
		_check(String(rep["expected_digest"]) != String(rep["actual_digest"]), "desync.mismatched_digests_logged")
	_check(c2.desync_reports.size() == 1, "desync.client_received_desync_report")
	_check(c2.snapshots_applied == 1, "desync.client_applied_recovery_snapshot", "snaps=%d" % c2.snapshots_applied)

	# Continue Ticks 68..70 after automatic recovery -> verify all 4 peers restored to bit-identical parity!
	c2.submit_command(&"coop_move_mm", {"dx_mm": 120, "dz_mm": 80})
	_pump(tr, host, [c1, c2, c3], 120)
	for _t in range(68, 71):
		host.advance_tick()
		_pump(tr, host, [c1, c2, c3], 120)

	_check(
		host.state_digest() == c1.state_digest()
		and host.state_digest() == c2.state_digest()
		and host.state_digest() == c3.state_digest(),
		"desync.all_4_restored_bit_identical_parity",
		"h=%s c2=%s" % [host.state_digest(), c2.state_digest()]
	)
	_check(host.all_connected_peers_synced_at(70), "desync.host_confirms_all_synced_tick_70")
	_rec("tick70_post_resync_digest", host.state_digest())

	# ---- 6. PER-PLAYER CLIENT PREFS ISOLATION VS HOST AUTHORITY (MULTIPLAYER_READY Rule 10) ----
	host.set_local_pref("camera.fov_deg", 74.0)
	host.set_local_pref("audio.master_volume", 0.85)
	host.set_local_pref("accessibility.subtitles", true)
	host.set_local_pref("gameplay.combat_style", "directional")

	c1.set_local_pref("camera.fov_deg", 92.0)
	c1.set_local_pref("audio.master_volume", 0.40)
	c1.set_local_pref("accessibility.subtitles", false)
	c1.set_local_pref("gameplay.combat_style", "simple")

	c2.set_local_pref("camera.fov_deg", 104.0)
	c2.set_local_pref("audio.master_volume", 0.65)
	c2.set_local_pref("accessibility.bark_captions", false)

	c3.set_local_pref("camera.fov_deg", 62.0)
	c3.set_local_pref("audio.master_volume", 0.95)

	# Remote client MUST be blocked from mutating host-owned save policy
	var bad_host_mut := c1.set_local_pref("save.autosave_slots", 9)
	_check(not bool(bad_host_mut["ok"]) and String(bad_host_mut.get("code", "")) == "host_only", "prefs.remote_cannot_mutate_host_pref")
	_check(int(c1.get_local_pref("save.autosave_slots")) == 5 and int(c3.get_local_pref("save.autosave_slots")) == 5, "prefs.host_pref_propagated_authoritatively")

	# Each peer preserves its distinct per-player prefs with ZERO cross-peer bleed
	_check(absf(float(host.get_local_pref("camera.fov_deg")) - 74.0) < 0.01, "prefs.host_fov_isolated")
	_check(absf(float(c1.get_local_pref("camera.fov_deg")) - 92.0) < 0.01, "prefs.c1_fov_isolated")
	_check(absf(float(c2.get_local_pref("camera.fov_deg")) - 104.0) < 0.01, "prefs.c2_fov_isolated")
	_check(absf(float(c3.get_local_pref("camera.fov_deg")) - 62.0) < 0.01, "prefs.c3_fov_isolated")
	_check(bool(host.get_local_pref("accessibility.subtitles")) == true and bool(c1.get_local_pref("accessibility.subtitles")) == false, "prefs.captions_isolated")
	_check(absf(float(c1.get_local_pref("audio.master_volume")) - 0.40) < 0.01 and absf(float(c3.get_local_pref("audio.master_volume")) - 0.95) < 0.01, "prefs.volume_isolated")

	# World state digest MUST remain 100% unaffected by local client pref changes!
	_check(
		host.sim.compute_state_digest(host.session) == c1.sim.compute_state_digest(c1.session)
		and host.sim.compute_state_digest(host.session) == c2.sim.compute_state_digest(c2.session)
		and host.sim.compute_state_digest(host.session) == c3.sim.compute_state_digest(c3.session),
		"prefs.zero_impact_on_world_sync_digest"
	)

	# ---- 7. LIVE UISKIN COOP LOBBY HUD VERIFICATION ----
	var tel := host.export_lobby_telemetry()
	var hud := CoopLobbyHud.new("neutral", 900, 1.0, 0)
	hud.update_from_telemetry(tel)
	_check(hud.current_sync_badge_text() == CoopLobbyHud.SYNC_BADGE_OK, "hud.badge_in_sync", hud.current_sync_badge_text())
	_check(hud.is_upright_text_enforced(), "hud.upright_text")
	_check(float(hud.theme.get_meta("body_contrast", 0.0)) >= UiSkin.MIN_WCAG_BODY_CONTRAST, "hud.wcag_aa_contrast")

	# Verify RESYNCING badge state
	var tel_resync := tel.duplicate(true)
	tel_resync["all_synced"] = false
	hud.update_from_telemetry(tel_resync)
	_check(hud.current_sync_badge_text() == CoopLobbyHud.SYNC_BADGE_RESYNC, "hud.badge_resyncing", hud.current_sync_badge_text())

	# Verify culture skin swap works cleanly
	hud.apply_skin("imperial", 900, 1.0)
	hud.update_from_telemetry(tel)
	_check(String(hud.theme.get_meta("skin_id", "")) == "imperial", "hud.culture_skin_swap")
	hud.free()


# ---- 8. Static Hygiene Lint over game/net/** ----

func _test_static_net_hygiene() -> void:
	var singleton_patterns := [
		r'static var (the_)?player ',
		r'static var (local_)?(player|controller)s?\s*[:=]',
		r'static var player_\w+',
		r'/root/(Player|player)',
		r'get_node(_or_null)?\("(%|\.\./)*Player"\)',
		r'get_first_node_in_group\(&?"player"\)',
		r'add_to_group\(&?"player"\)',
		r'Engine\.(register|get)_singleton\(&?"Player',
		r' (is_local_player|local_player) ',
	]
	var sing_rxs: Array[RegEx] = []
	for p: String in singleton_patterns:
		var r := RegEx.new()
		r.compile(p)
		sing_rxs.append(r)

	var raw_key_rx := RegEx.new()
	raw_key_rx.compile(r'\b(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)\b')
	var raw_rng_rx := RegEx.new()
	raw_rng_rx.compile(r'\b(randf|randi|randf_range|randi_range|randomize|RandomNumberGenerator)\b')
	var vtb_rx := RegEx.new()
	vtb_rx.compile(r'\b(var_to_bytes|bytes_to_var|store_var|get_var)\s*\(')
	var dict_io_rx := RegEx.new()
	dict_io_rx.compile(r'^\s*(?:static\s+)?func\s+(to_dict|from_dict)\s*\(')

	var net_files := _list_gd_files("res://net")
	_check(net_files.size() >= 5, "hygiene.net_files_found", "count=%d" % net_files.size())

	var hits := 0
	for f: String in net_files:
		if f.find("/tests/") >= 0:
			continue
		var lines := FileAccess.get_file_as_string(f).split("\n")
		for i in lines.size():
			var line := lines[i]
			if line.strip_edges().begins_with("#"):
				continue
			for r: RegEx in sing_rxs:
				if r.search(line):
					printerr("HYGIENE SINGLETON %s:%d: %s" % [f, i + 1, line.strip_edges()])
					hits += 1
			if raw_key_rx.search(line):
				printerr("HYGIENE RAW_KEY %s:%d: %s" % [f, i + 1, line.strip_edges()])
				hits += 1
			if raw_rng_rx.search(line):
				printerr("HYGIENE RAW_RNG %s:%d: %s" % [f, i + 1, line.strip_edges()])
				hits += 1
			if vtb_rx.search(line):
				printerr("HYGIENE VAR_TO_BYTES %s:%d: %s" % [f, i + 1, line.strip_edges()])
				hits += 1
			if dict_io_rx.search(line):
				printerr("HYGIENE TO_FROM_DICT %s:%d: %s" % [f, i + 1, line.strip_edges()])
				hits += 1
	_check(hits == 0, "hygiene.net_zero_violations", "hits=%d" % hits)


func _list_gd_files(dir_path: String) -> Array[String]:
	var out: Array[String] = []
	var d := DirAccess.open(dir_path)
	if d == null:
		return out
	for fn: String in d.get_files():
		if fn.ends_with(".gd"):
			out.append(dir_path.path_join(fn))
	for sub: String in d.get_directories():
		out.append_array(_list_gd_files(dir_path.path_join(sub)))
	return out
