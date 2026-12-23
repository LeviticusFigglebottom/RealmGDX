class_name BankingCouncilScreen
extends Control
## M7/M8 Counting House Banking, Council Motions & Succession Screen
## (docs/UI_STYLE.md §1–§4, docs/UI_SCREENS.md §4.8).
##
## Driven live by:
##   - M8EconomySiege (bank deposits by branch, loans, Letters of Credit, active embargoes & sieges)
##   - ProgressionWorld (`FactionLedger`: active/resolved council motions, tallies, Cast Vote & Lobby)
##   - PoliticalActions / NotablesV2Sim (realm succession law/heir/interregnum & active notable ambitions)
##   - Optional `CommandBus` (`&"cast_council_vote"`, `&"lobby_councillor"`, `&"bank_deposit"`,
##     `&"bank_withdraw"`, `&"bank_issue_loc"`, `&"bank_redeem_loc"`, `&"bank_repay"`, `&"back_ambition"`)
##
## Strictly MULTIPLAYER_READY: bound explicitly to `player_slot: int` with ZERO player singletons.
## Culture-Skin Rule: layout skeleton and tab order never change across skins;
## only UiSkin theme (settlement culture or dark-place override) changes.

signal council_vote_cast(player_slot: int, faction_id: String, motion_id: String, vote: String, result: Dictionary)
signal bank_action_completed(player_slot: int, action: String, result: Dictionary)
signal ambition_backed(player_slot: int, notable_id: int, ambition_id: String, result: Dictionary)
signal command_emitted(player_slot: int, cmd: GameCommand)

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const Page := preload("res://ui/screens/hub_page.gd")
const SkinLib := preload("res://ui/ui_skin.gd")

const TAB_ORDER: Array[StringName] = [&"overview", &"banking", &"council", &"succession"]

const LOAN_BADGES := {
	"active": "screen.council.ambition_active",
	"repaid": "screen.council.loan_repaid",
	"defaulted": "screen.council.loan_defaulted",
}

const AMBITION_BADGES := {
	"active": "screen.council.ambition_active",
	"blocked": "screen.council.ambition_blocked",
	"fulfilled": "screen.council.ambition_fulfilled",
	"thwarted": "screen.council.ambition_thwarted",
}

var player_slot: int = 0
var actor_id: int = 0
var settlement_culture: String = "imperial"
var is_dark_place: bool = false
var is_rot_site: bool = false
var text_scale: float = 1.0
var viewport_h_override: int = 0
var apply_local_actions: bool = true

var active_skin_id: String = "imperial"
var active_rot_ground: bool = false
var active_theme: Theme = null
## Set by the hub window (PlayerScreensHost): the realm material of its page ground, and whether this page wears
## its culture skin instead. Alone (tests, tools) both are unset and the page wears its culture skin as before.
var page_material: String = ""
var page_culture_skin: bool = false
var _page_theme: Theme = null
var active_spec: Dictionary = {}

## () -> Dictionary: the realm treasury the slot commands ({realm, treasury, tax}; {} when none): set by the hub
## window from the journey (ValleyEconomyBinding.realm_treasury). A ruler reads their realm's vault in the badge.
var realm_treasury_fn: Callable = Callable()
var _economy: M8EconomySiege = null
var _travel: TravelSim = null
var _prog: ProgressionWorld = null
var _politics: PoliticalActions = null
var _command_bus: CommandBus = null
var _seq_provider: Callable = Callable()
var _on_vote_cb: Callable = Callable()
var _on_bank_cb: Callable = Callable()
var _on_ambition_cb: Callable = Callable()
var _local_seq: int = 0

var _active_tab: StringName = &"overview"
var _selected_motion_key: String = "" # "faction_id::motion_id"
var _selected_branch_id: int = 0
var _error_message: String = ""
var _status_message: String = ""

var _cached_bank: Dictionary = {}
var _cached_locs: Array[Dictionary] = []
var _cached_embargoes: Array[Dictionary] = []
var _cached_sieges: Array[Dictionary] = []
var _cached_motions: Array[Dictionary] = []
var _cached_succession: Array[Dictionary] = []
var _cached_ambitions: Array[Dictionary] = []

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
	name = "BankingCouncilScreen"
	rotation = 0.0
	_ensure_ui()
	apply_skin(settlement_culture, is_dark_place, is_rot_site)
	refresh()


func bind(
	p_player_slot: int,
	p_economy: M8EconomySiege,
	p_prog: ProgressionWorld = null,
	p_politics: PoliticalActions = null,
	p_settlement_culture: String = "imperial",
	p_dark_place: bool = false,
	p_rot_site: bool = false,
	p_travel: TravelSim = null,
	p_command_bus: CommandBus = null,
	p_actor_id: int = 0,
	p_callbacks: Dictionary = {},
	p_seq_provider: Callable = Callable()
) -> void:
	M8Session.register_command_ops()
	ProgressionWorld.register_ops()
	PoliticalActions.register_command_ops()

	player_slot = p_player_slot
	_economy = p_economy
	_travel = p_travel if p_travel != null else (p_economy.travel_ref if p_economy != null else null)
	_prog = p_prog
	_politics = p_politics
	_command_bus = p_command_bus
	_seq_provider = p_seq_provider
	actor_id = p_actor_id
	if actor_id == 0 and _command_bus != null and _command_bus.slots != null and _command_bus.slots.is_active(player_slot):
		actor_id = _command_bus.slots.person_of(player_slot)
	_on_vote_cb = p_callbacks.get("vote", Callable()) if (p_callbacks.get("vote") is Callable) else Callable()
	_on_bank_cb = p_callbacks.get("bank", Callable()) if (p_callbacks.get("bank") is Callable) else Callable()
	_on_ambition_cb = p_callbacks.get("ambition", Callable()) if (p_callbacks.get("ambition") is Callable) else Callable()
	settlement_culture = p_settlement_culture.strip_edges() if p_settlement_culture.strip_edges() != "" else "imperial"
	is_dark_place = p_dark_place
	is_rot_site = p_rot_site
	_selected_motion_key = ""
	_selected_branch_id = 0
	_error_message = ""
	_status_message = ""
	_ensure_ui()
	apply_skin(settlement_culture, is_dark_place, is_rot_site)
	refresh()


func set_player_slot(p_slot: int, p_actor_id: int = -1) -> void:
	player_slot = p_slot
	if p_actor_id >= 0:
		actor_id = p_actor_id
	elif _command_bus != null and _command_bus.slots != null and _command_bus.slots.is_active(player_slot):
		actor_id = _command_bus.slots.person_of(player_slot)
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
	return TAB_ORDER.duplicate()


func get_bank_summary() -> Dictionary:
	return _cached_bank.duplicate(true)


func get_letters_of_credit() -> Array[Dictionary]:
	return _cached_locs.duplicate(true)


func get_active_embargoes() -> Array[Dictionary]:
	return _cached_embargoes.duplicate(true)


func get_active_sieges() -> Array[Dictionary]:
	return _cached_sieges.duplicate(true)


func get_council_motions() -> Array[Dictionary]:
	return _cached_motions.duplicate(true)


func get_succession_summary() -> Array[Dictionary]:
	return _cached_succession.duplicate(true)


func get_notable_ambitions() -> Array[Dictionary]:
	return _cached_ambitions.duplicate(true)


func apply_skin(
	culture_id: String,
	p_dark_place: bool = false,
	p_rot_site: bool = false,
	p_text_scale: float = -1.0,
	p_viewport_h: int = 0
) -> String:
	_ensure_ui()
	settlement_culture = culture_id.strip_edges() if culture_id.strip_edges() != "" else "imperial"
	is_dark_place = p_dark_place
	is_rot_site = p_rot_site and p_dark_place
	if p_text_scale > 0.0:
		text_scale = p_text_scale
	if p_viewport_h > 0:
		viewport_h_override = p_viewport_h

	var ctx := {
		"settlement_culture": settlement_culture,
		"is_dark_place": is_dark_place,
		"dark_place": is_dark_place,
		"is_rot_site": is_rot_site,
		"rot_site": is_rot_site,
	}
	active_skin_id = SkinLib.resolve_skin_id("counting_house", ctx)
	active_rot_ground = active_skin_id == "dark" and SkinLib.is_rot_ground_context("counting_house", ctx)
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
	if not (tab_id in TAB_ORDER):
		set_error(ScreenWords.w("screen.council.unknown_treasury_council", {"tab_id": String(tab_id)}))
		return false
	_active_tab = tab_id
	clear_error()
	_render_current_view()
	return true


func select_motion(faction_id: String, motion_id: String) -> bool:
	var key := "%s::%s" % [faction_id, motion_id]
	for m: Dictionary in _cached_motions:
		if String(m["key"]) == key:
			_selected_motion_key = key
			clear_error()
			_render_current_view()
			return true
	set_error(ScreenWords.w("screen.council.unknown_council_motion", {"motion_id": motion_id}))
	return false


## Casts a council vote (`aye|nay|abstain`) on an active motion via CommandBus + FactionLedger.
func cast_vote(vote: String, faction_id: String = "", motion_id: String = "") -> Dictionary:
	if _prog == null or not _prog.has_slot(player_slot):
		var err := ScreenWords.w("screen.council.slot_is_not_bound_to", {"player_slot": player_slot})
		set_error(err)
		return {"ok": false, "error": err}
	var mot := _resolve_motion_target(faction_id, motion_id)
	if mot.is_empty():
		var err2 := ScreenWords.w("screen.council.no_active_council_motion")
		set_error(err2)
		return {"ok": false, "error": err2}
	var fid := String(mot["faction_id"])
	var mid := String(mot["motion_id"])

	var args := {"faction": fid, "motion_id": mid, "vote": vote}
	var cmd: GameCommand = _make_command(&"cast_council_vote", args)
	var bus_err: String = _submit_bus_command(cmd)
	if bus_err != "":
		set_error(bus_err)
		return {"ok": false, "error": bus_err, "command": cmd}

	var res: Dictionary = {"ok": true, "faction_id": fid, "motion_id": mid, "vote": vote}
	if apply_local_actions:
		res = _prog.faction_ledger.cast_player_vote(player_slot, fid, mid, vote)
	if _on_vote_cb.is_valid():
		var cb_r: Variant = _on_vote_cb.call(player_slot, fid, mid, vote, res)
		if cb_r is Dictionary and not (cb_r as Dictionary).is_empty():
			res = cb_r as Dictionary

	if not bool(res.get("ok", false)):
		set_error(_humanize_vote_error(res))
		return res

	clear_error()
	_status_message = ScreenWords.w("screen.council.ballot_recorded_weight_on", {"vote": vote.capitalize(), "weight": int(res.get("weight", 1)), "title": String(mot["title"])})
	command_emitted.emit(player_slot, cmd)
	council_vote_cast.emit(player_slot, fid, mid, vote, res)
	refresh()
	return res


## Deposits coin at a Counting House branch via CommandBus (`&"bank_deposit"`) + M8EconomySiege.
func deposit_coin(branch_id: int, amount_coin: int) -> Dictionary:
	if _economy == null:
		var err := ScreenWords.w("screen.council.no_counting_house_ledger_bound")
		set_error(err)
		return {"ok": false, "error": err}
	var args := {"branch_id": branch_id, "amount": amount_coin}
	var cmd: GameCommand = _make_command(&"bank_deposit", args)
	var bus_err: String = _submit_bus_command(cmd)
	if bus_err != "":
		set_error(bus_err)
		return {"ok": false, "error": bus_err, "command": cmd}

	var res: Dictionary = _economy.bank_deposit(player_slot, branch_id, amount_coin, _travel) if apply_local_actions else {"ok": true}
	if _on_bank_cb.is_valid():
		var cb_r: Variant = _on_bank_cb.call(player_slot, "deposit", res)
		if cb_r is Dictionary and not (cb_r as Dictionary).is_empty():
			res = cb_r as Dictionary
	if not bool(res.get("ok", false)):
		set_error(String(res.get("error", "deposit_failed")))
		return res
	clear_error()
	_status_message = ScreenWords.w("screen.council.deposited_at", {"amount_coin": amount_coin, "settlement_name": _settlement_name(branch_id), "money": Page.money()})
	command_emitted.emit(player_slot, cmd)
	bank_action_completed.emit(player_slot, "deposit", res)
	refresh()
	return res


## Withdraws coin from a Counting House branch via CommandBus (`&"bank_withdraw"`).
func withdraw_coin(branch_id: int, amount_coin: int) -> Dictionary:
	if _economy == null:
		var err := ScreenWords.w("screen.council.no_counting_house_ledger_bound")
		set_error(err)
		return {"ok": false, "error": err}
	var args := {"branch_id": branch_id, "amount": amount_coin}
	var cmd: GameCommand = _make_command(&"bank_withdraw", args)
	var bus_err: String = _submit_bus_command(cmd)
	if bus_err != "":
		set_error(bus_err)
		return {"ok": false, "error": bus_err, "command": cmd}

	var res: Dictionary = _economy.bank_withdraw(player_slot, branch_id, amount_coin, _travel) if apply_local_actions else {"ok": true}
	if not bool(res.get("ok", false)):
		set_error(String(res.get("error", "withdraw_failed")))
		return res
	clear_error()
	_status_message = ScreenWords.w("screen.council.withdrew_from", {"amount_coin": amount_coin, "settlement_name": _settlement_name(branch_id), "money": Page.money()})
	command_emitted.emit(player_slot, cmd)
	bank_action_completed.emit(player_slot, "withdraw", res)
	refresh()
	return res


## Backs a notable's personal ambition via CommandBus (`&"back_ambition"`) + PoliticalActions.
func back_notable_ambition(notable_id: int, ambition_id: String, coin_gift: int = 0) -> Dictionary:
	if _politics == null:
		var err := ScreenWords.w("screen.council.no_politicalactions_ledger")
		set_error(err)
		return {"ok": false, "error": err}
	var args := {"notable_id": notable_id, "ambition_id": ambition_id, "coin_gift": coin_gift}
	var cmd: GameCommand = _make_command(&"back_ambition", args)
	var bus_err: String = _submit_bus_command(cmd)
	if bus_err != "":
		set_error(bus_err)
		return {"ok": false, "error": bus_err, "command": cmd}

	var res: Dictionary = _politics.back_ambition(player_slot, notable_id, ambition_id, coin_gift, false) if apply_local_actions else {"ok": true}
	if _on_ambition_cb.is_valid():
		var cb_r: Variant = _on_ambition_cb.call(player_slot, notable_id, ambition_id, res)
		if cb_r is Dictionary and not (cb_r as Dictionary).is_empty():
			res = cb_r as Dictionary
	if not bool(res.get("ok", false)):
		set_error(String(res.get("error", "back_ambition_failed")))
		return res
	clear_error()
	_status_message = ScreenWords.w("screen.council.backed_ambition_progress", {"ambition_id": ambition_id.replace("_", " ").capitalize()})
	command_emitted.emit(player_slot, cmd)
	ambition_backed.emit(player_slot, notable_id, ambition_id, res)
	refresh()
	return res


func refresh() -> void:
	_ensure_ui()
	_cached_bank = {}
	_cached_locs.clear()
	_cached_embargoes.clear()
	_cached_sieges.clear()
	_cached_motions.clear()
	_cached_succession.clear()
	_cached_ambitions.clear()

	if player_slot < 0:
		set_error(ScreenWords.w("screen.council.invalid_player_slot", {"player_slot": player_slot}))
		_update_header_text()
		_render_current_view()
		return

	# 1. M8EconomySiege: deposits, loans, Letters of Credit, embargoes & sieges
	if _economy != null:
		_cached_bank = _economy.get_slot_bank_state(player_slot)
		var deps: Dictionary = _cached_bank.get("deposits_by_branch", {})
		var b_ids: Array[int] = WorldSilhouettes.sorted_int_keys(deps)
		if _selected_branch_id == 0 and not b_ids.is_empty():
			_selected_branch_id = b_ids[0]

		var loc_ids: Array[int] = WorldSilhouettes.sorted_int_keys(_economy.letters_of_credit)
		for lid: int in loc_ids:
			var loc: Dictionary = _economy.letters_of_credit[lid]
			if int(loc.get("owner_slot", -1)) == player_slot:
				var ld := loc.duplicate(true)
				ld["issuer_name"] = _settlement_name(int(loc.get("issuer_branch_id", 0)))
				_cached_locs.append(ld)

		for sid: int in WorldSilhouettes.sorted_int_keys(_economy.embargoes):
			var em: Dictionary = _economy.embargoes[sid]
			if bool(em.get("active", false)):
				var ed := em.duplicate(true)
				ed["settlement_name"] = _settlement_name(sid)
				_cached_embargoes.append(ed)

		for sid: int in WorldSilhouettes.sorted_int_keys(_economy.fortifications):
			var fort: Dictionary = _economy.fortifications[sid]
			if bool(fort.get("under_siege", false)) or bool(fort.get("wall_breached", false)):
				var st := _economy.get_siege_status(sid)
				st["settlement_name"] = _settlement_name(sid)
				_cached_sieges.append(st)

	# 2. ProgressionWorld / FactionLedger: council motions & tallies
	if _prog != null:
		var fl: FactionLedger = _prog.faction_ledger
		var fkeys: Array = fl.factions.keys()
		fkeys.sort()
		for fk_v in fkeys:
			var fid := String(fk_v)
			var fac: Dictionary = fl.factions[fid]
			var motions: Dictionary = fac.get("motions", {})
			var mkeys: Array = motions.keys()
			mkeys.sort()
			var frep: Dictionary = fl.get_faction_rep(player_slot, fid) if fl.has_slot(player_slot) else {}
			for mk_v in mkeys:
				var mid := String(mk_v)
				var mot: Dictionary = motions[mid]
				var tally := _estimate_motion_tally(fac, mot)
				var pvotes: Dictionary = mot.get("player_votes", {})
				var my_vote := ""
				if pvotes.has(str(player_slot)):
					my_vote = String((pvotes[str(player_slot)] as Dictionary).get("vote", ""))
				var can_vote := String(mot.get("status", "")) == "open" \
					and my_vote == "" \
					and int(frep.get("rank_index", 0)) >= 5 \
					and int(frep.get("standing", 0)) >= 820
				_cached_motions.append({
					"key": "%s::%s" % [fid, mid],
					"faction_id": fid,
					"faction_name": String(fac.get("name", fid)),
					"motion_id": mid,
					"motion_kind": String(mot.get("motion_kind", "")),
					"title": String(mot.get("title", mid)),
					"status": String(mot.get("status", "open")),
					"ayes": int(tally["ayes"]),
					"nays": int(tally["nays"]),
					"abstains": int(tally["abstains"]),
					"my_vote": my_vote,
					"can_vote": can_vote,
					"player_rank": String(frep.get("rank_id", "outsider")),
					"enacted_count": (fac.get("enacted_policies", []) as Array).size(),
				})
		_cached_motions.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var a_open := 0 if String(a["status"]) == "open" else 1
			var b_open := 0 if String(b["status"]) == "open" else 1
			if a_open != b_open:
				return a_open < b_open
			return String(a["key"]) < String(b["key"])
		)
		var sel_ok := false
		for m: Dictionary in _cached_motions:
			if String(m["key"]) == _selected_motion_key:
				sel_ok = true
				break
		if not sel_ok:
			_selected_motion_key = String(_cached_motions[0]["key"]) if not _cached_motions.is_empty() else ""

	# 3. PoliticalActions / NotablesV2Sim: realm succession & notable ambitions
	if _politics != null and _politics.sim != null:
		var sim: NotablesV2Sim = _politics.sim
		var p_state: Dictionary = _politics.get_slot_state(player_slot)
		var rids := WorldSilhouettes.sorted_int_keys(sim.realms)
		for rid: int in rids:
			var r: Dictionary = sim.realms[rid]
			if not bool(r.get("alive", true)):
				continue
			var ldr_id := int(r.get("leader", 0))
			var heir_id := int(r.get("heir", 0))
			var ldr_name := String((sim.notables.get(ldr_id, {}) as Dictionary).get("name", ScreenWords.w("screen.council.vacant"))) if ldr_id != 0 else ScreenWords.w("screen.council.vacant")
			var heir_name := String((sim.notables.get(heir_id, {}) as Dictionary).get("name", ScreenWords.w("screen.council.none"))) if heir_id != 0 else ScreenWords.w("screen.council.unclaimed")
			_cached_succession.append({
				"realm_id": rid,
				"realm_name": String(r.get("name", ScreenWords.w("screen.council.realm", {"rid": rid}))),
				"law": String(r.get("succession_law", "primogeniture")),
				"leader_name": ldr_name,
				"heir_name": heir_name,
				"interregnum": bool(r.get("interregnum", false)),
				"legitimacy": float(r.get("legitimacy", 0.5)),
				"active_policies": (r.get("active_policies", []) as Array).duplicate(),
				"slot_influence": float(p_state.get("influence", 0.0)),
				"slot_coin": int(p_state.get("coin", 0)),
			})

		var nids := WorldSilhouettes.sorted_int_keys(sim.notables)
		for nid: int in nids:
			var n: Dictionary = sim.notables[nid]
			if not bool(n.get("alive", true)):
				continue
			for a_v in (n.get("ambitions", []) as Array):
				if not (a_v is Dictionary):
					continue
				var a: Dictionary = a_v
				var aid := String(a.get("id", ""))
				var cat: Dictionary = NotablesV2Sim.AMBITION_CATALOG.get(aid, {})
				_cached_ambitions.append({
					"notable_id": nid,
					"notable_name": String(n.get("name", ScreenWords.w("screen.council.notable"))),
					"notable_role": String(n.get("role", "noble")),
					"ambition_id": aid,
					"label": String(cat.get("label", aid.replace("_", " ").capitalize())),
					"state": String(a.get("state", "active")),
					"progress": float(a.get("progress", 0.0)),
					"blocker_id": int(a.get("blocker_id", 0)),
				})
		_cached_ambitions.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var sa := 0 if (String(a["state"]) in ["active", "blocked"]) else 1
			var sb := 0 if (String(b["state"]) in ["active", "blocked"]) else 1
			if sa != sb:
				return sa < sb
			if not is_equal_approx(float(a["progress"]), float(b["progress"])):
				return float(a["progress"]) > float(b["progress"])
			return int(a["notable_id"]) < int(b["notable_id"])
		)

	_update_header_text()
	_render_current_view()


# ------------------------------------------------------------------------------
# Internal helpers & UI rendering
# ------------------------------------------------------------------------------

func _settlement_name(sid: int) -> String:
	if _economy != null and _economy.world != null and _economy.world.settlements.has(sid):
		return String((_economy.world.settlements[sid] as Dictionary).get("name", ScreenWords.w("screen.council.branch", {"sid": sid})))
	return ScreenWords.w("screen.council.branch", {"sid": sid})


func _estimate_motion_tally(fac: Dictionary, mot: Dictionary) -> Dictionary:
	var status := String(mot.get("status", "open"))
	if status != "open" and mot.get("result") is Dictionary and not (mot["result"] as Dictionary).is_empty():
		var res: Dictionary = mot["result"]
		return {
			"ayes": int(res.get("ayes", 0)),
			"nays": int(res.get("nays", 0)),
			"abstains": int(res.get("abstains", 0)),
		}
	var mdef: Dictionary = FactionLedger.MOTION_CATALOG.get(String(mot.get("motion_kind", "")), {})
	var base_sc := float(mdef.get("base_score", -8.0))
	var weights: Dictionary = mdef.get("trait_weights", {})
	var lmap: Dictionary = mot.get("lobby_sway", {})
	var ayes := 0
	var nays := 0
	var abstains := 0
	for c_v in (fac.get("councillors", []) as Array):
		var cd: Dictionary = c_v
		var cid := int(cd.get("id", 0))
		var tr: Dictionary = cd.get("traits", {})
		var sc := base_sc + float(int(lmap.get(str(cid), 0)))
		for tk_v in weights.keys():
			sc += float(weights[tk_v]) * float(tr.get(String(tk_v), 0))
		if sc >= 4.0:
			ayes += 1
		elif sc <= -4.0:
			nays += 1
		else:
			abstains += 1
	for pv_v in (mot.get("player_votes", {}) as Dictionary).values():
		var pv: Dictionary = pv_v
		var wt := int(pv.get("weight", 1))
		var vc := String(pv.get("vote", "abstain"))
		if vc == "aye":
			ayes += wt
		elif vc == "nay":
			nays += wt
		else:
			abstains += wt
	return {"ayes": ayes, "nays": nays, "abstains": abstains}


func _resolve_motion_target(faction_id: String, motion_id: String) -> Dictionary:
	if faction_id != "" and motion_id != "":
		var k := "%s::%s" % [faction_id, motion_id]
		for m: Dictionary in _cached_motions:
			if String(m["key"]) == k:
				return m
		return {}
	for m: Dictionary in _cached_motions:
		if String(m["key"]) == _selected_motion_key:
			return m
	return _cached_motions[0] if not _cached_motions.is_empty() else {}


func _humanize_vote_error(res: Dictionary) -> String:
	var err := String(res.get("error", "vote_refused"))
	match err:
		"unauthorized_voter_rank_too_low":
			return ScreenWords.w("screen.council.councillor_rank_required_to", {"current_rank": int(res.get("current_rank", 0))})
		"unauthorized_voter_standing_too_low":
			return ScreenWords.w("screen.council.standing_too_low_to_vote", {"current_standing": int(res.get("current_standing", 0)), "required_standing": int(res.get("required_standing", 820))})
		"duplicate_vote":
			return ScreenWords.w("screen.council.slot_has_already_cast_a_ballot", {"player_slot": player_slot})
		"motion_closed":
			return ScreenWords.w("screen.council.motion_ballot_is_already_closed")
		_:
			return ScreenWords.w("screen.council.ballot_refused", {"err": err})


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
	_frame.name = "BankingCouncilFrame"
	_frame.set_anchors_preset(Control.PRESET_FULL_RECT)  # overhaul-ok: fills the hub window's content slot, not the screen
	_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_frame.rotation = 0.0
	add_child(_frame)

	var root_v := VBoxContainer.new()
	root_v.name = "BankingCouncilColumn"
	root_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_theme_constant_override("separation", 5)
	_frame.add_child(root_v)

	var hdr_top := HBoxContainer.new()
	hdr_top.add_theme_constant_override("separation", 8)
	root_v.add_child(hdr_top)

	_eyebrow_lbl = Label.new()
	_eyebrow_lbl.name = "BCEyebrow"
	_eyebrow_lbl.theme_type_variation = "SectionLabel"
	_eyebrow_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_eyebrow_lbl.clip_text = true
	hdr_top.add_child(_eyebrow_lbl)

	_slot_badge_lbl = Label.new()
	_slot_badge_lbl.name = "BCSlotBadge"
	_slot_badge_lbl.theme_type_variation = "SectionLabel"
	_slot_badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hdr_top.add_child(_slot_badge_lbl)

	_title_lbl = Label.new()
	_title_lbl.name = "BCTitle"
	_title_lbl.theme_type_variation = "TitleLabel"
	_title_lbl.text = tr_key("screen.council.title")
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.clip_text = true
	root_v.add_child(_title_lbl)

	var tab_row := Page.WordRow.new()
	tab_row.name = "BCTabRow"
	tab_row.separation = 5
	tab_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_v.add_child(tab_row)

	for tid: StringName in TAB_ORDER:
		var tb := Button.new()
		tb.name = "Tab_%s" % String(tid)
		tb.text = tr_key("screen.council.tab_" + String(tid))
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
	spread.name = "BCSpread"
	spread.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spread.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spread.add_theme_constant_override("separation", 10)
	root_v.add_child(spread)

	var left_col := VBoxContainer.new()
	left_col.name = "LeftColumn"
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_col.size_flags_stretch_ratio = 1.02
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
	_left_list.add_theme_constant_override("separation", 4)
	_left_scroll.add_child(_left_list)

	_right_panel = PanelContainer.new()
	_right_panel.name = "RightDetailPanel"
	_right_panel.theme_type_variation = "InnerRecessPanel"
	_right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_right_panel.size_flags_stretch_ratio = 1.12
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
	Page.set_empty_art(_right_box, "menu_gilt/medallion", tr_key("screen.council.hold_coin_in_a_counting_house"), false, 112.0)
	_right_box.add_theme_constant_override("separation", 2)
	_right_scroll.add_child(_right_box)


func _update_header_text() -> void:
	if not _ui_built:
		return
	var people: String = String(active_spec.get("display_name", active_skin_id))
	_eyebrow_lbl.text = ScreenWords.w("screen.council.eyebrow", {"people": people})
	var tot_dep := float(_cached_bank.get("total_deposits", 0.0))
	var day_n := _economy.sim_day if _economy != null else 1
	_slot_badge_lbl.text = ScreenWords.w("screen.council.badge", {"day": day_n, "amount": int(round(tot_dep))}) if tot_dep >= 1.0 else ScreenWords.w("screen.council.badge_none")
	var realm: Variant = realm_treasury_fn.call() if realm_treasury_fn.is_valid() else {}
	if realm is Dictionary and not (realm as Dictionary).is_empty():
		var rline := ScreenWords.w("screen.council.badge_realm", realm as Dictionary)
		_slot_badge_lbl.text = rline if tot_dep < 1.0 else "%s · %s" % [rline, _slot_badge_lbl.text]


## The hub window's subtitle: the badge as written (the host's plain-badge pass would lower the realm's name).
func page_subtitle() -> String:
	return _slot_badge_lbl.text if _slot_badge_lbl != null else ""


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
		_apply_compact_btn(tb, 6, 2)

	_clear_container(_left_list)
	_clear_container(_right_box)

	match _active_tab:
		&"overview":
			_render_overview_tab()
		&"banking":
			_render_banking_tab()
		&"council":
			_render_council_tab()
		&"succession":
			_render_succession_tab()


func _render_banking_column(compact: bool) -> void:
	_left_sec_lbl.text = tr_key("screen.council.sec_bank")
	var deps: Dictionary = _cached_bank.get("deposits_by_branch", {})
	var loans: Array = _cached_bank.get("loans", [])
	var has_bank := (not deps.is_empty()) or (not loans.is_empty()) or (not _cached_locs.is_empty())

	if _economy == null or not has_bank:
		_left_list.add_child(Page.empty_state(_make_small_label(tr_key("empty.council_bank"), "SubtitleLabel")))
	else:
		var tot_dep := float(_cached_bank.get("total_deposits", 0.0))
		var int_tot := float(_cached_bank.get("interest_earned_total", 0.0))
		_left_list.add_child(_make_small_label(
			ScreenWords.w("screen.council.vault_deposits_0_20_d_earned", {"tot_dep": "%.1f" % [tot_dep], "int_tot": "%.1f" % [int_tot], "money": Page.money()}), "", -2
		))
		var b_ids := WorldSilhouettes.sorted_int_keys(deps)
		var b_parts: Array[String] = []
		for bid: int in b_ids:
			b_parts.append("%s: %.0f cp".replace(" cp", Page.money()) % [_settlement_name(bid), float(deps[bid])])
		if not b_parts.is_empty():
			_left_list.add_child(_make_small_label("  " + " · ".join(b_parts), "SubtitleLabel", -2))

		for loc: Dictionary in _cached_locs:
			var lstat := ScreenWords.w("screen.council.redeemed") if bool(loc["redeemed"]) else ScreenWords.w("screen.council.open")
			_left_list.add_child(_make_small_label(
				ScreenWords.w("screen.council.loc_face_net", {"id": int(loc["id"]), "issuer_name": String(loc["issuer_name"]), "face_value": int(loc["face_value"]), "net_payout": int(loc["net_payout"]), "lstat": lstat, "money": Page.money()}), "", -2
			))

		for l_v in loans:
			var ln: Dictionary = l_v
			var lbadge := ScreenWords.w(LOAN_BADGES.get(String(ln["status"]), ScreenWords.w("screen.council.ambition_active")))
			_left_list.add_child(_make_small_label(
				ScreenWords.w("screen.council.loan_bal_due_day", {"loan_id": int(ln["loan_id"]), "balance": "%.0f" % [float(ln["balance"])], "due_day": int(ln["due_day"]), "lbadge": lbadge, "money": Page.money()}), "", -2
			))

	var sep_l := HSeparator.new()
	sep_l.add_theme_constant_override("separation", 4)
	_left_list.add_child(sep_l)
	if _cached_sieges.is_empty() and _cached_embargoes.is_empty():
		_left_list.add_child(Page.empty_state(_make_small_label(tr_key("empty.council_sieges"), "SubtitleLabel", -2)))
	else:
		var max_s := 2 if compact else _cached_sieges.size()
		for i in mini(max_s, _cached_sieges.size()):
			var sg: Dictionary = _cached_sieges[i]
			var br := "breached" if bool(sg.get("wall_breached", false)) else ScreenWords.w("screen.council.under_siege")
			_left_list.add_child(_make_small_label(
				ScreenWords.w("screen.council.wall", {"settlement_name": String(sg["settlement_name"]), "br": br, "overall_hp_pct": "%.0f" % [float(sg.get("overall_hp_pct", 0.0))]}),
				"", -2
			))
		var max_e := 2 if compact else _cached_embargoes.size()
		for i in mini(max_e, _cached_embargoes.size()):
			var em: Dictionary = _cached_embargoes[i]
			_left_list.add_child(_make_small_label(
				ScreenWords.w("screen.council.embargo", {"settlement_name": String(em["settlement_name"]), "reason": String(em.get("reason", "tariff")).replace("_", " ")}),
				"SubtitleLabel", -2
			))


func _render_overview_tab() -> void:
	_render_banking_column(true)

	# Right panel: Active Council Motion + Vote Buttons + Succession / Ambitions
	var c_hdr := Label.new()
	c_hdr.theme_type_variation = "SectionLabel"
	c_hdr.text = tr_key("screen.council.sec_council")
	_right_box.add_child(c_hdr)

	if _cached_motions.is_empty():
		_right_box.add_child(Page.empty_state(_make_small_label(tr_key("empty.council_motions"), "SubtitleLabel", -2)))
	else:
		var mot := _resolve_motion_target("", "")
		var m_stat := String(mot["status"]).capitalize()
		var my_v := String(mot["my_vote"]).capitalize() if String(mot["my_vote"]) != "" else ScreenWords.w("screen.council.pending")
		_right_box.add_child(_make_small_label(
			"✦ %s (%s)" % [String(mot["title"]), String(mot["faction_name"])], "", -1
		))
		_right_box.add_child(_make_small_label(
			ScreenWords.w("screen.council.aye_nay_abst_vote", {"m_stat": m_stat, "ayes": int(mot["ayes"]), "nays": int(mot["nays"]), "abstains": int(mot["abstains"]), "my_v": my_v}), "SubtitleLabel", -2
		))
		if String(mot["status"]) == "open":
			var vrow := HBoxContainer.new()
			vrow.name = "VoteActionRow"
			vrow.add_theme_constant_override("separation", 4)
			_right_box.add_child(vrow)
			for vc: String in ["aye", "nay", "abstain"]:
				var vb := Button.new()
				vb.name = "VoteBtn_%s" % vc
				vb.text = tr_key("screen.council.btn_" + vc)
				vb.theme_type_variation = "PrimaryButton" if vc == "aye" else ""
				vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				_apply_compact_btn(vb, 5, 2)
				vb.pressed.connect(cast_vote.bind(vc, String(mot["faction_id"]), String(mot["motion_id"])))
				vrow.add_child(vb)

	var sep_r := HSeparator.new()
	sep_r.add_theme_constant_override("separation", 4)
	_right_box.add_child(sep_r)

	if _cached_succession.is_empty() and _cached_ambitions.is_empty():
		_right_box.add_child(Page.empty_state(_make_small_label(tr_key("screen.council.the_succession_is_settled_and"), "SubtitleLabel", -2)))
		return

	if not _cached_succession.is_empty():
		var r0: Dictionary = _cached_succession[0]
		var intr := " ▲ " + ScreenWords.w("screen.council.interregnum") if bool(r0["interregnum"]) else ""
		_right_box.add_child(_make_small_label(
			"%s%s" % [_heir_line(r0), intr], "", -2
		))

	var shown_a := mini(2, _cached_ambitions.size())
	for i in shown_a:
		var a: Dictionary = _cached_ambitions[i]
		var ab := ScreenWords.w(AMBITION_BADGES.get(String(a["state"]), ScreenWords.w("screen.council.ambition_active")))
		var pct := int(round(clampf(float(a["progress"]), 0.0, 1.0) * 100.0))
		_right_box.add_child(_make_small_label(
			ScreenWords.w("screen.council.in_a_hundred", {"notable_name": String(a["notable_name"]), "label": String(a["label"]), "ab": ab, "pct": pct}), "SubtitleLabel", -2
		))
		_right_box.add_child(_make_bar(float(pct), 100.0))


func _render_banking_tab() -> void:
	_render_banking_column(false)
	var hdr := Label.new()
	hdr.theme_type_variation = "SectionLabel"
	hdr.text = ScreenWords.w("screen.council.counting_house_operations")
	_right_box.add_child(hdr)
	if _economy == null:
		_right_box.add_child(Page.empty_state(_make_small_label(tr_key("empty.council_bank"), "SubtitleLabel")))
		return
	var bounty_tot := int(_cached_bank.get("total_bounty", 0))
	_right_box.add_child(_make_small_label(
		ScreenWords.w("screen.council.deposit_rate_0_20_day_loan_rate", {"bounty_tot": bounty_tot, "money": Page.money()}),
		"SubtitleLabel", -2
	))
	if _selected_branch_id > 0:
		var brow := HBoxContainer.new()
		brow.add_theme_constant_override("separation", 6)
		_right_box.add_child(brow)
		var db := Button.new()
		db.text = ScreenWords.w("screen.council.deposit_50_cp")
		db.theme_type_variation = "PrimaryButton"
		_apply_compact_btn(db, 8, 3)
		db.pressed.connect(deposit_coin.bind(_selected_branch_id, 50))
		brow.add_child(db)
		var wb := Button.new()
		wb.text = ScreenWords.w("screen.council.withdraw_50_cp")
		_apply_compact_btn(wb, 8, 3)
		wb.pressed.connect(withdraw_coin.bind(_selected_branch_id, 50))
		brow.add_child(wb)


func _render_council_tab() -> void:
	_left_sec_lbl.text = ScreenWords.w("screen.council.council_motions_ballots")
	if _cached_motions.is_empty():
		_left_list.add_child(Page.empty_state(_make_small_label(tr_key("empty.council_motions"), "SubtitleLabel")))
		_right_box.add_child(Page.empty_state(_make_small_label(tr_key("empty.council_motions"), "SubtitleLabel")))
		return
	for m: Dictionary in _cached_motions:
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.theme_type_variation = "PrimaryButton" if String(m["key"]) == _selected_motion_key else ""
		btn.text = "%s · %s (%d–%d)" % [String(m["title"]), String(m["status"]).capitalize(), int(m["ayes"]), int(m["nays"])]
		_apply_compact_btn(btn, 7, 3)
		btn.pressed.connect(select_motion.bind(String(m["faction_id"]), String(m["motion_id"])))
		_left_list.add_child(btn)

	var sel := _resolve_motion_target("", "")
	if sel.is_empty():
		return
	var hdr := Label.new()
	hdr.theme_type_variation = "SectionLabel"
	hdr.text = "%s · %s" % [String(sel["faction_name"]), String(sel["title"])]
	_right_box.add_child(hdr)
	_right_box.add_child(_make_small_label(
		ScreenWords.w("screen.council.tally_aye_nay_abstain_your_rank", {"ayes": int(sel["ayes"]), "nays": int(sel["nays"]), "abstains": int(sel["abstains"]), "player_rank": String(sel["player_rank"]).capitalize(), "my_vote": String(sel["my_vote"]).capitalize() if String(sel["my_vote"]) != "" else ScreenWords.w("screen.council.pending")}), "", -1
	))
	if String(sel["status"]) == "open":
		var vrow := HBoxContainer.new()
		vrow.add_theme_constant_override("separation", 6)
		_right_box.add_child(vrow)
		for vc: String in ["aye", "nay", "abstain"]:
			var vb := Button.new()
			vb.text = tr_key("screen.council.btn_" + vc)
			vb.theme_type_variation = "PrimaryButton" if vc == "aye" else ""
			_apply_compact_btn(vb, 8, 3)
			vb.pressed.connect(cast_vote.bind(vc, String(sel["faction_id"]), String(sel["motion_id"])))
			vrow.add_child(vb)


## "In the Empire of Zanilstead, Isolde of Morodor will follow Cedric of Draordor: the first-born inherits."
func _heir_line(r: Dictionary) -> String:
	var how := ScreenWords.w("screen.council.the_first_born_inherits") if String(r["law"]) == "primogeniture" else ScreenWords.w("screen.council.the_great_vote_for_the_next")
	return ScreenWords.w("screen.council.in_will_follow", {"realm_name": String(r["realm_name"]), "heir_name": String(r["heir_name"]), "leader_name": String(r["leader_name"]), "how": how})


func _render_succession_tab() -> void:
	_left_sec_lbl.text = ScreenWords.w("screen.council.who_rules_after_whom")
	if _cached_succession.is_empty():
		_left_list.add_child(Page.empty_state(_make_small_label(tr_key("screen.council.the_succession_is_settled_and"), "SubtitleLabel")))
	else:
		for r: Dictionary in _cached_succession:
			_left_list.add_child(_make_small_label(
				"✦ %s" % _heir_line(r), "", -1
			))
			_left_list.add_child(_make_small_label(
				ScreenWords.w("screen.council.in_a_hundred_call_the_claim", {"legitimacy": int(round(float(r["legitimacy"]) * 100.0)), "slot_influence": ScreenWords.w("screen.council.your_word_there_weighs", {"slot_influence": "%.1f" % [float(r["slot_influence"])]}) if float(r["slot_influence"]) > 0.05 else "."}), "SubtitleLabel", -2
			))

	var hdr := Label.new()
	hdr.theme_type_variation = "SectionLabel"
	hdr.text = ScreenWords.w("screen.council.what_the_great_want")
	_right_box.add_child(hdr)
	if _cached_ambitions.is_empty():
		_right_box.add_child(Page.empty_state(_make_small_label(tr_key("screen.council.the_succession_is_settled_and"), "SubtitleLabel")))
		return
	for a: Dictionary in _cached_ambitions.slice(0, mini(4, _cached_ambitions.size())):
		var pct := int(round(clampf(float(a["progress"]), 0.0, 1.0) * 100.0))
		_right_box.add_child(_make_small_label(
			ScreenWords.w("screen.council.in_a_hundred_2", {"notable_name": String(a["notable_name"]), "notable_role": String(a["notable_role"]).capitalize(), "label": String(a["label"]), "state": ScreenWords.w(AMBITION_BADGES.get(String(a["state"]), ScreenWords.w("screen.council.ambition_active"))), "pct": pct}), "", -2
		))
		if String(a["state"]) in ["active", "blocked"]:
			var bbtn := Button.new()
			bbtn.text = tr_key("screen.council.btn_back")
			_apply_compact_btn(bbtn, 6, 2)
			bbtn.pressed.connect(back_notable_ambition.bind(int(a["notable_id"]), String(a["ambition_id"]), 0))
			_right_box.add_child(bbtn)


## The theme the page's own widgets copy styles from: the page theme inside the hub, else the culture skin.
func _ui_theme() -> Theme:
	return _page_theme if _page_theme != null else active_theme
