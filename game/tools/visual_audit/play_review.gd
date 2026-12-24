extends SceneTree
## Lane play-review: the real game from New Journey, windowed, driven by a short text script of player commands, with
## pictures and film strips. One batch = one script file = one short windowed run.
##   godot --path game --script res://tools/visual_audit/play_review.gd -- script=<file.txt> out=<dir>
##     [res=1920x1080] [seed=11] [preset=old_empire] [family=market_craft] [quit_s=280]
## A script is one command a line (# = comment):
##   hour H [hold]             the sky clock to H (hold: it stands still)
##   at X Z TX TZ [pitch] [s]  the hero stands at X,Z and looks at TX,TZ (staging: a teleport, always logged)
##   go NAME [dist] [pitch]    as `at`, in front of a named place (see _places)
##   walk X Z [max_s]          walks there with the move key (real controller, real collision)
##   key ACTION                one press of an input action
##   hold ACTION S             the action held for S seconds
##   pick ID                   presses the open card's choice with that id ("pick a|b": the first one there)
##   shot NAME                 a picture; the log line carries the prompt, the card and the purse
##   film NAME N DT            N pictures, DT seconds apart
##   cam X H Z TX TH TZ [fov]  a free camera (heights above the ground); `cam off` gives the player's back
##   hud on|off, wait S, view  the HUD, a pause, the first/third person key
##   do EXPR                   an expression with v (LivingValley), s (session), a (the hero's body); printed
##   coin N                    puts N copper in the purse (staging, logged)
##   people R                  prints who and what stands within R m of the hero
##   note TEXT                 what the next picture has to show (its caption on the sheet)
##   expect WORDS              EXPECT ok / MISS in the log: the prompt, the open card or the screen says WORDS ("a|b": either)
##   find X Z WORDS            stands near X,Z where the prompt says WORDS (staging: tries spots round it)
##   use X Z WORDS             `find`, then the interact key
##   till H                    the living clock on to hour H as the wait key passes it (people and shops follow)
##   night                     a night's rest in the Flagon
##   click WORDS               the first button on screen whose name is or whose text holds WORDS
##   screen ACTION NAME        presses the key, a picture, Esc
##   esc                       closes whatever is open
##   scene LINE STAGE [cam]    a great line stood at one of its stages (staging: the run is put there), the hero 3 m off
##   town N                    the hero on the square of the N-th generated town (0 = most kinds of business; `towns` lists them)
##   keepers N MAX NAME        before each open business of town N in turn: a picture of the door and its keeper, E, the card
##   mouth N [M]               M metres (default 6) before the N-th dungeon's mouth, looking at it (region=1)
##   country N [M]             the same before the N-th wild place of the open country (region=1)
##   ride NAME                 the atlas's ride to a settlement whose name holds NAME
##   size WxH                  the window's size from here on
## The first line may carry the run's own arguments: `#! seed=3 exp=war region=1 knobs=player.needs:full theme=... quit_s=280`.
## With `menu=1` the script begins at the title: `click`, `shot`, `wait` and `size` work there, `begin` goes in.
## Every run writes shots.json (name, caption, hour, place, prompt, card) beside the pictures; `EXPECT MISS` and
## `NO SPOT` lines are what to read first. dry=1 (headless) does all of it but the pictures.

const LJ := preload("res://tests/life/life_journey.gd")
const DoorTest := preload("res://tests/slice_ws2/test_flagon_door.gd")
const TownDrive := preload("res://tests/townlife/town_drive.gd")
const ZJ := preload("res://tests/z/z_journey.gd")

var _a := {"script": "", "out": "user://play_review", "res": "1920x1080", "seed": "11", "preset": "old_empire",
	"family": "market_craft", "quit_s": "280", "start": "0"}
var v: LivingValley = null
var _launcher: Node = null
var _cam: Camera3D = null
var _t0 := 0
var _n := 0
var _note := ""
var _shots: Array = []
var _miss := 0
var _tmp := ""
var _dry := false                # headless: every step, prompt and card in the log, no pictures


func _initialize() -> void:
	var given := {}
	for a: String in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			given[kv[0]] = kv[1]
	var head := FileAccess.get_file_as_string(String(given.get("script", ""))).get_slice("\n", 0)
	if head.begins_with("#!"):                          # the run's own arguments; the command line's win
		for a: String in head.substr(2).split(" ", false):
			_a[a.get_slice("=", 0)] = a.get_slice("=", 1).strip_edges()
	_a.merge(given, true)
	if String(_a.get("region", "")) != "":
		OS.set_environment("REALM_REGION", String(_a.region))
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _seconds(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _over() -> bool:
	return Time.get_ticks_msec() - _t0 > int(float(String(_a.quit_s)) * 1000.0)


func _run() -> void:
	_t0 = Time.get_ticks_msec()
	_dry = DisplayServer.get_name() == "headless" and String(_a.get("dry", "")) == "1"
	if DisplayServer.get_name() == "headless" and not _dry:
		push_error("play_review: needs a real window (dry=1: the steps and the log only)")
		quit(2)
		return
	var f := FileAccess.open(String(_a.script), FileAccess.READ)
	if f == null:
		push_error("play_review: no script %s" % String(_a.script))
		quit(2)
		return
	var lines := f.get_as_text().split("\n")
	DirAccess.make_dir_recursive_absolute(String(_a.out))
	var wh := String(_a.res).split("x")
	root.mode = Window.MODE_WINDOWED
	root.borderless = true
	root.size = Vector2i(int(wh[0]), int(wh[1]))
	root.position = Vector2i.ZERO
	await _frames(4)
	var tmp := OS.get_user_data_dir().path_join("play_review_%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(tmp)
	_tmp = tmp
	_launcher = DoorTest.make_launcher(self, tmp, "play")
	await _frames(3)
	if String(_a.get("menu", "")) == "1":
		await _seconds(1.5)
		await _lines(lines)
		_finish()
		return
	if String(_a.get("exp", "")) != "":                # a way to begin, by the menu's own buttons (a preset picked after it undid its rules)
		await _click("NewGameButton")
		await _frames(3)
		await _click("Experience_" + String(_a.exp))
		await _frames(3)
		(_launcher.get("menu_node") as Node).call("set_world_seed", int(String(_a.seed)))
		print("play_review: %s, seed %s" % [_a.exp, _a.seed])
		await _do("begin")
		if v == null:
			quit(1)
			return
		await _lines(lines)
		_finish()
		return
	if _a.has("text"):                                 # the reader's text size, as the settings page would have saved it
		print("play_review: text size %s ok=%s" % [_a.text, (_launcher.get("prefs_store") as Object).call(&"set_pref", 0, "accessibility.text_size", float(String(_a.text))) if _launcher.get("prefs_store") != null else false])
	var j: Dictionary
	if _a.has("disc"):
		j = await _by_creator()
	elif _a.has("knobs") or _a.has("theme"):             # a preset sets the rules afresh, so they are picked after it (z_journey.gd)
		var menu := _launcher.get("menu_node") as MainMenu
		if _a.has("theme"):
			print("play_review: theme %s ok=%s" % [_a.theme, menu.select_theme(String(_a.theme)).get("ok")])
		menu.select_preset(String(_a.preset))
		menu.set_world_seed(int(String(_a.seed)))
		for kv: String in String(_a.get("knobs", "")).split(",", false):
			var raw: Variant = JSON.parse_string(kv.get_slice(":", 1))
			var r: Dictionary = menu.schema_config.set_knob(kv.get_slice(":", 0), kv.get_slice(":", 1) if raw == null else raw)
			print("play_review: rule %s ok=%s" % [kv, r.get("ok")])
		j = ZJ._wizard_rest(_launcher as RealmLauncher, String(_a.family))
	else:
		j = DoorTest.wizard_journey(_launcher as RealmLauncher, String(_a.preset), int(String(_a.seed)), int(String(_a.start)), String(_a.family))
	await _frames(4)
	v = _launcher.get("active_world") as LivingValley
	if v != null and _a.has("adopt"):                  # live as a lord of the valley's realm (the take-over start)
		v = await _as_lord(v, tmp)
	if not bool(j.get("ok", false)) or v == null:
		push_error("play_review: no valley: %s" % String(j.get("error", "")))
		quit(1)
		return
	await _arrive()
	await _lines(lines)
	_finish()


## New Journey through "Who You Are" with the discipline `disc` (blade, bow, staff, hybrid...), as first_look.gd goes.
func _by_creator() -> Dictionary:
	var menu := _launcher.get("menu_node") as MainMenu
	menu.start_new_game_flow(1)
	await _seconds(0.5)
	menu.set_world_seed(int(String(_a.seed)))
	for st: int in [MainMenu.STEP_REALM, MainMenu.STEP_RULES, MainMenu.STEP_HISTORY, MainMenu.STEP_ORIGIN]:
		menu.set_wizard_step(st)
		await _seconds(1.0)
	(menu.find_child("WizardNextButton", true, false) as Button).pressed.emit()
	await _seconds(0.8)
	var cc: CharacterCreator = menu._creator_view
	if cc == null:
		return {"ok": false, "error": "the creator did not open"}
	cc.apply_preset("wayfarer")
	cc.set_page("lifepath")
	var stages := CreatorRules.stage_ids()
	var path := ["raised.market_town", "youth.poacher", "became.hunter", "drive.debt"]
	for i in stages.size():
		cc.choose_option(stages[i], path[i], false)
	cc.choose_discipline(String(_a.disc))
	cc.set_character_name("Maud Fenwick")
	cc.set_page("summary")
	await _seconds(0.3)
	(cc.find_child("CreatorNextButton", true, false) as Button).pressed.emit()
	var t := Time.get_ticks_msec()
	while not (_launcher.get("active_world") is LivingValley) and Time.get_ticks_msec() - t < 120000:
		await process_frame
	return {"ok": _launcher.get("active_world") is LivingValley, "error": "the creator's Begin did not reach the valley"}


## The card lifts, the arrival's question comes and is answered.
func _arrive() -> void:
	var veil: CanvasLayer = _launcher.call(&"loading_veil") if is_instance_valid(_launcher) else null
	while veil != null and veil.visible and Time.get_ticks_msec() - _t0 < 90000:
		await process_frame
	print("play_review: in the valley after %.1f s, hour %.2f at %s" % [(Time.get_ticks_msec() - _t0) / 1000.0, v.atmosphere_rig.get_hour(), v.player_actor.global_position])
	var t_ask := Time.get_ticks_msec()                 # the arrival's question comes a few seconds in: "I know these roads"
	while not ValleyOrientation.is_asking(v) and Time.get_ticks_msec() - t_ask < 14000:
		await process_frame
	if ValleyOrientation.is_asking(v):
		await _seconds(0.5)
		await _act(&"dialogue_choice_2")
		await _seconds(1.0)
		if ValleyOrientation.is_asking(v):             # an experience's own card has the one answer
			await _act(&"dialogue_choice_1")
			await _seconds(1.0)
	print("play_review: arrival question answered=%s after %.1f s" % [not ValleyOrientation.is_asking(v), (Time.get_ticks_msec() - t_ask) / 1000.0])


func _lines(lines: PackedStringArray) -> void:
	for raw: String in lines:
		var ln := raw.strip_edges()
		if ln == "" or ln.begins_with("#"):
			continue
		if _over():
			print("play_review: OUT OF TIME at '%s'" % ln)
			break
		if v == null and not w0_in_menu(ln):
			print("play_review: '%s' needs the valley; `begin` first" % ln)
			continue
		await _do(ln)


static func w0_in_menu(ln: String) -> bool:
	return ln.get_slice(" ", 0) in ["click", "shot", "wait", "size", "note", "expect", "begin", "rule", "hover", "scroll"] or ln.begins_with("do tool._scale")


func _finish() -> void:
	var f := FileAccess.open("%s/shots.json" % _a.out, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(_shots, " "))
	print("play_review: done, %d pictures in %.0f s, %d expectations missed" % [_n, (Time.get_ticks_msec() - _t0) / 1000.0, _miss])
	DoorTest._rm_tree(_tmp)
	OS.kill(OS.get_process_id())


func _act(action: StringName) -> void:
	for down: bool in [true, false]:
		var ev := InputEventAction.new()
		ev.action = action
		ev.pressed = down
		ev.strength = 1.0 if down else 0.0
		Input.parse_input_event(ev)
		await _frames(3)


func _do(ln: String) -> void:
	var w := ln.split(" ", false)
	match w[0]:
		"hour":
			v.atmosphere_rig.set_hour(float(w[1]), w.size() > 2)
			await _seconds(1.5)
		"at":
			await _stand(Vector3(float(w[1]), 0, float(w[2])), Vector3(float(w[3]), 0, float(w[4])), float(w[5]) if w.size() > 5 else -0.14, float(w[6]) if w.size() > 6 else 0.8)
		"go":
			var pl: Array = _place(w[1])
			if pl.is_empty():
				print("play_review: no place %s" % w[1])
				return
			var p: Vector3 = pl[0]
			var out: Vector3 = pl[1]
			await _stand(p + out * (float(w[2]) if w.size() > 2 else 1.4), p, float(w[3]) if w.size() > 3 else -0.14)
		"walk":
			await _walk(Vector3(float(w[1]), 0, float(w[2])), float(w[3]) if w.size() > 3 else 25.0)
		"key":
			await _act(StringName(w[1]))
			await _seconds(0.7)
		"hold":
			Input.action_press(StringName(w[1]))
			await _seconds(float(w[2]))
			Input.action_release(StringName(w[1]))
		"pick":
			var ids: PackedStringArray = []
			var ok := false
			for b: Button in _choices():
				ids.append(String(b.get_meta(&"choice_id")) + ("(off)" if b.disabled else ""))
			for id: String in w[1].split("|"):
				for b: Button in _choices():
					if not ok and not b.disabled and _fits(String(b.get_meta(&"choice_id")), id):
						b.pressed.emit()
						ok = true
				if ok:
					break
			print("play_review: pick %s -> %s of %s" % [w[1], ok, ",".join(ids)])
			await _seconds(0.8)
		"shot":
			await _shot(w[1])
		"film":
			for i in int(w[2]):
				await _shot("%s_%02d" % [w[1], i], i == 0)
				await _seconds(float(w[3]))
		"cam":
			if w[1] == "off":
				if _cam != null:
					_cam.queue_free()
					_cam = null
				v.player_ctrl.cam.make_current()
				return
			if _cam == null:
				_cam = Camera3D.new()
				v.add_child(_cam)
				_cam.far = GraphicsQuality.VIEW_FAR_M
			_cam.fov = float(w[7]) if w.size() > 7 else 55.0
			var c := _gp(float(w[1]), float(w[3]), float(w[2]))
			_cam.look_at_from_position(c, _gp(float(w[4]), float(w[6]), float(w[5])))
			_cam.make_current()
			await _seconds(1.2)
		"hud":
			v.hud.visible = w[1] == "on"
			if v.hud_orchestrator != null:
				v.hud_orchestrator.visible = w[1] == "on"
		"wait":
			await _seconds(float(w[1]))
		"view":
			v.toggle_camera_view()
			await _seconds(0.6)
		"coin":
			v.session.surfaces.credit_coin(v.local_slot, int(w[1]))
			print("play_review: STAGED %s copper, purse %d" % [w[1], _purse()])
		"do":
			var e := Expression.new()
			var src := ln.substr(3)
			if e.parse(src, ["v", "s", "a", "life", "tool"]) != OK:
				print("play_review: do: %s" % e.get_error_text())
				return
			var r: Variant = e.execute([v, v.session, v.player_actor, ValleyLife.of(v), self] if v != null else [null, null, null, null, self], self, true)
			print("play_review: do %s = %s" % [src, str(r).left(600)])
			await _frames(2)
		"hours":                                       # the living clock run on, an hour at a time; W[2]: no longer than until that choice is on offer; W[3] is pressed whenever it comes first
			for _h in int(w[1]):
				(v.living_clock as LivingClock).advance_minutes(60)
				(v.living_clock as LivingClock).flush_jobs()
				await _frames(1 if w.size() < 3 else 12)
				if w.size() > 2 and _choices().any(func(b: Button) -> bool: return _fits(String(b.get_meta(&"choice_id")), w[2])):
					print("play_review: %s after %d h" % [w[2], _h + 1])
					break
				if w.size() > 3:
					for b: Button in _choices():
						if _fits(String(b.get_meta(&"choice_id")), w[3]):
							b.pressed.emit()
							await _frames(12)
							break
		"drum":                                        # W[1] days at most, until the serjeant's drum calls; the roll answered every third day
			for day in int(w[1]):
				for _dh in 24:
					(v.living_clock as LivingClock).advance_minutes(60)
					(v.living_clock as LivingClock).flush_jobs()
					await _frames(6)
					if _choices().any(func(b: Button) -> bool: return String(b.get_meta(&"choice_id")) == "call_go"):
						print("play_review: the drum after %d days" % day)
						return
				if day % 3 == 2:
					await _do("use 51 25.5 serjeant|recruit")
					for b: Button in _choices():
						if String(b.get_meta(&"choice_id")) == "roll" and not b.disabled:
							b.pressed.emit()
							break
					await _seconds(0.5)
					await _leave_card()
			_miss += 1
			print("play_review: no drum: pick call_go -> false of nothing in %s days" % w[1])
		"tosiege":                                     # W[1] metres townward of the siege lines, looking at the camp
			var vs := ValleySiege.of(v)
			for _i in 80:                             # the ride there builds the town first
				if vs.is_besieged() and vs.props != null:
					break
				await _seconds(0.5)
				vs = ValleySiege.of(v)
			print("play_review: before %s, besieged %s, %s's lines at %s" % [v.session.settlement_name(int(v.session.active_settlement_id)), vs.is_besieged(), vs.command.side(v.local_slot), vs.lines_pos()])
			if not vs.is_besieged():
				print("play_review: no siege within this town")
			var front := vs.lines_pos()
			await _stand(front - vs.dir() * float(w[1]), vs.camp_pos() if float(w[1]) > 6.0 else front)
		"siege":
			await _to_siege(int(w[1]) if w.size() > 1 else 60)
		"stage":
			_stage(w[1])
			await _seconds(1.2)
		"unstage":
			var wi := ValleyLife.of(v).provider("wild") as WildEncounters
			if wi._live.has(v.local_slot):
				wi._clear_bodies(wi._live[v.local_slot])
				wi._live.erase(v.local_slot)
		"before":                                      # W[1]: a place by name, W[2] metres in front of it (under 0: behind), looking at it
			var bp := _place(w[1])
			if bp.is_empty():
				_miss += 1
				print("play_review: NOT FOUND: no place named %s" % w[1])
			else:
				var bo: Vector3 = (bp[1] as Vector3) * float(w[2])
				await _stand((bp[0] as Vector3) + Vector3(bo.x, 0, bo.z), bp[0])
		"stage_of_house":                              # at the plot's table: buys what the stage needs, a button at a time, then hires
			for _k in 12:
				var more: Array = _choices().filter(func(b: Button) -> bool: return not b.disabled and String(b.get_meta(&"choice_id")).begins_with("buy:"))
				if more.is_empty():
					break
				(more[0] as Button).pressed.emit()
				await _seconds(0.3)
			if _choices().any(func(b: Button) -> bool: return not b.disabled and String(b.get_meta(&"choice_id")) == "hire"):
				await _do("pick hire")
		"house_to":                                    # W[1] the stage to be built (4 the last), W[2] days at most: every morning to the table, buying what the market has
			var hs := ValleyHomestead.of(v)
			for d in int(w[2]):
				if hs.stage(v.local_slot) >= int(w[1]) or hs.phase(v.local_slot) == "home":
					break
				await _do("use plot_table building")
				await _do("stage_of_house")
				await _do("esc")
				await _do("hours 24")
			print("play_review: the house is at stage %d, %s" % [hs.stage(v.local_slot), hs.phase(v.local_slot)])
			if hs.stage(v.local_slot) < int(w[1]) and hs.phase(v.local_slot) != "home":
				print("play_review: no choice of the builders' led to stage %s within %s days" % [w[1], w[2]])
		"land":                                        # W[1]: a livelihood place (data/ai/land.json), W[2] metres off it, on its dry side
			var pl: Dictionary = ValleyLand.of(v).places.get(w[1], {})
			if pl.is_empty():
				print("play_review: no land place %s of %s" % [w[1], ValleyLand.of(v).places.keys()])
				return
			var lp: Vector3 = pl["pos"]
			var best := lp
			var bs := INF
			for k in 16:
				var q := lp + Vector3(sin(TAU * k / 16.0), 0, cos(TAU * k / 16.0)) * float(w[2])
				var s := absf(float(v.world.ground_y_at(q.x, q.z)) - lp.y)
				if s < bs:
					bs = s
					best = q
			await _stand(best, lp)
		"thieve":                                      # lifts from one kept stall after another until somebody names the thief
			for i in 9:
				await _to_stall(i * 3)
				await _act(&"interact")
				await _seconds(0.5)
				await _do("pick steal")
				if ValleyLaw.of(v.session).bounty(v.local_slot) > 0:
					break
				v.atmosphere_rig.set_hour(v.atmosphere_rig.get_hour() + 0.35)
			print("play_review: bounty %d" % ValleyLaw.of(v.session).bounty(v.local_slot))
		"until":                                       # W[1] seconds at most, until a choice W[2] is on offer
			var t_u := Time.get_ticks_msec()
			while Time.get_ticks_msec() - t_u < int(float(w[1]) * 1000.0):
				var there := false
				for b: Button in _choices():
					for id: String in w[2].split("|"):
						there = there or _fits(String(b.get_meta(&"choice_id")), id)
				if there:
					break
				await _frames(10)
			print("play_review: waited %.0f s for %s" % [(Time.get_ticks_msec() - t_u) / 1000.0, w[2]])
		"stall":
			await _to_stall()
		"talk":
			await _to_person(w[1], float(w[2]) if w.size() > 2 else 1.7)
		"follower":                                    # one of your own band, where they stand now: "follower maren", then their card
			var open := false
			for _t in 4:                                 # they walk: what was in reach is a stride off when E goes down
				var fb: Vector3 = _follower(w[1])
				if fb == Vector3.INF or open:
					break
				if await _find(fb.x, fb.z, "speak with"):
					await _act(&"interact")
					await _seconds(0.9)
					open = not _choices().is_empty()
			if not open:
				_miss += 1
				print("play_review: EXPECT MISS no card of a follower like %s" % w[1])
		"people":
			_people(float(w[1]))
		"note":
			_note = ln.substr(5)
		"expect":
			_expect(ln.substr(7))
		"find":
			await _find(float(w[1]), float(w[2]), " ".join(w.slice(3)))
		"use":
			var by_name := not w[1].is_valid_float()        # `use war_council_table map table`: where the game has put it, not where the plan wants it
			var named: Array = _place(w[1]) if by_name else []
			if by_name and named.is_empty():
				_miss += 1
				print("play_review: NOT FOUND: no place named %s" % w[1])
			elif await _find((named[0] as Vector3).x if by_name else float(w[1]), (named[0] as Vector3).z if by_name else float(w[2]), " ".join(w.slice(2 if by_name else 3))):
				await _act(&"interact")
				await _seconds(0.9)
		"till":
			var left := posmod(int(roundf(float(w[1]) * 60.0)) - ValleyOrientation.visible_minute(v), 1440)
			while left > 0:                             # an hour at a time: the street empties and fills on the way
				ValleyOrientation.pass_minutes(v, mini(left, 60))
				left -= 60
				await _frames(2)
			await _seconds(1.5)
			print("play_review: waited until %.2f" % v.atmosphere_rig.get_hour())
		"night":
			await _leave_card()
			if await LJ.stand_for_rest(self, v):
				await _act(&"interact")
				await _seconds(0.5)
				print("play_review: a night's rest taken=%s" % await LJ.answer_inn(self, v))
			else:
				print("play_review: NO SPOT where the Flagon offers a room")
			await _seconds(1.5)
		"click":
			await _click(ln.substr(6))
		"screen":
			await _act(StringName(w[1]))
			await _seconds(1.0)
			await _shot(w[2])
			await _esc()
		"esc":
			await _esc()
		"scene":
			await _scene(w[1], w[2])
		"towns":
			for e: Dictionary in _towns():
				var t: Dictionary = e["town"]
				print("play_review: town %s, %s, %s, at %s, %d businesses: %s" % [t["name"], t["tier"], t["culture"], t["centre"], (e["businesses"] as Array).size(), ",".join(_kinds_of(e).keys())])
		"town":
			await _town(int(w[1]))
		"keepers":
			await _keepers(int(w[1]), int(w[2]), w[3])
		"mouth":
			var ents: Array = v.world.region.design.entrances if v.world.region != null else []
			if int(w[1]) >= ents.size():
				_miss += 1
				print("play_review: EXPECT MISS no mouth %s of %d" % [w[1], ents.size()])
				return
			var en: Dictionary = ents[int(w[1])]
			var mp: Vector2 = en["mouth"]
			var from := mp + (en["out"] as Vector2).normalized() * (float(w[2]) if w.size() > 2 else 6.0)
			print("play_review: mouth %s slot %s piece %s at %s" % [en["id"], en["slot"], en["piece"], mp])
			v.world.teleport_player(v.player_actor, _gp(from.x, from.y, 0.1))
			await _ground_wait()
			await _stand(Vector3(from.x, 0, from.y), Vector3(mp.x, 0, mp.y), -0.05, 2.5)
		"country":
			await _country(int(w[1]), float(w[2]) if w.size() > 2 else 9.0)
		"ride":
			await _ride(ln.substr(5))
		"size":
			root.size = Vector2i(int(w[1].get_slice("x", 0)), int(w[1].get_slice("x", 1)))
			await _seconds(0.8)
		"rule":
			var rv: Variant = JSON.parse_string(w[2])
			print("play_review: rule %s ok=%s" % [ln, ((_launcher.get("menu_node") as MainMenu).schema_config.set_knob(w[1], w[2] if rv == null else rv) as Dictionary).get("ok")])
		"scroll":                                      # the visible page's scroll, down W[1] pixels
			for n: Node in root.find_children("*", "ScrollContainer", true, false):
				if (n as Control).is_visible_in_tree():
					(n as ScrollContainer).scroll_vertical += int(w[1])
			await _seconds(0.4)
		"begin":
			await _click("WizardQuickBeginButton")
			var tb := Time.get_ticks_msec()
			while not (_launcher.get("active_world") is LivingValley) and Time.get_ticks_msec() - tb < 120000:
				await process_frame
			v = _launcher.get("active_world") as LivingValley
			if v == null:
				print("play_review: EXPECT MISS begin did not reach the valley")
				_miss += 1
				return
			await _arrive()
		_:
			print("play_review: unknown '%s'" % ln)


## Every word on screen now, lower case.
func _words() -> String:
	var out: PackedStringArray = []
	for n: Node in root.find_children("*", "Control", true, false):
		if (n as Control).is_visible_in_tree() and (n is Label or n is RichTextLabel or n is Button):
			out.append(String((n as RichTextLabel).get_parsed_text() if n is RichTextLabel else n.get(&"text")))
	return " / ".join(out).to_lower()


func _prompt() -> String:
	if v == null:
		return ""
	var shown := String(v.hud.prompt_text()) if v.hud != null and v.hud.has_method(&"prompt_text") and v.hud.is_prompt_visible() else ""
	return shown if shown != "" else String(v.interact_prompt())


func _expect(want: String) -> void:
	await _frames(2)
	var have := (_prompt() + " / " + _words()).to_lower()
	for one: String in want.to_lower().split("|"):
		if have.contains(one.strip_edges()):
			print("play_review: EXPECT ok '%s'" % one)
			return
	_miss += 1
	print("play_review: EXPECT MISS '%s'; prompt '%s'; on screen: %s" % [want, _prompt(), have.right(-0).left(300)])


## Stands where the prompt near X,Z says one of the words: rings round the point, looking at it.
func _find(x: float, z: float, want: String) -> bool:
	await _leave_card()
	var look := Vector3(x, 0, z)
	var last := ""
	for r: float in [1.4, 2.2, 0.8, 3.0, 4.2]:
		for k in 8:
			var ang := TAU * k / 8.0
			var p := look + Vector3(sin(ang), 0, cos(ang)) * r
			v.world.teleport_player(v.player_actor, _gp(p.x, p.z, 0.1))
			LJ.face(v, look)
			await _frames(3)
			var pr := _prompt()
			if pr != "":
				last = pr
			for one: String in want.to_lower().split("|"):
				if one != "" and pr.to_lower().contains(one):
					await _stand(p, look, -0.14, 0.5)
					print("play_review: found '%s' %.1f m off (%.1f, %.1f)" % [pr, r, x, z])
					return true
	_miss += 1
	await _stand(look + Vector3(0, 0, 3.0), look)
	print("play_review: NO SPOT with '%s' round (%.1f, %.1f) at %.2f; last prompt '%s'" % [want, x, z, v.atmosphere_rig.get_hour(), last])
	return false


func _click(want: String) -> void:
	for one: String in want.split("|"):
		for by_name: bool in [true, false]:
			for n: Node in root.find_children("*", "BaseButton", true, false):
				var b := n as BaseButton
				if not b.is_visible_in_tree() or b.disabled:
					continue
				if (String(b.name) == one) if by_name else (b is Button and (b as Button).text.to_lower().contains(one.to_lower())):
					if b.toggle_mode:
						b.button_pressed = true
					b.pressed.emit()
					print("play_review: clicked %s" % b.name)
					await _seconds(0.8)
					return
	_miss += 1
	var seen: PackedStringArray = []
	for n: Node in root.find_children("*", "BaseButton", true, false):
		if (n as BaseButton).is_visible_in_tree():
			seen.append("%s:%s%s" % [n.name, (n as Button).text if n is Button else "", "(off)" if (n as BaseButton).disabled else ""])
	print("play_review: EXPECT MISS no button '%s'; there are: %s" % [want, " | ".join(seen).left(900)])


func _esc() -> void:
	await _leave_card()
	for _i in 5:                       # a page fades, a talk says its farewell: a second Esc on top of the first opens the pause again
		if not v._is_any_modal_open():
			return
		for down: bool in [true, false]:   # the key itself: a page may listen to menu_back or pause and not to ui_cancel
			var ev := InputEventKey.new()
			ev.keycode = KEY_ESCAPE
			ev.physical_keycode = KEY_ESCAPE
			ev.pressed = down
			Input.parse_input_event(ev)
			await _frames(3)
		var end := Time.get_ticks_msec() + 1500
		while Time.get_ticks_msec() < end and v._is_any_modal_open():
			await _frames(1)
	if v._is_any_modal_open():
		print("play_review: EXPECT MISS something stays open after Esc: orientation %s, exchange %s, hud %s, cards %s" % [ValleyOrientation.is_asking(v), v._exchange_open(), v.hud_orchestrator != null and v.hud_orchestrator.is_any_modal_open(), _choices().size()])
		_miss += 1


## kind -> its first business in the town `e`.
static func _kinds_of(e: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for b: Dictionary in (e.get("businesses", []) as Array):
		if not out.has(String(b["kind"])):
			out[String(b["kind"])] = b
	return out


## The generated towns, the one with the most kinds of business first.
func _towns() -> Array:
	var tl := ValleyLife.of(v).provider("townlife") as TownLife
	var out: Array = tl.towns(v).filter(func(e: Dictionary) -> bool: return bool((e["town"] as Dictionary).get("own_people", false)))
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return _kinds_of(x).size() > _kinds_of(y).size())
	return out


func _ground_wait() -> void:
	var t := Time.get_ticks_msec()
	while v.world.has_method(&"is_held") and bool(v.world.call(&"is_held", v.player_actor)) and Time.get_ticks_msec() - t < 45000:
		await process_frame


func _town(i: int) -> void:
	var all := _towns()
	if i >= all.size():
		print("play_review: EXPECT MISS there is no town %d of %d (region on?)" % [i, all.size()])
		_miss += 1
		return
	var c: Vector2 = ((all[i] as Dictionary)["town"] as Dictionary)["centre"]
	v.world.teleport_player(v.player_actor, _gp(c.x + 14.0, c.y + 14.0, 0.1))
	await _ground_wait()
	await _stand(Vector3(c.x + 14.0, 0, c.y + 14.0), Vector3(c.x, 0, c.y), -0.08, 2.5)


func _keepers(i: int, most: int, nm: String) -> void:
	var all := _towns()
	if i >= all.size():
		return
	var tl := ValleyLife.of(v).provider("townlife") as TownLife
	var c: Vector2 = ((all[i] as Dictionary)["town"] as Dictionary)["centre"]
	var by_kind: Dictionary = _kinds_of(all[i])
	var done := 0
	for k: String in by_kind:
		var b: Dictionary = by_kind[k]
		if done >= most or _over():
			break
		if not tl.is_open_now(v, b):
			print("play_review: %s (%s) is shut at %.1f" % [b["name"], k, TownLife.hour_of(v)])
			continue
		done += 1
		var p: Vector3 = b["pos"]
		var best := Vector3.ZERO                        # the side of the door with the most open ground before it
		var open_m := 0.0
		for n in 12:
			var dir := Vector3(sin(TAU * n / 12.0), 0, cos(TAU * n / 12.0))
			var from := _gp(p.x, p.z, 1.4) + dir * 0.6
			var hit := v.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + dir * 7.0, 1, [v.player_actor.get_rid()]))
			var m := 7.0 if hit.is_empty() else from.distance_to(hit.position)
			if m > open_m + 0.05:
				open_m = m
				best = dir
		await _stand(p + best * minf(4.5, maxf(open_m - 0.6, 1.4)), p, -0.05, 1.5)
		await _ground_wait()
		_note = "%s, %s: the keeper before or at the door, the house reads as its trade" % [b["name"], k]
		await _shot("%s_%02d_%s" % [nm, done, k])
		await _stand(p + best * 1.4, p, -0.1, 0.5)
		await _act(&"interact")
		await _seconds(0.8)
		if not tl.card_open():
			print("play_review: EXPECT MISS no card at %s (%s); prompt '%s'" % [b["name"], k, _prompt()])
			_miss += 1
		await _shot("%s_%02d_%s_card" % [nm, done, k])
		await _leave_card()
	print("play_review: %d keepers of %d kinds at %s" % [done, by_kind.size(), c])


## Staging, logged by `do`: practice put into a skill, so that a night's rest has a choice to offer.
func _practise(skill: String, xp: float) -> Dictionary:
	return SkillBook.of(v.session).practise(v.local_slot, skill, xp)


## The interface scale as the settings page saves it.
func _scale(k: float) -> bool:
	(_launcher.get("prefs_store") as ClientPrefsStore).set_pref(0, "display.ui_scale", k)
	AccessibilityLive.apply_ui_scale(_launcher, _launcher.get("prefs_store") as ClientPrefsStore, 0)
	return true


func _country(i: int, m: float) -> void:
	var rows: Array = (ValleyLife.of(v).provider("places") as ValleyPlaces).country_list
	if i >= rows.size():
		_miss += 1
		print("play_review: EXPECT MISS no country place %d of %d" % [i, rows.size()])
		return
	var p: Vector3 = rows[i]["pos"]
	print("play_review: country place %s at %s" % [rows[i].get("id", rows[i].get("poi", "?")), p])
	v.world.teleport_player(v.player_actor, _gp(p.x + m, p.z, 0.1))
	await _ground_wait()
	await _stand(Vector3(p.x + m, 0, p.z), Vector3(p.x, 0, p.z), -0.05, 2.5)


func _ride(name_part: String) -> void:
	for st: Dictionary in v.session.chronicle.call(&"get_settlements"):
		if v.session.settlement_name(int(st.id)).to_lower().contains(name_part.to_lower()):
			var trip: Dictionary = (preload("res://ui/models/atlas_travel_model.gd")).new(v.session, v.local_slot).travel(int(st.id), "trot")
			await _seconds(5.0)
			await _ground_wait()
			print("play_review: rode to %s: %s; now in %s" % [name_part, str(trip.get("message", trip.get("error", ""))).left(200), v.session.settlement_name(v.session.active_settlement_id)])
			if v.session.active_settlement_id != int(st.id):
				_miss += 1
				print("play_review: EXPECT MISS the ride did not arrive")
			return
	_miss += 1
	print("play_review: EXPECT MISS no settlement like %s" % name_part)


## A great line put at one of its stages, cast from this world, its people at their anchor; the hero three metres off.
func _scene(line_id: String, stage: String) -> void:
	var vs := ValleyLife.of(v).provider("stories") as ValleyStories
	var e := StoryEngine.of(v.session)
	if vs == null or e == null or not (StoryEngine.line(line_id).get("stages", {}) as Dictionary).has(stage):
		print("play_review: EXPECT MISS no scene %s %s" % [line_id, stage])
		_miss += 1
		return
	vs.sync(v)
	var snap := ValleyStories.snapshot(v.session)
	var cast := e.cast_line(snap, line_id)
	var past: Dictionary = snap.get("past", {})
	var d := int(snap["day"])
	(e.runs(v.local_slot) as Dictionary).clear()        # one line at a time, so its person has the anchor alone
	var run := {"line": line_id, "state": "active", "stage": stage, "cast": cast, "started": d, "stage_day": d - 30, "clock_due": -1,
		"vars": {"past": String(past.get("preset", "")), "tie": String(past.get("tie", "")), "family": String(past.get("family", ""))},
		"history": [], "ending": "", "notes": [], "world": e._watch_state(snap, cast), "seen": d}
	e.runs(v.local_slot)[line_id] = run
	vs._sync_bodies(v)
	var anc := String(e.stage_of(run).get("at", ""))
	var at := ValleyStories.anchor_pos(anc)
	var f: Array = (StoryEngine.anchors().get(anc, {}) as Dictionary).get("face", [0, 0])
	var out := (Vector3(float(f[0]), 0, float(f[1])) - at).normalized()
	await _stand(at + out * 3.0, at)
	print("play_review: STAGED scene %s/%s at %s %s, hours %s" % [line_id, stage, anc, at, str(e.stage_of(run).get("hours", ""))])


func _gp(x: float, z: float, up: float) -> Vector3:
	return Vector3(x, float(v.world.ground_y_at(x, z)) + up, z)


func _purse() -> int:
	var h := ValleyHomes.of(v.session)
	return h.purse_of(v.local_slot) if h != null else -1


## "fight" fits "fight", "fight:x" and "lair:fight".
static func _fits(id: String, want: String) -> bool:
	return id.begins_with(want) or id.get_slice(":", 1).begins_with(want)


## Leaves whatever card is open, by its own button.
func _leave_card() -> void:
	for want: String in ["close", "leave", "home_leave", "farewell", "back"]:
		for b: Button in _choices():
			if String(b.get_meta(&"choice_id")) == want and not b.disabled:
				b.pressed.emit()
				await _frames(4)
				return
	for n: Node in root.find_children("*", "Button", true, false):      # a card without its own way out: the corner's Leave
		if (n as Button).is_visible_in_tree() and (n as Button).text.to_lower() == "leave" and not _choices().is_empty():
			(n as Button).pressed.emit()
			await _frames(4)
			return


## At a stall someone keeps now, on the customer's side.
func _to_stall(skip := 0) -> void:
	var dp: Object = v.call(&"_deeds_presenter")
	for tries in 6:
		var obs: Array = dp.call(&"observers")
		for i in obs.size():
			var o: Dictionary = obs[(i + skip) % obs.size()]
			for k in 8:
				var ang := TAU * float(k) / 8.0
				var p: Vector3 = (o.pos as Vector3) + Vector3(sin(ang), 0, cos(ang)) * 1.7
				if Vector2(p.x, p.z).length() > 30.0:
					continue
				v.world.teleport_player(v.player_actor, _gp(p.x, p.z, 0.1))
				LJ.face(v, o.pos as Vector3)
				if String(v.interact_target().get("kind", "")) == "deeds_stall":
					await _stand(p, o.pos as Vector3)
					print("play_review: at a kept stall, %s" % v.interact_prompt())
					return
		await _seconds(4.0)
	print("play_review: no stall is kept now")


func _stand(p: Vector3, look: Vector3, pitch := -0.14, settle := 0.8) -> void:
	await _leave_card()
	v.world.teleport_player(v.player_actor, _gp(p.x, p.z, 0.1))
	v.player_actor.velocity = Vector3.ZERO
	var d := look - p
	var yaw := atan2(-d.x, -d.z)
	v.player_actor.face_yaw = yaw + PI
	v.player_actor.rotation.y = yaw + PI
	v.player_ctrl.cam_yaw = yaw
	v.player_ctrl.cam_pitch = pitch
	await _seconds(settle)


func _walk(to: Vector3, max_s: float) -> void:
	var t := Time.get_ticks_msec()
	Input.action_press(&"move_forward")
	var d := INF
	while Time.get_ticks_msec() - t < int(max_s * 1000.0):
		var q := v.player_actor.global_position
		d = Vector2(to.x - q.x, to.z - q.z).length()
		if d < 0.8:
			break
		v.player_ctrl.cam_yaw = atan2(-(to.x - q.x), -(to.z - q.z))
		await process_frame
	Input.action_release(&"move_forward")
	await _seconds(0.3)
	print("play_review: walked %.1f s, %.1f m short" % [(Time.get_ticks_msec() - t) / 1000.0, d])


## Named places: [point, the way out of it (unit, flat)].
func _place(n: String) -> Array:
	var homes := ValleyHomes.of(v.session)
	if homes != null and not homes.house(n).is_empty():
		var h := homes.house(n)
		return [h["door"], h["out"]]
	match n:
		"hall":
			var hall := ValleyLife.of(v).provider("factions") as ValleyFactionHall
			var at := hall.hall_pos(v)
			for b: Dictionary in v.world.landscape.building_records:
				if String(b.get("name", "")) == String((ValleyCouncil.data().get("hall", {}) as Dictionary).get("door", "")):
					var c: Vector3 = b["pos"]
					return [at, Vector3(at.x - c.x, 0, at.z - c.z).normalized()]
		"flagon":
			return [v.world.world_pos(Vector3(v.world.anchors.tavern_door)), Vector3(0, 0, 1)]
		"smithy":
			return [v.world.smithy_pos, Vector3(-1, 0, 0)]
		"board":
			return [ValleyDeeds.NOTICE_BOARD_POS, Vector3(0, 0, 1)]
		"plot", "plot_table", "plot_door":            # the player's own land, or the first that is for sale
			var hs := ValleyHomestead.of(v)
			var site := hs._ensure_site(hs.site_of(v.local_slot))
			if not site.is_empty():
				return [site[{"plot": "pos", "plot_table": "table", "plot_door": "door"}[n]], (site["xf"] as Transform3D).basis.z]
		"muster_rail":
			return [ValleyWarBand.of(v)._yard_pos(), Vector3(0, 0, 1)]
	for node_name: String in [ValleyTravelPlaces.PLACES_NODE, ValleyGroundedProps.NODE_NAME]:
		var gp := v.find_child(node_name, true, false) as ValleyGroundedProps
		if gp != null and gp.placed.has(n):
			var rec: Dictionary = gp.placed[n]
			var use: Vector3 = rec["use"]
			var back := use - Vector3(rec["pos"])
			var from := Vector3(back.x, 0, back.z).normalized()
			return [use - from * 1.4, from]
	var stones := v.find_child(ValleyWaystoneStones.STONES_NODE, true, false) as ValleyWaystoneStones
	if stones != null and stones.placed.has(n):            # they are laid where the ground is clear, some metres either way
		var stone: Dictionary = stones.placed[n]
		var su: Vector3 = stone["use"]
		var off := su - Vector3(stone["pos"])
		return [su, Vector3(off.x, 0, off.z).normalized()]
	for part: String in ["law"]:
		var pr: Object = ValleyLife.of(v).provider(part)
		if pr != null and pr.has_method(&"places"):
			var d: Variant = pr.call(&"places", v)
			if d is Dictionary and (d as Dictionary).get(n) is Vector3:
				var at2: Vector3 = (d as Dictionary)[n]
				return [at2, Vector3(-at2.x, 0, -at2.z).normalized()]
	return []


func _people(r: float) -> void:
	var at := v.player_actor.global_position
	for n: Node in root.find_children("*", "Node3D", true, false):
		var g := n as Node3D
		if (g is CrowdRig or g is RigActor or String(g.name).begins_with("Prop") or g.get_parent() == v) and g.is_visible_in_tree() and g.global_position.distance_to(at) < r:
			print("play_review: near %.1f m %s %s" % [g.global_position.distance_to(at), g.name, g.global_position.snappedf(0.1)])


## The hero's health and every spawned fighter's state, place, health and distance.
func _fight_line() -> String:
	var out := "hero %.0f at %s" % [v.player_actor.vitals.hp, v.player_actor.global_position.snappedf(0.1)]
	for f: Dictionary in v.combat_encounters.get(&"_fighters"):
		if f.has("side") and bool(f.get("alive", true)):
			out += " | %s %s hp %.0f d %.1f" % [String(f.id), String(f.get("state", "")), float(f.get("hp", -1.0)), (f.pos as Vector3).distance_to(v.player_actor.global_position)]
	return out


## The open card's buttons, whichever card it is.
func _choices() -> Array:
	var out: Array = []
	for n: Node in root.find_children("*", "Button", true, false):
		if n.has_meta(&"choice_id") and (n as Button).is_visible_in_tree():
			out.append(n)
	return out


## Title, words and choices of the open card, as the log keeps them.
func _card_line() -> String:
	var ids: PackedStringArray = []
	for b: Button in _choices():
		ids.append("%s%s=%s" % [String(b.get_meta(&"choice_id")), "(off)" if b.disabled else "", b.text.replace("\n", " ").left(70)])
	return " | ".join(ids)


## Puts a road encounter of `kind` ahead of the hero as the director would have (staging: which kind is ours).
func _stage(kind: String) -> void:
	var wi := ValleyLife.of(v).provider("wild") as WildEncounters
	var pos := v.player_actor.global_position
	var place := wi.place_info(v, pos)
	wi._track_direction(v.local_slot, place)
	var e := wi._make(v, kind, wi.read_world(v, place), place, {}, _n + 1, wi.now_min(v))
	if e.is_empty():
		print("play_review: stage %s: nothing to cast here now" % kind)
		return
	var f := Vector3(sin(v.player_actor.face_yaw), 0, cos(v.player_actor.face_yaw))
	e["pos"] = _gp(pos.x + f.x * 7.0, pos.z + f.z * 7.0, 0.0)
	wi._live[v.local_slot] = e
	wi._build_bodies(v, e)
	print("play_review: STAGED %s cast=%s" % [kind, str(e["cast"])])


## The world lives on until a town two days off or nearer is besieged, and the hero rides there by the atlas.
func _to_siege(max_days: int) -> void:
	var atlas := preload("res://ui/models/atlas_travel_model.gd")
	var seen := {}                       # besieged, and too far or with no road there: told when none is found
	for d in max_days:
		for st: Dictionary in v.session.chronicle.call(&"get_settlements"):
			if not bool(st.get("besieged", false)):
				continue
			var plan: Dictionary = v.session.plan_settlement_travel(v.local_slot, int(st.id), "trot")
			if bool(plan.get("ok", false)) and int(plan.get("travel_days", 99)) <= 6:
				var trip: Dictionary = atlas.new(v.session, v.local_slot).travel(int(st.id), "trot")
				await _seconds(6.0)
				var vs := ValleySiege.of(v)
				if vs.is_besieged():
					print("play_review: at the siege of %s after %d days (%s); camp %s lines %s" % [v.session.settlement_name(int(st.id)), d, str(trip.get("message", "")), vs.camp_pos(), vs.lines_pos()])
					return
			seen[v.session.settlement_name(int(st.id))] = "%s %s days" % [plan.get("ok", false), plan.get("travel_days", "?")]
		for _h in 24:
			(v.living_clock as LivingClock).advance_minutes(60)
			(v.living_clock as LivingClock).flush_jobs()
		await _frames(1)
	print("play_review: no siege within %d days; besieged but not reached: %s" % [max_days, seen])


## The same valley, lived as one of the realm's lords.
func _as_lord(old: LivingValley, tmp: String) -> LivingValley:
	var realm := 0
	for st: Dictionary in old.session.chronicle.call(&"get_settlements"):
		if int(st["id"]) == old.session.active_settlement_id:
			realm = int(st["owner"])
	var lord := 0
	for n: Dictionary in old.session.chronicle.call(&"get_notables", 0):
		if int(n["liege"]) == realm and String(n["role"]) in ["official", "noble"]:
			lord = int(n["id"])
			break
	await _launcher.call(&"start_world_from_config", {"scene": "valley", "seed": int(String(_a.seed)), "adopt_person": lord, "saves_root": tmp, "prefs_dir": tmp, "enable_autosave": false})
	await _seconds(8.0)
	var lv := _launcher.get("active_world") as LivingValley
	print("play_review: living as notable %d of realm %d" % [lord, realm])
	return lv


## In front of a resident whose key holds `part` ("any": the nearest).
func _follower(part: String) -> Vector3:
	var cp := (ValleyLife.of(v).provider("companions") as ValleyCompanionLife).party(v)
	for m: Dictionary in cp.get_party(0) if cp != null else []:
		var a := ValleyWarBand.of(v).body_of(0, String(m["companion_id"])).get("actor") as Node3D
		if is_instance_valid(a) and String((cp.catalog.get(String(m["companion_id"]), {}) as Dictionary).get("name", "")).to_lower().contains(part):
			return a.global_position
	return Vector3.INF


func _to_person(part: String, dist: float) -> void:
	var best: Dictionary = {}
	for c: Dictionary in ValleyTalk.of(v)._candidates():
		if part == "any" or String(c.key).contains(part) or String(c.get("name", "")).to_lower().contains(part):
			var a: ValleyResidents.Agent = ValleyTalk.of(v)._residents().agent(String(c.key))
			if a != null and (best.is_empty() or a.pos.distance_to(v.player_actor.global_position) < (best["a"] as ValleyResidents.Agent).pos.distance_to(v.player_actor.global_position)):
				best = {"a": a, "key": c.key}
	if best.is_empty():
		print("play_review: nobody like %s" % part)
		return
	var g: ValleyResidents.Agent = best["a"]
	await _stand(g.pos + Vector3(sin(g.yaw), 0, cos(g.yaw)) * dist, g.pos)
	print("play_review: by %s (%s)" % [best["key"], g.pose_kind])


func _shot(n: String, talk := true) -> void:
	if not _dry:
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		img.save_jpg("%s/%s.jpg" % [_a.out, n], 0.9)
	_n += 1
	var row := {"name": n, "note": _note}
	if v != null:
		row.merge({"hour": snappedf(v.atmosphere_rig.get_hour(), 0.01), "at": str(v.player_actor.global_position.snappedf(0.1)), "prompt": _prompt(), "card": _card_line()})
	_shots.append(row)
	_note = ""
	if talk:
		print("play_review: SHOT %s %s" % [n, JSON.stringify(row)])
