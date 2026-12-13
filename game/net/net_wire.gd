class_name NetWire
extends RefCounted
## Deterministic binary/JSON-envelope wire framing (`RLMNET/1`) and `DLT2` delta binary codec
## for RealmGDX Post-M14 Co-op Multiplayer (`docs/MULTIPLAYER_READY.md`, `SIM_CONTRACT` §20.5).
##
## Wire frame layout (little-endian, 40-byte fixed header + meta UTF-8 JSON + optional binary blob):
##   0..7   MAGIC = "RLMNET/1" (8 ASCII bytes)
##   8..9   u16 protocol_version (1)
##   10     u8  packet_kind (Kind enum 1..9)
##   11     u8  sender_slot (0..254 player slot, 255 host/unassigned)
##   12..15 u32 seq (monotonic per-sender packet sequence)
##   16..19 u32 ack_seq (cumulative acknowledged peer sequence)
##   20..27 u64 sim_tick (associated lockstep simulation tick)
##   28..31 u32 meta_len (UTF-8 canonical lossless $i64 JSON metadata length)
##   32..35 u32 blob_len (optional raw binary payload length: Format-3 .rlmsav chunk or DLT2 bytes)
##   36..39 u32 crc32 (IEEE 802.3 CRC-32 via SaveGame.crc32 covering [0..35] + meta + blob)
##   40..   meta_bytes[meta_len] + blob_bytes[blob_len]
##
## Guarantees:
##   - ZERO `var_to_bytes`, ZERO floats in canonical command payloads (`CMD_BATCH`)
##   - Lossless 64-bit integer preservation via `RealmRng` `{"$i64": "<16 lowercase hex>"}`
##   - Strict hostile-packet rejection (bad magic, version, kind, truncation, trailing bytes,
##     corrupted CRC32, invalid UTF-8/JSON, float injection, oversized frame, slot spoofing)
##   - ZERO player singletons, ZERO raw RNG calls.

const PROTOCOL_TAG := "RLMNET/1"
const MAGIC_BYTES := [0x52, 0x4C, 0x4D, 0x4E, 0x45, 0x54, 0x2F, 0x31] # "RLMNET/1"
const PROTOCOL_VERSION := 1
const HEADER_BYTES := 40

const MAX_META_BYTES := 65536
const MAX_BLOB_BYTES := 196608
const MAX_FRAME_BYTES := HEADER_BYTES + MAX_META_BYTES + MAX_BLOB_BYTES

const UNASSIGNED_SLOT := 255
const MAX_PLAYER_SLOT := 254

# Packet kinds (append-only)
enum Kind {
	HELLO = 1,
	WELCOME = 2,
	CMD_BATCH = 3,
	TICK_ACK = 4,
	DLT2_SYNC = 5,
	SNAPSHOT_CHUNK = 6,
	DESYNC_REPORT = 7,
	HEARTBEAT = 8,
	LEAVE = 9,
}

const KIND_NAMES := {
	Kind.HELLO: "HELLO",
	Kind.WELCOME: "WELCOME",
	Kind.CMD_BATCH: "CMD_BATCH",
	Kind.TICK_ACK: "TICK_ACK",
	Kind.DLT2_SYNC: "DLT2_SYNC",
	Kind.SNAPSHOT_CHUNK: "SNAPSHOT_CHUNK",
	Kind.DESYNC_REPORT: "DESYNC_REPORT",
	Kind.HEARTBEAT: "HEARTBEAT",
	Kind.LEAVE: "LEAVE",
}

# DLT2 delta binary constants (SIM_CONTRACT v0.4 §20.5)
const DLT2_MAGIC := 0x32544C44 # "DLT2" little-endian
const DLT2_HEADER_BYTES := 36
const DM_PATCH := 0
const DM_FULL := 1
const DLT2_TABLE_VERSIONS := {
	"PSLT": 1,
	"BUBL": 1,
	"JRNL": 2,
}


static func magic_bytes() -> PackedByteArray:
	return PackedByteArray(MAGIC_BYTES)


static func kind_name(kind: int) -> String:
	return String(KIND_NAMES.get(kind, "UNKNOWN(%d)" % kind))


static func is_valid_kind(kind: int) -> bool:
	return KIND_NAMES.has(kind)


static func is_reliable_kind(kind: int) -> bool:
	return kind != Kind.HEARTBEAT


# ---- Little-endian integer helpers ----

static func _append_u8(buf: PackedByteArray, v: int) -> void:
	buf.append(v & 0xFF)


static func _append_u16(buf: PackedByteArray, v: int) -> void:
	buf.append(v & 0xFF)
	buf.append((v >> 8) & 0xFF)


static func _append_u32(buf: PackedByteArray, v: int) -> void:
	buf.append(v & 0xFF)
	buf.append((v >> 8) & 0xFF)
	buf.append((v >> 16) & 0xFF)
	buf.append((v >> 24) & 0xFF)


static func _append_u64(buf: PackedByteArray, v: int) -> void:
	var lo: int = v & 0xFFFFFFFF
	var hi: int = RealmRng.ushr(v, 32) & 0xFFFFFFFF
	_append_u32(buf, lo)
	_append_u32(buf, hi)


static func _read_u16(d: PackedByteArray, pos: int) -> int:
	return int(d[pos]) | (int(d[pos + 1]) << 8)


static func _read_u32(d: PackedByteArray, pos: int) -> int:
	return int(d[pos]) | (int(d[pos + 1]) << 8) | (int(d[pos + 2]) << 16) | (int(d[pos + 3]) << 24)


static func _read_u64(d: PackedByteArray, pos: int) -> int:
	var lo: int = _read_u32(d, pos)
	var hi: int = _read_u32(d, pos + 4)
	return (hi << 32) | (lo & 0xFFFFFFFF)


# ---- Strict canonical command payload validator (ZERO floats) ----

## Returns "" if `v` contains strictly deterministic canonical types (null, bool, int, String,
## StringName, Array, Dictionary) with ZERO float/Vector/Object values; else returns error string.
static func check_no_floats(v: Variant, path: String = "root", depth: int = 0) -> String:
	if depth > 64:
		return "%s: nesting depth exceeded" % path
	match typeof(v):
		TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_STRING, TYPE_STRING_NAME:
			return ""
		TYPE_FLOAT:
			return "%s: float value forbidden in canonical command payload" % path
		TYPE_VECTOR2, TYPE_VECTOR3, TYPE_VECTOR4, TYPE_QUATERNION, TYPE_TRANSFORM3D, TYPE_COLOR:
			return "%s: floating-point vector/math type (%s) forbidden in canonical command payload" % [path, type_string(typeof(v))]
		TYPE_ARRAY:
			var arr: Array = v
			for i in arr.size():
				var err := check_no_floats(arr[i], "%s[%d]" % [path, i], depth + 1)
				if err != "":
					return err
			return ""
		TYPE_DICTIONARY:
			var d: Dictionary = v
			for k in d.keys():
				if not (k is String or k is StringName):
					return "%s: non-string key (%s) forbidden" % [path, type_string(typeof(k))]
				var ks := String(k)
				var err := check_no_floats(d[k], "%s.%s" % [path, ks], depth + 1)
				if err != "":
					return err
			return ""
		_:
			return "%s: unsupported type %s in canonical command payload" % [path, type_string(typeof(v))]


## Converts a GameCommand into a strictly float-free canonical Dictionary for wire transport.
static func pack_command_dict(cmd: GameCommand) -> Dictionary:
	var d := {
		"actor_id": int(cmd.actor_id),
		"slot": int(cmd.slot),
		"client_seq": int(cmd.client_seq),
		"op": String(cmd.op),
		"args": cmd.args.duplicate(true),
		"arrival": int(cmd.arrival),
		"flags": int(cmd.flags),
	}
	var ferr := check_no_floats(d, "cmd")
	if ferr != "":
		return {"ok": false, "code": "float_forbidden", "error": ferr, "value": {}}
	return {"ok": true, "code": "", "error": "", "value": d}


## Reconstructs a GameCommand from a validated wire command Dictionary.
static func unpack_command_dict(d: Variant) -> Dictionary:
	if not (d is Dictionary):
		return {"ok": false, "code": "bad_command", "error": "command entry must be a Dictionary", "command": null}
	var dm: Dictionary = d
	var ferr := check_no_floats(dm, "cmd")
	if ferr != "":
		return {"ok": false, "code": "float_forbidden", "error": ferr, "command": null}
	for req_k: String in ["actor_id", "slot", "client_seq", "op", "args"]:
		if not dm.has(req_k):
			return {"ok": false, "code": "bad_command", "error": "command missing '%s'" % req_k, "command": null}
	if not (dm["actor_id"] is int) or (dm["actor_id"] is bool):
		return {"ok": false, "code": "bad_command", "error": "actor_id must be int", "command": null}
	if not (dm["slot"] is int) or (dm["slot"] is bool):
		return {"ok": false, "code": "bad_command", "error": "slot must be int", "command": null}
	if not (dm["client_seq"] is int) or (dm["client_seq"] is bool):
		return {"ok": false, "code": "bad_command", "error": "client_seq must be int", "command": null}
	if not (dm["op"] is String or dm["op"] is StringName):
		return {"ok": false, "code": "bad_command", "error": "op must be String", "command": null}
	if not (dm["args"] is Dictionary):
		return {"ok": false, "code": "bad_command", "error": "args must be Dictionary", "command": null}
	var cmd := GameCommand.new()
	cmd.actor_id = int(dm["actor_id"])
	cmd.slot = int(dm["slot"])
	cmd.client_seq = int(dm["client_seq"])
	cmd.op = StringName(String(dm["op"]))
	cmd.args = (dm["args"] as Dictionary).duplicate(true)
	cmd.arrival = int(dm.get("arrival", 0))
	cmd.flags = int(dm.get("flags", GameCommand.FLAG_PLAYER if cmd.slot >= 0 else 0))
	return {"ok": true, "code": "", "error": "", "command": cmd}


# ---- RLMNET/1 Frame Packer & Unpacker ----

static func _compute_frame_crc(prefix36: PackedByteArray, meta_bytes: PackedByteArray, blob: PackedByteArray) -> int:
	var combined := PackedByteArray()
	combined.resize(prefix36.size() + meta_bytes.size() + blob.size())
	var off := 0
	for i in prefix36.size():
		combined[off + i] = prefix36[i]
	off += prefix36.size()
	for i in meta_bytes.size():
		combined[off + i] = meta_bytes[i]
	off += meta_bytes.size()
	for i in blob.size():
		combined[off + i] = blob[i]
	return SaveGame.crc32(combined)


## Packs a deterministic RLMNET/1 wire frame with IEEE CRC-32 and lossless $i64 JSON metadata.
## Returns {"ok": bool, "code": String, "error": String, "bytes": PackedByteArray, "crc32": int}.
static func pack_frame(
	kind: int,
	sender_slot: int,
	seq: int,
	ack_seq: int,
	sim_tick: int,
	meta: Dictionary = {},
	blob: PackedByteArray = PackedByteArray()
) -> Dictionary:
	if not is_valid_kind(kind):
		return {"ok": false, "code": "bad_kind", "error": "invalid packet kind %d" % kind, "bytes": PackedByteArray(), "crc32": 0}
	if sender_slot < 0 or sender_slot > UNASSIGNED_SLOT:
		return {"ok": false, "code": "bad_slot", "error": "sender_slot %d out of 0..255" % sender_slot, "bytes": PackedByteArray(), "crc32": 0}
	if seq < 0 or seq > 0xFFFFFFFF:
		return {"ok": false, "code": "bad_seq", "error": "seq %d out of u32 range" % seq, "bytes": PackedByteArray(), "crc32": 0}
	if ack_seq < 0 or ack_seq > 0xFFFFFFFF:
		return {"ok": false, "code": "bad_seq", "error": "ack_seq %d out of u32 range" % ack_seq, "bytes": PackedByteArray(), "crc32": 0}
	if kind == Kind.CMD_BATCH:
		var ferr := check_no_floats(meta, "cmd_batch")
		if ferr != "":
			return {"ok": false, "code": "float_forbidden", "error": ferr, "bytes": PackedByteArray(), "crc32": 0}

	var json_res := RealmRng.canonical_json_checked(meta, false)
	if not bool(json_res["ok"]):
		return {"ok": false, "code": "bad_json", "error": String(json_res["error"]), "bytes": PackedByteArray(), "crc32": 0}
	var meta_bytes: PackedByteArray = String(json_res["text"]).to_utf8_buffer()
	if meta_bytes.size() > MAX_META_BYTES:
		return {"ok": false, "code": "oversized", "error": "meta length %d exceeds max %d" % [meta_bytes.size(), MAX_META_BYTES], "bytes": PackedByteArray(), "crc32": 0}
	if blob.size() > MAX_BLOB_BYTES:
		return {"ok": false, "code": "oversized", "error": "blob length %d exceeds max %d" % [blob.size(), MAX_BLOB_BYTES], "bytes": PackedByteArray(), "crc32": 0}
	if HEADER_BYTES + meta_bytes.size() + blob.size() > MAX_FRAME_BYTES:
		return {"ok": false, "code": "oversized", "error": "total frame exceeds %d bytes" % MAX_FRAME_BYTES, "bytes": PackedByteArray(), "crc32": 0}

	var prefix := PackedByteArray()
	prefix.append_array(magic_bytes())
	_append_u16(prefix, PROTOCOL_VERSION)
	_append_u8(prefix, kind)
	_append_u8(prefix, sender_slot)
	_append_u32(prefix, seq)
	_append_u32(prefix, ack_seq)
	_append_u64(prefix, sim_tick)
	_append_u32(prefix, meta_bytes.size())
	_append_u32(prefix, blob.size())

	var crc := _compute_frame_crc(prefix, meta_bytes, blob)
	var out := PackedByteArray()
	out.append_array(prefix)
	_append_u32(out, crc)
	out.append_array(meta_bytes)
	out.append_array(blob)
	return {"ok": true, "code": "", "error": "", "bytes": out, "crc32": crc}


## Unpacks and strictly validates an incoming RLMNET/1 frame. Rejects ALL hostile/corrupt inputs.
static func unpack_frame(data: PackedByteArray) -> Dictionary:
	if data.size() > MAX_FRAME_BYTES:
		return _unpack_err("oversized", "frame size %d exceeds max %d" % [data.size(), MAX_FRAME_BYTES])
	if data.size() < HEADER_BYTES:
		return _unpack_err("truncated", "frame too short: %d bytes (need >= %d)" % [data.size(), HEADER_BYTES])
	if data.slice(0, 8) != magic_bytes():
		return _unpack_err("bad_magic", "invalid RLMNET/1 magic header")

	var ver := _read_u16(data, 8)
	if ver != PROTOCOL_VERSION:
		return _unpack_err("bad_version", "unsupported protocol version %d (expected %d)" % [ver, PROTOCOL_VERSION])
	var kind := int(data[10])
	if not is_valid_kind(kind):
		return _unpack_err("bad_kind", "unknown packet kind %d" % kind)
	var sender_slot := int(data[11])
	var seq := _read_u32(data, 12)
	var ack_seq := _read_u32(data, 16)
	var sim_tick := _read_u64(data, 20)
	var meta_len := _read_u32(data, 28)
	var blob_len := _read_u32(data, 32)
	var stored_crc := _read_u32(data, 36)

	if meta_len < 0 or meta_len > MAX_META_BYTES:
		return _unpack_err("oversized", "meta_len %d out of bounds (max %d)" % [meta_len, MAX_META_BYTES])
	if blob_len < 0 or blob_len > MAX_BLOB_BYTES:
		return _unpack_err("oversized", "blob_len %d out of bounds (max %d)" % [blob_len, MAX_BLOB_BYTES])
	if HEADER_BYTES + meta_len + blob_len != data.size():
		return _unpack_err("truncated", "frame length %d != expected %d (header %d + meta %d + blob %d)" % [
			data.size(), HEADER_BYTES + meta_len + blob_len, HEADER_BYTES, meta_len, blob_len
		])

	var prefix := data.slice(0, 36)
	var meta_bytes := data.slice(HEADER_BYTES, HEADER_BYTES + meta_len)
	var blob_bytes := data.slice(HEADER_BYTES + meta_len, data.size())
	var calc_crc := _compute_frame_crc(prefix, meta_bytes, blob_bytes)
	if calc_crc != stored_crc:
		return _unpack_err("bad_crc", "CRC32 mismatch: stored=0x%08x calc=0x%08x" % [stored_crc, calc_crc])

	if not SaveGame.is_valid_utf8(meta_bytes, true):
		return _unpack_err("bad_utf8", "metadata is not valid UTF-8")
	var parsed := RealmRng.parse_json_safe(meta_bytes.get_string_from_utf8())
	if not bool(parsed["ok"]):
		return _unpack_err("bad_json", String(parsed["error"]))
	if not (parsed["value"] is Dictionary):
		return _unpack_err("bad_json", "metadata root must be a JSON object")
	var meta_dict: Dictionary = parsed["value"]

	if kind == Kind.CMD_BATCH:
		var ferr := check_no_floats(meta_dict, "cmd_batch")
		if ferr != "":
			return _unpack_err("float_forbidden", ferr)

	return {
		"ok": true,
		"code": "",
		"error": "",
		"frame": {
			"version": ver,
			"kind": kind,
			"kind_name": kind_name(kind),
			"sender_slot": sender_slot,
			"seq": seq,
			"ack_seq": ack_seq,
			"sim_tick": sim_tick,
			"meta": meta_dict,
			"blob": blob_bytes,
			"crc32": stored_crc,
			"byte_size": data.size(),
		},
	}


static func _unpack_err(code: String, msg: String) -> Dictionary:
	return {"ok": false, "code": code, "error": msg, "frame": {}}


## Anti-spoof verification for frames received from a remote client authenticated to `expected_slot`.
## Checks header sender_slot AND inner payload slot/actor_id claims.
static func validate_sender_slot(frame: Dictionary, expected_slot: int, expected_actor_id: int = 0) -> Dictionary:
	var hdr_slot := int(frame.get("sender_slot", -1))
	if hdr_slot != expected_slot:
		return {
			"ok": false,
			"code": "slot_spoof",
			"error": "header sender_slot %d does not match authenticated slot %d" % [hdr_slot, expected_slot],
		}
	var meta: Dictionary = frame.get("meta", {})
	if meta.has("slot"):
		var ms: Variant = meta["slot"]
		if (ms is bool) or not (ms is int) or int(ms) != expected_slot:
			return {
				"ok": false,
				"code": "slot_spoof",
				"error": "meta.slot %s does not match authenticated slot %d" % [str(ms), expected_slot],
			}
	var kind := int(frame.get("kind", 0))
	if kind == Kind.CMD_BATCH and meta.has("commands") and meta["commands"] is Array:
		for cmd_v in (meta["commands"] as Array):
			if not (cmd_v is Dictionary):
				return {"ok": false, "code": "bad_command", "error": "CMD_BATCH entry is not a Dictionary"}
			var cd: Dictionary = cmd_v
			var cslot := int(cd.get("slot", -1))
			if cslot != expected_slot:
				return {
					"ok": false,
					"code": "slot_spoof",
					"error": "command claims slot %d from peer authenticated to slot %d" % [cslot, expected_slot],
				}
			if expected_actor_id != 0 and int(cd.get("actor_id", 0)) != expected_actor_id:
				return {
					"ok": false,
					"code": "actor_spoof",
					"error": "command claims actor_id %s != slot %d owner %s" % [
						RealmRng.to_hex64(int(cd.get("actor_id", 0))),
						expected_slot,
						RealmRng.to_hex64(expected_actor_id),
					],
				}
	return {"ok": true, "code": "", "error": ""}


## Deterministic 64-bit hash summary of a 64-char SHA-256 hex digest (for DLT2 u64 hash fields).
static func digest_to_u64(sha256_hex: String) -> int:
	if sha256_hex.length() >= 16:
		var parsed := RealmRng.from_hex64(sha256_hex.substr(0, 16), false)
		if bool(parsed["ok"]):
			return int(parsed["value"])
	return RealmRng.hash_string(sha256_hex)


## SHA-256 hex digest of a raw PackedByteArray (for chunked Format-3 .rlmsav verification).
static func sha256_bytes(data: PackedByteArray) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(data)
	return ctx.finish().hex_encode()


# ---- SIM_CONTRACT v0.4 §20.5 DLT2 Binary Delta Packer / Unpacker ----

## Packs a SIM_CONTRACT §20.5 DLT2 binary delta image across ordered tables (`PSLT`, `BUBL`, `JRNL`).
## `tables` entries: {"tag": FourCC String, "chunk_version": int, "rows": Array[{"key": int, "mode": DM_FULL|DM_PATCH, "bytes": PackedByteArray}]}
static func pack_dlt2_bytes(
	base_tick: int,
	target_tick: int,
	base_hash_u64: int,
	target_hash_u64: int,
	tables: Array
) -> Dictionary:
	var out := PackedByteArray()
	_append_u32(out, DLT2_MAGIC)
	_append_u64(out, base_tick)
	_append_u64(out, target_tick)
	_append_u64(out, base_hash_u64)
	_append_u64(out, target_hash_u64)

	var last_order := -1
	for t_v in tables:
		if not (t_v is Dictionary):
			return {"ok": false, "code": "dlt2_bad_table", "error": "table must be Dictionary", "bytes": PackedByteArray()}
		var t: Dictionary = t_v
		var tag := String(t.get("tag", ""))
		if tag.length() != 4:
			return {"ok": false, "code": "dlt2_bad_tag", "error": "invalid FourCC '%s'" % tag, "bytes": PackedByteArray()}
		var ord := SaveGame.chunk_order(tag)
		if ord <= last_order:
			return {"ok": false, "code": "dlt2_order", "error": "table '%s' out of canonical §15.2 order" % tag, "bytes": PackedByteArray()}
		last_order = ord
		var cver := int(t.get("chunk_version", DLT2_TABLE_VERSIONS.get(tag, 1)))
		var rows: Array = t.get("rows", [])

		var body := PackedByteArray()
		for r_v in rows:
			var r: Dictionary = r_v
			var key := int(r.get("key", 0))
			var mode := int(r.get("mode", DM_FULL))
			var rbytes: PackedByteArray = r.get("bytes", PackedByteArray())
			_append_u64(body, key)
			_append_u8(body, mode)
			_append_u32(body, rbytes.size())
			body.append_array(rbytes)

		_append_u32(out, SaveGame.fourcc(tag))
		_append_u16(out, cver)
		_append_u32(out, rows.size())
		_append_u32(out, body.size())
		out.append_array(body)

	return {"ok": true, "code": "", "error": "", "bytes": out}


## Unpacks and strictly validates a SIM_CONTRACT §20.5 DLT2 binary delta payload, refusing bad magic,
## canonical order violations, truncation, or chunk_version mismatches.
static func unpack_dlt2_bytes(
	data: PackedByteArray,
	expected_versions: Dictionary = DLT2_TABLE_VERSIONS
) -> Dictionary:
	if data.size() < DLT2_HEADER_BYTES:
		return {"ok": false, "code": "dlt2_truncated", "error": "DLT2 header truncated", "delta": {}}
	var magic := _read_u32(data, 0)
	if magic != DLT2_MAGIC:
		return {"ok": false, "code": "dlt2_magic", "error": "bad DLT2 magic 0x%08x" % magic, "delta": {}}
	var base_tick := _read_u64(data, 4)
	var target_tick := _read_u64(data, 12)
	var base_hash := _read_u64(data, 20)
	var target_hash := _read_u64(data, 28)

	var pos := DLT2_HEADER_BYTES
	var last_order := -1
	var tables_out: Array = []
	var tables_by_tag: Dictionary = {}

	while pos < data.size():
		if data.size() - pos < 14:
			return {"ok": false, "code": "dlt2_truncated", "error": "DLT2 table header truncated at %d" % pos, "delta": {}}
		var code := _read_u32(data, pos)
		var cver := _read_u16(data, pos + 4)
		var rcount := _read_u32(data, pos + 6)
		var blen := _read_u32(data, pos + 10)
		pos += 14
		var tag := SaveGame.tag_of(code)
		var ord := SaveGame.chunk_order(tag)
		if ord <= last_order:
			return {"ok": false, "code": "dlt2_order", "error": "DLT2 table '%s' out of canonical order" % tag, "delta": {}}
		last_order = ord
		if expected_versions.has(tag) and cver != int(expected_versions[tag]):
			return {
				"ok": false,
				"code": "dlt2_version_mismatch",
				"error": "DLT2 table '%s' version %d != reader version %d" % [tag, cver, int(expected_versions[tag])],
				"delta": {},
			}
		if blen < 0 or blen > data.size() - pos:
			return {"ok": false, "code": "dlt2_truncated", "error": "DLT2 table '%s' body truncated" % tag, "delta": {}}

		var body_end := pos + blen
		var rows: Array = []
		for _ri in rcount:
			if body_end - pos < 13:
				return {"ok": false, "code": "dlt2_truncated", "error": "DLT2 row header truncated in '%s'" % tag, "delta": {}}
			var rkey := _read_u64(data, pos)
			var mode := int(data[pos + 8])
			var rlen := _read_u32(data, pos + 9)
			pos += 13
			if mode != DM_PATCH and mode != DM_FULL:
				return {"ok": false, "code": "dlt2_bad_mode", "error": "unknown DLT2 row mode %d" % mode, "delta": {}}
			if rlen < 0 or rlen > body_end - pos:
				return {"ok": false, "code": "dlt2_truncated", "error": "DLT2 row payload truncated in '%s'" % tag, "delta": {}}
			var rbytes := data.slice(pos, pos + rlen)
			pos += rlen
			rows.append({"key": rkey, "mode": mode, "bytes": rbytes})

		if pos != body_end:
			return {"ok": false, "code": "dlt2_trailing", "error": "trailing bytes in DLT2 table '%s'" % tag, "delta": {}}

		var trec := {"tag": tag, "chunk_version": cver, "rows": rows}
		tables_out.append(trec)
		tables_by_tag[tag] = trec

	return {
		"ok": true,
		"code": "",
		"error": "",
		"delta": {
			"base_tick": base_tick,
			"target_tick": target_tick,
			"base_hash": base_hash,
			"target_hash": target_hash,
			"tables": tables_out,
			"tables_by_tag": tables_by_tag,
		},
	}
