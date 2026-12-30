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

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const SkinLib := preload("res://ui/ui_skin.gd")
const Page := preload("res://ui/screens/hub_page.gd")
const PlayerWords := preload("res://ui/kit/player_words.gd")
const FormatLib := preload("res://core/chronicle_format.gd")

const CATEGORY_ORDER: Array[StringName] = [&"all", &"weapons", &"armour"]

var player_slot: int = 0
var actor_id: int = 0
var station_culture: String = "forgefolk"
var is_dark_place: bool = false
## Where and when the player stands at the bench (the host sets them; the item ledger keeps its own join place).
var bench_place := ""
var bench_year := 0
var is_rot_site: bool = false
var text_scale: float = 1.0
var viewport_h_override: int = 0
var apply_local_craft: bool = true
var require_materials: bool = true

var active_skin_id: String = "forgefolk"
var active_rot_ground: bool = false
var active_theme: Theme = null
var active_spec: Dictionary = {}
## Set by the hub host: the realm material this page is drawn in ("" = standing alone in its culture skin),
## and whether the page wears its culture skin inside the hub.
var page_material: String = ""
var page_culture_skin: bool = false
var _page_theme: Theme = null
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
var _frame: MarginContainer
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
	return ScreenWords.w(key)


func _ready() -> void:
	name = "CraftingScreen"
	rotation = 0.0
	_ensure_ui()
	if _ledger != null and _data != null:
		return    # P1 perf: bound before it entered the tree (PlayerScreensHost), so already skinned and drawn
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

	_page_theme = Page.resolve_theme(page_material, page_culture_skin or active_skin_id == "dark", active_theme, text_scale)
	theme = _page_theme
	_frame.rotation = 0.0
	_render_all()
	return active_skin_id


# ------------------------------------------------------------------------------
# Interactive & programmatic selection API
# ------------------------------------------------------------------------------

func select_category(cat_id: StringName) -> bool:
	if not (cat_id in CATEGORY_ORDER):
		set_error(ScreenWords.w("screen.crafting.unknown_crafting_category", {"cat_id": String(cat_id)}))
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
		set_error(ScreenWords.w("screen.crafting.unknown_blueprint_no_matching", {"base_id": base_id}))
		return false
	_selected_base_id = base_id
	clear_error()
	_recompute_preview()
	_render_all()
	blueprint_selected.emit(player_slot, base_id)
	return true


func select_material(mat_id: String) -> bool:
	if _data == null or not _data.materials.has(mat_id):
		set_error(ScreenWords.w("screen.crafting.unknown_crafting_material", {"mat_id": mat_id}))
		return false
	var mkind := String((_data.materials[mat_id] as Dictionary).get("kind", ""))
	if mkind in ["fuel", "liquid", "additive"]:
		set_error(ScreenWords.w("screen.crafting.material_cannot_serve_as_a", {"mat_id": mat_id, "mkind": mkind}))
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
			set_error(ScreenWords.w("screen.crafting.unknown_additive", {"clean": clean}))
			return false
		if String((_data.materials[clean] as Dictionary).get("kind", "")) != "additive":
			set_error(ScreenWords.w("screen.crafting.is_not_an_additive_flux_or_dust", {"clean": clean}))
			return false
	_selected_additive_id = clean
	clear_error()
	_recompute_preview()
	_render_all()
	return true


func select_finish_culture(culture_id: String) -> bool:
	var norm := culture_id.strip_edges().to_lower()
	if _data == null or not _data.cuisines.has(norm):
		set_error(ScreenWords.w("screen.crafting.unknown_craft_finish_culture", {"culture_id": culture_id}))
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
			set_error(ScreenWords.w("screen.crafting.unknown_crafting_station", {"station_id": station_id}))
			return false
		_selected_station_id = station_id
	if hs_id != "":
		if not _data.heat_sources.has(hs_id):
			set_error(ScreenWords.w("screen.crafting.unknown_heat_source", {"hs_id": hs_id}))
			return false
		_selected_heat_id = hs_id
	if quench_id != "":
		if not _data.quench_media.has(quench_id):
			set_error(ScreenWords.w("screen.crafting.unknown_quench_medium", {"quench_id": quench_id}))
			return false
		_selected_quench_id = quench_id
	if temper_id != "":
		if not _data.tempers.has(temper_id):
			set_error(ScreenWords.w("screen.crafting.unknown_temper", {"temper_id": temper_id}))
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
		var err := tr_key("empty.crafting_ledger")
		set_error(err)
		craft_failed.emit(player_slot, err)
		return {"ok": false, "error": err}

	var spec: Dictionary = override_spec.duplicate(true) if not override_spec.is_empty() else _build_active_spec()
	var base_id: String = String(spec.get("base", ""))
	if base_id == "" or (not _data.weapons.has(base_id) and not _data.armour_pieces.has(base_id)):
		var uerr := "%s ('%s')" % [tr_key("screen.crafting.unknown_craftable_blueprint_or"), base_id]
		set_error(uerr)
		craft_failed.emit(player_slot, uerr)
		return {"ok": false, "error": uerr}

	var val: Dictionary = _data.validate_forge_spec(spec)
	if not bool(val.get("ok", false)):
		var verr := "; ".join(val.get("errors", [ScreenWords.w("screen.crafting.invalid_crafting_specification")]))
		set_error(verr)
		craft_failed.emit(player_slot, verr)
		return {"ok": false, "error": verr}

	var primary_mat: String = _selected_material_id
	var inps: Array = spec.get("inputs", []) if spec.get("inputs") is Array else []
	if not inps.is_empty() and inps[0] is Dictionary:
		primary_mat = String((inps[0] as Dictionary).get("material", primary_mat))

	var req: Dictionary = get_material_requirement(base_id, primary_mat)
	if require_materials and not bool(req["sufficient"]):
		var merr := ScreenWords.w("screen.crafting.insufficient_need_have_in_slot", {"label": String(req["label"]), "required": int(req["required"]), "available": int(req["available"]), "player_slot": player_slot})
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
			var lerr := String(exec_res.get("error", ScreenWords.w("screen.crafting.forging_failed_in_itemledger")))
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
		_status_message = ScreenWords.w("screen.crafting.forged_q_kg", {"display_name": crafted_item.display_name, "band": String(st_d.get("band", "common")).capitalize(), "quality": int(st_d.get("quality", 128)), "crafted_item": "%.2f" % [crafted_item.effective_weight_kg()]})
	else:
		_status_message = ScreenWords.w("screen.crafting.submitted_craft_command_for", {"data": ScreenWords.noun(_data.weapon_noun(base_id).capitalize())})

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
		var err := tr_key("empty.crafting_ledger")
		set_error(err)
		return {"ok": false, "error": err}
	if not bool(_preview_profile.get("ok", false)):
		var err2 := ScreenWords.w("screen.crafting.cannot_save_an_invalid")
		set_error(err2)
		return {"ok": false, "error": err2}
	var ckey_hex := String(_preview_profile.get("craft_key_hex", ""))
	var label := _predicted_display_name()
	var res: Dictionary = _ledger.submit_command(player_slot, "save_pattern", {
		"label": label,
		"craft_key_hex": ckey_hex,
	})
	if not bool(res.get("ok", false)):
		set_error(String(res.get("error", ScreenWords.w("screen.crafting.could_not_save_pattern"))))
		return res
	clear_error()
	_status_message = ScreenWords.w("screen.crafting.saved_pattern_to_slot_craft", {"label": label, "player_slot": player_slot})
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
			"label": ScreenWords.noun(_data.weapon_noun(wid).capitalize()),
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
			"label": ScreenWords.noun(_data.weapon_noun(aid).capitalize()),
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

	var settlement_name := ScreenWords.w("screen.crafting.deepanvil")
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
		return ScreenWords.noun(_data.weapon_noun(_selected_base_id).capitalize()) if _data != null else _selected_base_id
	var dom_mat := String(_preview_profile.get("dominant_material", _selected_material_id))
	var mat_n := _data.material_noun(dom_mat, _selected_finish_culture)
	var base_n := _data.weapon_noun(_selected_base_id)
	var quirks: Array = _preview_profile.get("quirks", [])
	var q_adj := ""
	if not quirks.is_empty():
		q_adj = String(_data.quirk_info(String(quirks[0])).get("name", String(quirks[0])))
		q_adj = q_adj.replace("{creature}", "drake")
	return ScreenWords.noun(("%s %s %s" % [q_adj, mat_n, base_n]).strip_edges().capitalize())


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


## The Theme this page is drawn with (the hub window's material, or the culture skin when it stands alone).
func page_theme() -> Theme:
	return _page_theme if _page_theme != null else active_theme


func page_title() -> String:
	return tr_key("screen.crafting.title")


func page_subtitle() -> String:
	if _ledger == null or not _ledger.is_slot_active(player_slot):
		return ""
	return ScreenWords.w("screen.crafting.craft_iron_timber", {"slot_craft_skill": "%.0f" % [_slot_craft_skill()], "get_slot_good_count": int(_get_slot_good_count("iron")), "get_slot_good_count2": int(_get_slot_good_count("timber")), "coin": int(_ledger.slot_state(player_slot).get("coin", 0)), "money": Page.money()})


func _ensure_ui() -> void:
	if _ui_built:
		return
	_ui_built = true
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL

	# The hub window is the frame and the title bar; this container only lays the page out.
	_frame = MarginContainer.new()
	_frame.name = "CraftingFrame"
	_frame.anchor_right = 1.0
	_frame.anchor_bottom = 1.0
	Page.bare_frame(_frame)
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

	# Kept for callers that read them; the window shows the title, skill and stock.
	_eyebrow_lbl = Label.new()
	_eyebrow_lbl.name = "CraftingEyebrow"
	_eyebrow_lbl.visible = false
	root_v.add_child(_eyebrow_lbl)
	_skill_lbl = Label.new()
	_skill_lbl.name = "CraftSkillLabel"
	_skill_lbl.visible = false
	root_v.add_child(_skill_lbl)
	_title_lbl = Label.new()
	_title_lbl.name = "CraftingTitle"
	_title_lbl.text = tr_key("screen.crafting.title")
	_title_lbl.visible = false
	root_v.add_child(_title_lbl)
	_stock_lbl = Label.new()
	_stock_lbl.name = "StockSummaryLabel"
	_stock_lbl.visible = false
	root_v.add_child(_stock_lbl)

	# Error & status banners
	_error_panel = PanelContainer.new()
	_error_panel.name = "ErrorBanner"
	_error_panel.theme_type_variation = "InnerRecessPanel"
	_error_panel.visible = false
	root_v.add_child(_error_panel)

	_error_lbl = Label.new()
	_error_lbl.name = "ErrorText"
	_error_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_error_lbl.custom_minimum_size = Vector2(120, 0)
	_error_panel.add_child(_error_lbl)

	_status_lbl = Label.new()
	_status_lbl.name = "CraftStatusLabel"
	_status_lbl.theme_type_variation = "SubtitleLabel"
	_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_lbl.custom_minimum_size = Vector2(120, 0)
	_status_lbl.visible = false
	root_v.add_child(_status_lbl)

	# Three columns: what to make, how to work it, and what will come off the anvil.
	var split := Page.WordRow.new()        # where the three do not fit, the maker's tag goes under the bench
	split.name = "CraftingSplit"
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.separation = 14
	root_v.add_child(split)

	var left_col := VBoxContainer.new()
	left_col.name = "BenchColumn"
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_col.size_flags_stretch_ratio = 0.95
	left_col.add_theme_constant_override("separation", 6)
	split.add_child(left_col)

	# Category filter row
	var cat_row := Page.WordRow.new()
	cat_row.name = "CategoryRow"
	cat_row.separation = 4
	left_col.add_child(cat_row)

	for cid: StringName in CATEGORY_ORDER:
		var cb := Button.new()
		cb.name = "Cat_%s" % String(cid)
		cb.text = tr_key("screen.crafting.cat_" + String(cid))
		cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cb.pressed.connect(select_category.bind(cid))
		cat_row.add_child(cb)
		_cat_buttons[cid] = cb

	# Forms scroll inside a recessed well.
	var bp_well: Dictionary = Page.well("BlueprintWell", "InnerRecessPanel", 2)
	_bp_scroll = bp_well["scroll"]
	_bp_scroll.name = "BlueprintScroll"
	_bp_list = bp_well["list"]
	_bp_list.name = "BlueprintList"
	left_col.add_child(bp_well["panel"] as Control)

	# Bench: material, finish and process, scrolling in its own well.
	var bench_panel := PanelContainer.new()
	bench_panel.name = "BenchControlsPanel"
	bench_panel.theme_type_variation = "InnerRecessPanel"
	bench_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bench_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bench_panel.size_flags_stretch_ratio = 1.0
	bench_panel.clip_contents = true
	split.add_child(bench_panel)
	# Little room for large words: the bench, whose option lists cannot wrap, takes more of the page.
	var share := func() -> void:
		var tight := size.x / maxf(text_scale, 0.1) < 600.0
		bench_panel.size_flags_stretch_ratio = 1.75 if tight else 1.0
		var gap := 4 if tight else 14
		if split.separation != gap:
			split.separation = gap
		var need := _bench_words_px(bench_panel)
		if not is_equal_approx(bench_panel.custom_minimum_size.x, need):
			bench_panel.custom_minimum_size.x = need
	resized.connect(share)
	theme_changed.connect(share)
	split.sort_children.connect(share)

	var bench_scroll := ScrollContainer.new()
	bench_scroll.name = "BenchScroll"
	bench_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bench_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bench_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bench_panel.add_child(bench_scroll)

	var bench_v := VBoxContainer.new()
	bench_v.name = "BenchBody"
	bench_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bench_v.add_theme_constant_override("separation", 6)
	bench_scroll.add_child(bench_v)

	var bench_hdr := Label.new()
	bench_hdr.theme_type_variation = "SectionLabel"
	bench_hdr.text = tr_key("screen.crafting.at_the_bench")
	bench_v.add_child(bench_hdr)

	_mat_opt = _add_opt_field(bench_v, ScreenWords.w("screen.crafting.material"), "MaterialSelect")
	_mat_opt.item_selected.connect(func(idx: int) -> void:
		if not _syncing_controls and idx >= 0 and idx < _material_ids.size():
			select_material(_material_ids[idx])
	)

	_cult_opt = _add_opt_field(bench_v, ScreenWords.w("screen.crafting.finish_style"), "CultureFinishSelect")
	_cult_opt.item_selected.connect(func(idx: int) -> void:
		if not _syncing_controls and idx >= 0 and idx < _culture_ids.size():
			select_finish_culture(_culture_ids[idx])
	)

	_add_opt = _add_opt_field(bench_v, ScreenWords.w("screen.crafting.flux_dust"), "AdditiveSelect")
	_add_opt.item_selected.connect(func(idx: int) -> void:
		if not _syncing_controls:
			if idx <= 0:
				select_additive("")
			elif idx - 1 < _additive_ids.size():
				select_additive(_additive_ids[idx - 1])
	)

	_heat_opt = _add_opt_field(bench_v, ScreenWords.w("screen.crafting.heat_source"), "HeatSelect")
	_heat_opt.item_selected.connect(func(idx: int) -> void:
		if not _syncing_controls and idx >= 0 and idx < _heat_ids.size():
			select_process(_heat_ids[idx])
	)

	_quench_opt = _add_opt_field(bench_v, ScreenWords.w("screen.crafting.quench"), "QuenchSelect")
	_quench_opt.item_selected.connect(func(idx: int) -> void:
		if not _syncing_controls and idx >= 0 and idx < _quench_ids.size():
			select_process("", _quench_ids[idx])
	)

	_temper_opt = _add_opt_field(bench_v, ScreenWords.w("screen.crafting.temper"), "TemperSelect")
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
	_folds_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_folds_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_folds_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fold_row.add_child(_folds_lbl)

	_folds_inc_btn = Button.new()
	_folds_inc_btn.name = "FoldsIncBtn"
	_folds_inc_btn.text = "+"
	_folds_inc_btn.pressed.connect(func() -> void: select_process("", "", "", mini(12, _selected_folds + 1)))
	fold_row.add_child(_folds_inc_btn)
	# B9 pad reach: across the row, - and + lead to each other (right from - jumped to the next pane).
	_folds_dec_btn.focus_neighbor_right = _folds_dec_btn.get_path_to(_folds_inc_btn)
	_folds_inc_btn.focus_neighbor_left = _folds_inc_btn.get_path_to(_folds_dec_btn)

	_bellows_btn = Button.new()
	_bellows_btn.name = "BellowsToggle"
	_bellows_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bellows_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bellows_btn.pressed.connect(func() -> void: select_process("", "", "", -1, not _use_bellows))
	bench_v.add_child(_bellows_btn)

	# Dedicated custom name row (never squeezed or clipped)
	_name_edit = LineEdit.new()
	_name_edit.name = "CustomNameInput"
	_name_edit.placeholder_text = ScreenWords.w(NAME_HINTS[0])
	_name_edit.resized.connect(_fit_name_hint)
	_name_edit.theme_changed.connect(_fit_name_hint)
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_edit.text_changed.connect(func(new_t: String) -> void:
		if not _syncing_controls:
			_custom_name = new_t.strip_edges()
			_render_preview_card()
	)
	bench_v.add_child(_name_edit)
	_bellows_btn.focus_neighbor_bottom = _bellows_btn.get_path_to(_name_edit)
	_name_edit.focus_neighbor_top = _name_edit.get_path_to(_bellows_btn)

	# Right pane: the maker's tag as it will be written.
	_preview_panel = PanelContainer.new()
	_preview_panel.name = "CraftPreviewCard"
	_preview_panel.theme_type_variation = "LeafPanel"
	_preview_panel.clip_contents = true
	_preview_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_preview_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_preview_panel.size_flags_stretch_ratio = 1.1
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
	_preview_box.add_theme_constant_override("separation", 5)
	_preview_scroll.add_child(_preview_box)


## The field's hint, and a short one for a narrow field at a large text size (a placeholder cannot wrap).
const NAME_HINTS: Array[String] = ["screen.crafting.give_it_a_name_if_you_wish", "screen.crafting.name_it"]


## The width the bench needs for the longest choice shown in its option lists (they cannot wrap).
func _bench_words_px(bench: Control) -> float:
	var w := 0.0
	for ob: OptionButton in [_mat_opt, _cult_opt, _add_opt, _heat_opt, _quench_opt, _temper_opt]:
		if ob == null or not ob.is_inside_tree():
			continue
		var arrow := ob.get_theme_icon(&"arrow")
		var sb := ob.get_theme_stylebox(&"normal")
		w = maxf(w, ob.get_theme_font(&"font").get_string_size(ob.text, HORIZONTAL_ALIGNMENT_LEFT, -1, ob.get_theme_font_size(&"font_size")).x
			+ (sb.get_minimum_size().x if sb != null else 0.0) + (float(arrow.get_width() + ob.get_theme_constant(&"h_separation")) if arrow != null else 0.0))
	var frame := bench.get_theme_stylebox(&"panel")
	return ceilf(w + (frame.get_minimum_size().x if frame != null else 0.0) + 12.0) if w > 0.0 else 0.0


func _fit_name_hint() -> void:
	var sb := _name_edit.get_theme_stylebox(&"normal")
	var room := _name_edit.size.x - (sb.get_minimum_size().x if sb != null else 0.0)
	var w := _name_edit.get_theme_font(&"font").get_string_size(ScreenWords.w(NAME_HINTS[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, _name_edit.get_theme_font_size(&"font_size")).x
	_name_edit.placeholder_text = ScreenWords.w(NAME_HINTS[0]) if w <= room else ScreenWords.w(NAME_HINTS[1])


func _add_opt_field(grid: Container, label_txt: String, opt_name: String) -> OptionButton:
	var cell := VBoxContainer.new()
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cell.add_theme_constant_override("separation", 1)
	grid.add_child(cell)

	var lbl := Label.new()
	lbl.theme_type_variation = "SectionLabel"
	lbl.text = label_txt
	lbl.clip_text = true
	cell.add_child(lbl)

	var ob := OptionButton.new()
	ob.name = opt_name
	(load("res://polish/pad_controls.gd") as GDScript).call(&"wire_option", ob)   # B9: d-pad steps it
	ob.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ob.fit_to_longest_item = false
	ob.clip_text = true
	ob.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	cell.add_child(ob)
	return ob


func _apply_compact_btn(btn: Button, px_h: int = 8, px_v: int = 4) -> void:
	Page.compact(btn, page_theme(), px_h, px_v)


func _clear_box(box: Node) -> void:
	for ch in box.get_children():
		box.remove_child(ch)
		ch.queue_free()


func _sync_banners() -> void:
	if not _ui_built:
		return
	_error_panel.visible = _error_message != ""
	_error_lbl.text = _error_message
	_status_lbl.visible = _status_message != "" and _error_message == ""
	_status_lbl.text = _status_message if _status_lbl.visible else ""


func _render_all() -> void:
	if not _ui_built:
		return
	_sync_banners()

	var skin_label: String = String(active_spec.get("display_name", active_skin_id)).to_upper()
	var st_noun: String = _data.process_noun("stations", _selected_station_id).to_upper() if _data != null else ScreenWords.w("screen.crafting.forge")
	_eyebrow_lbl.text = skin_label
	_skill_lbl.text = ScreenWords.w("screen.crafting.craft", {"slot_craft_skill": "%.0f" % [_slot_craft_skill()], "st_noun": st_noun.to_lower()})

	var iron_n := _get_slot_good_count("iron")
	var wood_n := _get_slot_good_count("timber")
	var coin_n := int(_ledger.slot_state(player_slot).get("coin", 0)) if (_ledger != null and _ledger.is_slot_active(player_slot)) else 0
	_stock_lbl.text = ScreenWords.w("screen.crafting.iron_timber", {"iron_n": int(iron_n), "wood_n": int(wood_n), "coin_n": coin_n, "money": Page.money()})

	var cat_sz: int = Page.button_px(text_scale)
	for cid: StringName in CATEGORY_ORDER:
		var cb: Button = _cat_buttons[cid]
		Page.toolbar_button(cb, page_theme(), text_scale, cid == _active_category)
		cb.add_theme_font_size_override("font_size", cat_sz)

	_render_blueprint_list()
	_sync_bench_controls()
	_render_preview_card()


func _render_blueprint_list() -> void:
	_clear_box(_bp_list)
	if _filtered_blueprints.is_empty():
		var el := Label.new()
		el.name = "EmptyBlueprintsLabel"
		el.theme_type_variation = "SubtitleLabel"
		el.text = tr_key("empty.crafting_blueprints")
		el.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		el.custom_minimum_size = Vector2(80, 0)
		_bp_list.add_child(Page.empty_state(el))
		return

	for bp: Dictionary in _filtered_blueprints:
		var bid := String(bp["id"])
		var is_sel := (bid == _selected_base_id)
		var req := get_material_requirement(bid, _selected_material_id)
		var kind_tag := "armour" if String(bp["kind"]) == "armour" else Page.plain_name(String(bp["family"])).to_lower()
		var mark := "" if bool(req["sufficient"]) else ScreenWords.w("screen.crafting.you_lack_it")
		var btn := Button.new()
		btn.name = "BpRow_%s" % bid.replace(".", "_")
		Page.list_row(btn, page_theme(), text_scale, is_sel)
		btn.text = "%s  ·  %s  ·  %d %s%s" % [
			String(bp["label"]),
			kind_tag,
			int(req["required"]),
			String(req["good"]),
			mark,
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
			var noun := ScreenWords.noun(_data.material_noun(mid, _selected_finish_culture).capitalize())
			var good_s := String(((_data.materials[mid] as Dictionary).get("economy", {}) as Dictionary).get("good", "iron"))
			_mat_opt.add_item("%s (%s)" % [noun, ScreenWords.noun(good_s)])
			if mid == _selected_material_id:
				mat_idx = i
		if _mat_opt.item_count > 0:
			_mat_opt.select(mat_idx)

		_cult_opt.clear()
		var cult_idx := 0
		for i in _culture_ids.size():
			var cid := _culture_ids[i]
			var sp := SkinLib.get_skin_spec(cid)
			_cult_opt.add_item(ScreenWords.noun(String(sp.get("display_name", cid.replace("_", " ").capitalize()))))
			if cid == _selected_finish_culture:
				cult_idx = i
		if _cult_opt.item_count > 0:
			_cult_opt.select(cult_idx)

		_add_opt.clear()
		_add_opt.add_item(ScreenWords.w("screen.crafting.none"))
		var add_idx := 0
		for i in _additive_ids.size():
			var aid := _additive_ids[i]
			_add_opt.add_item(ScreenWords.noun(_data.material_noun(aid).capitalize()))
			if aid == _selected_additive_id:
				add_idx = i + 1
		_add_opt.select(add_idx)

		_heat_opt.clear()
		var heat_idx := 0
		for i in _heat_ids.size():
			var hid := _heat_ids[i]
			_heat_opt.add_item(ScreenWords.noun(_data.process_noun("heat_sources", hid).capitalize()))
			if hid == _selected_heat_id:
				heat_idx = i
		if _heat_opt.item_count > 0:
			_heat_opt.select(heat_idx)

		_quench_opt.clear()
		var q_idx := 0
		for i in _quench_ids.size():
			var qid := _quench_ids[i]
			_quench_opt.add_item(ScreenWords.noun(_data.process_noun("quench_media", qid).capitalize()))
			if qid == _selected_quench_id:
				q_idx = i
		if _quench_opt.item_count > 0:
			_quench_opt.select(q_idx)

		_temper_opt.clear()
		var t_idx := 0
		for i in _temper_ids.size():
			var tid := _temper_ids[i]
			_temper_opt.add_item(ScreenWords.noun(_data.process_noun("tempers", tid).capitalize()))
			if tid == _selected_temper_id:
				t_idx = i
		if _temper_opt.item_count > 0:
			_temper_opt.select(t_idx)

	_folds_lbl.text = ScreenWords.w("screen.crafting.folds", {"selected_folds": _selected_folds})
	_bellows_btn.text = ScreenWords.w("screen.crafting.bellows_working") if _use_bellows else ScreenWords.w("screen.crafting.bellows_idle")
	Page.toolbar_button(_bellows_btn, page_theme(), text_scale, _use_bellows)
	_folds_dec_btn.custom_minimum_size = Vector2(44, 0)
	_folds_inc_btn.custom_minimum_size = Vector2(44, 0)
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
	_preview_panel.theme = Page.tag_theme(page_material, page_culture_skin or active_skin_id == "dark", active_preview_theme, text_scale)
	_preview_panel.rotation = 0.0

	var card_spec: Dictionary = SkinLib.get_skin_spec(active_preview_skin_id, "", card_rot)
	var maker_disp: String = String(card_spec.get("display_name", active_preview_skin_id)).to_upper()
	var is_arm := _data != null and _data.armour_pieces.has(_selected_base_id)

	var hdr := Label.new()
	hdr.theme_type_variation = "SectionLabel"
	hdr.text = ScreenWords.w("screen.crafting.makers_tag_work", {"maker_disp": maker_disp})
	hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hdr.custom_minimum_size = Vector2(80, 0)
	_preview_box.add_child(hdr)

	var title_l := Label.new()
	title_l.name = "PreviewItemTitle"
	title_l.theme_type_variation = "HeadingLabel"
	title_l.text = _predicted_display_name()
	title_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_l.custom_minimum_size = Vector2(80, 0)
	_preview_box.add_child(title_l)

	var maker_nm := ScreenWords.w("screen.crafting.master_smith")
	var setl_nm := ScreenWords.w("screen.crafting.deepanvil")
	var yr_n := 104
	if _ledger != null:
		yr_n = _ledger.current_year
		if _ledger.is_slot_active(player_slot):
			var st: Dictionary = _ledger.slot_state(player_slot)
			maker_nm = PlayerWords.name_for(player_slot, String(st.get("name", "")))
			setl_nm = String(st.get("settlement", setl_nm))
	if bench_place != "":
		setl_nm = bench_place
	if bench_year > 0:
		yr_n = bench_year

	var prov := Label.new()
	prov.theme_type_variation = "SubtitleLabel"
	prov.text = ScreenWords.w("screen.crafting.by_year", {"maker_nm": maker_nm, "setl_nm": setl_nm, "yr_n": int(yr_n)})
	prov.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prov.custom_minimum_size = Vector2(80, 0)
	_preview_box.add_child(prov)

	_preview_box.add_child(HSeparator.new())

	if not bool(_preview_profile.get("ok", false)):
		var errs: Array = _preview_profile.get("errors", [ScreenWords.w("screen.crafting.invalid_recipe_configuration")])
		var err_l := Label.new()
		err_l.text = "; ".join(errs)
		err_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		err_l.custom_minimum_size = Vector2(80, 0)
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
	var mat_noun := ScreenWords.noun(_data.material_noun(dom_mat, _selected_finish_culture).capitalize()) if _data != null else dom_mat

	# Quality bar
	var q_lbl := Label.new()
	q_lbl.theme_type_variation = "SectionLabel"
	q_lbl.text = ScreenWords.w("screen.crafting.likely_quality", {"band": band.to_upper()})
	_preview_box.add_child(q_lbl)

	var q_bar := ProgressBar.new()
	q_bar.min_value = 0.0
	q_bar.max_value = 255.0
	q_bar.value = float(q_val)
	q_bar.show_percentage = false
	q_bar.custom_minimum_size = Vector2(0, 9)
	_preview_box.add_child(q_bar)

	var lines: Array[String] = [
		ScreenWords.w("screen.crafting.worth_times_a_plain_piece", {"mat_noun": mat_noun, "val_mult": "%.1f" % [val_mult]}),
		ScreenWords.w("screen.crafting.weight_kg_lasts_about_blows", {"mass_kg": "%.2f" % [mass_kg], "dur_hits": dur_hits}),
	]
	if is_arm:
		lines.append(ScreenWords.w("screen.crafting.turns_cuts_thrusts_blows_poise", {"cut_reduce": "%.0f" % [float(stats.get("cut_reduce", 0.0)) * 100.0], "pierce_reduce": "%.0f" % [float(stats.get("pierce_reduce", 0.0)) * 100.0], "crush_reduce": "%.0f" % [float(stats.get("crush_reduce", 0.0)) * 100.0], "poise": "%.1f" % [float(stats.get("poise", 0.0))]}))
	else:
		lines.append(ScreenWords.w("screen.crafting.damage_blocks", {"light_damage": "%.1f" % [float(stats.get("light_damage", 14.0))], "block_eff": "%.0f" % [float(stats.get("block_eff", 0.5)) * 100.0]}))

	lines.append(ScreenWords.w("screen.crafting.hardness_toughness_edge_purity", {"hardness": "%.2f" % [float(prop_tbl.get("hardness", 0.0))], "toughness": "%.2f" % [float(prop_tbl.get("toughness", 0.0))], "edge": "%.2f" % [float(prop_tbl.get("edge", 0.0))], "purity": "%.2f" % [float(prop_tbl.get("purity", 0.0))]}))

	if heat_d.get("peak_c", null) != null and heat_d.get("work_c", null) is Array:
		var wc: Array = heat_d["work_c"]
		lines.append(ScreenWords.w("screen.crafting.forge_heat_c_it_works_best_at", {"peak_c": int(heat_d["peak_c"]), "wc": int(wc[0]), "wc2": int(wc[1])}))
	var proc_s := String(_preview_profile.get("process_summary", ""))
	if proc_s != "":
		var parts := PackedStringArray()
		for p: String in proc_s.split(", "):
			parts.append(ScreenWords.wp("screen.crafting.folded", int(p)) if p.ends_with(" folds") or p.ends_with(" fold") else ScreenWords.noun(p))
		lines.append(", ".join(parts))

	for ln: String in lines:
		var l := Label.new()
		l.text = ln
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(80, 0)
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
		ql.text = ScreenWords.w("screen.crafting.quirks") + " · ".join(q_tags)
		ql.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ql.custom_minimum_size = Vector2(80, 0)
		_preview_box.add_child(ql)
	elif not nmisses.is_empty() and nmisses[0] is Dictionary:
		var nml := Label.new()
		nml.theme_type_variation = "SubtitleLabel"
		nml.text = ScreenWords.w("screen.crafting.nearly") + String((nmisses[0] as Dictionary).get("hint", ""))
		nml.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nml.custom_minimum_size = Vector2(80, 0)
		_preview_box.add_child(nml)

	# Material Stock Requirement Status (never colour-only)
	var req := _preview_cost if not _preview_cost.is_empty() else get_material_requirement()
	var stock_ok: bool = bool(req.get("sufficient", true))
	var req_l := Label.new()
	req_l.name = "MaterialCostLabel"
	req_l.theme_type_variation = "SectionLabel"
	if not require_materials:
		req_l.text = ScreenWords.w("screen.crafting.the_bench_is_stocked_for_you")
	elif stock_ok:
		req_l.text = ScreenWords.w("screen.crafting.costs_you_have", {"required": int(req["required"]), "label": String(req["label"]).to_upper(), "available": int(req["available"])})
	else:
		req_l.text = ScreenWords.w("screen.crafting.not_enough_need_you_have", {"label": String(req["label"]).to_upper(), "required": int(req["required"]), "available": int(req["available"])})
	req_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	req_l.custom_minimum_size = Vector2(80, 0)
	_preview_box.add_child(req_l)

	# Forge + Save Pattern action row
	var act_row := Page.WordRow.new()
	act_row.name = "ForgeActs"
	act_row.separation = 8
	_preview_box.add_child(act_row)

	var forge_btn := Button.new()
	forge_btn.name = "ForgeExecuteButton"
	forge_btn.theme_type_variation = "PrimaryButton"
	forge_btn.text = tr_key("screen.crafting.forge_it")
	forge_btn.disabled = (_ledger == null) or (not _ledger.is_slot_active(player_slot)) or (not stock_ok)
	forge_btn.pressed.connect(func() -> void: execute_craft())
	forge_btn.clip_text = true
	forge_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	act_row.add_child(forge_btn)

	var pat_btn := Button.new()
	pat_btn.name = "SavePatternButton"
	pat_btn.text = tr_key("screen.crafting.keep_pattern")
	pat_btn.disabled = (_ledger == null) or (not _ledger.is_slot_active(player_slot))
	pat_btn.pressed.connect(func() -> void: save_active_pattern())
	pat_btn.clip_text = true
	pat_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	act_row.add_child(pat_btn)
	# The pad crosses from the bench to the tag's buttons also when they are scrolled out of sight.
	var first := pat_btn if forge_btn.disabled else forge_btn
	for b: Button in [_bellows_btn, _folds_inc_btn]:
		if b.is_inside_tree() and first.is_inside_tree():
			b.focus_neighbor_right = b.get_path_to(first)
	for side: Array in [[&"focus_neighbor_right", &"focus_neighbor_left"], [&"focus_neighbor_bottom", &"focus_neighbor_top"]]:
		if not forge_btn.disabled and not pat_btn.disabled and forge_btn.is_inside_tree():
			forge_btn.set(side[0], forge_btn.get_path_to(pat_btn))
			pat_btn.set(side[1], pat_btn.get_path_to(forge_btn))


func _apply_preview_btn_pad(btn: Button, px_h: int = 8, px_v: int = 5) -> void:
	Page.compact(btn, _preview_panel.theme if _preview_panel != null else page_theme(), px_h, px_v)
