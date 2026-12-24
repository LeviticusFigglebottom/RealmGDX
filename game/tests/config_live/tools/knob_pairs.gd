extends SceneTree
## Cloud T, KNOBS: what a player meets under one set of New Journey rules, written down so that two journeys can be
## compared. One boot, many journeys: each case is a real New Journey (Title, wizard, rules set on the menu's own model)
## into the walked valley, looked at on arrival, driven through a few deeds, then lived for some days and looked at again.
## Not a test: tools/config_reach/knob_pairs.py writes the cases, runs this and compares what comes out.
##
##   KNOB_CASES=<json: [{"id", "rows": {key: value}, "preset"?, "seed"?, "days"?, "save"?}]>  KNOB_OUT=<dir>
##   godot --headless --path game --script res://tests/config_live/tools/knob_pairs.gd
## Writes <dir>/<id>.json: {surface: {row: value}}; a case whose file is there already is skipped (resume), and
## KNOB_MAX=<n> stops after n cases, so that a long list is run in short pieces.

const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const JK := preload("res://core/journey_knobs.gd")
const Specs := preload("res://ui/ledger/ledger_specs.gd")
const SCREENS: Array[StringName] = [&"journal", &"inventory", &"map", &"market", &"crafting", &"chronicle", &"character", &"companions", &"council", &"crime"]


class ErrorTrap extends Logger:
	var lines: Array[String] = []
	var count := 0

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _bt: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		count += 1
		if lines.size() < 30:
			lines.append("%s:%d %s %s %s" % [file.get_file(), line, function, code.left(200), rationale.left(200)])

	func _log_message(_message: String, _error: bool) -> void:
		pass


var trap := ErrorTrap.new()
var _out := ""
var _hero := ""             # the name the wizard drew (it comes from the wall clock): written down as HERO
var _t := 0
var _tmp := ""


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.add_logger(trap)
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	_out = OS.get_environment("KNOB_OUT")
	_tmp = OS.get_user_data_dir().path_join("knob_pairs")
	DirAccess.make_dir_recursive_absolute(_out)
	var cases: Variant = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("KNOB_CASES")))
	if not (cases is Array):
		printerr("no cases")
		quit(2)
		return
	var left := maxi(1, int(OS.get_environment("KNOB_MAX"))) if OS.get_environment("KNOB_MAX") != "" else 9999
	for c: Dictionary in cases:
		if left <= 0:
			break
		var path := _out.path_join(String(c["id"]) + ".json")
		if FileAccess.file_exists(path):
			continue
		left -= 1
		_t = Time.get_ticks_msec()
		var t0 := Time.get_ticks_msec()
		trap.count = 0
		trap.lines.clear()
		var got: Dictionary = await _case(c)
		got["errors"] = {"count": trap.count, "lines": trap.lines.duplicate()}
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(JSON.stringify(got, "", true))
		f.close()
		print("KNOB_PAIR %s %.1fs errors=%d%s" % [String(c["id"]), (Time.get_ticks_msec() - t0) / 1000.0, trap.count,
			(" REFUSED " + String(got["refused"])) if got.has("refused") else ""])
	quit(0)


## One New Journey under the case's rules.
func _case(c: Dictionary) -> Dictionary:
	var out := {}
	var tag := String(c["id"]).validate_filename()
	var launcher: RealmLauncher = FD.make_launcher(self, _tmp, tag)
	await _frames(3)
	var menu := launcher.menu_node
	menu.select_preset(String(c.get("preset", "old_empire")))
	menu.set_world_seed(int(c.get("seed", 11)))
	var rows: Dictionary = c.get("rows", {})
	for k: String in rows:
		var r: Dictionary = menu.schema_config.set_knob(k, rows[k], true)
		if not bool(r.get("ok", false)):
			out["refused"] = String(r.get("error", ""))
	var fc: Dictionary = menu.schema_config.run_forecast(menu.schema_config.active_seed, 0)
	out["menu"] = {"status": String(fc.get("status", "")), "hits": (fc.get("hits", []) as Array).map(func(h: Dictionary) -> String: return String(h.get("severity", "")) + ": " + String(h.get("message", ""))),
		"errors": fc.get("errors", [])}
	var prep: Dictionary = menu.prepare_spawn_picker()
	if not bool(prep.get("ok", false)):
		out["refused"] = "spawn: " + String(prep.get("error", ""))
	else:
		var bgs: Array = prep.get("backgrounds", []) as Array
		if not bgs.is_empty():
			menu.spawn_picker.select_background(0, String((bgs[0] as Dictionary)["id"]))
		var cfg: Dictionary = menu.launch_new_world()
		if not bool(cfg.get("ok", false)):
			out["refused"] = "launch: " + String(cfg.get("error", ""))
		await _frames(6)
	var v := launcher.active_world as LivingValley
	if v == null or v.session == null:
		out["refused"] = String(out.get("refused", "")) + " no valley"
	else:
		await _live(v, c, out)
	_hero = ""
	launcher.return_to_menu()
	await _frames(3)
	root.remove_child(launcher)
	launcher.free()
	await _frames(2)
	return out


func _live(v: LivingValley, c: Dictionary, out: Dictionary) -> void:
	_hero = String((v.session.journey.get("creator", {}) as Dictionary).get("name", ""))
	_step("grow and enter")
	_mark(out, "arrive", v)
	await _pages(v, out, "arrive")
	_step("pages")
	if bool(c.get("deeds", true)):
		await _talks(v, out)
		await _cards(v, out)
		await _fights(v, out)
		_casts(v, out)
	_step("deeds")
	var days := int(c.get("days", 3))
	var clock: Object = v.get(&"living_clock")
	if clock == null:
		clock = v.find_child("LivingClock", true, false)
	var sky := {}
	for h in days * 24:
		clock.call(&"advance_minutes", 60)
		clock.call(&"flush_jobs")
		await process_frame
		var ws: WeatherClimateSim = v.session.weather_sim
		sky["h%03d" % h] = "%s %d %d %s" % [ws.weather_state, ws.ambient_temp_dc / 10, ws.wind_speed_dkts / 10, ws.season]
	out["sky"] = sky
	v.session.flush_p5_day()
	_step("days")
	_mark(out, "later", v)
	await _pages(v, out, "later")
	_board(v, out)
	if String(c.get("save", "yes")) != "no":
		var p := _tmp.path_join("%s.rlmsav" % String(c["id"]).validate_filename())
		var sv: Dictionary = v.session.save_valley(p)
		out["save"] = _flat_save(SaveGame.read_envelope(FileAccess.get_file_as_bytes(String(sv.get("path", p)))))
		if bool(c.get("load", false)):
			var before := String(v.session.chronicle.call(&"state_hash"))
			var ld: Dictionary = v.session.load_valley(p)
			await _frames(5)
			out["load"] = {"ok": bool(ld.get("ok", false)), "error": String(ld.get("error", "")), "same": String(v.session.chronicle.call(&"state_hash")) == before}
		DirAccess.remove_absolute(p)


# ------------------------------------------------------------------ what there is to see

func _mark(out: Dictionary, when: String, v: LivingValley) -> void:
	var s := v.session
	var ch: Object = s.chronicle
	var d := {}
	d["date"] = String(ch.call(&"get_date"))
	d["hour"] = snappedf(v.atmosphere_rig.get_hour(), 0.1) if v.atmosphere_rig != null else -1.0
	d["weather"] = s.weather_sim.weather_state
	d["season"] = s.weather_sim.season
	d["temp"] = s.weather_sim.ambient_temp_dc
	d["place"] = s.settlement_name()
	d["prompt"] = v.interact_prompt()
	d["coin"] = s.surfaces.coin_of(v.local_slot)
	d["hp"] = "%.1f/%.1f" % [v.player_actor.vitals.hp, v.player_actor.vitals.max_hp]
	d["needs"] = String(s.player_needs_mode)
	d["view"] = v.current_camera_label()
	d["day_minutes"] = v.atmosphere_rig.day_length_min if v.atmosphere_rig != null else -1.0
	out[when + ".you"] = d
	out[when + ".prices"] = _flat(s.price_board())
	var foes := {}
	var ce: ValleyCombatEncounters = v.combat_encounters
	if ce != null:
		foes["fighters"] = ce._fighters.size()
		foes["wolves"] = ce._wolves.size()
		foes["stags"] = ce._stags.size()
	out[when + ".foes"] = foes
	var chron := {"hash": String(ch.call(&"state_hash")), "events": int(ch.call(&"event_count"))}
	var home := {}
	for st: Dictionary in ch.call(&"get_settlements"):
		chron["town %s" % str(st["id"])] = JSON.stringify(st, "", true)
		if int(st["id"]) == s.active_settlement_id:
			home = _flat(st)
	out[when + ".chronicle"] = chron
	out[when + ".home"] = home


func _said(s: String) -> String:
	return s.replace(_hero, "HERO").replace(_hero.get_slice(" ", 0), "HERO") if _hero.length() > 2 else s


func _step(what: String) -> void:
	print("  step %s %.1f s" % [what, (Time.get_ticks_msec() - _t) / 1000.0])
	_t = Time.get_ticks_msec()


func _texts(n: Node, into: Array) -> void:
	if n is CanvasItem and not (n as CanvasItem).visible:
		return
	if n is Label:
		into.append(_said((n as Label).text))
	elif n is RichTextLabel:
		into.append(_said((n as RichTextLabel).get_parsed_text()))
	elif n is Button:
		into.append(("" if not (n as Button).disabled else "(shut) ") + (n as Button).text)
	for ch: Node in n.get_children():
		_texts(ch, into)


## Every page a player can open: the hub's screens and the ledger's pages in play.
func _pages(v: LivingValley, out: Dictionary, when: String) -> void:
	var d := {}
	var o := v.hud_orchestrator
	for id: StringName in SCREENS:
		if v.action_open_realm_hub(id):
			await _frames(2)
			var t: Array = []
			_texts(o.screens_host, t)
			for i in t.size():
				d["%s.%03d" % [String(id), i]] = t[i]
			o.close_screens()
	await _frames(1)
	for pid: StringName in Specs.page_ids():
		if pid in Specs.BEFORE_THE_JOURNEY or pid == &"codex":
			continue
		v.action_toggle_realm_ledger(pid)
		await _frames(2)
		var host: Node = v.hud.find_child("*Ledger*", true, false)
		var t2: Array = []
		_texts(host if host != null else v.hud, t2)
		for i in t2.size():
			d["ledger_%s.%03d" % [String(pid), i]] = t2[i]
		v.action_toggle_realm_ledger(pid)
		await _frames(1)
	out[when + ".pages"] = d


## Four neighbours asked about everything they offer to talk of.
func _talks(v: LivingValley, out: Dictionary) -> void:
	var d := {}
	var dl := v.session.deeds
	var store: Object = dl.ensure()
	var me := int(dl.person_of(v.local_slot))
	var folk: Array = Array(store.people_at(int(store.venue))).filter(func(id: int) -> bool: return id != me)
	folk.sort()
	for npc: int in folk.slice(0, 4):
		var r: Dictionary = dl.dialogue.choose(me, npc, "open")
		d["%d.open" % npc] = str(r.get("lines", []))
		for m: Dictionary in r.get("menu", []):
			var id := String(m.get("id", ""))
			if id == "farewell":
				continue
			var r2: Dictionary = dl.dialogue.choose(me, npc, id)
			d["%d.%s" % [npc, id]] = str([r2.get("lines", []), r2.get("outcome", "")])
			if bool(r2.get("closed", false)):
				dl.dialogue.choose(me, npc, "open")
	out["talk"] = d
	await _frames(1)


## The cards of the stations, the road and the wild: what each says on opening.
func _cards(v: LivingValley, out: Dictionary) -> void:
	var d := {}
	for trio: Array in [["station", v.activity_stations, &"list_stations", &"open_station", &"close_station"],
			["road", v.road_encounters, &"list_encounters", &"open_encounter", &"close_encounter"],
			["wild", v.wilderness_sites, &"list_sites", &"open_site", &"close_site"]]:
		var host: Object = trio[1]
		if host == null:
			continue
		for row: Dictionary in host.call(trio[2]):
			var id := String(row.get("id", ""))
			var r: Variant = host.call(trio[3], id)
			await process_frame
			var said: Array = []
			_texts(host as Node, said)
			for i in said.size():
				d["%s.%s.%03d" % [trio[0], id, i]] = said[i]
			d["%s.%s.ok" % [trio[0], id]] = str((r as Dictionary).get("ok")) if r is Dictionary else str(r)
			if host.has_method(trio[4]):
				host.call(trio[4])
	v.sync_modal_input_state(false)
	out["cards"] = d


## A bandit's blow on you and yours on him, twenty each, and who may come at you at once.
func _fights(v: LivingValley, out: Dictionary) -> void:
	var d := {}
	var ce: ValleyCombatEncounters = v.combat_encounters
	if ce != null:
		d["at_once"] = ce._pool_for(v.local_slot).melee_cap
		d["friendly"] = ce.friendly_fire_mult()
	d["config"] = JSON.stringify(v.player_actor.config, "", true)
	out["fight"] = d
	await _frames(1)


func _casts(v: LivingValley, out: Dictionary) -> void:
	var sp: ValleySpellCaster = v._valley_spells()
	if sp != null:
		out["spells"] = {"knobs": JSON.stringify(sp.knobs, "", true)}


func _board(v: LivingValley, out: Dictionary) -> void:
	var d := {}
	var i := 0
	for n: Dictionary in v.session.quest_board.notices(v.local_slot):
		d["notice%02d" % i] = JSON.stringify(n, "", true)
		i += 1
	i = 0
	for it: Variant in v.session.surfaces.player_state(v.local_slot).get("journal", []):
		d["journal%03d" % i] = str(it)
		i += 1
	out["board"] = d


# ------------------------------------------------------------------ helpers

## Leaves of a nested value as "a.b.c" -> text.
static func _flat(x: Variant, pre := "", into: Dictionary = {}) -> Dictionary:
	if x is Dictionary:
		for k: Variant in x as Dictionary:
			_flat((x as Dictionary)[k], (pre + "." if pre != "" else "") + str(k), into)
	elif x is Array and (x as Array).size() <= 400:
		for i in (x as Array).size():
			_flat((x as Array)[i], "%s[%d]" % [pre, i], into)
	elif x is Array or x is PackedByteArray:
		into[pre] = str(x).sha256_text()
	else:
		into[pre] = str(x).left(200)
	return into


static func _flat_save(env: Dictionary) -> Dictionary:
	var out := {}
	for ch: Dictionary in env.get("chunks", []):
		var tag := String(ch.get("tag", ""))
		if tag in ["KNOB", "RULE", "HEAD", "META"]:
			continue
		var dec: Variant = ch.get("decoded")
		if dec is Dictionary and not (dec as Dictionary).is_empty():
			_flat(dec, tag, out)
		elif ch.get("sections") is Array:
			for sc: Variant in ch["sections"]:
				if sc is Dictionary:
					var body: Variant = (sc as Dictionary).get("decoded", (sc as Dictionary).get("payload"))
					if body is PackedByteArray:
						var j: Variant = JSON.parse_string((body as PackedByteArray).get_string_from_utf8())
						body = j if j != null else str(body).sha256_text()
					_flat(body, "%s/%s" % [tag, str((sc as Dictionary).get("key", ""))], out)
		else:
			var pl: Variant = ch.get("payload")
			out[tag] = str(pl).sha256_text()
	return out
