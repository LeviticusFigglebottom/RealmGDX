class_name SaveGame
extends RefCounted
## Unified RLMSAVE single-file save envelope (docs/SAVES.md, SIM_CONTRACT §15).
## Bit-compatible with tools/save_audit/envelope.py (Python oracle) and Chronicle's format-2 snapshots.
##
## Features:
##   - Format-3 TLV envelope reader & writer (magic RLMSAVE\0, header TLV + CRC32, chunk CRC32, END_ trailer)
##   - Format-2 Chronicle bridge (appends OPTIONAL game-layer chunks + END_ after JRNL; lossless upgrade to v3)
##   - Lossless 64-bit integer JSON payloads via RealmRng (`{"$i64": "<16 lowercase hex>"}`); ZERO var_to_bytes
##   - Atomic writes (*.tmp -> validate -> rename) + keep-last-good (.bak / ironman.prev.rlmsav) recovery
##   - 3 rotating autosave slots (auto.0..auto.2), quicksave, manual slots, and ironman mode flag

const MAGIC_BYTES := [0x52, 0x4C, 0x4D, 0x53, 0x41, 0x56, 0x45, 0x00] # "RLMSAVE\0"
static var MAGIC: PackedByteArray = PackedByteArray(MAGIC_BYTES)
const FORMAT_VERSION := 3
const LEGACY_FORMAT_V2 := 2
const CONTRACT_MAJOR := 0
const CONTRACT_MINOR := 4

# Chunk flags (docs/SAVES.md §2, SIM_CONTRACT §15.1)
const F_CONTRACT := 1       # hashed contract chunk; refuse load when unknown
const F_REQUIRED := 1       # alias for F_CONTRACT
const F_OPTIONAL := 2       # skip when unknown
const F_LZ4 := 4            # LZ4-compressed payload (CRC covers stored bytes)
const F_JSON := 8           # envelope JSON payload (non-contract chunks / sections only)
const F_SECTIONED := 16     # payload is a section table (slot / mixed / subsystem FourCC)
const KNOWN_FLAGS := F_CONTRACT | F_OPTIONAL | F_LZ4 | F_JSON | F_SECTIONED

const SHARED_SECTION := 255
const PSLT_ROW_BYTES := 32
const SAVE_EXT := ".rlmsav"
const TMP_SUFFIX := ".tmp"
const BAK_SUFFIX := ".bak"

const SAVE_KIND_MANUAL := 0
const SAVE_KIND_AUTO := 1
const SAVE_KIND_QUICK := 2
const SAVE_KIND_IRONMAN := 3
const SAVE_KIND_EXIT := 4

const SAVE_KINDS := {
	0: "manual",
	1: "auto",
	2: "quick",
	3: "ironman",
	4: "exit",
}

const GAME_LAYER_TAGS := [
	"KEYF", "VOXD", "BUBL", "LDGR", "PLYR", "QDIR", "DUNG", "GATH",
	"LAIR", "NOTB", "CRIM", "PROG", "TRVL", "ECON", "WARB", "RSCH",
]

# Canonical §15.2 chunk registry (exact order and metadata from tools/save_audit/envelope.py).
const REGISTRY_LIST := [
	{"tag": "KNOB", "contract": true,  "scope": "world", "version": 2, "sections": [], "required": true},
	{"tag": "MAP_", "contract": true,  "scope": "world", "version": 1, "sections": [], "required": false},
	{"tag": "PERS", "contract": true,  "scope": "world", "version": 2, "sections": [], "required": false},
	{"tag": "HOUS", "contract": true,  "scope": "world", "version": 1, "sections": [], "required": false},
	{"tag": "SETL", "contract": true,  "scope": "world", "version": 1, "sections": [], "required": false},
	{"tag": "BLDG", "contract": true,  "scope": "world", "version": 1, "sections": [], "required": false},
	{"tag": "PROV", "contract": true,  "scope": "world", "version": 1, "sections": [], "required": false},
	{"tag": "FCTN", "contract": true,  "scope": "world", "version": 2, "sections": [], "required": false},
	{"tag": "PRTY", "contract": true,  "scope": "world", "version": 2, "sections": [], "required": false},
	{"tag": "SITE", "contract": true,  "scope": "world", "version": 1, "sections": [], "required": false},
	{"tag": "ITEM", "contract": true,  "scope": "world", "version": 1, "sections": [], "required": false},
	{"tag": "EVNT", "contract": true,  "scope": "world", "version": 2, "sections": [], "required": false},
	{"tag": "INFO", "contract": true,  "scope": "world", "version": 1, "sections": [], "required": false},
	{"tag": "RELN", "contract": true,  "scope": "world", "version": 1, "sections": [], "required": false},
	{"tag": "SKIL", "contract": true,  "scope": "world", "version": 1, "sections": [], "required": false},
	{"tag": "SITU", "contract": true,  "scope": "world", "version": 3, "sections": [], "required": false},
	{"tag": "QUST", "contract": true,  "scope": "world", "version": 1, "sections": [], "required": false},
	{"tag": "POLI", "contract": true,  "scope": "world", "version": 1, "sections": [], "required": false},
	{"tag": "ROUT", "contract": true,  "scope": "world", "version": 1, "sections": [], "required": false},
	{"tag": "ANML", "contract": true,  "scope": "world", "version": 1, "sections": [], "required": false},
	{"tag": "PSLT", "contract": true,  "scope": "world", "version": 1, "sections": [], "required": true},
	{"tag": "DIRV", "contract": true,  "scope": "world", "version": 1, "sections": [], "required": false},   # a ruler's decrees; absent while there are none
	{"tag": "NEWS", "contract": true,  "scope": "world", "version": 1, "sections": [], "required": false},   # a deed of a player whose word is still on the road; absent while there is none
	{"tag": "TDAY", "contract": true,  "scope": "world", "version": 1, "sections": [], "required": false},   # cloud PR: a player's town whose year is reckoned day by day; absent while no player lives in one
	{"tag": "HEIR", "contract": true,  "scope": "world", "version": 1, "sections": [], "required": false},   # players whose child has taken up the road; absent while there is none
	{"tag": "RWTH", "contract": true,  "scope": "world", "version": 1, "sections": [], "required": false},   # cloud WE: the weather on the roads as the Chronicle was told it; absent until it is
	{"tag": "PLCE", "contract": true,  "scope": "world", "version": 1, "sections": [], "required": false},   # the places players founded (lane DG); absent while there are none
	{"tag": "STND", "contract": true,  "scope": "world", "version": 1, "sections": [], "required": false},
	{"tag": "SCHD", "contract": true,  "scope": "world", "version": 1, "sections": [], "required": false},
	{"tag": "JRNL", "contract": false, "scope": "world", "version": 2, "sections": [], "required": false},
	{"tag": "KEYF", "contract": false, "scope": "world", "version": 1, "sections": [], "required": false},
	{"tag": "VOXD", "contract": false, "scope": "world", "version": 1, "sections": [], "required": false},
	{"tag": "BUBL", "contract": false, "scope": "world", "version": 1, "sections": ["ACTR", "BLAM", "MATR", "MNST", "STLH", "PSTR"], "required": false},
	{"tag": "LDGR", "contract": false, "scope": "slot",  "version": 1, "sections": [], "required": false},
	{"tag": "PLYR", "contract": false, "scope": "slot",  "version": 1, "sections": [], "required": false},
	{"tag": "QDIR", "contract": false, "scope": "mixed", "version": 1, "sections": [], "required": false},
	{"tag": "DUNG", "contract": false, "scope": "mixed", "version": 1, "sections": [], "required": false},
	{"tag": "GATH", "contract": false, "scope": "mixed", "version": 1, "sections": [], "required": false},
	{"tag": "LAIR", "contract": false, "scope": "mixed", "version": 1, "sections": [], "required": false},
	{"tag": "NOTB", "contract": false, "scope": "mixed", "version": 1, "sections": [], "required": false},
	{"tag": "CRIM", "contract": false, "scope": "mixed", "version": 1, "sections": [], "required": false},
	{"tag": "PROG", "contract": false, "scope": "mixed", "version": 1, "sections": [], "required": false},
	{"tag": "TRVL", "contract": false, "scope": "mixed", "version": 1, "sections": [], "required": false},
	{"tag": "ECON", "contract": false, "scope": "mixed", "version": 1, "sections": [], "required": false},
	{"tag": "WARB", "contract": false, "scope": "world", "version": 1, "sections": [], "required": false},
	{"tag": "RSCH", "contract": false, "scope": "world", "version": 1, "sections": [], "required": false},
	{"tag": "END_", "contract": false, "scope": "world", "version": 1, "sections": [], "required": true},
]

# Header TLVs (exact tag IDs and types from docs/SAVES.md §2 & tools/save_audit/envelope.py).
const HEADER_FIELDS := [
	{"tag": 0x0001, "name": "world_seed",        "kind": "u64", "required": true},
	{"tag": 0x0002, "name": "tick",              "kind": "i64", "required": true},
	{"tag": 0x0003, "name": "theme_id",          "kind": "str", "required": true},
	{"tag": 0x0004, "name": "registry_hash",     "kind": "u64", "required": true},
	{"tag": 0x0005, "name": "game_build",        "kind": "str", "required": true},
	{"tag": 0x0006, "name": "schema_version",    "kind": "u32", "required": true},
	{"tag": 0x0007, "name": "knob_table",        "kind": "str", "required": true},
	{"tag": 0x0008, "name": "journal_cursor",    "kind": "u64", "required": true},
	{"tag": 0x0009, "name": "player_slot_count", "kind": "u8",  "required": true},
	{"tag": 0x0100, "name": "state_hash",        "kind": "u64", "required": false},
	{"tag": 0x0101, "name": "save_serial",       "kind": "u64", "required": false},
	{"tag": 0x0102, "name": "save_kind",         "kind": "u8",  "required": false},
	{"tag": 0x0103, "name": "ironman",           "kind": "u8",  "required": false},
	{"tag": 0x0104, "name": "wallclock_unix",    "kind": "u64", "required": false},
	{"tag": 0x0105, "name": "label",             "kind": "str", "required": false},
	{"tag": 0x0106, "name": "world_id",          "kind": "str", "required": false},
]

const NATIVE_MIGRATION := "native"
const DEFAULT_MIGRATIONS := {
	"migrate_PRTY_v1_to_v2": NATIVE_MIGRATION,
	"migrate_SITU_v2_to_v3": NATIVE_MIGRATION,
}

static var _crc_table: PackedInt64Array = PackedInt64Array()
static var _registry_by_tag: Dictionary = {}
static var _order_by_tag: Dictionary = {}
static var _hdr_by_tag: Dictionary = {}
static var _hdr_by_name: Dictionary = {}


static var _tables_lock := Mutex.new()    # an autosave is written on a worker


static func _ensure_tables() -> void:
	_tables_lock.lock()
	_tables_locked()
	_tables_lock.unlock()


static func _tables_locked() -> void:
	if _crc_table.is_empty():
		_crc_table.resize(256)
		for i in 256:
			var c: int = i
			for _k in 8:
				if (c & 1) != 0:
					c = (c >> 1) ^ 0xEDB88320
				else:
					c = c >> 1
			_crc_table[i] = c & 0xFFFFFFFF
	if _registry_by_tag.is_empty():
		for i in REGISTRY_LIST.size():
			var spec: Dictionary = REGISTRY_LIST[i]
			var t := String(spec["tag"])
			_registry_by_tag[t] = spec
			_order_by_tag[t] = i
	if _hdr_by_tag.is_empty():
		for f: Dictionary in HEADER_FIELDS:
			_hdr_by_tag[int(f["tag"])] = f
			_hdr_by_name[String(f["name"])] = f


static func spec_of(tag: String) -> Dictionary:
	_ensure_tables()
	return _registry_by_tag.get(tag, {})


static func chunk_order(tag: String) -> int:
	_ensure_tables()
	return int(_order_by_tag.get(tag, 999999))


static func _spec_json_ok(spec: Dictionary) -> bool:
	var t := String(spec["tag"])
	return not bool(spec["contract"]) and t != "JRNL" and t != "END_"


static func _spec_sectioned(spec: Dictionary) -> bool:
	var sc := String(spec["scope"])
	var secs: Array = spec["sections"]
	return sc == "slot" or sc == "mixed" or not secs.is_empty()


const CRC_NATIVE_FROM := 4096

## IEEE 802.3 CRC-32 (reflected 0xEDB88320), bit-identical to zlib.crc32 and chronicle/src/save.cpp.
static func crc32(data: PackedByteArray) -> int:
	if data.size() > CRC_NATIVE_FROM:             # P1 perf: a gzip trailer holds this same CRC, three times as fast
		var z := data.compress(FileAccess.COMPRESSION_GZIP)
		if z.size() > 18 and z.decode_u32(z.size() - 4) == (data.size() & 0xFFFFFFFF):
			return z.decode_u32(z.size() - 8)
	_ensure_tables()
	var c: int = 0xFFFFFFFF
	for b: int in data:
		c = (_crc_table[(c ^ b) & 0xFF] ^ ((c >> 8) & 0x00FFFFFF)) & 0xFFFFFFFF
	return (c ^ 0xFFFFFFFF) & 0xFFFFFFFF


static func _is_valid_fourcc(tag: String) -> bool:
	if tag.length() != 4:
		return false
	for i in 4:
		var c := tag.unicode_at(i)
		if c < 1 or c > 0x7F:
			return false
	return true


static func fourcc(tag: String) -> int:
	if not _is_valid_fourcc(tag):
		push_error("SaveGame.fourcc: tag must be 4 non-NUL ASCII bytes, got '%s'" % tag)
		return 0
	var b := tag.to_ascii_buffer()
	return int(b[0]) | (int(b[1]) << 8) | (int(b[2]) << 16) | (int(b[3]) << 24)


static func tag_of(code: int) -> String:
	var out := ""
	for shift: int in [0, 8, 16, 24]:
		var b: int = (code >> shift) & 0xFF
		if b == 0:
			out += "\\x00"
		else:
			out += char(b)
	return out


## Strict RFC-3629 UTF-8 byte validator (avoids Godot get_string_from_utf8 C++ stderr noise on corrupt saves).
static func is_valid_utf8(data: PackedByteArray, reject_nul: bool = true) -> bool:
	var n := data.size()
	var i := 0
	while i < n:
		var b0 := int(data[i])
		if b0 <= 0x7F:
			if reject_nul and b0 == 0:
				return false
			i += 1
		elif b0 >= 0xC2 and b0 <= 0xDF:
			if i + 1 >= n:
				return false
			var b1 := int(data[i + 1])
			if b1 < 0x80 or b1 > 0xBF:
				return false
			i += 2
		elif b0 >= 0xE0 and b0 <= 0xEF:
			if i + 2 >= n:
				return false
			var b1 := int(data[i + 1])
			var b2 := int(data[i + 2])
			if b2 < 0x80 or b2 > 0xBF:
				return false
			if b0 == 0xE0:
				if b1 < 0xA0 or b1 > 0xBF:
					return false
			elif b0 == 0xED:
				if b1 < 0x80 or b1 > 0x9F:
					return false
			else:
				if b1 < 0x80 or b1 > 0xBF:
					return false
			i += 3
		elif b0 >= 0xF0 and b0 <= 0xF4:
			if i + 3 >= n:
				return false
			var b1 := int(data[i + 1])
			var b2 := int(data[i + 2])
			var b3 := int(data[i + 3])
			if b2 < 0x80 or b2 > 0xBF or b3 < 0x80 or b3 > 0xBF:
				return false
			if b0 == 0xF0:
				if b1 < 0x90 or b1 > 0xBF:
					return false
			elif b0 == 0xF4:
				if b1 < 0x80 or b1 > 0x8F:
					return false
			else:
				if b1 < 0x80 or b1 > 0xBF:
					return false
			i += 4
		else:
			return false
	return true


# ---- Little-endian binary buffer helpers ----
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


# ---- Envelope JSON payloads (docs/SAVES.md §2.3) ----
static func encode_json_payload(obj: Variant) -> Dictionary:
	if not (obj is Dictionary):
		return {"ok": false, "bytes": PackedByteArray(), "error": "payload root must be a Dictionary"}
	var res := RealmRng.canonical_json_checked(obj, false)
	if not bool(res["ok"]):
		return {"ok": false, "bytes": PackedByteArray(), "error": String(res["error"])}
	return {"ok": true, "bytes": String(res["text"]).to_utf8_buffer(), "error": ""}


static func decode_json_payload(data: PackedByteArray) -> Dictionary:
	# Validate strict UTF-8 before invoking get_string_from_utf8() (zero engine error noise)
	if not is_valid_utf8(data, true):
		return {"ok": false, "value": null, "error": "payload is not valid UTF-8"}
	var text := data.get_string_from_utf8()
	var res := RealmRng.parse_json_safe(text)
	if not bool(res["ok"]):
		return {"ok": false, "value": null, "error": String(res["error"])}
	if not (res["value"] is Dictionary):
		return {"ok": false, "value": null, "error": "payload root must be a JSON object"}
	return {"ok": true, "value": res["value"], "error": ""}


# ---- Sections (per-slot, mixed + SHARED_SECTION 255, or BUBL FourCC) ----
static func make_section(key: int, payload: PackedByteArray, version: int = 1, flags: int = 0) -> Dictionary:
	return {"key": key & 0xFFFFFFFF, "version": version, "flags": flags, "payload": payload}


static func slot_section(slot: int, obj: Dictionary, version: int = 1) -> Dictionary:
	var enc := encode_json_payload(obj)
	if not bool(enc["ok"]):
		push_error("SaveGame.slot_section(%d): %s" % [slot, enc["error"]])
		return {"key": slot & 0xFFFFFFFF, "version": version, "flags": F_JSON, "payload": PackedByteArray(), "error": enc["error"]}
	return {"key": slot & 0xFFFFFFFF, "version": version, "flags": F_JSON, "payload": enc["bytes"]}


static func tag_section(tag: String, obj: Dictionary, version: int = 1) -> Dictionary:
	var enc := encode_json_payload(obj)
	if not bool(enc["ok"]):
		push_error("SaveGame.tag_section(%s): %s" % [tag, enc["error"]])
		return {"key": fourcc(tag) & 0xFFFFFFFF, "version": version, "flags": F_JSON, "payload": PackedByteArray(), "error": enc["error"]}
	return {"key": fourcc(tag) & 0xFFFFFFFF, "version": version, "flags": F_JSON, "payload": enc["bytes"]}


static func pack_sections(sections: Array) -> PackedByteArray:
	var sorted_secs: Array = sections.duplicate()
	sorted_secs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return (int(a["key"]) & 0xFFFFFFFF) < (int(b["key"]) & 0xFFFFFFFF)
	)
	var out := PackedByteArray()
	_append_u32(out, sorted_secs.size())
	for s: Dictionary in sorted_secs:
		var p: PackedByteArray = s["payload"]
		_append_u32(out, int(s["key"]) & 0xFFFFFFFF)
		_append_u16(out, int(s.get("version", 1)))
		_append_u16(out, int(s.get("flags", 0)))
		_append_u32(out, p.size())
		out.append_array(p)
	return out


static func unpack_sections(data: PackedByteArray) -> Dictionary:
	if data.size() < 4:
		return {"ok": false, "code": "sections", "error": "section table shorter than its count", "sections": []}
	var n := _read_u32(data, 0)
	if n > (data.size() - 4) / 12:
		return {"ok": false, "code": "sections", "error": "section count %d exceeds payload size" % n, "sections": []}
	var pos := 4
	var out: Array = []
	var last_key := -1
	for i in n:
		if data.size() - pos < 12:
			return {"ok": false, "code": "sections", "error": "section %d header truncated" % i, "sections": []}
		var key := _read_u32(data, pos)
		var ver := _read_u16(data, pos + 4)
		var fl := _read_u16(data, pos + 6)
		var ln := _read_u32(data, pos + 8)
		pos += 12
		if ln < 0 or ln > data.size() - pos:
			return {"ok": false, "code": "sections", "error": "section %d body truncated" % i, "sections": []}
		if key <= last_key:
			return {"ok": false, "code": "sections", "error": "section keys must be strictly ascending (key %d after %d)" % [key, last_key], "sections": []}
		last_key = key
		var payload := data.slice(pos, pos + ln)
		pos += ln
		out.append({"key": key, "version": ver, "flags": fl, "payload": payload})
	if pos != data.size():
		return {"ok": false, "code": "sections", "error": "%d trailing byte(s) after section table" % (data.size() - pos), "sections": []}
	return {"ok": true, "code": "", "error": "", "sections": out}


# ---- Chunk constructors ----
static func default_flags(tag: String) -> int:
	var spec := spec_of(tag)
	if spec.is_empty():
		return F_OPTIONAL
	var fl := F_CONTRACT if bool(spec["contract"]) else F_OPTIONAL
	if _spec_sectioned(spec):
		fl |= F_SECTIONED
	return fl


static func make_chunk(tag: String, payload: PackedByteArray = PackedByteArray(), version: int = -1, flags: int = -1) -> Dictionary:
	var spec := spec_of(tag)
	var ver := version if version >= 0 else (int(spec["version"]) if not spec.is_empty() else 1)
	var fl := flags if flags >= 0 else default_flags(tag)
	return {"tag": tag, "version": ver, "flags": fl, "payload": payload}


static func make_json_chunk(tag: String, obj: Dictionary, version: int = -1, flags: int = -1) -> Dictionary:
	var enc := encode_json_payload(obj)
	var fl := (flags if flags >= 0 else default_flags(tag)) | F_JSON
	var ch := make_chunk(tag, enc["bytes"], version, fl)
	if not bool(enc["ok"]):
		ch["error"] = enc["error"]
	return ch


static func make_sectioned_chunk(tag: String, sections: Array, version: int = -1, flags: int = -1) -> Dictionary:
	var fl := (flags if flags >= 0 else default_flags(tag)) | F_SECTIONED
	for s: Dictionary in sections:
		if s.has("error") and String(s["error"]) != "":
			var bad := make_chunk(tag, PackedByteArray(), version, fl)
			bad["error"] = s["error"]
			return bad
	return make_chunk(tag, pack_sections(sections), version, fl)


static func pslt_payload(slots: Array) -> PackedByteArray:
	var sorted_slots: Array[int] = []
	for s in slots:
		sorted_slots.append(int(s))
	sorted_slots.sort()
	var out := PackedByteArray()
	_append_u32(out, sorted_slots.size())
	for s: int in sorted_slots:
		_append_u8(out, s)
		_append_u64(out, (1 << 56) | (s + 1)) # person id
		_append_u64(out, 0)                    # joined tick
		_append_u64(out, 0)                    # focus_province
		_append_u32(out, 0)                    # last_client_seq
		_append_u8(out, 2 | (1 if s == 0 else 0)) # flags (active | host for slot 0)
		_append_u16(out, 0)                    # compression
	return out


# ---- Format-3 TLV header & envelope builder ----
static func build_header_v3(header: Dictionary) -> Dictionary:
	_ensure_tables()
	var missing: Array[String] = []
	for f: Dictionary in HEADER_FIELDS:
		if bool(f["required"]) and not header.has(f["name"]):
			missing.append(String(f["name"]))
	if not missing.is_empty():
		return {"ok": false, "code": "header_tlv", "error": "missing required header field(s): %s" % ", ".join(missing), "bytes": PackedByteArray()}
	for k in header.keys():
		if not _hdr_by_name.has(String(k)):
			return {"ok": false, "code": "header_tlv", "error": "unknown header field: %s" % str(k), "bytes": PackedByteArray()}

	var tlvs := PackedByteArray()
	for f: Dictionary in HEADER_FIELDS:
		var fname := String(f["name"])
		if not header.has(fname):
			continue
		var val: Variant = header[fname]
		var kind := String(f["kind"])
		var body := PackedByteArray()
		if kind == "str":
			if not (val is String or val is StringName):
				return {"ok": false, "code": "header_tlv", "error": "%s must be a string" % fname, "bytes": PackedByteArray()}
			body = String(val).to_utf8_buffer()
		else:
			if not (val is int) or val is bool:
				return {"ok": false, "code": "header_tlv", "error": "%s must be an int" % fname, "bytes": PackedByteArray()}
			var iv := int(val)
			match kind:
				"u8":
					if iv < 0 or iv > 0xFF:
						return {"ok": false, "code": "header_tlv", "error": "%s out of u8 range" % fname, "bytes": PackedByteArray()}
					_append_u8(body, iv)
				"u32":
					if iv < 0 or iv > 0xFFFFFFFF:
						return {"ok": false, "code": "header_tlv", "error": "%s out of u32 range" % fname, "bytes": PackedByteArray()}
					_append_u32(body, iv)
				"u64", "i64":
					_append_u64(body, iv)
		_append_u16(tlvs, int(f["tag"]))
		_append_u32(tlvs, body.size())
		tlvs.append_array(body)

	var out := PackedByteArray()
	_append_u32(out, tlvs.size())
	out.append_array(tlvs)
	_append_u32(out, crc32(tlvs))
	return {"ok": true, "code": "", "error": "", "bytes": out}


static func _append_chunk_raw(out: PackedByteArray, tag: String, version: int, flags: int, payload: PackedByteArray) -> void:
	_append_u32(out, fourcc(tag))
	_append_u16(out, version)
	_append_u16(out, flags)
	_append_u64(out, payload.size())
	_append_u32(out, crc32(payload))
	out.append_array(payload)


static func build_envelope(
	header: Dictionary,
	chunks: Array,
	format_version: int = FORMAT_VERSION,
	contract_major: int = CONTRACT_MAJOR,
	contract_minor: int = CONTRACT_MINOR,
	terminate: bool = true
) -> Dictionary:
	var hdr_res := build_header_v3(header)
	if not bool(hdr_res["ok"]):
		return hdr_res
	var out := PackedByteArray()
	out.append_array(MAGIC)
	_append_u32(out, format_version)
	_append_u16(out, contract_major)
	_append_u16(out, contract_minor)
	out.append_array(hdr_res["bytes"])

	var n := 0
	for c_v in chunks:
		if not (c_v is Dictionary):
			return {"ok": false, "code": "chunk", "error": "chunk entry must be a Dictionary", "bytes": PackedByteArray()}
		var c: Dictionary = c_v
		if c.has("error") and String(c["error"]) != "":
			return {"ok": false, "code": "json", "error": String(c["error"]), "bytes": PackedByteArray()}
		var tag := String(c.get("tag", ""))
		if not _is_valid_fourcc(tag):
			return {"ok": false, "code": "tag", "error": "invalid chunk FourCC '%s'" % tag, "bytes": PackedByteArray()}
		if tag == "END_":
			continue
		var payload: PackedByteArray = c["payload"]
		_append_chunk_raw(out, tag, int(c["version"]), int(c["flags"]), payload)
		n += 1

	if terminate:
		var end_off := out.size()
		var body := PackedByteArray()
		_append_u32(body, n)
		_append_u64(body, end_off)
		_append_chunk_raw(out, "END_", 1, F_OPTIONAL, body)

	return {"ok": true, "code": "", "error": "", "bytes": out}


static func build_legacy_v2(header: Dictionary, chunks: Array, contract_minor: int = CONTRACT_MINOR) -> Dictionary:
	var out := PackedByteArray()
	out.append_array(MAGIC)
	_append_u32(out, LEGACY_FORMAT_V2)
	_append_u16(out, CONTRACT_MAJOR)
	_append_u16(out, contract_minor)
	_append_u64(out, int(header.get("world_seed", 0)))
	_append_u64(out, int(header.get("tick", 0)))
	for s_key: String in ["theme_id", "game_build", "knob_table"]:
		var sb := String(header.get(s_key, "")).to_utf8_buffer()
		_append_u32(out, sb.size())
		out.append_array(sb)
	_append_u64(out, int(header.get("journal_cursor", 0)))
	_append_u64(out, int(header.get("state_hash", 0)))
	for c_v in chunks:
		var c: Dictionary = c_v
		var payload: PackedByteArray = c["payload"]
		_append_chunk_raw(out, String(c["tag"]), int(c["version"]), int(c["flags"]), payload)
	return {"ok": true, "code": "", "error": "", "bytes": out}


# ---- Envelope reader & validator (format 3 and legacy format 2) ----
static func _err(code: String, message: String) -> Dictionary:
	return {"ok": false, "code": code, "error": message, "envelope": {}}


static func _parse_header_v3(data: PackedByteArray, pos_ref: Array, env: Dictionary) -> Dictionary:
	_ensure_tables()
	var pos := int(pos_ref[0])
	if data.size() - pos < 4:
		return _err("truncated", "header length truncated")
	var hlen := _read_u32(data, pos)
	pos += 4
	if hlen < 0 or data.size() - pos < 4 or hlen > data.size() - pos - 4:
		return _err("truncated", "header TLVs or CRC truncated")
	var tlvs := data.slice(pos, pos + hlen)
	pos += hlen
	var hcrc := _read_u32(data, pos)
	pos += 4
	if crc32(tlvs) != hcrc:
		return _err("header_crc", "header CRC mismatch")

	var tpos := 0
	var seen: Dictionary = {}
	var hdr: Dictionary = env["header"]
	var unknown_tags: Array = env["unknown_header_tags"]
	while tpos < tlvs.size():
		if tlvs.size() - tpos < 6:
			return _err("truncated", "header TLV entry truncated")
		var tag := _read_u16(tlvs, tpos)
		var ln := _read_u32(tlvs, tpos + 2)
		tpos += 6
		if ln < 0 or ln > tlvs.size() - tpos:
			return _err("truncated", "header TLV 0x%04x body truncated" % tag)
		var body := tlvs.slice(tpos, tpos + ln)
		tpos += ln
		if seen.has(tag):
			return _err("header_tlv", "duplicate header TLV 0x%04x" % tag)
		seen[tag] = true
		if not _hdr_by_tag.has(tag):
			unknown_tags.append(tag)
			continue
		var f: Dictionary = _hdr_by_tag[tag]
		var fname := String(f["name"])
		var kind := String(f["kind"])
		if kind == "str":
			if not is_valid_utf8(body, true):
				return _err("header_tlv", "%s is not valid UTF-8" % fname)
			hdr[fname] = body.get_string_from_utf8()
		else:
			var want_len := 1 if kind == "u8" else (4 if kind == "u32" else 8)
			if ln != want_len:
				return _err("header_tlv", "%s: %d byte(s), expected %d" % [fname, ln, want_len])
			match kind:
				"u8": hdr[fname] = int(body[0])
				"u32": hdr[fname] = _read_u32(body, 0)
				"u64", "i64": hdr[fname] = _read_u64(body, 0)

	var missing: Array[String] = []
	for f: Dictionary in HEADER_FIELDS:
		if bool(f["required"]) and not hdr.has(f["name"]):
			missing.append(String(f["name"]))
	if not missing.is_empty():
		return _err("header_tlv", "missing required header field(s): %s" % ", ".join(missing))

	pos_ref[0] = pos
	return {"ok": true}


static func _parse_header_v2(data: PackedByteArray, pos_ref: Array, env: Dictionary) -> Dictionary:
	var pos := int(pos_ref[0])
	if data.size() - pos < 16:
		return _err("truncated", "legacy header seed/tick truncated")
	var hdr: Dictionary = env["header"]
	hdr["world_seed"] = _read_u64(data, pos)
	hdr["tick"] = _read_u64(data, pos + 8)
	pos += 16
	for fname: String in ["theme_id", "game_build", "knob_table"]:
		if data.size() - pos < 4:
			return _err("truncated", "legacy header string length truncated (%s)" % fname)
		var slen := _read_u32(data, pos)
		pos += 4
		if slen < 0 or slen > data.size() - pos:
			return _err("truncated", "legacy header string body truncated (%s)" % fname)
		hdr[fname] = data.slice(pos, pos + slen).get_string_from_utf8()
		pos += slen
	if data.size() - pos < 16:
		return _err("truncated", "legacy header cursor/hash truncated")
	hdr["journal_cursor"] = _read_u64(data, pos)
	hdr["state_hash"] = _read_u64(data, pos + 8)
	pos += 16
	pos_ref[0] = pos
	return {"ok": true}


static func _check_sections(chunk: Dictionary, spec: Dictionary, env: Dictionary, keep: bool = true) -> Dictionary:
	var unp := unpack_sections(chunk["payload"])
	if not bool(unp["ok"]):
		return _err(String(unp["code"]), String(unp["error"]))
	var secs: Array = unp["sections"]
	chunk["sections"] = secs
	var hdr: Dictionary = env["header"]
	var has_slots := hdr.has("player_slot_count")
	var slot_count := int(hdr.get("player_slot_count", 0))
	var tag := String(chunk["tag"])
	var spec_secs: Array = spec["sections"]
	var scope := String(spec["scope"])
	var warnings: Array = env["warnings"]

	var decoded_sections: Dictionary = {}
	for s: Dictionary in secs:
		var key := int(s["key"])
		var fl := int(s["flags"])
		var label := tag_of(key) if key > 0xFFFF else str(key)
		if (fl & ~F_JSON) != 0:
			return _err("sections", "%s section %s: unknown section flags 0x%x" % [tag, label, fl])
		if not spec_secs.is_empty():
			var stag := tag_of(key)
			if not (stag in spec_secs):
				warnings.append("%s: unknown section '%s' skipped" % [tag, stag])
				continue
		elif key == SHARED_SECTION:
			if scope != "mixed":
				return _err("slot_range", "%s: shared section 255 only exists in mixed chunks" % tag)
		elif has_slots and key >= slot_count:
			return _err("slot_range", "%s: section for slot %d but player_slot_count = %d" % [tag, key, slot_count])
		elif key >= SHARED_SECTION:
			return _err("slot_range", "%s: section key %d is not a player slot" % [tag, key])
		if (fl & F_JSON) != 0 and keep:
			var dec := decode_json_payload(s["payload"])
			if not bool(dec["ok"]):
				return _err("json", "%s section %s: %s" % [tag, label, dec["error"]])
			s["json"] = dec["value"]
			decoded_sections[label] = dec["value"]
	chunk["decoded_sections"] = decoded_sections
	return {"ok": true}


static func _check_pslt(chunk: Dictionary, env: Dictionary) -> Dictionary:
	var payload: PackedByteArray = chunk["payload"]
	if int(chunk["version"]) != 1 or payload.size() < 4:
		return {"ok": true}
	var n := _read_u32(payload, 0)
	if payload.size() != 4 + n * PSLT_ROW_BYTES:
		return _err("pslt", "PSLT: %d row(s) need %d bytes, chunk has %d" % [n, 4 + n * PSLT_ROW_BYTES, payload.size()])
	var last_slot := -1
	var max_slot := -1
	for i in n:
		var s := int(payload[4 + i * PSLT_ROW_BYTES])
		if s <= last_slot:
			return _err("pslt", "PSLT rows must be sorted by unique slot")
		last_slot = s
		max_slot = s
	var hdr: Dictionary = env["header"]
	if not hdr.has("player_slot_count"):
		hdr["player_slot_count"] = (max_slot + 1) if n > 0 else 1
	elif n > 0 and max_slot >= int(hdr["player_slot_count"]):
		return _err("slot_range", "PSLT has slot %d but player_slot_count = %d" % [max_slot, int(hdr["player_slot_count"])])
	return {"ok": true}


## `keep` false: the header, every length, flag, version and checksum, but the JSON is not decoded and nothing of the
## contents is held on to: a chunk is {tag, version, flags, crc, offset, bytes, migrated}. A decoded save is about ten
## times its file (a land at war: 57 MB on the disk, 490 MB decoded), so whoever only asks "is it whole, and what does
## its header say" reads it this way. A load always decodes.
static func read_envelope(data: PackedByteArray, migrations: Dictionary = {}, keep: bool = true) -> Dictionary:
	_ensure_tables()
	var mig_map := DEFAULT_MIGRATIONS if migrations.is_empty() else migrations
	if data.size() < 16:
		return _err("truncated", "preamble truncated: need 16 bytes, file has %d" % data.size())
	if data.slice(0, 8) != MAGIC:
		return _err("magic", "not an RLMSAVE file")
	var fmt := _read_u32(data, 8)
	var cmaj := _read_u16(data, 12)
	var cmin := _read_u16(data, 14)

	if fmt > FORMAT_VERSION:
		return _err("format_newer", "format_version %d is newer than this reader (%d)" % [fmt, FORMAT_VERSION])
	if fmt != FORMAT_VERSION and fmt != LEGACY_FORMAT_V2:
		return _err("format_unknown", "format_version %d is not readable" % fmt)
	if cmaj != CONTRACT_MAJOR:
		return _err("contract_major", "save contract %d.%d, reader contract %d.%d: major version mismatch" % [cmaj, cmin, CONTRACT_MAJOR, CONTRACT_MINOR])
	if cmin > CONTRACT_MINOR:
		return _err("contract_minor_newer", "save contract %d.%d is newer than reader %d.%d" % [cmaj, cmin, CONTRACT_MAJOR, CONTRACT_MINOR])

	var legacy := fmt != FORMAT_VERSION
	var env := {
		"format_version": fmt,
		"contract_major": cmaj,
		"contract_minor": cmin,
		"header": {},
		"chunks": [],
		"chunks_by_tag": {},
		"legacy": legacy,
		"migrations": [],
		"skipped": [],
		"warnings": [],
		"unknown_header_tags": [],
		"chronicle_end_offset": 0,
	}

	var pos_ref := [16]
	if legacy:
		var h2 := _parse_header_v2(data, pos_ref, env)
		if not bool(h2["ok"]):
			return h2
		(env["migrations"] as Array).append("format_v%d_to_v%d" % [fmt, FORMAT_VERSION])
	else:
		var h3 := _parse_header_v3(data, pos_ref, env)
		if not bool(h3["ok"]):
			return h3
	if cmin < CONTRACT_MINOR:
		(env["migrations"] as Array).append("contract_%d.%d_to_%d.%d" % [cmaj, cmin, CONTRACT_MAJOR, CONTRACT_MINOR])

	var pos := int(pos_ref[0])
	var last_order := -1
	var seen: Dictionary = {}
	var end_seen := -1
	var chunks: Array = env["chunks"]
	var chunks_by_tag: Dictionary = env["chunks_by_tag"]
	var skipped: Array = env["skipped"]

	while pos < data.size():
		if end_seen >= 0:
			return _err("trailing", "%d byte(s) after END_" % (data.size() - pos))
		var off := pos
		if data.size() - pos < 20:
			return _err("truncated", "chunk header truncated at offset %d" % off)
		var code := _read_u32(data, pos)
		var ver := _read_u16(data, pos + 4)
		var flags := _read_u16(data, pos + 6)
		var ln := _read_u64(data, pos + 8)
		var crc := _read_u32(data, pos + 16)
		pos += 20
		var tag := tag_of(code)
		if ln < 0 or ln > data.size() - pos:
			return _err("truncated", "chunk '%s' payload truncated at offset %d" % [tag, off])
		var payload := data.slice(pos, pos + ln)
		pos += ln
		if crc32(payload) != crc:
			return _err("chunk_crc", "CRC mismatch in chunk '%s' at offset %d" % [tag, off])

		var spec := spec_of(tag)
		if spec.is_empty():
			if (flags & F_OPTIONAL) != 0 and (flags & F_CONTRACT) == 0:
				skipped.append(tag)
				continue
			return _err("chunk_unknown_contract", "unknown chunk '%s' is not OPTIONAL; refusing (15.1)" % tag)

		if seen.has(tag):
			return _err("duplicate_chunk", "chunk '%s' appears twice" % tag)
		seen[tag] = true

		var ord := chunk_order(tag)
		if ord <= last_order:
			return _err("chunk_order", "chunk '%s' is out of 15.2 order" % tag)
		last_order = ord

		if (flags & ~KNOWN_FLAGS) != 0:
			return _err("flags", "chunk '%s' has unknown flag bits 0x%x" % [tag, flags & ~KNOWN_FLAGS])
		var has_contract := (flags & F_CONTRACT) != 0
		var has_optional := (flags & F_OPTIONAL) != 0
		if has_contract == has_optional:
			return _err("flags", "chunk '%s' must set exactly one of CONTRACT/OPTIONAL" % tag)
		if has_contract != bool(spec["contract"]):
			return _err("flags", "chunk '%s': CONTRACT flag disagrees with 15.2" % tag)
		if (flags & F_JSON) != 0 and not _spec_json_ok(spec):
			return _err("flags", "chunk '%s': contract and journal chunks are binary canonical (15.1)" % tag)
		var want_sec := _spec_sectioned(spec)
		if want_sec != ((flags & F_SECTIONED) != 0):
			return _err("flags", "chunk '%s': SECTIONED flag mismatch (scope %s)" % [tag, spec["scope"]])
		if (flags & F_JSON) != 0 and (flags & F_SECTIONED) != 0:
			return _err("flags", "chunk '%s': JSON is a per-section flag in a SECTIONED chunk" % tag)

		if tag == "END_":
			if payload.size() != 12:
				return _err("end_mismatch", "END_ payload must be 12 bytes")
			var end_n := _read_u32(payload, 0)
			var end_off := _read_u64(payload, 4)
			if end_n != chunks.size() + skipped.size() or end_off != off:
				return _err("end_mismatch", "END_ says %d chunk(s) before offset %d; found %d before %d" % [end_n, end_off, chunks.size() + skipped.size(), off])
			end_seen = off
			continue

		if ver == 0:
			return _err("chunk_version", "chunk '%s' has version 0" % tag)
		var cur_ver := int(spec["version"])
		if ver > cur_ver:
			return _err("chunk_version_newer", "chunk '%s' v%d is newer than reader v%d" % [tag, ver, cur_ver])

		var chunk := {
			"tag": tag,
			"version": ver,
			"flags": flags,
			"payload": payload,
			"crc": crc,
			"offset": off,
			"sections": [],
			"decoded_sections": {},
			"json": null,
			"migrated": [],
		}

		if ver < cur_ver:
			for step_v in range(ver, cur_ver):
				var mname := "migrate_%s_v%d_to_v%d" % [tag, step_v, step_v + 1]
				if not bool(mig_map.has(mname)):
					return _err("no_migration", "chunk '%s' v%d needs %s, which is not registered" % [tag, ver, mname])
				var fn: Variant = mig_map[mname]
				if fn is Callable:
					var res_p: Variant = (fn as Callable).call(chunk["payload"])
					if res_p is PackedByteArray:
						chunk["payload"] = res_p
				(chunk["migrated"] as Array).append(mname)
				(env["migrations"] as Array).append(mname)
			chunk["version"] = cur_ver

		if (flags & F_LZ4) != 0:
			(env["warnings"] as Array).append("%s: LZ4-compressed payload not decoded by reader (CRC checked)" % tag)
		elif (flags & F_SECTIONED) != 0:
			var sc_res := _check_sections(chunk, spec, env, keep)
			if not bool(sc_res["ok"]):
				return sc_res
		elif (flags & F_JSON) != 0 and keep:
			var dec := decode_json_payload(chunk["payload"])
			if not bool(dec["ok"]):
				return _err("json", "%s: %s" % [tag, dec["error"]])
			chunk["json"] = dec["value"]

		if tag == "PSLT":
			var ps_res := _check_pslt(chunk, env)
			if not bool(ps_res["ok"]):
				return ps_res
		if tag == "JRNL":
			env["chronicle_end_offset"] = pos

		if not keep:
			chunk = {"tag": tag, "version": chunk["version"], "flags": flags, "crc": crc, "offset": off, "bytes": ln, "migrated": chunk["migrated"]}
		chunks.append(chunk)
		chunks_by_tag[tag] = chunk

	if not legacy and end_seen < 0:
		return _err("missing_end", "no END_ chunk: the file is truncated or was not finished")

	var absent: Array[String] = []
	for spec: Dictionary in REGISTRY_LIST:
		var t := String(spec["tag"])
		if bool(spec["required"]) and t != "END_" and not seen.has(t):
			absent.append(t)
	if not absent.is_empty():
		return _err("required_missing", "required chunk(s) missing: %s" % ", ".join(absent))

	if legacy and not (env["header"] as Dictionary).has("player_slot_count"):
		(env["header"] as Dictionary)["player_slot_count"] = 1

	return {"ok": true, "code": "", "error": "", "envelope": env}


## Upgrades a parsed legacy format-2 envelope to a format-3 TLV envelope byte array.
static func upgrade_legacy(env: Dictionary, extra_header: Dictionary = {}) -> Dictionary:
	_ensure_tables()
	var h := {"registry_hash": 0, "schema_version": 0}
	var src_h: Dictionary = env.get("header", {})
	for k in src_h.keys():
		if _hdr_by_name.has(String(k)):
			h[String(k)] = src_h[k]
	for k in extra_header.keys():
		h[String(k)] = extra_header[k]
	return build_envelope(h, env.get("chunks", []), FORMAT_VERSION, CONTRACT_MAJOR, CONTRACT_MINOR, true)


## Extracts a format-2 byte image containing only Chronicle's chunks (KNOB..JRNL) from a parsed v3 envelope,
## so today's Chronicle.load_snapshot() can load contract state from a format-3 save file.
static func extract_chronicle_v2_bytes(env: Dictionary) -> Dictionary:
	var chron_chunks: Array = []
	for c_v in env.get("chunks", []):
		var c: Dictionary = c_v
		var tag := String(c["tag"])
		var spec := spec_of(tag)
		if spec.is_empty():
			continue
		if bool(spec["contract"]) or tag == "JRNL":
			chron_chunks.append(c)
	return build_legacy_v2(env.get("header", {}), chron_chunks, int(env.get("contract_minor", CONTRACT_MINOR)))


# ---- File I/O: atomic write, keep-last-good (.bak), slot rotation, ironman ----
static func _abs_path(p: String) -> String:
	if p.begins_with("res://") or p.begins_with("user://"):
		return ProjectSettings.globalize_path(p)
	return p


static func _write_bytes_raw(path: String, data: PackedByteArray) -> String:
	var parent := path.get_base_dir()
	if parent != "" and not DirAccess.dir_exists_absolute(parent):
		var mk := DirAccess.make_dir_recursive_absolute(parent)
		if mk != OK:
			return "cannot create directory %s (err %d)" % [parent, mk]
	var f := FileAccess.open(path, FileAccess.WRITE)
	if not is_instance_valid(f):
		return "cannot open %s for write (err %d)" % [path, FileAccess.get_open_error()]
	if at_step.is_valid():                 # a check that stops the program here: with half of the file written
		f.store_buffer(data.slice(0, data.size() >> 1))
		f.flush()
		at_step.call("%s half written" % path.get_file())
		f.store_buffer(data.slice(data.size() >> 1))
	else:
		f.store_buffer(data)
	f.flush()
	f.close()
	return ""


## For checks only (test_save_behind_play): called with the name of each step of a write, so a process can be killed there.
static var at_step: Callable = Callable()
static var _swap_mutex := Mutex.new()


static func _rename_replace(src: String, dst: String) -> String:
	_swap_mutex.lock()                       # `heal` must not see the moment between the two halves of a swap in this process
	var err := _swap_locked(src, dst)
	_swap_mutex.unlock()
	return err


static func _swap_locked(src: String, dst: String) -> String:
	if not at_step.is_valid() and DirAccess.rename_absolute(src, dst) == OK:
		return ""
	if FileAccess.file_exists(dst):
		var rm := DirAccess.remove_absolute(dst)
		if rm != OK:
			return "cannot remove old target %s (err %d)" % [dst, rm]
		if at_step.is_valid():
			at_step.call("%s taken away" % dst.get_file())
	var rn := DirAccess.rename_absolute(src, dst)
	if rn != OK:
		return "cannot rename %s -> %s (err %d)" % [src, dst, rn]
	return ""


## A swap is two steps where the system cannot rename over a file: the old save goes, the new one takes its name. A program
## killed between them leaves no "x.rlmsav", only its whole "x.rlmsav.tmp" (written and read back before the swap): such a
## file gets its name here. Every way to look for a save comes by (list_saves, validate_file, the title's list).
static func heal(slot_dir: String) -> int:
	var abs_d := _abs_path(slot_dir)
	if not DirAccess.dir_exists_absolute(abs_d):
		return 0
	var n := 0
	for fn: String in DirAccess.get_files_at(abs_d):
		if fn.ends_with(SAVE_EXT + TMP_SUFFIX):
			n += int(_heal_file(abs_d.path_join(fn.trim_suffix(TMP_SUFFIX))))
	return n


static func _heal_file(abs_p: String) -> bool:
	if FileAccess.file_exists(abs_p) or not FileAccess.file_exists(abs_p + TMP_SUFFIX):
		return false
	_swap_mutex.lock()
	var done := not FileAccess.file_exists(abs_p) and FileAccess.file_exists(abs_p + TMP_SUFFIX) \
		and bool(read_envelope(FileAccess.get_file_as_bytes(abs_p + TMP_SUFFIX))["ok"]) \
		and DirAccess.rename_absolute(abs_p + TMP_SUFFIX, abs_p) == OK
	_swap_mutex.unlock()
	return done


const _RESERVED_WIN_NAMES := [
	"CON", "PRN", "AUX", "NUL",
	"COM1", "COM2", "COM3", "COM4", "COM5", "COM6", "COM7", "COM8", "COM9",
	"LPT1", "LPT2", "LPT3", "LPT4", "LPT5", "LPT6", "LPT7", "LPT8", "LPT9",
]


## Validates a single save filename inside a slot directory (blocks path traversal, separators, reserved names).
## Returns "" when valid, else a human-readable error message.
static func validate_slot_filename(filename: String) -> String:
	if filename == "" or filename != filename.strip_edges():
		return "slot filename must be non-empty without leading/trailing whitespace"
	if filename.find("..") >= 0:
		return "slot filename must not contain '..'"
	for i in filename.length():
		var c := filename.unicode_at(i)
		if c < 0x20 or c == 0x7F:
			return "slot filename contains control character"
		# Reject / \ : < > " | ? *
		if c == 47 or c == 92 or c == 58 or c == 60 or c == 62 or c == 34 or c == 124 or c == 63 or c == 42:
			return "slot filename contains illegal path character"
	var stem := filename.trim_suffix(SAVE_EXT)
	if stem == "" or stem == "." or stem == ".." or stem.begins_with(".") or stem.ends_with(".") or stem.ends_with(" "):
		return "slot filename has invalid stem '%s'" % stem
	var base_upper := stem.get_slice(".", 0).to_upper()
	if base_upper in _RESERVED_WIN_NAMES:
		return "slot filename uses reserved device name '%s'" % base_upper
	return ""


## read_envelope(data, {}, false) and the save's serial, remembered by the bytes themselves (their size and MD5): the ring
## of autosaves, the serials and the .bak ask the same files again at every save, and each answer cost a whole decode.
const CHECKED_MAX := 32
static var _checked: Dictionary = {}           # "size|md5" -> {ok, code, error, envelope (without contents), serial}
static var _checked_mutex := Mutex.new()


static func check_bytes(data: PackedByteArray) -> Dictionary:
	if data.is_empty():
		return {"ok": false, "code": "truncated", "error": "empty file", "envelope": {}, "serial": -1}
	var hc := HashingContext.new()
	hc.start(HashingContext.HASH_MD5)
	hc.update(data)
	var key := "%d|%s" % [data.size(), hc.finish().hex_encode()]
	_checked_mutex.lock()
	var hit: Dictionary = (_checked[key] as Dictionary).duplicate(true) if _checked.has(key) else {}
	_checked_mutex.unlock()
	if not hit.is_empty():
		return hit
	var res := read_envelope(data, {}, false)
	var env: Dictionary = res.get("envelope", {})
	var out := {"ok": bool(res["ok"]), "code": String(res["code"]), "error": String(res["error"]), "envelope": env,
		"serial": int((env.get("header", {}) as Dictionary).get("save_serial", -1))}
	_checked_mutex.lock()
	if _checked.size() >= CHECKED_MAX:
		_checked.erase(_checked.keys()[0])
	_checked[key] = out.duplicate(true)
	_checked_mutex.unlock()
	return out


## validate_file for whoever needs the answer and the header only: the same fields, an envelope without its contents.
static func check_file(path: String) -> Dictionary:
	var abs_p := _abs_path(path)
	_heal_file(abs_p)
	if not FileAccess.file_exists(abs_p):
		return {"ok": false, "path": abs_p, "code": "io", "error": "file not found: %s" % abs_p, "envelope": {}, "mtime": 0, "serial": -1}
	var out := check_bytes(FileAccess.get_file_as_bytes(abs_p))
	out["path"] = abs_p
	out["mtime"] = FileAccess.get_modified_time(abs_p)
	return out


## Lets go of the save validate_file keeps decoded for the next to ask (the title, the launcher and the load ask one
## after the other). Called once a journey has begun: nobody asks again, and it is hundreds of megabytes.
static func forget_read() -> void:
	_memo_mutex.lock()
	_memo_key = ""
	_memo = {}
	_memo_mutex.unlock()


## Atomic write (*.tmp -> re-read validate -> keep-last-good .bak -> rename over target).
static func atomic_write(path: String, data: PackedByteArray, keep_backup: bool = true, backup_path: String = "") -> Dictionary:
	if path.strip_edges() == "":
		return {"ok": false, "code": "invalid_name", "error": "save path must not be empty"}
	var abs_p := _abs_path(path)
	var tmp_p := abs_p + TMP_SUFFIX
	var bak_p := _abs_path(backup_path) if backup_path != "" else (abs_p + BAK_SUFFIX)

	# 1. Write to .tmp and re-read validate before touching existing target
	var werr := _write_bytes_raw(tmp_p, data)
	if werr != "":
		return {"ok": false, "code": "io", "error": werr}
	var verify_bytes := FileAccess.get_file_as_bytes(tmp_p)
	var check := check_bytes(verify_bytes)
	verify_bytes = PackedByteArray()
	if not bool(check["ok"]):
		DirAccess.remove_absolute(tmp_p)
		return {"ok": false, "code": String(check["code"]), "error": "post-write validation failed: %s" % str(check["error"])}
	if at_step.is_valid():
		at_step.call("the new file is whole")

	# 2. Keep-last-good: the previous save, if it is whole, becomes the .bak by its name alone. Its bytes have long been on
	# the disk: a copy made now would be as fresh as the new file, and a power cut could take both. (`heal` closes the gap.)
	if keep_backup and FileAccess.file_exists(abs_p):
		var prev_bytes := FileAccess.get_file_as_bytes(abs_p)
		var prev_check := check_bytes(prev_bytes)
		if bool(prev_check["ok"]):
			var bak_tmp := bak_p + TMP_SUFFIX
			_swap_mutex.lock()
			var kept := _swap_locked(abs_p, bak_p) == ""
			if kept and at_step.is_valid():
				at_step.call("%s is now the .bak" % abs_p.get_file())
			var moved := _swap_locked(tmp_p, abs_p) if kept else ""
			_swap_mutex.unlock()
			if kept:
				if moved != "":
					return {"ok": false, "code": "io", "error": moved}
				if at_step.is_valid():
					at_step.call("done")
				return {"ok": true, "code": "", "error": "", "path": abs_p, "envelope": check["envelope"]}
			if _write_bytes_raw(bak_tmp, prev_bytes) == "":          # a backup on another disk: a copy
				if _rename_replace(bak_tmp, bak_p) != "":
					DirAccess.remove_absolute(bak_tmp)

	# 3. Replace primary target with validated .tmp
	var rerr := _rename_replace(tmp_p, abs_p)
	if rerr != "":
		return {"ok": false, "code": "io", "error": rerr}
	if at_step.is_valid():
		at_step.call("done")
	return {"ok": true, "code": "", "error": "", "path": abs_p, "envelope": check["envelope"]}


## P1 perf: the last file validate_file read whole and found good, keyed by its path and an MD5 of its bytes. A
## Continue read the same save three times (the title's save list, the launcher, the session load), about a second
## each for a 6 MB save; a hit costs the MD5 and a deep copy (~0.1 s). Same bytes, same result: a changed file
## (or other migrations) misses. Callers get their own deep copy and may change it.
static var _memo_key := ""
static var _memo: Dictionary = {}
static var _memo_mutex := Mutex.new()


## `take`: for the one who asks last (a load): what is remembered is handed over, not copied, and nothing is kept.
static func validate_file(path: String, migrations: Dictionary = {}, take: bool = false) -> Dictionary:
	var abs_p := _abs_path(path)
	_heal_file(abs_p)
	if not FileAccess.file_exists(abs_p):
		return {"ok": false, "path": abs_p, "code": "io", "error": "file not found: %s" % abs_p, "envelope": {}, "mtime": 0, "serial": -1}
	var mtime := FileAccess.get_modified_time(abs_p)
	var data := FileAccess.get_file_as_bytes(abs_p)
	if data.is_empty():
		return {"ok": false, "path": abs_p, "code": "truncated", "error": "empty file", "envelope": {}, "mtime": mtime, "serial": -1}
	var key := ""
	if migrations.is_empty():
		var hc := HashingContext.new()
		hc.start(HashingContext.HASH_MD5)
		hc.update(data)
		key = "%s|%d|%s" % [abs_p, data.size(), hc.finish().hex_encode()]
		_memo_mutex.lock()
		var hit: Dictionary = (_memo if take else _memo.duplicate(true)) if key == _memo_key else {}
		if take:
			_memo_key = ""
			_memo = {}
		_memo_mutex.unlock()
		if not hit.is_empty():
			hit["mtime"] = mtime
			return hit
	var res := read_envelope(data, migrations)
	if not bool(res["ok"]):
		return {"ok": false, "path": abs_p, "code": String(res["code"]), "error": String(res["error"]), "envelope": {}, "mtime": mtime, "serial": -1}
	var env: Dictionary = res["envelope"]
	var serial := int((env["header"] as Dictionary).get("save_serial", -1))
	var out := {"ok": true, "path": abs_p, "code": "", "error": "", "envelope": env, "mtime": mtime, "serial": serial}
	if key != "" and not take:
		var keep := out.duplicate(true)
		_memo_mutex.lock()
		_memo_key = key
		_memo = keep
		_memo_mutex.unlock()
	return out


## Codes that say a file is whole but not for this version of the game: no reason to go back to an older save.
const NOT_DAMAGE: Array[String] = ["format_newer", "format_unknown", "contract_major", "contract_minor_newer", "chunk_version_newer", "chunk_unknown_contract", "no_migration"]


## validate_file, or, for a file that is damaged (empty, cut short, zeros after a power cut), its .bak: {..., recovered}.
static func validate_or_backup(path: String) -> Dictionary:
	var r := validate_file(path)
	r["recovered"] = false
	if bool(r["ok"]) or String(r["code"]) in NOT_DAMAGE or not FileAccess.file_exists(_abs_path(path) + BAK_SUFFIX):
		return r
	var b := validate_file(path + BAK_SUFFIX)
	if not bool(b["ok"]):
		return r
	b["recovered"] = true
	return b


## Loads and validates a save file; if primary is corrupt or truncated, automatically recovers from .bak
## (or explicit backup_path, e.g. ironman.prev.rlmsav).
static func load_file_with_recovery(path: String, backup_path: String = "", migrations: Dictionary = {}, take: bool = false) -> Dictionary:
	var abs_p := _abs_path(path)
	var primary := validate_file(abs_p, migrations, take)
	if bool(primary["ok"]):
		return {
			"ok": true,
			"path": abs_p,
			"envelope": primary["envelope"],
			"recovered_from_backup": false,
			"primary_code": "",
			"primary_error": "",
			"code": "",
			"error": "",
		}
	var bak_p := _abs_path(backup_path) if backup_path != "" else (abs_p + BAK_SUFFIX)
	var bak_code := ""
	var bak_error := ""
	if FileAccess.file_exists(bak_p):
		var bak := validate_file(bak_p, migrations, take)
		if bool(bak["ok"]):
			return {
				"ok": true,
				"path": bak_p,
				"envelope": bak["envelope"],
				"recovered_from_backup": true,
				"primary_code": String(primary["code"]),
				"primary_error": String(primary["error"]),
				"code": "",
				"error": "",
			}
		bak_code = String(bak["code"])
		bak_error = String(bak["error"])
	return {
		"ok": false,
		"path": abs_p,
		"envelope": {},
		"recovered_from_backup": false,
		"primary_code": String(primary["code"]),
		"primary_error": String(primary["error"]),
		"backup_code": bak_code,
		"backup_error": bak_error,
		"code": String(primary["code"]),
		"error": String(primary["error"]),
	}


## Lists *.rlmsav files in a world slot directory (ignores *.tmp, *.bak, and *.prev.rlmsav).
static func list_saves(slot_dir: String, include_ironman_prev: bool = false) -> Array[String]:
	var abs_d := _abs_path(slot_dir)
	var out: Array[String] = []
	if not DirAccess.dir_exists_absolute(abs_d):
		return out
	heal(abs_d)
	for fn: String in DirAccess.get_files_at(abs_d):
		if not fn.ends_with(SAVE_EXT):
			continue
		if not include_ironman_prev and fn == "ironman.prev" + SAVE_EXT:
			continue
		out.append(abs_d.path_join(fn))
	out.sort()
	return out


## Keep-last-good selector matching tools/save_audit/envelope.py pick_last_good().
static func pick_last_good(slot_dir: String, migrations: Dictionary = {}) -> Dictionary:
	var files := list_saves(slot_dir, false)
	var good: Array = []
	var bad: Array = []
	for p: String in files:
		var r := validate_file(p, migrations)
		if bool(r["ok"]):
			good.append(r)
		else:
			bad.append(r)
	good.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["serial"]) != int(b["serial"]):
			return int(a["serial"]) > int(b["serial"])
		if int(a["mtime"]) != int(b["mtime"]):
			return int(a["mtime"]) > int(b["mtime"])
		return String(a["path"]) > String(b["path"])
	)
	bad.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["mtime"]) != int(b["mtime"]):
			return int(a["mtime"]) > int(b["mtime"])
		return String(a["path"]) > String(b["path"])
	)
	var chosen: Dictionary = good[0] if not good.is_empty() else {}
	var newer_rejected: Array = []
	for r: Dictionary in bad:
		if chosen.is_empty() or int(r["mtime"]) >= int(chosen["mtime"]):
			newer_rejected.append(r)
	return {
		"ok": not chosen.is_empty(),
		"chosen": chosen,
		"path": String(chosen.get("path", "")),
		"rejected": bad,
		"newer_rejected": newer_rejected,
	}


static func next_serial(slot_dir: String) -> int:
	var best := 0
	for p: String in list_saves(slot_dir, false):
		var r := check_file(p)
		if int(r["serial"]) > best:
			best = int(r["serial"])
	return best + 1


## Rotating autosave target (auto.0..auto.<rotate-1>): missing first, then damaged, then oldest serial.
static func autosave_target(slot_dir: String, rotate: int = 3) -> String:
	var abs_d := _abs_path(slot_dir)
	var count := maxi(1, rotate)
	var cands: Array = []
	for i in count:
		var p := abs_d.path_join("auto.%d%s" % [i, SAVE_EXT])
		if not FileAccess.file_exists(p):
			return p
		var r := check_file(p)
		cands.append({"ok_rank": 1 if bool(r["ok"]) else 0, "serial": int(r["serial"]), "idx": i, "path": p})
	cands.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["ok_rank"]) != int(b["ok_rank"]):
			return int(a["ok_rank"]) < int(b["ok_rank"])
		if int(a["serial"]) != int(b["serial"]):
			return int(a["serial"]) < int(b["serial"])
		return int(a["idx"]) < int(b["idx"])
	)
	return String(cands[0]["path"])


static func _clean_stray_tmps(slot_dir: String) -> void:
	var abs_d := _abs_path(slot_dir)
	if not DirAccess.dir_exists_absolute(abs_d):
		return
	heal(abs_d)
	for fn: String in DirAccess.get_files_at(abs_d):
		if fn.ends_with(TMP_SUFFIX):
			DirAccess.remove_absolute(abs_d.path_join(fn))


static func write_save_slot(slot_dir: String, filename: String, header: Dictionary, chunks: Array, ironman_mode: bool = false) -> Dictionary:
	if slot_dir.strip_edges() == "":
		return {"ok": false, "code": "invalid_name", "error": "slot_dir must not be empty"}
	var fname := filename if filename.ends_with(SAVE_EXT) else (filename + SAVE_EXT)
	var verr := validate_slot_filename(fname)
	if verr != "":
		return {"ok": false, "code": "invalid_name", "error": verr}
	var abs_d := _abs_path(slot_dir).simplify_path()
	var target := abs_d.path_join(fname).simplify_path()
	if target.get_base_dir() != abs_d or target.get_file() != fname:
		return {"ok": false, "code": "invalid_name", "error": "slot filename escapes slot directory"}
	if not DirAccess.dir_exists_absolute(abs_d):
		var mk := DirAccess.make_dir_recursive_absolute(abs_d)
		if mk != OK:
			return {"ok": false, "code": "io", "error": "cannot create save dir %s" % abs_d}
	var h := header.duplicate()
	if not h.has("save_serial"):
		h["save_serial"] = next_serial(abs_d)
	if ironman_mode:
		h["ironman"] = 1
	var built := build_envelope(h, chunks)
	if not bool(built["ok"]):
		return built
	var bak := abs_d.path_join("ironman.prev" + SAVE_EXT) if ironman_mode else ""
	var wr := atomic_write(target, built["bytes"], true, bak)
	if bool(wr["ok"]):
		_clean_stray_tmps(abs_d)
	return wr


static func write_autosave(slot_dir: String, header: Dictionary, chunks: Array, rotate: int = 3, ironman_mode: bool = false) -> Dictionary:
	if ironman_mode:
		return write_ironman(slot_dir, header, chunks)
	var h := header.duplicate()
	h["save_kind"] = SAVE_KIND_AUTO
	h["ironman"] = 0
	var target := autosave_target(slot_dir, rotate)
	return write_save_slot(slot_dir, target.get_file(), h, chunks, false)


static func write_quicksave(slot_dir: String, header: Dictionary, chunks: Array, ironman_mode: bool = false) -> Dictionary:
	if ironman_mode or int(header.get("ironman", 0)) != 0:
		return {"ok": false, "code": "ironman", "error": "quicksave is disabled in ironman mode"}
	var h := header.duplicate()
	h["save_kind"] = SAVE_KIND_QUICK
	h["ironman"] = 0
	return write_save_slot(slot_dir, "quick" + SAVE_EXT, h, chunks, false)


static func write_manual(slot_dir: String, manual_id: Variant, header: Dictionary, chunks: Array, ironman_mode: bool = false) -> Dictionary:
	if ironman_mode or int(header.get("ironman", 0)) != 0:
		return {"ok": false, "code": "ironman", "error": "manual saves are disabled in ironman mode"}
	var stem := ""
	if manual_id is int and not (manual_id is bool):
		var mid := int(manual_id)
		if mid < 0:
			return {"ok": false, "code": "invalid_name", "error": "manual_id must be non-negative"}
		stem = "manual.%d" % mid
	elif manual_id is String or manual_id is StringName:
		stem = String(manual_id).trim_suffix(SAVE_EXT)
		var verr := validate_slot_filename(stem + SAVE_EXT)
		if verr != "":
			return {"ok": false, "code": "invalid_name", "error": verr}
	else:
		return {"ok": false, "code": "invalid_name", "error": "manual_id must be a non-negative int or valid filename string"}
	var h := header.duplicate()
	h["save_kind"] = SAVE_KIND_MANUAL
	h["ironman"] = 0
	return write_save_slot(slot_dir, stem + SAVE_EXT, h, chunks, false)


static func write_ironman(slot_dir: String, header: Dictionary, chunks: Array) -> Dictionary:
	var h := header.duplicate()
	h["save_kind"] = SAVE_KIND_IRONMAN
	h["ironman"] = 1
	return write_save_slot(slot_dir, "ironman" + SAVE_EXT, h, chunks, true)


# ---- Format-2 Chronicle Bridge (immediate Step 0 interop with Chronicle.save_snapshot / load_snapshot) ----
## Writes a single .rlmsav file containing Chronicle's live format-2 binary chunks followed by OPTIONAL
## game-layer chunks (in §15.2 order) and an END_ trailer. Readable directly by BOTH Chronicle.load_snapshot()
## AND tools/save_audit/envelope.py!
static func save_chronicle_bridge(
	path: String,
	chronicle: Object,
	game_chunks: Array,
	keep_backup: bool = true
) -> Dictionary:
	if chronicle == null or not chronicle.has_method(&"save_snapshot"):
		return {"ok": false, "code": "chronicle", "error": "invalid Chronicle object"}
	var abs_p := _abs_path(path)
	var parent := abs_p.get_base_dir()
	if parent != "" and not DirAccess.dir_exists_absolute(parent):
		DirAccess.make_dir_recursive_absolute(parent)
	var chron_tmp := abs_p + ".chron" + TMP_SUFFIX
	if not bool(chronicle.call(&"save_snapshot", chron_tmp)):
		if FileAccess.file_exists(chron_tmp):
			DirAccess.remove_absolute(chron_tmp)
		return {"ok": false, "code": "chronicle", "error": "Chronicle.save_snapshot failed"}
	var base_bytes := FileAccess.get_file_as_bytes(chron_tmp)
	DirAccess.remove_absolute(chron_tmp)

	var base_check := read_envelope(base_bytes)
	if not bool(base_check["ok"]):
		return {"ok": false, "code": String(base_check["code"]), "error": "Chronicle snapshot invalid: %s" % base_check["error"]}
	var base_env: Dictionary = base_check["envelope"]
	var base_count := (base_env["chunks"] as Array).size()

	var ordered_game: Array = []
	for c_v in game_chunks:
		var c: Dictionary = c_v
		if c.has("error") and String(c["error"]) != "":
			return {"ok": false, "code": "json", "error": String(c["error"])}
		var tag := String(c["tag"])
		if tag == "END_":
			continue
		ordered_game.append(c)
	ordered_game.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return chunk_order(String(a["tag"])) < chunk_order(String(b["tag"]))
	)

	var out := base_bytes.duplicate()
	var n := base_count
	for c: Dictionary in ordered_game:
		var payload: PackedByteArray = c["payload"]
		_append_chunk_raw(out, String(c["tag"]), int(c["version"]), int(c["flags"]), payload)
		n += 1

	var end_off := out.size()
	var end_body := PackedByteArray()
	_append_u32(end_body, n)
	_append_u64(end_body, end_off)
	_append_chunk_raw(out, "END_", 1, F_OPTIONAL, end_body)

	return atomic_write(abs_p, out, keep_backup)


## Writes a native Format-3 TLV .rlmsav file combining Chronicle's live contract chunks + game-layer chunks.
static func save_chronicle_v3(
	path: String,
	chronicle: Object,
	game_chunks: Array,
	extra_header: Dictionary = {},
	keep_backup: bool = true,
	backup_path: String = ""
) -> Dictionary:
	var took := take_chronicle(_abs_path(path) + ".chron" + TMP_SUFFIX, chronicle)
	if not bool(took["ok"]):
		return took
	return write_chronicle_v3(path, took["bytes"], game_chunks, extra_header, keep_backup, backup_path)


## P1 perf: the Chronicle as bytes, by way of the scratch file `chron_tmp` {ok, bytes} (on the thread that owns it).
## With `leave_file` the bytes stay in `chron_tmp` for whoever writes the save (chronicle_bytes).
static func take_chronicle(chron_tmp: String, chronicle: Object, leave_file := false) -> Dictionary:
	if chronicle == null or not chronicle.has_method(&"save_snapshot"):
		return {"ok": false, "code": "chronicle", "error": "invalid Chronicle object"}
	var parent := chron_tmp.get_base_dir()
	if parent != "" and not DirAccess.dir_exists_absolute(parent):
		DirAccess.make_dir_recursive_absolute(parent)
	if not bool(chronicle.call(&"save_snapshot", chron_tmp)):
		if FileAccess.file_exists(chron_tmp):
			DirAccess.remove_absolute(chron_tmp)
		return {"ok": false, "code": "chronicle", "error": "Chronicle.save_snapshot failed"}
	if leave_file:
		return {"ok": true, "code": "", "error": "", "file": chron_tmp}
	return {"ok": true, "code": "", "error": "", "bytes": chronicle_bytes(chron_tmp)}


static func chronicle_bytes(chron_tmp: String) -> PackedByteArray:
	var bytes := FileAccess.get_file_as_bytes(chron_tmp)
	DirAccess.remove_absolute(chron_tmp)
	return bytes


## P1 perf: the rest of save_chronicle_v3, from bytes alone: any thread.
static func write_chronicle_v3(path: String, base_bytes: PackedByteArray, game_chunks: Array, extra_header: Dictionary = {},
		keep_backup: bool = true, backup_path: String = "") -> Dictionary:
	var abs_p := _abs_path(path)
	var base_check := read_envelope(base_bytes)
	if not bool(base_check["ok"]):
		return {"ok": false, "code": String(base_check["code"]), "error": "Chronicle snapshot invalid: %s" % str(base_check["error"])}
	var base_env: Dictionary = base_check["envelope"]
	var merged_chunks: Array = (base_env["chunks"] as Array).duplicate()
	for c_v in game_chunks:
		var c: Dictionary = c_v
		if c.has("error") and String(c["error"]) != "":
			return {"ok": false, "code": "json", "error": String(c["error"])}
		if String(c["tag"]) == "END_":
			continue
		merged_chunks.append(c)
	merged_chunks.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return chunk_order(String(a["tag"])) < chunk_order(String(b["tag"]))
	)

	var upgraded_env := base_env.duplicate()
	upgraded_env["chunks"] = merged_chunks
	var built := upgrade_legacy(upgraded_env, extra_header)
	if not bool(built["ok"]):
		return built
	return atomic_write(abs_p, built["bytes"], keep_backup, backup_path)


## Loads an already-validated recovery result (`load_file_with_recovery`) into a Chronicle object.
static func load_chronicle_from_recovery(
	rec: Dictionary,
	chronicle: Object,
	schema_path: String
) -> Dictionary:
	if chronicle == null or not chronicle.has_method(&"load_snapshot"):
		return {"ok": false, "code": "chronicle", "error": "invalid Chronicle object"}
	if not bool(rec.get("ok", false)):
		return rec
	var env: Dictionary = rec["envelope"]
	var used_path := String(rec["path"])

	if bool(env["legacy"]):
		# Format-2 bridge: Chronicle loads directly (ignores appended OPTIONAL chunks after JRNL)
		if not bool(chronicle.call(&"load_snapshot", used_path, schema_path)):
			var cerr := String(chronicle.call(&"get_error")) if chronicle.has_method(&"get_error") else "Chronicle.load_snapshot failed"
			return {"ok": false, "code": "chronicle", "error": cerr}
	else:
		# Format-3 TLV: extract Chronicle's format-2 contract+JRNL bytes into a scratch file and load
		var v2 := extract_chronicle_v2_bytes(env)
		if not bool(v2["ok"]):
			return v2
		var scratch := used_path + ".v2load" + TMP_SUFFIX
		var werr := _write_bytes_raw(scratch, v2["bytes"])
		if werr != "":
			return {"ok": false, "code": "io", "error": werr}
		var ok_c := bool(chronicle.call(&"load_snapshot", scratch, schema_path))
		DirAccess.remove_absolute(scratch)
		if not ok_c:
			var cerr := String(chronicle.call(&"get_error")) if chronicle.has_method(&"get_error") else "Chronicle.load_snapshot failed"
			return {"ok": false, "code": "chronicle", "error": cerr}

	return rec


## Loads either a format-2 bridge file OR a format-3 TLV envelope into Chronicle (with .bak recovery).
static func load_chronicle_envelope(
	path: String,
	chronicle: Object,
	schema_path: String,
	backup_path: String = "",
	migrations: Dictionary = {}
) -> Dictionary:
	if chronicle == null or not chronicle.has_method(&"load_snapshot"):
		return {"ok": false, "code": "chronicle", "error": "invalid Chronicle object"}
	var rec := load_file_with_recovery(path, backup_path, migrations)
	if not bool(rec["ok"]):
		return rec
	return load_chronicle_from_recovery(rec, chronicle, schema_path)
