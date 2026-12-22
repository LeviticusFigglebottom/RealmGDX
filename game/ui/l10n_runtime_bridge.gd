class_name L10nRuntimeBridge
extends RefCounted
## Live `L10nStringTable` (`G-35`) Runtime Locale Bridge, Per-Slot Hot-Swapper & Layout Auditor.
##
## Connects live Godot `Control` trees (`Label`, `Button`, `RichTextLabel`, `TabBar`, `LineEdit`,
## and tooltip targets) to canonical `L10nStringTable` keys (`375` keys across `menu.*`, `pause.*`,
## `hud.*`, `screen.*`, `prefs.*`, `opening.*`) with named `{placeholder}` params and ICU-style
## plural rules (`zero` / `one` / `other`).
##
## Architecture & Guarantees:
##   - Strictly MULTIPLAYER_READY (`PlayerSlots` per-slot isolation): calling
##     `set_slot_locale(slot_id, "pseudo")` instantaneously re-translates EVERY bound control
##     owned by `slot_id` without mutating any other co-op slot's bound UI, emitting
##     `locale_changed(slot_id, locale, rebound_count)`.
##   - Live Layout Clipping, Uprightness, Placeholder & Contrast Guard (`audit_bound_controls`)
##     verifying 0 horizontal/vertical overflow, 0 parent/viewport clipping, `rotation == 0.0`
##     (docs/UI_STYLE.md §3), 0 missing keys or unsubstituted `{placeholders}`, and WCAG >= 4.5:1
##     contrast across `en` and `+35%` `pseudo` locales at `1.0x` and `1.50x` text scale across
##     all 13 `UiSkin` themes.
##   - Clean `UiSkin`-styled live locale switcher & preview card factory
##     (`build_locale_switcher_panel`) with WeakRef tracking and 0 leaked orphan nodes on teardown.
##   - Lossless deterministic state persistence (`export_state_dict` / `import_state_dict` /
##     `state_digest`) via plain dicts & `RealmRng` `$i64` codec (ZERO `var_to_bytes`/`store_var`,
##     ZERO `FileAccess` writes, ZERO raw keys, ZERO raw RNG, ZERO player singletons, ZERO static
##     mutable state).

signal locale_changed(slot_id: int, locale: String, rebound_count: int)
signal binding_changed(slot_id: int, binding_count: int)

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const L10nT := preload("res://core/l10n_string_table.gd")
const RngLib := preload("res://core/rng.gd")
const SkinLib := preload("res://ui/ui_skin.gd")
const PlayerSlotsT := preload("res://core/commands/player_slots.gd")

const BRIDGE_FORMAT := "realm-l10n-runtime-bridge/1"
const SCHEMA_VERSION := 1
const DEFAULT_LOCALE := "en"
const PSEUDO_LOCALE := "pseudo"
const MAX_SLOT := 254

const TARGET_TEXT := "text"
const TARGET_TOOLTIP := "tooltip"
const TARGET_TAB_TITLE := "tab_title"
const TARGET_TAB_TOOLTIP := "tab_tooltip"
const TARGET_PLACEHOLDER := "placeholder"

const VALID_TARGETS: PackedStringArray = [
	TARGET_TEXT,
	TARGET_TOOLTIP,
	TARGET_TAB_TITLE,
	TARGET_TAB_TOOLTIP,
	TARGET_PLACEHOLDER,
]

const MIN_WCAG_CONTRAST := 4.5
const ROTATION_EPSILON := 0.0001
const CLIP_EPSILON := 0.75

# Strictly instance-scoped state (ZERO static mutable vars)
var table: L10nT = null

var _next_binding_id: int = 0
var _bindings: Dictionary = {}             # binding_id: int -> Dictionary record
var _control_index: Dictionary = {}        # instance_id: int -> Dictionary(spec_key -> binding_id)
var _slot_switch_counts: Dictionary = {}   # slot_id: int -> int
var _total_switches: int = 0
var _preview_panels: Array[Dictionary] = [] # [{panel_ref: WeakRef, slot_id: int, skin_id: String, ...}]
var _imported_binding_specs: Array[Dictionary] = []


func _init(p_table: L10nT = null, auto_load_pseudo: bool = true) -> void:
	if p_table != null:
		table = p_table
	else:
		table = L10nT.new(true)
	if not table.has_locale(DEFAULT_LOCALE):
		table.load_locale(DEFAULT_LOCALE)
	if auto_load_pseudo and not table.has_locale(PSEUDO_LOCALE):
		table.load_locale(PSEUDO_LOCALE)


# ==============================================================================
# Per-Slot Locale Switching & PlayerSlots Isolation
# ==============================================================================

static func is_valid_slot(slot_id: int) -> bool:
	return slot_id >= 0 and slot_id <= MAX_SLOT


func sync_with_player_slots(player_slots: PlayerSlotsT) -> PackedInt32Array:
	if player_slots == null:
		return PackedInt32Array()
	var active := table.sync_with_player_slots(player_slots)
	for sid: int in active:
		if not _slot_switch_counts.has(sid):
			_slot_switch_counts[sid] = 0
	return active


func get_slot_locale(slot_id: int) -> String:
	return table.get_slot_locale(slot_id)


func get_slot_switch_count(slot_id: int) -> int:
	return int(_slot_switch_counts.get(slot_id, 0))


## Instantaneously switches `slot_id`'s UI locale and re-translates EVERY bound control belonging
## to `slot_id` without touching any other co-op slot's bound UI.
func set_slot_locale(slot_id: int, locale: String) -> Dictionary:
	if not is_valid_slot(slot_id):
		return {
			"ok": false,
			"slot_id": slot_id,
			"locale": "",
			"previous_locale": "",
			"rebound_count": 0,
			"error": "invalid slot_id %d" % slot_id,
		}
	var prev_locale := table.get_slot_locale(slot_id)
	var set_res := table.set_slot_locale(slot_id, locale)
	if not bool(set_res.get("ok", false)):
		return {
			"ok": false,
			"slot_id": slot_id,
			"locale": prev_locale,
			"previous_locale": prev_locale,
			"rebound_count": 0,
			"error": String(set_res.get("error", "failed to set slot locale")),
		}

	var resolved_locale := String(set_res.get("locale", prev_locale))
	prune_dead_bindings()
	var rebound := rebind_slot(slot_id)
	_slot_switch_counts[slot_id] = int(_slot_switch_counts.get(slot_id, 0)) + 1
	_total_switches += 1
	_refresh_preview_panels_for_slot(slot_id)
	locale_changed.emit(slot_id, resolved_locale, rebound)

	return {
		"ok": true,
		"slot_id": slot_id,
		"locale": resolved_locale,
		"previous_locale": prev_locale,
		"rebound_count": rebound,
		"loaded": bool(set_res.get("loaded", false)),
		"fallback_to_en": bool(set_res.get("fallback_to_en", false)),
		"error": "",
	}


## Toggles `slot_id` between `primary_locale` ("en") and `stress_locale` ("pseudo").
func toggle_slot_locale(
	slot_id: int,
	primary_locale: String = DEFAULT_LOCALE,
	stress_locale: String = PSEUDO_LOCALE
) -> Dictionary:
	var cur := get_slot_locale(slot_id)
	var next_loc := primary_locale if cur == L10nT.normalize_locale(stress_locale) else stress_locale
	return set_slot_locale(slot_id, next_loc)


# ==============================================================================
# Live Control Binding API
# ==============================================================================

## Binds a live Godot `Control` (`Label`, `Button`, `RichTextLabel`, `TabBar`, `LineEdit`, or
## tooltip target) to a canonical `L10nStringTable` key for `slot_id`, immediately rendering it.
func bind_control(
	slot_id: int,
	control: Control,
	key: String,
	params: Dictionary = {},
	options: Dictionary = {}
) -> Dictionary:
	if not is_valid_slot(slot_id):
		return {"ok": false, "binding_id": -1, "slot_id": slot_id, "locale": "", "text": "", "error": "invalid slot_id %d" % slot_id}
	if control == null or not is_instance_valid(control):
		return {"ok": false, "binding_id": -1, "slot_id": slot_id, "locale": "", "text": "", "error": "control is null or invalid"}
	var clean_key := key.strip_edges()
	if clean_key == "":
		return {"ok": false, "binding_id": -1, "slot_id": slot_id, "locale": "", "text": "", "error": "key must be non-empty"}

	var default_target := TARGET_TAB_TITLE if (control is TabBar and options.has("tab_index")) else TARGET_TEXT
	var target := String(options.get("target", default_target)).strip_edges().to_lower()
	if not VALID_TARGETS.has(target):
		return {"ok": false, "binding_id": -1, "slot_id": slot_id, "locale": "", "text": "", "error": "unsupported target '%s'" % target}

	var tab_index := int(options.get("tab_index", -1))
	if target == TARGET_TAB_TITLE or target == TARGET_TAB_TOOLTIP:
		if not (control is TabBar):
			return {"ok": false, "binding_id": -1, "slot_id": slot_id, "locale": "", "text": "", "error": "target '%s' requires a TabBar" % target}
		var tb := control as TabBar
		if tab_index < 0 or tab_index >= tb.tab_count:
			return {"ok": false, "binding_id": -1, "slot_id": slot_id, "locale": "", "text": "", "error": "tab_index %d out of range [0, %d)" % [tab_index, tb.tab_count]}

	var inst_id := control.get_instance_id()
	var spec_key := "%s:%d" % [target, tab_index]
	var bid := -1
	if _control_index.has(inst_id):
		var per_ctrl: Dictionary = _control_index[inst_id]
		if per_ctrl.has(spec_key):
			bid = int(per_ctrl[spec_key])
	if bid < 0:
		_next_binding_id += 1
		bid = _next_binding_id
		if not _control_index.has(inst_id):
			_control_index[inst_id] = {}
		(_control_index[inst_id] as Dictionary)[spec_key] = bid

	_imported_binding_specs.clear()
	var rec := {
		"id": bid,
		"slot_id": slot_id,
		"control_ref": weakref(control),
		"control_id": inst_id,
		"control_name": String(control.name),
		"control_class": control.get_class(),
		"target": target,
		"tab_index": tab_index,
		"spec_key": spec_key,
		"key": clean_key,
		"params": params.duplicate(true),
		"is_plural": bool(options.get("is_plural", false)),
		"count": int(options.get("count", 0)),
		"prefix": String(options.get("prefix", "")),
		"suffix": String(options.get("suffix", "")),
		"uppercase": bool(options.get("uppercase", false)),
		"bbcode": bool(options.get("bbcode", false)),
		"last_locale": "",
		"last_text": "",
		"missing_key": false,
		"unsubstituted_placeholders": PackedStringArray(),
	}
	_bindings[bid] = rec

	var applied := _apply_binding(rec)
	binding_changed.emit(slot_id, get_slot_binding_count(slot_id))
	return {
		"ok": bool(applied["ok"]),
		"binding_id": bid,
		"slot_id": slot_id,
		"locale": String(rec["last_locale"]),
		"text": String(rec["last_text"]),
		"error": String(applied["error"]),
	}


## Convenience helper binding an ICU plural key (`zero` / `one` / `other`) to a `Control`.
func bind_plural(
	slot_id: int,
	control: Control,
	key_base: String,
	count: int,
	params: Dictionary = {},
	options: Dictionary = {}
) -> Dictionary:
	var merged_opts := options.duplicate(true)
	merged_opts["is_plural"] = true
	merged_opts["count"] = count
	return bind_control(slot_id, control, key_base, params, merged_opts)


## Convenience helper binding `control.tooltip_text` (coexists cleanly with a `text` binding).
func bind_tooltip(
	slot_id: int,
	control: Control,
	key: String,
	params: Dictionary = {},
	is_plural: bool = false,
	count: int = 0
) -> Dictionary:
	return bind_control(slot_id, control, key, params, {
		"target": TARGET_TOOLTIP,
		"is_plural": is_plural,
		"count": count,
	})


## Convenience helper binding a `TabBar` tab's title (and optional tab tooltip) at `tab_index`.
func bind_tab(
	slot_id: int,
	tab_bar: TabBar,
	tab_index: int,
	key: String,
	params: Dictionary = {},
	tooltip_key: String = ""
) -> Dictionary:
	var title_res := bind_control(slot_id, tab_bar, key, params, {
		"target": TARGET_TAB_TITLE,
		"tab_index": tab_index,
	})
	if not bool(title_res["ok"]):
		return title_res
	if tooltip_key.strip_edges() != "":
		var tip_res := bind_control(slot_id, tab_bar, tooltip_key, params, {
			"target": TARGET_TAB_TOOLTIP,
			"tab_index": tab_index,
		})
		title_res["tooltip_binding_id"] = int(tip_res.get("binding_id", -1))
		title_res["tooltip_text"] = String(tip_res.get("text", ""))
	return title_res


## Live-updates `{placeholder}` params and/or plural count on an existing binding and re-renders it.
func update_binding_params(binding_id: int, params: Dictionary, count_override: Variant = null) -> Dictionary:
	if not _bindings.has(binding_id):
		return {"ok": false, "binding_id": binding_id, "text": "", "error": "unknown binding_id %d" % binding_id}
	var rec: Dictionary = _bindings[binding_id]
	rec["params"] = params.duplicate(true)
	if count_override != null:
		rec["count"] = int(count_override)
		rec["is_plural"] = true
	var applied := _apply_binding(rec)
	return {
		"ok": bool(applied["ok"]),
		"binding_id": binding_id,
		"slot_id": int(rec["slot_id"]),
		"locale": String(rec["last_locale"]),
		"text": String(rec["last_text"]),
		"error": String(applied["error"]),
	}


func update_binding_count(binding_id: int, count: int) -> Dictionary:
	if not _bindings.has(binding_id):
		return {"ok": false, "binding_id": binding_id, "text": "", "error": "unknown binding_id %d" % binding_id}
	var rec: Dictionary = _bindings[binding_id]
	return update_binding_params(binding_id, rec["params"] as Dictionary, count)


func unbind_control(control: Control, target: String = "") -> int:
	if control == null or not is_instance_valid(control):
		return prune_dead_bindings()
	var inst_id := control.get_instance_id()
	if not _control_index.has(inst_id):
		return 0
	var per_ctrl: Dictionary = _control_index[inst_id]
	var to_remove: Array[String] = []
	var norm_target := target.strip_edges().to_lower()
	for sk: Variant in per_ctrl.keys():
		var sks := String(sk)
		if norm_target == "" or sks.begins_with(norm_target + ":"):
			to_remove.append(sks)
	var touched_slots: Dictionary = {}
	var removed := 0
	for sks: String in to_remove:
		var bid := int(per_ctrl[sks])
		per_ctrl.erase(sks)
		if _bindings.has(bid):
			touched_slots[int((_bindings[bid] as Dictionary)["slot_id"])] = true
			_bindings.erase(bid)
			removed += 1
	if per_ctrl.is_empty():
		_control_index.erase(inst_id)
	for sid_v: Variant in touched_slots.keys():
		binding_changed.emit(int(sid_v), get_slot_binding_count(int(sid_v)))
	return removed


func unbind_subtree(root_node: Node) -> int:
	if root_node == null or not is_instance_valid(root_node):
		return prune_dead_bindings()
	var removed := 0
	if root_node is Control:
		removed += unbind_control(root_node as Control)
	for child: Node in root_node.get_children():
		removed += unbind_subtree(child)
	return removed


func unbind_slot(slot_id: int) -> int:
	var to_drop: Array[int] = []
	for bid_v: Variant in _bindings.keys():
		var bid := int(bid_v)
		if int((_bindings[bid] as Dictionary)["slot_id"]) == slot_id:
			to_drop.append(bid)
	for bid: int in to_drop:
		_remove_binding_by_id(bid)
	if not to_drop.is_empty():
		binding_changed.emit(slot_id, 0)
	return to_drop.size()


func prune_dead_bindings() -> int:
	var dead_ids: Array[int] = []
	for bid_v: Variant in _bindings.keys():
		var bid := int(bid_v)
		var rec: Dictionary = _bindings[bid]
		var ctrl := _resolve_control(rec)
		if ctrl == null:
			dead_ids.append(bid)
	for bid: int in dead_ids:
		_remove_binding_by_id(bid)

	# Prune dead preview panel refs as well
	var kept_panels: Array[Dictionary] = []
	for entry: Dictionary in _preview_panels:
		var wr: WeakRef = entry.get("panel_ref", null)
		if wr != null:
			var obj: Variant = wr.get_ref()
			if obj != null and is_instance_valid(obj) and not (obj as Node).is_queued_for_deletion():
				kept_panels.append(entry)
	_preview_panels = kept_panels
	return dead_ids.size()


func rebind_slot(slot_id: int) -> int:
	prune_dead_bindings()
	var count := 0
	for bid: int in _sorted_binding_ids():
		var rec: Dictionary = _bindings[bid]
		if int(rec["slot_id"]) != slot_id:
			continue
		var res := _apply_binding(rec)
		if bool(res["ok"]):
			count += 1
	return count


func rebind_all() -> int:
	prune_dead_bindings()
	var count := 0
	for bid: int in _sorted_binding_ids():
		var rec: Dictionary = _bindings[bid]
		var res := _apply_binding(rec)
		if bool(res["ok"]):
			count += 1
	return count


func get_slot_binding_count(slot_id: int) -> int:
	prune_dead_bindings()
	var n := 0
	for bid_v: Variant in _bindings.keys():
		if int((_bindings[int(bid_v)] as Dictionary)["slot_id"]) == slot_id:
			n += 1
	return n


func get_total_binding_count() -> int:
	prune_dead_bindings()
	return _bindings.size()


func get_bound_controls(slot_id: int) -> Array[Control]:
	prune_dead_bindings()
	var out: Array[Control] = []
	var seen: Dictionary = {}
	for bid: int in _sorted_binding_ids():
		var rec: Dictionary = _bindings[bid]
		if int(rec["slot_id"]) != slot_id:
			continue
		var ctrl := _resolve_control(rec)
		if ctrl == null:
			continue
		var iid := ctrl.get_instance_id()
		if not seen.has(iid):
			seen[iid] = true
			out.append(ctrl)
	return out


func get_bound_groups(slot_id: int) -> PackedStringArray:
	prune_dead_bindings()
	var groups: Array[String] = []
	for bid: int in _sorted_binding_ids():
		var rec: Dictionary = _bindings[bid]
		if int(rec["slot_id"]) != slot_id:
			continue
		var k := String(rec["key"])
		var dot := k.find(".")
		var grp := k.substr(0, dot) if dot > 0 else k
		if grp != "" and not groups.has(grp):
			groups.append(grp)
	groups.sort()
	return PackedStringArray(groups)


func get_binding_record(binding_id: int) -> Dictionary:
	if not _bindings.has(binding_id):
		return {}
	return _public_binding_spec(_bindings[binding_id] as Dictionary)


# ==============================================================================
# Live Layout Clipping, Uprightness, Placeholder & WCAG Contrast Guard
# ==============================================================================

## Audits EVERY live bound Control belonging to `slot_id` against:
##   1. Rendered text integrity (zero missing keys, zero unsubstituted `{placeholders}`,
##      and >= +35% expansion when locale == "pseudo")
##   2. Upright text & ancestor rule (`absf(rotation) <= ROTATION_EPSILON`, docs/UI_STYLE.md §3.1)
##   3. Zero horizontal / vertical minimum-size overflow (docs/UI_STYLE.md §3.4)
##   4. Zero parent clip-bounds overflow (respecting ScrollContainer scrollable axes) & viewport bounds
##   5. WCAG 2.1 contrast >= 4.5:1 on resolved `UiSkin` Theme metadata (docs/UI_STYLE.md §3.5)
func audit_bound_controls(
	slot_id: int,
	viewport_size: Vector2 = Vector2(1920.0, 1080.0)
) -> Dictionary:
	prune_dead_bindings()
	var locale := get_slot_locale(slot_id)
	var issues: Array[Dictionary] = []
	var bindings_checked := 0
	var controls_checked := 0
	var h_overflow_count := 0
	var v_overflow_count := 0
	var parent_clip_count := 0
	var viewport_clip_count := 0
	var rotation_violations := 0
	var missing_key_count := 0
	var unsubstituted_placeholder_count := 0
	var contrast_violations := 0
	var min_contrast := -1.0
	var pseudo_min_ratio := -1.0
	var checked_control_ids: Dictionary = {}
	var groups_arr: Array[String] = []

	for bid: int in _sorted_binding_ids():
		var rec: Dictionary = _bindings[bid]
		if int(rec["slot_id"]) != slot_id:
			continue
		var ctrl := _resolve_control(rec)
		if ctrl == null:
			continue

		bindings_checked += 1
		var key := String(rec["key"])
		var dot := key.find(".")
		var grp := key.substr(0, dot) if dot > 0 else key
		if grp != "" and not groups_arr.has(grp):
			groups_arr.append(grp)

		var rendered := String(rec["last_text"])
		var ctrl_name := String(ctrl.name)

		# 1. Text integrity: missing keys & unsubstituted {placeholders}
		if bool(rec.get("missing_key", false)) or rendered.contains("[MISSING:") or rendered.strip_edges() == "":
			missing_key_count += 1
			issues.append({
				"kind": "missing_key",
				"binding_id": bid,
				"control_name": ctrl_name,
				"key": key,
				"detail": "rendered='%s'" % rendered,
			})

		var unsub: PackedStringArray = rec.get("unsubstituted_placeholders", PackedStringArray())
		if not unsub.is_empty():
			unsubstituted_placeholder_count += unsub.size()
			issues.append({
				"kind": "unsubstituted_placeholder",
				"binding_id": bid,
				"control_name": ctrl_name,
				"key": key,
				"detail": "missing_params=%s rendered='%s'" % [str(Array(unsub)), rendered],
			})

		if locale == PSEUDO_LOCALE:
			var en_ref := _resolve_text_only(rec, DEFAULT_LOCALE)
			var ps_core := _resolve_text_only(rec, PSEUDO_LOCALE)
			var ratio := float(ps_core.length()) / float(maxi(1, en_ref.length()))
			pseudo_min_ratio = ratio if pseudo_min_ratio < 0.0 else minf(pseudo_min_ratio, ratio)
			if not (ps_core.begins_with("[!!") and ps_core.ends_with("!!]")) or ratio < 1.35:
				issues.append({
					"kind": "pseudo_expansion_fail",
					"binding_id": bid,
					"control_name": ctrl_name,
					"key": key,
					"detail": "ratio=%.2f en_len=%d ps_len=%d" % [ratio, en_ref.length(), ps_core.length()],
				})

		# 2. Geometry, Rotation, Parent/Viewport Clip & WCAG Contrast (once per unique Control)
		var iid := ctrl.get_instance_id()
		if checked_control_ids.has(iid):
			continue
		checked_control_ids[iid] = true
		controls_checked += 1

		if not ctrl.is_inside_tree():
			issues.append({
				"kind": "not_in_tree",
				"binding_id": bid,
				"control_name": ctrl_name,
				"key": key,
				"detail": "bound Control is not mounted in SceneTree",
			})
			continue

		# 2a. Uprightness check on control and all Control ancestors (UI_STYLE.md §3.1)
		var rot_bad := false
		var walk: Node = ctrl
		while walk is Control:
			var wc := walk as Control
			if absf(wc.rotation) > ROTATION_EPSILON:
				rot_bad = true
				issues.append({
					"kind": "rotation_violation",
					"binding_id": bid,
					"control_name": ctrl_name,
					"key": key,
					"detail": "node '%s' rotation=%.4f rad (must be 0.0)" % [wc.name, wc.rotation],
				})
				break
			walk = wc.get_parent()
		if rot_bad:
			rotation_violations += 1

		# 2b. Minimum-size vs rendered size check (horizontal & vertical overflow)
		var min_sz := ctrl.get_combined_minimum_size()
		var cur_sz := ctrl.size
		if cur_sz.x + CLIP_EPSILON < min_sz.x:
			h_overflow_count += 1
			issues.append({
				"kind": "horizontal_overflow",
				"binding_id": bid,
				"control_name": ctrl_name,
				"key": key,
				"detail": "width=%.1f < min_width=%.1f" % [cur_sz.x, min_sz.x],
			})
		if cur_sz.y + CLIP_EPSILON < min_sz.y:
			v_overflow_count += 1
			issues.append({
				"kind": "vertical_overflow",
				"binding_id": bid,
				"control_name": ctrl_name,
				"key": key,
				"detail": "height=%.1f < min_height=%.1f" % [cur_sz.y, min_sz.y],
			})

		# Extra class-specific clipping guards
		if ctrl is Label:
			var lbl := ctrl as Label
			if lbl.autowrap_mode == TextServer.AUTOWRAP_OFF and lbl.clip_text:
				var fnt := lbl.get_theme_font("font")
				var fsz := lbl.get_theme_font_size("font_size")
				if fnt != null and fsz > 0:
					var str_sz := fnt.get_string_size(lbl.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fsz)
					if str_sz.x > cur_sz.x + CLIP_EPSILON:
						h_overflow_count += 1
						issues.append({
							"kind": "horizontal_overflow",
							"binding_id": bid,
							"control_name": ctrl_name,
							"key": key,
							"detail": "clipped label text_w=%.1f > box_w=%.1f" % [str_sz.x, cur_sz.x],
						})
		elif ctrl is RichTextLabel:
			var rtl := ctrl as RichTextLabel
			if not rtl.scroll_active and float(rtl.get_content_height()) > cur_sz.y + CLIP_EPSILON + 1.0:
				v_overflow_count += 1
				issues.append({
					"kind": "vertical_overflow",
					"binding_id": bid,
					"control_name": ctrl_name,
					"key": key,
					"detail": "richtext content_h=%d > box_h=%.1f" % [rtl.get_content_height(), cur_sz.y],
				})
		elif ctrl is TabBar:
			var tb := ctrl as TabBar
			if tb.tab_count > 0:
				var last_rect := tb.get_tab_rect(tb.tab_count - 1)
				if last_rect.end.x > cur_sz.x + CLIP_EPSILON:
					h_overflow_count += 1
					issues.append({
						"kind": "horizontal_overflow",
						"binding_id": bid,
						"control_name": ctrl_name,
						"key": key,
						"detail": "tab_bar tabs_end_x=%.1f > box_w=%.1f" % [last_rect.end.x, cur_sz.x],
					})

		# 2c. Parent clip bounds & viewport containment check (respecting ScrollContainer axes)
		var grect := ctrl.get_global_rect()
		var inside_scroll := false
		var scroll_container: ScrollContainer = null
		var anc: Node = ctrl.get_parent()
		while anc is Control:
			var ac := anc as Control
			var agrect := ac.get_global_rect()
			if ac is ScrollContainer:
				inside_scroll = true
				scroll_container = ac as ScrollContainer
				if scroll_container.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED:
					if grect.position.x < agrect.position.x - CLIP_EPSILON or grect.end.x > agrect.end.x + CLIP_EPSILON:
						parent_clip_count += 1
						issues.append({
							"kind": "parent_clip",
							"binding_id": bid,
							"control_name": ctrl_name,
							"key": key,
							"detail": "exceeds non-scrolling horizontal bounds of ScrollContainer '%s'" % ac.name,
						})
				if scroll_container.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED:
					if grect.position.y < agrect.position.y - CLIP_EPSILON or grect.end.y > agrect.end.y + CLIP_EPSILON:
						parent_clip_count += 1
						issues.append({
							"kind": "parent_clip",
							"binding_id": bid,
							"control_name": ctrl_name,
							"key": key,
							"detail": "exceeds non-scrolling vertical bounds of ScrollContainer '%s'" % ac.name,
						})
				break
			elif ac.clip_contents:
				if (
					grect.position.x < agrect.position.x - CLIP_EPSILON
					or grect.position.y < agrect.position.y - CLIP_EPSILON
					or grect.end.x > agrect.end.x + CLIP_EPSILON
					or grect.end.y > agrect.end.y + CLIP_EPSILON
				):
					parent_clip_count += 1
					issues.append({
						"kind": "parent_clip",
						"binding_id": bid,
						"control_name": ctrl_name,
						"key": key,
						"detail": "rect=%s overflows clipping parent '%s' rect=%s" % [str(grect), ac.name, str(agrect)],
					})
			anc = ac.get_parent()

		if viewport_size.x > 0.0 and viewport_size.y > 0.0:
			var check_rect := scroll_container.get_global_rect() if (inside_scroll and scroll_container != null) else grect
			if (
				check_rect.position.x < -CLIP_EPSILON
				or check_rect.position.y < -CLIP_EPSILON
				or check_rect.end.x > viewport_size.x + CLIP_EPSILON
				or check_rect.end.y > viewport_size.y + CLIP_EPSILON
			):
				viewport_clip_count += 1
				issues.append({
					"kind": "viewport_clip",
					"binding_id": bid,
					"control_name": ctrl_name,
					"key": key,
					"detail": "rect=%s outside viewport %s" % [str(check_rect), str(viewport_size)],
				})

		# 2d. WCAG 2.1 contrast check against inherited UiSkin Theme metadata
		var th := _find_inherited_theme(ctrl)
		if th != null and th.has_meta("ground_color") and th.has_meta("ink_color"):
			var gcol: Color = th.get_meta("ground_color")
			var icol: Color = th.get_meta("ink_color")
			var ratio := SkinLib.contrast_ratio(icol, gcol)
			min_contrast = ratio if min_contrast < 0.0 else minf(min_contrast, ratio)
			if ratio < MIN_WCAG_CONTRAST:
				contrast_violations += 1
				issues.append({
					"kind": "contrast_violation",
					"binding_id": bid,
					"control_name": ctrl_name,
					"key": key,
					"detail": "skin='%s' ink contrast %.2f:1 < %.1f:1" % [String(th.get_meta("skin_id", "")), ratio, MIN_WCAG_CONTRAST],
				})
			if th.has_meta("muted_ink_color"):
				var mcol: Color = th.get_meta("muted_ink_color")
				var mratio := SkinLib.contrast_ratio(mcol, gcol)
				min_contrast = minf(min_contrast, mratio)
				if mratio < MIN_WCAG_CONTRAST:
					contrast_violations += 1
					issues.append({
						"kind": "contrast_violation",
						"binding_id": bid,
						"control_name": ctrl_name,
						"key": key,
						"detail": "skin='%s' muted contrast %.2f:1 < %.1f:1" % [String(th.get_meta("skin_id", "")), mratio, MIN_WCAG_CONTRAST],
					})

	groups_arr.sort()
	return {
		"ok": issues.is_empty(),
		"slot_id": slot_id,
		"locale": locale,
		"viewport_size": {"x": viewport_size.x, "y": viewport_size.y},
		"bindings_checked": bindings_checked,
		"controls_checked": controls_checked,
		"h_overflow_count": h_overflow_count,
		"v_overflow_count": v_overflow_count,
		"parent_clip_count": parent_clip_count,
		"viewport_clip_count": viewport_clip_count,
		"rotation_violations": rotation_violations,
		"missing_key_count": missing_key_count,
		"unsubstituted_placeholder_count": unsubstituted_placeholder_count,
		"contrast_violations": contrast_violations,
		"min_contrast_ratio": min_contrast,
		"pseudo_expansion_min": pseudo_min_ratio,
		"groups_covered": PackedStringArray(groups_arr),
		"issues": issues,
	}


## Audits all 13 `UiSkin` themes across `text_scales` for WCAG 2.1 contrast >= 4.5:1,
## content_margin >= 26 px (at 1080p), upright_text == true, and OFL font glyph coverage for
## every character appearing in `ui_pseudo.json`.
func audit_skin_matrix(
	skin_ids: PackedStringArray = PackedStringArray(),
	text_scales: Array[float] = [1.0, 1.5],
	viewport_h: int = 1080
) -> Dictionary:
	var targets := skin_ids if not skin_ids.is_empty() else SkinLib.known_skin_ids()
	var pseudo_codepoints := _collect_pseudo_codepoints()
	var rows: Array[Dictionary] = []
	var errors: Array[String] = []
	var min_contrast := 99.0
	var passing_skins := 0

	for sid: String in targets:
		var spec := SkinLib.get_skin_spec(sid)
		var skin_ok := true
		var skin_min_contrast := 99.0
		var skin_min_margin := 9999
		var missing_glyphs: Array[String] = []

		var body_font := SkinLib.load_font(String(spec.get("body_font", SkinLib.FONT_BODY_REGULAR)))
		var label_font := SkinLib.load_font(String(spec.get("label_font", SkinLib.FONT_LABEL_REGULAR)))
		var title_font := SkinLib.load_font(String(spec.get("title_font", SkinLib.FONT_TITLE_CINZEL)))
		for pair: Array in [["body", body_font], ["label", label_font], ["title", title_font]]:
			var role := String(pair[0])
			var ff: FontFile = pair[1]
			if ff == null:
				missing_glyphs.append("%s:NULL" % role)
				skin_ok = false
				continue
			for cp: int in pseudo_codepoints:
				if cp <= 32:
					continue
				if not ff.has_char(cp):
					missing_glyphs.append("%s:U+%04X" % [role, cp])
					skin_ok = false

		for ts: float in text_scales:
			var val := SkinLib.validate_skin_spec(spec, viewport_h, ts)
			var c_body := float(val.get("contrast", 0.0))
			var c_muted := float(val.get("muted_contrast", 0.0))
			var m_px := int(val.get("min_margin", 0))
			skin_min_contrast = minf(skin_min_contrast, minf(c_body, c_muted))
			skin_min_margin = mini(skin_min_margin, m_px)
			if not bool(val.get("ok", false)):
				skin_ok = false
				for e: String in (val.get("errors", []) as Array):
					errors.append("%s@%.2fx: %s" % [sid, ts, e])

		min_contrast = minf(min_contrast, skin_min_contrast)
		if skin_ok:
			passing_skins += 1
		else:
			if not missing_glyphs.is_empty():
				errors.append("%s: missing glyphs %s" % [sid, str(missing_glyphs.slice(0, 6))])

		rows.append({
			"skin_id": sid,
			"display_name": String(spec.get("display_name", sid)),
			"register": String(spec.get("register", "whimsical")),
			"ground_hex": String(spec.get("ground_hex", "")),
			"ink_hex": String(spec.get("ink_hex", "")),
			"contrast": skin_min_contrast,
			"min_margin": skin_min_margin,
			"upright_text": bool(spec.get("upright_text", true)),
			"missing_glyph_count": missing_glyphs.size(),
			"ok": skin_ok,
		})

	return {
		"ok": errors.is_empty() and passing_skins == targets.size(),
		"skins_checked": targets.size(),
		"skins_passing": passing_skins,
		"min_contrast": min_contrast if targets.size() > 0 else 0.0,
		"pseudo_codepoints_checked": pseudo_codepoints.size(),
		"rows": rows,
		"errors": errors,
	}


# ==============================================================================
# Live Locale Switcher & Preview Card Factory (Settings / Dev Tools Ready)
# ==============================================================================

## Builds a compact, upright, `UiSkin`-styled live locale switcher & preview card for `slot_id`:
##   - Interactive `English [en]`, `+35% Pseudo-Stress [pseudo]`, and one-click toggle buttons
##   - Live bound Menu, Pause, HUD, Screen, Prefs, Opening, TabBar, and ICU Plural (0 / 1 / 5) rows
##   - Live overflow & locale status pill updated automatically on locale switch
##   - Zero reference cycles and 0 leaked orphan nodes when freed (`queue_free()` / `free()`).
func build_locale_switcher_panel(
	slot_id: int = 0,
	skin_id: String = "neutral",
	text_scale: float = 1.0,
	viewport_h: int = 1080,
	player_name: String = "Alden"
) -> PanelContainer:
	var safe_slot := slot_id if is_valid_slot(slot_id) else 0
	var th := SkinLib.build_theme(skin_id, text_scale, viewport_h)
	var body_px := SkinLib.body_font_size(viewport_h, text_scale)
	var lbl_px := SkinLib.label_font_size(viewport_h, text_scale)
	var compact_body := maxi(13, int(round(float(body_px) * 0.86)))
	var compact_btn := maxi(12, int(round(float(lbl_px) * 1.05)))

	var panel := PanelContainer.new()
	panel.name = "L10nLocaleSwitcherPanel_Slot%d" % safe_slot
	panel.theme = th
	panel.rotation = 0.0
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN

	var vbox := VBoxContainer.new()
	vbox.name = "LocaleSwitcherBody"
	vbox.add_theme_constant_override("separation", 8)
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_child(vbox)

	# 1. Top Header Row: Bound Eyebrow + Live Overflow Status Pill
	var top_row := HBoxContainer.new()
	top_row.name = "HeaderRow"
	top_row.add_theme_constant_override("separation", 10)
	top_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_child(top_row)

	var eyebrow := Label.new()
	eyebrow.name = "EyebrowLabel"
	eyebrow.theme_type_variation = "SectionLabel"
	eyebrow.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	eyebrow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(eyebrow)
	bind_control(safe_slot, eyebrow, "pause.slot_indicator", {"slot": safe_slot + 1})

	var ground_col: Color = th.get_meta("ground_color", Color.html("#16110c"))
	var ink_col: Color = th.get_meta("ink_color", Color.html("#ede6d6"))
	var accent_col: Color = th.get_meta("accent_color", Color.html("#7a2a22"))
	var metal_col: Color = th.get_meta("metal_color", Color.html("#9e7a47"))
	var is_dark_ground := SkinLib.relative_luminance(ground_col) < 0.25

	var pill_box := PanelContainer.new()
	pill_box.name = "StatusPill"
	pill_box.size_flags_horizontal = Control.SIZE_SHRINK_END
	pill_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var pill_sb := StyleBoxFlat.new()
	pill_sb.bg_color = ground_col.lightened(0.08) if is_dark_ground else ground_col.darkened(0.07)
	pill_sb.border_color = metal_col
	pill_sb.set_border_width_all(1)
	pill_sb.set_corner_radius_all(2)
	pill_sb.content_margin_left = 10.0
	pill_sb.content_margin_right = 10.0
	pill_sb.content_margin_top = 4.0
	pill_sb.content_margin_bottom = 4.0
	pill_box.add_theme_stylebox_override("panel", pill_sb)
	top_row.add_child(pill_box)

	var pill_lbl := Label.new()
	pill_lbl.name = "StatusPillLabel"
	pill_lbl.theme_type_variation = "SectionLabel"
	pill_lbl.add_theme_font_size_override("font_size", maxi(12, lbl_px - 1))
	pill_lbl.add_theme_color_override("font_color", ink_col)
	pill_box.add_child(pill_lbl)

	# 2. Live Bound Title & Subtitle
	var title_lbl := Label.new()
	title_lbl.name = "TitleLabel"
	title_lbl.theme_type_variation = "TitleLabel"
	title_lbl.add_theme_font_size_override("font_size", maxi(20, int(round(float(SkinLib.title_font_size(viewport_h, text_scale)) * 0.72))))
	title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_child(title_lbl)
	bind_control(safe_slot, title_lbl, "menu.new_game.title")

	var sub_lbl := Label.new()
	sub_lbl.name = "SubtitleLabel"
	sub_lbl.theme_type_variation = "SubtitleLabel"
	sub_lbl.add_theme_font_size_override("font_size", compact_body)
	sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_child(sub_lbl)
	bind_control(safe_slot, sub_lbl, "menu.continue_detail", {
		"world_name": "Harrow Vale",
		"year": 214,
		"settlement": "Brackenford",
	})

	# 3. Live Locale Switcher Controls (English [en] vs +35% Pseudo-Stress [pseudo] + Toggle)
	var sw_row := HFlowContainer.new()
	sw_row.name = "SwitcherControlsRow"
	sw_row.add_theme_constant_override("h_separation", 8)
	sw_row.add_theme_constant_override("v_separation", 6)
	sw_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_child(sw_row)

	var btn_en := Button.new()
	btn_en.name = "BtnLocaleEn"
	btn_en.text = "English [en]"
	btn_en.add_theme_font_size_override("font_size", compact_btn)
	btn_en.pressed.connect(_on_panel_select_locale.bind(safe_slot, DEFAULT_LOCALE))
	sw_row.add_child(btn_en)
	bind_tooltip(safe_slot, btn_en, "prefs.accessibility.text_size", {"pct": int(round(text_scale * 100.0))})

	var btn_pseudo := Button.new()
	btn_pseudo.name = "BtnLocalePseudo"
	btn_pseudo.text = "+35% Pseudo-Stress [pseudo]"
	btn_pseudo.add_theme_font_size_override("font_size", compact_btn)
	btn_pseudo.pressed.connect(_on_panel_select_locale.bind(safe_slot, PSEUDO_LOCALE))
	sw_row.add_child(btn_pseudo)
	bind_tooltip(safe_slot, btn_pseudo, "prefs.accessibility.colour_blind_cues")

	var btn_toggle := Button.new()
	btn_toggle.name = "BtnToggleLocale"
	btn_toggle.theme_type_variation = "PrimaryButton"
	btn_toggle.add_theme_font_size_override("font_size", compact_btn)
	btn_toggle.pressed.connect(_on_panel_toggle_locale.bind(safe_slot))
	sw_row.add_child(btn_toggle)

	vbox.add_child(HSeparator.new())

	# 4. Live Bound Preview Card (Menu / Pause / HUD / Screen / Prefs / Opening / Plurals / TabBar)
	var preview_recess := PanelContainer.new()
	preview_recess.name = "PreviewRecess"
	preview_recess.theme_type_variation = "InnerRecessPanel"
	preview_recess.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_child(preview_recess)

	var pv := VBoxContainer.new()
	pv.name = "PreviewLines"
	pv.add_theme_constant_override("separation", 5)
	pv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview_recess.add_child(pv)

	var tab_bar := TabBar.new()
	tab_bar.name = "PreviewTabBar"
	tab_bar.clip_tabs = false
	tab_bar.tab_alignment = TabBar.ALIGNMENT_LEFT
	tab_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_bar.add_theme_font_size_override("font_size", maxi(12, compact_btn))
	_style_tab_bar_for_skin(tab_bar, ground_col, ink_col, accent_col, metal_col, is_dark_ground)
	tab_bar.add_tab("")
	tab_bar.add_tab("")
	tab_bar.add_tab("")
	pv.add_child(tab_bar)
	bind_tab(safe_slot, tab_bar, 0, "screen.inventory.tab_pack", {}, "screen.inventory.title")
	bind_tab(safe_slot, tab_bar, 1, "screen.journal.tab_quests", {}, "screen.journal.title")
	bind_tab(safe_slot, tab_bar, 2, "screen.market.tab_buy", {}, "screen.market.title")

	var l_menu := _make_preview_label("PreviewMenuLabel", compact_body)
	pv.add_child(l_menu)
	bind_control(safe_slot, l_menu, "menu.new_game.rule_forecast", {"realms": 7, "settlements": 40, "years": 300})

	var l_pause := _make_preview_label("PreviewPauseLabel", compact_body)
	pv.add_child(l_pause)
	bind_control(safe_slot, l_pause, "pause.mp_live_notice")

	var l_hud := _make_preview_label("PreviewHudLabel", compact_body)
	pv.add_child(l_hud)
	bind_control(safe_slot, l_hud, "hud.prompt.interact", {"key": InputPrompt.key_for(&"interact", safe_slot), "verb": "Speak with", "target": "Marta"})

	var l_prefs := _make_preview_label("PreviewPrefsLabel", compact_body)
	pv.add_child(l_prefs)
	bind_control(safe_slot, l_prefs, "prefs.accessibility.caption_speaker_names")

	var rtl_opening := RichTextLabel.new()
	rtl_opening.name = "PreviewOpeningRichText"
	rtl_opening.fit_content = true
	rtl_opening.scroll_active = false
	rtl_opening.bbcode_enabled = false
	rtl_opening.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rtl_opening.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rtl_opening.add_theme_font_size_override("normal_font_size", compact_body)
	pv.add_child(rtl_opening)
	bind_control(safe_slot, rtl_opening, "opening.notice.welcome_player", {
		"settlement": "Brackenford",
		"player": player_name,
	})

	# Plurals row (zero / one / other)
	var plural_row := HFlowContainer.new()
	plural_row.name = "PreviewPluralsRow"
	plural_row.add_theme_constant_override("h_separation", 14)
	plural_row.add_theme_constant_override("v_separation", 4)
	plural_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pv.add_child(plural_row)

	var l_p0 := Label.new()
	l_p0.name = "PreviewPluralZero"
	l_p0.add_theme_font_size_override("font_size", compact_body)
	plural_row.add_child(l_p0)
	bind_plural(safe_slot, l_p0, "screen.journal.active_count", 0)

	var l_p1 := Label.new()
	l_p1.name = "PreviewPluralOne"
	l_p1.add_theme_font_size_override("font_size", compact_body)
	plural_row.add_child(l_p1)
	bind_plural(safe_slot, l_p1, "hud.calendar.days_remaining", 1)

	var l_p5 := Label.new()
	l_p5.name = "PreviewPluralOther"
	l_p5.add_theme_font_size_override("font_size", compact_body)
	plural_row.add_child(l_p5)
	bind_plural(safe_slot, l_p5, "hud.calendar.days_remaining", 5)

	# Action preview buttons row
	var act_row := HFlowContainer.new()
	act_row.name = "PreviewActionsRow"
	act_row.add_theme_constant_override("h_separation", 8)
	act_row.add_theme_constant_override("v_separation", 6)
	act_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_child(act_row)

	for pair: Array in [
		["PreviewBtnResume", "pause.resume", "PrimaryButton"],
		["PreviewBtnSettings", "pause.settings", ""],
		["PreviewBtnCodex", "pause.world_codex", ""],
	]:
		var ab := Button.new()
		ab.name = String(pair[0])
		if String(pair[2]) != "":
			ab.theme_type_variation = String(pair[2])
		ab.add_theme_font_size_override("font_size", compact_btn)
		act_row.add_child(ab)
		bind_control(safe_slot, ab, String(pair[1]))

	var panel_entry := {
		"panel_ref": weakref(panel),
		"pill_ref": weakref(pill_lbl),
		"btn_en_ref": weakref(btn_en),
		"btn_pseudo_ref": weakref(btn_pseudo),
		"btn_toggle_ref": weakref(btn_toggle),
		"slot_id": safe_slot,
		"skin_id": skin_id,
		"text_scale": text_scale,
		"viewport_h": viewport_h,
	}
	_preview_panels.append(panel_entry)
	panel.set_meta("l10n_slot_id", safe_slot)
	panel.set_meta("l10n_skin_id", skin_id)
	panel.set_meta("l10n_text_scale", text_scale)
	panel.set_meta("l10n_status_pill", pill_lbl)
	panel.set_meta("l10n_btn_en", btn_en)
	panel.set_meta("l10n_btn_pseudo", btn_pseudo)
	panel.set_meta("l10n_btn_toggle", btn_toggle)
	panel.set_meta("l10n_tab_bar", tab_bar)

	_update_preview_panel_chrome(panel_entry, Vector2.ZERO)
	return panel


## Refreshes a switcher panel's live overflow status pill using `audit_bound_controls()`.
func refresh_preview_panel_status(
	panel: PanelContainer,
	viewport_size: Vector2 = Vector2(1920.0, 1080.0)
) -> Dictionary:
	prune_dead_bindings()
	if panel == null or not is_instance_valid(panel):
		return {"ok": false, "error": "panel is null or freed"}
	for entry: Dictionary in _preview_panels:
		var wr: WeakRef = entry.get("panel_ref", null)
		if wr != null and wr.get_ref() == panel:
			return _update_preview_panel_chrome(entry, viewport_size)
	var sid := int(panel.get_meta("l10n_slot_id", 0))
	return audit_bound_controls(sid, viewport_size)


# ==============================================================================
# Lossless Deterministic Persistence & SHA-256 Digest
# ==============================================================================

## Lossless deterministic state dictionary export (plain dicts + `$i64` codec; ZERO `var_to_bytes`,
## ZERO `store_var`, ZERO `FileAccess` writes, ZERO volatile `instance_id` pointers).
func export_state_dict() -> Dictionary:
	prune_dead_bindings()

	var switch_counts_out: Dictionary = {}
	var sids: Array[int] = []
	for sid_v: Variant in _slot_switch_counts.keys():
		sids.append(int(sid_v))
	sids.sort()
	for sid: int in sids:
		switch_counts_out[str(sid)] = int(_slot_switch_counts[sid])

	var binding_specs_out: Array[Dictionary] = []
	if not _bindings.is_empty():
		for bid: int in _sorted_binding_ids():
			binding_specs_out.append(_public_binding_spec(_bindings[bid] as Dictionary))
	else:
		for spec: Dictionary in _imported_binding_specs:
			binding_specs_out.append(spec.duplicate(true))

	var raw_payload := {
		"schema_format": BRIDGE_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"table_state": table.export_state_dict(),
		"slot_switch_counts": switch_counts_out,
		"total_switches": _total_switches,
		"total_switches_i64": RngLib.encode_json_safe(_total_switches, true),
		"binding_specs": binding_specs_out,
	}
	var encoded: Variant = RngLib.encode_json_safe(raw_payload, false)
	var out: Dictionary = (encoded as Dictionary) if encoded is Dictionary else raw_payload
	out["state_digest"] = RngLib.hash_variant(out)
	return out


## Losslessly restores bridge per-slot locales, switch counters, and binding manifest from
## `export_state_dict()`, re-translating any currently mounted live Controls to restored locales.
func import_state_dict(state: Variant) -> Dictionary:
	var dec := RngLib.decode_json_safe_checked(state)
	if not bool(dec["ok"]) or not (dec["value"] is Dictionary):
		return {"ok": false, "error": "state must decode to a valid Dictionary: %s" % String(dec["error"])}
	var d: Dictionary = dec["value"]
	if String(d.get("schema_format", "")) != BRIDGE_FORMAT:
		return {"ok": false, "error": "unexpected schema_format '%s'" % String(d.get("schema_format", ""))}
	if int(d.get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "error": "unexpected schema_version %s" % str(d.get("schema_version", 0))}

	var table_res := table.import_state_dict(d.get("table_state", {}))
	if not bool(table_res.get("ok", false)):
		return {"ok": false, "error": "table import failed: %s" % String(table_res.get("error", ""))}

	_slot_switch_counts.clear()
	var sc_v: Variant = d.get("slot_switch_counts", {})
	if sc_v is Dictionary:
		for k_v: Variant in (sc_v as Dictionary).keys():
			var sid := int(String(k_v))
			if is_valid_slot(sid):
				_slot_switch_counts[sid] = int((sc_v as Dictionary)[k_v])

	if d.has("total_switches_i64"):
		_total_switches = int(d["total_switches_i64"])
	else:
		_total_switches = int(d.get("total_switches", 0))

	_imported_binding_specs.clear()
	var specs_v: Variant = d.get("binding_specs", [])
	if specs_v is Array:
		for item: Variant in (specs_v as Array):
			if item is Dictionary:
				var sd: Dictionary = item
				_imported_binding_specs.append({
					"slot_id": int(sd.get("slot_id", 0)),
					"control_name": String(sd.get("control_name", "")),
					"control_class": String(sd.get("control_class", "")),
					"target": String(sd.get("target", TARGET_TEXT)),
					"tab_index": int(sd.get("tab_index", -1)),
					"key": String(sd.get("key", "")),
					"params": (sd.get("params", {}) as Dictionary).duplicate(true) if sd.get("params", {}) is Dictionary else {},
					"is_plural": bool(sd.get("is_plural", false)),
					"count": int(sd.get("count", 0)),
					"prefix": String(sd.get("prefix", "")),
					"suffix": String(sd.get("suffix", "")),
					"uppercase": bool(sd.get("uppercase", false)),
					"bbcode": bool(sd.get("bbcode", false)),
					"last_locale": String(sd.get("last_locale", "")),
					"last_text": String(sd.get("last_text", "")),
				})

	# Re-apply any live bound Controls so they immediately reflect restored per-slot locales
	var rebound := rebind_all()
	for sid_v: Variant in _slot_switch_counts.keys():
		_refresh_preview_panels_for_slot(int(sid_v))

	return {
		"ok": true,
		"rebound_count": rebound,
		"state_digest": state_digest(),
		"error": "",
	}


func get_persisted_binding_specs() -> Array[Dictionary]:
	if not _bindings.is_empty():
		var out: Array[Dictionary] = []
		for bid: int in _sorted_binding_ids():
			out.append(_public_binding_spec(_bindings[bid] as Dictionary))
		return out
	var copy: Array[Dictionary] = []
	for s: Dictionary in _imported_binding_specs:
		copy.append(s.duplicate(true))
	return copy


## Canonical 64-character lowercase SHA-256 digest of the bridge's deterministic state.
func state_digest() -> String:
	return String(export_state_dict().get("state_digest", ""))


func compute_state_digest() -> String:
	return state_digest()


# ==============================================================================
# Internal Helpers
# ==============================================================================

func _on_panel_select_locale(slot_id: int, locale: String) -> void:
	set_slot_locale(slot_id, locale)


func _on_panel_toggle_locale(slot_id: int) -> void:
	toggle_slot_locale(slot_id)


func _make_preview_label(node_name: String, font_size: int) -> Label:
	var lbl := Label.new()
	lbl.name = node_name
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return lbl


func _style_tab_bar_for_skin(
	tab_bar: TabBar,
	ground_col: Color,
	ink_col: Color,
	accent_col: Color,
	metal_col: Color,
	is_dark_ground: bool
) -> void:
	var sel_bg := accent_col
	var light_ink := Color.html("#f2e8d4")
	var dark_ink := Color.html("#171412")
	var sel_ink := light_ink if SkinLib.contrast_ratio(light_ink, sel_bg) >= SkinLib.contrast_ratio(dark_ink, sel_bg) else dark_ink
	var unsel_bg := ground_col.lightened(0.08) if is_dark_ground else ground_col.darkened(0.06)
	var hov_bg := ground_col.lightened(0.14) if is_dark_ground else ground_col.darkened(0.11)

	var sb_sel := StyleBoxFlat.new()
	sb_sel.bg_color = sel_bg
	sb_sel.border_color = metal_col
	sb_sel.set_border_width_all(1)
	sb_sel.set_corner_radius_all(2)
	sb_sel.content_margin_left = 10.0
	sb_sel.content_margin_right = 10.0
	sb_sel.content_margin_top = 4.0
	sb_sel.content_margin_bottom = 4.0

	var sb_unsel := StyleBoxFlat.new()
	sb_unsel.bg_color = unsel_bg
	sb_unsel.border_color = metal_col
	sb_unsel.set_border_width_all(1)
	sb_unsel.set_corner_radius_all(2)
	sb_unsel.content_margin_left = 10.0
	sb_unsel.content_margin_right = 10.0
	sb_unsel.content_margin_top = 4.0
	sb_unsel.content_margin_bottom = 4.0

	var sb_hov := sb_unsel.duplicate() as StyleBoxFlat
	sb_hov.bg_color = hov_bg

	tab_bar.add_theme_stylebox_override("tab_selected", sb_sel)
	tab_bar.add_theme_stylebox_override("tab_unselected", sb_unsel)
	tab_bar.add_theme_stylebox_override("tab_hovered", sb_hov)
	tab_bar.add_theme_stylebox_override("tab_focus", sb_sel)
	tab_bar.add_theme_color_override("font_selected_color", sel_ink)
	tab_bar.add_theme_color_override("font_unselected_color", ink_col)
	tab_bar.add_theme_color_override("font_hovered_color", ink_col)
	tab_bar.add_theme_constant_override("h_separation", 6)


func _refresh_preview_panels_for_slot(slot_id: int) -> void:
	var alive: Array[Dictionary] = []
	for entry: Dictionary in _preview_panels:
		var wr: WeakRef = entry.get("panel_ref", null)
		if wr == null:
			continue
		var obj: Variant = wr.get_ref()
		if obj == null or not is_instance_valid(obj) or (obj as Node).is_queued_for_deletion():
			continue
		alive.append(entry)
		if int(entry.get("slot_id", -1)) == slot_id:
			_update_preview_panel_chrome(entry, Vector2.ZERO)
	_preview_panels = alive


func _update_preview_panel_chrome(entry: Dictionary, viewport_size: Vector2) -> Dictionary:
	var slot_id := int(entry.get("slot_id", 0))
	var loc := get_slot_locale(slot_id)
	var is_pseudo := (loc == PSEUDO_LOCALE)
	var panel_wr: WeakRef = entry.get("panel_ref", null)
	var panel: PanelContainer = (panel_wr.get_ref() as PanelContainer) if panel_wr != null else null
	var audit_rep: Dictionary = {}

	if panel != null and is_instance_valid(panel) and panel.is_inside_tree():
		var vp := viewport_size
		if vp.x <= 0.0 or vp.y <= 0.0:
			var rvp := panel.get_viewport()
			if rvp != null:
				vp = rvp.get_visible_rect().size
		audit_rep = audit_bound_controls(slot_id, vp)

	var pill_wr: WeakRef = entry.get("pill_ref", null)
	var pill_lbl: Label = (pill_wr.get_ref() as Label) if pill_wr != null else null
	if pill_lbl != null and is_instance_valid(pill_lbl):
		var loc_tag := ScreenWords.w("screen.l10n.pseudo") if is_pseudo else loc.to_upper()
		if audit_rep.is_empty():
			pill_lbl.text = ScreenWords.w("screen.l10n.pill_ready", {"seat": ScreenWords.seat(slot_id), "locale": loc_tag})
		else:
			var clips := int(audit_rep["h_overflow_count"]) + int(audit_rep["v_overflow_count"]) + int(audit_rep["parent_clip_count"])
			var status_txt := ScreenWords.w("screen.l10n.fits") if bool(audit_rep["ok"]) else ScreenWords.wp("screen.l10n.clipped", clips)
			pill_lbl.text = ScreenWords.w("screen.l10n.pill", {"seat": ScreenWords.seat(slot_id), "locale": loc_tag, "status": status_txt})

	var btn_en_wr: WeakRef = entry.get("btn_en_ref", null)
	var btn_en: Button = (btn_en_wr.get_ref() as Button) if btn_en_wr != null else null
	if btn_en != null and is_instance_valid(btn_en):
		btn_en.disabled = (loc == DEFAULT_LOCALE)

	var btn_ps_wr: WeakRef = entry.get("btn_pseudo_ref", null)
	var btn_ps: Button = (btn_ps_wr.get_ref() as Button) if btn_ps_wr != null else null
	if btn_ps != null and is_instance_valid(btn_ps):
		btn_ps.disabled = is_pseudo

	var btn_tg_wr: WeakRef = entry.get("btn_toggle_ref", null)
	var btn_tg: Button = (btn_tg_wr.get_ref() as Button) if btn_tg_wr != null else null
	if btn_tg != null and is_instance_valid(btn_tg):
		btn_tg.text = "Switch to English [en]" if is_pseudo else "Switch to +35% Pseudo"

	return audit_rep


func _apply_binding(rec: Dictionary) -> Dictionary:
	var ctrl := _resolve_control(rec)
	if ctrl == null:
		return {"ok": false, "error": "bound control freed"}

	var slot_id := int(rec["slot_id"])
	var locale := table.get_slot_locale(slot_id)
	var core_text := _resolve_text_only(rec, locale)
	var rendered := "%s%s%s" % [String(rec["prefix"]), core_text, String(rec["suffix"])]
	if bool(rec["uppercase"]):
		rendered = rendered.to_upper()

	# Detect missing keys and unsubstituted {placeholders} cleanly
	var is_missing := core_text.begins_with("[MISSING:")
	var insp := L10nT.inspect_placeholders(core_text)
	var unsub: PackedStringArray = insp.get("placeholders", PackedStringArray())

	rec["last_locale"] = locale
	rec["last_text"] = rendered
	rec["missing_key"] = is_missing
	rec["unsubstituted_placeholders"] = unsub

	var target := String(rec["target"])
	var tab_index := int(rec["tab_index"])
	match target:
		TARGET_TOOLTIP:
			ctrl.tooltip_text = rendered
		TARGET_TAB_TITLE:
			if ctrl is TabBar:
				var tb := ctrl as TabBar
				if tab_index >= 0 and tab_index < tb.tab_count:
					tb.set_tab_title(tab_index, rendered)
		TARGET_TAB_TOOLTIP:
			if ctrl is TabBar:
				var tb2 := ctrl as TabBar
				if tab_index >= 0 and tab_index < tb2.tab_count:
					tb2.set_tab_tooltip(tab_index, rendered)
		TARGET_PLACEHOLDER:
			if ctrl is LineEdit:
				(ctrl as LineEdit).placeholder_text = rendered
			elif ctrl is TextEdit:
				(ctrl as TextEdit).placeholder_text = rendered
		_:
			if ctrl is Label:
				(ctrl as Label).text = rendered
			elif ctrl is Button:
				(ctrl as Button).text = rendered
			elif ctrl is RichTextLabel:
				var rtl := ctrl as RichTextLabel
				if bool(rec["bbcode"]):
					rtl.bbcode_enabled = true
				rtl.text = rendered
			elif ctrl is LineEdit:
				(ctrl as LineEdit).text = rendered
			elif ctrl is TextEdit:
				(ctrl as TextEdit).text = rendered
			elif ctrl.has_method(&"set_text"):
				ctrl.call(&"set_text", rendered)
			else:
				ctrl.tooltip_text = rendered

	return {"ok": true, "error": ""}


func _resolve_text_only(rec: Dictionary, locale: String) -> String:
	var key := String(rec["key"])
	var params: Dictionary = rec["params"] as Dictionary
	var is_plural := bool(rec["is_plural"])
	var count := int(rec["count"])
	var slot_id := int(rec["slot_id"])
	if locale == table.get_slot_locale(slot_id):
		if is_plural:
			return table.tr_slot_plural(slot_id, key, count, params)
		return table.tr_slot(slot_id, key, params)
	if is_plural:
		return table.tr_plural(key, count, params, locale)
	return table.tr_key(key, params, locale)


func _resolve_control(rec: Dictionary) -> Control:
	var wr: WeakRef = rec.get("control_ref", null)
	if wr == null:
		return null
	var obj: Variant = wr.get_ref()
	if obj == null or not is_instance_valid(obj):
		return null
	if not (obj is Control):
		return null
	var ctrl := obj as Control
	if ctrl.is_queued_for_deletion():
		return null
	return ctrl


func _remove_binding_by_id(bid: int) -> void:
	if not _bindings.has(bid):
		return
	var rec: Dictionary = _bindings[bid]
	var cid := int(rec["control_id"])
	var sk := String(rec["spec_key"])
	if _control_index.has(cid):
		var per_ctrl: Dictionary = _control_index[cid]
		per_ctrl.erase(sk)
		if per_ctrl.is_empty():
			_control_index.erase(cid)
	_bindings.erase(bid)


func _sorted_binding_ids() -> Array[int]:
	var ids: Array[int] = []
	for bid_v: Variant in _bindings.keys():
		ids.append(int(bid_v))
	ids.sort()
	return ids


func _public_binding_spec(rec: Dictionary) -> Dictionary:
	return {
		"slot_id": int(rec["slot_id"]),
		"control_name": String(rec["control_name"]),
		"control_class": String(rec["control_class"]),
		"target": String(rec["target"]),
		"tab_index": int(rec["tab_index"]),
		"key": String(rec["key"]),
		"params": (rec["params"] as Dictionary).duplicate(true),
		"is_plural": bool(rec["is_plural"]),
		"count": int(rec["count"]),
		"prefix": String(rec["prefix"]),
		"suffix": String(rec["suffix"]),
		"uppercase": bool(rec["uppercase"]),
		"bbcode": bool(rec["bbcode"]),
		"last_locale": String(rec["last_locale"]),
		"last_text": String(rec["last_text"]),
	}


func _find_inherited_theme(ctrl: Control) -> Theme:
	var walk: Node = ctrl
	while walk is Control:
		var wc := walk as Control
		if wc.theme != null:
			return wc.theme
		walk = wc.get_parent()
	return null


func _collect_pseudo_codepoints() -> PackedInt32Array:
	var scratch_tbl := L10nT.new(false, table.l10n_dir_override)
	scratch_tbl.load_locale(PSEUDO_LOCALE)
	var seen: Dictionary = {}
	for k: String in scratch_tbl.all_keys(PSEUDO_LOCALE):
		var samples: Array[String] = []
		if scratch_tbl.is_plural_key(k, PSEUDO_LOCALE):
			samples.append(scratch_tbl.tr_plural(k, 0, {}, PSEUDO_LOCALE))
			samples.append(scratch_tbl.tr_plural(k, 1, {}, PSEUDO_LOCALE))
			samples.append(scratch_tbl.tr_plural(k, 5, {}, PSEUDO_LOCALE))
		else:
			samples.append(scratch_tbl.tr_key(k, {}, PSEUDO_LOCALE))
		for s: String in samples:
			for ci in s.length():
				seen[s.unicode_at(ci)] = true
	var arr: Array[int] = []
	for cp_v: Variant in seen.keys():
		arr.append(int(cp_v))
	arr.sort()
	return PackedInt32Array(arr)
