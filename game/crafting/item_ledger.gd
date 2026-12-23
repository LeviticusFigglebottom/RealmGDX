class_name ItemLedger
extends RefCounted
## Strictly multiplayer-ready Per-Player Item Ledger, Inventory, Containers & Crafting Knowledge
## (MULTIPLAYER_READY.md Rules 1, 2, 4, 6, 7, 9; data/crafting/inventory.json; knowledge.json; docs/SAVES.md LDGR).
##   - ZERO player singletons; ALL state strictly keyed by `player_slot: int` (0..N-1).
##   - Per-slot `(slot, seq)` 64-bit item ID minting so 2+ players NEVER collide on minted IDs.
##   - Every mutation enters via `submit_command(player_slot, kind, args)` or `execute_command(GameCommand)`.
##   - Bounded promotion (`promoted_cap`, default 64 per player) with LRU demotion.
##   - Full SaveGame `LDGR` slot-scoped persistence + lossless $i64 canonical JSON via RealmRng.

const SCHEMA_FORMAT := "realm-item-ledger/1"
const SCHEMA_VERSION := 1
const MAX_CONTAINER_DEPTH := 2
const CARRY_CAPACITY_KG := 40.0
const ITEM_ID_DOMAIN_BIT := 1 << 62     # >= 2^62 > 2^53-1: strictly positive & exercises lossless $i64

const EQUIP_SLOTS: Array[String] = [
	"main_hand",
	"off_hand",
	"back_0",
	"back_1",
	"belt_0",
	"belt_1",
	"ring_0",
	"ring_1",
	"neck",
	"head:under",
	"head:mid",
	"head:over",
	"torso:under",
	"torso:mid",
	"torso:over",
	"arms:mid",
	"arms:over",
	"hands:mid",
	"hands:over",
	"legs:mid",
	"legs:over",
	"feet:mid",
	"feet:over",
	"cloak:cloak",
	"cloak:over",
]
## The quick bar (items lane, 2026-12-21): QUICK_CELLS cells a player fills himself. An entry is {} (empty),
## {"kind": "item", "item_id"} or {"kind": "spell", "name"}. An item that leaves the player leaves its cell.
const QUICK_CELLS := 7
const QUICK_KINDS: Array[String] = ["item", "spell"]
## A container with this flag is not on the body: a home chest, or a heap on the ground. What lies in it weighs nothing on
## its owner, is not in list_items, and cannot be worn or used until it is taken up. `place` says where it stands.
const AWAY := "off_body"

var data: CraftingData
var world_seed: int = 1
var current_tick: int = 100
var current_year: int = 100
var promoted_cap: int = 64
var default_discovery_mode: String = "journal"
var default_variance_knob: float = 1.0
var default_power_cap: float = 1.0
var default_max_quirks: int = 2
var default_cold_short: bool = true
var default_buff_strength: float = 1.0
var default_spoilage_knob: float = 1.0
var durability_wear_scale: float = 1.0
var knob_station_required: bool = true
var knob_settlement_item_cap: int = 8
var knob_regional_spread: float = 1.0
var knob_resource_personality: float = 1.0
var knob_lore_density: float = 1.0
var rng_salt_cnt: int = 0
var rng_salt_crf: int = 0

var _slots: Dictionary = {}              # player_slot: int -> SlotState Dictionary
var _settlement_promoted_items: Dictionary = {}  # settlement_id: int -> Array[int] (LRU oldest first)
var command_log: Array[Dictionary] = []
const COMMAND_LOG_KEEP := 1024
## Goes up whenever anything in any slot changed, so a scene can look once a frame and redraw only then.
var revision := 0


func _init(p_data: CraftingData = null, p_world_seed: int = 1, p_year: int = 100, p_tick: int = 100) -> void:
	data = p_data if p_data != null else CraftingData.new()
	world_seed = p_world_seed
	current_year = p_year
	current_tick = p_tick
	register_command_ops()


## The Chronicle's hour and year (QA rows 3: a blade forged at the anvil in year 5 was dated year 100, where a ledger
## starts): whoever makes, wears or trades a thing outside the command router asks this first.
func keep_time(chronicle: Object) -> ItemLedger:
	if chronicle != null and chronicle.has_method(&"get_year") and chronicle.has_method(&"get_tick"):
		current_year = int(chronicle.call(&"get_year"))
		current_tick = int(chronicle.call(&"get_tick"))
	return self


## Register crafting CommandOps at load time (never modifies game/core/commands/command_ops.gd).
static func register_command_ops() -> void:
	CommandOps.register(&"forge_item", CommandOps.Route.SIM, ["base", "inputs"])
	CommandOps.register(&"cook_dish", CommandOps.Route.SIM, ["template", "inputs"])
	CommandOps.register(&"brew_potion", CommandOps.Route.SIM, ["base", "inputs"])
	CommandOps.register(&"add_loot_hoard", CommandOps.Route.SIM, ["hoard_id"])
	CommandOps.register(&"equip_item", CommandOps.Route.SIM, ["item_id", "equip_slot"])
	CommandOps.register(&"unequip_item", CommandOps.Route.SIM, ["equip_slot"])
	CommandOps.register(&"store_in_container", CommandOps.Route.SIM, ["item_id", "container_id"])
	CommandOps.register(&"remove_from_container", CommandOps.Route.SIM, ["item_id"])
	CommandOps.register(&"add_container", CommandOps.Route.SIM, ["container_id", "type_id"])
	CommandOps.register(&"wear_item", CommandOps.Route.SIM, ["item_id", "hits_lost"])
	CommandOps.register(&"corrode_item", CommandOps.Route.SIM, ["item_id", "steps"])
	CommandOps.register(&"repair_item", CommandOps.Route.SIM, ["item_id"])
	CommandOps.register(&"name_item", CommandOps.Route.SIM, ["item_id", "name"])
	CommandOps.register(&"record_slay", CommandOps.Route.SIM, ["item_id", "victim_name"])
	CommandOps.register(&"transfer_item", CommandOps.Route.SIM, ["item_id", "to_slot"])
	CommandOps.register(&"observe_npc_craft", CommandOps.Route.SIM, ["pattern_key"])
	CommandOps.register(&"assay_material", CommandOps.Route.SIM, ["material"])
	CommandOps.register(&"save_pattern", CommandOps.Route.SIM, ["label", "craft_key_hex"])
	CommandOps.register(&"set_discovery_mode", CommandOps.Route.SIM, ["mode"])
	CommandOps.register(&"set_quick", CommandOps.Route.SIM, ["cell"])
	CommandOps.register(&"put_away", CommandOps.Route.SIM, ["item_id", "container_id"])
	CommandOps.register(&"take_up", CommandOps.Route.SIM, ["item_id"])
	CommandOps.register(SpellBinding.OP, CommandOps.Route.SIM, ["item_id", "binding"])   # cloud SK magic: a spell bound to a blade
	CommandOps.register(&"count_shots", CommandOps.Route.SIM, ["item_id"])   # weapons: arrows in a quiver (ArrowStock)
	SiteLootGrant.register_ops()   # cloud DB loot: add_site_find, return_keepsake (docs/cloud/db/LOOT.md)


## GameSession subsystem hooks (`LDGR` slot-scoped chunk).
func save_chunk_tag() -> String:
	return "LDGR"


func on_join_slot(slot: int, person_id: int, tick: int) -> void:
	current_tick = maxi(current_tick, tick)
	if not _slots.has(slot):
		join_player(slot, person_id, "Slot_%d" % slot)
	else:
		var st: Dictionary = _slots[slot]
		st["active"] = true
		if person_id != 0:
			st["person_id"] = person_id


func on_leave_slot(slot: int) -> void:
	leave_player(slot)


static func resolve_durability_scale(raw: Variant) -> float:
	if raw is String or raw is StringName:
		var key := String(raw).strip_edges().to_lower()
		match key:
			"off", "none", "disabled":
				return 0.0
			"light", "low":
				return 0.4
			"full", "normal", "standard":
				return 1.0
			_:
				if key.is_valid_float():
					return clampf(key.to_float(), 0.0, 3.0)
				return 1.0
	if CraftingData.is_finite_number(raw):
		return clampf(float(raw), 0.0, 3.0)
	return 1.0


func apply_knobs(overrides: Dictionary) -> void:
	if overrides.is_empty():
		return
	if overrides.has("crafting.promoted_cap"):
		var cap_v: Variant = overrides["crafting.promoted_cap"]
		if CraftingData.is_finite_number(cap_v):
			promoted_cap = clampi(int(cap_v), 16, 256)
			for sk: Variant in _slots:
				var st: Dictionary = _slots[sk]
				var plist: Array = st["promoted_item_ids"]
				while plist.size() > promoted_cap:
					var demote_id := int(plist.pop_front())
					var old_it: ItemModel = (st["items"] as Dictionary).get(demote_id, null)
					if old_it != null:
						old_it.promoted = false
	if overrides.has("crafting.discovery"):
		var mode := String(overrides["crafting.discovery"]).strip_edges().to_lower()
		if mode in ["open", "journal", "hidden"]:
			default_discovery_mode = mode
			for sk: Variant in _slots:
				var st: Dictionary = _slots[sk]
				var kn: Dictionary = st["knowledge"]
				kn["discovery_mode"] = mode
	if overrides.has("crafting.variance"):
		var vv: Variant = overrides["crafting.variance"]
		if CraftingData.is_finite_number(vv):
			default_variance_knob = clampf(float(vv), 0.0, 2.0)
	if overrides.has("crafting.power_cap"):
		var pv: Variant = overrides["crafting.power_cap"]
		if CraftingData.is_finite_number(pv):
			default_power_cap = clampf(float(pv), 0.7, 1.3)
	if overrides.has("crafting.max_quirks"):
		var qv: Variant = overrides["crafting.max_quirks"]
		if CraftingData.is_finite_number(qv):
			default_max_quirks = clampi(int(qv), 0, 2)
	if overrides.has("crafting.cold_short"):
		default_cold_short = bool(overrides["crafting.cold_short"])
	if overrides.has("crafting.buff_strength"):
		var bv: Variant = overrides["crafting.buff_strength"]
		if CraftingData.is_finite_number(bv):
			default_buff_strength = clampf(float(bv), 0.0, 2.0)
	if overrides.has("crafting.spoilage"):
		var sv: Variant = overrides["crafting.spoilage"]
		if CraftingData.is_finite_number(sv):
			default_spoilage_knob = clampf(float(sv), 0.0, 3.0)
	if overrides.has("combat.durability"):
		durability_wear_scale = resolve_durability_scale(overrides["combat.durability"])
	if overrides.has("crafting.station_required"):
		knob_station_required = bool(overrides["crafting.station_required"])
	if overrides.has("crafting.settlement_item_cap"):
		var scap_v: Variant = overrides["crafting.settlement_item_cap"]
		if CraftingData.is_finite_number(scap_v):
			knob_settlement_item_cap = clampi(int(scap_v), 0, 32)
			_enforce_all_settlement_item_caps()
	if overrides.has("crafting.regional_spread"):
		var rs_v: Variant = overrides["crafting.regional_spread"]
		if CraftingData.is_finite_number(rs_v):
			knob_regional_spread = clampf(float(rs_v), 0.0, 2.0)
	if overrides.has("crafting.resource_personality"):
		var rp_v: Variant = overrides["crafting.resource_personality"]
		if CraftingData.is_finite_number(rp_v):
			knob_resource_personality = clampf(float(rp_v), 0.0, 2.0)
	if overrides.has("crafting.lore_density"):
		var ld_v: Variant = overrides["crafting.lore_density"]
		if CraftingData.is_finite_number(ld_v):
			knob_lore_density = clampf(float(ld_v), 0.0, 3.0)
	if overrides.has("rng.salt.cnt"):
		rng_salt_cnt = RealmRng.sanitize_salt(overrides["rng.salt.cnt"])
	if overrides.has("rng.salt.crf"):
		rng_salt_crf = RealmRng.sanitize_salt(overrides["rng.salt.crf"])


func compute_regional_profile_delta(base_delta: float) -> float:
	if not is_finite(base_delta):
		return 0.0
	var scale := clampf(knob_regional_spread, 0.0, 2.0)
	if scale <= 0.0:
		return 0.0
	if is_equal_approx(scale, 1.0):
		return base_delta
	return base_delta * scale


func scale_resource_trait_nudge(base_nudge: float) -> float:
	if not is_finite(base_nudge):
		return 0.0
	var scale := clampf(knob_resource_personality, 0.0, 2.0)
	if scale <= 0.0:
		return 0.0
	if is_equal_approx(scale, 1.0):
		return base_nudge
	return base_nudge * scale


func effective_craft_lore_yield(base_count: int) -> int:
	if base_count <= 0:
		return 0
	var scale := clampf(knob_lore_density, 0.0, 3.0)
	if scale <= 0.0:
		return 0
	if is_equal_approx(scale, 1.0):
		return base_count
	return maxi(0, int(round(float(base_count) * scale)))


func check_station_available(required_station: String, station_present: bool = true) -> Dictionary:
	var req := required_station.strip_edges()
	if not knob_station_required:
		return {"ok": true, "relaxed": true, "required_station": req}
	if not station_present and not req.is_empty():
		return {"ok": false, "error": "station_required", "required_station": req}
	return {"ok": true, "relaxed": false, "required_station": req}


func _enforce_station_requirement(domain: String, args: Dictionary, spec: Dictionary) -> Dictionary:
	var default_st := "st.forge" if domain == "forge" else ("st.kitchen" if domain == "cook" else "st.alembic")
	var station_present := bool(args.get("station_present", true))
	var req_station := ""
	if domain == "forge":
		var proc_v: Variant = spec.get("process", {})
		var proc: Dictionary = proc_v if proc_v is Dictionary else {}
		req_station = String(args.get("required_station", proc.get("station", default_st))).strip_edges()
		if not knob_station_required and (req_station.is_empty() or req_station == "none"):
			proc["station"] = default_st
			spec["process"] = proc
	else:
		req_station = String(args.get("required_station", spec.get("station", default_st))).strip_edges()
		if not knob_station_required and (req_station.is_empty() or req_station == "none"):
			spec["station"] = default_st
	if knob_station_required:
		if req_station.is_empty() or req_station == "none":
			return {"ok": false, "error": "station_required", "required_station": default_st}
		if not station_present:
			return {"ok": false, "error": "station_required", "required_station": req_station}
	return {"ok": true, "required_station": req_station}


func promote_settlement_item(settlement_id: int, item_id: int) -> Dictionary:
	if settlement_id <= 0 or item_id == 0:
		return {"ok": false, "error": "invalid_settlement_or_item"}
	var cap := clampi(knob_settlement_item_cap, 0, 32)
	var plist: Array = _settlement_promoted_items.get(settlement_id, [])
	var demoted: Array[int] = []
	if cap <= 0:
		while not plist.is_empty():
			var old_id := int(plist.pop_front())
			demoted.append(old_id)
			_demote_item_if_present(old_id)
		_settlement_promoted_items[settlement_id] = plist
		_demote_item_if_present(item_id)
		return {
			"ok": true,
			"promoted": false,
			"capped": true,
			"settlement_id": settlement_id,
			"item_id": item_id,
			"cap": 0,
			"count": 0,
			"demoted_ids": demoted,
		}
	var existing_idx := plist.find(item_id)
	if existing_idx >= 0:
		plist.remove_at(existing_idx)
	plist.append(item_id)
	while plist.size() > cap:
		var old_id := int(plist.pop_front())
		demoted.append(old_id)
		_demote_item_if_present(old_id)
	_settlement_promoted_items[settlement_id] = plist
	return {
		"ok": true,
		"promoted": true,
		"capped": not demoted.is_empty(),
		"settlement_id": settlement_id,
		"item_id": item_id,
		"cap": cap,
		"count": plist.size(),
		"demoted_ids": demoted,
	}


func get_settlement_promoted_items(settlement_id: int) -> Array[int]:
	var out: Array[int] = []
	if _settlement_promoted_items.has(settlement_id):
		for iid_v: Variant in (_settlement_promoted_items[settlement_id] as Array):
			out.append(int(iid_v))
	return out


func settlement_promoted_count(settlement_id: int) -> int:
	if not _settlement_promoted_items.has(settlement_id):
		return 0
	return (_settlement_promoted_items[settlement_id] as Array).size()


func _enforce_all_settlement_item_caps() -> void:
	var cap := clampi(knob_settlement_item_cap, 0, 32)
	var sids := _settlement_promoted_items.keys()
	sids.sort()
	for sid_v: Variant in sids:
		var plist: Array = _settlement_promoted_items[sid_v]
		while plist.size() > cap:
			var old_id := int(plist.pop_front())
			_demote_item_if_present(old_id)


func _demote_item_if_present(iid: int) -> void:
	for sk: Variant in _slots:
		var st: Dictionary = _slots[sk]
		var it: ItemModel = (st["items"] as Dictionary).get(iid, null)
		if it != null:
			it.promoted = false


func compute_item_freshness(
	item: ItemModel,
	elapsed_days: float,
	ambient_c: float = 15.0,
	container_key: String = "open",
	spoilage_override: float = -1.0
) -> Dictionary:
	if item == null:
		return {"ok": false, "error": "null_item"}
	var spoil_days := float(item.craft_profile.get("spoil_days", item.craft_profile.get("shelf_life_days", 7.0)))
	var eff_spoil := clampf(spoilage_override, 0.0, 3.0) if spoilage_override >= 0.0 else default_spoilage_knob
	return CraftProfile.compute_freshness(data, spoil_days, elapsed_days, ambient_c, container_key, eff_spoil)


## Cloud W: the world's clock, for what a page says of a dish (func() -> int; not saved). `current_tick` is only as new
## as the last command.
var now_fn: Callable = Callable()


func now_tick() -> int:
	return int(now_fn.call()) if now_fn.is_valid() else current_tick


## Decode the minting slot & per-slot sequence number from a minted 64-bit item_id.
static func item_id_slot(iid: int) -> int:
	return (iid >> 42) & 0xFFFFF


static func item_id_seq(iid: int) -> int:
	return (iid >> 22) & 0xFFFFF


## Register / activate a PlayerSlot (no singleton assumption; supports 0..N-1 concurrent slots).
func join_player(
	player_slot: int,
	person_id: int,
	display_name: String,
	settlement: String = "Harrow Ford",
	culture: String = "hearthfolk",
	start_coin: int = 100
) -> Dictionary:
	if player_slot < 0:
		return {"ok": false, "error": "player_slot must be >= 0"}
	if start_coin < 0:
		return {"ok": false, "error": "start_coin must be >= 0"}
	if is_slot_active(player_slot):
		return {"ok": false, "error": "player_slot %d is already active" % player_slot}
	var default_containers: Dictionary = {}
	for cid: String in ["ct.belt_pouch", "ct.pack", "ct.salt_box"]:
		var cdef: Dictionary = data.containers.get(cid, {"volume_l": 8.0, "max_kg": 10.0, "flags": []})
		default_containers[cid] = {
			"id": cid,
			"type_id": cid,
			"volume_l": float(cdef.get("volume_l", 8.0)),
			"max_kg": float(cdef.get("max_kg", 10.0)),
			"flags": (cdef.get("flags", []) as Array).duplicate(),
			"depth": 0,
			"parent_id": "",
			"item_ids": [],
		}
	var eq: Dictionary = {}
	for es: String in EQUIP_SLOTS:
		eq[es] = 0
	_slots[player_slot] = {
		"player_slot": player_slot,
		"active": true,
		"person_id": person_id,
		"name": display_name,
		"settlement": settlement,
		"culture": culture,
		"coin": start_coin,
		"client_seq": 0,
		"craft_serial": 0,
		"meal_serial": 0,
		"next_item_seq": 1,
		"items": {},                 # item_id: int -> ItemModel
		"commodities": {},           # stack_key -> {id, count, freshness_state, quality_band, unit_kg}
		"containers": default_containers,
		"equipment": eq,
		"encumbrance_kg": 0.0,
		"load_frac": 0.0,
		"quickbar": empty_quickbar(),
		"promoted_item_ids": [],
		"knowledge": {
			"discovery_mode": default_discovery_mode,
			"material_axes": {},
			"craft_counts": {},
			"known_patterns": [],
			"discovered_quirks": [],
			"journal": [],
			"npc_observations": {},
			"skills": {"craft": 40.0, "cooking": 40.0, "alchemy": 35.0},
		},
	}
	return {"ok": true, "player_slot": player_slot}


func leave_player(player_slot: int) -> void:
	if _slots.has(player_slot):
		(_slots[player_slot] as Dictionary)["active"] = false


func is_slot_active(player_slot: int) -> bool:
	return _slots.has(player_slot) and bool((_slots[player_slot] as Dictionary).get("active", false))


func active_slots() -> Array[int]:
	var out: Array[int] = []
	var ks := _slots.keys()
	ks.sort()
	for k: Variant in ks:
		var sl := int(k)
		if is_slot_active(sl):
			out.append(sl)
	return out


func slot_state(player_slot: int) -> Dictionary:
	return _slots.get(player_slot, {})


func get_item(player_slot: int, item_id: int) -> ItemModel:
	if not _slots.has(player_slot):
		return null
	var items: Dictionary = (_slots[player_slot] as Dictionary)["items"]
	return items.get(item_id, null)


## Everything `player_slot` has on the body, worn or carried, in id order (not what lies in a chest or on the ground).
func list_items(player_slot: int) -> Array[ItemModel]:
	var out: Array[ItemModel] = []
	if not _slots.has(player_slot):
		return out
	var st: Dictionary = _slots[player_slot]
	var away := _away_ids(st)
	var items: Dictionary = st["items"]
	var ids := items.keys()
	ids.sort()
	for iid: Variant in ids:
		if not away.has(int(iid)):
			out.append(items[iid] as ItemModel)
	return out


static func empty_quickbar() -> Array:
	var out: Array = []
	for _i in QUICK_CELLS:
		out.append({})
	return out


func quickbar(player_slot: int) -> Array:
	var q: Variant = slot_state(player_slot).get("quickbar")
	return q if q is Array else empty_quickbar()


## item_id -> container id, for everything not on the body.
func _away_ids(st: Dictionary) -> Dictionary:
	var out := {}
	var conts: Dictionary = st["containers"]
	for cid: String in conts:
		if AWAY in ((conts[cid] as Dictionary)["flags"] as Array):
			for iid: Variant in (conts[cid] as Dictionary)["item_ids"]:
				out[int(iid)] = cid
	return out


func is_away(player_slot: int, item_id: int) -> bool:
	return _slots.has(player_slot) and _away_ids(_slots[player_slot]).has(item_id)


func list_away(player_slot: int, container_id: String) -> Array[ItemModel]:
	var out: Array[ItemModel] = []
	var st := slot_state(player_slot)
	if st.is_empty() or not (st["containers"] as Dictionary).has(container_id):
		return out
	for iid: Variant in ((st["containers"] as Dictionary)[container_id] as Dictionary)["item_ids"]:
		var it: ItemModel = (st["items"] as Dictionary).get(int(iid), null)
		if it != null:
			out.append(it)
	return out


## Makes (or finds) a chest or a heap that stands somewhere in the world. `place`: plain JSON values.
func ensure_away(player_slot: int, container_id: String, place: Dictionary = {}) -> bool:
	if not is_slot_active(player_slot) or container_id == "":
		return false
	var conts: Dictionary = (_slots[player_slot] as Dictionary)["containers"]
	if conts.has(container_id):
		return AWAY in ((conts[container_id] as Dictionary)["flags"] as Array)
	conts[container_id] = {"id": container_id, "type_id": container_id, "volume_l": 400.0, "max_kg": 400.0, "flags": [AWAY],
		"depth": 0, "parent_id": "", "item_ids": [], "place": place.duplicate(true)}
	return true


# ==============================================================================
# GOODS (commodity stacks): one place for every lane's goods (cloud W ledger, docs/cloud/z/OWNERS.md)
# ==============================================================================
## A stack is `{id, count, freshness_state, quality_band, unit_kg}` plus, only when it applies, `stolen` (true: taken
## from someone; an honest stall will not buy it), `fresh_tick` (the tick it was caught or picked, for freshness) and
## `src` (which lane put it there, for the save audit). On the body stacks live in `commodities`; in a chest or a heap
## (an AWAY container) they live in that container's `goods` and weigh nothing on the owner.
const GOODS_OPTIONAL_KEYS: Array[String] = ["stolen", "fresh_tick", "src"]
const GOODS_DEFAULT_UNIT_KG := 0.25


static func goods_key(id: String, freshness: String = "fresh", quality: String = "common", stolen: bool = false) -> String:
	return "%s|%s|%s%s" % [id, freshness, quality, "|stolen" if stolen else ""]


static func _parse_goods_row(v: Variant) -> Dictionary:
	if not (v is Dictionary):
		return {}
	var cm: Dictionary = v
	var cnt_v: Variant = cm.get("count", 0)
	var ukg_v: Variant = cm.get("unit_kg", GOODS_DEFAULT_UNIT_KG)
	if not CraftingData.is_finite_number(cnt_v) or int(cnt_v) < 0 or not CraftingData.is_finite_number(ukg_v) or float(ukg_v) < 0.0:
		return {}
	var row := {"id": String(cm.get("id", "")), "count": int(cnt_v),
		"freshness_state": String(cm.get("freshness_state", "fresh")),
		"quality_band": String(cm.get("quality_band", "common")), "unit_kg": float(ukg_v)}
	for k: String in GOODS_OPTIONAL_KEYS:
		if cm.has(k):
			row[k] = cm[k]
	return row


## The stacks of `container_id` ("" = on the body), or an empty Dictionary if there is no such place.
func _goods_store(player_slot: int, container_id: String, make: bool) -> Variant:
	var st := slot_state(player_slot)
	if st.is_empty():
		return null
	if container_id == "":
		return st["commodities"]
	var conts: Dictionary = st["containers"]
	if not conts.has(container_id):
		return null
	var c: Dictionary = conts[container_id]
	if not (c.get("goods") is Dictionary):
		if not make:
			return {}
		c["goods"] = {}
	return c["goods"]


## How many of `id` lie in `container_id` ("" = carried). stolen: -1 any, 0 honest only, 1 stolen only.
func goods_count(player_slot: int, id: String, container_id: String = "", stolen: int = -1) -> int:
	var store: Variant = _goods_store(player_slot, container_id, false)
	if not (store is Dictionary):
		return 0
	var n := 0
	for k: Variant in store:
		var r: Dictionary = (store as Dictionary)[k]
		if String(r.get("id", "")) != id:
			continue
		var is_st := bool(r.get("stolen", false))
		if stolen == -1 or (stolen == 1) == is_st:
			n += int(r.get("count", 0))
	return n


## Every stack in `container_id` ("" = carried), sorted by key; copies.
func goods_rows(player_slot: int, container_id: String = "") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var store: Variant = _goods_store(player_slot, container_id, false)
	if not (store is Dictionary):
		return out
	var ks := (store as Dictionary).keys()
	ks.sort()
	for k: Variant in ks:
		var r: Dictionary = (store as Dictionary)[k]
		if int(r.get("count", 0)) > 0:
			var c := r.duplicate(true)
			c["key"] = String(k)
			out.append(c)
	return out


## Adds `n` of `id`. opts: freshness, quality, unit_kg, stolen, fresh_tick, src. Returns the count added (0 on refusal).
func add_goods(player_slot: int, id: String, n: int, opts: Dictionary = {}, container_id: String = "") -> int:
	if id == "" or n <= 0 or not is_slot_active(player_slot):
		return 0
	var store: Variant = _goods_store(player_slot, container_id, true)
	if not (store is Dictionary):
		return 0
	var stolen := bool(opts.get("stolen", false))
	var key := goods_key(id, String(opts.get("freshness", "fresh")), String(opts.get("quality", "common")), stolen)
	var d: Dictionary = store
	# Dated goods (a catch, a pick) and undated ones (bought, hunted) of one kind lie in stacks of their own: the
	# butcher's meat does not take the age of the fish it lies beside.
	if d.get(key) is Dictionary and (d[key] as Dictionary).has("fresh_tick") != opts.has("fresh_tick"):
		key += "|dated" if opts.has("fresh_tick") else "|undated"
	if d.get(key) is Dictionary:
		var r: Dictionary = d[key]
		var old_n := int(r.get("count", 0))
		r["count"] = old_n + n
		if opts.has("fresh_tick"):   # a mixed stack is as old as its oldest part, weighted
			r["fresh_tick"] = int((int(r.get("fresh_tick", opts["fresh_tick"])) * old_n + int(opts["fresh_tick"]) * n) / (old_n + n))
	else:
		var row := {"id": id, "count": n, "freshness_state": String(opts.get("freshness", "fresh")),
			"quality_band": String(opts.get("quality", "common")),
			"unit_kg": float(opts.get("unit_kg", GOODS_DEFAULT_UNIT_KG))}
		if stolen:
			row["stolen"] = true
		if opts.has("fresh_tick"):
			row["fresh_tick"] = int(opts["fresh_tick"])
		if opts.has("src"):
			row["src"] = String(opts["src"])
		d[key] = row
	_recompute_encumbrance(slot_state(player_slot))
	revision += 1
	return n


## Takes up to `n` of `id` out of `container_id`, honest stacks before stolen ones unless `stolen` says otherwise
## (-1 any, 0 honest only, 1 stolen only), oldest (lowest fresh_tick) first. Returns the rows taken (with their counts).
func take_goods(player_slot: int, id: String, n: int, container_id: String = "", stolen: int = -1) -> Array[Dictionary]:
	var taken: Array[Dictionary] = []
	var store: Variant = _goods_store(player_slot, container_id, false)
	if not (store is Dictionary) or n <= 0:
		return taken
	var d: Dictionary = store
	var keys: Array = []
	for k: Variant in d:
		var r: Dictionary = d[k]
		var is_st := bool(r.get("stolen", false))
		if String(r.get("id", "")) == id and (stolen == -1 or (stolen == 1) == is_st):
			keys.append(k)
	keys.sort_custom(func(a: Variant, b: Variant) -> bool:
		var ra: Dictionary = d[a]
		var rb: Dictionary = d[b]
		var sa := int(ra.get("stolen", false))
		var sb := int(rb.get("stolen", false))
		if sa != sb:
			return sa < sb
		var ta := int(ra.get("fresh_tick", 0))
		var tb := int(rb.get("fresh_tick", 0))
		if ta != tb:
			return ta < tb
		return String(a) < String(b))
	var rem := n
	for k: Variant in keys:
		if rem <= 0:
			break
		var r: Dictionary = d[k]
		var take := mini(rem, int(r.get("count", 0)))
		if take <= 0:
			continue
		var part := r.duplicate(true)
		part["count"] = take
		taken.append(part)
		r["count"] = int(r["count"]) - take
		rem -= take
		if int(r["count"]) <= 0:
			d.erase(k)
	if not taken.is_empty():
		_recompute_encumbrance(slot_state(player_slot))
		revision += 1
	return taken


## Puts rows taken by take_goods back somewhere (a move, a sale undone). Returns the count placed.
func put_goods_rows(player_slot: int, rows: Array, container_id: String = "") -> int:
	var placed := 0
	for r_v: Variant in rows:
		var r: Dictionary = r_v
		var opts := {"freshness": r.get("freshness_state", "fresh"), "quality": r.get("quality_band", "common"),
			"unit_kg": r.get("unit_kg", GOODS_DEFAULT_UNIT_KG), "stolen": r.get("stolen", false)}
		for k: String in ["fresh_tick", "src"]:
			if r.has(k):
				opts[k] = r[k]
		placed += add_goods(player_slot, String(r.get("id", "")), int(r.get("count", 0)), opts, container_id)
	return placed


## Moves up to `n` of `id` between the body ("") and a container, keeping every stack's marks. A move, not a copy.
func move_goods(player_slot: int, id: String, n: int, from_container: String, to_container: String) -> int:
	if from_container == to_container or _goods_store(player_slot, to_container, true) == null:
		return 0
	var rows := take_goods(player_slot, id, n, from_container)
	return put_goods_rows(player_slot, rows, to_container)


## Takes an item out of the slot for good (sold, eaten, given to the world). Its worn slot and quick cell are freed.
func remove_item(player_slot: int, item_id: int) -> ItemModel:
	var st := slot_state(player_slot)
	if st.is_empty():
		return null
	var it: ItemModel = (st["items"] as Dictionary).get(item_id, null)
	if it == null:
		return null
	_remove_item_from_all_containers(st, item_id)
	_let_go(st, item_id)
	revision += 1
	(st["items"] as Dictionary).erase(item_id)
	(st["promoted_item_ids"] as Array).erase(item_id)
	_recompute_encumbrance(st)
	return it


## Off the body and off the quick bar.
func _let_go(st: Dictionary, iid: int) -> void:
	var eq: Dictionary = st["equipment"]
	for k: String in eq:
		if int(eq[k]) == iid:
			eq[k] = 0
	var q: Array = st.get("quickbar", [])
	for i in q.size():
		if int((q[i] as Dictionary).get("item_id", 0)) == iid:
			q[i] = {}


func _cmd_set_quick(st: Dictionary, args: Dictionary) -> Dictionary:
	var cell := int(args.get("cell", 0))
	if cell < 1 or cell > QUICK_CELLS:
		return {"ok": false, "error": "quick cell %d is not 1..%d" % [cell, QUICK_CELLS]}
	var q: Array = st["quickbar"]
	var kind := String(args.get("kind", ""))
	if kind == "":
		q[cell - 1] = {}
		return {"ok": true, "cell": cell}
	if not kind in QUICK_KINDS:
		return {"ok": false, "error": "unknown quick entry '%s'" % kind}
	var entry := {"kind": kind}
	if kind == "item":
		var iid := int(args.get("item_id", 0))
		if not (st["items"] as Dictionary).has(iid) or _away_ids(st).has(iid):
			return {"ok": false, "error": "item %d is not carried" % iid}
		entry["item_id"] = iid
	else:
		entry["name"] = String(args.get("name", ""))
	var was: Dictionary = q[cell - 1]
	for i in q.size():
		if i != cell - 1 and _same_quick(q[i], entry):
			q[i] = was                      # one thing, one cell: moving it swaps the two
			break
	q[cell - 1] = entry
	return {"ok": true, "cell": cell, "entry": entry.duplicate()}


static func _same_quick(a: Dictionary, b: Dictionary) -> bool:
	return String(a.get("kind", "")) == String(b["kind"]) and int(a.get("item_id", 0)) == int(b.get("item_id", 0)) and String(a.get("name", "")) == String(b.get("name", ""))


func _cmd_put_away(player_slot: int, st: Dictionary, args: Dictionary) -> Dictionary:
	var iid := int(args.get("item_id", 0))
	var cid := String(args.get("container_id", ""))
	if not (st["items"] as Dictionary).has(iid):
		return {"ok": false, "error": "item %d not found in slot" % iid}
	if not ensure_away(player_slot, cid, args.get("place", {}) if args.get("place") is Dictionary else {}):
		return {"ok": false, "error": "'%s' is not a place to leave things" % cid}
	_remove_item_from_all_containers(st, iid)
	_let_go(st, iid)
	((st["containers"] as Dictionary)[cid] as Dictionary)["item_ids"].append(iid)
	return {"ok": true, "container_id": cid, "item_id": iid}


func _cmd_take_up(st: Dictionary, args: Dictionary) -> Dictionary:
	var iid := int(args.get("item_id", 0))
	var cid := String(_away_ids(st).get(iid, ""))
	if cid == "":
		return {"ok": false, "error": "item %d does not lie anywhere" % iid}
	_remove_item_from_all_containers(st, iid)
	if cid.begins_with("ground.") and (((st["containers"] as Dictionary)[cid] as Dictionary)["item_ids"] as Array).is_empty():
		(st["containers"] as Dictionary).erase(cid)
	return {"ok": true, "item_id": iid, "container_id": cid}


## Execute a canonical GameCommand routed from CommandBus (supports built-in & registered ops).
func execute_command(cmd: GameCommand) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null GameCommand"}
	var op_s := String(cmd.op)
	var a: Dictionary = cmd.args
	if op_s == "craft":
		var dom := String(a.get("domain", "forge"))
		var spec: Dictionary = a.get("spec", a) if a.get("spec") is Dictionary else a
		if dom == "cook":
			return submit_command(cmd.slot, "cook_dish", spec)
		if dom == "alchemy":
			return submit_command(cmd.slot, "brew_potion", spec)
		return submit_command(cmd.slot, "forge_item", spec)
	if op_s == "give_item":
		return submit_command(cmd.slot, "transfer_item", {
			"to_slot": int(a.get("to", -1)),
			"item_id": int(a.get("item", 0)),
			"price_cp": int(a.get("price_cp", 0)),
		})
	return submit_command(cmd.slot, op_s, a)


## Authoritative command entry point (MULTIPLAYER_READY Rule 2).
func submit_command(player_slot: int, kind: String, args: Dictionary = {}) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "player_slot %d is not active" % player_slot}
	var st: Dictionary = _slots[player_slot]
	var next_seq := int(st["client_seq"]) + 1
	var prev_tick := current_tick
	current_tick += 1

	var res: Dictionary
	match kind:
		"forge_item":
			res = _cmd_forge_item(player_slot, st, args)
		"cook_dish":
			res = _cmd_cook_dish(player_slot, st, args)
		"brew_potion":
			res = _cmd_brew_potion(player_slot, st, args)
		"add_loot_hoard":
			res = _cmd_add_loot_hoard(player_slot, st, args)
		"equip_item":
			res = _cmd_equip_item(st, args)
		"unequip_item":
			res = _cmd_unequip_item(st, args)
		"store_in_container":
			res = _cmd_store_in_container(st, args)
		"remove_from_container":
			res = _cmd_remove_from_container(st, args)
		"add_container":
			res = _cmd_add_container(st, args)
		"wear_item":
			res = _cmd_wear_item(st, args)
		"corrode_item":
			res = _cmd_corrode_item(st, args)
		"repair_item":
			res = _cmd_repair_item(st, args)
		"name_item":
			res = _cmd_name_item(st, args)
		"record_slay":
			res = _cmd_record_slay(st, args)
		"transfer_item":
			res = _cmd_transfer_item(player_slot, st, args)
		"observe_npc_craft":
			res = _cmd_observe_npc_craft(st, args)
		"assay_material":
			res = _cmd_assay_material(st, args)
		"save_pattern":
			res = _cmd_save_pattern(st, args)
		"set_discovery_mode":
			res = _cmd_set_discovery_mode(st, args)
		"set_quick":
			res = _cmd_set_quick(st, args)
		"put_away":
			res = _cmd_put_away(player_slot, st, args)
		"take_up":
			res = _cmd_take_up(st, args)
		"count_shots":
			res = _cmd_count_shots(st, args)
		"add_site_find":   # cloud DB loot: a site dungeon's meant things, coin and goods
			res = SiteLootGrant.add_site_find(self, player_slot, st, args)
		"return_keepsake":   # cloud DB loot: a keepsake goes home
			res = SiteLootGrant.return_keepsake(self, player_slot, st, args)
		"set_binding":   # cloud SK magic: craft_profile.binding, the one write to it
			res = SpellBinding.set_on(st, args)
		_:
			current_tick = prev_tick
			return {"ok": false, "error": "unknown ledger command '%s'" % kind}

	if res.get("ok", false):
		revision += 1
		st["client_seq"] = next_seq
		_recompute_encumbrance(st)
		command_log.append({
			"player_slot": player_slot,
			"client_seq": next_seq,
			"tick": current_tick,
			"kind": kind,
		})
		if command_log.size() > COMMAND_LOG_KEEP:   # cloud Z: saved with the ledger; the newest only in a long game
			command_log = command_log.slice(command_log.size() - (COMMAND_LOG_KEEP >> 1))
	else:
		current_tick = prev_tick
	return res


## Takes an ItemModel made outside the ledger (a starting kit, an heirloom rolled by LootRoller.roll_npc_weapon)
## into `player_slot`'s satchel under a freshly minted per-slot id, optionally equipping it. The item's own id is
## replaced, so ids stay collision-free per slot. Returns {ok, item_id, equip_slot}.
func add_item(player_slot: int, item: ItemModel, equip_slot: String = "") -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "player_slot %d is not active" % player_slot}
	if item == null:
		return {"ok": false, "error": "null item"}
	if equip_slot != "" and not (equip_slot in EQUIP_SLOTS):
		return {"ok": false, "error": "unknown equip slot '%s'" % equip_slot}
	var st: Dictionary = _slots[player_slot]
	var uid := _alloc_item_id(player_slot)
	item.item_id = uid
	revision += 1
	(st["items"] as Dictionary)[uid] = item
	if item.promoted:
		_track_promotion(st, uid)
	if equip_slot != "":
		(st["equipment"] as Dictionary)[equip_slot] = uid
	_recompute_encumbrance(st)
	return {"ok": true, "item_id": uid, "equip_slot": equip_slot}


## Collision-free per-slot (slot, seq) 64-bit item ID minting via canonical RealmRng.
## Layout: bit62 = domain tag (1 -> value > 2^53-1), bits42..61 = slot (20b), bits22..41 = seq (20b), bits0..21 = salt (22b).
func _alloc_item_id(player_slot: int) -> int:
	var st: Dictionary = _slots[player_slot]
	var seq := int(st.get("next_item_seq", 1))
	st["next_item_seq"] = seq + 1
	var salt := RealmRng.draw_u64(world_seed, player_slot + 1, RealmRng.STREAM_SYS_ID_SALT, seq, 0x0E10) & 0x3FFFFF
	return ITEM_ID_DOMAIN_BIT | ((player_slot & 0xFFFFF) << 42) | ((seq & 0xFFFFF) << 22) | salt


func _cmd_forge_item(player_slot: int, st: Dictionary, args: Dictionary) -> Dictionary:
	var spec: Dictionary = args.duplicate(true)
	var st_chk := _enforce_station_requirement("forge", args, spec)
	if not bool(st_chk["ok"]):
		return st_chk
	spec["world_seed"] = RealmRng.salt_seed(world_seed, rng_salt_crf)
	spec["crafter_id"] = int(st["person_id"])
	spec["craft_serial"] = int(st["craft_serial"]) + 1
	if not spec.has("culture"):
		spec["culture"] = String(st["culture"])
	if not spec.has("variance_knob"):
		spec["variance_knob"] = default_variance_knob
	if not spec.has("power_cap"):
		spec["power_cap"] = default_power_cap
	if not spec.has("max_quirks"):
		spec["max_quirks"] = default_max_quirks
	var allow_cold_short := bool(args.get("cold_short", args.get("allow_cold_short", default_cold_short)))
	var prof := CraftProfile.derive_forge(data, spec)
	if not prof.ok:
		return {"ok": false, "error": "; ".join(prof.get("errors", ["forge failed"]))}
	if not allow_cold_short:
		var elig_out: Array[String] = []
		for qv: Variant in (prof.get("quirks_eligible", []) as Array):
			var qs := String(qv)
			if qs != "cold_short":
				elig_out.append(qs)
		var eff_max_q := clampi(int(spec.get("max_quirks", default_max_quirks)), 0, 2)
		var chosen_out: Array[String] = []
		var used_excl: Dictionary = {}
		for qid: String in elig_out:
			if chosen_out.size() >= eff_max_q:
				break
			var grp := String((data.quirks.get(qid, {}) as Dictionary).get("group", ""))
			if grp == "sanctity" and used_excl.has(grp):
				continue
			chosen_out.append(qid)
			if grp == "sanctity":
				used_excl[grp] = true
		prof["quirks_eligible"] = elig_out
		prof["quirks"] = chosen_out

	st["craft_serial"] = int(st["craft_serial"]) + 1
	var iid := _alloc_item_id(player_slot)
	var item := ItemModel.create_forged(data, iid, spec, prof, {
		"maker_id": int(st["person_id"]),
		"maker_name": String(st["name"]),
		"origin_settlement": String(args.get("settlement", st["settlement"])),
		"origin_biome": String(args.get("biome", "fen")),
		"year": current_year,
		"tick": current_tick,
		"owner_of_record": int(st["person_id"]),
		"holder_id": int(st["person_id"]),
	})
	(st["items"] as Dictionary)[iid] = item
	_record_craft_knowledge(st, "forge", spec, prof, item)
	return {"ok": true, "item_id": iid, "item": item, "profile": prof}


func _cmd_cook_dish(player_slot: int, st: Dictionary, args: Dictionary) -> Dictionary:
	var spec: Dictionary = args.duplicate(true)
	var st_chk := _enforce_station_requirement("cook", args, spec)
	if not bool(st_chk["ok"]):
		return st_chk
	if not spec.has("eater_culture"):
		spec["eater_culture"] = String(st["culture"])
	if not spec.has("buff_strength"):
		spec["buff_strength"] = default_buff_strength
	var spoil_knob := clampf(float(args.get("spoilage_knob", default_spoilage_knob)), 0.0, 3.0)
	var prof := CraftProfile.derive_cook(data, spec)
	if not prof.ok:
		return {"ok": false, "error": "; ".join(prof.get("errors", ["cook failed"]))}
	if not is_equal_approx(spoil_knob, 1.0):
		if spoil_knob <= 0.0:
			prof["spoil_days"] = 99999.0
		else:
			prof["spoil_days"] = clampf(round((float(prof.get("spoil_days", 2.0)) / spoil_knob) * 10.0) / 10.0, 0.5, 99999.0)

	st["meal_serial"] = int(st["meal_serial"]) + 1
	var iid := _alloc_item_id(player_slot)
	var crf_seed := RealmRng.salt_seed(world_seed, rng_salt_crf)
	var item := ItemModel.create_cooked(data, iid, spec, prof, {
		"world_seed": crf_seed,
		"maker_id": int(st["person_id"]),
		"maker_name": String(st["name"]),
		"origin_settlement": String(args.get("settlement", st["settlement"])),
		"origin_biome": String(args.get("biome", "fen")),
		"year": current_year,
		"tick": current_tick,
		"owner_of_record": int(st["person_id"]),
		"holder_id": int(st["person_id"]),
	})
	(st["items"] as Dictionary)[iid] = item
	_record_craft_knowledge(st, "cook", spec, prof, item)
	return {"ok": true, "item_id": iid, "item": item, "profile": prof}


func _cmd_brew_potion(player_slot: int, st: Dictionary, args: Dictionary) -> Dictionary:
	var spec: Dictionary = args.duplicate(true)
	var st_chk := _enforce_station_requirement("alchemy", args, spec)
	if not bool(st_chk["ok"]):
		return st_chk
	var spoil_knob := clampf(float(args.get("spoilage_knob", default_spoilage_knob)), 0.0, 3.0)
	var prof := CraftProfile.derive_alchemy(data, spec)
	if not prof.ok:
		return {"ok": false, "error": "; ".join(prof.get("errors", ["alchemy failed"]))}
	if not is_equal_approx(spoil_knob, 1.0):
		if spoil_knob <= 0.0:
			prof["shelf_life_days"] = 99999
		else:
			prof["shelf_life_days"] = clampi(int(round(float(prof.get("shelf_life_days", 90)) / spoil_knob)), 1, 99999)

	st["craft_serial"] = int(st["craft_serial"]) + 1
	var iid := _alloc_item_id(player_slot)
	var crf_seed := RealmRng.salt_seed(world_seed, rng_salt_crf)
	var item := ItemModel.create_alchemical(data, iid, spec, prof, {
		"world_seed": crf_seed,
		"maker_id": int(st["person_id"]),
		"maker_name": String(st["name"]),
		"origin_settlement": String(args.get("settlement", st["settlement"])),
		"origin_biome": String(args.get("biome", "fen")),
		"year": current_year,
		"tick": current_tick,
		"owner_of_record": int(st["person_id"]),
		"holder_id": int(st["person_id"]),
	})
	(st["items"] as Dictionary)[iid] = item
	_record_craft_knowledge(st, "alchemy", spec, prof, item)
	return {"ok": true, "item_id": iid, "item": item, "profile": prof}


func _cmd_add_loot_hoard(player_slot: int, st: Dictionary, args: Dictionary) -> Dictionary:
	var hoard_id := String(args.get("hoard_id", "goblin_hoard"))
	var lair_id := int(args.get("lair_id", 101))
	var biome := String(args.get("biome", "fen"))
	var rich_v: Variant = args.get("loot_richness", 1.0)
	if not CraftingData.is_finite_number(rich_v) or float(rich_v) <= 0.0:
		return {"ok": false, "error": "invalid loot_richness %s" % str(rich_v)}
	var cur_seq := int(st.get("next_item_seq", 1))
	var preview_id_base := (RealmRng.draw_u64(world_seed, player_slot + 1, RealmRng.STREAM_SYS_ID_SALT, cur_seq, lair_id) & 0x0000ffffffffffff)
	var cnt_seed := RealmRng.salt_seed(world_seed, rng_salt_cnt)
	var rolled := LootRoller.roll_hoard(data, hoard_id, cnt_seed, lair_id, biome,
			String(args.get("origin_settlement", st["settlement"])), current_year, current_tick, {
				"loot_richness": float(rich_v),
				"looter_id": int(st["person_id"]),
				"looter_name": String(st["name"]),
				"found_place": String(args.get("found_place", hoard_id.replace("_", " "))),
				"item_id_base": preview_id_base,
			})
	if not rolled.ok:
		return rolled
	st["coin"] = int(st["coin"]) + int(rolled.coin_cp)
	var added_ids: Array[int] = []
	for it: ItemModel in rolled.items:
		var uid := _alloc_item_id(player_slot)
		it.item_id = uid
		(st["items"] as Dictionary)[uid] = it
		added_ids.append(uid)
		if it.promoted:
			_track_promotion(st, uid)
	for comm: Dictionary in rolled.commodities:
		var skey := "%s|fresh|common" % String(comm["id"])
		var comms: Dictionary = st["commodities"]
		if comms.has(skey):
			(comms[skey] as Dictionary)["count"] = int((comms[skey] as Dictionary)["count"]) + int(comm["count"])
		else:
			comms[skey] = {
				"id": String(comm["id"]),
				"count": int(comm["count"]),
				"freshness_state": "fresh",
				"quality_band": "common",
				"unit_kg": 0.25,
			}
	return {
		"ok": true,
		"hoard_id": hoard_id,
		"coin_cp": int(rolled.coin_cp),
		"item_ids": added_ids,
		"commodities_count": (rolled.commodities as Array).size(),
	}


func _cmd_equip_item(st: Dictionary, args: Dictionary) -> Dictionary:
	var iid := int(args.get("item_id", 0))
	var eq_slot := String(args.get("equip_slot", "main_hand"))
	if not (eq_slot in EQUIP_SLOTS):
		return {"ok": false, "error": "unknown equip slot '%s'" % eq_slot}
	var items: Dictionary = st["items"]
	if not items.has(iid):
		return {"ok": false, "error": "item %d not in slot inventory" % iid}
	if _away_ids(st).has(iid):
		return {"ok": false, "error": "item %d is not on you: take it up first" % iid}
	var it: ItemModel = items[iid]
	_remove_item_from_all_containers(st, iid)
	var eq: Dictionary = st["equipment"]
	for k: String in eq:
		if int(eq[k]) == iid:
			eq[k] = 0
	eq[eq_slot] = iid
	it.last_referenced_tick = current_tick
	return {"ok": true, "equip_slot": eq_slot, "item_id": iid}


func _cmd_unequip_item(st: Dictionary, args: Dictionary) -> Dictionary:
	var eq_slot := String(args.get("equip_slot", ""))
	var eq: Dictionary = st["equipment"]
	if not eq.has(eq_slot):
		return {"ok": false, "error": "unknown equip slot '%s'" % eq_slot}
	var prev := int(eq[eq_slot])
	eq[eq_slot] = 0
	return {"ok": true, "equip_slot": eq_slot, "unequipped_item_id": prev}


func _cmd_add_container(st: Dictionary, args: Dictionary) -> Dictionary:
	var cid := String(args.get("container_id", ""))
	var type_id := String(args.get("type_id", cid))
	var parent_id := String(args.get("parent_id", ""))
	if not data.containers.has(type_id):
		return {"ok": false, "error": "unknown container type '%s'" % type_id}
	var containers: Dictionary = st["containers"]
	if cid == "":
		cid = type_id
	if containers.has(cid):
		return {"ok": false, "error": "container '%s' already exists" % cid}
	var depth := 0
	if parent_id != "":
		if not containers.has(parent_id):
			return {"ok": false, "error": "parent container '%s' does not exist" % parent_id}
		depth = int((containers[parent_id] as Dictionary)["depth"]) + 1
		if depth >= MAX_CONTAINER_DEPTH:
			return {"ok": false, "error": "container nesting depth exceeds max (%d)" % MAX_CONTAINER_DEPTH}
	var cdef: Dictionary = data.containers[type_id]
	containers[cid] = {
		"id": cid,
		"type_id": type_id,
		"volume_l": float(cdef.get("volume_l", 5.0)),
		"max_kg": float(cdef.get("max_kg", 8.0)),
		"flags": (cdef.get("flags", []) as Array).duplicate(),
		"depth": depth,
		"parent_id": parent_id,
		"item_ids": [],
	}
	return {"ok": true, "container_id": cid, "depth": depth}


func _cmd_store_in_container(st: Dictionary, args: Dictionary) -> Dictionary:
	var iid := int(args.get("item_id", 0))
	var cid := String(args.get("container_id", "ct.pack"))
	var items: Dictionary = st["items"]
	var containers: Dictionary = st["containers"]
	if not items.has(iid):
		return {"ok": false, "error": "item %d not found in slot" % iid}
	if not containers.has(cid):
		return {"ok": false, "error": "container '%s' not found" % cid}
	var it: ItemModel = items[iid]
	var cont: Dictionary = containers[cid]
	if it.bulky and String(cont["type_id"]) in ["ct.pack", "ct.belt_pouch", "ct.satchel", "ct.bandolier"]:
		return {"ok": false, "error": "bulky item (>1.2m) cannot fit inside '%s' (use back slot)" % cid}
	var used_l := 0.0
	var used_kg := 0.0
	for existing_id: Variant in cont["item_ids"]:
		if int(existing_id) == iid:
			return {"ok": true, "container_id": cid, "item_id": iid}
		var ex_it: ItemModel = items.get(int(existing_id), null)
		if ex_it != null:
			used_l += ex_it.volume_l
			used_kg += ex_it.effective_weight_kg()
	if used_l + it.volume_l > float(cont["volume_l"]) + 1e-6:
		return {"ok": false, "error": "container '%s' volume exceeded (%.2f + %.2f > %.2f l)" % [cid, used_l, it.volume_l, float(cont["volume_l"])]}
	if used_kg + it.effective_weight_kg() > float(cont["max_kg"]) + 1e-6:
		return {"ok": false, "error": "container '%s' max_kg exceeded (%.2f + %.2f > %.2f kg)" % [cid, used_kg, it.effective_weight_kg(), float(cont["max_kg"])]}
	_remove_item_from_all_containers(st, iid)
	var eq: Dictionary = st["equipment"]
	for k: String in eq:
		if int(eq[k]) == iid:
			eq[k] = 0
	(cont["item_ids"] as Array).append(iid)
	return {"ok": true, "container_id": cid, "item_id": iid}


func _cmd_remove_from_container(st: Dictionary, args: Dictionary) -> Dictionary:
	var iid := int(args.get("item_id", 0))
	if not (st["items"] as Dictionary).has(iid):
		return {"ok": false, "error": "item %d not found in slot" % iid}
	if not _remove_item_from_all_containers(st, iid):
		return {"ok": false, "error": "item %d is not stored in any container" % iid}
	return {"ok": true, "item_id": iid}


func _remove_item_from_all_containers(st: Dictionary, iid: int) -> bool:
	var removed := false
	var containers: Dictionary = st["containers"]
	for cid: String in containers:
		var arr: Array = (containers[cid] as Dictionary)["item_ids"]
		var idx := arr.find(iid)
		if idx >= 0:
			arr.remove_at(idx)
			removed = true
	return removed


func _cmd_wear_item(st: Dictionary, args: Dictionary) -> Dictionary:
	var iid := int(args.get("item_id", 0))
	var raw_hits := int(args.get("hits_lost", 0))
	var it: ItemModel = (st["items"] as Dictionary).get(iid, null)
	if it == null:
		return {"ok": false, "error": "item %d not found" % iid}
	if raw_hits <= 0:
		return it.apply_wear(raw_hits, current_tick, current_year, int(st["person_id"]), String(st["name"]),
				String(args.get("place", st["settlement"])), String(args.get("details", "")))
	var wear_scale := resolve_durability_scale(args["durability_scale"]) if args.has("durability_scale") else durability_wear_scale
	if wear_scale <= 0.0:
		var cur_state := String(it.condition.get("state", "sound"))
		return {
			"ok": true,
			"prev_state": cur_state,
			"state": cur_state,
			"durability_hits": int(it.condition.get("durability_hits", 0)),
			"wear_skipped": true,
		}
	var eff_hits := raw_hits if is_equal_approx(wear_scale, 1.0) else maxi(1, int(round(float(raw_hits) * wear_scale)))
	return it.apply_wear(eff_hits, current_tick, current_year, int(st["person_id"]), String(st["name"]),
			String(args.get("place", st["settlement"])), String(args.get("details", "")))


## A quiver has `left` arrows now; a bow has had its first quiver (`outfitted`).
func _cmd_count_shots(st: Dictionary, args: Dictionary) -> Dictionary:
	var it: ItemModel = (st["items"] as Dictionary).get(int(args.get("item_id", 0)), null)
	if it == null:
		return {"ok": false, "error": "item %d not found" % int(args.get("item_id", 0))}
	if bool(args.get("outfitted", false)):
		it.craft_spec["outfitted"] = true
	if args.has("left"):
		if not ArrowStock.is_stock(it):
			return {"ok": false, "error": "holds no shots"}
		it.craft_spec["left"] = clampi(int(args["left"]), 0, ArrowStock.FULL)
	return {"ok": true, "error": ""}


func _cmd_corrode_item(st: Dictionary, args: Dictionary) -> Dictionary:
	var iid := int(args.get("item_id", 0))
	var steps := int(args.get("steps", 1))
	var it: ItemModel = (st["items"] as Dictionary).get(iid, null)
	if it == null:
		return {"ok": false, "error": "item %d not found" % iid}
	return it.apply_corrosion(steps, current_tick, current_year,
			String(args.get("place", st["settlement"])), String(args.get("cause", "rot_ooze")))


func _cmd_repair_item(st: Dictionary, args: Dictionary) -> Dictionary:
	var iid := int(args.get("item_id", 0))
	var it: ItemModel = (st["items"] as Dictionary).get(iid, null)
	if it == null:
		return {"ok": false, "error": "item %d not found" % iid}
	return it.repair(int(args.get("smith_id", st["person_id"])), String(args.get("smith_name", st["name"])),
			String(args.get("settlement", st["settlement"])), current_tick, current_year,
			float(args.get("reach", 1.0)), bool(args.get("remake", false)))  # cloud W: MendRules, set by StationCraft only


func _cmd_name_item(st: Dictionary, args: Dictionary) -> Dictionary:
	var iid := int(args.get("item_id", 0))
	var new_name := String(args.get("name", "")).strip_edges()
	if new_name == "":
		return {"ok": false, "error": "name cannot be empty"}
	var it: ItemModel = (st["items"] as Dictionary).get(iid, null)
	if it == null:
		return {"ok": false, "error": "item %d not found" % iid}
	it.set_custom_name(data, new_name, current_tick, current_year, int(st["person_id"]), String(st["name"]), String(st["settlement"]))
	return {"ok": true, "item_id": iid, "display_name": it.display_name}


func _cmd_record_slay(st: Dictionary, args: Dictionary) -> Dictionary:
	var iid := int(args.get("item_id", 0))
	var victim := String(args.get("victim_name", "")).strip_edges()
	if victim == "":
		return {"ok": false, "error": "victim_name required"}
	var it: ItemModel = (st["items"] as Dictionary).get(iid, null)
	if it == null:
		return {"ok": false, "error": "item %d not found" % iid}
	it.record_slay(data, victim, current_tick, current_year, int(st["person_id"]), String(st["name"]),
			String(args.get("place", st["settlement"])))
	if it.promoted:
		_track_promotion(st, iid)
	return {"ok": true, "item_id": iid, "display_name": it.display_name, "promoted": it.promoted}


## Transfer/trade an item between two active player slots (leaves all other slots 100% untouched!).
func _cmd_transfer_item(from_slot: int, from_st: Dictionary, args: Dictionary) -> Dictionary:
	var to_slot := int(args.get("to_slot", -1))
	var iid := int(args.get("item_id", 0))
	var price_v: Variant = args.get("price_cp", 0)
	if not CraftingData.is_finite_number(price_v) or int(price_v) < 0:
		return {"ok": false, "error": "price_cp must be a non-negative integer"}
	var price_cp := int(price_v)
	if to_slot == from_slot or not is_slot_active(to_slot):
		return {"ok": false, "error": "invalid target player_slot %d" % to_slot}
	var from_items: Dictionary = from_st["items"]
	if not from_items.has(iid):
		return {"ok": false, "error": "item %d not in slot %d" % [iid, from_slot]}
	var to_st: Dictionary = _slots[to_slot]
	if (to_st["items"] as Dictionary).has(iid):
		return {"ok": false, "error": "duplicate item_id %d already exists in slot %d" % [iid, to_slot]}
	if price_cp > int(to_st["coin"]):
		return {"ok": false, "error": "target slot %d cannot afford %d cp" % [to_slot, price_cp]}

	var it: ItemModel = from_items[iid]
	_remove_item_from_all_containers(from_st, iid)
	_let_go(from_st, iid)
	from_items.erase(iid)
	(from_st["promoted_item_ids"] as Array).erase(iid)

	if price_cp > 0:
		to_st["coin"] = int(to_st["coin"]) - price_cp
		from_st["coin"] = int(from_st["coin"]) + price_cp

	it.holder_id = int(to_st["person_id"])
	it.owner_of_record = int(to_st["person_id"])
	it.record_event("traded", current_tick, current_year, int(from_st["person_id"]), String(from_st["name"]),
			String(args.get("place", from_st["settlement"])),
			"Transferred to %s (slot %d) for %d cp" % [String(to_st["name"]), to_slot, price_cp])

	var stats: Dictionary = it.craft_profile.get("stats", {})
	var band := String(stats.get("band", "common"))
	if not it.promoted and (band in ["fine", "masterwork"] or not it.quirks.is_empty()):
		it.promote("traded_notable_item", current_tick, current_year, int(to_st["person_id"]), String(to_st["name"]), String(from_st["settlement"]))

	(to_st["items"] as Dictionary)[iid] = it
	if it.promoted:
		_track_promotion(to_st, iid)
	_recompute_encumbrance(to_st)
	return {"ok": true, "item_id": iid, "from_slot": from_slot, "to_slot": to_slot, "promoted": it.promoted}


func _track_promotion(st: Dictionary, iid: int) -> void:
	var cap := maxi(0, promoted_cap)
	var plist: Array = st["promoted_item_ids"]
	var idx := plist.find(iid)
	if idx >= 0:
		plist.remove_at(idx)
	plist.append(iid)
	while plist.size() > cap:
		var demote_id := int(plist.pop_front())
		var old_it: ItemModel = (st["items"] as Dictionary).get(demote_id, null)
		if old_it != null:
			old_it.promoted = false


func _cmd_observe_npc_craft(st: Dictionary, args: Dictionary) -> Dictionary:
	var pkey := String(args.get("pattern_key", "")).strip_edges()
	var label := String(args.get("label", pkey))
	if pkey == "":
		return {"ok": false, "error": "pattern_key required"}
	var kn: Dictionary = st["knowledge"]
	var obs: Dictionary = kn["npc_observations"]
	var cnt := int(obs.get(pkey, 0)) + 1
	obs[pkey] = cnt
	var unlocked := false
	if cnt == 3:
		unlocked = true
		(kn["known_patterns"] as Array).append({"pattern_key": pkey, "label": label, "source": "npc_observation", "tick": current_tick})
	return {"ok": true, "pattern_key": pkey, "count": cnt, "unlocked": unlocked}


func _cmd_assay_material(st: Dictionary, args: Dictionary) -> Dictionary:
	var mid := String(args.get("material", ""))
	var tool := String(args.get("tool", "handle"))
	if not data.materials.has(mid) and not data.ingredients.has(mid):
		return {"ok": false, "error": "unknown material '%s'" % mid}
	var kn: Dictionary = st["knowledge"]
	var axes_map: Dictionary = kn["material_axes"]
	if not axes_map.has(mid):
		axes_map[mid] = {}
	var ma: Dictionary = axes_map[mid]
	var revealed: Array[String] = []
	match tool:
		"handle":
			revealed = ["density"]
		"touchstone":
			revealed = ["purity", "lustre"]
		"lodestone":
			revealed = ["electric"]
		"candle":
			revealed = ["ignite", "fuel"]
		"master_lesson":
			revealed = ["density", "hardness", "brittle", "resist", "toughness", "edge", "flex", "purity", "hardenability"]
		_:
			return {"ok": false, "error": "unknown assay tool '%s'" % tool}
	for ax: String in revealed:
		ma[ax] = "known"
	return {"ok": true, "material": mid, "revealed": revealed}


func _cmd_save_pattern(st: Dictionary, args: Dictionary) -> Dictionary:
	var label := String(args.get("label", "")).strip_edges()
	var craft_key_hex := String(args.get("craft_key_hex", ""))
	if label == "" or craft_key_hex == "":
		return {"ok": false, "error": "label and craft_key_hex required"}
	var kn: Dictionary = st["knowledge"]
	(kn["known_patterns"] as Array).append({"pattern_key": craft_key_hex, "label": label, "source": "experimentation", "tick": current_tick})
	return {"ok": true, "label": label}


func _cmd_set_discovery_mode(st: Dictionary, args: Dictionary) -> Dictionary:
	var mode := String(args.get("mode", "journal"))
	if not (mode in ["open", "journal", "hidden"]):
		return {"ok": false, "error": "invalid discovery mode '%s'" % mode}
	(st["knowledge"] as Dictionary)["discovery_mode"] = mode
	return {"ok": true, "mode": mode}


## B2 (cloud X skills): a trade practised at a real station (a forge shift) raises its knowledge skill ("craft",
## "cooking", "alchemy") by `gain`, but never past `teach_cap` (plain work teaches the basics; mastery comes from
## crafting's own discoveries, which may go to 100). {ok, skill, before, after, gained}.
func practise_trade(player_slot: int, skill_id: String, gain: float, teach_cap: float) -> Dictionary:
	if not _slots.has(player_slot):
		return {"ok": false, "error": "unknown player_slot"}
	if not (skill_id in ["craft", "cooking", "alchemy"]) or not is_finite(gain) or gain < 0.0:
		return {"ok": false, "error": "bad trade practice"}
	var skills: Dictionary = ((_slots[player_slot] as Dictionary)["knowledge"] as Dictionary)["skills"]
	var before := float(skills.get(skill_id, 40.0))
	var after := maxf(before, minf(minf(100.0, teach_cap), before + gain))
	skills[skill_id] = snappedf(after, 0.01)
	return {"ok": true, "skill": skill_id, "before": before, "after": float(skills[skill_id]), "gained": float(skills[skill_id]) - before}


func _record_craft_knowledge(st: Dictionary, domain: String, spec: Dictionary, prof: Dictionary, item: ItemModel) -> void:
	var kn: Dictionary = st["knowledge"]
	var ccounts: Dictionary = kn["craft_counts"]
	var axes_map: Dictionary = kn["material_axes"]
	for inp: Variant in spec.get("inputs", []):
		if inp is Dictionary:
			var mid := String((inp as Dictionary).get("material", (inp as Dictionary).get("ingredient", "")))
			if mid == "":
				continue
			var n := int(ccounts.get(mid, 0)) + 1
			ccounts[mid] = n
			if not axes_map.has(mid):
				axes_map[mid] = {}
			var lvl := "known" if n >= 3 else "hinted"
			for ax: String in ["hardness", "edge", "toughness", "brittle", "purity"]:
				if String((axes_map[mid] as Dictionary).get(ax, "")) != "known":
					(axes_map[mid] as Dictionary)[ax] = lvl

	var disc_q: Array = kn["discovered_quirks"]
	var skills: Dictionary = kn["skills"]
	var sk_key := "craft" if domain == "forge" else ("cooking" if domain == "cook" else "alchemy")
	var new_discoveries: Array[String] = []
	for q: String in item.quirks:
		if not (q in disc_q):
			disc_q.append(q)
			new_discoveries.append(q)
			skills[sk_key] = minf(100.0, float(skills.get(sk_key, 40.0)) + 2.0)

	(kn["journal"] as Array).append({
		"tick": current_tick,
		"year": current_year,
		"domain": domain,
		"craft_key_hex": RealmRng.to_hex64(item.craft_key),
		"display_name": item.display_name,
		"quirks": item.quirks.duplicate(),
		"new_discoveries": new_discoveries,
		"near_misses": (prof.get("near_misses", []) as Array).duplicate(true),
	})


func _recompute_encumbrance(st: Dictionary) -> void:
	var total := 0.0
	var items: Dictionary = st["items"]
	var away := _away_ids(st)
	for iid: Variant in items:
		if not away.has(int(iid)):
			total += (items[iid] as ItemModel).effective_weight_kg()
	var comms: Dictionary = st["commodities"]
	for ck: String in comms:
		var c: Dictionary = comms[ck]
		total += float(c.get("count", 0)) * float(c.get("unit_kg", 0.25))
	st["encumbrance_kg"] = round(total * 100.0) / 100.0
	st["load_frac"] = round(clampf(total / CARRY_CAPACITY_KG, 0.0, 2.0) * 1000.0) / 1000.0


## Canonical deterministic 64-bit hash of a single PlayerSlot's entire ledger state.
func slot_hash(player_slot: int) -> int:
	if not _slots.has(player_slot):
		return 0
	return CraftProfile.hash64_variant(to_slot_save_dict(player_slot))


## Canonical deterministic 64-bit hash of the entire multi-slot ledger.
func state_hash() -> int:
	return CraftProfile.hash64_variant(to_save_dict())


# ==============================================================================
# SAVEGAME ENVELOPE (LDGR CHUNK) & LOSSLESS $i64 PERSISTENCE (docs/SAVES.md)
# ==============================================================================

## Lossless $i64-safe save dictionary for a SINGLE player slot (fits inside SaveGame `LDGR` section `slot`).
func to_slot_save_dict(player_slot: int) -> Dictionary:
	if not _slots.has(player_slot):
		return {}
	var st: Dictionary = _slots[player_slot]
	var items_ser: Dictionary = {}
	var items: Dictionary = st["items"]
	var ids := items.keys()
	ids.sort()
	for iid: Variant in ids:
		var hex_k := RealmRng.to_hex64(int(iid))
		items_ser[hex_k] = (items[iid] as ItemModel).to_save_dict()

	var eq_ser: Dictionary = {}
	var eq: Dictionary = st["equipment"]
	for es: String in EQUIP_SLOTS:
		eq_ser[es] = int(eq.get(es, 0))

	var cont_ser: Dictionary = {}
	var conts: Dictionary = st["containers"]
	var ckeys := conts.keys()
	ckeys.sort()
	for cid: String in ckeys:
		var c: Dictionary = conts[cid]
		var c_ids: Array = []
		for iid: Variant in c["item_ids"]:
			c_ids.append(int(iid))
		cont_ser[cid] = {
			"id": String(c["id"]),
			"type_id": String(c["type_id"]),
			"volume_l": float(c["volume_l"]),
			"max_kg": float(c["max_kg"]),
			"flags": (c["flags"] as Array).duplicate(),
			"depth": int(c["depth"]),
			"parent_id": String(c["parent_id"]),
			"item_ids": c_ids,
		}
		if c.has("place"):
			(cont_ser[cid] as Dictionary)["place"] = (c["place"] as Dictionary).duplicate(true)
		if c.get("goods") is Dictionary and not (c["goods"] as Dictionary).is_empty():   # written only when goods lie there
			(cont_ser[cid] as Dictionary)["goods"] = (c["goods"] as Dictionary).duplicate(true)

	var prom_ids: Array = []
	for pid: Variant in st["promoted_item_ids"]:
		prom_ids.append(int(pid))

	var out := {
		"schema_version": SCHEMA_VERSION,
		"player_slot": int(st["player_slot"]),
		"active": bool(st["active"]),
		"person_id": int(st["person_id"]),
		"name": String(st["name"]),
		"settlement": String(st["settlement"]),
		"culture": String(st["culture"]),
		"coin": int(st["coin"]),
		"client_seq": int(st["client_seq"]),
		"craft_serial": int(st["craft_serial"]),
		"meal_serial": int(st["meal_serial"]),
		"next_item_seq": int(st.get("next_item_seq", 1)),
		"items": items_ser,
		"commodities": (st["commodities"] as Dictionary).duplicate(true),
		"containers": cont_ser,
		"equipment": eq_ser,
		"encumbrance_kg": float(st["encumbrance_kg"]),
		"load_frac": float(st["load_frac"]),
		"promoted_item_ids": prom_ids,
		"knowledge": (st["knowledge"] as Dictionary).duplicate(true),
	}
	# Written only when something stands on it, so a ledger without a quick bar saves the bytes it always did.
	if quickbar(player_slot).any(func(e: Variant) -> bool: return not (e as Dictionary).is_empty()):
		out["quickbar"] = quickbar(player_slot).duplicate(true)
	return out


static func _decode_i64_entry(v: Variant) -> Dictionary:
	if v is int and not (v is bool):
		return {"ok": true, "value": int(v)}
	if v is String or v is StringName:
		return RealmRng.from_hex64(String(v))
	return {"ok": false, "value": 0}


static func _parse_slot_dict(expected_slot: int, sraw: Variant) -> Dictionary:
	if not (sraw is Dictionary):
		return {"ok": false, "slot_state": {}, "error": "corrupted slot entry %d" % expected_slot}
	var sd: Dictionary = sraw
	var sl_num_v: Variant = sd.get("player_slot", expected_slot)
	if not CraftingData.is_finite_number(sl_num_v) or int(sl_num_v) < 0:
		return {"ok": false, "slot_state": {}, "error": "invalid player_slot %s" % str(sl_num_v)}
	var sl_num := int(sl_num_v)
	if expected_slot >= 0 and sl_num != expected_slot:
		return {"ok": false, "slot_state": {}, "error": "slot key %d mismatches player_slot %d" % [expected_slot, sl_num]}
	var coin_v: Variant = sd.get("coin", 0)
	if not CraftingData.is_finite_number(coin_v) or int(coin_v) < 0:
		return {"ok": false, "slot_state": {}, "error": "negative or invalid coin in slot %d" % sl_num}
	var nseq_v: Variant = sd.get("next_item_seq", 1)
	if not CraftingData.is_finite_number(nseq_v) or int(nseq_v) < 1:
		return {"ok": false, "slot_state": {}, "error": "invalid next_item_seq in slot %d" % sl_num}

	var p_pid := _decode_i64_entry(sd["person_id"]) if sd.has("person_id") else RealmRng.from_hex64(String(sd.get("person_id_hex", "")))
	if not bool(p_pid["ok"]):
		return {"ok": false, "slot_state": {}, "error": "corrupted person_id in slot %d" % sl_num}

	var items_out: Dictionary = {}
	var items_in: Variant = sd.get("items", {})
	if not (items_in is Dictionary):
		return {"ok": false, "slot_state": {}, "error": "items field must be Dictionary"}
	for ik: Variant in (items_in as Dictionary):
		var parsed_it := ItemModel.from_dict((items_in as Dictionary)[ik])
		if not bool(parsed_it["ok"]):
			return {"ok": false, "slot_state": {}, "error": "corrupted item '%s': %s" % [String(ik), String(parsed_it["error"])]}
		var it_obj: ItemModel = parsed_it["item"]
		if String(ik) != RealmRng.to_hex64(it_obj.item_id):
			return {"ok": false, "slot_state": {}, "error": "item key '%s' mismatches item_id '%s'" % [String(ik), RealmRng.to_hex64(it_obj.item_id)]}
		if items_out.has(it_obj.item_id):
			return {"ok": false, "slot_state": {}, "error": "duplicate item_id '%s' in slot %d" % [String(ik), sl_num]}
		items_out[it_obj.item_id] = it_obj

	var eq_out: Dictionary = {}
	var eq_in_v: Variant = sd.get("equipment", {})
	if not (eq_in_v is Dictionary):
		return {"ok": false, "slot_state": {}, "error": "equipment field must be Dictionary"}
	var eq_in: Dictionary = eq_in_v
	var equipped_ids: Dictionary = {}
	for es: String in EQUIP_SLOTS:
		var raw_eq: Variant = eq_in.get(es, 0)
		var p_eq := _decode_i64_entry(raw_eq)
		if not bool(p_eq["ok"]):
			return {"ok": false, "slot_state": {}, "error": "corrupted equipment id on '%s'" % es}
		var eq_iid := int(p_eq["value"])
		if eq_iid != 0:
			if not items_out.has(eq_iid):
				return {"ok": false, "slot_state": {}, "error": "equipment slot '%s' references missing item" % es}
			if equipped_ids.has(eq_iid):
				return {"ok": false, "slot_state": {}, "error": "duplicate item equipped across multiple slots"}
			equipped_ids[eq_iid] = true
		eq_out[es] = eq_iid

	var cont_out: Dictionary = {}
	var cont_in_v: Variant = sd.get("containers", {})
	if not (cont_in_v is Dictionary):
		return {"ok": false, "slot_state": {}, "error": "containers field must be Dictionary"}
	var cont_in: Dictionary = cont_in_v
	var contained_ids: Dictionary = {}
	for cid: Variant in cont_in:
		var c_v: Variant = cont_in[cid]
		if not (c_v is Dictionary):
			return {"ok": false, "slot_state": {}, "error": "container '%s' must be Dictionary" % String(cid)}
		var c: Dictionary = c_v
		var flags_v: Variant = c.get("flags", [])
		var iids_v: Variant = c.get("item_ids", c.get("item_ids_hex", []))
		if not (flags_v is Array) or not (iids_v is Array):
			return {"ok": false, "slot_state": {}, "error": "malformed container fields on '%s'" % String(cid)}
		var vol_v: Variant = c.get("volume_l", 8.0)
		var mkg_v: Variant = c.get("max_kg", 10.0)
		if not CraftingData.is_finite_number(vol_v) or float(vol_v) <= 0.0 or not CraftingData.is_finite_number(mkg_v) or float(mkg_v) <= 0.0:
			return {"ok": false, "slot_state": {}, "error": "invalid container capacity on '%s'" % String(cid)}
		var c_ids: Array = []
		for raw_id: Variant in (iids_v as Array):
			var p_cid := _decode_i64_entry(raw_id)
			if not bool(p_cid["ok"]):
				return {"ok": false, "slot_state": {}, "error": "corrupted container item_id"}
			var ciid := int(p_cid["value"])
			if not items_out.has(ciid):
				return {"ok": false, "slot_state": {}, "error": "container '%s' references missing item" % String(cid)}
			if contained_ids.has(ciid) or equipped_ids.has(ciid):
				return {"ok": false, "slot_state": {}, "error": "item duplicated across containers/equipment in slot %d" % sl_num}
			contained_ids[ciid] = true
			c_ids.append(ciid)
		cont_out[String(cid)] = {
			"id": String(c.get("id", cid)),
			"type_id": String(c.get("type_id", cid)),
			"volume_l": float(vol_v),
			"max_kg": float(mkg_v),
			"flags": (flags_v as Array).duplicate(),
			"depth": int(c.get("depth", 0)),
			"parent_id": String(c.get("parent_id", "")),
			"item_ids": c_ids,
		}
		if c.get("place") is Dictionary:
			(cont_out[String(cid)] as Dictionary)["place"] = (c["place"] as Dictionary).duplicate(true)
		if c.get("goods") is Dictionary:
			var g_out: Dictionary = {}
			for gk: Variant in (c["goods"] as Dictionary):
				var g_row := _parse_goods_row((c["goods"] as Dictionary)[gk])
				if g_row.is_empty():
					return {"ok": false, "slot_state": {}, "error": "malformed goods '%s' in container '%s'" % [String(gk), String(cid)]}
				g_out[String(gk)] = g_row
			if not g_out.is_empty():
				(cont_out[String(cid)] as Dictionary)["goods"] = g_out

	var quick_out := empty_quickbar()
	var quick_in: Array = sd["quickbar"] if sd.get("quickbar") is Array else []
	for qi in mini(quick_in.size(), QUICK_CELLS):
		var qe: Dictionary = quick_in[qi] if quick_in[qi] is Dictionary else {}
		var qk := String(qe.get("kind", ""))
		if qk == "spell" and String(qe.get("name", "")) != "":
			quick_out[qi] = {"kind": "spell", "name": String(qe["name"])}
		elif qk == "item":
			var p_q := _decode_i64_entry(qe.get("item_id", 0))
			if bool(p_q["ok"]) and items_out.has(int(p_q["value"])):   # an item that is gone leaves an empty cell
				quick_out[qi] = {"kind": "item", "item_id": int(p_q["value"])}

	for cid: String in cont_out:
		var cur_id := cid
		var visited: Dictionary = {cur_id: true}
		var chain_depth := 0
		while true:
			var p_id_s := String((cont_out[cur_id] as Dictionary)["parent_id"])
			if p_id_s == "":
				break
			if not cont_out.has(p_id_s):
				return {"ok": false, "slot_state": {}, "error": "container '%s' references missing parent '%s'" % [cid, p_id_s]}
			if visited.has(p_id_s):
				return {"ok": false, "slot_state": {}, "error": "circular container parent chain involving '%s'" % cid}
			visited[p_id_s] = true
			chain_depth += 1
			if chain_depth >= MAX_CONTAINER_DEPTH:
				return {"ok": false, "slot_state": {}, "error": "container '%s' nesting depth exceeds max (%d)" % [cid, MAX_CONTAINER_DEPTH]}
			cur_id = p_id_s
		if chain_depth != int((cont_out[cid] as Dictionary)["depth"]):
			return {"ok": false, "slot_state": {}, "error": "container '%s' stored depth mismatch" % cid}

	var prom_out: Array = []
	var prom_v: Variant = sd.get("promoted_item_ids", sd.get("promoted_item_ids_hex", []))
	if not (prom_v is Array):
		return {"ok": false, "slot_state": {}, "error": "promoted_item_ids must be Array"}
	for raw_p: Variant in (prom_v as Array):
		var p_pr := _decode_i64_entry(raw_p)
		if not bool(p_pr["ok"]):
			return {"ok": false, "slot_state": {}, "error": "corrupted promoted_item_ids entry"}
		prom_out.append(int(p_pr["value"]))

	var comms_out: Dictionary = {}
	var comms_in_v: Variant = sd.get("commodities", {})
	if not (comms_in_v is Dictionary):
		return {"ok": false, "slot_state": {}, "error": "commodities field must be Dictionary"}
	var comms_in: Dictionary = comms_in_v
	for ck: Variant in comms_in:
		var cm_v: Variant = comms_in[ck]
		if not (cm_v is Dictionary):
			return {"ok": false, "slot_state": {}, "error": "commodity '%s' must be Dictionary" % String(ck)}
		var cm: Dictionary = cm_v
		var cnt_v: Variant = cm.get("count", 0)
		var ukg_v: Variant = cm.get("unit_kg", 0.25)
		if not CraftingData.is_finite_number(cnt_v) or int(cnt_v) < 0 or not CraftingData.is_finite_number(ukg_v) or float(ukg_v) < 0.0:
			return {"ok": false, "slot_state": {}, "error": "negative commodity count or unit_kg on '%s'" % String(ck)}
		comms_out[String(ck)] = {
			"id": String(cm.get("id", "")),
			"count": int(cnt_v),
			"freshness_state": String(cm.get("freshness_state", "fresh")),
			"quality_band": String(cm.get("quality_band", "common")),
			"unit_kg": float(ukg_v),
		}
		for opt_k: String in GOODS_OPTIONAL_KEYS:   # kept only when a row carries them (old rows load byte-identical)
			if cm.has(opt_k):
				(comms_out[String(ck)] as Dictionary)[opt_k] = cm[opt_k]

	var kn_raw: Variant = sd.get("knowledge", {})
	if not (kn_raw is Dictionary):
		return {"ok": false, "slot_state": {}, "error": "knowledge field must be Dictionary"}
	var kn_in: Dictionary = (kn_raw as Dictionary).duplicate(true)
	var cc_v: Variant = kn_in.get("craft_counts", {})
	if cc_v is Dictionary:
		for m_k: Variant in (cc_v as Dictionary):
			(cc_v as Dictionary)[m_k] = int((cc_v as Dictionary)[m_k])
	var obs_v: Variant = kn_in.get("npc_observations", {})
	if obs_v is Dictionary:
		for o_k: Variant in (obs_v as Dictionary):
			(obs_v as Dictionary)[o_k] = int((obs_v as Dictionary)[o_k])
	var j_v: Variant = kn_in.get("journal", [])
	if j_v is Array:
		for je: Variant in (j_v as Array):
			if je is Dictionary:
				(je as Dictionary)["tick"] = int((je as Dictionary).get("tick", 0))
				(je as Dictionary)["year"] = int((je as Dictionary).get("year", 0))
	var kp_v: Variant = kn_in.get("known_patterns", [])
	if kp_v is Array:
		for kp: Variant in (kp_v as Array):
			if kp is Dictionary:
				(kp as Dictionary)["tick"] = int((kp as Dictionary).get("tick", 0))

	return {
		"ok": true,
		"error": "",
		"slot_state": {
			"player_slot": sl_num,
			"active": bool(sd.get("active", true)),
			"person_id": int(p_pid["value"]),
			"name": String(sd.get("name", "")),
			"settlement": String(sd.get("settlement", "")),
			"culture": String(sd.get("culture", "hearthfolk")),
			"coin": int(coin_v),
			"client_seq": int(sd.get("client_seq", 0)),
			"craft_serial": int(sd.get("craft_serial", 0)),
			"meal_serial": int(sd.get("meal_serial", 0)),
			"next_item_seq": int(nseq_v),
			"items": items_out,
			"commodities": comms_out,
			"containers": cont_out,
			"equipment": eq_out,
			"encumbrance_kg": float(sd.get("encumbrance_kg", 0.0)),
			"load_frac": float(sd.get("load_frac", 0.0)),
			"quickbar": quick_out,
			"promoted_item_ids": prom_out,
			"knowledge": kn_in,
		},
	}


## Validate and load a single player slot from a SaveGame `LDGR` slot section dictionary.
func from_slot_save_dict(player_slot: int, d: Dictionary) -> Dictionary:
	var parsed := _parse_slot_dict(player_slot, d)
	if not bool(parsed["ok"]):
		return {"ok": false, "error": String(parsed["error"])}
	_slots[player_slot] = parsed["slot_state"]
	revision += 1
	return {"ok": true, "error": ""}


## Build SaveGame `LDGR` chunk section array (one JSON section per slot 0..254).
func to_ldgr_sections() -> Array:
	var secs: Array = []
	var keys := _slots.keys()
	keys.sort()
	for k: Variant in keys:
		var sl := int(k)
		if sl >= 0 and sl < SaveGame.SHARED_SECTION:
			secs.append(SaveGame.slot_section(sl, to_slot_save_dict(sl)))
	return secs


## Restore all player slots from a decoded SaveGame `LDGR` chunk (`chunk["decoded_sections"]`).
func load_ldgr_chunk(chunk: Dictionary) -> Dictionary:
	var dsecs: Variant = chunk.get("decoded_sections", {})
	if not (dsecs is Dictionary):
		return {"ok": false, "error": "LDGR chunk missing decoded_sections"}
	var staged: Dictionary = {}
	for sk: Variant in (dsecs as Dictionary):
		var sks := String(sk)
		if not sks.is_valid_int():
			return {"ok": false, "error": "LDGR has non-integer slot key '%s'" % sks}
		var sl := sks.to_int()
		var parsed := _parse_slot_dict(sl, (dsecs as Dictionary)[sk])
		if not bool(parsed["ok"]):
			return {"ok": false, "error": String(parsed["error"])}
		staged[sl] = parsed["slot_state"]
	_slots = staged
	revision += 1
	return {"ok": true, "error": ""}


## Full lossless $i64-safe save dictionary for the entire ItemLedger.
func to_save_dict() -> Dictionary:
	var slots_ser: Dictionary = {}
	var keys := _slots.keys()
	keys.sort()
	for k: Variant in keys:
		var sl := int(k)
		slots_ser[str(sl)] = to_slot_save_dict(sl)
	var sprom_ser: Dictionary = {}
	var sids := _settlement_promoted_items.keys()
	sids.sort()
	for sid_v: Variant in sids:
		var sid_i := int(sid_v)
		var arr_out: Array = []
		for pid_v: Variant in (_settlement_promoted_items[sid_v] as Array):
			arr_out.append(int(pid_v))
		sprom_ser[RealmRng.to_hex64(sid_i)] = arr_out
	var out := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_tick": current_tick,
		"current_year": current_year,
		"promoted_cap": promoted_cap,
		"station_required": knob_station_required,
		"settlement_item_cap": knob_settlement_item_cap,
		"settlement_promoted_items": sprom_ser,
		"slots": slots_ser,
		"command_log": command_log.duplicate(true),
	}
	if not is_equal_approx(knob_regional_spread, 1.0):
		out["regional_spread"] = knob_regional_spread
	if not is_equal_approx(knob_resource_personality, 1.0):
		out["resource_personality"] = knob_resource_personality
	if not is_equal_approx(knob_lore_density, 1.0):
		out["lore_density"] = knob_lore_density
	return out


## In-place restore from a `to_save_dict()` dictionary.
func from_save_dict(d: Dictionary) -> void:
	var res := _apply_full_dict(d, false)
	if not bool(res["ok"]):
		push_error("ItemLedger.from_save_dict: %s" % String(res["error"]))


## GameSession-compatible `to_dict(slot)` (per-slot `LDGR`) or full `to_dict()` when `slot < 0`.
func to_dict(slot: int = -1) -> Dictionary:
	if slot >= 0:
		if not _slots.has(slot):
			return {}
		return to_slot_save_dict(slot)
	return to_save_dict()


## GameSession-compatible `from_dict(slot, d)` (per-slot `LDGR`) or full `from_dict(d)`.
func from_dict(slot_or_dict: Variant, maybe_dict: Variant = null) -> Dictionary:
	if slot_or_dict is int and maybe_dict is Dictionary:
		if (maybe_dict as Dictionary).is_empty():
			return {"ok": true, "error": ""}
		return from_slot_save_dict(int(slot_or_dict), maybe_dict as Dictionary)
	if slot_or_dict is Dictionary:
		return _apply_full_dict(slot_or_dict as Dictionary, false)
	return {"ok": false, "error": "invalid arguments to ItemLedger.from_dict"}


func _apply_full_dict(snap: Dictionary, verify_checksum: bool) -> Dictionary:
	if String(snap.get("format", "")) != SCHEMA_FORMAT or int(snap.get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported snapshot format/version"}
	if not snap.has("slots") or not (snap["slots"] is Dictionary):
		return {"ok": false, "error": "missing slots dictionary in snapshot"}
	var expected_hex := ""
	if verify_checksum:
		if not snap.has("state_hash_hex"):
			return {"ok": false, "error": "missing state_hash_hex in snapshot"}
		expected_hex = String(snap["state_hash_hex"])
		var p_exp := RealmRng.from_hex64(expected_hex)
		if not bool(p_exp["ok"]):
			return {"ok": false, "error": "malformed state_hash_hex"}
	var cap_v: Variant = snap.get("promoted_cap", 64)
	if not CraftingData.is_finite_number(cap_v) or int(cap_v) < 0:
		return {"ok": false, "error": "invalid promoted_cap in snapshot"}

	var clog_v: Variant = snap.get("command_log", [])
	if not (clog_v is Array):
		return {"ok": false, "error": "command_log must be an Array"}
	var staged_log: Array[Dictionary] = []
	for cl: Variant in (clog_v as Array):
		if not (cl is Dictionary):
			return {"ok": false, "error": "command_log entry must be a Dictionary"}
		var cld: Dictionary = cl
		staged_log.append({
			"player_slot": int(cld.get("player_slot", 0)),
			"client_seq": int(cld.get("client_seq", 0)),
			"tick": int(cld.get("tick", 0)),
			"kind": String(cld.get("kind", "")),
		})

	var staged_slots: Dictionary = {}
	var slots_in: Dictionary = snap["slots"]
	for sk: Variant in slots_in:
		var sks := String(sk)
		if not sks.is_valid_int():
			return {"ok": false, "error": "invalid slot key '%s'" % sks}
		var sl_num := sks.to_int()
		var parsed := _parse_slot_dict(sl_num, slots_in[sk])
		if not bool(parsed["ok"]):
			return {"ok": false, "error": String(parsed["error"])}
		staged_slots[sl_num] = parsed["slot_state"]

	var scap_v: Variant = snap.get("settlement_item_cap", 8)
	if not CraftingData.is_finite_number(scap_v) or int(scap_v) < 0 or int(scap_v) > 32:
		return {"ok": false, "error": "invalid settlement_item_cap in snapshot"}

	var staged_sprom: Dictionary = {}
	var sprom_v: Variant = snap.get("settlement_promoted_items", {})
	if not (sprom_v is Dictionary):
		return {"ok": false, "error": "settlement_promoted_items must be a Dictionary"}
	for spk: Variant in (sprom_v as Dictionary):
		var spk_s := String(spk)
		var p_sid := RealmRng.from_hex64(spk_s)
		var sid_num := 0
		if bool(p_sid["ok"]):
			sid_num = int(p_sid["value"])
		elif spk_s.is_valid_int():
			sid_num = spk_s.to_int()
		else:
			return {"ok": false, "error": "invalid settlement_promoted_items key '%s'" % spk_s}
		var arr_v: Variant = (sprom_v as Dictionary)[spk]
		if not (arr_v is Array):
			return {"ok": false, "error": "settlement_promoted_items entry must be Array"}
		var clean_arr: Array = []
		for raw_pid: Variant in (arr_v as Array):
			var p_pid := _decode_i64_entry(raw_pid)
			if not bool(p_pid["ok"]):
				return {"ok": false, "error": "corrupted settlement_promoted_items item_id"}
			clean_arr.append(int(p_pid["value"]))
		staged_sprom[sid_num] = clean_arr

	world_seed = int(snap.get("world_seed", 1))
	current_year = int(snap.get("current_year", 100))
	current_tick = int(snap.get("current_tick", 0))
	promoted_cap = int(cap_v)
	knob_station_required = bool(snap.get("station_required", true))
	knob_settlement_item_cap = clampi(int(scap_v), 0, 32)
	var rs_in: Variant = snap.get("regional_spread", 1.0)
	knob_regional_spread = clampf(float(rs_in), 0.0, 2.0) if CraftingData.is_finite_number(rs_in) else 1.0
	var rp_in: Variant = snap.get("resource_personality", 1.0)
	knob_resource_personality = clampf(float(rp_in), 0.0, 2.0) if CraftingData.is_finite_number(rp_in) else 1.0
	var ld_in: Variant = snap.get("lore_density", 1.0)
	knob_lore_density = clampf(float(ld_in), 0.0, 3.0) if CraftingData.is_finite_number(ld_in) else 1.0
	_settlement_promoted_items = staged_sprom
	command_log = staged_log
	_slots = staged_slots
	revision += 1

	if verify_checksum:
		var recomputed_hex := RealmRng.to_hex64(state_hash())
		if recomputed_hex != expected_hex:
			return {"ok": false, "error": "checksum mismatch (expected %s, got %s)" % [expected_hex, recomputed_hex]}
	return {"ok": true, "error": ""}


## Export versioned deterministic snapshot with embedded 64-bit state_hash checksum.
func save_snapshot() -> Dictionary:
	var body := to_save_dict()
	var h := CraftProfile.hash64_variant(body)
	var out := body.duplicate(true)
	out["state_hash_hex"] = RealmRng.to_hex64(h)
	return out


## Canonical $i64-safe JSON string via RealmRng (ZERO precision loss on 64-bit item IDs).
func save_json() -> String:
	return RealmRng.canonical_json(save_snapshot(), false)


## Reload and verify checksum + schema + structural invariants + every item record from a snapshot.
static func load_snapshot(p_data: CraftingData, snap_v: Variant) -> Dictionary:
	if not (snap_v is Dictionary):
		return {"ok": false, "ledger": null, "error": "snapshot is not a Dictionary"}
	var ledger := ItemLedger.new(p_data)
	var res := ledger._apply_full_dict(snap_v as Dictionary, true)
	if not bool(res["ok"]):
		return {"ok": false, "ledger": null, "error": String(res["error"])}
	return {"ok": true, "ledger": ledger, "error": ""}


static func load_json(p_data: CraftingData, raw_json: String) -> Dictionary:
	var parsed := RealmRng.parse_json_safe(raw_json)
	if not bool(parsed["ok"]) or not (parsed["value"] is Dictionary):
		return {"ok": false, "ledger": null, "error": "malformed JSON snapshot: %s" % String(parsed.get("error", ""))}
	return load_snapshot(p_data, parsed["value"] as Dictionary)
