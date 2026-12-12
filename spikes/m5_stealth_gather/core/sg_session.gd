class_name SgSession
extends RefCounted
## Authoritative Multiplayer-Ready Session Orchestrator for M5 Track 6 (`M5_STEALTH_GATHER`).
## Wires live `VoxelVolume`, `DigMine`, `ForageHunt`, `StealthSim`, `PickpocketSim`,
## per-`player_slot` inventory ledgers, and checksum-verified deterministic JSON Save/Load.
## Strictly MULTIPLAYER_READY: zero player singletons; all per-slot ledgers are keyed by `player_slot: int`.

const SCHEMA_VERSION := 1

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
func cmd_excavate(slot: int, cell: Vector3i, tool_id: String, skill: int = 40) -> Dictionary:
	if slot < 0 or not ledgers_by_slot.has(slot):
		return {ok = false, error = "unregistered_slot"}
	var res := dig_mine.excavate_voxel(slot, volume, cell, tool_id, skill, stealth, current_tick)
	if bool(res.get("ok", false)) and bool(res.get("broken", false)):
		for dr: Dictionary in (res.get("drops", []) as Array):
			_credit_item(slot, String(dr.item_id), int(dr.qty))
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


func cmd_field_dress(slot: int, wildlife_id: int, has_knife: bool = true, skill: int = 40) -> Dictionary:
	if slot < 0 or not ledgers_by_slot.has(slot):
		return {ok = false, error = "unregistered_slot"}
	var act := stealth.get_actor_slot(slot)
	if act.is_empty():
		return {ok = false, error = "unregistered_actor"}
	var res := forage_hunt.field_dress(slot, wildlife_id, act.pos, has_knife, skill)
	if bool(res.get("ok", false)):
		for dr: Dictionary in (res.get("drops", []) as Array):
			_credit_item(slot, String(dr.item_id), int(dr.qty))
	return res


## Authoritative command: pickpocket an NPC item into `slot`'s ledger (or record crime witness).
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
	return res


## Advances all coupled subsystems forward by `steps` deterministic ticks.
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
	var h := SgRng.FNV_OFFSET
	for b: int in bytes:
		h = (h ^ b) * SgRng.FNV_PRIME
	return SgRng.splitmix64(h)


func _canonical_state_dict() -> Dictionary:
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

	return {
		schema_version = SCHEMA_VERSION,
		world_seed = world_seed,
		voxel_scale = voxel_scale,
		volume_size = [volume_size.x, volume_size.y, volume_size.z],
		volume_hash_hex = SgRng.to_hex64(_volume_hash()),
		current_tick = current_tick,
		dig_mine = dig_mine.to_dict(),
		forage_hunt = forage_hunt.to_dict(),
		stealth = stealth.to_dict(),
		pickpocket = pickpocket.to_dict(),
		ledgers_by_slot = led_out,
	}


func state_hash() -> int:
	return SgRng.hash_variant(_canonical_state_dict())


func save_snapshot() -> Dictionary:
	var body := _canonical_state_dict()
	var hash_hex := SgRng.to_hex64(SgRng.hash_variant(body))
	var snap := body.duplicate(true)
	snap["base_voxel_b64"] = Marshalls.raw_to_base64(_base_voxel_data)
	snap["state_hash_hex"] = hash_hex
	return snap


func save_json() -> String:
	return JSON.stringify(save_snapshot())


static func load_json(raw_json: String, p_data: SgData) -> Dictionary:
	if raw_json.strip_edges() == "":
		return {ok = false, error = "empty_json", session = null}
	var parser := JSON.new()
	var err := parser.parse(raw_json)
	if err != OK:
		return {ok = false, error = "malformed_json:%s" % parser.get_error_message(), session = null}
	var parsed: Variant = parser.data
	if not (parsed is Dictionary):
		return {ok = false, error = "malformed_json_root", session = null}
	return load_snapshot(parsed as Dictionary, p_data)


static func load_snapshot(snap: Variant, p_data: SgData) -> Dictionary:
	if p_data == null:
		return {ok = false, error = "null_data", session = null}
	if not (snap is Dictionary):
		return {ok = false, error = "snapshot_not_dict", session = null}
	var src: Dictionary = snap
	var sch_p := SgRng.as_int(src.get("schema_version", -1))
	if not bool(sch_p.ok) or int(sch_p.value) != SCHEMA_VERSION:
		return {ok = false, error = "unsupported_schema_version", session = null}

	var hash_p := SgRng.as_string(src.get("state_hash_hex", ""))
	if not bool(hash_p.ok) or not bool(SgRng.from_hex64(String(hash_p.value)).ok):
		return {ok = false, error = "invalid_state_hash_hex", session = null}
	var saved_hash_hex := String(hash_p.value)

	var seed_p := SgRng.as_int(src.get("world_seed", 1337))
	if not bool(seed_p.ok):
		return {ok = false, error = "invalid_world_seed", session = null}
	var tick_p := SgRng.as_int(src.get("current_tick", 0))
	if not bool(tick_p.ok) or int(tick_p.value) < 0:
		return {ok = false, error = "invalid_current_tick", session = null}

	var vsz_v: Variant = src.get("volume_size", null)
	if not (vsz_v is Array) or (vsz_v as Array).size() != 3:
		return {ok = false, error = "invalid_volume_size", session = null}
	var vsz_a: Array = vsz_v
	var vx_p := SgRng.as_int(vsz_a[0])
	var vy_p := SgRng.as_int(vsz_a[1])
	var vz_p := SgRng.as_int(vsz_a[2])
	if not (bool(vx_p.ok) and bool(vy_p.ok) and bool(vz_p.ok)):
		return {ok = false, error = "invalid_volume_size", session = null}
	var vsz := Vector3i(int(vx_p.value), int(vy_p.value), int(vz_p.value))
	if vsz.x < 8 or vsz.y < 8 or vsz.z < 8 or vsz.x > 256 or vsz.y > 128 or vsz.z > 256:
		return {ok = false, error = "volume_size_out_of_range", session = null}

	var vscale_p := SgRng.as_float(src.get("voxel_scale", 0.25))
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

	# Validate & decode base voxel volume + replay VOXD deltas (validate base64 before Marshalls!)
	var b64_p := SgRng.as_string(src.get("base_voxel_b64", ""))
	if not bool(b64_p.ok) or String(b64_p.value) == "":
		return {ok = false, error = "missing_base_voxel_data", session = null}
	var b64 := String(b64_p.value)
	if not SgRng.is_valid_base64(b64):
		return {ok = false, error = "invalid_base64_voxel_data", session = null}
	var raw_bytes := Marshalls.base64_to_raw(b64)
	var expected_len := vsz.x * vsz.y * vsz.z
	if raw_bytes.size() != expected_len:
		return {ok = false, error = "corrupt_voxel_byte_length", session = null}

	# Validate per-slot ledgers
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
			var qp := SgRng.as_int((items_in as Dictionary)[ik])
			if not bool(qp.ok) or int(qp.value) < 0:
				return {ok = false, error = "negative_or_bad_item_qty", session = null}
			items_clean[String(ik)] = int(qp.value)
		var stolen_in: Variant = ld.get("stolen_items", [])
		if not (stolen_in is Array):
			return {ok = false, error = "invalid_stolen_items", session = null}
		var stolen_clean: Array[Dictionary] = []
		for si: Variant in (stolen_in as Array):
			if not (si is Dictionary) or SgRng.has_non_finite(si):
				return {ok = false, error = "invalid_stolen_item_row", session = null}
			stolen_clean.append((si as Dictionary).duplicate(true))
		var cr_p := SgRng.as_int(ld.get("crimes_committed", 0))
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

	# Verify canonical state checksum (detects tampering!)
	var computed_hex := SgRng.to_hex64(sess.state_hash())
	if computed_hex != saved_hash_hex:
		return {
			ok = false,
			error = "checksum_mismatch:expected_%s_got_%s" % [saved_hash_hex, computed_hex],
			session = null,
		}

	return {ok = true, error = "", session = sess}
