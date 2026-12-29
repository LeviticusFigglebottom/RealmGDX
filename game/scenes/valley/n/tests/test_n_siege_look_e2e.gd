extends SceneTree
## Lane N, play review item 26 (docs/cloud/n/reach/review_town.md): a besieged town looks and acts besieged, and is
## itself again when the siege lifts. From New Journey ("A Land at War", seed 1: the menu's own calls, as
## test_walked_siege_journey), then player input only: keys through Input.parse_input_event (the ` key opens the
## developer console, the siege is typed into it and Enter pressed; N and the card's button to wait; the move key
## to walk; E at a stall). The `siege` console command (debug builds) lays siege with the nearest enemy host, as the
## Chronicle would (ValleySiege.force); the test reads state only.
##   BEFORE  the square's bunting and stalls are drawn as built, no watch at the edge, the people feel no siege
##   SIEGE   ` siege Enter: ValleySiege holds the town
##   LOOKS   every flag line taken down (hidden in the town chunk), every stall packed away (hidden, a table and its
##           stock crated in its place), two of the watch and a barrier at the town's edge toward the camp
##   MARKET  E at a stall: no card, the shut stall says the siege; the keepers are indoors (no stall_front)
##   PEOPLE  the town's reasons carry the siege; most people are indoors; whoever is out hurries; the talk is of it
##   LIFT    ` siege lift Enter: the bunting and stalls drawn as built again, no watch, keepers back at the stalls,
##           nobody hurries, the shut stall's line is the ordinary one
##   ERRORS  0 SCRIPT ERROR
## Planted faults each check catches are listed in the note. Exit code = failures.
## Run: godot --headless --path game --script res://scenes/valley/n/tests/test_n_siege_look_e2e.gd

const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const SEED := 1
const WW := preload("res://tests/war/war_worlds.gd")


class ErrorTrap extends Logger:
	var lines: Array[String] = []
	var count := 0

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		count += 1
		if lines.size() < 20:
			lines.append("%s:%d %s %s %s" % [file.get_file(), line, function, code.left(160), rationale.left(160)])

	func _log_message(_message: String, _error: bool) -> void:
		pass


var _passed := 0
var _failed := 0
var v: LivingValley = null
var slot := 0
var trap := ErrorTrap.new()
var launcher: RealmLauncher = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.add_logger(trap)
	_run.call_deferred()


func _ok(gate: String, label: String, cond: bool, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s :: %s%s" % [gate, label, (" -- " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s :: %s%s" % [gate, label, (" -- " + detail) if detail != "" else ""])


# ------------------------------------------------------------------ eyes

func frames(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func minute() -> int:
	return posmod(int(v.session._current_chronicle_tick()), 1440)


func clock_str() -> String:
	var m := minute()
	return "%02d:%02d" % [int(m / 60), m % 60]


func card_title() -> String:
	var card: Control = v.hud_orchestrator.interaction_card if v.hud_orchestrator != null else null
	if card == null or not bool(card.call(&"is_open")):
		return ""
	return String((card.get(&"_spec") as Dictionary).get("title", ""))


func last_toast() -> String:
	var lbl: Label = v.hud.get(&"_status_toast_lbl") if v.hud != null else null
	return lbl.text if lbl != null else ""


func ow() -> Node:
	return v.world.overworld if v.world != null else null


## The craft sites of `ids` that the town chunk holds, by state ("prefab" / "hidden").
func site_states(ids: Array) -> Dictionary:
	var out := {}
	for id: String in ids:
		var st := CraftCellPatch.site_state(ow(), id)
		if st != "absent":
			out[id] = st
	return out


func all_are(states: Dictionary, want: String) -> bool:
	if states.is_empty():
		return false
	for k: String in states:
		if String(states[k]) != want:
			return false
	return true


func residents() -> ValleyResidents:
	return v.ai_director.residents if v.ai_director != null else null


func reasons() -> Array:
	var dd: Variant = v.session.get(&"deeds")
	return ((dd as Object).get(&"store") as Object).get(&"town_reasons") as Array if dd != null else []


## Residents by what they are at: {stall: [keys at stall_front/closing_stall], out: drawn outdoors, inside: indoors}.
func census() -> Dictionary:
	var r := residents()
	var out := {"stall": [], "out": 0, "inside": 0, "people": 0}
	if r == null:
		return out
	for a: ValleyResidents.Agent in r.agents:
		if String(a.person.get("role", "")) == "guard":
			continue
		out["people"] = int(out["people"]) + 1
		if a.activity in ["stall_front", "closing_stall"]:
			(out["stall"] as Array).append(a.key)
		if a.final_phase == ValleyResidents.PH_INDOORS or a.final_phase == ValleyResidents.PH_AWAY:
			out["inside"] = int(out["inside"]) + 1
		else:
			out["out"] = int(out["out"]) + 1
	return out


# ------------------------------------------------------------------ hands

func key(kc: Key, unicode := 0) -> void:
	for pressed: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = kc
		ev.physical_keycode = kc
		ev.unicode = unicode if pressed else 0
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await frames(1)


## ` opens the developer console; the line is typed into it key by key, Enter runs it, ` closes it.
func console(line: String) -> String:
	await key(KEY_QUOTELEFT)
	await frames(2)
	var dc: DevConsole = v.hud_orchestrator.dev_console
	var edit := dc.get(&"_input_edit") as LineEdit
	if edit != null:
		edit.text = edit.text.replace("`", "")     # the toggle key's own character, if the field took it
	for ch in line:
		var kc: Key = OS.find_keycode_from_string(ch.to_upper()) if ch != " " else KEY_SPACE
		await key(kc, ch.unicode_at(0))
	await key(KEY_ENTER)
	await frames(2)
	var log_text := ""
	var lg: Variant = dc.get(&"_log_lines")
	if lg is Array:
		log_text = " / ".join((lg as Array).slice(-2))
	if v.hud_orchestrator.is_dev_console_open():
		await key(KEY_QUOTELEFT)
		await frames(2)
	if v.hud_orchestrator.is_dev_console_open():
		await key(KEY_ESCAPE)
		await frames(2)
	return log_text


func look_at(to: Vector3) -> void:
	var p := v.player_actor.global_position
	var d := Vector2(to.x - p.x, to.z - p.z)
	if d.length() < 0.01:
		return
	if v.player_ctrl != null:
		v.player_ctrl.cam_yaw = atan2(-d.x, -d.y)
	LJ.face(v, to)


func walk_keys(to: Vector3, stop := 1.0, max_s := 40.0) -> float:
	var start := Time.get_ticks_msec()
	Input.action_press(&"move_forward")
	var left := 999.0
	var best := INF
	var best_frame := 0
	var nframe := 0
	while true:
		var p := v.player_actor.global_position
		left = Vector2(to.x - p.x, to.z - p.z).length()
		if left <= stop or Time.get_ticks_msec() - start > int(max_s * 1000.0) or v._is_any_modal_open():
			break
		look_at(to)
		await physics_frame
		nframe += 1
		if left < best - 0.3:
			best = left
			best_frame = nframe
		elif nframe - best_frame > 180:
			break
	Input.action_release(&"move_forward")
	await frames(2)
	look_at(to)
	return left


## By keys, sidestepping where stuck; where keys cannot get there, LifeJourney's stepping (logged).
func go(to: Vector3, stop := 1.0) -> String:
	var left := await walk_keys(to, stop)
	var tries := 0
	while left > stop and tries < 4:
		var base := v.player_actor.global_position
		var dir := Vector2(to.x - base.x, to.z - base.z).normalized().rotated(deg_to_rad(70.0 if tries % 2 == 0 else -70.0)) * 3.0
		await walk_keys(base + Vector3(dir.x, 0, dir.y), 0.5, 2.0)
		left = await walk_keys(to, stop, 10.0)
		tries += 1
	if left <= stop + 0.05:
		return "keys"
	await LJ.walk_to(self, v, to, stop)
	look_at(to)
	await frames(2)
	print("    STEP: keys stuck %.1f m short of (%.0f, %.0f); LifeJourney stepping carried the rest" % [left, to.x, to.z])
	return "keys+step"


func close_all() -> void:
	for _i in 4:
		if not v._is_any_modal_open() and card_title() == "":
			return
		await key(KEY_ESCAPE)
		await frames(2)


## N and "wait an hour" until the clock is inside [from_h, to_h) (as a player brings on the day).
func wait_until(from_h: int, to_h: int) -> void:
	for _i in 30:
		var h := minute() / 60
		if h >= from_h and h < to_h:
			return
		await key(KEY_N)
		await frames(3)
		if not LJ.press_card(v, "wait_hour"):
			await close_all()
			return
		await frames(4)
		await close_all()


## The look settles: ValleySiege steps it every 0.2 s and the town chunk's patches land a few steps later.
func settle(cond: Callable, max_frames := 1600) -> bool:
	for _i in max_frames:
		if bool(cond.call()):
			return true
		await frames(1)
	return bool(cond.call())


## SETUP: the console lays siege with a host another realm really has in the field, and since the longer histories this world may have none on
## its first morning, though its realm is at war: every other realm is set at war with it, and the days pass until a host has risen.
func _a_host_in_the_field() -> void:
	var ch: Object = v.session.chronicle
	var sid := int(v.session.active_settlement_id)
	var owner := int(WW.row_of(ch, sid).get("owner", 0))
	var theirs := func() -> bool: return (ch.call(&"get_parties") as Array).any(func(p: Dictionary) -> bool:
		return String(p.get("kind", "")) == "army" and int(p.get("owner", 0)) != owner)
	if theirs.call():
		return
	for r: Dictionary in ch.call(&"get_realms"):
		if bool(r.get("alive", false)) and int(r.id) != owner and int(r.get("leader", 0)) != 0:
			ch.call(&"debug_declare_war", int(r.id), owner)
	var days := 0
	while days < 60 and not theirs.call():
		ValleyOrientation.pass_minutes(v, 1440)
		await frames(10)
		days += 1
	await close_all()
	await wait_until(9, 16)
	await frames(30)
	print("  SETUP: a host of another realm in the field after %d days" % days)


# ------------------------------------------------------------------ the run

func _run() -> void:
	print("== lane N item 26: a besieged town looks and acts besieged ==")
	var tmp := OS.get_user_data_dir().path_join("n_siege_look_tmp")
	DirAccess.make_dir_recursive_absolute(tmp)
	launcher = FD.make_launcher(self, tmp, "siege_look")
	await frames(3)
	var menu := launcher.menu_node
	menu.select_experience("war")
	menu.set_world_seed(SEED)
	menu.start_watch_world(5)
	var ch0: Object = menu.watch_mode.ch
	var roster: Array = menu.spawn_picker.inspect_settlements(ch0)
	var gen := menu.spawn_picker.generate_backgrounds(ch0, int((roster[0] as Dictionary).id), 0)
	menu.spawn_picker.select_background(0, String(((gen.get("backgrounds", []) as Array)[0] as Dictionary).id))
	var cfg := menu.launch_new_world()
	await frames(4)
	v = launcher.active_world as LivingValley
	_ok("BOOT", "New Journey (A Land at War) reaches the walked valley", bool(cfg.get("ok", false)) and v != null, String(cfg.get("error", "")))
	if v == null:
		await _finish()
		return
	v.enable_autosave = false
	slot = v.local_slot
	await frames(60)
	await close_all()
	await wait_until(9, 16)
	await frames(30)
	print("  start %s at %s; town %s" % [clock_str(), str(v.player_actor.global_position.round()), v.session.settlement_name()])
	var vs := ValleySiege.of(v)
	var lk := ValleySiegeLook.of(v)

	# ---- BEFORE
	var b0 := site_states(ValleySiegeLook.BUNTING)
	var s0 := site_states(ValleySiegeLook.STALLS)
	var c0 := census()
	print("  before: bunting %s stalls %s; at the stalls %s, out %d of %d; reasons %s" % [str(b0), str(s0), str(c0.stall), int(c0.out), int(c0.people), str(reasons())])
	_ok("BEFORE", "the square's flag lines stand as built (4 in the town chunk)", b0.size() >= 4 and all_are(b0, "prefab"), str(b0))
	_ok("BEFORE", "the square's five stalls stand as built", s0.size() == 5 and all_are(s0, "prefab"), str(s0))
	_ok("BEFORE", "no siege, nobody kept indoors by one, the keepers at their stalls", not vs.is_besieged() and not ("siege" in reasons())
		and not (c0.stall as Array).is_empty() and residents().hurry == 1.0, "%s %s" % [str(reasons()), str(c0.stall)])

	await _a_host_in_the_field()
	# ---- SIEGE by the console
	var said := await console("siege")
	_ok("SIEGE", "` siege Enter: a host lays siege to the town", vs.is_besieged(), "console: %s; %s" % [said, str(vs.state().siege)])
	if not vs.is_besieged():
		_why_no_host()
		await _finish()
		return
	await settle(func() -> bool: return all_are(site_states(ValleySiegeLook.BUNTING), "hidden") and all_are(site_states(ValleySiegeLook.STALLS), "hidden"))

	# ---- LOOKS
	var b1 := site_states(ValleySiegeLook.BUNTING)
	var s1 := site_states(ValleySiegeLook.STALLS)
	_ok("LOOKS", "every flag line is taken down", b1.size() == b0.size() and all_are(b1, "hidden"), str(b1))
	_ok("LOOKS", "every stall is packed away (the striped stall hidden)", s1.size() == 5 and all_are(s1, "hidden"), str(s1))
	var sh: Array = lk.look.get("shutters", [])
	_ok("LOOKS", "a bare table and the stock crated stand in each stall's place", sh.size() == 5, str(sh.map(func(r: Dictionary) -> String: return String(r.site))))
	var watch: Array = lk.look.get("watch", [])
	var gate: Vector3 = lk.look.get("gate", Vector3.INF)
	var gd := Vector2(gate.x - ValleySiege.TOWN_ANCHOR.x, gate.z - ValleySiege.TOWN_ANCHOR.z)
	var toward := gd.normalized().dot(Vector2(vs.dir().x, vs.dir().z)) if gd.length() > 0.1 else 0.0
	var holder := v.get_node_or_null(^"SiegeLookPeople") as StandIns
	_ok("LOOKS", "two of the watch stand at the town's edge on the camp's side (%.0f m out)" % gd.length(), watch.size() == 2 and holder != null
		and holder.has_person("watch_0") and holder.has_person("watch_1") and gd.length() >= 22.0 and gd.length() <= 38.0 and toward > 0.95,
		"gate %s dir %s" % [str(gate.round()), str(vs.dir())])
	print("  PHOTO: gate %s (facing the camp at %s), stalls %s" % [str(gate.round()), str(vs.camp_pos().round()), str(sh.map(func(r: Dictionary) -> String: return "%s %s" % [String(r.site), str((r.pos as Vector3).round())]))])

	# ---- PEOPLE (the plan is re-read every in-game minute)
	await frames(90)
	var c1 := census()
	var rs := reasons()
	print("  under siege %s: at the stalls %s, out %d of %d (before %d), reasons %s" % [clock_str(), str(c1.stall), int(c1.out), int(c1.people), int(c0.out), str(rs)])
	_ok("PEOPLE", "the town feels the siege (and the shut market)", "siege" in rs and ValleySiegeLook.SHUT_TOKEN in rs, str(rs))
	_ok("MARKET", "the keepers are indoors: nobody at a stall", (c1.stall as Array).is_empty(), str(c1.stall))
	_ok("PEOPLE", "most people are indoors: fewer than half of those out before are out", int(c1.out) * 2 <= int(c0.out) and int(c1.out) < int(c0.out),
		"out %d -> %d" % [int(c0.out), int(c1.out)])
	_ok("PEOPLE", "whoever is out hurries (x%.1f)" % residents().hurry, residents().hurry > 1.4)
	var dd: ValleyDeeds = v.session.get(&"deeds")
	var talked := {}                # reason -> lines: the town has other troubles too, and one line proves nothing
	var lines: Array[String] = []
	for t in 240:
		for a: ValleyResidents.Agent in residents().agents:
			var tl: Dictionary = dd.town_bark_line(slot, a.key, 60)
			if not tl.is_empty():
				talked[String(tl.reason)] = int(talked.get(String(tl.reason), 0)) + 1
				lines.append("%s: %s" % [a.key, String(tl.text)])
		if lines.size() >= 9:
			break
		await frames(1)
	var most := 0
	for r: String in talked:
		if r != "siege":
			most = maxi(most, int(talked[r]))
	_ok("PEOPLE", "what people say in the street is of the siege more than of anything else", int(talked.get("siege", 0)) > most, "%s %s" % [str(talked), str(lines)])

	# ---- MARKET: E at a stall
	var front: Vector3 = v._deeds_presenter().stall_front_at(0, v.player_actor.global_position.y)
	var via := await go(front, 0.8)
	await frames(4)
	await key(KEY_E)
	await frames(6)
	var toast := last_toast()
	_ok("MARKET", "E at a stall (%s): no stall card, the shut stall says the siege" % via, card_title() == "" and toast.contains(ValleySiegeLook.word("stall_shut").left(24)),
		"card '%s' toast '%s'" % [card_title(), toast])
	_ok("MARKET", "the Market page is shut too (W's reason)", v.session.surfaces.market_closed_reason != "", v.session.surfaces.market_closed_reason)
	await close_all()

	# ---- LIFT
	var said2 := await console("siege lift")
	_ok("LIFT", "` siege lift Enter: the siege is lifted", not vs.is_besieged(), said2)
	await settle(func() -> bool: return all_are(site_states(ValleySiegeLook.BUNTING), "prefab") and all_are(site_states(ValleySiegeLook.STALLS), "prefab"))
	var b2 := site_states(ValleySiegeLook.BUNTING)
	var s2 := site_states(ValleySiegeLook.STALLS)
	_ok("LIFT", "the flag lines are up again and the stalls drawn as built", all_are(b2, "prefab") and all_are(s2, "prefab") and b2.size() == b0.size() and s2.size() == 5,
		"%s %s" % [str(b2), str(s2)])
	_ok("LIFT", "the watch has left the edge; no packed stalls", holder != null and not holder.has_person("watch_0") and (lk.look.get("shutters", []) as Array).is_empty()
		and (lk.look.get("watch", []) as Array).is_empty())
	await frames(90)
	var c2 := census()
	print("  lifted %s: at the stalls %s, out %d, reasons %s" % [clock_str(), str(c2.stall), int(c2.out), str(reasons())])
	_ok("LIFT", "the siege is gone from the people's reasons; nobody hurries", not ("siege" in reasons()) and not (ValleySiegeLook.SHUT_TOKEN in reasons()) and residents().hurry == 1.0,
		str(reasons()))
	_ok("LIFT", "the keepers go back to their stalls and people are out again", not (c2.stall as Array).is_empty() and int(c2.out) > int(c1.out), "%s out %d" % [str(c2.stall), int(c2.out)])
	_ok("LIFT", "a market open again (no closed reason)", v.session.surfaces.market_closed_reason == "", v.session.surfaces.market_closed_reason)
	_ok("LIFT", "a shut stall's line is no longer the siege's", v._deeds_presenter().closed_stall_line() != ValleySiegeLook.word("stall_shut"))
	_ok("ERRORS", "0 SCRIPT ERROR in the run", trap.count == 0, str(trap.lines))
	await _finish()


func _why_no_host() -> void:
	var ch: Object = v.session.chronicle
	var sid := int(v.session.active_settlement_id)
	var me := {}
	for st: Dictionary in ch.call(&"get_settlements"):
		if int(st.id) == sid:
			me = st
	var en: Array = []
	for r: Dictionary in ch.call(&"get_realms"):
		if int(r.id) == int(me.get("owner", 0)):
			en = Array(r.get("enemies", PackedInt64Array()))
	var hosts: Array = []
	for p: Dictionary in ch.call(&"get_parties"):
		if String(p.get("kind", "")) == "army":
			hosts.append("%d owner %d" % [int(p.id), int(p.owner)])
	print("  no host: sid %d %s owner %d enemies %s armies %s" % [sid, String(me.get("name", "")), int(me.get("owner", 0)), str(en), str(hosts)])


func _finish() -> void:
	if launcher != null and is_instance_valid(launcher):
		launcher.queue_free()
	for _i in 3:
		await process_frame
	print("== %d passed, %d failed ==" % [_passed, _failed])
	print("SUMMARY %d/%d" % [_passed, _passed + _failed])
	quit(_failed)
