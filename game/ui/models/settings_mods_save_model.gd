class_name SettingsModsSaveModel
extends SessionCardsModel
## Headless Settings, Input Rebinding, Mod Packs, Saves & Telemetry Panel Model.
##
## Binds duck-typed to `ValleySession` (`ensure_prefs_store`, `ensure_input_binder`,
## `ensure_autosave_manager`, `telemetry`) or standalone stores with lazy fallback, enforcing:
##   - Strictly per-`player_slot` client preferences (38 per-player + 6 host-only across 7 groups).
##   - Host-only CVD `blocked` guards for host save-policy prefs, mod manifest writes, and host saves.
##   - All 133 `InputBinder` actions + 6 toggleable hold actions + same-context conflict detection.
##   - Safe read-only mod pack inspection (`DataPacks` + `DataPackScan`), pack conflict surfacing,
##     content fingerprint, `restart_required` tracking, and atomic `enabled.json` manifest writing.
##   - `AutosaveManager` slot inspection (manual/quick/auto/exit/ironman) + opt-in `BalanceTelemetryLog`.
##
## MULTIPLAYER_READY: strictly per `player_slot`; zero Nodes, zero Controls, zero singletons, zero raw RNG.

const FORMAT := "realm-settings-mods-save-model/1"

const _TAB_PREF_KEYS := {
	"audio": "settings.tab_audio",
	"input": "settings.tab_controls",
	"camera": "settings_panel.tab.camera",
	"display": "settings.tab_display",
	"accessibility": "settings.tab_accessibility",
	"gameplay": "settings.tab_gameplay",
	"save": "settings.tab_save_host",
}

const _PREF_EXISTING_LABELS := {
	"audio.master_volume": "settings.audio_master",
	"audio.music_volume": "settings.audio_music",
	"audio.sfx_volume": "settings.audio_sfx",
	"audio.voice_volume": "settings.audio_voice",
	"audio.ambience_volume": "settings.audio_ambience",
	"audio.passing_voices": "settings.voices_in_passing",
	"input.mouse_sensitivity": "settings.input_sensitivity",
	"input.invert_y": "settings.input_invert_y",
	"input.gamepad_deadzone": "settings.input_deadzone",
	"camera.perspective": "settings.camera_perspective",
	"display.window_mode": "settings.display_window_mode",
	"accessibility.motion_reduction": "settings.access_motion_reduction",
	"accessibility.subtitles": "settings.access_subtitles",
	"accessibility.bark_captions": "settings.access_bark_captions",
	"accessibility.caption_speaker_names": "settings.access_speaker_names",
	"accessibility.colour_blind_cues": "settings.access_colour_blind",
	"gameplay.combat_style": "settings.gameplay_combat_style",
	"gameplay.gore": "settings.gameplay_gore",
}

var is_host: bool = true

var _mods_dir_override: String = ""
var _prefs_override: ClientPrefsStore = null
var _binder_override: InputBinder = null
var _autosave_override: AutosaveManager = null
var _telemetry_override: BalanceTelemetryLog = null
var _game_session_override: GameSession = null
var _world_id_override: String = ""

var _prefs_fallback: ClientPrefsStore = null
var _binder_fallback: InputBinder = null
var _autosave_fallback: AutosaveManager = null
var _telemetry_fallback: BalanceTelemetryLog = null

var _pack_spec_cache: DataPackSpec = null
var _staged_initialized: bool = false
var _staged_enabled_ids: Array[String] = []
var _disk_enabled_ids: Array[String] = []
var _manifest_dirty: bool = false
var _restart_required: bool = false


func _init(
	p_session: Object,
	p_slot: int = 0,
	p_strings: UiStrings = null,
	p_is_host: bool = true,
	p_mods_dir: String = ""
) -> void:
	super(p_session, p_slot, p_strings)
	is_host = p_is_host
	_mods_dir_override = p_mods_dir.strip_edges()


## Optional standalone backend binder for isolated tests or menu screens without a ValleySession.
func bind_backends(
	p_prefs: ClientPrefsStore = null,
	p_binder: InputBinder = null,
	p_autosave: AutosaveManager = null,
	p_telemetry: BalanceTelemetryLog = null,
	p_game_session: GameSession = null,
	p_world_id: String = ""
) -> void:
	_prefs_override = p_prefs
	_binder_override = p_binder
	_autosave_override = p_autosave
	_telemetry_override = p_telemetry
	_game_session_override = p_game_session
	if p_world_id.strip_edges() != "":
		_world_id_override = p_world_id.strip_edges()


func set_host_role(p_is_host: bool) -> void:
	is_host = p_is_host
	var am := _autosave()
	if am != null:
		am.is_host = is_host


func set_mods_dir(p_mods_dir: String) -> void:
	_mods_dir_override = p_mods_dir.strip_edges()
	_staged_initialized = false
	_manifest_dirty = false


func _call_ensure(method_name: StringName) -> Variant:
	if session == null or not session.has_method(method_name):
		return null
	var argc := -1
	for m: Dictionary in session.get_method_list():
		if String(m.get("name", "")) == String(method_name):
			argc = (m.get("args", []) as Array).size()
			break
	if argc == 0:
		return session.call(method_name)
	return session.call(method_name, player_slot)


func _prefs() -> ClientPrefsStore:
	if _prefs_override != null:
		return _prefs_override
	if session is ClientPrefsStore:
		return session as ClientPrefsStore
	if session != null:
		var ensured: Variant = _call_ensure(&"ensure_prefs_store")
		if ensured is ClientPrefsStore:
			return ensured as ClientPrefsStore
		for prop: StringName in [&"prefs_store", &"client_prefs", &"prefs"]:
			var pv: Variant = session.get(prop)
			if pv is ClientPrefsStore:
				return pv as ClientPrefsStore
	if _prefs_fallback == null:
		_prefs_fallback = ClientPrefsStore.new(true)
	return _prefs_fallback


func _binder() -> InputBinder:
	if _binder_override != null:
		return _binder_override
	if session is InputBinder:
		return session as InputBinder
	if session != null:
		var ensured: Variant = _call_ensure(&"ensure_input_binder")
		if ensured is InputBinder:
			return ensured as InputBinder
		for prop: StringName in [&"input_binder", &"binder"]:
			var pv: Variant = session.get(prop)
			if pv is InputBinder:
				return pv as InputBinder
	if _binder_fallback == null:
		_binder_fallback = InputBinder.new(true)
	return _binder_fallback


func _autosave() -> AutosaveManager:
	if _autosave_override != null:
		return _autosave_override
	if session is AutosaveManager:
		return session as AutosaveManager
	if session != null:
		var ensured: Variant = _call_ensure(&"ensure_autosave_manager")
		if ensured is AutosaveManager:
			return ensured as AutosaveManager
		for prop: StringName in [&"autosave_manager", &"autosave"]:
			var pv: Variant = session.get(prop)
			if pv is AutosaveManager:
				return pv as AutosaveManager
	if _autosave_fallback == null:
		_autosave_fallback = AutosaveManager.new(_prefs(), AutosaveManager.DEFAULT_SAVES_ROOT, is_host)
	return _autosave_fallback


func _telemetry() -> BalanceTelemetryLog:
	if _telemetry_override != null:
		return _telemetry_override
	if session is BalanceTelemetryLog:
		return session as BalanceTelemetryLog
	if session != null:
		var ensured: Variant = _call_ensure(&"ensure_telemetry")
		if ensured is BalanceTelemetryLog:
			return ensured as BalanceTelemetryLog
		for prop: StringName in [&"telemetry", &"balance_telemetry"]:
			var pv: Variant = session.get(prop)
			if pv is BalanceTelemetryLog:
				return pv as BalanceTelemetryLog
	if _telemetry_fallback == null:
		_telemetry_fallback = BalanceTelemetryLog.new(false)
	return _telemetry_fallback


func _game_session() -> GameSession:
	if _game_session_override != null:
		return _game_session_override
	if session is GameSession:
		return session as GameSession
	if session != null:
		for prop: StringName in [&"game_session", &"save_session"]:
			var pv: Variant = session.get(prop)
			if pv is GameSession:
				return pv as GameSession
	return null


func _world_id() -> String:
	if _world_id_override != "":
		return _world_id_override
	var gs := _game_session()
	if gs != null and gs.world_id.strip_edges() != "":
		return gs.world_id.strip_edges()
	if session != null:
		var wid: Variant = session.get(&"world_id")
		if wid is String and String(wid).strip_edges() != "":
			return String(wid).strip_edges()
	return "valley"


func _active_locale() -> String:
	if session != null:
		var br: Variant = session.get(&"l10n_bridge")
		if br != null and br.has_method(&"get_slot_locale"):
			return String(br.call(&"get_slot_locale", player_slot))
	if strings != null and strings.active_locale.strip_edges() != "":
		return strings.active_locale
	return "en"


func _mods_dir() -> String:
	return _mods_dir_override if _mods_dir_override != "" else DataPacks.mods_dir()


func _pack_spec() -> DataPackSpec:
	if _pack_spec_cache == null:
		var doc: Variant = DataRoot.load_core_json(DataPackSpec.SPEC_REL)
		if doc is Dictionary:
			_pack_spec_cache = DataPackSpec.from_doc(doc)
	return _pack_spec_cache


func _loaded_pack_ids() -> Array[String]:
	var ids: Array[String] = []
	for layer_v: Variant in DataPacks.layers():
		if not (layer_v is Dictionary):
			continue
		var layer := layer_v as Dictionary
		if String(layer.get("kind", "")) == "pack":
			var lid := String(layer.get("id", ""))
			if lid.begins_with("pack:"):
				lid = lid.substr(5)
			if lid != "" and not (lid in ids):
				ids.append(lid)
	ids.sort()
	return ids


func _sync_staged_from_disk(force: bool = false) -> void:
	if _staged_initialized and not force:
		return
	var spec := _pack_spec()
	var mdir := _mods_dir()
	var read_ids: Array[String] = []
	if spec != null and mdir != "":
		var got := DataPackScan.read_enabled(mdir, spec)
		for v: Variant in (got.get("enabled", []) as Array):
			var pid := String(v).strip_edges()
			if pid != "" and not (pid in read_ids):
				read_ids.append(pid)
	read_ids.sort()
	_disk_enabled_ids = read_ids.duplicate()
	_staged_enabled_ids = read_ids.duplicate()
	_staged_initialized = true
	_manifest_dirty = false
	_recompute_restart_required()


func _recompute_restart_required() -> void:
	var loaded := _loaded_pack_ids()
	var target := _staged_enabled_ids.duplicate()
	target.sort()
	_restart_required = _manifest_dirty or (target != loaded)


func _key_or_title(prefix: String, raw_id: String) -> String:
	var clean := raw_id.strip_edges().to_lower()
	var k := "%s.%s" % [prefix, clean]
	if clean != "" and strings.has_key(k):
		return t(k)
	return clean.replace("_", " ").capitalize()


func _pref_label(key: String) -> String:
	if _PREF_EXISTING_LABELS.has(key):
		var ek := String(_PREF_EXISTING_LABELS[key])
		if strings.has_key(ek):
			return t(ek)
	var pk := "settings_panel.pref.%s" % key
	if strings.has_key(pk):
		return t(pk)
	return key.replace(".", " — ").replace("_", " ").capitalize()


func _format_pref_value(pd: Dictionary, val: Variant) -> String:
	var ptype := String(pd.get("type", ""))
	var unit := String(pd.get("unit", ""))
	if ptype == "bool":
		return t("settings_panel.val.on") if bool(val) else t("settings_panel.val.off")
	if ptype == "enum":
		return _key_or_title("settings_panel.opt", String(val))
	if ptype == "int":
		var iv := int(val)
		if unit != "":
			return t("settings_panel.val.with_unit", {"value": iv, "unit": unit})
		return str(iv)
	if ptype == "float":
		var fv := float(val)
		if unit == "gain":
			return t("settings.percent_value", {"pct": int(round(fv * 100.0))})
		if unit == "x":
			return t("settings_panel.val.multiplier", {"value": "%.2f" % fv})
		if unit == "deg":
			return t("settings_panel.val.degrees", {"value": int(round(fv))})
		if unit != "":
			return t("settings_panel.val.with_unit", {"value": "%.2f" % fv, "unit": unit})
		return "%.2f" % fv
	return str(val)


func _is_pref_default(pd: Dictionary, val: Variant) -> bool:
	var def_v: Variant = pd.get("default", null)
	var ptype := String(pd.get("type", ""))
	if ptype == "float":
		return absf(float(val) - float(def_v)) <= 0.0005
	if ptype == "int":
		return int(val) == int(def_v)
	if ptype == "bool":
		return bool(val) == bool(def_v)
	return String(val) == String(def_v)


func _tab_title(tab_id: String) -> String:
	if _TAB_PREF_KEYS.has(tab_id):
		var k := String(_TAB_PREF_KEYS[tab_id])
		if strings.has_key(k):
			return t(k)
	var tk := "settings_panel.tab.%s" % tab_id
	if strings.has_key(tk):
		return t(tk)
	return tab_id.replace("_", " ").capitalize()


func _scan_mod_directory() -> Dictionary:
	_sync_staged_from_disk(false)
	var spec := _pack_spec()
	var mdir := _mods_dir()
	var packs: Array[Dictionary] = []
	var seen_ids := {}
	var invalid_count := 0

	if spec != null and mdir != "":
		var da := DirAccess.open(mdir)
		if da != null:
			var dirs: Array = Array(da.get_directories())
			dirs.sort()
			for d_v: Variant in dirs:
				var dname := String(d_v)
				if dname.begins_with("."):
					continue
				var info := DataPackScan.scan_pack(mdir.path_join(dname), spec)
				seen_ids[info.id] = true
				if not info.ok:
					invalid_count += 1
				packs.append({
					"id": info.id,
					"name": String(info.manifest.get("name", info.id)),
					"version": info.version,
					"priority": info.priority,
					"ok": info.ok,
					"missing_folder": false,
					"file_count": info.files.size(),
					"wide_country": DataPacks.wide_country(info.files),
					"themes": info.themes.duplicate(),
					"errors": info.errors.duplicate(),
					"warnings": info.warnings.duplicate(),
					"rejected": info.rejected.duplicate(),
					"ignored": info.ignored.duplicate(),
				})

	for pid: String in _staged_enabled_ids:
		if not seen_ids.has(pid):
			invalid_count += 1
			packs.append({
				"id": pid,
				"name": pid,
				"version": "",
				"priority": 0,
				"ok": false,
				"missing_folder": true,
				"file_count": 0,
				"themes": [],
				"errors": [t("settings_panel.mods.missing_folder")],
				"warnings": [],
				"rejected": [],
				"ignored": [],
			})

	packs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var pa := int(a.get("priority", 0))
		var pb := int(b.get("priority", 0))
		if pa != pb:
			return pa < pb
		return String(a.get("id", "")) < String(b.get("id", ""))
	)
	return {"packs": packs, "invalid_count": invalid_count}


# ------------------------------------------------------------------ cards

func summary_card() -> Dictionary:
	var pr := _prefs()
	var bn := _binder()
	var am := _autosave()
	var tm := _telemetry()
	var scan := _scan_mod_directory()
	var rep := DataPacks.report()
	var clash_count := int(rep.get("conflicts", 0))
	var fp := DataPacks.fingerprint()
	var wid := _world_id()
	var saves := am.list_world_saves(wid) if am != null else []
	var gq_name := GraphicsQuality.get_current_preset_name()
	var loc := _active_locale()
	var invalid_packs := int(scan.get("invalid_count", 0))

	var lines: Array = [
		t("settings_panel.summary.prefs_line", {
			"total": pr.pref_count(),
			"player": pr.per_player_count(),
			"host": pr.host_count(),
		}),
		t("settings_panel.summary.input_line", {
			"actions": bn.action_count(),
			"toggles": bn.toggleable_hold_actions.size(),
		}),
		t("settings_panel.summary.runtime_line", {
			"quality": gq_name,
			"locale": loc,
			"role": t("settings.scope_host") if is_host else t("settings.scope_you"),
		}),
		t("settings_panel.summary.mods_line", {
			"enabled": _staged_enabled_ids.size(),
			"conflicts": clash_count,
			"fingerprint": fp.substr(0, 12) if fp.length() > 12 else fp,
		}),
		t("settings_panel.summary.saves_telemetry_line", {
			"saves": tp("settings_panel.count.save", saves.size()),
			"telemetry": t("settings_panel.telemetry.opted_in") if (tm != null and tm.enabled) else t("settings_panel.telemetry.opted_out"),
		}),
	]
	if _restart_required:
		lines.append(t("settings_panel.mods.restart_required_line"))

	var badge := status("ready", "settings_panel.status.ready")
	if clash_count > 0 or invalid_packs > 0:
		badge = status("warning", "settings_panel.status.attention")
	elif _restart_required:
		badge = status("caution", "settings_panel.status.restart_needed")

	var cd := card("settings.summary", t("settings.title"), lines, badge, true)
	cd["is_host"] = is_host
	cd["pref_count"] = pr.pref_count()
	cd["per_player_pref_count"] = pr.per_player_count()
	cd["host_pref_count"] = pr.host_count()
	cd["action_count"] = bn.action_count()
	cd["toggleable_action_count"] = bn.toggleable_hold_actions.size()
	cd["graphics_preset"] = gq_name
	cd["active_locale"] = loc
	cd["pack_fingerprint"] = fp
	cd["enabled_pack_count"] = _staged_enabled_ids.size()
	cd["mod_conflict_count"] = clash_count
	cd["invalid_pack_count"] = invalid_packs
	cd["restart_required"] = _restart_required
	cd["manifest_dirty"] = _manifest_dirty
	cd["telemetry_enabled"] = tm != null and tm.enabled
	cd["save_count"] = saves.size()
	return cd


func tab_cards() -> Array:
	var out: Array = []
	var pr := _prefs()
	var bn := _binder()
	var am := _autosave()
	var tm := _telemetry()

	for g: Dictionary in pr.groups_ordered:
		var gid := String(g.get("id", ""))
		var pcount := pr.prefs_in_group(gid).size()
		var host_only := gid == "save"
		var locked := host_only and not is_host
		var lines: Array = [
			tp("settings_panel.count.setting", pcount),
			t("settings.scope_host") if host_only else t("settings.scope_you"),
		]
		var badge := status("blocked", "settings_panel.status.host_locked") if locked else status("ready", "settings_panel.status.ready")
		var cd := card(
			"settings.tab.%s" % gid,
			_tab_title(gid),
			lines,
			badge,
			not locked,
			t("settings.host_readonly") if locked else ""
		)
		cd["tab_id"] = gid
		cd["kind"] = "prefs"
		cd["item_count"] = pcount
		cd["host_only"] = host_only
		out.append(cd)

	# Controls keybindings tab
	var bind_cd := card(
		"settings.tab.bindings",
		_tab_title("bindings"),
		[
			tp("settings_panel.count.binding", bn.action_count()),
			t("settings_panel.tab.toggles_line", {"count": bn.toggleable_hold_actions.size()}),
		],
		status("ready", "settings_panel.status.ready"),
		true
	)
	bind_cd["tab_id"] = "bindings"
	bind_cd["kind"] = "bindings"
	bind_cd["item_count"] = bn.action_count()
	bind_cd["host_only"] = false
	out.append(bind_cd)

	# Mod packs tab
	var scan := _scan_mod_directory()
	var pack_total := (scan.get("packs", []) as Array).size()
	var mods_locked := not is_host
	var mods_badge := status("blocked", "settings_panel.status.host_locked") if mods_locked else (
		status("caution", "settings_panel.status.restart_needed") if _restart_required else status("ready", "settings_panel.status.ready")
	)
	var mods_cd := card(
		"settings.tab.mods",
		_tab_title("mods"),
		[
			tp("settings_panel.count.pack", pack_total),
			t("settings_panel.mods.enabled_count_line", {"enabled": _staged_enabled_ids.size()}),
		],
		mods_badge,
		not mods_locked,
		t("settings.host_readonly") if mods_locked else ""
	)
	mods_cd["tab_id"] = "mods"
	mods_cd["kind"] = "mods"
	mods_cd["item_count"] = pack_total
	mods_cd["host_only"] = true
	out.append(mods_cd)

	# Saves tab
	var saves := am.list_world_saves(_world_id()) if am != null else []
	var saves_cd := card(
		"settings.tab.saves",
		_tab_title("saves"),
		[
			tp("settings_panel.count.save", saves.size()),
			t("settings.scope_host"),
		],
		status("blocked", "settings_panel.status.host_locked") if not is_host else status("ready", "settings_panel.status.ready"),
		is_host,
		"" if is_host else t("settings.host_readonly")
	)
	saves_cd["tab_id"] = "saves"
	saves_cd["kind"] = "saves"
	saves_cd["item_count"] = saves.size()
	saves_cd["host_only"] = true
	out.append(saves_cd)

	# Telemetry tab
	var tel_on := tm != null and tm.enabled
	var tel_cd := card(
		"settings.tab.telemetry",
		_tab_title("telemetry"),
		[
			t("settings_panel.telemetry.opted_in") if tel_on else t("settings_panel.telemetry.opted_out"),
			tp("settings_panel.count.event", tm.event_count() if tm != null else 0),
		],
		status("active", "settings_panel.telemetry.opted_in") if tel_on else status("idle", "settings_panel.telemetry.opted_out"),
		true
	)
	tel_cd["tab_id"] = "telemetry"
	tel_cd["kind"] = "telemetry"
	tel_cd["item_count"] = tm.event_count() if tm != null else 0
	tel_cd["host_only"] = false
	out.append(tel_cd)

	return out


func pref_cards(group_id: String = "") -> Array:
	var out: Array = []
	var pr := _prefs()
	var gf := group_id.strip_edges().to_lower()

	for pd: Dictionary in pr.prefs_ordered:
		var grp := String(pd.get("group", ""))
		if gf != "" and grp != gf:
			continue
		var key := String(pd.get("key", ""))
		var scope := String(pd.get("scope", "per_player"))
		var ptype := String(pd.get("type", ""))
		var val: Variant = pr.get_pref(player_slot, key)
		var is_def := _is_pref_default(pd, val)
		var read_only := (scope == "host") and not is_host

		var lines: Array = [
			t("settings_panel.pref.value_line", {
				"value": _format_pref_value(pd, val),
				"scope": t("settings.scope_host") if scope == "host" else t("settings.scope_you"),
			}),
		]
		if pd.get("range") is Array and (pd["range"] as Array).size() == 2:
			var rng: Array = pd["range"]
			lines.append(t("settings_panel.pref.range_line", {
				"min": rng[0],
				"max": rng[1],
				"default": _format_pref_value(pd, pd.get("default", "")),
			}))
		elif pd.get("values") is Array and not (pd["values"] as Array).is_empty():
			var opt_labels: Array[String] = []
			for ov: Variant in (pd["values"] as Array):
				opt_labels.append(_key_or_title("settings_panel.opt", String(ov)))
			lines.append(t("settings_panel.pref.options_line", {"options": ", ".join(opt_labels)}))
		if read_only:
			lines.append(t("settings.host_readonly"))

		var badge := status("ready", "settings_panel.status.default")
		if read_only:
			badge = status("blocked", "settings_panel.status.host_locked")
		elif not is_def:
			badge = status("active", "settings_panel.status.customized")
		elif scope == "host":
			badge = status("info", "settings_panel.status.host_policy")

		var cd := card(
			"settings.pref.%s" % key,
			_pref_label(key),
			lines,
			badge,
			not read_only,
			t("settings.host_readonly") if read_only else ""
		)
		cd["key"] = key
		cd["group"] = grp
		cd["scope"] = scope
		cd["type"] = ptype
		cd["value"] = val
		cd["default"] = pd.get("default", null)
		cd["is_default"] = is_def
		cd["read_only"] = read_only
		cd["unit"] = String(pd.get("unit", ""))
		cd["range"] = (pd.get("range", []) as Array).duplicate() if pd.get("range") is Array else []
		cd["step"] = pd.get("step", null)
		cd["values"] = (pd.get("values", []) as Array).duplicate() if pd.get("values") is Array else []
		cd["action_id"] = String(pd.get("action_id", ""))
		out.append(cd)
	return out


const _DevGateT := preload("res://core/dev_gate.gd")


func binding_cards(group_id: String = "") -> Array:
	var out: Array = []
	var bn := _binder()
	var gf := group_id.strip_edges().to_lower()

	for rec: Dictionary in bn.actions_ordered:
		var grp := String(rec.get("group", ""))
		var aid := String(rec.get("id", ""))
		# Developer keys are not the player's: a release build lists none of them, a debug build lists them all.
		if grp == "debug" and not _DevGateT.dev_tools_enabled():
			continue
		if gf != "" and grp != gf:
			continue
		var label := String(rec.get("label", aid)).strip_edges()
		if label == "":
			label = aid.replace("_", " ").capitalize()
		var remappable := bool(rec.get("remappable", true))
		var eff := bn.get_effective_binding(player_slot, aid)
		var eff_keys: Array = eff.get("keys", []) if eff.get("keys") is Array else []
		var def_keys: Array = rec.get("default_keys", []) if rec.get("default_keys") is Array else []
		var eff_gp: Variant = eff.get("gamepad", null)
		var def_gp: Variant = rec.get("gamepad", null)
		var disp := bn.get_binding_display(player_slot, aid)
		var toggleable := aid in bn.toggleable_hold_actions
		var toggle_on := bn.is_toggle_mode(player_slot, aid) if toggleable else false
		var key_clash := bn.find_key_conflict(player_slot, aid, eff_keys)
		var gp_clash := bn.find_gamepad_conflict(player_slot, aid, eff_gp)
		var has_clash := (key_clash != "") or (gp_clash != "")
		var is_custom := (eff_keys != def_keys) or (str(eff_gp) != str(def_gp)) or toggle_on
		var ctxs: Array = rec.get("contexts", []) if rec.get("contexts") is Array else []

		var lines: Array = [
			t("settings_panel.binding.keys_line", {"binding": disp}),
			t("settings_panel.binding.context_line", {
				"group": grp.replace("_", " ").capitalize(),
				"contexts": ", ".join(ctxs),
			}),
		]
		if toggleable:
			lines.append(t("settings_panel.binding.mode_line", {
				"mode": t("settings_panel.binding.mode_toggle") if toggle_on else t("settings_panel.binding.mode_hold"),
			}))
		if has_clash:
			var clash_id := key_clash if key_clash != "" else gp_clash
			var clash_lbl := String((bn.actions_by_id.get(clash_id, {}) as Dictionary).get("label", clash_id))
			lines.append(t("settings_panel.binding.conflict_line", {"other": clash_lbl}))

		var badge := status("ready", "settings_panel.binding.default")
		var why := ""
		if not remappable:
			badge = status("idle", "settings_panel.binding.locked")
			why = t("settings_panel.binding.locked_reason")
		elif has_clash:
			badge = status("warning", "settings_panel.binding.conflict")
		elif is_custom:
			badge = status("active", "settings_panel.binding.custom")

		var cd := card("settings.binding.%s" % aid, label, lines, badge, remappable, why)
		cd["action_id"] = aid
		cd["group"] = grp
		cd["contexts"] = ctxs.duplicate()
		cd["keys"] = eff_keys.duplicate()
		cd["default_keys"] = def_keys.duplicate()
		cd["gamepad"] = eff_gp
		cd["default_gamepad"] = def_gp
		cd["display"] = disp
		cd["remappable"] = remappable
		cd["is_custom"] = is_custom
		cd["toggleable"] = toggleable
		cd["toggle_mode"] = toggle_on
		cd["key_conflict"] = key_clash
		cd["gamepad_conflict"] = gp_clash
		cd["has_conflict"] = has_clash
		out.append(cd)
	return out


func mod_pack_cards() -> Array:
	var out: Array = []
	var scan := _scan_mod_directory()
	var loaded := _loaded_pack_ids()
	var fp := DataPacks.fingerprint()

	for p: Dictionary in (scan.get("packs", []) as Array):
		var pid := String(p.get("id", ""))
		var pname := String(p.get("name", pid))
		var ver := String(p.get("version", ""))
		var prio := int(p.get("priority", 0))
		var valid := bool(p.get("ok", false))
		var staged := pid in _staged_enabled_ids
		var on_disk := pid in _disk_enabled_ids
		var active_now := pid in loaded
		var errs: Array = p.get("errors", []) if p.get("errors") is Array else []
		var warns: Array = p.get("warnings", []) if p.get("warnings") is Array else []
		var rej: Array = p.get("rejected", []) if p.get("rejected") is Array else []
		var fcount := int(p.get("file_count", 0))

		var lines: Array = [
			t("settings_panel.mods.meta_line", {
				"id": pid,
				"version": ver if ver != "" else t("settings_panel.mods.no_version"),
				"priority": prio,
				"files": tp("settings_panel.count.file", fcount),
			}),
			t("settings_panel.mods.state_line", {
				"staged": t("settings_panel.val.on") if staged else t("settings_panel.val.off"),
				"loaded": t("settings_panel.val.on") if active_now else t("settings_panel.val.off"),
			}),
		]
		if not errs.is_empty():
			lines.append(t("settings_panel.mods.error_line", {"reason": String(errs[0])}))
		elif not warns.is_empty():
			lines.append(tp("settings_panel.count.warning", warns.size()))
		if String(p.get("wide_country", "")) != "":
			lines.append(String(p["wide_country"]).left(1).to_upper() + String(p["wide_country"]).substr(1))
		if staged != active_now:
			lines.append(t("settings_panel.mods.restart_required_line"))

		var badge := status("idle", "settings_panel.mods.status.disabled")
		var actionable := is_host and (valid or staged)
		var why := ""
		if not is_host:
			badge = status("blocked", "settings_panel.status.host_locked")
			why = t("settings.host_readonly")
		elif not valid:
			badge = status("blocked", "settings_panel.mods.status.invalid")
			why = String(errs[0]) if not errs.is_empty() else t("settings_panel.mods.invalid_reason")
		elif staged != active_now:
			badge = status("caution", "settings_panel.mods.status.pending_restart")
		elif active_now:
			badge = status("ready", "settings_panel.mods.status.active")

		var cd := card("settings.mod.%s" % pid, pname, lines, badge, actionable, why)
		cd["id"] = pid
		cd["name"] = pname
		cd["version"] = ver
		cd["priority"] = prio
		cd["valid"] = valid
		cd["enabled_staged"] = staged
		cd["enabled_disk"] = on_disk
		cd["loaded_active"] = active_now
		cd["file_count"] = fcount
		cd["error_count"] = errs.size()
		cd["warning_count"] = warns.size()
		cd["rejected_count"] = rej.size()
		cd["errors"] = errs.duplicate()
		cd["warnings"] = warns.duplicate()
		cd["fingerprint"] = fp
		cd["restart_required"] = _restart_required
		out.append(cd)
	return out


func mod_conflict_cards() -> Array:
	var out: Array = []
	var rep := DataPacks.report()
	var events: Array = rep.get("events", []) if rep.get("events") is Array else []
	var clashes := DataPacks.conflicts(events)
	var fp := String(rep.get("fingerprint", ""))

	var idx := 0
	for e_v: Variant in clashes:
		if not (e_v is Dictionary):
			continue
		var e := e_v as Dictionary
		idx += 1
		var frel := String(e.get("file", ""))
		var where := String(e.get("where", ""))
		var eid := String(e.get("id", ""))
		var winner := String(e.get("layer", ""))
		var prev := String(e.get("previous", ""))
		var act := String(e.get("action", ""))
		var subj := where if eid == "" else ("%s / %s" % [where, eid] if where != "" else eid)

		var lines: Array = [
			t("settings_panel.mods.conflict_layers_line", {
				"winner": winner,
				"previous": prev,
				"action": act.replace("_", " "),
			}),
			t("settings_panel.mods.conflict_target_line", {
				"file": frel,
				"subject": subj if subj != "" else t("settings_panel.mods.whole_file"),
			}),
		]
		var cd := card(
			"settings.mod_conflict.%d" % idx,
			frel if frel != "" else t("settings_panel.mods.conflict_title"),
			lines,
			status("warning", "settings_panel.mods.conflict_badge"),
			true
		)
		cd["file"] = frel
		cd["where"] = where
		cd["entry_id"] = eid
		cd["winner_layer"] = winner
		cd["previous_layer"] = prev
		cd["action"] = act
		cd["severity"] = String(e.get("severity", "warn"))
		cd["reason"] = String(e.get("reason", ""))
		cd["fingerprint"] = fp
		out.append(cd)

	for e_v: Variant in events:
		if not (e_v is Dictionary):
			continue
		var e := e_v as Dictionary
		if String(e.get("severity", "")) != "error":
			continue
		idx += 1
		var frel := String(e.get("file", ""))
		var layer := String(e.get("layer", ""))
		var rsn := String(e.get("reason", ""))
		var cd := card(
			"settings.mod_error.%d" % idx,
			layer if layer != "" else t("settings_panel.mods.rejected_title"),
			[
				t("settings_panel.mods.error_detail_line", {
					"file": frel if frel != "" else t("settings_panel.mods.manifest_label"),
					"reason": rsn,
				}),
			],
			status("critical", "settings_panel.mods.rejected_badge"),
			false,
			rsn
		)
		cd["file"] = frel
		cd["where"] = String(e.get("where", ""))
		cd["entry_id"] = String(e.get("id", ""))
		cd["winner_layer"] = layer
		cd["previous_layer"] = String(e.get("previous", ""))
		cd["action"] = String(e.get("action", "reject"))
		cd["severity"] = "error"
		cd["reason"] = rsn
		cd["fingerprint"] = fp
		out.append(cd)

	return out


func save_slot_cards() -> Array:
	var out: Array = []
	var am := _autosave()
	if am == null:
		return out
	var wid := _world_id()
	var gs := _game_session()
	var policy := am.get_policy(gs)
	var iron_closed := am.is_ironman_closed(wid)
	var saves := am.list_world_saves(wid)

	for s: Dictionary in saves:
		var fname := String(s.get("filename", ""))
		var ok := bool(s.get("ok", false))
		var skind := int(s.get("save_kind", SaveGame.SAVE_KIND_MANUAL))
		var iron := bool(s.get("ironman", false))
		var serial := int(s.get("serial", 0))
		var tick := int(s.get("tick", 0))
		var lbl := JourneyRules.place_line(String(s.get("label", "")))
		var has_bak := bool(s.get("has_backup", false))
		var kind_tag := _save_kind_label(skind, iron)

		var title := lbl if lbl != "" else fname
		var lines: Array = [
			t("settings_panel.save.meta_line", {
				"kind": kind_tag,
				"serial": serial,
				"tick": tick,
			}),
		]
		if ok:
			lines.append(t("settings_panel.save.backup_yes") if has_bak else t("settings_panel.save.backup_no"))
		else:
			lines.append(t("error.save_corrupt", {"file": fname}))
			if has_bak:
				lines.append(t("settings_panel.save.backup_recovery_ready"))

		var badge := status("ready", "settings_panel.save.valid")
		var can_use := ok or has_bak
		var why := ""
		if not ok:
			badge = status("critical", "settings_panel.save.corrupt")
			why = "" if has_bak else t("error.save_corrupt", {"file": fname})
		elif iron and iron_closed:
			badge = status("blocked", "settings_panel.save.ironman_closed")
			can_use = false
			why = t("settings_panel.save.ironman_closed_reason")
		elif iron:
			badge = status("caution", "settings_panel.save.ironman")

		var cd := card("settings.save.%s" % fname, title, lines, badge, can_use, why)
		cd["world_id"] = wid
		cd["path"] = String(s.get("path", ""))
		cd["filename"] = fname
		cd["ok"] = ok
		cd["save_kind"] = skind
		cd["save_kind_name"] = String(SaveGame.SAVE_KINDS.get(skind, "manual"))
		cd["ironman"] = iron
		cd["ironman_closed"] = iron_closed
		cd["serial"] = serial
		cd["tick"] = tick
		cd["label"] = lbl
		cd["has_backup"] = has_bak
		cd["policy"] = policy
		out.append(cd)
	return out


func _save_kind_label(skind: int, iron: bool) -> String:
	if iron or skind == SaveGame.SAVE_KIND_IRONMAN:
		return t("settings_panel.save.kind_ironman")
	if skind == SaveGame.SAVE_KIND_QUICK:
		return t("save.quicksave_tag")
	if skind == SaveGame.SAVE_KIND_AUTO:
		return t("save.autosave_tag")
	if skind == SaveGame.SAVE_KIND_EXIT:
		return t("settings_panel.save.kind_exit")
	return t("save.manual_tag")


func telemetry_card() -> Dictionary:
	var tm := _telemetry()
	if tm == null:
		return card(
			"settings.telemetry",
			t("settings_panel.telemetry.title"),
			[t("error.action.not_ready")],
			status("idle", "settings_panel.telemetry.opted_out"),
			false,
			t("error.action.not_ready")
		)
	var on := tm.enabled
	var ev_count := tm.event_count()
	var ssum := tm.slot_summary(player_slot)
	var full_sum := tm.summarize()
	var fights := int(ssum.get("combats_won", 0)) + int(ssum.get("combats_lost", 0))

	var lines: Array = [
		t("settings_panel.telemetry.privacy_line"),
		t("settings_panel.telemetry.events_line", {
			"state": t("settings_panel.telemetry.opted_in") if on else t("settings_panel.telemetry.opted_out"),
			"events": tp("settings_panel.count.event", ev_count),
		}),
		t("settings_panel.telemetry.slot_line", {
			"situations": int(ssum.get("situations_solved", 0)),
			"combats": fights,
			"deaths": int(ssum.get("deaths", 0)),
		}),
	]
	var badge := status("active", "settings_panel.telemetry.opted_in") if on else status("idle", "settings_panel.telemetry.opted_out")
	var cd := card("settings.telemetry", t("settings_panel.telemetry.title"), lines, badge, true)
	cd["enabled"] = on
	cd["event_count"] = ev_count
	cd["slot_summary"] = ssum
	cd["digest"] = String(full_sum.get("digest", ""))
	return cd


# ------------------------------------------------------------------ actions

func _action_ok(msg_key: String, params: Dictionary = {}, res: Dictionary = {}) -> Dictionary:
	var c := coin()
	var msg := t(msg_key, params) if strings.has_key(msg_key) else t("card.done.generic")
	return {
		"ok": true,
		"message": msg,
		"funds_before": c,
		"funds_after": c,
		"funds_delta": 0,
		"error": {},
		"result": res,
	}


func _action_fail(raw_err: String, msg_override: String = "", res: Dictionary = {}) -> Dictionary:
	var c := coin()
	var err := error_message(raw_err)
	var msg := msg_override if msg_override != "" else String(err["text"])
	return {
		"ok": false,
		"message": msg,
		"funds_before": c,
		"funds_after": c,
		"funds_delta": 0,
		"error": err,
		"result": res,
	}


func set_pref(key: String, value: Variant, clamp_ranges: bool = true) -> Dictionary:
	var pr := _prefs()
	var res := pr.set_pref(player_slot, key, value, clamp_ranges, is_host)
	if not bool(res.get("ok", false)):
		if String(res.get("code", "")) == "host_only":
			return _action_fail("host_only", t("settings.host_readonly"), res)
		return _action_fail(String(res.get("error", "bad_input")), "", res)
	if key.begins_with("input.toggle_") or key == "input.gamepad_deadzone":
		_binder().sync_from_client_prefs(player_slot, pr)
	return _action_ok("settings_panel.done.set_pref", {"pref": _pref_label(key)}, res)


func rebind_action(action_id: String, keys: Array, allow_swap: bool = false) -> Dictionary:
	var bn := _binder()
	var res := bn.rebind_keys(player_slot, action_id, keys, allow_swap)
	if not bool(res.get("ok", false)):
		var code := String(res.get("code", ""))
		if code == "conflict":
			var cid := String(res.get("conflict_action", ""))
			var cname := String((bn.actions_by_id.get(cid, {}) as Dictionary).get("label", cid))
			var ctxs: Array = (bn.actions_by_id.get(action_id, {}) as Dictionary).get("contexts", [])
			var msg := t("error.settings_key_clash", {"action": cname, "context": ", ".join(ctxs)})
			return _action_fail("conflict", msg, res)
		if code == "not_remappable":
			return _action_fail("not_remappable", t("settings_panel.binding.locked_reason"), res)
		return _action_fail(String(res.get("error", "bad_input")), "", res)
	var lbl := String((bn.actions_by_id.get(action_id, {}) as Dictionary).get("label", action_id))
	return _action_ok("settings_panel.done.rebind_action", {"action": lbl}, res)


func set_hold_toggle(action_id: String, toggle_on: bool) -> Dictionary:
	var bn := _binder()
	var res := bn.set_hold_toggle_mode(player_slot, action_id, toggle_on)
	if not bool(res.get("ok", false)):
		return _action_fail(String(res.get("error", "bad_input")), "", res)
	var pr := _prefs()
	var pref_key := "input.toggle_" + action_id
	if pr.has_pref(pref_key):
		pr.set_pref(player_slot, pref_key, toggle_on, true, is_host)
	return _action_ok("settings_panel.done.set_hold_toggle", {
		"action": action_id,
		"mode": t("settings_panel.binding.mode_toggle") if toggle_on else t("settings_panel.binding.mode_hold"),
	}, res)


func reset_group_defaults(group_id: String = "") -> Dictionary:
	var gf := group_id.strip_edges().to_lower()
	var pr := _prefs()
	var bn := _binder()
	var host_reset := false
	var bindings_reset := 0

	if gf == "save" and not is_host:
		return _action_fail("host_only", t("settings.host_readonly"), {"group_id": gf})

	if gf != "bindings":
		pr.reset_slot(player_slot, "" if gf == "" else gf)
		if is_host and (gf == "" or gf == "save"):
			pr.reset_host("" if gf == "" else gf)
			host_reset = true

	if gf == "" or gf == "input" or gf == "bindings":
		bn.reset_slot(player_slot)
		bindings_reset = bn.action_count()
	elif bn.groups_meta.has(gf):
		for rec: Dictionary in bn.actions_ordered:
			if String(rec.get("group", "")) == gf:
				bn.reset_action(player_slot, String(rec.get("id", "")))
				bindings_reset += 1

	bn.sync_from_client_prefs(player_slot, pr)
	return _action_ok("settings_panel.done.reset_defaults", {
		"group": _tab_title(gf) if gf != "" else t("settings.title"),
	}, {
		"group_id": gf,
		"host_reset": host_reset,
		"bindings_reset": bindings_reset,
	})


func set_pack_enabled(target_id: String, enabled: bool) -> Dictionary:
	if not is_host:
		return _action_fail("host_only", t("settings.host_readonly"), {"id": target_id})
	_sync_staged_from_disk(false)
	var pid := target_id.strip_edges()
	var spec := _pack_spec()
	if spec == null or not spec.is_pack_id(pid):
		return _action_fail("bad_input", t("settings_panel.mods.invalid_reason"), {"id": pid})

	if enabled:
		var mdir := _mods_dir()
		var info := DataPackScan.scan_pack(mdir.path_join(pid), spec)
		if not info.ok:
			var rsn := String(info.errors[0]) if not info.errors.is_empty() else t("settings_panel.mods.invalid_reason")
			return _action_fail("invalid_pack", rsn, {"id": pid, "errors": info.errors.duplicate()})
		if not (pid in _staged_enabled_ids):
			_staged_enabled_ids.append(pid)
			_staged_enabled_ids.sort()
	else:
		_staged_enabled_ids.erase(pid)

	_manifest_dirty = (_staged_enabled_ids != _disk_enabled_ids)
	_recompute_restart_required()
	return _action_ok("settings_panel.done.set_pack_enabled", {
		"id": pid,
		"state": t("settings_panel.val.on") if enabled else t("settings_panel.val.off"),
	}, {
		"id": pid,
		"enabled": enabled,
		"enabled_ids": _staged_enabled_ids.duplicate(),
		"manifest_dirty": _manifest_dirty,
		"restart_required": _restart_required,
	})


## Where the mods folder lies on this disk, as the player's own system writes it.
func mods_folder() -> String:
	var p := ProjectSettings.globalize_path(_mods_dir()).simplify_path()
	return p.replace("/", "\\") if OS.get_name() == "Windows" else p


## Makes the mods folder when there is none and opens it in the system's own file window. Without a screen (a test, a
## server) nothing is opened: the answer names the folder.
func open_mods_folder() -> Dictionary:
	var dir := ProjectSettings.globalize_path(_mods_dir())
	if DirAccess.make_dir_recursive_absolute(dir) != OK and not DirAccess.dir_exists_absolute(dir):
		return _action_fail("bad_input", t("settings_panel.done.mods_folder_is", {"path": UiStrings.may_break(mods_folder())}), {"path": dir})
	var opened := DisplayServer.get_name() != "headless" and OS.shell_open(dir) == OK
	return _action_ok("settings_panel.done.mods_folder_open" if opened else "settings_panel.done.mods_folder_is", {"path": UiStrings.may_break(mods_folder())}, {"path": dir, "opened": opened})


func write_enabled_manifest() -> Dictionary:
	if not is_host:
		return _action_fail("host_only", t("settings.host_readonly"), {})
	_sync_staged_from_disk(false)
	var spec := _pack_spec()
	if spec == null:
		return _action_fail("not_ready", t("error.action.not_ready"), {})
	var mdir := _mods_dir()
	var abs_dir := ProjectSettings.globalize_path(mdir) if (mdir.begins_with("user://") or mdir.begins_with("res://")) else mdir
	if abs_dir.strip_edges() == "":
		return _action_fail("bad_input", t("error.action.bad_input"), {})
	if not DirAccess.dir_exists_absolute(abs_dir):
		var mk_err := DirAccess.make_dir_recursive_absolute(abs_dir)
		if mk_err != OK:
			return _action_fail("io_error", "", {"code": mk_err})

	var clean_ids: Array[String] = []
	for pid: String in _staged_enabled_ids:
		if spec.is_pack_id(pid) and not (pid in clean_ids):
			clean_ids.append(pid)
	clean_ids.sort()

	var doc := {
		"format": String(spec.pack["enabled_format"]),
		"enabled": clean_ids,
	}
	var payload := JSON.stringify(doc, "\t") + "\n"
	var fname := String(spec.pack["enabled_file"])
	var target_path := abs_dir.path_join(fname)
	var tmp_path := target_path + ".tmp"

	var f := FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		return _action_fail("io_error", "", {"path": tmp_path})
	f.store_string(payload)
	f.close()

	var verify := DataPackScan.read_json_file(tmp_path, DataPackScan.MANIFEST_MAX_BYTES, 4)
	if String(verify.get("reason", "")) != "":
		DirAccess.remove_absolute(tmp_path)
		return _action_fail("verify_failed", "", {"reason": String(verify["reason"])})

	if FileAccess.file_exists(target_path):
		DirAccess.remove_absolute(target_path)
	var ren_err := DirAccess.rename_absolute(tmp_path, target_path)
	if ren_err != OK:
		DirAccess.remove_absolute(tmp_path)
		return _action_fail("rename_failed", "", {"code": ren_err})

	_disk_enabled_ids = clean_ids.duplicate()
	_staged_enabled_ids = clean_ids.duplicate()
	_manifest_dirty = false
	_recompute_restart_required()
	return _action_ok("settings_panel.done.write_manifest", {
		"count": clean_ids.size(),
	}, {
		"path": target_path,
		"enabled": clean_ids.duplicate(),
		"restart_required": _restart_required,
	})


func set_telemetry_enabled(enabled: bool) -> Dictionary:
	var tm := _telemetry()
	if tm == null:
		return _action_fail("not_ready", t("error.action.not_ready"), {})
	tm.set_enabled(enabled)
	return _action_ok("settings_panel.done.set_telemetry", {
		"state": t("settings_panel.telemetry.opted_in") if enabled else t("settings_panel.telemetry.opted_out"),
	}, {
		"enabled": tm.enabled,
		"event_count": tm.event_count(),
	})


func request_quicksave(label: String = "quicksave") -> Dictionary:
	if not is_host:
		return _action_fail("host_only", t("settings.host_readonly"), {})
	var am := _autosave()
	if am == null:
		return _action_fail("not_ready", t("error.action.not_ready"), {})
	am.is_host = is_host
	var gs := _game_session()
	if gs != null:
		var res := am.save_quicksave(gs, label)
		if not bool(res.get("ok", false)):
			return _action_fail(String(res.get("error", "generic")), "", res)
		if bool(res.get("deferred", false)):
			return _action_ok("settings_panel.done.save_deferred", {"reason": String(res.get("reason", ""))}, res)
		return _action_ok("save.saved_ok", {"slot_name": t("save.quicksave_tag")}, res)
	var qres := am.request_autosave(AutosaveManager.TRIGGER_MANUAL_QUICK, {"label": label})
	if not bool(qres.get("ok", false)):
		return _action_fail(String(qres.get("error", "generic")), "", qres)
	return _action_ok("settings_panel.done.save_queued", {"trigger": AutosaveManager.TRIGGER_MANUAL_QUICK}, qres)


func request_autosave(trigger: String = "manual_quick", opts: Dictionary = {}) -> Dictionary:
	if not is_host:
		return _action_fail("host_only", t("settings.host_readonly"), {})
	var am := _autosave()
	if am == null:
		return _action_fail("not_ready", t("error.action.not_ready"), {})
	am.is_host = is_host
	var gs := _game_session()
	var merged := opts.duplicate(true)
	if gs != null and not merged.has("session"):
		merged["session"] = gs
	var res := am.request_autosave(trigger, merged)
	if not bool(res.get("ok", false)):
		return _action_fail(String(res.get("error", "generic")), "", res)
	if gs != null and bool(opts.get("flush", false)):
		var fres := am.flush_pending(gs, opts)
		if not bool(fres.get("ok", false)):
			return _action_fail(String(fres.get("error", "generic")), "", fres)
		if bool(fres.get("saved", false)):
			return _action_ok("save.saved_ok", {"slot_name": t("save.autosave_tag")}, fres)
		return _action_ok("settings_panel.done.save_deferred", {"reason": String(fres.get("reason", ""))}, fres)
	return _action_ok("settings_panel.done.save_queued", {"trigger": trigger}, res)


func snapshot(pref_group: String = "", binding_group: String = "") -> Dictionary:
	_sync_staged_from_disk(false)
	return {
		"format": FORMAT,
		"slot": player_slot,
		"funds": coin(),
		"is_host": is_host,
		"mods_dir": _mods_dir(),
		"pack_fingerprint": DataPacks.fingerprint(),
		"restart_required": _restart_required,
		"manifest_dirty": _manifest_dirty,
		"summary": summary_card(),
		"tabs": tab_cards(),
		"prefs": pref_cards(pref_group),
		"bindings": binding_cards(binding_group),
		"mod_packs": mod_pack_cards(),
		"mod_conflicts": mod_conflict_cards(),
		"save_slots": save_slot_cards(),
		"telemetry": telemetry_card(),
	}
