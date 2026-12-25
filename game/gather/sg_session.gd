class_name SgSession
extends RefCounted
## Authoritative Multiplayer-Ready Session Orchestrator for M5 Stealth & Gathering (`game/gather/`).
## Wires live `VoxelVolume`, `DigMine`, `ForageHunt`, `StealthSim`, `PickpocketSim`, per-`player_slot`
## inventory ledgers, `CommandOps` dispatch, live `Chronicle` GDExtension witness/crime Deed emission,
## and Format-3 `SaveGame` persistence across `GATH` (mixed), `VOXD` (world deltas), and `BUBL/STLH`.
##
## Strictly MULTIPLAYER_READY: zero player singletons; all per-slot state keyed by `player_slot: int`.

const SCHEMA_VERSION := 1

# Chronicle DeedKind tokens (chronicle/src/core_tokens.h §10.1)
const DEED_KIND_THEFT := 4
const DEED_KIND_POACH := 36
const DEED_KIND_PICKPOCKET := 37
const DEED_KIND_PLANT := 38
const DEED_KIND_DIG := 40

var data: SgData
var world_seed: int = 1337
var voxel_scale: float = 0.25
var volume_size: Vector3i = Vector3i(64, 24, 64)
var volume: VoxelVolume
var _base_voxel_data: PackedByteArray

var dig_mine: DigMine
var forage_hunt: ForageHunt
var stealth: StealthSim
var pickpocket: PickpocketSim

var ledgers_by_slot: Dictionary = {} # int -> {items: Dictionary(id->qty), stolen_items: Array[Dictionary], crimes_committed: int}
var current_tick: int = 0

# Optional live Chronicle GDExtension witness/crime deed bridge
var chronicle: Object = null
var chronicle_place_id: int = 0
var agent_id_by_slot: Dictionary = {} # int slot -> int64 Chronicle Person EntityId
var deed_seq: int = 0
var submitted_deeds: Array[Dictionary] = []


func _init(p_data: SgData, p_seed: int = 1337, p_size: Vector3i = Vector3i(64, 24, 64), p_voxel_scale: float = 0.25) -> void:
	data = p_data
	world_seed = p_seed
	voxel_scale = p_voxel_scale if (is_finite(p_voxel_scale) and p_voxel_scale > 0.01) else 0.25
	volume_size = Vector3i(maxi(8, p_size.x), maxi(8, p_size.y), maxi(8, p_size.z))
	volume = VoxelVolume.new()
	volume.create(volume_size)
	DigMine.apply_palette(volume)
	_base_voxel_data = volume.get_data()

	dig_mine = DigMine.new(data, world_seed, voxel_scale)
	forage_hunt = ForageHunt.new(data, world_seed, "autumn")
	stealth = StealthSim.new(world_seed, voxel_scale, 0.14)
	pickpocket = PickpocketSim.new(world_seed)
	register_command_ops()


static func register_command_ops() -> void:
	# Built-ins `&"dig"` and `&"crouch"` already exist in CommandOps.BUILTIN.
	CommandOps.register(&"mine", CommandOps.Route.BUBBLE, ["cell", "tool_id"])
	CommandOps.register(&"forage", CommandOps.Route.BUBBLE, ["node_id"])
	CommandOps.register(&"hunt_shot", CommandOps.Route.BUBBLE, ["wildlife_id", "weapon"])
	CommandOps.register(&"field_dress", CommandOps.Route.BUBBLE, ["wildlife_id"])
	CommandOps.register(&"sneak", CommandOps.Route.BUBBLE, ["posture"])
	CommandOps.register(&"pickpocket", CommandOps.Route.BUBBLE, ["npc_id", "item_id"])
	CommandOps.register(&"plant_item", CommandOps.Route.BUBBLE, ["npc_id", "item_id"])


func bind_chronicle(p_chronicle: Object, p_place_id: int = 0, p_slot_agents: Dictionary = {}) -> void:
	chronicle = p_chronicle
	chronicle_place_id = p_place_id
	agent_id_by_slot.clear()
	for k in p_slot_agents.keys():
		agent_id_by_slot[int(k)] = int(p_slot_agents[k])


func set_slot_agent(slot: int, person_id: int) -> void:
	if slot >= 0:
		agent_id_by_slot[slot] = person_id


func _emit_chronicle_deed(
	slot: int,
	kind: int,
	magnitude: float,
	witnesses: Array = [],
	target_id: int = 0,
	attribution: int = 240
) -> Dictionary:
	deed_seq += 1
	var slot_id := slot if (slot >= 0 and slot < SaveGame.SHARED_SECTION) else SaveGame.SHARED_SECTION
	var agent := int(agent_id_by_slot.get(slot, 0))
	var wit_ids: Array = []
	for w in witnesses:
		wit_ids.append(int(w))
	var deed := {
		"slot": slot_id,
		"bubble_seq": deed_seq,
		"agent": agent,
		"place": chronicle_place_id,
		"kind": kind,
		"subkind": 0,
		"magnitude": clampf(magnitude, 0.1, 10.0),
		"trace": 2,
		"attribution": clampi(attribution, 0, 255),
		"witnesses": wit_ids,
	}
	if target_id != 0:
		deed["targets"] = [target_id]
	var accepted := false
	if chronicle != null and chronicle.has_method(&"submit_deed"):
		accepted = bool(chronicle.call(&"submit_deed", deed))
	var rec := {"accepted": accepted, "kind": kind, "slot": slot, "deed": deed}
	submitted_deeds.append(rec)
	return rec


## Snapshots the current VoxelVolume as the base world state before live player dig/mine edits.
func freeze_base_volume() -> void:
	if volume != null:
		_base_voxel_data = volume.get_data()


func join_slot(slot: int, pos: Vector3, posture: String = "stand", skill: int = 40) -> Dictionary:
	if slot < 0:
		return {ok = false, error = "negative_slot"}
	if not is_finite(pos.x) or not is_finite(pos.y) or not is_finite(pos.z):
		return {ok = false, error = "non_finite_pos"}
	if not ledgers_by_slot.has(slot):
		ledgers_by_slot[slot] = {
			items = {},
			stolen_items = [],
			crimes_committed = 0,
		}
	var ok := stealth.set_actor_slot(slot, pos, posture, false, "stone", 0.0, 1.0, 1.0, skill)
	return {ok = ok, slot = slot}


func get_slot_ledger(slot: int) -> Dictionary:
	return (ledgers_by_slot.get(slot, {}) as Dictionary).duplicate(true)


func get_slot_item_qty(slot: int, item_id: String) -> int:
	if not ledgers_by_slot.has(slot):
		return 0
	var items: Dictionary = (ledgers_by_slot[slot] as Dictionary).items
	return int(items.get(item_id, 0))


func _credit_item(slot: int, item_id: String, qty: int) -> void:
	if slot < 0 or item_id == "" or qty <= 0:
		return
	if not ledgers_by_slot.has(slot):
		ledgers_by_slot[slot] = {items = {}, stolen_items = [], crimes_committed = 0}
	var items: Dictionary = (ledgers_by_slot[slot] as Dictionary).items
	items[item_id] = int(items.get(item_id, 0)) + qty


## Authoritative command: dig or mine a live VoxelVolume cell and credit drops to `slot`.
func cmd_excavate(slot: int, cell: Vector3i, tool_id: String, skill: int = 40, protected_ground: bool = false) -> Dictionary:
	if slot < 0 or not ledgers_by_slot.has(slot):
		return {ok = false, error = "unregistered_slot"}
	var res := dig_mine.excavate_voxel(slot, volume, cell, tool_id, skill, stealth, current_tick)
	if bool(res.get("ok", false)) and bool(res.get("broken", false)):
		for dr: Dictionary in (res.get("drops", []) as Array):
			_credit_item(slot, String(dr.item_id), int(dr.qty))
		if protected_ground and chronicle != null:
			res["deed_record"] = _emit_chronicle_deed(slot, DEED_KIND_DIG, 1.0, res.get("sound_heard_by", []))
	return res


## Authoritative command: forage a wild biome node and credit real ingredient ID to `slot`.
func cmd_forage(slot: int, node_id: int, skill: int = 40) -> Dictionary:
	if slot < 0 or not ledgers_by_slot.has(slot):
		return {ok = false, error = "unregistered_slot"}
	var act := stealth.get_actor_slot(slot)
	if act.is_empty():
		return {ok = false, error = "unregistered_actor"}
	var res := forage_hunt.harvest_forage_node(slot, node_id, act.pos, skill)
	if bool(res.get("ok", false)):
		_credit_item(slot, String(res.ingredient_id), int(res.qty))
	return res


## Authoritative command: hunt shot + optional field dressing.
func cmd_hunt_shot(slot: int, wildlife_id: int, weapon_kind: String, skill: int = 40) -> Dictionary:
	if slot < 0 or not ledgers_by_slot.has(slot):
		return {ok = false, error = "unregistered_slot"}
	return forage_hunt.attempt_hunt_shot(slot, wildlife_id, weapon_kind, skill, stealth, volume)


func cmd_field_dress(slot: int, wildlife_id: int, has_knife: bool = true, skill: int = 40, hunting_rights_poaching: bool = false) -> Dictionary:
	if slot < 0 or not ledgers_by_slot.has(slot):
		return {ok = false, error = "unregistered_slot"}
	var act := stealth.get_actor_slot(slot)
	if act.is_empty():
		return {ok = false, error = "unregistered_actor"}
	var res := forage_hunt.field_dress(slot, wildlife_id, act.pos, has_knife, skill, hunting_rights_poaching)
	if bool(res.get("ok", false)):
		for dr: Dictionary in (res.get("drops", []) as Array):
			_credit_item(slot, String(dr.item_id), int(dr.qty))
		if bool(res.get("poaching_deed", false)) and chronicle != null:
			res["deed_record"] = _emit_chronicle_deed(slot, DEED_KIND_POACH, 1.0, [], wildlife_id)
	return res


## Authoritative command: pickpocket an NPC item into `slot`'s ledger (or record crime witness + live Chronicle Deed).
func cmd_pickpocket(slot: int, npc_id: int, item_id: String, skill_override: int = -1) -> Dictionary:
	if slot < 0 or not ledgers_by_slot.has(slot):
		return {ok = false, error = "unregistered_slot"}
	var res := pickpocket.attempt_pickpocket(slot, npc_id, item_id, stealth, volume, current_tick, skill_override)
	if bool(res.get("ok", false)) and bool(res.get("succeeded", false)):
		var item: Dictionary = res.item
		(ledgers_by_slot[slot].stolen_items as Array).append(item)
		if String(item.get("crafting_id", "")) != "":
			_credit_item(slot, String(item.crafting_id), 1)
	elif bool(res.get("caught", false)):
		ledgers_by_slot[slot]["crimes_committed"] = int(ledgers_by_slot[slot].crimes_committed) + 1
		if chronicle != null:
			var cr: Dictionary = res.get("crime", {})
			var mag := clampf(float(int(cr.get("fine_cp", 15))) / 50.0, 0.5, 5.0)
			res["deed_record"] = _emit_chronicle_deed(
				slot, DEED_KIND_PICKPOCKET, mag, cr.get("witness_ids", []), npc_id, int(cr.get("confidence", 240))
			)
	return res


## Authoritative command: reverse-pickpocket (plant) an OWNED item from `slot`'s ledger into `npc_id`'s pocket.
func cmd_plant(slot: int, npc_id: int, item_id: String, skill_override: int = -1) -> Dictionary:
	if slot < 0 or not ledgers_by_slot.has(slot):
		return {ok = false, error = "unregistered_slot"}
	if item_id == "":
		return {ok = false, error = "invalid_item_id"}
	var ledger: Dictionary = ledgers_by_slot[slot]
	var stolen_arr: Array = ledger.stolen_items
	var items_map: Dictionary = ledger.items
	var stolen_idx := -1
	var plant_desc: Dictionary = {}
	for i in stolen_arr.size():
		var si: Dictionary = stolen_arr[i]
		if String(si.get("item_id", "")) == item_id:
			stolen_idx = i
			plant_desc = {
				item_id = item_id,
				name = String(si.get("name", item_id)),
				crafting_id = String(si.get("crafting_id", "")),
				weight_kg = float(si.get("weight_kg", 0.2)),
				value_cp = int(si.get("value_cp", 15)),
				kind = String(si.get("kind", "planted")),
			}
			break
	if stolen_idx < 0:
		if int(items_map.get(item_id, 0)) <= 0:
			return {ok = false, error = "item_not_owned:%s" % item_id}
		plant_desc = {
			item_id = item_id,
			name = item_id,
			crafting_id = item_id if (data != null and data.has_crafting_id(item_id)) else "",
			weight_kg = 0.25,
			value_cp = 15,
			kind = "planted",
		}
	var res := pickpocket.attempt_plant(slot, npc_id, plant_desc, stealth, volume, current_tick, skill_override)
	if bool(res.get("ok", false)):
		if stolen_idx >= 0:
			stolen_arr.remove_at(stolen_idx)
		else:
			var next_q := int(items_map.get(item_id, 0)) - 1
			if next_q <= 0:
				items_map.erase(item_id)
			else:
				items_map[item_id] = next_q
	elif bool(res.get("caught", false)):
		ledger["crimes_committed"] = int(ledger.crimes_committed) + 1
		if chronicle != null:
			var cr: Dictionary = res.get("crime", {})
			res["deed_record"] = _emit_chronicle_deed(
				slot, DEED_KIND_PLANT, 1.0, cr.get("witness_ids", []), npc_id, int(cr.get("confidence", 240))
			)
	return res


## Authoritative GameCommand dispatcher for canonical CommandOps (`dig`, `mine`, `forage`, `hunt_shot`,
## `field_dress`, `crouch`, `sneak`, `pickpocket`, `plant_item`).
func execute_command(cmd: GameCommand) -> Dictionary:
	if cmd == null:
		return {ok = false, error = "null_command"}
	var arg_err := CommandOps.check_args(cmd.op, cmd.args)
	if arg_err != "":
		return {ok = false, error = arg_err}
	var sl := cmd.slot
	var a := cmd.args
	match cmd.op:
		&"dig":
			var cell_v: Variant = a.get("cell", Vector3i.ZERO)
			var cell: Vector3i = cell_v if cell_v is Vector3i else Vector3i.ZERO
			var tool := String(a.get("tool_id", "iron_shovel"))
			return cmd_excavate(sl, cell, tool, int(a.get("skill", 40)), bool(a.get("protected_ground", false)))
		&"mine":
			var cell_v: Variant = a.get("cell", Vector3i.ZERO)
			var cell: Vector3i = cell_v if cell_v is Vector3i else Vector3i.ZERO
			return cmd_excavate(sl, cell, String(a.get("tool_id", "steel_pickaxe")), int(a.get("skill", 40)), bool(a.get("protected_ground", false)))
		&"forage":
			return cmd_forage(sl, int(a.get("node_id", -1)), int(a.get("skill", 40)))
		&"hunt_shot":
			return cmd_hunt_shot(sl, int(a.get("wildlife_id", -1)), String(a.get("weapon", "bow")), int(a.get("skill", 40)))
		&"field_dress":
			return cmd_field_dress(sl, int(a.get("wildlife_id", -1)), bool(a.get("has_knife", true)), int(a.get("skill", 40)), bool(a.get("poaching", false)))
		&"crouch":
			var act := stealth.get_actor_slot(sl)
			if act.is_empty():
				return {ok = false, error = "unregistered_actor"}
			var pstr := "crouch" if bool(a.get("on", true)) else "stand"
			var ok_c := stealth.set_actor_slot(sl, act.pos, pstr, bool(act.moving), String(act.floor_material), float(act.carried_light), float(act.armour_noise), float(act.clothing_contrast), int(act.stealth_skill))
			return {ok = ok_c, posture = pstr}
		&"sneak":
			var act := stealth.get_actor_slot(sl)
			if act.is_empty():
				return {ok = false, error = "unregistered_actor"}
			var pstr := String(a.get("posture", "crouch"))
			var ok_s := stealth.set_actor_slot(sl, act.pos, pstr, bool(a.get("moving", act.moving)), String(a.get("floor_material", act.floor_material)), float(act.carried_light), float(act.armour_noise), float(act.clothing_contrast), int(act.stealth_skill))
			return {ok = ok_s, posture = pstr}
		&"pickpocket":
			return cmd_pickpocket(sl, int(a.get("npc_id", -1)), String(a.get("item_id", "")), int(a.get("skill", -1)))
		&"plant_item":
			return cmd_plant(sl, int(a.get("npc_id", -1)), String(a.get("item_id", "")), int(a.get("skill", -1)))
		_:
			return {ok = false, error = "unsupported_op:%s" % String(cmd.op)}


func step_ticks(steps: int = 1) -> void:
	if steps <= 0:
		return
	for _i in steps:
		current_tick += 1
		forage_hunt.advance_ticks(1)
		stealth.step_tick(volume)
		forage_hunt.step_wildlife(stealth, volume)


func _volume_hash() -> int:
	if volume == null:
		return 0
	var bytes := volume.get_data()
	var h := RealmRng.FNV_OFFSET
	for b: int in bytes:
		h = (h ^ b) * RealmRng.FNV_PRIME
	return RealmRng.splitmix64(h)


func _serialize_ledgers() -> Dictionary:
	var led_out: Dictionary = {}
	var lkeys: Array = ledgers_by_slot.keys()
	lkeys.sort()
	for k: Variant in lkeys:
		var lr: Dictionary = ledgers_by_slot[k]
		var it_out: Dictionary = {}
		var ikeys: Array = (lr.items as Dictionary).keys()
		ikeys.sort()
		for ik: Variant in ikeys:
			it_out[String(ik)] = int((lr.items as Dictionary)[ik])
		led_out[str(k)] = {
			items = it_out,
			stolen_items = (lr.stolen_items as Array).duplicate(true),
			crimes_committed = int(lr.crimes_committed),
		}
	return led_out


func _canonical_state_dict() -> Dictionary:
	return {
		schema_version = SCHEMA_VERSION,
		world_seed = world_seed,
		voxel_scale = voxel_scale,
		volume_size = [volume_size.x, volume_size.y, volume_size.z],
		volume_hash_hex = RealmRng.to_hex64(_volume_hash()),
		current_tick = current_tick,
		dig_mine = dig_mine.to_save_dict(),
		forage_hunt = forage_hunt.to_save_dict(),
		stealth = stealth.to_save_dict(),
		pickpocket = pickpocket.to_save_dict(),
		ledgers_by_slot = _serialize_ledgers(),
	}


func state_hash() -> int:
	return SgData.hash64_variant(_canonical_state_dict())


# ==============================================================================
# SAVEGAME ENVELOPE CHUNKS: `GATH` (mixed), `VOXD` (world deltas), `BUBL/STLH`
# ==============================================================================

## `GATH` section 255 (shared world gathering nodes, wildlife, tracks, clock).
func save_gath_shared_dict() -> Dictionary:
	return {
		schema_version = SCHEMA_VERSION,
		world_seed = world_seed,
		current_tick = current_tick,
		forage_hunt_shared = forage_hunt.to_shared_save_dict(),
	}


func load_gath_shared_dict(d: Dictionary) -> Dictionary:
	var seed_p := SgData.as_int(d.get("world_seed", world_seed))
	if not bool(seed_p.ok):
		return {ok = false, error = "invalid_gath_world_seed"}
	var tick_p := SgData.as_int(d.get("current_tick", 0))
	if not bool(tick_p.ok) or int(tick_p.value) < 0:
		return {ok = false, error = "invalid_gath_tick"}
	var fh_sh: Variant = d.get("forage_hunt_shared", {})
	if not (fh_sh is Dictionary):
		return {ok = false, error = "invalid_forage_hunt_shared"}
	var fres := forage_hunt.from_shared_save_dict(fh_sh as Dictionary)
	if not bool(fres.get("ok", false)):
		return fres
	world_seed = int(seed_p.value)
	current_tick = int(tick_p.value)
	ledgers_by_slot.clear()
	dig_mine.op_serial_by_slot.clear()
	dig_mine.stats_by_slot.clear()
	return {ok = true, error = ""}


## `GATH` per-slot section `0..N-1`: slot's gathered ledger, dig/forage serials & stats, inspected tracks.
func to_gath_slot_dict(slot: int) -> Dictionary:
	var lr: Dictionary = ledgers_by_slot.get(slot, {items = {}, stolen_items = [], crimes_committed = 0})
	var it_out: Dictionary = {}
	var ikeys: Array = (lr.items as Dictionary).keys()
	ikeys.sort()
	for ik: Variant in ikeys:
		it_out[String(ik)] = int((lr.items as Dictionary)[ik])
	return {
		schema_version = SCHEMA_VERSION,
		slot = slot,
		has_ledger = ledgers_by_slot.has(slot),
		ledger = {
			items = it_out,
			stolen_items = (lr.stolen_items as Array).duplicate(true),
			crimes_committed = int(lr.crimes_committed),
		},
		dig_slot = dig_mine.to_slot_save_dict(slot),
		forage_slot = forage_hunt.to_slot_save_dict(slot),
	}


func from_gath_slot_dict(slot: int, d: Dictionary) -> Dictionary:
	if slot < 0:
		return {ok = false, error = "invalid_gath_slot"}
	var has_led := bool(d.get("has_ledger", true))
	var lv: Variant = d.get("ledger", {})
	if has_led:
		if not (lv is Dictionary):
			return {ok = false, error = "invalid_gath_ledger"}
		var ld: Dictionary = lv
		var items_in: Variant = ld.get("items", {})
		if not (items_in is Dictionary):
			return {ok = false, error = "invalid_ledger_items"}
		var items_clean: Dictionary = {}
		for ik: Variant in (items_in as Dictionary).keys():
			var qp := SgData.as_int((items_in as Dictionary)[ik])
			if not bool(qp.ok) or int(qp.value) < 0:
				return {ok = false, error = "negative_or_bad_item_qty"}
			items_clean[String(ik)] = int(qp.value)
		var stolen_in: Variant = ld.get("stolen_items", [])
		if not (stolen_in is Array):
			return {ok = false, error = "invalid_stolen_items"}
		var stolen_clean: Array[Dictionary] = []
		for si: Variant in (stolen_in as Array):
			if not (si is Dictionary) or SgData.has_non_finite(si):
				return {ok = false, error = "invalid_stolen_item_row"}
			stolen_clean.append((si as Dictionary).duplicate(true))
		var cr_p := SgData.as_int(ld.get("crimes_committed", 0))
		if not bool(cr_p.ok) or int(cr_p.value) < 0:
			return {ok = false, error = "invalid_crimes_committed"}
		ledgers_by_slot[slot] = {
			items = items_clean,
			stolen_items = stolen_clean,
			crimes_committed = int(cr_p.value),
		}
	var ds: Variant = d.get("dig_slot", {})
	if ds is Dictionary:
		var dres := dig_mine.from_slot_save_dict(slot, ds as Dictionary)
		if not bool(dres.get("ok", false)):
			return dres
	var fs: Variant = d.get("forage_slot", {})
	if fs is Dictionary:
		var fres := forage_hunt.from_slot_save_dict(slot, fs as Dictionary)
		if not bool(fres.get("ok", false)):
			return fres
	return {ok = true, error = ""}


func to_gath_sections() -> Array:
	var secs: Array = [SaveGame.slot_section(SaveGame.SHARED_SECTION, save_gath_shared_dict())]
	var seen_slots: Dictionary = {}
	for k in ledgers_by_slot.keys():
		seen_slots[int(k)] = true
	for k in dig_mine.op_serial_by_slot.keys():
		seen_slots[int(k)] = true
	for k in forage_hunt.op_serial_by_slot.keys():
		seen_slots[int(k)] = true
	for k in forage_hunt.inspected_tracks_by_slot.keys():
		seen_slots[int(k)] = true
	var slot_list := seen_slots.keys()
	slot_list.sort()
	for s_v in slot_list:
		var sl := int(s_v)
		if sl >= 0 and sl < SaveGame.SHARED_SECTION:
			secs.append(SaveGame.slot_section(sl, to_gath_slot_dict(sl)))
	return secs


func load_gath_chunk(chunk: Dictionary) -> Dictionary:
	var dsecs: Variant = chunk.get("decoded_sections", {})
	if not (dsecs is Dictionary):
		return {ok = false, error = "GATH chunk missing decoded_sections"}
	var dm: Dictionary = dsecs
	var shared_k := str(SaveGame.SHARED_SECTION)
	if dm.has(shared_k) and dm[shared_k] is Dictionary:
		var rsh := load_gath_shared_dict(dm[shared_k] as Dictionary)
		if not bool(rsh.get("ok", false)):
			return rsh
	for sk in dm.keys():
		var sks := String(sk)
		if sks == shared_k or not sks.is_valid_int():
			continue
		if dm[sk] is Dictionary:
			var rsl := from_gath_slot_dict(sks.to_int(), dm[sk] as Dictionary)
			if not bool(rsl.get("ok", false)):
				return rsl
	return {ok = true, error = ""}


## `VOXD` world chunk payload: ONLY voxel edit deltas & partial damage (ZERO `base_voxel_b64` dump!).
func to_voxd_dict() -> Dictionary:
	return {
		schema_version = SCHEMA_VERSION,
		world_seed = world_seed,
		voxel_scale = voxel_scale,
		volume_size = [volume_size.x, volume_size.y, volume_size.z],
		dig_mine_voxd = dig_mine.to_voxd_dict(),
	}


func load_voxd_dict(d: Dictionary, replay_on_volume: bool = true) -> Dictionary:
	var vsz_v: Variant = d.get("volume_size", null)
	if not (vsz_v is Array) or (vsz_v as Array).size() != 3:
		return {ok = false, error = "invalid_voxd_volume_size"}
	var vsz_a: Array = vsz_v
	var vx_p := SgData.as_int(vsz_a[0])
	var vy_p := SgData.as_int(vsz_a[1])
	var vz_p := SgData.as_int(vsz_a[2])
	if not (bool(vx_p.ok) and bool(vy_p.ok) and bool(vz_p.ok)):
		return {ok = false, error = "invalid_voxd_volume_size"}
	var vsz := Vector3i(int(vx_p.value), int(vy_p.value), int(vz_p.value))
	var vscale_p := SgData.as_float(d.get("voxel_scale", voxel_scale))
	if not bool(vscale_p.ok) or float(vscale_p.value) <= 0.01:
		return {ok = false, error = "invalid_voxd_scale"}
	var dmv: Variant = d.get("dig_mine_voxd", {})
	if not (dmv is Dictionary):
		return {ok = false, error = "invalid_dig_mine_voxd"}
	var vres := dig_mine.from_voxd_dict(dmv as Dictionary)
	if not bool(vres.get("ok", false)):
		return vres
	voxel_scale = float(vscale_p.value)
	volume_size = vsz
	if replay_on_volume and volume != null:
		var expected_len := vsz.x * vsz.y * vsz.z
		if _base_voxel_data.size() == expected_len and volume.get_size() == vsz:
			volume.set_data(_base_voxel_data)
		dig_mine.replay_deltas(volume)
	return {ok = true, error = ""}


## `BUBL/STLH` section payload: active bubble stealth observers/actors/lights + pickpocket pockets/bounties/crime log.
func to_stlh_dict() -> Dictionary:
	return {
		schema_version = SCHEMA_VERSION,
		stealth = stealth.to_save_dict(),
		pickpocket = pickpocket.to_save_dict(),
	}


func load_stlh_dict(d: Dictionary) -> Dictionary:
	var st_res := StealthSim.from_dict(d.get("stealth", null))
	if not bool(st_res.get("ok", false)):
		return {ok = false, error = "stlh_stealth:" + String(st_res.get("error", ""))}
	var pp_res := PickpocketSim.from_dict(d.get("pickpocket", null))
	if not bool(pp_res.get("ok", false)):
		return {ok = false, error = "stlh_pickpocket:" + String(pp_res.get("error", ""))}
	stealth = st_res["sim"]
	pickpocket = pp_res["sim"]
	return {ok = true, error = ""}


## GameSession subsystem adapters so one `register_on_game_session(gs)` call persists `VOXD`, `BUBL/STLH`, and `GATH`.
class GathSubsystem extends RefCounted:
	var session: SgSession
	func _init(p_session: SgSession) -> void:
		session = p_session
	func save_chunk_tag() -> String:
		return "GATH"
	func save_shared_dict() -> Dictionary:
		return session.save_gath_shared_dict()
	func load_shared_dict(d: Dictionary) -> Dictionary:
		return session.load_gath_shared_dict(d)
	func to_dict(slot: int) -> Dictionary:
		return session.to_gath_slot_dict(slot)
	func from_dict(slot: int, d: Dictionary) -> Dictionary:
		return session.from_gath_slot_dict(slot, d)


class VoxdSubsystem extends RefCounted:
	var session: SgSession
	func _init(p_session: SgSession) -> void:
		session = p_session
	func save_chunk_tag() -> String:
		return "VOXD"
	func to_dict() -> Dictionary:
		return session.to_voxd_dict()
	func from_dict(d: Dictionary) -> Dictionary:
		return session.load_voxd_dict(d, true)


class StlhSubsystem extends RefCounted:
	var session: SgSession
	func _init(p_session: SgSession) -> void:
		session = p_session
	func save_chunk_tag() -> String:
		return "BUBL"
	func save_section_tag() -> String:
		return "STLH"
	func to_dict() -> Dictionary:
		return session.to_stlh_dict()
	func from_dict(d: Dictionary) -> Dictionary:
		return session.load_stlh_dict(d)


func register_on_game_session(gs: GameSession) -> void:
	if gs == null:
		return
	gs.register_subsystem("sg_voxd", VoxdSubsystem.new(self))
	gs.register_subsystem("sg_stlh", StlhSubsystem.new(self))
	gs.register_subsystem("sg_gath", GathSubsystem.new(self))


# ==============================================================================
# UNIFIED `to_save_dict()` / `from_save_dict(d)` & CHECKSUM SNAPSHOT COMPAT
# ==============================================================================

## Lossless $i64-safe save dictionary (deltas-only; ZERO base volume dump).
func to_save_dict() -> Dictionary:
	return {
		schema_version = SCHEMA_VERSION,
		world_seed = world_seed,
		voxel_scale = voxel_scale,
		volume_size = [volume_size.x, volume_size.y, volume_size.z],
		current_tick = current_tick,
		gath_shared = save_gath_shared_dict(),
		voxd = to_voxd_dict(),
		stlh = to_stlh_dict(),
		ledgers_by_slot = _serialize_ledgers(),
		dig_mine = dig_mine.to_save_dict(),
		forage_hunt = forage_hunt.to_save_dict(),
	}


func from_save_dict(d: Dictionary) -> void:
	var voxd_v: Variant = d.get("voxd", null)
	if voxd_v is Dictionary:
		load_voxd_dict(voxd_v as Dictionary, true)
	if d.get("dig_mine", null) is Dictionary:
		dig_mine.from_save_dict(d["dig_mine"] as Dictionary)
		if volume != null and _base_voxel_data.size() == volume_size.x * volume_size.y * volume_size.z:
			volume.set_data(_base_voxel_data)
			dig_mine.replay_deltas(volume)
	if d.get("forage_hunt", null) is Dictionary:
		forage_hunt.from_save_dict(d["forage_hunt"] as Dictionary)
	var stlh_v: Variant = d.get("stlh", null)
	if stlh_v is Dictionary:
		load_stlh_dict(stlh_v as Dictionary)
	else:
		if d.get("stealth", null) is Dictionary:
			stealth.from_save_dict(d["stealth"] as Dictionary)
		if d.get("pickpocket", null) is Dictionary:
			pickpocket.from_save_dict(d["pickpocket"] as Dictionary)
	var seed_p := SgData.as_int(d.get("world_seed", world_seed))
	if bool(seed_p.ok):
		world_seed = int(seed_p.value)
	var tick_p := SgData.as_int(d.get("current_tick", current_tick))
	if bool(tick_p.ok) and int(tick_p.value) >= 0:
		current_tick = int(tick_p.value)
	var led_v: Variant = d.get("ledgers_by_slot", null)
	if led_v is Dictionary:
		ledgers_by_slot.clear()
		for lk in (led_v as Dictionary).keys():
			if String(lk).is_valid_int() and String(lk).to_int() >= 0 and (led_v as Dictionary)[lk] is Dictionary:
				var ld: Dictionary = (led_v as Dictionary)[lk]
				ledgers_by_slot[String(lk).to_int()] = {
					items = (ld.get("items", {}) as Dictionary).duplicate(true),
					stolen_items = (ld.get("stolen_items", []) as Array).duplicate(true),
					crimes_committed = int(ld.get("crimes_committed", 0)),
				}


## Standalone self-contained snapshot with checksum verification (for adversarial & standalone JSON tests).
func save_snapshot() -> Dictionary:
	var body := _canonical_state_dict()
	var hash_hex := RealmRng.to_hex64(SgData.hash64_variant(body))
	var snap := body.duplicate(true)
	snap["base_voxel_b64"] = Marshalls.raw_to_base64(_base_voxel_data)
	snap["state_hash_hex"] = hash_hex
	return snap


func save_json() -> String:
	return RealmRng.canonical_json(save_snapshot())


static func load_json(raw_json: String, p_data: SgData) -> Dictionary:
	if raw_json.strip_edges() == "":
		return {ok = false, error = "empty_json", session = null}
	var parsed := RealmRng.parse_json_safe(raw_json)
	if not bool(parsed.get("ok", false)):
		return {ok = false, error = "malformed_json:%s" % String(parsed.get("error", "")), session = null}
	var val: Variant = parsed.get("value", null)
	if not (val is Dictionary):
		return {ok = false, error = "malformed_json_root", session = null}
	return load_snapshot(val as Dictionary, p_data)


static func load_snapshot(snap: Variant, p_data: SgData) -> Dictionary:
	if p_data == null:
		return {ok = false, error = "null_data", session = null}
	if not (snap is Dictionary):
		return {ok = false, error = "snapshot_not_dict", session = null}
	var src: Dictionary = snap
	var sch_p := SgData.as_int(src.get("schema_version", -1))
	if not bool(sch_p.ok) or int(sch_p.value) != SCHEMA_VERSION:
		return {ok = false, error = "unsupported_schema_version", session = null}

	var hash_p := SgData.as_string(src.get("state_hash_hex", ""))
	if not bool(hash_p.ok) or not bool(RealmRng.from_hex64(String(hash_p.value), true).get("ok", false)):
		return {ok = false, error = "invalid_state_hash_hex", session = null}
	var saved_hash_hex := String(hash_p.value)

	var seed_p := SgData.as_int(src.get("world_seed", 1337))
	if not bool(seed_p.ok):
		return {ok = false, error = "invalid_world_seed", session = null}
	var tick_p := SgData.as_int(src.get("current_tick", 0))
	if not bool(tick_p.ok) or int(tick_p.value) < 0:
		return {ok = false, error = "invalid_current_tick", session = null}

	var vsz_v: Variant = src.get("volume_size", null)
	if not (vsz_v is Array) or (vsz_v as Array).size() != 3:
		return {ok = false, error = "invalid_volume_size", session = null}
	var vsz_a: Array = vsz_v
	var vx_p := SgData.as_int(vsz_a[0])
	var vy_p := SgData.as_int(vsz_a[1])
	var vz_p := SgData.as_int(vsz_a[2])
	if not (bool(vx_p.ok) and bool(vy_p.ok) and bool(vz_p.ok)):
		return {ok = false, error = "invalid_volume_size", session = null}
	var vsz := Vector3i(int(vx_p.value), int(vy_p.value), int(vz_p.value))
	if vsz.x < 8 or vsz.y < 8 or vsz.z < 8 or vsz.x > 256 or vsz.y > 128 or vsz.z > 256:
		return {ok = false, error = "volume_size_out_of_range", session = null}

	var vscale_p := SgData.as_float(src.get("voxel_scale", 0.25))
	if not bool(vscale_p.ok) or float(vscale_p.value) <= 0.01:
		return {ok = false, error = "invalid_voxel_scale", session = null}

	var dm_res := DigMine.from_dict(src.get("dig_mine", null), p_data)
	if not bool(dm_res.ok):
		return {ok = false, error = "dig_mine:" + String(dm_res.error), session = null}
	var fh_res := ForageHunt.from_dict(src.get("forage_hunt", null), p_data)
	if not bool(fh_res.ok):
		return {ok = false, error = "forage_hunt:" + String(fh_res.error), session = null}
	var st_res := StealthSim.from_dict(src.get("stealth", null))
	if not bool(st_res.ok):
		return {ok = false, error = "stealth:" + String(st_res.error), session = null}
	var pp_res := PickpocketSim.from_dict(src.get("pickpocket", null))
	if not bool(pp_res.ok):
		return {ok = false, error = "pickpocket:" + String(pp_res.error), session = null}

	var b64_p := SgData.as_string(src.get("base_voxel_b64", ""))
	if not bool(b64_p.ok) or String(b64_p.value) == "":
		return {ok = false, error = "missing_base_voxel_data", session = null}
	var b64 := String(b64_p.value)
	if not SgData.is_valid_base64(b64):
		return {ok = false, error = "invalid_base64_voxel_data", session = null}
	var raw_bytes := Marshalls.base64_to_raw(b64)
	var expected_len := vsz.x * vsz.y * vsz.z
	if raw_bytes.size() != expected_len:
		return {ok = false, error = "corrupt_voxel_byte_length", session = null}

	var led_in: Variant = src.get("ledgers_by_slot", null)
	if not (led_in is Dictionary):
		return {ok = false, error = "invalid_ledgers_map", session = null}
	var led_clean: Dictionary = {}
	for lk: Variant in (led_in as Dictionary).keys():
		if not String(lk).is_valid_int() or String(lk).to_int() < 0:
			return {ok = false, error = "negative_or_bad_ledger_slot", session = null}
		var lv: Variant = (led_in as Dictionary)[lk]
		if not (lv is Dictionary):
			return {ok = false, error = "invalid_ledger_row", session = null}
		var ld: Dictionary = lv
		var items_in: Variant = ld.get("items", {})
		if not (items_in is Dictionary):
			return {ok = false, error = "invalid_ledger_items", session = null}
		var items_clean: Dictionary = {}
		for ik: Variant in (items_in as Dictionary).keys():
			var qp := SgData.as_int((items_in as Dictionary)[ik])
			if not bool(qp.ok) or int(qp.value) < 0:
				return {ok = false, error = "negative_or_bad_item_qty", session = null}
			items_clean[String(ik)] = int(qp.value)
		var stolen_in: Variant = ld.get("stolen_items", [])
		if not (stolen_in is Array):
			return {ok = false, error = "invalid_stolen_items", session = null}
		var stolen_clean: Array[Dictionary] = []
		for si: Variant in (stolen_in as Array):
			if not (si is Dictionary) or SgData.has_non_finite(si):
				return {ok = false, error = "invalid_stolen_item_row", session = null}
			stolen_clean.append((si as Dictionary).duplicate(true))
		var cr_p := SgData.as_int(ld.get("crimes_committed", 0))
		if not bool(cr_p.ok) or int(cr_p.value) < 0:
			return {ok = false, error = "invalid_crimes_committed", session = null}
		led_clean[String(lk).to_int()] = {
			items = items_clean,
			stolen_items = stolen_clean,
			crimes_committed = int(cr_p.value),
		}

	var sess := SgSession.new(p_data, int(seed_p.value), vsz, float(vscale_p.value))
	sess.current_tick = int(tick_p.value)
	sess._base_voxel_data = raw_bytes
	sess.volume.set_data(raw_bytes)
	sess.dig_mine = dm_res.kernel
	sess.dig_mine.replay_deltas(sess.volume)
	sess.forage_hunt = fh_res.kernel
	sess.stealth = st_res.sim
	sess.pickpocket = pp_res.sim
	sess.ledgers_by_slot = led_clean

	var computed_hex := RealmRng.to_hex64(sess.state_hash())
	if computed_hex != saved_hash_hex:
		return {
			ok = false,
			error = "checksum_mismatch:expected_%s_got_%s" % [saved_hash_hex, computed_hex],
			session = null,
		}

	return {ok = true, error = "", session = sess}
