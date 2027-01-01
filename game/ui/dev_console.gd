class_name DevConsole
extends Control
## RealmGDX In-Game Developer Console (docs/GAPS.md G-39).
##
## Styled via UiSkin.build_theme("neutral") (dark leather + brass frame, EB Garamond + Cinzel,
## upright readable console log + input line, >= 4.5:1 WCAG AA contrast).
##
## Features:
##   - Command history navigation (Up / Down with unsent draft preservation)
##   - Tab autocomplete (command names + argument completion for help, skin, deed, notice, knobs)
##   - Built-in safe commands:
##       help [cmd], status, knobs [prefix], tick <n>, deed <kind> [args],
##       notice <kind> [args], save <slot>, load <slot>, skin <culture>, clear
##   - Extensible command registry (`register_command`) and explicit DI callbacks (`register_callback`)
##
## Strictly MULTIPLAYER_READY:
##   - ZERO player singletons, ZERO static mutable player state, ZERO autoload lookups.
##   - Bound explicitly to injected `GameSession` / `NoticeFeed` / `player_slot` / callback registry.

const SkinLib := preload("res://ui/ui_skin.gd")
const CalendarLib := preload("res://ui/calendar_hud.gd")

const MAX_HISTORY := 128
const MAX_LOG_LINES := 400
const MAX_TICK_STEP := 5184000  # 10 canonical years per dev command
const MAX_KNOBS_DISPLAY := 40

signal command_executed(command_line: String, result: Dictionary)
signal skin_requested(skin_id: String, use_rot_ground: bool)
signal console_toggled(is_open: bool)

var session: GameSession = null
var notice_feed: NoticeFeed = null
var player_slot: int = 0
var save_dir: String = ""
var text_scale: float = 1.0

var active_skin_id: String = "neutral"
var active_rot_ground: bool = false
var active_theme: Theme = null
var active_spec: Dictionary = {}

var _built: bool = false
var _feed_tracks_session: bool = false
var _callbacks: Dictionary = {}        # hook_name (String) -> Callable
var _commands: Dictionary = {}         # cmd_name (String) -> {name, usage, help, handler, builtin}
var _subsystems: Dictionary = {}       # subsystem_id (String) -> {id, title, domain, class_name, chapter, command, inspector}
var _log_lines: Array[String] = []
var _history: Array[String] = []
var _history_cursor: int = 0           # 0.._history.size() (_history.size() == draft)
var _history_draft: String = ""
var _knobs_cache: Array[Dictionary] = []
var _knobs_loaded: bool = false

var _frame: PanelContainer
var _root_col: VBoxContainer
var _header_row: HBoxContainer
var _title_label: Label
var _meta_label: Label
var _log_panel: PanelContainer
var _log_view: RichTextLabel
var _hint_label: Label
var _input_row: HBoxContainer
var _prompt_label: Label
var _input_edit: LineEdit
var _submit_btn: Button


func _init() -> void:
	_register_builtin_commands()


func _ready() -> void:
	name = "DevConsole"
	rotation = 0.0
	_ensure_built()
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_on_viewport_resized):
		vp.size_changed.connect(_on_viewport_resized)
	_refresh_theme()
	_layout()


func _ensure_built() -> void:
	if _built:
		return
	_built = true
	rotation = 0.0

	_frame = PanelContainer.new()
	_frame.name = "ConsoleFrame"
	_frame.rotation = 0.0
	add_child(_frame)

	_root_col = VBoxContainer.new()
	_root_col.name = "ConsoleColumn"
	_root_col.add_theme_constant_override("separation", 8)
	_frame.add_child(_root_col)

	_header_row = HBoxContainer.new()
	_header_row.name = "HeaderRow"
	_header_row.add_theme_constant_override("separation", 12)
	_root_col.add_child(_header_row)

	_title_label = Label.new()
	_title_label.name = "ConsoleTitle"
	_title_label.theme_type_variation = "SectionLabel"
	_title_label.text = "CHRONICLE DEV CONSOLE"
	_title_label.rotation = 0.0
	_header_row.add_child(_title_label)

	var hspacer := Control.new()
	hspacer.name = "HeaderSpacer"
	hspacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_header_row.add_child(hspacer)

	_meta_label = Label.new()
	_meta_label.name = "ConsoleMeta"
	_meta_label.theme_type_variation = "SubtitleLabel"
	_meta_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_meta_label.rotation = 0.0
	_header_row.add_child(_meta_label)

	var sep := HSeparator.new()
	sep.name = "HeaderSeparator"
	_root_col.add_child(sep)

	_log_panel = PanelContainer.new()
	_log_panel.name = "LogRecess"
	_log_panel.theme_type_variation = "InnerRecessPanel"
	_log_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log_panel.rotation = 0.0
	_root_col.add_child(_log_panel)

	_log_view = RichTextLabel.new()
	_log_view.name = "LogOutput"
	_log_view.bbcode_enabled = false
	_log_view.scroll_following = true
	_log_view.fit_content = false
	_log_view.selection_enabled = true
	_log_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_log_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log_view.custom_minimum_size = Vector2(0.0, 220.0)
	_log_view.rotation = 0.0
	_log_panel.add_child(_log_view)

	_hint_label = Label.new()
	_hint_label.name = "HintLabel"
	_hint_label.theme_type_variation = "SubtitleLabel"
	_hint_label.text = "Type 'help' for commands. Tab autocompletes; Up/Down browses history."
	_hint_label.rotation = 0.0
	_root_col.add_child(_hint_label)

	_input_row = HBoxContainer.new()
	_input_row.name = "InputRow"
	_input_row.add_theme_constant_override("separation", 8)
	_root_col.add_child(_input_row)

	_prompt_label = Label.new()
	_prompt_label.name = "PromptLabel"
	_prompt_label.theme_type_variation = "SectionLabel"
	_prompt_label.text = ">"
	_prompt_label.rotation = 0.0
	_input_row.add_child(_prompt_label)

	_input_edit = LineEdit.new()
	_input_edit.name = "CommandInput"
	_input_edit.placeholder_text = "Enter command (e.g. status, tick 60, knobs time., skin fjordfolk)..."
	_input_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_input_edit.rotation = 0.0
	_input_edit.text_submitted.connect(_on_input_submitted)
	_input_edit.gui_input.connect(_on_input_gui_input)
	_input_row.add_child(_input_edit)

	_submit_btn = Button.new()
	_submit_btn.name = "RunButton"
	_submit_btn.text = "RUN"
	_submit_btn.rotation = 0.0
	_submit_btn.pressed.connect(_on_submit_pressed)
	_input_row.add_child(_submit_btn)

	_refresh_meta_label()


func _viewport_size() -> Vector2:
	var vp := get_viewport()
	if vp != null:
		var sz := vp.get_visible_rect().size
		if sz.x > 0.0 and sz.y > 0.0:
			return sz
	return Vector2(1600.0, 900.0)


func _on_viewport_resized() -> void:
	_refresh_theme()
	_layout()


func _layout() -> void:
	if not _built or _frame == null:
		return
	var vs := _viewport_size()
	var w := clampf(vs.x * 0.56, 560.0, 960.0)
	var h := clampf(vs.y * 0.44, 340.0, 520.0)
	_frame.custom_minimum_size = Vector2(w, h)
	_frame.position = Vector2(0.0, 0.0)
	_frame.size = Vector2(w, h)
	custom_minimum_size = Vector2(w, h)


func _refresh_theme() -> void:
	_ensure_built()
	var vs := _viewport_size()
	var vh := int(round(vs.y))
	active_theme = SkinLib.build_theme(active_skin_id, text_scale, vh, "", active_rot_ground)
	active_spec = SkinLib.get_skin_spec(active_skin_id, "", active_rot_ground)
	theme = active_theme
	if _frame != null:
		_frame.theme = active_theme
	_refresh_meta_label()


func _refresh_meta_label() -> void:
	if _meta_label == null:
		return
	var skin_tag := "dark_rot" if (active_skin_id == "dark" and active_rot_ground) else active_skin_id
	_meta_label.text = "Slot %d  ·  Skin: %s" % [player_slot, skin_tag]


# ------------------------------------------------------------------------------
# Explicit Dependency Injection (ZERO player singletons)
# ------------------------------------------------------------------------------

## Binds this DevConsole explicitly to a GameSession and player slot.
func bind_session(p_session: GameSession, p_slot: int = 0, p_save_dir: String = "") -> void:
	session = p_session
	player_slot = p_slot
	if p_save_dir != "":
		save_dir = p_save_dir
	if p_session != null:
		notice_feed = p_session.notice_feed
		_feed_tracks_session = true
	else:
		_feed_tracks_session = false
	_ensure_built()
	_refresh_meta_label()


## Binds this DevConsole explicitly to a standalone NoticeFeed and player slot.
func bind_notice_feed(p_feed: NoticeFeed, p_slot: int = 0) -> void:
	notice_feed = p_feed
	player_slot = p_slot
	_feed_tracks_session = false
	_ensure_built()
	_refresh_meta_label()


func set_save_dir(p_save_dir: String) -> void:
	save_dir = p_save_dir


func set_player_slot(p_slot: int) -> void:
	player_slot = p_slot
	_ensure_built()
	_refresh_meta_label()


func set_open(open_state: bool) -> void:
	_ensure_built()
	visible = open_state
	if open_state and _input_edit != null and is_inside_tree():
		_input_edit.grab_focus()
	console_toggled.emit(open_state)


func toggle_open() -> bool:
	set_open(not visible)
	return visible


## Registers an explicit callback hook ("on_skin", "on_tick", "on_deed", "on_notice",
## "on_save", "on_load", "on_status", "on_knobs").
func register_callback(hook_name: String, cb: Callable) -> void:
	var key := hook_name.strip_edges().to_lower()
	if key == "":
		return
	if cb.is_valid():
		_callbacks[key] = cb
	else:
		_callbacks.erase(key)


## Registers a custom developer command.
## `handler` signature: `func(args: Array[String], console: DevConsole) -> Dictionary`
func register_command(cmd_name: String, usage: String, help_text: String, handler: Callable) -> bool:
	var key := cmd_name.strip_edges().to_lower()
	if key == "" or key.find(" ") >= 0 or not handler.is_valid():
		return false
	_commands[key] = {
		"name": key,
		"usage": usage,
		"help": help_text,
		"handler": handler,
		"builtin": false,
	}
	return true


func unregister_command(cmd_name: String) -> bool:
	var key := cmd_name.strip_edges().to_lower()
	if not _commands.has(key):
		return false
	if bool((_commands[key] as Dictionary).get("builtin", false)):
		return false
	_commands.erase(key)
	return true


func registered_command_names() -> Array[String]:
	var out: Array[String] = []
	for k in _commands.keys():
		out.append(String(k))
	out.sort()
	return out


## Registers a live inspectable/triggerable world subsystem in this console instance (per-slot safe).
func register_subsystem(subsystem_id: String, meta: Dictionary) -> bool:
	var key := subsystem_id.strip_edges().to_lower()
	if key == "" or key.find(" ") >= 0:
		return false
	var rec: Dictionary = meta.duplicate(false)
	rec["id"] = key
	if not rec.has("title") or String(rec["title"]).strip_edges() == "":
		rec["title"] = key.replace("_", " ").capitalize()
	if not rec.has("domain") or String(rec["domain"]).strip_edges() == "":
		rec["domain"] = "world"
	if not rec.has("sim_class"):
		rec["sim_class"] = String(rec.get("class_name", ""))
	_subsystems[key] = rec
	return true


func unregister_subsystem(subsystem_id: String) -> bool:
	var key := subsystem_id.strip_edges().to_lower()
	if not _subsystems.has(key):
		return false
	_subsystems.erase(key)
	return true


func clear_subsystems() -> void:
	_subsystems.clear()


func has_subsystem(subsystem_id: String) -> bool:
	return _subsystems.has(subsystem_id.strip_edges().to_lower())


func subsystem_count() -> int:
	return _subsystems.size()


func list_subsystem_ids(domain_filter: String = "") -> Array[String]:
	var f := domain_filter.strip_edges().to_lower()
	var out: Array[String] = []
	for k_v: Variant in _subsystems.keys():
		var k := String(k_v)
		if f == "":
			out.append(k)
		else:
			var rec: Dictionary = _subsystems[k] as Dictionary
			var dom := String(rec.get("domain", "")).to_lower()
			var title := String(rec.get("title", "")).to_lower()
			var cls := String(rec.get("sim_class", "")).to_lower()
			if dom == f or dom.begins_with(f) or k.contains(f) or title.contains(f) or cls.contains(f):
				out.append(k)
	out.sort()
	return out


func list_subsystem_domains() -> Array[String]:
	var seen: Dictionary = {}
	for rec_v: Variant in _subsystems.values():
		var dom := String((rec_v as Dictionary).get("domain", "")).strip_edges().to_lower()
		if dom != "":
			seen[dom] = true
	var out: Array[String] = []
	for k: Variant in seen.keys():
		out.append(String(k))
	out.sort()
	return out


func list_subsystems_by_domain() -> Dictionary:
	var out: Dictionary = {}
	for dom: String in list_subsystem_domains():
		out[dom] = [] as Array[String]
	for sid: String in list_subsystem_ids():
		var rec: Dictionary = _subsystems[sid] as Dictionary
		var dom := String(rec.get("domain", "world")).strip_edges().to_lower()
		if not out.has(dom):
			out[dom] = [] as Array[String]
		(out[dom] as Array).append(sid)
	return out


func get_subsystem_meta(subsystem_id: String) -> Dictionary:
	var key := subsystem_id.strip_edges().to_lower()
	if not _subsystems.has(key):
		return {}
	var rec: Dictionary = (_subsystems[key] as Dictionary).duplicate(false)
	rec.erase("inspector")
	return rec


func get_subsystem_registry() -> Dictionary:
	var out: Dictionary = {}
	for k: String in list_subsystem_ids():
		out[k] = get_subsystem_meta(k)
	return out


func inspect_subsystem(subsystem_id: String, args: Array[String] = []) -> Dictionary:
	var key := subsystem_id.strip_edges().to_lower()
	if not _subsystems.has(key):
		return {"ok": false, "error": "unknown subsystem '%s' (run 'pillars' to list all %d subsystems)" % [subsystem_id, _subsystems.size()]}
	var rec: Dictionary = _subsystems[key] as Dictionary
	var insp_v: Variant = rec.get("inspector", Callable())
	if insp_v is Callable and (insp_v as Callable).is_valid():
		var res_v: Variant = (insp_v as Callable).call(key, args, self)
		if res_v is Dictionary:
			return res_v as Dictionary
	return {
		"ok": true,
		"lines": ["Subsystem '%s' (%s | %s)" % [key, String(rec.get("title", key)), String(rec.get("sim_class", ""))]],
		"data": get_subsystem_meta(key),
	}


func _active_feed() -> NoticeFeed:
	if _feed_tracks_session and session != null:
		notice_feed = session.notice_feed
	return notice_feed


# ------------------------------------------------------------------------------
# Log, History (Up/Down), and Tab Autocomplete
# ------------------------------------------------------------------------------

func append_log(line: String) -> void:
	_ensure_built()
	var split_lines := line.split("\n", true)
	for ln: String in split_lines:
		_log_lines.append(ln)
	while _log_lines.size() > MAX_LOG_LINES:
		_log_lines.pop_front()
	if _log_view != null:
		_log_view.text = "\n".join(_log_lines)


func get_log_lines() -> Array[String]:
	return _log_lines.duplicate()


func get_log_text() -> String:
	return "\n".join(_log_lines)


func clear_log() -> void:
	_log_lines.clear()
	if _log_view != null:
		_log_view.text = ""


func get_history() -> Array[String]:
	return _history.duplicate()


func _record_history(line: String) -> void:
	var trimmed := line.strip_edges()
	if trimmed == "":
		return
	if _history.is_empty() or _history[_history.size() - 1] != trimmed:
		_history.append(trimmed)
		while _history.size() > MAX_HISTORY:
			_history.pop_front()
	_history_cursor = _history.size()
	_history_draft = ""


## Navigates backward (Up arrow) through command history, preserving unsent draft text.
func history_prev() -> String:
	_ensure_built()
	if _history.is_empty():
		return _input_edit.text if _input_edit != null else ""
	if _history_cursor == _history.size():
		_history_draft = _input_edit.text if _input_edit != null else ""
	_history_cursor = maxi(0, _history_cursor - 1)
	var chosen := _history[_history_cursor]
	_set_input_text(chosen)
	return chosen


## Navigates forward (Down arrow) through command history, restoring unsent draft past the end.
func history_next() -> String:
	_ensure_built()
	if _history.is_empty():
		return _input_edit.text if _input_edit != null else ""
	if _history_cursor < _history.size():
		_history_cursor += 1
	var chosen := _history_draft if _history_cursor >= _history.size() else _history[_history_cursor]
	_set_input_text(chosen)
	return chosen


func _set_input_text(txt: String) -> void:
	if _input_edit != null:
		_input_edit.text = txt
		_input_edit.caret_column = txt.length()


## Performs deterministic Tab autocomplete for the current input line (or an explicit `prefix`).
## Returns {completed: String, candidates: Array[String], common_prefix: String, hint: String}.
func autocomplete(prefix: String = "") -> Dictionary:
	_ensure_built()
	var src := prefix if prefix != "" else (_input_edit.text if _input_edit != null else "")
	var has_trailing_space := src.ends_with(" ")
	var trimmed_left := src.strip_edges(true, false)

	var first_space := trimmed_left.find(" ")
	var candidates: Array[String] = []
	var completed := src

	if first_space < 0 and not has_trailing_space:
		# Completing command name (token 0)
		var q := trimmed_left.to_lower()
		for cname: String in registered_command_names():
			if q == "" or cname.begins_with(q):
				candidates.append(cname)
		var common := _longest_common_prefix(candidates)
		if candidates.size() == 1:
			completed = candidates[0] + " "
		elif common.length() > q.length():
			completed = common
	else:
		# Completing second token for commands with known vocabularies
		var cmd_tok := trimmed_left.substr(0, first_space if first_space >= 0 else trimmed_left.length()).to_lower()
		var rest := "" if first_space < 0 else trimmed_left.substr(first_space + 1).strip_edges(true, false)
		# Only autocomplete single second token (no spaces in rest yet)
		if rest.find(" ") < 0:
			var vocab := _arg_vocabulary_for_command(cmd_tok)
			var rq := rest.to_lower()
			for item: String in vocab:
				if rq == "" or item.to_lower().begins_with(rq):
					candidates.append(item)
			var common_arg := _longest_common_prefix_ci(candidates)
			if candidates.size() == 1:
				completed = "%s %s" % [cmd_tok, candidates[0]]
			elif common_arg.length() > rest.length():
				completed = "%s %s" % [cmd_tok, common_arg]

	var hint := ""
	if candidates.is_empty():
		hint = "No completions."
	elif candidates.size() == 1:
		hint = "Completed: %s" % candidates[0]
	else:
		var preview: Array[String] = []
		for i in mini(candidates.size(), 8):
			preview.append(candidates[i])
		var more := (" (+%d more)" % (candidates.size() - 8)) if candidates.size() > 8 else ""
		hint = "Matches: %s%s" % [", ".join(preview), more]

	if _input_edit != null and prefix == "":
		_set_input_text(completed)
	if _hint_label != null:
		_hint_label.text = hint
	return {
		"completed": completed,
		"candidates": candidates,
		"common_prefix": _longest_common_prefix_ci(candidates),
		"hint": hint,
	}


func _arg_vocabulary_for_command(cmd_tok: String) -> Array[String]:
	var out: Array[String] = []
	match cmd_tok:
		"help":
			return registered_command_names()
		"skin":
			for sid: String in SkinLib.known_skin_ids():
				out.append(sid)
			out.append("dark_rot")
			out.sort()
			return out
		"deed":
			var nf := _active_feed()
			if nf != null:
				for entry: Dictionary in nf.all_entries():
					if String(entry.get("block", "")) == "deeds":
						out.append(String(entry.get("key", "")).trim_prefix("deed."))
			out.sort()
			return out
		"notice":
			var nf := _active_feed()
			if nf != null:
				for entry: Dictionary in nf.all_entries():
					if String(entry.get("block", "")) == "world_events":
						out.append(String(entry.get("key", "")).trim_prefix("event."))
			out.sort()
			return out
		"knobs":
			_ensure_knobs_loaded()
			for rec: Dictionary in _knobs_cache:
				out.append(String(rec.get("key", "")))
			out.sort()
			return out
		"pillar":
			return list_subsystem_ids()
		"pillars":
			return list_subsystem_domains()
		"calendar":
			return ["almanac", "autumn", "close", "open", "spring", "status", "summer", "winter"]
		"config_audit":
			return ["status", "test_clamp"]
		"audio_audit":
			return ["status", "verify"]
	return out


static func _longest_common_prefix(items: Array[String]) -> String:
	if items.is_empty():
		return ""
	var p := items[0]
	for i in range(1, items.size()):
		var cur := items[i]
		var limit := mini(p.length(), cur.length())
		var j := 0
		while j < limit and p.unicode_at(j) == cur.unicode_at(j):
			j += 1
		p = p.substr(0, j)
		if p == "":
			return ""
	return p


static func _longest_common_prefix_ci(items: Array[String]) -> String:
	if items.is_empty():
		return ""
	var p := items[0]
	for i in range(1, items.size()):
		var cur := items[i]
		var pl := p.to_lower()
		var cl := cur.to_lower()
		var limit := mini(pl.length(), cl.length())
		var j := 0
		while j < limit and pl.unicode_at(j) == cl.unicode_at(j):
			j += 1
		p = p.substr(0, j)
		if p == "":
			return ""
	return p


func _on_input_submitted(line: String) -> void:
	run_command(line)
	if _input_edit != null:
		_input_edit.text = ""


func _on_submit_pressed() -> void:
	if _input_edit != null:
		var line := _input_edit.text
		run_command(line)
		_input_edit.text = ""


func _on_input_gui_input(event: InputEvent) -> void:
	if event == null:
		return
	if InputMap.has_action(&"ui_up") and event.is_action_pressed(&"ui_up", false, true):
		history_prev()
		if _input_edit != null and _input_edit.is_inside_tree():
			_input_edit.accept_event()
	elif InputMap.has_action(&"ui_down") and event.is_action_pressed(&"ui_down", false, true):
		history_next()
		if _input_edit != null and _input_edit.is_inside_tree():
			_input_edit.accept_event()
	elif InputMap.has_action(&"ui_focus_next") and event.is_action_pressed(&"ui_focus_next", false, true):
		autocomplete("")
		if _input_edit != null and _input_edit.is_inside_tree():
			_input_edit.accept_event()


# ------------------------------------------------------------------------------
# Tokenizer & Command Dispatch
# ------------------------------------------------------------------------------

## Tokenizes a console line supporting double/single quoted arguments and simple escapes.
static func tokenize_line(line: String) -> Dictionary:
	var tokens: Array[String] = []
	var cur := ""
	var in_quote := ""
	var has_token := false
	var i := 0
	var n := line.length()
	while i < n:
		var ch := line.substr(i, 1)
		if in_quote != "":
			if ch == "\\" and i + 1 < n:
				cur += line.substr(i + 1, 1)
				i += 2
				continue
			if ch == in_quote:
				in_quote = ""
				i += 1
				continue
			cur += ch
			i += 1
		else:
			if ch == " " or ch == "\t" or ch == "\r" or ch == "\n":
				if has_token:
					tokens.append(cur)
					cur = ""
					has_token = false
				i += 1
			elif ch == "\"" or ch == "'":
				in_quote = ch
				has_token = true
				i += 1
			else:
				cur += ch
				has_token = true
				i += 1
	if in_quote != "":
		return {"ok": false, "error": "unterminated quote (%s)" % in_quote, "tokens": []}
	if has_token:
		tokens.append(cur)
	return {"ok": true, "error": "", "tokens": tokens}


## Executes a single console command line and returns a structured result dictionary.
func run_command(line: String) -> Dictionary:
	_ensure_built()
	if active_theme == null:
		_refresh_theme()

	var trimmed := line.strip_edges()
	if trimmed == "":
		return {"ok": false, "command": "", "error": "empty command", "lines": []}

	_record_history(trimmed)
	append_log("> " + trimmed)

	var tok := tokenize_line(trimmed)
	if not bool(tok["ok"]):
		var terr := String(tok["error"])
		append_log("[error] " + terr)
		var bad_tok := {"ok": false, "command": "", "error": terr, "lines": ["[error] " + terr]}
		command_executed.emit(trimmed, bad_tok)
		return bad_tok

	var tokens: Array[String] = tok["tokens"]
	if tokens.is_empty():
		return {"ok": false, "command": "", "error": "empty command", "lines": []}

	var cmd_name := tokens[0].to_lower()
	var args: Array[String] = []
	for idx in range(1, tokens.size()):
		args.append(tokens[idx])

	if not _commands.has(cmd_name):
		var err := "unknown command '%s' (type 'help' to list commands)" % cmd_name
		append_log("[error] " + err)
		var res_unk := {"ok": false, "command": cmd_name, "error": err, "lines": ["[error] " + err]}
		command_executed.emit(trimmed, res_unk)
		return res_unk

	var entry: Dictionary = _commands[cmd_name]
	var handler: Callable = entry["handler"]
	var res_v: Variant = handler.call(args, self)
	var res: Dictionary = res_v if res_v is Dictionary else {"ok": false, "error": "command handler returned invalid result"}
	res["command"] = cmd_name

	if cmd_name != "clear":
		if res.has("lines") and res["lines"] is Array:
			for ln_v in (res["lines"] as Array):
				append_log(String(ln_v))
		elif not bool(res.get("ok", false)) and String(res.get("error", "")) != "":
			var eline := "[error] " + String(res["error"])
			append_log(eline)
			res["lines"] = [eline]

	command_executed.emit(trimmed, res)
	return res


# ------------------------------------------------------------------------------
# Built-in Commands
# ------------------------------------------------------------------------------

func _register_builtin_commands() -> void:
	_add_builtin("help", "help [command]", "List available commands or show usage for a command.", _cmd_help)
	_add_builtin("status", "status", "Show session, Chronicle calendar, slot, and notice feed status.", _cmd_status)
	_add_builtin("knobs", "knobs [prefix]", "List config schema knobs (optionally filtered by prefix).", _cmd_knobs)
	_add_builtin("tick", "tick <n>", "Advance the bound Chronicle (or tick callback) by <n> ticks.", _cmd_tick)
	_add_builtin("deed", "deed <kind> [key=value ...]", "Record/surface a canonical deed for this console's slot.", _cmd_deed)
	_add_builtin("notice", "notice <kind> [key=value | text...]", "Emit a world event or situation notice for this console's slot.", _cmd_notice)
	_add_builtin("save", "save <slot>", "Save the bound session into save_dir/<slot>.rlmsav.", _cmd_save)
	_add_builtin("load", "load <slot>", "Load save_dir/<slot>.rlmsav into the bound session.", _cmd_load)
	_add_builtin("skin", "skin <culture>", "Preview/apply a UiSkin (neutral, dark, dark_rot, or culture).", _cmd_skin)
	_add_builtin("clear", "clear", "Clear the console output log.", _cmd_clear)


func _add_builtin(cmd_name: String, usage: String, help_text: String, handler: Callable) -> void:
	_commands[cmd_name] = {
		"name": cmd_name,
		"usage": usage,
		"help": help_text,
		"handler": handler,
		"builtin": true,
	}


func _cmd_help(args: Array[String], _c: DevConsole) -> Dictionary:
	if args.size() > 1:
		return {"ok": false, "error": "usage: help [command]"}
	if args.size() == 1:
		var target := args[0].to_lower()
		if not _commands.has(target):
			return {"ok": false, "error": "unknown command '%s'" % target}
		var e: Dictionary = _commands[target]
		var lines: Array[String] = [
			"%s — %s" % [String(e["usage"]), String(e["help"])],
		]
		return {"ok": true, "lines": lines, "target": target}

	var lines: Array[String] = ["Available commands:"]
	for cname: String in registered_command_names():
		var e: Dictionary = _commands[cname]
		lines.append("  %-26s %s" % [String(e["usage"]), String(e["help"])])
	return {"ok": true, "lines": lines, "commands": registered_command_names()}


func _cmd_status(args: Array[String], _c: DevConsole) -> Dictionary:
	if not args.is_empty():
		return {"ok": false, "error": "usage: status"}
	var lines: Array[String] = []
	var skin_tag := "dark_rot" if (active_skin_id == "dark" and active_rot_ground) else active_skin_id
	var data: Dictionary = {
		"player_slot": player_slot,
		"skin_id": skin_tag,
		"has_session": session != null,
		"chronicle_ready": session != null and session.is_chronicle_ready(),
		"tick": 0,
	}
	lines.append("Slot: %d | Skin: %s" % [player_slot, skin_tag])

	if session != null:
		var tick := int(session.chronicle.call(&"get_tick")) if session.is_chronicle_ready() else 0
		var cal := CalendarLib.decompose_tick(tick)
		var slot_ids := session.active_slot_ids()
		data["world_id"] = session.world_id
		data["world_seed_hex"] = RealmRng.to_hex64(session.world_seed)
		data["preset_name"] = session.preset_name
		data["ironman"] = session.ironman
		data["tick"] = tick
		data["calendar"] = cal
		data["active_slots"] = slot_ids
		lines.append("World: %s (seed 0x%s, world=%s, ironman=%s)" % [
			session.world_id,
			RealmRng.to_hex64(session.world_seed),
			JourneyRules.world_name(session.preset_name),
			"true" if session.ironman else "false",
		])
		lines.append("Chronicle: ready=%s | tick=%d (%s, Year %d %s %s %s)" % [
			"true" if session.is_chronicle_ready() else "false",
			tick,
			String(cal["season"]),
			int(cal["year"]),
			String(cal["date_display"]),
			String(cal["time_24h"]),
			String(cal["phase"]),
		])
		lines.append("Active slots: %s" % str(slot_ids))
	else:
		lines.append("Session: unbound")

	var nf := _active_feed()
	if nf != null and nf.has_slot(player_slot):
		var t_cnt := nf.get_toasts(player_slot).size()
		var p_cnt := nf.get_pending_toasts(player_slot).size()
		var j_cnt := nf.get_journal(player_slot).size()
		data["feed_toasts"] = t_cnt
		data["feed_pending"] = p_cnt
		data["feed_journal"] = j_cnt
		lines.append("NoticeFeed[slot %d]: toasts=%d, pending=%d, journal=%d" % [player_slot, t_cnt, p_cnt, j_cnt])
	elif nf != null:
		lines.append("NoticeFeed[slot %d]: unregistered" % player_slot)

	if not _subsystems.is_empty():
		var doms := list_subsystem_domains()
		data["live_subsystems"] = _subsystems.size()
		data["subsystem_domains"] = doms
		lines.append("Live Subsystems: %d registered across %d domains (run 'pillars' or 'pillar <id>')" % [_subsystems.size(), doms.size()])

	if _callbacks.has("on_status"):
		var extra_v: Variant = (_callbacks["on_status"] as Callable).call(player_slot)
		if extra_v is Dictionary:
			var ed: Dictionary = extra_v
			var ekeys := ed.keys()
			ekeys.sort()
			for ek in ekeys:
				lines.append("%s: %s" % [String(ek), str(ed[ek])])
			data["extra"] = ed

	return {"ok": true, "lines": lines, "data": data}


func _ensure_knobs_loaded() -> bool:
	if _knobs_loaded:
		return not _knobs_cache.is_empty()
	_knobs_loaded = true
	_knobs_cache.clear()
	var parsed: Variant = DataRoot.load_json(DataRoot.schema_path())
	if not (parsed is Dictionary):
		return false
	var root: Dictionary = parsed
	if not (root.get("knobs") is Array):
		return false
	for kv in (root["knobs"] as Array):
		if kv is Dictionary and (kv as Dictionary).has("key"):
			_knobs_cache.append(kv as Dictionary)
	_knobs_cache.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return String(a["key"]) < String(b["key"])
	)
	return not _knobs_cache.is_empty()


func _cmd_knobs(args: Array[String], _c: DevConsole) -> Dictionary:
	if args.size() > 1:
		return {"ok": false, "error": "usage: knobs [prefix]"}
	var prefix := args[0].to_lower() if args.size() == 1 else ""
	if not _ensure_knobs_loaded():
		return {"ok": false, "error": "config schema not available"}

	var overrides: Dictionary = session.config_overrides if session != null else {}
	if _callbacks.has("on_knobs"):
		var cb_ov: Variant = (_callbacks["on_knobs"] as Callable).call(prefix)
		if cb_ov is Dictionary:
			overrides = cb_ov

	var matched: Array[Dictionary] = []
	for rec: Dictionary in _knobs_cache:
		var k := String(rec["key"])
		if prefix == "" or k.to_lower().begins_with(prefix):
			matched.append(rec)

	var lines: Array[String] = []
	var header := "Knobs matching '%s': %d" % [prefix, matched.size()] if prefix != "" else "Config knobs: %d total" % matched.size()
	lines.append(header)
	var limit := mini(matched.size(), MAX_KNOBS_DISPLAY)
	var keys_out: Array[String] = []
	for i in limit:
		var rec: Dictionary = matched[i]
		var k := String(rec["key"])
		keys_out.append(k)
		var ktype := String(rec.get("type", "?"))
		var has_ov := overrides.has(k)
		var cur_val: Variant = overrides[k] if has_ov else rec.get("default", null)
		var tag := " [override]" if has_ov else ""
		lines.append("  %s (%s) = %s%s" % [k, ktype, str(cur_val), tag])
	if matched.size() > limit:
		lines.append("  ... (%d more; pass a more specific prefix)" % (matched.size() - limit))

	return {
		"ok": true,
		"prefix": prefix,
		"match_count": matched.size(),
		"shown_keys": keys_out,
		"lines": lines,
	}


func _cmd_tick(args: Array[String], _c: DevConsole) -> Dictionary:
	if args.size() != 1:
		return {"ok": false, "error": "usage: tick <positive_int>"}
	var raw := args[0]
	if not raw.is_valid_int():
		return {"ok": false, "error": "tick count must be an integer, got '%s'" % raw}
	var n := raw.to_int()
	if n <= 0:
		return {"ok": false, "error": "tick count must be > 0, got %d" % n}
	if n > MAX_TICK_STEP:
		return {"ok": false, "error": "tick count %d exceeds safe cap %d" % [n, MAX_TICK_STEP]}

	var new_tick := 0
	if session != null and session.is_chronicle_ready() and session.chronicle.has_method(&"run_to_tick") and session.chronicle.has_method(&"get_tick"):
		var cur_t := int(session.chronicle.call(&"get_tick"))
		session.chronicle.call(&"run_to_tick", cur_t + n)
		new_tick = int(session.chronicle.call(&"get_tick"))
		if _callbacks.has("on_tick"):
			(_callbacks["on_tick"] as Callable).call(n, new_tick)
	elif session != null and session.is_chronicle_ready() and session.chronicle.has_method(&"step"):
		session.chronicle.call(&"step", n)
		new_tick = int(session.chronicle.call(&"get_tick"))
		if _callbacks.has("on_tick"):
			(_callbacks["on_tick"] as Callable).call(n, new_tick)
	elif _callbacks.has("on_tick"):
		var cb_res: Variant = (_callbacks["on_tick"] as Callable).call(n, player_slot)
		if cb_res is Dictionary:
			if not bool((cb_res as Dictionary).get("ok", true)):
				return {"ok": false, "error": String((cb_res as Dictionary).get("error", "tick callback failed"))}
			new_tick = int((cb_res as Dictionary).get("tick", n))
		elif cb_res is int:
			new_tick = int(cb_res)
		else:
			new_tick = n
	else:
		return {"ok": false, "error": "no live Chronicle or on_tick callback bound"}

	var cal := CalendarLib.decompose_tick(new_tick)
	var msg := "Advanced +%d ticks -> tick %d (Year %d %s, %s %s %s)" % [
		n,
		new_tick,
		int(cal["year"]),
		String(cal["season"]),
		String(cal["date_display"]),
		String(cal["time_24h"]),
		String(cal["phase"]),
	]
	return {
		"ok": true,
		"ticks_advanced": n,
		"tick": new_tick,
		"calendar": cal,
		"lines": [msg],
	}


static func _parse_kv_args(args: Array[String], start_idx: int) -> Dictionary:
	var ctx: Dictionary = {}
	var free_words: Array[String] = []
	for i in range(start_idx, args.size()):
		var tok := args[i]
		var eq := tok.find("=")
		if eq > 0:
			var k := tok.substr(0, eq).strip_edges().to_lower()
			var raw_v := tok.substr(eq + 1)
			var low_v := raw_v.to_lower()
			if low_v == "true":
				ctx[k] = true
			elif low_v == "false":
				ctx[k] = false
			elif raw_v.is_valid_int():
				ctx[k] = raw_v.to_int()
			elif raw_v.is_valid_float():
				ctx[k] = raw_v.to_float()
			else:
				ctx[k] = raw_v
		else:
			free_words.append(tok)
	if not free_words.is_empty() and not ctx.has("text"):
		ctx["text"] = " ".join(free_words)
	return ctx


func _resolve_canonical_deed(nf: NoticeFeed, raw_kind: String) -> String:
	var direct := nf.entry_for_deed(raw_kind)
	if not direct.is_empty():
		return String(direct["key"]).trim_prefix("deed.")
	var q := raw_kind.trim_prefix("deed.").to_lower()
	for entry: Dictionary in nf.all_entries():
		if String(entry.get("block", "")) == "deeds":
			var dk := String(entry.get("key", "")).trim_prefix("deed.")
			if dk.to_lower() == q:
				return dk
	return ""


func _resolve_canonical_event(nf: NoticeFeed, raw_kind: String) -> String:
	var direct := nf.entry_for_event(raw_kind)
	if not direct.is_empty():
		return String(direct["key"]).trim_prefix("event.")
	var q := raw_kind.trim_prefix("event.").to_lower()
	for entry: Dictionary in nf.all_entries():
		if String(entry.get("block", "")) == "world_events":
			var ek := String(entry.get("key", "")).trim_prefix("event.")
			if ek.to_lower() == q:
				return ek
	return ""


func _current_tick() -> int:
	if session != null and session.is_chronicle_ready():
		return int(session.chronicle.call(&"get_tick"))
	return 0


func _cmd_deed(args: Array[String], _c: DevConsole) -> Dictionary:
	if args.is_empty():
		return {"ok": false, "error": "usage: deed <kind> [witnessed=true|false settlement_id=N text=...]"}
	var nf := _active_feed()
	if nf == null:
		return {"ok": false, "error": "no NoticeFeed bound"}
	if not nf.has_slot(player_slot):
		return {"ok": false, "error": "player_slot %d is not registered on NoticeFeed" % player_slot}

	var canonical := _resolve_canonical_deed(nf, args[0])
	if canonical == "":
		return {"ok": false, "error": "unknown deed kind '%s'" % args[0]}

	var ctx := _parse_kv_args(args, 1)
	if not ctx.has("tick"):
		ctx["tick"] = _current_tick()
	if not ctx.has("is_actor"):
		ctx["is_actor"] = true
	if not ctx.has("player_caused"):
		ctx["player_caused"] = true
	if ctx.has("traced") and not ctx.has("traced_to_player"):
		ctx["traced_to_player"] = bool(ctx["traced"])

	var pushed := nf.push_deed(player_slot, canonical, ctx)
	if not bool(pushed.get("ok", false)):
		return {"ok": false, "error": String(pushed.get("error", "push_deed failed"))}

	if _callbacks.has("on_deed"):
		(_callbacks["on_deed"] as Callable).call(player_slot, canonical, ctx)

	return {
		"ok": true,
		"deed": canonical,
		"slot": player_slot,
		"routed": String(pushed.get("routed", "")),
		"result": pushed,
		"lines": ["Deed '%s' pushed to slot %d -> routed=%s" % [canonical, player_slot, String(pushed.get("routed", ""))]],
	}


func _cmd_notice(args: Array[String], _c: DevConsole) -> Dictionary:
	if args.is_empty():
		return {"ok": false, "error": "usage: notice <event_kind | situation:stage> [key=value | text...]"}
	var nf := _active_feed()
	if nf == null:
		return {"ok": false, "error": "no NoticeFeed bound"}
	if not nf.has_slot(player_slot):
		return {"ok": false, "error": "player_slot %d is not registered on NoticeFeed" % player_slot}

	var raw_kind := args[0]
	var ctx := _parse_kv_args(args, 1)
	if not ctx.has("tick"):
		ctx["tick"] = _current_tick()

	var pushed: Dictionary = {}
	var resolved_label := raw_kind

	# Support situation syntax: "siege:boil" or "situation.siege.boil"
	if raw_kind.find(":") > 0:
		var parts := raw_kind.split(":", false)
		if parts.size() != 2:
			return {"ok": false, "error": "invalid situation notice syntax '%s' (expected kind:stage)" % raw_kind}
		var sk := parts[0].to_lower()
		var st := parts[1].to_lower()
		pushed = nf.push_situation(player_slot, sk, st, ctx)
		resolved_label = "situation.%s.%s" % [sk, st]
	elif raw_kind.begins_with("situation."):
		var parts := raw_kind.trim_prefix("situation.").split(".", false)
		if parts.size() != 2:
			return {"ok": false, "error": "invalid situation notice '%s'" % raw_kind}
		var sk := parts[0].to_lower()
		var st := parts[1].to_lower()
		pushed = nf.push_situation(player_slot, sk, st, ctx)
		resolved_label = "situation.%s.%s" % [sk, st]
	elif raw_kind.begins_with("deed."):
		var dk := _resolve_canonical_deed(nf, raw_kind)
		if dk == "":
			return {"ok": false, "error": "unknown notice deed '%s'" % raw_kind}
		pushed = nf.push_deed(player_slot, dk, ctx)
		resolved_label = "deed." + dk
	else:
		var ek := _resolve_canonical_event(nf, raw_kind)
		if ek == "":
			return {"ok": false, "error": "unknown notice kind '%s'" % raw_kind}
		pushed = nf.push_event(player_slot, ek, ctx)
		resolved_label = "event." + ek

	if not bool(pushed.get("ok", false)):
		return {"ok": false, "error": String(pushed.get("error", "notice push failed"))}

	if _callbacks.has("on_notice"):
		(_callbacks["on_notice"] as Callable).call(player_slot, resolved_label, ctx)

	return {
		"ok": true,
		"notice": resolved_label,
		"slot": player_slot,
		"routed": String(pushed.get("routed", "")),
		"result": pushed,
		"lines": ["Notice '%s' pushed to slot %d -> routed=%s" % [resolved_label, player_slot, String(pushed.get("routed", ""))]],
	}


func _resolve_safe_slot_path(raw_slot: String) -> Dictionary:
	var stem := raw_slot.strip_edges().trim_suffix(SaveGame.SAVE_EXT)
	if stem == "":
		return {"ok": false, "error": "save slot name cannot be empty"}
	var fname := stem + SaveGame.SAVE_EXT
	var verr := SaveGame.validate_slot_filename(fname)
	if verr != "":
		return {"ok": false, "error": "invalid save slot '%s': %s" % [raw_slot, verr]}
	if save_dir.strip_edges() == "":
		return {"ok": false, "error": "save_dir is not configured on DevConsole"}
	var raw_dir := ProjectSettings.globalize_path(save_dir) if (save_dir.begins_with("res://") or save_dir.begins_with("user://")) else save_dir
	var abs_dir := raw_dir.replace("\\", "/").simplify_path().trim_suffix("/")
	var target := abs_dir.path_join(fname).simplify_path()
	if target.get_base_dir() != abs_dir or target.get_file() != fname:
		return {"ok": false, "error": "save slot path escapes save_dir"}
	return {"ok": true, "stem": stem, "filename": fname, "dir": abs_dir, "path": target}


func _cmd_save(args: Array[String], _c: DevConsole) -> Dictionary:
	if args.size() != 1:
		return {"ok": false, "error": "usage: save <slot>"}
	var resolved := _resolve_safe_slot_path(args[0])
	if not bool(resolved["ok"]):
		return {"ok": false, "error": String(resolved["error"])}
	var target_path := String(resolved["path"])
	var stem := String(resolved["stem"])

	var sres: Dictionary
	if _callbacks.has("on_save"):
		var cb_v: Variant = (_callbacks["on_save"] as Callable).call(stem, target_path)
		sres = cb_v if cb_v is Dictionary else {"ok": bool(cb_v), "error": "" if bool(cb_v) else "on_save callback failed"}
	elif session != null:
		sres = session.save_to_file(target_path, {"label": stem})
	else:
		return {"ok": false, "error": "no GameSession or on_save callback bound"}

	if not bool(sres.get("ok", false)):
		return {"ok": false, "error": String(sres.get("error", "save failed"))}

	return {
		"ok": true,
		"slot": stem,
		"path": target_path,
		"lines": ["Saved slot '%s' -> %s" % [stem, target_path]],
	}


func _cmd_load(args: Array[String], _c: DevConsole) -> Dictionary:
	if args.size() != 1:
		return {"ok": false, "error": "usage: load <slot>"}
	var resolved := _resolve_safe_slot_path(args[0])
	if not bool(resolved["ok"]):
		return {"ok": false, "error": String(resolved["error"])}
	var target_path := String(resolved["path"])
	var stem := String(resolved["stem"])

	var lres: Dictionary
	if _callbacks.has("on_load"):
		var cb_v: Variant = (_callbacks["on_load"] as Callable).call(stem, target_path)
		lres = cb_v if cb_v is Dictionary else {"ok": bool(cb_v), "error": "" if bool(cb_v) else "on_load callback failed"}
	elif session != null:
		if not FileAccess.file_exists(target_path):
			return {"ok": false, "error": "save slot '%s' not found at %s" % [stem, target_path]}
		lres = session.load_from_file(target_path)
		if bool(lres.get("ok", false)) and _feed_tracks_session:
			notice_feed = session.notice_feed
	else:
		return {"ok": false, "error": "no GameSession or on_load callback bound"}

	if not bool(lres.get("ok", false)):
		return {"ok": false, "error": String(lres.get("error", "load failed"))}

	return {
		"ok": true,
		"slot": stem,
		"path": target_path,
		"lines": ["Loaded slot '%s' <- %s" % [stem, target_path]],
	}


func _cmd_skin(args: Array[String], _c: DevConsole) -> Dictionary:
	if args.size() != 1:
		return {"ok": false, "error": "usage: skin <culture|neutral|dark|dark_rot>"}
	var req := args[0].strip_edges().to_lower().replace("-", "_")
	var rot := false
	var target_skin := req
	if req == "dark_rot":
		target_skin = "dark"
		rot = true
	else:
		var known := SkinLib.known_skin_ids()
		if not (target_skin in known):
			return {
				"ok": false,
				"error": "unknown skin '%s' (valid: %s, dark_rot)" % [args[0], ", ".join(known)],
			}

	active_skin_id = target_skin
	active_rot_ground = rot
	_refresh_theme()
	skin_requested.emit(active_skin_id, active_rot_ground)
	if _callbacks.has("on_skin"):
		(_callbacks["on_skin"] as Callable).call(active_skin_id, active_rot_ground)

	var label := "dark_rot" if rot else active_skin_id
	return {
		"ok": true,
		"skin_id": active_skin_id,
		"rot_ground": active_rot_ground,
		"lines": ["Applied UI skin '%s'" % label],
	}


func _cmd_clear(args: Array[String], _c: DevConsole) -> Dictionary:
	if not args.is_empty():
		return {"ok": false, "error": "usage: clear"}
	clear_log()
	return {"ok": true, "lines": []}


# ------------------------------------------------------------------------------
# Inspection Helpers
# ------------------------------------------------------------------------------

func get_contrast_report() -> Dictionary:
	_ensure_built()
	if active_spec.is_empty():
		_refresh_theme()
	var ground: Color = active_spec.get("ground_color", Color.html("#16110c"))
	var ink: Color = active_spec.get("ink_color", Color.html("#ede6d6"))
	var muted: Color = active_spec.get("muted_ink_color", Color.html("#c4b69e"))
	var body_r := SkinLib.contrast_ratio(ink, ground)
	var muted_r := SkinLib.contrast_ratio(muted, ground)
	return {
		"skin_id": active_skin_id,
		"rot_ground_active": active_rot_ground,
		"body_contrast": body_r,
		"muted_contrast": muted_r,
		"passes_wcag_aa": body_r >= SkinLib.MIN_WCAG_BODY_CONTRAST and muted_r >= SkinLib.MIN_WCAG_BODY_CONTRAST,
	}


func is_all_upright() -> bool:
	_ensure_built()
	if absf(rotation) > 0.0001:
		return false
	for node: Control in [_frame, _title_label, _meta_label, _log_panel, _log_view, _hint_label, _prompt_label, _input_edit, _submit_btn]:
		if node != null and absf(node.rotation) > 0.0001:
			return false
	return true
