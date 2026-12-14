class_name ValleyHUD
extends CanvasLayer
## Minimal Diegetic Living Valley RPG HUD + On-Demand Modals (Chronicle Book, Worldline, Local Map & Journal).
##
## Ambient Gameplay Surface (Skyrim / KCD calm discipline):
##   - Top-center:    Thin translucent cardinal Compass Ribbon (`N · NE · E · SE · S · SW · W · NW`)
##                    with subtle discovered landmark pips — zero colored pill boxes.
##   - Bottom-left:   Slim Health (crimson), Stamina (warm amber-forest), Focus (sapphire) bars +
##                    minimal active weapon label. Auto-fades to 25% opacity when full & calm;
##                    brightens smoothly to 100% in combat, sprint, swimming, or low stats.
##   - Bottom-center: Contextual interaction prompt (`[E] Talk to Marta`, `[E] Inspect ...`),
##                    hidden unless within proximity of an interactable or explicitly shown.
##   - Upper-center:  Transient Location / Time-of-Day arrival banner (`"Belorgard · Golden Afternoon"`),
##                    fades in gracefully, holds 3.5 s on arrival/transition, then fades completely away.
##
## Zero permanent price board, zero permanent status dump card, zero permanent hotkey wall!
## Strictly MULTIPLAYER_READY: keyed by `active_slot: int` (zero player singletons, zero raw RNG).

const _SkinLib = preload("res://ui/ui_skin.gd")
const _NoticeToastBar = preload("res://ui/notice_toast_bar.gd")
const _ChronicleBook = preload("res://ui/chronicle_book.gd")
const _WorldlineView = preload("res://ui/worldline_view.gd")

const CALM_VITALS_ALPHA := 0.25
const ACTIVE_VITALS_ALPHA := 1.0
const LOCATION_BANNER_DURATION_S := 3.5
const LOCATION_FADE_IN_S := 0.40
const LOCATION_FADE_OUT_S := 0.85
const PROXIMITY_PROMPT_RADIUS_M := 3.0

var active_slot: int = 0
var show_hints: bool = false
var text_scale: float = 1.0
var external_orchestrator_active: bool = false

var toast_bar: _NoticeToastBar

var _hud_skin_id: String = "neutral"
var _market_skin_id: String = "hearthfolk"
var _in_dungeon: bool = false
var _culture_id: String = "hearthfolk"
var _external_suppressed: bool = false

# Diegetic ambient HUD widgets
var _compass_ribbon: _CompassRibbon
var _location_banner: PanelContainer
var _location_title_lbl: Label
var _location_sub_lbl: Label
var _location_timer: float = 0.0
var _location_duration: float = LOCATION_BANNER_DURATION_S
var _last_banner_key: String = ""

var _vitals_box: VBoxContainer
var _health_bar: _SlimVitalBar
var _stamina_bar: _SlimVitalBar
var _focus_bar: _SlimVitalBar
var _weapon_lbl: Label
var _condition_lbl: Label
var _weapon_slots_row: HBoxContainer
var _weapon_slot_lbls: Array[Label] = []
var _last_weapon_bar_sig: String = ""
var _vitals_health: float = 1.0
var _vitals_stamina: float = 1.0
var _vitals_focus: float = 1.0
var _vitals_in_combat: bool = false
var _vitals_sprinting: bool = false
var _vitals_in_water: bool = false
var _vitals_alpha: float = CALM_VITALS_ALPHA
var _weapon_name: String = "Arming Sword"

var _target_panel: PanelContainer
var _target_name_lbl: Label
var _target_sub_lbl: Label
var _target_hp_bar: _SlimVitalBar
var _target_timer: float = 0.0

var refresh_count: int = 0
var _last_district_name: String = ""

var _prompt_panel: PanelContainer
var _prompt_lbl: Label
var _prompt_text: String = ""
var _manual_prompt_active: bool = false

var _status_toast_panel: PanelContainer
var _status_toast_lbl: Label
var _status_toast_timer: float = 0.0

# On-demand modals (opened explicitly via hotkeys / pause menu)
var _book_modal: PanelContainer
var _book_ctrl: _ChronicleBook
var _wl_modal: PanelContainer
var _wl_ctrl: _WorldlineView
var _map_modal: PanelContainer
var _map_canvas: Control
var _map_quests_lbl: Label
var _map_journal_lbl: Label
var _map_market_lbl: Label
var _cached_session: ValleySession = null


func _ready() -> void:
	layer = 15
	# Godot 4.8-beta5 headless quirk: DisplayServerHeadless reports root.size == (0, 0),
	# leaving a singular (det == 0) canvas_items stretch_transform that zeroes push_input mouse motion.
	# Disable stretch strictly on a 0x0 headless root Window while preserving live graphical scaling.
	var vp := get_viewport()
	if DisplayServer.get_name() == "headless" and vp is Window and get_tree() != null and vp == get_tree().root:
		var root_win := vp as Window
		if (root_win.size.x <= 0 or root_win.size.y <= 0) and root_win.content_scale_mode != Window.CONTENT_SCALE_MODE_DISABLED:
			root_win.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	_build_hud()
	_apply_skins()
	if vp != null and not vp.size_changed.is_connected(_on_viewport_resized):
		vp.size_changed.connect(_on_viewport_resized)
	_layout()
	_sync_ambient_visibility()


func _exit_tree() -> void:
	var vp := get_viewport()
	if vp != null and vp.size_changed.is_connected(_on_viewport_resized):
		vp.size_changed.disconnect(_on_viewport_resized)


func _viewport_size() -> Vector2:
	var vp := get_viewport()
	if vp != null:
		var sz := vp.get_visible_rect().size
		if is_finite(sz.x) and is_finite(sz.y) and sz.x >= 320.0 and sz.y >= 240.0:
			return sz
	return Vector2(1600.0, 900.0)


func _on_viewport_resized() -> void:
	_apply_skins()
	_layout()


func is_any_overlay_open() -> bool:
	return (_book_modal != null and _book_modal.visible) \
		or (_wl_modal != null and _wl_modal.visible) \
		or (_map_modal != null and _map_modal.visible)


func close_all_overlays() -> void:
	if _book_modal != null:
		_book_modal.visible = false
	if _wl_modal != null:
		_wl_modal.visible = false
	if _map_modal != null:
		_map_modal.visible = false
	_sync_ambient_visibility()


func set_external_orchestrator_active(active: bool) -> void:
	external_orchestrator_active = active
	if toast_bar != null:
		toast_bar.auto_poll = not active
		if active:
			toast_bar.clear_toasts()
			toast_bar.set_suppressed(true)
	_layout()
	_sync_ambient_visibility()


func set_suppressed(on: bool) -> void:
	_external_suppressed = on
	_sync_ambient_visibility()


func is_ambient_suppressed() -> bool:
	return _external_suppressed or is_any_overlay_open()


func has_permanent_price_board() -> bool:
	return false


func vitals_opacity() -> float:
	if _vitals_box != null:
		return _vitals_box.modulate.a
	return _vitals_alpha


func is_prompt_visible() -> bool:
	return _prompt_panel != null and _prompt_panel.visible


func is_location_banner_visible() -> bool:
	return _location_banner != null and _location_banner.visible and _location_banner.modulate.a > 0.01


func _is_vitals_calm() -> bool:
	return _vitals_health >= 0.99 \
		and _vitals_stamina >= 0.99 \
		and _vitals_focus >= 0.99 \
		and (not _vitals_in_combat) \
		and (not _vitals_sprinting) \
		and (not _vitals_in_water)


func _sync_ambient_visibility() -> void:
	var hide_ambient := _external_suppressed or is_any_overlay_open()
	if _compass_ribbon != null:
		_compass_ribbon.visible = not hide_ambient
	if _vitals_box != null:
		_vitals_box.visible = not hide_ambient
	if _prompt_panel != null:
		_prompt_panel.visible = (not hide_ambient) and (_prompt_text.strip_edges() != "")
	if _location_banner != null:
		_location_banner.visible = (not hide_ambient) and (_location_timer > 0.0)
	if _target_panel != null:
		_target_panel.visible = (not hide_ambient) and (_target_timer > 0.0)
	if _status_toast_panel != null:
		_status_toast_panel.visible = (not hide_ambient) and (_status_toast_timer > 0.0)
	if toast_bar != null:
		toast_bar.set_suppressed(external_orchestrator_active or hide_ambient)


func ambient_panel_rects() -> Dictionary:
	var out: Dictionary = {}
	if _compass_ribbon != null and _compass_ribbon.visible:
		out["compass_ribbon"] = Rect2(_compass_ribbon.position, _compass_ribbon.size)
	if _vitals_box != null and _vitals_box.visible:
		out["vitals_cluster"] = Rect2(_vitals_box.position, _vitals_box.size)
	if _prompt_panel != null and _prompt_panel.visible:
		out["context_prompt"] = Rect2(_prompt_panel.position, _prompt_panel.size)
	if _location_banner != null and _location_banner.visible:
		out["location_banner"] = Rect2(_location_banner.position, _location_banner.size)
	return out


func bind_notice_feed(feed: NoticeFeed, slot: int) -> void:
	active_slot = slot
	if toast_bar != null and feed != null and not external_orchestrator_active:
		toast_bar.bind_feed(feed, slot)


func poll_notices(now_ms: int = -1) -> int:
	if toast_bar != null and not external_orchestrator_active:
		return toast_bar.poll(now_ms)
	return 0


func show_arrival_digest(items: Array, settlement_name: String, settlement_culture: String) -> void:
	if toast_bar != null and not external_orchestrator_active:
		toast_bar.show_arrival_digest(items, settlement_name, settlement_culture)


func show_prompt(prompt_text: String) -> void:
	_prompt_text = prompt_text.strip_edges()
	_manual_prompt_active = (_prompt_text != "")
	if _prompt_lbl != null:
		_prompt_lbl.text = _prompt_text
	_layout()
	_sync_ambient_visibility()


func clear_prompt() -> void:
	_prompt_text = ""
	_manual_prompt_active = false
	if _prompt_lbl != null:
		_prompt_lbl.text = ""
	_sync_ambient_visibility()


func show_location_banner(location_title: String, subtitle: String = "", duration_s: float = LOCATION_BANNER_DURATION_S) -> void:
	if _location_banner == null:
		return
	var clean_title := location_title.strip_edges()
	if clean_title == "":
		return
	var clean_sub := subtitle.strip_edges()
	_location_title_lbl.text = "%s · %s" % [clean_title, clean_sub] if clean_sub != "" else clean_title
	if _location_sub_lbl != null:
		_location_sub_lbl.visible = false
	_location_duration = maxf(0.5, duration_s)
	_location_timer = _location_duration
	_location_banner.modulate.a = 1.0
	_layout()
	_sync_ambient_visibility()


func set_compass_heading(yaw_rad: float, landmarks: Array = []) -> void:
	if _compass_ribbon == null:
		return
	_compass_ribbon.set_heading(yaw_rad, landmarks)


func notify_district_change(district_name: String, chronicle: Object = null, in_dungeon: bool = false) -> bool:
	var clean_name := district_name.strip_edges()
	if clean_name == "" or clean_name == _last_district_name:
		return false
	_last_district_name = clean_name
	var sub := "Beneath the Stones" if in_dungeon else _poetic_time_of_day(chronicle)
	_last_banner_key = "%s|%s" % [clean_name, "dungeon" if in_dungeon else "surface"]
	show_location_banner(clean_name, sub, LOCATION_BANNER_DURATION_S)
	return true


func set_weapon_loadout(active_slot_num: int, slot_labels: Array, active_title: String = "") -> void:
	var sig := "%d|%s|%s" % [active_slot_num, active_title, "|".join(PackedStringArray(slot_labels))]
	if sig == _last_weapon_bar_sig:
		return
	_last_weapon_bar_sig = sig
	if active_title.strip_edges() != "":
		_weapon_name = active_title.strip_edges()
		if _weapon_lbl != null:
			_weapon_lbl.text = _weapon_name.to_upper()
	for i in _weapon_slot_lbls.size():
		var lbl := _weapon_slot_lbls[i]
		var short_txt := String(slot_labels[i]) if i < slot_labels.size() else ""
		var is_cur := (i + 1) == active_slot_num
		lbl.text = "%d:%s" % [i + 1, short_txt] if short_txt != "" else str(i + 1)
		lbl.add_theme_color_override(&"font_color", Color("#f4d998") if is_cur else Color("#9e9584"))
	_layout()


func show_combat_target(target_name: String, hp_ratio: float, subtitle: String = "", duration_s: float = 3.2) -> void:
	if _target_panel == null:
		return
	var clean_t := target_name.strip_edges()
	if clean_t == "":
		clear_combat_target()
		return
	_target_name_lbl.text = clean_t
	_target_sub_lbl.text = subtitle.strip_edges()
	_target_sub_lbl.visible = not subtitle.strip_edges().is_empty()
	if _target_hp_bar != null:
		_target_hp_bar.set_ratio(clampf(hp_ratio, 0.0, 1.0))
	_target_timer = maxf(0.4, duration_s)
	_target_panel.modulate.a = 1.0
	_layout()
	_sync_ambient_visibility()


func clear_combat_target() -> void:
	_target_timer = 0.0
	if _target_panel != null:
		_target_panel.visible = false
		_target_panel.modulate.a = 0.0


func is_combat_target_visible() -> bool:
	return _target_panel != null and _target_panel.visible and _target_panel.modulate.a > 0.01


func set_vitals(
	health_ratio: float,
	stamina_ratio: float,
	focus_ratio: float,
	weapon_name: String = "",
	in_combat: bool = false,
	sprinting: bool = false,
	in_water: bool = false,
	condition_tag: String = ""
) -> void:
	_vitals_health = clampf(health_ratio, 0.0, 1.0)
	_vitals_stamina = clampf(stamina_ratio, 0.0, 1.0)
	_vitals_focus = clampf(focus_ratio, 0.0, 1.0)
	_vitals_in_combat = in_combat
	_vitals_sprinting = sprinting
	_vitals_in_water = in_water
	if weapon_name.strip_edges() != "":
		_weapon_name = weapon_name.strip_edges()
	if _health_bar != null:
		_health_bar.set_ratio(_vitals_health)
	if _stamina_bar != null:
		_stamina_bar.set_ratio(_vitals_stamina)
	if _focus_bar != null:
		_focus_bar.set_ratio(_vitals_focus)
	var text_changed := false
	if _weapon_lbl != null:
		var next_wep := _weapon_name.to_upper()
		if _weapon_lbl.text != next_wep:
			_weapon_lbl.text = next_wep
			text_changed = true
	if _condition_lbl != null:
		var clean_cond := condition_tag.strip_edges()
		var next_vis := (clean_cond != "")
		if _condition_lbl.text != clean_cond or _condition_lbl.visible != next_vis:
			_condition_lbl.text = clean_cond
			_condition_lbl.visible = next_vis
			text_changed = true
	var target_a := CALM_VITALS_ALPHA if _is_vitals_calm() else ACTIVE_VITALS_ALPHA
	_vitals_alpha = target_a
	if _vitals_box != null:
		_vitals_box.modulate.a = _vitals_alpha
	if text_changed:
		_layout()


func update_state(state: Dictionary) -> void:
	if state.is_empty():
		return
	var hp_r := float(state.get("health_ratio", float(state.get("hp", 100.0)) / maxf(1.0, float(state.get("max_hp", 100.0)))))
	var stam_r := float(state.get("stamina_ratio", float(state.get("stamina", 100.0)) / maxf(1.0, float(state.get("max_stamina", 100.0)))))
	var foc_r := float(state.get("focus_ratio", float(state.get("focus", 100.0)) / maxf(1.0, float(state.get("max_focus", 100.0)))))
	var wep := String(state.get("weapon", state.get("weapon_name", _weapon_name)))
	var combat := bool(state.get("in_combat", false))
	var sprint := bool(state.get("sprinting", false))
	var water := bool(state.get("in_water", false))
	var cond := String(state.get("condition", ""))
	set_vitals(hp_r, stam_r, foc_r, wep, combat, sprint, water, cond)
	if state.has("yaw_rad") or state.has("landmarks"):
		set_compass_heading(float(state.get("yaw_rad", 0.0)), state.get("landmarks", []) as Array)
	if state.has("prompt_text"):
		var pt := String(state.get("prompt_text", ""))
		if pt.strip_edges() != "":
			show_prompt(pt)
		else:
			clear_prompt()
	if state.has("location_title"):
		show_location_banner(
			String(state.get("location_title", "")),
			String(state.get("location_subtitle", "")),
			float(state.get("banner_duration_s", LOCATION_BANNER_DURATION_S))
		)


func show_toast(msg: String, duration := 3.5) -> void:
	if _status_toast_panel == null:
		return
	_status_toast_lbl.text = _humanize_toast(msg)
	_status_toast_timer = duration
	_layout()
	_sync_ambient_visibility()


static func _humanize_toast(raw: String) -> String:
	var s := raw.strip_edges()
	if s.begins_with("Quick Saved (.rlmsav"):
		return "Journey saved."
	if s.begins_with("Loaded (.rlmsav"):
		return "Journey restored."
	return s


func tick_hud_effects(dt: float) -> void:
	var step := maxf(0.0, dt)
	if _status_toast_timer > 0.0:
		_status_toast_timer = maxf(0.0, _status_toast_timer - step)
		if _status_toast_timer <= 0.0 and _status_toast_panel != null:
			_status_toast_panel.visible = false

	if _location_timer > 0.0 and _location_banner != null:
		_location_timer = maxf(0.0, _location_timer - step)
		if _location_timer <= 0.0:
			_location_banner.visible = false
			_location_banner.modulate.a = 0.0
		else:
			var elapsed := _location_duration - _location_timer
			var a := 1.0
			if elapsed < LOCATION_FADE_IN_S:
				a = clampf(elapsed / LOCATION_FADE_IN_S, 0.0, 1.0)
			elif _location_timer < LOCATION_FADE_OUT_S:
				a = clampf(_location_timer / LOCATION_FADE_OUT_S, 0.0, 1.0)
			_location_banner.modulate.a = a
			_location_banner.visible = not is_ambient_suppressed()

	if _target_timer > 0.0 and _target_panel != null:
		_target_timer = maxf(0.0, _target_timer - step)
		if _target_timer <= 0.0:
			_target_panel.visible = false
			_target_panel.modulate.a = 0.0
		else:
			var ta := clampf(_target_timer / 0.45, 0.0, 1.0) if _target_timer < 0.45 else 1.0
			_target_panel.modulate.a = ta
			_target_panel.visible = not is_ambient_suppressed()

	if _vitals_box != null:
		var target_a := CALM_VITALS_ALPHA if _is_vitals_calm() else ACTIVE_VITALS_ALPHA
		var speed := 5.5 if target_a > _vitals_alpha else 2.2
		_vitals_alpha = move_toward(_vitals_alpha, target_a, speed * step)
		_vitals_box.modulate.a = _vitals_alpha


func _process(dt: float) -> void:
	tick_hud_effects(dt)
	_sync_compass_and_prompt_from_parent()


func _sync_compass_and_prompt_from_parent() -> void:
	var p := get_parent()
	if p == null or not is_instance_valid(p):
		return
	var actor_v: Variant = p.get("player_actor")
	if not (actor_v is Node3D) or not is_instance_valid(actor_v):
		return
	var actor := actor_v as Node3D
	var yaw := actor.rotation.y
	var face_v: Variant = actor.get("face_yaw")
	if face_v is float or face_v is int:
		yaw = float(face_v)
	var pctrl_v: Variant = p.get("player_ctrl")
	if pctrl_v != null and is_instance_valid(pctrl_v):
		var cyaw_v: Variant = pctrl_v.get("yaw")
		if cyaw_v is float or cyaw_v is int:
			yaw = float(cyaw_v)

	# Collect subtle discovered landmark bearings relative to player
	var landmarks: Array = []
	var world_v: Variant = p.get("world")
	if world_v != null and is_instance_valid(world_v):
		var anchors_v: Variant = world_v.get("anchors")
		if anchors_v is Dictionary and world_v.has_method(&"world_pos"):
			var ad: Dictionary = anchors_v as Dictionary
			for ak: String in ["tavern_door", "smithy_yard", "market_board", "dungeon_portal"]:
				if ad.has(ak):
					var wp: Vector3 = world_v.call(&"world_pos", Vector3(ad[ak]))
					var delta := wp - actor.global_position
					if Vector2(delta.x, delta.z).length() > 4.0:
						var bearing := atan2(-delta.x, -delta.z)
						landmarks.append({"bearing": bearing, "kind": ak})
	if _compass_ribbon != null:
		_compass_ribbon.set_heading(yaw, landmarks)

	# Auto proximity prompt (<= 3.0 m) when no explicit manual prompt override is set
	if not _manual_prompt_active and not _in_dungeon:
		var near_prompt := _resolve_parent_proximity_prompt(p, actor.global_position)
		if near_prompt != _prompt_text:
			_prompt_text = near_prompt
			if _prompt_lbl != null:
				_prompt_lbl.text = _prompt_text
			_layout()
			_sync_ambient_visibility()


func _resolve_parent_proximity_prompt(parent_scene: Node, player_pos: Vector3) -> String:
	var best_d := PROXIMITY_PROMPT_RADIUS_M
	var best_txt := ""

	var ce_v: Variant = parent_scene.get("combat_encounters")
	if ce_v != null and is_instance_valid(ce_v) and ce_v.has_method(&"get_nearest_interactable"):
		var actor_v: Variant = parent_scene.get("player_actor")
		var fwd := Vector3(0.0, 0.0, -1.0)
		if actor_v is Node3D and is_instance_valid(actor_v):
			var fy_v: Variant = (actor_v as Node3D).get("face_yaw")
			if fy_v is float or fy_v is int:
				var fy := float(fy_v)
				fwd = Vector3(sin(fy), 0.0, cos(fy))
		var near_ce: Dictionary = ce_v.call(&"get_nearest_interactable", player_pos, fwd, PROXIMITY_PROMPT_RADIUS_M + 0.2)
		if not near_ce.is_empty():
			var d_ce := float(near_ce.get("distance_m", 99.0))
			if d_ce <= best_d + 0.2:
				best_d = d_ce
				best_txt = String(near_ce.get("prompt", ""))

	var show_kiosks := bool(parent_scene.get("show_legacy_kiosk_props")) if parent_scene.get("show_legacy_kiosk_props") != null else true
	if show_kiosks:
		var st_v: Variant = parent_scene.get("activity_stations")
		if st_v != null and is_instance_valid(st_v) and st_v.has_method(&"find_nearest_station"):
			var near_st: Dictionary = st_v.call(&"find_nearest_station", player_pos, PROXIMITY_PROMPT_RADIUS_M)
			if not near_st.is_empty():
				var d := float(near_st.get("distance_m", 99.0))
				if d <= best_d:
					best_d = d
					best_txt = "[E] Use %s" % String(near_st.get("short_label", "Station"))

		var enc_v: Variant = parent_scene.get("road_encounters")
		if enc_v != null and is_instance_valid(enc_v) and enc_v.has_method(&"find_nearest_encounter"):
			var near_enc: Dictionary = enc_v.call(&"find_nearest_encounter", player_pos, PROXIMITY_PROMPT_RADIUS_M)
			if not near_enc.is_empty():
				var d := float(near_enc.get("distance_m", 99.0))
				if d <= best_d:
					best_d = d
					best_txt = "[E] Speak with %s" % String(near_enc.get("short_label", "Traveller"))

		var wild_v: Variant = parent_scene.get("wilderness_sites")
		if wild_v != null and is_instance_valid(wild_v) and wild_v.has_method(&"find_nearest_site"):
			var near_w: Dictionary = wild_v.call(&"find_nearest_site", player_pos, PROXIMITY_PROMPT_RADIUS_M)
			if not near_w.is_empty():
				var d := float(near_w.get("distance_m", 99.0))
				if d <= best_d:
					best_d = d
					best_txt = "[E] Inspect %s" % String(near_w.get("short_label", "Landmark"))

		var ws_v: Variant = parent_scene.get("pillar_hub")
		if ws_v != null and is_instance_valid(ws_v) and ws_v.has_method(&"find_nearest_waystone"):
			var near_ws: Dictionary = ws_v.call(&"find_nearest_waystone", player_pos, PROXIMITY_PROMPT_RADIUS_M)
			if not near_ws.is_empty():
				var d := float(near_ws.get("distance_m", 99.0))
				if d <= best_d:
					best_d = d
					best_txt = "[E] Inspect %s" % String(near_ws.get("short_label", "Notice-Post"))

	var world_v: Variant = parent_scene.get("world")
	if world_v != null and is_instance_valid(world_v) and world_v.has_method(&"world_pos"):
		var anchors_v: Variant = world_v.get("anchors")
		if anchors_v is Dictionary:
			var ad: Dictionary = anchors_v as Dictionary
			var anchor_prompts := [
				["tavern_door", "[E] Rest at the Tavern"],
				["smithy_yard", "[E] Work at the Smithy"],
				["market_board", "[E] Inspect Market Board"],
				["dungeon_portal", "[E] Descend into Hollowbone Barrow"],
			]
			for ap: Array in anchor_prompts:
				var k := String(ap[0])
				if ad.has(k):
					var wp: Vector3 = world_v.call(&"world_pos", Vector3(ad[k]))
					var d := Vector2(player_pos.x - wp.x, player_pos.z - wp.z).length()
					if d <= best_d:
						best_d = d
						best_txt = String(ap[1])
	return best_txt


static func _poetic_time_of_day(chronicle: Object) -> String:
	if chronicle == null or not chronicle.has_method(&"get_tick"):
		return "Golden Afternoon"
	var tick := int(chronicle.call(&"get_tick"))
	var hour := (tick / 60) % 24
	if hour >= 5 and hour <= 7:
		return "Early Dawn"
	if hour >= 8 and hour <= 11:
		return "Crisp Morning"
	if hour >= 12 and hour <= 14:
		return "High Sun"
	if hour >= 15 and hour <= 17:
		return "Golden Afternoon"
	if hour >= 18 and hour <= 20:
		return "Amber Dusk"
	return "Starlit Night"


static func _lock_top_left_anchors(ctrl: Control) -> void:
	ctrl.anchor_left = 0.0
	ctrl.anchor_top = 0.0
	ctrl.anchor_right = 0.0
	ctrl.anchor_bottom = 0.0
	ctrl.grow_horizontal = Control.GROW_DIRECTION_END
	ctrl.grow_vertical = Control.GROW_DIRECTION_END
	ctrl.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	ctrl.size_flags_vertical = Control.SIZE_SHRINK_BEGIN


static func _clamp_to_safe_zone(
	pos: Vector2,
	sz: Vector2,
	vs: Vector2,
	pad_x: float = 24.0,
	pad_top: float = 14.0,
	pad_bottom: float = 20.0
) -> Vector2:
	var max_x := maxf(pad_x, vs.x - sz.x - pad_x)
	var max_y := maxf(pad_top, vs.y - sz.y - pad_bottom)
	return Vector2(clampf(pos.x, pad_x, max_x), clampf(pos.y, pad_top, max_y))


func _build_hud() -> void:
	# 1. Top-center thin translucent Cardinal Compass Ribbon (zero colored pill boxes)
	_compass_ribbon = _CompassRibbon.new()
	_compass_ribbon.name = "CompassRibbon"
	_compass_ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_compass_ribbon.rotation = 0.0
	_lock_top_left_anchors(_compass_ribbon)
	add_child(_compass_ribbon)

	# 2. Upper-center transient Location / Time-of-Day arrival banner (auto-fades after 3.5 s)
	_location_banner = PanelContainer.new()
	_location_banner.name = "LocationBanner"
	_location_banner.visible = false
	_location_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_location_banner.rotation = 0.0
	_lock_top_left_anchors(_location_banner)
	var loc_sb := StyleBoxFlat.new()
	loc_sb.bg_color = Color(0.08, 0.07, 0.06, 0.54)
	loc_sb.border_color = Color(0.78, 0.64, 0.36, 0.72)
	loc_sb.border_width_top = 1
	loc_sb.border_width_bottom = 1
	loc_sb.border_width_left = 0
	loc_sb.border_width_right = 0
	loc_sb.content_margin_left = 26
	loc_sb.content_margin_right = 26
	loc_sb.content_margin_top = 8
	loc_sb.content_margin_bottom = 8
	_location_banner.add_theme_stylebox_override(&"panel", loc_sb)
	add_child(_location_banner)

	var loc_vb := VBoxContainer.new()
	loc_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	loc_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	loc_vb.add_theme_constant_override(&"separation", 2)
	loc_vb.rotation = 0.0
	_location_banner.add_child(loc_vb)

	_location_title_lbl = Label.new()
	_location_title_lbl.name = "LocationBannerTitle"
	_location_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_location_title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_location_title_lbl.rotation = 0.0
	var title_font := _SkinLib.load_font(_SkinLib.FONT_TITLE_CINZEL_SEMIBOLD)
	if title_font != null:
		_location_title_lbl.add_theme_font_override(&"font", title_font)
	_location_title_lbl.add_theme_font_size_override(&"font_size", 19)
	_location_title_lbl.add_theme_color_override(&"font_color", Color("#f4ead4"))
	loc_vb.add_child(_location_title_lbl)

	_location_sub_lbl = Label.new()
	_location_sub_lbl.name = "LocationBannerSubtitle"
	_location_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_location_sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_location_sub_lbl.visible = false
	_location_sub_lbl.rotation = 0.0
	loc_vb.add_child(_location_sub_lbl)

	# 3. Bottom-left auto-fading slim Vitals (Health, Stamina, Focus) + minimal active weapon label
	_vitals_box = VBoxContainer.new()
	_vitals_box.name = "VitalsCluster"
	_vitals_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vitals_box.add_theme_constant_override(&"separation", 5)
	_vitals_box.modulate = Color(1.0, 1.0, 1.0, CALM_VITALS_ALPHA)
	_vitals_box.rotation = 0.0
	_lock_top_left_anchors(_vitals_box)
	add_child(_vitals_box)

	_health_bar = _SlimVitalBar.new(Color("#a8322c"), Color("#261211"), Color("#9a7e4a"))
	_health_bar.name = "HealthBar"
	_health_bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_vitals_box.add_child(_health_bar)

	_stamina_bar = _SlimVitalBar.new(Color("#9e7d34"), Color("#1b1a11"), Color("#857548"))
	_stamina_bar.name = "StaminaBar"
	_stamina_bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_vitals_box.add_child(_stamina_bar)

	_focus_bar = _SlimVitalBar.new(Color("#3a6ca8"), Color("#111724"), Color("#637694"))
	_focus_bar.name = "FocusBar"
	_focus_bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_vitals_box.add_child(_focus_bar)

	var wep_row := HBoxContainer.new()
	wep_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	wep_row.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	wep_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wep_row.add_theme_constant_override(&"separation", 10)
	wep_row.rotation = 0.0
	_vitals_box.add_child(wep_row)

	var label_font := _SkinLib.tracked_font(_SkinLib.FONT_LABEL_REGULAR, 2)
	_weapon_lbl = Label.new()
	_weapon_lbl.name = "ActiveWeaponLabel"
	_weapon_lbl.text = _weapon_name.to_upper()
	_weapon_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_weapon_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_weapon_lbl.rotation = 0.0
	if label_font != null:
		_weapon_lbl.add_theme_font_override(&"font", label_font)
	_weapon_lbl.add_theme_font_size_override(&"font_size", 11)
	_weapon_lbl.add_theme_color_override(&"font_color", Color("#e8dec6"))
	wep_row.add_child(_weapon_lbl)

	_condition_lbl = Label.new()
	_condition_lbl.name = "ConditionTagLabel"
	_condition_lbl.text = ""
	_condition_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_condition_lbl.visible = false
	_condition_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_condition_lbl.rotation = 0.0
	if label_font != null:
		_condition_lbl.add_theme_font_override(&"font", label_font)
	_condition_lbl.add_theme_font_size_override(&"font_size", 11)
	_condition_lbl.add_theme_color_override(&"font_color", Color("#c8dcf0"))
	wep_row.add_child(_condition_lbl)

	# Sleek compact 4-slot quick-swap strip nested right inside the auto-fading vitals cluster
	_weapon_slots_row = HBoxContainer.new()
	_weapon_slots_row.name = "WeaponSlotsRow"
	_weapon_slots_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	_weapon_slots_row.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_weapon_slots_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_weapon_slots_row.add_theme_constant_override(&"separation", 8)
	_weapon_slots_row.rotation = 0.0
	_vitals_box.add_child(_weapon_slots_row)
	_weapon_slot_lbls.clear()
	var default_slots := ["1:Sword", "2:Axe", "3:Bow", "4:Staff"]
	for si in 4:
		var sl_lbl := Label.new()
		sl_lbl.name = "WeaponSlot_%d" % (si + 1)
		sl_lbl.text = default_slots[si]
		sl_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		sl_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sl_lbl.rotation = 0.0
		if label_font != null:
			sl_lbl.add_theme_font_override(&"font", label_font)
		sl_lbl.add_theme_font_size_override(&"font_size", 10)
		sl_lbl.add_theme_color_override(&"font_color", Color("#f4d998") if si == 0 else Color("#9e9584"))
		_weapon_slots_row.add_child(sl_lbl)
		_weapon_slot_lbls.append(sl_lbl)

	# 3B. Transient Combat Target Health Indicator (hidden completely during peaceful exploration!)
	_target_panel = PanelContainer.new()
	_target_panel.name = "CombatTargetBanner"
	_target_panel.visible = false
	_target_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_target_panel.rotation = 0.0
	_lock_top_left_anchors(_target_panel)
	var tgt_sb := StyleBoxFlat.new()
	tgt_sb.bg_color = Color(0.08, 0.06, 0.06, 0.62)
	tgt_sb.border_color = Color(0.72, 0.38, 0.30, 0.72)
	tgt_sb.border_width_top = 1
	tgt_sb.border_width_bottom = 1
	tgt_sb.border_width_left = 0
	tgt_sb.border_width_right = 0
	tgt_sb.content_margin_left = 18
	tgt_sb.content_margin_right = 18
	tgt_sb.content_margin_top = 5
	tgt_sb.content_margin_bottom = 6
	_target_panel.add_theme_stylebox_override(&"panel", tgt_sb)
	add_child(_target_panel)

	var tgt_vb := VBoxContainer.new()
	tgt_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	tgt_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tgt_vb.add_theme_constant_override(&"separation", 3)
	tgt_vb.rotation = 0.0
	_target_panel.add_child(tgt_vb)

	var tgt_top := HBoxContainer.new()
	tgt_top.alignment = BoxContainer.ALIGNMENT_CENTER
	tgt_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tgt_top.add_theme_constant_override(&"separation", 8)
	tgt_top.rotation = 0.0
	tgt_vb.add_child(tgt_top)

	_target_name_lbl = Label.new()
	_target_name_lbl.name = "CombatTargetName"
	_target_name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_target_name_lbl.rotation = 0.0
	if title_font != null:
		_target_name_lbl.add_theme_font_override(&"font", title_font)
	_target_name_lbl.add_theme_font_size_override(&"font_size", 13)
	_target_name_lbl.add_theme_color_override(&"font_color", Color("#f5ebd6"))
	tgt_top.add_child(_target_name_lbl)

	_target_sub_lbl = Label.new()
	_target_sub_lbl.name = "CombatTargetDetail"
	_target_sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_target_sub_lbl.rotation = 0.0
	_target_sub_lbl.visible = false
	if label_font != null:
		_target_sub_lbl.add_theme_font_override(&"font", label_font)
	_target_sub_lbl.add_theme_font_size_override(&"font_size", 11)
	_target_sub_lbl.add_theme_color_override(&"font_color", Color("#e8c37a"))
	tgt_top.add_child(_target_sub_lbl)

	_target_hp_bar = _SlimVitalBar.new(Color("#b5342e"), Color("#221212"), Color("#8e6b46"))
	_target_hp_bar.name = "CombatTargetHpBar"
	_target_hp_bar.custom_minimum_size = Vector2(210.0, 6.0)
	tgt_vb.add_child(_target_hp_bar)

	# 4. Bottom-center contextual interaction prompt (hidden unless proximity / non-empty)
	_prompt_panel = PanelContainer.new()
	_prompt_panel.name = "ContextPrompt"
	_prompt_panel.visible = false
	_prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_panel.rotation = 0.0
	_lock_top_left_anchors(_prompt_panel)
	var pr_sb := StyleBoxFlat.new()
	pr_sb.bg_color = Color(0.09, 0.08, 0.07, 0.78)
	pr_sb.border_color = Color(0.76, 0.62, 0.36, 0.72)
	pr_sb.set_border_width_all(1)
	pr_sb.set_corner_radius_all(2)
	pr_sb.content_margin_left = 18
	pr_sb.content_margin_right = 18
	pr_sb.content_margin_top = 7
	pr_sb.content_margin_bottom = 7
	_prompt_panel.add_theme_stylebox_override(&"panel", pr_sb)
	add_child(_prompt_panel)

	_prompt_lbl = Label.new()
	_prompt_lbl.name = "ContextPromptLabel"
	_prompt_lbl.text = ""
	_prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_lbl.rotation = 0.0
	var body_semi := _SkinLib.load_font(_SkinLib.FONT_BODY_SEMIBOLD)
	if body_semi != null:
		_prompt_lbl.add_theme_font_override(&"font", body_semi)
	_prompt_lbl.add_theme_font_size_override(&"font_size", 16)
	_prompt_lbl.add_theme_color_override(&"font_color", Color("#f5ecd8"))
	_prompt_panel.add_child(_prompt_lbl)

	# 5. Canonical NoticeToastBar (suppressed automatically when WorldHudOrchestrator owns it)
	toast_bar = _NoticeToastBar.new()
	toast_bar.max_visible_toasts = 2
	toast_bar.toast_duration_s = 5.5
	add_child(toast_bar)

	# 6. Bottom-center transient action feedback banner (Save / Rest / Deed confirmation)
	_status_toast_panel = PanelContainer.new()
	_status_toast_panel.name = "ActionFeedbackBanner"
	_status_toast_panel.rotation = 0.0
	_status_toast_panel.visible = false
	_status_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_toast_panel.clip_contents = true
	_lock_top_left_anchors(_status_toast_panel)
	add_child(_status_toast_panel)
	_status_toast_lbl = Label.new()
	_status_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_toast_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_toast_lbl.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_status_toast_lbl.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_status_toast_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_toast_lbl.rotation = 0.0
	_status_toast_panel.add_child(_status_toast_lbl)

	# 7. In-Inn Chronicle Book modal (`B`)
	_book_modal = PanelContainer.new()
	_book_modal.name = "ChronicleBookModal"
	_book_modal.rotation = 0.0
	_book_modal.visible = false
	add_child(_book_modal)
	_book_ctrl = _ChronicleBook.new()
	_book_ctrl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_book_ctrl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_book_modal.add_child(_book_ctrl)

	# 8. Dev Worldline Divergence modal (`F8` / `Shift+W`)
	_wl_modal = PanelContainer.new()
	_wl_modal.name = "WorldlineModal"
	_wl_modal.rotation = 0.0
	_wl_modal.visible = false
	add_child(_wl_modal)
	_wl_ctrl = _WorldlineView.new()
	_wl_ctrl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wl_ctrl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_wl_modal.add_child(_wl_ctrl)

	# 9. On-demand Local Valley Map, Journal, Quests & Market Ledger modal (`M`)
	_map_modal = PanelContainer.new()
	_map_modal.name = "ValleyMapModal"
	_map_modal.rotation = 0.0
	_map_modal.visible = false
	add_child(_map_modal)

	var mh := HBoxContainer.new()
	mh.add_theme_constant_override(&"separation", 18)
	mh.rotation = 0.0
	_map_modal.add_child(mh)

	_map_canvas = Control.new()
	_map_canvas.custom_minimum_size = Vector2(500, 540)
	_map_canvas.rotation = 0.0
	_map_canvas.draw.connect(_draw_valley_map)
	mh.add_child(_map_canvas)

	var rv := VBoxContainer.new()
	rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rv.add_theme_constant_override(&"separation", 8)
	rv.rotation = 0.0
	mh.add_child(rv)

	var q_hdr := Label.new()
	q_hdr.text = "ACTIVE RUMOURS & TASKS"
	q_hdr.theme_type_variation = &"SectionLabel"
	q_hdr.rotation = 0.0
	rv.add_child(q_hdr)

	_map_quests_lbl = Label.new()
	_map_quests_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_map_quests_lbl.rotation = 0.0
	rv.add_child(_map_quests_lbl)

	var sep_m1 := HSeparator.new()
	sep_m1.rotation = 0.0
	rv.add_child(sep_m1)

	var m_hdr := Label.new()
	m_hdr.text = "LOCAL MARKET PRICES"
	m_hdr.theme_type_variation = &"SectionLabel"
	m_hdr.rotation = 0.0
	rv.add_child(m_hdr)

	_map_market_lbl = Label.new()
	_map_market_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_map_market_lbl.rotation = 0.0
	rv.add_child(_map_market_lbl)

	var sep_m2 := HSeparator.new()
	sep_m2.rotation = 0.0
	rv.add_child(sep_m2)

	var j_hdr := Label.new()
	j_hdr.text = "TRAVELER'S JOURNAL"
	j_hdr.theme_type_variation = &"SectionLabel"
	j_hdr.rotation = 0.0
	rv.add_child(j_hdr)

	_map_journal_lbl = Label.new()
	_map_journal_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_map_journal_lbl.rotation = 0.0
	rv.add_child(_map_journal_lbl)


func _apply_skins() -> void:
	var vs := _viewport_size()
	var vh := int(round(vs.y))
	var hud_ctx := {"is_dark_place": _in_dungeon, "dark_place": _in_dungeon}
	_hud_skin_id = _SkinLib.resolve_skin_id("hud", hud_ctx)
	var hud_theme := _SkinLib.build_theme(_hud_skin_id, text_scale, vh)
	var neutral_theme := _SkinLib.build_theme("neutral", text_scale, vh)

	var mkt_ctx := {
		"settlement_culture": _culture_id,
		"is_dark_place": _in_dungeon,
		"dark_place": _in_dungeon,
	}
	_market_skin_id = _SkinLib.resolve_skin_id("price_board", mkt_ctx)

	var book_skin := _SkinLib.resolve_skin_id("chronicle", mkt_ctx)
	var book_theme := _SkinLib.build_theme(book_skin, text_scale, vh)

	var map_skin := _SkinLib.resolve_skin_id("map", {"origin_culture": _culture_id, "is_dark_place": _in_dungeon})
	var map_theme := _SkinLib.build_theme(map_skin, text_scale, vh)

	if _status_toast_panel != null:
		_status_toast_panel.theme = hud_theme
		var toast_sb := StyleBoxFlat.new()
		if _hud_skin_id == "dark":
			toast_sb.bg_color = Color(0.05, 0.06, 0.07, 0.84)
			toast_sb.border_color = Color(0.56, 0.66, 0.74, 0.55)
		else:
			toast_sb.bg_color = Color(0.07, 0.06, 0.05, 0.82)
			toast_sb.border_color = Color(0.78, 0.64, 0.38, 0.55)
		toast_sb.border_width_top = 1
		toast_sb.border_width_bottom = 1
		toast_sb.border_width_left = 0
		toast_sb.border_width_right = 0
		toast_sb.set_corner_radius_all(3)
		toast_sb.content_margin_left = 18.0
		toast_sb.content_margin_right = 18.0
		toast_sb.content_margin_top = 8.0
		toast_sb.content_margin_bottom = 8.0
		_status_toast_panel.add_theme_stylebox_override(&"panel", toast_sb)
		_status_toast_lbl.add_theme_font_size_override(&"font_size", 14)
	if _book_modal != null:
		_book_modal.theme = book_theme
	if _wl_modal != null:
		_wl_modal.theme = neutral_theme
	if _map_modal != null:
		_map_modal.theme = map_theme
	if toast_bar != null:
		toast_bar.set_dark_override(_in_dungeon, false)


func _layout() -> void:
	var vs := _viewport_size()

	# 1. Top-center thin Cardinal Compass Ribbon
	if _compass_ribbon != null:
		_lock_top_left_anchors(_compass_ribbon)
		var cw := clampf(vs.x * 0.28, 320.0, minf(440.0, maxf(320.0, vs.x - 48.0)))
		var ch := 28.0
		_compass_ribbon.size = Vector2(cw, ch)
		_compass_ribbon.position = _clamp_to_safe_zone(Vector2(roundf((vs.x - cw) * 0.5), 14.0), Vector2(cw, ch), vs)

	# 2. Upper-center transient Location / Time-of-Day Banner
	if _location_banner != null:
		_lock_top_left_anchors(_location_banner)
		_location_banner.custom_minimum_size = Vector2(280.0, 0.0)
		_location_banner.reset_size()
		var lmin := _location_banner.get_combined_minimum_size()
		var lw := clampf(maxf(280.0, maxf(_location_banner.size.x, lmin.x)), 280.0, maxf(280.0, vs.x - 48.0))
		var lh := clampf(maxf(36.0, maxf(_location_banner.size.y, lmin.y)), 36.0, 96.0)
		_location_banner.size = Vector2(lw, lh)
		_location_banner.position = _clamp_to_safe_zone(Vector2(roundf((vs.x - lw) * 0.5), 62.0), Vector2(lw, lh), vs)

	# 2B. Upper-center transient Combat Target Indicator (only visible in active combat)
	if _target_panel != null:
		_lock_top_left_anchors(_target_panel)
		_target_panel.custom_minimum_size = Vector2(246.0, 0.0)
		_target_panel.reset_size()
		var tmin := _target_panel.get_combined_minimum_size()
		var tw := clampf(maxf(246.0, maxf(_target_panel.size.x, tmin.x)), 246.0, maxf(246.0, vs.x - 48.0))
		var th := clampf(maxf(36.0, maxf(_target_panel.size.y, tmin.y)), 36.0, 84.0)
		_target_panel.size = Vector2(tw, th)
		_target_panel.position = _clamp_to_safe_zone(Vector2(roundf((vs.x - tw) * 0.5), 48.0), Vector2(tw, th), vs)

	# 3. Bottom-left slim auto-fading Vitals & Weapon cluster (strictly left-anchored inside safe zone)
	if _vitals_box != null:
		_lock_top_left_anchors(_vitals_box)
		var bw := clampf(vs.x * 0.13, 168.0, 210.0)
		for bar: _SlimVitalBar in [_health_bar, _stamina_bar, _focus_bar]:
			if bar != null:
				bar.custom_minimum_size = Vector2(bw, 7.0)
		_vitals_box.reset_size()
		var vmin := _vitals_box.get_combined_minimum_size()
		var vw_box := clampf(maxf(bw, maxf(_vitals_box.size.x, vmin.x)), bw, maxf(bw, vs.x - 48.0))
		var vh_box := clampf(maxf(54.0, maxf(_vitals_box.size.y, vmin.y)), 54.0, 120.0)
		_vitals_box.size = Vector2(vw_box, vh_box)
		_vitals_box.position = _clamp_to_safe_zone(
			Vector2(24.0, vs.y - vh_box - 22.0),
			Vector2(vw_box, vh_box),
			vs,
			24.0,
			14.0,
			20.0
		)

	# 4. Bottom-center contextual interact prompt
	if _prompt_panel != null:
		_lock_top_left_anchors(_prompt_panel)
		_prompt_panel.custom_minimum_size = Vector2(180.0, 0.0)
		_prompt_panel.reset_size()
		var pmin := _prompt_panel.get_combined_minimum_size()
		var pw := clampf(maxf(180.0, maxf(_prompt_panel.size.x, pmin.x)), 180.0, maxf(180.0, vs.x - 48.0))
		var ph := clampf(maxf(34.0, maxf(_prompt_panel.size.y, pmin.y)), 34.0, 84.0)
		_prompt_panel.size = Vector2(pw, ph)
		_prompt_panel.position = _clamp_to_safe_zone(
			Vector2(roundf((vs.x - pw) * 0.5), vs.y - ph - 48.0),
			Vector2(pw, ph),
			vs,
			24.0,
			14.0,
			20.0
		)

	# 5. Bottom-center transient feedback banner (strictly above prompt; explicit inner width prevents 2-pass inflation)
	if _status_toast_panel != null:
		_lock_top_left_anchors(_status_toast_panel)
		var sw := clampf(vs.x * 0.34, 320.0, minf(560.0, maxf(320.0, vs.x - 48.0)))
		var inner_sw := maxf(200.0, sw - 36.0)
		if _status_toast_lbl != null:
			_status_toast_lbl.custom_minimum_size = Vector2(inner_sw, 0.0)
			_status_toast_lbl.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			_status_toast_lbl.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		var est_sh := 38.0
		if _status_toast_lbl != null and not _status_toast_lbl.text.is_empty():
			var f: Font = _status_toast_lbl.get_theme_font(&"font")
			var line_h := maxf(18.0, f.get_height(14) if f != null else 18.0)
			if f != null:
				var ms := f.get_multiline_string_size(
					_status_toast_lbl.text,
					HORIZONTAL_ALIGNMENT_CENTER,
					inner_sw,
					14,
					-1,
					TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_GRAPHEME_BOUND
				)
				est_sh = maxf(line_h, ms.y) + 16.0
			else:
				est_sh = line_h + 16.0
		var sh_actual := clampf(ceilf(est_sh), 36.0, 96.0)
		_status_toast_panel.custom_minimum_size = Vector2(sw, 0.0)
		_status_toast_panel.size = Vector2(sw, sh_actual)
		_status_toast_panel.position = _clamp_to_safe_zone(
			Vector2(roundf((vs.x - sw) * 0.5), vs.y - sh_actual - 96.0),
			Vector2(sw, sh_actual),
			vs,
			24.0,
			14.0,
			20.0
		)

	# 6. Modals
	if _book_modal != null:
		var bw := clampf(vs.x * 0.60, 820.0, 960.0)
		var bh := clampf(vs.y * 0.80, 620.0, 740.0)
		_book_modal.position = Vector2((vs.x - bw) * 0.5, (vs.y - bh) * 0.5)
		_book_modal.size = Vector2(bw, bh)

	if _wl_modal != null:
		var ww := clampf(vs.x * 0.88, 1080.0, 1440.0)
		var wh := clampf(vs.y * 0.86, 680.0, 790.0)
		_wl_modal.position = Vector2((vs.x - ww) * 0.5, (vs.y - wh) * 0.5)
		_wl_modal.size = Vector2(ww, wh)

	if _map_modal != null:
		var mpw := clampf(vs.x * 0.74, 980.0, 1180.0)
		var mph := clampf(vs.y * 0.76, 600.0, 690.0)
		_map_modal.position = Vector2((vs.x - mpw) * 0.5, (vs.y - mph) * 0.5)
		_map_modal.size = Vector2(mpw, mph)


func refresh(session: ValleySession, _world: ValleyWorld, _cam_label: String, in_dungeon: bool) -> void:
	_cached_session = session
	if session == null or session.chronicle == null:
		return
	refresh_count += 1
	var sid := session.active_settlement_id
	var sname := session.settlement_name(sid)
	var cult := session.settlement_culture(sid)
	if cult != _culture_id or in_dungeon != _in_dungeon:
		_culture_id = cult
		_in_dungeon = in_dungeon
		_apply_skins()

	# Trigger transient 3.5 s Location / Time-of-Day banner on arrival or transition
	var loc_name := "Hollowbone Barrow" if in_dungeon else (_last_district_name if _last_district_name != "" else sname)
	var loc_sub := "Beneath the Stones" if in_dungeon else _poetic_time_of_day(session.chronicle)
	var banner_key := "%s|%s" % [loc_name, "dungeon" if in_dungeon else "surface"]
	if banner_key != _last_banner_key:
		_last_banner_key = banner_key
		show_location_banner(loc_name, loc_sub, LOCATION_BANNER_DURATION_S)

	# Sync vitals from live session
	var pstate := session.surfaces.player_state(active_slot) if session.surfaces.has_player(active_slot) else {}
	var hp_ratio := clampf(float(pstate.get("hp", 100)) / 100.0, 0.0, 1.0)
	var nst: Dictionary = session.needs.state_of(active_slot)
	var sst: Dictionary = session.swim.state_of(active_slot)
	var stam_ratio := clampf(float(nst.get("stamina_regen_mult", 1.0)), 0.0, 1.0)
	var breath_ratio := clampf(float(sst.get("breath", 100.0)) / 100.0, 0.0, 1.0)
	var in_water := bool(sst.get("in_water", false)) or bool(sst.get("swimming", false))
	var cond_parts: PackedStringArray = []
	if bool(sst.get("swimming", false)):
		cond_parts.append("Swimming")
	elif bool(sst.get("in_water", false)):
		cond_parts.append("Wading")
	if float(nst.get("cold", 0.0)) >= 35.0:
		cond_parts.append("Chilled")
	elif float(nst.get("wetness", 0.0)) >= 45.0:
		cond_parts.append("Soaked")

	var in_combat := false
	var sprinting := false
	var p := get_parent()
	if p != null and is_instance_valid(p):
		var actor_v: Variant = p.get("player_actor")
		if actor_v != null and is_instance_valid(actor_v):
			var fsm_v: Variant = actor_v.get("fsm")
			if fsm_v != null and fsm_v.has_method(&"is_attack"):
				in_combat = bool(fsm_v.call(&"is_attack"))
			var sp_v: Variant = actor_v.get("sprint")
			if sp_v is bool:
				sprinting = bool(sp_v)
			var vit_v: Variant = actor_v.get("vitals")
			if vit_v != null:
				var vhp: Variant = vit_v.get("hp")
				var vmhp: Variant = vit_v.get("max_hp")
				var vst: Variant = vit_v.get("stamina")
				var vmst: Variant = vit_v.get("max_stamina")
				if (vhp is float or vhp is int) and (vmhp is float or vmhp is int) and float(vmhp) > 0.0:
					hp_ratio = minf(hp_ratio, clampf(float(vhp) / float(vmhp), 0.0, 1.0))
				if (vst is float or vst is int) and (vmst is float or vmst is int) and float(vmst) > 0.0:
					stam_ratio = minf(stam_ratio, clampf(float(vst) / float(vmst), 0.0, 1.0))
		var ce_v: Variant = p.get("combat_encounters")
		if ce_v != null and is_instance_valid(ce_v) and ce_v.has_method(&"is_player_in_combat"):
			in_combat = in_combat or bool(ce_v.call(&"is_player_in_combat"))

	set_vitals(hp_ratio, stam_ratio, breath_ratio, _weapon_name, in_combat, sprinting, in_water, " · ".join(cond_parts))
	_sync_ambient_visibility()

	if _map_modal != null and _map_modal.visible:
		_refresh_map_modal(session)
	_layout()


func toggle_chronicle_book(session: ValleySession) -> bool:
	if _book_modal == null:
		return false
	var next_vis := not _book_modal.visible
	close_all_overlays()
	if next_vis and session != null:
		_book_ctrl.open_for_settlement(session.chronicle, session.active_settlement_id, active_slot, session.quest_log)
		_book_modal.visible = true
		_layout()
		_sync_ambient_visibility()
	return _book_modal.visible


func toggle_worldline(session: ValleySession, deed_name := "burn_granary") -> bool:
	if _wl_modal == null:
		return false
	var next_vis := not _wl_modal.visible
	close_all_overlays()
	if next_vis and session != null:
		var rep := _WorldlineView.run_scenario({
			preset = session.preset_name,
			seed = session.world_seed,
			jump_in_year = session.jump_in_year,
			settlement_id = session.active_settlement_id,
			deed = deed_name,
			forward_days = 5,
			player_slot = active_slot,
		})
		_wl_ctrl.display_report(rep)
		_wl_modal.visible = true
		_layout()
		_sync_ambient_visibility()
	return _wl_modal.visible


func toggle_local_map(session: ValleySession) -> bool:
	if _map_modal == null:
		return false
	var next_vis := not _map_modal.visible
	close_all_overlays()
	if next_vis and session != null:
		_cached_session = session
		_refresh_map_modal(session)
		_map_modal.visible = true
		_layout()
		_sync_ambient_visibility()
		_map_canvas.queue_redraw()
	return _map_modal.visible


func _refresh_map_modal(session: ValleySession) -> void:
	var qlines: PackedStringArray = []
	for q: Dictionary in session.quest_director.get_all_quests().slice(0, 6):
		var st := String(q.get("state", "active")).to_upper()
		var clk_d: Dictionary = q.get("clock", {}) if q.get("clock") is Dictionary else {}
		var surfs: Dictionary = q.get("surfaces", {}) if q.get("surfaces") is Dictionary else {}
		var clk := "%dd left" % int(clk_d.get("days_remaining", 0)) if st == "ACTIVE" else st.capitalize()
		qlines.append("• %s (%s) — %s" % [
			String(surfs.get("title", q.get("quest_id", ""))),
			String(q.get("settlement_name", "")),
			clk,
		])
	if qlines.is_empty():
		qlines.append("The valley is quiet for now. Listen at the tavern or walk the square for news.")
	_map_quests_lbl.text = "\n".join(qlines)

	if _map_market_lbl != null:
		var pb := session.price_board(session.active_settlement_id)
		var mlines: PackedStringArray = []
		for r: Dictionary in pb.get("goods", []).slice(0, 5):
			mlines.append("• %s — Buy %d cp / Sell %d cp (%s)" % [
				String(r["label"]),
				int(r["shop_buy_cp"]),
				int(r["shop_sell_cp"]),
				String(r["band"]).capitalize(),
			])
		_map_market_lbl.text = "\n".join(mlines) if not mlines.is_empty() else "Market prices unavailable."

	var pstate := session.surfaces.player_state(active_slot) if session.surfaces.has_player(active_slot) else {}
	var jlines: PackedStringArray = []
	var jarr: Array = pstate.get("journal", [])
	for i in range(maxi(0, jarr.size() - 5), jarr.size()):
		var je: Dictionary = jarr[i]
		jlines.append("• %s: %s" % [String(je.get("title", "")), String(je.get("body", ""))])
	if session.notice_feed != null and session.notice_feed.has_slot(active_slot):
		var nf_j: Array = session.notice_feed.get_journal(active_slot)
		for i in range(maxi(0, nf_j.size() - 3), nf_j.size()):
			var ne: Dictionary = nf_j[i]
			jlines.append("• %s" % String(ne.get("text", "")))
	if jlines.is_empty():
		jlines.append("No journal entries yet. Rest at an inn, work a shift, trade, or wander the roads.")
	_map_journal_lbl.text = "\n".join(jlines)
	if _map_canvas != null:
		_map_canvas.queue_redraw()


func _draw_valley_map() -> void:
	if _map_canvas == null or _cached_session == null:
		return
	var sz := _map_canvas.size
	_map_canvas.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.14, 0.13, 0.10, 1.0))
	_map_canvas.draw_rect(Rect2(Vector2(2, 2), sz - Vector2(4, 4)), Color(0.68, 0.54, 0.32, 0.9), false, 2.0)

	var to_px := func(pos_m: Vector2) -> Vector2:
		var u := (pos_m.x + 1000.0) / 2000.0
		var v := (pos_m.y + 1000.0) / 2000.0
		return Vector2(lerpf(36.0, sz.x - 36.0, u), lerpf(44.0, sz.y - 44.0, v))

	var vm := _cached_session.valley_map
	for r: Dictionary in vm.roads:
		_map_canvas.draw_line(to_px.call(r["a"]), to_px.call(r["b"]), Color(0.64, 0.56, 0.40, 0.8), 3.0)

	var font := ThemeDB.fallback_font
	_map_canvas.draw_string(font, Vector2(14, 24), "THE LIVING VALLEY", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.96, 0.86, 0.62))

	for h: Dictionary in vm.hamlets:
		var pt: Vector2 = to_px.call(h["pos_m"])
		var fam := bool(h["famine"])
		var burn := bool(h["burned_granary"])
		var col := Color(0.92, 0.28, 0.22) if (fam or burn) else Color(0.38, 0.78, 0.44)
		_map_canvas.draw_circle(pt, 11.0, col)
		_map_canvas.draw_circle(pt, 11.0, Color(0.96, 0.90, 0.74), false, 2.0)
		var lbl := "%s (%s)" % [String(h["name"]), String(h["biome"]).replace("_", " ").capitalize()]
		_map_canvas.draw_string(font, pt + Vector2(-58, -16), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.96, 0.94, 0.86))

	for z: Dictionary in vm.zones:
		var pt: Vector2 = to_px.call(z["pos_m"])
		var zcol := Color(0.66, 0.42, 0.88) if String(z["kind"]) == "dungeon" else Color(0.28, 0.76, 0.62)
		_map_canvas.draw_rect(Rect2(pt - Vector2(8, 8), Vector2(16, 16)), zcol)
		_map_canvas.draw_string(font, pt + Vector2(-48, 22), String(z["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.84, 0.88, 0.96))

	for c: Dictionary in vm.active_road_caravans(8):
		var pt: Vector2 = to_px.call(c["pos_m"])
		_map_canvas.draw_circle(pt, 5.5, Color(0.98, 0.82, 0.26))


# ==============================================================================
# Diegetic Custom-Drawn Widgets (Zero Pill Boxes, 100% Upright)
# ==============================================================================

class _CompassRibbon extends Control:
	const CARDINALS: Array[Dictionary] = [
		{"deg": 0.0, "label": "N", "major": true},
		{"deg": 45.0, "label": "NE", "major": false},
		{"deg": 90.0, "label": "E", "major": true},
		{"deg": 135.0, "label": "SE", "major": false},
		{"deg": 180.0, "label": "S", "major": true},
		{"deg": 225.0, "label": "SW", "major": false},
		{"deg": 270.0, "label": "W", "major": true},
		{"deg": 315.0, "label": "NW", "major": false},
	]
	var heading_rad: float = 0.0
	var landmarks: Array = []
	var _font: Font = null

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		rotation = 0.0
		_font = _SkinLib.load_font(_SkinLib.FONT_LABEL_REGULAR)
		if _font == null:
			_font = ThemeDB.fallback_font

	func set_heading(yaw_rad: float, p_landmarks: Array = []) -> void:
		var changed := absf(yaw_rad - heading_rad) > 0.002 or p_landmarks.size() != landmarks.size()
		heading_rad = yaw_rad
		landmarks = p_landmarks
		if changed:
			queue_redraw()

	func _draw() -> void:
		var sz := size
		if sz.x < 40.0 or sz.y < 12.0:
			return
		var mid_x := sz.x * 0.5
		# Soft translucent ribbon backdrop + fine gilt rules
		draw_rect(Rect2(0.0, 2.0, sz.x, sz.y - 4.0), Color(0.06, 0.05, 0.04, 0.34))
		draw_line(Vector2(18.0, 2.0), Vector2(sz.x - 18.0, 2.0), Color(0.76, 0.63, 0.38, 0.45), 1.0)
		draw_line(Vector2(18.0, sz.y - 2.0), Vector2(sz.x - 18.0, sz.y - 2.0), Color(0.76, 0.63, 0.38, 0.32), 1.0)

		# Center brass heading notch
		draw_polygon(
			PackedVector2Array([Vector2(mid_x - 4.0, 0.0), Vector2(mid_x + 4.0, 0.0), Vector2(mid_x, 5.0)]),
			PackedColorArray([Color(0.90, 0.76, 0.46, 0.85)])
		)

		var heading_deg := fposmod(rad_to_deg(-heading_rad), 360.0)
		var px_per_deg := sz.x / 170.0

		# Fine 15-degree tick marks
		for t_deg in range(0, 360, 15):
			var diff := wrapf(float(t_deg) - heading_deg, -180.0, 180.0)
			var x := mid_x + diff * px_per_deg
			if x < 16.0 or x > sz.x - 16.0:
				continue
			var edge_fade := clampf(1.0 - absf(x - mid_x) / (sz.x * 0.48), 0.0, 1.0)
			if t_deg % 45 != 0:
				draw_line(Vector2(x, sz.y - 7.0), Vector2(x, sz.y - 3.0), Color(0.84, 0.78, 0.64, 0.36 * edge_fade), 1.0)

		# Subtle discovered landmark diamond pips
		for lm_v: Variant in landmarks:
			if not (lm_v is Dictionary):
				continue
			var lm: Dictionary = lm_v as Dictionary
			var b_deg := fposmod(rad_to_deg(float(lm.get("bearing", 0.0))), 360.0)
			var diff := wrapf(b_deg - heading_deg, -180.0, 180.0)
			var x := mid_x + diff * px_per_deg
			if x < 18.0 or x > sz.x - 18.0:
				continue
			var edge_fade := clampf(1.0 - absf(x - mid_x) / (sz.x * 0.47), 0.0, 1.0)
			var py := sz.y - 6.0
			var pip_col := Color(0.92, 0.76, 0.42, 0.85 * edge_fade)
			draw_polygon(
				PackedVector2Array([Vector2(x, py - 3.5), Vector2(x + 3.5, py), Vector2(x, py + 3.5), Vector2(x - 3.5, py)]),
				PackedColorArray([pip_col])
			)

		# Cardinal & intercardinal labels
		var f := _font if _font != null else ThemeDB.fallback_font
		for c: Dictionary in CARDINALS:
			var c_deg := float(c["deg"])
			var diff := wrapf(c_deg - heading_deg, -180.0, 180.0)
			var x := mid_x + diff * px_per_deg
			if x < 18.0 or x > sz.x - 18.0:
				continue
			var edge_fade := clampf(1.0 - absf(x - mid_x) / (sz.x * 0.47), 0.0, 1.0)
			var lbl := String(c["label"])
			var is_maj := bool(c["major"])
			var fsz := 12 if is_maj else 10
			var col := Color(0.96, 0.89, 0.72, 0.92 * edge_fade) if is_maj else Color(0.84, 0.79, 0.68, 0.70 * edge_fade)
			var tw := f.get_string_size(lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
			draw_string(f, Vector2(x - tw * 0.5, 17.5), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, col)


class _SlimVitalBar extends Control:
	var fill_color: Color
	var bg_color: Color
	var border_color: Color
	var ratio: float = 1.0

	func _init(p_fill: Color = Color("#a8322c"), p_bg: Color = Color("#1a1412"), p_border: Color = Color("#8c7344")) -> void:
		fill_color = p_fill
		bg_color = p_bg
		border_color = p_border
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		rotation = 0.0
		custom_minimum_size = Vector2(184.0, 7.0)

	func set_ratio(r: float) -> void:
		var nr := clampf(r, 0.0, 1.0)
		if absf(nr - ratio) > 0.002:
			ratio = nr
			queue_redraw()

	func _draw() -> void:
		var sz := size
		if sz.x <= 2.0 or sz.y <= 2.0:
			return
		draw_rect(Rect2(Vector2.ZERO, sz), bg_color)
		var fill_w := maxf(0.0, (sz.x - 2.0) * ratio)
		if fill_w > 0.5:
			draw_rect(Rect2(1.0, 1.0, fill_w, maxf(1.0, sz.y - 2.0)), fill_color)
		draw_rect(Rect2(Vector2.ZERO, sz), Color(border_color.r, border_color.g, border_color.b, 0.68), false, 1.0)
