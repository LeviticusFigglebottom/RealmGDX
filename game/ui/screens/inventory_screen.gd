class_name InventoryScreen
extends Control
## What the hero owns (docs/UI_STYLE.md, G-30; items lane 2026-12-21): himself on the left in what he wears, with a recess
## for every place a thing can go; his pack in the middle and the quick bar under it; the maker's tag of the chosen thing
## on the right, set against what he has on.
##
## The ItemLedger is the truth; PlayerGear knows what goes where. Everything works three ways: by mouse (click to look,
## double click or the other button to wear, wield or use, drag onto a place, a quick cell or off the page), by keys (the
## arrows, accept, the quick keys 1 to 7 on the thing in focus) and by pad (accept, X to use, Y to lay down).
## Strictly per player_slot; no singletons.

signal equip_command_emitted(player_slot: int, cmd: GameCommand)
signal item_selected(player_slot: int, item_id: int)
signal inventory_changed(player_slot: int)

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const SkinLib := preload("res://ui/ui_skin.gd")
const SwimLib := preload("res://surfaces/swim_controller.gd")
const FormatLib := preload("res://core/chronicle_format.gd")
const Page := preload("res://ui/screens/hub_page.gd")
const PlayerWords := preload("res://ui/kit/player_words.gd")

const SWIM_WEIGHT_THRESHOLD_KG: float = SwimLib.HEAVY_ARMOUR_KG  # 15.0 kg (GAPS G-12)
const FILTER_ORDER: Array[StringName] = [&"all", &"weapons", &"armour", &"provisions", &"curios"]

## The places on the body -> ItemLedger.EQUIP_SLOTS, outermost first where a place has layers. `side`: which side of him.
const UI_EQUIP_SLOTS: Array[Dictionary] = [
	{"id": "head", "label": "screen.inventory.head", "ledger_slot": "head:over", "fallbacks": ["head:over", "head:mid", "head:under"], "side": 0, "ghost": "helm"},
	{"id": "charm", "label": "screen.inventory.neck", "ledger_slot": "neck", "fallbacks": ["neck"], "side": 0, "ghost": "ring"},
	{"id": "cloak", "label": "screen.inventory.slot_cloak", "ledger_slot": "cloak:cloak", "fallbacks": ["cloak:cloak", "cloak:over"], "side": 0, "ghost": "cloak"},
	{"id": "coat", "label": "screen.inventory.over", "ledger_slot": "torso:over", "fallbacks": ["torso:over"], "side": 0, "ghost": "tunic"},
	{"id": "armour", "label": "screen.inventory.body", "ledger_slot": "torso:mid", "fallbacks": ["torso:mid"], "side": 0, "ghost": "mail"},  # theme-lint: ok (equip slot id)
	{"id": "shirt", "label": "screen.inventory.under", "ledger_slot": "torso:under", "fallbacks": ["torso:under"], "side": 0, "ghost": "tunic"},
	{"id": "legs", "label": "screen.inventory.legs", "ledger_slot": "legs:mid", "fallbacks": ["legs:over", "legs:mid"], "side": 0, "ghost": "hose"},
	{"id": "weapon", "label": "screen.inventory.right_hand", "ledger_slot": "main_hand", "fallbacks": ["main_hand"], "side": 1, "ghost": "sword"},
	{"id": "offhand", "label": "screen.inventory.left_hand", "ledger_slot": "off_hand", "fallbacks": ["off_hand"], "side": 1, "ghost": "shield"},
	{"id": "arms", "label": "screen.inventory.arms", "ledger_slot": "arms:mid", "fallbacks": ["arms:over", "arms:mid"], "side": 1, "ghost": "glove"},
	{"id": "hands", "label": "screen.inventory.hands", "ledger_slot": "hands:mid", "fallbacks": ["hands:over", "hands:mid"], "side": 1, "ghost": "glove"},
	{"id": "ring", "label": "screen.inventory.ring", "ledger_slot": "ring_0", "fallbacks": ["ring_0"], "side": 1, "ghost": "ring"},
	{"id": "ring2", "label": "screen.inventory.ring", "ledger_slot": "ring_1", "fallbacks": ["ring_1"], "side": 1, "ghost": "ring"},
	{"id": "feet", "label": "screen.inventory.feet", "ledger_slot": "feet:mid", "fallbacks": ["feet:over", "feet:mid"], "side": 1, "ghost": "boot"},
]
const PACK_COLS := 2                                 # things side by side, each with its name beside its picture
const PACK_NAME_W := 134.0
const PACK_PX := 44.0
## The figure gives some of its width to the words beside it at a large text size.
const PACK_COLS_MIN := 1
const DOLL_W := 212.0
const DOLL_W_LARGE_TEXT := 176.0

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
## Set by the hub host: the realm material this page is drawn in ("" = standing alone in its culture skin),
## and whether the page wears its culture skin inside the hub.
var page_material: String = ""
var page_culture_skin: bool = false
var _page_theme: Theme = null

var _ledger: ItemLedger = null
var _command_bus: CommandBus = null
var _seq_provider: Callable = Callable()
var _local_seq: int = 0

var _active_filter: StringName = &"all"
var _selected_item_id: int = 0
var _error_message: String = ""

## The walked world's answer (slot) -> bool: is there water near this player (ValleyWater)? Unbound: the page warns anywhere.
static var water_near_fn: Callable = Callable()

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
var _frame: MarginContainer
var _eyebrow_lbl: Label
var _coin_lbl: Label
var _title_lbl: Label
var _load_lbl: Label
var _load_bar: ProgressBar
var _warn_lbl: Label
var _error_panel: PanelContainer
var _error_lbl: Label
var gear: PlayerGear = null
## ValleyGear while the page is open in the valley: it lays things on the ground and lets the body eat. Null elsewhere.
var gear_host: Object = null
var _doll: PaperDoll
var _sides: Array[VBoxContainer] = []
var _guard_lbl: Label
var _quick_row: HFlowContainer
var _spell_row: HFlowContainer
var _sockets: Dictionary = {}          # place -> ItemSocket
var _focus_place := ""
var _filter_buttons: Dictionary = {}
var _bag_scroll: ScrollContainer
var _bag_list: GridContainer
var _card_panel: PanelContainer
var _card_scroll: ScrollContainer
var _card_box: VBoxContainer


static func tr_key(key: String) -> String:
	return ScreenWords.w(key)


func _ready() -> void:
	name = "InventoryScreen"
	rotation = 0.0
	_ensure_ui()
	resized.connect(_fit_pack_cols)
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
	gear = PlayerGear.new(p_ledger, p_player_slot) if p_ledger != null else null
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
	gear = PlayerGear.new(_ledger, p_slot) if _ledger != null else null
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
	_fit_pack_cols()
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

	_page_theme = Page.resolve_theme(page_material, page_culture_skin or active_skin_id == "dark", active_theme, text_scale)
	theme = _page_theme
	_frame.rotation = 0.0
	_render_all()
	return active_skin_id


func select_filter(filter_id: StringName) -> bool:
	if not (filter_id in FILTER_ORDER):
		set_error(ScreenWords.w("screen.inventory.unknown_bag_filter", {"filter_id": String(filter_id)}))
		return false
	_active_filter = filter_id
	clear_error()
	_rebuild_filtered_list()
	_render_all()
	return true


func select_item(item_id: int) -> bool:
	_selected_item_id = item_id
	clear_error()
	_mark_chosen()
	_render_item_card()
	if _selected_item_id != 0:
		item_selected.emit(player_slot, _selected_item_id)
	return get_selected_item() != null


## Routes equip via CommandBus/CommandOps `&"equip"` AND synchronizes ItemLedger equipment slot.
func equip_item(item_id: int, ui_slot_id: String = "") -> Dictionary:
	if _ledger == null or not _ledger.is_slot_active(player_slot):
		var err := ScreenWords.w("screen.inventory.inventory_slot_is_not_active", {"player_slot": player_slot})
		set_error(err)
		return {"ok": false, "error": err}
	var it: ItemModel = _ledger.get_item(player_slot, item_id)
	if it == null:
		var err2 := ScreenWords.w("screen.inventory.item_not_found_in_slot_satchel", {"item_id": item_id, "player_slot": player_slot})
		set_error(err2)
		return {"ok": false, "error": err2}
	if String(it.condition.get("state", "sound")) == "broken":
		var err3 := ScreenWords.w("screen.inventory.it_is_broken_a_smith_must")
		set_error(err3)
		return {"ok": false, "error": err3}

	var resolved_ui_slot: String = ui_slot_id if ui_slot_id != "" else _infer_ui_equip_slot(it)
	var may := GearCatalog.slots_for(it)
	if may.is_empty() and ui_slot_id == "":
		var err4 := String(PlayerGear.ERR_WORDS["nowhere"])
		set_error(err4)
		return {"ok": false, "error": err4}
	var ledger_slot: String = _ledger_slot_for(it, resolved_ui_slot)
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
		var lerr := String(res.get("error", ScreenWords.w("screen.inventory.equip_failed")))
		set_error(lerr)
		return {"ok": false, "error": lerr, "command": cmd}

	clear_error()
	if GearCatalog.kind(it) == &"weapon":
		gear.quick_add(item_id)
	equip_command_emitted.emit(player_slot, cmd)
	refresh()
	inventory_changed.emit(player_slot)
	return {"ok": true, "item_id": item_id, "ui_slot": resolved_ui_slot, "equip_slot": ledger_slot, "family": family, "command": cmd}


func equip_selected(ui_slot_id: String = "") -> Dictionary:
	if _selected_item_id == 0:
		var err := ScreenWords.w("screen.inventory.select_an_item_before_equipping")
		set_error(err)
		return {"ok": false, "error": err}
	return equip_item(_selected_item_id, ui_slot_id)


func unequip_ui_slot(ui_slot_id: String) -> Dictionary:
	if _ledger == null or not _ledger.is_slot_active(player_slot):
		var err := ScreenWords.w("screen.inventory.inventory_slot_is_not_active", {"player_slot": player_slot})
		set_error(err)
		return {"ok": false, "error": err}
	var ledger_slot: String = _active_ledger_slot_for_ui_slot(ui_slot_id)
	if ledger_slot == "":
		var err2 := ScreenWords.w("screen.inventory.nothing_equipped_in", {"ui_slot_id": ui_slot_id})
		set_error(err2)
		return {"ok": false, "error": err2}

	var cmd: GameCommand = _make_equip_command("", 0, ledger_slot, true)
	var bus_err := _submit_bus_command(cmd)
	if bus_err != "":
		set_error(bus_err)
		return {"ok": false, "error": bus_err, "command": cmd}

	var res: Dictionary = _ledger.submit_command(player_slot, "unequip_item", {"equip_slot": ledger_slot})
	if not bool(res.get("ok", false)):
		var lerr := String(res.get("error", ScreenWords.w("screen.inventory.unequip_failed")))
		set_error(lerr)
		return {"ok": false, "error": lerr, "command": cmd}

	clear_error()
	equip_command_emitted.emit(player_slot, cmd)
	refresh()
	inventory_changed.emit(player_slot)
	return {"ok": true, "ui_slot": ui_slot_id, "equip_slot": ledger_slot, "command": cmd}


## The chosen thing's own verb: wear or wield it, take it off, eat it, read a spell from the bar.
func use_selected() -> Dictionary:
	var it := get_selected_item()
	if it == null:
		return {"ok": false, "error": "nothing chosen"}
	var on := gear.slot_of(it.item_id)
	if on != "":
		return unequip_ui_slot(_ui_slot_of(on))
	if not GearCatalog.slots_for(it).is_empty():
		return equip_item(it.item_id)
	var r: Dictionary = gear_host.call(&"use", it.item_id) if gear_host != null and is_instance_valid(gear_host) else gear.use_item(it.item_id)
	set_error("" if bool(r.get("ok", false)) else String(r.get("error", "")))
	refresh()
	if bool(r.get("ok", false)):
		inventory_changed.emit(player_slot)
	return r


func set_quick_cell(cell: int, item_id: int) -> Dictionary:
	var it := _ledger.get_item(player_slot, item_id) if _ledger != null else null
	if it == null or not GearCatalog.quickable(it):
		set_error(ScreenWords.w("screen.inventory.that_has_no_use_on_the_quick"))
		return {"ok": false, "error": _error_message}
	var r := gear.set_quick(cell, {"kind": "item", "item_id": item_id})
	set_error("" if bool(r.get("ok", false)) else String(r.get("error", "")))
	refresh()
	inventory_changed.emit(player_slot)
	return r


func clear_quick_cell(cell: int) -> Dictionary:
	var r := gear.set_quick(cell, {})
	refresh()
	inventory_changed.emit(player_slot)
	return r


func drop_selected() -> Dictionary:
	var it := get_selected_item()
	if it == null or gear_host == null or not is_instance_valid(gear_host):
		set_error(ScreenWords.w("screen.inventory.there_is_nowhere_to_lay_it_down"))
		return {"ok": false, "error": _error_message}
	var r: Dictionary = gear_host.call(&"drop", it.item_id)
	set_error("" if bool(r.get("ok", false)) else String(r.get("error", "")))
	_selected_item_id = 0
	refresh()
	inventory_changed.emit(player_slot)
	return r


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

	for slot_def: Dictionary in ScreenWords.said(UI_EQUIP_SLOTS):
		_cached_equip_map[String(slot_def["id"])] = null

	if _ledger != null and _ledger.is_slot_active(player_slot):
		var st: Dictionary = _ledger.slot_state(player_slot)
		_cached_coin = int(st.get("coin", 0))
		_cached_total_kg = float(st.get("encumbrance_kg", 0.0))
		_cached_load_frac = float(st.get("load_frac", 0.0))
		_cached_items = _ledger.list_items(player_slot)

		var eq: Dictionary = st.get("equipment", {})
		var seen_eq_ids: Dictionary = {}
		for slot_def: Dictionary in ScreenWords.said(UI_EQUIP_SLOTS):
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

		# What he wears drags him down, never what is in the pack (ValleySession.sync_swim_armour_mass): the page said of the kit
		# the game had just given him that he would sink with it (QA LOOK_1 no. 4).
		_swim_warning_active = _cached_equipped_kg > SWIM_WEIGHT_THRESHOLD_KG
		if _swim_warning_active and water_near_fn.is_valid():
			_swim_warning_active = bool(water_near_fn.call(player_slot))      # said where he could swim, not on dry land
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
	var may := GearCatalog.slots_for(it)
	return _ui_slot_of(may[0]) if not may.is_empty() else ""


func _ui_slot_of(ledger_slot: String) -> String:
	for d: Dictionary in ScreenWords.said(UI_EQUIP_SLOTS):
		if ledger_slot in (d["fallbacks"] as Array):
			return String(d["id"])
	return ""


## Where `it` goes when it is put on at `ui_slot_id`: its own layer there, else the place itself.
func _ledger_slot_for(it: ItemModel, ui_slot_id: String) -> String:
	for d: Dictionary in ScreenWords.said(UI_EQUIP_SLOTS):
		if String(d["id"]) == ui_slot_id:
			for s: String in GearCatalog.slots_for(it):
				if s in (d["fallbacks"] as Array):
					return s
	return _ui_slot_to_ledger_slot(ui_slot_id)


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
	for slot_def: Dictionary in ScreenWords.said(UI_EQUIP_SLOTS):
		if String(slot_def["id"]) == ui_slot_id:
			return String(slot_def["ledger_slot"])
	return "main_hand"


func _active_ledger_slot_for_ui_slot(ui_slot_id: String) -> String:
	if _ledger == null or not _ledger.is_slot_active(player_slot):
		return ""
	var eq: Dictionary = (_ledger.slot_state(player_slot)).get("equipment", {})
	for slot_def: Dictionary in ScreenWords.said(UI_EQUIP_SLOTS):
		if String(slot_def["id"]) == ui_slot_id:
			for lslot_v in (slot_def["fallbacks"] as Array):
				var ls: String = String(lslot_v)
				if int(eq.get(ls, 0)) != 0:
					return ls
	return ""


func _equipped_label_for_item(iid: int) -> String:
	for slot_def: Dictionary in ScreenWords.said(UI_EQUIP_SLOTS):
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
			return GearCatalog.kind(it) in [&"weapon", &"shield"]
		&"armour":
			return GearCatalog.kind(it) in [&"armour", &"clothing"]  # theme-lint: ok (item kind token)
		&"provisions":
			return it.template_kind in ["dish", "drink", "potion"]
		&"curios":
			return GearCatalog.kind(it) in [&"curio", &"tool"]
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


## The Theme this page is drawn with (the hub window's material, or the culture skin when it stands alone).
func page_theme() -> Theme:
	return _page_theme if _page_theme != null else active_theme


func page_title() -> String:
	return tr_key("screen.inventory.title")


func page_subtitle() -> String:
	if ThemeSitesLedger.is_barter():         # B5: where nothing is bought there is no purse to count
		return ""
	return GearCatalog.word("purse") % VoiceWords.money(_cached_coin)      # (what he carries stands once, over its own bar)


func _ensure_ui() -> void:
	if _ui_built:
		return
	_ui_built = true
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL

	# The hub window is the frame and the title bar; this container only lays the page out.
	_frame = MarginContainer.new()
	_frame.name = "InventoryFrame"
	_frame.anchor_right = 1.0
	_frame.anchor_bottom = 1.0
	_frame.rotation = 0.0
	Page.bare_frame(_frame)
	add_child(_frame)

	var root_v := VBoxContainer.new()
	root_v.name = "InventoryColumn"
	root_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_theme_constant_override("separation", 8)
	_frame.add_child(root_v)

	# Kept for callers that read them; the window shows the title, and the purse sits in its subtitle.
	_eyebrow_lbl = Label.new()
	_eyebrow_lbl.name = "InventoryEyebrow"
	_eyebrow_lbl.visible = false
	root_v.add_child(_eyebrow_lbl)
	_title_lbl = Label.new()
	_title_lbl.name = "InventoryTitle"
	_title_lbl.text = tr_key("screen.inventory.title")
	_title_lbl.visible = false
	root_v.add_child(_title_lbl)
	_coin_lbl = Label.new()
	_coin_lbl.name = "PurseLabel"
	_coin_lbl.visible = false
	root_v.add_child(_coin_lbl)

	# Toolbar: satchel sections on the left, the load meter on the right.
	var tool_row := Page.WordRow.new()
	tool_row.name = "FilterRow"
	tool_row.separation = 6
	root_v.add_child(tool_row)

	for fid: StringName in FILTER_ORDER:
		var fb := Button.new()
		fb.name = "Filter_%s" % String(fid)
		fb.text = tr_key("screen.inventory.filter_" + String(fid))
		fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fb.pressed.connect(select_filter.bind(fid))
		tool_row.add_child(fb)
		_filter_buttons[fid] = fb

	var load_box := VBoxContainer.new()
	load_box.name = "EncumbranceBox"
	load_box.add_theme_constant_override("separation", 3)
	_load_box_setup(load_box)
	tool_row.add_child(load_box)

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
	_warn_lbl.theme_type_variation = "SubtitleLabel"
	_warn_lbl.visible = false
	_warn_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_warn_lbl.custom_minimum_size = Vector2(120, 0)
	root_v.add_child(_warn_lbl)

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

	# Main split: himself, his pack, the maker's tag.
	var split := Page.WordRow.new()            # where the three do not fit beside each other the maker's tag goes under them
	split.name = "InventorySplit"
	split.minimum_size_changed.connect(func() -> void:
		if Page.LayoutGuard.may(self, &"pack_cols"):
			_fit_pack_cols.call_deferred())
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.separation = 16
	root_v.add_child(split)

	var him := VBoxContainer.new()
	him.name = "WornColumn"
	him.size_flags_vertical = Control.SIZE_EXPAND_FILL
	him.add_theme_constant_override("separation", 6)
	split.add_child(him)
	var row := HBoxContainer.new()
	row.name = "WornRow"
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 8)
	him.add_child(row)
	for side in 2:
		var col := VBoxContainer.new()
		col.name = "Places%d" % side
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_theme_constant_override("separation", 5)
		_sides.append(col)
	row.add_child(_sides[0])
	var stage := PanelContainer.new()
	stage.name = "DollStage"
	stage.theme_type_variation = "InnerRecessPanel"
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.clip_contents = true
	row.add_child(stage)
	_doll = PaperDoll.new()
	_doll.name = "PaperDoll"
	_doll.custom_minimum_size = Vector2(DOLL_W, 330)
	_doll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_doll.focus_mode = Control.FOCUS_NONE
	_doll.tooltip_text = ScreenWords.w("screen.inventory.drag_to_turn_scroll_to_look")
	stage.add_child(_doll)
	row.add_child(_sides[1])
	_guard_lbl = Label.new()
	_guard_lbl.name = "GuardLine"
	_guard_lbl.theme_type_variation = "SubtitleLabel"
	_guard_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_guard_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_guard_lbl.custom_minimum_size = Vector2(200, 0)
	him.add_child(_guard_lbl)

	var left_v := VBoxContainer.new()
	left_v.name = "SatchelColumn"
	left_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_v.size_flags_stretch_ratio = 1.15
	left_v.add_theme_constant_override("separation", 6)
	split.add_child(left_v)

	var pack_hdr := Label.new()
	pack_hdr.name = "PackHeader"
	pack_hdr.theme_type_variation = "SectionLabel"
	pack_hdr.text = tr_key("screen.inventory.in_the_pack")
	left_v.add_child(pack_hdr)

	var bag: Dictionary = Page.well("BagWell", "InnerRecessPanel", 2)
	_bag_scroll = bag["scroll"]
	_bag_scroll.name = "BagScroll"
	_bag_list = GridContainer.new()
	_bag_list.name = "BagItems"
	_bag_list.columns = PACK_COLS
	_bag_list.add_theme_constant_override("h_separation", 5)
	_bag_list.add_theme_constant_override("v_separation", 5)
	(bag["list"] as VBoxContainer).add_child(_bag_list)
	left_v.add_child(bag["panel"] as Control)

	var qh := Label.new()
	qh.name = "QuickHeader"
	qh.theme_type_variation = "SectionLabel"
	qh.text = tr_key("screen.inventory.quick_bar")
	left_v.add_child(qh)
	_spell_row = HFlowContainer.new()      # the hands go on on a second line on a narrow canvas
	_spell_row.name = "SpellRow"
	_spell_row.add_theme_constant_override("h_separation", 5)
	_spell_row.add_theme_constant_override("v_separation", 5)
	left_v.add_child(_spell_row)
	left_v.move_child(_spell_row, qh.get_index())
	_quick_row = HFlowContainer.new()
	_quick_row.name = "QuickBarRow"
	_quick_row.add_theme_constant_override("h_separation", 5)
	_quick_row.add_theme_constant_override("v_separation", 5)
	left_v.add_child(_quick_row)

	# Right pane: the maker's tag, a written leaf.
	_card_panel = PanelContainer.new()
	_card_panel.name = "MakersTagPanel"
	_card_panel.theme_type_variation = "LeafPanel"
	_card_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_card_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_card_panel.custom_minimum_size = Vector2(290, 0)
	_card_panel.clip_contents = true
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
	_card_box.add_theme_constant_override("separation", 4)
	_card_scroll.add_child(_card_box)


func _load_box_setup(load_box: VBoxContainer) -> void:
	load_box.custom_minimum_size = Vector2(190, 0)
	load_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _apply_compact_button_padding(btn: Button, px_h: int = 7, px_v: int = 5) -> void:
	Page.compact(btn, page_theme(), px_h, px_v)


func _clear_box(box: Node) -> void:
	for ch in box.get_children():
		box.remove_child(ch)
		ch.queue_free()


func _sync_error_banner() -> void:
	if not _ui_built:
		return
	_error_panel.visible = _error_message != ""
	_error_lbl.text = _error_message


func _render_all() -> void:
	if not _ui_built:
		return
	_sync_error_banner()

	_eyebrow_lbl.text = String(active_spec.get("display_name", active_skin_id))
	_coin_lbl.text = GearCatalog.word("purse") % VoiceWords.money(_cached_coin)
	_load_lbl.text = ScreenWords.w("screen.inventory.load_kg", {"cached_total_kg": "%.1f" % [_cached_total_kg], "carry_capacity_kg": "%.0f" % [ItemLedger.CARRY_CAPACITY_KG]})
	_load_bar.value = clampf((_cached_total_kg / ItemLedger.CARRY_CAPACITY_KG) * 100.0, 0.0, 100.0)

	var warns: Array[String] = []
	if _overloaded_active:
		warns.append(ScreenWords.w("screen.inventory.overloaded_of_kg_you_move", {"cached_total_kg": "%.1f" % [_cached_total_kg], "carry_capacity_kg": "%.0f" % [ItemLedger.CARRY_CAPACITY_KG]}))
	if _swim_warning_active:
		warns.append(ScreenWords.w("screen.inventory.what_you_wear_weighs", {"kg": "%.1f" % _cached_equipped_kg}))
	_warn_lbl.visible = not warns.is_empty()
	_warn_lbl.text = "  ".join(warns)

	for fid: StringName in FILTER_ORDER:
		var fb: Button = _filter_buttons[fid]
		Page.toolbar_button(fb, page_theme(), text_scale, fid == _active_filter)

	var vp := get_viewport()
	var had := vp.gui_get_focus_owner() if vp != null else null
	var inside := had != null and is_ancestor_of(had) and had is ItemSocket
	_render_equip_grid()
	_render_bag_list()
	_render_item_card()
	if inside:
		_refocus.call_deferred()


## The page is drawn again after every change; the focus stays where the hand was (the same place, else the first thing).
func _refocus() -> void:
	var k: Variant = _sockets.get(_focus_place, null)
	if not (k is ItemSocket) or not is_instance_valid(k):
		for p: String in _sockets:
			if p.begins_with("pack:"):
				k = _sockets[p]
				break
	if k is ItemSocket and is_instance_valid(k) and (k as ItemSocket).is_visible_in_tree():
		(k as ItemSocket).grab_focus()


func _socket(place: String, px: float) -> ItemSocket:
	var k := ItemSocket.new(place, px)
	k.name = "Socket_" + place.replace(":", "_")
	_sockets[place] = k
	k.asked.connect(_on_asked)
	k.given.connect(_on_given)
	k.focus_entered.connect(func() -> void:
		_focus_place = place
		if k.item_id != 0:
			select_item(k.item_id))
	return k


func _render_equip_grid() -> void:
	_sockets.clear()
	for col in _sides:
		_clear_box(col)
	for d: Dictionary in ScreenWords.said(UI_EQUIP_SLOTS):
		var uid := String(d["id"])
		var k := _socket("slot:" + uid, 52.0)
		k.ghost_key = String(d["ghost"])
		k.tooltip_text = String(d["label"])
		k.show_item(_cached_equip_map.get(uid, null))
		if k.item != null:
			k.tooltip_text = "%s: %s" % [d["label"], GearCatalog.title(k.item)]
		k.accepts = func(data: Dictionary) -> bool:
			var it := _ledger.get_item(player_slot, int(data["item_id"])) if _ledger != null else null
			return it != null and GearCatalog.slots_for(it).any(func(s: String) -> bool: return s in (d["fallbacks"] as Array))
		k.pressed.connect(func() -> void:
			if k.item_id != 0:
				select_item(k.item_id))
		_sides[int(d["side"])].add_child(k)
	if _doll != null and gear != null:
		_doll.show_gear(gear)
	if gear != null and gear.active():
		_guard_lbl.text = ScreenWords.w("screen.inventory.turns_cuts_points_blows", {"gear": "%.0f" % [gear.turned("torso", "cut") * 100.0], "gear2": "%.0f" % [gear.turned("torso", "pierce") * 100.0], "gear3": "%.0f" % [gear.turned("torso", "crush") * 100.0]})
	else:
		_guard_lbl.text = ""


func _render_quick_bar() -> void:
	_clear_box(_quick_row)
	_clear_box(_spell_row)
	var known: Array[String] = gear.spells() if gear != null else ([] as Array[String])
	_spell_row.visible = not known.is_empty()
	if not known.is_empty():
		var sl := Label.new()
		sl.theme_type_variation = "SectionLabel"
		sl.text = tr_key("screen.inventory.spells")
		sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_spell_row.add_child(sl)
	for sp: String in known:
		var k := _socket("spell:" + sp, 44.0)
		k.spell = sp
		k.icon_key = "spell_" + sp.to_lower()
		k.tooltip_text = "%s: %s" % [sp, tr_key("screen.inventory.drag_a_thing_here_or_press_its")]
		k.pressed.connect(func() -> void:
			if gear.quick_spell(sp) == 0:
				set_error(tr_key("screen.inventory.the_quick_bar_is_full_drag_it"))
			refresh()
			inventory_changed.emit(player_slot))
		_spell_row.add_child(k)
		var nm := Label.new()                   # its name beside the picture: three pictures alone told a newcomer nothing (QA)
		nm.text = sp
		nm.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_spell_row.add_child(nm)
	for c in range(1, ItemLedger.QUICK_CELLS + 1):
		var info := QuickBar.cell(gear, c)
		var k := _socket("cell:%d" % c, 52.0)
		k.cap = _key_word(c)
		var it := gear.item(int(gear.quick(c).get("item_id", 0))) if gear != null else null
		k.show_item(it, int(info["count"]))
		if it == null:
			k.icon_key = String(info["icon"])       # a spell
			k.tooltip_text = String(info["title"]) if String(info["title"]) != "" else tr_key("screen.inventory.drag_a_thing_here_or_press_its")
		k.worn = bool(info["lit"])
		k.accepts = func(data: Dictionary) -> bool:
			if String(data.get("spell", "")) != "":
				return true
			var t := _ledger.get_item(player_slot, int(data["item_id"])) if _ledger != null else null
			return t != null and GearCatalog.quickable(t)
		k.pressed.connect(func() -> void: _on_cell_pressed(c, k))
		_quick_row.add_child(k)


static func _key_word(c: int) -> String:
	for ev: InputEvent in (InputMap.action_get_events(QuickBar.action_of(c)) if InputMap.has_action(QuickBar.action_of(c)) else []):
		if ev is InputEventKey:
			var ke := ev as InputEventKey
			return OS.get_keycode_string(ke.physical_keycode if int(ke.physical_keycode) != 0 else ke.keycode)
	return str(c)


## Accept on a cell: the chosen thing goes there; with nothing new to put, the cell's own thing is chosen.
func _on_cell_pressed(c: int, k: ItemSocket) -> void:
	var it := get_selected_item()
	if it != null and it.item_id != k.item_id and GearCatalog.quickable(it):
		set_quick_cell(c, it.item_id)
	elif k.item_id != 0:
		select_item(k.item_id)


func _on_asked(what: StringName, k: ItemSocket) -> void:
	if k.item_id != 0:
		select_item(k.item_id)
	if String(what).begins_with("cell_"):
		if k.spell != "":
			_put_spell(k.spell, String(what).trim_prefix("cell_").to_int())
		elif k.item_id != 0:
			set_quick_cell(String(what).trim_prefix("cell_").to_int(), k.item_id)
	elif what == &"drop":
		if k.place.begins_with("cell:"):
			clear_quick_cell(k.place.trim_prefix("cell:").to_int())
		elif k.item_id != 0:
			drop_selected()
	elif k.item_id != 0:
		use_selected()


func _put_spell(sp: String, cell: int) -> void:
	gear.quick_spell(sp, cell)
	refresh()
	inventory_changed.emit(player_slot)


func _on_given(data: Dictionary, k: ItemSocket) -> void:
	var iid := int(data["item_id"])
	if String(data.get("spell", "")) != "":
		if k.place.begins_with("cell:"):
			_put_spell(String(data["spell"]), k.place.trim_prefix("cell:").to_int())
		return
	select_item(iid)
	if k.place.begins_with("slot:"):
		equip_item(iid, k.place.trim_prefix("slot:"))
	elif k.place.begins_with("cell:"):
		set_quick_cell(k.place.trim_prefix("cell:").to_int(), iid)
	elif String(data["from"]).begins_with("cell:"):
		clear_quick_cell(String(data["from"]).trim_prefix("cell:").to_int())
	elif String(data["from"]).begins_with("slot:"):
		unequip_ui_slot(String(data["from"]).trim_prefix("slot:"))


func _mark_chosen() -> void:
	for p: String in _sockets:
		var k: ItemSocket = _sockets[p]
		if is_instance_valid(k):
			var on := k.item_id != 0 and k.item_id == _selected_item_id
			if on != k.chosen:
				k.chosen = on
				k.queue_redraw()


## On a narrow canvas (a large interface scale) the pack stands in fewer columns and the figure gives some width, so the
## maker's tag beside them keeps its words; a page with room for two has two.
var _pack_cols := PACK_COLS


func _fit_pack_cols() -> void:
	if _bag_list == null or size.x < 1.0:
		return
	var split := _bag_list.find_parent("InventorySplit") as Page.WordRow
	_card_panel.custom_minimum_size.x = 290.0 if size.x >= 900.0 else 250.0
	var step := PACK_PX + PACK_NAME_W + 5.0              # one thing with its name, and its gap
	if split.row_words_px() > size.x:
		Page.wrap_lines(split)                           # first the one-line words wrap, then the pack gives columns
	var others := split.row_words_px() - maxf(0.0, float(_bag_list.columns - 1)) * step - (_doll.custom_minimum_size.x - DOLL_W_LARGE_TEXT)
	var doll_room := size.x - others - float(PACK_COLS - 1) * step
	var wide := text_scale <= 1.25 and doll_room >= DOLL_W - DOLL_W_LARGE_TEXT
	_doll.custom_minimum_size.x = DOLL_W if wide else DOLL_W_LARGE_TEXT
	var cols := clampi(1 + int(floorf((size.x - others) / step)), PACK_COLS_MIN, PACK_COLS)
	# The hands stand on one line where the page has the room for it, as they always did.
	var hands := -5.0
	for n: Node in _quick_row.get_children():
		if n is Control and not n.is_queued_for_deletion():
			hands += (n as Control).get_combined_minimum_size().x + 5.0
	var col := _quick_row.get_parent() as Control
	_quick_row.custom_minimum_size.x = 0.0
	var spare := size.x - split.row_words_px() + col.get_combined_minimum_size().x
	_quick_row.custom_minimum_size.x = hands if cols == PACK_COLS and hands <= spare + 0.5 else 0.0
	if cols != _pack_cols:
		var was := _pack_cols
		_pack_cols = cols
		if _bag_list.columns == was:                     # the empty pack's one line stays one column
			_bag_list.columns = cols


func _render_bag_list() -> void:
	_clear_box(_bag_list)
	_render_quick_bar()
	_fit_pack_cols.call_deferred()
	var loose := _cached_filtered.filter(func(it: ItemModel) -> bool: return gear.slot_of(it.item_id) == "")
	if loose.is_empty() and (_cached_commodities.is_empty() or not _active_filter in [&"all", &"curios"]):
		_bag_list.columns = 1
		var el := Page.line(tr_key("empty.inventory_pack") if _cached_items.is_empty() else tr_key("empty.inventory_filter"), "SubtitleLabel")
		el.name = "EmptySatchelLabel"
		_bag_list.add_child(Page.empty_state(el))
		_mark_chosen()
		return
	_bag_list.columns = _pack_cols
	var ids := {}
	for it: ItemModel in loose:
		ids[it.item_id] = true
	for st: Dictionary in gear.stacks():
		var it: ItemModel = st["item"]
		if not ids.has(it.item_id):
			continue
		var k := _socket("pack:%d" % it.item_id, PACK_PX)
		k.show_item(it, int(st["count"])).name_beside(GearCatalog.title(it), PACK_NAME_W)
		k.accepts = func(data: Dictionary) -> bool: return not String(data["from"]).begins_with("pack:")
		k.pressed.connect(select_item.bind(it.item_id))
		_bag_list.add_child(k)
	if _active_filter in [&"all", &"curios"]:
		for c: Dictionary in _cached_commodities:
			var k := _socket("goods:" + String(c.get("id", "good")), PACK_PX)
			k.name_beside(Page.plain_name(String(c.get("id", "good"))), PACK_NAME_W)
			k.icon_key = "tools" if not String(c.get("id", "")) in ["grain", "meat_fish"] else ("bread" if String(c["id"]) == "grain" else "meat")
			k.count = int(c.get("count", 0))
			k.tooltip_text = ScreenWords.w("screen.inventory.kg_in_bulk", {"id": Page.plain_name(String(c.get("id", "good"))), "stolen": " (stolen)" if bool(c.get("stolen", false)) else "", "count": int(k.count), "unit_kg": "%.1f" % [float(c.get("count", 0)) * float(c.get("unit_kg", 0.25))]})
			_bag_list.add_child(k)
	_mark_chosen()


func _render_item_card() -> void:
	_clear_box(_card_box)
	var it: ItemModel = get_selected_item()

	# The maker's tag is resolved to the maker's culture (falling back to the origin; dark places override).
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
	# Alone, or on a culture-skinned page, the tag wears the maker's skin; in the hub's forged window it is a
	# vellum leaf that names the maker's people.
	_card_panel.theme = Page.tag_theme(page_material, page_culture_skin or active_skin_id == "dark", active_card_theme, text_scale)
	_card_panel.rotation = 0.0

	if it == null:
		var empty_hdr := Label.new()
		empty_hdr.theme_type_variation = "SectionLabel"
		empty_hdr.text = ScreenWords.w("screen.inventory.makers_tag")
		_card_box.add_child(empty_hdr)
		_card_box.add_child(Page.empty_state(Page.line(tr_key("empty.inventory_tag"), "SubtitleLabel")))
		return

	var n := 1
	for st: Dictionary in gear.stacks():
		if (st["ids"] as Array).has(it.item_id):
			n = int(st["count"])
	ItemCard.fill(_card_box, it, {"rival": gear.rival_of(it), "count": n, "slot": player_slot, "ledger": _ledger,
			"bare": gear.slot_of(it.item_id) == "" and not GearCatalog.slots_for(it).is_empty()})
	var on := gear.slot_of(it.item_id)
	var kind := GearCatalog.kind(it)
	var btn_row := HFlowContainer.new()
	btn_row.name = "CardActions"
	btn_row.add_theme_constant_override("h_separation", 8)
	btn_row.add_theme_constant_override("v_separation", 6)
	_card_box.add_child(btn_row)
	var verb := ""
	if on != "":
		verb = tr_key("screen.inventory.put_away" if kind in [&"weapon", &"shield"] else "screen.inventory.take_off")
	elif not GearCatalog.slots_for(it).is_empty():
		verb = tr_key("screen.inventory.take_in_hand" if kind in [&"weapon", &"shield"] else "screen.inventory.put_on")
	else:
		verb = String({"eat": ScreenWords.w("screen.inventory.eat"), "drink": ScreenWords.w("screen.inventory.drink"), "bind": ScreenWords.w("screen.inventory.bind_a_wound"), "whet": ScreenWords.w("screen.inventory.whet_the_blade_in_hand"), "light": ScreenWords.w("screen.inventory.light_it"), "read": ScreenWords.w("screen.inventory.read_it")}.get(GearCatalog.use_of(it), ""))
	if verb != "":
		var eq_btn := _card_button("EquipActionButton", verb, true)
		eq_btn.disabled = String(it.condition.get("state", "")) == "broken" and on == ""
		eq_btn.pressed.connect(func() -> void: use_selected())
		btn_row.add_child(eq_btn)
	if GearCatalog.quickable(it):
		var cell := gear.quick_cell_of(it.item_id)
		var qb := _card_button("QuickActionButton", tr_key("screen.inventory.off_quick_bar" if cell != 0 else "screen.inventory.to_quick_bar"), false)
		qb.pressed.connect(func() -> void:
			if cell != 0:
				clear_quick_cell(cell)
			elif gear.quick_add(it.item_id) == 0:
				set_error(tr_key("screen.inventory.the_quick_bar_is_full_drag_it"))
			else:
				refresh()
				inventory_changed.emit(player_slot))
		btn_row.add_child(qb)
	if gear_host != null and is_instance_valid(gear_host):
		var db := _card_button("DropActionButton", tr_key("screen.inventory.lay_down"), false)
		db.pressed.connect(func() -> void: drop_selected())
		btn_row.add_child(db)
	_link_pack_to_tag.call_deferred()
	for box: Container in [_bag_list, _quick_row]:       # and again once the rows have found their places
		if not box.sort_children.is_connected(_link_later):
			box.sort_children.connect(_link_later)


func _link_later() -> void:
	_link_pack_to_tag.call_deferred()


## Right from the end of a row of the pack or the hands leads to the tag's first button, also when the tag's buttons are
## scrolled out of sight (the engine's focus search passes over what is clipped).
func _link_pack_to_tag() -> void:
	var row := _card_box.get_node_or_null(^"CardActions") if _card_box != null else null
	var first: Button = null
	for b: Node in (row.get_children() if row != null else []):
		if b is Button and not (b as Button).disabled and not b.is_queued_for_deletion():
			first = b as Button
			break
	var prev: Button = null
	for n: Node in (row.get_children() if row != null else []):      # the tag's buttons lead to each other over their line breaks
		var b := n as Button
		if b == null or b.disabled or b.is_queued_for_deletion() or not b.is_inside_tree():
			continue
		if prev != null:
			prev.focus_neighbor_right = prev.get_path_to(b)
			prev.focus_neighbor_bottom = prev.get_path_to(b)
			b.focus_neighbor_left = b.get_path_to(prev)
			b.focus_neighbor_top = b.get_path_to(prev)
		prev = b
	for col: Control in _sides:                                       # and what he wears, down each side of the figure
		var above: Control = null
		for n: Node in col.get_children():
			var k := n as Button
			if k == null or k.is_queued_for_deletion() or not k.is_inside_tree():
				continue
			if above != null:
				above.focus_neighbor_bottom = above.get_path_to(k)
				k.focus_neighbor_top = k.get_path_to(above)
			above = k
	for box: Control in [_bag_list, _quick_row, _spell_row]:
		var kids := box.get_children().filter(func(n: Node) -> bool: return n is Button and not n.is_queued_for_deletion())
		for i in kids.size():
			var k := kids[i] as Button
			var ends := i == kids.size() - 1 or (box == _bag_list and _bag_list.columns > 0 and i % _bag_list.columns == _bag_list.columns - 1) \
				or (box != _bag_list and (kids[i + 1] as Control).position.y > k.position.y + 1.0)
			if not k.is_inside_tree():
				continue
			# Within a line each thing leads to the one beside it, whatever stands nearer above or below it in that moment.
			k.focus_neighbor_right = (k.get_path_to(first) if first != null else NodePath()) if ends else k.get_path_to(kids[i + 1])
			var starts := i == 0 or absf((kids[i - 1] as Control).position.y - k.position.y) > 1.0
			k.focus_neighbor_left = NodePath() if starts else k.get_path_to(kids[i - 1])


func _card_button(p_name: String, text: String, primary: bool) -> Button:
	var b := Button.new()
	b.name = p_name
	b.text = text
	b.theme_type_variation = &"PrimaryButton" if primary else &""
	b.focus_mode = Control.FOCUS_ALL
	Page.compact(b, _card_panel.theme if _card_panel.theme != null else page_theme(), 12, 6)
	return b


## A provenance line in words for the player (the stored record keeps its numbers): "q=161 fine" -> "fine work",
## "q=90" -> "plain work", "harmony=0.82" -> "in fine harmony".
static func provenance_words(details: String) -> String:
	var out := details
	var re_q := RegEx.new()
	re_q.compile("\\bq=(\\d+)(?:\\s+([A-Za-z]+))?")
	var m := re_q.search(out)
	while m != null:
		var band := m.get_string(2).to_lower()
		var word := band
		if word == "":
			var q := m.get_string(1).to_int()
			word = "crude" if q < 64 else ("plain" if q < 112 else ("sound" if q < 160 else ("fine" if q < 208 else "masterly")))
		var rep := ScreenWords.w("screen.inventory.work", {"word": word})
		out = out.substr(0, m.get_start()) + rep + out.substr(m.get_end())
		m = re_q.search(out, m.get_start() + rep.length())
	var re_h := RegEx.new()
	re_h.compile("\\bharmony=([0-9.]+)")
	var mh := re_h.search(out)
	if mh != null:
		var h := mh.get_string(1).to_float()
		var hw := ScreenWords.w("screen.inventory.in_fine_harmony") if h >= 0.7 else (ScreenWords.w("screen.inventory.in_fair_harmony") if h >= 0.4 else ScreenWords.w("screen.inventory.out_of_harmony"))
		out = out.substr(0, mh.get_start()) + hw + out.substr(mh.get_end())
	return out
