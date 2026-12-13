class_name PostM14Session
extends RefCounted
## Post-M14 Deep Living-World Systems Pack — Unified Session Coordinator (`game/post_m14/post_m14_session.gd`).
##
## Coordinates all 4 Post-M14 living-world pillars strictly per `slot: int` with ZERO player singletons:
##   1. `religion`:       ReligionMythsSim      (5-axis doctrines, Chronicle myths/legends, relics, schisms, heresy)
##   2. `mind_magic`:     MindMagicSim          (5 mental spells, M9CasterLawMorph legality, willpower saves, strain/backlash)
##   3. `epoch`:          EpochScrubber         (300-year live Chronicle KEYF keyframes, non-destructive scrub, divergence diff)
##   4. `culture_feudal`: CultureDriftVassalage (multi-gen culture drift + 3-tier Crown->Duke->Baron->Reeve vassalage)
##
## Wires cleanly onto canonical `CommandOps.register(...)`, `NoticeFeed`, `PlayerSlots`, and
## lossless `$i64` `export_state_dict()` / `import_state_dict()` (SHA-256 checksum + atomic rollback)
## round-tripped through real `SaveGame` Format-3 `.rlmsav` envelopes (`KEYF` + `PLYR` + `RSCH`).
## ZERO `to_dict`/`from_dict` helpers, ZERO `var_to_bytes`, ZERO raw RNG, ZERO raw keys.

const SCHEMA_FORMAT := "post_m14_world_session/1"
const MAX_SLOT := 254
const GAME_BUILD := "realmgdx-post-m14"

var world_seed: int = 1414
var world_id: String = ""
var current_tick: int = 1440

# Canonical Step 0 integrations
var slots: PlayerSlots
var notice_feed: NoticeFeed
var law_morph: M9CasterLawMorph

# The 4 Post-M14 pillars
var religion: ReligionMythsSim
var mind_magic: MindMagicSim
var epoch: EpochScrubber
var culture_feudal: CultureDriftVassalage

# Per-slot session metadata (strictly isolated: slot 0 vs slot 1)
var _slot_meta: Dictionary = {}  # int slot -> { "slot", "person_id", "name", "joined_tick" }


func _init(p_world_seed: int = 1414, deps: Dictionary = {}) -> void:
	world_seed = p_world_seed
	world_id = String(deps.get("world_id", "post14-%s" % RealmRng.to_hex64(p_world_seed)))
	slots = deps.get("slots", null) if deps.get("slots", null) != null else PlayerSlots.new()
	notice_feed = deps.get("notice_feed", null) if deps.get("notice_feed", null) != null else NoticeFeed.new(true)
	law_morph = deps.get("law_morph", null) if deps.get("law_morph", null) != null else M9CasterLawMorph.new()

	religion = ReligionMythsSim.new(world_seed, notice_feed)
	mind_magic = MindMagicSim.new(world_seed, law_morph, notice_feed)
	epoch = EpochScrubber.new(world_seed, notice_feed)
	culture_feudal = CultureDriftVassalage.new(world_seed, notice_feed)
	_sync_tick(current_tick)
	register_all_command_ops()


static func register_all_command_ops() -> bool:
	var ok1 := ReligionMythsSim.register_command_ops()
	var ok2 := MindMagicSim.register_command_ops()
	var ok3 := EpochScrubber.register_command_ops()
	var ok4 := CultureDriftVassalage.register_command_ops()
	return ok1 and ok2 and ok3 and ok4


static func all_command_ops() -> Array[StringName]:
	var out: Array[StringName] = []
	for d: Dictionary in [
		ReligionMythsSim.COMMAND_OPS,
		MindMagicSim.COMMAND_OPS,
		EpochScrubber.COMMAND_OPS,
		CultureDriftVassalage.COMMAND_OPS,
	]:
		for op: StringName in d.keys():
			out.append(op)
	return out


static func is_valid_slot(v: Variant) -> bool:
	return v is int and not (v is bool) and int(v) >= 0 and int(v) <= MAX_SLOT


func _sync_tick(t: int) -> void:
	current_tick = maxi(0, t)
	religion.current_tick = current_tick
	mind_magic.current_tick = current_tick
	epoch.current_tick = current_tick
	culture_feudal.current_tick = current_tick


func advance_ticks(delta_ticks: int) -> Dictionary:
	if delta_ticks < 0:
		return {"ok": false, "error": "negative_delta_ticks"}
	_sync_tick(current_tick + delta_ticks)
	return {"ok": true, "current_tick": current_tick}


# ==============================================================================
# MULTIPLAYER-READY SLOT LIFECYCLE (`PlayerSlots` + `NoticeFeed` + 4 PILLARS)
# ==============================================================================

func join_player(slot: int, display_name: String, opts: Dictionary = {}) -> Dictionary:
	if not is_valid_slot(slot):
		return {"ok": false, "error": "invalid_slot"}
	if _slot_meta.has(slot):
		return {"ok": false, "error": "slot_already_joined"}
	var clean_name := display_name.strip_edges()
	if clean_name.is_empty():
		return {"ok": false, "error": "empty_display_name"}

	var person_id := int(opts.get("person_id", (0x14 << 56) | (slot + 1)))
	slots.join(person_id, current_tick, slot)
	if notice_feed != null and NoticeFeed.is_valid_slot(slot) and not notice_feed.has_slot(slot):
		notice_feed.register_slot(slot)

	var r1 := religion.register_slot(slot)
	if not bool(r1["ok"]):
		slots.leave(slot)
		return r1
	var r2 := mind_magic.register_slot(slot, opts)
	if not bool(r2["ok"]):
		religion.unregister_slot(slot)
		slots.leave(slot)
		return r2
	var r3 := epoch.register_slot(slot)
	if not bool(r3["ok"]):
		religion.unregister_slot(slot)
		mind_magic.unregister_slot(slot)
		slots.leave(slot)
		return r3
	var r4 := culture_feudal.register_slot(slot)
	if not bool(r4["ok"]):
		religion.unregister_slot(slot)
		mind_magic.unregister_slot(slot)
		epoch.unregister_slot(slot)
		slots.leave(slot)
		return r4

	_slot_meta[slot] = {
		"slot": slot,
		"person_id": person_id,
		"name": clean_name,
		"joined_tick": current_tick,
	}
	return {"ok": true, "slot": slot, "person_id": person_id, "name": clean_name}


func leave_player(slot: int) -> Dictionary:
	if not _slot_meta.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	religion.unregister_slot(slot)
	mind_magic.unregister_slot(slot)
	epoch.unregister_slot(slot)
	culture_feudal.unregister_slot(slot)
	slots.leave(slot)
	_slot_meta.erase(slot)
	return {"ok": true, "slot": slot}


func active_slots() -> Array[int]:
	var out: Array[int] = []
	for k in _slot_meta.keys():
		out.append(int(k))
	out.sort()
	return out


func slot_hash(slot: int) -> String:
	if not _slot_meta.has(slot):
		return ""
	var m: Dictionary = _slot_meta[slot]
	return RealmRng.hash_variant({
		"meta": {
			"slot_i64": RealmRng.to_hex64(slot),
			"person_id_i64": RealmRng.to_hex64(int(m["person_id"])),
			"name": String(m["name"]),
			"joined_tick_i64": RealmRng.to_hex64(int(m["joined_tick"])),
		},
		"religion": religion.slot_hash(slot),
		"mind_magic": mind_magic.slot_hash(slot),
		"epoch": epoch.slot_hash(slot),
		"culture_feudal": culture_feudal.slot_hash(slot),
	})


# ==============================================================================
# UNIFIED CommandOps DISPATCH
# ==============================================================================

func execute_command(cmd: GameCommand) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_command"}
	var arg_err := CommandOps.check_args(cmd.op, cmd.args)
	if arg_err != "":
		return {"ok": false, "error": arg_err}
	if not _slot_meta.has(cmd.slot) or not slots.is_active(cmd.slot):
		return {"ok": false, "error": "unregistered_or_inactive_slot"}

	if ReligionMythsSim.COMMAND_OPS.has(cmd.op):
		return religion.execute_command(cmd)
	if MindMagicSim.COMMAND_OPS.has(cmd.op):
		return mind_magic.execute_command(cmd)
	if EpochScrubber.COMMAND_OPS.has(cmd.op):
		return epoch.execute_command(cmd)
	if CultureDriftVassalage.COMMAND_OPS.has(cmd.op):
		return culture_feudal.execute_command(cmd)
	return {"ok": false, "error": "unknown_post_m14_op:%s" % String(cmd.op)}


# ==============================================================================
# LOSSLESS $i64 STATE EXPORT / IMPORT (SHA-256 CHECKSUM + ATOMIC ROLLBACK)
# ==============================================================================

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict(false))


func export_state_dict(include_checksum: bool = true) -> Dictionary:
	var meta_out := {}
	for s: int in active_slots():
		var m: Dictionary = _slot_meta[s]
		meta_out[str(s)] = {
			"slot_i64": RealmRng.to_hex64(s),
			"person_id_i64": RealmRng.to_hex64(int(m["person_id"])),
			"name": String(m["name"]),
			"joined_tick_i64": RealmRng.to_hex64(int(m["joined_tick"])),
		}

	var body := {
		"format": SCHEMA_FORMAT,
		"world_seed_i64": RealmRng.to_hex64(world_seed),
		"world_id": world_id,
		"current_tick_i64": RealmRng.to_hex64(current_tick),
		"slots": meta_out,
		"religion": religion.export_state_dict(true),
		"mind_magic": mind_magic.export_state_dict(true),
		"epoch": epoch.export_state_dict(true),
		"culture_feudal": culture_feudal.export_state_dict(true),
	}
	if include_checksum:
		body["checksum_sha256"] = RealmRng.hash_variant(body)
	return body


func import_state_dict(snap: Variant, require_checksum: bool = true) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "snapshot_not_dict"}
	var d: Dictionary = (snap as Dictionary).duplicate(true)
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_post_m14_session_format"}

	if require_checksum:
		var got_chk: Variant = d.get("checksum_sha256", null)
		if not (got_chk is String):
			return {"ok": false, "error": "missing_checksum"}
		var no_chk := d.duplicate(true)
		no_chk.erase("checksum_sha256")
		if String(got_chk) != RealmRng.hash_variant(no_chk):
			return {"ok": false, "error": "checksum_mismatch"}

	var p_seed := RealmRng.from_hex64(d.get("world_seed_i64", null))
	var p_tick := RealmRng.from_hex64(d.get("current_tick_i64", null))
	if not bool(p_seed["ok"]) or not bool(p_tick["ok"]) or int(p_tick["value"]) < 0:
		return {"ok": false, "error": "invalid_session_header_hex64"}

	if not (d.get("slots") is Dictionary):
		return {"ok": false, "error": "missing_slots"}

	var new_meta: Dictionary = {}
	var staged_slots := PlayerSlots.new()
	for sk in (d["slots"] as Dictionary).keys():
		var sks := String(sk)
		if not sks.is_valid_int():
			return {"ok": false, "error": "invalid_slot_key"}
		var s := sks.to_int()
		if not is_valid_slot(s):
			return {"ok": false, "error": "slot_out_of_range"}
		var md: Dictionary = (d["slots"] as Dictionary)[sk]
		var p_sh := RealmRng.from_hex64(md.get("slot_i64", null))
		var p_ph := RealmRng.from_hex64(md.get("person_id_i64", null))
		var p_jh := RealmRng.from_hex64(md.get("joined_tick_i64", null))
		if not (bool(p_sh["ok"]) and int(p_sh["value"]) == s and bool(p_ph["ok"]) and bool(p_jh["ok"])):
			return {"ok": false, "error": "slot_meta_hex_mismatch"}
		var pid := int(p_ph["value"])
		var jtick := int(p_jh["value"])
		new_meta[s] = {
			"slot": s,
			"person_id": pid,
			"name": String(md.get("name", "")),
			"joined_tick": jtick,
		}
		staged_slots.join(pid, jtick, s)

	# Atomic staging into brand-new module instances so ANY error leaves live state 100% untouched!
	var new_seed := int(p_seed["value"])
	var tmp_rel := ReligionMythsSim.new(new_seed, notice_feed)
	var r1 := tmp_rel.import_state_dict(d.get("religion", null), require_checksum)
	if not bool(r1["ok"]):
		return {"ok": false, "error": "religion:" + String(r1["error"])}

	var tmp_mind := MindMagicSim.new(new_seed, law_morph, notice_feed)
	var r2 := tmp_mind.import_state_dict(d.get("mind_magic", null), require_checksum)
	if not bool(r2["ok"]):
		return {"ok": false, "error": "mind_magic:" + String(r2["error"])}

	var tmp_epoch := EpochScrubber.new(new_seed, notice_feed)
	var r3 := tmp_epoch.import_state_dict(d.get("epoch", null), require_checksum)
	if not bool(r3["ok"]):
		return {"ok": false, "error": "epoch:" + String(r3["error"])}

	var tmp_cf := CultureDriftVassalage.new(new_seed, notice_feed)
	var r4 := tmp_cf.import_state_dict(d.get("culture_feudal", null), require_checksum)
	if not bool(r4["ok"]):
		return {"ok": false, "error": "culture_feudal:" + String(r4["error"])}

	# Commit staged instances atomically
	world_seed = new_seed
	world_id = String(d.get("world_id", world_id))
	current_tick = int(p_tick["value"])
	slots = staged_slots
	_slot_meta = new_meta
	religion = tmp_rel
	mind_magic = tmp_mind
	epoch = tmp_epoch
	culture_feudal = tmp_cf
	for s: int in active_slots():
		if notice_feed != null and NoticeFeed.is_valid_slot(s) and not notice_feed.has_slot(s):
			notice_feed.register_slot(s)
	return {"ok": true, "error": ""}


# ==============================================================================
# REAL SaveGame FORMAT-3 `.rlmsav` ROUND-TRIP (KEYF + PLYR + RSCH + END_)
# ==============================================================================

func save_to_rlmsav(path: String, opts: Dictionary = {}) -> Dictionary:
	var slot_list := active_slots()
	var slot_count := 1
	for s: int in slot_list:
		slot_count = maxi(slot_count, s + 1)

	var header := {
		"world_seed": world_seed,
		"tick": current_tick,
		"theme_id": String(opts.get("theme_id", "fantasy")),
		"registry_hash": 0,
		"game_build": GAME_BUILD,
		"schema_version": 2,
		"knob_table": "",
		"journal_cursor": 0,
		"player_slot_count": slot_count,
		"save_kind": int(opts.get("save_kind", SaveGame.SAVE_KIND_MANUAL)),
		"ironman": 0,
		"label": String(opts.get("label", "post_m14_world_systems")),
		"world_id": world_id,
	}

	var plyr_secs: Array = []
	for s: int in slot_list:
		var sobj := {
			"post_m14_slot_hash": slot_hash(s),
		}
		if notice_feed != null and notice_feed.has_slot(s):
			sobj["notice_feed"] = notice_feed.to_dict(s)
		plyr_secs.append(SaveGame.slot_section(s, sobj))

	var chunks: Array = [
		SaveGame.make_chunk("KNOB", PackedByteArray([0, 0, 0, 0])),
		SaveGame.make_chunk("PSLT", SaveGame.pslt_payload(slot_list if not slot_list.is_empty() else [0])),
		SaveGame.make_json_chunk("KEYF", epoch.export_keyf_chunk_dict()),
	]
	if not plyr_secs.is_empty():
		chunks.append(SaveGame.make_sectioned_chunk("PLYR", plyr_secs))
	chunks.append(SaveGame.make_json_chunk("RSCH", {"post_m14_session": export_state_dict(true)}))

	chunks.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return SaveGame.chunk_order(String(a["tag"])) < SaveGame.chunk_order(String(b["tag"]))
	)

	var built := SaveGame.build_envelope(header, chunks)
	if not bool(built["ok"]):
		return built
	var wr := SaveGame.atomic_write(path, built["bytes"], bool(opts.get("keep_backup", false)))
	if not bool(wr["ok"]):
		return wr
	return {"ok": true, "path": path, "bytes": (built["bytes"] as PackedByteArray).size()}


func load_from_rlmsav(path: String) -> Dictionary:
	var val := SaveGame.validate_file(path)
	if not bool(val["ok"]):
		return val
	var bytes := FileAccess.get_file_as_bytes(path)
	var env_res := SaveGame.read_envelope(bytes)
	if not bool(env_res["ok"]):
		return env_res

	var env: Dictionary = env_res["envelope"]
	var chunks_by_tag: Dictionary = env.get("chunks_by_tag", {})
	if not chunks_by_tag.has("RSCH"):
		return {"ok": false, "error": "missing_rsch_chunk"}

	var rsch_chunk: Dictionary = chunks_by_tag["RSCH"]
	var rsch_json: Variant = rsch_chunk.get("json", null)
	if not (rsch_json is Dictionary) or not (rsch_json as Dictionary).has("post_m14_session"):
		return {"ok": false, "error": "missing_post_m14_session_payload"}

	# Verify KEYF chunk integrity if present
	if chunks_by_tag.has("KEYF"):
		var keyf_json: Variant = (chunks_by_tag["KEYF"] as Dictionary).get("json", null)
		if not (keyf_json is Dictionary) or String((keyf_json as Dictionary).get("format", "")) != EpochScrubber.KEYF_CHUNK_FORMAT:
			return {"ok": false, "error": "invalid_keyf_chunk"}
		var kchk := String((keyf_json as Dictionary).get("checksum_sha256", ""))
		var kno := (keyf_json as Dictionary).duplicate(true)
		kno.erase("checksum_sha256")
		if kchk == "" or kchk != RealmRng.hash_variant(kno):
			return {"ok": false, "error": "keyf_checksum_mismatch"}

	# Stage NoticeFeed restore before committing session so load is fully atomic!
	var staged_feed := notice_feed.clone_empty() if notice_feed != null else NoticeFeed.new(true)
	if chunks_by_tag.has("PLYR"):
		var dsecs: Dictionary = (chunks_by_tag["PLYR"] as Dictionary).get("decoded_sections", {})
		for sk in dsecs.keys():
			var sks := String(sk)
			if not sks.is_valid_int():
				return {"ok": false, "error": "invalid_plyr_slot_key"}
			var s := sks.to_int()
			var sobj: Dictionary = dsecs[sk]
			if sobj.has("notice_feed"):
				var nres := staged_feed.from_dict(s, sobj["notice_feed"])
				if not bool(nres["ok"]):
					return nres

	var imp := import_state_dict((rsch_json as Dictionary)["post_m14_session"], true)
	if not bool(imp["ok"]):
		return imp

	notice_feed = staged_feed
	religion.notice_feed = notice_feed
	mind_magic.notice_feed = notice_feed
	epoch.notice_feed = notice_feed
	culture_feudal.notice_feed = notice_feed
	for s: int in active_slots():
		if not notice_feed.has_slot(s):
			notice_feed.register_slot(s)

	return {
		"ok": true,
		"format_version": int(env.get("format_version", 0)),
		"chunks_loaded": chunks_by_tag.keys(),
		"state_hash": state_hash(),
	}
