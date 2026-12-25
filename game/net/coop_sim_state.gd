class_name CoopSimState
extends RefCounted
## Shared deterministic lockstep & delta-sync simulation state engine for RealmGDX Co-op
## (`docs/MULTIPLAYER_READY.md`, `SIM_CONTRACT` §15.3 / §20).
##
## Drives a real `GameSession` (`Chronicle` + `PlayerSlots` + `CommandBus` + `SaveGame` + `NoticeFeed`)
## identically on both Host (`CoopSessionHost`) and every Client (`CoopSessionClient`):
##   - 100% integer-only canonical state & commands (ZERO floats in wire commands)
##   - Deterministic per-tick `Chronicle` stepping (`CHRONICLE_TICKS_PER_STEP = 240` = 4 in-world hours)
##   - Format-3 `.rlmsav` snapshot builder & restorer (`KNOB..JRNL` + `BUBL/ACTR` + `PLYR/notice_feed`)
##   - `SIM_CONTRACT §20.5` `DLT2` delta frame builder & version-verified validator
##   - Canonical 64-hex SHA-256 world state digest covering Chronicle + PlayerSlots + Bubble + NoticeFeed
##   - Uses `export_state_dict()` / `import_state_dict()` (no `to_dict`/`from_dict` save-audit conflicts)
##   - ZERO player singletons, ZERO raw RNG, ZERO `var_to_bytes`.

const STATE_SCHEMA_VERSION := 1
const CHRONICLE_TICKS_PER_STEP := 240  # 4 in-world hours (6 lockstep ticks = 1 Chronicle day)
const SNAPSHOT_CHUNK_SIZE := 16384     # 16 KiB per CRC-verified SNAPSHOT_CHUNK frame
const FIXED_EPOCH_UNIX := 1700000000   # deterministic header timestamp (no wall-clock drift)

var coop_tick: int = 0
var actors: Dictionary = {}            # str(slot) -> deterministic integer actor state Dictionary
var last_state_digest: String = ""
var last_chronicle_hash: String = ""
var total_commands_applied: int = 0
var total_deeds_applied: int = 0
var _active_session: GameSession = null
var _prev_pslt_rows: Dictionary = {}   # slot (int) -> canonical bytes (for DLT2 diff)
var _prev_actor_rows: Dictionary = {}  # slot (int) -> canonical bytes (for DLT2 diff)
var _scratch_counter: int = 0


static func ensure_ops_registered() -> void:
	CommandOps.register(&"coop_move_mm", CommandOps.Route.BUBBLE, ["dx_mm", "dz_mm"])
	CommandOps.register(&"coop_notice", CommandOps.Route.BUBBLE, ["deed_kind", "settlement_id", "event_id"])
	CommandOps.register(&"coop_deed", CommandOps.Route.SIM, ["action", "place"])
	CommandOps.register(&"coop_focus", CommandOps.Route.SIM, ["province_id"])


func reset_state() -> void:
	coop_tick = 0
	actors.clear()
	last_state_digest = ""
	last_chronicle_hash = ""
	total_commands_applied = 0
	total_deeds_applied = 0
	_prev_pslt_rows.clear()
	_prev_actor_rows.clear()


func bind_session(sess: GameSession) -> void:
	ensure_ops_registered()
	_active_session = sess
	if sess != null and sess.bus != null:
		sess.bus.sim_sink = Callable(self, "_exec_sim_cmd")
		for k in actors.keys():
			var rec: Dictionary = actors[k]
			var pid := int(rec.get("person_id", 0))
			if pid != 0:
				sess.bus.register_actor(pid, Callable(self, "_exec_bubble_cmd"))


func _ensure_actor_rec(slot: int, display_name: String = "", culture: String = "neutral") -> Dictionary:
	var sk := str(slot)
	if not actors.has(sk):
		actors[sk] = {
			"slot": slot,
			"person_id": 0,
			"x_mm": slot * 2000,
			"z_mm": 0,
			"jumps": 0,
			"stance": "guard",
			"crouching": false,
			"buys": 0,
			"sells": 0,
			"travels": 0,
			"pays": 0,
			"rests": 0,
			"deeds_done": 0,
			"notices_pushed": 0,
			"bus_seq": 0,
			"chron_seq": 0,
			"bubble_seq": 0,
			"active": true,
			"display_name": display_name if display_name != "" else ("Player %d" % slot),
			"culture": culture,
		}
	else:
		var rec: Dictionary = actors[sk]
		if display_name != "":
			rec["display_name"] = display_name
		if culture != "":
			rec["culture"] = culture
	return actors[sk]


func get_actor_state(slot: int) -> Dictionary:
	var sk := str(slot)
	if not actors.has(sk):
		return {}
	return (actors[sk] as Dictionary).duplicate(true)


func export_state_dict() -> Dictionary:
	var actors_out: Dictionary = {}
	var keys := actors.keys()
	keys.sort()
	for k in keys:
		actors_out[String(k)] = (actors[k] as Dictionary).duplicate(true)
	return {
		"schema_version": STATE_SCHEMA_VERSION,
		"coop_tick": coop_tick,
		"total_commands_applied": total_commands_applied,
		"total_deeds_applied": total_deeds_applied,
		"actors": actors_out,
	}


func import_state_dict(d: Variant) -> Dictionary:
	if not (d is Dictionary):
		return {"ok": false, "error": "CoopSimState import expects Dictionary"}
	var dm: Dictionary = d
	if int(dm.get("schema_version", 0)) != STATE_SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported CoopSimState schema_version %s" % str(dm.get("schema_version", 0))}
	var ferr := NetWire.check_no_floats(dm, "coop_sim_state")
	if ferr != "":
		return {"ok": false, "error": ferr}
	coop_tick = int(dm.get("coop_tick", 0))
	total_commands_applied = int(dm.get("total_commands_applied", 0))
	total_deeds_applied = int(dm.get("total_deeds_applied", 0))
	actors.clear()
	var ain: Dictionary = dm.get("actors", {})
	var keys := ain.keys()
	keys.sort()
	for k in keys:
		if ain[k] is Dictionary:
			actors[String(k)] = (ain[k] as Dictionary).duplicate(true)
	return {"ok": true, "error": ""}


## Executes one authoritative lockstep tick `target_tick` identically on Host and every Client.
## `tick_ops`: ordered lifecycle ops (join_slot / leave_slot) for this tick.
## `cmd_dicts`: canonically sorted Array[Dictionary] of float-free GameCommands for this tick.
## Returns {"ok": bool, "tick": int, "state_digest": String, "chronicle_hash": String, "dlt2_bytes": PackedByteArray, "applied_cmds": int, "rejected": Array}.
func execute_lockstep_tick(
	sess: GameSession,
	target_tick: int,
	tick_ops: Array,
	cmd_dicts: Array,
	build_dlt2: bool = false
) -> Dictionary:
	if sess == null or not sess.is_chronicle_ready():
		return {"ok": false, "error": "GameSession Chronicle is not initialized"}
	bind_session(sess)

	var prev_tick := coop_tick
	var prev_digest := last_state_digest if last_state_digest != "" else compute_state_digest(sess)
	if build_dlt2 and _prev_pslt_rows.is_empty():
		_snapshot_dlt2_baseline(sess)

	# 1. Lifecycle ops (sorted deterministically by slot, op)
	var ordered_ops := tick_ops.duplicate(true)
	ordered_ops.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var sa := int(a.get("slot", 0))
		var sb := int(b.get("slot", 0))
		if sa != sb:
			return sa < sb
		return String(a.get("op", "")) < String(b.get("op", ""))
	)
	for op_v in ordered_ops:
		var opd: Dictionary = op_v
		var kind := String(opd.get("op", ""))
		var slot := int(opd.get("slot", -1))
		if kind == "join_slot" and slot >= 0 and slot < SaveGame.SHARED_SECTION:
			var sid := int(opd.get("settlement_id", 0))
			var adopt := int(opd.get("adopt_person", 0))
			var dname := String(opd.get("display_name", "Player %d" % slot))
			var cult := String(opd.get("culture", "neutral"))
			var placeholder_pid := (1 << 56) | (slot + 1)
			sess.join_slot(placeholder_pid, sid, slot, adopt)
			var rec := _ensure_actor_rec(slot, dname, cult)
			rec["active"] = true
			rec["bus_seq"] = 0
			rec["chron_seq"] = 0
			rec["bubble_seq"] = 0
		elif kind == "leave_slot" and slot >= 0 and slot < SaveGame.SHARED_SECTION:
			var rec_l := _ensure_actor_rec(slot)
			var cseq := int(rec_l["chron_seq"]) + 1
			rec_l["chron_seq"] = cseq
			rec_l["active"] = false
			sess.leave_slot(slot, cseq)

	# 2. Canonical command ordering: (slot ASC, client_seq ASC, actor_id ASC) -> arrival-order invariant!
	var ordered_cmds: Array[GameCommand] = []
	var rejected: Array[String] = []
	for cd_v in cmd_dicts:
		var u := NetWire.unpack_command_dict(cd_v)
		if not bool(u["ok"]):
			rejected.append(String(u["error"]))
			continue
		var cmd: GameCommand = u["command"]
		cmd.arrival = target_tick
		ordered_cmds.append(cmd)
	ordered_cmds.sort_custom(GameCommand.order)

	# 3. Validate & dispatch through real GameSession.bus (CommandBus + PlayerSlots)
	sess.bus.arrival = target_tick
	var accepted_wire_entries: Array[PackedByteArray] = []
	for cmd: GameCommand in ordered_cmds:
		if cmd.actor_id != 0 and not sess.bus.has_actor(cmd.actor_id):
			sess.bus.register_actor(cmd.actor_id, Callable(self, "_exec_bubble_cmd"))
		var why := sess.bus.submit(cmd)
		if why != "":
			rejected.append("%s: %s" % [cmd, why])
			continue
		var rec_c := _ensure_actor_rec(cmd.slot)
		rec_c["bus_seq"] = cmd.client_seq
		total_commands_applied += 1
		if build_dlt2:
			accepted_wire_entries.append(cmd.encode())
	var dispatched_count := sess.bus.flush()

	# 4. Step live C++ Chronicle deterministically so all P0 journal entries apply on this tick
	var cur_ctick := int(sess.chronicle.call(&"get_tick"))
	sess.chronicle.call(&"run_to_tick", cur_ctick + CHRONICLE_TICKS_PER_STEP)

	# 5. Sync real Chronicle Person IDs, focus provinces, and active flags back into PlayerSlots & actors
	sync_slots_from_chronicle(sess)

	# 6. Finalize tick & compute canonical SHA-256 world state digest
	coop_tick = target_tick
	last_chronicle_hash = String(sess.chronicle.call(&"state_hash"))
	last_state_digest = compute_state_digest(sess)

	var dlt2_bytes := PackedByteArray()
	if build_dlt2:
		dlt2_bytes = _build_dlt2_for_tick(sess, prev_tick, coop_tick, prev_digest, last_state_digest, accepted_wire_entries)

	return {
		"ok": true,
		"error": "",
		"tick": coop_tick,
		"state_digest": last_state_digest,
		"chronicle_hash": last_chronicle_hash,
		"dlt2_bytes": dlt2_bytes,
		"applied_cmds": dispatched_count,
		"rejected": rejected,
	}


## Synchronizes authoritative C++ Chronicle player rows (real 64-bit Person EntityIds, focus_province)
## into GameSession.slots and CoopSimState.actors without clobbering CommandBus `last_client_seq`.
func sync_slots_from_chronicle(sess: GameSession) -> void:
	if sess == null or not sess.is_chronicle_ready():
		return
	var cplayers: Array = sess.chronicle.call(&"players")
	for row_v in cplayers:
		if not (row_v is Dictionary):
			continue
		var crow: Dictionary = row_v
		var s := int(crow.get("slot", -1))
		if s < 0 or s >= SaveGame.SHARED_SECTION:
			continue
		var pid := int(crow.get("person", 0))
		var joined := int(crow.get("joined", 0))
		var focus := int(crow.get("focus_province", 0))
		var active := bool(crow.get("active", true))
		var chron_seq := int(crow.get("last_client_seq", 0))

		var rec := _ensure_actor_rec(s)
		rec["person_id"] = pid
		rec["active"] = active
		rec["chron_seq"] = chron_seq

		var srow := sess.slots.row(s)
		if srow.is_empty():
			sess.slots.join(pid, joined, s)
			srow = sess.slots.row(s)
		srow["person"] = pid
		srow["joined"] = joined
		srow["focus_province"] = focus
		srow["last_client_seq"] = int(rec["bus_seq"])
		if active:
			srow["flags"] = int(srow.get("flags", 0)) | PlayerSlots.ACTIVE
		else:
			srow["flags"] = int(srow.get("flags", 0)) & ~PlayerSlots.ACTIVE
		if not sess.notice_feed.has_slot(s):
			sess.notice_feed.register_slot(s)
		if pid != 0:
			sess.bus.register_actor(pid, Callable(self, "_exec_bubble_cmd"))


# ---- CommandBus Executors (SIM -> Chronicle, BUBBLE -> deterministic integer state + NoticeFeed) ----

func _exec_sim_cmd(cmd: GameCommand) -> void:
	if _active_session == null or not _active_session.is_chronicle_ready():
		return
	var ch: Object = _active_session.chronicle
	var rec := _ensure_actor_rec(cmd.slot)
	var op := cmd.op
	var args: Dictionary = cmd.args

	if op == &"coop_deed":
		var bseq := int(rec["bubble_seq"]) + 1
		rec["bubble_seq"] = bseq
		rec["deeds_done"] = int(rec["deeds_done"]) + 1
		total_deeds_applied += 1
		var place := int(args.get("place", 0))
		var deed := {
			"slot": cmd.slot,
			"bubble_seq": bseq,
			"agent": cmd.actor_id,
			"place": place,
			"action": String(args.get("action", "DEED_DELIVER_GOODS")),
			"magnitude": 1,
		}
		if args.has("good"):
			deed["good"] = int(args["good"])
		if args.has("amount"):
			deed["amount"] = int(args["amount"])
		if args.has("target") and int(args["target"]) != 0:
			deed["target"] = int(args["target"])
		ch.call(&"submit_deed", deed)

		# Optional per-slot NoticeFeed routing (strictly scoped to cmd.slot, zero bleed!)
		var nkind := String(args.get("notice_kind", ""))
		if nkind != "":
			var eid := int(args.get("event_id", (1 << 56) | (cmd.slot * 10000 + bseq)))
			_active_session.notice_feed.push_deed(cmd.slot, nkind, {
				"event_id": eid,
				"settlement_id": place,
				"tick": cmd.arrival,
				"now_ms": cmd.arrival * 5000,
				"importance": 0.75,
				"player_caused": true,
				"is_actor": true,
				"witnessed": bool(args.get("witnessed", true)),
				"text": String(args.get("notice_text", "")),
			})
			rec["notices_pushed"] = int(rec["notices_pushed"]) + 1
		return

	# Contiguous Chronicle client_seq for JK_COMMAND / JK_SET_FOCUS / JK_REQUEST_COMPRESSION
	var cseq := int(rec["chron_seq"]) + 1
	rec["chron_seq"] = cseq

	match op:
		&"travel_to":
			var place := int(args.get("place", 0))
			ch.call(&"submit", cmd.actor_id, cmd.slot, 0, PackedInt64Array([place]), cseq)
			rec["travels"] = int(rec["travels"]) + 1
		&"buy":
			var place := int(args.get("place", 0))
			var good_idx := int(args.get("item", 0))
			var qty := int(args.get("qty", 1))
			ch.call(&"submit", cmd.actor_id, cmd.slot, 1, PackedInt64Array([place, good_idx, qty]), cseq)
			rec["buys"] = int(rec["buys"]) + 1
		&"sell":
			var place := int(args.get("place", 0))
			var good_idx := int(args.get("item", 0))
			var qty := int(args.get("qty", 1))
			ch.call(&"submit", cmd.actor_id, cmd.slot, 2, PackedInt64Array([place, good_idx, qty]), cseq)
			rec["sells"] = int(rec["sells"]) + 1
		&"pay":
			var target_p := int(args.get("to", 0))
			var amount := int(args.get("amount", 1))
			ch.call(&"submit", cmd.actor_id, cmd.slot, 3, PackedInt64Array([target_p, amount]), cseq)
			rec["pays"] = int(rec["pays"]) + 1
		&"rest":
			ch.call(&"submit", cmd.actor_id, cmd.slot, 4, PackedInt64Array(), cseq)
			rec["rests"] = int(rec["rests"]) + 1
		&"request_compression":
			var factor := int(args.get("factor", 1))
			ch.call(&"request_compression", cmd.slot, factor, cseq)
		&"coop_focus":
			var prov := int(args.get("province_id", 0))
			ch.call(&"set_focus_province", cmd.slot, prov, cseq)


func _exec_bubble_cmd(cmd: GameCommand) -> void:
	if cmd.slot < 0:
		return
	var rec := _ensure_actor_rec(cmd.slot)
	match cmd.op:
		&"coop_move_mm":
			rec["x_mm"] = int(rec["x_mm"]) + int(cmd.args.get("dx_mm", 0))
			rec["z_mm"] = int(rec["z_mm"]) + int(cmd.args.get("dz_mm", 0))
		&"jump":
			rec["jumps"] = int(rec["jumps"]) + 1
		&"stance":
			rec["stance"] = String(cmd.args.get("stance", "guard"))
		&"crouch":
			rec["crouching"] = bool(cmd.args.get("on", false))
		&"coop_notice":
			if _active_session != null:
				var sid := int(cmd.args.get("settlement_id", 0))
				var eid := int(cmd.args.get("event_id", (1 << 56) | (cmd.slot * 1000 + cmd.client_seq)))
				var dkind := String(cmd.args.get("deed_kind", "Arson"))
				_active_session.notice_feed.push_deed(cmd.slot, dkind, {
					"event_id": eid,
					"settlement_id": sid,
					"tick": cmd.arrival,
					"now_ms": cmd.arrival * 5000,
					"importance": 0.75,
					"player_caused": true,
					"is_actor": true,
					"witnessed": bool(cmd.args.get("witnessed", true)),
					"text": String(cmd.args.get("text", "")),
				})
				rec["notices_pushed"] = int(rec["notices_pushed"]) + 1


# ---- Canonical SHA-256 World State Digest (excludes local per-player ClientPrefsStore!) ----

func compute_state_digest(sess: GameSession) -> String:
	if sess == null or not sess.is_chronicle_ready():
		return ""
	var ctick := int(sess.chronicle.call(&"get_tick"))
	var chash := String(sess.chronicle.call(&"state_hash"))

	var slot_rows: Array = []
	for row_v in (sess.chronicle.call(&"players") as Array):
		if row_v is Dictionary:
			var r: Dictionary = row_v
			slot_rows.append({
				"slot": int(r.get("slot", 0)),
				"person": int(r.get("person", 0)),
				"joined": int(r.get("joined", 0)),
				"focus_province": int(r.get("focus_province", 0)),
				"last_client_seq": int(r.get("last_client_seq", 0)),
				"active": bool(r.get("active", false)),
				"compression": int(r.get("compression", 0)),
			})
	slot_rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["slot"]) < int(b["slot"])
	)

	var notice_digests: Dictionary = {}
	for s: int in sess.notice_feed.slot_ids():
		notice_digests[str(s)] = RealmRng.hash_variant(sess.notice_feed.to_dict(s))

	return RealmRng.hash_variant({
		"schema": STATE_SCHEMA_VERSION,
		"coop_tick": coop_tick,
		"chronicle_tick": ctick,
		"chronicle_hash": chash,
		"slots": slot_rows,
		"bubble": export_state_dict(),
		"notices": notice_digests,
	})


# ---- Format-3 .rlmsav Snapshot Capture & Restore (Late Join & Desync Resync) ----

## Captures the complete authoritative GameSession + CoopSimState as a Format-3 TLV `.rlmsav` byte array
## containing Chronicle contract chunks, `BUBL/ACTR` co-op bubble state, and `PLYR` per-slot NoticeFeed.
func capture_v3_snapshot_bytes(sess: GameSession, scratch_dir: String) -> Dictionary:
	if sess == null or not sess.is_chronicle_ready():
		return {"ok": false, "error": "Chronicle not ready", "bytes": PackedByteArray(), "sha256": ""}
	DirAccess.make_dir_recursive_absolute(scratch_dir)
	_scratch_counter += 1
	var snap_path := scratch_dir.path_join("coop_snap_t%d_%d.rlmsav" % [coop_tick, _scratch_counter])

	# Build PLYR (per-slot NoticeFeed) and BUBL (ACTR CoopSimState) game-layer chunks
	var slot_ids: Array[int] = []
	var seen_slots: Dictionary = {}
	for s: int in sess.active_slot_ids():
		seen_slots[s] = true
	for s: int in sess.notice_feed.slot_ids():
		seen_slots[s] = true
	for k in actors.keys():
		seen_slots[int(k)] = true
	for k in seen_slots.keys():
		slot_ids.append(int(k))
	slot_ids.sort()

	var max_slot := 0
	var plyr_sections: Array = []
	for s: int in slot_ids:
		if s > max_slot:
			max_slot = s
		var sobj := {}
		if sess.notice_feed.has_slot(s):
			sobj["notice_feed"] = sess.notice_feed.to_dict(s)
		plyr_sections.append(SaveGame.slot_section(s, sobj))

	var game_chunks: Array = [
		SaveGame.make_sectioned_chunk("BUBL", [SaveGame.tag_section("ACTR", export_state_dict())]),
	]
	if not plyr_sections.is_empty():
		game_chunks.append(SaveGame.make_sectioned_chunk("PLYR", plyr_sections))

	var extra_hdr := {
		"game_build": GameSession.GAME_BUILD,
		"player_slot_count": maxi(1, max_slot + 1),
		"save_kind": SaveGame.SAVE_KIND_AUTO,
		"ironman": 1 if sess.ironman else 0,
		"label": "coop-tick-%d" % coop_tick,
		"world_id": sess.world_id,
		"save_serial": maxi(1, coop_tick),
		"wallclock_unix": FIXED_EPOCH_UNIX + coop_tick * 60,
	}

	var wr := SaveGame.save_chronicle_v3(snap_path, sess.chronicle, game_chunks, extra_hdr, false)
	if not bool(wr["ok"]):
		return {"ok": false, "error": String(wr["error"]), "bytes": PackedByteArray(), "sha256": ""}
	var raw := FileAccess.get_file_as_bytes(snap_path)
	DirAccess.remove_absolute(snap_path)
	if raw.is_empty():
		return {"ok": false, "error": "captured Format-3 snapshot is empty", "bytes": PackedByteArray(), "sha256": ""}
	return {
		"ok": true,
		"error": "",
		"bytes": raw,
		"sha256": NetWire.sha256_bytes(raw),
		"crc32": SaveGame.crc32(raw),
		"tick": coop_tick,
	}


## Restores a verified Format-3 `.rlmsav` byte array into `sess` and `self`, achieving bit-identical parity.
func restore_v3_snapshot_bytes(sess: GameSession, raw_bytes: PackedByteArray, scratch_dir: String) -> Dictionary:
	var env_chk := SaveGame.read_envelope(raw_bytes)
	if not bool(env_chk["ok"]):
		return {"ok": false, "error": "invalid RLMSAVE envelope: %s" % String(env_chk["error"])}
	var env: Dictionary = env_chk["envelope"]
	if int(env.get("format_version", 0)) != SaveGame.FORMAT_VERSION:
		return {"ok": false, "error": "expected Format-3 RLMSAVE, got %d" % int(env.get("format_version", 0))}

	DirAccess.make_dir_recursive_absolute(scratch_dir)
	_scratch_counter += 1
	var tmp_path := scratch_dir.path_join("coop_restore_%d.rlmsav" % _scratch_counter)
	var aw := SaveGame.atomic_write(tmp_path, raw_bytes, false)
	if not bool(aw["ok"]):
		return {"ok": false, "error": "staging snapshot write failed: %s" % String(aw["error"])}

	var ld := sess.load_from_file(tmp_path)
	DirAccess.remove_absolute(tmp_path)
	if not bool(ld["ok"]):
		return {"ok": false, "error": "GameSession.load_from_file failed: %s" % String(ld["error"])}

	var loaded_env: Dictionary = ld["envelope"]
	var ctags: Dictionary = loaded_env.get("chunks_by_tag", {})
	if not ctags.has("BUBL"):
		return {"ok": false, "error": "Format-3 co-op snapshot missing BUBL chunk"}
	var bubl_dsecs: Dictionary = (ctags["BUBL"] as Dictionary).get("decoded_sections", {})
	if not bubl_dsecs.has("ACTR"):
		return {"ok": false, "error": "Format-3 co-op snapshot missing BUBL/ACTR section"}
	var imp := import_state_dict(bubl_dsecs["ACTR"])
	if not bool(imp["ok"]):
		return imp

	bind_session(sess)
	sync_slots_from_chronicle(sess)
	last_chronicle_hash = String(sess.chronicle.call(&"state_hash"))
	last_state_digest = compute_state_digest(sess)
	_snapshot_dlt2_baseline(sess)
	return {
		"ok": true,
		"error": "",
		"tick": coop_tick,
		"state_digest": last_state_digest,
		"chronicle_hash": last_chronicle_hash,
	}


# ---- SIM_CONTRACT §20.5 DLT2 Binary Delta Builder ----

func _snapshot_dlt2_baseline(sess: GameSession) -> void:
	_prev_pslt_rows.clear()
	_prev_actor_rows.clear()
	if sess == null or not sess.is_chronicle_ready():
		return
	for row_v in (sess.chronicle.call(&"players") as Array):
		if row_v is Dictionary:
			var r: Dictionary = row_v
			var s := int(r.get("slot", 0))
			_prev_pslt_rows[s] = RealmRng.canonical_json(r).to_utf8_buffer()
	for k in actors.keys():
		var s := int(k)
		_prev_actor_rows[s] = RealmRng.canonical_json(actors[k]).to_utf8_buffer()


func _build_dlt2_for_tick(
	sess: GameSession,
	base_tick: int,
	target_tick: int,
	base_digest: String,
	target_digest: String,
	jrnl_entries: Array[PackedByteArray]
) -> PackedByteArray:
	# Canonical §15.2 table order: PSLT (20) < JRNL (23) < BUBL (26)
	var pslt_rows: Array = []
	for row_v in (sess.chronicle.call(&"players") as Array):
		if not (row_v is Dictionary):
			continue
		var r: Dictionary = row_v
		var s := int(r.get("slot", 0))
		var cur_b := RealmRng.canonical_json(r).to_utf8_buffer()
		var prev_b: Variant = _prev_pslt_rows.get(s, null)
		if prev_b == null:
			pslt_rows.append({"key": s, "mode": NetWire.DM_FULL, "bytes": cur_b})
		elif (prev_b as PackedByteArray) != cur_b:
			pslt_rows.append({"key": s, "mode": NetWire.DM_PATCH, "bytes": cur_b})
		_prev_pslt_rows[s] = cur_b
	pslt_rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["key"]) < int(b["key"]))

	var jrnl_rows: Array = []
	for i in jrnl_entries.size():
		jrnl_rows.append({"key": (target_tick << 16) | i, "mode": NetWire.DM_FULL, "bytes": jrnl_entries[i]})

	var bubl_rows: Array = []
	var akeys := actors.keys()
	akeys.sort()
	for k in akeys:
		var s := int(k)
		var cur_b := RealmRng.canonical_json(actors[k]).to_utf8_buffer()
		var prev_b: Variant = _prev_actor_rows.get(s, null)
		if prev_b == null:
			bubl_rows.append({"key": s, "mode": NetWire.DM_FULL, "bytes": cur_b})
		elif (prev_b as PackedByteArray) != cur_b:
			bubl_rows.append({"key": s, "mode": NetWire.DM_PATCH, "bytes": cur_b})
		_prev_actor_rows[s] = cur_b
	bubl_rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["key"]) < int(b["key"]))

	var tables: Array = []
	if not pslt_rows.is_empty():
		tables.append({"tag": "PSLT", "chunk_version": NetWire.DLT2_TABLE_VERSIONS["PSLT"], "rows": pslt_rows})
	if not jrnl_rows.is_empty():
		tables.append({"tag": "JRNL", "chunk_version": NetWire.DLT2_TABLE_VERSIONS["JRNL"], "rows": jrnl_rows})
	if not bubl_rows.is_empty():
		tables.append({"tag": "BUBL", "chunk_version": NetWire.DLT2_TABLE_VERSIONS["BUBL"], "rows": bubl_rows})

	var packed := NetWire.pack_dlt2_bytes(
		base_tick,
		target_tick,
		NetWire.digest_to_u64(base_digest),
		NetWire.digest_to_u64(target_digest),
		tables
	)
	return packed["bytes"] if bool(packed["ok"]) else PackedByteArray()
