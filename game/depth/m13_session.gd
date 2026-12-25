class_name M13Session
extends RefCounted
## M13 Depth & Breadth — Unified Per-Slot Session Coordinator (native in `game/depth/`).
## Coordinates all 4 M13 depth modules per `slot: int` with zero player singletons:
##   - `mounted`: MountedCombatSim (mount gear, couched lance, directional swings, rearing & unhorsing)
##   - `naval`: SailingNavalSim (voxel longship/cog hulls, wind-angle sailing, naval combat & stations)
##   - `crafts`: EnchantingReservedCrafts (enchanting + 6 reserved crafts + NPC commissions -> ItemLedger)
##   - `civic_mod`: LordElectionModding (lord play, elections, free voxel building VOXD, sandboxed ModManifest)
##
## Wires cleanly onto canonical `CommandOps.register(...)`, `NoticeFeed`, `SoundBank`, `GameSession`,
## and lossless `$i64` `export_state_dict()` / `import_state_dict()` verified through real `SaveGame`
## Format-3 `.rlmsav` round-trips (ZERO `var_to_bytes`/`store_var`, ZERO raw RNG, ZERO raw keys).

const SCHEMA_FORMAT := "m13_depth_session/1"
const MAX_SLOT := 254

var world_seed: int = 1313
var current_tick: int = 1440

# Shared canonical dependencies
var craft_data: CraftingData
var item_ledger: ItemLedger
var armour: M9ArmourMaterials
var combat: M9DirectionalCombat
var spell_composer: M9SpellComposer
var travel: TravelSim = null
var notables: NotablesV2Sim = null
var political: PoliticalActions = null
var notice_feed: NoticeFeed = null
var sound_bank: SoundBank = null

# Owned M13 Depth modules
var mounted: MountedCombatSim
var naval: SailingNavalSim
var crafts: EnchantingReservedCrafts
var civic_mod: LordElectionModding

var audio_cue_log: Array[Dictionary] = []
var notice_log: Array[Dictionary] = []

var _slot_meta: Dictionary = {}  # int slot -> { "slot", "person_id", "name", "joined_tick" }
var _cue_seq: Dictionary = {}    # int slot -> int
var _notice_seq: int = 1


func _init(p_world_seed: int = 1313, deps: Dictionary = {}) -> void:
	world_seed = p_world_seed
	craft_data = deps.get("craft_data", null) if deps.get("craft_data", null) != null else CraftingData.new()
	item_ledger = deps.get("item_ledger", null) if deps.get("item_ledger", null) != null else ItemLedger.new(craft_data, world_seed, 100, current_tick)
	armour = deps.get("armour", null) if deps.get("armour", null) != null else M9ArmourMaterials.new()
	combat = deps.get("combat", null) if deps.get("combat", null) != null else M9DirectionalCombat.new(world_seed)
	spell_composer = deps.get("spell_composer", null) if deps.get("spell_composer", null) != null else M9SpellComposer.new(world_seed)
	travel = deps.get("travel", null)
	notables = deps.get("notables", null)
	political = deps.get("political", null)
	notice_feed = deps.get("notice_feed", null)
	sound_bank = deps.get("sound_bank", null)

	mounted = MountedCombatSim.new(world_seed, armour, combat, travel)
	naval = SailingNavalSim.new(world_seed)
	crafts = EnchantingReservedCrafts.new(world_seed, craft_data, item_ledger, spell_composer)
	civic_mod = LordElectionModding.new(world_seed, notables, political)
	register_all_command_ops()


static func register_all_command_ops() -> void:
	MountedCombatSim.register_command_ops()
	SailingNavalSim.register_command_ops()
	EnchantingReservedCrafts.register_command_ops()
	LordElectionModding.register_command_ops()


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


# ==============================================================================
# ATTACHMENTS (NoticeFeed, SoundBank, TravelSim, NotablesV2Sim)
# ==============================================================================

func attach_notice_feed(feed: NoticeFeed) -> void:
	notice_feed = feed
	for s: int in active_slots():
		if feed != null and NoticeFeed.is_valid_slot(s) and not feed.has_slot(s):
			feed.register_slot(s)


func attach_sound_bank(bank: SoundBank) -> void:
	sound_bank = bank
	if combat != null:
		combat.attach_sound_bank(bank)
	if spell_composer != null:
		spell_composer.attach_sound_bank(bank)


func detach_audio() -> void:
	sound_bank = null
	if combat != null:
		combat.detach_audio()
	if spell_composer != null:
		spell_composer.detach_audio()


func bind_notables(p_notables: NotablesV2Sim, p_political: PoliticalActions = null) -> void:
	notables = p_notables
	political = p_political
	civic_mod.notables_sim = p_notables
	civic_mod.political_actions = p_political


func bind_travel(p_travel: TravelSim) -> void:
	travel = p_travel
	mounted.travel_ref = p_travel


# ==============================================================================
# GameSession SUBSYSTEM HOOKS & ATOMIC SLOT LIFECYCLE
# ==============================================================================

func save_chunk_tag() -> String:
	return "VOXD"


func on_join_slot(slot: int, person_id: int, tick: int) -> void:
	current_tick = maxi(current_tick, tick)
	mounted.current_tick = maxi(mounted.current_tick, current_tick)
	naval.current_tick = maxi(naval.current_tick, current_tick)
	crafts.current_tick = maxi(crafts.current_tick, current_tick)
	civic_mod.current_tick = maxi(civic_mod.current_tick, current_tick)
	if not _slot_meta.has(slot):
		join_player(slot, "Slot_%d" % slot, {"person_id": person_id})
	else:
		(_slot_meta[slot] as Dictionary)["person_id"] = person_id


func on_leave_slot(slot: int) -> void:
	if _slot_meta.has(slot):
		leave_player(slot)


func join_player(slot: int, display_name: String, opts: Dictionary = {}) -> Dictionary:
	if not is_valid_slot(slot):
		return {"ok": false, "error": "invalid_slot"}
	if _slot_meta.has(slot):
		return {"ok": false, "error": "slot_already_joined"}
	var clean_name := display_name.strip_edges()
	if clean_name.is_empty():
		return {"ok": false, "error": "empty_display_name"}

	var merged := opts.duplicate(true)
	merged["name"] = clean_name
	var person_id := int(merged.get("person_id", 13000 + slot))
	merged["person_id"] = person_id

	if not armour.has_slot(slot):
		armour.register_slot(slot)
	if not combat.has_slot(slot):
		combat.register_slot(slot, merged)
	if not spell_composer.has_slot(slot):
		spell_composer.register_slot(slot, merged)

	var r1 := mounted.register_slot(slot, merged)
	if not bool(r1["ok"]):
		return r1
	var r2 := naval.register_slot(slot)
	if not bool(r2["ok"]):
		mounted.unregister_slot(slot)
		return r2
	var r3 := crafts.register_slot(slot, merged)
	if not bool(r3["ok"]):
		mounted.unregister_slot(slot)
		naval.unregister_slot(slot)
		return r3
	var r4 := civic_mod.register_slot(slot, merged)
	if not bool(r4["ok"]):
		mounted.unregister_slot(slot)
		naval.unregister_slot(slot)
		crafts.unregister_slot(slot)
		return r4

	if notice_feed != null and NoticeFeed.is_valid_slot(slot) and not notice_feed.has_slot(slot):
		notice_feed.register_slot(slot)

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
	mounted.unregister_slot(slot)
	naval.unregister_slot(slot)
	crafts.unregister_slot(slot)
	civic_mod.unregister_slot(slot)
	_slot_meta.erase(slot)
	return {"ok": true, "slot": slot}


func active_slots() -> Array[int]:
	var out: Array[int] = []
	for k in _slot_meta:
		out.append(int(k))
	out.sort()
	return out


func advance_ticks(delta_ticks: int, chronicle_obj: Object = null) -> Dictionary:
	if delta_ticks < 0:
		return {"ok": false, "error": "negative_delta_ticks"}
	var cr := crafts.advance_chronicle_ticks(delta_ticks, chronicle_obj)
	if not bool(cr["ok"]):
		return cr
	current_tick = int(cr["current_tick"])
	mounted.current_tick = maxi(mounted.current_tick, current_tick)
	naval.current_tick = maxi(naval.current_tick, current_tick)
	civic_mod.current_tick = maxi(civic_mod.current_tick, current_tick)
	return {"ok": true, "current_tick": current_tick}


# ==============================================================================
# UNIFIED CommandOps DISPATCH + NoticeFeed + SoundBank CUES
# ==============================================================================

func execute_command(cmd: GameCommand, ctx: Dictionary = {}) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_command"}
	var err := CommandOps.check_args(cmd.op, cmd.args)
	if err != "":
		return {"ok": false, "error": err}
	if not _slot_meta.has(cmd.slot):
		return {"ok": false, "error": "unregistered_slot"}

	var op_s := String(cmd.op)
	var res: Dictionary
	var cue := &""
	var notice_text := ""
	var settle_id := int(ctx.get("settlement_id", cmd.args.get("settlement_id", 1)))

	if op_s in ["m13_equip_mount_gear", "m13_mount_accelerate", "m13_couch_lance", "m13_lance_strike", "m13_mounted_swing", "m13_calm_mount"]:
		res = mounted.execute_command(cmd, ctx.get("armour", armour), int(ctx.get("defender_armour_slot", -1)))
		if bool(res.get("ok", false)):
			cue = &"clang_metal" if op_s in ["m13_lance_strike", "m13_mounted_swing"] else &"ui_click"
			if op_s == "m13_lance_strike":
				notice_text = "Couched lance impact at %.1f m/s (%.1f dmg)" % [float(res["impact_speed_mps"]), float(res["final_damage"])]
	elif op_s in ["m13_ship_launch", "m13_ship_station", "m13_ship_helm", "m13_ship_tack", "m13_ship_ram", "m13_ship_grapple", "m13_ship_firepot", "m13_ship_bail"]:
		res = naval.execute_command(cmd, ctx.get("arena", null))
		if bool(res.get("ok", false)):
			cue = &"wood_creak" if op_s in ["m13_ship_launch", "m13_ship_tack"] else &"clang_metal"
			if op_s == "m13_ship_ram":
				notice_text = "Hull rammed: %.1f dmg (%d leaks opened)" % [float(res["hull_damage"]), int(res["leaks_opened"])]
			elif op_s == "m13_ship_firepot":
				notice_text = "Fire-pot ignited enemy deck (intensity %.0f)" % float(res["deck_fire_intensity"])
	elif op_s in ["m13_enchant_item", "m13_discharge_enchant", "m13_craft_reserved", "m13_place_commission", "m13_collect_commission"]:
		res = crafts.execute_command(cmd)
		if bool(res.get("ok", false)):
			cue = &"ui_notice_chime" if op_s in ["m13_enchant_item", "m13_collect_commission"] else &"ui_coin_clink"
			if op_s == "m13_enchant_item":
				notice_text = "Bound rune/ward onto %s" % String(res.get("display_name", "item"))
			elif op_s == "m13_collect_commission":
				notice_text = "Collected commissioned %s (%s)" % [String(res.get("display_name", "item")), String(res.get("makers_tag", ""))]
		elif bool(res.get("backlash", false)):
			cue = &"clang_metal"
			notice_text = "Enchanting backlash: %s" % String(res.get("reason", "mismatch"))
	elif op_s in ["m13_lord_tax", "m13_lord_garrison", "m13_lord_charter", "m13_lord_edict", "m13_stand_election", "m13_campaign_speech", "m13_election_patronage", "m13_voxel_place", "m13_voxel_remove"]:
		res = civic_mod.execute_command(cmd)
		if bool(res.get("ok", false)):
			cue = &"ui_coin_clink" if op_s.begins_with("m13_lord_") else &"ui_click"
			if op_s == "m13_lord_charter":
				notice_text = "Granted charter: %s" % String(res.get("label", ""))
			elif op_s == "m13_stand_election":
				notice_text = "Declared candidacy on %s platform" % String(res.get("platform", ""))
	else:
		return {"ok": false, "error": "unknown_m13_op:%s" % op_s}

	if cue != &"":
		_emit_audio(cue, cmd.slot, ctx.get("pos", Vector3.ZERO) as Vector3, notice_text)
	if notice_text != "":
		var ev_kind := "TechniqueLearned"
		if op_s in ["m13_enchant_item", "m13_collect_commission"]:
			ev_kind = "SpellDiscovered"
		elif op_s == "m13_ship_firepot":
			ev_kind = "FireStarted"
		elif op_s in ["m13_lance_strike", "m13_ship_ram"]:
			ev_kind = "Duel"
		_emit_notice(cmd.slot, settle_id, notice_text, ev_kind)
	return res


func _emit_audio(cue: StringName, slot: int, pos: Vector3, caption: String) -> void:
	var seq := int(_cue_seq.get(slot, 0)) + 1
	_cue_seq[slot] = seq
	var played := false
	if is_instance_valid(sound_bank):
		var u := RealmRng.draw_f01(world_seed, slot, RealmRng.STREAM_CNT_TEXT, RealmRng.hash_string(String(cue)), seq)
		var pitch := clampf(0.95 + u * 0.10, 0.5, 2.0)
		var r := sound_bank.play_3d(cue, pos, SoundBank.BUS_SFX, world_seed, slot, pitch, 0.0, 24.0, caption)
		played = bool(r.get("ok", false))
	audio_cue_log.append({"slot": slot, "cue": String(cue), "played": played, "caption": caption})
	if audio_cue_log.size() > 128:
		audio_cue_log.pop_front()


func _emit_notice(slot: int, settlement_id: int, text: String, event_kind: String = "TechniqueLearned") -> void:
	_notice_seq += 1
	var routed := "logged_only"
	if notice_feed != null and notice_feed.has_slot(slot):
		var nr := notice_feed.push_event(slot, event_kind, {
			"event_id": (13 << 56) | _notice_seq,
			"settlement_id": settlement_id,
			"player_settlement_id": settlement_id,
			"in_settlement": true,
			"tick": current_tick,
			"now_ms": (current_tick + _notice_seq * 4) * 1000,
			"importance": 0.72,
			"player_caused": true,
			"text": text,
			"toast_when_override": true,
		})
		routed = String(nr.get("routed", "failed"))
	notice_log.append({"slot": slot, "settlement_id": settlement_id, "event_kind": event_kind, "text": text, "routed": routed})
	if notice_log.size() > 128:
		notice_log.pop_front()


# ==============================================================================
# DETERMINISTIC HASHING & LOSSLESS $i64 PERSISTENCE (SaveGame Format-3 `.rlmsav`)
# ==============================================================================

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
		"mounted": mounted.slot_hash(slot),
		"naval": naval.slot_hash(slot),
		"crafts": crafts.slot_hash(slot),
		"civic_mod": civic_mod.slot_hash(slot),
	})


func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict(false))


func to_dict() -> Dictionary:
	return export_state_dict(true)


func from_dict(snap: Variant) -> Dictionary:
	return import_state_dict(snap, true)


func export_state_dict(include_checksum := true) -> Dictionary:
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
		"mounted": mounted.to_dict(),
		"naval": naval.to_dict(),
		"crafts": crafts.to_dict(),
		"civic_mod": civic_mod.to_dict(),
		"voxd_deltas": civic_mod.export_voxd_deltas(),
	}
	if include_checksum:
		body["checksum_sha256"] = RealmRng.hash_variant(body)
	return body


func import_state_dict(snap: Variant, require_checksum := true) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "snapshot_not_dict"}
	var d: Dictionary = (snap as Dictionary).duplicate(true)
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_m13_session_format"}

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

	var new_meta := {}
	if not (d.get("slots", null) is Dictionary):
		return {"ok": false, "error": "missing_slots"}
	for k in (d["slots"] as Dictionary):
		var pk := _parse_slot_key(k)
		if not bool(pk["ok"]):
			return {"ok": false, "error": "invalid_slot_key"}
		var md: Dictionary = (d["slots"] as Dictionary)[k]
		var slot_i := int(pk["slot"])
		var p_sh := RealmRng.from_hex64(md.get("slot_i64", null))
		var p_ph := RealmRng.from_hex64(md.get("person_id_i64", null))
		var p_jh := RealmRng.from_hex64(md.get("joined_tick_i64", null))
		if not (bool(p_sh["ok"]) and int(p_sh["value"]) == slot_i and bool(p_ph["ok"]) and bool(p_jh["ok"])):
			return {"ok": false, "error": "slot_meta_hex_mismatch"}
		new_meta[slot_i] = {
			"slot": slot_i,
			"person_id": int(p_ph["value"]),
			"name": String(md.get("name", "")),
			"joined_tick": int(p_jh["value"]),
		}

	# Atomic staging into fresh module instances so ANY error leaves live state 100% untouched!
	var new_seed := int(p_seed["value"])
	var tmp_mounted := MountedCombatSim.new(new_seed, armour, combat, travel)
	var r1 := tmp_mounted.from_dict(d.get("mounted", null))
	if not bool(r1["ok"]):
		return {"ok": false, "error": "mounted:" + String(r1["error"])}

	var tmp_naval := SailingNavalSim.new(new_seed)
	var r2 := tmp_naval.from_dict(d.get("naval", null))
	if not bool(r2["ok"]):
		return {"ok": false, "error": "naval:" + String(r2["error"])}

	var tmp_crafts := EnchantingReservedCrafts.new(new_seed, craft_data, item_ledger, spell_composer)
	var r3 := tmp_crafts.from_dict(d.get("crafts", null))
	if not bool(r3["ok"]):
		return {"ok": false, "error": "crafts:" + String(r3["error"])}

	var tmp_civic := LordElectionModding.new(new_seed, notables, political)
	var r4 := tmp_civic.from_dict(d.get("civic_mod", null))
	if not bool(r4["ok"]):
		return {"ok": false, "error": "civic_mod:" + String(r4["error"])}

	world_seed = new_seed
	current_tick = int(p_tick["value"])
	_slot_meta = new_meta
	mounted = tmp_mounted
	naval = tmp_naval
	crafts = tmp_crafts
	civic_mod = tmp_civic
	return {"ok": true, "world_seed": world_seed, "current_tick": current_tick, "slots": active_slots().size()}
