class_name PerfTelemetryHud
extends CanvasLayer
## Wave 7 Performance & Frame-Budget Telemetry HUD (`game/polish/perf_telemetry_hud.gd`).
##
## Lightweight, toggleable obsidian-and-gold `UiSkin` ("neutral") Performance & Frame-Pacing HUD
## paired with a deterministic `$i64` microsecond ring-buffer percentile & min-spec budget analyzer:
##   - Rolling per-slot ring-buffer frame times in exact 64-bit integer microseconds (`$i64`),
##     computing bit-identical `p50`, `p95`, `p99`, `min`, `max`, `avg`, `fps_avg`, and min-spec
##     budget compliance (`budget_grade`: `"GOLD_60FPS"` | `"SILVER_30FPS"` | `"WARN_SPIKE"`).
##   - Safe live Godot `Performance` monitor sampling (static memory MB, orphan node count,
##     object count, draw calls, physics active objects) + custom realm tags (`realm_id`,
##     `chunk_count`, `active_sim_pillars`) + live frame-time sparkline.
##   - Headless deterministic synthetic trace injection (`record_frame_us` / `record_trace_us`)
##     alongside real runtime `_process(delta)` sampling.
##   - Clean `PhotoMode` / `PauseMenu` suppression (`set_suppressed(true, reason)`) and canonical
##     `InputMap` toggle (`debug_render_overlay`) — ZERO raw keys, ZERO raw RNG, ZERO player singletons.
##   - Lossless `$i64` `export_state_dict()` / `import_state_dict()` round-trip (NO `var_to_bytes`,
##     NO `store_var`, NO `FileAccess` writes) and 0-orphan teardown.

signal hud_toggled(slot_id: int, enabled: bool)
signal budget_grade_changed(slot_id: int, old_grade: String, new_grade: String)
signal suppression_changed(suppressed: bool)

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const SkinLib := preload("res://ui/ui_skin.gd")
const RngLib := preload("res://core/rng.gd")
const DevGateT := preload("res://core/dev_gate.gd")

const SCHEMA_FORMAT := "realm-perf-telemetry/1"
const SCHEMA_VERSION := 1
const MAX_SLOT_ID := 254

const DEFAULT_WINDOW_CAPACITY := 120
const MIN_WINDOW_CAPACITY := 8
const MAX_WINDOW_CAPACITY := 4096

# Min-spec frame-time budgets in exact microseconds
const BUDGET_60FPS_US := 16667   # 16.667 ms
const BUDGET_30FPS_US := 33333   # 33.333 ms
const SPIKE_THRESHOLD_US := 50000  # 50.000 ms hitch threshold

const GRADE_GOLD_60FPS := "GOLD_60FPS"
const GRADE_SILVER_30FPS := "SILVER_30FPS"
const GRADE_WARN_SPIKE := "WARN_SPIKE"

## Canonical InputMap toggle action from data/input/actions.json (ZERO raw key tokens).
const ACTION_TOGGLE_HUD := &"debug_render_overlay"

const MIN_WCAG_CONTRAST := 4.5
const ROTATION_EPSILON := 0.0001
const CLIP_EPSILON := 1.0

# High-contrast obsidian-and-gold semantic palette (all verified >= 7.0:1 on #16110c obsidian ground)
const COLOR_OBSIDIAN_BG := Color(0.086, 0.067, 0.047, 0.94)
const COLOR_INK_PRIMARY := Color(0.929, 0.902, 0.839, 1.0)    # #ede6d6 (~15.4:1)
const COLOR_INK_MUTED := Color(0.769, 0.714, 0.620, 1.0)      # #c4b69e (~9.9:1)
const COLOR_GOLD_TRIM := Color(0.831, 0.690, 0.416, 1.0)      # #d4b06a (~9.6:1)
const COLOR_BRASS_BORDER := Color(0.620, 0.478, 0.278, 1.0)   # #9e7a47
const COLOR_GRADE_GOLD := Color(0.494, 0.878, 0.596, 1.0)     # #7ee098 emerald 60 FPS pass (~10.8:1)
const COLOR_GRADE_SILVER := Color(0.941, 0.792, 0.439, 1.0)   # #f0ca70 burnished gold 30 FPS (~11.4:1)
const COLOR_GRADE_WARN := Color(0.957, 0.541, 0.447, 1.0)     # #f48a72 warm ember spike (~7.4:1)

@export var active_slot: int = 0
@export var window_capacity: int = DEFAULT_WINDOW_CAPACITY
@export var auto_sample_process: bool = true
@export var use_wall_clock_sampling: bool = true
@export var ui_refresh_interval_s: float = 0.12
@export var toggle_action: StringName = ACTION_TOGGLE_HUD
@export var mount_hud_on_ready: bool = true

var active_theme: Theme = null
var active_spec: Dictionary = {}

var _slots: Dictionary = {}              # slot_id (int) -> Dictionary
var _suppressed_reasons: Dictionary = {} # StringName -> bool
var _last_tick_us: int = 0
var _ui_accum_s: float = 0.0
var _hud_built: bool = false
var _hud_viewport_h: int = 900
var _hud_text_scale: float = 0.88
var _render_time_enabled: bool = false

# UI Nodes (strictly owned children of this CanvasLayer -> 0 orphan leaks on free)
var _hud_root: Control = null
var _hud_margin: MarginContainer = null
var _hud_panel: PanelContainer = null
var _header_lbl: Label = null
var _grade_pill: PanelContainer = null
var _grade_pill_sb: StyleBoxFlat = null
var _grade_lbl: Label = null
var _fps_lbl: Label = null
var _pct_lbl: Label = null
var _sparkline: _PerfSparkline = null
var _monitors_lbl: Label = null
var _realm_lbl: Label = null


func _init(p_slot_id: int = 0, p_window_capacity: int = DEFAULT_WINDOW_CAPACITY) -> void:
	layer = 55
	active_slot = p_slot_id if is_valid_slot(p_slot_id) else 0
	window_capacity = clampi(p_window_capacity, MIN_WINDOW_CAPACITY, MAX_WINDOW_CAPACITY)
	ensure_slot(active_slot, true)


func _ready() -> void:
	if name == "":
		name = "PerfTelemetryHud"
	_last_tick_us = Time.get_ticks_usec()
	_enable_viewport_render_timing()
	if mount_hud_on_ready and not _hud_built:
		build_hud(_hud_viewport_h, _hud_text_scale)
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_on_viewport_size_changed):
		vp.size_changed.connect(_on_viewport_size_changed)
	_sync_hud_viewport_size()
	_sync_visibility()
	refresh_hud()


func _exit_tree() -> void:
	var vp := get_viewport()
	if vp != null and vp.size_changed.is_connected(_on_viewport_size_changed):
		vp.size_changed.disconnect(_on_viewport_size_changed)
	_last_tick_us = 0
	_render_time_enabled = false


func _on_viewport_size_changed() -> void:
	_sync_hud_viewport_size()


func _process(delta: float) -> void:
	if auto_sample_process:
		var sample_us: int = 0
		if use_wall_clock_sampling:
			var now_us: int = Time.get_ticks_usec()
			if _last_tick_us > 0 and now_us > _last_tick_us:
				sample_us = now_us - _last_tick_us
			else:
				sample_us = maxi(1, int(round(maxf(0.0001, delta) * 1000000.0)))
			_last_tick_us = now_us
		else:
			sample_us = maxi(1, int(round(maxf(0.0001, delta) * 1000000.0)))
		record_frame_us(sample_us, active_slot)

	if _hud_built and visible:
		_ui_accum_s += maxf(0.0, delta)
		if _ui_accum_s >= maxf(0.01, ui_refresh_interval_s):
			_ui_accum_s = 0.0
			refresh_hud()


## The key is a developer's: a release export has none (the engine turns this callback on at ready, whatever the HUD that
## owns the node asked before, so the gate stands here as well).
func _unhandled_input(event: InputEvent) -> void:
	if not DevGateT.dev_tools_enabled():
		return
	if handle_input_event(event, active_slot):
		var vp := get_viewport()
		if vp != null:
			vp.set_input_as_handled()


# ==============================================================================
# Multi-Slot Management & PlayerSlots Isolation
# ==============================================================================

static func is_valid_slot(slot_id: int) -> bool:
	return slot_id >= 0 and slot_id <= MAX_SLOT_ID


func _resolve_slot(slot_id: int) -> int:
	if slot_id == -1:
		return active_slot
	return slot_id


func ensure_slot(slot_id: int, default_enabled: bool = true) -> Dictionary:
	if not is_valid_slot(slot_id):
		return {}
	if not _slots.has(slot_id):
		var buf := PackedInt64Array()
		buf.resize(window_capacity)
		buf.fill(0)
		_slots[slot_id] = {
			"slot_id": slot_id,
			"hud_enabled": default_enabled,
			"window_capacity": window_capacity,
			"samples_us": buf,
			"write_head": 0,
			"sample_count": 0,
			"total_frames": 0,
			"total_us": 0,
			"lifetime_min_us": 0,
			"lifetime_max_us": 0,
			"over_60fps_frames": 0,
			"over_30fps_frames": 0,
			"spike_frames": 0,
			"last_grade": GRADE_GOLD_60FPS,
			"realm_id": "unassigned",
			"chunk_count": 0,
			"active_sim_pillars": 0,
		}
	return _slots[slot_id] as Dictionary


## Registers all active slots from a `PlayerSlots` table without disturbing existing slot streams.
func sync_with_player_slots(player_slots: Object) -> PackedInt32Array:
	var out: Array[int] = []
	if player_slots != null and player_slots.has_method(&"players"):
		var rows: Variant = player_slots.call(&"players")
		if rows is Array:
			for row_v: Variant in (rows as Array):
				if row_v is Dictionary:
					var sid: int = int((row_v as Dictionary).get("slot", -1))
					if is_valid_slot(sid):
						ensure_slot(sid, true)
						if not out.has(sid):
							out.append(sid)
	out.sort()
	return PackedInt32Array(out)


func get_registered_slots() -> PackedInt32Array:
	var ids: Array[int] = []
	for k: Variant in _slots.keys():
		ids.append(int(k))
	ids.sort()
	return PackedInt32Array(ids)


func set_active_slot(slot_id: int) -> bool:
	if not is_valid_slot(slot_id):
		return false
	active_slot = slot_id
	ensure_slot(slot_id, true)
	_sync_visibility()
	refresh_hud()
	return true


func get_active_slot() -> int:
	return active_slot


func set_hud_enabled(enabled: bool, slot_id: int = -1) -> bool:
	var sid := _resolve_slot(slot_id)
	if not is_valid_slot(sid):
		return false
	var st := ensure_slot(sid, enabled)
	var prev := bool(st["hud_enabled"])
	st["hud_enabled"] = enabled
	if sid == active_slot:
		_sync_visibility()
		if visible:
			refresh_hud()
	if prev != enabled:
		hud_toggled.emit(sid, enabled)
	return true


func toggle_hud(slot_id: int = -1) -> bool:
	var sid := _resolve_slot(slot_id)
	if not is_valid_slot(sid):
		return false
	var st := ensure_slot(sid, true)
	var next_enabled := not bool(st["hud_enabled"])
	set_hud_enabled(next_enabled, sid)
	return next_enabled


func is_hud_enabled(slot_id: int = -1) -> bool:
	var sid := _resolve_slot(slot_id)
	if not is_valid_slot(sid):
		return false
	if not _slots.has(sid):
		return false
	return bool((_slots[sid] as Dictionary).get("hud_enabled", false))


## Processes canonical InputMap toggle events (ZERO raw key / mouse checks).
func handle_input_event(event: InputEvent, slot_id: int = -1) -> bool:
	if event == null or toggle_action == &"":
		return false
	if InputMap.has_action(toggle_action) and event.is_action_pressed(toggle_action):
		toggle_hud(slot_id)
		return true
	return false


# ==============================================================================
# PhotoMode / PauseMenu Suppression
# ==============================================================================

func set_suppressed(suppressed: bool, reason: StringName = &"default") -> void:
	var r: StringName = reason if reason != &"" else &"default"
	var was_suppressed := is_suppressed()
	if suppressed:
		_suppressed_reasons[r] = true
	else:
		_suppressed_reasons.erase(r)
	var now_suppressed := is_suppressed()
	_sync_visibility()
	if was_suppressed != now_suppressed:
		suppression_changed.emit(now_suppressed)
	if not now_suppressed and visible:
		refresh_hud()


func is_suppressed() -> bool:
	return not _suppressed_reasons.is_empty()


func get_suppression_reasons() -> PackedStringArray:
	var out: Array[String] = []
	for k: Variant in _suppressed_reasons.keys():
		out.append(String(k))
	out.sort()
	return PackedStringArray(out)


func clear_suppressions() -> void:
	var was_suppressed := is_suppressed()
	_suppressed_reasons.clear()
	_sync_visibility()
	if was_suppressed:
		suppression_changed.emit(false)
	if visible:
		refresh_hud()


func is_hud_visible() -> bool:
	if not visible:
		return false
	if _hud_built and is_instance_valid(_hud_root):
		return _hud_root.visible
	return visible


func _sync_visibility() -> void:
	var show_now: bool = (not is_suppressed()) and is_hud_enabled(active_slot)
	visible = show_now
	if is_instance_valid(_hud_root):
		_hud_root.visible = show_now


# ==============================================================================
# Custom Realm Telemetry Tags & Ring-Buffer Management
# ==============================================================================

func set_realm_tags(
	realm_id: String,
	chunk_count: int = 0,
	active_sim_pillars: int = 0,
	slot_id: int = -1
) -> bool:
	var sid := _resolve_slot(slot_id)
	if not is_valid_slot(sid):
		return false
	var st := ensure_slot(sid, true)
	var clean_realm := realm_id.strip_edges()
	st["realm_id"] = clean_realm if clean_realm != "" else "unknown"
	st["chunk_count"] = maxi(0, chunk_count)
	st["active_sim_pillars"] = maxi(0, active_sim_pillars)
	if sid == active_slot and _hud_built:
		refresh_hud()
	return true


func get_realm_tags(slot_id: int = -1) -> Dictionary:
	var sid := _resolve_slot(slot_id)
	if not is_valid_slot(sid) or not _slots.has(sid):
		return {"realm_id": "unknown", "chunk_count": 0, "active_sim_pillars": 0}
	var st: Dictionary = _slots[sid] as Dictionary
	return {
		"realm_id": String(st["realm_id"]),
		"chunk_count": int(st["chunk_count"]),
		"active_sim_pillars": int(st["active_sim_pillars"]),
	}


func set_window_capacity(new_cap: int, slot_id: int = -1) -> int:
	var clamped := clampi(new_cap, MIN_WINDOW_CAPACITY, MAX_WINDOW_CAPACITY)
	var sid := _resolve_slot(slot_id)
	if not is_valid_slot(sid):
		return clamped
	if slot_id < 0:
		window_capacity = clamped
	var st := ensure_slot(sid, true)
	var ordered := get_ordered_samples_us(sid)
	var keep_n := mini(ordered.size(), clamped)
	var start_idx := ordered.size() - keep_n
	var new_buf := PackedInt64Array()
	new_buf.resize(clamped)
	new_buf.fill(0)
	for i in keep_n:
		new_buf[i] = ordered[start_idx + i]
	st["window_capacity"] = clamped
	st["samples_us"] = new_buf
	st["sample_count"] = keep_n
	st["write_head"] = keep_n % clamped
	if sid == active_slot and _hud_built:
		refresh_hud()
	return clamped


func reset_slot_samples(slot_id: int = -1) -> bool:
	var sid := _resolve_slot(slot_id)
	if not is_valid_slot(sid):
		return false
	var st := ensure_slot(sid, true)
	var cap: int = int(st["window_capacity"])
	var buf := PackedInt64Array()
	buf.resize(cap)
	buf.fill(0)
	st["samples_us"] = buf
	st["write_head"] = 0
	st["sample_count"] = 0
	st["total_frames"] = 0
	st["total_us"] = 0
	st["lifetime_min_us"] = 0
	st["lifetime_max_us"] = 0
	st["over_60fps_frames"] = 0
	st["over_30fps_frames"] = 0
	st["spike_frames"] = 0
	st["last_grade"] = GRADE_GOLD_60FPS
	if sid == active_slot and _hud_built:
		refresh_hud()
	return true


# ==============================================================================
# Deterministic $i64 Microsecond Frame-Time Ring Buffer & Percentile Analyzer
# ==============================================================================

## Records a single exact 64-bit integer microsecond frame duration into `slot_id`'s ring buffer.
## Safe for headless deterministic synthetic trace injection AND live runtime sampling.
func record_frame_us(us: int, slot_id: int = -1) -> Dictionary:
	var sid := _resolve_slot(slot_id)
	if not is_valid_slot(sid):
		return {"ok": false, "error": "invalid slot_id %d" % sid}
	if us <= 0:
		return {"ok": false, "error": "frame_us must be > 0 (got %d)" % us}

	var st := ensure_slot(sid, true)
	var cap: int = int(st["window_capacity"])
	var buf: PackedInt64Array = st["samples_us"] as PackedInt64Array
	var head: int = int(st["write_head"])
	var count: int = int(st["sample_count"])

	buf[head] = us
	head = (head + 1) % cap
	if count < cap:
		count += 1
	st["samples_us"] = buf
	st["write_head"] = head
	st["sample_count"] = count

	st["total_frames"] = int(st["total_frames"]) + 1
	var prev_total_us: int = int(st["total_us"])
	if RngLib.INT64_MAX - prev_total_us >= us:
		st["total_us"] = prev_total_us + us
	else:
		st["total_us"] = RngLib.INT64_MAX

	var lmin: int = int(st["lifetime_min_us"])
	st["lifetime_min_us"] = us if (lmin == 0 or us < lmin) else lmin
	var lmax: int = int(st["lifetime_max_us"])
	st["lifetime_max_us"] = us if us > lmax else lmax

	if us > BUDGET_60FPS_US:
		st["over_60fps_frames"] = int(st["over_60fps_frames"]) + 1
	if us > BUDGET_30FPS_US:
		st["over_30fps_frames"] = int(st["over_30fps_frames"]) + 1
	if us >= SPIKE_THRESHOLD_US:
		st["spike_frames"] = int(st["spike_frames"]) + 1

	var stats := analyze_samples_us(get_ordered_samples_us(sid))
	var old_grade := String(st["last_grade"])
	var new_grade := String(stats["budget_grade"])
	if new_grade != old_grade:
		st["last_grade"] = new_grade
		budget_grade_changed.emit(sid, old_grade, new_grade)

	return {
		"ok": true,
		"slot_id": sid,
		"recorded_us": us,
		"sample_count": count,
		"total_frames": int(st["total_frames"]),
		"budget_grade": new_grade,
	}


## Injects an ordered array of microsecond frame durations deterministically into `slot_id`.
func record_trace_us(trace: PackedInt64Array, slot_id: int = -1) -> Dictionary:
	var sid := _resolve_slot(slot_id)
	if not is_valid_slot(sid):
		return {"ok": false, "recorded": 0, "error": "invalid slot_id %d" % sid}
	var recorded := 0
	for us: int in trace:
		var r := record_frame_us(us, sid)
		if bool(r.get("ok", false)):
			recorded += 1
	if sid == active_slot and _hud_built:
		refresh_hud()
	return {
		"ok": recorded == trace.size(),
		"slot_id": sid,
		"recorded": recorded,
		"stats": get_slot_stats(sid),
	}


## Returns the active ring-buffer samples in chronological oldest-to-newest order.
func get_ordered_samples_us(slot_id: int = -1) -> PackedInt64Array:
	var sid := _resolve_slot(slot_id)
	if not is_valid_slot(sid) or not _slots.has(sid):
		return PackedInt64Array()
	var st: Dictionary = _slots[sid] as Dictionary
	var cap: int = int(st["window_capacity"])
	var count: int = int(st["sample_count"])
	var head: int = int(st["write_head"])
	var buf: PackedInt64Array = st["samples_us"] as PackedInt64Array
	var out := PackedInt64Array()
	if count <= 0 or cap <= 0:
		return out
	out.resize(count)
	var start: int = (head - count + cap) % cap
	for i in count:
		out[i] = buf[(start + i) % cap]
	return out


## Pure deterministic integer-math percentile & budget-grade analyzer over microsecond samples.
static func analyze_samples_us(samples_us: PackedInt64Array) -> Dictionary:
	var n: int = samples_us.size()
	if n <= 0:
		return {
			"has_samples": false,
			"sample_count": 0,
			"min_us": 0,
			"p50_us": 0,
			"p95_us": 0,
			"p99_us": 0,
			"max_us": 0,
			"avg_us": 0,
			"min_ms": 0.0,
			"p50_ms": 0.0,
			"p95_ms": 0.0,
			"p99_ms": 0.0,
			"max_ms": 0.0,
			"avg_ms": 0.0,
			"fps_avg": 0.0,
			"fps_x100": 0,
			"over_60fps_count": 0,
			"over_30fps_count": 0,
			"spike_count": 0,
			"meets_60fps_budget": true,
			"meets_30fps_budget": true,
			"budget_grade": GRADE_GOLD_60FPS,
		}

	var sorted: Array[int] = []
	sorted.resize(n)
	var sum_us: int = 0
	var over_60 := 0
	var over_30 := 0
	var spikes := 0
	for i in n:
		var v: int = samples_us[i]
		sorted[i] = v
		if RngLib.INT64_MAX - sum_us >= v:
			sum_us += v
		else:
			sum_us = RngLib.INT64_MAX
		if v > BUDGET_60FPS_US:
			over_60 += 1
		if v > BUDGET_30FPS_US:
			over_30 += 1
		if v >= SPIKE_THRESHOLD_US:
			spikes += 1
	sorted.sort()

	# Exact deterministic nearest-rank indices using pure integer ceiling: ceil(pct * n / 100) - 1
	var idx_p50: int = clampi(((50 * n + 99) / 100) - 1, 0, n - 1)
	var idx_p95: int = clampi(((95 * n + 99) / 100) - 1, 0, n - 1)
	var idx_p99: int = clampi(((99 * n + 99) / 100) - 1, 0, n - 1)

	var min_us: int = sorted[0]
	var p50_us: int = sorted[idx_p50]
	var p95_us: int = sorted[idx_p95]
	var p99_us: int = sorted[idx_p99]
	var max_us: int = sorted[n - 1]
	var avg_us: int = (sum_us + (n / 2)) / n if sum_us < (RngLib.INT64_MAX - n) else (sum_us / n)
	var fps_x100: int = (100000000 / avg_us) if avg_us > 0 else 0
	var fps_avg: float = float(fps_x100) / 100.0

	var grade: String = classify_budget_grade(p95_us, p99_us, max_us)
	var meets_60: bool = (grade == GRADE_GOLD_60FPS)
	var meets_30: bool = (grade == GRADE_GOLD_60FPS or grade == GRADE_SILVER_30FPS)

	return {
		"has_samples": true,
		"sample_count": n,
		"min_us": min_us,
		"p50_us": p50_us,
		"p95_us": p95_us,
		"p99_us": p99_us,
		"max_us": max_us,
		"avg_us": avg_us,
		"min_ms": float(min_us) / 1000.0,
		"p50_ms": float(p50_us) / 1000.0,
		"p95_ms": float(p95_us) / 1000.0,
		"p99_ms": float(p99_us) / 1000.0,
		"max_ms": float(max_us) / 1000.0,
		"avg_ms": float(avg_us) / 1000.0,
		"fps_avg": fps_avg,
		"fps_x100": fps_x100,
		"over_60fps_count": over_60,
		"over_30fps_count": over_30,
		"spike_count": spikes,
		"meets_60fps_budget": meets_60,
		"meets_30fps_budget": meets_30,
		"budget_grade": grade,
	}


static func classify_budget_grade(p95_us: int, p99_us: int, max_us: int) -> String:
	if max_us >= SPIKE_THRESHOLD_US or p95_us > BUDGET_30FPS_US:
		return GRADE_WARN_SPIKE
	if p95_us <= BUDGET_60FPS_US and p99_us <= BUDGET_30FPS_US:
		return GRADE_GOLD_60FPS
	return GRADE_SILVER_30FPS


func get_slot_stats(slot_id: int = -1) -> Dictionary:
	var sid := _resolve_slot(slot_id)
	if not is_valid_slot(sid) or not _slots.has(sid):
		return analyze_samples_us(PackedInt64Array())
	var st: Dictionary = _slots[sid] as Dictionary
	var stats := analyze_samples_us(get_ordered_samples_us(sid))
	stats["slot_id"] = sid
	stats["hud_enabled"] = bool(st["hud_enabled"])
	stats["window_capacity"] = int(st["window_capacity"])
	stats["total_frames"] = int(st["total_frames"])
	stats["total_us"] = int(st["total_us"])
	stats["lifetime_min_us"] = int(st["lifetime_min_us"])
	stats["lifetime_max_us"] = int(st["lifetime_max_us"])
	stats["over_60fps_frames"] = int(st["over_60fps_frames"])
	stats["over_30fps_frames"] = int(st["over_30fps_frames"])
	stats["spike_frames"] = int(st["spike_frames"])
	stats["realm_id"] = String(st["realm_id"])
	stats["chunk_count"] = int(st["chunk_count"])
	stats["active_sim_pillars"] = int(st["active_sim_pillars"])
	return stats


# ==============================================================================
# Live Godot Performance Monitor Sampling (Headless- & Forward+-Safe)
# ==============================================================================

func _enable_viewport_render_timing() -> void:
	if _render_time_enabled or not is_inside_tree():
		return
	if DisplayServer.get_name() == "headless":
		return
	var vp := get_viewport()
	if vp != null:
		RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), true)
		_render_time_enabled = true


## Safely queries Godot `Performance` monitors (works identically in headless CI and Forward+ Vulkan).
func sample_performance_monitors() -> Dictionary:
	var static_bytes: float = Performance.get_monitor(Performance.MEMORY_STATIC)
	var static_max_bytes: float = Performance.get_monitor(Performance.MEMORY_STATIC_MAX)
	var orphan_nodes: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var obj_count: int = int(Performance.get_monitor(Performance.OBJECT_COUNT))
	var node_count: int = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var draw_calls: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var render_objs: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
	var phys_3d: int = int(Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS))
	var engine_fps: float = Performance.get_monitor(Performance.TIME_FPS)

	var gpu_ms: float = 0.0
	var cpu_ms: float = 0.0
	if is_inside_tree() and DisplayServer.get_name() != "headless":
		_enable_viewport_render_timing()
		var vp := get_viewport()
		if vp != null:
			var vrid := vp.get_viewport_rid()
			gpu_ms = maxf(0.0, RenderingServer.viewport_get_measured_render_time_gpu(vrid))
			cpu_ms = maxf(0.0, RenderingServer.viewport_get_measured_render_time_cpu(vrid))

	return {
		"static_mem_bytes": int(round(maxf(0.0, static_bytes))),
		"static_mem_mb": maxf(0.0, static_bytes / 1048576.0),
		"static_mem_max_mb": maxf(0.0, static_max_bytes / 1048576.0),
		"orphan_nodes": maxi(0, orphan_nodes),
		"object_count": maxi(0, obj_count),
		"node_count": maxi(0, node_count),
		"draw_calls": maxi(0, draw_calls),
		"render_objects": maxi(0, render_objs),
		"physics_3d_active": maxi(0, phys_3d),
		"engine_fps": maxf(0.0, engine_fps),
		"gpu_ms": gpu_ms,
		"cpu_ms": cpu_ms,
	}


# ==============================================================================
# Obsidian-and-Gold UiSkin HUD Construction, Refresh & Layout/WCAG Audit
# ==============================================================================

func build_hud(viewport_h: int = 900, text_scale: float = 0.88) -> Control:
	_hud_viewport_h = clampi(viewport_h, 540, 2160)
	_hud_text_scale = clampf(text_scale, 0.75, 1.50)
	active_spec = SkinLib.get_skin_spec("neutral")
	active_theme = SkinLib.build_theme("neutral", _hud_text_scale, _hud_viewport_h)

	if _hud_built and is_instance_valid(_hud_root):
		_apply_theme_to_hud()
		_sync_visibility()
		refresh_hud()
		return _hud_root

	_hud_built = true

	_hud_root = Control.new()
	_hud_root.name = "PerfTelemetryRoot"
	_hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.focus_mode = Control.FOCUS_NONE
	_hud_root.rotation = 0.0
	_hud_root.theme = active_theme
	add_child(_hud_root)
	_hud_root.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)

	_hud_margin = MarginContainer.new()
	_hud_margin.name = "PerfTelemetryMargin"
	_hud_margin.add_theme_constant_override(&"margin_top", 14)
	_hud_margin.add_theme_constant_override(&"margin_right", 16)
	_hud_margin.add_theme_constant_override(&"margin_left", 8)
	_hud_margin.add_theme_constant_override(&"margin_bottom", 8)
	_hud_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_margin.rotation = 0.0
	_hud_root.add_child(_hud_margin)
	_hud_margin.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_hud_margin.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_hud_margin.grow_vertical = Control.GROW_DIRECTION_END

	_hud_panel = PanelContainer.new()
	_hud_panel.name = "PerfTelemetryPanel"
	_hud_panel.theme = active_theme
	_hud_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_panel.rotation = 0.0
	_hud_panel.custom_minimum_size = Vector2(396.0, 0.0)
	_hud_margin.add_child(_hud_panel)

	var col := VBoxContainer.new()
	col.name = "PerfTelemetryColumn"
	col.add_theme_constant_override(&"separation", 5)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.rotation = 0.0
	_hud_panel.add_child(col)

	# Row 1: Eyebrow Title + Semantic Budget Grade Pill
	var top_row := HBoxContainer.new()
	top_row.name = "PerfHeaderRow"
	top_row.add_theme_constant_override(&"separation", 8)
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.rotation = 0.0
	col.add_child(top_row)

	_header_lbl = Label.new()
	_header_lbl.name = "PerfHeaderLabel"
	_header_lbl.text = ScreenWords.w("screen.perf.header", {"seat": ScreenWords.seat(0)})
	_header_lbl.theme_type_variation = &"SectionLabel"
	_header_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_header_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_header_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_header_lbl.rotation = 0.0
	top_row.add_child(_header_lbl)

	_grade_pill = PanelContainer.new()
	_grade_pill.name = "BudgetGradePill"
	_grade_pill.size_flags_horizontal = Control.SIZE_SHRINK_END
	_grade_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_grade_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grade_pill.rotation = 0.0
	_grade_pill_sb = StyleBoxFlat.new()
	_grade_pill_sb.bg_color = Color.html("#15241a")
	_grade_pill_sb.border_color = COLOR_GRADE_GOLD
	_grade_pill_sb.set_border_width_all(1)
	_grade_pill_sb.set_corner_radius_all(2)
	_grade_pill_sb.content_margin_left = 8.0
	_grade_pill_sb.content_margin_right = 8.0
	_grade_pill_sb.content_margin_top = 2.0
	_grade_pill_sb.content_margin_bottom = 2.0
	_grade_pill.add_theme_stylebox_override(&"panel", _grade_pill_sb)
	top_row.add_child(_grade_pill)

	_grade_lbl = Label.new()
	_grade_lbl.name = "BudgetGradeLabel"
	_grade_lbl.text = GRADE_GOLD_60FPS
	_grade_lbl.theme_type_variation = &"SectionLabel"
	_grade_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grade_lbl.rotation = 0.0
	_grade_pill.add_child(_grade_lbl)

	# Row 2: Hero FPS & Frame-Time Summary
	_fps_lbl = Label.new()
	_fps_lbl.name = "PerfFpsLabel"
	_fps_lbl.text = "60.0 FPS  ·  avg 16.67 ms  ·  max 16.67 ms"
	_fps_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fps_lbl.rotation = 0.0
	col.add_child(_fps_lbl)

	# Row 3: Exact $i64 Microsecond Percentiles
	_pct_lbl = Label.new()
	_pct_lbl.name = "PerfPercentilesLabel"
	_pct_lbl.text = "p50 0.00 ms  ·  p95 0.00 ms  ·  p99 0.00 ms"
	_pct_lbl.theme_type_variation = &"SubtitleLabel"
	_pct_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pct_lbl.rotation = 0.0
	col.add_child(_pct_lbl)

	# Row 4: Live Obsidian-Recessed Frame-Time Sparkline (60 FPS & 30 FPS budget guides)
	var spark_frame := PanelContainer.new()
	spark_frame.name = "SparklineRecess"
	spark_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spark_frame.rotation = 0.0
	var sp_sb := StyleBoxFlat.new()
	sp_sb.bg_color = Color.html("#0f0c09")
	sp_sb.border_color = Color.html("#5f4a2a")
	sp_sb.set_border_width_all(1)
	sp_sb.set_corner_radius_all(2)
	sp_sb.content_margin_left = 4.0
	sp_sb.content_margin_right = 4.0
	sp_sb.content_margin_top = 4.0
	sp_sb.content_margin_bottom = 4.0
	spark_frame.add_theme_stylebox_override(&"panel", sp_sb)
	col.add_child(spark_frame)

	_sparkline = _PerfSparkline.new()
	_sparkline.name = "FrameTimeSparkline"
	_sparkline.custom_minimum_size = Vector2(316.0, 44.0)
	_sparkline.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sparkline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sparkline.rotation = 0.0
	spark_frame.add_child(_sparkline)

	var sep := HSeparator.new()
	sep.name = "TelemetryRule"
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sep.rotation = 0.0
	col.add_child(sep)

	# Row 5: Live Engine Resource Monitors
	_monitors_lbl = Label.new()
	_monitors_lbl.name = "PerfMonitorsLabel"
	_monitors_lbl.text = "Mem 0.0 MB · Orph 0 · Obj 0 · Draw 0 · Phys 0"
	_monitors_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_monitors_lbl.rotation = 0.0
	col.add_child(_monitors_lbl)

	# Row 6: Realm Context Tags
	_realm_lbl = Label.new()
	_realm_lbl.name = "PerfRealmLabel"
	_realm_lbl.text = "REALM: UNASSIGNED · CHUNKS 0 · PILLARS 0"
	_realm_lbl.theme_type_variation = &"SectionLabel"
	_realm_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_realm_lbl.rotation = 0.0
	col.add_child(_realm_lbl)

	_apply_theme_to_hud()
	_sync_hud_viewport_size()
	_sync_visibility()
	refresh_hud()
	return _hud_root


func apply_viewport_size(vp_size: Vector2) -> void:
	_sync_hud_viewport_size(vp_size)


func _sync_hud_viewport_size(vp_override: Vector2 = Vector2.ZERO) -> void:
	if not is_instance_valid(_hud_root):
		return
	var target_sz := vp_override
	if target_sz.x <= 0.0 or target_sz.y <= 0.0:
		var vp := get_viewport()
		if vp != null:
			var vr := vp.get_visible_rect().size
			if vr.x > 0.0 and vr.y > 0.0:
				target_sz = vr
	if target_sz.x <= 0.0 or target_sz.y <= 0.0:
		target_sz = Vector2(float(maxi(1280, int(round(float(_hud_viewport_h) * 16.0 / 9.0)))), float(_hud_viewport_h))
	_hud_root.position = Vector2.ZERO
	_hud_root.size = target_sz
	if is_instance_valid(_hud_margin):
		_hud_margin.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		_hud_margin.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		_hud_margin.grow_vertical = Control.GROW_DIRECTION_END


func _apply_theme_to_hud() -> void:
	if not _hud_built or not is_instance_valid(_hud_panel):
		return
	if active_theme == null:
		active_theme = SkinLib.build_theme("neutral", _hud_text_scale, _hud_viewport_h)
	_hud_root.theme = active_theme
	_hud_panel.theme = active_theme

	# Preserve authentic UiSkin 9-slice neutral frame with crisp >= 26px horizontal & 18px vertical breathing room
	var orig_sb := active_theme.get_stylebox(&"panel", &"PanelContainer")
	if orig_sb != null:
		var hud_sb := orig_sb.duplicate()
		hud_sb.content_margin_left = 26.0
		hud_sb.content_margin_right = 26.0
		hud_sb.content_margin_top = 18.0
		hud_sb.content_margin_bottom = 18.0
		_hud_panel.add_theme_stylebox_override(&"panel", hud_sb)

	var sc := clampf(_hud_text_scale, 0.75, 1.35)
	_header_lbl.add_theme_font_size_override(&"font_size", clampi(int(round(11.0 * sc)), 10, 16))
	_header_lbl.add_theme_color_override(&"font_color", COLOR_GOLD_TRIM)

	_grade_lbl.add_theme_font_size_override(&"font_size", clampi(int(round(10.0 * sc)), 10, 15))

	_fps_lbl.add_theme_font_size_override(&"font_size", clampi(int(round(15.0 * sc)), 13, 21))
	_fps_lbl.add_theme_color_override(&"font_color", COLOR_INK_PRIMARY)

	_pct_lbl.add_theme_font_size_override(&"font_size", clampi(int(round(14.0 * sc)), 12, 19))
	_pct_lbl.add_theme_color_override(&"font_color", COLOR_INK_MUTED)

	_monitors_lbl.add_theme_font_size_override(&"font_size", clampi(int(round(13.0 * sc)), 12, 18))
	_monitors_lbl.add_theme_color_override(&"font_color", COLOR_INK_PRIMARY)

	_realm_lbl.add_theme_font_size_override(&"font_size", clampi(int(round(10.0 * sc)), 10, 15))
	_realm_lbl.add_theme_color_override(&"font_color", COLOR_GOLD_TRIM)


func set_text_scale(text_scale: float, viewport_h: int = 900) -> void:
	_hud_text_scale = clampf(text_scale, 0.75, 1.50)
	_hud_viewport_h = clampi(viewport_h, 540, 2160)
	active_theme = SkinLib.build_theme("neutral", _hud_text_scale, _hud_viewport_h)
	if _hud_built:
		_apply_theme_to_hud()
		refresh_hud()


func refresh_hud() -> void:
	if not _hud_built or not is_instance_valid(_hud_panel):
		return
	var stats := get_slot_stats(active_slot)
	var mons := sample_performance_monitors()
	var grade := String(stats["budget_grade"])

	_header_lbl.text = ScreenWords.w("screen.perf.header", {"seat": ScreenWords.seat(active_slot)})
	_grade_lbl.text = grade

	var grade_col := COLOR_GRADE_GOLD
	var pill_bg := Color.html("#15241a")
	if grade == GRADE_SILVER_30FPS:
		grade_col = COLOR_GRADE_SILVER
		pill_bg = Color.html("#272011")
	elif grade == GRADE_WARN_SPIKE:
		grade_col = COLOR_GRADE_WARN
		pill_bg = Color.html("#2b1512")

	_grade_lbl.add_theme_color_override(&"font_color", grade_col)
	if _grade_pill_sb != null:
		_grade_pill_sb.bg_color = pill_bg
		_grade_pill_sb.border_color = grade_col

	if bool(stats["has_samples"]):
		_fps_lbl.text = "%.1f FPS  ·  avg %.2f ms  ·  max %.2f ms" % [
			float(stats["fps_avg"]),
			float(stats["avg_ms"]),
			float(stats["max_ms"]),
		]
		_pct_lbl.text = "p50 %.2f ms  ·  p95 %.2f ms  ·  p99 %.2f ms  (%d/%d)" % [
			float(stats["p50_ms"]),
			float(stats["p95_ms"]),
			float(stats["p99_ms"]),
			int(stats["sample_count"]),
			int(stats["window_capacity"]),
		]
	else:
		_fps_lbl.text = "Awaiting frame samples..."
		_pct_lbl.text = "p50 -- ms  ·  p95 -- ms  ·  p99 -- ms"

	_monitors_lbl.text = "Mem %.1f MB · Orph %d · Obj %d · Draw %d · Phys %d" % [
		float(mons["static_mem_mb"]),
		int(mons["orphan_nodes"]),
		int(mons["object_count"]),
		int(mons["draw_calls"]),
		int(mons["physics_3d_active"]),
	]

	var realm_up := String(stats["realm_id"]).replace("_", " ").to_upper()
	_realm_lbl.text = "%s · CHUNKS %d · PILLARS %d" % [
		realm_up,
		int(stats["chunk_count"]),
		int(stats["active_sim_pillars"]),
	]

	if is_instance_valid(_sparkline):
		_sparkline.set_samples(get_ordered_samples_us(active_slot))


func get_hud_root() -> Control:
	return _hud_root


func get_hud_panel() -> PanelContainer:
	return _hud_panel


## Audits the mounted HUD for uprightness (rotation == 0.0), WCAG >= 4.5:1 contrast across
## all ink & budget grade tokens, and zero clipping/overflow inside `viewport_size`.
func audit_hud_layout(viewport_size: Vector2 = Vector2.ZERO) -> Dictionary:
	var issues: Array[String] = []
	var upright_ok := true
	if is_instance_valid(_hud_root):
		upright_ok = _check_upright_recursive(_hud_root)
		if not upright_ok:
			issues.append("non-zero control rotation detected in HUD subtree")

	var ground_col: Color = active_spec.get("ground_color", Color.html("#16110c")) as Color
	var color_pairs := [
		["body_ink", COLOR_INK_PRIMARY, ground_col],
		["muted_ink", COLOR_INK_MUTED, ground_col],
		["gold_trim", COLOR_GOLD_TRIM, ground_col],
		["grade_gold", COLOR_GRADE_GOLD, Color.html("#15241a")],
		["grade_silver", COLOR_GRADE_SILVER, Color.html("#272011")],
		["grade_warn", COLOR_GRADE_WARN, Color.html("#2b1512")],
	]
	var min_contrast := 99.0
	var wcag_ok := true
	for pair: Array in color_pairs:
		var cr := SkinLib.contrast_ratio(pair[1] as Color, pair[2] as Color)
		min_contrast = minf(min_contrast, cr)
		if cr < MIN_WCAG_CONTRAST:
			wcag_ok = false
			issues.append("WCAG fail %s: %.2f:1 < %.1f:1" % [String(pair[0]), cr, MIN_WCAG_CONTRAST])

	var fits_vp := true
	var panel_rect := Rect2()
	var panel_min := Vector2.ZERO
	if is_instance_valid(_hud_panel):
		panel_rect = _hud_panel.get_global_rect()
		panel_min = _hud_panel.get_combined_minimum_size()
		if panel_rect.size.x + CLIP_EPSILON < panel_min.x or panel_rect.size.y + CLIP_EPSILON < panel_min.y:
			fits_vp = false
			issues.append("panel smaller than min size: size=%s min=%s" % [str(panel_rect.size), str(panel_min)])
		var vp_check := viewport_size
		if vp_check.x <= 0.0 or vp_check.y <= 0.0:
			var vp := get_viewport()
			if vp != null:
				vp_check = vp.get_visible_rect().size
		if vp_check.x > 0.0 and vp_check.y > 0.0:
			if (
				panel_rect.position.x < -CLIP_EPSILON
				or panel_rect.position.y < -CLIP_EPSILON
				or panel_rect.end.x > vp_check.x + CLIP_EPSILON
				or panel_rect.end.y > vp_check.y + CLIP_EPSILON
			):
				fits_vp = false
				issues.append("panel rect %s exceeds viewport %s" % [str(panel_rect), str(vp_check)])

	return {
		"ok": upright_ok and wcag_ok and fits_vp and issues.is_empty(),
		"upright_ok": upright_ok,
		"wcag_ok": wcag_ok,
		"min_contrast_ratio": min_contrast,
		"fits_viewport": fits_vp,
		"panel_rect": panel_rect,
		"panel_min_size": panel_min,
		"issues": issues,
	}


static func _check_upright_recursive(node: Node) -> bool:
	if node is Control and absf((node as Control).rotation) > ROTATION_EPSILON:
		return false
	for ch: Node in node.get_children():
		if not _check_upright_recursive(ch):
			return false
	return true


# ==============================================================================
# Lossless Deterministic $i64 State Export / Import & SHA-256 Digest
# ==============================================================================

## Exports deterministic telemetry state with lossless `$i64` microsecond encoding.
## ZERO `var_to_bytes`, ZERO `store_var`, ZERO `FileAccess` writes, ZERO volatile wall-clock monitors.
func export_state_dict() -> Dictionary:
	var slots_out: Dictionary = {}
	for sid: int in get_registered_slots():
		var st: Dictionary = _slots[sid] as Dictionary
		var ordered := get_ordered_samples_us(sid)
		var samples_tagged: Array = []
		for us: int in ordered:
			samples_tagged.append(RngLib.encode_json_safe(us, true))
		slots_out[str(sid)] = {
			"slot_id": sid,
			"hud_enabled": bool(st["hud_enabled"]),
			"window_capacity_i64": RngLib.encode_json_safe(int(st["window_capacity"]), true),
			"samples_us_i64": samples_tagged,
			"total_frames_i64": RngLib.encode_json_safe(int(st["total_frames"]), true),
			"total_us_i64": RngLib.encode_json_safe(int(st["total_us"]), true),
			"lifetime_min_us_i64": RngLib.encode_json_safe(int(st["lifetime_min_us"]), true),
			"lifetime_max_us_i64": RngLib.encode_json_safe(int(st["lifetime_max_us"]), true),
			"over_60fps_frames_i64": RngLib.encode_json_safe(int(st["over_60fps_frames"]), true),
			"over_30fps_frames_i64": RngLib.encode_json_safe(int(st["over_30fps_frames"]), true),
			"spike_frames_i64": RngLib.encode_json_safe(int(st["spike_frames"]), true),
			"last_grade": String(st["last_grade"]),
			"realm_id": String(st["realm_id"]),
			"chunk_count": int(st["chunk_count"]),
			"active_sim_pillars": int(st["active_sim_pillars"]),
		}

	var raw_payload := {
		"schema_format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"active_slot": active_slot,
		"window_capacity_i64": RngLib.encode_json_safe(window_capacity, true),
		"suppressed_reasons": Array(get_suppression_reasons()),
		"slots": slots_out,
	}
	var encoded: Variant = RngLib.encode_json_safe(raw_payload, false)
	var out: Dictionary = (encoded as Dictionary) if encoded is Dictionary else raw_payload
	out["state_digest"] = RngLib.hash_variant(out)
	return out


static func _decode_i64_field(v: Variant, fallback: int = 0) -> Dictionary:
	if v == null:
		return {"ok": true, "value": fallback, "error": ""}
	if v is int:
		return {"ok": true, "value": int(v), "error": ""}
	if v is Dictionary:
		var dv: Dictionary = v as Dictionary
		if dv.size() == 1 and dv.has(RngLib.I64_TAG):
			return RngLib.from_hex64(dv[RngLib.I64_TAG], true)
		return {"ok": false, "value": fallback, "error": "malformed $i64 object"}
	return {"ok": false, "value": fallback, "error": "expected int or $i64 object"}


## Losslessly restores per-slot `$i64` ring buffers, counters, toggles, tags & suppression state.
## Accepts either raw `export_state_dict()` (tagged `$i64` dicts) OR already-decoded `parse_json_safe()` dicts.
func import_state_dict(state: Variant) -> Dictionary:
	if not (state is Dictionary):
		return {"ok": false, "error": "state must be a Dictionary"}
	var d: Dictionary = state as Dictionary
	if String(d.get("schema_format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "unexpected schema_format '%s'" % String(d.get("schema_format", ""))}
	if int(d.get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "error": "unexpected schema_version %s" % str(d.get("schema_version", 0))}

	var cap_dec := _decode_i64_field(d.get("window_capacity_i64", DEFAULT_WINDOW_CAPACITY), DEFAULT_WINDOW_CAPACITY)
	if not bool(cap_dec["ok"]):
		return {"ok": false, "error": "invalid window_capacity_i64: %s" % String(cap_dec["error"])}
	var next_window_cap := clampi(int(cap_dec["value"]), MIN_WINDOW_CAPACITY, MAX_WINDOW_CAPACITY)

	var req_active: int = int(d.get("active_slot", 0))
	var next_active_slot := req_active if is_valid_slot(req_active) else 0

	var next_suppressed: Dictionary = {}
	var sup_v: Variant = d.get("suppressed_reasons", [])
	if sup_v is Array:
		for r_v: Variant in (sup_v as Array):
			var rs := String(r_v).strip_edges()
			if rs != "":
				next_suppressed[StringName(rs)] = true

	var next_slots: Dictionary = {}
	var slots_v: Variant = d.get("slots", {})
	if slots_v is Dictionary:
		var keys := (slots_v as Dictionary).keys()
		keys.sort()
		for k_v: Variant in keys:
			var item_v: Variant = (slots_v as Dictionary)[k_v]
			if not (item_v is Dictionary):
				continue
			var sd: Dictionary = item_v as Dictionary
			var sid: int = int(sd.get("slot_id", int(String(k_v))))
			if not is_valid_slot(sid):
				continue
			var s_cap_dec := _decode_i64_field(sd.get("window_capacity_i64", next_window_cap), next_window_cap)
			if not bool(s_cap_dec["ok"]):
				return {"ok": false, "error": "slot %d window_capacity_i64 invalid: %s" % [sid, String(s_cap_dec["error"])]}
			var cap: int = clampi(int(s_cap_dec["value"]), MIN_WINDOW_CAPACITY, MAX_WINDOW_CAPACITY)
			var buf := PackedInt64Array()
			buf.resize(cap)
			buf.fill(0)
			var samples_v: Variant = sd.get("samples_us_i64", [])
			var loaded_n := 0
			if samples_v is Array:
				var arr: Array = samples_v as Array
				var take_n := mini(arr.size(), cap)
				var start_i := arr.size() - take_n
				for i in take_n:
					var sv_dec := _decode_i64_field(arr[start_i + i], 0)
					if not bool(sv_dec["ok"]):
						return {"ok": false, "error": "slot %d sample[%d] invalid: %s" % [sid, i, String(sv_dec["error"])]}
					var v_us := int(sv_dec["value"])
					if v_us > 0:
						buf[loaded_n] = v_us
						loaded_n += 1

			var tf_dec := _decode_i64_field(sd.get("total_frames_i64", loaded_n), loaded_n)
			var tu_dec := _decode_i64_field(sd.get("total_us_i64", 0), 0)
			var lmin_dec := _decode_i64_field(sd.get("lifetime_min_us_i64", 0), 0)
			var lmax_dec := _decode_i64_field(sd.get("lifetime_max_us_i64", 0), 0)
			var o60_dec := _decode_i64_field(sd.get("over_60fps_frames_i64", 0), 0)
			var o30_dec := _decode_i64_field(sd.get("over_30fps_frames_i64", 0), 0)
			var spk_dec := _decode_i64_field(sd.get("spike_frames_i64", 0), 0)
			for dec_check: Dictionary in [tf_dec, tu_dec, lmin_dec, lmax_dec, o60_dec, o30_dec, spk_dec]:
				if not bool(dec_check["ok"]):
					return {"ok": false, "error": "slot %d counter invalid: %s" % [sid, String(dec_check["error"])]}

			var stats := analyze_samples_us(buf.slice(0, loaded_n))
			next_slots[sid] = {
				"slot_id": sid,
				"hud_enabled": bool(sd.get("hud_enabled", true)),
				"window_capacity": cap,
				"samples_us": buf,
				"write_head": loaded_n % cap,
				"sample_count": loaded_n,
				"total_frames": maxi(loaded_n, int(tf_dec["value"])),
				"total_us": maxi(0, int(tu_dec["value"])),
				"lifetime_min_us": maxi(0, int(lmin_dec["value"])),
				"lifetime_max_us": maxi(0, int(lmax_dec["value"])),
				"over_60fps_frames": maxi(0, int(o60_dec["value"])),
				"over_30fps_frames": maxi(0, int(o30_dec["value"])),
				"spike_frames": maxi(0, int(spk_dec["value"])),
				"last_grade": String(sd.get("last_grade", String(stats["budget_grade"]))),
				"realm_id": String(sd.get("realm_id", "unassigned")),
				"chunk_count": maxi(0, int(sd.get("chunk_count", 0))),
				"active_sim_pillars": maxi(0, int(sd.get("active_sim_pillars", 0))),
			}

	window_capacity = next_window_cap
	active_slot = next_active_slot
	_suppressed_reasons = next_suppressed
	_slots = next_slots
	ensure_slot(active_slot, true)
	_sync_visibility()
	refresh_hud()
	return {
		"ok": true,
		"slot_count": _slots.size(),
		"active_slot": active_slot,
		"state_digest": state_digest(),
	}


func state_digest() -> String:
	return String(export_state_dict().get("state_digest", ""))


## Releases owned UI subtree cleanly with zero orphan nodes.
func teardown() -> void:
	_suppressed_reasons.clear()
	_last_tick_us = 0
	_render_time_enabled = false
	if is_instance_valid(_hud_root):
		if _hud_root.get_parent() == self:
			remove_child(_hud_root)
		_hud_root.free()
	_hud_root = null
	_hud_margin = null
	_hud_panel = null
	_header_lbl = null
	_grade_pill = null
	_grade_pill_sb = null
	_grade_lbl = null
	_fps_lbl = null
	_pct_lbl = null
	_sparkline = null
	_monitors_lbl = null
	_realm_lbl = null
	_hud_built = false
	active_theme = null
	active_spec = {}


# ==============================================================================
# Internal Lightweight Obsidian-and-Gold Frame-Time Sparkline Control
# ==============================================================================

class _PerfSparkline extends Control:
	var _samples_us: PackedInt64Array = PackedInt64Array()
	var _max_scale_us: int = 40000

	func set_samples(samples_us: PackedInt64Array) -> void:
		_samples_us = samples_us.duplicate()
		var peak := 36000
		for v: int in _samples_us:
			if v > peak:
				peak = mini(v + 4000, 100000)
		_max_scale_us = peak
		queue_redraw()

	func _draw() -> void:
		var sz := size
		if sz.x <= 2.0 or sz.y <= 2.0:
			return
		var pad_y := 2.0
		var usable_h := maxf(4.0, sz.y - pad_y * 2.0)

		# Subtle 60 FPS (16.667ms) emerald guide & 30 FPS (33.333ms) gold guide
		var y60 := sz.y - pad_y - clampf(float(BUDGET_60FPS_US) / float(_max_scale_us), 0.0, 1.0) * usable_h
		var y30 := sz.y - pad_y - clampf(float(BUDGET_30FPS_US) / float(_max_scale_us), 0.0, 1.0) * usable_h
		draw_line(Vector2(0.0, y60), Vector2(sz.x, y60), Color(0.494, 0.878, 0.596, 0.35), 1.0)
		draw_line(Vector2(0.0, y30), Vector2(sz.x, y30), Color(0.941, 0.792, 0.439, 0.35), 1.0)

		var n := _samples_us.size()
		if n <= 0:
			return
		var bar_w := maxf(1.5, sz.x / float(maxi(n, 40)))
		var start_x := sz.x - bar_w * float(n)
		for i in n:
			var v := _samples_us[i]
			var frac := clampf(float(v) / float(_max_scale_us), 0.04, 1.0)
			var h := frac * usable_h
			var col := COLOR_GRADE_GOLD
			if v >= SPIKE_THRESHOLD_US:
				col = COLOR_GRADE_WARN
			elif v > BUDGET_30FPS_US:
				col = Color.html("#e89c54")
			elif v > BUDGET_60FPS_US:
				col = COLOR_GRADE_SILVER
			var rx := start_x + float(i) * bar_w
			draw_rect(Rect2(rx, sz.y - pad_y - h, maxf(1.0, bar_w - 0.8), h), col, true)
