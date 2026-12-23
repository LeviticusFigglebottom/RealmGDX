extends SceneTree
## Cloud T config gate: a downed hero in the valley wakes to what the journey's defeat rules draw.
##
## Before, LivingValley stood the hero up after 2.5 s at 40% health whatever combat.defeat_outcomes, combat.wounds
## and combat.npc_mercy said (only the inn printed the drawn outcome). Now the down plans a ValleyDefeat from the
## journey's overrides and the wake carries it out: purse, clock, health, a lasting wound, a row in journey.defeats.
##
## Part 1, through the real launcher and wizard (New Journey rows set on the menu's own model):
##   DF01  defeat_outcomes [robbed]: the hero wakes robbed, half his purse gone, and the row is in journey.defeats
##   DF02  defeat_outcomes [rescued]: nothing taken, 4 hours pass on the valley's clock
##   DF04  ... and on the clock he sees (the sky), not on the Chronicle alone
##   DF03  npc_mercy 0: no one spares him: `left` where he fell at 10% health
## Part 2, the same ValleyDefeat.resolve the valley calls, over 400 downs (bandit victor):
##   DW01  combat.wounds off: no wound; rare < normal < harsh; only harsh maims
##   DW02  combat.npc_mercy 0.5: about half the downs are `left`; 1.0 none; 2.0 halves the wounds against 1.0
##   DW03  combat.defeat_outcomes [captured]: every down is captured (10 hours, a quarter of the purse)
##   DW04  planted fault: the same rules under misspelt keys draw exactly what an untouched journey draws
##
##   godot --headless --path game --script res://tests/config_live/test_config_live_defeat.gd   (exit = failures)

const LAUNCHER_SCENE := "res://scenes/launcher.tscn"
const VD := preload("res://scenes/valley/valley_defeat.gd")

var _passed := 0
var _failed := 0
var _tmp_root := ""


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _gate(gid: String, cond: bool, title: String, detail: String = "") -> void:
	var line := "[%s] %s%s" % [gid, title, ("" if detail == "" else " -- " + detail)]
	if cond:
		_passed += 1
		print("  [PASS] " + line)
	else:
		_failed += 1
		printerr("  [FAIL] " + line)


func _frames(n: int = 3) -> void:
	for _i in n:
		await process_frame


static func _rm_tree(path: String) -> void:
	if path.is_empty() or not DirAccess.dir_exists_absolute(path):
		return
	var d := DirAccess.open(path)
	if d == null:
		return
	d.list_dir_begin()
	var nm := d.get_next()
	while nm != "":
		if nm != "." and nm != "..":
			var full := path.path_join(nm)
			if d.current_is_dir():
				_rm_tree(full)
			else:
				DirAccess.remove_absolute(full)
		nm = d.get_next()
	d.list_dir_end()
	DirAccess.remove_absolute(path)


## One New Journey with `rows` set on the World Rules model; the hero is downed and wakes. Returns what happened.
func _journey_down(tag: String, rows: Dictionary) -> Dictionary:
	var saves := _tmp_root.path_join(tag + "_saves")
	var prefs := _tmp_root.path_join(tag + "_prefs")
	DirAccess.make_dir_recursive_absolute(saves)
	DirAccess.make_dir_recursive_absolute(prefs)
	var launcher: RealmLauncher = (ResourceLoader.load(LAUNCHER_SCENE) as PackedScene).instantiate() as RealmLauncher
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	launcher.enable_menu_backdrop = false
	launcher.saves_root = saves
	launcher.prefs_dir = prefs
	launcher.slot = 0
	root.add_child(launcher)
	await _frames(3)
	var out := {}
	var menu := launcher.menu_node
	menu.select_preset("old_empire")
	menu.set_world_seed(11)
	for k: String in rows:
		var r: Dictionary = menu.schema_config.set_knob(k, rows[k])
		if not bool(r.get("ok", false)):
			out["error"] = "set_knob %s: %s" % [k, String(r.get("error", ""))]
	var booted := menu.start_watch_world(5)
	if bool(booted.get("ok", false)):
		var roster := menu.spawn_picker.inspect_settlements(menu.watch_mode.ch)
		var sid := int((roster[0] as Dictionary)["id"]) if not roster.is_empty() else 0
		var gen := menu.spawn_picker.generate_backgrounds(menu.watch_mode.ch, sid, 0)
		var bgs: Array = gen.get("backgrounds", []) as Array
		if not bgs.is_empty():
			menu.spawn_picker.select_background(0, String((bgs[0] as Dictionary)["id"]))
		menu.launch_new_world()
		await _frames(4)
	var v := launcher.active_world as LivingValley
	if v != null and v.player_actor != null and v.session != null:
		out["handed"] = (v.session.game_session.config_overrides as Dictionary).duplicate(true)
		out["coin_before"] = v.session.surfaces.coin_of(v.local_slot)
		out["minute_before"] = _minutes(v)
		out["sky_before"] = _sky(v)
		v.player_actor._down()
		await _frames(3)            # the valley sees the hero down and plans the defeat
		out["planned"] = v.defeat_plan.duplicate(true)
		v._downed_t = 2.4           # skip the rest of the 2.5 s on the ground
		for _i in 240:              # the wake comes on the valley's next combat tick (later on a loaded machine)
			await process_frame
			if not v.last_defeat.is_empty():
				break
		out["woke"] = v.last_defeat.duplicate(true)
		out["up"] = not v.player_actor.is_down()
		out["hp_frac"] = snappedf(v.player_actor.vitals.hp / maxf(1.0, v.player_actor.vitals.max_hp), 0.01)
		out["coin_after"] = v.session.surfaces.coin_of(v.local_slot)
		out["minute_after"] = _minutes(v)
		out["sky_after"] = _sky(v)
		out["log"] = (v.session.journey.get("defeats", []) as Array).duplicate(true) if v.session.journey.get("defeats") is Array else []
	else:
		out["error"] = String(out.get("error", "")) + " no valley"
	launcher.return_to_menu()
	await _frames(3)
	root.remove_child(launcher)
	launcher.free()
	await _frames(2)
	return out


## Minutes of Chronicle time (the clock the valley's day and night follow).
static func _minutes(v: LivingValley) -> int:
	var ch: Object = v.session.chronicle
	return int(ch.call(&"get_tick")) if ch != null and ch.has_method(&"get_tick") else -1


## Minutes of the day on the sky, which is the clock the player sees (it stood still while the Chronicle went on).
static func _sky(v: LivingValley) -> int:
	return int(v.atmosphere_rig.get_hour() * 60.0) if v.atmosphere_rig != null else -1


func _tally(ov: Dictionary, n: int = 400) -> Dictionary:
	var t := {"outcomes": {}, "wounds": {}, "wounded": 0}
	for i in n:
		var p: Dictionary = VD.resolve(&"bandit", {}, ov, 100, 5000 + i)
		var o := String(p["outcome"])
		t.outcomes[o] = int(t.outcomes.get(o, 0)) + 1
		var w := String(p["wound"])
		if w != "":
			t.wounded += 1
			t.wounds[w] = int(t.wounds.get(w, 0)) + 1
	return t


func _run() -> void:
	print("REALMGDX -- CONFIG LIVE: defeat in the valley (combat.defeat_outcomes, combat.wounds, combat.npc_mercy)")
	# ---- Part 2 first (fast): the rules the valley calls.
	var w_off := _tally({"combat.wounds": "off"})
	var w_rare := _tally({"combat.wounds": "rare"})
	var w_norm := _tally({})
	var w_harsh := _tally({"combat.wounds": "harsh"})
	print("  wounds off/rare/normal/harsh: %d %d %d %d  harsh: %s" % [w_off.wounded, w_rare.wounded, w_norm.wounded, w_harsh.wounded, str(w_harsh.wounds)])
	_gate("DW01", w_off.wounded == 0 and w_rare.wounded < w_norm.wounded and w_norm.wounded < w_harsh.wounded
		and int(w_harsh.wounds.get("maimed", 0)) > 0 and int(w_norm.wounds.get("maimed", 0)) == 0,
		"combat.wounds: off none, rare < normal < harsh, only harsh maims",
		str([w_off.wounded, w_rare.wounded, w_norm.wounded, w_harsh.wounded, w_harsh.wounds]))
	var m_half := _tally({"combat.npc_mercy": 0.5})
	var m_two := _tally({"combat.npc_mercy": 2.0})
	var left_half := int(m_half.outcomes.get("left", 0))
	_gate("DW02", left_half > 140 and left_half < 260 and int(w_norm.outcomes.get("left", 0)) == 0 and m_two.wounded * 10 < w_norm.wounded * 7,
		"combat.npc_mercy: 0.5 leaves about half unspared, 1.0 none; 2.0 cuts the wounds",
		str([m_half.outcomes, w_norm.outcomes, m_two.wounded, w_norm.wounded]))
	var cap := _tally({"combat.defeat_outcomes": ["captured"]})
	var p_cap: Dictionary = VD.resolve(&"bandit", {}, {"combat.defeat_outcomes": ["captured"]}, 100, 1)
	_gate("DW03", int(cap.outcomes.get("captured", 0)) == 400 and int(p_cap.hours) == 10 and int(p_cap.coin_taken) == 25,
		"combat.defeat_outcomes [captured]: every down is captured, 10 hours, a quarter of 100 copper", str([cap.outcomes, p_cap]))
	var fault := _tally({"combat.wound": "off", "combat.npc_mercies": 0.0, "combat.defeat_outcome": ["captured"]})
	_gate("DW04", str(fault) == str(w_norm), "planted fault: misspelt rules draw exactly what an untouched journey draws", str([fault.outcomes, fault.wounded]))

	# ---- Part 1: the walked valley.
	_tmp_root = OS.get_user_data_dir().path_join("config_live_defeat_tmp")
	_rm_tree(_tmp_root)
	DirAccess.make_dir_recursive_absolute(_tmp_root)
	var a: Dictionary = await _journey_down("robbed", {"combat.defeat_outcomes": ["robbed"], "combat.wounds": "off"})
	print("  robbed: ", a)
	var b: Dictionary = await _journey_down("rescued", {"combat.defeat_outcomes": ["rescued"], "combat.wounds": "off"})
	print("  rescued: ", b)
	var c: Dictionary = await _journey_down("merciless", {"combat.npc_mercy": 0.0, "combat.wounds": "off"})
	print("  merciless: ", c)
	var a_coin := int(a.get("coin_before", 0))
	_gate("DF01", String((a.get("woke", {}) as Dictionary).get("outcome", "")) == "robbed" and bool(a.get("up", false))
		and a_coin > 0 and int(a.get("coin_after", -1)) == a_coin - a_coin / 2
		and not (a.get("log", []) as Array).is_empty() and String(((a.get("log", []) as Array)[0] as Dictionary).get("outcome", "")) == "robbed",
		"defeat_outcomes [robbed]: wakes robbed, half the purse gone, logged in journey.defeats",
		str([a.get("error", ""), a.get("woke", {}).get("outcome", ""), a.get("coin_before"), a.get("coin_after"), a.get("log")]))
	var b_min := int(b.get("minute_after", 0)) - int(b.get("minute_before", 0))
	_gate("DF02", String((b.get("woke", {}) as Dictionary).get("outcome", "")) == "rescued" and int(b.get("coin_after", -1)) == int(b.get("coin_before", -2))
		and b_min >= 4 * 60 - 5 and is_equal_approx(float(b.get("hp_frac", 0.0)), 0.5),
		"defeat_outcomes [rescued]: nothing taken, four hours pass, wakes at half health",
		str([b.get("error", ""), b.get("woke", {}).get("outcome", ""), b.get("coin_before"), b.get("coin_after"), b_min, b.get("hp_frac")]))
	var sky_min := posmod(int(b.get("sky_after", 0)) - int(b.get("sky_before", 0)), 1440)
	_gate("DF04", absi(sky_min - 240) <= 8, "\"Hours have passed\": the clock the player sees moves the same four hours", "%d minutes" % sky_min)
	_gate("DF03", String((c.get("woke", {}) as Dictionary).get("outcome", "")) == "left" and is_equal_approx(float(c.get("hp_frac", 0.0)), 0.1),
		"npc_mercy 0: no one spares him; he wakes where he fell at 10% health",
		str([c.get("error", ""), c.get("woke", {}).get("outcome", ""), c.get("hp_frac")]))
	_rm_tree(_tmp_root)
	print("CONFIG_LIVE_DEFEAT_SUMMARY: passed=%d failed=%d" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
