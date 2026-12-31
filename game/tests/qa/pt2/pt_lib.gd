extends RefCounted
## QA play audit (cloud QA play 1): a player's hands and eyes over the real walked valley, shared by the three
## player drivers (qa_play_firsttimer.gd, qa_play_explorer.gd, qa_play_fighter.gd). Not a test: preload it.
##
##   const QP := preload("res://tests/qa/qa_play_lib.gd")
##   var p := QP.new(self, "firsttimer")
##   await p.boot(false)                  # New Journey through the wizard (LJ: defaults; true: ZJ every rule on)
##   await p.key(KEY_E)                   # a real key event through Input.parse_input_event (the whole viewport)
##   await p.walk_keys(target)            # hold W with the camera turned toward the target (the controller walks)
##   p.log_row("action", "result")        # a timeline row with the state diff since the last row
##
## Honesty markers in the timeline: every row says HOW the player got there: "keys" (move keys held, camera turned
## as a mouse would), "step" (LifeJourney's body-stepping at walking pace: not the controller), "tp" (teleport), and
## "code" (a call a player cannot make). The drivers count these; a place only reached by tp/code is a finding.

const LJ := preload("res://tests/qa/pt2/pt_journey.gd")
const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")


class ErrorTrap extends Logger:
	var lines: Array[String] = []
	var count := 0
	var warn := 0

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			warn += 1
			return
		count += 1
		if lines.size() < 60:
			lines.append("%s:%d %s %s %s" % [file.get_file(), line, function, code.left(160), rationale.left(160)])

	func _log_message(_message: String, _error: bool) -> void:
		pass


var tree: SceneTree
var tag := ""
var j: Dictionary = {}
var v: LivingValley = null
var trap := ErrorTrap.new()
var rows: Array = []
var toasts: Array = []            # {min, text}
var toast_seen := {}              # text -> times
var _last_toast_text := ""
var _last_prompt := ""
var prompts_seen := {}            # prompt -> times
var prompt_log: Array = []        # {at, text}: each prompt the first time the HUD shows it, in order
var keys_used := {}               # key name -> presses
var panels_seen := {}             # panel id -> opens
var _last_panel := ""
var how := {"keys": 0, "step": 0, "tp": 0, "code": 0}
var _prev: Dictionary = {}
var t0_tick := 0
var errors_at_row := 0
var bins := {}                    # ten-minute bin -> {toasts, prompts:{}, keys, panels:{}, terms:{}}
var terms_seen := {}
var _next_mark := 10
var _in_mark := false
var doing := ""                   # what the player is up to (for the ten-minute rows)
var tried_prompts := {}           # prompt -> played minute it was last tried              # capitalised words seen in toasts / prompts / card titles (new words)


func _init(p_tree: SceneTree, p_tag: String) -> void:
	tree = p_tree
	tag = p_tag
	OS.add_logger(trap)


func boot(all_rules := false, preset := "old_empire", seed_val := 11) -> bool:
	j = await LJ.begin(tree, "qa_" + tag, preset, seed_val)
	v = j.get("v")
	if not bool(j.get("ok", false)) or v == null:
		print("QA BOOT FAILED: " + String(j.get("error", "")))
		return false
	t0_tick = tick()
	_next_mark = 10
	await frames(90)
	_prev = state()
	return true


## Round 3 (AUDIT_2): New Journey by button clicks only, as qa_play_common.gd (play 2) does it: Title's "New Journey"
## button, the seed typed into SeedSpin (so runs compare), the way to begin left open (a reader of nothing) or the
## card `experience_id` clicked, then "Begin Journey". Every press is a Button.pressed emit (a click on it).
var boot_info := {}


func boot_clicks(experience_id := "", seed_val := 11) -> bool:
	for arg: String in OS.get_cmdline_user_args():          # seed=1: the world a new player gets
		if arg.begins_with("seed="):
			seed_val = int(arg.trim_prefix("seed="))
	var tmp := OS.get_user_data_dir().path_join("qa3_" + tag)
	DirAccess.make_dir_recursive_absolute(tmp)
	var launcher: RealmLauncher = FD.make_launcher(tree, tmp, tag)
	# A player's journey: the helper begins its journeys in the OLD room behind the Flagon's door and turns a rule of the door off
	# (QA's own fault until 30 December). rooms=old keeps the helper's way.
	if not Array(OS.get_cmdline_user_args()).has("rooms=old"):
		if ResourceLoader.exists("res://world/region/rooms_switch.gd"):
			var rs := load("res://world/region/rooms_switch.gd") as GDScript
			rs.set(&"new_journeys", rs.get_script_constant_map()["NEW_JOURNEYS"])
		if "one_verb" in FlagonDoor:
			(FlagonDoor as GDScript).set(&"one_verb", true)
	for _i in 4:
		await tree.process_frame
	var menu := launcher.menu_node
	var ng := menu.find_child("NewGameButton", true, false) as Button
	boot_info = {"how": "clicks", "new_game_button": ng != null}
	if ng == null:
		print("QA BOOT FAILED: no NewGameButton on the title")
		return false
	ng.pressed.emit()
	for _i in 3:
		await tree.process_frame
	var spin := menu.find_child("SeedSpin", true, false)
	if spin is SpinBox:
		(spin as SpinBox).value = seed_val
		boot_info["seed_typed"] = seed_val
	for _i in 2:
		await tree.process_frame
	for arg2: String in OS.get_cmdline_user_args():         # preset=dark_age: the world's own card, clicked
		if arg2.begins_with("preset="):
			var pb := menu._preset_cards_buttons.get(arg2.trim_prefix("preset=")) as Button
			boot_info["preset_button"] = pb != null
			if pb != null:
				pb.pressed.emit()
				for _i in 6:
					await tree.process_frame
	if experience_id != "":
		var eb := menu.find_child("Experience_" + experience_id, true, false) as Button
		boot_info["experience_button"] = eb != null
		if eb != null:
			eb.pressed.emit()
		for _i in 2:
			await tree.process_frame
	var qb := menu.find_child("WizardQuickBeginButton", true, false) as Button
	boot_info["begin_button"] = qb != null and qb.visible
	if qb == null:
		print("QA BOOT FAILED: no Begin Journey button")
		return false
	var t_boot := Time.get_ticks_msec()
	qb.pressed.emit()
	for _i in 8:
		await tree.process_frame
	for _i in 30:
		await tree.physics_frame
	boot_info["boot_ms"] = Time.get_ticks_msec() - t_boot
	var st := menu.find_child("WizardStatusLabel", true, false) as Label
	boot_info["status"] = st.text if st != null else ""
	v = launcher.active_world as LivingValley
	j = {"ok": v != null, "launcher": launcher, "v": v, "tmp": tmp}
	if v == null or v.session == null:
		print("QA BOOT FAILED (clicks): %s" % str(boot_info))
		return false
	t0_tick = tick()
	_next_mark = 10
	await frames(90)
	_prev = state()
	print("QA BOOT (clicks) %s" % str(boot_info))
	var fd: Object = FlagonDoor.of(v)
	print("QA ROOM: the evening is in %s" % ("no other room than the inn scene (this build knows no hall)" if not fd.has_method(&"own_hall") else ("THE TOWN'S OWN HALL" if bool(fd.call(&"own_hall")) else "THE OLD ROOM")))
	return true


func finish() -> void:
	await LJ.finish(tree, j)


## The goal line on the HUD (ValleyHUD.goal_text, cloud Z first hour): "" when hidden.
func goal() -> String:
	if v == null or v.hud == null or not v.hud.has_method(&"goal_text"):
		return "(no goal line in this build)"
	return String(v.hud.goal_text()) if bool(v.hud.is_goal_visible()) else ""


## Followers gained, by the words the player is told (war band joins, a pet that follows).
var followers: Array = []          # {at, played, text}
var goal_log: Array = []           # {at, played, text}: each change of the goal line
var _last_goal := "~"
var goal_hidden_frames := 0
var goal_frames := 0
var _bar_seqs := {}


# ------------------------------------------------------------------ eyes

func chron() -> int:
	return int(v.session._current_chronicle_tick()) if v != null and v.session != null else 0


## The minute the player sees: the Chronicle's minute (it moves in whole hours) refined by the sky clock's hour.
func tick() -> int:
	var c := chron()
	var rig: Variant = v.get(&"atmosphere_rig") if v != null else null
	if rig == null:
		return c
	var d := posmod(int(float(rig.call(&"get_hour")) * 60.0) - posmod(c, 1440), 1440)
	if d > 720:
		d -= 1440
	return c + d


func clock_str(t := -1) -> String:
	if t < 0:
		t = tick()
	var m := posmod(t, 1440)
	return "d%d %02d:%02d" % [int(t / 1440) - int(t0_tick / 1440) + 1, int(m / 60), m % 60]


func played_min() -> int:
	return tick() - t0_tick


func purse() -> int:
	return int(v.session.surfaces.coin_of(v.local_slot))


func ledger() -> ItemLedger:
	return v.session.m9_world.item_ledger if v.session.m9_world != null else null


func panel() -> String:
	var o := v.hud_orchestrator
	var out: Array = []
	if o != null:
		if o.is_screens_open() and o.screens_host != null:
			out.append("screen:" + String(o.screens_host.active_screen_id()))
		if o.is_atlas_open():
			out.append("atlas")
		if o.is_notice_board_open():
			out.append("notice_board")
		var card: Control = o.interaction_card
		if card != null and bool(card.call(&"is_open")):
			var spec: Dictionary = card.get(&"_spec")
			out.append("card:" + String(spec.get("title", "?")))
		for f: String in ["_dialogue_open", "_pause_open", "_dev_console_open", "_photo_mode_open", "_codex_open"]:
			if bool(o.get(f)):
				out.append(f.trim_prefix("_").trim_suffix("_open"))
	if v.hud != null and v.hud.is_any_overlay_open():
		out.append("hud_overlay")
	if ValleyTalk.of(v).is_open():
		out.append("talk")
	if v.pause_menu != null and v.pause_menu.visible:
		out.append("pause_menu")
	return ",".join(out)


func card_text() -> String:
	var card: Control = v.hud_orchestrator.interaction_card if v.hud_orchestrator != null else null
	if card == null or not bool(card.call(&"is_open")):
		return ""
	var spec: Dictionary = card.get(&"_spec")
	var nt: Dictionary = spec.get("notice", {}) as Dictionary
	return "%s | %s | %s" % [String(spec.get("title", "")), String(spec.get("body", "")).left(220).replace("\n", " "),
		String(nt.get("text", "")).left(160).replace("\n", " ")]


func skills() -> Dictionary:
	var out := {}
	var led := ledger()
	if led != null and led.is_slot_active(v.local_slot):
		var kn: Variant = led.slot_state(v.local_slot).get("knowledge", {})
		if kn is Dictionary and (kn as Dictionary).get("skills") is Dictionary:
			for k: Variant in ((kn as Dictionary)["skills"] as Dictionary):
				out["t:" + String(k)] = snappedf(float(((kn as Dictionary)["skills"] as Dictionary)[k]), 0.1)
	var pr := v.session.progression
	if pr != null and pr.weapon_skills != null:
		var all: Dictionary = pr.weapon_skills.get_all_skills(v.local_slot)
		for k: Variant in all:
			var d: Variant = all[k]
			if d is Dictionary:
				out["w:" + String(k)] = int((d as Dictionary).get("level", 0)) * 1000 + int((d as Dictionary).get("xp", 0))
	return out


func items() -> Dictionary:
	var out := {}
	var led := ledger()
	if led == null or not led.is_slot_active(v.local_slot):
		return out
	for it: ItemModel in led.list_items(v.local_slot):
		var nm := String(it.get(&"display_name")) if it.get(&"display_name") != null else String(it.get(&"def_id"))
		out[nm] = int(out.get(nm, 0)) + maxi(1, int(it.get(&"qty")) if it.get(&"qty") != null else 1)
	# Round 3: the pack's goods (meat, hides, fowl, a ring...) live in the slot's commodities, not in list_items.
	var comms: Variant = led.slot_state(v.local_slot).get("commodities", {})
	if comms is Dictionary:
		for k: Variant in (comms as Dictionary):
			var c: Variant = (comms as Dictionary)[k]
			if c is Dictionary:
				var nm2 := "goods:" + String((c as Dictionary).get("id", k))
				out[nm2] = int(out.get(nm2, 0)) + int((c as Dictionary).get("count", 1))
	return out


func needs() -> String:
	return ""      # this build has no needs words on the HUD


func quests() -> Array:
	var out: Array = []
	for e: Dictionary in v.session.quest_log.get_entries(v.local_slot, "active"):
		out.append(String(e.get("title", e.get("id", "?"))))
	return out


func markers() -> Array:
	var out: Array = []
	for p: Dictionary in v._map_world_pins():
		out.append(String(p.get("label", "")))
	return out


func place() -> String:
	var p := v.player_actor.global_position
	var s := "(%d,%d)" % [roundi(p.x), roundi(p.z)]
	if v._in_dungeon:
		s += " DUNGEON:" + v.dungeon_place_name()
	if v._last_district_name != "":
		s += " " + v._last_district_name
	return s


func state() -> Dictionary:
	return {"min": tick(), "purse": purse(), "hp": roundi(v.player_actor.hp), "needs": needs(), "skills": skills(),
		"quests": quests(), "items": items(), "markers": markers(), "journal": (v.session.surfaces.player_state(v.local_slot).get("journal", []) as Array).size(),
		"rumours": v.session.quest_log.get_rumors(v.local_slot).size()}


static func _dict_diff(a: Dictionary, b: Dictionary) -> String:
	var out: Array = []
	for k: Variant in b:
		if not a.has(k):
			out.append("+%s=%s" % [str(k), str(b[k])])
		elif str(a[k]) != str(b[k]):
			out.append("%s %s->%s" % [str(k), str(a[k]), str(b[k])])
	for k: Variant in a:
		if not b.has(k):
			out.append("-%s" % str(k))
	return ", ".join(out)


func diff_state(a: Dictionary, b: Dictionary) -> String:
	var out: Array = []
	for k: String in ["purse", "hp", "needs", "journal", "rumours"]:
		if str(a.get(k)) != str(b.get(k)):
			out.append("%s %s->%s" % [k, str(a.get(k)), str(b.get(k))])
	for k: String in ["skills", "items"]:
		var d := _dict_diff(a.get(k, {}), b.get(k, {}))
		if d != "":
			out.append("%s{%s}" % [k, d])
	for k: String in ["quests", "markers"]:
		var aa: Array = a.get(k, [])
		var bb: Array = b.get(k, [])
		var added := bb.filter(func(x: Variant) -> bool: return not aa.has(x))
		var gone := aa.filter(func(x: Variant) -> bool: return not bb.has(x))
		if not added.is_empty() or not gone.is_empty():
			out.append("%s +%s -%s" % [k, str(added), str(gone)])
	return "; ".join(out)


func _bin() -> Dictionary:
	var b := int(played_min() / 10)
	if not bins.has(b):
		bins[b] = {"toasts": 0, "prompts": {}, "keys": 0, "panels": {}, "terms": 0, "quests": 0, "markers": 0, "errors": 0}
	return bins[b]


func _note_terms(text: String) -> void:
	var rx := RegEx.create_from_string("\\b[A-Z][a-z']{3,}\\b")
	for m: RegExMatch in rx.search_all(text):
		var w := m.get_string()
		if not terms_seen.has(w):
			terms_seen[w] = clock_str()
			terms_bin[w] = int(played_min() / 10)
			_bin()["terms"] = int(_bin()["terms"]) + 1
	var rl := RegEx.create_from_string("(?<![.!?] )\\b[a-z][a-z']{3,}\\b")
	for m: RegExMatch in rl.search_all(text):
		lower_seen[m.get_string()] = true


## Proper names by ten-minute bin: new capitalised words never also seen in lower case (so "Look", "Talk", "Rest"
## at a sentence's start do not count). Measured at the end of a run.
var terms_bin := {}
var lower_seen := {}


func names_by_bin() -> Dictionary:
	var out := {}
	for w: String in terms_bin:
		if lower_seen.has(w.to_lower()):
			continue
		var b := int(terms_bin[w])
		if not out.has(b):
			out[b] = []
		(out[b] as Array).append(w)
	return out


## One frame of the eyes: toasts, prompt, panels.
var _last_obs_ms := 0
var frames_seen := 0
var _loading := ""                # set while a load key is in flight: its time goes to `loads`, not to hitches
var slow_ms := 0                  # the slowest frame since the last row (wall ms)
var hitches: Array = []           # frames over 1 s: {at, ms, doing}


func observe() -> void:
	if v == null or v.hud == null:
		return
	frames_seen += 1
	var now_ms := Time.get_ticks_msec()
	if _last_obs_ms > 0:
		var dt := now_ms - _last_obs_ms
		if _loading != "":
			if dt > 200:
				loads.append({"at": clock_str(), "ms": dt, "what": _loading})
				print("    LOAD %s took %d ms (time to load, not a frame)" % [_loading, dt])
			dt = 0
		slow_ms = maxi(slow_ms, dt)
		if dt > 1000 and hitches.size() < 200:
			hitches.append({"at": clock_str(), "ms": dt, "doing": doing, "panel": panel()})
			print("    HITCH %d ms at %s (%s)" % [dt, clock_str(), doing])
	_last_obs_ms = now_ms
	var dseq: Variant = v.get(&"_defeat_seq")
	var sky_now := _sky_min()
	var ch_now := chron()
	if dseq != null and int(dseq) != _last_dseq:
		if _last_dseq >= 0:
			defeat_events.append({"seq": int(dseq), "at": clock_str(), "sky_before": _prev_sky, "chron_before": _prev_chron, "sky_at": sky_now, "chron_at": ch_now,
				"real_ms": now_ms})
			print("    DEFEAT seq %d at %s: sky %d chron %d (frame before: sky %d chron %d)" % [int(dseq), clock_str(), sky_now, ch_now, _prev_sky, _prev_chron])
		_last_dseq = int(dseq)
	if _prev_sky >= 0 and sky_now >= 0:
		sky_played += posmod(sky_now - _prev_sky, 1440)
	_prev_sky = sky_now
	_prev_chron = ch_now
	if played_min() >= _next_mark:
		_next_mark = (int(played_min() / 10) + 1) * 10
		if not _in_mark:
			_in_mark = true
			log_row("(ten-minute mark)", "doing: %s | GOAL '%s'" % [doing, goal()])
			_in_mark = false
	var lbl: Label = v.hud.get(&"_status_toast_lbl")
	var txt := lbl.text if lbl != null else ""
	if txt != _last_toast_text:
		var old := _last_toast_text.split("\n")
		for line: String in txt.split("\n"):
			if line.strip_edges() != "" and not old.has(line):
				_toast(line, "line")
		_last_toast_text = txt
	var bar: Variant = v.hud.get(&"toast_bar")
	if bar != null and bar.get(&"_active_toasts") is Array:      # this build: cards by the notice's own number
		for tc: Dictionary in bar.get(&"_active_toasts"):
			var sq := int(tc.get("seq", -1))
			if not _bar_seqs.has(sq):
				_bar_seqs[sq] = true
				_toast(String(tc.get("text", "")), "bar")
	var g := goal()
	if g != _last_goal:
		_last_goal = g
		goal_log.append({"at": clock_str(), "played": played_min(), "text": g})
		print("    GOAL [%s +%dm] '%s'" % [clock_str(), played_min(), g])
	if panel() == "" and not v._is_any_modal_open():
		goal_frames += 1                   # the goal line steps aside while a card or panel is open (by design)
		if g == "":
			goal_hidden_frames += 1
	var pr := v.hud.prompt_text() if v.hud.is_prompt_visible() else ""
	if pr != _last_prompt:
		_last_prompt = pr
		if pr != "":
			if not prompts_seen.has(pr):
				prompt_log.append({"at": clock_str(), "played": played_min(), "text": pr})
			prompts_seen[pr] = int(prompts_seen.get(pr, 0)) + 1
			(_bin()["prompts"] as Dictionary)[pr] = true
			_note_terms(pr)
	var pn := panel()
	if pn != _last_panel:
		_last_panel = pn
		if pn != "":
			panels_seen[pn] = int(panels_seen.get(pn, 0)) + 1
			(_bin()["panels"] as Dictionary)[pn] = true
			_note_terms(pn)


func _toast(line: String, ch: String) -> void:
	toasts.append({"at": clock_str(), "played": played_min(), "text": line, "ch": ch})
	toast_seen[line] = int(toast_seen.get(line, 0)) + 1
	_bin()["toasts"] = int(_bin()["toasts"]) + 1
	_note_terms(line)
	print("    TOAST%s [%s +%dm] %s" % ["" if ch == "line" else "(bar)", clock_str(), played_min(), line])
	var low := line.to_lower()
	if low.find("joins your war band") >= 0 or low.find("follows you now") >= 0 or low.find("join your war band") >= 0:
		followers.append({"at": clock_str(), "played": played_min(), "text": line})
		_bin()["followers"] = int(_bin().get("followers", 0)) + 1


## Game minutes as the sky has shown them since arrival (each frame's forward step of the sky clock, sleeps included).
## A defeat moves the Chronicle without the sky (AUDIT_1 #8), so played_min() (Chronicle-based) runs ahead of it.
var sky_played := 0
var defeat_events: Array = []     # {seq, at, sky_before, chron_before, sky_at, chron_at}: each _defeat_seq step, both clocks
var _last_dseq := -1
var _prev_sky := -1
var _prev_chron := -1


## The sky clock's minute of the day (AtmosphereRig.get_hour), -1 without one.
func _sky_min() -> int:
	var rig: Variant = v.get(&"atmosphere_rig") if v != null else null
	return int(float(rig.call(&"get_hour")) * 60.0) if rig != null else -1


func frames(n: int) -> void:
	for _i in n:
		await tree.process_frame
		observe()


## Real seconds of standing still (the clock runs: 30 real minutes a game day by default, 1.25 s a game minute).
func idle(sec: float) -> void:
	var end := Time.get_ticks_msec() + int(sec * 1000.0)
	while Time.get_ticks_msec() < end:
		await tree.process_frame
		observe()


# ------------------------------------------------------------------ hands

const KEYS := {"E": KEY_E, "K": KEY_K, "J": KEY_J, "I": KEY_I, "M": KEY_M, "L": KEY_L, "N": KEY_N, "P": KEY_P,
	"U": KEY_U, "O": KEY_O, "F1": KEY_F1, "F5": KEY_F5, "F7": KEY_F7, "F9": KEY_F9, "ESC": KEY_ESCAPE, "TAB": KEY_TAB,
	"Y": KEY_Y, "H": KEY_H, "Z": KEY_Z, "T": KEY_T, "Q": KEY_Q, "G": KEY_G, "1": KEY_1, "2": KEY_2, "3": KEY_3,
	"R": KEY_R, "V": KEY_V, "B": KEY_B, "C": KEY_C, "F": KEY_F, "X": KEY_X, "SPACE": KEY_SPACE, "ALT": KEY_ALT, "ENTER": KEY_ENTER, "EQUAL": KEY_EQUAL, "4": KEY_4, "SEMICOLON": KEY_SEMICOLON, "APOSTROPHE": KEY_APOSTROPHE, "F8": KEY_F8, "F11": KEY_F11, "BACKSLASH": KEY_BACKSLASH}


## One press and release of a physical key through the whole viewport (every node's _input/_unhandled_input).
func key(name: String, hold_frames := 1) -> void:
	var kc: int = KEYS.get(name, KEY_NONE)
	keys_used[name] = int(keys_used.get(name, 0)) + 1
	_bin()["keys"] = int(_bin()["keys"]) + 1
	_loading = "F9 quick load" if name == "F9" else ""
	for pressed: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = kc as Key
		ev.physical_keycode = kc as Key
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await frames(hold_frames if pressed else 2)
	_loading = ""


func click_left(hold := 2) -> void:
	keys_used["LMB"] = int(keys_used.get("LMB", 0)) + 1
	_bin()["keys"] = int(_bin()["keys"]) + 1
	for pressed: bool in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await frames(hold if pressed else 2)


## A card's button, clicked (LifeJourney.press_card: the button's pressed signal, as a click sends it).
func press_card(id: String) -> bool:
	keys_used["click"] = int(keys_used.get("click", 0)) + 1
	var ok := LJ.press_card(v, id)
	await frames(3)
	return ok


func card_ids() -> PackedStringArray:
	return LJ.card_ids(v)


## Close whatever is open with Esc, as a player would; returns the number of Esc presses it took (99 = stuck).
func close_all() -> int:
	for i in 6:
		if panel() == "" and not v._is_any_modal_open():
			return i
		await key("ESC")
		await idle(0.5)                # (a talk's first Esc only finishes the line)
	# Esc may have opened the pause menu on top: one more Esc resumes.
	if v.pause_menu != null and v.pause_menu.visible:
		await key("ESC")
	return 0 if panel() == "" and not v._is_any_modal_open() else 99


## The camera turned toward `to` (the mouse's job) and the body's facing with it.
func look_at(to: Vector3) -> void:
	var p := v.player_actor.global_position
	var d := Vector2(to.x - p.x, to.z - p.z)
	if d.length() < 0.01:
		return
	if v.player_ctrl != null:
		v.player_ctrl.cam_yaw = atan2(-d.x, -d.y)
	LJ.face(v, to)


## Walks to `to` with the W key held and the camera turned toward it each frame (the controller moves the body).
## Gives up after `max_s` real seconds or when the body stops making progress (stuck on a wall, water, a fence);
## returns the distance still to go. Sprint holds Shift.
func hud_prompt() -> String:
	return v.hud.prompt_text() if v.hud != null and v.hud.is_prompt_visible() else ""


## A prompt the player has not tried in the last `fresh_min` played minutes.
func fresh_prompt(fresh_min := 120) -> String:
	var pr := hud_prompt()
	if pr == "" or v._is_any_modal_open():
		return ""
	if tried_prompts.has(pr) and played_min() - int(tried_prompts[pr]) < fresh_min:
		return ""
	return pr


var stop_on_prompt := false
var _stopped_for := ""


func walk_keys(to: Vector3, stop := 1.5, max_s := 60.0, sprint := false) -> float:
	var start := Time.get_ticks_msec()
	Input.action_press(&"move_forward")
	if sprint:
		Input.action_press(&"sprint")
	var last_p := v.player_actor.global_position
	var still := 0
	var left := 999.0
	var best := INF
	var best_frame := 0
	var nframe := 0
	while true:
		var p := v.player_actor.global_position
		left = Vector2(to.x - p.x, to.z - p.z).length()
		if left <= stop or Time.get_ticks_msec() - start > int(max_s * 1000.0) or v._is_any_modal_open():
			break
		if stop_on_prompt and fresh_prompt() != "":
			_stopped_for = fresh_prompt()
			break
		look_at(to)
		await tree.physics_frame
		observe()
		nframe += 1
		if left < best - 0.5:
			best = left
			best_frame = nframe
		elif nframe - best_frame > 240:
			break                      # four seconds without getting closer: up against a wall, a fence, a crowd
		if p.distance_to(last_p) < 0.002:
			still += 1
			if still > 120:
				break
		else:
			still = 0
		last_p = p
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	await frames(2)
	look_at(to)
	how["keys"] += 1
	return left


## Walk by keys; where the body gets stuck, LifeJourney's stepping carries it the rest (recorded as "step").
func go(to: Vector3, stop := 1.5, sprint := true) -> String:
	_stopped_for = ""
	var left := await walk_keys(to, stop, 90.0, sprint)
	if left <= stop + 0.5:
		return "keys"
	if _stopped_for != "":
		return "keys(stopped for prompt)"
	if v._is_any_modal_open():
		return "keys(interrupted: %s)" % panel()
	var here := v.player_actor.global_position
	stuck_spots.append({"at": clock_str(), "pos": "(%.1f, %.1f, %.1f)" % [here.x, here.y, here.z],
		"to": "(%.1f, %.1f)" % [to.x, to.z], "left_m": snappedf(left, 0.1), "on": _what_blocks(to), "doing": doing})
	print("    STUCK %.0f m short at %s heading (%.0f,%.0f): %s" % [left, stuck_spots[-1]["pos"], to.x, to.z, stuck_spots[-1]["on"]])
	await _step_to(to, stop)
	how["step"] += 1
	await frames(2)
	return "keys+step(stuck %.0fm short)" % left


## Round 2 (lead's note 05:35): the driver's own stepping, one physics frame at a time, observing every frame, so a
## stuck walk is not counted as one long frame. LifeJourney.walk_to never called observe().
var stuck_spots: Array = []   # {at, pos, to, left_m, on, doing}: where the keys could not carry the body


func _step_to(to: Vector3, stop_short := 1.2) -> void:
	if v.world.region != null and not v._in_dungeon and not ValleyLandscapeBuilder.WORLD_BOUNDS.has_point(Vector2(to.x, to.z)):
		await seek(to, stop_short, 14.0)      # out in the country: round it by keys (LifeJourney's step reads Belorgard's ground and sank him through a town's floor: my own fault, 25 Dec)
		return
	var from := v.player_actor.global_position
	var flat := Vector2(to.x - from.x, to.z - from.z)
	var d := maxf(0.0, flat.length() - stop_short)
	var dir := flat.normalized() if flat.length() > 0.001 else Vector2.ZERO
	var n := maxi(1, ceili(d / (LJ.WALK_MPS / float(Engine.physics_ticks_per_second))))
	for i in range(1, n + 1):
		var f := d * float(i) / n
		LJ.stand(v, Vector3(from.x + dir.x * f, 0.0, from.z + dir.y * f), to)
		await tree.physics_frame
		observe()
	LJ.face(v, to)
	await tree.physics_frame
	observe()


## What stands between the body and the goal: a ray at knee and chest height toward it (collider name and its parent).
func _what_blocks(to: Vector3) -> String:
	var body := v.player_actor
	var space := body.get_world_3d().direct_space_state
	var out: PackedStringArray = []
	for h: float in [0.15, 0.4, 0.8, 1.2]:
		var a := body.global_position + Vector3(0, h, 0)
		var dir := Vector3(to.x - a.x, 0.0, to.z - a.z)
		if dir.length() < 0.01:
			continue
		var q := PhysicsRayQueryParameters3D.create(a, a + dir.normalized() * 3.0)
		q.exclude = [body.get_rid()] if body is CollisionObject3D else []
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			out.append("h%.1f: nothing within 3 m" % h)
		else:
			var c: Object = hit.get("collider")
			var nm := "?"
			if c is Node:
				nm = "%s/%s" % [String((c as Node).get_parent().name) if (c as Node).get_parent() != null else "", String((c as Node).name)]
			out.append("h%.1f: %s at %.1f m" % [h, nm, (hit.get("position") as Vector3).distance_to(a)])
	# what the body stands on, and whether the controller thinks it is on the floor
	var dq := PhysicsRayQueryParameters3D.create(body.global_position + Vector3(0, 0.5, 0), body.global_position + Vector3(0, -2.0, 0))
	dq.exclude = [body.get_rid()] if body is CollisionObject3D else []
	var dh := space.intersect_ray(dq)
	var under := "nothing"
	if not dh.is_empty() and dh.get("collider") is Node:
		var cn := dh.get("collider") as Node
		under = "%s/%s" % [String(cn.get_parent().name) if cn.get_parent() != null else "", String(cn.name)]
	var on_floor := (body as CharacterBody3D).is_on_floor() if body is CharacterBody3D else false
	out.append("under: %s; on_floor %s; ground_y %.2f body_y %.2f" % [under, str(on_floor), float(v.world.landscape.ground_y_at(body.global_position.x, body.global_position.z)), body.global_position.y])
	return "; ".join(out)


## Time to load (F9 or a menu load) is its own number, not a frame (see `_loading` in observe()).
var loads: Array = []   # {at, ms, what}


func teleport(to: Vector3) -> void:
	LJ.stand(v, to)
	how["tp"] += 1
	await frames(3)


# ------------------------------------------------------------------ the log

func log_row(action: String, result := "", via := "") -> Dictionary:
	var now := state()
	var d := diff_state(_prev, now)
	var errs := trap.count - errors_at_row
	errors_at_row = trap.count
	var row := {"t": clock_str(), "played": played_min(), "place": place(), "via": via, "action": action, "result": result,
		"prompt": v.interact_prompt(), "hud_prompt": v.hud.prompt_text() if v.hud.is_prompt_visible() else "", "panel": panel(),
		"changed": d, "errors": errs, "purse": now.purse, "hp": now.hp, "needs": now.needs, "quests": (now.quests as Array).size(),
		"markers": (now.markers as Array).size(), "slowest_frame_ms": slow_ms}
	slow_ms = 0
	if errs > 0:
		row["error_lines"] = trap.lines.slice(maxi(0, trap.lines.size() - errs))
		_bin()["errors"] = int(_bin()["errors"]) + errs
	rows.append(row)
	print("  [%s +%dm] %s | %s | %s => %s | prompt '%s'%s | panel '%s' | %s%s | slow %d ms" % [row.t, row.played, row.place, via, action, result,
		row.prompt, (" (HUD '%s')" % row.hud_prompt) if row.hud_prompt != row.prompt else "", row.panel, d,
		("  ERRORS %d: %s" % [errs, str(row.get("error_lines", []))]) if errs > 0 else "", row.slowest_frame_ms])
	_prev = now
	return row


## Press E on whatever the HUD prompt names now; read the card; return what happened.
func interact(note := "") -> String:
	tried_prompts[hud_prompt()] = played_min()
	var pr := hud_prompt()
	var pick := String(v.interact_target().get("id", ""))
	var t_before := tick()
	await key("E")
	await frames(6)
	var pn := panel()
	var ct := card_text()
	var res := "pick=%s panel=%s %s clock+%d" % [pick, pn, ("card: " + ct) if ct != "" else "", tick() - t_before]
	_note_terms(ct)
	log_row("E on '%s' (pick '%s') %s" % [pr, v.interact_prompt(), note], res, "key")
	return pn


## Press E on the prompt, then on the card press the button `policy` picks (ids, card text) -> id ("" closes);
## up to `depth` buttons in a row; then Esc out. Returns the card ids seen.
func use_prompt(policy: Callable, note := "", depth := 2) -> Array:
	var seen: Array = []
	var pn := await interact(note)
	for _d in depth:
		var ids := card_ids()
		if ids.is_empty():
			break
		seen.append(str(ids))
		var pick := String(policy.call(ids, card_text()))
		if pick == "":
			break
		var t_before := tick()
		var p0 := purse()
		var ok := await press_card(pick)
		await frames(6)
		log_row("click '%s' of %s" % [pick, str(ids)], "ok=%s clock+%d purse%+d now: %s" % [str(ok), tick() - t_before, purse() - p0, card_text()], "click")
		if not ok or not v._is_any_modal_open():
			break
	var esc := await close_all()
	if esc == 99:
		log_row("Esc x6", "STUCK: panel still open: " + panel(), "key")
	return seen


## The first button a reader-of-nothing presses: the first one.
static func first_choice(ids: PackedStringArray, _txt: String) -> String:
	return ids[0] if not ids.is_empty() else ""


## Walks a round of spots by keys, stopping for every fresh prompt on the way and pressing E on it (with policy).
## Ends when the played minutes reach `until_min` or `max_real_s` real seconds pass.
func roam(spots: Array, until_min: int, policy: Callable, max_real_s := 300.0) -> void:
	var start := Time.get_ticks_msec()
	var i := 0
	stop_on_prompt = true
	while played_min() < until_min and Time.get_ticks_msec() - start < int(max_real_s * 1000.0) and not spots.is_empty():
		if v._in_dungeon:
			await dungeon_round(false)
			continue
		var to: Vector3 = spots[i % spots.size()]
		doing = "walking to (%d,%d)" % [roundi(to.x), roundi(to.z)]
		var via := await go(to, 2.0)
		if fresh_prompt() != "":
			doing = "pressing E on " + fresh_prompt()
			await use_prompt(policy, "[" + via + "]")
		elif via.begins_with("keys(stopped") == false:
			i += 1
	stop_on_prompt = false


func summary() -> Dictionary:
	var repeats := {}
	for t: String in toast_seen:
		if int(toast_seen[t]) > 1:
			repeats[t] = toast_seen[t]
	return {"tag": tag, "rows": rows, "toasts": toasts, "toast_repeats": repeats, "prompts": prompts_seen,
		"keys": keys_used, "panels": panels_seen, "how": how, "errors": trap.count, "warnings": trap.warn,
		"error_lines": trap.lines, "bins": bins, "terms": terms_seen.size(), "terms_list": terms_seen.keys().slice(0, 300),
		"hitches": hitches, "loads": loads, "stuck_spots": stuck_spots, "goal_log": goal_log, "followers": followers,
		"goal_hidden_frames": goal_hidden_frames, "defeat_events": defeat_events, "names_by_bin": names_by_bin(), "goal_frames": goal_frames, "boot_info": boot_info, "frames_seen": frames_seen, "wall_s": Time.get_ticks_msec() / 1000}


func write_json() -> void:
	var s := summary()
	var txt := JSON.stringify(s, " ", false)
	var f := FileAccess.open("user://qa_play_%s.json" % tag, FileAccess.WRITE)
	if f != null:
		f.store_string(txt)
	print("QA_JSON_BEGIN " + tag)
	print(JSON.stringify(s, "", false))
	print("QA_JSON_END " + tag)


func print_bins() -> void:
	print("  ten-minute bins (played minutes): toasts / distinct prompts / keys / panels / new terms / errors")
	var nb := names_by_bin()
	var ks := bins.keys()
	ks.sort()
	for b: int in ks:
		var x: Dictionary = bins[b]
		print("   %4d-%4d  toasts %2d  prompts %2d  keys %2d  panels %2d  terms %2d  followers %d  errors %d" % [b * 10, b * 10 + 9, int(x.toasts),
			(x.prompts as Dictionary).size(), int(x.keys), (x.panels as Dictionary).size(), int(x.terms), int(x.get("followers", 0)), int(x.errors)])
		if nb.has(b):
			print("              names %d: %s" % [(nb[b] as Array).size(), ", ".join(PackedStringArray(nb[b] as Array)).left(400)])


## The words on the open screen or card (every visible Label/RichTextLabel/Button under it), for the log.
func screen_text(limit := 400) -> String:
	var o := v.hud_orchestrator
	var root: Node = null
	if o != null and o.is_screens_open() and o.screens_host != null:
		root = o.screens_host.active_screen()
	elif o != null and o.is_atlas_open():
		root = o.get(&"_atlas_overlay") as Node
	if root == null:
		return card_text()
	var bits: Array = []
	_collect_text(root, bits)
	var s := " | ".join(bits)
	_note_terms(s)
	return s.left(limit)


func _collect_text(n: Node, out: Array) -> void:
	if out.size() > 80:
		return
	if n is CanvasItem and not (n as CanvasItem).visible:
		return
	if n is CanvasLayer and not (n as CanvasLayer).visible:      # MQ, 25 Dec: a hidden layer is on no screen
		return
	if n is Label and (n as Label).text.strip_edges() != "":
		out.append((n as Label).text.strip_edges().replace("\n", " ").left(80))
	elif n is RichTextLabel and (n as RichTextLabel).get_parsed_text().strip_edges() != "":
		out.append((n as RichTextLabel).get_parsed_text().strip_edges().replace("\n", " ").left(80))
	elif n is Button and (n as Button).text.strip_edges() != "":
		out.append("[" + (n as Button).text.strip_edges().left(40) + "]")
	for c: Node in n.get_children():
		_collect_text(c, out)


## Opens a panel by its key, logs what it shows, closes it with Esc.
func peek_panel(k: String) -> void:
	await key(k)
	await frames(8)
	var pn := panel()
	var txt := screen_text()
	log_row("key %s" % k, "panel '%s' shows: %s" % [pn, txt], "key")
	var esc := await close_all()
	if esc == 99:
		log_row("Esc after %s" % k, "STUCK", "key")


## What a player sees to fight: the lock-on list (the dungeon's occupants, the valley's fighters, the wild's beasts).
func foes() -> Array:
	var out: Array = []
	for r: Variant in v._lock_on_candidates(v.local_slot):
		if r is Dictionary and (r as Dictionary).get("pos") is Vector3 and bool((r as Dictionary).get("valid", true)):
			out.append(r)              # "valid": alive and present (the lock-on list also holds the fallen)
	return out


func nearest_foe(max_m := 40.0) -> Dictionary:
	var best := {}
	var bd := max_m
	var p := v.player_actor.global_position
	for r: Dictionary in foes():
		var d := p.distance_to(r["pos"])
		if d < bd:
			bd = d
			best = r
	return best


## Fights what is in sight by keys: hold W toward the nearest foe, swing (left mouse) when in reach. Ends when no foe
## is in sight, the player is down, or `max_s` real seconds pass. Returns {swings, hp0, hp1, downed, foes0, foes1}.
func fight(max_s := 40.0, note := "") -> Dictionary:
	var start := Time.get_ticks_msec()
	var hp0 := v.player_actor.hp
	var foes0 := foes().size()
	var swings := 0
	var downed := false
	var defeats0 := int(v.get(&"_defeat_seq"))
	doing = "fighting " + note
	while Time.get_ticks_msec() - start < int(max_s * 1000.0):
		if v.player_actor.downed_t >= 0.0 or v.player_actor.dead or int(v.get(&"_defeat_seq")) != defeats0:
			downed = true
			break
		var f := nearest_foe()
		if f.is_empty():
			break
		var fp: Vector3 = f["pos"]
		var d := v.player_actor.global_position.distance_to(fp)
		look_at(fp)
		if d > 2.0:
			Input.action_press(&"move_forward")
			for _i in 6:
				look_at(fp)
				await tree.physics_frame
				observe()
			Input.action_release(&"move_forward")
		else:
			await click_left(3)
			swings += 1
			await frames(10)
		if v._is_any_modal_open():
			break
	Input.action_release(&"move_forward")
	await frames(4)
	var r := {"swings": swings, "hp0": roundi(hp0), "hp1": roundi(v.player_actor.hp), "downed": downed, "foes0": foes0,
		"foes1": foes().size(), "defeat": str(v.get(&"last_defeat")).left(300)}
	log_row("fight %s (keys: W toward the nearest foe, left mouse in reach)" % note, str(r), "keys")
	return r


## The first card button whose id has one of `want` (in order of `want`), never one with a word in `avoid`;
## else the first that avoids `avoid`; else "" (close).
static func choose(ids: PackedStringArray, want: Array, avoid: Array) -> String:
	for w: String in want:
		for id: String in ids:
			if id.findn(w) >= 0 and not avoid.any(func(a: String) -> bool: return id.findn(a) >= 0):
				return id
	for id: String in ids:
		if not avoid.any(func(a: String) -> bool: return id.findn(a) >= 0):
			return id
	return ""


## Below ground: a short look round by keys (four 6 m legs from where he came down, E on any prompt), then E to go up
## (in the barrow the key takes the stair back from anywhere). Fights what comes when `fight_it`.
func dungeon_round(fight_it: bool) -> void:
	var p_in := v.player_actor.global_position
	doing = "below ground in " + v.dungeon_place_name()
	log_row("below ground", "foes in sight %d, HUD '%s'" % [foes().size(), hud_prompt()])
	for dir: Vector3 in [Vector3(0, 0, 6), Vector3(6, 0, 0), Vector3(0, 0, -6), Vector3(-6, 0, 0)]:
		if not v._in_dungeon:
			break
		if fight_it and not nearest_foe(20.0).is_empty():
			var r := await fight(45.0, "below ground")
			if bool(r.downed):
				return
		var from := v.player_actor.global_position
		await walk_keys(p_in + dir, 1.0, 6.0)
		log_row("walk a 6 m leg below ground", "moved %.1f m, foes %d, hp %d, HUD '%s', pick '%s'" % [from.distance_to(v.player_actor.global_position),
			foes().size(), roundi(v.player_actor.hp), hud_prompt(), v.interact_prompt()], "keys")
	if v._in_dungeon:
		await walk_keys(p_in, 0.8, 10.0)
		await key("E")
		await frames(30)
		log_row("E to go back up", "in dungeon %s, place %s" % [str(v._in_dungeon), place()], "key")


## Round 2: walks toward `to` by keys round walls (a player's feel for a corridor): hold W toward the goal; when the
## body stops getting closer for a second, try the headings off the goal's line (+-45, +-90, +-135 degrees) for a
## second each by keys and go on from the best. No stepping, no teleport. Returns the distance still to go.
func seek(to: Vector3, stop := 2.0, max_s := 30.0) -> float:
	var start := Time.get_ticks_msec()
	var p := v.player_actor.global_position
	var left := Vector2(to.x - p.x, to.z - p.z).length()
	while left > stop and Time.get_ticks_msec() - start < int(max_s * 1000.0) and not v._is_any_modal_open():
		var before := left
		left = await walk_keys(to, stop, 1.5)
		if left <= stop or before - left > 0.5:
			continue
		var best_off := 0.0
		var best_left := left
		var base := v.player_actor.global_position
		for off_deg: float in [45.0, -45.0, 90.0, -90.0, 135.0, -135.0]:
			var d := Vector2(to.x - base.x, to.z - base.z).normalized().rotated(deg_to_rad(off_deg)) * 4.0
			await walk_keys(base + Vector3(d.x, 0, d.y), 0.5, 1.2)
			var q := v.player_actor.global_position
			var l2 := Vector2(to.x - q.x, to.z - q.z).length()
			if q.distance_to(base) > 1.0 and l2 < best_left + 2.0:
				best_off = off_deg
				best_left = l2
				break
		var q2 := v.player_actor.global_position
		left = Vector2(to.x - q2.x, to.z - q2.z).length()
	how["keys"] += 1
	return left


# ------------------------------------------------------------------ playtest 2: a fighter who reads the tell

func mouse(button: int, pressed: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = button as MouseButton
	ev.pressed = pressed
	Input.parse_input_event(ev)


func raw_key(kc: int, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = kc as Key
	ev.physical_keycode = kc as Key
	ev.pressed = pressed
	Input.parse_input_event(ev)


## Seconds until the nearest winding-up foe's blow (999: none), as the telegraph shows it.
func blow_in(max_m := 5.0) -> Dictionary:
	var best := {"t": 999.0}
	var p := v.player_actor.global_position
	for r: Dictionary in foes():
		if String(r.get("state", "")) != "windup" or p.distance_to(r["pos"]) > max_m:
			continue
		var w := float(r.get("windup_sec", 0.6))
		var t := w * (1.0 - float(r.get("windup_frac", 0.0)))
		if t < float(best.t):
			best = {"t": t, "seen": w - t, "id": r.id, "heavy": bool(r.get("heavy", false)), "name": r.get("name", "")}
	return best


## One fight. style: "mash" (left mouse whenever in reach), "guard" (right mouse held, a cut after each blow),
## "parry" (right mouse tapped just before the blow lands, then a cut), "dodge" (Alt with a side key, then a cut).
## Answers a tell only once it has been on show for `react` seconds. Ends when no hostile foe is within `max_m`, the
## hero is down or the time is up. Counts are of what happened, not of what was meant.
func duel(style: String, max_s := 60.0, note := "", max_m := 30.0, react := 0.2) -> Dictionary:
	doing = "fight (%s) %s" % [style, note]
	var a := v.player_actor
	for _w in 40:                         # not begun lying down
		if not a.is_down():
			break
		await idle(0.25)
	var hp0 := a.hp
	var start := Time.get_ticks_msec()
	var st := {"swings": 0, "guards": 0, "dodges": 0, "blows_seen": 0, "hurt_times": 0, "hurt_hp": 0.0, "foe_hp_taken": 0.0,
		"foe_hits": 0, "staggered_foes": 0, "kills": 0, "walk_frames": 0, "no_foe_reach_s": 0.0, "states": {}}
	var foe_hp := {}
	var foe_state := {}
	var foe_names := {}
	var answered := {}
	var last_hp := a.hp
	var res := {}                        # what each blow that met him did: blocked, parried, dodged, hit...
	var seen_ev := {str(a.last_hit): true}   # the last blow of the duel before is not this one's (the weapons lane's find)
	var guard := false
	var side := KEY_A
	var next_swing := 0
	var last_raise := 0
	var last_open := Time.get_ticks_msec()
	var tl: PackedStringArray = []
	var last_contact := start
	var downed := false
	var seq := 0
	while Time.get_ticks_msec() - start < int(max_s * 1000.0):
		var now := Time.get_ticks_msec()
		if a.downed_t >= 0.0 or a.dead or a.is_down():
			downed = true
			break
		if v._is_any_modal_open():
			tl.append("%.1f modal %s" % [(now - start) / 1000.0, panel()])
			break
		var f := {}
		var bd := max_m
		for r: Dictionary in foes():
			var id := String(r.id)
			var fhp := float(r.get("hp", 0.0))
			foe_names[id] = String(r.get("name", ""))
			if foe_hp.has(id) and fhp < float(foe_hp[id]) - 0.01:
				st.foe_hits += 1
				st.foe_hp_taken += float(foe_hp[id]) - fhp
				last_contact = now
			foe_hp[id] = fhp
			var s1 := String(r.get("state", ""))
			if s1 != String(foe_state.get(id, "")):
				if s1 == "windup":
					st.blows_seen += 1
					answered[id] = false
				if s1 == "staggered":
					st.staggered_foes += 1
				foe_state[id] = s1
				if tl.size() < 60:
					tl.append("%.1f %s:%s" % [(now - start) / 1000.0, id.right(12), s1])
			st.states[s1] = int(st.states.get(s1, 0)) + 1
			var d := a.global_position.distance_to(r["pos"])
			if String(r.get("kind", "")) == "dummy" or (v._in_dungeon and not bool(r.get("aggro", false)) and d > 6.0):
				continue
			if d < bd and (bool(r.get("hostile", false)) or bool(r.get("aggro", false)) or note.contains("start")):
				bd = d
				f = r
		if a.last_hit is Dictionary and not (a.last_hit as Dictionary).is_empty():
			var lk := str(a.last_hit)
			if not seen_ev.has(lk):
				seen_ev[lk] = true
				var rk := String((a.last_hit as Dictionary).get("result", "?"))
				res[rk] = int(res.get(rk, 0)) + 1
		if a.hp < last_hp - 0.01:
			st.hurt_times += 1
			st.hurt_hp += last_hp - a.hp
			last_contact = now
			if tl.size() < 60:
				tl.append("%.1f HURT %.0f (hp %.0f)" % [(now - start) / 1000.0, last_hp - a.hp, a.hp])
		last_hp = a.hp
		if f.is_empty():
			break
		look_at(f["pos"])
		var reach := 1.9 + float(f.get("radius", 0.45)) * 0.5
		if bd > reach:
			Input.action_press(&"move_forward")
			st.walk_frames += 1
		else:
			Input.action_release(&"move_forward")
		var b := blow_in(5.0)
		var landing := false                  # a blow on its way: the guard stays up until it is past
		for r2: Dictionary in foes():
			if String(r2.get("state", "")) in ["active", "attack"] and a.global_position.distance_to(r2["pos"]) < 5.0:
				landing = true
		var tell: bool = float(b.t) < 90.0 and float(b.get("seen", 0.0)) >= react
		match style:
			"guard":
				var want := (float(b.t) < 90.0 and tell) or (guard and landing)
				if want != guard:
					mouse(MOUSE_BUTTON_RIGHT, want)
					guard = want
					st.guards += int(want)
			"parry":
				if landing and not guard and now - last_raise > 500:
					last_raise = now
					mouse(MOUSE_BUTTON_RIGHT, true)
					guard = true
					st.guards += 1
				elif guard and float(b.t) > 90.0 and not landing:
					mouse(MOUSE_BUTTON_RIGHT, false)
					guard = false
			"dodge":
				if tell and float(b.t) < 0.22 and not bool(answered.get(b.get("id", ""), false)):
					answered[b.id] = true
					st.dodges += 1
					side = KEY_D if side == KEY_A else KEY_A
					raw_key(side, true)
					raw_key(KEY_ALT, true)
					await tree.physics_frame
					observe()
					raw_key(KEY_ALT, false)
					await tree.physics_frame
					raw_key(side, false)
		var may := bd <= reach + 0.2 and now >= next_swing and not guard
		if style != "mash" and (float(b.t) < 90.0 or landing):
			may = false
		if may and style in ["guard", "parry"] and String(f.get("state", "")) not in ["recover", "staggered", "reel"] and now - last_open > 3500:
			pass                          # (nothing has come for a while: he opens)
		elif may and style in ["guard", "parry"] and String(f.get("state", "")) not in ["recover", "staggered", "reel"]:
			may = false                   # a careful man strikes when the other has struck
		if style in ["guard", "parry"] and String(f.get("state", "")) in ["recover", "staggered", "reel"]:
			last_open = now
		if may:
			mouse(MOUSE_BUTTON_LEFT, true)
			await tree.physics_frame
			observe()
			await tree.physics_frame
			mouse(MOUSE_BUTTON_LEFT, false)
			st.swings += 1
			next_swing = now + 380
		await tree.physics_frame
		observe()
		seq += 1
	Input.action_release(&"move_forward")
	if guard:
		mouse(MOUSE_BUTTON_RIGHT, false)
	await frames(4)
	var alive: Array = foes().map(func(r: Dictionary) -> String: return String(r.id))
	for id2: String in foe_hp:
		if not alive.has(id2):
			st.kills += 1
	st["foe_hp_left"] = foe_hp.duplicate()
	st.merge({"style": style, "note": note, "hp0": roundi(hp0), "hp1": roundi(a.hp), "downed": downed, "secs": (Time.get_ticks_msec() - start) / 1000.0,
		"foes": foe_names, "blows_met": res, "since_contact_s": (Time.get_ticks_msec() - last_contact) / 1000.0, "timeline": tl, "at": place()})
	duels.append(st)
	log_row("DUEL %s %s" % [style, note], JSON.stringify(st), "keys")
	return st


var duels: Array = []


## Opens F5/F9 and answers what the HUD said.
func save_key() -> String:
	var n0 := toasts.size()
	var t := Time.get_ticks_msec()
	await key("F5")
	await frames(10)
	var said := toasts.slice(n0).map(func(x: Dictionary) -> String: return String(x.text))
	return "%s in %d ms" % [str(said), Time.get_ticks_msec() - t]


func load_key() -> String:
	var n0 := toasts.size()
	var t := Time.get_ticks_msec()
	await key("F9")
	await frames(30)
	var said := toasts.slice(n0).map(func(x: Dictionary) -> String: return String(x.text))
	return "%s in %d ms" % [str(said), Time.get_ticks_msec() - t]


## What a save must bring back, in one line.
func body_state() -> Dictionary:
	var a := v.player_actor
	var p := a.global_position
	return {"pos": "(%.1f,%.1f,%.1f)" % [p.x, p.y, p.z], "hp": roundi(a.hp), "downed": a.is_down(), "purse": purse(), "clock": clock_str(), "dungeon": v._in_dungeon,
		"swimming": a.is_swimming, "in_water": a.in_water, "carried": a.carrier != null, "view": str(v.player_ctrl.view) if v.player_ctrl != null else "?",
		"items": items().size(), "quests": quests(), "foes": foes().size(), "panel": panel(), "on_floor": a.is_on_floor(), "ground": snappedf(float(v.world.landscape.ground_y_at(p.x, p.z)), 0.1)}
