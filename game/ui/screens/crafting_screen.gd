class_name CraftingScreen
extends Control
## Extended Crafting & Forge Bench Screen (docs/UI_STYLE.md §1–§4, docs/UI_SCREENS.md §4.6).
##
## Driven live by:
##   - CraftingData  (weapons, armour pieces, materials, additives, heat sources, quench, tempers, stations)
##   - CraftProfile  (real-time 17-step forging derivation: quality, mass, durability, combat stats, quirks)
##   - ItemLedger    (per-slot materials/commodities, crafter skill, minted ItemModel, saved patterns)
##   - ItemModel     (forged item creation, culture-aware naming & provenance)
##
## Features:
##   - Browse craftable weapon & armour blueprints with category filters (All / Weapons / Armour)
##   - Select primary material, optional additive/flux, culture finish style (`forgefolk`, `hearthfolk`,
##     `imperial`, `fjordfolk`, etc.), heat source, quench medium, temper, folds, bellows & custom name
##   - Live Maker's Tag preview dynamically skinned to the chosen finish/maker culture (with dark override)
##   - Executes `&"craft"` cleanly through CommandBus/CommandOps (with direct ItemLedger fallback offline),
##     updating the player slot's ledger live and consuming required materials
##   - Clean empty & error states (insufficient materials, unknown recipe/base, illegal station/heat pair)
##
## Strictly MULTIPLAYER_READY: bound explicitly to `player_slot: int`, ZERO player singletons.

signal craft_command_emitted(player_slot: int, cmd: GameCommand)
signal item_crafted(player_slot: int, item: ItemModel)
signal blueprint_selected(player_slot: int, base_id: String)
signal craft_failed(player_slot: int, reason: String)

const SkinLib := preload("res://ui/ui_skin.gd")
const FormatLib := preload("res://core/chronicle_format.gd")

const CATEGORY_ORDER: Array[StringName] = [&"all", &"weapons", &"armour"]

const STRINGS := {
	"ui.craft.title": "Forge and Anvil",
	"ui.craft.cat_all": "All",
	"ui.craft.cat_weapons": "Weapons",
	"ui.craft.cat_armour": "Armour",
	"ui.craft.sec_blueprints": "BLUEPRINTS & FORMS",
	"ui.craft.sec_bench": "MATERIALS & PROCESS",
	"ui.craft.sec_preview": "MAKER'S TAG PREVIEW",
	"ui.craft.btn_forge": "FORGE ITEM",
	"ui.craft.btn_save_pattern": "SAVE PATTERN",
	"ui.craft.empty_blueprints": "No craftable forms available for this category.",
	"ui.craft.empty_ledger": "Bind an active satchel ledger to forge items.",
	"ui.craft.err_unknown_recipe": "Unknown craftable blueprint or recipe.",
}

var player_slot: int = 0
var actor_id: int = 0
var station_culture: String = "forgefolk"
var is_dark_place: bool = false
var is_rot_site: bool = false
var text_scale: float = 1.0
var viewport_h_override: int = 0
var apply_local_craft: bool = true
var require_materials: bool = true

var active_skin_id: String = "forgefolk"
var active_rot_ground: bool = false
var active_theme: Theme = null
var active_spec: Dictionary = {}
var active_preview_skin_id: String = "forgefolk"
var active_preview_theme: Theme = null

var _data: CraftingData = null
var _ledger: ItemLedger = null
var _command_bus: CommandBus = null
var _seq_provider: Callable = Callable()
var _local_seq: int = 0

var _active_category: StringName = &"all"
var _blueprints: Array[Dictionary] = []
var _filtered_blueprints: Array[Dictionary] = []
var _material_ids: Array[String] = []
var _additive_ids: Array[String] = []
var _culture_ids: Array[String] = []
var _heat_ids: Array[String] = []
var _quench_ids: Array[String] = []
var _temper_ids: Array[String] = []

var _selected_base_id: String = "wpn.blade.arming"
var _selected_material_id: String = "ferrous.steel"
var _selected_additive_id: String = ""
var _selected_finish_culture: String = "forgefolk"
var _selected_station_id: String = "st.guild_forge"
var _selected_heat_id: String = "hs.charcoal"
var _selected_quench_id: String = "q.oil"
var _selected_temper_id: String = "t.straw"
var _selected_folds: int = 3
var _use_bellows: bool = true
var _custom_name: String = ""

var _preview_profile: Dictionary = {}
var _preview_spec: Dictionary = {}
var _preview_cost: Dictionary = {}
var _last_crafted_item: ItemModel = null
var _status_message: String = ""
var _error_message: String = ""

var _ui_built: bool = false
var _syncing_controls: bool = false
var _frame: PanelContainer
var _eyebrow_lbl: Label
var _skill_lbl: Label
var _title_lbl: Label
var _stock_lbl: Label
var _error_panel: PanelContainer
var _error_lbl: Label
var _status_lbl: Label
var _cat_buttons: Dictionary = {}
var _bp_scroll: ScrollContainer
var _bp_list: VBoxContainer
var _mat_opt: OptionButton
var _add_opt: OptionButton
var _cult_opt: OptionButton
var _heat_opt: OptionButton
var _quench_opt: OptionButton
var _temper_opt: OptionButton
var _folds_lbl: Label
var _folds_dec_btn: Button
var _folds_inc_btn: Button
var _bellows_btn: Button
var _name_edit: LineEdit
var _preview_panel: PanelContainer
var _preview_scroll: ScrollContainer
var _preview_box: VBoxContainer


static func tr_key(key: String) -> String:
	return String(STRINGS.get(key, key))


func _ready() -> void:
	name = "CraftingScreen"
	rotation = 0.0
	_ensure_ui()
	apply_skin(station_culture, is_dark_place, is_rot_site)
	refresh()


func bind(
	p_player_slot: int,
	p_ledger: ItemLedger,
	p_data: CraftingData = null,
	p_command_bus: CommandBus = null,
	p_actor_id: int = 0,
	p_station_culture: String = "forgefolk",
	p_dark_place: bool = false,
	p_rot_site: bool = false,
	p_station_id: String = "st.guild_forge",
	p_seq_provider: Callable = Callable(),
	p_require_materials: bool = true
) -> void:
	player_slot = p_player_slot
	_ledger = p_ledger
	_data = p_data if p_data != null else (_ledger.data if _ledger != null and _ledger.data != null else CraftingData.new())
	_command_bus = p_command_bus
	_seq_provider = p_seq_provider
	require_materials = p_require_materials
	actor_id = p_actor_id
	if actor_id == 0 and _ledger != null and _ledger.is_slot_active(player_slot):
		actor_id = int(_ledger.slot_state(player_slot).get("person_id", 0))
	if actor_id == 0 and _command_bus != null and _command_bus.slots != null:
		actor_id = _command_bus.slots.person_of(player_slot)

	station_culture = p_station_culture if p_station_culture.strip_edges() != "" else "forgefolk"
	is_dark_place = p_dark_place
	is_rot_site = p_rot_site
	if p_station_id.strip_edges() != "" and _data.stations.has(p_station_id):
		_selected_station_id = p_station_id
	elif _data.stations.has("st.guild_forge"):
		_selected_station_id = "st.guild_forge"
	elif _data.stations.has("st.forge"):
		_selected_station_id = "st.forge"

	_rebuild_catalogs()
	if _data.cuisines.has(station_culture):
		_selected_finish_culture = station_culture
	elif not _culture_ids.is_empty() and not (_selected_finish_culture in _culture_ids):
		_selected_finish_culture = _culture_ids[0]

	_error_message = ""
	_status_message = ""
	_ensure_ui()
	apply_skin(station_culture, is_dark_place, is_rot_site)
	refresh()


func set_player_slot(p_slot: int, p_actor_id: int = -1) -> void:
	player_slot = p_slot
	if p_actor_id >= 0:
		actor_id = p_actor_id
	elif _ledger != null and _ledger.is_slot_active(player_slot):
		actor_id = int(_ledger.slot_state(player_slot).get("person_id", 0))
	_status_message = ""
	_error_message = ""
	refresh()


func set_error(msg: String) -> void:
	_error_message = msg.strip_edges()
	_sync_banners()


func clear_error() -> void:
	_error_message = ""
	_sync_banners()


func get_error() -> String:
	return _error_message


func get_status_message() -> String:
	return _status_message


func get_active_category() -> StringName:
	return _active_category


func get_blueprints() -> Array[Dictionary]:
	return _filtered_blueprints.duplicate(true)


func get_all_blueprints() -> Array[Dictionary]:
	return _blueprints.duplicate(true)


func get_available_materials() -> Array[String]:
	return _material_ids.duplicate()


func get_available_cultures() -> Array[String]:
	return _culture_ids.duplicate()


func get_selected_base_id() -> String:
	return _selected_base_id


func get_selected_material_id() -> String:
	return _selected_material_id


func get_selected_finish_culture() -> String:
	return _selected_finish_culture


func get_preview_profile() -> Dictionary:
	return _preview_profile.duplicate(true)


func get_preview_spec() -> Dictionary:
	return _preview_spec.duplicate(true)


func get_last_crafted_item() -> ItemModel:
	return _last_crafted_item


func apply_skin(
	culture_id: String,
	p_dark_place: bool = false,
	p_rot_site: bool = false,
	p_text_scale: float = -1.0,
	p_viewport_h: int = 0
) -> String:
	_ensure_ui()
	station_culture = culture_id if culture_id.strip_edges() != "" else "forgefolk"
	is_dark_place = p_dark_place
	is_rot_site = p_rot_site and p_dark_place
	if p_text_scale > 0.0:
		text_scale = p_text_scale
	if p_viewport_h > 0:
		viewport_h_override = p_viewport_h

	var ctx := {
		"skin_id": station_culture,
		"culture": station_culture,
		"settlement_culture": station_culture,
		"is_dark_place": is_dark_place,
		"dark_place": is_dark_place,
		"is_rot_site": is_rot_site,
		"rot_site": is_rot_site,
	}
	active_skin_id = SkinLib.resolve_skin_id("crafting", ctx)
	active_rot_ground = active_skin_id == "dark" and SkinLib.is_rot_ground_context("crafting", ctx)
	var vh: int = _effective_viewport_h()
	active_spec = SkinLib.get_skin_spec(active_skin_id, "", active_rot_ground)
	active_theme = SkinLib.build_theme(active_skin_id, text_scale, vh, "", active_rot_ground)

	theme = active_theme
	_frame.theme = active_theme
	_frame.rotation = 0.0
	_render_all()
	return active_skin_id


# ------------------------------------------------------------------------------
# Interactive & programmatic selection API
# ------------------------------------------------------------------------------

func select_category(cat_id: StringName) -> bool:
	if not (cat_id in CATEGORY_ORDER):
		set_error("Unknown crafting category '%s'." % String(cat_id))
		return false
	_active_category = cat_id
	clear_error()
	_rebuild_filtered_blueprints()
	_recompute_preview()
	_render_all()
	return true


func select_blueprint(base_id: String) -> bool:
	if _data == null:
		_data = CraftingData.new()
		_rebuild_catalogs()
	if not _data.weapons.has(base_id) and not _data.armour_pieces.has(base_id):
		set_error("Unknown blueprint '%s' — no matching form in crafting data." % base_id)
		return false
	_selected_base_id = base_id
	clear_error()
	_recompute_preview()
	_render_all()
	blueprint_selected.emit(player_slot, base_id)
	return true


func select_material(mat_id: String) -> bool:
	if _data == null or not _data.materials.has(mat_id):
		set_error("Unknown crafting material '%s'." % mat_id)
		return false
	var mkind := String((_data.materials[mat_id] as Dictionary).get("kind", ""))
	if mkind in ["fuel", "liquid", "additive"]:
		set_error("Material '%s' (%s) cannot serve as a primary forging base." % [mat_id, mkind])
		return false
	_selected_material_id = mat_id
	clear_error()
	_recompute_preview()
	_render_all()
	return true


func select_additive(add_id: String) -> bool:
	var clean := add_id.strip_edges()
	if clean != "":
		if _data == null or not _data.materials.has(clean):
			set_error("Unknown additive '%s'." % clean)
			return false
		if String((_data.materials[clean] as Dictionary).get("kind", "")) != "additive":
			set_error("'%s' is not an additive flux or dust." % clean)
			return false
	_selected_additive_id = clean
	clear_error()
	_recompute_preview()
	_render_all()
	return true


func select_finish_culture(culture_id: String) -> bool:
	var norm := culture_id.strip_edges().to_lower()
	if _data == null or not _data.cuisines.has(norm):
		set_error("Unknown craft finish culture '%s'." % culture_id)
		return false
	_selected_finish_culture = norm
	clear_error()
	_recompute_preview()
	_render_all()
	return true


func select_process(
	hs_id: String = "",
	quench_id: String = "",
	temper_id: String = "",
	folds: int = -1,
	bellows: Variant = null,
	station_id: String = ""
) -> bool:
	if _data == null:
		return false
	if station_id != "":
		if not _data.stations.has(station_id):
			set_error("Unknown crafting station '%s'." % station_id)
			return false
		_selected_station_id = station_id
	if hs_id != "":
		if not _data.heat_sources.has(hs_id):
			set_error("Unknown heat source '%s'." % hs_id)
			return false
		_selected_heat_id = hs_id
	if quench_id != "":
		if not _data.quench_media.has(quench_id):
			set_error("Unknown quench medium '%s'." % quench_id)
			return false
		_selected_quench_id = quench_id
	if temper_id != "":
		if not _data.tempers.has(temper_id):
			set_error("Unknown temper '%s'." % temper_id)
			return false
		_selected_temper_id = temper_id
	if folds >= 0:
		_selected_folds = clampi(folds, 0, 12)
	if bellows is bool:
		_use_bellows = bool(bellows)
	clear_error()
	_recompute_preview()
	_render_all()
	return true


func set_custom_name(custom_txt: String) -> void:
	_custom_name = custom_txt.strip_edges()
	if _name_edit != null and _name_edit.text != _custom_name:
		_syncing_controls = true
		_name_edit.text = _custom_name
		_syncing_controls = false
	_render_preview_card()


## Returns the required material commodity good, count required, and slot's live available stock.
func get_material_requirement(base_id: String = "", mat_id: String = "") -> Dictionary:
	var bid := base_id if base_id != "" else _selected_base_id
	var mid := mat_id if mat_id != "" else _selected_material_id
	var good_id := "iron"
	var mass_kg := 1.2
	if _data != null:
		if _data.materials.has(mid):
			var econ: Dictionary = (_data.materials[mid] as Dictionary).get("economy", {})
			good_id = String(econ.get("good", "iron"))
			if good_id == "":
				good_id = "iron"
		if _data.armour_pieces.has(bid):
			mass_kg = float((_data.armour_pieces[bid] as Dictionary).get("mass_kg", 3.0))
		elif _data.weapons.has(bid):
			mass_kg = float((_data.weapons[bid] as Dictionary).get("mass_kg", 1.2))
	var req_qty: int = clampi(int(ceil(mass_kg * 0.75)), 1, 6)
	var avail_qty: int = _get_slot_good_count(good_id)
	return {
		"good": good_id,
		"label": good_id.replace("_", " ").capitalize(),
		"required": req_qty,
		"available": avail_qty,
		"sufficient": (not require_materials) or (avail_qty >= req_qty),
	}


## Convenience helper to grant commodity material stock to `p_slot` in the bound ItemLedger.
static func grant_material_stock(ledger: ItemLedger, p_slot: int, good_id: String, count: int, unit_kg: float = 0.25) -> bool:
	if ledger == null or not ledger.is_slot_active(p_slot) or count <= 0:
		return false
	var st: Dictionary = ledger.slot_state(p_slot)
	var comms: Dictionary = st["commodities"]
	var skey := "%s|fresh|common" % good_id
	if comms.has(skey):
		(comms[skey] as Dictionary)["count"] = int((comms[skey] as Dictionary).get("count", 0)) + count
	else:
		comms[skey] = {
			"id": good_id,
			"count": count,
			"freshness_state": "fresh",
			"quality_band": "common",
			"unit_kg": unit_kg,
		}
	ledger._recompute_encumbrance(st)
	return true


## Executes `&"craft"` for the currently selected blueprint, material, finish & process.
## Optionally accepts an explicit override spec Dictionary (useful for negative-control error checks).
func execute_craft(override_spec: Dictionary = {}) -> Dictionary:
	if _data == null:
		_data = CraftingData.new()
	if _ledger == null or not _ledger.is_slot_active(player_slot):
		var err := tr_key("ui.craft.empty_ledger")
		set_error(err)
		craft_failed.emit(player_slot, err)
		return {"ok": false, "error": err}

	var spec: Dictionary = override_spec.duplicate(true) if not override_spec.is_empty() else _build_active_spec()
	var base_id: String = String(spec.get("base", ""))
	if base_id == "" or (not _data.weapons.has(base_id) and not _data.armour_pieces.has(base_id)):
		var uerr := "%s ('%s')" % [tr_key("ui.craft.err_unknown_recipe"), base_id]
		set_error(uerr)
		craft_failed.emit(player_slot, uerr)
		return {"ok": false, "error": uerr}

	var val: Dictionary = _data.validate_forge_spec(spec)
	if not bool(val.get("ok", false)):
		var verr := "; ".join(val.get("errors", ["Invalid crafting specification."]))
		set_error(verr)
		craft_failed.emit(player_slot, verr)
		return {"ok": false, "error": verr}

	var primary_mat: String = _selected_material_id
	var inps: Array = spec.get("inputs", []) if spec.get("inputs") is Array else []
	if not inps.is_empty() and inps[0] is Dictionary:
		primary_mat = String((inps[0] as Dictionary).get("material", primary_mat))

	var req: Dictionary = get_material_requirement(base_id, primary_mat)
	if require_materials and not bool(req["sufficient"]):
		var merr := "Insufficient %s: need %d, have %d in Slot %d satchel." % [
			String(req["label"]), int(req["required"]), int(req["available"]), player_slot
		]
		set_error(merr)
		craft_failed.emit(player_slot, merr)
		return {"ok": false, "error": merr, "requirement": req}

	# Route canonical `&"craft"` command via CommandBus / CommandOps (req: ["recipe"])
	var cmd_args: Dictionary = {
		"recipe": base_id,
		"domain": "forge",
		"spec": spec,
		"custom_name": _custom_name,
		"material_good": String(req["good"]),
		"material_qty": int(req["required"]) if require_materials else 0,
	}
	var cmd: GameCommand = _make_craft_command(cmd_args)
	var bus_err := _submit_bus_command(cmd)
	if bus_err != "":
		set_error(bus_err)
		craft_failed.emit(player_slot, bus_err)
		return {"ok": false, "error": bus_err, "command": cmd}

	var crafted_item: ItemModel = null
	var item_id: int = 0
	var prof: Dictionary = {}

	if apply_local_craft:
		if require_materials:
			_consume_slot_good(String(req["good"]), int(req["required"]))
		var exec_res: Dictionary = _ledger.execute_command(cmd)
		if not bool(exec_res.get("ok", false)):
			var lerr := String(exec_res.get("error", "Forging failed in ItemLedger."))
			set_error(lerr)
			craft_failed.emit(player_slot, lerr)
			return {"ok": false, "error": lerr, "command": cmd}
		item_id = int(exec_res.get("item_id", 0))
		crafted_item = exec_res.get("item", null) as ItemModel
		prof = exec_res.get("profile", {}) as Dictionary
		if item_id != 0 and _custom_name != "":
			_ledger.submit_command(player_slot, "name_item", {"item_id": item_id, "name": _custom_name})
			crafted_item = _ledger.get_item(player_slot, item_id)

	_last_crafted_item = crafted_item
	clear_error()
	if crafted_item != null:
		var st_d: Dictionary = crafted_item.craft_profile.get("stats", {})
		_status_message = "Forged %s (%s, Q %d · %.2f kg)" % [
			crafted_item.display_name,
			String(st_d.get("band", "common")).capitalize(),
			int(st_d.get("quality", 128)),
			crafted_item.effective_weight_kg(),
		]
	else:
		_status_message = "Submitted craft command for %s." % _data.weapon_noun(base_id).capitalize()

	craft_command_emitted.emit(player_slot, cmd)
	if crafted_item != null:
		item_crafted.emit(player_slot, crafted_item)
	refresh()
	return {
		"ok": true,
		"item_id": item_id,
		"item": crafted_item,
		"profile": prof,
		"command": cmd,
		"requirement": req,
	}


func save_active_pattern() -> Dictionary:
	if _ledger == null or not _ledger.is_slot_active(player_slot):
		var err := tr_key("ui.craft.empty_ledger")
		set_error(err)
		return {"ok": false, "error": err}
	if not bool(_preview_profile.get("ok", false)):
		var err2 := "Cannot save an invalid blueprint pattern."
		set_error(err2)
		return {"ok": false, "error": err2}
	var ckey_hex := String(_preview_profile.get("craft_key_hex", ""))
	var label := _predicted_display_name()
	var res: Dictionary = _ledger.submit_command(player_slot, "save_pattern", {
		"label": label,
		"craft_key_hex": ckey_hex,
	})
	if not bool(res.get("ok", false)):
		set_error(String(res.get("error", "Could not save pattern.")))
		return res
	clear_error()
	_status_message = "Saved pattern '%s' to Slot %d craft journal." % [label, player_slot]
	_sync_banners()
	return res


func refresh() -> void:
	_ensure_ui()
	if _data == null:
		_data = _ledger.data if (_ledger != null and _ledger.data != null) else CraftingData.new()
		_rebuild_catalogs()
	_rebuild_filtered_blueprints()
	_recompute_preview()
	_render_all()


# ------------------------------------------------------------------------------
# Internal catalog, preview & CommandBus helpers
# ------------------------------------------------------------------------------

func _rebuild_catalogs() -> void:
	_blueprints.clear()
	_material_ids.clear()
	_additive_ids.clear()
	_culture_ids.clear()
	_heat_ids.clear()
	_quench_ids.clear()
	_temper_ids.clear()
	if _data == null:
		return

	var wkeys := _data.weapons.keys()
	wkeys.sort()
	for wk_v in wkeys:
		var wid := String(wk_v)
		var row: Dictionary = _data.weapons[wid]
		_blueprints.append({
			"id": wid,
			"kind": "weapon",
			"family": String(row.get("family", "blade")),
			"label": _data.weapon_noun(wid).capitalize(),
			"mass_kg": float(row.get("mass_kg", 1.2)),
			"reach_m": float(row.get("reach_m", 0.9)),
		})
	var akeys := _data.armour_pieces.keys()
	akeys.sort()
	for ak_v in akeys:
		var aid := String(ak_v)
		var row: Dictionary = _data.armour_pieces[aid]
		_blueprints.append({
			"id": aid,
			"kind": "armour",
			"family": String(row.get("slot", "torso")),
			"label": _data.weapon_noun(aid).capitalize(),
			"mass_kg": float(row.get("mass_kg", 3.5)),
			"reach_m": 0.0,
		})

	var base_mats: Array[Dictionary] = []
	var mkeys := _data.materials.keys()
	mkeys.sort()
	for mk_v in mkeys:
		var mid := String(mk_v)
		var row: Dictionary = _data.materials[mid]
		var mk := String(row.get("kind", ""))
		if mk in ["fuel", "liquid"]:
			continue
		if mk == "additive":
			_additive_ids.append(mid)
		else:
			base_mats.append({"id": mid, "tier": int(row.get("tier", 1)), "kind": mk})
	base_mats.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var am := 0 if String(a["kind"]) == "metal" else 1
		var bm := 0 if String(b["kind"]) == "metal" else 1
		if am != bm:
			return am < bm
		if int(a["tier"]) != int(b["tier"]):
			return int(a["tier"]) < int(b["tier"])
		return String(a["id"]) < String(b["id"])
	)
	for bm: Dictionary in base_mats:
		_material_ids.append(String(bm["id"]))

	for cid_v in _data.cuisines.keys():
		_culture_ids.append(String(cid_v))
	_culture_ids.sort()

	for hk_v in _data.heat_sources.keys():
		var hid := String(hk_v)
		if _data.is_station_heat_legal(_selected_station_id, hid):
			_heat_ids.append(hid)
	_heat_ids.sort()
	if _heat_ids.is_empty():
		for hk_v2 in _data.heat_sources.keys():
			_heat_ids.append(String(hk_v2))
		_heat_ids.sort()

	for qk_v in _data.quench_media.keys():
		_quench_ids.append(String(qk_v))
	_quench_ids.sort()

	for tk_v in _data.tempers.keys():
		_temper_ids.append(String(tk_v))
	_temper_ids.sort()

	if not _data.weapons.has(_selected_base_id) and not _data.armour_pieces.has(_selected_base_id) and not _blueprints.is_empty():
		_selected_base_id = String(_blueprints[0]["id"])
	if not (_selected_material_id in _material_ids) and not _material_ids.is_empty():
		_selected_material_id = "ferrous.steel" if ("ferrous.steel" in _material_ids) else _material_ids[0]
	if not (_selected_heat_id in _heat_ids) and not _heat_ids.is_empty():
		_selected_heat_id = "hs.charcoal" if ("hs.charcoal" in _heat_ids) else _heat_ids[0]
	if not (_selected_quench_id in _quench_ids) and not _quench_ids.is_empty():
		_selected_quench_id = "q.oil" if ("q.oil" in _quench_ids) else _quench_ids[0]
	if not (_selected_temper_id in _temper_ids) and not _temper_ids.is_empty():
		_selected_temper_id = "t.straw" if ("t.straw" in _temper_ids) else _temper_ids[0]
	if not (_selected_finish_culture in _culture_ids) and not _culture_ids.is_empty():
		_selected_finish_culture = "forgefolk" if ("forgefolk" in _culture_ids) else _culture_ids[0]


func _rebuild_filtered_blueprints() -> void:
	_filtered_blueprints.clear()
	for bp: Dictionary in _blueprints:
		var k := String(bp.get("kind", "weapon"))
		if _active_category == &"all" or (_active_category == &"weapons" and k == "weapon") or (_active_category == &"armour" and k == "armour"):
			_filtered_blueprints.append(bp)
	var still_present := false
	for bp: Dictionary in _filtered_blueprints:
		if String(bp["id"]) == _selected_base_id:
			still_present = true
			break
	if not still_present and not _filtered_blueprints.is_empty():
		_selected_base_id = String(_filtered_blueprints[0]["id"])


func _slot_craft_skill() -> float:
	if _ledger == null or not _ledger.is_slot_active(player_slot):
		return 55.0
	var st: Dictionary = _ledger.slot_state(player_slot)
	var kn: Dictionary = st.get("knowledge", {})
	var sk: Dictionary = kn.get("skills", {})
	return clampf(float(sk.get("craft", 55.0)), 0.0, 100.0)


func _get_slot_good_count(good_id: String) -> int:
	if _ledger == null or not _ledger.is_slot_active(player_slot):
		return 0
	var comms: Dictionary = _ledger.slot_state(player_slot).get("commodities", {})
	var total := 0
	for ck in comms.keys():
		var c_v: Variant = comms[ck]
		if c_v is Dictionary and String((c_v as Dictionary).get("id", "")) == good_id:
			total += maxi(0, int((c_v as Dictionary).get("count", 0)))
	return total


func _consume_slot_good(good_id: String, qty: int) -> void:
	if _ledger == null or not _ledger.is_slot_active(player_slot) or qty <= 0:
		return
	var st: Dictionary = _ledger.slot_state(player_slot)
	var comms: Dictionary = st["commodities"]
	var keys := comms.keys()
	keys.sort()
	var remaining := qty
	for ck in keys:
		if remaining <= 0:
			break
		var c_v: Variant = comms[ck]
		if c_v is Dictionary and String((c_v as Dictionary).get("id", "")) == good_id:
			var have: int = int((c_v as Dictionary).get("count", 0))
			var take: int = mini(have, remaining)
			(c_v as Dictionary)["count"] = have - take
			remaining -= take
			if int((c_v as Dictionary)["count"]) <= 0:
				comms.erase(ck)
	_ledger._recompute_encumbrance(st)


func _build_active_spec() -> Dictionary:
	var inputs: Array = []
	if _selected_additive_id != "":
		inputs.append({"material": _selected_material_id, "share": 15.0 / 16.0})
		inputs.append({"material": _selected_additive_id, "share": 1.0 / 16.0})
	else:
		inputs.append({"material": _selected_material_id, "share": 1.0})

	var settlement_name := "Deepanvil"
	var world_seed_v := 1
	var crafter_id_v := actor_id
	var serial_v := 1
	if _ledger != null:
		world_seed_v = _ledger.world_seed
		if _ledger.is_slot_active(player_slot):
			var st: Dictionary = _ledger.slot_state(player_slot)
			settlement_name = String(st.get("settlement", settlement_name))
			crafter_id_v = int(st.get("person_id", crafter_id_v))
			serial_v = int(st.get("craft_serial", 0)) + 1

	var cult := _selected_finish_culture
	if _data != null and not _data.cuisines.has(cult):
		cult = "forgefolk" if _data.cuisines.has("forgefolk") else "hearthfolk"

	var tool_q := 0.85 if _selected_station_id == "st.guild_forge" else 0.70
	return {
		"base": _selected_base_id,
		"culture": cult,
		"settlement": settlement_name,
		"inputs": inputs,
		"world_seed": world_seed_v,
		"crafter_id": crafter_id_v,
		"craft_serial": serial_v,
		"process": {
			"hs": _selected_heat_id,
			"bellows": _use_bellows,
			"quench": _selected_quench_id,
			"temper": _selected_temper_id,
			"folds": _selected_folds,
			"skill": _slot_craft_skill(),
			"tool_q": tool_q,
			"station": _selected_station_id,
		},
	}


func _recompute_preview() -> void:
	if _data == null:
		_preview_profile = {}
		_preview_spec = {}
		_preview_cost = {}
		return
	_preview_spec = _build_active_spec()
	_preview_profile = CraftProfile.derive_forge(_data, _preview_spec)
	_preview_cost = get_material_requirement(_selected_base_id, _selected_material_id)


func _predicted_display_name() -> String:
	if _custom_name != "":
		return _custom_name
	if _data == null or not bool(_preview_profile.get("ok", false)):
		return _data.weapon_noun(_selected_base_id).capitalize() if _data != null else _selected_base_id
	var dom_mat := String(_preview_profile.get("dominant_material", _selected_material_id))
	var mat_n := _data.material_noun(dom_mat, _selected_finish_culture)
	var base_n := _data.weapon_noun(_selected_base_id)
	var quirks: Array = _preview_profile.get("quirks", [])
	var q_adj := ""
	if not quirks.is_empty():
		q_adj = String(_data.quirk_info(String(quirks[0])).get("name", String(quirks[0])))
		q_adj = q_adj.replace("{creature}", "drake")
	return ("%s %s %s" % [q_adj, mat_n, base_n]).strip_edges().capitalize()


func _next_bus_seq() -> int:
	if _seq_provider.is_valid():
		return int(_seq_provider.call(player_slot))
	if _command_bus != null and _command_bus.slots != null and _command_bus.slots.is_active(player_slot):
		var row: Dictionary = _command_bus.slots.row(player_slot)
		return int(row.get("last_client_seq", 0)) + 1
	_local_seq += 1
	return _local_seq


func _make_craft_command(args: Dictionary) -> GameCommand:
	var aid: int = actor_id
	if aid == 0 and _command_bus != null and _command_bus.slots != null:
		aid = _command_bus.slots.person_of(player_slot)
	return GameCommand.make(aid, &"craft", args, player_slot, _next_bus_seq())


func _submit_bus_command(cmd: GameCommand) -> String:
	var arg_err: String = CommandOps.check_args(cmd.op, cmd.args)
	if arg_err != "":
		return arg_err
	if _command_bus == null:
		return ""
	return _command_bus.submit(cmd)


# ------------------------------------------------------------------------------
# UI construction & rendering
# ------------------------------------------------------------------------------

func _effective_viewport_h() -> int:
	if viewport_h_override > 0:
		return viewport_h_override
	var vp := get_viewport()
	if vp != null:
		var sz := vp.get_visible_rect().size
		if sz.y > 0.0:
			return int(round(sz.y))
	return 900


func _ensure_ui() -> void:
	if _ui_built:
		return
	_ui_built = true
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL

	_frame = PanelContainer.new()
	_frame.name = "CraftingFrame"
	_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_frame.rotation = 0.0
	add_child(_frame)

	var root_v := VBoxContainer.new()
	root_v.name = "CraftingColumn"
	root_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_theme_constant_override("separation", 6)
	_frame.add_child(root_v)

	# Eyebrow row
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 8)
	root_v.add_child(top_row)

	_eyebrow_lbl = Label.new()
	_eyebrow_lbl.name = "CraftingEyebrow"
	_eyebrow_lbl.theme_type_variation = "SectionLabel"
	_eyebrow_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_eyebrow_lbl.clip_text = true
	top_row.add_child(_eyebrow_lbl)

	_skill_lbl = Label.new()
	_skill_lbl.name = "CraftSkillLabel"
	_skill_lbl.theme_type_variation = "SectionLabel"
	_skill_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top_row.add_child(_skill_lbl)

	# Title row
	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 8)
	root_v.add_child(title_row)

	_title_lbl = Label.new()
	_title_lbl.name = "CraftingTitle"
	_title_lbl.theme_type_variation = "TitleLabel"
	_title_lbl.text = tr_key("ui.craft.title")
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(_title_lbl)

	_stock_lbl = Label.new()
	_stock_lbl.name = "StockSummaryLabel"
	_stock_lbl.theme_type_variation = "SectionLabel"
	_stock_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_stock_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_row.add_child(_stock_lbl)

	# Error & status banners
	_error_panel = PanelContainer.new()
	_error_panel.name = "ErrorBanner"
	_error_panel.theme_type_variation = "InnerRecessPanel"
	_error_panel.visible = false
	root_v.add_child(_error_panel)

	_error_lbl = Label.new()
	_error_lbl.name = "ErrorText"
	_error_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_error_panel.add_child(_error_lbl)

	_status_lbl = Label.new()
	_status_lbl.name = "CraftStatusLabel"
	_status_lbl.theme_type_variation = "SubtitleLabel"
	_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_lbl.visible = false
	root_v.add_child(_status_lbl)

	root_v.add_child(HSeparator.new())

	# Main split: Left Blueprints & Process Rack | Right Live Maker's Tag Preview
	var split := HBoxContainer.new()
	split.name = "CraftingSplit"
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 12)
	root_v.add_child(split)

	var left_col := VBoxContainer.new()
	left_col.name = "BenchColumn"
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_col.size_flags_stretch_ratio = 1.05
	left_col.add_theme_constant_override("separation", 5)
	split.add_child(left_col)

	# Category filter row
	var cat_row := HBoxContainer.new()
	cat_row.name = "CategoryRow"
	cat_row.add_theme_constant_override("separation", 4)
	left_col.add_child(cat_row)

	for cid: StringName in CATEGORY_ORDER:
		var cb := Button.new()
		cb.name = "Cat_%s" % String(cid)
		cb.text = tr_key("ui.craft.cat_" + String(cid))
		cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cb.pressed.connect(select_category.bind(cid))
		cat_row.add_child(cb)
		_cat_buttons[cid] = cb

	# Blueprint list inside ScrollContainer
	_bp_scroll = ScrollContainer.new()
	_bp_scroll.name = "BlueprintScroll"
	_bp_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bp_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_bp_scroll.size_flags_stretch_ratio = 1.15
	_bp_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left_col.add_child(_bp_scroll)

	_bp_list = VBoxContainer.new()
	_bp_list.name = "BlueprintList"
	_bp_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bp_list.add_theme_constant_override("separation", 3)
	_bp_scroll.add_child(_bp_list)

	# Bench Material / Finish / Process Controls in Recessed Panel
	var bench_panel := PanelContainer.new()
	bench_panel.name = "BenchControlsPanel"
	bench_panel.theme_type_variation = "InnerRecessPanel"
	bench_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.add_child(bench_panel)

	var bench_v := VBoxContainer.new()
	bench_v.add_theme_constant_override("separation", 4)
	bench_panel.add_child(bench_v)

	var bench_hdr := Label.new()
	bench_hdr.theme_type_variation = "SectionLabel"
	bench_hdr.text = tr_key("ui.craft.sec_bench")
	bench_v.add_child(bench_hdr)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 4)
	bench_v.add_child(grid)

	_mat_opt = _add_opt_field(grid, "MATERIAL", "MaterialSelect")
	_mat_opt.item_selected.connect(func(idx: int) -> void:
		if not _syncing_controls and idx >= 0 and idx < _material_ids.size():
			select_material(_material_ids[idx])
	)

	_cult_opt = _add_opt_field(grid, "FINISH STYLE", "CultureFinishSelect")
	_cult_opt.item_selected.connect(func(idx: int) -> void:
		if not _syncing_controls and idx >= 0 and idx < _culture_ids.size():
			select_finish_culture(_culture_ids[idx])
	)

	_add_opt = _add_opt_field(grid, "FLUX / DUST", "AdditiveSelect")
	_add_opt.item_selected.connect(func(idx: int) -> void:
		if not _syncing_controls:
			if idx <= 0:
				select_additive("")
			elif idx - 1 < _additive_ids.size():
				select_additive(_additive_ids[idx - 1])
	)

	_heat_opt = _add_opt_field(grid, "HEAT SOURCE", "HeatSelect")
	_heat_opt.item_selected.connect(func(idx: int) -> void:
		if not _syncing_controls and idx >= 0 and idx < _heat_ids.size():
			select_process(_heat_ids[idx])
	)

	_quench_opt = _add_opt_field(grid, "QUENCH", "QuenchSelect")
	_quench_opt.item_selected.connect(func(idx: int) -> void:
		if not _syncing_controls and idx >= 0 and idx < _quench_ids.size():
			select_process("", _quench_ids[idx])
	)

	_temper_opt = _add_opt_field(grid, "TEMPER", "TemperSelect")
	_temper_opt.item_selected.connect(func(idx: int) -> void:
		if not _syncing_controls and idx >= 0 and idx < _temper_ids.size():
			select_process("", "", _temper_ids[idx])
	)

	# Folds + Bellows row
	var fold_row := HBoxContainer.new()
	fold_row.add_theme_constant_override("separation", 6)
	bench_v.add_child(fold_row)

	_folds_dec_btn = Button.new()
	_folds_dec_btn.name = "FoldsDecBtn"
	_folds_dec_btn.text = "-"
	_folds_dec_btn.pressed.connect(func() -> void: select_process("", "", "", maxi(0, _selected_folds - 1)))
	fold_row.add_child(_folds_dec_btn)

	_folds_lbl = Label.new()
	_folds_lbl.name = "FoldsLabel"
	_folds_lbl.theme_type_variation = "SectionLabel"
	_folds_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	fold_row.add_child(_folds_lbl)

	_folds_inc_btn = Button.new()
	_folds_inc_btn.name = "FoldsIncBtn"
	_folds_inc_btn.text = "+"
	_folds_inc_btn.pressed.connect(func() -> void: select_process("", "", "", mini(12, _selected_folds + 1)))
	fold_row.add_child(_folds_inc_btn)

	_bellows_btn = Button.new()
	_bellows_btn.name = "BellowsToggle"
	_bellows_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bellows_btn.pressed.connect(func() -> void: select_process("", "", "", -1, not _use_bellows))
	fold_row.add_child(_bellows_btn)

	# Dedicated custom name row (never squeezed or clipped)
	_name_edit = LineEdit.new()
	_name_edit.name = "CustomNameInput"
	_name_edit.placeholder_text = "Inscribe optional blade name..."
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_edit.text_changed.connect(func(new_t: String) -> void:
		if not _syncing_controls:
			_custom_name = new_t.strip_edges()
			_render_preview_card()
	)
	bench_v.add_child(_name_edit)

	# Right Pane: Live Maker's Tag Preview (dynamically wears finish_culture skin!)
	_preview_panel = PanelContainer.new()
	_preview_panel.name = "CraftPreviewCard"
	_preview_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_preview_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_preview_panel.size_flags_stretch_ratio = 0.95
	_preview_panel.custom_minimum_size = Vector2(200, 0)
	_preview_panel.rotation = 0.0
	split.add_child(_preview_panel)

	_preview_scroll = ScrollContainer.new()
	_preview_scroll.name = "CraftPreviewScroll"
	_preview_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_preview_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_preview_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_preview_panel.add_child(_preview_scroll)

	_preview_box = VBoxContainer.new()
	_preview_box.name = "CraftPreviewBody"
	_preview_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_preview_box.add_theme_constant_override("separation", 4)
	_preview_scroll.add_child(_preview_box)


func _add_opt_field(grid: GridContainer, label_txt: String, opt_name: String) -> OptionButton:
	var cell := VBoxContainer.new()
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cell.add_theme_constant_override("separation", 1)
	grid.add_child(cell)

	var lbl := Label.new()
	lbl.theme_type_variation = "SectionLabel"
	lbl.text = label_txt
	cell.add_child(lbl)

	var ob := OptionButton.new()
	ob.name = opt_name
	ob.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ob.fit_to_longest_item = false
	ob.clip_text = true
	ob.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	cell.add_child(ob)
	return ob


func _apply_compact_btn(btn: Button, px_h: int = 8, px_v: int = 4) -> void:
	if active_theme == null:
		return
	var vtype: String = btn.theme_type_variation if btn.theme_type_variation != "" else "Button"
	for st: String in ["normal", "hover", "focus", "pressed", "disabled"]:
		var sb: StyleBox = active_theme.get_stylebox(st, vtype)
		if sb != null:
			var dup: StyleBox = sb.duplicate()
			dup.content_margin_left = px_h
			dup.content_margin_right = px_h
			dup.content_margin_top = px_v
			dup.content_margin_bottom = px_v
			btn.add_theme_stylebox_override(st, dup)


func _clear_box(box: Node) -> void:
	for ch in box.get_children():
		box.remove_child(ch)
		ch.queue_free()


func _sync_banners() -> void:
	if not _ui_built:
		return
	_error_panel.visible = _error_message != ""
	_error_lbl.text = "! " + _error_message if _error_message != "" else ""
	_status_lbl.visible = _status_message != "" and _error_message == ""
	_status_lbl.text = "✦ " + _status_message if _status_lbl.visible else ""


func _render_all() -> void:
	if not _ui_built:
		return
	_sync_banners()

	var skin_label: String = String(active_spec.get("display_name", active_skin_id)).to_upper()
	var st_noun: String = _data.process_noun("stations", _selected_station_id).to_upper() if _data != null else "FORGE"
	_eyebrow_lbl.text = "CRAFTING · %s · SLOT %d" % [skin_label, player_slot]
	_skill_lbl.text = "CRAFT %.0f · %s" % [_slot_craft_skill(), st_noun]

	var iron_n := _get_slot_good_count("iron")
	var wood_n := _get_slot_good_count("timber")
	var coin_n := int(_ledger.slot_state(player_slot).get("coin", 0)) if (_ledger != null and _ledger.is_slot_active(player_slot)) else 0
	_stock_lbl.text = "IRON %d · TIMBER %d · %d CP" % [iron_n, wood_n, coin_n]

	var cat_sz: int = clampi(SkinLib.label_font_size(_effective_viewport_h(), text_scale) - 1, 9, 14)
	for cid: StringName in CATEGORY_ORDER:
		var cb: Button = _cat_buttons[cid]
		cb.theme_type_variation = "PrimaryButton" if cid == _active_category else ""
		cb.add_theme_font_size_override("font_size", cat_sz)
		_apply_compact_btn(cb, 6, 4)

	if _name_edit != null and not active_spec.is_empty():
		var ink_c: Color = active_spec.get("ink_color", Color.html("#ede6d6"))
		var muted_c: Color = active_spec.get("muted_ink_color", Color.html("#c4b69e"))
		_name_edit.add_theme_color_override("font_color", ink_c)
		_name_edit.add_theme_color_override("font_placeholder_color", muted_c)
		_name_edit.add_theme_color_override("caret_color", ink_c)

	_render_blueprint_list()
	_sync_bench_controls()
	_render_preview_card()


func _render_blueprint_list() -> void:
	_clear_box(_bp_list)
	if _filtered_blueprints.is_empty():
		var el := Label.new()
		el.name = "EmptyBlueprintsLabel"
		el.theme_type_variation = "SubtitleLabel"
		el.text = tr_key("ui.craft.empty_blueprints")
		el.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_bp_list.add_child(el)
		return

	var body_font: Font = active_theme.get_font("font", "Label") if active_theme != null else null
	var body_sz: int = maxi(13, active_theme.default_font_size - 1) if active_theme != null else 14
	for bp: Dictionary in _filtered_blueprints:
		var bid := String(bp["id"])
		var is_sel := (bid == _selected_base_id)
		var req := get_material_requirement(bid, _selected_material_id)
		var kind_tag := "ARMOUR" if String(bp["kind"]) == "armour" else String(bp["family"]).to_upper()
		var mark := "●" if bool(req["sufficient"]) else "!"
		var btn := Button.new()
		btn.name = "BpRow_%s" % bid.replace(".", "_")
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.clip_text = true
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.theme_type_variation = "PrimaryButton" if is_sel else "FlatChoiceButton"
		if body_font != null:
			btn.add_theme_font_override("font", body_font)
		btn.add_theme_font_size_override("font_size", body_sz)
		_apply_compact_btn(btn, 8, 4)
		btn.text = "%s %s  ·  %s  ·  %d %s" % [
			mark,
			String(bp["label"]),
			kind_tag,
			int(req["required"]),
			String(req["good"]),
		]
		btn.pressed.connect(select_blueprint.bind(bid))
		_bp_list.add_child(btn)


func _sync_bench_controls() -> void:
	_syncing_controls = true
	if _data != null:
		_mat_opt.clear()
		var mat_idx := 0
		for i in _material_ids.size():
			var mid := _material_ids[i]
			var noun := _data.material_noun(mid, _selected_finish_culture).capitalize()
			var good_s := String(((_data.materials[mid] as Dictionary).get("economy", {}) as Dictionary).get("good", "iron"))
			_mat_opt.add_item("%s (%s)" % [noun, good_s])
			if mid == _selected_material_id:
				mat_idx = i
		if _mat_opt.item_count > 0:
			_mat_opt.select(mat_idx)

		_cult_opt.clear()
		var cult_idx := 0
		for i in _culture_ids.size():
			var cid := _culture_ids[i]
			var sp := SkinLib.get_skin_spec(cid)
			_cult_opt.add_item(String(sp.get("display_name", cid.replace("_", " ").capitalize())))
			if cid == _selected_finish_culture:
				cult_idx = i
		if _cult_opt.item_count > 0:
			_cult_opt.select(cult_idx)

		_add_opt.clear()
		_add_opt.add_item("None (Pure Base)")
		var add_idx := 0
		for i in _additive_ids.size():
			var aid := _additive_ids[i]
			_add_opt.add_item(_data.material_noun(aid).capitalize())
			if aid == _selected_additive_id:
				add_idx = i + 1
		_add_opt.select(add_idx)

		_heat_opt.clear()
		var heat_idx := 0
		for i in _heat_ids.size():
			var hid := _heat_ids[i]
			_heat_opt.add_item(_data.process_noun("heat_sources", hid).capitalize())
			if hid == _selected_heat_id:
				heat_idx = i
		if _heat_opt.item_count > 0:
			_heat_opt.select(heat_idx)

		_quench_opt.clear()
		var q_idx := 0
		for i in _quench_ids.size():
			var qid := _quench_ids[i]
			_quench_opt.add_item(_data.process_noun("quench_media", qid).capitalize())
			if qid == _selected_quench_id:
				q_idx = i
		if _quench_opt.item_count > 0:
			_quench_opt.select(q_idx)

		_temper_opt.clear()
		var t_idx := 0
		for i in _temper_ids.size():
			var tid := _temper_ids[i]
			_temper_opt.add_item(_data.process_noun("tempers", tid).capitalize())
			if tid == _selected_temper_id:
				t_idx = i
		if _temper_opt.item_count > 0:
			_temper_opt.select(t_idx)

	_folds_lbl.text = "FOLDS: %d" % _selected_folds
	_bellows_btn.text = "BELLOWS: ON" if _use_bellows else "BELLOWS: OFF"
	_bellows_btn.theme_type_variation = "PrimaryButton" if _use_bellows else ""
	_apply_compact_btn(_folds_dec_btn, 8, 3)
	_apply_compact_btn(_folds_inc_btn, 8, 3)
	_apply_compact_btn(_bellows_btn, 8, 3)
	_syncing_controls = false


func _render_preview_card() -> void:
	_clear_box(_preview_box)

	# Maker's Tag Preview wears the selected finish/maker culture (with dark-place override)
	var card_ctx := {
		"maker_culture": _selected_finish_culture,
		"origin_culture": station_culture,
		"is_dark_place": is_dark_place,
		"dark_place": is_dark_place,
		"is_rot_site": is_rot_site,
		"rot_site": is_rot_site,
	}
	active_preview_skin_id = SkinLib.resolve_skin_id("item_card", card_ctx)
	var card_rot: bool = active_preview_skin_id == "dark" and SkinLib.is_rot_ground_context("item_card", card_ctx)
	active_preview_theme = SkinLib.build_theme(active_preview_skin_id, text_scale, _effective_viewport_h(), "", card_rot)
	_preview_panel.theme = active_preview_theme
	_preview_panel.rotation = 0.0

	var card_spec: Dictionary = SkinLib.get_skin_spec(active_preview_skin_id, "", card_rot)
	var maker_disp: String = String(card_spec.get("display_name", active_preview_skin_id)).to_upper()
	var is_arm := _data != null and _data.armour_pieces.has(_selected_base_id)

	var hdr := Label.new()
	hdr.theme_type_variation = "SectionLabel"
	hdr.text = "MAKER'S TAG · %s · %s" % [maker_disp, "ARMOUR" if is_arm else "WEAPON"]
	hdr.clip_text = true
	_preview_box.add_child(hdr)

	var title_l := Label.new()
	title_l.name = "PreviewItemTitle"
	title_l.theme_type_variation = "TitleLabel"
	title_l.text = _predicted_display_name()
	title_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_preview_box.add_child(title_l)

	var maker_nm := "Master Smith"
	var setl_nm := "Deepanvil"
	var yr_n := 104
	if _ledger != null:
		yr_n = _ledger.current_year
		if _ledger.is_slot_active(player_slot):
			var st: Dictionary = _ledger.slot_state(player_slot)
			maker_nm = String(st.get("name", maker_nm))
			setl_nm = String(st.get("settlement", setl_nm))

	var prov := Label.new()
	prov.theme_type_variation = "SubtitleLabel"
	prov.text = "By %s · %s · Yr %d" % [maker_nm, setl_nm, yr_n]
	prov.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_preview_box.add_child(prov)

	_preview_box.add_child(HSeparator.new())

	if not bool(_preview_profile.get("ok", false)):
		var errs: Array = _preview_profile.get("errors", ["Invalid recipe configuration."])
		var err_l := Label.new()
		err_l.text = "! " + "; ".join(errs)
		err_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_preview_box.add_child(err_l)
		return

	var stats: Dictionary = _preview_profile.get("stats", {})
	var prop_tbl: Dictionary = _preview_profile.get("property_table", {})
	var heat_d: Dictionary = _preview_profile.get("heat", {})
	var q_val: int = int(stats.get("quality", 128))
	var band: String = String(stats.get("band", "common")).capitalize()
	var mass_kg: float = float(stats.get("mass_kg", 1.0))
	var dur_hits: int = int(stats.get("durability_hits", 300))
	var val_mult: float = float(stats.get("economy_value_mult", 1.0))
	var dom_mat := String(_preview_profile.get("dominant_material", _selected_material_id))
	var mat_noun := _data.material_noun(dom_mat, _selected_finish_culture).capitalize() if _data != null else dom_mat

	# Quality bar
	var q_lbl := Label.new()
	q_lbl.theme_type_variation = "SectionLabel"
	q_lbl.text = "PREDICTED QUALITY · %s (Q %d / 255)" % [band.to_upper(), q_val]
	_preview_box.add_child(q_lbl)

	var q_bar := ProgressBar.new()
	q_bar.min_value = 0.0
	q_bar.max_value = 255.0
	q_bar.value = float(q_val)
	q_bar.show_percentage = false
	q_bar.custom_minimum_size = Vector2(0, 9)
	_preview_box.add_child(q_bar)

	var lines: Array[String] = [
		"Material: %s  |  Value: %.2fx" % [mat_noun, val_mult],
		"Mass: %.2f kg  |  Durability: %d hits" % [mass_kg, dur_hits],
	]
	if is_arm:
		lines.append("Cut %.0f%% · Pierce %.0f%% · Crush %.0f%% · Poise %.1f" % [
			float(stats.get("cut_reduce", 0.0)) * 100.0,
			float(stats.get("pierce_reduce", 0.0)) * 100.0,
			float(stats.get("crush_reduce", 0.0)) * 100.0,
			float(stats.get("poise", 0.0)),
		])
	else:
		lines.append("Light Damage: %.1f  |  Block: %.0f%%" % [
			float(stats.get("light_damage", 14.0)),
			float(stats.get("block_eff", 0.5)) * 100.0,
		])

	lines.append("Hard %.2f · Tough %.2f · Edge %.2f · Purity %.2f" % [
		float(prop_tbl.get("hardness", 0.0)),
		float(prop_tbl.get("toughness", 0.0)),
		float(prop_tbl.get("edge", 0.0)),
		float(prop_tbl.get("purity", 0.0)),
	])

	if heat_d.get("peak_c", null) != null and heat_d.get("work_c", null) is Array:
		var wc: Array = heat_d["work_c"]
		lines.append("Forge Heat: %d°C (Window %d–%d°C)" % [int(heat_d["peak_c"]), int(wc[0]), int(wc[1])])
	var proc_s := String(_preview_profile.get("process_summary", ""))
	if proc_s != "":
		lines.append("Process: " + proc_s)

	for ln: String in lines:
		var l := Label.new()
		l.text = ln
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_preview_box.add_child(l)

	# Quirks & Near-Misses
	var quirks: Array = _preview_profile.get("quirks", [])
	var nmisses: Array = _preview_profile.get("near_misses", [])
	var q_tags: Array[String] = []
	for q_v in quirks:
		var qid := String(q_v)
		var qnm := String(_data.quirk_info(qid).get("name", qid)) if _data != null else qid
		q_tags.append("◆ " + qnm.capitalize())
	if not q_tags.is_empty():
		var ql := Label.new()
		ql.theme_type_variation = "SectionLabel"
		ql.text = "QUIRKS · " + " · ".join(q_tags)
		ql.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_preview_box.add_child(ql)
	elif not nmisses.is_empty() and nmisses[0] is Dictionary:
		var nml := Label.new()
		nml.theme_type_variation = "SubtitleLabel"
		nml.text = "Near-miss: " + String((nmisses[0] as Dictionary).get("hint", ""))
		nml.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_preview_box.add_child(nml)

	# Material Stock Requirement Status (never colour-only)
	var req := _preview_cost if not _preview_cost.is_empty() else get_material_requirement()
	var stock_ok: bool = bool(req.get("sufficient", true))
	var req_l := Label.new()
	req_l.name = "MaterialCostLabel"
	req_l.theme_type_variation = "SectionLabel"
	if not require_materials:
		req_l.text = "● SANDBOX BENCH · MATERIALS UNRESTRICTED"
	elif stock_ok:
		req_l.text = "● STOCK READY · COST %d %s (HAVE %d)" % [
			int(req["required"]), String(req["label"]).to_upper(), int(req["available"])
		]
	else:
		req_l.text = "[!] INSUFFICIENT %s · NEED %d (HAVE %d)" % [
			String(req["label"]).to_upper(), int(req["required"]), int(req["available"])
		]
	req_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_preview_box.add_child(req_l)

	# Forge + Save Pattern action row
	var act_row := HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 8)
	_preview_box.add_child(act_row)

	var forge_btn := Button.new()
	forge_btn.name = "ForgeExecuteButton"
	forge_btn.theme_type_variation = "PrimaryButton"
	forge_btn.text = tr_key("ui.craft.btn_forge")
	forge_btn.disabled = (_ledger == null) or (not _ledger.is_slot_active(player_slot)) or (not stock_ok)
	forge_btn.pressed.connect(func() -> void: execute_craft())
	_apply_preview_btn_pad(forge_btn, 10, 5)
	act_row.add_child(forge_btn)

	var pat_btn := Button.new()
	pat_btn.name = "SavePatternButton"
	pat_btn.text = tr_key("ui.craft.btn_save_pattern")
	pat_btn.disabled = (_ledger == null) or (not _ledger.is_slot_active(player_slot))
	pat_btn.pressed.connect(func() -> void: save_active_pattern())
	_apply_preview_btn_pad(pat_btn, 8, 5)
	act_row.add_child(pat_btn)


func _apply_preview_btn_pad(btn: Button, px_h: int = 8, px_v: int = 5) -> void:
	if active_preview_theme == null:
		return
	var vtype: String = btn.theme_type_variation if btn.theme_type_variation != "" else "Button"
	for st: String in ["normal", "hover", "focus", "pressed", "disabled"]:
		var sb: StyleBox = active_preview_theme.get_stylebox(st, vtype)
		if sb != null:
			var dup: StyleBox = sb.duplicate()
			dup.content_margin_left = px_h
			dup.content_margin_right = px_h
			dup.content_margin_top = px_v
			dup.content_margin_bottom = px_v
			btn.add_theme_stylebox_override(st, dup)
