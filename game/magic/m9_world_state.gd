class_name M9WorldState
extends RefCounted
## Unified M9 Magic, Directional Combat, Armour-as-Materials, Law/Morphology & Alchemy/Forge Coordinator
## (native in `game/`, strictly `MULTIPLAYER_READY.md` per-slot isolated, ZERO player singletons).
##
## Coordinates all 5 M9 subsystems per `slot: int`:
##   - `spell_composer: M9SpellComposer`
##   - `armour: M9ArmourMaterials`
##   - `combat: M9DirectionalCombat`
##   - `caster_law_morph: M9CasterLawMorph`
##   - `alchemy_forge: M9AlchemyForge` (backed by canonical `ItemLedger` & `CraftProfile`)
##
## Integrates natively with `GameSession` + `SaveGame` Format-3 (`BUBL`/`MATR` section + `LDGR` chunk)
## via lossless `$i64` canonical JSON (`RealmRng`) and atomic rollback-safe snapshot loading!

const SCHEMA_FORMAT := "m9_world_state/2"
const MAX_SLOT := 254

var world_seed: int = 909
var current_tick: int = 0

var matter_registry: MatterRegistry
var craft_data: CraftingData
var item_ledger: ItemLedger

var spell_composer: M9SpellComposer
var armour: M9ArmourMaterials
var combat: M9DirectionalCombat
var caster_law_morph: M9CasterLawMorph
var alchemy_forge: M9AlchemyForge

var _slot_meta: Dictionary = {}  # int slot -> { "slot", "person_id", "name", "joined_tick" }


func _init(
	p_world_seed: int = 909,
	p_matter_registry: MatterRegistry = null,
	p_craft_data: CraftingData = null,
	p_item_ledger: ItemLedger = null
) -> void:
	world_seed = p_world_seed
	matter_registry = p_matter_registry if p_matter_registry != null else MatterRegistry.new().load_all()
	craft_data = p_craft_data if p_craft_data != null else CraftingData.new()
	item_ledger = p_item_ledger if p_item_ledger != null else ItemLedger.new(craft_data, world_seed)

	spell_composer = M9SpellComposer.new(world_seed)
	armour = M9ArmourMaterials.new(matter_registry)
	combat = M9DirectionalCombat.new(world_seed)
	caster_law_morph = M9CasterLawMorph.new()
	alchemy_forge = M9AlchemyForge.new(craft_data, item_ledger, world_seed)


# ------------------------------------------------------------------ GameSession Subsystem Hooks (SaveGame Format-3)

func save_chunk_tag() -> String:
	return "BUBL"


func save_section_tag() -> String:
	return "MATR"


func on_join_slot(slot: int, person_id: int, tick: int) -> void:
	current_tick = maxi(current_tick, tick)
	spell_composer.current_tick = current_tick
	if not _slot_meta.has(slot):
		join_player(slot, "Slot_%d" % slot, {"person_id": person_id})
	else:
		(_slot_meta[slot] as Dictionary)["person_id"] = person_id


func on_leave_slot(slot: int) -> void:
	if _slot_meta.has(slot):
		leave_player(slot)


# ------------------------------------------------------------------ Audio & Knob Integration

func attach_sound_bank(bank: SoundBank) -> void:
	combat.attach_sound_bank(bank)
	spell_composer.attach_sound_bank(bank)


func attach_audio_bridge(bridge: WorldAudioBridge) -> void:
	combat.attach_audio_bridge(bridge)
	spell_composer.attach_audio_bridge(bridge)


func detach_audio() -> void:
	combat.detach_audio()
	spell_composer.detach_audio()


func apply_knobs(cfg: Dictionary) -> Dictionary:
	var r1 := spell_composer.configure(cfg)
	if not bool(r1["ok"]):
		return r1
	spell_composer.apply_knobs(cfg)
	var r2 := caster_law_morph.apply_knobs(cfg)
	if not bool(r2["ok"]):
		return r2
	var r3 := alchemy_forge.apply_knobs(cfg)
	if not bool(r3["ok"]):
		return r3
	if item_ledger != null:
		item_ledger.apply_knobs(cfg)
	if armour != null:
		armour.apply_knobs(cfg)
	if cfg.has("combat.style"):
		var style := String(cfg["combat.style"]).strip_edges().to_lower()
		if style in M9DirectionalCombat.VALID_STYLES:
			for s: int in active_slots():
				combat.set_combat_style(s, style)
	return {"ok": true}


# ------------------------------------------------------------------ Slot Lifecycle (Atomic Join / Leave)

static func is_valid_slot(v: Variant) -> bool:
	return v is int and not (v is bool) and int(v) >= 0 and int(v) <= MAX_SLOT


static func _parse_slot_key(k: Variant) -> Dictionary:
	if k is int and not (k is bool):
		var iv := int(k)
		return {"ok": iv >= 0 and iv <= MAX_SLOT, "slot": iv}
	if k is String or k is StringName:
		var s := String(k).strip_edges()
		if s.is_valid_int():
			var iv := s.to_int()
			return {"ok": iv >= 0 and iv <= MAX_SLOT, "slot": iv}
	return {"ok": false, "slot": -1}


func join_player(slot: int, display_name: String, opts: Dictionary = {}) -> Dictionary:
	if not is_valid_slot(slot):
		return {"ok": false, "error": "invalid_slot"}
	if _slot_meta.has(slot):
		return {"ok": false, "error": "slot_already_joined"}
	if display_name.strip_edges() == "":
		return {"ok": false, "error": "empty_display_name"}

	var weapon_id := String(opts.get("weapon_id", "wpn.blade.arming"))
	if not combat.weapons.has(weapon_id):
		return {"ok": false, "error": "unknown_weapon", "weapon_id": weapon_id}

	var r_sp := spell_composer.register_slot(slot, opts)
	if not bool(r_sp["ok"]):
		return r_sp
	var r_ar := armour.register_slot(slot)
	if not bool(r_ar["ok"]):
		spell_composer.unregister_slot(slot)
		return r_ar
	var r_mo := caster_law_morph.register_slot(slot)
	if not bool(r_mo["ok"]):
		spell_composer.unregister_slot(slot)
		armour.unregister_slot(slot)
		return r_mo
	var r_cb := combat.register_slot(slot, opts)
	if not bool(r_cb["ok"]):
		spell_composer.unregister_slot(slot)
		armour.unregister_slot(slot)
		caster_law_morph.unregister_slot(slot)
		return r_cb
	var alch_opts := opts.duplicate(true)
	alch_opts["name"] = display_name
	var r_al := alchemy_forge.register_slot(slot, alch_opts)
	if not bool(r_al["ok"]):
		spell_composer.unregister_slot(slot)
		armour.unregister_slot(slot)
		caster_law_morph.unregister_slot(slot)
		combat.unregister_slot(slot)
		return r_al

	var person_id := int(opts.get("person_id", 1000 + slot))
	_slot_meta[slot] = {
		"slot": slot,
		"person_id": person_id,
		"name": display_name,
		"joined_tick": current_tick,
	}
	return {"ok": true, "slot": slot, "person_id": person_id, "name": display_name}


func leave_player(slot: int) -> Dictionary:
	if not _slot_meta.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	spell_composer.unregister_slot(slot)
	armour.unregister_slot(slot)
	caster_law_morph.unregister_slot(slot)
	combat.unregister_slot(slot)
	alchemy_forge.unregister_slot(slot)
	_slot_meta.erase(slot)
	return {"ok": true, "slot": slot}


func active_slots() -> Array[int]:
	var out: Array[int] = []
	for k in _slot_meta:
		out.append(int(k))
	out.sort()
	return out


func advance_ticks(delta_ticks: Variant) -> Dictionary:
	if not (delta_ticks is int) or (delta_ticks is bool) or int(delta_ticks) < 0:
		return {"ok": false, "error": "invalid_delta_ticks"}
	var dt := int(delta_ticks)
	if current_tick > RealmRng.INT64_MAX - dt:
		return {"ok": false, "error": "tick_overflow"}
	current_tick += dt
	spell_composer.current_tick = current_tick
	return {"ok": true, "current_tick": current_tick}


## Casts a spell onto a live MatterArena AND feeds the cast deed directly into morphology!
func cast_and_record(
	slot: int,
	arena: M9SpellComposer.MatterArena,
	recipe: Dictionary,
	origin_cell: Vector3,
	aim_dir: Vector3 = Vector3(1.0, 0.0, 0.0),
	opts: Dictionary = {}
) -> Dictionary:
	var res := spell_composer.cast_spell(slot, arena, recipe, origin_cell, aim_dir, opts)
	if bool(res["ok"]):
		caster_law_morph.record_spell_deed(slot, String(res["substance"]), bool(recipe.get("profane", false)), 1)
	return res


# ------------------------------------------------------------------ Deterministic Hashing & Lossless $i64 Persistence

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
		"magic": spell_composer.slot_hash(slot),
		"armour": armour.slot_hash(slot),
		"caster_law_morph": caster_law_morph.slot_hash(slot),
		"combat": combat.slot_hash(slot),
		"alchemy_forge": alchemy_forge.slot_hash(slot),
	})


func state_hash() -> String:
	return RealmRng.hash_variant(to_dict(false))


func export_chunk_dict() -> Dictionary:
	return to_dict(true)


func import_chunk_dict(snap: Variant) -> Dictionary:
	return from_dict(snap, true)


func to_dict(include_checksum := true) -> Dictionary:
	if spell_composer != null:
		spell_composer.current_tick = current_tick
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
		"current_tick_i64": RealmRng.to_hex64(current_tick),
		"slots": meta_out,
		"spell_composer": spell_composer.to_dict(),
		"armour": armour.to_dict(),
		"caster_law_morph": caster_law_morph.to_dict(),
		"combat": combat.to_dict(),
		"alchemy_forge": alchemy_forge.to_dict(),
	}
	if include_checksum:
		body["checksum_sha256"] = RealmRng.hash_variant(body)
	return body


func save_json() -> String:
	return RealmRng.canonical_json(to_dict(true))


func load_json(json_str: Variant) -> Dictionary:
	if not (json_str is String) or String(json_str).strip_edges().is_empty():
		return {"ok": false, "error": "empty_or_non_string_json"}
	var parsed := RealmRng.parse_json_safe(String(json_str))
	if not bool(parsed["ok"]):
		return {"ok": false, "error": "malformed_json:" + String(parsed["error"])}
	return from_dict(parsed["value"], true)


## Atomic, rollback-safe snapshot loader: validates SHA-256 checksum & every subsystem before committing!
func from_dict(snap: Variant, require_checksum := true) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "snapshot_not_dict"}
	var d: Dictionary = (snap as Dictionary).duplicate(true)
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_world_format"}

	if require_checksum:
		var got_chk: Variant = d.get("checksum_sha256", null)
		if not (got_chk is String):
			return {"ok": false, "error": "missing_checksum"}
		var body_no_chk := d.duplicate(true)
		body_no_chk.erase("checksum_sha256")
		var expected_chk := RealmRng.hash_variant(body_no_chk)
		if String(got_chk) != expected_chk:
			return {"ok": false, "error": "checksum_mismatch"}

	var p_seed := RealmRng.from_hex64(d.get("world_seed_i64", null))
	var p_tick := RealmRng.from_hex64(d.get("current_tick_i64", null))
	if not bool(p_seed["ok"]) or not bool(p_tick["ok"]):
		return {"ok": false, "error": "invalid_world_hex64"}
	if int(p_tick["value"]) < 0:
		return {"ok": false, "error": "negative_world_tick"}
	if not (d.get("slots", null) is Dictionary):
		return {"ok": false, "error": "missing_slots"}

	var new_meta := {}
	for k in (d["slots"] as Dictionary):
		var pk := _parse_slot_key(k)
		if not bool(pk["ok"]):
			return {"ok": false, "error": "invalid_slot_key"}
		var mv: Variant = (d["slots"] as Dictionary)[k]
		if not (mv is Dictionary):
			return {"ok": false, "error": "slot_meta_not_dict"}
		var md: Dictionary = mv
		var slot_i := int(pk["slot"])
		var p_shex := RealmRng.from_hex64(md.get("slot_i64", null))
		var p_phex := RealmRng.from_hex64(md.get("person_id_i64", null))
		var p_jhex := RealmRng.from_hex64(md.get("joined_tick_i64", null))
		if not bool(p_shex["ok"]) or int(p_shex["value"]) != slot_i or not bool(p_phex["ok"]) or not bool(p_jhex["ok"]):
			return {"ok": false, "error": "slot_meta_hex_mismatch"}
		if not (md.get("name", null) is String) or String(md["name"]).strip_edges().is_empty():
			return {"ok": false, "error": "invalid_slot_name"}
		new_meta[slot_i] = {
			"slot": slot_i,
			"person_id": int(p_phex["value"]),
			"name": String(md["name"]),
			"joined_tick": int(p_jhex["value"]),
		}

	# Stage into fresh instances so ANY validation error leaves live state 100% untouched!
	var tmp_sp := M9SpellComposer.new(int(p_seed["value"]))
	var r1 := tmp_sp.from_dict(d.get("spell_composer", null))
	if not bool(r1["ok"]):
		return {"ok": false, "error": "spell_composer:" + String(r1["error"])}
	if tmp_sp.world_seed != int(p_seed["value"]) or tmp_sp.current_tick != int(p_tick["value"]):
		return {"ok": false, "error": "spell_composer_header_mismatch"}

	var tmp_ar := M9ArmourMaterials.new(matter_registry)
	var r2 := tmp_ar.from_dict(d.get("armour", null))
	if not bool(r2["ok"]):
		return {"ok": false, "error": "armour:" + String(r2["error"])}

	var tmp_mo := M9CasterLawMorph.new()
	var r3 := tmp_mo.from_dict(d.get("caster_law_morph", null))
	if not bool(r3["ok"]):
		return {"ok": false, "error": "caster_law_morph:" + String(r3["error"])}

	var tmp_cb := M9DirectionalCombat.new(int(p_seed["value"]))
	var r4 := tmp_cb.from_dict(d.get("combat", null))
	if not bool(r4["ok"]):
		return {"ok": false, "error": "combat:" + String(r4["error"])}

	var tmp_al := M9AlchemyForge.new(craft_data, item_ledger, int(p_seed["value"]))
	var r5 := tmp_al.from_dict(d.get("alchemy_forge", null))
	if not bool(r5["ok"]):
		return {"ok": false, "error": "alchemy_forge:" + String(r5["error"])}

	var expected_slots: Array[int] = []
	for s in new_meta:
		expected_slots.append(int(s))
	expected_slots.sort()
	if (
		tmp_sp.active_slots() != expected_slots
		or tmp_ar.active_slots() != expected_slots
		or tmp_mo.active_slots() != expected_slots
		or tmp_cb.active_slots() != expected_slots
		or tmp_al.active_slots() != expected_slots
	):
		return {"ok": false, "error": "slot_set_mismatch_across_subsystems"}

	# Preserve any attached audio handles across commit
	var prev_sb := combat.sound_bank
	var prev_ab := combat.audio_bridge

	world_seed = int(p_seed["value"])
	current_tick = int(p_tick["value"])
	_slot_meta = new_meta
	spell_composer = tmp_sp
	armour = tmp_ar
	caster_law_morph = tmp_mo
	combat = tmp_cb
	alchemy_forge = tmp_al
	if prev_sb != null:
		attach_sound_bank(prev_sb)
	if prev_ab != null:
		attach_audio_bridge(prev_ab)

	return {"ok": true, "world_seed": world_seed, "current_tick": current_tick, "slots": expected_slots.size()}
