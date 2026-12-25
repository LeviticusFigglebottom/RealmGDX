extends SceneTree
## Lane N, play review of 2026-12-22 03:00 ET, part "words" (docs/cloud/n/reach/review_words.md): item 25, the plots
## page. New Journey through the real wizard as one of the realm's notables (the "adopt a notable" background, as the
## play review's lord), then input only: keys through Input.parse_input_event (E), the move key held toward the
## map-table, the card's buttons pressed through their pressed signal. The test only reads state.
##   PAGES   the plots page opens on the claimant's page, and every page is short (at most 9 choices); the court's
##           acts and the blow are pages of their own, reached by their buttons; no act is lost between the pages
##   BACKED  once a claimant has agreed ("Back X for the seat" answered), no other is offered: the claimant's page
##           names who stands for the seat instead
##   ERRORS  0 SCRIPT ERROR
## Exit code = failures. Run: godot --headless --path game --script res://scenes/valley/n/tests/test_n_rv_plots_e2e.gd

const LJ := preload("res://tests/life/life_journey.gd")
const PAGE_MAX := 9
const SEEDS: Array[int] = [11, 12, 13, 14]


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
var j: Dictionary = {}
var v: LivingValley = null
var trap := ErrorTrap.new()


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


func frames(n: int) -> void:
	for _i in n:
		await process_frame


func key(kc: Key) -> void:
	for pressed: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = kc
		ev.physical_keycode = kc
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await frames(2)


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
	while true:
		var p := v.player_actor.global_position
		left = Vector2(to.x - p.x, to.z - p.z).length()
		if left <= stop or Time.get_ticks_msec() - start > int(max_s * 1000.0) or v._is_any_modal_open():
			break
		look_at(to)
		await physics_frame
	Input.action_release(&"move_forward")
	await frames(2)
	return left


## The card as the player reads it: [{id, text, on}].
func choices() -> Array:
	var out: Array = []
	var card: Control = v.hud_orchestrator.interaction_card if v.hud_orchestrator != null else null
	if card == null or not bool(card.call(&"is_open")):
		return out
	for i in 24:
		var b: Button = card.call(&"choice_button_at", i) as Button
		if b == null:
			break
		out.append({"id": String(b.get_meta(&"choice_id", "")), "text": b.text, "on": not b.disabled})
	return out


func ids() -> Array:
	return choices().map(func(c: Dictionary) -> String: return String(c.id))


func click(id: String) -> bool:
	var ok := LJ.press_card(v, id)
	await frames(4)
	return ok


func _run() -> void:
	print("== lane N review, words: the plots page in pages ==")
	# Whether a claimant agrees is the history's own draw: where all refuse, or one tells the ruler, the next world is asked.
	var backed := false
	for sd: int in ([int(OS.get_environment("N_SEED"))] if OS.get_environment("N_SEED") != "" else SEEDS):
		if v != null:
			await LJ.finish(self, j)
			v = null
			print("    nobody would stand for the seat there: another world, seed %d" % sd)
		if not await _world(sd):
			quit(maxi(1, _failed))
			return
		backed = await _gate_pages()
		if backed:
			break
	_ok("BACKED", "in one of the worlds a claimant agrees to stand (Back X for the seat)", backed)
	_ok("ERRORS", "0 SCRIPT ERROR in the run", trap.count == 0, str(trap.lines))
	await LJ.finish(self, j)
	print("== %d passed, %d failed ==" % [_passed, _failed])
	quit(_failed)


## A journey as a lord in world `sd`, up to the valley.
func _world(sd: int) -> bool:
	j = await _begin_as_lord(sd)
	v = j.get("v")
	_ok("BOOT", "New Journey (adopt a notable) reaches the walked valley", bool(j.get("ok", false)) and v != null, String(j.get("error", "")))
	if v == null or not bool(j.get("ok", false)):
		return false
	await frames(60)
	var o := v.get_node_or_null("ValleyOrientation") as ValleyOrientation
	if o != null and o.line() != null and o.line().is_active(v.local_slot):
		o.choose("skip")                             # "I know these roads", the button's own call (test_plot_crown _own_way says why)
	var pd: PlotDesk = v.session.plot_desk()
	var st := pd.state(v.local_slot)
	print("  as %s, standing %.1f, ruler %s (%s)" % [String(j.journey.get("bg_id", "")), float(st.get("standing", 0.0)), String(st.get("ruler_name", "")), str(pd.is_ruler(v.local_slot))])
	return true


## New Journey in the wizard as the play review's lord: the player looks through the towns on the roster and takes up
## the life of a noble or an heir there ("Adopt Notable: <name> (Noble)", one of the wizard's backgrounds), not the
## ruler. The wizard's own calls, as LifeJourney.begin / test_flagon_door.wizard_journey make them.
func _begin_as_lord(seed_val: int) -> Dictionary:
	var tmp := OS.get_user_data_dir().path_join("life_tmp_n_rv_plots")
	DirAccess.make_dir_recursive_absolute(tmp)
	var launcher: RealmLauncher = LJ.FD.make_launcher(self, tmp, "n_rv_plots")
	await frames(3)
	var menu := launcher.menu_node
	menu.select_preset("old_empire")
	menu.set_world_seed(seed_val)
	var booted := menu.start_watch_world(5)
	if not bool(booted.get("ok", false)):
		return {"ok": false, "launcher": launcher, "error": "watch world"}
	var roster := menu.spawn_picker.inspect_settlements(menu.watch_mode.ch)
	var bg_id := ""
	var title := ""
	for row: Dictionary in roster:
		var gen := menu.spawn_picker.generate_backgrounds(menu.watch_mode.ch, int(row["id"]), 0)
		for bg: Dictionary in (gen.get("backgrounds", []) as Array):
			var t := String(bg.get("title", ""))
			if String(bg.get("archetype", "")) == "adopt_notable" and (t.ends_with("(Noble)") or t.ends_with("(Heir)")):
				bg_id = String(bg["id"])
				title = t
				break
		if bg_id != "":
			break
	if bg_id == "":
		return {"ok": false, "launcher": launcher, "error": "no noble or heir to adopt on the roster"}
	menu.spawn_picker.select_background(0, bg_id)
	var cfg := menu.launch_new_world()
	for _i in 4:
		await process_frame
	var lv := launcher.active_world as LivingValley
	return {"ok": bool(cfg.get("ok", false)) and lv != null, "launcher": launcher, "v": lv, "journey": {"bg_id": title}, "error": String(cfg.get("error", ""))}


## Whatever page or talk stands open: what it is, then the back key as a player closes it.
func _hear() -> void:
	var o: Node = v.hud_orchestrator
	print("    stopped on the way at %s: card %s, talk %s, hud page %s, road %s; %s" % [str(v.player_actor.global_position), str(ids()), str(o.is_dialogue_open()), str(v.hud.is_any_overlay_open()), str(v.on_the_road), _words(o).left(400)])
	for _i in 4:
		if not v._is_any_modal_open():
			return
		await key(KEY_ESCAPE)
		await frames(3)


static func _words(n: Node) -> String:
	if n is CanvasItem and not (n as CanvasItem).visible:
		return ""
	var out := ""
	if n is Label or n is Button:
		out = String(n.get(&"text")) + " / "
	elif n is RichTextLabel:
		out = (n as RichTextLabel).get_parsed_text() + " / "
	for c: Node in n.get_children():
		out += _words(c)
	return out


func _open_plots() -> bool:
	# The map table stands in the town as a grounded prop (ValleyEconomyBinding's rehost, "Study the map table").
	var at := Vector3.INF
	for rh: Dictionary in ValleyEconomyBinding.of(v).rehost_points(v.player_actor.global_position):
		if String(rh.get("id", "")) == "war_council_table":
			at = rh.pos
	if at == Vector3.INF:
		return false
	var left := await walk_keys(at, 1.6)
	for _k in 4:                             # somebody of the town may stop him on the way (a call, a runner): heard, and on he goes
		if not v._is_any_modal_open():
			break
		await _hear()
		left = await walk_keys(at, 1.6)
	look_at(at)
	await frames(3)
	# The player walks round the table until the HUD offers it (a market stall's prompt is nearer on one side).
	for k in 9:
		if LJ.prompt(v).contains("map table"):
			break
		var ang := TAU * float(k) / 8.0
		var spot := at + Vector3(cos(ang), 0.0, sin(ang)) * 1.5
		var l2 := await walk_keys(spot, 0.4, 6.0)
		if l2 > 0.8:
			await LJ.walk_to(self, v, spot, 0.0)     # where the keys stuck: LifeJourney's stepping, at walking pace
		look_at(at)
		await frames(3)
	print("    at the map-table: %.1f m (keys left %.1f m), prompt '%s'" % [Vector2(at.x - v.player_actor.global_position.x, at.z - v.player_actor.global_position.z).length(), left, LJ.prompt(v)])
	await key(KEY_E)
	await frames(6)
	if not ("realm_plots" in ids()):
		print("    table card: %s prompt '%s'" % [str(ids()), LJ.prompt(v)])
		return false
	await click("realm_plots")
	return true


## Every page of the plots page, by its buttons: {page: [choice rows]}.
func _read_pages() -> Dictionary:
	var out := {"claimant": choices()}
	for pg: String in ["court", "blow"]:
		if ("plots_page:" + pg) in ids():
			await click("plots_page:" + pg)
			out[pg] = choices()
			if "plots_page:claimant" in ids():
				await click("plots_page:claimant")
	return out


func _acts(pages: Dictionary) -> Array:
	var out: Array = []
	for pg: String in pages:
		for c: Dictionary in pages[pg]:
			if String(c.id).begins_with("plot_"):
				out.append(String(c.id))
	return out


## The pages of the plot; true when a claimant agreed to stand.
func _gate_pages() -> bool:
	var opened := await _open_plots()
	_ok("PAGES", "walking to the map-table, E and \"Plots against the ruler\" open the plots page", opened, str(ids()))
	if not opened:
		return false
	var pd: PlotDesk = v.session.plot_desk()
	# Start a plot when the page offers it (a notable may), so the court's acts and the blow are offered too.
	if "plot_start" in ids() and bool((choices().filter(func(c: Dictionary) -> bool: return c.id == "plot_start")[0] as Dictionary).on):
		await click("plot_start")
		print("    started a plot: %s" % String(pd.last_result(v.local_slot).get("text", "")))
	var pages := await _read_pages()
	var sizes := {}
	for pg: String in pages:
		sizes[pg] = (pages[pg] as Array).size()
	print("    pages: %s" % str(sizes))
	for pg: String in pages:
		print("      %s: %s" % [pg, str((pages[pg] as Array).map(func(c: Dictionary) -> String: return String(c.text)))])
	var all_short := true
	for pg: String in pages:
		all_short = all_short and (pages[pg] as Array).size() <= PAGE_MAX
	# Every act but the court's least willing (the page shows the three most willing of each kind, PlotDesk's order).
	var opts: Array = []
	var each := {}
	for o: Dictionary in pd.options(v.local_slot):
		var oid := String(o.id)
		var k := oid.get_slice(":", 0)
		if k.begins_with("win_"):
			each[k] = int(each.get(k, 0)) + 1
			if int(each[k]) > 3:
				continue
		opts.append("plot_" + oid)
	var acts := _acts(pages)
	var lost := opts.filter(func(o: String) -> bool: return not acts.has(o))
	_ok("PAGES", "the page opens on the claimant; every page is short (at most %d choices)" % PAGE_MAX, all_short and pages.size() >= 2, str(sizes))
	_ok("PAGES", "the court's acts and the blow are on their own pages", (pages.get("claimant", []) as Array).all(func(c: Dictionary) -> bool: return not String(c.id).begins_with("plot_win") and not String(c.id) in ["plot_strike", "plot_revolt"])
		and (pages.get("court", []) as Array).any(func(c: Dictionary) -> bool: return String(c.id).begins_with("plot_win"))
		and (pages.get("blow", []) as Array).any(func(c: Dictionary) -> bool: return String(c.id) == "plot_strike"), str(sizes))
	_ok("PAGES", "no act is lost between the pages (the court's page: the three most willing of each kind)", lost.is_empty() and opts.size() == acts.size(), "options %d, on pages %d, lost %s" % [opts.size(), acts.size(), str(lost)])
	# Back a claimant: each may agree, refuse, or go straight to the ruler, as their nature is (which one agrees is the world's
	# affair, drawn anew each hour). So the hour before is saved; when one refuses it is loaded and the next is asked, and when
	# all have refused he comes back an hour later.
	var askable: Array = choices().filter(func(c: Dictionary) -> bool: return String(c.id).begins_with("plot_back:") and bool(c.on))
	var saved := bool(v.action_quick_save(true).get("ok", false))
	var backed := ""
	for q in askable.size() * 4:
		var i := q % askable.size()
		if q > 0:
			if not saved or not bool(v.action_quick_load(true).get("ok", false)):
				break
			await frames(10)
			if q >= askable.size():
				ValleyOrientation.pass_minutes(v, 60 * (q / askable.size()))
				await frames(4)
			if not await _open_plots():
				break
			pd = v.session.plot_desk()
		await click(String((askable[i] as Dictionary).id))
		var r := pd.last_result(v.local_slot)
		print("    %s -> %s" % [String((askable[i] as Dictionary).text), String(r.get("text", r.get("reason_text", "")))])
		if String(r.get("outcome", "")) == "backed":
			backed = String((r.get("vars", {}) as Dictionary).get("name", ""))
			break
	_ok("BACKED", "a claimant agrees to stand (Back X for the seat)", backed != "", backed)
	if backed == "":
		return false
	if "plots_page:claimant" in ids():
		await click("plots_page:claimant")
	var after := choices()
	var backs := after.filter(func(c: Dictionary) -> bool: return String(c.id).begins_with("plot_back:"))
	var stands := after.filter(func(c: Dictionary) -> bool: return String(c.text).contains(backed) and String(c.text).contains("stands for the seat"))
	print("    claimant page after: %s" % str(after.map(func(c: Dictionary) -> String: return String(c.text))))
	_ok("BACKED", "once %s has agreed no other claimant is offered; the page says who stands for the seat" % backed, backs.is_empty() and stands.size() == 1,
		"back rows %d, stands %d" % [backs.size(), stands.size()])
	return true
