class_name InventoryScreen
extends Control
## G-30 Inventory & Equipment Screen (docs/UI_STYLE.md §1–§4, docs/UI_SCREENS.md §3.1).
##
## Driven live by ItemLedger + ItemModel for a specific `player_slot: int`:
##   - 5 core equipment slots (weapon, offhand, armour, cloak, charm) mapped onto ItemLedger.EQUIP_SLOTS
##   - Bag filter tabs (All, Weapons, Armour, Provisions, Curios)
##   - Hanging Maker's Tag (Item Detail Card) dynamically skinned to the maker's culture
##     (`item.craft_spec["culture"]`, falling back to origin_culture, overridden by dark places)
##   - Encumbrance bar + Swim-weight threshold warning (15.0 kg = SwimController.HEAVY_ARMOUR_KG)
##   - Routes `&"equip"` via CommandBus / CommandOps (plus live ItemLedger equip/unequip sync)
##
## Strictly MULTIPLAYER_READY: bound explicitly to `player_slot: int` with ZERO player singletons.

signal equip_command_emitted(player_slot: int, cmd: GameCommand)
signal item_selected(player_slot: int, item_id: int)
signal inventory_changed(player_slot: int)

const SkinLib := preload("res://ui/ui_skin.gd")
const SwimLib := preload("res://surfaces/swim_controller.gd")
const FormatLib := preload("res://core/chronicle_format.gd")

const SWIM_WEIGHT_THRESHOLD_KG: float = SwimLib.HEAVY_ARMOUR_KG  # 15.0 kg (GAPS G-12)
const FILTER_ORDER: Array[StringName] = [&"all", &"weapons", &"armour", &"provisions", &"curios"]

## 5 core UI equipment slots -> canonical ItemLedger.EQUIP_SLOTS mapping.
const UI_EQUIP_SLOTS: Array[Dictionary] = [
	{"id": "weapon", "label": "WEAPON", "ledger_slot": "main_hand", "fallbacks": ["main_hand"]},
	{"id": "offhand", "label": "OFFHAND", "ledger_slot": "off_hand", "fallbacks": ["off_hand"]},
	{"id": "armour", "label": "ARMOUR", "ledger_slot": "torso:over", "fallbacks": ["torso:over", "torso:mid", "torso:under", "head:over"]},
	{"id": "cloak", "label": "CLOAK", "ledger_slot": "cloak:cloak", "fallbacks": ["cloak:cloak", "cloak:over"]},
	{"id": "charm", "label": "CHARM", "ledger_slot": "neck", "fallbacks": ["neck", "ring_0", "ring_1"]},
]

const STRINGS := {
	"ui.inv.title": "Satchel and Belt",
	"ui.inv.filter_all": "All",
	"ui.inv.filter_weapons": "Weapons",
	"ui.inv.filter_armour": "Armour",
	"ui.inv.filter_provisions": "Provisions",
	"ui.inv.filter_curios": "Curios",
	"ui.inv.sec_equipped": "EQUIPPED GEAR",
	"ui.inv.sec_pack": "SATCHEL & BELT",
	"ui.inv.btn_equip": "EQUIP",
	"ui.inv.btn_unequip": "UNEQUIP",
	"ui.inv.btn_store": "PACK",
	"ui.inv.empty_pack": "Your satchel holds nothing but lint and road dust.",
	"ui.inv.empty_filter": "No items in this satchel section.",
	"ui.inv.empty_tag": "Select an item to read its mark and history.",
}

var player_slot: int = 0
var actor_id: int = 0
var origin_culture: String = "hearthfolk"
var is_dark_place: bool = false
var is_rot_site: bool = false
var text_scale: float = 1.0
var viewport_h_override: int = 0

var active_skin_id: String = "hearthfolk"
var active_rot_ground: bool = false
var active_theme: Theme = null
var active_spec: Dictionary = {}
var active_card_skin_id: String = "hearthfolk"
var active_card_theme: Theme = null

var _ledger: ItemLedger = null
var _command_bus: CommandBus = null
var _seq_provider: Callable = Callable()
var _local_seq: int = 0

var _active_filter: StringName = &"all"
var _selected_item_id: int = 0
var _error_message: String = ""

var _cached_items: Array[ItemModel] = []
var _cached_filtered: Array[ItemModel] = []
var _cached_commodities: Array[Dictionary] = []
var _cached_equip_map: Dictionary = {}      # ui_slot_id -> ItemModel or null
var _cached_total_kg: float = 0.0
var _cached_equipped_kg: float = 0.0
var _cached_load_frac: float = 0.0
var _cached_coin: int = 0
var _swim_warning_active: bool = false
var _overloaded_active: bool = false

var _ui_built: bool = false
var _frame: PanelContainer
var _eyebrow_lbl: Label
var _coin_lbl: Label
var _title_lbl: Label
var _load_lbl: Label
var _load_bar: ProgressBar
var _warn_lbl: Label
var _error_panel: PanelContainer
var _error_lbl: Label
var _equip_grid: GridContainer
var _filter_buttons: Dictionary = {}
var _bag_scroll: ScrollContainer
var _bag_list: VBoxContainer
var _card_panel: PanelContainer
var _card_scroll: ScrollContainer
var _card_box: VBoxContainer


static func tr_key(key: String) -> String:
	return String(STRINGS.get(key, key))


func _ready() -> void:
	name = "InventoryScreen"
	rotation = 0.0
	_ensure_ui()
	apply_skin(origin_culture, is_dark_place, is_rot_site)
	refresh()


func bind(
	p_player_slot: int,
	p_ledger: ItemLedger,
	p_command_bus: CommandBus = null,
	p_actor_id: int = 0,
	p_origin_culture: String = "hearthfolk",
	p_dark_place: bool = false,
	p_rot_site: bool = false,
	p_seq_provider: Callable = Callable()
) -> void:
	player_slot = p_player_slot
	_ledger = p_ledger
	_command_bus = p_command_bus
	_seq_provider = p_seq_provider
	actor_id = p_actor_id
	if actor_id == 0 and _ledger != null:
		var st: Dictionary = _ledger.slot_state(player_slot)
		actor_id = int(st.get("person_id", 0))
	if actor_id == 0 and _command_bus != null and _command_bus.slots != null:
		actor_id = _command_bus.slots.person_of(player_slot)
	origin_culture = p_origin_culture if p_origin_culture.strip_edges() != "" else "hearthfolk"
	is_dark_place = p_dark_place
	is_rot_site = p_rot_site
	_selected_item_id = 0
	_error_message = ""
	_ensure_ui()
	apply_skin(origin_culture, is_dark_place, is_rot_site)
	refresh()


func set_player_slot(p_slot: int, p_actor_id: int = -1) -> void:
	player_slot = p_slot
	if p_actor_id >= 0:
		actor_id = p_actor_id
	elif _ledger != null:
		var st: Dictionary = _ledger.slot_state(player_slot)
		actor_id = int(st.get("person_id", 0))
	_selected_item_id = 0
	refresh()


func set_error(msg: String) -> void:
	_error_message = msg.strip_edges()
	_sync_error_banner()


func clear_error() -> void:
	_error_message = ""
	_sync_error_banner()


func get_error() -> String:
	return _error_message


func get_active_filter() -> StringName:
	return _active_filter


func get_filter_order() -> Array[StringName]:
	return FILTER_ORDER.duplicate()


func get_selected_item_id() -> int:
	return _selected_item_id


func get_selected_item() -> ItemModel:
	if _ledger == null or _selected_item_id == 0:
		return null
	return _ledger.get_item(player_slot, _selected_item_id)


func get_visible_items() -> Array[ItemModel]:
	return _cached_filtered.duplicate()


func get_equipped_summary() -> Dictionary:
	var out: Dictionary = {}
	for k: String in _cached_equip_map:
		var it: ItemModel = _cached_equip_map[k]
		out[k] = it.item_id if it != null else 0
	return out


func is_swim_warning_active() -> bool:
	return _swim_warning_active


func is_overloaded() -> bool:
	return _overloaded_active


func get_encumbrance_kg() -> float:
	return _cached_total_kg


func get_equipped_weight_kg() -> float:
	return _cached_equipped_kg


func apply_skin(
	culture_id: String,
	p_dark_place: bool = false,
	p_rot_site: bool = false,
	p_text_scale: float = -1.0,
	p_viewport_h: int = 0
) -> String:
	_ensure_ui()
	origin_culture = culture_id if culture_id.strip_edges() != "" else "hearthfolk"
	is_dark_place = p_dark_place
	is_rot_site = p_rot_site and p_dark_place
	if p_text_scale > 0.0:
		text_scale = p_text_scale
	if p_viewport_h > 0:
		viewport_h_override = p_viewport_h

	var ctx := {
		"origin_culture": origin_culture,
		"is_dark_place": is_dark_place,
		"dark_place": is_dark_place,
		"is_rot_site": is_rot_site,
		"rot_site": is_rot_site,
	}
	active_skin_id = SkinLib.resolve_skin_id("inventory", ctx)
	active_rot_ground = active_skin_id == "dark" and SkinLib.is_rot_ground_context("inventory", ctx)
	var vh: int = _effective_viewport_h()
	active_spec = SkinLib.get_skin_spec(active_skin_id, "", active_rot_ground)
	active_theme = SkinLib.build_theme(active_skin_id, text_scale, vh, "", active_rot_ground)

	theme = active_theme
	_frame.theme = active_theme
	_frame.rotation = 0.0
	_render_all()
	return active_skin_id


func select_filter(filter_id: StringName) -> bool:
	if not (filter_id in FILTER_ORDER):
		set_error("Unknown bag filter '%s'." % String(filter_id))
		return false
	_active_filter = filter_id
	clear_error()
	_rebuild_filtered_list()
	_render_all()
	return true


func select_item(item_id: int) -> bool:
	_selected_item_id = item_id
	clear_error()
	_render_bag_list()
	_render_item_card()
	if _selected_item_id != 0:
		item_selected.emit(player_slot, _selected_item_id)
	return get_selected_item() != null


## Routes equip via CommandBus/CommandOps `&"equip"` AND synchronizes ItemLedger equipment slot.
func equip_item(item_id: int, ui_slot_id: String = "") -> Dictionary:
	if _ledger == null or not _ledger.is_slot_active(player_slot):
		var err := "Inventory slot %d is not active." % player_slot
		set_error(err)
		return {"ok": false, "error": err}
	var it: ItemModel = _ledger.get_item(player_slot, item_id)
	if it == null:
		var err2 := "Item %d not found in Slot %d satchel." % [item_id, player_slot]
		set_error(err2)
		return {"ok": false, "error": err2}
	if String(it.condition.get("state", "sound")) == "broken":
		var err3 := "Broken item cannot be equipped — must be reforged."
		set_error(err3)
		return {"ok": false, "error": err3}

	var resolved_ui_slot: String = ui_slot_id if ui_slot_id != "" else _infer_ui_equip_slot(it)
	var ledger_slot: String = _ui_slot_to_ledger_slot(resolved_ui_slot)
	var family: String = _weapon_family_for_item(it)

	# 1. Route `&"equip"` through CommandBus / CommandOps (validates req: ["family"])
	var cmd: GameCommand = _make_equip_command(family, item_id, ledger_slot, false)
	var bus_err := _submit_bus_command(cmd)
	if bus_err != "":
		set_error(bus_err)
		return {"ok": false, "error": bus_err, "command": cmd}

	# 2. Apply authoritative equipment change in ItemLedger for this player_slot
	var res: Dictionary = _ledger.submit_command(player_slot, "equip_item", {
		"item_id": item_id,
		"equip_slot": ledger_slot,
	})
	if not bool(res.get("ok", false)):
		var lerr := String(res.get("error", "Equip failed."))
		set_error(lerr)
		return {"ok": false, "error": lerr, "command": cmd}

	clear_error()
	equip_command_emitted.emit(player_slot, cmd)
	refresh()
	inventory_changed.emit(player_slot)
	return {"ok": true, "item_id": item_id, "ui_slot": resolved_ui_slot, "equip_slot": ledger_slot, "family": family, "command": cmd}


func equip_selected(ui_slot_id: String = "") -> Dictionary:
	if _selected_item_id == 0:
		var err := "Select an item before equipping."
		set_error(err)
		return {"ok": false, "error": err}
	return equip_item(_selected_item_id, ui_slot_id)


func unequip_ui_slot(ui_slot_id: String) -> Dictionary:
	if _ledger == null or not _ledger.is_slot_active(player_slot):
		var err := "Inventory slot %d is not active." % player_slot
		set_error(err)
		return {"ok": false, "error": err}
	var ledger_slot: String = _active_ledger_slot_for_ui_slot(ui_slot_id)
	if ledger_slot == "":
		var err2 := "Nothing equipped in %s." % ui_slot_id
		set_error(err2)
		return {"ok": false, "error": err2}

	var cmd: GameCommand = _make_equip_command("", 0, ledger_slot, true)
	var bus_err := _submit_bus_command(cmd)
	if bus_err != "":
		set_error(bus_err)
		return {"ok": false, "error": bus_err, "command": cmd}

	var res: Dictionary = _ledger.submit_command(player_slot, "unequip_item", {"equip_slot": ledger_slot})
	if not bool(res.get("ok", false)):
		var lerr := String(res.get("error", "Unequip failed."))
		set_error(lerr)
		return {"ok": false, "error": lerr, "command": cmd}

	clear_error()
	equip_command_emitted.emit(player_slot, cmd)
	refresh()
	inventory_changed.emit(player_slot)
	return {"ok": true, "ui_slot": ui_slot_id, "equip_slot": ledger_slot, "command": cmd}


func store_selected_in_pack(container_id: String = "ct.pack") -> Dictionary:
	if _ledger == null or not _ledger.is_slot_active(player_slot):
		var err := "Inventory slot %d is not active." % player_slot
		set_error(err)
		return {"ok": false, "error": err}
	if _selected_item_id == 0:
		var err2 := "Select an item to pack."
		set_error(err2)
		return {"ok": false, "error": err2}
	var res: Dictionary = _ledger.submit_command(player_slot, "store_in_container", {
		"item_id": _selected_item_id,
		"container_id": container_id,
	})
	if not bool(res.get("ok", false)):
		var lerr := String(res.get("error", "Could not store item."))
		set_error(lerr)
		return res
	clear_error()
	refresh()
	inventory_changed.emit(player_slot)
	return res


func refresh() -> void:
	_ensure_ui()
	_cached_items.clear()
	_cached_commodities.clear()
	_cached_equip_map.clear()
	_cached_total_kg = 0.0
	_cached_equipped_kg = 0.0
	_cached_load_frac = 0.0
	_cached_coin = 0
	_swim_warning_active = false
	_overloaded_active = false

	for slot_def: Dictionary in UI_EQUIP_SLOTS:
		_cached_equip_map[String(slot_def["id"])] = null

	if _ledger != null and _ledger.is_slot_active(player_slot):
		var st: Dictionary = _ledger.slot_state(player_slot)
		_cached_coin = int(st.get("coin", 0))
		_cached_total_kg = float(st.get("encumbrance_kg", 0.0))
		_cached_load_frac = float(st.get("load_frac", 0.0))
		_cached_items = _ledger.list_items(player_slot)

		var eq: Dictionary = st.get("equipment", {})
		var seen_eq_ids: Dictionary = {}
		for slot_def: Dictionary in UI_EQUIP_SLOTS:
			var uid: String = String(slot_def["id"])
			for lslot_v in (slot_def["fallbacks"] as Array):
				var lslot: String = String(lslot_v)
				var iid: int = int(eq.get(lslot, 0))
				if iid != 0:
					var it: ItemModel = _ledger.get_item(player_slot, iid)
					if it != null:
						_cached_equip_map[uid] = it
						break
		for lslot_k in eq.keys():
			var iid2: int = int(eq[lslot_k])
			if iid2 != 0 and not seen_eq_ids.has(iid2):
				seen_eq_ids[iid2] = true
				var it2: ItemModel = _ledger.get_item(player_slot, iid2)
				if it2 != null:
					_cached_equipped_kg += it2.effective_weight_kg()
		_cached_equipped_kg = round(_cached_equipped_kg * 100.0) / 100.0

		var comms: Dictionary = st.get("commodities", {})
		var ckeys := comms.keys()
		ckeys.sort()
		for ck in ckeys:
			var c_v: Variant = comms[ck]
			if c_v is Dictionary and int((c_v as Dictionary).get("count", 0)) > 0:
				_cached_commodities.append((c_v as Dictionary).duplicate(true))

		_swim_warning_active = (_cached_equipped_kg > SWIM_WEIGHT_THRESHOLD_KG) or (_cached_total_kg > SWIM_WEIGHT_THRESHOLD_KG)
		_overloaded_active = _cached_load_frac > 1.0 or _cached_total_kg > ItemLedger.CARRY_CAPACITY_KG

	_rebuild_filtered_list()
	_render_all()


# ------------------------------------------------------------------------------
# Internal helpers & CommandBus routing
# ------------------------------------------------------------------------------

func _next_bus_seq() -> int:
	if _seq_provider.is_valid():
		return int(_seq_provider.call(player_slot))
	if _command_bus != null and _command_bus.slots != null and _command_bus.slots.is_active(player_slot):
		var row: Dictionary = _command_bus.slots.row(player_slot)
		return int(row.get("last_client_seq", 0)) + 1
	_local_seq += 1
	return _local_seq


func _make_equip_command(family: String, item_id: int, ledger_slot: String, is_unequip: bool) -> GameCommand:
	var aid: int = actor_id
	if aid == 0 and _command_bus != null and _command_bus.slots != null:
		aid = _command_bus.slots.person_of(player_slot)
	var args: Dictionary = {
		"family": family,
		"item_id": item_id,
		"equip_slot": ledger_slot,
		"unequip": is_unequip,
	}
	return GameCommand.make(aid, &"equip", args, player_slot, _next_bus_seq())


func _submit_bus_command(cmd: GameCommand) -> String:
	var arg_err: String = CommandOps.check_args(cmd.op, cmd.args)
	if arg_err != "":
		return arg_err
	if _command_bus == null:
		return ""
	return _command_bus.submit(cmd)


func _infer_ui_equip_slot(it: ItemModel) -> String:
	if it.template_kind == "armour":
		var b := it.base_id.to_lower()
		if b.contains("cloak") or b.contains("mantle") or b.contains("cape"):
			return "cloak"
		if b.contains("shield") or b.contains("buckler"):
			return "offhand"
		return "armour"
	if it.template_kind == "loot_unique":
		return "charm"
	if it.template_kind == "weapon":
		var fam := _weapon_family_for_item(it)
		if fam == "shield":
			return "offhand"
		return "weapon"
	return "charm"


func _weapon_family_for_item(it: ItemModel) -> String:
	if it.template_kind != "weapon":
		return ""
	var fam: String = String(it.craft_profile.get("family", ""))
	if fam != "":
		return fam
	if it.base_id.contains("heavy") or it.base_id.contains("axe") or it.base_id.contains("mace"):
		return "heavy"
	if it.base_id.contains("dagger") or it.base_id.contains("knife"):
		return "short"
	if it.base_id.contains("spear") or it.base_id.contains("halberd"):
		return "polearm"
	if it.base_id.contains("bow"):
		return "ranged"
	return "blade"


func _ui_slot_to_ledger_slot(ui_slot_id: String) -> String:
	for slot_def: Dictionary in UI_EQUIP_SLOTS:
		if String(slot_def["id"]) == ui_slot_id:
			return String(slot_def["ledger_slot"])
	return "main_hand"


func _active_ledger_slot_for_ui_slot(ui_slot_id: String) -> String:
	if _ledger == null or not _ledger.is_slot_active(player_slot):
		return ""
	var eq: Dictionary = (_ledger.slot_state(player_slot)).get("equipment", {})
	for slot_def: Dictionary in UI_EQUIP_SLOTS:
		if String(slot_def["id"]) == ui_slot_id:
			for lslot_v in (slot_def["fallbacks"] as Array):
				var ls: String = String(lslot_v)
				if int(eq.get(ls, 0)) != 0:
					return ls
	return ""


func _equipped_label_for_item(iid: int) -> String:
	for slot_def: Dictionary in UI_EQUIP_SLOTS:
		var uid: String = String(slot_def["id"])
		var it: ItemModel = _cached_equip_map.get(uid, null)
		if it != null and it.item_id == iid:
			return String(slot_def["label"])
	return ""


func _matches_filter(it: ItemModel) -> bool:
	match _active_filter:
		&"all":
			return true
		&"weapons":
			return it.template_kind in ["weapon", "tool"]
		&"armour":
			return it.template_kind == "armour"
		&"provisions":
			return it.template_kind in ["dish", "drink", "potion"]
		&"curios":
			return it.template_kind == "loot_unique"
		_:
			return true


func _rebuild_filtered_list() -> void:
	_cached_filtered.clear()
	for it: ItemModel in _cached_items:
		if _matches_filter(it):
			_cached_filtered.append(it)
	var still_valid := false
	for it: ItemModel in _cached_filtered:
		if it.item_id == _selected_item_id:
			still_valid = true
			break
	if not still_valid:
		_selected_item_id = _cached_filtered[0].item_id if not _cached_filtered.is_empty() else 0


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
	_frame.name = "InventoryFrame"
	_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_frame.rotation = 0.0
	add_child(_frame)

	var root_v := VBoxContainer.new()
	root_v.name = "InventoryColumn"
	root_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_theme_constant_override("separation", 6)
	_frame.add_child(root_v)

	# Header row
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 8)
	root_v.add_child(top_row)

	_eyebrow_lbl = Label.new()
	_eyebrow_lbl.name = "InventoryEyebrow"
	_eyebrow_lbl.theme_type_variation = "SectionLabel"
	_eyebrow_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_eyebrow_lbl.clip_text = true
	top_row.add_child(_eyebrow_lbl)

	_coin_lbl = Label.new()
	_coin_lbl.name = "PurseLabel"
	_coin_lbl.theme_type_variation = "SectionLabel"
	_coin_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top_row.add_child(_coin_lbl)

	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 10)
	root_v.add_child(title_row)

	_title_lbl = Label.new()
	_title_lbl.name = "InventoryTitle"
	_title_lbl.theme_type_variation = "TitleLabel"
	_title_lbl.text = tr_key("ui.inv.title")
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(_title_lbl)

	# Encumbrance meter & swim warning in reserved right header cell
	var load_box := VBoxContainer.new()
	load_box.name = "EncumbranceBox"
	load_box.add_theme_constant_override("separation", 2)
	_load_box_setup(load_box)
	title_row.add_child(load_box)

	_load_lbl = Label.new()
	_load_lbl.name = "LoadLabel"
	_load_lbl.theme_type_variation = "SectionLabel"
	_load_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	load_box.add_child(_load_lbl)

	_load_bar = ProgressBar.new()
	_load_bar.name = "LoadBar"
	_load_bar.min_value = 0.0
	_load_bar.max_value = 100.0
	_load_bar.show_percentage = false
	_load_bar.custom_minimum_size = Vector2(0, 10)
	load_box.add_child(_load_bar)

	_warn_lbl = Label.new()
	_warn_lbl.name = "SwimWeightWarning"
	_warn_lbl.theme_type_variation = "SectionLabel"
	_warn_lbl.visible = false
	_warn_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root_v.add_child(_warn_lbl)

	_error_panel = PanelContainer.new()
	_error_panel.name = "ErrorBanner"
	_error_panel.theme_type_variation = "InnerRecessPanel"
	_error_panel.visible = false
	root_v.add_child(_error_panel)

	_error_lbl = Label.new()
	_error_lbl.name = "ErrorText"
	_error_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_error_panel.add_child(_error_lbl)

	root_v.add_child(HSeparator.new())

	# Main split: Left Satchel & Equipment | Right Hanging Maker's Tag
	var split := HBoxContainer.new()
	split.name = "InventorySplit"
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 12)
	root_v.add_child(split)

	var left_v := VBoxContainer.new()
	left_v.name = "SatchelColumn"
	left_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_v.size_flags_stretch_ratio = 1.08
	left_v.add_theme_constant_override("separation", 4)
	split.add_child(left_v)

	# 5 core equipment slots strip
	var eq_hdr := Label.new()
	eq_hdr.theme_type_variation = "SectionLabel"
	eq_hdr.text = tr_key("ui.inv.sec_equipped")
	left_v.add_child(eq_hdr)

	_equip_grid = GridContainer.new()
	_equip_grid.name = "EquipmentGrid"
	_equip_grid.columns = 5
	_equip_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_equip_grid.add_theme_constant_override("h_separation", 4)
	_equip_grid.add_theme_constant_override("v_separation", 4)
	left_v.add_child(_equip_grid)

	# Bag filter tabs
	var filter_row := HBoxContainer.new()
	filter_row.name = "FilterRow"
	filter_row.add_theme_constant_override("separation", 4)
	left_v.add_child(filter_row)

	var filter_ratios := {&"all": 0.62, &"weapons": 1.12, &"armour": 1.02, &"provisions": 1.38, &"curios": 0.96}
	for fid: StringName in FILTER_ORDER:
		var fb := Button.new()
		fb.name = "Filter_%s" % String(fid)
		fb.text = tr_key("ui.inv.filter_" + String(fid))
		fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fb.size_flags_stretch_ratio = float(filter_ratios.get(fid, 1.0))
		fb.pressed.connect(select_filter.bind(fid))
		filter_row.add_child(fb)
		_filter_buttons[fid] = fb

	# Scrollable satchel list
	_bag_scroll = ScrollContainer.new()
	_bag_scroll.name = "BagScroll"
	_bag_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bag_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_bag_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left_v.add_child(_bag_scroll)

	_bag_list = VBoxContainer.new()
	_bag_list.name = "BagItems"
	_bag_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bag_list.add_theme_constant_override("separation", 3)
	_bag_scroll.add_child(_bag_list)

	# Right pane: Hanging Maker's Tag (Item Detail Card — skinned to maker's culture!)
	_card_panel = PanelContainer.new()
	_card_panel.name = "MakersTagPanel"
	_card_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_card_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_card_panel.size_flags_stretch_ratio = 0.92
	_card_panel.custom_minimum_size = Vector2(200, 0)
	_card_panel.rotation = 0.0
	split.add_child(_card_panel)

	_card_scroll = ScrollContainer.new()
	_card_scroll.name = "MakersTagScroll"
	_card_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_card_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_card_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_card_panel.add_child(_card_scroll)

	_card_box = VBoxContainer.new()
	_card_box.name = "MakersTagBody"
	_card_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_card_box.add_theme_constant_override("separation", 3)
	_card_scroll.add_child(_card_box)


func _load_box_setup(load_box: VBoxContainer) -> void:
	load_box.custom_minimum_size = Vector2(168, 0)
	load_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _apply_compact_button_padding(btn: Button, px_h: int = 7, px_v: int = 5) -> void:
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


func _sync_error_banner() -> void:
	if not _ui_built:
		return
	_error_panel.visible = _error_message != ""
	_error_lbl.text = "! " + _error_message if _error_message != "" else ""


func _render_all() -> void:
	if not _ui_built:
		return
	_sync_error_banner()

	var skin_label: String = String(active_spec.get("display_name", active_skin_id)).to_upper()
	_eyebrow_lbl.text = "INVENTORY · %s · SLOT %d" % [skin_label, player_slot]
	_coin_lbl.text = "PURSE: %d CP" % _cached_coin
	_load_lbl.text = "LOAD %.1f / %.0f KG" % [_cached_total_kg, ItemLedger.CARRY_CAPACITY_KG]
	_load_bar.value = clampf((_cached_total_kg / ItemLedger.CARRY_CAPACITY_KG) * 100.0, 0.0, 100.0)

	var warns: Array[String] = []
	if _overloaded_active:
		warns.append("[!] OVERLOADED (%.1f / %.0f kg) — Movement slowed" % [_cached_total_kg, ItemLedger.CARRY_CAPACITY_KG])
	if _swim_warning_active:
		var heavy_src: float = _cached_equipped_kg if _cached_equipped_kg > SWIM_WEIGHT_THRESHOLD_KG else _cached_total_kg
		warns.append("[!] SWIM-WEIGHT WARNING (%.1f kg > %.0f kg) — Buoyancy reduced in water" % [heavy_src, SWIM_WEIGHT_THRESHOLD_KG])
	_warn_lbl.visible = not warns.is_empty()
	_warn_lbl.text = "  |  ".join(warns)

	var filt_sz: int = clampi(SkinLib.label_font_size(_effective_viewport_h(), text_scale) - 1, 9, 14)
	for fid: StringName in FILTER_ORDER:
		var fb: Button = _filter_buttons[fid]
		fb.theme_type_variation = "PrimaryButton" if fid == _active_filter else ""
		fb.add_theme_font_size_override("font_size", filt_sz)
		_apply_compact_button_padding(fb, 4, 4)

	_render_equip_grid()
	_render_bag_list()
	_render_item_card()


func _render_equip_grid() -> void:
	_clear_box(_equip_grid)
	var body_font: Font = active_theme.get_font("font", "Label") if active_theme != null else null
	var body_sz: int = maxi(12, active_theme.default_font_size - 2) if active_theme != null else 13
	var slot_hdr_sz: int = clampi(SkinLib.label_font_size(_effective_viewport_h(), text_scale) - 2, 9, 13)
	var recess_base: StyleBox = active_theme.get_stylebox("panel", "InnerRecessPanel") if active_theme != null else null
	for slot_def: Dictionary in UI_EQUIP_SLOTS:
		var uid: String = String(slot_def["id"])
		var ulbl: String = String(slot_def["label"])
		var it: ItemModel = _cached_equip_map.get(uid, null)

		var cell := PanelContainer.new()
		cell.name = "EquipSlot_%s" % uid
		cell.theme_type_variation = "InnerRecessPanel"
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if recess_base != null:
			var rdup: StyleBox = recess_base.duplicate()
			rdup.content_margin_left = 5
			rdup.content_margin_right = 5
			rdup.content_margin_top = 4
			rdup.content_margin_bottom = 4
			cell.add_theme_stylebox_override("panel", rdup)
		_equip_grid.add_child(cell)

		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 1)
		cell.add_child(cv)

		var sl := Label.new()
		sl.theme_type_variation = "SectionLabel"
		sl.add_theme_font_size_override("font_size", slot_hdr_sz)
		sl.text = ulbl
		cv.add_child(sl)

		var val_btn := Button.new()
		val_btn.theme_type_variation = "FlatChoiceButton"
		val_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		val_btn.clip_text = true
		val_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if body_font != null:
			val_btn.add_theme_font_override("font", body_font)
		val_btn.add_theme_font_size_override("font_size", body_sz)
		_apply_compact_button_padding(val_btn, 2, 2)
		if it != null:
			val_btn.text = FormatLib.capitalize_first(it.display_name)
			val_btn.pressed.connect(select_item.bind(it.item_id))
		else:
			val_btn.text = "— Empty"
			val_btn.disabled = true
		cv.add_child(val_btn)


func _render_bag_list() -> void:
	_clear_box(_bag_list)
	if _cached_items.is_empty() and _cached_commodities.is_empty():
		var el := Label.new()
		el.name = "EmptySatchelLabel"
		el.theme_type_variation = "SubtitleLabel"
		el.text = tr_key("ui.inv.empty_pack")
		el.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_bag_list.add_child(el)
		return

	if _cached_filtered.is_empty() and (_active_filter != &"all" and _active_filter != &"curios"):
		var ef := Label.new()
		ef.theme_type_variation = "SubtitleLabel"
		ef.text = tr_key("ui.inv.empty_filter")
		ef.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_bag_list.add_child(ef)
		return

	var body_font: Font = active_theme.get_font("font", "Label") if active_theme != null else null
	var body_sz: int = maxi(13, active_theme.default_font_size - 1) if active_theme != null else 14
	for it: ItemModel in _cached_filtered:
		var is_sel: bool = (it.item_id == _selected_item_id)
		var eq_tag: String = _equipped_label_for_item(it.item_id)
		var stats: Dictionary = it.craft_profile.get("stats", {})
		var band: String = String(stats.get("band", "")).capitalize()
		var badges: Array[String] = []
		if eq_tag != "":
			badges.append("[EQ:%s]" % eq_tag)
		if it.is_stolen():
			badges.append("[! STOLEN]")
		if it.promoted:
			badges.append("[*]")
		if it.bulky:
			badges.append("[BULKY]")
		var cond_s: String = String(it.condition.get("state", "sound"))
		if cond_s != "sound":
			badges.append("[%s]" % cond_s.to_upper())

		var suffix: String = (" " + " ".join(badges)) if not badges.is_empty() else ""
		var band_str: String = (" · " + band) if band != "" else ""
		var row := Button.new()
		row.name = "ItemRow_%d" % (it.item_id & 0xFFFF)
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.theme_type_variation = "PrimaryButton" if is_sel else "FlatChoiceButton"
		if body_font != null:
			row.add_theme_font_override("font", body_font)
		row.add_theme_font_size_override("font_size", body_sz)
		_apply_compact_button_padding(row, 8, 5)
		row.text = "%s%s · %.2f kg%s" % [FormatLib.capitalize_first(it.display_name), band_str, it.effective_weight_kg(), suffix]
		row.pressed.connect(select_item.bind(it.item_id))
		_bag_list.add_child(row)

	if _active_filter in [&"all", &"curios"] and not _cached_commodities.is_empty():
		var chdr := Label.new()
		chdr.theme_type_variation = "SectionLabel"
		chdr.text = "COMMODITY STACKS"
		_bag_list.add_child(chdr)
		for c: Dictionary in _cached_commodities:
			var cl := Label.new()
			var c_kg: float = float(c.get("count", 0)) * float(c.get("unit_kg", 0.25))
			cl.text = "• %s ×%d (%s, %.2f kg)" % [
				String(c.get("id", "good")).replace("_", " ").capitalize(),
				int(c.get("count", 0)),
				String(c.get("freshness_state", "fresh")),
				c_kg,
			]
			cl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_bag_list.add_child(cl)


func _render_item_card() -> void:
	_clear_box(_card_box)
	var it: ItemModel = get_selected_item()

	# Maker's Tag wears the item maker's culture (falling back to origin_culture, dark override applies)
	var maker_culture: String = origin_culture
	if it != null:
		var mc: String = String(it.craft_spec.get("culture", "")).strip_edges()
		if mc != "":
			maker_culture = mc
	var card_ctx := {
		"maker_culture": maker_culture,
		"origin_culture": origin_culture,
		"is_dark_place": is_dark_place,
		"dark_place": is_dark_place,
		"is_rot_site": is_rot_site,
		"rot_site": is_rot_site,
	}
	active_card_skin_id = SkinLib.resolve_skin_id("item_card", card_ctx)
	var card_rot: bool = active_card_skin_id == "dark" and SkinLib.is_rot_ground_context("item_card", card_ctx)
	active_card_theme = SkinLib.build_theme(active_card_skin_id, text_scale, _effective_viewport_h(), "", card_rot)
	_card_panel.theme = active_card_theme
	_card_panel.rotation = 0.0

	if it == null:
		var empty_hdr := Label.new()
		empty_hdr.theme_type_variation = "SectionLabel"
		empty_hdr.text = "MAKER'S TAG"
		_card_box.add_child(empty_hdr)
		var el := Label.new()
		el.theme_type_variation = "SubtitleLabel"
		el.text = tr_key("ui.inv.empty_tag")
		el.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_card_box.add_child(el)
		return

	var card_spec: Dictionary = SkinLib.get_skin_spec(active_card_skin_id, "", card_rot)
	var maker_disp: String = String(card_spec.get("display_name", active_card_skin_id)).to_upper()

	var hdr := Label.new()
	hdr.theme_type_variation = "SectionLabel"
	hdr.text = "MAKER'S TAG · %s · %s" % [maker_disp, it.template_kind.to_upper()]
	_card_box.add_child(hdr)

	var nm := Label.new()
	nm.name = "CardItemTitle"
	nm.theme_type_variation = "TitleLabel"
	nm.text = it.display_name
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card_box.add_child(nm)

	var prov := Label.new()
	prov.theme_type_variation = "SubtitleLabel"
	prov.text = "By %s · %s · Yr %d" % [
		it.maker_name if it.maker_name != "" else "Unknown hand",
		it.origin_settlement if it.origin_settlement != "" else "the Realm",
		it.crafted_year,
	]
	prov.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card_box.add_child(prov)

	_card_box.add_child(HSeparator.new())

	# Material, Quality, Stats & Weight
	var stats: Dictionary = it.craft_profile.get("stats", {})
	var dom_mat: String = String(it.craft_profile.get("dominant_material", it.parts.get("primary", it.base_id)))
	var mat_clean: String = dom_mat.get_slice(".", 1) if dom_mat.contains(".") else dom_mat
	var q_val: int = int(stats.get("quality", it.craft_profile.get("quality", 128)))
	var band: String = String(stats.get("band", "common")).capitalize()

	var eff_w: float = it.effective_weight_kg()
	var soak_delta: float = maxf(0.0, eff_w - it.weight_kg)
	var weight_line: String = "%.2f kg (soaked +%.2f kg)" % [eff_w, soak_delta] if soak_delta > 0.005 else "%.2f kg" % eff_w

	var cond_st: String = String(it.condition.get("state", "sound"))
	var dur_cur: int = int(it.condition.get("durability_hits", 1))
	var dur_max: int = maxi(1, int(it.condition.get("max_durability_hits", 1)))
	var cond_sym: String = "●" if cond_st == "sound" else ("×" if cond_st == "broken" else "▲")

	var detail_lines: Array[String] = [
		"Material: %s  |  Quality: %s (Q %d)" % [mat_clean.replace("_", " ").capitalize(), band, q_val],
		"Weight: %s  |  Vol: %.2f L%s" % [weight_line, it.volume_l, "  |  [BULKY >1.2m]" if it.bulky else ""],
		"Condition: %s %s (%d / %d hits)" % [cond_sym, cond_st.to_upper(), dur_cur, dur_max],
	]
	if stats.has("light_damage"):
		detail_lines.append("Damage: %.1f  |  Block: %.0f%%" % [float(stats["light_damage"]), float(stats.get("block_eff", 0.5)) * 100.0])
	elif stats.has("cut_reduce"):
		detail_lines.append("Cut %.0f%% · Pierce %.0f%% · Crush %.0f%%" % [
			float(stats["cut_reduce"]) * 100.0,
			float(stats.get("pierce_reduce", 0.0)) * 100.0,
			float(stats.get("crush_reduce", 0.0)) * 100.0,
		])
	if it.process_summary.strip_edges() != "":
		detail_lines.append("Process: " + it.process_summary)

	for dl: String in detail_lines:
		var lbl := Label.new()
		lbl.text = dl
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_card_box.add_child(lbl)

	# Non-colour-only flag badges (Stolen, Chronicle Promoted, Quirks)
	var flag_parts: Array[String] = []
	if it.is_stolen():
		flag_parts.append("[! STOLEN] Refused by honest traders")
	if it.promoted:
		flag_parts.append("[* CHRONICLE ITEM]")
	if cond_st == "broken":
		flag_parts.append("[× BROKEN] Must be reforged")
	for q_str: String in it.quirks:
		flag_parts.append("◆ " + q_str.replace("_", " ").capitalize())
	if not flag_parts.is_empty():
		var fl := Label.new()
		fl.theme_type_variation = "SectionLabel"
		fl.text = " · ".join(flag_parts)
		fl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_card_box.add_child(fl)

	# Provenance History (last 2 entries)
	if not it.history.is_empty():
		var hh := Label.new()
		hh.theme_type_variation = "SectionLabel"
		hh.text = "PROVENANCE"
		_card_box.add_child(hh)
		var start_i: int = maxi(0, it.history.size() - 2)
		for hi in range(start_i, it.history.size()):
			var ev: Dictionary = it.history[hi]
			var hl := Label.new()
			hl.theme_type_variation = "SubtitleLabel"
			hl.text = "Yr %d · %s: %s" % [
				int(ev.get("year", it.crafted_year)),
				String(ev.get("kind", "event")).capitalize(),
				String(ev.get("details", "")),
			]
			hl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_card_box.add_child(hl)

	# Action buttons (Equip / Unequip + Store in Pack)
	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 8)
	_card_box.add_child(btn_row)

	var eq_lbl: String = _equipped_label_for_item(it.item_id)
	var eq_btn := Button.new()
	eq_btn.name = "EquipActionButton"
	eq_btn.theme_type_variation = "PrimaryButton"
	if eq_lbl != "":
		eq_btn.text = "%s (%s)" % [tr_key("ui.inv.btn_unequip"), eq_lbl]
		eq_btn.pressed.connect(func() -> void: unequip_ui_slot(eq_lbl.to_lower()))
	else:
		eq_btn.text = tr_key("ui.inv.btn_equip")
		eq_btn.disabled = (cond_st == "broken")
		eq_btn.pressed.connect(func() -> void: equip_selected())
	_apply_compact_button_padding(eq_btn, 10, 5)
	btn_row.add_child(eq_btn)

	var pack_btn := Button.new()
	pack_btn.name = "PackActionButton"
	pack_btn.text = tr_key("ui.inv.btn_store")
	pack_btn.pressed.connect(func() -> void: store_selected_in_pack())
	_apply_compact_button_padding(pack_btn, 10, 5)
	btn_row.add_child(pack_btn)
