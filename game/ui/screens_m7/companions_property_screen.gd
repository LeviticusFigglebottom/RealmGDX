class_name CompanionsPropertyScreen
extends Control
## M7 Companions & Property Deeds Screen
## (docs/UI_STYLE.md §1–§4, docs/UI_SCREENS.md §4.8).
##
## Driven live by:
##   - ProgressionWorld (`CompanionParty` + `PropertyDeeds`) for `player_slot: int`
##   - Optional `CommandBus` (`&"companion_order"`, `&"dismiss_companion"`, `&"set_hearth_home"`,
##     `&"purchase_property"`, `&"claim_inheritance"`) + callbacks
##
## Strictly MULTIPLAYER_READY: bound explicitly to `player_slot: int` with ZERO player singletons.
## Culture-Skin Rule: layout skeleton and tab order never change across skins;
## only UiSkin theme (player origin culture or dark-place override) changes.

signal companion_order_issued(player_slot: int, companion_id: String, order: String, result: Dictionary)
signal companion_dismissed(player_slot: int, companion_id: String, result: Dictionary)
signal property_hearth_changed(player_slot: int, building_id: int, result: Dictionary)
signal property_leased(player_slot: int, building_id: int, lease_info: Dictionary)
signal property_transferred(player_slot: int, building_id: int, to_slot: int, result: Dictionary)
## `at_cure`: the place where what presses is settled, not the holding itself.
signal show_on_map_requested(player_slot: int, holding: Dictionary, at_cure: bool)
signal command_emitted(player_slot: int, cmd: GameCommand)

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const Page := preload("res://ui/screens/hub_page.gd")
const SkinLib := preload("res://ui/ui_skin.gd")

## Household is there from the day he courts somebody (get_tab_order).
const TAB_ORDER: Array[StringName] = [&"overview", &"companions", &"household", &"properties"]

const WEEK_WORDS := {
	"takings": "screen.holdings.week.takings", "goods": "screen.holdings.week.goods", "wages": "screen.holdings.week.wages",
	"rent": "screen.holdings.week.rent", "tax": "screen.holdings.week.tax", "robbed": "screen.holdings.week.robbed", "net": "screen.holdings.week.net",
}

const REL_WORDS := {"spouse": "screen.household.rel.spouse", "suitor": "screen.household.rel.suitor", "child": "screen.household.rel.child"}
const SINCE_WORDS := {"spouse": "screen.household.since.spouse", "suitor": "screen.household.since.suitor", "child": "screen.household.since.child"}

const APPROVAL_BADGES := {
	"loyal": "screen.companions.approval_loyal",
	"warm": "screen.companions.approval_warm",
	"neutral": "screen.companions.approval_neutral",
	"strained": "screen.companions.approval_strained",
	"broken": "screen.companions.approval_broken",
}


var player_slot: int = 0
var actor_id: int = 0
var origin_culture: String = "hearthfolk"
var is_dark_place: bool = false
var is_rot_site: bool = false
var text_scale: float = 1.0
var viewport_h_override: int = 0
var apply_local_actions: bool = true

var active_skin_id: String = "hearthfolk"
var active_rot_ground: bool = false
var active_theme: Theme = null
## Set by the hub window (PlayerScreensHost): the realm material of its page ground, and whether this page wears
## its culture skin instead. Alone (tests, tools) both are unset and the page wears its culture skin as before.
var page_material: String = ""
var page_culture_skin: bool = false
var _page_theme: Theme = null
var active_spec: Dictionary = {}

var _prog: ProgressionWorld = null
var _command_bus: CommandBus = null
var _seq_provider: Callable = Callable()
var _on_order_cb: Callable = Callable()
var _on_dismiss_cb: Callable = Callable()
var _on_lease_cb: Callable = Callable()
var _on_transfer_cb: Callable = Callable()
var _local_seq: int = 0

# Per-instance tenancy & stewardship records keyed by building_id -> Dictionary (never static!)
var _stewardship_by_building: Dictionary = {}

var _active_tab: StringName = &"overview"
var _selected_companion_id: String = ""
var _selected_building_id: int = -1
var _error_message: String = ""
var _status_message: String = ""

var _cached_party: Array[Dictionary] = []
var _cached_departed: Dictionary = {}
var _cached_deeds: Array[Dictionary] = []
var _cached_coin: int = 0
## The session whose lanes tell what he owns (HoldingsBook); null: his deeds alone.
var session: Object = null
var book: HoldingsBook = null
var _rows: Array[Dictionary] = []
var _selected_holding := ""
var family: HouseholdBook = null
var _home := {}                        # HouseholdBook's, {} for nobody
var _selected_person := ""

var _ui_built: bool = false
var _frame: PanelContainer
var _eyebrow_lbl: Label
var _slot_badge_lbl: Label
var _title_lbl: Label
var _tab_buttons: Dictionary = {}
var _error_panel: PanelContainer
var _error_lbl: Label
var _left_sec_lbl: Label
var _left_scroll: ScrollContainer
var _left_list: VBoxContainer
var _right_panel: PanelContainer
var _right_scroll: ScrollContainer
var _right_box: VBoxContainer


static func tr_key(key: String) -> String:
	return ScreenWords.w(key)


func _ready() -> void:
	name = "CompanionsPropertyScreen"
	rotation = 0.0
	_ensure_ui()
	apply_skin(origin_culture, is_dark_place, is_rot_site)
	refresh()


func bind(
	p_player_slot: int,
	p_prog: ProgressionWorld,
	p_origin_culture: String = "hearthfolk",
	p_dark_place: bool = false,
	p_rot_site: bool = false,
	p_command_bus: CommandBus = null,
	p_actor_id: int = 0,
	p_stewardship: Dictionary = {},
	p_callbacks: Dictionary = {},
	p_seq_provider: Callable = Callable()
) -> void:
	player_slot = p_player_slot
	_prog = p_prog
	_command_bus = p_command_bus
	_seq_provider = p_seq_provider
	actor_id = p_actor_id
	if actor_id == 0 and _command_bus != null and _command_bus.slots != null and _command_bus.slots.is_active(player_slot):
		actor_id = _command_bus.slots.person_of(player_slot)
	_on_order_cb = p_callbacks.get("order", Callable()) if (p_callbacks.get("order") is Callable) else Callable()
	_on_dismiss_cb = p_callbacks.get("dismiss", Callable()) if (p_callbacks.get("dismiss") is Callable) else Callable()
	_on_lease_cb = p_callbacks.get("lease", Callable()) if (p_callbacks.get("lease") is Callable) else Callable()
	_on_transfer_cb = p_callbacks.get("transfer", Callable()) if (p_callbacks.get("transfer") is Callable) else Callable()
	_stewardship_by_building = p_stewardship.duplicate(true)
	origin_culture = p_origin_culture.strip_edges() if p_origin_culture.strip_edges() != "" else "hearthfolk"
	is_dark_place = p_dark_place
	is_rot_site = p_rot_site
	_selected_companion_id = ""
	_selected_building_id = -1
	_error_message = ""
	_status_message = ""
	_ensure_ui()
	apply_skin(origin_culture, is_dark_place, is_rot_site)
	refresh()


func set_player_slot(p_slot: int, p_actor_id: int = -1) -> void:
	player_slot = p_slot
	if p_actor_id >= 0:
		actor_id = p_actor_id
	elif _command_bus != null and _command_bus.slots != null and _command_bus.slots.is_active(player_slot):
		actor_id = _command_bus.slots.person_of(player_slot)
	_selected_companion_id = ""
	_selected_building_id = -1
	_error_message = ""
	_status_message = ""
	refresh()


func set_error(msg: String) -> void:
	_error_message = msg.strip_edges()
	_sync_error_banner()


func clear_error() -> void:
	_error_message = ""
	_sync_error_banner()


func get_error() -> String:
	return _error_message


func get_status_message() -> String:
	return _status_message


func get_active_tab() -> StringName:
	return _active_tab


func get_tab_order() -> Array[StringName]:
	var out := TAB_ORDER.duplicate()
	if _home.is_empty():
		out.erase(&"household")
	return out


func get_party_summary() -> Array[Dictionary]:
	return _cached_party.duplicate(true)


func get_deeds_summary() -> Array[Dictionary]:
	return _cached_deeds.duplicate(true)


func get_departed_summary() -> Dictionary:
	return _cached_departed.duplicate(true)


func get_selected_companion_id() -> String:
	return _selected_companion_id


func get_selected_building_id() -> int:
	return _selected_building_id


func get_property_stewardship(building_id: int) -> Dictionary:
	if _stewardship_by_building.has(building_id):
		return (_stewardship_by_building[building_id] as Dictionary).duplicate(true)
	return {"steward": ScreenWords.w("screen.companions.owner_kept"), "tenant": "", "rent_cp": 0, "leased": false}


func apply_skin(
	culture_id: String,
	p_dark_place: bool = false,
	p_rot_site: bool = false,
	p_text_scale: float = -1.0,
	p_viewport_h: int = 0
) -> String:
	_ensure_ui()
	origin_culture = culture_id.strip_edges() if culture_id.strip_edges() != "" else "hearthfolk"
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
	active_skin_id = SkinLib.resolve_skin_id("character", ctx)
	active_rot_ground = active_skin_id == "dark" and SkinLib.is_rot_ground_context("character", ctx)
	var vh: int = _effective_viewport_h()
	active_spec = SkinLib.get_skin_spec(active_skin_id, "", active_rot_ground)
	active_theme = SkinLib.build_theme(active_skin_id, text_scale, vh, "", active_rot_ground)

	# The page is drawn on the hub's page ground (parchment or forge iron): its words and buttons take that
	# material's theme, so a culture skin's pale inks never sit on parchment (lead capture x10_hub_council).
	_page_theme = Page.resolve_theme(page_material, page_culture_skin or active_skin_id == "dark", active_theme, text_scale)
	theme = _page_theme
	_frame.theme = _page_theme
	_frame.rotation = 0.0
	_update_header_text()
	_render_current_view()
	return active_skin_id


func select_tab(tab_id: StringName) -> bool:
	if not (tab_id in get_tab_order()):
		set_error(ScreenWords.w("screen.companions.unknown_retinue_section", {"tab_id": String(tab_id)}))
		return false
	_active_tab = tab_id
	clear_error()
	_render_current_view()
	return true


func select_companion(companion_id: String) -> bool:
	for c: Dictionary in _cached_party:
		if String(c["companion_id"]) == companion_id:
			_selected_companion_id = companion_id
			clear_error()
			_render_current_view()
			return true
	set_error(ScreenWords.w("screen.companions.companion_is_not_in_slot_s", {"companion_id": companion_id, "player_slot": player_slot}))
	return false


func select_property(building_id: int) -> bool:
	for d: Dictionary in _cached_deeds:
		if int(d["building_id"]) == building_id:
			_selected_building_id = building_id
			clear_error()
			_render_current_view()
			return true
	set_error(ScreenWords.w("screen.companions.building_is_not_owned_by_slot", {"building_id": building_id, "player_slot": player_slot}))
	return false


func get_household() -> Dictionary:
	return _home.duplicate(true)


func select_person(key: String) -> void:
	_selected_person = key
	clear_error()
	_render_current_view()


func get_holdings() -> Array[Dictionary]:
	return _rows.duplicate(true)


func select_holding(id: String) -> void:
	_selected_holding = id
	clear_error()
	_render_current_view()


## Issues a companion order (`hold|follow|charge|wait_here|go_home`) via CommandBus + callback.
func issue_companion_order(order: String, companion_id: String = "") -> Dictionary:
	if _prog == null or not _prog.has_slot(player_slot):
		var err := ScreenWords.w("screen.companions.slot_is_not_bound_to", {"player_slot": player_slot})
		set_error(err)
		return {"ok": false, "error": err}
	if not CompanionParty.VALID_ORDERS.has(order):
		var err_o := ScreenWords.w("screen.companions.invalid_companion_order", {"order": order})
		set_error(err_o)
		return {"ok": false, "error": err_o}
	var cid: String = companion_id if companion_id != "" else _selected_companion_id
	if _cached_party.is_empty():
		var err_e := ScreenWords.w("screen.companions.no_active_companions_to_receive", {"order": order})
		set_error(err_e)
		return {"ok": false, "error": err_e}

	var args := {"order": order, "companion_id": cid}
	var cmd: GameCommand = _make_command(&"companion_order", args)
	var bus_err: String = _submit_bus_command(cmd)
	if bus_err != "":
		set_error(bus_err)
		return {"ok": false, "error": bus_err, "command": cmd}

	var res: Dictionary = {"ok": true, "order": order, "companion_id": cid}
	if apply_local_actions:
		res = _prog.companion_party.issue_order(player_slot, order, cid)
	if _on_order_cb.is_valid():
		var cb_r: Variant = _on_order_cb.call(player_slot, cid, order, res)
		if cb_r is Dictionary and not (cb_r as Dictionary).is_empty():
			res = cb_r as Dictionary

	if not bool(res.get("ok", false)):
		set_error(ScreenWords.w("screen.companions.order_refused", {"error": String(res.get("error", "failed"))}))
		return res

	clear_error()
	_status_message = ScreenWords.w("screen.companions.order_given", {"order": order.replace("_", " ")})
	command_emitted.emit(player_slot, cmd)
	companion_order_issued.emit(player_slot, cid, order, res)
	refresh()
	return res


## Dismisses a companion from `player_slot`'s active party via CommandBus + callback.
func dismiss_selected_companion(companion_id: String = "", reason: String = "dismissed_by_player") -> Dictionary:
	if _prog == null or not _prog.has_slot(player_slot):
		var err := ScreenWords.w("screen.companions.slot_is_not_bound", {"player_slot": player_slot})
		set_error(err)
		return {"ok": false, "error": err}
	var cid: String = companion_id if companion_id != "" else _selected_companion_id
	if cid == "":
		var err2 := ScreenWords.w("screen.companions.select_a_companion_to_dismiss")
		set_error(err2)
		return {"ok": false, "error": err2}

	var args := {"companion_id": cid, "reason": reason}
	var cmd: GameCommand = _make_command(&"dismiss_companion", args)
	var bus_err: String = _submit_bus_command(cmd)
	if bus_err != "":
		set_error(bus_err)
		return {"ok": false, "error": bus_err, "command": cmd}

	var res: Dictionary = {"ok": true, "companion_id": cid}
	if apply_local_actions:
		res = _prog.companion_party.dismiss_companion(player_slot, cid, reason)
	if _on_dismiss_cb.is_valid():
		var cb_r: Variant = _on_dismiss_cb.call(player_slot, cid, res)
		if cb_r is Dictionary and not (cb_r as Dictionary).is_empty():
			res = cb_r as Dictionary

	if not bool(res.get("ok", false)):
		set_error(ScreenWords.w("screen.companions.dismissal_refused", {"error": String(res.get("error", "not_in_party"))}))
		return res

	clear_error()
	_status_message = ScreenWords.w("screen.companions.companion_dismissed_from_slot_s", {"player_slot": player_slot})
	if _selected_companion_id == cid:
		_selected_companion_id = ""
	command_emitted.emit(player_slot, cmd)
	companion_dismissed.emit(player_slot, cid, res)
	refresh()
	return res


## Binds a property as `player_slot`'s hearth home via `&"set_hearth_home"`.
func set_selected_hearth(building_id: int = -1) -> Dictionary:
	if _prog == null or not _prog.has_slot(player_slot):
		var err := ScreenWords.w("screen.companions.slot_is_not_bound", {"player_slot": player_slot})
		set_error(err)
		return {"ok": false, "error": err}
	var bid: int = building_id if building_id > 0 else _selected_building_id
	if bid <= 0:
		var err2 := ScreenWords.w("screen.companions.select_an_owned_property_to")
		set_error(err2)
		return {"ok": false, "error": err2}

	var cmd: GameCommand = _make_command(&"set_hearth_home", {"building_id": bid})
	var bus_err: String = _submit_bus_command(cmd)
	if bus_err != "":
		set_error(bus_err)
		return {"ok": false, "error": bus_err, "command": cmd}

	var res: Dictionary = _prog.property_deeds.set_hearth_home(player_slot, bid)
	if not bool(res.get("ok", false)):
		set_error(ScreenWords.w("screen.companions.cannot_bind_hearth", {"error": String(res.get("error", "refused"))}))
		return res

	clear_error()
	_status_message = ScreenWords.w("screen.companions.hearth_home_bound_to_building", {"bid": bid})
	command_emitted.emit(player_slot, cmd)
	property_hearth_changed.emit(player_slot, bid, res)
	refresh()
	return res


## Leases or ends lease on an owned property, updating stewardship status & invoking lease callback.
func toggle_property_lease(building_id: int = -1, tenant_name: String = "Tenant Artisan", rent_cp: int = 12) -> Dictionary:
	if _prog == null or not _prog.has_slot(player_slot):
		var err := ScreenWords.w("screen.companions.slot_is_not_bound", {"player_slot": player_slot})
		set_error(err)
		return {"ok": false, "error": err}
	var bid: int = building_id if building_id > 0 else _selected_building_id
	var deed: Dictionary = _find_owned_deed(bid)
	if deed.is_empty():
		var err2 := ScreenWords.w("screen.companions.building_is_not_owned_by_slot_2", {"bid": bid, "player_slot": player_slot})
		set_error(err2)
		return {"ok": false, "error": err2}
	if String(deed.get("condition", "")) == "ruined":
		var err3 := ScreenWords.w("screen.companions.cannot_lease_a_ruined_dwelling")
		set_error(err3)
		return {"ok": false, "error": err3}
	if String(deed.get("tax_status", "")) == "delinquent":
		var err4 := ScreenWords.w("screen.companions.clear_delinquent_tax_arrears", {"tax_arrears_cp": int(deed.get("tax_arrears_cp", 0)), "money": Page.money()})
		set_error(err4)
		return {"ok": false, "error": err4}

	var cur: Dictionary = get_property_stewardship(bid)
	var now_leased: bool = not bool(cur.get("leased", false))
	var next_info := {
		"building_id": bid,
		"leased": now_leased,
		"tenant": tenant_name if now_leased else "",
		"rent_cp": maxi(1, rent_cp) if now_leased else 0,
		"steward": ScreenWords.w("screen.companions.factor_leased") if now_leased else ScreenWords.w("screen.companions.owner_kept"),
	}
	if _on_lease_cb.is_valid():
		var cb_r: Variant = _on_lease_cb.call(player_slot, bid, next_info)
		if cb_r is Dictionary and not bool((cb_r as Dictionary).get("ok", true)):
			var cerr := String((cb_r as Dictionary).get("error", "lease_refused"))
			set_error(cerr)
			return {"ok": false, "error": cerr}

	_stewardship_by_building[bid] = next_info
	clear_error()
	_status_message = ScreenWords.w("screen.companions.leased_to_mo", {"label": String(deed["label"]), "tenant_name": tenant_name, "rent_cp": int(next_info["rent_cp"]), "money": Page.money()}) if now_leased else ScreenWords.w("screen.companions.lease_ended_on", {"label": String(deed["label"])})
	property_leased.emit(player_slot, bid, next_info)
	refresh()
	return {"ok": true, "lease": next_info}


## Requests a deed transfer to `target_slot` (or relinquishes to bailiff if `target_slot < 0`) via callback.
func transfer_property_deed(building_id: int = -1, target_slot: int = -1) -> Dictionary:
	if _prog == null or not _prog.has_slot(player_slot):
		var err := ScreenWords.w("screen.companions.slot_is_not_bound", {"player_slot": player_slot})
		set_error(err)
		return {"ok": false, "error": err}
	var bid: int = building_id if building_id > 0 else _selected_building_id
	var deed: Dictionary = _find_owned_deed(bid)
	if deed.is_empty():
		var err2 := ScreenWords.w("screen.companions.building_is_not_owned_by_slot_2", {"bid": bid, "player_slot": player_slot})
		set_error(err2)
		return {"ok": false, "error": err2}
	if target_slot == player_slot:
		var err3 := ScreenWords.w("screen.companions.cannot_transfer_a_deed_to_the", {"player_slot": player_slot})
		set_error(err3)
		return {"ok": false, "error": err3}
	if target_slot >= 0 and not _prog.has_slot(target_slot):
		var err4 := ScreenWords.w("screen.companions.target_slot_is_not_active", {"target_slot": target_slot})
		set_error(err4)
		return {"ok": false, "error": err4}

	var res: Dictionary = {"ok": true, "building_id": bid, "from_slot": player_slot, "to_slot": target_slot}
	if _on_transfer_cb.is_valid():
		var cb_r: Variant = _on_transfer_cb.call(player_slot, bid, target_slot)
		if cb_r is Dictionary:
			res = cb_r as Dictionary
			if not bool(res.get("ok", false)):
				set_error(String(res.get("error", "transfer_refused")))
				return res

	if apply_local_actions and _prog.property_deeds.properties.has(bid):
		var prop: Dictionary = _prog.property_deeds.properties[bid]
		var src_slot_d: Dictionary = _prog.property_deeds._slots[player_slot]
		(src_slot_d["deed_ids"] as Array).erase(bid)
		if int(src_slot_d["hearth_building_id"]) == bid:
			src_slot_d["hearth_building_id"] = -1
		prop["hearth_home"] = false
		if target_slot >= 0 and _prog.property_deeds.has_slot(target_slot):
			prop["owner_slot"] = target_slot
			prop["acquisition"] = "transferred"
			var dst_slot_d: Dictionary = _prog.property_deeds._slots[target_slot]
			(dst_slot_d["deed_ids"] as Array).append(bid)
			(dst_slot_d["deed_ids"] as Array).sort()
		else:
			prop["owner_slot"] = -1
			prop["acquisition"] = ""
			prop["available_for_sale"] = true
			prop["tax_status"] = "exempt"
		_stewardship_by_building.erase(bid)

	clear_error()
	_status_message = ScreenWords.w("screen.companions.deed_transferred", {"bid": bid, "target_slot": (ScreenWords.w("screen.companions.to_slot", {"target_slot": target_slot})) if target_slot >= 0 else ScreenWords.w("screen.companions.to_town_bailiff")})
	if _selected_building_id == bid:
		_selected_building_id = -1
	property_transferred.emit(player_slot, bid, target_slot, res)
	refresh()
	return res


func refresh() -> void:
	_ensure_ui()
	_cached_party.clear()
	_cached_departed.clear()
	_cached_deeds.clear()
	_rows.clear()
	_cached_coin = 0

	if player_slot < 0:
		set_error(ScreenWords.w("screen.companions.invalid_player_slot", {"player_slot": player_slot}))
		_update_header_text()
		_render_current_view()
		return

	if _prog != null and _prog.has_slot(player_slot):
		_cached_party = _prog.companion_party.get_party(player_slot)
		_cached_departed = _prog.companion_party.get_departed(player_slot)
		_cached_deeds = _prog.property_deeds.get_slot_deeds(player_slot)
		_cached_coin = maxi(0, _prog.property_deeds.get_coin(player_slot))

		var comp_ok := false
		for c: Dictionary in _cached_party:
			if String(c["companion_id"]) == _selected_companion_id:
				comp_ok = true
				break
		if not comp_ok:
			_selected_companion_id = String(_cached_party[0]["companion_id"]) if not _cached_party.is_empty() else ""

		var deed_ok := false
		for d: Dictionary in _cached_deeds:
			if int(d["building_id"]) == _selected_building_id:
				deed_ok = true
				break
		if not deed_ok:
			_selected_building_id = int(_cached_deeds[0]["building_id"]) if not _cached_deeds.is_empty() else -1

	if book == null:
		book = HoldingsBook.new()
	_rows = book.rows(session, player_slot, _cached_deeds)
	if not _rows.any(func(r: Dictionary) -> bool: return r["id"] == _selected_holding):
		_selected_holding = String(_rows[0]["id"]) if not _rows.is_empty() else ""

	if family == null:
		family = HouseholdBook.new()
	_home = family.read(session, player_slot)
	var people: Array = _home.get("people", [])
	if not people.any(func(p: Dictionary) -> bool: return String(p.get("key", "")) == _selected_person):
		_selected_person = String((people[0] as Dictionary).get("key", "")) if not people.is_empty() else ""
	if _home.is_empty() and _active_tab == &"household":
		_active_tab = &"overview"

	_update_header_text()
	_render_current_view()


# ------------------------------------------------------------------------------
# Internal helpers & UI rendering
# ------------------------------------------------------------------------------

func _find_owned_deed(building_id: int) -> Dictionary:
	for d: Dictionary in _cached_deeds:
		if int(d["building_id"]) == building_id:
			return d
	return {}


func _find_selected_companion() -> Dictionary:
	for c: Dictionary in _cached_party:
		if String(c["companion_id"]) == _selected_companion_id:
			return c
	return _cached_party[0] if not _cached_party.is_empty() else {}


func _next_bus_seq() -> int:
	if _seq_provider.is_valid():
		return int(_seq_provider.call(player_slot))
	if _command_bus != null and _command_bus.slots != null and _command_bus.slots.is_active(player_slot):
		var row: Dictionary = _command_bus.slots.row(player_slot)
		return int(row.get("last_client_seq", 0)) + 1
	_local_seq += 1
	return _local_seq


func _make_command(op: StringName, args: Dictionary) -> GameCommand:
	var aid: int = actor_id
	if aid == 0 and _command_bus != null and _command_bus.slots != null:
		aid = _command_bus.slots.person_of(player_slot)
	return GameCommand.make(aid, op, args, player_slot, _next_bus_seq())


func _submit_bus_command(cmd: GameCommand) -> String:
	var arg_err: String = CommandOps.check_args(cmd.op, cmd.args)
	if arg_err != "":
		return arg_err
	if _command_bus == null:
		return ""
	return _command_bus.submit(cmd)


func _effective_viewport_h() -> int:
	if viewport_h_override > 0:
		return viewport_h_override
	var vp := get_viewport()
	if vp != null:
		var sz := vp.get_visible_rect().size
		if sz.y > 0.0:
			return int(round(sz.y))
	return 900


func _clear_container(box: Node) -> void:
	for ch in box.get_children():
		box.remove_child(ch)
		ch.queue_free()


func _apply_compact_btn(btn: Button, px_h: int = 7, px_v: int = 3) -> void:
	if _ui_theme() == null:
		return
	# Cut-art plaques keep room for their corners: a 2 du margin squashes the rim.
	px_h = maxi(px_h, 12)
	px_v = maxi(px_v, 6)
	var vtype: String = btn.theme_type_variation if btn.theme_type_variation != "" else "Button"
	for st: String in ["normal", "hover", "focus", "pressed", "disabled"]:
		var sb: StyleBox = _ui_theme().get_stylebox(st, vtype)
		if sb != null:
			var dup: StyleBox = sb.duplicate()
			dup.content_margin_left = px_h
			dup.content_margin_right = px_h
			dup.content_margin_top = px_v
			dup.content_margin_bottom = px_v
			btn.add_theme_stylebox_override(st, dup)


func _apply_compact_recess(panel: PanelContainer, pad: int = 8) -> void:
	if _ui_theme() == null:
		return
	var sb: StyleBox = _ui_theme().get_stylebox("panel", "InnerRecessPanel")
	if sb != null:
		var dup: StyleBox = sb.duplicate()
		dup.content_margin_left = pad
		dup.content_margin_right = pad
		dup.content_margin_top = pad
		dup.content_margin_bottom = pad
		panel.add_theme_stylebox_override("panel", dup)


func _ensure_ui() -> void:
	if _ui_built:
		return
	_ui_built = true
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL

	_frame = PanelContainer.new()
	_frame.name = "CompanionsPropertyFrame"
	_frame.set_anchors_preset(Control.PRESET_FULL_RECT)  # overhaul-ok: fills the hub window's content slot, not the screen
	_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_frame.rotation = 0.0
	add_child(_frame)

	var root_v := VBoxContainer.new()
	root_v.name = "CompanionsPropertyColumn"
	root_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_theme_constant_override("separation", 5)
	_frame.add_child(root_v)

	var hdr_top := HBoxContainer.new()
	hdr_top.add_theme_constant_override("separation", 8)
	root_v.add_child(hdr_top)

	_eyebrow_lbl = Label.new()
	_eyebrow_lbl.name = "CPEyebrow"
	_eyebrow_lbl.theme_type_variation = "SectionLabel"
	_eyebrow_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_eyebrow_lbl.clip_text = true
	hdr_top.add_child(_eyebrow_lbl)

	_slot_badge_lbl = Label.new()
	_slot_badge_lbl.name = "CPSlotBadge"
	_slot_badge_lbl.theme_type_variation = "SectionLabel"
	_slot_badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hdr_top.add_child(_slot_badge_lbl)

	_title_lbl = Label.new()
	_title_lbl.name = "CPTitle"
	_title_lbl.theme_type_variation = "TitleLabel"
	_title_lbl.text = tr_key("screen.companions.title")
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.clip_text = true
	root_v.add_child(_title_lbl)

	var tab_row := Page.WordRow.new()
	tab_row.name = "CPTabRow"
	tab_row.separation = 5
	tab_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_v.add_child(tab_row)

	for tid: StringName in TAB_ORDER:
		var tb := Button.new()
		tb.name = "Tab_%s" % String(tid)
		tb.text = tr_key("screen.companions.tab_" + String(tid))
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.pressed.connect(select_tab.bind(tid))
		tab_row.add_child(tb)
		_tab_buttons[tid] = tb

	_error_panel = PanelContainer.new()
	_error_panel.name = "ErrorBanner"
	_error_panel.theme_type_variation = "InnerRecessPanel"
	_error_panel.visible = false
	root_v.add_child(_error_panel)

	_error_lbl = Label.new()
	_error_lbl.name = "ErrorText"
	_error_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_error_panel.add_child(_error_lbl)

	var top_sep := HSeparator.new()
	top_sep.add_theme_constant_override("separation", 5)
	root_v.add_child(top_sep)

	var spread := HBoxContainer.new()
	spread.name = "CPSpread"
	spread.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spread.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spread.add_theme_constant_override("separation", 10)
	root_v.add_child(spread)

	var left_col := VBoxContainer.new()
	left_col.name = "LeftColumn"
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_col.size_flags_stretch_ratio = 1.05
	left_col.add_theme_constant_override("separation", 4)
	spread.add_child(left_col)

	_left_sec_lbl = Label.new()
	_left_sec_lbl.name = "LeftSectionHeader"
	_left_sec_lbl.theme_type_variation = "SectionLabel"
	left_col.add_child(_left_sec_lbl)

	_left_scroll = ScrollContainer.new()
	_left_scroll.name = "LeftScroll"
	_left_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_left_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_left_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left_col.add_child(_left_scroll)

	_left_list = VBoxContainer.new()
	_left_list.name = "LeftList"
	_left_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_left_list.add_theme_constant_override("separation", 3)
	_left_scroll.add_child(_left_list)

	_right_panel = PanelContainer.new()
	_right_panel.name = "RightDetailPanel"
	_right_panel.theme_type_variation = "InnerRecessPanel"
	_right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_right_panel.size_flags_stretch_ratio = 1.08
	spread.add_child(_right_panel)

	_right_scroll = ScrollContainer.new()
	_right_scroll.name = "RightScroll"
	_right_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_right_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_right_panel.add_child(_right_scroll)

	_right_box = VBoxContainer.new()
	_right_box.name = "RightBox"
	_right_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Page.set_empty_art(_right_box, "menu_gilt/laurel", tr_key("screen.companions.sworn_companions_are_found_at"), true, 52.0)
	_right_box.add_theme_constant_override("separation", 3)
	_right_scroll.add_child(_right_box)


func _update_header_text() -> void:
	if not _ui_built:
		return
	var people: String = String(active_spec.get("display_name", active_skin_id))
	var cap: int = _prog.companion_party.companion_cap if _prog != null else CompanionParty.MAX_PARTY_SIZE
	_eyebrow_lbl.text = ScreenWords.w("screen.companions.eyebrow", {"people": people})
	_slot_badge_lbl.text = ScreenWords.w("screen.companions.badge", {
		"party": _cached_party.size(), "cap": cap, "deeds": _rows.size(), "amount": _cached_coin,
	})


func _sync_error_banner() -> void:
	if not _ui_built:
		return
	_error_panel.visible = _error_message != ""
	_error_lbl.text = "! " + _error_message if _error_message != "" else ""


func _make_small_label(txt: String, variation: String = "", font_delta: int = -1, wrap: bool = true) -> Label:
	var lbl := Label.new()
	lbl.text = txt
	if variation != "":
		lbl.theme_type_variation = variation
	if _ui_theme() != null and variation == "":
		var sz := maxi(12, _ui_theme().default_font_size + font_delta)
		lbl.add_theme_font_size_override("font_size", sz)
	if wrap:
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		Page.WholeWords.keep(lbl)
	return lbl


func _make_bar(val: float, max_val: float) -> ProgressBar:
	var pb := ProgressBar.new()
	pb.min_value = 0.0
	pb.max_value = maxf(1.0, max_val)
	pb.value = clampf(val, 0.0, pb.max_value)
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(0, 7)
	pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return pb


func _render_current_view() -> void:
	if not _ui_built:
		return
	_sync_error_banner()
	_apply_compact_recess(_right_panel, 9)
	_apply_compact_recess(_error_panel, 6)

	for tid: StringName in TAB_ORDER:
		var tb: Button = _tab_buttons[tid]
		tb.theme_type_variation = "PrimaryButton" if tid == _active_tab else ""
		if tid == &"household":
			tb.visible = not _home.is_empty()
			tb.text = ("\u25b2 " if (_home.get("people", []) as Array).any(HouseholdBook.presses) else "") + tr_key("screen.companions.tab_household")
		if tid == &"properties":
			tb.text = ("▲ " if HoldingsBook.pressing(_rows) > 0 else "") + tr_key("screen.companions.tab_properties")
		_apply_compact_btn(tb, 6, 2)

	_clear_container(_left_list)
	_clear_container(_right_box)

	if _prog == null or not _prog.has_slot(player_slot):
		_left_sec_lbl.text = tr_key("screen.companions.sec_companions")
		_left_list.add_child(Page.empty_state(_make_small_label(tr_key("screen.companions.you_keep_no_retinue_and_hold_no"), "SubtitleLabel")))
		_right_box.add_child(Page.empty_state(_make_small_label(tr_key("empty.companions_properties"), "SubtitleLabel")))
		return

	match _active_tab:
		&"overview":
			_render_overview_tab()
		&"companions":
			_render_companions_tab()
		&"household":
			_render_household_tab()
		&"properties":
			_render_properties_tab()


func _render_companion_rows(include_orders: bool) -> void:
	var cap: int = _prog.companion_party.companion_cap
	_left_sec_lbl.text = "%s (%d/%d)" % [tr_key("screen.companions.sec_companions"), _cached_party.size(), cap]
	var body_font: Font = _ui_theme().get_font("font", "Label") if _ui_theme() != null else null
	var body_sz: int = maxi(12, _ui_theme().default_font_size - 2) if _ui_theme() != null else 13

	if _cached_party.is_empty():
		_left_list.add_child(Page.empty_state(_make_small_label(tr_key("empty.companions_party"), "SubtitleLabel")))
		return

	for c: Dictionary in _cached_party:
		var cid := String(c["companion_id"])
		var is_sel := (cid == _selected_companion_id)
		var app: int = int(c.get("approval", 0))
		var tier := String(c.get("tier", "neutral"))
		var badge := ScreenWords.w(APPROVAL_BADGES.get(tier, ScreenWords.w("screen.companions.approval_neutral")))
		var role := String(c.get("archetype", "companion")).replace("_", " ").capitalize()
		var order_s := String(c.get("current_order", "follow")).replace("_", " ").capitalize()

		var block := VBoxContainer.new()
		block.name = "CompRow_%s" % cid
		block.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		block.add_theme_constant_override("separation", 2)
		_left_list.add_child(block)

		var btn := Button.new()
		btn.name = "CompBtn_%s" % cid
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.theme_type_variation = "PrimaryButton" if is_sel else ""
		btn.text = "%s · %s  · %s" % [String(c["name"]), badge, order_s]
		if body_font != null:
			btn.add_theme_font_override("font", body_font)
		btn.add_theme_font_size_override("font_size", body_sz)
		_apply_compact_btn(btn, 7, 3)
		btn.pressed.connect(select_companion.bind(cid))
		block.add_child(btn)

		block.add_child(_make_bar(float(app + 100), 200.0))

		var lp: Dictionary = c.get("loyalty_perk", {})
		var perk_s := ScreenWords.w("screen.companions.active", {"name": String(lp.get("name", ""))}) if bool(c.get("loyalty_perk_active", false)) else "%s · %s" % [role, String(c.get("weapon_family", "")).capitalize()]
		block.add_child(_make_small_label(ScreenWords.w("screen.companions.morale", {"app": "%+d" % [app], "perk_s": perk_s}), "SubtitleLabel", -2))

	if include_orders and _selected_companion_id != "":
		var orow := HBoxContainer.new()
		orow.name = "QuickOrderRow"
		orow.add_theme_constant_override("separation", 4)
		_left_list.add_child(orow)
		for ord_s: String in ["hold", "follow", "charge"]:
			var ob := Button.new()
			ob.name = "Ord_%s" % ord_s
			ob.text = ord_s.capitalize()
			ob.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_apply_compact_btn(ob, 4, 2)
			ob.pressed.connect(issue_companion_order.bind(ord_s, _selected_companion_id))
			orow.add_child(ob)
		var db := Button.new()
		db.name = "DismissCompBtn"
		db.text = tr_key("screen.companions.btn_dismiss")
		db.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_apply_compact_btn(db, 4, 2)
		db.pressed.connect(dismiss_selected_companion.bind(_selected_companion_id))
		orow.add_child(db)


func _render_overview_tab() -> void:
	_render_companion_rows(true)

	# On the right what he owns, the most pressing first; its book is on the tab Property.
	var p_hdr := Label.new()
	p_hdr.theme_type_variation = "SectionLabel"
	p_hdr.text = "%s (%d)" % [tr_key("screen.companions.sec_properties"), _rows.size()]
	_right_box.add_child(p_hdr)
	if _rows.is_empty():
		_right_box.add_child(Page.empty_state(_make_small_label(tr_key("empty.companions_properties"), "SubtitleLabel")))
		return
	_holding_buttons(_right_box, func(id: String) -> void:
		_selected_holding = id
		select_tab(&"properties"))


func _render_companions_tab() -> void:
	_render_companion_rows(false)
	var sel := _find_selected_companion()
	if sel.is_empty():
		_right_box.add_child(Page.empty_state(_make_small_label(tr_key("empty.companions_party"), "SubtitleLabel")))
		return

	var hdr := Label.new()
	hdr.theme_type_variation = "SectionLabel"
	hdr.text = "%s · %s" % [String(sel["name"]), ScreenWords.w(APPROVAL_BADGES.get(String(sel["tier"]), ""))]
	_right_box.add_child(hdr)

	var role := String(sel.get("archetype", "")).replace("_", " ").capitalize()
	_right_box.add_child(_make_small_label(ScreenWords.w("screen.companions.role_weapon_order", {"role": role, "weapon_family": String(sel.get("weapon_family", "")).capitalize(), "current_order": String(sel.get("current_order", "follow")).capitalize()}), "", -1))
	_right_box.add_child(_make_small_label(ScreenWords.w("screen.companions.quirk", {"quirk": String(sel.get("quirk", ""))}), "SubtitleLabel", -2))
	_right_box.add_child(_make_small_label("\"%s\"" % String(sel.get("last_bark", "")), "SubtitleLabel", -1))

	var lp: Dictionary = sel.get("loyalty_perk", {})
	var lstat := ScreenWords.w("screen.companions.active_2") if bool(sel.get("loyalty_perk_active", false)) else ScreenWords.w("screen.companions.comes_with_a_bond_of_70")
	_right_box.add_child(_make_small_label(ScreenWords.w("screen.companions.bond", {"name": String(lp.get("name", "")), "lstat": lstat, "desc": String(lp.get("desc", ""))}), "", -2))

	var orow := HBoxContainer.new()
	orow.add_theme_constant_override("separation", 4)
	_right_box.add_child(orow)
	for ord_s: String in CompanionParty.VALID_ORDERS:
		var ob := Button.new()
		ob.text = ord_s.replace("_", " ").capitalize()
		ob.theme_type_variation = "PrimaryButton" if ord_s == String(sel.get("current_order", "")) else ""
		_apply_compact_btn(ob, 5, 2)
		ob.pressed.connect(issue_companion_order.bind(ord_s, String(sel["companion_id"])))
		orow.add_child(ob)

	var dbtn := Button.new()
	dbtn.text = tr_key("screen.companions.btn_dismiss")
	_apply_compact_btn(dbtn, 8, 3)
	dbtn.pressed.connect(dismiss_selected_companion.bind(String(sel["companion_id"])))
	_right_box.add_child(dbtn)


func _render_household_tab() -> void:
	var people: Array = _home.get("people", [])
	_left_sec_lbl.text = tr_key("screen.household.sec")
	for p: Dictionary in people:
		var btn := Button.new()
		btn.name = "Person_" + String(p["key"]).validate_node_name()
		Page.list_row(btn, _ui_theme(), text_scale, p["key"] == _selected_person)
		btn.text = "%s%s \u00b7 %s" % ["\u25b2 " if HouseholdBook.presses(p) else "", p["name"],
			tr_key("screen.household.was" if int(p.get("ended_tick", 0)) > 0 and p["rel"] != "child" else String(REL_WORDS[p["rel"]]))]
		btn.pressed.connect(select_person.bind(String(p["key"])))
		_left_list.add_child(btn)
		if p["key"] == _selected_person:
			_write_person(p)
	if int(_home["away_days"]) > 0:
		_left_list.add_child(_make_small_label(ScreenWords.wp("screen.household.away", int(_home["away_days"])), "SubtitleLabel"))


## What he knows of one of them: since when, where they mostly are at this hour, an illness and what he has done for them today, a wedding
## or a burial that waits for him with its day and hour. Who is gone stays, with the day.
func _write_person(p: Dictionary) -> void:
	var hdr := Label.new()
	hdr.theme_type_variation = "SectionLabel"
	hdr.text = String(p["name"])
	_right_box.add_child(hdr)
	var ended := int(p.get("ended_tick", 0)) > 0
	var wedding: Dictionary = _home["wedding"] if p["rel"] == "suitor" and not ended else {}
	var burial: Dictionary = p.get("burial", {})
	var ill: Dictionary = p.get("ill", {})
	var habit: Dictionary = p.get("habit", {})
	var lines := PackedStringArray()
	if not ill.is_empty():
		lines.append("\u25b2 " + String(ill.get("text", "")))
		lines.append(ScreenWords.w("screen.household.ill_since", {"day": _day(ill, "since_tick")}))
		lines.append(tr_key("screen.household.sat" if bool(ill.get("sat_today", false)) else "screen.household.not_sat"))
		if bool(ill.get("healer", false)):
			lines.append(tr_key("screen.household.healer"))
	for k: Array in [["screen.household.burial", burial], ["screen.household.wedding", wedding]]:
		if not (k[1] as Dictionary).is_empty():
			lines.append(ScreenWords.w(k[0], {"day": _day(k[1], "tick"), "hour": _hour(int(k[1].get("tick", 0))), "place": String(k[1].get("place", ""))}))
	if ended:
		lines.append(ScreenWords.w("screen.household.ended", {"how": String(p.get("ended", "")), "day": _day(p, "ended_tick")}))
	elif String(habit.get("text", "")) != "":
		lines.append(ScreenWords.w("screen.household.habit", {"where": String(habit["text"])}))
	if String(p.get("age", "")) != "" and not ended:
		lines.append(String(p["age"]))
	if int(p.get("since_tick", 0)) > 0:
		lines.append(ScreenWords.w(String(SINCE_WORDS[p["rel"]]), {"day": _day(p, "since_tick")}))
	for l: String in lines:
		_right_box.add_child(_make_small_label(l))
	var to: Dictionary = burial if not burial.is_empty() else (wedding if not wedding.is_empty() else ({} if ended else habit))
	if to.get("pos") is Vector3:
		var row := Page.WordRow.new()
		row.name = "PersonActions"
		_right_box.add_child(row)
		_action(row, "ShowPersonBtn", tr_key("screen.holdings.show_on_map"), func() -> void:
			show_on_map_requested.emit(player_slot, {"id": "", "pos": to["pos"], "label": String(to.get("place", p["name"]))}, false))


static func _day(d: Dictionary, key: String) -> String:
	return ChronicleFormat.format_due_day(int(d.get(key, 0)))


static func _hour(tick: int) -> String:
	return "%d:%02d" % [tick % ChronicleFormat.TICKS_PER_DAY / 60, tick % 60]


func _render_properties_tab() -> void:
	_left_sec_lbl.text = "%s (%d)" % [tr_key("screen.companions.sec_properties"), _rows.size()]
	if _rows.is_empty():
		_left_list.add_child(Page.empty_state(_make_small_label(tr_key("empty.companions_properties"), "SubtitleLabel")))
		_right_box.add_child(Page.empty_state(_make_small_label(tr_key("empty.companions_properties"), "SubtitleLabel")))
		return
	_holding_buttons(_left_list, select_holding)
	for r: Dictionary in _rows:
		if r["id"] == _selected_holding:
			_write_holding(r)


## One button a holding, and under it what presses there, in the lane's own sentence.
func _holding_buttons(box: VBoxContainer, chosen: Callable) -> void:
	for r: Dictionary in _rows:
		var btn := Button.new()
		btn.name = "Holding_" + String(r["id"]).validate_node_name()
		Page.list_row(btn, _ui_theme(), text_scale, r["id"] == _selected_holding)
		btn.text = "%s%s%s" % ["▲ " if _presses(r) else "", _name_and_town(r), tr_key("screen.companions.hearth") if r["hearth"] else ""]
		btn.pressed.connect(chosen.bind(String(r["id"])))
		box.add_child(btn)
		if String(r["urgent"]) != "":
			box.add_child(_make_small_label(String(r["urgent"]), "SubtitleLabel", -2))


static func _presses(r: Dictionary) -> bool:
	return String(r["urgent"]) != "" or int(r["lost_in_days"]) >= 0


static func _name_and_town(r: Dictionary) -> String:
	var called := ScreenWords.noun(String(r["name"]))
	return called if String(r["town"]) == "" or called.contains(String(r["town"])) else "%s · %s" % [called, r["town"]]


## The book of one holding: what presses and what stops it, the last settled week with its day, who works there, who lives there.
func _write_holding(r: Dictionary) -> void:
	var hdr := Label.new()
	hdr.theme_type_variation = "SectionLabel"
	hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hdr.text = _name_and_town(r)
	_right_box.add_child(hdr)
	if String(r["urgent"]) != "":
		var u := _make_small_label("▲ " + String(r["urgent"]))
		u.name = "HoldingUrgent"
		_right_box.add_child(u)
	if String(r["where_text"]) != "":
		_right_box.add_child(_make_small_label(String(r["where_text"])))
	if String(r["goods_text"]) != "":
		_right_box.add_child(_make_small_label(ScreenWords.w("screen.holdings.on_cart", {"goods": String(r["goods_text"])})))
	if int(r["owed"]) > 0:
		_sum_line(tr_key("screen.holdings.owed"), int(r["owed"]))
	if int(r["till"]) >= 0:
		_sum_line(tr_key("screen.holdings.till"), int(r["till"]))
	var week: Dictionary = r["week"]
	if not week.is_empty():
		_right_box.add_child(HSeparator.new())
		_right_box.add_child(_make_small_label(ScreenWords.w("screen.holdings.week_to", {"day": ChronicleFormat.format_due_day(int(week.get("tick", 0)))}), "SubtitleLabel"))
		for k: String in HoldingsBook.WEEK:
			if int(week.get(k, 0)) != 0 or k in ["takings", "net"]:
				_sum_line(tr_key(WEEK_WORDS[k]), int(week.get(k, 0)))
	elif int(r["till"]) >= 0:
		_right_box.add_child(_make_small_label(tr_key("screen.holdings.no_week"), "SubtitleLabel"))
	var lies := PackedStringArray()
	for g: Dictionary in r["stock"]:
		lies.append("%d %s" % [int(g.get("n", 0)), ValleySurfaces.display_name(StringName(String(g.get("good", "")))).to_lower()])
	if not lies.is_empty():
		_right_box.add_child(_make_small_label(ScreenWords.w("screen.holdings.stock", {"goods": ", ".join(lies)})))
	for h: Dictionary in r["hands"]:
		_right_box.add_child(_make_small_label(ScreenWords.w("screen.holdings.hand" if String(h.get("trait", "")) != "" else "screen.holdings.hand_plain",
			{"name": String(h.get("name", "")), "trait": String(h.get("trait", "")), "wage": int(h.get("wage", 0)), "money": Page.money()})))
	if not (r["lives_here"] as Array).is_empty():
		_right_box.add_child(_make_small_label(ScreenWords.w("screen.holdings.lives_here", {"names": ", ".join(PackedStringArray(r["lives_here"]))})))
	var row := Page.WordRow.new()
	row.name = "HoldingActions"
	row.separation = 5
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right_box.add_child(row)
	if r["pos"] is Vector3 or HoldingsBook.settlement_of(String(r["sid"])) > 0:
		_action(row, "ShowOnMapBtn", tr_key("screen.holdings.show_on_map"), func() -> void: show_on_map_requested.emit(player_slot, r, false))
	if r["cure_pos"] is Vector3:
		_action(row, "ShowCureBtn", tr_key("screen.holdings.show_cure"), func() -> void: show_on_map_requested.emit(player_slot, r, true))
	if r["kind"] == "house" and int(r["building_id"]) >= 0 and not r["hearth"]:
		_action(row, "SetHearthBtn", tr_key("screen.companions.btn_hearth"), func() -> void: set_selected_hearth(int(r["building_id"])))


func _action(row: Container, node_name: String, text: String, does: Callable) -> void:
	var btn := Button.new()
	btn.name = node_name
	btn.text = text
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_compact_btn(btn, 8, 3)
	btn.pressed.connect(does)
	row.add_child(btn)


## A name at the left and a sum at the right, as a reckoning is written.
func _sum_line(what: String, sum: int) -> void:
	var row := HBoxContainer.new()
	var l := _make_small_label(what)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	var n := _make_small_label("%d%s" % [sum, Page.money()], "", -1, false)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(n)
	_right_box.add_child(row)


## The theme the page's own widgets copy styles from: the page theme inside the hub, else the culture skin.
func _ui_theme() -> Theme:
	return _page_theme if _page_theme != null else active_theme
