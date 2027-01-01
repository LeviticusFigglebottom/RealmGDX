class_name ValleyHUD
extends CanvasLayer
## The gameplay HUD (surface S06), drawn in `hud_iron`: dark forged iron, low and sharp, no panels.
##
##   top centre     compass blade with a gilt heading notch; under it the lock-on target bar or, on arrival,
##                  the place name in gilt letters between two flourishes (they share one slot)
##   bottom left    forged crest and three enamel bars (health, stamina, focus), each with a glyph stud
##   bottom right   four diamond weapon sockets on an iron rail, the weapon in hand in the lit socket
##   bottom centre  interact prompt (key cap + words) and, above the caption line, the action feedback line
##   centre         crosshair; lock-on marker projected onto the locked target
##
## Every cluster is anchored inside the safe frame (32 du; held to 16:9 in the middle of wider screens) and
## sizes itself from its content. Text sits on a soft wash with an outline, so it holds 4.5:1 over sky and snow.
## Chronicle book, worldline and the local map open as centred windows, never full screen.
##
## Camera and combat API (see docs/visual-audit/ui/README.md): set_crosshair(), set_crosshair_spread(),
## set_lock_on_world(), set_lock_on_canvas(), clear_lock_on(), show_combat_target(), set_target_poise().
## One HUD per player: keyed by `active_slot` (no player singletons, no RNG).

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const _SkinLib = preload("res://ui/ui_skin.gd")
const LandOf := preload("res://world/region/land_of.gd")
const _NoticeToastBar = preload("res://ui/notice_toast_bar.gd")
const _ChronicleBook = preload("res://ui/chronicle_book.gd")
const _WorldlineView = preload("res://ui/worldline_view.gd")
const _WorldlineLedger = preload("res://ui/worldline_ledger.gd")
const _PadNav = preload("res://ui/kit/pad_nav.gd")
const _Art = preload("res://ui/kit/ui_art.gd")
const _Metrics = preload("res://ui/kit/ui_metrics.gd")
const _UiWindow = preload("res://ui/kit/ui_window.gd")
const _Layout = preload("res://ui/kit/hud_layout.gd")
const _HelpT = preload("res://ui/hud/controls_help.gd")
const _KeyCapKit = preload("res://ui/kit/ui_keycap.gd")

## At rest the corners stand back, but a full bar must still read on grass, on timber and at night (owner's lead, 12-23:
## at 0.35 and 0.45 they sank into both). corner_ground() lays a thin dark under them for the same reason.
const CALM_VITALS_ALPHA := 0.75
const ACTIVE_VITALS_ALPHA := 1.0
## Stamina share under which the groove breathes (P3 combat feel: warn before an action is refused).
const STAMINA_LOW := 0.25
const CALM_WEAPONS_ALPHA := 0.75
const LOCATION_BANNER_DURATION_S := 3.5
const LOCATION_FADE_IN_S := 0.40
const LOCATION_FADE_OUT_S := 0.85
const PROXIMITY_PROMPT_RADIUS_M := 3.0
## Reach of the smithy's work, from the forge's centre (the building is about 10 x 7 m).
const SMITHY_REACH_M := 6.5

const INK := Color("#f2e8d2")
const INK_MUTED := Color("#d8ccb0")
const GILT := Color("#f0d48c")
const INK_DARK_PLACE := Color("#dce4ec")
const GILT_DARK_PLACE := Color("#b9c8d6")
const COL_HEALTH := Color("#c23a30")
const COL_STAMINA := Color("#6aa84a")
const COL_FOCUS := Color("#4f82c4")

## Crosshair styles for set_crosshair().
const CROSSHAIR_NONE := &"none"
const CROSSHAIR_DOT := &"dot"        # first person, hands free
const CROSSHAIR_AIM := &"aim"        # bow drawn or staff raised: ticks close in as spread falls

var active_slot: int = 0
var text_scale: float = 1.0
var external_orchestrator_active: bool = false
## `16_9` keeps the clusters in the middle 16:9 of a wider screen; `full` spreads them to the safe edges.
var hud_frame_mode: String = "16_9"

var toast_bar: _NoticeToastBar

var _hud_skin_id: String = "neutral"
var _market_skin_id: String = "hearthfolk"
var _in_dungeon: bool = false
var _culture_id: String = "hearthfolk"
var _external_suppressed: bool = false

var _root: Control
var _frame: Control
## HudLayout region holders inside the frame: each cluster is pinned inside its own region (game/ui/kit/hud_layout.gd).
var _holders: Dictionary = {}
## The controls help (F1): the valley's keys as key caps, in the layout's `help` region.
var controls_help: _HelpT = null
var _dialogue_open := false
var _combat_stamina := -1.0
## Reduced motion (the player's motion_reduction): HUD warnings hold steady instead of breathing.
var steady_cues := false:
	set(v):
		steady_cues = v
		if _stamina_bar != null:
			_stamina_bar.steady = v
		if _target_poise_bar != null:
			_target_poise_bar.steady = v

var _compass_ribbon: _CompassRibbon
var _location_banner: PanelContainer
var _location_title_lbl: Label
var _location_sub_lbl: Label
var _location_timer: float = 0.0
var _location_duration: float = LOCATION_BANNER_DURATION_S
var _last_banner_key: String = ""

var _vitals_box: HBoxContainer
var _crest: _ArtPiece
var _health_bar: _VitalBar
var _stamina_bar: _VitalBar
var _focus_bar: _VitalBar
var _condition_lbl: Label
var _vitals_health: float = 1.0
var _vitals_stamina: float = 1.0
var _vitals_focus: float = 1.0
var _vitals_in_combat: bool = false
var _vitals_sprinting: bool = false
var _vitals_in_water: bool = false
var _vitals_alpha: float = CALM_VITALS_ALPHA

var _weapon_box: VBoxContainer
var _weapon_lbl: Label
var _weapon_slots_row: HBoxContainer
var _weapon_slots: Array[_WeaponSlot] = []
var _last_weapon_bar_sig: String = ""
var _weapon_name: String = "Arming Sword"
var _weapons_alpha: float = CALM_WEAPONS_ALPHA
## Seconds the weapon strip stays at full strength after a weapon change, so the new name is read.
var _weapon_show_s: float = 0.0
const WEAPON_SHOW_S := 2.5

var _target_panel: PanelContainer
var _target_name_lbl: Label
var _target_sub_lbl: Label
var _target_hp_bar: _VitalBar
var _target_poise_bar: _PoiseLine
var _target_timer: float = 0.0
var _target_locked: bool = false

var refresh_count: int = 0
var _last_district_name: String = ""
var _places_near: Array[Dictionary] = []      # the few wild places on the compass, asked for every PLACES_EVERY_MS
var _places_next := 0
var _places_slot := -1

var _prompt_panel: PanelContainer
var _prompt_key: _KeyCap
var _prompt_lbl: Label
var _prompt_text: String = ""
var _manual_prompt_active: bool = false

var _status_toast_panel: PanelContainer
var _status_toast_lbl: Label
var _status_toast_timer: float = 0.0
var _eye_up := 0.0                         # how far the awareness eye is lifted now (_eye_over_feedback)

## Cloud Z first hour: the goal line, top left (HudLayout STORY_CARD): the step the player is on, in one line
## (ValleyFirstHour writes it). Hidden with the rest of the HUD while a window or a talk is up.
var _goal_panel: PanelContainer
var _goal_lbl: Label
var _goal_text := ""
## Cloud MQ play: where the goal line's next meeting is (world metres), drawn on the compass ribbon as a larger gilt
## mark; Vector3.INF for none. ValleyStories writes it (docs/cloud/mq/PLAY.md).
var goal_point := Vector3.INF
var awareness_eye: AwarenessEye
## Called with each new line the feedback line shows (ValleyFirstHour counts what reaches the screen).
var shown_hook: Callable = Callable()

var _crosshair: _Crosshair
var _crosshair_style: StringName = CROSSHAIR_NONE
var _side_mark: _SideMark
var _lock_marker: _ArtPiece
var _goal_sign: _GoalSign
var _wind_mark: _WindMark                      # cloud WE: where the wind will put the shot in hand
var _wind_on := false
var _wind_world := Vector3.ZERO
var _lock_active: bool = false
var _lock_world: Vector3 = Vector3.ZERO
var _lock_use_world: bool = false

# On-demand windows (centred, never full screen)
var _book_modal: Control
var _book_ctrl: _ChronicleBook
var _wl_modal: Control
var _wl_ctrl: _WorldlineView
# The player's Worldline (WS4): a live page over the journey's Chronicle. `_wl_modal` stays the developer viewer.
var _ledger_modal: Control
## The Realm Ledger (game/ui/ledger/): the pages over the headless panel models, built on first open.
var _realm_host: RealmLedgerHost
var _ledger_ctrl: _WorldlineLedger
var _map_modal: Control
var _map_canvas: Control
var _map_quests_lbl: Label
var _map_journal_lbl: Label
var _map_market_lbl: Label
var _cached_session: ValleySession = null


func _ready() -> void:
	layer = _Metrics.LAYER_HUD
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
	_Layout.prompt_over = 0.0
	var vp := get_viewport()
	if vp != null and vp.size_changed.is_connected(_on_viewport_resized):
		vp.size_changed.disconnect(_on_viewport_resized)


func _viewport_size() -> Vector2:
	return _Metrics.canvas_size(get_viewport())


func _on_viewport_resized() -> void:
	_layout()
	_size_windows()


func _hud_scale() -> float:
	return _Metrics.hud_text_scale(text_scale)


## Accessibility text size (0.85 to 1.75). HUD clusters follow it up to 1.35; prompt and feedback follow it fully.
func set_text_scale(v: float) -> void:
	var nv := _Metrics.text_scale(v)
	if is_equal_approx(nv, text_scale):
		return
	text_scale = nv
	if _root != null:
		_apply_skins()
		_layout()
	_size_windows()


func set_hud_frame_mode(mode: String) -> void:
	hud_frame_mode = "full" if mode == "full" else "16_9"
	_layout()


func is_any_overlay_open() -> bool:
	return (_book_modal != null and _book_modal.visible) \
		or (_wl_modal != null and _wl_modal.visible) \
		or (_ledger_modal != null and _ledger_modal.visible) \
		or (_realm_host != null and _realm_host.is_open()) \
		or (_map_modal != null and _map_modal.visible)


func close_all_overlays() -> void:
	if _book_modal != null:
		_book_modal.visible = false
	if _wl_modal != null:
		_wl_modal.visible = false
	if _ledger_modal != null:
		_ledger_modal.visible = false
	if _realm_host != null and _realm_host.is_open():
		_realm_host.close()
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
	_sync_ambient_visibility()


## A conversation (the S09 dialogue panel) is open: the prompt, feedback line, crosshair, lock marker and the help
## stand aside (the panel takes the layout's dialogue region); vitals, weapons and the compass stay.
func set_dialogue_open(on: bool) -> void:
	if _dialogue_open == on:
		return
	_dialogue_open = on
	_sync_ambient_visibility()


## The almanac stands where the place's name appears: the name waits under it.
var _almanac_open := false
func set_almanac_open(on: bool) -> void:
	_almanac_open = on
	_sync_ambient_visibility()


func set_suppressed(on: bool) -> void:
	_external_suppressed = on
	_sync_ambient_visibility()


## A window stands over the picture (a trade, a chest): what is said meanwhile waits until it is shut, and what stood there half read has the
## rest of its time then. (Its clock ran on behind the window: the line was gone when he came back.)
var _behind_window := false
static var planted_lost_behind := false    # tests only: as it was


func set_behind_window(on: bool) -> void:
	if _behind_window == on:
		return
	_behind_window = on
	if not on and _status_toast_panel != null and _status_toast_timer <= 0.0:
		_tell_next()
	_sync_ambient_visibility()


func is_ambient_suppressed() -> bool:
	return _external_suppressed or is_any_overlay_open()


func has_permanent_price_board() -> bool:
	return false


func vitals_opacity() -> float:
	if _health_bar != null:
		return _health_bar.modulate.a
	return _vitals_alpha


func words_shown() -> String:                    # as they stand on the screen, without the first key's cap
	return _prompt_lbl.text if _prompt_lbl != null and is_prompt_visible() else ""


func is_prompt_visible() -> bool:
	return _prompt_panel != null and _prompt_panel.visible


## The prompt as it was given, action marker included (for example "[@interact] Talk to Marta").
func prompt_text() -> String:
	return _prompt_text


## True when the prompt up now is another system's own (show_prompt: lane N's family, the war band, horses...), not
## the scene's pick: the interact key is that system's then (LivingValley.action_context_interact leaves it alone).
func prompt_is_manual() -> bool:
	return _manual_prompt_active and _prompt_text != ""
## The goal line's words ("" when there is none).
func goal_text() -> String:
	return _goal_text


## What the awareness eye shows (ValleyAwareness.read's row); {} puts it away.
func set_awareness(row: Dictionary) -> void:
	if awareness_eye != null and awareness_eye.show_row(row):
		_sync_ambient_visibility()


func is_goal_visible() -> bool:
	return _goal_panel != null and _goal_panel.is_visible_in_tree() and _goal_text != ""


var _goal_on_card := false            # the guided road's card is open and says the same step


## The goal is told once: while the card with the followed step is open the line steps aside. And it rests while he fights
## a dungeon's master, and below ground when the goal is not down there.
func set_goal_on_card(on: bool) -> void:
	if on != _goal_on_card:
		_goal_on_card = on
		_sync_ambient_visibility()


func set_goal(text: String) -> void:
	var t := text.strip_edges()
	if t == _goal_text or _goal_lbl == null:
		return
	_goal_text = t
	_goal_lbl.text = t
	_fit_goal()
	_sync_ambient_visibility()


## The goal's plate as large as its words: a wrapped label tells its height only once it has its width.
func _fit_goal() -> void:
	_goal_lbl.custom_minimum_size = Vector2(maxf(60.0, _snug(_goal_lbl, 380.0)), 0.0)
	_goal_lbl.size = Vector2(_goal_lbl.custom_minimum_size.x, 0.0)
	_goal_lbl.update_minimum_size()
	_goal_panel.reset_size()


## As wide as the longest of its lines when they wrap at `widest`: no bare strip is left where a word went to the next line.
static func _snug(l: Label, widest: float) -> float:
	var p := TextParagraph.new()
	p.width = widest
	p.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	p.add_string(l.text, l.get_theme_font(&"font"), l.get_theme_font_size(&"font_size"))
	var w := 0.0
	for i in p.get_line_count():
		w = maxf(w, p.get_line_width(i))
	return minf(ceilf(w) + 2.0, widest)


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
	var hide_talk := hide_ambient or _dialogue_open
	if _compass_ribbon != null:
		_compass_ribbon.visible = not hide_talk
	if _vitals_box != null:
		_vitals_box.visible = not hide_talk
	if _weapon_box != null:
		_weapon_box.visible = not hide_talk
	if _prompt_panel != null:
		_prompt_panel.visible = (not hide_talk) and (_prompt_text.strip_edges() != "")
	var target_on := _target_timer > 0.0 or _target_locked
	if _target_panel != null:
		_target_panel.visible = (not hide_ambient) and target_on
	if _location_banner != null:
		# The place name and the target bar share one slot; the target wins. In a fight the place name is not
		# news, and it would sit over the wind-up marker of the enemy in front of a first-person eye.
		_location_banner.visible = (not hide_talk) and (not _almanac_open) and _alone_s <= 0.0 and (_location_timer > 0.0) and not target_on and not _vitals_in_combat
	if _status_toast_panel != null:
		_status_toast_panel.visible = (not hide_talk) and (_status_toast_timer > 0.0)
	if awareness_eye != null:
		# it also stands beside a card that offers a wrong (a stall, the granary): that is when it is wanted most
		awareness_eye.visible = awareness_eye.on and not in_the_thick() and not _dialogue_open and not is_any_overlay_open() and (not _external_suppressed or awareness_eye.over_card)
	if _goal_panel != null:
		_goal_panel.visible = (not hide_talk) and _goal_text != "" and not _goal_on_card and _alone_s <= 0.0
	if _crosshair != null:
		_crosshair.visible = (not hide_talk) and _crosshair_style != CROSSHAIR_NONE
	if _side_mark != null:
		_side_mark.visible = (not hide_talk) and _side_mark.on
	if _lock_marker != null:
		_lock_marker.visible = (not hide_talk) and _lock_active
	if _wind_mark != null:
		_wind_mark.visible = (not hide_talk) and _wind_on
	if toast_bar != null:
		toast_bar.set_suppressed(external_orchestrator_active or hide_ambient)
	if controls_help != null:
		controls_help.set_blocked(hide_talk)


static func _canvas_rect(c: Control) -> Rect2:
	return c.get_global_rect()


## Canvas-space rects (du) of the visible clusters.
func ambient_panel_rects() -> Dictionary:
	var out: Dictionary = {}
	if _compass_ribbon != null and _compass_ribbon.visible:
		out["compass_ribbon"] = _canvas_rect(_compass_ribbon)
	if _vitals_box != null and _vitals_box.visible:
		out["vitals_cluster"] = _canvas_rect(_vitals_box)
	if _weapon_box != null and _weapon_box.visible:
		out["weapon_strip"] = _canvas_rect(_weapon_box)
	if _prompt_panel != null and _prompt_panel.visible:
		out["context_prompt"] = _canvas_rect(_prompt_panel)
	if _location_banner != null and _location_banner.visible:
		out["location_banner"] = _canvas_rect(_location_banner)
	if _target_panel != null and _target_panel.visible:
		out["target_bar"] = _canvas_rect(_target_panel)
	if _status_toast_panel != null and _status_toast_panel.visible:
		out["action_feedback"] = _canvas_rect(_status_toast_panel)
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


func show_prompt(prompt: String) -> void:
	_manual_prompt_active = prompt.strip_edges() != ""
	_apply_prompt(prompt)


func clear_prompt() -> void:
	_manual_prompt_active = false
	_apply_prompt("")


var _prompt_epoch := 0
var _seat_words := ""        # the sit key's by a bench, beside a prompt another system has put up (the barrel's by the Flagon's tables)

## Splits "[@interact] Talk to Marta" into the key cap (the key or pad button bound now) and the words.
func _apply_prompt(raw: String) -> void:
	_prompt_text = raw.strip_edges()
	if _prompt_lbl != null:
		var key := ""
		var words := _prompt_text + ("   " + _seat_words if _seat_words != "" and _manual_prompt_active and _prompt_text != "" else "")
		if words.begins_with("["):
			var close := words.find("]")
			if close > 1:
				# The marker names an action ("[E]" is interact, "[@call_horse]" any action): the cap shows the key
				# the player has bound to it, never the marker's letter.
				var mk := words.substr(1, close - 1).strip_edges()
				key = _KeyCapKit.marker_cap(mk, _KeyCapKit.pad_connected(active_slot))
				if key == mk and mk.begins_with("@"):      # unbound: a readable "(unbound: Interact)", never the id
					key = InputPrompt.key_for(StringName(mk.substr(1)), active_slot)
				InputPrompt.watch(StringName(mk.substr(1)) if mk.begins_with("@") else _KeyCapKit.LEGACY_MARKERS.get(mk, &"interact"))
				# A mouse button is said in words: this HUD's cap draws no mouse ("@mouse_right").
				key = String(_KeyCapKit.MOUSE_WORDS.get(key, key))
				words = words.substr(close + 1).strip_edges()
		_prompt_lbl.text = InputPrompt.fill(words)   # a marker later in the words ("press [@jump] to...") too
		_prompt_epoch = InputPrompt.epoch()
		_prompt_lbl.tooltip_text = _prompt_text
		_prompt_key.set_key(key)
		_prompt_key.visible = key != ""
		_fit_prompt()
	_sync_ambient_visibility()


## Tests only (test_prompt_fits.gd): a prompt is one row however long it is, as it was.
static var planted_one_row := false


## The words get the room there is between the bars and the quick bar, and go on in a second row. What needs more stands above both, as
## wide as it can be read. Pinned to one side of the band a long row ran the other way over the bars and off the picture, and its first
## words were lost.
const PROMPT_WIDEST := 900.0
func _fit_prompt() -> void:
	if _prompt_panel == null or _prompt_lbl == null or _weapon_box == null or not _prompt_panel.is_inside_tree():
		return
	var font := _prompt_lbl.get_theme_font(&"font")
	var px := _prompt_lbl.get_theme_font_size(&"font_size")
	var rim := _prompt_lbl.get_theme_stylebox(&"normal").get_minimum_size() + Vector2(2.0, 0.0)
	var beside := _prompt_panel.get_theme_stylebox(&"panel").get_minimum_size().x + rim.x
	if _prompt_key.visible:
		beside += _prompt_key.get_combined_minimum_size().x + 10.0
	var band := _Layout.region_local(_Layout.PROMPT, _frame.size)
	var from := _frame.get_global_rect().position
	var bars := _vitals_box.get_global_rect()
	var quick := _weapon_box.get_global_rect()
	var left := maxf(band.position.x, bars.end.x - from.x + _Layout.GAP)
	var right := minf(band.end.x, quick.position.x - from.x - _Layout.GAP)
	var wide := font.get_multiline_string_size(_prompt_lbl.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var room := right - left - beside
	var rows := _prompt_rows(font, px, room)
	var spot := Rect2(left, band.position.y, maxf(1.0, right - left), band.size.y)
	if planted_one_row:
		spot = band
		room = wide
	elif rows > 2:
		var w := minf(PROMPT_WIDEST, _frame.size.x)
		var foot := minf(bars.position.y, quick.position.y) - from.y - _Layout.GAP
		spot = Rect2((_frame.size.x - w) * 0.5, foot - band.size.y, w, band.size.y)
		room = w - beside
		rows = _prompt_rows(font, px, room)
	var wraps := wide > room
	_prompt_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wraps else TextServer.AUTOWRAP_OFF
	_prompt_lbl.custom_minimum_size = Vector2(room + rim.x if wraps else 0.0, 0.0)
	var h := _holder(_Layout.PROMPT)
	h.position = spot.position
	h.size = spot.size
	_pin(_prompt_panel, _prompt_panel.anchor_left, 1.0, Vector2.ZERO)
	var high := rows * font.get_height(px) + (rows - 1) * _prompt_lbl.get_theme_constant(&"line_spacing") + rim.y + _prompt_panel.get_theme_stylebox(&"panel").get_minimum_size().y
	var over := maxf(0.0, band.position.y - (spot.end.y - high)) if _prompt_text != "" else 0.0
	if not is_equal_approx(over, _Layout.prompt_over):
		_Layout.prompt_over = over
		_lift_feedback()


func _prompt_rows(font: Font, px: int, room: float) -> int:
	if room < px * 4.0:
		return 99
	return maxi(1, roundi(font.get_multiline_string_size(_prompt_lbl.text, HORIZONTAL_ALIGNMENT_LEFT, room, px).y / font.get_height(px)))


func _lift_feedback() -> void:
	var h := _holder(_Layout.FEEDBACK)
	h.position.y = _Layout.region_local(_Layout.FEEDBACK, _frame.size).position.y - _Layout.prompt_over
	if _Layout.prompt_over > 0.0 and _compass_ribbon != null and _status_toast_panel != null:      # not up into the compass either: on a low picture it stands closer
		var high := maxf(_status_toast_panel.size.y, _status_toast_panel.get_combined_minimum_size().y)
		h.position.y = maxf(h.position.y, _compass_ribbon.get_global_rect().end.y - _frame.get_global_rect().position.y + high - h.size.y)


var card_rect := Callable()          # () -> Rect2: where the journal's card stands now, in the picture


## A prompt that the journal's card would cut in two is not drawn while the card is up. The key does what it did.
func _prompt_under_card() -> void:
	var c: Rect2 = card_rect.call() if card_rect.is_valid() else Rect2()
	_prompt_panel.modulate.a = 0.0 if c.has_area() and c.intersects(_prompt_panel.get_global_rect()) else 1.0
	if _goal_panel == null or _status_toast_panel == null:
		return
	# On a low picture with large letters they meet the goal line too. It is there all day and stands in the journal: it gives way.
	var g := _goal_panel.get_global_rect().grow(-4.0)
	_goal_panel.modulate.a = 0.0 if [_prompt_panel, _status_toast_panel].any(func(p: Control) -> bool: return p.visible and p.modulate.a > 0.0 and g.intersects(p.get_global_rect())) else 1.0


func show_location_banner(location_title: String, subtitle: String = "", duration_s: float = LOCATION_BANNER_DURATION_S) -> void:
	if _location_banner == null:
		return
	var clean_title := location_title.strip_edges()
	if clean_title == "":
		return
	var clean_sub := subtitle.strip_edges()
	# Older callers pass "Place · Time of day" in one string.
	if clean_sub == "" and clean_title.contains(" · "):
		var parts := clean_title.split(" · ", true, 1)
		clean_title = parts[0].strip_edges()
		clean_sub = parts[1].strip_edges()
	_location_title_lbl.text = clean_title
	_location_sub_lbl.text = clean_sub
	_location_sub_lbl.visible = clean_sub != ""
	_location_duration = maxf(0.5, duration_s)
	_location_timer = _location_duration
	_location_banner.modulate.a = 1.0
	# The place name and the target bar share one slot. A locked target keeps it; a bar that is only lingering
	# after the last blow gives way to the news of arriving somewhere.
	if not _target_locked:
		_target_timer = 0.0
	_sync_ambient_visibility()


func set_compass_heading(yaw_rad: float, landmarks: Array = []) -> void:
	if _compass_ribbon == null:
		return
	_compass_ribbon.set_heading(yaw_rad, landmarks)


## The place under ground the player is in (LivingValley.apply_site_mood); "" the barrow.
var dungeon_name := ""
var dungeon_line := ""                 # what stands under it on the banner; "" the common one


func notify_district_change(district_name: String, chronicle: Object = null, in_dungeon: bool = false) -> bool:
	var clean_name := district_name.strip_edges()
	if clean_name == "" or clean_name == _last_district_name:
		return false
	_last_district_name = clean_name
	var sub := (dungeon_line if dungeon_line != "" else ScreenWords.w("valley.hud.beneath_the_stones")) if in_dungeon else _banner_time_of_day(chronicle)
	_last_banner_key = "%s|%s" % [clean_name, "dungeon" if in_dungeon else "surface"]
	show_location_banner(clean_name, sub, LOCATION_BANNER_DURATION_S)
	return true


## slot_labels: short names for sockets 1..4 ("Sword", "Dane Axe", "Bow", "Staff"); the picture is chosen from
## the name. Key caps come from the input bindings (`weapon_slot_1..4` when the action exists).
func set_weapon_loadout(active_slot_num: int, slot_labels: Array, active_title: String = "") -> void:
	var sig := "%d|%s|%s" % [active_slot_num, active_title, "|".join(PackedStringArray(slot_labels))]
	if sig == _last_weapon_bar_sig:
		return
	_last_weapon_bar_sig = sig
	if active_title.strip_edges() != "":
		if _weapon_name != active_title.strip_edges():
			_weapon_show_s = WEAPON_SHOW_S
		_weapon_name = active_title.strip_edges()
		if _weapon_lbl != null:
			_weapon_lbl.text = _weapon_name
	for i in _weapon_slots.size():
		var short_txt := String(slot_labels[i]) if i < slot_labels.size() else ""
		_weapon_slots[i].configure(short_txt, _slot_key_text(i + 1), (i + 1) == active_slot_num)


## The seven quick cells (QuickBar.cells) and the name of what is in hand.
func set_quick_bar(cells: Array[Dictionary], in_hand_title: String = "") -> void:
	var sig := str(cells) + in_hand_title
	if sig == _last_weapon_bar_sig:
		return
	_last_weapon_bar_sig = sig
	if in_hand_title.strip_edges() != "":
		if _weapon_name != in_hand_title.strip_edges():
			_weapon_show_s = WEAPON_SHOW_S
		_weapon_name = in_hand_title.strip_edges()
		if _weapon_lbl != null:
			_weapon_lbl.text = _weapon_name
	for i in mini(_weapon_slots.size(), cells.size()):
		_weapon_slots[i].show_cell(cells[i], _slot_key_text(i + 1))


static func _slot_key_text(slot_num: int) -> String:
	var action := QuickBar.action_of(slot_num)
	if InputMap.has_action(action):
		for ev: InputEvent in InputMap.action_get_events(action):
			if ev is InputEventKey:
				var k := ev as InputEventKey
				var code := k.physical_keycode if int(k.physical_keycode) != 0 else k.keycode
				var txt := OS.get_keycode_string(code)
				if txt != "":
					return txt
	return str(slot_num)


## Shows the target bar: name between flourishes, health, and a thin poise line. Called on a hit (it fades after
## `duration_s`) or held while a target is locked (see set_lock_target).
func show_combat_target(target_name: String, hp_ratio: float, subtitle: String = "", duration_s: float = 3.2) -> void:
	if _target_panel == null:
		return
	var clean_t := target_name.strip_edges()
	if clean_t == "":
		clear_combat_target()
		return
	if clean_t != _target_name_lbl.text and _target_poise_bar != null:
		_target_poise_bar.set_ratio(-1.0)   # a new target: no poise until it reports one
	_target_name_lbl.text = clean_t
	_target_sub_lbl.text = subtitle.strip_edges().capitalize() if subtitle == subtitle.to_upper() else subtitle.strip_edges()
	_target_sub_lbl.visible = not subtitle.strip_edges().is_empty()
	if _target_hp_bar != null:
		_target_hp_bar.set_ratio(clampf(hp_ratio, 0.0, 1.0))
	_target_timer = maxf(0.4, duration_s)
	_target_panel.modulate.a = 1.0
	_sync_ambient_visibility()


## A card tells that he fell: his empty bar and the word under it need not say it again.
func fall_told(who: String) -> void:
	if _target_name_lbl != null and _target_name_lbl.text != "" and (who.contains(_target_name_lbl.text) or _target_name_lbl.text.contains(who)):
		clear_combat_target()


func clear_combat_target() -> void:
	_target_timer = 0.0
	_target_locked = false
	if _target_panel != null:
		_target_panel.visible = false
		_target_panel.modulate.a = 0.0
	_sync_ambient_visibility()


func is_combat_target_visible() -> bool:
	return _target_panel != null and _target_panel.visible and _target_panel.modulate.a > 0.01


# ----------------------------------------------------------------------------- camera and combat API

## Crosshair at the screen centre. style: CROSSHAIR_NONE, CROSSHAIR_DOT or CROSSHAIR_AIM. The camera and combat
## track owns the policy (first person, or aiming a bow or staff in third person); the HUD only draws.
func set_crosshair(style: StringName) -> void:
	_crosshair_style = style if style in [CROSSHAIR_DOT, CROSSHAIR_AIM] else CROSSHAIR_NONE
	if _crosshair != null:
		_crosshair.style = _crosshair_style
		_crosshair.queue_redraw()
	_sync_ambient_visibility()


## combat.style = directional: four small barbs round the screen centre. `mine` is the side of the hero's next blow, or of
## his raised guard (`guarding`); `theirs` the side the winding foe's blow comes from. `on` false takes them away.
func set_combat_sides(on: bool, mine: StringName = &"", guarding := false, theirs: StringName = &"") -> void:
	if _side_mark == null:
		return
	if _side_mark.on != on or _side_mark.mine != mine or _side_mark.guarding != guarding or _side_mark.theirs != theirs:
		var was := _side_mark.on
		_side_mark.on = on
		_side_mark.mine = mine
		_side_mark.guarding = guarding
		_side_mark.theirs = theirs
		_side_mark.queue_redraw()
		if was != on:
			_sync_ambient_visibility()


func is_crosshair_visible() -> bool:
	return _crosshair != null and _crosshair.visible


## 0 = steady (ticks closed), 1 = widest spread. Only CROSSHAIR_AIM shows it.
func set_crosshair_spread(spread: float) -> void:
	if _crosshair != null:
		_crosshair.set_spread(clampf(spread, 0.0, 1.0))


## The string is at full draw and the arm steady: a gilt ring closes round the mark. It goes when the arm begins to shake.
func set_crosshair_full(on: bool) -> void:
	if _crosshair != null and _crosshair.full != on:
		_crosshair.full = on
		_crosshair.queue_redraw()


## Lock-on marker on a world point (the target's chest). The HUD projects it through the viewport's current
## Camera3D every frame and hides it while the point is behind the camera. Call clear_lock_on() to drop it.
func set_lock_on_world(world_pos: Vector3) -> void:
	_lock_active = true
	_lock_use_world = true
	_lock_world = world_pos
	_update_lock_marker()
	_sync_ambient_visibility()


## Lock-on marker at a canvas position in du (for callers that already projected the point).
func set_lock_on_canvas(canvas_pos: Vector2) -> void:
	_lock_active = true
	_lock_use_world = false
	if _lock_marker != null:
		_lock_marker.position = canvas_pos - _lock_marker.size * 0.5
	_sync_ambient_visibility()


func clear_lock_on() -> void:
	_lock_active = false
	_sync_ambient_visibility()


func is_lock_on_visible() -> bool:
	return _lock_marker != null and _lock_marker.visible


## Cloud WE: the feather by the crosshair, on the world point where the wind will bring the drawn shot down
## (ValleyWindAim). Projected every frame like the lock marker; off when nothing is drawn or the air is still.
func set_wind_mark(on: bool, world_pos := Vector3.ZERO) -> void:
	var was := _wind_on
	_wind_on = on
	_wind_world = world_pos
	_update_wind_mark()
	if was != on:
		_sync_ambient_visibility()


func is_wind_mark_visible() -> bool:
	return _wind_mark != null and _wind_mark.visible and _wind_mark.modulate.a > 0.0


## Where the feather stands against the screen's centre, in the HUD's own units (tests).
func wind_mark_offset() -> Vector2:
	return _wind_mark.off if _wind_mark != null else Vector2.ZERO


## Holds the target bar while a target is locked (no timeout). Pass locked = false to let it fade.
func set_lock_target(locked: bool, target_name: String = "", hp_ratio: float = 1.0, poise_ratio: float = -1.0, subtitle: String = "") -> void:
	_target_locked = locked
	if locked and target_name.strip_edges() != "":
		var same := _target_name_lbl != null and _target_name_lbl.text == target_name.strip_edges()
		show_combat_target(target_name, hp_ratio, subtitle, 0.6)
		if poise_ratio >= 0.0 or not same:
			set_target_poise(poise_ratio)   # a word-only update (poise < 0) keeps the poise it had
	_sync_ambient_visibility()


## Poise under the target's health, 0..1; a negative value hides the line.
## An attack, dodge or guard was refused for stamina (RigActor noise `winded`): the stamina groove flashes and the
## vitals come up to full strength for a moment, so the player sees why nothing happened.
func refuse_stamina() -> void:
	if _stamina_bar != null:
		_stamina_bar.refuse()
	# A soft darkening at the screen's edges with the refusal (P3 asked for it); none under reduced motion.
	if _stamina_vignette != null and not steady_cues:
		_stamina_vignette_t = VIGNETTE_S
	_vitals_alpha = ACTIVE_VITALS_ALPHA
	if _vitals_box != null:
		_apply_vitals_alpha()


const VIGNETTE_S := 0.55
const VIGNETTE_PEAK := 0.55
var _stamina_vignette: TextureRect = null
var _stamina_vignette_t := 0.0


## The stamina-refused vignette: a warm umber shade falling in from the screen's edges, the middle untouched. It is
## drawn under every HUD piece and never takes input.
func _build_stamina_vignette() -> void:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	g.colors = PackedColorArray([Color(0.10, 0.04, 0.02, 0.0), Color(0.10, 0.04, 0.02, 0.0), Color(0.10, 0.04, 0.02, 0.85)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.08, 1.08)
	tex.width = 256
	tex.height = 256
	_stamina_vignette = TextureRect.new()
	_stamina_vignette.name = "StaminaVignette"
	_stamina_vignette.texture = tex
	_stamina_vignette.stretch_mode = TextureRect.STRETCH_SCALE
	_stamina_vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_stamina_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)  # overhaul-ok: a screen-edge vignette, drawn with no input
	_stamina_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stamina_vignette.modulate.a = 0.0
	_stamina_vignette.visible = false
	_root.add_child(_stamina_vignette)


## True while the refusal vignette shows (tests).
## The strip's calm fade goes on the crest and the three bars, not on the cluster: the condition word ("Chilled")
## is read at full strength while it lasts (at a third of its ink it was a smudge over the paving). Empty, it keeps
## its row (the bars do not jump) unseen.
func _apply_vitals_alpha() -> void:
	for c: CanvasItem in [_crest, _health_bar, _stamina_bar, _focus_bar]:
		if c != null:
			c.modulate.a = _vitals_alpha
	if _condition_lbl != null:
		_condition_lbl.self_modulate.a = 0.0 if _condition_lbl.text == "" else 1.0


## A thin dark wash behind the bars or the sockets of `box`, so that they stand on any surface. The Flagon's and the
## barrow's plates (HeroPlates) use it too.
static func corner_ground(box: Container) -> void:
	var wash := _Art.slice("hud_iron/wash", {modulate = Color(1, 1, 1, 0.7)})
	box.sort_children.connect(box.queue_redraw)
	box.draw.connect(func() -> void:
		var r := Rect2()
		for c: Node in box.get_children():
			if (c is _VitalBar or c is _WeaponSlot) and (c as Control).visible:
				r = (c as Control).get_rect() if r.size == Vector2.ZERO else r.merge((c as Control).get_rect())
		if r.size != Vector2.ZERO:
			wash.draw(box.get_canvas_item(), r.grow_individual(12, 5, 14, 5)))


## A dark from the picture's edge that stays as long as something holds it, 0 to 1: the water closing over him
## (ValleyWater). At 1 only what is right before him is left. Under every HUD piece, takes no input.
const EDGE_S := 0.7                  # from nothing to all of it, and back
var _edge := 0.0
var _edge_want := 0.0
var _edge_ph := 0.0
var _edge_rect: TextureRect = null

func _build_edge() -> void:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.22, 0.62, 1.0])
	g.colors = PackedColorArray([Color(0.01, 0.02, 0.03, 0.0), Color(0.01, 0.02, 0.03, 0.0), Color(0.01, 0.02, 0.03, 0.72), Color(0.01, 0.02, 0.03, 1.0)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 1.0)
	tex.width = 256
	tex.height = 256
	_edge_rect = TextureRect.new()
	_edge_rect.name = "WaterEdge"
	_edge_rect.texture = tex
	_edge_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_edge_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_edge_rect.set_anchors_preset(Control.PRESET_FULL_RECT)  # overhaul-ok: a dark at the screen's edge, drawn with no input
	_edge_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_edge_rect)
	_root.move_child(_edge_rect, _stamina_vignette.get_index())

func hold_edge(k: float) -> void:
	_edge_want = clampf(k, 0.0, 1.0)


func is_stamina_vignette_on() -> bool:
	return _stamina_vignette != null and _stamina_vignette.visible and _stamina_vignette.modulate.a > 0.01


func _tick_stamina_vignette(step: float) -> void:
	if _stamina_vignette == null:
		return
	if steady_cues:
		_stamina_vignette_t = 0.0
	_stamina_vignette_t = maxf(0.0, _stamina_vignette_t - step)
	var k := _stamina_vignette_t / VIGNETTE_S
	# Quick in (the first fifth), slow out.
	var a := (1.0 - k) / 0.2 if k > 0.8 else k / 0.8
	_edge = move_toward(_edge, _edge_want, step / EDGE_S)
	_edge_ph = fposmod(_edge_ph + step * lerpf(1.1, 1.9, _edge), 1.0)
	var held := _edge * (1.0 if steady_cues else 0.86 + 0.14 * cos(TAU * _edge_ph))      # it beats, as his blood does
	_stamina_vignette.modulate.a = clampf(a, 0.0, 1.0) * VIGNETTE_PEAK
	_stamina_vignette.visible = _stamina_vignette_t > 0.0
	if _edge > 0.0 and _edge_rect == null:
		_build_edge()
	if _edge_rect != null:
		_edge_rect.visible = _edge > 0.0
		_edge_rect.modulate.a = held


## The hero's stamina, 0..1, every frame (RigActor vitals; P3: swings, guards and dodges spend it). The groove
## shows this rather than the needs' regen pace, so the low pulse means "you are about to be refused".
func set_combat_stamina(ratio: float) -> void:
	_combat_stamina = clampf(ratio, 0.0, 1.0)
	_vitals_stamina = _combat_stamina
	if _stamina_bar != null:
		_stamina_bar.set_ratio(_combat_stamina)


## True while the stamina groove is breathing (below STAMINA_LOW).
func is_stamina_low() -> bool:
	return _stamina_bar != null and _stamina_bar.is_low()


## The poise the target bar shows, 0..1; -1 when it shows none.
func target_poise() -> float:
	return _target_poise_bar.ratio if _target_poise_bar != null else -1.0


func set_target_poise(ratio: float) -> void:
	if _target_poise_bar != null:
		_target_poise_bar.set_ratio(ratio)


const LANDMARK_SIGNS := {"tavern_door": "mug", "smithy_yard": "craft", "barrow_mouth": "arch"}
const _QuestGoal := preload("res://quests/quest_goal.gd")
const _GoalMark := preload("res://ui/kit/goal_mark.gd")
const _PlaceBook := preload("res://ui/map/place_book.gd")
const _PlaceSign := preload("res://ui/map/place_sign.gd")
const PLACES_EVERY_MS := 1000
const QUEST_MARKS_PREF := "gameplay.quest_marks"
const GOAL_EVERY_S := 0.1
const LEVEL_M := 2.5                   # this much higher or lower the goal is on another floor
const SIGN_NEAR_M := 3.0               # the sign over the goal itself shows between these two
const SIGN_FAR_M := 32.0
## Where the tracked quest leads now and the player's own pin (quests/quest_goal.gd), {} for none. Asked of the world
## GOAL_EVERY_S apart, and at once when another quest is tracked.
var goal: Dictionary = {}
var goal_pin: Dictionary = {}
var _goal_next_ms := 0
var _goal_key := ""
var _goal_seen := false                # nothing stands between the eye and the sign


func _sync_goal(p: Node, actor: Node3D) -> void:
	var s: Variant = p.get(&"session")
	if not (s is Object) or not is_instance_valid(s):
		goal = {}
		goal_pin = {}
		return
	var ql: Variant = (s as Object).get(&"quest_log")
	var key := (ql as PlayerQuestLog).get_pinned_quest_id(active_slot) if ql is PlayerQuestLog else ""
	var now := Time.get_ticks_msec()
	if key == _goal_key and now < _goal_next_ms:
		return
	_goal_key = key
	_goal_next_ms = now + int(GOAL_EVERY_S * 1000.0)
	var ps: Variant = p.get(&"prefs_store")
	if ps is ClientPrefsStore and not bool((ps as ClientPrefsStore).get_pref(active_slot, QUEST_MARKS_PREF)):
		goal = {}
		goal_pin = {}
		return
	goal = _QuestGoal.goal(p, active_slot)
	if goal.is_empty() and goal_point != Vector3.INF:             # nothing followed: the way to a story that asks for him
		goal = _QuestGoal.lead(p, goal_point)
	goal_pin = _QuestGoal.pin(p, active_slot)
	_goal_seen = false
	var cam := get_viewport().get_camera_3d() if get_viewport() != null else null
	if cam != null and not goal.is_empty() and actor.global_position.distance_to(goal["pos"]) < SIGN_FAR_M:
		var ray := PhysicsRayQueryParameters3D.create(cam.global_position, _sign_at(), 1)
		if actor is CollisionObject3D:
			ray.exclude = [(actor as CollisionObject3D).get_rid()]
		var hit := actor.get_world_3d().direct_space_state.intersect_ray(ray)
		_goal_seen = hit.is_empty() or (hit["position"] as Vector3).distance_to(_sign_at()) < 1.3      # a door's own wall does not hide it


const SIGN_OVER_HEAD_M := 0.35


## The sign hangs a hand's breadth or two over a head, or over a door's lintel.
func _sign_at() -> Vector3:
	return (goal["pos"] as Vector3) + Vector3.UP * (float(goal["tall"]) + SIGN_OVER_HEAD_M if bool(goal["person"]) else 2.7)


## What the ribbon draws of a goal seen from `actor`: {bearing, dist_m, level (-1 below, 0, 1 above)}.
static func _goal_on_ribbon(g: Dictionary, actor: Node3D) -> Dictionary:
	if g.is_empty():
		return {}
	var d := (g["pos"] as Vector3) - actor.global_position
	var flat := Vector2(d.x, d.z).length()
	return {"bearing": compass_bearing(d), "dist_m": flat, "level": 0 if absf(d.y) < maxf(LEVEL_M, flat * 0.25) else int(signf(d.y)),
		"out": String(g.get("way", "")) == "out", "leads": bool(g.get("leads", false))}


## The restrained sign in the world: the compass's banner, small, over the goal while he is near and can see it.
func _update_goal_sign() -> void:
	if _goal_sign == null:
		return
	var vp := get_viewport()
	var cam := vp.get_camera_3d() if vp != null else null
	var actor: Variant = get_parent().get("player_actor") if get_parent() != null else null
	var want := 0.0
	if cam != null and not goal.is_empty() and _goal_seen and not _vitals_in_combat and is_instance_valid(actor) \
			and _compass_ribbon.visible and not cam.is_position_behind(_sign_at()):
		var m := (actor as Node3D).global_position.distance_to(goal["pos"])
		want = 0.8 * smoothstep(SIGN_NEAR_M, SIGN_NEAR_M + 1.5, m) * (1.0 - smoothstep(SIGN_FAR_M - 8.0, SIGN_FAR_M, m))
		_goal_sign.position = cam.unproject_position(_sign_at())      # already in the canvas's units (see _update_lock_marker)
	_goal_sign.modulate.a = move_toward(_goal_sign.modulate.a, want, 0.06)
	_goal_sign.visible = _goal_sign.modulate.a > 0.01


## What somebody nearby cries out, in his own place: over his head while he is in sight, at the picture's edge on his side with his
## name when he is not. It is no notice, takes no turn, and goes by itself. `at` gives where he stands (Vector3.INF: gone).
const SAID_S := 3.2
const SAID_MOST := 3
var _said_over: Array[Dictionary] = []      # {at, who, lbl, left, last}


func say_over(at: Callable, who: String, text: String) -> void:
	if _root == null or text.strip_edges() == "":
		return
	for d: Dictionary in _said_over.duplicate():
		if d["who"] == who:                      # one mouth, one word at a time
			_drop_said(d)
	while _said_over.size() >= SAID_MOST:
		_drop_said(_said_over[0])
	var l := _hud_label(17, _Art.FONT_BODY, _Metrics.FLOOR_BODY)
	l.name = "SaidOver"
	l.set_meta(&"hud_font_full_scale", true)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override(&"font_size", _Metrics.font(17.0, text_scale, _Metrics.FLOOR_BODY))
	l.add_theme_stylebox_override(&"normal", _Art.slice("hud_iron/wash", {modulate = Color(1, 1, 1, 0.82), content = Vector4(14, 3, 14, 3)}))
	_root.add_child(l)
	_said_over.append({"at": at, "who": who, "text": VoiceWords.say(text.strip_edges()), "lbl": l, "left": maxf(SAID_S, 1.0 + text.length() / TOAST_LETTERS_PER_S), "last": Vector3.INF})
	_update_said(0.0)


## The word over the head of who cried `cry` ("Orin: Guards!") goes: he is dead.
func hush_over(cry: String) -> void:
	for d: Dictionary in _said_over.duplicate():
		if cry.begins_with(String(d["who"]) + ": "):
			_drop_said(d)


func _drop_said(d: Dictionary) -> void:
	(d["lbl"] as Control).queue_free()
	_said_over.erase(d)


func _update_said(dt: float) -> void:
	var vp := get_viewport()
	var cam := vp.get_camera_3d() if vp != null else null
	var taken: Array[Rect2] = []
	for d: Dictionary in _said_over.duplicate():
		d["left"] = float(d["left"]) - dt
		var here: Vector3 = (d["at"] as Callable).call() if (d["at"] as Callable).is_valid() else Vector3.INF      # signal_fit: ok say_over is given a function of no arguments (ValleyDeedsPresenter), never the inn's handlers
		if here != Vector3.INF:
			d["last"] = here
		if float(d["left"]) <= 0.0 or d["last"] == Vector3.INF:
			_drop_said(d)
			continue
		var l: Label = d["lbl"]
		var room := _root.size
		var p := (d["last"] as Vector3) + Vector3.UP * 2.05
		var seen := false
		var pt := Vector2.ZERO
		if cam != null and not cam.is_position_behind(p):
			pt = cam.unproject_position(p)
			seen = pt.x > 20.0 and pt.y > 20.0 and pt.x < room.x - 20.0 and pt.y < room.y - 20.0
		l.text = String(d["text"]) if seen else "%s: %s" % [d["who"], d["text"]]
		l.reset_size()
		var sz := l.get_combined_minimum_size()
		if not seen:
			var off := cam.global_transform.affine_inverse() * p if cam != null else Vector3.RIGHT
			pt = Vector2(room.x if off.x >= 0.0 else 0.0, room.y * 0.42)
		var at := Vector2(pt.x - sz.x * 0.5, pt.y - sz.y)
		at = at.clamp(Vector2(24, 90), (room - sz - Vector2(24, 24)).max(Vector2(24, 90)))
		while taken.any(func(r: Rect2) -> bool: return r.intersects(Rect2(at, sz))):
			at.y -= sz.y + 3.0
		taken.append(Rect2(at, sz))
		l.position = at
		l.modulate.a = clampf(float(d["left"]) / 0.4, 0.0, 1.0)


## The words that stand over people's heads now (tests).
func said_over() -> Array[String]:
	var out: Array[String] = []
	for d: Dictionary in _said_over:
		out.append((d["lbl"] as Label).text)
	return out


func _update_wind_mark() -> void:
	if _wind_mark == null or not _wind_on:
		return
	var vp := get_viewport()
	var cam := vp.get_camera_3d() if vp != null else null
	if cam == null or cam.is_position_behind(_wind_world):
		_wind_mark.modulate.a = 0.0
		return
	_wind_mark.modulate.a = 1.0
	var to_px := vp.get_final_transform() if vp is Window else Transform2D.IDENTITY
	var xf := to_px.affine_inverse() if to_px.is_finite() and absf(to_px.determinant()) > 1e-9 else Transform2D.IDENTITY      # a window without a size
	# Against what the lens looks at, projected the same way, so no window size or stretch comes between the two.
	_wind_mark.set_off(xf * cam.unproject_position(_wind_world) - xf * cam.unproject_position(cam.global_position - cam.global_basis.z * 10.0))


func _update_lock_marker() -> void:
	if _lock_marker == null or not _lock_active or not _lock_use_world:
		return
	var vp := get_viewport()
	var cam := vp.get_camera_3d() if vp != null else null
	if cam == null or cam.is_position_behind(_lock_world):
		_lock_marker.modulate.a = 0.0
		return
	_lock_marker.modulate.a = 1.0
	# unproject_position measures by the viewport's visible rect, which is the canvas in du, not pixels: the window's
	# stretch is already in it. Taking it out again drew the mark at 5/6 of its place at 1920x1080.
	_lock_marker.position = cam.unproject_position(_lock_world) - _lock_marker.size * 0.5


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
	if _weapon_lbl != null and _weapon_lbl.text != _weapon_name:
		_weapon_lbl.text = _weapon_name
	if _condition_lbl != null:
		var clean_cond := condition_tag.strip_edges()
		if _condition_lbl.text != clean_cond:
			_condition_lbl.text = clean_cond
	var target_a := CALM_VITALS_ALPHA if _is_vitals_calm() else ACTIVE_VITALS_ALPHA
	_vitals_alpha = target_a
	if _vitals_box != null:
		_apply_vitals_alpha()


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


## Action feedback line (save, rest, deed), bottom centre above the caption.
## Cloud Z: toasts shown, and toasts that replaced another before it had been up TOAST_READ_S (a line nobody could
## read: two systems speaking at once, as a night's rest and the morning's notices did; test_z_long_play LP5). A
## toast that arrives while the last one is still unread is stacked above it (newest first, at most TOAST_STACK of them
## and TOAST_LINES written lines: the oldest goes, whole, and waits; no notice is cut in its middle), and the panel stays up for
## the longer of the two.
const TOAST_READ_S := 1.0
var _toast_keep_s := 0.0
var keep_waits := false                # he is held where he was set down
const TOAST_STACK := 3
const TOAST_LINES := 5
const TOAST_WIDE_DU := 520.0
const TOAST_ASIDE_DU := 340.0
const TOAST_DU := 17.0
const SIGN_DU := 28.0                    # two or three words at a blow, read in passing
const SIGN_SHORT := 24
const TOAST_LETTERS_PER_S := 20.0      # a long notice stands as long as it takes to read
## Tests only (test_z_long_play LP7, the planted fault): true replaces an unread toast, as before cloud Z.
static var planted_no_stack := false
var toasts_shown := 0
var toasts_cut := 0
var toasts_stacked := 0
var toasts_cut_lines: Array[String] = []
var _toast_dur := 0.0
## A line that newer ones have pushed off the panel is not gone: it waits here and comes when what stands there has been
## read. (test_toast_whole; one long line stands whole by itself, test_whole_notices)
const TOAST_WAITING := 4
static var planted_cut := false      # tests only: what is pushed off the panel is gone
static var planted_stale := false    # tests only: a line taken back is said all the same when it had to wait
var _toasts_waiting: Array[String] = []


## One line that has the picture to itself for `secs`: what stood there and what comes meanwhile waits (the other lines in
## _toasts_waiting, the place's name with its time unspent, the goal's line).
const ALONE_S := 5.0
var _alone_s := 0.0

func show_alone(msg: String, secs := ALONE_S) -> void:
	if _status_toast_panel == null or msg.strip_edges() == "":
		return
	if _sign != "":
		_toast_waits(VoiceWords.say(InputPrompt.fill(msg.strip_edges())), true)
		return
	if _status_toast_timer > 0.0:
		for line: String in _status_toast_lbl.text.split("\n"):
			_steps_back(line, false)
	_status_toast_timer = 0.0
	_toast_keep_s = 0.0
	_alone_s = 0.0
	show_toast(msg, secs)
	_alone_s = _status_toast_timer
	_sync_ambient_visibility()


## Another journey stands here (a save was loaded): what was still to be said of the one left behind is not said.
func forget_toasts() -> void:
	_while.clear()
	_cries.clear()
	_stood.clear()
	_came_back.clear()
	_back_at.clear()
	_toasts_waiting.clear()
	_laid_by.clear()
	_place_words.clear()
	_place_says = ""
	_said_in_fight.clear()
	_status_toast_timer = 0.0
	_toast_keep_s = 0.0
	_alone_s = 0.0
	_sign = ""


## The sign of a blow, or of a roof that comes down (DungeonBestiary.notice_sign): there at once, and gone when it has landed, after
## `lands_s`. It pushes aside what stands there, which comes after it; it never waits itself, and it comes with every blow of its kind.
const SIGN_ECHO_S := 0.5
var _sign := ""
var _sign_told := ["", -INF]             # the last one and when: the same line comes by `notice` too and is not said twice
static var planted_sign_waits := false   # tests only: it is a notice like any other, as before

## Is `msg` the line of the sign that has just been given?
func is_sign(msg: String) -> bool:
	return String(_sign_told[0]) == VoiceWords.say(InputPrompt.fill(msg.strip_edges())) and _waits_t - float(_sign_told[1]) < SIGN_ECHO_S


func show_sign(msg: String, lands_s: float) -> void:
	var text := VoiceWords.say(InputPrompt.fill(msg.strip_edges()))
	if _status_toast_panel == null or text == "" or planted_sign_waits:
		return
	_sign_told = [text, _waits_t]
	if lands_s <= 0.0:
		return
	if _status_toast_timer > 0.0 and _sign == "":
		if _status_toast_lbl.text == _place_says:
			_place_words.push_front(_place_says)
			_place_says = ""
		elif _alone_s > 0.0 or _toast_keep_s > 0.0 or _toast_dur - _status_toast_timer < TOAST_READ_S:      # (what has been read does not come again)
			var lines := _status_toast_lbl.text.split("\n")
			for i in range(lines.size() - 1, -1, -1):
				_said_in_fight.erase(lines[i])
				_toast_waits(lines[i], true)
	_alone_s = 0.0
	_toast_keep_s = 0.0
	_sign = text
	toasts_shown += 1
	if shown_hook.is_valid():
		shown_hook.call(msg.strip_edges())
	_say_toast(text, lands_s)
	_sync_ambient_visibility()


## Takes back a line that is no longer so ("Saving ...", once it is saved), for what is said next to stand in its place.
## `waiting_only`: what stands there may be read to its end, but it does not come again.
func drop_toast(msg: String, waiting_only := false) -> void:
	var told := VoiceWords.say(InputPrompt.fill(msg.strip_edges()))         # (as show_toast wrote it)
	if not planted_stale:
		_toasts_waiting.assign(_toasts_waiting.filter(func(l: String) -> bool: return l != told and l != msg))   # one that still waits is not said at all
		_laid_by = _laid_by.filter(func(r: Array) -> bool: return r[0] != told and r[0] != msg)
	var was_sign := _sign != "" and (_sign == told or _sign == msg)         # its blow is over: a sign is not read to its end
	if waiting_only and not was_sign or _status_toast_panel == null or _status_toast_timer <= 0.0:
		return
	if was_sign:
		_sign = ""
	var left := Array(_status_toast_lbl.text.split("\n")).filter(func(l: String) -> bool: return l != msg and l != told)
	_status_toast_lbl.text = "\n".join(PackedStringArray(left))
	if left.is_empty():
		_status_toast_timer = 0.0 if _toasts_waiting.is_empty() else 0.001      # (the next that waits is told by the tick)


## A cry is heard now or not at all: it never waits its turn. What stands there unread steps back for it and is read on afterwards; a
## second cry on the heels of the first is left to the voices.
var _cries := {}                       # line -> true
static var planted_cry_waits := false  # tests only: it waits like any other line


func show_shout(msg: String, duration := 3.5) -> void:
	if planted_cry_waits:
		show_toast(msg, duration)
		return
	if _status_toast_panel == null or _alone_s > 0.0 or _sign != "":      # (the sign of a blow goes before anybody's cry)
		return
	var text := VoiceWords.say(InputPrompt.fill(msg.strip_edges()))
	var stands := Array(_status_toast_lbl.text.split("\n")) if _status_toast_timer > 0.0 else []
	var unread := _toast_dur - _status_toast_timer < TOAST_READ_S
	if stands.has(text) or in_the_thick() and (_said_in_fight.has(text) or unread and stands.any(func(l: String) -> bool: return _cries.has(l))):
		return
	if not in_the_thick():
		for l: String in _cries.keys():
			if not stands.has(l):
				_cries.erase(l)
	else:
		_cries.clear()
		if unread and not stands.is_empty():
			for i in range(stands.size() - 1, -1, -1):
				_steps_back(stands[i])
			_status_toast_timer = 0.0
	_cries[text] = true
	show_toast(msg, duration)


var _taught_line := ""

## What a teacher says between two blows: at once and in the last one's place, and again as often as he says it. What else stood there unread
## comes back after it.
func show_lesson(msg: String, duration := 5.0) -> void:
	if _status_toast_panel == null:
		return
	var text := VoiceWords.say(InputPrompt.fill(msg.strip_edges()))
	_said_in_fight.erase(text)
	_toasts_waiting.erase(_taught_line)
	if _status_toast_timer > 0.0 and _alone_s <= 0.0 and _sign == "":
		var stands := _status_toast_lbl.text.split("\n")
		for i in range(stands.size() - 1, -1, -1):
			if stands[i] != _taught_line and stands[i] != text and _toast_dur - _status_toast_timer < TOAST_READ_S:
				_steps_back(stands[i])
		_status_toast_timer = 0.0
	_taught_line = text
	show_toast(msg, duration)


## A line that is true only for a while: if it has to wait, `still` is asked when its turn comes, and it is said only if that holds.
var _while := {}                       # line -> Callable -> bool


func show_toast_while(msg: String, still: Callable, duration := 3.5) -> void:
	for l: String in _while.keys():
		if not _toasts_waiting.has(l) and not _laid_by.any(func(r: Array) -> bool: return r[0] == l):
			_while.erase(l)
	_while[VoiceWords.say(InputPrompt.fill(msg.strip_edges()))] = still
	show_toast(msg, duration)


## The next line that waits and is still so ("" when none is left).
func _next_waiting() -> String:
	while not _toasts_waiting.is_empty():
		var next: String = _toasts_waiting.pop_front()
		_waits_since.erase(next)
		var stood_at: Variant = _back_at.get(next)
		_back_at.erase(next)
		if stood_at != null and not planted_long_ago and (_world_minute() - int(stood_at[0]) > NEWS_MINUTES or String(stood_at[1]) != _last_banner_key.get_slice("|", 1)):
			continue
		var still: Variant = _while.get(next)
		if still == null or planted_stale or (still as Callable).is_valid() and bool((still as Callable).call()):
			return next
		_while.erase(next)
	while not in_the_thick() and not _laid_by.is_empty():
		var row: Array = _laid_by.pop_front()
		var still: Variant = _while.get(row[0])
		if String(row[1]) == _last_banner_key.get_slice("|", 1) and (still == null or (still as Callable).is_valid() and bool((still as Callable).call())):
			return String(row[0])
	return ""


## `keep`: the name of a place he has just left or reached. For its whole time the next word stands beside it and not in its stead.
func show_toast(msg: String, duration := 3.5, keep := false) -> void:
	if _status_toast_panel == null:
		return
	var text := VoiceWords.say(InputPrompt.fill(msg.strip_edges()))   # "[@interact]" in a toast reads as the key or pad button now
	if text == String(_sign_told[0]) and _waits_t - float(_sign_told[1]) < SIGN_ECHO_S:
		return                                   # the sign's own line, by the common way
	if _alone_s > 0.0 or _sign != "" or _behind_window and not planted_lost_behind:
		_toast_waits(text)
		return
	toasts_shown += 1
	if text != _returns and not _toasts_waiting.has(text) and not (_status_toast_timer > 0.0 and _status_toast_lbl.text.split("\n").has(text)):
		_stood.erase(text)                       # (it has happened anew)
		_came_back.erase(text)
	var unread := _status_toast_timer > 0.0 and (_toast_dur - _status_toast_timer < TOAST_READ_S or _toast_keep_s > 0.0)
	if keep:
		_toast_keep_s = duration
	elif not unread:
		_toast_keep_s = 0.0
	if _status_toast_timer > 0.0 and _status_toast_lbl.text == _place_says and text != _place_says and not planted_room_stack:
		_place_words.push_front(_place_says)      # what a place has to say of itself steps back for anything that happens
		_place_says = ""
		_status_toast_timer = 0.0
		unread = false
	if in_the_thick() and _said_in_fight.has(text) and not planted_fight_again:
		return
	if in_the_thick() and unread and _hint != "" and _status_toast_lbl.text == _hint and text != "" and text != _hint and not planted_hint_stays:
		_said_in_fight.erase(_hint)
		_toast_waits(_hint, true)
		_status_toast_timer = 0.0
		unread = false
	if in_the_thick() and _status_toast_timer > 0.0 and text != "" and _status_toast_lbl.text != text and (unread or planted_old_first):
		_toast_waits(text)                       # (what stands there and has been read gives way, as it does in peace)
		return
	if unread and text != "" and not _status_toast_lbl.text.split("\n").has(text):
		if planted_no_stack:
			toasts_cut += 1
			if toasts_cut_lines.size() < 40:
				toasts_cut_lines.append("%s  <=  %s" % [_status_toast_lbl.text.left(70), text.left(70)])
		else:
			toasts_stacked += 1
			var lines := Array(_status_toast_lbl.text.split("\n"))
			lines.push_front(text)
			var top := lines
			if planted_fourth_lost:
				top = lines.slice(0, TOAST_STACK)
			while top.size() > TOAST_STACK or top.size() > 1 and _toast_rows("\n".join(PackedStringArray(top))) > TOAST_LINES:
				var h := top.find(_hint) if _hint != "" else -1          # what teaches gives way before what has happened
				var off := String(top.pop_at(h)) if h > 0 else String(top.pop_back())
				if not planted_cut:
					_steps_back(off)
			text = "\n".join(PackedStringArray(top))
			duration = maxf(duration, _status_toast_timer)
	elif unread and text != "" and _status_toast_lbl.text.split("\n").has(text):
		return                                   # the same line again while it is still up
	duration = maxf(duration, 1.0 + text.length() / TOAST_LETTERS_PER_S)
	if in_the_thick():
		_said_in_fight[text] = true
	if shown_hook.is_valid() and msg.strip_edges() != "":
		shown_hook.call(msg.strip_edges())
	_say_toast(text, duration)
	_sync_ambient_visibility()


func _say_toast(text: String, duration: float) -> void:
	_toast_dur = duration
	_status_toast_lbl.text = text
	_stand_toast()
	var du := SIGN_DU if _short_sign() else TOAST_DU
	if float(_status_toast_lbl.get_meta(&"hud_font_base", 0.0)) != du:
		_status_toast_lbl.set_meta(&"hud_font_base", du)
		_status_toast_lbl.add_theme_font_size_override(&"font_size", _Metrics.font(du, _Metrics.text_scale(text_scale), _Metrics.FLOOR_BODY))
	# Bounded wrap: the line is as wide as its words up to 520 du, then it wraps.
	_status_toast_lbl.custom_minimum_size = Vector2(maxf(80.0, _snug(_status_toast_lbl, TOAST_ASIDE_DU if in_the_thick() else TOAST_WIDE_DU)), 0.0)
	_status_toast_timer = duration


## How many written lines `text` takes in the toast's widest panel.
func _toast_rows(text: String) -> int:
	var font := _status_toast_lbl.get_theme_font(&"font")
	var fs := _status_toast_lbl.get_theme_font_size(&"font_size")
	var n := 0
	for one: String in text.split("\n"):
		n += maxi(1, roundi(font.get_multiline_string_size(one, HORIZONTAL_ALIGNMENT_LEFT, TOAST_WIDE_DU, fs).y / font.get_height(fs)))
	return n


## With a blade at work the lines stand in the quiet right column, one at a time, and not over the hero and his foe; the others wait.
const ASIDE_S := 5.0
var _aside_s := 0.0
var _said_in_fight := {}                 # what this fight has said: the same line never comes twice while it lasts
static var planted_fight_again := false  # tests only


## A place's name or a foe's bar stands close under the compass now.
func under_compass_taken() -> bool:
	return (_location_banner != null and _location_banner.visible) or (_target_panel != null and _target_panel.visible)


func in_the_thick() -> bool:
	return _aside_s > 0.0


## `at_work`: he strikes, guards or is struck now. Called each frame.
func set_blade(at_work: bool, dt: float) -> void:
	var was := in_the_thick()
	_aside_s = ASIDE_S if at_work or _vitals_in_combat else maxf(0.0, _aside_s - dt)
	if not in_the_thick():
		_said_in_fight.clear()
	if was == in_the_thick() or _status_toast_panel == null:
		return
	_stand_toast()
	if not planted_reads_on:
		if in_the_thick():
			_lay_by()
		elif _status_toast_timer <= 0.0:
			_tell_next()
	elif in_the_thick() and _status_toast_timer > 0.0:
		var lines := _status_toast_lbl.text.split("\n")
		for i in range(lines.size() - 1, 0, -1):
			_steps_back(lines[i])
		_said_in_fight[lines[0]] = true
		_say_toast(lines[0], minf(_status_toast_timer, 1.0 + lines[0].length() / TOAST_LETTERS_PER_S))
	_sync_ambient_visibility()


## A blade is drawn on him: nobody reads on while he is struck. What stands there goes at once, and with what still waited it comes whole
## when the fight is over, if he had no time to read it and it is still so. What belonged to that moment alone (a cry, the hour) does not.
var _laid_by: Array = []                     # [line, "dungeon" or "surface"]
static var planted_reads_on := false         # tests only: as it was, it stays for its whole reading time


func _lay_by() -> void:
	var name_stands := _status_toast_timer > 0.0 and _status_toast_lbl.text == _place_says and _place_says == _room_said      # one short row: where he is
	if _status_toast_timer > 0.0 and _sign != "" and _status_toast_lbl.text == _sign:        # the sign of a blow is for this very moment
		name_stands = true
	var where := _last_banner_key.get_slice("|", 1)
	var lines: Array = []
	if name_stands:
		pass
	elif _status_toast_timer > 0.0 and _status_toast_lbl.text == _place_says:
		_place_words.push_front(_place_says)
		_place_says = ""
	elif _status_toast_timer > 0.0:
		for l: String in _status_toast_lbl.text.split("\n"):
			if planted_comes_back or float(_stood.get(l, 0.0)) < maxf(STOOD_READ_S, l.length() / TOAST_LETTERS_PER_S):
				lines.append(l)
	lines.append_array(_toasts_waiting)
	var before := _laid_by
	_laid_by = []
	for l: String in lines:
		if l != "" and not _cries.has(l) and not _only_now.has(l):
			_laid_by.append([l, where])
	_laid_by.append_array(before)
	_toasts_waiting.clear()
	_waits_since.clear()
	_stood.clear()
	_came_back.clear()
	if name_stands:
		return
	_status_toast_timer = 0.0
	_toast_keep_s = 0.0
	_alone_s = 0.0
	_status_toast_panel.visible = false


func _tell_next() -> void:
	var next := _next_waiting()
	if next != "":
		_returns = next
		show_toast(next)
		_returns = ""


## The few words at a blow stand under his foe's name, where the eyes are, clear of both bodies; not in the column at the side, where nobody
## looks for the second they last (my frames of the troll's fight, 30 December 2026).
func _short_sign() -> bool:
	return _sign != "" and _status_toast_lbl.text == _sign and _sign.length() <= SIGN_SHORT


func _stand_toast() -> void:
	var id := _Layout.FEEDBACK
	if _short_sign():
		id = _Layout.DIGEST
	elif in_the_thick() and not is_help_visible():      # (the help stands in that column)
		id = _Layout.HELP
	if _status_toast_panel.get_meta(&"hud_region", &"") == id:
		return
	_status_toast_panel.reparent(_holder(id), false)
	_pin(_status_toast_panel, 1.0 if id == _Layout.HELP else 0.5, 1.0 if id == _Layout.FEEDBACK else 0.0, Vector2.ZERO)
	_Layout.tag(_status_toast_panel, id)
	_layout()


func _hero_at_work() -> bool:
	var a: Variant = get_parent().get("player_actor") if get_parent() != null else null
	if not a is RigActor or not is_instance_valid(a) or (a as RigActor).fsm == null:
		return false
	return (a as RigActor).fsm.state in [ActionFSM.State.WINDUP, ActionFSM.State.ACTIVE, ActionFSM.State.RECOVER, ActionFSM.State.BLOCK, ActionFSM.State.SHOVE, ActionFSM.State.HITSTUN, ActionFSM.State.STAGGER]


const ONE_MOMENT_S := 1.5
var _waits_t := 0.0                          # the notices' own clock, and since when each waits
var _waits_since := {}
static var planted_old_first := false        # tests only: in a fight the last word waits behind all others, and with four waiting it is dropped


## A word that is true only now ("You wait 1 h. It is 19:01."): what pushes it off the panel ends it, for an hour later it is false.
var _only_now := {}
static var planted_late := false       # tests only: it waits its turn like any other


## What can be seen of a place (a web across the way, a husk under the roof), said the common way right after this: with a blade at work it
## steps back for whatever happens, and is told after that.
var _hint := ""
static var planted_fourth_lost := false # tests only: a fourth line pushes the oldest off for good
static var planted_hint_stays := false # tests only: it holds the panel until it is read, and his own deed waits behind it


func note_hint(msg: String) -> void:
	_hint = VoiceWords.say(InputPrompt.fill(msg.strip_edges()))


func show_toast_now(msg: String, duration := 3.5) -> void:
	_only_now.clear()                    # the one before is over with this one
	_only_now[VoiceWords.say(InputPrompt.fill(msg.strip_edges()))] = true
	show_toast(msg, duration)


## A line that stood there steps back for another. One that has stood for two seconds in all has been read and does not return; one that
## has not returns once (QA, 30 December: the same warning three times in six seconds).
const STOOD_READ_S := 2.0
var _stood := {}                             # line -> for how long it has stood
var _came_back := {}                         # line -> true: it has stepped back once
var _returns := ""                           # the one that is being told again now
static var planted_comes_back := false       # tests only: it returns every time


## A line that has stood there already is no news when some minutes of the world's clock have gone by, or he has come up from under ground or
## gone down since ("You go down into the barrow", told again out on the hill after a look at the map).
const NEWS_MINUTES := 5
var world_clock := Callable()                # -> the world's minute; unset: the journey's own
var _back_at := {}                           # line -> [the minute it stepped back, "dungeon" or "surface"]
static var planted_long_ago := false         # tests only: it comes again however long ago it was


func _world_minute() -> int:
	if world_clock.is_valid():
		return int(world_clock.call())
	var hour := get_parent().get_node_or_null(ValleyFirstHour.NODE_NAME) as ValleyFirstHour if get_parent() != null else null
	if hour != null:
		return hour.now_min()                # (the journey's own tick goes by whole hours)
	var s: Variant = get_parent().get(&"session") if get_parent() != null else null
	var c: Variant = (s as Object).get(&"chronicle") if s is Object and is_instance_valid(s) else null
	return int((c as Object).call(&"get_tick")) if c is Object and is_instance_valid(c) and (c as Object).has_method(&"get_tick") else 0


func _steps_back(line: String, first := true) -> void:
	if not planted_comes_back and (float(_stood.get(line, 0.0)) >= STOOD_READ_S or _came_back.has(line)):
		return
	_toast_waits(line, first)
	if _toasts_waiting.has(line):
		_came_back[line] = true
		_back_at[line] = [_world_minute(), _last_banner_key.get_slice("|", 1)]
		_said_in_fight.erase(line)           # (it may come again in this fight)


func _toast_waits(line: String, first := false) -> void:
	if line == "" or line == _sign or _toasts_waiting.has(line) or _cries.has(line) or (_only_now.has(line) and not planted_late):
		return
	if planted_old_first:
		_toasts_waiting.insert(0 if first else _toasts_waiting.size(), line)
		_toasts_waiting = _toasts_waiting.slice(0, TOAST_WAITING)
		return
	# What has just happened goes before what has waited longer; what belongs to one moment keeps its order. With no room left the one
	# that has waited longest goes. (In a fight the newest was dropped: what a boss had kept, a trap that had sprung.)
	var i := 0
	while not first and i < _toasts_waiting.size() and _waits_t - float(_waits_since.get(_toasts_waiting[i], -INF)) <= ONE_MOMENT_S:
		i += 1
	_toasts_waiting.insert(i, line)
	_waits_since[line] = -INF if first else _waits_t         # (`first`: it has stood there already)
	while _toasts_waiting.size() > TOAST_WAITING:
		var oldest := _toasts_waiting.size() - 1
		for k in range(oldest, -1, -1):
			if float(_waits_since.get(_toasts_waiting[k], -INF)) < float(_waits_since.get(_toasts_waiting[oldest], -INF)):
				oldest = k
		_waits_since.erase(_toasts_waiting[oldest])
		_toasts_waiting.remove_at(oldest)
	if _waits_since.size() > TOAST_WAITING * 4:              # (those taken back meanwhile)
		for l: String in _waits_since.keys():
			if not _toasts_waiting.has(l):
				_waits_since.erase(l)


## He walks into a room under ground: its name, one line and at once; what there is to tell of the place, `more`, comes after it line by
## line, each no longer than one row, when nothing else is being said and no blade is at work. The name of the room before goes.
var _place_words: Array[String] = []
var _place_says := ""                 # the line of it that stands there now
var _room_said := ""
static var planted_room_stack := false      # tests only: all of it at once, as before


func room_words(room: String, more: Array[String]) -> void:
	if planted_room_stack:
		show_toast(" ".join(PackedStringArray([room] + more)))
		return
	_place_words.erase(_room_said)
	drop_toast(_room_said)
	for t: String in more:
		for row: String in one_rows(t):
			if row != _place_says and not _place_words.has(row):
				_place_words.append(row)
	var rows := one_rows(room)
	_room_said = rows[0] if not rows.is_empty() else ""
	if _room_said == "":
		return
	if _status_toast_timer > 0.0 and _status_toast_lbl.text != _place_says or in_the_thick() or _alone_s > 0.0:
		_place_words.push_front(_room_said)
		return
	show_toast(_room_said)
	_place_says = _room_said


## Nothing is being said (what a place has to say of itself gives way) and no blade is at work: a line shown now stands alone.
func free_to_say() -> bool:
	return not in_the_thick() and _alone_s <= 0.0 and _toasts_waiting.is_empty() and (_status_toast_timer <= 0.0 or _status_toast_lbl.text == _place_says and _place_says != _room_said)


func _place_goes_on() -> void:
	if _place_words.is_empty() or _status_toast_timer > 0.0 or not _toasts_waiting.is_empty() or in_the_thick() or _alone_s > 0.0 or _status_toast_panel == null:
		return
	var line: String = _place_words.pop_front()
	_place_says = ""
	show_toast(line)
	_place_says = _status_toast_lbl.text


## `text` in pieces that each fill one row of the panel at the most: whole sentences where they fit, else broken at a comma, else at a word.
func one_rows(text: String) -> Array[String]:
	var out: Array[String] = []
	var rest := VoiceWords.say(InputPrompt.fill(text.strip_edges()))
	while rest != "":
		if _status_toast_lbl == null or _toast_rows(rest) <= 1:
			out.append(rest)
			break
		var at := {"stop": -1, "comma": -1, "word": -1}
		var i := rest.find(" ")
		while i > 0 and _toast_rows(rest.left(i)) <= 1:
			var c := rest[i - 1]
			at["word"] = i
			if c in [".", "!", "?"]:
				at["stop"] = i
			elif c in [",", ";", ":"]:
				at["comma"] = i
			i = rest.find(" ", i + 1)
		var cut: int = at["stop"] if int(at["stop"]) > 0 else (at["comma"] if int(at["comma"]) > 0 else at["word"])
		if cut <= 0:
			out.append(rest)
			break
		out.append(rest.left(cut).strip_edges())
		rest = rest.substr(cut).strip_edges()
	return out


## He has come to another place: what was still to be said of the one before is not said here.
func toasts_anew() -> void:
	_while.clear()
	_cries.clear()
	_stood.clear()
	_came_back.clear()
	_back_at.clear()
	_toasts_waiting.clear()
	_laid_by.clear()
	_waits_since.clear()
	_sign = ""
	_place_words.clear()
	_place_says = ""
	_room_said = ""
	_alone_s = 0.0
	_status_toast_timer = 0.0
	if _status_toast_panel != null:
		_status_toast_panel.visible = false


func tick_hud_effects(dt: float) -> void:
	var step := maxf(0.0, dt)
	_waits_t += step
	_tick_stamina_vignette(step)
	var waits := keep_waits and _toast_keep_s > 0.0          # he is set down and the ground still comes: the place's name is read after that
	if not waits:
		_toast_keep_s = maxf(0.0, _toast_keep_s - step)
	if _alone_s > 0.0 and not waits:
		_alone_s = maxf(0.0, _alone_s - step)
		if _alone_s <= 0.0:
			_sync_ambient_visibility()
	if _status_toast_timer > 0.0 and not waits and (not _behind_window or planted_lost_behind):
		for line: String in _status_toast_lbl.text.split("\n"):
			_stood[line] = float(_stood.get(line, 0.0)) + step
		_status_toast_timer = maxf(0.0, _status_toast_timer - step)
		if _status_toast_timer <= 0.0:
			_sign = ""
		var next := _next_waiting() if _status_toast_timer <= 0.0 else ""
		if next != "":
			_returns = next
			show_toast(next)
			_returns = ""
		elif _status_toast_timer <= 0.0 and _status_toast_panel != null:
			_status_toast_panel.visible = false
			_stood.clear()
			_came_back.clear()

	_place_goes_on()
	var target_on := _target_timer > 0.0 or _target_locked
	if _location_timer > 0.0 and _location_banner != null and _alone_s <= 0.0:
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
			_location_banner.visible = not is_ambient_suppressed() and not _dialogue_open and not _almanac_open and not target_on and not _vitals_in_combat

	if _target_panel != null and not _target_locked and _target_timer > 0.0:
		_target_timer = maxf(0.0, _target_timer - step)
		if _target_timer <= 0.0:
			_target_panel.visible = false
			_target_panel.modulate.a = 0.0
		else:
			var ta := clampf(_target_timer / 0.45, 0.0, 1.0) if _target_timer < 0.45 else 1.0
			_target_panel.modulate.a = ta
			_target_panel.visible = not is_ambient_suppressed()
	elif _target_panel != null and _target_locked:
		_target_panel.modulate.a = 1.0

	var calm := _is_vitals_calm()
	if _vitals_box != null:
		var target_a := CALM_VITALS_ALPHA if calm else ACTIVE_VITALS_ALPHA
		var speed := 5.5 if target_a > _vitals_alpha else 2.2
		_vitals_alpha = move_toward(_vitals_alpha, target_a, speed * step)
		_apply_vitals_alpha()
	if _weapon_box != null:
		_weapon_show_s = maxf(0.0, _weapon_show_s - step)
		var wa := CALM_WEAPONS_ALPHA if (calm and not target_on and _weapon_show_s <= 0.0) else 1.0
		var wspeed := 5.5 if wa > _weapons_alpha else 2.2
		_weapons_alpha = move_toward(_weapons_alpha, wa, wspeed * step)
		_weapon_box.modulate.a = _weapons_alpha
		# The name is legible or gone, never a ghost over the paving (lead capture 07): it fades out with the
		# strip's calm and is back at full strength in a fight or for a moment after a weapon change.
		if _weapon_lbl != null:
			_weapon_lbl.self_modulate.a = clampf((_weapons_alpha - CALM_WEAPONS_ALPHA) / (1.0 - CALM_WEAPONS_ALPHA), 0.0, 1.0)
	if _health_bar != null:
		_health_bar.tick(step)
		_stamina_bar.tick(step)
		_focus_bar.tick(step)
		_target_hp_bar.tick(step)
		_target_poise_bar.tick(step)


## A feedback line taller than its row (large text, two lines at once) grows upwards: the eye stands on top of it then.
func _eye_over_feedback() -> void:
	if awareness_eye == null or _status_toast_panel == null or not awareness_eye.visible or in_the_thick():
		return
	var free := (_status_toast_panel.get_parent() as Control).position.y - (awareness_eye.get_parent() as Control).position.y - awareness_eye.size.y * 0.5 \
		- (awareness_eye.get_parent() as Control).size.y * 0.5
	var over := _status_toast_panel.size.y - (_status_toast_panel.get_parent() as Control).size.y
	var up := -maxf(0.0, over - free) if _status_toast_panel.visible else 0.0      # no line there: its own place
	awareness_eye.offset_top += up - _eye_up
	awareness_eye.offset_bottom += up - _eye_up
	_eye_up = up


func _process(dt: float) -> void:
	keep_waits = _toast_keep_s > 0.0 and _is_held()
	set_blade(_hero_at_work(), dt)
	tick_hud_effects(dt)
	_eye_over_feedback()
	_prompt_under_card()
	if _Layout.prompt_over > 0.0:
		_lift_feedback()                        # (what is said may have more rows than when the prompt came)
	_update_goal_sign()
	_update_said(get_process_delta_time())
	# A remap or a pad press while a prompt is up: its key cap and words follow at once (InputPrompt.epoch).
	if _prompt_text != "" and InputPrompt.epoch() != _prompt_epoch:
		_apply_prompt(_prompt_text)
	_sync_heading()
	_ask_t += dt
	var now := _prompt_state()
	if now != _ask_state or _moved_since_asked(ASK_LEAP_M, ASK_LEAP_TURN):
		_ask_state = now
		wholes += 1
		_sync_prompt()
	elif _asking or _ask_t >= ASK_EVERY_S or _moved_since_asked():
		_ask_on()
	_update_lock_marker()
	_update_wind_mark()


## The heading follows the lens every frame; what is in reach is asked of the world ten times a second, and at once when he has
## gone ASK_STEP_M or turned ASK_TURN, goes below or up, falls or gets up, or a prompt set on purpose comes or goes. The key asks for itself before it acts
## (LivingValley.action_context_interact), so the words on the screen are always those of the act. It was asked twice a frame,
## 1.2 ms of every one at a village's square and up to 7 in the slowest.
const ASK_EVERY_S := 0.1
const ASK_STEP_M := 0.5
const ASK_TURN := 0.2
const ASK_LEAP_M := 1.5               # so far since the last asking (set down elsewhere, or the frames are slow): the whole at once
const ASK_LEAP_TURN := 1.2
var wholes := 0                        # how often a frame had to ask the whole at once (test_defeat_frame DF6)
var asked := 0                         # how often the world was asked (test_key_as_told KT8)
var _ask_t := ASK_EVERY_S
var _ask_state := -1
var _ask_at := Vector3.INF
var _ask_yaw := 0.0


func _moved_since_asked(m := ASK_STEP_M, turn := ASK_TURN) -> bool:
	var a: Variant = get_parent().get("player_actor") if get_parent() != null else null
	if not (a is Node3D) or not is_instance_valid(a):
		return false
	return (a as Node3D).global_position.distance_squared_to(_ask_at) > m * m \
		or absf(angle_difference(_look_yaw(get_parent(), a as Node3D), _ask_yaw)) > turn


## Where he looks (the key goes by it): the lens; in third person his body stands still while it turns.
static func _look_yaw(host: Node, a: Node3D) -> float:
	var pc: Variant = host.get("player_ctrl")
	if pc is PlayerController and is_instance_valid(pc):
		return (pc as PlayerController).cam_yaw
	var yaw: Variant = a.get("face_yaw")
	return float(yaw) if yaw is float else 0.0


## What changes the prompt's rule itself.
func _prompt_state() -> int:
	var p := get_parent()
	var a: Variant = p.get("player_actor") if p != null else null
	var down := a is Node3D and is_instance_valid(a) and (a as Node3D).has_method(&"is_down") and bool((a as Node3D).call(&"is_down"))
	return int(_in_dungeon) + 2 * int(down) + 4 * int(_manual_prompt_active)


## Clockwise bearing in radians (0 north, PI/2 east) of something `delta` metres away.
static func compass_bearing(delta: Vector3) -> float:
	return atan2(delta.x, -delta.z)


## Whether he has been set down and the ground there still comes.
func _is_held() -> bool:
	var p := get_parent()
	var w: Variant = p.get("world") if p != null else null
	var a: Variant = p.get("player_actor") if p != null else null
	return w is ValleyWorld and is_instance_valid(w) and a is Node3D and is_instance_valid(a) and (w as ValleyWorld).is_held(a as Node3D)


func _sync_compass_and_prompt_from_parent() -> void:
	_sync_heading()
	_sync_prompt()


## Behind a card, when he has been set down elsewhere: the whole asking and the ribbon there, which the first frame he sees would
## have to make (30 ms). True when there was something to ask; the frame after finds it done.
func settle_place() -> bool:
	var now := _prompt_state()
	if now == _ask_state and not _moved_since_asked(ASK_LEAP_M, ASK_LEAP_TURN):
		return false
	_ask_state = now
	_sync_compass_and_prompt_from_parent()
	return true


## The prompt as the world stands now, without waiting for the next asking.
func ask_prompt_now() -> void:
	_sync_prompt()


func _sync_heading() -> void:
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
	# The ribbon speaks the camera's convention (0 looks down -z, north). A body's yaw looks down +z at 0.
	yaw = wrapf(yaw + PI, -PI, PI)
	var pctrl_v: Variant = p.get("player_ctrl")
	if pctrl_v != null and is_instance_valid(pctrl_v):
		var cyaw_v: Variant = pctrl_v.get("cam_yaw")
		if cyaw_v is float or cyaw_v is int:
			yaw = float(cyaw_v)

	_sync_goal(p, actor)
	# Collect subtle discovered landmark bearings relative to player
	var landmarks: Array = []
	var known: MapKnowledge = MapKnowledge.of(p) if p.get(&"session") is Object else null
	var underground := ValleyWorld.in_dungeon(actor.global_position)
	var world_v: Variant = p.get("world")
	if world_v != null and is_instance_valid(world_v):
		var anchors_v: Variant = world_v.get("anchors")
		if anchors_v is Dictionary and world_v.has_method(&"world_pos") and not underground:
			var ad: Dictionary = anchors_v as Dictionary
			for ak: String in ["tavern_door", "smithy_yard", "barrow_mouth"]:
				if ad.has(ak):
					var wp: Vector3 = _anchor_point(world_v, ad, ak)
					var delta := wp - actor.global_position
					if known != null and not known.is_revealed(active_slot, wp.x, wp.z):
						continue                       # only what he has found
					if not goal.is_empty() and Vector2(wp.x - goal["pos"].x, wp.z - goal["pos"].z).length() < 14.0:
						continue                       # the banner stands for it now
					if Vector2(delta.x, delta.z).length() > 4.0:
						var bearing := compass_bearing(delta)
						landmarks.append({"bearing": bearing, "kind": LANDMARK_SIGNS[ak]})
	if not underground and known != null and world_v is ValleyWorld:
		var from := Vector2(actor.global_position.x, actor.global_position.z)
		if Time.get_ticks_msec() >= _places_next or _places_slot != active_slot:
			_places_next = Time.get_ticks_msec() + PLACES_EVERY_MS
			_places_slot = active_slot
			_places_near = _PlaceBook.near(p, active_slot, from)
		for r: Dictionary in _places_near:
			var to: Vector2 = r["at"]
			if [goal, goal_pin].any(func(g: Dictionary) -> bool: return not g.is_empty() and to.distance_to(Vector2(g["pos"].x, g["pos"].z)) < 14.0):
				continue
			landmarks.append({"bearing": compass_bearing(Vector3(to.x - from.x, 0.0, to.y - from.y)), "kind": "wild", "sign": _PlaceSign.sign_of(String(r["poi"]), String(r["family"])), "state": r["state"]})
	if _compass_ribbon != null:
		_compass_ribbon.set_goals(_goal_on_ribbon(goal, actor), _goal_on_ribbon(goal_pin, actor))
		_compass_ribbon.no_distance = _target_panel != null and _target_panel.visible       # a foe's bar has that place
		_compass_ribbon.set_heading(yaw, landmarks)


## Standing in the valley he asks a piece a frame (LivingValley.ask_step), five frames for the whole; everywhere else at once.
var _asking := false


func _ask_on() -> void:
	var p := get_parent()
	if p == null or not is_instance_valid(p) or not p.has_method(&"ask_step") or _ask_state != 0:
		_sync_prompt()
		return
	if not _asking:
		var a: Variant = p.get("player_actor")
		if not (a is Node3D) or not is_instance_valid(a):
			return
		_asking = true
		_note_asked(a as Node3D)
	var words: Variant = p.call(&"ask_step")
	if words != null:
		_asking = false
		_sync_prompt(words)


func _note_asked(actor: Node3D) -> void:
	_ask_t = 0.0
	asked += 1
	_ask_at = actor.global_position
	_ask_yaw = _look_yaw(get_parent(), actor)


## `words`: what the world has answered already; else it is asked now, for the whole.
func _sync_prompt(words: Variant = null) -> void:
	var p := get_parent()
	if p == null or not is_instance_valid(p):
		return
	var actor_v: Variant = p.get("player_actor")
	if not (actor_v is Node3D) or not is_instance_valid(actor_v):
		return
	var actor := actor_v as Node3D
	if words == null:
		_asking = false
		_note_asked(actor)
	var seat := ValleySeats.key_words(p) if _manual_prompt_active and not _in_dungeon else ""
	if seat != _seat_words:
		_seat_words = seat
		_apply_prompt(_prompt_text)
	# Auto proximity prompt (<= 3.0 m) when no explicit manual prompt override is set
	if actor.has_method(&"is_down") and bool(actor.call(&"is_down")):
		if _prompt_text != "":
			_apply_prompt("")           # on the ground there is nothing to use until he is up
	elif SettledLine.text(actor) != "":
		if SettledLine.text(actor) != _prompt_text:
			_apply_prompt(SettledLine.text(actor))
	elif not _manual_prompt_active and not _in_dungeon:
		var near_prompt := String(words) if words != null else _resolve_parent_proximity_prompt(p, actor.global_position)
		if near_prompt != _prompt_text:
			_apply_prompt(near_prompt)
		_prompt_to_target_side(p, actor.global_position)
	elif _in_dungeon and not _manual_prompt_active:
		# Below, what is in reach, and the way out where he came down; elsewhere the key does nothing and says nothing.
		var below := String(p.call(&"dungeon_prompt")) if p.has_method(&"dungeon_prompt") else ""
		if below != _prompt_text:
			_apply_prompt(below)


## First-look round nine: the prompt stands at the side of its band where the thing it names is, never over the hero.
const _PromptSide := preload("res://ui/kit/prompt_side.gd")
var prompt_side := 0.5
func _prompt_to_target_side(parent_scene: Node, player_pos: Vector3) -> void:
	if _prompt_panel == null or _prompt_text.strip_edges() == "":
		return
	var at: Variant = null
	if parent_scene.has_method(&"interact_target"):
		var t: Variant = parent_scene.get(&"last_interact_target")       # the one the words were just made from
		if t == null:
			t = parent_scene.call(&"interact_target")
		if t is Dictionary and not (t as Dictionary).is_empty():
			at = (t as Dictionary).get("pos")
	if at == null:
		var door := FlagonDoor.of(parent_scene)
		if door != null and door.at_door(player_pos):
			at = door.entry().get("door")
	var side := _PromptSide.of(get_viewport().get_camera_3d() if get_viewport() != null else null, at, prompt_side)
	if side != prompt_side:
		prompt_side = side
		_pin(_prompt_panel, side, 1.0, Vector2.ZERO)


func _resolve_parent_proximity_prompt(parent_scene: Node, player_pos: Vector3) -> String:
	# Where the player stands, the prompt is the scene's own rule for the key (LivingValley.key_use: its pick, else its
	# old Flagon/smithy/barrow uses), and nothing else: no words here means E does nothing (QA audit 1 item 3). Another
	# spot (tools, tests asking about a place) is answered from the nearest things below.
	if parent_scene.has_method(&"interact_prompt"):
		var actor_v: Variant = parent_scene.get("player_actor")
		if actor_v is Node3D and is_instance_valid(actor_v) and (actor_v as Node3D).global_position.distance_to(player_pos) < 0.05:
			return String(parent_scene.call(&"interact_prompt"))
	var flagon_txt := FlagonDoor.prompt_for(parent_scene, player_pos)  # WS2: the Flagon's door
	if flagon_txt != "":
		return flagon_txt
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
					best_txt = ScreenWords.raw("valley.living.use", {"short_label": String(near_st.get("short_label", ScreenWords.w("valley.hud.station")))})

		var enc_v: Variant = parent_scene.get("road_encounters")
		if enc_v != null and is_instance_valid(enc_v) and enc_v.has_method(&"find_nearest_encounter"):
			var near_enc: Dictionary = enc_v.call(&"find_nearest_encounter", player_pos, PROXIMITY_PROMPT_RADIUS_M)
			if not near_enc.is_empty():
				var d := float(near_enc.get("distance_m", 99.0))
				if d <= best_d:
					best_d = d
					best_txt = ScreenWords.raw("valley.living.speak_with", {"short_label": String(near_enc.get("short_label", ScreenWords.w("valley.hud.traveller")))})

		var wild_v: Variant = parent_scene.get("wilderness_sites")
		if wild_v != null and is_instance_valid(wild_v) and wild_v.has_method(&"find_nearest_site"):
			var near_w: Dictionary = wild_v.call(&"find_nearest_site", player_pos, PROXIMITY_PROMPT_RADIUS_M)
			if not near_w.is_empty():
				var d := float(near_w.get("distance_m", 99.0))
				if d <= best_d:
					best_d = d
					best_txt = ScreenWords.raw("valley.living.inspect", {"short_label": String(near_w.get("short_label", ScreenWords.w("valley.hud.landmark")))})

		var ws_v: Variant = parent_scene.get("pillar_hub")
		if ws_v != null and is_instance_valid(ws_v) and ws_v.has_method(&"find_nearest_waystone"):
			var near_ws: Dictionary = ws_v.call(&"find_nearest_waystone", player_pos, PROXIMITY_PROMPT_RADIUS_M)
			if not near_ws.is_empty():
				var d := float(near_ws.get("distance_m", 99.0))
				if d <= best_d:
					best_d = d
					best_txt = ScreenWords.raw("valley.living.inspect", {"short_label": String(near_ws.get("short_label", ScreenWords.w("valley.hud.notice_post")))})

	# The old Flagon/smithy/barrow uses: the scene's own table (LivingValley.legacy_use), the one the key acts by.
	if parent_scene.has_method(&"legacy_use"):
		var lu: Dictionary = parent_scene.call(&"legacy_use", player_pos)
		if not lu.is_empty() and float(lu["distance_m"]) <= best_d:
			best_txt = String(lu["words"])
	return best_txt


## The forge's words once the day's shift is worked (ValleySkillLessons "shift"): E still answers there, with why.
static func _smithy_prompt(scene: Object, txt: String) -> String:
	var s: Variant = scene.get(&"session") if scene != null else null
	var bl := ValleySkillLessons.of(s as Object) if s is ValleySession else null
	if bl == null:
		return txt
	var chk := bl.bound_check(int(scene.get(&"local_slot")), "shift")
	return txt if bool(chk["ok"]) else ScreenWords.w("valley.hud.worked_today_again_after_dawn", {"txt": txt, "at": String(chk["at"])})


## Where a legacy anchor's act really happens. "smithy_yard" was a point on the green 4 m south of its centre with
## no smithy near it (lead capture 07/12: "Work at the Smithy" offered mid-square); the smithy's work is at the
## forge itself (ValleyWorld.smithy_pos), as living_valley.action_context_interact now has it too.
static func _anchor_point(world_v: Object, ad: Dictionary, key: String) -> Vector3:
	if key == "smithy_yard":
		var sp: Variant = world_v.get("smithy_pos")
		if sp is Vector3 and (sp as Vector3) != Vector3.ZERO:
			return sp as Vector3
	return world_v.call(&"world_pos", Vector3(ad[key]))


## The banner's time of day comes from the sky the player is standing under: the scene's atmosphere rig
## (`get_time_of_day_label()` or `get_hour()` when it has them, else the hour of the last snapshot it applied).
## The Chronicle tick moves in whole days, so it is only the fallback for scenes with no rig.
func _banner_time_of_day(chronicle: Object) -> String:
	var scene := get_parent()
	var rig: Variant = scene.get(&"atmosphere_rig") if scene != null else null
	if rig is Object and is_instance_valid(rig):
		var rig_o := rig as Object
		if rig_o.has_method(&"get_time_of_day_label"):
			var lbl := String(rig_o.call(&"get_time_of_day_label"))
			if lbl.strip_edges() != "":
				var sky: Dictionary = rig_o.call(&"get_rig_telemetry") if rig_o.has_method(&"get_rig_telemetry") else {}
				return under_the_sky(lbl, float(sky.get("hour_f", 12.0)), String(sky.get("weather_state", "clear")))
		if rig_o.has_method(&"get_hour"):
			return time_of_day_for_hour(float(rig_o.call(&"get_hour")))
		if rig_o.has_method(&"get_rig_telemetry"):
			var tel: Variant = rig_o.call(&"get_rig_telemetry")
			if tel is Dictionary and (tel as Dictionary).has("hour"):
				return time_of_day_for_hour(float((tel as Dictionary)["hour"]) + float((tel as Dictionary).get("minute", 0)) / 60.0)
	return _poetic_time_of_day(chronicle)


const SKIES: Array[String] = ["overcast", "fog", "rain", "storm", "snow", "blizzard"]


## The hours' own titles tell of light (stars, gold, a high sun): under any other sky the plain hour and the weather stand there.
static func under_the_sky(lbl: String, hour_f: float, state: String) -> String:
	if not state in SKIES:
		return lbl
	var part := "night"
	for p: Array in [[5.0, "dawn"], [8.0, "morning"], [12.0, "midday"], [15.0, "afternoon"], [17.5, "dusk"], [20.9, "night"]]:
		if fposmod(hour_f + 0.0001, 24.0) >= float(p[0]):
			part = p[1]
	return ScreenWords.w("valley.hud.hour_and_sky", {"hour": ScreenWords.w("valley.hud.hour." + part), "sky": ScreenWords.w("valley.hud.sky." + state)})


static func time_of_day_for_hour(hour_f: float) -> String:
	return AtmosphereRig.time_of_day_label_for_hour(hour_f)


static func _poetic_time_of_day(chronicle: Object) -> String:
	if chronicle == null or not chronicle.has_method(&"get_tick"):
		return ScreenWords.w("valley.hud.golden_afternoon")
	var tick := int(chronicle.call(&"get_tick"))
	return time_of_day_for_hour(float((tick / 60) % 24))



static func _pin(c: Control, ax: float, ay: float, off: Vector2) -> void:
	c.anchor_left = ax
	c.anchor_right = ax
	c.anchor_top = ay
	c.anchor_bottom = ay
	c.grow_horizontal = Control.GROW_DIRECTION_END if ax <= 0.0 else (Control.GROW_DIRECTION_BEGIN if ax >= 1.0 else Control.GROW_DIRECTION_BOTH)
	c.grow_vertical = Control.GROW_DIRECTION_END if ay <= 0.0 else (Control.GROW_DIRECTION_BEGIN if ay >= 1.0 else Control.GROW_DIRECTION_BOTH)
	c.offset_left = off.x
	c.offset_right = off.x
	c.offset_top = off.y
	c.offset_bottom = off.y
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _hud_label(base_du: float, font_path: String, floor_du: int = _Metrics.FLOOR_HUD_NUMBER) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.set_meta(&"hud_font_base", base_du)
	l.set_meta(&"hud_font_floor", floor_du)
	var f: Font = _SkinLib.load_font(font_path)
	if f != null:
		l.add_theme_font_override(&"font", f)
	# A heavy outline smears small capitals: 3 px under 16 du, 4 px above.
	_Art.outline_label(l, 3 if base_du < 16.0 else 4)
	return l


func _build_hud() -> void:
	_root = Control.new()
	_root.name = "HudRoot"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_root)
	_build_stamina_vignette()
	_frame = Control.new()
	_frame.name = "HudFrame"
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_frame)

	_goal_sign = _GoalSign.new()
	_goal_sign.name = "GoalSign"
	_goal_sign.visible = false
	_goal_sign.modulate.a = 0.0
	_root.add_child(_goal_sign)

	# 1. Compass blade, top centre
	_compass_ribbon = _CompassRibbon.new()
	_compass_ribbon.name = "CompassRibbon"
	_holder(_Layout.COMPASS).add_child(_compass_ribbon)
	_pin(_compass_ribbon, 0.5, 0.0, Vector2.ZERO)

	# 2. Place name on arrival: gilt letters between two flourishes on a wash (shares the target bar's slot)
	_location_banner = PanelContainer.new()
	_location_banner.name = "LocationArrivalBanner"
	_location_banner.visible = false
	_location_banner.modulate.a = 0.0
	_holder(_Layout.COMPASS).add_child(_location_banner)
	_pin(_location_banner, 0.5, 0.0, Vector2(0, 70))      # under the goal's distance
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override(&"separation", -2)
	lv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_location_banner.add_child(lv)
	var lrow := HBoxContainer.new()
	lrow.alignment = BoxContainer.ALIGNMENT_CENTER
	lrow.add_theme_constant_override(&"separation", 14)
	lrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lv.add_child(lrow)
	var lf1 := _ArtPiece.new("hud_iron/flourish_gilt", 1.0, false)
	lf1.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lrow.add_child(lf1)
	_location_title_lbl = _hud_label(34, _Art.FONT_TITLE)
	_location_title_lbl.name = "PlaceName"
	_location_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lrow.add_child(_location_title_lbl)
	var lf2 := _ArtPiece.new("hud_iron/flourish_gilt", 1.0, true)
	lf2.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lrow.add_child(lf2)
	_location_sub_lbl = _hud_label(18, _Art.FONT_BODY_ITALIC, _Metrics.FLOOR_BODY)
	_location_sub_lbl.name = "PlaceSubtitle"
	_location_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lv.add_child(_location_sub_lbl)

	# 3. Target bar: name between flourishes, health groove, poise line
	_target_panel = PanelContainer.new()
	_target_panel.name = "CombatTargetBar"
	_target_panel.visible = false
	_target_panel.modulate.a = 0.0
	_holder(_Layout.COMPASS).add_child(_target_panel)
	_pin(_target_panel, 0.5, 0.0, Vector2(0, 48))
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override(&"separation", 2)
	tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_target_panel.add_child(tv)
	var trow := HBoxContainer.new()
	trow.alignment = BoxContainer.ALIGNMENT_CENTER
	trow.add_theme_constant_override(&"separation", 10)
	trow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tv.add_child(trow)
	var tf1 := _ArtPiece.new("hud_iron/flourish", 0.8, false)
	tf1.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	trow.add_child(tf1)
	_target_name_lbl = _hud_label(16, _Art.FONT_LABEL)
	_target_name_lbl.name = "TargetName"
	trow.add_child(_target_name_lbl)
	var tf2 := _ArtPiece.new("hud_iron/flourish", 0.8, true)
	tf2.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	trow.add_child(tf2)
	_target_hp_bar = _VitalBar.new(COL_HEALTH, "", 340.0, 16.0)
	_target_hp_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tv.add_child(_target_hp_bar)
	_target_poise_bar = _PoiseLine.new(300.0)
	_target_poise_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tv.add_child(_target_poise_bar)
	_target_sub_lbl = _hud_label(18, _Art.FONT_BODY, _Metrics.FLOOR_BODY)      # "Blocked": his only word on whether the arrow counted
	_target_sub_lbl.name = "TargetNote"
	_target_sub_lbl.set_meta(&"hud_font_full_scale", true)
	_target_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_target_sub_lbl.visible = false
	tv.add_child(_target_sub_lbl)

	# 4. Vitals, bottom left: crest and three enamel bars with glyph studs
	_vitals_box = HBoxContainer.new()
	_vitals_box.name = "VitalsCluster"
	_vitals_box.add_theme_constant_override(&"separation", 6)
	_holder(_Layout.VITALS).add_child(_vitals_box)
	_pin(_vitals_box, 0.0, 1.0, Vector2.ZERO)
	_crest = _ArtPiece.new("hud_iron/crest", 0.9, false)
	_crest.size_flags_vertical = Control.SIZE_SHRINK_END
	_vitals_box.add_child(_crest)
	var bars := VBoxContainer.new()
	bars.alignment = BoxContainer.ALIGNMENT_END
	bars.add_theme_constant_override(&"separation", 2)
	bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vitals_box.add_child(bars)
	# 16 du: at 14 the italic hairlines of "Chilled" read as a grey smudge over the yard (my walk, 2560x1080).
	_condition_lbl = _hud_label(16, _Art.FONT_BODY_ITALIC)
	_condition_lbl.name = "Condition"
	_condition_lbl.self_modulate.a = 0.0
	bars.add_child(_condition_lbl)
	_health_bar = _VitalBar.new(COL_HEALTH, "hud_iron/stud_heart", 250.0, 18.0)
	_health_bar.show_ghost = true
	bars.add_child(_health_bar)
	_stamina_bar = _VitalBar.new(COL_STAMINA, "hud_iron/stud_chevron", 214.0, 16.0)
	_stamina_bar.show_recover = true
	_stamina_bar.low_below = STAMINA_LOW
	bars.add_child(_stamina_bar)
	_focus_bar = _VitalBar.new(COL_FOCUS, "hud_iron/stud_star", 214.0, 16.0)
	bars.add_child(_focus_bar)
	corner_ground(bars)
	_apply_vitals_alpha()

	# 5. Weapon strip, bottom right: four diamond sockets on a rail, the weapon in hand named under them
	_weapon_box = VBoxContainer.new()
	_weapon_box.name = "WeaponStrip"
	_weapon_box.add_theme_constant_override(&"separation", 0)
	_weapon_box.modulate.a = _weapons_alpha
	_holder(_Layout.WEAPONS).add_child(_weapon_box)
	_pin(_weapon_box, 1.0, 1.0, Vector2.ZERO)
	_weapon_slots_row = HBoxContainer.new()
	_weapon_slots_row.alignment = BoxContainer.ALIGNMENT_END
	_weapon_slots_row.add_theme_constant_override(&"separation", 2)
	_weapon_slots_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_weapon_box.add_child(_weapon_slots_row)
	for i in ItemLedger.QUICK_CELLS:
		var ws := _WeaponSlot.new()
		ws.configure("", _slot_key_text(i + 1), false)
		_weapon_slots_row.add_child(ws)
		_weapon_slots.append(ws)
	corner_ground(_weapon_slots_row)
	# 18 du: at 14 the weapon in hand was the smallest text on the HUD and did not read at 1080p.
	_weapon_lbl = _hud_label(18, _Art.FONT_LABEL, _Metrics.FLOOR_BODY)
	_weapon_lbl.name = "WeaponInHand"
	_weapon_lbl.text = _weapon_name
	_weapon_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_weapon_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_weapon_lbl.clip_text = true
	_weapon_box.add_child(_weapon_lbl)

	# 6. Interact prompt, bottom centre: key cap and words on a wash
	_prompt_panel = PanelContainer.new()
	_prompt_panel.name = "ProximityPrompt"
	_prompt_panel.visible = false
	_holder(_Layout.PROMPT).add_child(_prompt_panel)
	_pin(_prompt_panel, 0.5, 1.0, Vector2.ZERO)
	var prow := HBoxContainer.new()
	prow.alignment = BoxContainer.ALIGNMENT_CENTER
	prow.add_theme_constant_override(&"separation", 10)
	prow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_panel.add_child(prow)
	_prompt_key = _KeyCap.new()
	_prompt_key.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	prow.add_child(_prompt_key)
	_prompt_lbl = _hud_label(_Metrics.PROMPT_FONT + 1, _Art.FONT_BODY_SEMI, _Metrics.FLOOR_BODY)
	_prompt_lbl.name = "PromptWords"
	_prompt_lbl.set_meta(&"hud_font_full_scale", true)
	prow.add_child(_prompt_lbl)

	# 7. Notice toasts (only when no WorldHudOrchestrator owns them)
	toast_bar = _NoticeToastBar.new()
	toast_bar.max_visible_toasts = 2
	toast_bar.toast_duration_s = 5.5
	add_child(toast_bar)

	# 8. Action feedback line (save, rest, deed): above the caption line, an iron ring and words on a wash
	_status_toast_panel = PanelContainer.new()
	_status_toast_panel.name = "ActionFeedbackBanner"
	_status_toast_panel.visible = false
	_holder(_Layout.FEEDBACK).add_child(_status_toast_panel)
	_pin(_status_toast_panel, 0.5, 1.0, Vector2.ZERO)
	var srow := HBoxContainer.new()
	srow.alignment = BoxContainer.ALIGNMENT_CENTER
	srow.add_theme_constant_override(&"separation", 10)
	srow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_toast_panel.add_child(srow)
	var ring := _ArtPiece.new("hud_iron/ring", 0.85, false)
	ring.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	srow.add_child(ring)
	_status_toast_lbl = _hud_label(TOAST_DU, _Art.FONT_BODY, _Metrics.FLOOR_BODY)
	_status_toast_lbl.name = "FeedbackWords"
	_status_toast_lbl.set_meta(&"hud_font_full_scale", true)
	_status_toast_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_toast_lbl.custom_minimum_size = Vector2(320, 0)
	srow.add_child(_status_toast_lbl)

	# 8b. The goal line, top left under the captions: the step the player is on (ValleyFirstHour)
	_goal_panel = PanelContainer.new()
	_goal_panel.name = "GoalLine"
	_goal_panel.visible = false
	_holder(_Layout.STORY_CARD).add_child(_goal_panel)
	_pin(_goal_panel, 0.0, 0.0, Vector2.ZERO)
	_goal_lbl = _hud_label(15, _Art.FONT_BODY, _Metrics.FLOOR_BODY)
	_goal_lbl.name = "GoalWords"
	_goal_lbl.set_meta(&"hud_font_full_scale", true)
	_goal_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_goal_lbl.max_lines_visible = 4            # the longest goal at the largest text (ValleyFirstHour cuts at 96 letters)
	_goal_panel.add_child(_goal_lbl)

	# 8c. The awareness eye (ValleyAwareness feeds it): who sees the player while he sneaks or does wrong
	awareness_eye = AwarenessEye.new()
	_holder(_Layout.AWARENESS).add_child(awareness_eye)
	_pin(awareness_eye, 0.5, 0.5, Vector2.ZERO)

	# 9. Crosshair (screen centre) and lock-on marker (projected); both hidden until the camera track asks
	_crosshair = _Crosshair.new()
	_crosshair.name = "Crosshair"
	_crosshair.visible = false
	_root.add_child(_crosshair)
	_pin(_crosshair, 0.5, 0.5, Vector2.ZERO)
	_side_mark = _SideMark.new()
	_side_mark.name = "CombatSides"
	_side_mark.visible = false
	_root.add_child(_side_mark)
	_pin(_side_mark, 0.5, 0.5, Vector2.ZERO)
	_wind_mark = _WindMark.new()
	_wind_mark.name = "WindMark"
	_wind_mark.visible = false
	_root.add_child(_wind_mark)
	_pin(_wind_mark, 0.5, 0.5, Vector2.ZERO)
	_lock_marker = _ArtPiece.new("hud_iron/lock_on", 1.0, false)
	_lock_marker.name = "LockOnMarker"
	_lock_marker.visible = false
	_root.add_child(_lock_marker)

	# 10. Controls help (F1), in its own region of the layout
	controls_help = _HelpT.new()
	_root.add_child(controls_help)
	controls_help.bind_scene(&"valley", get_parent(), active_slot)

	# Region tags: the layout audit (HudLayout.audit_canvas) reads them.
	_Layout.tag(_compass_ribbon, _Layout.COMPASS)
	_Layout.tag(_location_banner, _Layout.COMPASS)
	_Layout.tag(_target_panel, _Layout.COMPASS)
	_Layout.tag(_vitals_box, _Layout.VITALS)
	_Layout.tag(_weapon_box, _Layout.WEAPONS)
	_Layout.tag(_prompt_panel, _Layout.PROMPT)
	_Layout.tag(_status_toast_panel, _Layout.FEEDBACK)
	_Layout.tag(_goal_panel, _Layout.STORY_CARD)
	_Layout.tag(awareness_eye, _Layout.AWARENESS)


func _apply_skins() -> void:
	var s := _hud_scale()
	var full := _Metrics.text_scale(text_scale)
	var dark := _in_dungeon
	var ink := INK_DARK_PLACE if dark else INK
	var gilt := GILT_DARK_PLACE if dark else GILT
	var wash_mod := Color(0.8, 0.86, 1.0, 1.0) if dark else Color.WHITE
	# UiSkin ids for the HUD context (the material is hud_iron in both; a dark place only swaps the ink).
	_hud_skin_id = "dark" if dark else "neutral"
	_market_skin_id = "dark" if dark else _culture_id
	for lbl: Label in [_location_title_lbl, _location_sub_lbl, _target_name_lbl, _target_sub_lbl, _condition_lbl,
			_weapon_lbl, _prompt_lbl, _status_toast_lbl, _goal_lbl]:
		if lbl == null:
			continue
		var sc := full if bool(lbl.get_meta(&"hud_font_full_scale", false)) else s
		lbl.add_theme_font_size_override(&"font_size",
				_Metrics.font(float(lbl.get_meta(&"hud_font_base", 14.0)), sc, int(lbl.get_meta(&"hud_font_floor", 13))))
		lbl.add_theme_color_override(&"font_color", ink)
	_location_title_lbl.add_theme_color_override(&"font_color", gilt)
	_target_name_lbl.add_theme_color_override(&"font_color", gilt)
	# The condition word sits on the bare world with no wash behind it: full ink, not the muted one (my walk: a
	# muted "Chilled" was unreadable over the yard at every resolution).
	_condition_lbl.add_theme_color_override(&"font_color", ink)
	_location_banner.add_theme_stylebox_override(&"panel", _Art.slice("hud_iron/wash", {modulate = wash_mod, content = Vector4(34, 12, 34, 14)}))
	_target_panel.add_theme_stylebox_override(&"panel", _Art.slice("hud_iron/wash", {modulate = wash_mod, content = Vector4(38, 10, 38, 12)}))
	_prompt_panel.add_theme_stylebox_override(&"panel", _Art.slice("hud_iron/wash", {modulate = wash_mod, content = Vector4(38, 9, 30, 9)}))
	_status_toast_panel.add_theme_stylebox_override(&"panel", _Art.slice("hud_iron/wash", {modulate = wash_mod, content = Vector4(38, 9, 30, 9)}))
	_goal_panel.add_theme_stylebox_override(&"panel", _Art.slice("hud_iron/caption_pill", {modulate = wash_mod, content = Vector4(32, 10, 32, 10)}))      # its own quiet frame: over a house front the wash was part of the timbers
	_fit_goal()
	_compass_ribbon.apply(s, ink, gilt)
	_goal_sign.gilt = GILT                 # the task has one colour, below ground too
	_goal_sign.h = 19.0 * s
	_goal_sign.queue_redraw()
	_crest.set_art_scale(0.9 * s)
	for b: _VitalBar in [_health_bar, _stamina_bar, _focus_bar, _target_hp_bar]:
		b.set_bar_scale(s)
	_target_poise_bar.set_bar_scale(s)
	_quick_s = s
	_quick_ink = ink
	_fit_quick()
	_prompt_key.apply(full, ink)
	awareness_eye.apply(s, ink, gilt, wash_mod)
	_crosshair.apply(s)
	_side_mark.apply(s)
	_wind_mark.apply(s)


var _quick_s := 1.0
var _quick_ink := Color.WHITE


## The seven cells keep their size while there is room beside the bars; on a small picture with large letters they draw together instead of
## lying over the bars.
func _fit_quick() -> void:
	var s := _quick_s
	if _frame != null and _frame.size.x > 0.0:
		var room := _frame.size.x - _vitals_box.get_combined_minimum_size().x - _Layout.GAP
		s *= clampf((room - 2.0 * _weapon_slots.size()) / (64.0 * _quick_s * _weapon_slots.size()), 0.5, 1.0)
	for ws: _WeaponSlot in _weapon_slots:
		ws.apply(s, _quick_ink)
	_weapon_lbl.custom_minimum_size = Vector2(320.0 * s, 0.0)


## The one place that writes a position: the HUD frame follows the canvas (safe rect, 16:9 on wide screens).
## Everything inside it is anchored and sizes itself.
func _layout() -> void:
	if _frame == null:
		return
	var canvas := _viewport_size()
	var r := _Metrics.hud_frame(canvas, hud_frame_mode == "full")
	_frame.position = r.position
	_frame.size = r.size
	for id: StringName in _holders.keys():
		var h: Control = _holders[id]
		var rr := _Layout.region_local(id, r.size)
		h.position = rr.position
		h.size = rr.size
	_fit_quick()
	_fit_prompt()
	_fit_prompt.call_deferred()                   # the bars and the quick bar have their places a moment later
	_lift_feedback()
	if controls_help != null:
		controls_help.layout_in(canvas)


## The frame-local holder for a HudLayout region (created on first use); clusters pin inside it.
func _holder(id: StringName) -> Control:
	if not _holders.has(id):
		var h := Control.new()
		h.name = "Region_%s" % String(id)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_frame.add_child(h)
		_holders[id] = h
	return _holders[id]


## F1: the controls help on or off (it stands aside while a window, card or modal is up).
func toggle_help() -> bool:
	if controls_help == null:
		return false
	var on: bool = controls_help.toggle()
	_sync_ambient_visibility()
	if controls_help.visible:
		controls_help.layout_in(_viewport_size())
	return on


func is_help_visible() -> bool:
	return controls_help != null and controls_help.visible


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
	var loc_name := (dungeon_name if dungeon_name != "" else String(BarrowEnd.text()["name"])) if in_dungeon else (_last_district_name if _last_district_name != "" else sname)
	var loc_sub := ScreenWords.w("valley.hud.beneath_the_stones") if in_dungeon else _banner_time_of_day(session.chronicle)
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
	if _combat_stamina >= 0.0:
		stam_ratio = _combat_stamina   # the hero's own stamina (what swings, guards and dodges spend)
	var breath_ratio := clampf(float(sst.get("breath", 100.0)) / 100.0, 0.0, 1.0)
	var in_water := bool(sst.get("in_water", false)) or bool(sst.get("swimming", false))
	var cond_parts: PackedStringArray = []
	if bool(sst.get("swimming", false)):
		cond_parts.append(ScreenWords.w("valley.hud.swimming"))
	elif bool(sst.get("in_water", false)):
		cond_parts.append(ScreenWords.w("valley.hud.wading"))
	if float(nst.get("cold", 0.0)) >= 35.0:
		cond_parts.append(ScreenWords.w("valley.hud.chilled"))
	elif float(nst.get("wetness", 0.0)) >= 45.0:
		cond_parts.append(ScreenWords.w("valley.hud.soaked"))
	var heat_word := ValleyOpenSky.hud_word(nst)      # cloud WE
	if heat_word != "":
		cond_parts.append(heat_word)
	cond_parts.append_array(ValleyNeeds.hud_parts(get_parent(), active_slot))  # lane N needs: hungry, thirsty, weary, fever
	var blessing := TownBlessing.line_now(get_parent()) if get_parent() is LivingValley else ""   # cloud CT: what a prayer gave, and until when
	if blessing != "":
		cond_parts.append(blessing)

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



# ------------------------------------------------------------------------- on-demand windows

func _ensure_windows() -> void:
	if _book_modal != null:
		return
	var win_layer := CanvasLayer.new()
	win_layer.name = "HudWindows"
	win_layer.layer = _Metrics.LAYER_WINDOW
	add_child(win_layer)

	# Chronicle book: a leather-bound book, centred
	var book := _UiWindow.new()
	book.name = "ChronicleBookModal"
	book.configure({realm_material = "manuscript", frame_art = "manuscript/cover", max_size = Vector2(1180, 780), scrim_alpha = 0.5})
	book.visible = false
	win_layer.add_child(book)
	book.set_title("")
	book.header_row.visible = false
	book.close_requested.connect(_close_windows_from_ui)
	_book_ctrl = _ChronicleBook.new()
	_book_ctrl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_book_ctrl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	book.content().add_child(_book_ctrl)
	_book_ctrl.shut.connect(_close_windows_from_ui)
	_book_modal = book
	# Lane b-pad: focus on the open chapter, shoulders step chapters, the right stick / Page keys turn folios, back closes.
	_PadNav.attach(book, {
		focus_root = _book_ctrl,
		preferred = _book_ctrl.focus_target,
		on_close = _close_windows_from_ui,
		on_tab = func(d: int) -> void: _book_ctrl.step_chapter(d, active_slot),
		on_scroll = func(d: int) -> void: _book_ctrl.read_on(d, active_slot),
	})

	# The player's Worldline: a parchment page in the book's material, scrolling inside the frame
	var lg := _UiWindow.new()
	lg.name = "WorldlineLedgerModal"
	lg.configure({realm_material = "manuscript", max_size = Vector2(1100, 760), scrim_alpha = 0.5})
	lg.visible = false
	win_layer.add_child(lg)
	lg.set_title(ScreenWords.w("valley.hud.your_worldline"), ScreenWords.w("valley.hud.what_has_followed_from_your"))
	lg.close_requested.connect(_close_windows_from_ui)
	var lg_scroll := ScrollContainer.new()
	lg_scroll.name = "WorldlineLedgerScroll"
	lg_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lg_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lg_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lg.content().add_child(lg_scroll)
	_ledger_ctrl = _WorldlineLedger.new()
	_ledger_ctrl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ledger_ctrl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lg_scroll.add_child(_ledger_ctrl)
	_ledger_modal = lg
	# Lane b-pad: a page of text: focus on the scroll, up / down and the right stick read on, back closes.
	_PadNav.attach(lg, {focus_root = lg_scroll, scroll = lg_scroll, on_close = _close_windows_from_ui})

	# Worldline divergence viewer (developer tool, debug builds with --dev-shortcuts)
	var wl := _UiWindow.new()
	wl.name = "WorldlineModal"
	wl.configure({realm_material = "forge_iron", max_size = Vector2(1180, 760), scrim_alpha = 0.5})
	wl.visible = false
	win_layer.add_child(wl)
	wl.set_title(ScreenWords.w("valley.hud.worldline"), ScreenWords.w("valley.hud.what_follows_from_a_deed"))
	wl.close_requested.connect(_close_windows_from_ui)
	# The report is taller than any window: it scrolls inside the frame instead of running off the screen.
	var wl_scroll := ScrollContainer.new()
	wl_scroll.name = "WorldlineScroll"
	wl_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wl_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	wl_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	wl.content().add_child(wl_scroll)
	_wl_ctrl = _WorldlineView.new()
	_wl_ctrl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wl_ctrl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	wl_scroll.add_child(_wl_ctrl)
	_wl_modal = wl
	_PadNav.attach(wl, {focus_root = wl_scroll, scroll = wl_scroll, on_close = _close_windows_from_ui})

	# Local valley sketch with rumours, prices and journal lines
	var mp := _UiWindow.new()
	mp.name = "ValleyMapModal"
	mp.configure({realm_material = "manuscript", max_size = Vector2(1180, 740), scrim_alpha = 0.5})
	mp.visible = false
	win_layer.add_child(mp)
	mp.set_title(ScreenWords.w("valley.pause_menu.the_living_valley"), ScreenWords.w("valley.hud.roads_rumours_and_prices_as_you"))
	mp.close_requested.connect(_close_windows_from_ui)
	var mh := HBoxContainer.new()
	mh.add_theme_constant_override(&"separation", 18)
	mh.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mp.content().add_child(mh)
	_map_canvas = Control.new()
	_map_canvas.custom_minimum_size = Vector2(500, 520)
	_map_canvas.draw.connect(_draw_valley_map)
	mh.add_child(_map_canvas)
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	mh.add_child(scroll)
	var rv := VBoxContainer.new()
	rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rv.add_theme_constant_override(&"separation", 8)
	scroll.add_child(rv)
	_map_quests_lbl = _map_section(rv, ScreenWords.w("valley.hud.rumours_and_tasks"))
	_map_market_lbl = _map_section(rv, ScreenWords.w("valley.hud.market_prices_here"))
	_map_journal_lbl = _map_section(rv, ScreenWords.w("valley.hud.travellers_journal"))
	_map_modal = mp
	_PadNav.attach(mp, {focus_root = scroll, scroll = scroll, on_close = _close_windows_from_ui})
	_size_windows()


## The HUD's own windows (the Chronicle Book, the Worldline, the valley map) follow the player's text size too.
func _size_windows() -> void:
	if _book_modal == null:
		return
	# The sketch gives way on a small canvas; the words beside it scroll.
	var canvas := _Metrics.canvas_size(get_viewport())
	_map_canvas.custom_minimum_size = Vector2(minf(500.0, canvas.x * 0.42), clampf(canvas.y - 300.0, 160.0, 520.0) if canvas.y < 820.0 else 520.0)
	for w: Control in [_book_modal, _ledger_modal, _wl_modal, _map_modal]:
		w.call(&"configure", {text_scale = text_scale})
	_book_ctrl.set_text_scale(text_scale)
	_ledger_ctrl.set_text_scale(text_scale)


func _map_section(parent: Control, title: String) -> Label:
	var hdr := Label.new()
	hdr.text = title
	hdr.theme_type_variation = &"SectionLabel"
	parent.add_child(hdr)
	var body := Label.new()
	# Bounded: the column gets its width from the window through the scroll container.
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(320, 0)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(body)
	return body


func _close_windows_from_ui() -> void:
	close_all_overlays()
	var p := get_parent()
	if p != null and p.has_method(&"sync_modal_input_state"):
		p.call(&"sync_modal_input_state")


func toggle_chronicle_book(session: ValleySession) -> bool:
	_ensure_windows()
	var next_vis := not _book_modal.visible
	close_all_overlays()
	if next_vis and session != null:
		_book_ctrl.hands_source = ChroniclerShelf.hands_for.bind(session)   # cloud MQ G025: who writes it
		_book_ctrl.open_for_settlement(session.chronicle, session.active_settlement_id, active_slot, session.quest_log, JourneyRules.of_session(session))
		_book_modal.visible = true
		_sync_ambient_visibility()
	return _book_modal.visible


func toggle_worldline(session: ValleySession, deed_name := "burn_granary") -> bool:
	_ensure_windows()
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
		_sync_ambient_visibility()
	return _wl_modal.visible


## The player's Worldline over the live Chronicle (WS4). Opening it scans the newest Chronicle events once.
func toggle_worldline_ledger(session: ValleySession) -> bool:
	_ensure_windows()
	var next_vis := not _ledger_modal.visible
	close_all_overlays()
	if next_vis and session != null:
		_ledger_ctrl.display_report(_WorldlineLedger.build_live_report(session, active_slot))
		_ledger_modal.visible = true
		_sync_ambient_visibility()
	return _ledger_modal.visible


## The Realm Ledger for this HUD's slot over the live session: chapters of pages bound to the panel models, every
## verb over the CommandBus. Built on first open (no cost on the valley's load); closing it hands the cursor back.
func toggle_realm_ledger(session: ValleySession, page_id: StringName = &"") -> bool:
	_ensure_windows()
	var was_open := _realm_host != null and _realm_host.is_open()
	close_all_overlays()
	if was_open or session == null:
		return false
	if _realm_host != null and not is_equal_approx(_realm_host.text_scale, text_scale):
		_realm_host.queue_free()           # its pages are set in one size; a new size is a new book
		_realm_host = null
	if _realm_host == null:
		var layer := get_node_or_null("HudWindows")
		_realm_host = RealmLedgerHost.new()
		_realm_host.text_scale = text_scale
		_realm_host.player_slot = active_slot
		_realm_host.manage_mouse_mode = false
		(layer if layer != null else self).add_child(_realm_host)
		_realm_host.closed.connect(func(_slot: int) -> void: _close_windows_from_ui())
	if _realm_host.player_slot != active_slot or _realm_host.get_meta(&"session_id", 0) != session.get_instance_id():
		_realm_host.player_slot = active_slot
		_realm_host.bind({"session": session})
		_realm_host.set_meta(&"session_id", session.get_instance_id())
	_realm_host.open(page_id)
	_sync_ambient_visibility()
	return _realm_host.is_open()


func realm_ledger() -> RealmLedgerHost:
	return _realm_host


func toggle_local_map(session: ValleySession) -> bool:
	_ensure_windows()
	var next_vis := not _map_modal.visible
	close_all_overlays()
	if next_vis and session != null:
		_cached_session = session
		_refresh_map_modal(session)
		_map_modal.visible = true
		_sync_ambient_visibility()
		_map_canvas.queue_redraw()
	return _map_modal.visible


func _refresh_map_modal(session: ValleySession) -> void:
	var qlines: PackedStringArray = []
	for q: Dictionary in session.quest_director.get_all_quests().slice(0, 6):
		var st := String(q.get("state", "active")).to_upper()
		var clk_d: Dictionary = q.get("clock", {}) if q.get("clock") is Dictionary else {}
		var surfs: Dictionary = q.get("surfaces", {}) if q.get("surfaces") is Dictionary else {}
		var clk := ScreenWords.w("valley.hud.d_left", {"days_remaining": int(clk_d.get("days_remaining", 0))}) if st == "ACTIVE" else st.capitalize()
		qlines.append("• %s (%s) — %s" % [
			String(surfs.get("title", q.get("quest_id", ""))),
			String(q.get("settlement_name", "")),
			clk,
		])
	if qlines.is_empty():
		qlines.append(ScreenWords.w("valley.hud.the_valley_is_quiet_for_now"))
	_map_quests_lbl.text = "\n".join(qlines)

	if _map_market_lbl != null:
		var pb := session.price_board(session.active_settlement_id)
		var mlines: PackedStringArray = []
		for r: Dictionary in pb.get("goods", []).slice(0, 5):
			mlines.append(ScreenWords.w("valley.hud.buy_at_sell_at", {"label": String(r["label"]), "shop_buy_cp": VoiceWords.money(int(r["shop_buy_cp"])), "shop_sell_cp": VoiceWords.money(int(r["shop_sell_cp"])), "band": String(r["band"])}))
		_map_market_lbl.text = "\n".join(mlines) if not mlines.is_empty() else ScreenWords.w("valley.hud.market_prices_unavailable")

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
		jlines.append(ScreenWords.w("valley.hud.no_journal_entries_yet_rest_at"))
	_map_journal_lbl.text = VoiceWords.say("\n".join(jlines))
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
	_map_canvas.draw_string(font, Vector2(14, 24), "", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.96, 0.86, 0.62))

	# Colour is never the only sign (CONTROLS_WORDS.md): a hamlet in trouble carries a cross and says why, a dungeon
	# is a diamond where other places are squares, a caravan a triangle.
	for h: Dictionary in vm.hamlets:
		var pt: Vector2 = to_px.call(h["pos_m"])
		var hm := map_hamlet_mark(h)
		_map_canvas.draw_circle(pt, 11.0, hm["color"])
		_map_canvas.draw_circle(pt, 11.0, Color(0.96, 0.90, 0.74), false, 2.0)
		if String(hm["shape"]) == "cross":
			var ink := Color(0.98, 0.95, 0.86)
			_map_canvas.draw_line(pt + Vector2(-5, -5), pt + Vector2(5, 5), ink, 2.5)
			_map_canvas.draw_line(pt + Vector2(5, -5), pt + Vector2(-5, 5), ink, 2.5)
		var lbl := "%s (%s)" % [String(h["name"]), LandOf.name_of(LandOf.of_settlement(_cached_session, int(h["settlement_id"])) if _cached_session != null else String(h["biome"]))]
		if String(hm["word"]) != "":
			lbl += " · " + String(hm["word"])
		_map_canvas.draw_string(font, pt + Vector2(-58, -16), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.96, 0.94, 0.86))

	for z: Dictionary in vm.zones:
		var pt: Vector2 = to_px.call(z["pos_m"])
		var zm := map_zone_mark(z)
		if String(zm["shape"]) == "diamond":
			_map_canvas.draw_colored_polygon(PackedVector2Array([pt + Vector2(0, -10), pt + Vector2(10, 0), pt + Vector2(0, 10), pt + Vector2(-10, 0)]), zm["color"])
		else:
			_map_canvas.draw_rect(Rect2(pt - Vector2(8, 8), Vector2(16, 16)), zm["color"])
		_map_canvas.draw_string(font, pt + Vector2(-48, 22), String(z["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.84, 0.88, 0.96))

	for c: Dictionary in vm.active_road_caravans(8):
		var pt: Vector2 = to_px.call(c["pos_m"])
		_map_canvas.draw_colored_polygon(PackedVector2Array([pt + Vector2(0, -6.5), pt + Vector2(6, 5), pt + Vector2(-6, 5)]), Color(0.98, 0.82, 0.26))


## A hamlet's mark on the valley map: {color, shape ("ring" | "cross"), word ("" | why it is in trouble)}.
static func map_hamlet_mark(h: Dictionary) -> Dictionary:
	var fam := bool(h.get("famine", false))
	var burn := bool(h.get("burned_granary", false))
	if fam or burn:
		return {"color": Color(0.92, 0.28, 0.22), "shape": "cross", "word": "famine" if fam else ScreenWords.w("valley.hud.granary_burned")}
	return {"color": Color(0.38, 0.78, 0.44), "shape": "ring", "word": ""}


## A zone's mark on the valley map: {color, shape ("diamond" for a dungeon | "square")}.
static func map_zone_mark(z: Dictionary) -> Dictionary:
	if String(z.get("kind", "")) == "dungeon":
		return {"color": Color(0.66, 0.42, 0.88), "shape": "diamond"}
	return {"color": Color(0.28, 0.76, 0.62), "shape": "square"}



# ==============================================================================
# hud_iron widgets. Each is a plain Control that draws checked-in art; none is a box with a border.
# ==============================================================================

## One piece of art at its du size times a scale; optionally mirrored.
class _ArtPiece extends Control:
	var art: String = ""
	var art_scale: float = 1.0
	var flip_h: bool = false

	func _init(p_art: String = "", p_scale: float = 1.0, p_flip: bool = false) -> void:
		art = p_art
		art_scale = p_scale
		flip_h = p_flip
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_resize()

	func set_art_scale(s: float) -> void:
		if not is_equal_approx(s, art_scale):
			art_scale = s
			_resize()

	func _resize() -> void:
		if art == "":
			return
		custom_minimum_size = _Art.size_du(art) * art_scale
		size = custom_minimum_size
		queue_redraw()

	func _draw() -> void:
		if art == "":
			return
		var r := Rect2(Vector2.ZERO, size)
		if flip_h:
			r = Rect2(Vector2.ZERO, Vector2(-size.x, size.y))      # mirrored where it stands: the engine does not move it
		draw_texture_rect(_Art.tex(art), r, false)


## The banner over the goal itself (HudRoot, moved by _update_goal_sign).
class _GoalSign extends Control:
	var gilt := Color("#f0d48c")
	var h := 19.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		_GoalMark.goal(self, Vector2.ZERO, h, gilt)


## The compass: an iron blade with points on a soot wash, cardinal letters above it (north in gilt), a gilt
## notch for the heading. The wash is what lets the letters read on a noon sky: without it the compass was a
## thin grey bar with letters that could not be told from cloud.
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
	var goal: Dictionary = {}              # the tracked quest's goal {bearing, dist_m, level}, {} for none
	var pin: Dictionary = {}               # the player's own mark, the same
	var goal_x := NAN                      # where the last drawing put the goal (tests), and whether it stood at the edge
	var goal_at_edge := false
	var said: Array[String] = []           # what the last drawing wrote under the blade (tests)
	var letters: Dictionary = {}           # and the letters of the sky it drew: {label: from x to x}
	static var planted_blue_task := false  # tests: the task takes a dark place's steel, as before
	var pin_ink := Color.TRANSPARENT       # the colour his pin or the riddle's stone was drawn in last
	const GOAL_H := 25.0
	const PIN_H := 17.0
	const OUT_H := 13.0                    # the way out, when his quest is not down here
	const NEAR_MIDDLE_DEG := 34.0
	const LOOKED_AT_DEG := 9.0             # the way out is named to him who looks towards it
	var _font: Font = null
	var _s: float = 1.0
	var _ink: Color = Color("#f2e8d2")
	var _gilt: Color = Color("#f0d48c")
	var _blade: StyleBox
	var _wash: StyleBox

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_font = _SkinLib.load_font(_Art.FONT_LABEL)
		if _font == null:
			_font = ThemeDB.fallback_font
		apply(1.0, _ink, _gilt)

	func apply(s: float, ink: Color, gilt: Color) -> void:
		_s = s
		_ink = ink
		_gilt = gilt
		_blade = _Art.slice("hud_iron/compass_blade", {scale = s})
		_wash = _Art.slice("hud_iron/wash", {scale = s})
		custom_minimum_size = Vector2(480.0, 42.0) * s
		size = custom_minimum_size
		queue_redraw()

	## Compass degrees (0 north = -z, 90 east = +x) of a camera yaw.
	static func compass_degrees(cam_yaw_rad: float) -> float:
		return fposmod(rad_to_deg(-cam_yaw_rad), 360.0)

	func set_heading(yaw_rad: float, p_landmarks: Array = []) -> void:
		var changed := absf(yaw_rad - heading_rad) > 0.002 or p_landmarks.size() != landmarks.size()
		for i in (0 if changed else landmarks.size()):
			changed = changed or absf(float(p_landmarks[i]["bearing"]) - float(landmarks[i]["bearing"])) > 0.004
		heading_rad = yaw_rad
		landmarks = p_landmarks
		if changed:
			queue_redraw()

	## The paces are not said while the bar of a foe stands where they would.
	var no_distance := false:
		set(on):
			if on != no_distance:
				no_distance = on
				queue_redraw()

	func set_goals(p_goal: Dictionary, p_pin: Dictionary) -> void:
		if _moved(goal, p_goal) or _moved(pin, p_pin):
			queue_redraw()
			goal = p_goal
			pin = p_pin

	static func _moved(a: Dictionary, b: Dictionary) -> bool:
		if a.is_empty() or b.is_empty():
			return a.is_empty() != b.is_empty()
		return absf(angle_difference(float(a["bearing"]), float(b["bearing"]))) > 0.003 or a["level"] != b["level"] or a.get("out", false) != b.get("out", false) \
			or a.get("leads", false) != b.get("leads", false) \
			or distance_words(float(a["dist_m"])) != distance_words(float(b["dist_m"]))

	## A pace is a metre here, as everywhere in the game; rounder the farther it is.
	static func distance_words(m: float) -> String:
		var step := 1 if m < 20.0 else (5 if m < 100.0 else (10 if m < 1000.0 else 100))
		return VoiceWords.count(maxi(1, roundi(m / step) * step), "pace")

	## Where a mark of this bearing stands: {x, edge (-1 left, 0 in view, 1 right), off (degrees from the middle)}.
	func _spot(bearing: float) -> Dictionary:
		var off := wrapf(rad_to_deg(bearing) - compass_degrees(heading_rad), -180.0, 180.0)
		var x := size.x * 0.5 + off * size.x / 170.0
		var lim := 34.0 * _s
		var edge := -1 if x < lim else (1 if x > size.x - lim else 0)
		return {"x": clampf(x, lim, size.x - lim), "edge": edge, "off": off}

	## How tall the goal's mark stands; the way out is no goal, only a small sign.
	func _goal_h() -> float:
		return (OUT_H if bool(goal.get("out", false)) else GOAL_H) * _s

	## How much of a letter or a small sign at `x`, `half` wide to each side, is seen beside the marks: 0 under one of them.
	func _clear_of_marks(x: float, half: float, from: float, to: float) -> float:
		var out := 1.0
		for m: Array in [[goal, _goal_h()], [pin, PIN_H * _s]]:
			if not (m[0] as Dictionary).is_empty():
				out = minf(out, smoothstep(from * _s, to * _s, absf(x - float(_spot(float(m[0]["bearing"]))["x"])) - half - float(m[1]) * 0.55))
		return out

	## One mark leads, and the paces stand under that one: the stone a riddle speaks of, else his quest or his
	## own pin, whichever is nearer to where he looks. The way out has its word only while he looks towards it.
	func _paces_are_the_pins() -> bool:
		if pin.is_empty() or goal.is_empty():
			return goal.is_empty()
		var to_pin := absf(float(_spot(float(pin["bearing"]))["off"]))
		var to_goal := absf(float(_spot(float(goal["bearing"]))["off"]))
		if bool(goal.get("out", false)):
			return to_goal > LOOKED_AT_DEG or to_pin <= to_goal
		return bool(pin.get("leads", false)) or to_pin < to_goal

	func _draw_goal(g: Dictionary, blade_y: float, is_pin: bool) -> void:
		var sp := _spot(float(g["bearing"]))
		var foot := Vector2(float(sp["x"]), blade_y - 1.0 * _s)
		var out := not is_pin and bool(g.get("out", false))
		var h := (PIN_H * _s) if is_pin else _goal_h()
		var col := _ink if out or (is_pin and not bool(g.get("leads", false))) else (_gilt if planted_blue_task else GILT)      # the task has one colour, below ground too
		if is_pin:
			pin_ink = col
			_GoalMark.pin(self, foot, h, col)
		else:
			if out:
				_GoalMark.place(self, "arch", foot, h, _ink, 0.8)
			else:
				_GoalMark.goal(self, foot, h, col)
			goal_x = foot.x
			goal_at_edge = int(sp["edge"]) != 0
		if int(sp["edge"]) != 0:
			_GoalMark.arrow(self, foot + Vector2(19.0 * _s * int(sp["edge"]), -h * 0.5), Vector2(int(sp["edge"]), 0.0), 6.0 * _s, col)
		elif int(g["level"]) != 0:
			_GoalMark.arrow(self, foot + Vector2(17.0 * _s, -h * 0.5), Vector2(0.0, -float(g["level"])), 5.0 * _s, col)
		if absf(float(sp["off"])) <= (LOOKED_AT_DEG if out else NEAR_MIDDLE_DEG) and float(g["dist_m"]) > 3.0 and not no_distance and is_pin == _paces_are_the_pins():
			var words := distance_words(float(g["dist_m"]))
			if out:
				words = UiPanelModel.shared_strings().tr_key("hud.goal.way_out", {"far": words})
			said.append(words)
			var fsz := _Metrics.font(17.0, _s, _Metrics.FLOOR_HUD_NUMBER)
			var tw := _font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
			var at := Vector2(foot.x - tw * 0.5, size.y + 23.0 * _s)      # clear of the heading notch
			draw_string_outline(_font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, maxi(3, roundi(6.0 * _s)), Color(0.03, 0.025, 0.02, 0.92))
			draw_string(_font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, col)

	func _draw() -> void:
		var sz := size
		if sz.x < 40.0 or sz.y < 12.0:
			return
		goal_x = NAN
		goal_at_edge = false
		said.clear()
		letters.clear()
		var mid_x := sz.x * 0.5
		_wash.draw(get_canvas_item(), Rect2(-18.0 * _s, -4.0 * _s, sz.x + 36.0 * _s, sz.y + 2.0 * _s))
		_blade.draw(get_canvas_item(), Rect2(0.0, sz.y - 28.0 * _s, sz.x, 28.0 * _s))
		var blade_y := sz.y - 5.5 * _s
		var heading_deg := compass_degrees(heading_rad)
		var px_per_deg := sz.x / 170.0
		var edge := 26.0 * _s
		var dark := Color(0.03, 0.025, 0.02, 0.9)

		for t_deg in range(0, 360, 15):
			var diff := wrapf(float(t_deg) - heading_deg, -180.0, 180.0)
			var x := mid_x + diff * px_per_deg
			if x < edge or x > sz.x - edge or t_deg % 45 == 0:
				continue
			var fade := clampf(1.0 - absf(x - mid_x) / (sz.x * 0.48), 0.0, 1.0)
			draw_line(Vector2(x, blade_y - 8.0 * _s), Vector2(x, blade_y - 2.0 * _s), Color(_ink.r, _ink.g, _ink.b, 0.85 * fade), maxf(1.5, 1.5 * _s))

		for lm_v: Variant in landmarks:
			if not (lm_v is Dictionary):
				continue
			var lm: Dictionary = lm_v as Dictionary
			var b_deg := fposmod(rad_to_deg(float(lm.get("bearing", 0.0))), 360.0)
			var diff := wrapf(b_deg - heading_deg, -180.0, 180.0)
			var x := mid_x + diff * px_per_deg
			if x < edge or x > sz.x - edge:
				continue
			var fade := clampf(1.0 - absf(x - mid_x) / (sz.x * 0.47), 0.0, 1.0)
			fade *= _clear_of_marks(x, 8.0 * _s, 0.0, 8.0)             # the marks stand before it
			if lm.has("sign"):
				var wh := 17.0 * _s
				_PlaceSign.draw(self, String(lm["sign"]), Vector2(x, blade_y - wh * 0.42), wh, "seen", dark, _ink, fade * (0.6 if String(lm["state"]) == "heard" else 1.0))
				continue
			_GoalMark.place(self, String(lm.get("kind", "")), Vector2(x, blade_y + 2.0 * _s), 11.0 * _s, _ink, 0.85 * fade)

		var f := _font
		for c: Dictionary in CARDINALS:
			var diff := wrapf(float(c["deg"]) - heading_deg, -180.0, 180.0)
			var x := mid_x + diff * px_per_deg
			if x < edge or x > sz.x - edge:
				continue
			var fade := clampf((1.0 - absf(x - mid_x) / (sz.x * 0.47)) * 2.4, 0.0, 1.0)
			var lbl := String(c["label"])
			var is_maj := bool(c["major"])
			var fsz := _Metrics.font(20.0 if is_maj else 15.0, _s, _Metrics.FLOOR_HUD_NUMBER)
			var col := (_ink if is_maj else Color(_ink.r, _ink.g, _ink.b, 0.9))
			if lbl == "N":
				col = _gilt
			col.a *= fade
			var tw := f.get_string_size(lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
			var away := _clear_of_marks(x, tw * 0.5, 2.0, 12.0)        # a letter steps aside for every mark
			fade *= away
			col.a *= away
			if col.a > 0.05:
				letters[lbl] = Vector2(x - tw * 0.5, x + tw * 0.5)
			var pos := Vector2(x - tw * 0.5, blade_y - 10.5 * _s)
			draw_string_outline(f, pos, lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, 4, Color(dark.r, dark.g, dark.b, 0.9 * fade))
			draw_string(f, pos, lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, col)

		var notch := _Art.tex("hud_iron/compass_notch")
		var nsz := _Art.size_du("hud_iron/compass_notch") * _s * 1.35
		draw_texture_rect(notch, Rect2(Vector2(mid_x - nsz.x * 0.5, blade_y - 2.0 * _s), nsz), false)
		if not pin.is_empty():
			_draw_goal(pin, blade_y, true)
		if not goal.is_empty():
			_draw_goal(goal, blade_y, false)


## An enamel bar in an iron groove that ends in a spear point, with an optional glyph stud at the hilt.
## The part just lost shows pale for a moment; a bar that is filling shows a hatched lead.
class _VitalBar extends Control:
	var fill_color: Color
	var stud: String = ""
	var ratio: float = 1.0
	var show_ghost: bool = false
	var show_recover: bool = false
	var _ghost: float = 1.0
	var _ghost_hold: float = 0.0
	var _recover_t: float = 0.0
	var _refuse_t: float = 0.0
	## Below this share the groove breathes (P3: "you are running low"); < 0 never.
	var low_below: float = -1.0
	## Reduced motion: the low warning is a steady outline, no breathing.
	var steady: bool = false
	var _low_t: float = 0.0
	var _base: Vector2
	var _s: float = 1.0
	var _track: StyleBox

	func _init(p_fill: Color = Color("#c23a30"), p_stud: String = "", w: float = 240.0, h: float = 16.0) -> void:
		fill_color = p_fill
		stud = p_stud
		_base = Vector2(w, h)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		set_bar_scale(1.0)

	func set_bar_scale(s: float) -> void:
		_s = s
		_track = _Art.slice("hud_iron/bar_track", {scale = s})
		custom_minimum_size = _base * s
		size = custom_minimum_size
		queue_redraw()

	func set_ratio(r: float) -> void:
		var nr := clampf(r, 0.0, 1.0)
		if absf(nr - ratio) <= 0.002:
			return
		if nr < ratio:
			_ghost = maxf(_ghost, ratio)
			_ghost_hold = 0.55
		else:
			_recover_t = 0.6
		ratio = nr
		queue_redraw()

	## An action was refused for want of this resource: all of the bar lights up, twice, and it shakes once (not under reduced
	## motion). One sees it without looking at it.
	const REFUSE_S := 0.6
	const SHAKES := 5.0                    # px at bar scale 1
	func refuse() -> void:
		_refuse_t = REFUSE_S
		queue_redraw()

	func is_low() -> bool:
		return low_below > 0.0 and ratio < low_below

	func tick(dt: float) -> void:
		var dirty := false
		if is_low():
			_low_t += dt
			dirty = true
		elif _low_t > 0.0:
			_low_t = 0.0
			dirty = true
		if _refuse_t > 0.0:
			_refuse_t = maxf(0.0, _refuse_t - dt)
			dirty = true
		if _ghost > ratio:
			if _ghost_hold > 0.0:
				_ghost_hold -= dt
			else:
				_ghost = maxf(ratio, _ghost - dt * 0.9)
				dirty = true
		if _recover_t > 0.0:
			_recover_t -= dt
			if _recover_t <= 0.0:
				dirty = true
		if dirty:
			queue_redraw()

	func _draw() -> void:
		var sz := size
		if sz.x <= 8.0 or sz.y <= 4.0:
			return
		if _refuse_t > 0.0 and not steady:
			var gone := REFUSE_S - _refuse_t
			draw_set_transform(Vector2(SHAKES * _s * sin(gone * TAU * 11.0) * exp(-gone * 9.0), 0.0))
		var stud_w := 0.0
		if stud != "":
			var ssz := _Art.size_du(stud) * _s
			stud_w = ssz.x - 3.0 * _s
			draw_texture_rect(_Art.tex(stud), Rect2(Vector2(0.0, (sz.y - ssz.y) * 0.5), ssz), false)
		var th := 16.0 * _s
		var tr := Rect2(stud_w, (sz.y - th) * 0.5, sz.x - stud_w, th)
		_track.draw(get_canvas_item(), tr)
		var inset: Array = _Art.meta("hud_iron/bar_track").get("fill_inset", [3.2, 5.0, 17.0, 5.0])
		var fr := Rect2(tr.position.x + float(inset[0]) * _s, tr.position.y + float(inset[1]) * _s,
				tr.size.x - (float(inset[0]) + float(inset[2])) * _s, tr.size.y - (float(inset[1]) + float(inset[3])) * _s)
		if fr.size.x <= 0.0:
			return
		var fill_tex := _Art.tex("hud_iron/bar_fill")
		if show_ghost and _ghost > ratio + 0.003:
			draw_texture_rect(fill_tex, Rect2(fr.position.x + fr.size.x * ratio, fr.position.y, fr.size.x * (_ghost - ratio), fr.size.y),
					false, Color(1.0, 0.92, 0.86, 0.8))
		if ratio > 0.002:
			draw_texture_rect(fill_tex, Rect2(fr.position, Vector2(fr.size.x * ratio, fr.size.y)), false, fill_color)
		if is_low() and _refuse_t <= 0.0:
			# Running low: the groove breathes in its own colour, brightened (0.9 s), so the player eases off
			# before an action is refused. Steady outline under reduced motion.
			var la := 0.55 if steady else 0.25 + 0.45 * (0.5 + 0.5 * sin(_low_t / 0.9 * TAU))
			var lc := fill_color.lightened(0.45)
			draw_rect(fr.grow(1.5 * _s), Color(lc.r, lc.g, lc.b, la), false, 2.0 * _s)
		if _refuse_t > 0.0:
			var a := absf(cos((REFUSE_S - _refuse_t) / REFUSE_S * TAU))      # (full at once, and once more)
			a *= smoothstep(0.0, 0.12, _refuse_t)
			var c := fill_color.lightened(0.55)
			draw_rect(fr.grow(5.0 * _s), Color(c.r, c.g, c.b, a * 0.30))
			draw_rect(fr, Color(c.r, c.g, c.b, a * 0.92))
			draw_rect(fr.grow(1.5 * _s), Color(1.0, 0.98, 0.88, a), false, 2.5 * _s)
		if show_recover and _recover_t > 0.0 and ratio < 0.995:
			var lead := minf(1.0 - ratio, 0.10)
			var hatch := _Art.tex("hud_iron/bar_hatch")
			var hr := Rect2(fr.position.x + fr.size.x * ratio, fr.position.y, fr.size.x * lead, fr.size.y)
			var hsz := Vector2(hatch.get_width(), hatch.get_height())
			draw_texture_rect_region(hatch, hr, Rect2(Vector2.ZERO, Vector2(minf(hsz.x, hr.size.x / _s * 2.0), hsz.y)),
					Color(fill_color.r, fill_color.g, fill_color.b, 0.75))


## Poise under the target's health: a thin pale line that empties from the right. Hidden when ratio < 0.
class _PoiseLine extends Control:
	var ratio: float = -1.0
	var steady: bool = false
	var _w: float
	var _s: float = 1.0
	var _t: float = 0.0

	func _init(w: float = 300.0) -> void:
		_w = w
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_bar_scale(1.0)

	func set_bar_scale(s: float) -> void:
		_s = s
		custom_minimum_size = Vector2(_w, 9.0) * s
		size = custom_minimum_size
		queue_redraw()

	func set_ratio(r: float) -> void:
		ratio = clampf(r, -1.0, 1.0)
		queue_redraw()

	func tick(dt: float) -> void:
		if ratio == 0.0:
			_t += dt
			queue_redraw()

	## P3 poise: a gilt groove under the health that empties as blows land; at empty (the target reels) the
	## groove's frame glows gold, the moment to strike. Ticks mark quarters so the player reads "nearly broken".
	func _draw() -> void:
		if ratio < 0.0:
			return
		var fill := _Art.tex("hud_iron/bar_fill")
		var r := Rect2(Vector2.ZERO, size)
		draw_texture_rect(fill, r, false, Color(0.04, 0.035, 0.03, 0.85))
		draw_rect(r, Color(0.78, 0.66, 0.38, 0.7), false, 1.0 * _s)
		var inner := r.grow(-1.5 * _s)
		if ratio > 0.002:
			draw_texture_rect(fill, Rect2(inner.position, Vector2(inner.size.x * ratio, inner.size.y)), false,
					Color(0.93, 0.79, 0.42, 0.95) if ratio > 0.25 else Color(1.0, 0.62, 0.30, 0.98))
		for q: float in [0.25, 0.5, 0.75]:
			var x := inner.position.x + inner.size.x * q
			draw_line(Vector2(x, inner.position.y), Vector2(x, inner.end.y), Color(0.04, 0.035, 0.03, 0.8), 1.0 * _s)
		if ratio == 0.0:
			var a := 0.9 if steady else 0.45 + 0.45 * (0.5 + 0.5 * sin(_t / 0.5 * TAU))
			draw_rect(r.grow(2.0 * _s), Color(1.0, 0.84, 0.4, a), false, 2.0 * _s)


## A small iron key cap with its key written on it.
class _KeyCap extends Control:
	var key: String = ""
	var _s: float = 1.0
	var _ink: Color = Color("#f2e8d2")
	var _font: Font
	var _cap: StyleBox

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_font = _SkinLib.load_font(_Art.FONT_LABEL)
		if _font == null:
			_font = ThemeDB.fallback_font
		apply(1.0, _ink)

	func apply(s: float, ink: Color) -> void:
		_s = s
		_ink = ink
		_cap = _Art.slice("hud_iron/keycap", {scale = s})
		_resize()

	func set_key(k: String) -> void:
		if k == key:
			return
		key = k
		_resize()

	func _font_px() -> int:
		return _Metrics.font(14.0, _s, _Metrics.FLOOR_HUD_NUMBER)

	func _resize() -> void:
		var tw := _font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, _font_px()).x if key != "" else 0.0
		custom_minimum_size = Vector2(maxf(28.0 * _s, tw + 18.0 * _s), 26.0 * _s)
		size = custom_minimum_size
		queue_redraw()

	func _draw() -> void:
		if key == "":
			return
		_cap.draw(get_canvas_item(), Rect2(Vector2.ZERO, size))
		var fs := _font_px()
		var tsz := _font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		var base := Vector2((size.x - tsz.x) * 0.5, (size.y - 3.0 * _s) * 0.5 + _font.get_ascent(fs) * 0.5 - _font.get_descent(fs) * 0.5)
		draw_string(_font, base, key, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, _ink)


## A diamond socket on the rail with the weapon's picture (upright) and its key cap. The weapon in hand sits
## in a larger socket with an ember rim.
class _WeaponSlot extends Control:
	var label: String = ""
	var key: String = ""
	var active: bool = false
	var _s: float = 1.0
	var _ink: Color = Color("#f2e8d2")
	var _font: Font
	var _cap: StyleBox
	var _rail: StyleBox

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_font = _SkinLib.load_font(_Art.FONT_LABEL)
		if _font == null:
			_font = ThemeDB.fallback_font
		apply(1.0, _ink)

	func apply(s: float, ink: Color) -> void:
		_s = s
		_ink = ink
		_cap = _Art.slice("hud_iron/keycap", {scale = s * 0.82})
		_rail = _Art.slice("hud_iron/rail", {scale = s})
		custom_minimum_size = Vector2(64.0, 74.0) * s
		size = custom_minimum_size
		queue_redraw()

	func configure(p_label: String, p_key: String, p_active: bool) -> void:
		label = p_label
		key = p_key
		active = p_active
		tooltip_text = p_label
		queue_redraw()

	var icon_key: String = ""        # a GearIcon picture; "" falls back to a drawn icon by name
	var count: int = 0
	var worn_out: bool = false

	func show_cell(c: Dictionary, p_key: String) -> void:
		icon_key = String(c.get("icon", ""))
		count = int(c.get("count", 0))
		worn_out = bool(c.get("worn_out", false))
		configure(String(c.get("label", "")), p_key, bool(c.get("lit", false)))

	static func icon_for(name: String) -> String:
		var n := name.to_lower()
		if n == "":
			return ""
		for pair: Array in [["bow", "bow"], ["staff", "staff"], ["wand", "staff"], ["spear", "staff"], ["halberd", "axe"],
				["axe", "axe"], ["hammer", "axe"], ["mace", "axe"], ["shield", "shield"], ["draught", "draught"],
				["potion", "draught"], ["fist", "fist"], ["unarmed", "fist"], ["sword", "sword"], ["dagger", "sword"],
				["falchion", "sword"], ["blade", "sword"]]:
			if n.contains(String(pair[0])):
				return "hud_iron/icon_" + String(pair[1])
		return "hud_iron/icon_sword"

	func _draw() -> void:
		var sz := size
		var c := Vector2(sz.x * 0.5, 30.0 * _s)
		_rail.draw(get_canvas_item(), Rect2(0.0, 54.0 * _s, sz.x, 8.0 * _s))
		var sock := "hud_iron/socket_active" if active else "hud_iron/socket"
		var ssz := _Art.size_du(sock) * _s * (0.92 if active else 0.9)
		draw_texture_rect(_Art.tex(sock), Rect2(c - ssz * 0.5, ssz), false)
		var own := GearIcon.tex(icon_key)
		var icon := icon_for(label) if own == null else ""
		if own != null or icon != "":
			var isz := Vector2(48.0, 48.0) * _s * (0.80 if active else 0.66)
			var tint := Color.WHITE if active else Color(0.82, 0.82, 0.82, 0.92)
			if worn_out:
				tint = tint * Color(1.0, 0.72, 0.62)      # and the page and the name say so in words
			draw_texture_rect(own if own != null else _Art.tex(icon), Rect2(c - isz * 0.5, isz), false, tint)
		if count > 1:
			var cfs := _Metrics.font(13.0, _s, _Metrics.FLOOR_HUD_NUMBER)
			draw_string_outline(_font, c + Vector2(9.0, 18.0) * _s, str(count), HORIZONTAL_ALIGNMENT_LEFT, -1, cfs, 4, Color(0.05, 0.04, 0.04, 0.9))
			draw_string(_font, c + Vector2(9.0, 18.0) * _s, str(count), HORIZONTAL_ALIGNMENT_LEFT, -1, cfs, _ink)
		if key != "":
			var fs := _Metrics.font(13.0, _s, _Metrics.FLOOR_HUD_NUMBER)
			var tsz := _font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
			var cw := maxf(22.0 * _s, tsz.x + 12.0 * _s)
			var cr := Rect2(c.x - cw * 0.5, 52.0 * _s, cw, 21.0 * _s)
			_cap.draw(get_canvas_item(), cr)
			var base := Vector2(cr.position.x + (cr.size.x - tsz.x) * 0.5,
					cr.position.y + (cr.size.y - 2.0 * _s) * 0.5 + (_font.get_ascent(fs) - _font.get_descent(fs)) * 0.5)
			draw_string(_font, base, key, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, _ink if active else Color(_ink.r, _ink.g, _ink.b, 0.85))


## Crosshair: a dot (first person) or four ticks and a dot that open with spread (aiming).
## The four sides of directional combat: iron barbs pointing out from the centre. The hero's side is gilt (his guard's a bar
## across it), the side a blow comes from is enamel red and stands further out, so shape tells them apart as well as colour.
class _SideMark extends Control:
	const DIRS := {&"left": Vector2.LEFT, &"right": Vector2.RIGHT, &"overhead": Vector2.UP, &"thrust": Vector2.DOWN}
	const R_IN := 34.0
	const IRON := Color(0.10, 0.10, 0.12, 0.45)
	var on := false
	var mine: StringName = &""
	var theirs: StringName = &""
	var guarding := false
	var _s := 1.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		apply(1.0)

	func apply(s: float) -> void:
		_s = s
		custom_minimum_size = Vector2(176.0, 176.0) * s
		size = custom_minimum_size
		pivot_offset = size * 0.5
		queue_redraw()

	func _barb(d: Vector2, r: float, w: float, h: float, col: Color) -> void:
		var c := size * 0.5
		var n := Vector2(-d.y, d.x)
		var pts := PackedVector2Array([c + (d * (r + h)) * _s, c + (d * r + n * w) * _s, c + (d * (r + h * 0.35)) * _s, c + (d * r - n * w) * _s])
		var back := PackedVector2Array()
		for p: Vector2 in pts:
			back.append(p + (p - (c + d * (r + h * 0.4) * _s)).normalized() * 1.6 * _s)
		draw_colored_polygon(back, Color(0.04, 0.04, 0.05, col.a * 0.75))
		draw_colored_polygon(pts, col)

	func _draw() -> void:
		for k: StringName in DIRS:
			var d: Vector2 = DIRS[k]
			if k == mine and guarding:
				var c := size * 0.5
				var n := Vector2(-d.y, d.x)
				draw_line(c + (d * (R_IN + 3.0) - n * 17.0) * _s, c + (d * (R_IN + 3.0) + n * 17.0) * _s, Color(0.04, 0.04, 0.05, 0.8), 9.0 * _s)
				draw_line(c + (d * (R_IN + 3.0) - n * 15.5) * _s, c + (d * (R_IN + 3.0) + n * 15.5) * _s, GILT, 5.5 * _s)
			else:
				_barb(d, R_IN, 8.0, 14.0, GILT if k == mine else IRON)
			if k == theirs:
				_barb(-d, -(R_IN + 40.0), 12.0, 20.0, Color("#d0483a"))


## A feather's vane, ivory on a dark edge, its quill toward the crosshair and a thin thread between: the shot in hand
## comes down at the vane's root.
class _WindMark extends Control:
	const IVORY := Color(0.93, 0.89, 0.78, 0.95)
	const DARK := Color(0.04, 0.04, 0.05, 0.75)
	const FEATHER := 1.7              # (at its first size it was lost among the flowers of a meadow)
	var off := Vector2.ZERO
	var _s := 1.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		apply(1.0)

	func apply(s: float) -> void:
		_s = s
		custom_minimum_size = Vector2(40.0, 40.0) * s
		size = custom_minimum_size
		pivot_offset = size * 0.5
		queue_redraw()

	func set_off(o: Vector2) -> void:
		if o.distance_squared_to(off) > 0.25:
			off = o
			queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var at := c + off
		var d := off.normalized() if off.length() > 1.0 else Vector2.RIGHT
		var n := Vector2(-d.y, d.x)
		if off.length() > 16.0 * _s:
			draw_line(c + d * 9.0 * _s, at, Color(DARK, 0.4), 3.0 * _s, true)
			draw_line(c + d * 9.0 * _s, at, Color(IVORY, 0.55), 1.4 * _s, true)
		var f := FEATHER * _s
		var pts := PackedVector2Array([at, at + (d * 5.0 + n * 4.0) * f, at + (d * 14.0 + n * 3.2) * f, at + d * 19.0 * f,
			at + (d * 12.0 - n * 2.6) * f, at + (d * 5.0 - n * 3.0) * f])
		var back := PackedVector2Array()
		var mid := at + d * 9.0 * f
		for p: Vector2 in pts:
			back.append(p + (p - mid).normalized() * 2.0 * _s)
		draw_colored_polygon(back, DARK)
		draw_colored_polygon(pts, IVORY)
		draw_line(at, at + d * 17.0 * f, DARK, 1.3 * _s, true)


class _Crosshair extends Control:
	var style: StringName = &"none"
	var full := false
	var _spread: float = 0.0
	var _s: float = 1.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		apply(1.0)

	func apply(s: float) -> void:
		_s = s
		custom_minimum_size = Vector2(28.0, 28.0) * s
		size = custom_minimum_size
		pivot_offset = size * 0.5
		queue_redraw()

	func set_spread(v: float) -> void:
		if absf(v - _spread) > 0.004:
			_spread = v
			queue_redraw()

	func _draw() -> void:
		if style == &"none":
			return
		var tex := _Art.tex("hud_iron/crosshair")
		var tsz := Vector2(tex.get_width(), tex.get_height())
		var k := tsz.x / 28.0     # texture px per du
		var c := size * 0.5
		# centre dot: the middle 8 du of the art
		draw_texture_rect_region(tex, Rect2(c - Vector2(4, 4) * _s, Vector2(8, 8) * _s), Rect2(Vector2(10, 10) * k, Vector2(8, 8) * k))
		if style != &"aim":
			return
		var out := _spread * 9.0 * _s
		if full:
			draw_arc(c, 8.0 * _s, 0.0, TAU, 40, Color(0.05, 0.04, 0.03, 0.6), 3.2 * _s, true)
			draw_arc(c, 8.0 * _s, 0.0, TAU, 40, Color(0.93, 0.78, 0.42, 0.95), 1.6 * _s, true)
		# four ticks, each a 10 x 8 du strip of the art, pushed out by the spread
		draw_texture_rect_region(tex, Rect2(c + Vector2(-4, -14) * _s + Vector2(0, -out), Vector2(8, 10) * _s), Rect2(Vector2(10, 0) * k, Vector2(8, 10) * k))
		draw_texture_rect_region(tex, Rect2(c + Vector2(-4, 4) * _s + Vector2(0, out), Vector2(8, 10) * _s), Rect2(Vector2(10, 18) * k, Vector2(8, 10) * k))
		draw_texture_rect_region(tex, Rect2(c + Vector2(-14, -4) * _s + Vector2(-out, 0), Vector2(10, 8) * _s), Rect2(Vector2(0, 10) * k, Vector2(10, 8) * k))
		draw_texture_rect_region(tex, Rect2(c + Vector2(4, -4) * _s + Vector2(out, 0), Vector2(10, 8) * _s), Rect2(Vector2(18, 10) * k, Vector2(10, 8) * k))
