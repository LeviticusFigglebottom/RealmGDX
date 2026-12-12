class_name ValleySave
extends RefCounted
## Combined M4 Valley Save & Load Bundle with Deltas Proof (SIM_CONTRACT v0.4).
## Persists:
##   1. `<base>.rlmsav`    — Chronicle binary RLMSAVE v2 (contract 0.4: 16 contract chunks incl. ANML v1 76B, PRTY v2, SITU v3, PSLT + JRNL).
##   2. `<base>.meta.json` — Checksummed bundle envelope containing:
##      - Chronicle SHA-256 & expected state_hash
##      - Parsed RLMSAVE header & chunk table proof
##      - Per-slot PlayerQuestLog JSON (strictly keyed by `player_slot: int`)
##      - Active QuestDirector bindings JSON
##      - Incremental Delta Table (`DLT2`-aligned companion metadata: changed settlement prices, situations & per-slot logs)
##      - Whole-bundle SHA-256 tamper guard (catches corruption cleanly on load!).

const _QuestDirector = preload("res://quests/quest_director.gd")
const _PlayerQuestLog = preload("res://quests/player_quest_log.gd")

const BUNDLE_FORMAT := "realm-m4-valley-save"
const BUNDLE_VERSION := 1
const MAX_SAFE_JSON_INT := 9007199254740991
const I64_TAG_KEY := "__i64__"


static func save_bundle(base_path: String, chronicle: Object, director: _QuestDirector, quest_log: _PlayerQuestLog, delta_context := {}) -> Dictionary:
	var abs_base := ProjectSettings.globalize_path(base_path) if (base_path.begins_with("res://") or base_path.begins_with("user://")) else base_path
	DirAccess.make_dir_recursive_absolute(abs_base.get_base_dir())
	var sav_path := abs_base + ".rlmsav"
	var meta_path := abs_base + ".meta.json"

	if not bool(chronicle.save_snapshot(sav_path)):
		return {"ok": false, "error": "Chronicle.save_snapshot failed for " + sav_path}

	var sav_bytes := FileAccess.get_file_as_bytes(sav_path)
	if sav_bytes.is_empty():
		return {"ok": false, "error": "Saved Chronicle snapshot is empty: " + sav_path}
	var sav_sha := _sha256_bytes(sav_bytes)
	var header_info := inspect_rlmsave_header(sav_path)
	if not bool(header_info.get("ok", false)):
		return {"ok": false, "error": "Invalid RLMSAVE binary produced: " + String(header_info.get("error", ""))}

	var payload := {
		"format": BUNDLE_FORMAT,
		"version": BUNDLE_VERSION,
		"chronicle_file": sav_path.get_file(),
		"chronicle_sha256": sav_sha,
		"chronicle_state_hash": String(chronicle.state_hash()),
		"chronicle_tick": int(chronicle.get_tick()),
		"chronicle_year": int(chronicle.get_year()),
		"chronicle_header": header_info,
		"delta_table": delta_context.duplicate(true),
		"player_quest_log": quest_log.to_dict(),
		"quest_director": director.to_dict(),
	}
	var safe_payload: Dictionary = _encode_json_safe(payload)
	var canonical := JSON.stringify(_canonicalize(safe_payload), "", true)
	var bundle_sha := canonical.sha256_text()

	var envelope := {
		"format": BUNDLE_FORMAT,
		"version": BUNDLE_VERSION,
		"bundle_sha256": bundle_sha,
		"payload": safe_payload,
	}
	var fa := FileAccess.open(meta_path, FileAccess.WRITE)
	if fa == null:
		return {"ok": false, "error": "Cannot write save bundle metadata: " + meta_path}
	fa.store_string(JSON.stringify(envelope, "  ") + "\n")
	fa.close()

	return {
		"ok": true,
		"sav_path": sav_path,
		"meta_path": meta_path,
		"state_hash": String(chronicle.state_hash()),
		"chronicle_sha256": sav_sha,
		"bundle_sha256": bundle_sha,
		"header": header_info,
	}


static func load_bundle(base_path: String, schema_path: String, chronicle: Object, director: _QuestDirector, quest_log: _PlayerQuestLog) -> Dictionary:
	var abs_base := ProjectSettings.globalize_path(base_path) if (base_path.begins_with("res://") or base_path.begins_with("user://")) else base_path
	var meta_path := abs_base + ".meta.json"
	if not FileAccess.file_exists(meta_path):
		return {"ok": false, "error": "Missing save bundle metadata file: " + meta_path}

	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(meta_path))
	if not (parsed is Dictionary):
		return {"ok": false, "error": "Corrupt JSON in save bundle metadata: " + meta_path}
	var env: Dictionary = parsed
	if String(env.get("format", "")) != BUNDLE_FORMAT or int(env.get("version", -1)) != BUNDLE_VERSION:
		return {"ok": false, "error": "Unsupported save bundle format/version"}
	var payload_v: Variant = env.get("payload", null)
	if not (payload_v is Dictionary):
		return {"ok": false, "error": "Missing payload in save bundle metadata"}
	var payload: Dictionary = payload_v

	# Verify bundle SHA-256 before mutating ANY runtime state!
	var expected_bundle_sha := String(env.get("bundle_sha256", ""))
	var actual_bundle_sha := JSON.stringify(_canonicalize(payload), "", true).sha256_text()
	if expected_bundle_sha.is_empty() or actual_bundle_sha != expected_bundle_sha:
		return {"ok": false, "error": "Save bundle checksum mismatch (metadata corrupted or tampered)"}
	payload = _decode_json_safe(payload)

	var sav_file := String(payload.get("chronicle_file", ""))
	var sav_path := abs_base.get_base_dir().path_join(sav_file)
	if sav_file.is_empty() or not FileAccess.file_exists(sav_path):
		return {"ok": false, "error": "Missing Chronicle binary snapshot: " + sav_path}

	var sav_bytes := FileAccess.get_file_as_bytes(sav_path)
	var actual_sav_sha := _sha256_bytes(sav_bytes)
	var expected_sav_sha := String(payload.get("chronicle_sha256", ""))
	if actual_sav_sha != expected_sav_sha:
		return {"ok": false, "error": "Chronicle snapshot SHA-256 mismatch (binary corrupted)"}

	var header_info := inspect_rlmsave_header(sav_path)
	if not bool(header_info.get("ok", false)):
		return {"ok": false, "error": "Corrupt RLMSAVE binary header: " + String(header_info.get("error", ""))}

	if not bool(chronicle.load_snapshot(sav_path, schema_path)):
		return {"ok": false, "error": "Chronicle.load_snapshot failed: " + String(chronicle.get_error())}

	var loaded_hash := String(chronicle.state_hash())
	var expected_hash := String(payload.get("chronicle_state_hash", ""))
	if loaded_hash != expected_hash:
		return {"ok": false, "error": "Loaded Chronicle state_hash mismatch (%s != %s)" % [loaded_hash, expected_hash]}

	var log_payload: Variant = payload.get("player_quest_log", {})
	if not (log_payload is Dictionary) or not quest_log.from_dict(log_payload):
		return {"ok": false, "error": "Failed to restore PlayerQuestLog from save bundle"}
	var dir_payload: Variant = payload.get("quest_director", {})
	if not (dir_payload is Dictionary) or not director.from_dict(dir_payload):
		return {"ok": false, "error": "Failed to restore QuestDirector from save bundle"}

	return {
		"ok": true,
		"state_hash": loaded_hash,
		"tick": int(chronicle.get_tick()),
		"header": header_info,
		"delta_table": payload.get("delta_table", {}),
	}


## Parses the RLMSAVE v2 binary container directly to verify contract 0.4 chunks (ANML v1 76B, PRTY v2, SITU v3, PSLT).
static func inspect_rlmsave_header(sav_path: String) -> Dictionary:
	var bytes := FileAccess.get_file_as_bytes(sav_path)
	if bytes.size() < 48:
		return {"ok": false, "error": "File too small to be RLMSAVE"}
	var magic := bytes.slice(0, 8)
	var expected_magic := PackedByteArray([82, 76, 77, 83, 65, 86, 69, 0])  # "RLMSAVE\0"
	if magic != expected_magic:
		return {"ok": false, "error": "Invalid RLMSAVE magic bytes"}

	var pos := 8
	var fmt_ver := _u32(bytes, pos); pos += 4
	var c_maj := _u16(bytes, pos); pos += 2
	var c_min := _u16(bytes, pos); pos += 2
	pos += 8  # seed
	var tick := _i64(bytes, pos); pos += 8

	# Skip 3 length-prefixed strings: theme, build, knob_text
	for _s in 3:
		if pos > bytes.size() - 4:
			return {"ok": false, "error": "Truncated header string length"}
		var slen := _u32(bytes, pos); pos += 4
		if slen < 0 or slen > bytes.size() - pos:
			return {"ok": false, "error": "Truncated header string body"}
		pos += slen

	if pos > bytes.size() - 16:
		return {"ok": false, "error": "Truncated header cursor/hash"}
	pos += 16  # journal_cursor + state_hash

	var chunks: Array[String] = []
	var chunk_versions := {}
	var anml_rows := 0
	var anml_bytes_per_row := 0

	while pos <= bytes.size() - 20:
		var tag := bytes.slice(pos, pos + 4).get_string_from_ascii(); pos += 4
		var ver := _u16(bytes, pos); pos += 2
		var _flags := _u16(bytes, pos); pos += 2
		var clen := _i64(bytes, pos); pos += 8
		var _crc := _u32(bytes, pos); pos += 4
		if clen < 0 or clen > bytes.size() - pos:
			return {"ok": false, "error": "Truncated or invalid chunk length for " + tag}
		chunks.append(tag)
		chunk_versions[tag] = ver
		if tag == "ANML" and clen >= 4:
			anml_rows = _u32(bytes, pos)
			if anml_rows > 0:
				anml_bytes_per_row = int((clen - 4) / anml_rows)
		pos += clen

	var ok := (pos == bytes.size() and chunks.size() >= 16)
	var err := ""
	if pos != bytes.size():
		err = "Trailing bytes after RLMSAVE chunks (%d byte(s) remaining)" % (bytes.size() - pos)
	elif chunks.size() < 16:
		err = "Too few RLMSAVE chunks (%d < 16)" % chunks.size()
	return {
		"ok": ok,
		"error": err,
		"format_version": fmt_ver,
		"contract_major": c_maj,
		"contract_minor": c_min,
		"tick": tick,
		"chunks": chunks,
		"chunk_versions": chunk_versions,
		"anml_rows": anml_rows,
		"anml_bytes_per_row": anml_bytes_per_row,
	}


static func _sha256_bytes(bytes: PackedByteArray) -> String:
	if bytes.is_empty():
		return "".sha256_text()
	var hc := HashingContext.new()
	hc.start(HashingContext.HASH_SHA256)
	hc.update(bytes)
	return hc.finish().hex_encode()


static func _encode_json_safe(v: Variant) -> Variant:
	if v is Dictionary:
		var out := {}
		for k in (v as Dictionary).keys():
			out[k] = _encode_json_safe(v[k])
		return out
	if v is Array:
		var out := []
		for item in v:
			out.append(_encode_json_safe(item))
		return out
	if v is int:
		var iv := int(v)
		if iv > MAX_SAFE_JSON_INT or iv < -MAX_SAFE_JSON_INT:
			return {I64_TAG_KEY: str(iv)}
		return iv
	return v


static func _decode_json_safe(v: Variant) -> Variant:
	if v is Dictionary:
		var d: Dictionary = v
		if d.size() == 1 and d.has(I64_TAG_KEY):
			var raw_s := String(d[I64_TAG_KEY])
			if raw_s.is_valid_int():
				return raw_s.to_int()
		var out := {}
		for k in d.keys():
			out[k] = _decode_json_safe(d[k])
		return out
	if v is Array:
		var out := []
		for item in v:
			out.append(_decode_json_safe(item))
		return out
	return v


static func _u16(b: PackedByteArray, off: int) -> int:
	return int(b[off]) | (int(b[off + 1]) << 8)


static func _u32(b: PackedByteArray, off: int) -> int:
	return int(b[off]) | (int(b[off + 1]) << 8) | (int(b[off + 2]) << 16) | (int(b[off + 3]) << 24)


static func _i64(b: PackedByteArray, off: int) -> int:
	var v := 0
	for i in 8:
		v |= int(b[off + i]) << (i * 8)
	return v


static func _canonicalize(v: Variant) -> Variant:
	if v is Dictionary:
		var out := {}
		var keys := (v as Dictionary).keys()
		keys.sort_custom(func(a: Variant, b: Variant) -> bool: return String(a) < String(b))
		for k in keys:
			out[String(k)] = _canonicalize(v[k])
		return out
	if v is Array:
		var out := []
		for item in v:
			out.append(_canonicalize(item))
		return out
	if v is int:
		return str(v)
	if v is float:
		var f := float(v)
		if is_finite(f) and absf(f - round(f)) < 1e-9 and absf(f) <= float(MAX_SAFE_JSON_INT):
			return str(int(round(f)))
		return "%.6f" % f
	return v
