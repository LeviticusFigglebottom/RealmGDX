class_name CharacterScreen
extends Control
## M7 Character, Weapon Mastery, Faction Ranks & Personal Honours Screen
## (docs/UI_STYLE.md §1–§4, docs/UI_SCREENS.md §4.7).
##
## Driven live by:
##   - ProgressionWorld (`WeaponSkills` + `FactionLedger`) for `player_slot: int`
##   - Optional `CommandBus` (`&"promote_rank"`, `&"invoke_rank_verb"`) + callbacks
##   - Optional external personal honours list (e.g. from Chronicle deeds/titles)
##
## Strictly MULTIPLAYER_READY: bound explicitly to `player_slot: int` with ZERO player singletons.
## Culture-Skin Rule: layout skeleton and tab order never change across skins;
## only UiSkin theme (player origin culture or dark-place override) changes.

signal skill_selected(player_slot: int, family_id: String)
signal faction_selected(player_slot: int, faction_id: String)
signal promotion_requested(player_slot: int, faction_id: String, result: Dictionary)
signal rank_verb_invoked(player_slot: int, faction_id: String, verb_id: String, result: Dictionary)
## A place of his is to be shown on the map.
signal place_asked(player_slot: int, site: int)
signal leaf_turned
signal command_emitted(player_slot: int, cmd: GameCommand)

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const Page := preload("res://ui/screens/hub_page.gd")
const PlayerWords := preload("res://ui/kit/player_words.gd")
const HeroPageModel := preload("res://ui/models/hero_page_model.gd")
const PaperDollT := preload("res://ui/items/paper_doll.gd")
const SavePicture := preload("res://core/save_picture.gd")
const SkinLib := preload("res://ui/ui_skin.gd")

## One row of leaves: he himself, what he can do, how he is seen. What had leaves of its own before is read on these (select_tab takes the
## old names): what grows stands with the skills, factions and honours with his standing.
const TAB_ORDER: Array[StringName] = [&"overview", &"skills", &"standing"]
const WAS_TAB := {&"growth": &"skills", &"factions": &"standing", &"honours": &"standing"}
const ILL_INK := Color("#f0b8a2")      # theme-lint: ok (a warning that can be read on every dark page, whatever the theme)

const FAMILY_LABELS := {
	"blade": "screen.character.family_blade",
	"short": "screen.character.family_short",
	"heavy": "screen.character.family_heavy",
	"polearm": "screen.character.family_polearm",
	"ranged": "screen.character.family_ranged",
	"unarmed": "screen.character.family_unarmed",
}

const TIER_BADGES := {
	"grandmaster": "screen.character.tier_grandmaster",
	"master": "screen.character.tier_master",
	"journeyman": "screen.character.tier_journeyman",
	"apprentice": "screen.character.tier_apprentice",
	"novice": "screen.character.tier_novice",
}

var player_slot: int = 0
var actor_id: int = 0
var origin_culture: String = "clanfolk"
var is_dark_place: bool = false
var is_rot_site: bool = false
var text_scale: float = 1.0
var viewport_h_override: int = 0
var apply_local_actions: bool = true

var active_skin_id: String = "clanfolk"
var active_rot_ground: bool = false
var active_theme: Theme = null
## Set by the hub window (PlayerScreensHost): the realm material of its page ground, and whether this page wears
## its culture skin instead. Alone (tests, tools) both are unset and the page wears its culture skin as before.
var page_material: String = ""
var page_culture_skin: bool = false
var _page_theme: Theme = null
var active_spec: Dictionary = {}

var _prog: ProgressionWorld = null
## Cloud SK: () -> SkillTreeModel of this player (the host sets it before bind); without it the growth page says so.
var skill_trees_fn: Callable = Callable()
## Cloud SK: () -> CharacterSheetModel of this player (set as skill_trees_fn is); without it the overview has no words on him.
var sheet_fn: Callable = Callable()
var _command_bus: CommandBus = null
var _seq_provider: Callable = Callable()
var _on_promote_cb: Callable = Callable()
var _extra_honours: Array[Dictionary] = []
var _local_seq: int = 0

var _active_tab: StringName = &"overview"
var _selected_family: String = "blade"
var _selected_faction: String = ""
var _selected_skill := ""            # cloud SK: the skill whose tree the Skills section shows
var _folds := {}                     # "skill:tier" -> bool, tiers the player opened or shut himself
var _error_message: String = ""
var _status_message: String = ""
var _all_rights := false             # everything his rank opens is unfolded, and what a higher one would
var _hall_word := ""                 # what the hall asks, said on this page when a higher rank is asked for here

var _cached_display_name: String = ""
var _cached_skills: Array[Dictionary] = []
var _cached_factions: Array[Dictionary] = []
var _cached_honours: Array[Dictionary] = []

var gear: PlayerGear = null          # what he wears, for the figure
var _tab_row: Control
var _you: HBoxContainer              # the first leaf: the figure, and beside him what he is, has and does best
var _doll: PaperDoll
var _you_scroll: ScrollContainer
var _you_box: VBoxContainer
var _waits_btn: Button
var _spread: HBoxContainer
var _selected_person := 0
var _all_yours := false              # every holding in its group, not the five that matter most
var _untried := false                # the skills he has not begun are unfolded

var _ui_built: bool = false
var _frame: PanelContainer
var _eyebrow_lbl: Label
var _slot_badge_lbl: Label
var _title_lbl: Label
var _tab_buttons: Dictionary = {}        # StringName -> Button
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
	name = "CharacterScreen"
	rotation = 0.0
	_ensure_ui()
	apply_skin(origin_culture, is_dark_place, is_rot_site)
	refresh()


func bind(
	p_player_slot: int,
	p_prog: ProgressionWorld,
	p_origin_culture: String = "clanfolk",
	p_dark_place: bool = false,
	p_rot_site: bool = false,
	p_command_bus: CommandBus = null,
	p_actor_id: int = 0,
	p_extra_honours: Array = [],
	p_on_promote_cb: Callable = Callable(),
	p_seq_provider: Callable = Callable()
) -> void:
	player_slot = p_player_slot
	_prog = p_prog
	_command_bus = p_command_bus
	_on_promote_cb = p_on_promote_cb
	_seq_provider = p_seq_provider
	actor_id = p_actor_id
	if actor_id == 0 and _command_bus != null and _command_bus.slots != null and _command_bus.slots.is_active(player_slot):
		actor_id = _command_bus.slots.person_of(player_slot)
	_extra_honours.clear()
	for h_v in p_extra_honours:
		if h_v is Dictionary:
			_extra_honours.append((h_v as Dictionary).duplicate(true))
	origin_culture = p_origin_culture.strip_edges() if p_origin_culture.strip_edges() != "" else "clanfolk"
	is_dark_place = p_dark_place
	is_rot_site = p_rot_site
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


func get_selected_family() -> String:
	return _selected_family


func get_selected_faction() -> String:
	return _selected_faction


func get_weapon_skills_summary() -> Array[Dictionary]:
	return _cached_skills.duplicate(true)


func get_factions_summary() -> Array[Dictionary]:
	return _cached_factions.duplicate(true)


func get_personal_honours() -> Array[Dictionary]:
	return _cached_honours.duplicate(true)


func get_unlocked_perk_ids(family_id: String = "") -> Array[String]:
	var out: Array[String] = []
	for s: Dictionary in _cached_skills:
		if family_id != "" and String(s["family"]) != family_id:
			continue
		for pid_v in (s.get("unlocked_perks", []) as Array):
			out.append(String(pid_v))
	return out


func apply_skin(
	culture_id: String,
	p_dark_place: bool = false,
	p_rot_site: bool = false,
	p_text_scale: float = -1.0,
	p_viewport_h: int = 0
) -> String:
	_ensure_ui()
	origin_culture = culture_id.strip_edges() if culture_id.strip_edges() != "" else "clanfolk"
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
	tab_id = WAS_TAB.get(tab_id, tab_id)
	if not (tab_id in TAB_ORDER):
		set_error(ScreenWords.w("screen.character.unknown_character_section", {"tab_id": String(tab_id)}))
		return false
	_active_tab = tab_id
	clear_error()
	_render_current_view()
	return true


func select_family(family_id: String) -> bool:
	if not (family_id in WeaponSkills.CANONICAL_FAMILIES):
		set_error(ScreenWords.w("screen.character.unknown_weapon_family", {"family_id": family_id}))
		return false
	_selected_family = family_id
	clear_error()
	_render_current_view()
	skill_selected.emit(player_slot, family_id)
	return true


func select_faction(faction_id: String) -> bool:
	for f: Dictionary in _cached_factions:
		if String(f["faction_id"]) == faction_id:
			_selected_faction = faction_id
			_selected_person = 0
			clear_error()
			_render_current_view()
			faction_selected.emit(player_slot, faction_id)
			return true
	set_error(ScreenWords.w("screen.character.unknown_faction", {"faction_id": faction_id}))
	return false


## Requests promotion in `faction_id` for `player_slot`, emitting `&"promote_rank"` on CommandBus.
func request_promote_rank(faction_id: String = "") -> Dictionary:
	if _prog == null or not _prog.has_slot(player_slot):
		var err := ScreenWords.w("screen.character.character_slot_is_not_bound_to", {"player_slot": player_slot})
		set_error(err)
		return {"ok": false, "error": err}
	var fid: String = faction_id if faction_id != "" else _selected_faction
	if fid == "" or not _prog.faction_ledger.factions.has(fid):
		var err2 := ScreenWords.w("screen.character.select_a_valid_faction_to")
		set_error(err2)
		return {"ok": false, "error": err2}

	# Cloud X rank: in the walked valley rank is given at the realm's hall, with its oath and dues; the page says where.
	if _prog.faction_ledger.hall_fn.is_valid():
		var said: Dictionary = _prog.faction_ledger.hall_fn.call(player_slot, fid)
		clear_error()
		_hall_word = String(said.get("text", ""))
		_render_current_view()
		return said

	var args := {"faction": fid, "step_all": false}
	var cmd: GameCommand = _make_command(&"promote_rank", args)
	var bus_err: String = _submit_bus_command(cmd)
	if bus_err != "":
		set_error(bus_err)
		return {"ok": false, "error": bus_err, "command": cmd}

	var res: Dictionary = {"ok": true, "faction_id": fid}
	if apply_local_actions:
		res = _prog.faction_ledger.promote_rank(player_slot, fid, false, _prog.current_tick)
	if _on_promote_cb.is_valid():
		var cb_r: Variant = _on_promote_cb.call(player_slot, fid, res)
		if cb_r is Dictionary and not (cb_r as Dictionary).is_empty():
			res = cb_r as Dictionary

	if not bool(res.get("ok", false)):
		var msg := _humanize_promote_error(res)
		set_error(msg)
		return res

	clear_error()
	_status_message = ScreenWords.w("screen.character.promoted_to_in", {"rank_id": String(res.get("rank_id", "")).capitalize(), "faction_name": _faction_name(fid)})
	command_emitted.emit(player_slot, cmd)
	promotion_requested.emit(player_slot, fid, res)
	refresh()
	return res


## Invokes a rank verb on `faction_id` for `player_slot`, routing `&"invoke_rank_verb"` via CommandBus.
func invoke_faction_verb(faction_id: String, verb_id: String, verb_args: Dictionary = {}) -> Dictionary:
	if _prog == null or not _prog.has_slot(player_slot):
		var err := ScreenWords.w("screen.character.character_slot_is_not_bound", {"player_slot": player_slot})
		set_error(err)
		return {"ok": false, "error": err}
	var args := {"faction": faction_id, "verb": verb_id, "args": verb_args.duplicate(true)}
	var cmd: GameCommand = _make_command(&"invoke_rank_verb", args)
	var bus_err: String = _submit_bus_command(cmd)
	if bus_err != "":
		set_error(bus_err)
		return {"ok": false, "error": bus_err, "command": cmd}

	var res: Dictionary = _prog.faction_ledger.invoke_rank_verb(player_slot, faction_id, verb_id, verb_args)
	if not bool(res.get("ok", false)):
		set_error(ScreenWords.w("screen.character.verb_refused", {"verb_id": verb_id, "error": String(res.get("error", "blocked"))}))
		return res

	clear_error()
	_status_message = String(res.get("outcome", ScreenWords.w("screen.character.invoked", {"verb_id": verb_id})))
	command_emitted.emit(player_slot, cmd)
	rank_verb_invoked.emit(player_slot, faction_id, verb_id, res)
	refresh()
	return res


func refresh() -> void:
	_ensure_ui()
	_cached_skills.clear()
	_cached_factions.clear()
	_cached_honours.clear()
	_cached_display_name = PlayerWords.name_for(player_slot)

	if player_slot < 0:
		set_error(ScreenWords.w("screen.character.invalid_player_slot", {"player_slot": player_slot}))
		_update_header_text()
		_render_current_view()
		return

	if _prog != null and _prog.has_slot(player_slot):
		var slot_dict: Dictionary = _prog.to_dict(player_slot)
		var meta: Dictionary = slot_dict.get("meta", {})
		_cached_display_name = PlayerWords.name_for(player_slot, String(meta.get("display_name", "")))

		# 1. Weapon Skills across all 6 canonical families
		var ws: WeaponSkills = _prog.weapon_skills
		for fam: String in WeaponSkills.CANONICAL_FAMILIES:
			var sk: Dictionary = ws.get_skill(player_slot, fam)
			if sk.is_empty():
				continue
			var perk_rows: Array[Dictionary] = []
			var unlocked_arr: Array = sk.get("unlocked_perks", [])
			for pd_v in (ws.perks_by_family.get(fam, []) as Array):
				var pd: Dictionary = pd_v
				var pid := String(pd.get("id", ""))
				var req_lvl := ws.milestone_threshold(int(pd.get("base_threshold", 25)))
				perk_rows.append({
					"id": pid,
					"display_name": String(pd.get("display_name", pid)),
					"verb": String(pd.get("verb", "")),
					"required_level": req_lvl,
					"unlocked": unlocked_arr.has(pid),
					"mods": (pd.get("mods", {}) as Dictionary).duplicate(true),
				})
			_cached_skills.append({
				"family": fam,
				"label": ScreenWords.w(FAMILY_LABELS.get(fam, fam.capitalize())),
				"level": int(sk.get("level", 0)),
				"xp": int(sk.get("xp", 0)),
				"xp_in_level": int(sk.get("xp_in_level", 0)),
				"xp_to_next": int(sk.get("xp_to_next", 20)),
				"rank_tier": String(sk.get("rank_tier", "novice")),
				"tier_badge": ScreenWords.w(TIER_BADGES.get(String(sk.get("rank_tier", "novice")), "screen.character.tier_novice")),
				"unlocked_perks": unlocked_arr.duplicate(),
				"perks": perk_rows,
				"live_uses": int(sk.get("live_uses", 0)),
				"dummy_uses": int(sk.get("dummy_uses", 0)),
				"combat_modifiers": (sk.get("combat_modifiers", {}) as Dictionary).duplicate(true),
			})

		# 2. Faction Ranks & Standings from FactionLedger
		var fl: FactionLedger = _prog.faction_ledger
		var fkeys: Array = fl.factions.keys()
		fkeys.sort()
		for fk_v in fkeys:
			var fid := String(fk_v)
			var fdef: Dictionary = fl.factions[fid]
			var rep: Dictionary = fl.get_faction_rep(player_slot, fid)
			if rep.is_empty():
				continue
			var ridx := int(rep.get("rank_index", 0))
			var rank_def: Dictionary = FactionLedger.RANK_LADDER[clampi(ridx, 0, FactionLedger.RANK_LADDER.size() - 1)]
			var next_def: Dictionary = FactionLedger.RANK_LADDER[ridx + 1] if ridx + 1 < FactionLedger.RANK_LADDER.size() else {}
			var unlocked_verbs: Array[String] = fl.get_unlocked_rank_verbs(player_slot, fid)
			var can_promote := false
			if not next_def.is_empty():
				var standing_ok := int(rep["standing"]) >= int(next_def["min_standing"])
				var trust_ok := int(rep["trust"]) >= int(next_def["min_trust"])
				var deeds_ok := int(rep["positive_deeds"]) >= int(next_def["min_deeds"])
				var infamy_ok := (not bool(fdef.get("lawful", true))) or (int(rep["infamy"]) <= int(fdef.get("max_infamy_for_rank", 350)))
				can_promote = standing_ok and trust_ok and deeds_ok and infamy_ok
			_cached_factions.append({
				"faction_id": fid,
				"name": String(fdef.get("name", fid)),
				"kind": String(fdef.get("kind", "realm")),
				"lawful": bool(fdef.get("lawful", true)),
				"rank_index": ridx,
				"rank_id": String(rep.get("rank_id", "outsider")),
				"rank_label": String(rank_def.get("label", ScreenWords.w("screen.character.outsider"))),
				"standing": int(rep.get("standing", 0)),
				"trust": int(rep.get("trust", 0)),
				"fame": int(rep.get("fame", 0)),
				"infamy": int(rep.get("infamy", 0)),
				"positive_deeds": int(rep.get("positive_deeds", 0)),
				"negative_deeds": int(rep.get("negative_deeds", 0)),
				"unlocked_verbs": unlocked_verbs,
				"next_rank": next_def.duplicate(true),
				"can_promote": can_promote,
			})
		_cached_factions.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			if int(a["rank_index"]) != int(b["rank_index"]):
				return int(a["rank_index"]) > int(b["rank_index"])
			if int(a["standing"]) != int(b["standing"]):
				return int(a["standing"]) > int(b["standing"])
			return String(a["faction_id"]) < String(b["faction_id"])
		)
		if _selected_faction == "" or not fl.factions.has(_selected_faction):
			_selected_faction = String(_cached_factions[0]["faction_id"]) if not _cached_factions.is_empty() else ""

		# 3. Personal Honours (earned from weapon mastery tiers, faction offices, deeds & extra honours)
		for sk_d: Dictionary in _cached_skills:
			var lvl := int(sk_d["level"])
			var tier := String(sk_d["rank_tier"])
			if lvl >= 25:
				_cached_honours.append({
					"kind": "mastery",
					"glyph": "★" if lvl >= 75 else "◆",
					"title": ScreenWords.w("screen.character.of_lv", {"tier": tier.capitalize(), "label": String(sk_d["label"]), "lvl": lvl}),
					"detail": ScreenWords.w("screen.character.technique_unlocked_across_live", {"unlocked_perks": int((sk_d["unlocked_perks"] as Array).size()), "unlocked_perks2": "" if (sk_d["unlocked_perks"] as Array).size() == 1 else "s", "live_uses": int(sk_d["live_uses"])}),
				})
		for fd_d: Dictionary in _cached_factions:
			if int(fd_d["rank_index"]) >= 1:
				_cached_honours.append({
					"kind": "office",
					"glyph": "✦",
					"title": "%s · %s" % [String(fd_d["rank_label"]), String(fd_d["name"])],
					"detail": ScreenWords.w("screen.character.standing_trust_fame", {"standing": "%+d" % [int(fd_d["standing"])], "trust": "%+d" % [int(fd_d["trust"])], "fame": int(fd_d["fame"])}),
				})
		for eh: Dictionary in _extra_honours:
			_cached_honours.append({
				"kind": String(eh.get("kind", "deed")),
				"glyph": String(eh.get("glyph", "❖")),
				"title": String(eh.get("title", ScreenWords.w("screen.character.honour_of_the_realm"))),
				"detail": String(eh.get("detail", "")),
			})

	_update_header_text()
	_render_current_view()


# ------------------------------------------------------------------------------
# Internal helpers
# ------------------------------------------------------------------------------

func _faction_name(fid: String) -> String:
	if _prog != null and _prog.faction_ledger.factions.has(fid):
		return String((_prog.faction_ledger.factions[fid] as Dictionary).get("name", fid))
	return fid


func _humanize_promote_error(res: Dictionary) -> String:
	var err := String(res.get("error", "promotion_refused"))
	match err:
		"already_max_rank":
			return ScreenWords.w("screen.character.already_holds_the_highest_seat")
		"standing_too_low":
			return ScreenWords.w("screen.character.standing_too_low_required", {"current": int(res.get("current", 0)), "required": int(res.get("required", 0))})
		"trust_too_low":
			return ScreenWords.w("screen.character.trust_too_low_required", {"current": int(res.get("current", 0)), "required": int(res.get("required", 0))})
		"insufficient_deeds":
			return ScreenWords.w("screen.character.more_sworn_deeds_needed", {"current": int(res.get("current", 0)), "required": int(res.get("required", 0))})
		"infamy_too_high":
			return ScreenWords.w("screen.character.infamy_too_high_exceeds_lawful", {"current": int(res.get("current", 0)), "max_infamy": int(res.get("max_infamy", 0))})
		_:
			return ScreenWords.w("screen.character.promotion_refused", {"err": err})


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


func _apply_compact_btn(btn: Button, px_h: int = 8, px_v: int = 4) -> void:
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
	_frame.name = "CharacterFrame"
	_frame.set_anchors_preset(Control.PRESET_FULL_RECT)  # overhaul-ok: fills the hub window's content slot, not the screen
	_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_frame.rotation = 0.0
	add_child(_frame)

	var root_v := VBoxContainer.new()
	root_v.name = "CharacterColumn"
	root_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_theme_constant_override("separation", 5)
	_frame.add_child(root_v)

	# Eyebrow & slot badge row
	var hdr_top := HBoxContainer.new()
	hdr_top.add_theme_constant_override("separation", 8)
	root_v.add_child(hdr_top)

	_eyebrow_lbl = Label.new()
	_eyebrow_lbl.name = "CharacterEyebrow"
	_eyebrow_lbl.theme_type_variation = "SectionLabel"
	_eyebrow_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_eyebrow_lbl.clip_text = true
	hdr_top.add_child(_eyebrow_lbl)

	_slot_badge_lbl = Label.new()
	_slot_badge_lbl.name = "SlotBadge"
	_slot_badge_lbl.theme_type_variation = "SectionLabel"
	_slot_badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hdr_top.add_child(_slot_badge_lbl)

	# Title row (full-width upright culture display title)
	_title_lbl = Label.new()
	_title_lbl.name = "CharacterTitle"
	_title_lbl.theme_type_variation = "TitleLabel"
	_title_lbl.text = tr_key("screen.character.title")
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.clip_text = true
	root_v.add_child(_title_lbl)

	# Dedicated tab row (identical skeleton across all 13 cultures, zero horizontal overflow)
	var tab_row := Page.WordRow.new()
	tab_row.name = "CharacterTabRow"
	_tab_row = tab_row
	tab_row.separation = 5
	tab_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_v.add_child(tab_row)

	for tid: StringName in TAB_ORDER:
		var tb := Button.new()
		tb.name = "Tab_%s" % String(tid)
		tb.text = tr_key("screen.character.tab_" + String(tid))
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.pressed.connect(select_tab.bind(tid))
		tab_row.add_child(tb)
		_tab_buttons[tid] = tb

	# Inline error banner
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

	_build_you(root_v)

	# Two-column body spread
	var spread := HBoxContainer.new()
	_spread = spread
	spread.name = "CharacterSpread"
	spread.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spread.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spread.add_theme_constant_override("separation", 10)
	root_v.add_child(spread)

	# Left column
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
	_left_list.add_theme_constant_override("separation", 4)
	_left_scroll.add_child(_left_list)

	# Right column recessed card
	_right_panel = PanelContainer.new()
	_right_panel.name = "RightDetailPanel"
	_right_panel.theme_type_variation = "InnerRecessPanel"
	_right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_right_panel.size_flags_stretch_ratio = 1.15
	spread.add_child(_right_panel)

	_right_scroll = ScrollContainer.new()
	_right_scroll.name = "RightScroll"
	_right_scroll.add_to_group(&"pad_text_scroll")      # the list on the left is walked with the arrows
	_right_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_right_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_right_panel.add_child(_right_scroll)

	_right_box = VBoxContainer.new()
	_right_box.name = "RightBox"
	_right_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Page.set_empty_art(_right_box, "hud_iron/crest", tr_key("screen.character.fight_live_foes_drill_in_the"), false, 104.0)
	_right_box.add_theme_constant_override("separation", 2)
	_right_scroll.add_child(_right_box)


func _update_header_text() -> void:
	if not _ui_built:
		return
	var people: String = String(active_spec.get("display_name", active_skin_id))
	_eyebrow_lbl.text = ScreenWords.w("screen.character.eyebrow", {"people": people})
	var total_perks: int = get_unlocked_perk_ids().size()
	_slot_badge_lbl.text = ScreenWords.w("screen.character.badge", {"name": PlayerWords.name_for(player_slot, _cached_display_name),
		"perks": ScreenWords.wp("screen.character.perks", total_perks)})
	_title_lbl.text = _cached_display_name if (_prog != null and _prog.has_slot(player_slot)) else tr_key("screen.character.title")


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


func _make_progress_bar(val: float, max_val: float) -> ProgressBar:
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
	_clear_container(_you_box)
	_left_sec_lbl.visible = true
	var bound := _prog != null and _prog.has_slot(player_slot)
	_you.visible = _active_tab == &"overview" and bound
	leaf_turned.emit()
	_spread.visible = not _you.visible

	if _prog == null or not _prog.has_slot(player_slot):
		_left_sec_lbl.text = tr_key("screen.character.sec_skills")
		_left_list.add_child(Page.empty_state(_make_small_label(tr_key("screen.character.nothing_is_written_of_your_arms"), "SubtitleLabel")))
		_right_box.add_child(Page.empty_state(_make_small_label(tr_key("empty.character_honours"), "SubtitleLabel")))
		return

	match _active_tab:
		&"overview":
			_render_you()
		&"skills":
			_render_skills_tab()
		&"standing":
			_render_standing_tab()


func _render_skill_list(compact: bool) -> void:
	if _render_tree_list():
		return
	_left_sec_lbl.text = tr_key("screen.character.sec_skills")
	var body_font: Font = _ui_theme().get_font("font", "Label") if _ui_theme() != null else null
	var body_sz: int = maxi(12, _ui_theme().default_font_size - 2) if _ui_theme() != null else 13
	for s: Dictionary in _cached_skills:
		var fam := String(s["family"])
		var is_sel := (fam == _selected_family)
		var row_v := VBoxContainer.new()
		row_v.name = "SkillRow_%s" % fam
		row_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_v.add_theme_constant_override("separation", 2)
		_left_list.add_child(row_v)

		var unlocked_n: int = (s["unlocked_perks"] as Array).size()
		var btn := Button.new()
		btn.name = "SkillBtn_%s" % fam
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.theme_type_variation = "PrimaryButton" if is_sel else ""
		btn.text = ScreenWords.w("screen.character.lv_4", {"label": String(s["label"]), "level": int(s["level"]), "tier_badge": String(s["tier_badge"]), "unlocked_n": unlocked_n})
		if body_font != null:
			btn.add_theme_font_override("font", body_font)
		btn.add_theme_font_size_override("font_size", body_sz)
		_apply_compact_btn(btn, 7, 3)
		btn.pressed.connect(select_family.bind(fam))
		row_v.add_child(btn)

		var pb := _make_progress_bar(float(int(s["level"])), float(WeaponSkills.MAX_SKILL_LEVEL))
		row_v.add_child(pb)

	if not compact:
		_left_list.add_child(_make_small_label(tr_key("screen.character.live_combat_builds_mastery"), "SubtitleLabel"))


func _find_selected_skill() -> Dictionary:
	for s: Dictionary in _cached_skills:
		if String(s["family"]) == _selected_family:
			return s
	return _cached_skills[0] if not _cached_skills.is_empty() else {}


func _build_you(into: VBoxContainer) -> void:
	_you = HBoxContainer.new()
	_you.name = "YouLeaf"
	_you.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_you.add_theme_constant_override("separation", 26)
	into.add_child(_you)
	var stage := PanelContainer.new()
	stage.name = "DollStage"
	stage.theme_type_variation = "InnerRecessPanel"
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.clip_contents = true
	_you.add_child(stage)
	_doll = PaperDollT.new()
	_doll.name = "HeroFigure"
	_doll.room_m = -0.62                     # his head near the frame's top, his feet near its foot
	_doll.custom_minimum_size = Vector2(370, 420)
	_doll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_doll.tooltip_text = ScreenWords.w("sheet.page.turn")
	stage.add_child(_doll)
	_doll.gui_input.connect(_turn_by_keys)
	_doll.focus_entered.connect(func() -> void: stage.self_modulate = Color(1.5, 1.35, 1.1))      # theme-lint: ok (no colour: how much brighter)
	_doll.focus_exited.connect(func() -> void: stage.self_modulate = Color.WHITE)
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 8)
	_you.add_child(side)
	_you_scroll = ScrollContainer.new()
	_you_scroll.name = "YouScroll"
	_you_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_you_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	side.add_child(_you_scroll)
	_you_box = VBoxContainer.new()
	_you_box.name = "YouBox"
	_you_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_you_box.add_theme_constant_override("separation", 4)
	_you_scroll.add_child(_you_box)
	_waits_btn = Button.new()
	_waits_btn.name = "Waits"
	_waits_btn.theme_type_variation = "PrimaryButton"
	_waits_btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_waits_btn.visible = false
	side.add_child(_waits_btn)


## With the keys on the figure, left and right turn him; up and down lead back to the page.
func _turn_by_keys(event: InputEvent) -> void:
	for way: Array in [[&"ui_left", -0.35], [&"ui_right", 0.35]]:
		if event.is_action_pressed(way[0], true):
			_doll.yaw = wrapf(_doll.yaw + float(way[1]), -PI, PI)
			_doll.accept_event()


## The lines that can be chosen are one column to the keys: down from one is the next, and left of any is the figure.
func _string_keys() -> void:
	var rows: Array[Control] = _you_keys()
	for i in rows.size():
		rows[i].focus_neighbor_left = rows[i].get_path_to(_doll)
		if i > 0:
			rows[i].focus_neighbor_top = rows[i].get_path_to(rows[i - 1])
			rows[i - 1].focus_neighbor_bottom = rows[i - 1].get_path_to(rows[i])
	_doll.focus_neighbor_bottom = _doll.get_path_to(rows[0]) if not rows.is_empty() else NodePath("")
	if not rows.is_empty():
		rows[-1].focus_neighbor_bottom = rows[-1].get_path_to(rows[-1])


func _you_keys() -> Array[Control]:
	var rows: Array[Control] = []
	rows.assign(_you_box.find_children("*", "Button", true, false))
	if _waits_btn.visible:
		rows.append(_waits_btn)
	return rows


## Where the keys stand when the page opens: on the first line that can be chosen, not on the figure.
func first_keys() -> Control:
	if _active_tab != &"overview":
		return null
	var rows := _you_keys()
	return rows[0] if not rows.is_empty() else null


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and _ui_built and is_visible_in_tree():
		_look_about()


## Behind him the place he is in, taken as the page opens; the plain wall where there is no world.
func _look_about() -> void:
	var m := _hero()
	var who := m.valley.get(&"player_actor") as Node3D if m != null and m.valley != null else null
	var eye := who.get_viewport().get_camera_3d() if who != null and who.is_inside_tree() else null
	if eye == null:
		return
	var ahead := -eye.global_basis.z
	ahead = Vector3(ahead.x, 0.0, ahead.z).normalized() if Vector2(ahead.x, ahead.z).length() > 0.1 else Vector3.FORWARD
	var from := who.global_position + Vector3.UP * 1.5 + ahead * 0.6
	SavePicture.look(who, Transform3D(Basis.IDENTITY, from).looking_at(from + ahead, Vector3.UP), func(tex: Texture2D) -> void:
		if is_instance_valid(_doll):
			_doll.set_ground(tex))


func _hero() -> HeroPageModel:
	var m := sheet_fn.call() as CharacterSheetModel if sheet_fn.is_valid() else null
	return HeroPageModel.new(m, m.valley) if m != null else null


func _head(text: String, into: VBoxContainer = _you_box) -> void:
	var sep := HSeparator.new()
	sep.add_theme_constant_override("separation", 10)
	into.add_child(sep)
	into.add_child(_make_small_label(text, "SectionLabel"))


## One line of his: what it is, and at the right what matters about it. With `go` it can be chosen, by the keys too.
func _line(text: String, note: String, go := Callable(), node_name := "") -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var said: Control
	if go.is_valid():
		var b := Button.new()
		Page.list_row(b, _ui_theme(), text_scale, false)
		b.text = text
		if node_name != "":
			b.name = node_name
		b.pressed.connect(go)
		said = b
	else:
		said = _make_small_label(text, "", 0)
		var edge := StyleBoxEmpty.new()      # begins where the words of a row that can be chosen begin
		edge.content_margin_left = 14.0
		said.add_theme_stylebox_override("normal", edge)
	said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	said.size_flags_stretch_ratio = 1.5
	row.add_child(said)
	if note != "":
		var n := _make_small_label(note, "SubtitleLabel")
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		n.size_flags_vertical = Control.SIZE_FILL
		row.add_child(n)
	return row


## Who he is, what is wrong (only when something is), what he does best, what is his; and a button when there is something to choose.
func _render_you() -> void:
	var m := _hero()
	var m9 := m.sheet.session.get(&"m9_world") as M9WorldState if m != null and m.sheet.session != null else null
	if m9 != null and m9.item_ledger != null and m9.item_ledger.is_slot_active(player_slot):
		if gear == null or gear.slot != player_slot or gear.ledger != m9.item_ledger:
			gear = PlayerGear.new(m9.item_ledger, player_slot)
		_doll.show_gear(gear)
	_waits_btn.visible = false
	if m == null:
		_you_box.add_child(_make_small_label(_cached_display_name, "TitleLabel"))
		return
	_you_box.add_child(_make_small_label(m.hero_name(), "TitleLabel"))
	_you_box.add_child(_make_small_label(" ".join(PackedStringArray(m.who())), "", 1))
	var rg := m.regard()
	if not rg.is_empty():
		var pid := int(rg["person"])
		_you_box.add_child(_line(String(rg["text"]), "", select_person.bind(pid) if pid != 0 else Callable(), "Regard"))      # l10n: ok (the name of a node)
	var ails := m.ails()
	if not ails.is_empty():
		_head(ScreenWords.w("sheet.page.title.ails"))
		for a: Dictionary in ails:
			var row := _line("◆  " + String(a["text"]), String(a["helps"]))
			(row.get_child(0) as Label).add_theme_color_override("font_color", ILL_INK)
			_you_box.add_child(row)
	var best := m.best()
	if not best.is_empty():
		_head(ScreenWords.w("sheet.page.title.best"))
		for r: Dictionary in best:
			var row := _line(String(r["name"]), String(r["word"]), select_skill.bind(String(r["skill"])) if _trees() != null else Callable(), "Skill_%s" % r["skill"])
			var bar := _make_progress_bar(float(r["level"]), float(maxi(1, int(r["limit"]))))
			bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(bar)
			_you_box.add_child(row)
	_render_yours(m.yours())
	var w := m.waits()
	_waits_btn.visible = not w.is_empty()
	if not w.is_empty():
		_waits_btn.text = String(w["text"])
		_apply_compact_btn(_waits_btn, 26, 9)
		for c: Dictionary in _waits_btn.pressed.get_connections():
			_waits_btn.pressed.disconnect(c["callable"])
		_waits_btn.pressed.connect(select_skill.bind(String(w["skill"])) if String(w["skill"]) != "" else select_tab.bind(&"skills"))
	_string_keys()


## The five that matter most; the rest folded, and unfolded each kind under its own word.
func _render_yours(groups: Array) -> void:
	_head(ScreenWords.w("sheet.page.title.yours"))
	var n := HeroPageModel.count_of(groups)
	var long := n > HeroPageModel.FIRST + 1
	if long and _all_yours:
		for g: Dictionary in groups:
			_you_box.add_child(_make_small_label(String(g["title"]), "SubtitleLabel"))
			for r: Dictionary in g["rows"]:
				_you_box.add_child(_yours_line(r))
	else:
		for r: Dictionary in HeroPageModel.first_of(groups, HeroPageModel.FIRST if long else n):
			_you_box.add_child(_yours_line(r))
	if long:
		_you_box.add_child(_line(ScreenWords.w("sheet.page.fewer") if _all_yours else ScreenWords.w("sheet.page.all", {"count": n}), "", func() -> void:
			_all_yours = not _all_yours
			_render_current_view()
			_keep_keys("AllYours"), "AllYours"))


func _yours_line(r: Dictionary) -> Control:
	var site := int(r["site"])
	var row := _line(String(r["text"]), String(r["note"]), (func() -> void: place_asked.emit(player_slot, site)) if site != 0 else Callable())
	if site != 0:
		(row.get_child(0) as Control).tooltip_text = ScreenWords.w("sheet.page.place")
	return row


## A sentence with a number in it that is not nought.
static func _capital(s: String) -> String:
	return s.left(1).to_upper() + s.substr(1)


static func _says_something(line: String) -> bool:
	return RegEx.create_from_string("\\d").search(line) == null or RegEx.create_from_string("[1-9]").search(line) != null


## How he fights with what he holds: small, under the skill it goes by.
func _render_hand(skill_id: String) -> void:
	var m := sheet_fn.call() as CharacterSheetModel if sheet_fn.is_valid() else null
	var c := m.numbers_card() if m != null else {}
	var goes_by := String(c.get("family", "")) if String(c.get("family", "")) != "" else "elements"      # (a staff: his will is told with what he casts)
	if c.is_empty() or goes_by != skill_id or (c["rows"] as Array).is_empty():
		return
	_head(ScreenWords.w("sheet.page.title.fight"), _right_box)
	for r: Dictionary in c["rows"]:
		var l := _make_small_label(String(r["line"]), "SubtitleLabel")
		_right_box.add_child(l)


func _trees() -> SkillTreeModel:
	return skill_trees_fn.call() as SkillTreeModel if skill_trees_fn.is_valid() else null


## The six attributes with a button each, at the head of the skills, while there is a point to give one of them.
func _render_points(m: SkillTreeModel) -> void:
	var free := int(SkillBook.of(m.session).free_points(player_slot)["attr"])
	if free <= 0:
		return
	_left_list.add_child(_make_small_label(ScreenWords.wp("sheet.page.points", free), "SectionLabel"))
	for c: Dictionary in m.attribute_cards():
		var id := String(c["attribute"])
		var box := VBoxContainer.new()
		box.name = "Attr_%s" % id
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_left_list.add_child(box)
		var top := HBoxContainer.new()
		box.add_child(top)
		var head := _make_small_label("%s   %s" % [String(c["title"]), String((c["lines"] as Array)[0])], "", 0, false)
		head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(head)
		var b := Button.new()
		b.name = "Raise_%s" % id
		b.text = ScreenWords.w("ledger.verb.raise_attribute")
		b.disabled = not bool(c["enabled"])
		b.tooltip_text = String(c["reason"])
		_apply_compact_btn(b, 10, 3)
		b.pressed.connect(raise_attribute.bind(id))
		top.add_child(b)
		for i in range(1, (c["lines"] as Array).size()):
			box.add_child(_make_small_label(String((c["lines"] as Array)[i]), "SubtitleLabel"))
	_left_list.add_child(HSeparator.new())


func raise_attribute(attr_id: String) -> Dictionary:
	var m := _trees()
	var r := m.raise_attribute(attr_id) if m != null else {"ok": false, "reason": "not_ready"}
	_after_growth(r, ScreenWords.w("skilltree.raised", {"name": SkillBook.of(m.session).word("attributes", attr_id), "value": int(r.get("value", 0))}) if bool(r["ok"]) else "",
		"Raise_%s" % attr_id)
	return r


func choose_perk(skill_id: String, tier: int, side: String, perk_name: String) -> Dictionary:
	var m := _trees()
	var r := m.choose(skill_id, tier, side) if m != null else {"ok": false, "reason": "not_ready"}
	if _active_tab == &"skills":
		_selected_skill = skill_id
	_after_growth(r, ScreenWords.w("skilltree.picked", {"perk": perk_name}) if bool(r["ok"]) else "", "Tier_%d" % tier)
	return r


## Says what came of it, draws the page again and keeps the keys where they were.
func _after_growth(r: Dictionary, said: String, focus_name: String) -> void:
	_status_message = said
	if bool(r["ok"]):
		clear_error()
	else:
		set_error(ScreenWords.w("skilltree.reason.attr_full" if String(r.get("reason", "")) == "max" else "skilltree.reason.no_attr_points"))
	_render_current_view()
	var b := _frame.find_child(focus_name, true, false) as Button
	if (b == null or b.disabled) and _tab_row.visible:
		b = _tab_buttons[&"skills"]
	if b != null and b.is_visible_in_tree():
		b.grab_focus()


## Cloud SK (V122): each skill a button to its tree: those he has used first, the best of them at the top, the rest folded under one line;
## beneath them his attributes, small. False without the trees.
func _render_tree_list() -> bool:
	var m := _trees()
	var skills := m.skill_cards() if m != null else []
	if skills.is_empty():
		return false
	_left_sec_lbl.text = ""
	_left_sec_lbl.visible = false
	_render_points(m)
	var used := skills.filter(func(c: Dictionary) -> bool: return int(c["level"]) > 0 or bool(c["waits"]))
	var others := skills.filter(func(c: Dictionary) -> bool: return not c in used)
	used.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["level"]) > int(b["level"]) or (int(a["level"]) == int(b["level"]) and skills.find(a) < skills.find(b)))
	for c: Dictionary in used:
		_skill_row(m, c)
	if not others.is_empty():
		_left_list.add_child(_line(ScreenWords.w("sheet.page.untried", {"count": others.size()}), "", func() -> void:      # l10n: ok (the name of a node)
			_untried = not _untried
			_render_current_view()
			_keep_keys("Untried"), "Untried"))
		var shown := _shown_skill(m)
		if _untried or others.any(func(c: Dictionary) -> bool: return String(c["skill"]) == shown):
			for c: Dictionary in others:
				_skill_row(m, c)
	_left_list.add_child(_make_small_label(", ".join(PackedStringArray(m.attribute_cards().map(func(a: Dictionary) -> String: return "%s %d" % [a["title"], int(a["value"])]))), "SubtitleLabel"))
	return true


func _skill_row(m: SkillTreeModel, c: Dictionary) -> void:
	var id := String(c["skill"])
	var btn := Button.new()
	btn.name = "Skill_%s" % id
	Page.list_row(btn, _ui_theme(), text_scale, id == _shown_skill(m))
	btn.text = String(c["title"]) if int(c["level"]) <= 0 else ScreenWords.w("skilltree.row_waiting" if bool(c["waits"]) else "skilltree.row", {"name": c["title"], "level": c["level"], "limit": c["limit"]})
	btn.pressed.connect(select_skill.bind(id))
	_left_list.add_child(btn)
	if int(c["level"]) > 0:
		_left_list.add_child(_make_progress_bar(float(c["level"]), float(c["limit"])))


## The skill he looked at last; before that the one whose choice waits, else his best.
func _shown_skill(m: SkillTreeModel) -> String:
	if _selected_skill != "":
		return _selected_skill
	var ch := m.next_choice()
	if not ch.is_empty():
		return String(ch["skill"])
	var best := {}
	for c: Dictionary in m.skill_cards():
		if best.is_empty() or int(c["level"]) > int(best["level"]):
			best = c
	return String(best.get("skill", ""))


## Opens a skill's tree in the Skills section, from the overview too.
func select_skill(skill_id: String) -> void:
	_selected_skill = skill_id
	_active_tab = &"skills"
	_status_message = ""
	clear_error()
	_render_current_view()
	_right_scroll.scroll_vertical = 0
	_keep_keys("Skill_%s" % skill_id)


func _keep_keys(button_name: String) -> void:
	var b := _frame.find_child(button_name, true, false) as Button
	if b != null and b.is_visible_in_tree():
		b.grab_focus()


## One skill: where he stands, the focus button, then its ten choices from the first level to the last.
func _render_tree(m: SkillTreeModel) -> void:
	var pg := m.page(_shown_skill(m))
	if pg.is_empty():
		_right_box.add_child(Page.empty_state(_make_small_label(tr_key("empty.character_skills"), "SubtitleLabel")))
		return
	var id := String(pg["skill"])
	_right_box.add_child(_make_small_label(String(pg["title"]), "SectionLabel"))
	if _status_message != "":
		_right_box.add_child(_make_small_label("✓ " + _status_message, "SubtitleLabel"))
	_right_box.add_child(_make_small_label(String(pg["doc"]), "", -1))
	var fo: Dictionary = pg["focus"]
	_grow_rows(id, fo)
	_right_box.add_child(HSeparator.new())
	_render_tiers(id, pg)
	_right_box.add_child(HSeparator.new())
	for line: String in pg["lines"]:
		if _says_something(line):
			_right_box.add_child(_make_small_label(line, "SubtitleLabel"))
	_render_hand(id)


## A point of focus is offered where there is one to give.
func _grow_rows(id: String, fo: Dictionary) -> void:
	var b := SkillBook.of(_trees().session)
	if int(b.free_points(player_slot)["focus"]) <= 0:
		return
	var row := HBoxContainer.new()
	_right_box.add_child(row)
	var say := _make_small_label(String(fo["text"]), "", -2)
	say.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(say)
	var fb := Button.new()
	fb.name = "Focus_add"
	fb.text = ScreenWords.w("skilltree.focus_add")
	fb.disabled = not bool(fo["enabled"])
	fb.tooltip_text = String(fo["reason"])
	_apply_compact_btn(fb, 10, 3)
	fb.pressed.connect(add_focus.bind(id))
	row.add_child(fb)
	_right_box.add_child(_make_small_label(String(fo["reason"]) if String(fo["reason"]) != "" else String(fo["gives"]), "", -2))


func _render_tiers(id: String, pg: Dictionary) -> void:
	var next_seen := false
	for tier: Dictionary in pg["tiers"]:
		var is_next := String(tier["state"]) == "locked" and not next_seen
		next_seen = next_seen or is_next
		_render_tier(id, tier, is_next)


## A tier folded is one line; unfolded, its two perks side by side with what they do. What he can choose now, and the
## next one to come, stand unfolded by themselves.
func _render_tier(skill_id: String, tier: Dictionary, is_next: bool) -> void:
	var n := int(tier["tier"])
	var state := String(tier["state"])
	var key := "%s:%d" % [skill_id, n]
	var unfolded := bool(_folds.get(key, state == "open" or is_next))
	var pa: Dictionary = tier["a"]
	var pb: Dictionary = tier["b"]
	var head := Button.new()
	head.name = "Tier_%d" % n
	head.alignment = HORIZONTAL_ALIGNMENT_LEFT
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.theme_type_variation = "PrimaryButton" if state == "open" else ""
	match state:
		"chosen":
			head.text = ScreenWords.w("skilltree.tier_chosen", {"level": tier["level"], "perk": (pa if tier["chosen"] == pa["id"] else pb)["name"]})
		"open":
			head.text = ScreenWords.w("skilltree.tier_waits", {"level": tier["level"]})
		_:
			head.text = ScreenWords.w("skilltree.tier_either", {"level": tier["level"], "a": pa["name"], "b": pb["name"]})
	_apply_compact_btn(head, 7, 3)
	head.pressed.connect(func() -> void:
		_folds[key] = not unfolded
		_render_current_view()
		_keep_keys("Tier_%d" % n))
	_right_box.add_child(head)
	if not unfolded:
		return
	var pair := HBoxContainer.new()
	pair.add_theme_constant_override("separation", 10)
	_right_box.add_child(pair)
	var other: Button = null
	for side: String in ["a", "b"]:
		var p: Dictionary = tier[side]
		var cell := VBoxContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pair.add_child(cell)
		if state == "open":
			var take := Button.new()
			take.name = "Take_%d_%s" % [n, side]
			take.text = String(p["name"])
			take.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_apply_compact_btn(take, 8, 4)
			take.pressed.connect(choose_perk.bind(skill_id, n, side, String(p["name"])))
			cell.add_child(take)
			if other != null:                # side by side: Godot's nearest edge may be the tier's own line above
				other.focus_neighbor_right = other.get_path_to(take)
				take.focus_neighbor_left = take.get_path_to(other)
			other = take
		else:
			cell.add_child(_make_small_label(("✓ " if tier["chosen"] == p["id"] else "") + String(p["name"]), "SubtitleLabel"))
		cell.add_child(_make_small_label(String(p["doc"]), "", -2))


func add_focus(skill_id: String) -> Dictionary:
	var m := _trees()
	var r := m.add_focus(skill_id) if m != null else {"ok": false, "reason": "not_ready"}
	_status_message = ScreenWords.w("skilltree.focused", {"name": SkillBook.of(m.session).word("skills", skill_id), "value": int(r["value"])}) if bool(r["ok"]) else ""
	if bool(r["ok"]):
		clear_error()
	else:
		set_error(ScreenWords.w("skilltree.reason.focus_full" if String(r.get("reason", "")) == "max" else "skilltree.reason.no_focus_points"))
	_selected_skill = skill_id
	_render_current_view()
	var b := _frame.find_child("Focus_add", true, false) as Button
	_keep_keys("Focus_add" if b != null and not b.disabled else _first_tier_button())
	return r


## Where the keys go when no focus is left to give: the choice that waits, else the first tier.
func _first_tier_button() -> String:
	for want: String in ["Take_*", "Tier_*"]:
		var found := _right_box.find_children(want, "Button", true, false)
		if not found.is_empty():
			return String(found[0].name)
	return ""


func _render_skills_tab() -> void:
	_render_skill_list(false)
	if _trees() != null:
		_render_tree(_trees())
		return
	var sk := _find_selected_skill()
	if sk.is_empty():
		_right_box.add_child(Page.empty_state(_make_small_label(tr_key("empty.character_skills"), "SubtitleLabel")))
		return

	var hdr := Label.new()
	hdr.theme_type_variation = "SectionLabel"
	hdr.text = ScreenWords.w("screen.character.lv_100", {"label": String(sk["label"]).capitalize(), "tier_badge": String(sk["tier_badge"]), "level": int(sk["level"])})
	_right_box.add_child(hdr)

	var xp_line := ScreenWords.w("screen.character.total_xp_next_level_live_hits", {"xp": int(sk["xp"]), "xp_in_level": int(sk["xp_in_level"]), "xp_to_next": int(sk["xp_to_next"]), "live_uses": int(sk["live_uses"]), "dummy_uses": int(sk["dummy_uses"])})
	_right_box.add_child(_make_small_label(xp_line, "SubtitleLabel", -2))

	_right_box.add_child(HSeparator.new())
	for p_v in (sk["perks"] as Array):
		var p: Dictionary = p_v
		var unlocked := bool(p["unlocked"])
		var status_s := ScreenWords.w("screen.character.unlocked") if unlocked else ScreenWords.w("screen.character.locked_lv", {"required_level": int(p["required_level"])})
		var line := "%s · %s  [%s]" % [String(p["display_name"]), String(p["verb"]).replace("_", " ").capitalize(), status_s]
		_right_box.add_child(_make_small_label(line, "", -1))


## How he is seen: those who have made up their minds about him, then the realms and guilds that know him, then what he is known for.
func _render_standing_tab() -> void:
	_left_sec_lbl.visible = false
	var m := _hero()
	var people: Array = m.people() if m != null else []
	var home := m.home_realm() if m != null else ""
	var known := _cached_factions.filter(func(f: Dictionary) -> bool: return String(f["faction_id"]) == home or int(f["standing"]) != 0 or int(f.get("rank_index", 0)) > 0 or int(f["fame"]) != 0 or int(f["infamy"]) != 0)
	if not known.any(func(f: Dictionary) -> bool: return String(f["faction_id"]) == _selected_faction):
		_selected_faction = String((known[0] as Dictionary)["faction_id"]) if not known.is_empty() else ""
	_left_list.add_child(_make_small_label(ScreenWords.w("sheet.page.title.people"), "SectionLabel"))
	for l: Variant in (m.standing_lines() if m != null else []):
		_left_list.add_child(_make_small_label(String(l), "", 0))
	for p: Dictionary in people:
		var b := Button.new()
		b.name = "Person_%d" % int(p["id"])
		Page.list_row(b, _ui_theme(), text_scale, int(p["id"]) == _selected_person)
		b.text = String(p["text"])
		b.pressed.connect(select_person.bind(int(p["id"])))
		_left_list.add_child(b)
	if people.is_empty():
		_left_list.add_child(_make_small_label(ScreenWords.w("sheet.page.nobody"), "SubtitleLabel"))
	if not known.is_empty():
		_head(ScreenWords.w("sheet.page.title.houses_of"), _left_list)
	for f: Dictionary in known:
		var b := Button.new()
		b.name = "FactionBtn_%s" % f["faction_id"]
		Page.list_row(b, _ui_theme(), text_scale, _selected_person == 0 and String(f["faction_id"]) == _selected_faction)
		b.text = "%s: %s" % [String(f["name"]), String(f["rank_label"]).to_lower()]
		b.pressed.connect(select_faction.bind(String(f["faction_id"])))
		_left_list.add_child(b)
	if not _cached_honours.is_empty():
		_head(ScreenWords.w("sheet.page.title.honours"), _left_list)
	for h: Dictionary in _cached_honours:
		_left_list.add_child(_make_small_label(String(h["title"]), "", 0))
		if String(h.get("detail", "")) != "":
			_left_list.add_child(_make_small_label(String(h["detail"]), "SubtitleLabel"))
	if _prog.companion_party != null and _prog.companion_party.get_party(player_slot).is_empty():
		_left_list.add_child(HSeparator.new())
		_left_list.add_child(_make_small_label(ScreenWords.w("sheet.page.alone"), "SubtitleLabel"))

	for p: Dictionary in people:
		if int(p["id"]) == _selected_person:
			_render_person(p)
			return
	for f: Dictionary in known:
		if String(f["faction_id"]) == _selected_faction:
			_render_faction(f)
			return
	_right_box.add_child(Page.empty_state(_make_small_label(tr_key("screen.character.no_guild_court_or_company"), "SubtitleLabel")))


## The book is taken up anew: it opens at himself, wherever he left it.
func open_anew() -> void:
	_active_tab = &"overview"
	_selected_person = 0


func select_person(pid: int) -> void:
	_selected_person = pid
	_active_tab = &"standing"
	clear_error()
	_render_current_view()
	_right_scroll.scroll_vertical = 0
	_keep_keys("Person_%d" % pid)


## Somebody who has made up their mind about him: who they are, what they think, and what of his doing they know.
func _render_person(p: Dictionary) -> void:
	_right_box.add_child(_make_small_label(String(p["name"]), "TitleLabel"))
	_right_box.add_child(_make_small_label(String(p["role"]).capitalize(), "SubtitleLabel"))
	_right_box.add_child(_make_small_label(String(p["text"]), "", 1))
	for l: String in _hero().knows_of(int(p["id"])):
		_right_box.add_child(_make_small_label(l, "", 0))


func _render_faction(sel_f: Dictionary) -> void:
	var m := _hero()
	var in_valley := _prog != null and _prog.faction_ledger.hall_fn.is_valid()
	var fid := String(sel_f["faction_id"])
	_render_realm(sel_f, _prog.faction_ledger.get_faction_rep(player_slot, fid) if _prog != null else {}, m.sheet.session if m != null else null,
		m == null or not in_valley or fid == m.home_realm())
	_render_ask(sel_f, in_valley)


## A realm (or a house, a guild) as it stands to him: his rank, how far it is to the next, and what the rank opens, where he lives.
func _render_realm(sel_f: Dictionary, rep: Dictionary, session: Object, home := true) -> void:
	_right_box.add_child(_make_small_label(_capital(String(sel_f["name"])), "TitleLabel"))
	_right_box.add_child(_make_small_label(ScreenWords.w("sheet.page.rank.now", {"rank": String(sel_f["rank_label"]).to_lower()}), "", 1))

	var next_r: Dictionary = sel_f.get("next_rank", {})
	if not next_r.is_empty():
		_head(ScreenWords.w("sheet.page.rank.next", {"rank": String(next_r["label"]).to_lower()}), _right_box)
		for need: Array in [["good_name", "standing", "min_standing"], ["trust", "trust", "min_trust"], ["good_deeds", "positive_deeds", "min_deeds"]]:
			var have := maxi(0, int(sel_f[need[1]]))
			var want := int(next_r[need[2]])
			if want <= 0:
				continue
			var row := _line(ScreenWords.w("sheet.page.rank." + String(need[0])), ScreenWords.w("sheet.page.rank.enough") if have >= want else ScreenWords.w("sheet.page.rank.of", {"have": have, "want": want}))
			var bar := _make_progress_bar(float(mini(have, want)), float(want))
			bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(bar)
			_right_box.add_child(row)

	# What his rank opens: the highest first, five of them, the rest behind one line; then what a higher one would.
	var rows: Array[Dictionary] = RankPrivileges.rows(rep, session)
	if not home:
		rows.clear()                         # (his rank counts where he lives)
	var open := rows.filter(func(r: Dictionary) -> bool: return bool(r["open"]))
	var shut := rows.filter(func(r: Dictionary) -> bool: return not bool(r["open"]))
	shut.reverse()
	if not open.is_empty():
		_head(ScreenWords.w("sheet.page.rank.may"), _right_box)
	for r: Dictionary in (open if _all_rights else open.slice(0, HeroPageModel.FIRST)):
		_right_box.add_child(_make_small_label(String(r["label"]), "", 0))
		_right_box.add_child(_make_small_label(_capital(String(r["effect"])) + ".", "SubtitleLabel"))
	if _all_rights and not shut.is_empty():
		_head(ScreenWords.w("sheet.page.rank.later"), _right_box)
		for r: Dictionary in shut:
			_right_box.add_child(_line(String(r["label"]), ScreenWords.w("sheet.page.rank.from", {"rank": RankPrivileges.rank_label(int(r["rank"])).to_lower()})))
	if open.size() > HeroPageModel.FIRST or not shut.is_empty():
		_right_box.add_child(_line(ScreenWords.w("sheet.page.fewer") if _all_rights else ScreenWords.w("sheet.page.rank.all"), "", func() -> void:
			_all_rights = not _all_rights
			_render_current_view()
			_keep_keys("AllRights"), "AllRights"))


## The button that asks for the next rank, and what the hall answers.
func _render_ask(sel_f: Dictionary, in_valley: bool) -> void:
	var verbs: Array = sel_f["unlocked_verbs"]
	var act_row := HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 6)
	_right_box.add_child(act_row)

	var pbtn := Button.new()
	pbtn.name = "PromoteRankBtn"
	pbtn.text = tr_key("screen.character.btn_promote")
	pbtn.theme_type_variation = "PrimaryButton" if bool(sel_f["can_promote"]) else ""
	_apply_compact_btn(pbtn, 10, 4)
	pbtn.pressed.connect(request_promote_rank.bind(String(sel_f["faction_id"])))
	act_row.add_child(pbtn)

	if in_valley and _hall_word != "":
		var hl := _make_small_label(_hall_word, "", -1)
		hl.name = "HallWord"
		hl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_right_box.add_child(hl)
	if "requisition_supplies" in verbs and not in_valley:      # the realm's bread is drawn at the hall, by hand
		var ibtn := Button.new()
		ibtn.name = "InvokeSupplyBtn"
		ibtn.text = ScreenWords.w("screen.character.requisition")
		_apply_compact_btn(ibtn, 10, 4)
		ibtn.pressed.connect(invoke_faction_verb.bind(String(sel_f["faction_id"]), "requisition_supplies"))
		act_row.add_child(ibtn)


## The theme the page's own widgets copy styles from: the page theme inside the hub, else the culture skin.
func _ui_theme() -> Theme:
	return _page_theme if _page_theme != null else active_theme


## The page says everything itself: nothing stands beside its leaves in the hub's head.
func page_subtitle() -> String:
	return ""
