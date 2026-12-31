extends SceneTree
## QA playtest 2: the Sunken Vault from New Journey, by keys and clicks: F7, "Depart for Vault", the tunnel, the altar
## and its five mechanisms (every button a player sees), the skeletons, the traps, the Warden's duel, the alcove, a
## defeat, the way home, and what came home. Run: ... --script res://tests/qa/pt2/pt_vault.gd -- --player-session
const PT := preload("res://tests/qa/pt2/pt_lib.gd")
var p: PT
var d: Node3D
var a: RigActor
var pc: PlayerController


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func say(what: String, res := "") -> void:
	print("  [%.0f s] %s => %s" % [Time.get_ticks_msec() / 1000.0, what, res])


func fr(n: int) -> void:
	for _i in n:
		await process_frame


func hud() -> String:
	var h: Variant = d.get(&"vault_player_hud")
	return String(h.prompt_text()) if h != null else ""


func texts(root_n: Node, limit := 1400) -> String:
	var bits: Array = []
	p._collect_text(root_n, bits)
	return " | ".join(bits).left(limit)


func panel_root() -> Node:
	for m: StringName in [&"reliquary_bridge", &"hazards_warden", &"alcove_sanctuary"]:
		var o: Variant = d.get(m)
		if o != null and bool(o.get(&"is_panel_open")):
			return o as Node
	return null


## W held toward `to`, sliding round walls as PT.seek does.
func walk(to: Vector3, stop := 1.2, max_s := 30.0) -> float:
	var t := Time.get_ticks_msec()
	var left := 999.0
	var off := 0.0
	var best := INF
	var best_t := t
	Input.action_press(&"move_forward")
	while Time.get_ticks_msec() - t < int(max_s * 1000.0) and not a.is_down():
		var q := a.global_position
		left = Vector2(to.x - q.x, to.z - q.z).length()
		if left <= stop:
			break
		if left < best - 0.3:
			best = left
			best_t = Time.get_ticks_msec()
			off = 0.0
		elif Time.get_ticks_msec() - best_t > 1200:
			off = {0.0: 60.0, 60.0: -60.0, -60.0: 110.0, 110.0: -110.0, -110.0: 0.0}[off]
			best_t = Time.get_ticks_msec()
			best = left + 1.5
		var dir := Vector2(to.x - q.x, to.z - q.z).rotated(deg_to_rad(off))
		pc.cam_yaw = atan2(-dir.x, -dir.y)
		await physics_frame
	Input.action_release(&"move_forward")
	var look := Vector2(to.x - a.global_position.x, to.z - a.global_position.z)
	pc.cam_yaw = atan2(-look.x, -look.y)
	await create_timer(0.4).timeout          # the prompt is written 15 times a second
	return left


## Esc, and where that leaves the panel open (it does: pt_vault_esc.gd), Esc again for the arch and the panel's own Close.
func leave_panel() -> void:
	if panel_root() == null:
		return
	await p.key("ESC")
	await fr(8)
	if d.vault_pause != null and d.vault_pause.visible:
		await p.key("ESC")
		await fr(8)
	elif panel_root() == null:
		return
	var pn := panel_root()
	if pn != null:
		say("Esc left the panel open", "its own Close is clicked")
		for b: Button in pn.find_children("*Close*", "Button", true, false):
			if b.is_visible_in_tree():
				b.pressed.emit()
				break
		await fr(60)


func fight(max_s: float) -> String:
	var vf: Variant = d.get(&"vault_fight")
	if vf == null:
		return "no fight mounted"
	var b: DungeonBestiary = vf.bestiary
	var t := Time.get_ticks_msec()
	var hp0 := a.hp
	var swings := 0
	var guard := false
	while Time.get_ticks_msec() - t < int(max_s * 1000.0) and not a.is_down():
		var best := {}
		var bd := 25.0
		for r: Dictionary in b.get_lock_on_candidates(0):
			if bool(r.valid) and a.global_position.distance_to(r.pos) < bd:
				bd = a.global_position.distance_to(r.pos)
				best = r
		if best.is_empty():
			break
		var to: Vector3 = best.pos - a.global_position
		pc.cam_yaw = atan2(-to.x, -to.z)
		var wind := String(best.state) == "windup" and bd < 4.0
		if wind != guard:
			p.mouse(MOUSE_BUTTON_RIGHT, wind)
			guard = wind
		if bd > 1.9:
			Input.action_press(&"move_forward")
		else:
			Input.action_release(&"move_forward")
			if not guard:
				p.mouse(MOUSE_BUTTON_LEFT, true)
				await fr(3)
				p.mouse(MOUSE_BUTTON_LEFT, false)
				swings += 1
				await fr(16)
		await physics_frame
	Input.action_release(&"move_forward")
	p.mouse(MOUSE_BUTTON_RIGHT, false)
	return "%.0f s, swings %d, hp %.0f -> %.0f, down %s, vault %s" % [(Time.get_ticks_msec() - t) / 1000.0, swings, hp0, a.hp, str(a.is_down()), str(vf.state())]


func press_all(note: String, skip: Array, only: Array = []) -> void:
	var root_n := panel_root()
	if root_n == null:
		say(note, "no panel open")
		return
	say(note + ": the panel says", texts(root_n))
	for b: Button in root_n.find_children("*", "Button", true, false):
		if not is_instance_valid(b) or not b.is_visible_in_tree() or b.disabled or skip.any(func(s: String) -> bool: return String(b.name).contains(s) or b.text.contains(s)):
			continue
		if not only.is_empty() and not only.has(String(b.name)):
			continue
		b.pressed.emit()
		await fr(6)
		say("  click '%s'" % b.text, texts(root_n, 420) if only.is_empty() else "")
		if panel_root() == null:
			break


func _run() -> void:
	p = PT.new(self, "vault")
	if not await p.boot_clicks("", 11):
		quit(1)
		return
	var purse0 := p.purse()
	var state0 := p.body_state()
	await p.key("F7")
	await p.frames(10)
	var launcher: RealmLauncher = p.j.launcher
	var sp: Variant = launcher.realm_travel_signpost
	say("F7 in the valley", "signpost open %s: %s" % [str(sp.is_overlay_open()), texts(sp, 900)])
	var btn: Button = sp.get_depart_button("dungeon")
	say("the Vault's button", "'%s' disabled %s visible %s" % [btn.text, str(btn.disabled), str(btn.is_visible_in_tree())] if btn != null else "none")
	if btn == null:
		quit(1)
		return
	var t := Time.get_ticks_msec()
	btn.pressed.emit()
	while Time.get_ticks_msec() - t < 90000:
		await process_frame
		var w: Node = launcher.active_world
		if launcher.active_scene_id == "dungeon" and w != null and w.get(&"vault_hero") != null:
			break
	d = launcher.active_world as Node3D
	if d == null or d.get(&"vault_hero") == null:
		say("arrival", "no hero in the vault after 90 s (scene %s)" % launcher.active_scene_id)
		quit(1)
		return
	a = d.vault_hero
	pc = d.vault_hero_pc
	await fr(60)
	say("in the vault after %d ms" % (Time.get_ticks_msec() - t), "at %s hp %.0f, HUD '%s'" % [str(a.global_position), a.hp, hud()])
	var altar: Vector3 = d.get_reliquary_altar_position()
	var hz: Variant = d.hazards_warden
	var hs: Dictionary = hz.get_summary()
	# The traps lie on the way in: walk straight for the altar and see what is stepped on.
	var hp0 := a.hp
	var mouth: Vector3 = d.vpos(Vector3(VaultFight.HALL_DOOR_VOX.x, 0.0, VaultFight.HALL_DOOR_VOX.y))
	var left := await walk(mouth, 1.0, 40.0)
	say("up the tunnel to the hall's door", "%.1f m left at %s, hall door %s, altar %s, hp %.0f, HUD '%s'" % [left, str(a.global_position), str(mouth), str(altar), a.hp, hud()])
	left = await walk(altar, 1.6, 40.0)
	say("W to the altar", "%.1f m left at %s, hp %.0f -> %.0f, HUD '%s', hazards %s" % [left, str(a.global_position), hp0, a.hp, hud(), str(hz.get_summary())])
	if left > 3.0:
		say("STUCK short of the altar", p._what_blocks_for(a, altar) if p.has_method(&"_what_blocks_for") else "")
	if not OS.get_cmdline_user_args().has("part=warden"):
		await p.key("E")
		await fr(10)
	say("E at the altar", "open %s" % str(d.is_reliquary_open()))
	if d.is_reliquary_open():
		var t1 := Time.get_ticks_msec()
		await press_all("the five locks, the gold button of each", ["Close"], ["BtnRuneAlign"])
		say("after one click on ALIGN SEAL", str(d.reliquary_bridge.puzzle_engine.get_master_vault_state()).left(500))
		await leave_panel()
		say("the bones stir; the fight (right mouse on each tell)", await fight(90.0))
		if a.is_down():
			await fr(360)
			say("six seconds after going down", "hp %.0f at %s down %s" % [a.hp, str(a.global_position), str(a.is_down())])
			say("again", await fight(90.0))
		left = await walk(altar, 1.8, 30.0)
		await p.key("E")
		await fr(8)
		await press_all("the other locks, the gold button of each", ["Close"], ["BtnPortcullisPlateA", "BtnPortcullisPlateB", "BtnSluiceBalance", "BtnMirrorAlign", "BtnAcousticFrieze"])
		say("so far", str(d.reliquary_bridge.puzzle_engine.get_master_vault_state()).left(600))
		for bell: String in ["DEEP GONG", "HIGH TOLL", "LOW BELL", "MID CHIME"]:      # the order the frieze shows
			for b: Button in panel_root().find_children("*", "Button", true, false):
				if b.is_visible_in_tree() and b.text.contains(bell):
					b.pressed.emit()
					await fr(6)
					break
		var ms: Dictionary = d.reliquary_bridge.puzzle_engine.get_master_vault_state()
		say("the altar after %.0f s" % ((Time.get_ticks_msec() - t1) / 1000.0), str(ms).left(900))
		await leave_panel()
		say("what the vault gave", str(ms.get("chronicle_record", {})).right(1200))
		say("the bones, after", await fight(60.0))
		say("Esc", "open %s" % str(d.is_reliquary_open()))
	await walk(d.vpos(Vector3(280, 0, 200)), 2.0, 20.0)       # round the hall first, as one who looks about
	for tid: String in hz._trap_positions:
		left = await walk(hz.get_trap_position(tid), 1.3, 30.0)
		say("trap %s: %.1f m" % [tid, left], "hp %.0f HUD '%s'" % [a.hp, hud()])
		await p.key("E")
		await fr(8)
		if d.is_hazards_panel_open():
			await press_all("trap " + tid, ["Close"])
		await leave_panel()
	left = await walk(hs.warden_position, 1.6, 45.0)
	say("the Warden: %.1f m" % left, "HUD '%s'" % hud())
	await p.key("E")
	await fr(8)
	if d.is_hazards_panel_open():
		say("the duel's panel", texts(panel_root()))
		var rounds: Array = []
		for k in 40:
			var root_n := panel_root()
			if root_n == null:
				break
			var bn := "BtnDuelHeavyOverhead"
			var b := root_n.find_child(bn, true, false) as Button
			if b == null or b.disabled:
				b = root_n.find_child("BtnDuelTimedParry", true, false) as Button
			if b == null or b.disabled:
				break
			b.pressed.emit()
			await fr(4)
			rounds.append(str(hz.get_warden_duel_state(0)).left(160))
			if str(hz.get_warden_duel_state(0)).contains("victory") or str(hz.get_warden_duel_state(0)).contains("defeat"):
				break
		say("the same button pressed %d times" % rounds.size(), "%s ... %s" % [rounds[0] if not rounds.is_empty() else "", rounds[-1] if not rounds.is_empty() else ""])
		say("the panel then", texts(panel_root()) if panel_root() != null else "closed")
		await leave_panel()
	var alc: Variant = d.alcove_sanctuary
	for st: String in alc.STATION_ORDER:
		var at: Vector3 = alc._station_positions.get(st, Vector3.ZERO) if alc.get(&"_station_positions") != null else Vector3.ZERO
		if at == Vector3.ZERO:
			say("alcove " + st, "no position known to the driver")
			continue
		left = await walk(at, 1.4, 40.0)
		var hb := hud()
		await p.key("E")
		await fr(8)
		say("before E: HUD '%s' for alcove" % hb)
		say("alcove %s: %.1f m" % [st, left], "HUD '%s' open %s" % [hud(), str(d.is_alchemy_alcove_open())])
		if d.is_alchemy_alcove_open():
			await press_all("alcove " + st, ["Close", "CLOSE"])
		await leave_panel()
	# F5 down here, and home again.
	await p.key("F5")
	await fr(20)
	await p.key("F7")
	await fr(10)
	sp = launcher.realm_travel_signpost
	say("F7 in the vault", "open %s" % str(sp.is_overlay_open()))
	btn = sp.get_depart_button("valley")
	if btn != null and not btn.disabled:
		t = Time.get_ticks_msec()
		btn.pressed.emit()
		while Time.get_ticks_msec() - t < 120000:
			await process_frame
			if launcher.active_scene_id == "valley" and launcher.active_world is LivingValley and (launcher.active_world as LivingValley)._ready_done:
				break
		p.v = launcher.active_world as LivingValley
		await fr(60)
		if p.v != null:
			say("home after %d ms" % (Time.get_ticks_msec() - t), "purse %d -> %d | before %s | after %s" % [purse0, p.purse(), str(state0), str(p.body_state())])
	print("errors %d warnings %d %s" % [p.trap.count, p.trap.warn, str(p.trap.lines)])
	quit(0)
