extends SceneTree
## Cloud Z, QA audit 1 item 7 ("the first hour": goal, notices, order of things). A first-timer's first sixty game
## minutes, played as QA's first-timer plays them (tests/qa/qa_play_firsttimer60.gd on the QA branch, run B): New
## Journey by its buttons, the start choice by its key, the move keys held toward a round of spots in town, E pressed
## only under a prompt, the first button on every card, Esc out. Counted per ten played minutes:
##   FH1  notices on screen (the feedback line's new lines and the notice bar's new cards) <= notices_per_window
##        (data/ui/first_hour.json, 4)
##   FH2  new proper names on screen (toasts, notices, prompts, the cards E opened, the goal line, the place banner)
##        <= names_per_window (8)
##   FH3  a goal line on screen at every sample when no window or card is up, never empty
##   FH5  at most one new system (companions, pets, the stage, land, crafts...: data/ui/first_hour.json new_systems) has
##        its words come up in any gap_min (10) played minutes (QA audit 2 #5: three between 30 and 39)
##   FH4  0 SCRIPT ERROR, the hour played (>= 60 minutes) and the player moved by keys
## A name is a run of capitalised words (joined by "of"/"the": "Alden of Oakhaven") not the first of its sentence, or that begins one but never appears in lower
## case in the game's player strings and dialogue (ui/strings/en_ui.json, data/dialogue): "Vespera" is a name, "Look"
## and "The" are not. The arrival digest (news on reaching a place) counts as one notice.
## The planted fault (`-- --planted`): the pacing gate off (ValleyFirstHour.planted_no_pacing); FH1 or FH2 must fail.
##
## With `-- --whole` he reads every card and presses none of its buttons, so no contest or errand takes half an hour of the hour away:
##   FH6  every ten minutes of the hour were on the screen (planted, `--whole --skip`: half an hour passes at once, FH6 must fail)
## `--from=N` begins his round of the town at its Nth spot: other people, other things first.
##
##   godot --headless --path game --script res://tests/z/test_z_first_hour.gd [-- --planted] [-- --whole --from=4]   (3-5 min; whole: 10)

const DoorTest := preload("res://tests/slice_ws2/test_flagon_door.gd")
const LJ := preload("res://tests/life/life_journey.gd")

## QA's first-timer's town round (tests/qa/qa_play_firsttimer.gd TOWN).
const TOWN := [Vector3(-8.5, 0, 6.5), Vector3(-6, 0, -18), Vector3(6.5, 0, -20.5), Vector3(-20, 0, -14),
	Vector3(-22, 0, 9), Vector3(21.75, 0, 18), Vector3(31, 0, 12), Vector3(29, 0, -11.75), Vector3(0, 0, -40),
	Vector3(-40, 0, -5), Vector3(45, 0, 20), Vector3(10, 0, 30)]
const FLAGON_FORECOURT := Vector3(-22, 0, -14.4)
const FIRST_HOUR_SCRIPT := "res://scenes/valley/valley_first_hour.gd"


class ErrorTrap extends Logger:
	var lines: Array[String] = []
	var count := 0

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		count += 1
		if lines.size() < 30:
			lines.append("%s:%d %s %s %s" % [file.get_file(), line, function, code.left(160), rationale.left(160)])

	func _log_message(_message: String, _error: bool) -> void:
		pass


var _passed := 0
var _failed := 0
var _planted := false
var _whole := false
var _skip := false
var _from := 0
var trap := ErrorTrap.new()
var v: LivingValley = null
var launcher: RealmLauncher = null
var t0_tick := 0
var bins := {}                    # ten-minute window -> {notices, names, samples, goal_missing, name_list}
var names_seen := {}
var common := {}                  # lower-case words of the player strings
var notices: Array = []           # {played, text}
var goal_texts := {}
var _last_toast_text := ""
var _last_prompt := ""
var _last_card := ""
var _last_goal := ""
var _last_banner := ""
var _last_digest := ""
var _bar_seen_n := 0
var _bar_seen := {}
var tried_prompts := {}
var keys_walks := 0
var systems_seen := {}            # system -> played minute its words first came up
var _limits := {}


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_planted = OS.get_cmdline_user_args().has("--planted")
	_whole = OS.get_cmdline_user_args().has("--whole")
	_skip = OS.get_cmdline_user_args().has("--skip")
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--from="):
			_from = arg.trim_prefix("--from=").to_int()
	OS.add_logger(trap)
	_run.call_deferred()


func _gate(gid: String, cond: bool, title: String, detail: Variant = "") -> void:
	print("  [%s] [%s] %s -- %s" % ["PASS" if cond else "FAIL", gid, title, str(detail)])
	if cond:
		_passed += 1
	else:
		_failed += 1


# ------------------------------------------------------------------ eyes (after qa_play_lib.gd)

func chron() -> int:
	return int(v.session._current_chronicle_tick()) if v != null and v.session != null else 0


## The minute the player sees: the Chronicle's (it moves in whole hours) refined by the sky clock.
func tick() -> int:
	var c := chron()
	var rig: Variant = v.get(&"atmosphere_rig") if v != null else null
	if rig == null:
		return c
	var d := posmod(int(float(rig.call(&"get_hour")) * 60.0) - posmod(c, 1440), 1440)
	if d > 720:
		d -= 1440
	return c + d


func played_min() -> int:
	return tick() - t0_tick


func _bin() -> Dictionary:
	var b := int(maxi(0, played_min()) / 10)
	if not bins.has(b):
		bins[b] = {"notices": 0, "names": 0, "samples": 0, "goal_missing": 0, "name_list": [], "texts": []}
	return bins[b]


func _load_common() -> void:
	var rx := RegEx.create_from_string("\\b[a-z][a-z']{2,}\\b")
	var srcs: Array[String] = ["res://ui/strings/en_ui.json"]
	for f: String in DirAccess.get_files_at(DataRoot.path("dialogue")):
		if f.ends_with(".json"):
			srcs.append(DataRoot.path("dialogue").path_join(f))
	for p: String in srcs:
		for m: RegExMatch in rx.search_all(FileAccess.get_file_as_string(p)):
			common[m.get_string()] = true


## The proper names in `text`: capitalised words not at a sentence's start, or at one but never in lower case. A run of
## them, side by side or joined by "of" / "the", is one name ("Alden of Oakhaven", "Eastgate Cottage", "Tithe Granary"):
## QA's limit is eight new names in ten minutes, not eight capitalised words.
func names_in(text: String) -> Array:
	var out: Array = []
	var runs: Array = []                      # [start, end, name]
	for t: Array in _name_words(text):
		if not runs.is_empty():
			var gap := text.substr(int(runs.back()[1]), int(t[0]) - int(runs.back()[1]))
			if gap == " " or gap == " of " or gap == " the ":
				runs.back()[1] = t[1]
				runs.back()[2] = text.substr(int(runs.back()[0]), int(t[1]) - int(runs.back()[0]))
				continue
		runs.append([t[0], t[1], t[2]])
	for r: Array in runs:
		var nm := String(r[2]).trim_suffix("'s").trim_suffix("'")
		if not out.has(nm):
			out.append(nm)
	return out


## The capitalised words of `text` that are names by the rule above: [start, end, word].
func _name_words(text: String) -> Array:
	var out: Array = []
	var rx := RegEx.create_from_string("[A-Z][a-z']{2,}")
	for m: RegExMatch in rx.search_all(text):
		var w := m.get_string().trim_suffix("'s").trim_suffix("'")
		var s := m.get_start()
		if s > 0 and text.substr(s - 1, 1).is_valid_identifier():
			continue                          # inside a word (McX, an id)
		var before := text.substr(0, s).strip_edges()
		var initial := before == "" or before.ends_with(".") or before.ends_with("!") or before.ends_with("?") \
				or before.ends_with(":") or before.ends_with("]") or before.ends_with("'") or before.ends_with("\"") \
				or before.ends_with("|") or before.ends_with("—") or before.ends_with("-") or before.ends_with("◆") \
				or before.ends_with("(")
		if initial and common.has(w.to_lower()):
			continue
		if w.length() >= 3:
			out.append([s, s + w.length(), w])
	return out


func _note(text: String, src: String) -> void:
	for w: String in names_in(text):
		if not names_seen.has(w):
			names_seen[w] = "%d %s" % [played_min(), src]
			var b := _bin()
			b["names"] = int(b["names"]) + 1
			(b["name_list"] as Array).append(w)


func _notice(text: String, src: String) -> void:
	var b := _bin()
	b["notices"] = int(b["notices"]) + 1
	(b["texts"] as Array).append("[%d %s] %s" % [played_min(), src, text.left(90)])
	notices.append({"played": played_min(), "text": text})
	print("    NOTICE [+%dm %s] %s" % [played_min(), src, text.left(140)])
	_note(text, src)


func _card_text() -> String:
	var card: Control = v.hud_orchestrator.interaction_card if v.hud_orchestrator != null else null
	if card == null or not bool(card.call(&"is_open")):
		return ""
	var spec: Dictionary = card.get(&"_spec")
	return "%s. %s" % [String(spec.get("title", "")), String(spec.get("body", ""))]


func goal_label() -> Label:
	return v.hud.find_child("GoalWords", true, false) as Label if v.hud != null else null


func observe() -> void:
	if v == null or v.hud == null:
		return
	var lbl: Label = v.hud.get(&"_status_toast_lbl")
	var txt := lbl.text if lbl != null else ""
	if txt != _last_toast_text:
		var old := _last_toast_text.split("\n")
		for line: String in txt.split("\n"):
			if line.strip_edges() != "" and not old.has(line):
				_notice(line, "line")
		_last_toast_text = txt
	var bar: Variant = v.hud_orchestrator.get(&"notice_toast_bar") if v.hud_orchestrator != null else null
	if bar is Object and is_instance_valid(bar):
		var texts: Variant = (bar as Object).get(&"shown_texts")
		if texts is Array:
			while _bar_seen_n < (texts as Array).size():   # every card the bar put up, even one gone the same frame
				_notice(String((texts as Array)[_bar_seen_n]), "notice")
				_bar_seen_n += 1
		else:                                              # a tree without the count (before cloud Z): the cards up now
			for rec: Dictionary in (bar as Object).get(&"_active_toasts"):
				if not _bar_seen.has(int(rec.get("seq", 0))):
					_bar_seen[int(rec.get("seq", 0))] = true
					_notice(String(rec.get("text", "")), "notice")
	if bar is Object and is_instance_valid(bar):
		var dg := "\n".join(PackedStringArray((bar as Object).get(&"_digest_lines"))) if int((bar as Object).call(&"visible_digest_line_count")) > 0 else ""
		if dg != _last_digest:
			_last_digest = dg
			if dg != "":
				_notice(dg.replace("\n", " / "), "digest")
	var pr := v.hud.prompt_text() if v.hud.is_prompt_visible() else ""
	if pr != _last_prompt:
		_last_prompt = pr
		_note(pr, "prompt")
	if pr != "" and not v._is_any_modal_open():
		var sys := _system_up(pr)
		if sys != "" and not systems_seen.has(sys):
			systems_seen[sys] = played_min()
			print("    NEW SYSTEM [+%dm] %s: '%s'" % [played_min(), sys, pr])
	var ct := _card_text()
	if ct != _last_card:
		_last_card = ct
		_note(ct, "card")
	var bt: Label = v.hud.get(&"_location_title_lbl")
	var bn := bt.text if bt != null and bt.is_visible_in_tree() else ""
	if bn != _last_banner:
		_last_banner = bn
		_note(bn, "banner")
	var gl := goal_label()
	# (once he is through the Flagon's door the valley is parked behind him, and its lines are nobody's to read)
	var play_view := launcher.active_world == v and not v._is_any_modal_open() and not ValleyOrientation.is_asking(v) and not ValleyArrival.is_arriving(v) \
			and not v.hud.is_any_overlay_open()
	if play_view:
		var b := _bin()
		b["samples"] = int(b["samples"]) + 1
		# The guided road's corner card tells the same goal while it is open, and the line steps aside for it.
		var ov: OnboardingOverlay = v.hud_orchestrator.onboarding_overlay
		var on_card := ov != null and ov.has_quest_beat(v.local_slot) and ov.is_effectively_visible(v.local_slot) and ov.is_visible_in_tree()
		var shown := on_card or (gl != null and gl.is_visible_in_tree() and gl.text.strip_edges() != "")
		if not shown:
			b["goal_missing"] = int(b["goal_missing"]) + 1
		elif gl != null and gl.is_visible_in_tree() and gl.text != _last_goal:
			_last_goal = gl.text
			goal_texts[gl.text] = played_min()
			print("    GOAL [+%dm] %s" % [played_min(), gl.text])
			_note(gl.text, "goal")


## The system whose words are up: the valley's pick by its kind, or the system that reads the key itself by its own words.
func _system_up(pr: String) -> String:
	if not v.hud.prompt_is_manual():
		return ValleyFirstHour.system_of(v.key_use().get("pick", {}) as Dictionary)
	var fam := ValleyFamily.of(v)
	var own := {"soldiers": [ValleyWarBand.of(v), ValleySellswords.of(v), ValleyMusterField.of(v)], "boats": [ValleyWater.of(v)],
		"land": [ValleyHomestead.of(v)], "horses": [ValleyMounts.of(v)]}
	for sys: String in own:
		for n: Variant in own[sys]:
			if n is Object and is_instance_valid(n) and String((n as Object).get(&"last_prompt")) == pr:
				return sys
	return String(ValleyFamily.PACED_AS.get(String(fam.key_target(v.local_slot).get("kind", "")), "")) if fam != null else ""


func frames(n: int) -> void:
	for _i in n:
		await process_frame
		observe()


# ------------------------------------------------------------------ hands (after qa_play_lib.gd)

func key(kc: Key) -> void:
	for pressed: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = kc
		ev.physical_keycode = kc
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await frames(1 if pressed else 2)


func action_key(action: StringName) -> void:
	for down: bool in [true, false]:
		var ev := InputEventAction.new()
		ev.action = action
		ev.pressed = down
		ev.strength = 1.0 if down else 0.0
		Input.parse_input_event(ev)
		await frames(2)


func hud_prompt() -> String:
	return v.hud.prompt_text() if v.hud != null and v.hud.is_prompt_visible() else ""


func fresh_prompt() -> String:
	var pr := hud_prompt()
	if pr == "" or v._is_any_modal_open():
		return ""
	if tried_prompts.has(pr) and played_min() - int(tried_prompts[pr]) < 120:
		return ""
	return pr


func look_at(to: Vector3) -> void:
	var p := v.player_actor.global_position
	var d := Vector2(to.x - p.x, to.z - p.z)
	if d.length() < 0.01:
		return
	if v.player_ctrl != null:
		v.player_ctrl.cam_yaw = atan2(-d.x, -d.y)
	LJ.face(v, to)


## Holds W (and Shift) with the camera turned toward `to`; stops at a fresh prompt, a window, a wall.
func walk_keys(to: Vector3, stop := 2.0, max_s := 60.0) -> float:
	var start := Time.get_ticks_msec()
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	var best := INF
	var best_frame := 0
	var nframe := 0
	var left := 999.0
	while true:
		var p := v.player_actor.global_position
		left = Vector2(to.x - p.x, to.z - p.z).length()
		if left <= stop or Time.get_ticks_msec() - start > int(max_s * 1000.0) or v._is_any_modal_open() or fresh_prompt() != "":
			break
		look_at(to)
		await physics_frame
		observe()
		nframe += 1
		if left < best - 0.5:
			best = left
			best_frame = nframe
		elif nframe - best_frame > 240:
			break
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	await frames(2)
	keys_walks += 1
	return left


func close_all() -> void:
	for _i in 6:
		if not v._is_any_modal_open():
			return
		await key(KEY_ESCAPE)
	if v.pause_menu != null and v.pause_menu.visible:
		await key(KEY_ESCAPE)


## E on the prompt; on a card the first button, up to two in a row; then Esc out.
func use_prompt() -> void:
	tried_prompts[hud_prompt()] = played_min()
	print("    E on '%s' [+%dm]" % [hud_prompt(), played_min()])
	await key(KEY_E)
	await frames(6)
	if _whole:
		await frames(90)                 # he reads it
	for _d in (0 if _whole else 2):
		var ids := LJ.card_ids(v)
		if ids.is_empty():
			break
		LJ.press_card(v, ids[0])
		await frames(9)
		if not v._is_any_modal_open():
			break
	await close_all()


## He went in at the Flagon's door: a look round, and out again (the door opened for him, the room has no part in this test).
func _out_of_the_inn() -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 60000 and (launcher.active_world == null or launcher.active_world is LivingValley or launcher.active_world.get(&"pc") == null):
		await process_frame
	for _i in 300:
		await process_frame
	launcher.leave_interior_veiled({})
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 120000 and not (launcher.active_world is LivingValley and (launcher.active_world as LivingValley)._ready_done):
		await process_frame
	v = launcher.active_world as LivingValley
	await frames(60)


func roam(until_min: int, max_real_s: float) -> void:
	var start := Time.get_ticks_msec()
	var i := _from
	while played_min() < until_min and Time.get_ticks_msec() - start < int(max_real_s * 1000.0):
		if v._in_dungeon:
			await walk_keys(v.player_actor.global_position + Vector3(0, 0, 6), 1.0, 4.0)
			await key(KEY_E)               # up the stair again (E takes the way out from anywhere below)
			await frames(30)
			continue
		if launcher.active_scene_id == "inn":
			await _out_of_the_inn()
			continue
		var to: Vector3 = TOWN[i % TOWN.size()]
		await walk_keys(to, 2.0, 60.0)
		if fresh_prompt() != "":
			await use_prompt()
		else:
			i += 1


# ------------------------------------------------------------------ the hour

func _boot() -> bool:
	var tmp := OS.get_user_data_dir().path_join("z_first_hour_tmp")
	DoorTest._rm_tree(tmp)
	DirAccess.make_dir_recursive_absolute(tmp)
	launcher = DoorTest.make_launcher(self, tmp, "fh")
	for _i in 6:
		await process_frame
	var menu: Node = launcher.get(&"menu_node")
	var nb := menu.find_child("NewGameButton", true, false) as Button if menu != null else null
	if nb == null:
		print("  no New Journey button")
		return false
	nb.pressed.emit()                     # the title's New Journey plaque, clicked
	for _i in 10:
		await process_frame
	var qb := menu.find_child("WizardQuickBeginButton", true, false) as Button
	if qb == null:
		print("  no Begin Journey button")
		return false
	qb.pressed.emit()                     # the wizard's Begin Journey, clicked with every default
	var t0 := Time.get_ticks_msec()
	while not (launcher.get(&"active_world") is LivingValley) and Time.get_ticks_msec() - t0 < 120000:
		await process_frame
	v = launcher.get(&"active_world") as LivingValley
	if v == null or v.session == null:
		print("  Begin did not reach the valley")
		return false
	t0_tick = tick()
	t0 = Time.get_ticks_msec()
	while not ValleyOrientation.is_asking(v) and Time.get_ticks_msec() - t0 < 60000:
		await frames(1)
	t0 = Time.get_ticks_msec()
	while ValleyOrientation.is_asking(v) and Time.get_ticks_msec() - t0 < 15000:
		var t1 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t1 < 800:    # a reader's pause (the panel is deaf for its first moment)
			await frames(1)
		await action_key(&"dialogue_choice_1")     # "Show me the valley": the guided road, as a first-timer takes it
	await frames(30)
	return true


## The pacing gate off (or back on) by its script's switch; read by name so the test also runs on a tree without the
## gate (the measurement before the fix).
func _set_planted(on: bool) -> void:
	if ResourceLoader.exists(FIRST_HOUR_SCRIPT):
		(load(FIRST_HOUR_SCRIPT) as GDScript).set(&"planted_no_pacing", on)


func _run() -> void:
	print("==========================================================================")
	print("REALMGDX -- CLOUD Z: THE FIRST HOUR (one goal on screen; notices and names paced)%s" % (" [PLANTED: pacing off]" if _planted else ""))
	print("==========================================================================")
	ValleyArrival.ask_without_window = true
	_set_planted(_planted)
	var raw: Variant = DataRoot.load_json("ui/first_hour.json")
	_limits = raw as Dictionary if raw is Dictionary else {}
	_load_common()
	var wall := Time.get_ticks_msec()
	if not await _boot():
		_gate("FH0", false, "New Journey by its buttons reaches the valley")
		return _end()
	print("  arrived: +%dm, prompt '%s'" % [played_min(), hud_prompt()])
	await frames(60)
	await walk_keys(FLAGON_FORECOURT, 2.0, 60.0)
	if fresh_prompt() != "":
		await use_prompt()
	if _skip:
		await roam(20, 480.0)
		ValleyOrientation.pass_minutes(v, 30)
	await roam(60, 1500.0 if _whole else 480.0)
	var cap_n := int(_limits.get("notices_per_window", 4))
	var cap_names := int(_limits.get("names_per_window", 8))
	print("  ten-minute windows (played minutes): notices / new names / goal samples / goal missing")
	var ks := bins.keys()
	ks.sort()
	var worst_n := 0
	var worst_names := 0
	var samples := 0
	var missing := 0
	for b: int in ks:
		if b > 5:
			continue
		var x: Dictionary = bins[b]
		print("   %3d-%3d  notices %2d  names %2d  samples %5d  missing %d  %s" % [b * 10, b * 10 + 9, int(x.notices), int(x.names),
			int(x.samples), int(x.goal_missing), str(x.name_list)])
		for t: String in x.texts:
			print("            " + t)
		worst_n = maxi(worst_n, int(x.notices))
		worst_names = maxi(worst_names, int(x.names))
		samples += int(x.samples)
		missing += int(x.goal_missing)
	print("  goals shown: %s" % str(goal_texts))
	print("  wall %.0f s, played %d min" % [(Time.get_ticks_msec() - wall) / 1000.0, played_min()])
	_gate("FH1", worst_n <= cap_n, "at most %d notices in any ten minutes of the first hour" % cap_n, "worst %d" % worst_n)
	_gate("FH2", worst_names <= cap_names, "at most %d new names in any ten minutes of the first hour" % cap_names, "worst %d" % worst_names)
	_gate("FH3", samples > 100 and missing == 0, "a goal line on screen at every sample", "%d samples, %d without a goal" % [samples, missing])
	var gap := int((_limits.get("new_systems", {}) as Dictionary).get("gap_min", 10))
	var mins: Array = systems_seen.values().filter(func(m: int) -> bool: return m < 60)
	mins.sort()
	var close := 0
	for i in range(1, mins.size()):
		if int(mins[i]) - int(mins[i - 1]) < gap:
			close += 1
	_gate("FH5", close == 0, "at most one new system in any %d minutes of the first hour" % gap, str(systems_seen))
	if _whole:
		var unseen := range(6).filter(func(b: int) -> bool: return int((bins.get(b, {}) as Dictionary).get("samples", 0)) < 30)
		_gate("FH6", unseen.is_empty(), "every ten minutes of the hour were on the screen", "not seen: %s" % str(unseen.map(func(b: int) -> int: return b * 10)))
	_gate("FH4", trap.count == 0 and played_min() >= 60 and keys_walks > 5, "the hour played by keys, 0 script errors",
		"errors %d %s, played %d, walks %d" % [trap.count, str(trap.lines.slice(0, 5)), played_min(), keys_walks])
	_end()


func _end() -> void:
	_set_planted(false)
	print("--------------------------------------------------------------------------")
	print("FIRST HOUR: %d passed, %d failed%s" % [_passed, _failed, " (planted fault: a FAIL is the expected outcome)" if _planted else ""])
	if launcher != null and is_instance_valid(launcher):
		launcher.queue_free()
	for _i in 3:
		await process_frame
	quit(0 if _failed == 0 else 1)
