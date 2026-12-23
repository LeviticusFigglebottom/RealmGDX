class_name CrimeStatusScreen
extends Control
## M7 Crime, Bounties, Disguise Cover, Underworld Fences & Trial Docket Screen
## (docs/UI_STYLE.md §1–§4, docs/UI_SCREENS.md §4.7–§4.8).
##
## Driven live by:
##   - CcSession (`TrialSim`, `DisguiseSim`, `UnderworldSim`) for `player_slot: int`
##   - Optional `CommandBus` (`&"pay"`, `&"trial_plea"`, `&"trial_resolve"`, `&"disguise_clear"`) + callbacks
##
## Strictly MULTIPLAYER_READY: bound explicitly to `player_slot: int` with ZERO player singletons.
## Culture-Skin Rule: layout skeleton and tab order never change across skins;
## supports `dark`, `dark_rot`, `goblin_warren` (scavenged corners), and all 13 live JOB-036 skins.

signal fine_paid(player_slot: int, jurisdiction: String, amount_cp: int, result: Dictionary)
signal plea_submitted(player_slot: int, verb: String, result: Dictionary)
signal trial_resolved(player_slot: int, result: Dictionary)
signal disguise_cleared(player_slot: int, result: Dictionary)
signal command_emitted(player_slot: int, cmd: GameCommand)

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const Page := preload("res://ui/screens/hub_page.gd")
const SkinLib := preload("res://ui/ui_skin.gd")

const TAB_ORDER: Array[StringName] = [&"overview", &"bounties", &"disguise", &"underworld", &"docket"]

const DEFENSE_LABELS := {
	"plead_guilty": "screen.crime.defense_guilty",
	"argue_alibi": "screen.crime.defense_alibi",
	"challenge_witness": "screen.crime.challenge_wit",
	"bribe_magistrate": "screen.crime.defense_bribe",
	"invoke_faction_patron": "screen.crime.defense_patron",
	"demand_ordeal": "screen.crime.ordeal",
}

var player_slot: int = 0
var actor_id: int = 0
var jurisdiction_culture: String = "goblin_warren"
var is_dark_place: bool = false
var is_rot_site: bool = false
var text_scale: float = 1.0
var viewport_h_override: int = 0
var apply_local_actions: bool = true

var active_skin_id: String = "goblin_warren"
var active_rot_ground: bool = false
var active_theme: Theme = null
## Set by the hub window (PlayerScreensHost): the realm material of its page ground, and whether this page wears
## its culture skin instead. Alone (tests, tools) both are unset and the page wears its culture skin as before.
var page_material: String = ""
var page_culture_skin: bool = false
var _page_theme: Theme = null
var active_spec: Dictionary = {}

var _session: CcSession = null
var _command_bus: CommandBus = null
var _seq_provider: Callable = Callable()
var _on_pay_fine_cb: Callable = Callable()
var _on_plea_cb: Callable = Callable()
var _on_resolve_cb: Callable = Callable()
var _local_seq: int = 0

var _active_tab: StringName = &"overview"
var _selected_jurisdiction: String = ""
var _error_message: String = ""
var _status_message: String = ""

var _cached_trial_status: Dictionary = {}
var _cached_bounties: Array[Dictionary] = []
var _cached_active_trial: Dictionary = {}
var _cached_trial_history: Array[Dictionary] = []
var _cached_disguise: Dictionary = {}
var _cached_wanted: Dictionary = {}
var _cached_fences: Array[Dictionary] = []
var _cached_hot_items: int = 0
var _cached_launder_jobs: int = 0
var _cached_contracts: int = 0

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
	name = "CrimeStatusScreen"
	rotation = 0.0
	_ensure_ui()
	apply_skin(jurisdiction_culture, is_dark_place, is_rot_site)
	refresh()


func bind(
	p_player_slot: int,
	p_session: CcSession,
	p_culture: String = "goblin_warren",
	p_dark_place: bool = false,
	p_rot_site: bool = false,
	p_command_bus: CommandBus = null,
	p_actor_id: int = 0,
	p_callbacks: Dictionary = {},
	p_seq_provider: Callable = Callable()
) -> void:
	CcSession.register_ops()
	player_slot = p_player_slot
	_session = p_session
	_command_bus = p_command_bus
	_seq_provider = p_seq_provider
	actor_id = p_actor_id
	if actor_id == 0 and _command_bus != null and _command_bus.slots != null and _command_bus.slots.is_active(player_slot):
		actor_id = _command_bus.slots.person_of(player_slot)
	_on_pay_fine_cb = p_callbacks.get("pay_fine", Callable()) if (p_callbacks.get("pay_fine") is Callable) else Callable()
	_on_plea_cb = p_callbacks.get("plea", Callable()) if (p_callbacks.get("plea") is Callable) else Callable()
	_on_resolve_cb = p_callbacks.get("resolve_trial", Callable()) if (p_callbacks.get("resolve_trial") is Callable) else Callable()
	jurisdiction_culture = p_culture.strip_edges() if p_culture.strip_edges() != "" else "goblin_warren"
	is_dark_place = p_dark_place
	is_rot_site = p_rot_site
	_selected_jurisdiction = ""
	_error_message = ""
	_status_message = ""
	_ensure_ui()
	apply_skin(jurisdiction_culture, is_dark_place, is_rot_site)
	refresh()


func set_player_slot(p_slot: int, p_actor_id: int = -1) -> void:
	player_slot = p_slot
	if p_actor_id >= 0:
		actor_id = p_actor_id
	elif _command_bus != null and _command_bus.slots != null and _command_bus.slots.is_active(player_slot):
		actor_id = _command_bus.slots.person_of(player_slot)
	_selected_jurisdiction = ""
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


func get_bounties_by_jurisdiction() -> Array[Dictionary]:
	return _cached_bounties.duplicate(true)


func get_total_bounty_cp() -> int:
	return int(_cached_trial_status.get("bounty_cp", 0))


func is_wanted() -> bool:
	return bool(_cached_trial_status.get("wanted", false)) or bool(_cached_wanted.get("wanted", false))


func get_disguise_summary() -> Dictionary:
	return _cached_disguise.duplicate(true)


func get_heat_ratio() -> float:
	var noto := float(_cached_wanted.get("notoriety", 0.0))
	var max_syn := 0.0
	for f: Dictionary in _cached_fences:
		max_syn = maxf(max_syn, float(f.get("heat", 0.0)))
	return clampf(maxf(noto, max_syn), 0.0, 1.0)


func get_fence_standings() -> Array[Dictionary]:
	return _cached_fences.duplicate(true)


func get_active_trial() -> Dictionary:
	return _cached_active_trial.duplicate(true)


func apply_skin(
	culture_id: String,
	p_dark_place: bool = false,
	p_rot_site: bool = false,
	p_text_scale: float = -1.0,
	p_viewport_h: int = 0
) -> String:
	_ensure_ui()
	jurisdiction_culture = culture_id.strip_edges() if culture_id.strip_edges() != "" else "goblin_warren"
	is_dark_place = p_dark_place
	is_rot_site = p_rot_site and p_dark_place
	if p_text_scale > 0.0:
		text_scale = p_text_scale
	if p_viewport_h > 0:
		viewport_h_override = p_viewport_h

	var ctx := {
		"settlement_culture": jurisdiction_culture,
		"is_dark_place": is_dark_place,
		"dark_place": is_dark_place,
		"is_rot_site": is_rot_site,
		"rot_site": is_rot_site,
	}
	active_skin_id = SkinLib.resolve_skin_id("court_trial", ctx)
	active_rot_ground = active_skin_id == "dark" and SkinLib.is_rot_ground_context("court_trial", ctx)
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
		set_error(ScreenWords.w("screen.crime.unknown_crime_underworld", {"tab_id": String(tab_id)}))
		return false
	_active_tab = tab_id
	clear_error()
	_render_current_view()
	return true


## Pays down an active fine/bounty for `player_slot`, routing `&"pay"` through CommandBus + callback.
func pay_fine(amount_cp: int = -1, jurisdiction: String = "") -> Dictionary:
	if _session == null or not _session.is_slot_active(player_slot):
		var err := ScreenWords.w("screen.crime.slot_is_not_active_in_ccsession", {"player_slot": player_slot})
		set_error(err)
		return {"ok": false, "error": err}
	var total_b: int = get_total_bounty_cp()
	if total_b <= 0:
		var err_nb := ScreenWords.w("screen.crime.no_bounty_owed_for_slot", {"player_slot": player_slot})
		set_error(err_nb)
		return {"ok": false, "error": err_nb}

	var use_juris: String = jurisdiction if jurisdiction != "" else _selected_jurisdiction
	var pay_amt: int = amount_cp
	if pay_amt <= 0:
		pay_amt = total_b
		if use_juris != "":
			for b: Dictionary in _cached_bounties:
				if String(b["jurisdiction"]) == use_juris:
					pay_amt = mini(total_b, int(b["bounty_cp"]))
					break

	var args := {"to": "bailiff", "amount": pay_amt, "jurisdiction": use_juris}
	var cmd: GameCommand = _make_command(&"pay", args)
	var bus_err: String = _submit_bus_command(cmd)
	if bus_err != "":
		set_error(bus_err)
		return {"ok": false, "error": bus_err, "command": cmd}

	var res: Dictionary = {"ok": true, "paid_cp": pay_amt, "jurisdiction": use_juris}
	if apply_local_actions:
		res = _session.trials.pay_bounty(player_slot, pay_amt, use_juris, _session.current_tick)
	if _on_pay_fine_cb.is_valid():
		var cb_r: Variant = _on_pay_fine_cb.call(player_slot, use_juris, pay_amt, res)
		if cb_r is Dictionary and not (cb_r as Dictionary).is_empty():
			res = cb_r as Dictionary

	if not bool(res.get("ok", false)):
		set_error(ScreenWords.w("screen.crime.fine_payment_refused", {"error": String(res.get("error", "failed"))}))
		return res

	clear_error()
	_status_message = ScreenWords.w("screen.crime.paid_fine_remaining_bounty", {"paid_cp": int(res.get("paid_cp", pay_amt)), "remaining_bounty_cp": int(res.get("remaining_bounty_cp", 0)), "money": Page.money()})
	command_emitted.emit(player_slot, cmd)
	fine_paid.emit(player_slot, use_juris, pay_amt, res)
	refresh()
	return res


## Submits one of the 6 Court Trial defense verbs (`plead_guilty`, `argue_alibi`, `challenge_witness`,
## `bribe_magistrate`, `invoke_faction_patron`, `demand_ordeal`) via CommandBus (`&"trial_plea"`).
func submit_plea(verb: String, plea_args: Dictionary = {}) -> Dictionary:
	if _session == null or not _session.is_slot_active(player_slot):
		var err := ScreenWords.w("screen.crime.slot_is_not_active_in_ccsession", {"player_slot": player_slot})
		set_error(err)
		return {"ok": false, "error": err}
	if _cached_active_trial.is_empty():
		var err_nt := ScreenWords.w("screen.crime.no_active_court_trial_pending", {"player_slot": player_slot})
		set_error(err_nt)
		return {"ok": false, "error": err_nt}

	var eff_args := plea_args.duplicate(true)
	if verb == "challenge_witness" and not eff_args.has("witness_id"):
		var wits: Array = _cached_active_trial.get("witnesses", [])
		for w_v in wits:
			var w: Dictionary = w_v
			if not bool(w.get("discredited", false)) and not bool(w.get("challenged", false)):
				eff_args["witness_id"] = int(w["witness_id"])
				break
	elif verb == "bribe_magistrate" and not eff_args.has("coin_offered"):
		eff_args["coin_offered"] = maxi(50, int(_cached_active_trial.get("bounty_at_start", 100)) / 2)

	var cmd_args := {"verb": verb, "args": eff_args}
	var cmd: GameCommand = _make_command(&"trial_plea", cmd_args)
	var bus_err: String = _submit_bus_command(cmd)
	if bus_err != "":
		set_error(bus_err)
		return {"ok": false, "error": bus_err, "command": cmd}

	var res: Dictionary = {"ok": true, "verb": verb}
	if apply_local_actions:
		res = _session.trials.submit_defense(player_slot, verb, eff_args)
	if _on_plea_cb.is_valid():
		var cb_r: Variant = _on_plea_cb.call(player_slot, verb, eff_args, res)
		if cb_r is Dictionary and not (cb_r as Dictionary).is_empty():
			res = cb_r as Dictionary

	if not bool(res.get("ok", false)):
		set_error(ScreenWords.w("screen.crime.defense_plea_refused", {"error": String(res.get("error", "failed"))}))
		return res

	clear_error()
	_status_message = String(res.get("note", ScreenWords.w("screen.crime.defense_plea_submitted", {"verb": verb})))
	command_emitted.emit(player_slot, cmd)
	plea_submitted.emit(player_slot, verb, res)
	refresh()
	return res


## Resolves the active Court Trial into a verdict via CommandBus (`&"trial_resolve"`).
func resolve_active_trial() -> Dictionary:
	if _session == null or not _session.is_slot_active(player_slot):
		var err := ScreenWords.w("screen.crime.slot_is_not_active", {"player_slot": player_slot})
		set_error(err)
		return {"ok": false, "error": err}
	if _cached_active_trial.is_empty():
		var err2 := ScreenWords.w("screen.crime.no_active_court_trial_to")
		set_error(err2)
		return {"ok": false, "error": err2}

	var cmd: GameCommand = _make_command(&"trial_resolve", {})
	var bus_err: String = _submit_bus_command(cmd)
	if bus_err != "":
		set_error(bus_err)
		return {"ok": false, "error": bus_err, "command": cmd}

	var res: Dictionary = _session.trials.resolve_trial(player_slot) if apply_local_actions else {"ok": true}
	if _on_resolve_cb.is_valid():
		var cb_r: Variant = _on_resolve_cb.call(player_slot, res)
		if cb_r is Dictionary and not (cb_r as Dictionary).is_empty():
			res = cb_r as Dictionary
	if not bool(res.get("ok", false)):
		set_error(ScreenWords.w("screen.crime.trial_resolution_failed", {"error": String(res.get("error", "failed"))}))
		return res

	clear_error()
	var docket_d: Dictionary = res.get("docket", {}) if (res.get("docket") is Dictionary) else {}
	var verdict_s := String(docket_d.get("verdict", res.get("verdict", "settled")))
	res["verdict"] = verdict_s
	_status_message = ScreenWords.w("screen.crime.verdict_delivered", {"verdict_s": verdict_s.replace("_", " ")})
	command_emitted.emit(player_slot, cmd)
	trial_resolved.emit(player_slot, res)
	refresh()
	return res


## Drops the active disguise for `player_slot` via CommandBus (`&"disguise_clear"`).
func clear_active_disguise() -> Dictionary:
	if _session == null or not _session.is_slot_active(player_slot):
		var err := ScreenWords.w("screen.crime.slot_is_not_active", {"player_slot": player_slot})
		set_error(err)
		return {"ok": false, "error": err}
	if not bool(_cached_disguise.get("active", false)):
		var err2 := ScreenWords.w("screen.crime.no_active_disguise_to_remove")
		set_error(err2)
		return {"ok": false, "error": err2}

	var cmd: GameCommand = _make_command(&"disguise_clear", {})
	var bus_err: String = _submit_bus_command(cmd)
	if bus_err != "":
		set_error(bus_err)
		return {"ok": false, "error": bus_err, "command": cmd}

	var res: Dictionary = _session.disguise.clear_disguise(player_slot) if apply_local_actions else {"ok": true}
	if not bool(res.get("ok", false)):
		set_error(ScreenWords.w("screen.crime.cannot_drop_disguise", {"error": String(res.get("error", "failed"))}))
		return res
	clear_error()
	_status_message = ScreenWords.w("screen.crime.disguise_removed_walking_under")
	command_emitted.emit(player_slot, cmd)
	disguise_cleared.emit(player_slot, res)
	refresh()
	return res


func refresh() -> void:
	_ensure_ui()
	_cached_trial_status = {}
	_cached_bounties.clear()
	_cached_active_trial = {}
	_cached_trial_history.clear()
	_cached_disguise = {}
	_cached_wanted = {}
	_cached_fences.clear()
	_cached_hot_items = 0
	_cached_launder_jobs = 0
	_cached_contracts = 0

	if player_slot < 0:
		set_error(ScreenWords.w("screen.crime.invalid_player_slot", {"player_slot": player_slot}))
		_update_header_text()
		_render_current_view()
		return

	if _session != null and _session.is_slot_active(player_slot):
		# 1. Bounties grouped by jurisdiction from TrialSim
		_cached_trial_status = _session.trials.get_slot_status(player_slot)
		var grouped: Dictionary = {} # juris -> {jurisdiction, bounty_cp, charges, exiled, deeds}
		for c_v in (_session.trials.crimes_by_slot.get(player_slot, []) as Array):
			var c: Dictionary = c_v
			if bool(c.get("resolved", false)):
				continue
			var jid := String(c.get("faction_id", "crown_watch"))
			if not grouped.has(jid):
				grouped[jid] = {
					"jurisdiction": jid,
					"label": jid.replace("_", " ").capitalize(),
					"bounty_cp": 0,
					"charges": 0,
					"exiled": false,
					"deeds": [],
				}
			var row: Dictionary = grouped[jid]
			row["charges"] = int(row["charges"]) + 1
			if bool(c.get("traced", true)):
				row["bounty_cp"] = int(row["bounty_cp"]) + int(c.get("bounty_delta", 0))
			(row["deeds"] as Array).append(String(c.get("deed_kind", ScreenWords.w("screen.crime.offense"))))

		for ex_v in (_cached_trial_status.get("exiled_factions", []) as Array):
			var ex_j := String(ex_v)
			if not grouped.has(ex_j):
				grouped[ex_j] = {
					"jurisdiction": ex_j,
					"label": ex_j.replace("_", " ").capitalize(),
					"bounty_cp": 0,
					"charges": 0,
					"exiled": true,
					"deeds": [],
				}
			else:
				(grouped[ex_j] as Dictionary)["exiled"] = true

		var gkeys: Array = grouped.keys()
		gkeys.sort()
		for gk in gkeys:
			_cached_bounties.append(grouped[gk])
		_cached_bounties.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			if int(a["bounty_cp"]) != int(b["bounty_cp"]):
				return int(a["bounty_cp"]) > int(b["bounty_cp"])
			return String(a["jurisdiction"]) < String(b["jurisdiction"])
		)
		if _selected_jurisdiction == "" or not grouped.has(_selected_jurisdiction):
			_selected_jurisdiction = String(_cached_bounties[0]["jurisdiction"]) if not _cached_bounties.is_empty() else ""

		# 2. Active trial & history
		if _session.trials.active_trials_by_slot.has(player_slot):
			var tr_raw: Dictionary = _session.trials.active_trials_by_slot[player_slot]
			_cached_active_trial = tr_raw.duplicate(true)
			_cached_active_trial["scores"] = _compute_trial_scores(tr_raw)
		for th_v in (_session.trials.trial_history_by_slot.get(player_slot, []) as Array):
			if th_v is Dictionary:
				_cached_trial_history.append((th_v as Dictionary).duplicate(true))

		# 3. Disguise & Wanted notoriety profile
		_cached_disguise = _session.disguise.get_disguise(player_slot)
		_cached_wanted = _session.disguise.get_wanted_profile(player_slot)

		# 4. Underworld Fence standings & contacts
		var skeys: Array = _session.underworld.syndicates_by_id.keys()
		skeys.sort()
		for sk_v in skeys:
			var sid := String(sk_v)
			var syn: Dictionary = _session.underworld.syndicates_by_id[sid]
			var stand := _session.underworld.get_standing(player_slot, sid)
			var ridx := UnderworldSim.rank_of_standing(stand)
			var heat := float(syn.get("heat", 0.0))
			var cap := float(syn.get("lockdown_cap", 0.85))
			_cached_fences.append({
				"syndicate_id": sid,
				"name": String(syn.get("name", sid)),
				"standing": stand,
				"rank_index": ridx,
				"rank_title": String(UnderworldSim.RANK_TITLES[ridx]),
				"heat": heat,
				"locked_down": heat >= cap,
				"fence_rate_pct": int(round(float(syn.get("base_fence_rate", 0.48)) * 100.0)),
			})
		_cached_hot_items += _session.underworld.hot_item_count(player_slot)   # the one inventory's stolen goods too
		_cached_launder_jobs = (_session.underworld.launder_jobs_by_slot.get(player_slot, {}) as Dictionary).size()
		for ct_v in (_session.underworld.contracts_by_slot.get(player_slot, []) as Array):
			if ct_v is Dictionary and String((ct_v as Dictionary).get("status", "")) == "active":
				_cached_contracts += 1

	_update_header_text()
	_render_current_view()


# ------------------------------------------------------------------------------
# Internal helpers & UI rendering
# ------------------------------------------------------------------------------

func _compute_trial_scores(trial: Dictionary) -> Dictionary:
	var witness_total := 0.0
	var direct_n := 0
	var hearsay_n := 0
	for w_v in (trial.get("witnesses", []) as Array):
		var w: Dictionary = w_v
		if bool(w.get("discredited", false)):
			continue
		witness_total += float(w.get("weight", 0.0))
		if int(w.get("hops", 0)) == 0:
			direct_n += 1
		else:
			hearsay_n += 1
	var ev_total := 0.0
	for e_v in (trial.get("evidence", []) as Array):
		ev_total += float((e_v as Dictionary).get("weight", 0.0))
	var j: Dictionary = trial.get("judge", {})
	var j_bias := float(int(j.get("cruel", 0))) * 0.14 + float(int(j.get("lawful", 0))) * 0.08
	var m_mod := -6.0 if String(trial.get("arrest_mode", "arrested")) == "surrender" else 4.0
	var raw_p := float(trial.get("base_charge_score", 0.0)) + witness_total + ev_total + float(trial.get("prosecution_bonus", 0.0)) + j_bias + m_mod
	var def_m := float(trial.get("defense_mitigation", 0.0))
	return {
		"raw_prosecution": snappedf(raw_p, 0.1),
		"defense_mitigation": snappedf(def_m, 0.1),
		"effective_score": snappedf(clampf(raw_p - def_m, 0.0, 140.0), 0.1),
		"direct_eyewitnesses": direct_n,
		"hearsay_witnesses": hearsay_n,
	}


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


func _apply_compact_btn(btn: Button, px_h: int = 6, px_v: int = 3) -> void:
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
	_frame.name = "CrimeStatusFrame"
	_frame.set_anchors_preset(Control.PRESET_FULL_RECT)  # overhaul-ok: fills the hub window's content slot, not the screen
	_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_frame.rotation = 0.0
	add_child(_frame)

	var root_v := VBoxContainer.new()
	root_v.name = "CrimeStatusColumn"
	root_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_theme_constant_override("separation", 5)
	_frame.add_child(root_v)

	var hdr_top := HBoxContainer.new()
	hdr_top.add_theme_constant_override("separation", 8)
	root_v.add_child(hdr_top)

	_eyebrow_lbl = Label.new()
	_eyebrow_lbl.name = "CrimeEyebrow"
	_eyebrow_lbl.theme_type_variation = "SectionLabel"
	_eyebrow_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_eyebrow_lbl.clip_text = true
	hdr_top.add_child(_eyebrow_lbl)

	_slot_badge_lbl = Label.new()
	_slot_badge_lbl.name = "CrimeSlotBadge"
	_slot_badge_lbl.theme_type_variation = "SectionLabel"
	_slot_badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hdr_top.add_child(_slot_badge_lbl)

	_title_lbl = Label.new()
	_title_lbl.name = "CrimeTitle"
	_title_lbl.theme_type_variation = "TitleLabel"
	_title_lbl.text = tr_key("screen.crime.title")
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.clip_text = true
	root_v.add_child(_title_lbl)

	var tab_row := Page.WordRow.new()
	tab_row.name = "CrimeTabRow"
	tab_row.separation = 4
	tab_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_v.add_child(tab_row)

	for tid: StringName in TAB_ORDER:
		var tb := Button.new()
		tb.name = "Tab_%s" % String(tid)
		tb.text = tr_key("screen.crime.tab_" + String(tid))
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
	spread.name = "CrimeSpread"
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
	_left_list.add_theme_constant_override("separation", 3)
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
	Page.set_empty_art(_right_box, "menu_gilt/wax_seal", tr_key("screen.crime.break_the_law_where_you_are"), false, 88.0)
	_right_box.add_theme_constant_override("separation", 2)
	_right_scroll.add_child(_right_box)


func _update_header_text() -> void:
	if not _ui_built:
		return
	var people: String = String(active_spec.get("display_name", active_skin_id))
	_eyebrow_lbl.text = ScreenWords.w("screen.crime.eyebrow", {"people": people})
	var w_tag := ScreenWords.w("screen.crime.wanted") if is_wanted() else ScreenWords.w("screen.crime.clear")
	_slot_badge_lbl.text = ScreenWords.w("screen.crime.badge", {"standing": w_tag, "amount": get_total_bounty_cp()})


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
		_apply_compact_btn(tb, 5, 2)

	_clear_container(_left_list)
	_clear_container(_right_box)

	if _session == null or not _session.is_slot_active(player_slot):
		_left_sec_lbl.text = tr_key("screen.crime.sec_left")
		_left_list.add_child(Page.empty_state(_make_small_label(tr_key("screen.crime.no_court_has_your_name_on_its"), "SubtitleLabel")))
		_right_box.add_child(Page.empty_state(_make_small_label(tr_key("empty.crime_no_trial"), "SubtitleLabel")))
		return

	match _active_tab:
		&"overview":
			_render_overview_tab()
		&"bounties":
			_render_bounties_tab()
		&"disguise":
			_render_disguise_tab()
		&"underworld":
			_render_underworld_tab()
		&"docket":
			_render_docket_tab()


func _render_overview_tab() -> void:
	_left_sec_lbl.text = tr_key("screen.crime.sec_left")

	# 1. Bounties by jurisdiction
	if _cached_bounties.is_empty():
		_left_list.add_child(_make_small_label(tr_key("empty.crime_clean_writ"), "SubtitleLabel", -2))
	else:
		for b: Dictionary in _cached_bounties.slice(0, mini(3, _cached_bounties.size())):
			var ex_s := ScreenWords.w("screen.crime.exiled") if bool(b["exiled"]) else ""
			_left_list.add_child(_make_small_label(
				ScreenWords.w("screen.crime.chg", {"label": String(b["label"]), "bounty_cp": int(b["bounty_cp"]), "charges": int(b["charges"]), "ex_s": ex_s, "money": Page.money()}),
				"", -2
			))
		var brow := HBoxContainer.new()
		brow.name = "BountyActionRow"
		brow.add_theme_constant_override("separation", 4)
		_left_list.add_child(brow)
		var pbtn := Button.new()
		pbtn.name = "PayFineBtn"
		pbtn.text = ScreenWords.w("screen.crime.cp", {"tr_key": tr_key("screen.crime.btn_pay_fine"), "get_total_bounty_cp": int(get_total_bounty_cp())})
		pbtn.theme_type_variation = "PrimaryButton"
		pbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_apply_compact_btn(pbtn, 5, 2)
		pbtn.pressed.connect(pay_fine.bind(-1, ""))
		brow.add_child(pbtn)
		if bool(_cached_disguise.get("active", false)):
			var cbtn := Button.new()
			cbtn.name = "DropCoverBtn"
			cbtn.text = tr_key("screen.crime.btn_drop_cover")
			cbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_apply_compact_btn(cbtn, 5, 2)
			cbtn.pressed.connect(clear_active_disguise)
			brow.add_child(cbtn)

	var sep_l := HSeparator.new()
	sep_l.add_theme_constant_override("separation", 4)
	_left_list.add_child(sep_l)

	# 2. Disguise Cover & Heat Gauge
	var d_act := bool(_cached_disguise.get("active", false))
	var d_blown := bool(_cached_disguise.get("blown", false))
	var d_int := int(round(float(_cached_disguise.get("integrity", 0.0)) * 100.0))
	if not d_act:
		_left_list.add_child(_make_small_label(tr_key("empty.crime_no_disguise"), "SubtitleLabel", -2))
	else:
		var cov_s := ScreenWords.w("screen.crime.cover_blown") if d_blown else ScreenWords.w("screen.crime.cover_held")
		_left_list.add_child(_make_small_label(
			ScreenWords.w("screen.crime.dressed_as_in_a_hundred", {"garb_faction": String(_cached_disguise.get("garb_faction", "")).replace("_", " ").capitalize(), "garb_role": String(_cached_disguise.get("garb_role", "")).capitalize(), "cov_s": cov_s, "d_int": d_int}), "", -2
		))
		_left_list.add_child(_make_bar(float(d_int), 100.0))

	var heat_pct := int(round(get_heat_ratio() * 100.0))
	var ew_n := (_cached_wanted.get("eyewitness_ids", []) as Array).size()
	var heat_word := ScreenWords.w("screen.crime.hunting_you") if heat_pct >= 60 else (ScreenWords.w("screen.crime.asking_after_you") if heat_pct >= 25 else ScreenWords.w("screen.crime.not_looking"))
	_left_list.add_child(_make_small_label(
		ScreenWords.w("screen.crime.the_watch_is", {"heat_word": heat_word, "ew_n": ScreenWords.w("screen.crime.and_saw_you", {"ew_n": int(ew_n)}) if ew_n > 0 else ""}), "SubtitleLabel", -2
	))
	_left_list.add_child(_make_bar(float(heat_pct), 100.0))

	# Right panel: Pending Trial Docket + Underworld Fences
	var r_hdr := Label.new()
	r_hdr.theme_type_variation = "SectionLabel"
	r_hdr.text = tr_key("screen.crime.sec_right")
	_right_box.add_child(r_hdr)

	if _cached_active_trial.is_empty():
		_right_box.add_child(Page.empty_state(_make_small_label(tr_key("empty.crime_no_trial"), "SubtitleLabel", -2)))
	else:
		var j: Dictionary = _cached_active_trial.get("judge", {})
		var sc: Dictionary = _cached_active_trial.get("scores", {})
		_right_box.add_child(_make_small_label(
			ScreenWords.w("screen.crime.trial", {"trial_id": int(_cached_active_trial["trial_id"]), "name": String(j.get("name", ScreenWords.w("screen.crime.magistrate"))), "jurisdiction": String(_cached_active_trial["jurisdiction"]).replace("_", " ").capitalize()}), "", -2
		))
		_right_box.add_child(_make_small_label(
			ScreenWords.w("screen.crime.against_you_for_you_saw_it", {"raw_prosecution": "%.1f" % [float(sc.get("raw_prosecution", 0.0))], "defense_mitigation": "%.1f" % [float(sc.get("defense_mitigation", 0.0))], "direct_eyewitnesses": int(sc.get("direct_eyewitnesses", 0)), "hearsay_witnesses": int(sc.get("hearsay_witnesses", 0))}), "SubtitleLabel", -2
		))
		var prow := HBoxContainer.new()
		prow.name = "TrialPleaRow"
		prow.add_theme_constant_override("separation", 3)
		_right_box.add_child(prow)
		var short_pleas := [["plead_guilty", ScreenWords.w("screen.crime.guilty")], ["argue_alibi", ScreenWords.w("screen.crime.alibi")], ["challenge_witness", ScreenWords.w("screen.crime.challenge")]]
		for sp: Array in short_pleas:
			var vb_id := String(sp[0])
			var pb := Button.new()
			pb.name = "Plea_%s" % vb_id
			pb.text = String(sp[1])
			pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_apply_compact_btn(pb, 4, 2)
			pb.pressed.connect(submit_plea.bind(vb_id))
			prow.add_child(pb)
		var rb := Button.new()
		rb.name = "ResolveTrialBtn"
		rb.text = ScreenWords.w("screen.crime.verdict")
		rb.theme_type_variation = "PrimaryButton"
		rb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_apply_compact_btn(rb, 4, 2)
		rb.pressed.connect(resolve_active_trial)
		prow.add_child(rb)

	var sep_r := HSeparator.new()
	sep_r.add_theme_constant_override("separation", 4)
	_right_box.add_child(sep_r)

	if _cached_fences.is_empty():
		_right_box.add_child(Page.empty_state(_make_small_label(tr_key("empty.crime_no_fences"), "SubtitleLabel", -2)))
	else:
		for f: Dictionary in _cached_fences:
			var lock_s := ScreenWords.w("screen.crime.lockdown") if bool(f["locked_down"]) else ScreenWords.w("screen.crime.open")
			_right_box.add_child(_make_small_label(
				ScreenWords.w("screen.crime.your_standing_there_of_100", {"name": String(f["name"]), "rank_title": String(f["rank_title"]), "standing": int(f["standing"]), "heat": int(round(float(f["heat"]) * 100.0)), "lock_s": lock_s}), "", -2
			))
		var dealings := PackedStringArray()
		for part: Array in [[_cached_hot_items, ScreenWords.w("screen.crime.d_stolen_things_on_you")], [_cached_launder_jobs, ScreenWords.w("screen.crime.d_being_passed_on")], [_cached_contracts, ScreenWords.w("screen.crime.d_jobs_taken")]]:
			if int(part[0]) > 0:
				dealings.append(ScreenWords.put(String(part[1]), [int(part[0])]))
		_right_box.add_child(_make_small_label(". ".join(dealings) + "." if not dealings.is_empty() else ScreenWords.w("screen.crime.you_have_no_dealings_with_them"), "SubtitleLabel", -2))


func _render_bounties_tab() -> void:
	_left_sec_lbl.text = ScreenWords.w("screen.crime.active_bounties_by_jurisdiction")
	if _cached_bounties.is_empty():
		_left_list.add_child(Page.empty_state(_make_small_label(tr_key("empty.crime_clean_writ"), "SubtitleLabel")))
	else:
		for b: Dictionary in _cached_bounties:
			_left_list.add_child(_make_small_label(
				ScreenWords.w("screen.crime.active_charges", {"label": String(b["label"]), "bounty_cp": int(b["bounty_cp"]), "charges": int(b["charges"]), "money": Page.money()}), "", -1
			))
			var deeds_s := ", ".join(b["deeds"] as Array)
			if deeds_s != "":
				_left_list.add_child(_make_small_label(ScreenWords.w("screen.crime.charges") + deeds_s, "SubtitleLabel", -2))

	var hdr := Label.new()
	hdr.theme_type_variation = "SectionLabel"
	hdr.text = ScreenWords.w("screen.crime.settlement_status")
	_right_box.add_child(hdr)
	_right_box.add_child(_make_small_label(
		ScreenWords.w("screen.crime.total_bounty_coin_gaol_days_rep", {"get_total_bounty_cp": int(get_total_bounty_cp()), "coin_cp": int(_cached_trial_status.get("coin_cp", 0)), "gaol_days_served": int(_cached_trial_status.get("gaol_days_served", 0)), "reputation": "%+d" % [int(_cached_trial_status.get("reputation", 0))], "money": Page.money()}), "", -1
	))
	var pbtn := Button.new()
	pbtn.text = tr_key("screen.crime.btn_pay_fine")
	pbtn.theme_type_variation = "PrimaryButton"
	_apply_compact_btn(pbtn, 8, 3)
	pbtn.pressed.connect(pay_fine.bind(-1, ""))
	_right_box.add_child(pbtn)


func _render_disguise_tab() -> void:
	_left_sec_lbl.text = ScreenWords.w("screen.crime.disguise_cover_recognition")
	var d_act := bool(_cached_disguise.get("active", false))
	if not d_act:
		_left_list.add_child(Page.empty_state(_make_small_label(tr_key("empty.crime_no_disguise"), "SubtitleLabel")))
	else:
		_left_list.add_child(_make_small_label(
			ScreenWords.w("screen.crime.garb", {"garb_role": String(_cached_disguise.get("garb_role", "")).capitalize(), "garb_faction": String(_cached_disguise.get("garb_faction", "")).replace("_", " ").capitalize(), "garb_culture": String(_cached_disguise.get("garb_culture", "")).capitalize()}), "", -1
		))
		_left_list.add_child(_make_small_label(
			ScreenWords.w("screen.crime.integrity_hood_cover_badge", {"integrity": int(round(float(_cached_disguise.get("integrity", 0.0)) * 100.0)), "hood_mask_cover": int(round(float(_cached_disguise.get("hood_mask_cover", 0.0)) * 100.0)), "badge_kind": String(_cached_disguise.get("badge_kind", "none")).capitalize(), "badge_quality": int(round(float(_cached_disguise.get("badge_quality", 0.0)) * 100.0)), "blown": "YES" if bool(_cached_disguise.get("blown", false)) else "NO"}), "SubtitleLabel", -2
		))
	var hdr := Label.new()
	hdr.theme_type_variation = "SectionLabel"
	hdr.text = ScreenWords.w("screen.crime.how_badly_you_are_wanted")
	_right_box.add_child(hdr)
	_right_box.add_child(_make_small_label(
		ScreenWords.w("screen.crime.notoriety_contraband", {"notoriety": int(round(float(_cached_wanted.get("notoriety", 0.0)) * 100.0)), "contraband_count": int(_cached_wanted.get("contraband_count", 0)), "eyewitness_ids": int((_cached_wanted.get("eyewitness_ids", []) as Array).size())}), "", -1
	))
	var cbtn := Button.new()
	cbtn.text = tr_key("screen.crime.btn_drop_cover")
	_apply_compact_btn(cbtn, 8, 3)
	cbtn.pressed.connect(clear_active_disguise)
	_right_box.add_child(cbtn)


func _render_underworld_tab() -> void:
	_left_sec_lbl.text = ScreenWords.w("screen.crime.underworld_fences_contacts")
	for f: Dictionary in _cached_fences:
		_left_list.add_child(_make_small_label(
			ScreenWords.w("screen.crime.n_100_fence_rate", {"name": String(f["name"]), "rank_title": String(f["rank_title"]), "standing": int(f["standing"]), "fence_rate_pct": int(f["fence_rate_pct"])}), "", -1
		))
		_left_list.add_child(_make_bar(float(int(f["standing"])), 100.0))

	var hdr := Label.new()
	hdr.theme_type_variation = "SectionLabel"
	hdr.text = ScreenWords.w("screen.crime.contraband_laundering")
	_right_box.add_child(hdr)
	_right_box.add_child(_make_small_label(
		ScreenWords.w("screen.crime.hot_stolen_goods_active", {"cached_hot_items": _cached_hot_items, "cached_launder_jobs": _cached_launder_jobs, "cached_contracts": _cached_contracts}), "", -1
	))


func _render_docket_tab() -> void:
	_left_sec_lbl.text = ScreenWords.w("screen.crime.court_trial_docket_witnesses")
	if _cached_active_trial.is_empty():
		_left_list.add_child(Page.empty_state(_make_small_label(tr_key("empty.crime_no_trial"), "SubtitleLabel")))
		if _cached_trial_history.is_empty():
			_right_box.add_child(Page.empty_state(_make_small_label(tr_key("screen.crime.no_trial_of_yours_has_yet_been"), "SubtitleLabel")))
		else:
			_right_box.add_child(_make_small_label(ScreenWords.put(tr_key("screen.crime.past_trials_settled_d"), [_cached_trial_history.size()]), "SubtitleLabel"))
		return
	var j: Dictionary = _cached_active_trial.get("judge", {})
	_left_list.add_child(_make_small_label(
		ScreenWords.w("screen.crime.magistrate_honest_greedy_cruel", {"name": String(j.get("name", ScreenWords.w("screen.crime.magistrate"))), "culture_id": String(j.get("culture_id", "")), "honest": "%+d" % [int(j.get("honest", 0))], "greedy": "%+d" % [int(j.get("greedy", 0))], "cruel": "%+d" % [int(j.get("cruel", 0))]}), "", -2
	))
	for w_v in (_cached_active_trial.get("witnesses", []) as Array):
		var w: Dictionary = w_v
		var kind_s := ScreenWords.w("screen.crime.direct_eyewitness") if int(w.get("hops", 0)) == 0 else ScreenWords.w("screen.crime.hearsay_hops", {"hops": int(w.get("hops", 0))})
		var dis_s := ScreenWords.w("screen.crime.discredited") if bool(w.get("discredited", false)) else ""
		_left_list.add_child(_make_small_label(
			ScreenWords.w("screen.crime.wt", {"name": String(w.get("name", ScreenWords.w("screen.crime.witness"))), "kind_s": kind_s, "weight": "%.1f" % [float(w.get("weight", 0.0))], "dis_s": dis_s}),
			"SubtitleLabel", -2
		))

	var hdr := Label.new()
	hdr.theme_type_variation = "SectionLabel"
	hdr.text = ScreenWords.w("screen.crime.defense_verbs_verdict")
	_right_box.add_child(hdr)
	for vb_id: String in TrialSim.VALID_DEFENSE_VERBS:
		var pb := Button.new()
		pb.text = ScreenWords.w(DEFENSE_LABELS.get(vb_id, vb_id.to_upper()))
		_apply_compact_btn(pb, 6, 2)
		pb.pressed.connect(submit_plea.bind(vb_id))
		_right_box.add_child(pb)
	var rb := Button.new()
	rb.text = tr_key("screen.crime.btn_resolve")
	rb.theme_type_variation = "PrimaryButton"
	_apply_compact_btn(rb, 8, 3)
	rb.pressed.connect(resolve_active_trial)
	_right_box.add_child(rb)


## The theme the page's own widgets copy styles from: the page theme inside the hub, else the culture skin.
func _ui_theme() -> Theme:
	return _page_theme if _page_theme != null else active_theme
