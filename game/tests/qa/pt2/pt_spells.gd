extends SceneTree
## QA, SP's V72: how a hero comes to Flame, Tide and Storm by keys, and what each does to a wolf.
## A: the staff in hand; 5, 6, 7 and Tab as the guide says: which spell is ready after each, what opened, what was told.
## B: each spell (chosen by HARNESS where the keys do not) at a wolf from 12 m, standing still, a second between casts:
## the caster's own answer to every cast (refused and why, Will left), the hits, his health. seed 11.
## HARNESS: Ser Aldric's practice arms lent, set down near, health and Will full before each round.
const PT := preload("res://tests/qa/pt2/pt_lib.gd")
var p: PT


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func aim(at: Vector3) -> void:
	p.look_at(at)
	var pc := p.v.player_ctrl
	for _k in 3:
		var ray := p.v._player_aim_ray()
		var o: Vector3 = ray["origin"]
		var f: Vector3 = ray["forward"]
		var to := at - o
		pc.cam_pitch += atan2(to.y, Vector2(to.x, to.z).length()) - asin(clampf(f.normalized().y, -1.0, 1.0))
		pc.cam_yaw += wrapf(atan2(-to.x, -to.z) - atan2(-f.x, -f.z), -PI, PI)
		await p.frames(2)


func told(n0: int) -> String:
	return str(p.toasts.slice(n0).map(func(x: Dictionary) -> String: return String(x.text))).left(300)


func _run() -> void:
	p = PT.new(self, "spells")
	if not await p.boot_clicks("", 11):
		quit(1)
		return
	p.v.valley_gear.lend_practice_arms("Ser Aldric")
	await p.idle(1.0)
	for _q in 12:
		if p.v._active_archetype() == "spell_staff":
			break
		await p.key("Q")
		await p.idle(0.7)
	var sp: ValleySpellCaster = p.v._valley_spells()
	var gear: PlayerGear = p.v.valley_gear.gear
	print("[spells] in hand %s; the gear says he can ready %s" % [p.v._active_archetype(), str(gear.spells())])
	print("[spells] cells %s" % str(range(1, 8).map(func(c: int) -> String: return "%d:%s" % [c, str(gear.quick(c)).left(60)])))
	var tab := not OS.get_cmdline_user_args().has("tab=0")
	var by_g := OS.get_cmdline_user_args().has("by=g")
	for k: Array in [["5", KEY_5], ["6", KEY_6], ["7", KEY_7], ["Tab tap", KEY_TAB], ["Tab tap again", KEY_TAB]]:
		if not tab and String(k[0]).begins_with("Tab"):
			continue
		var n0 := p.toasts.size()
		var before := sp.element_of(0)
		p.raw_key(k[1], true)
		await p.frames(3)
		p.raw_key(k[1], false)
		await p.idle(0.6)
		print("[spells] key %s: %s -> %s, open '%s', told %s" % [k[0], before, sp.element_of(0), p.panel(), told(n0)])
	if p.panel() != "":
		await p.close_all()
	print("[spells] after Esc open '%s'" % p.panel())
	# the pack's page: does it offer the spells for the bar?
	await p.key("I")
	await p.idle(1.0)
	var words := p.screen_text(6000)
	for w: String in ["Flame", "Tide", "Storm", "spell", "quick bar"]:
		var at := words.findn(w)
		print("[spells] the pack's page says '%s': %s" % [w, words.substr(maxi(0, at - 60), 160).replace("\n", " ") if at >= 0 else "no"])
	var btns: Array = root.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree() and ["Flame", "Tide", "Storm"].any(func(x: String) -> bool: return b.text.containsn(x) or b.tooltip_text.containsn(x)))
	var btn_words: Array = btns.map(func(b: Button) -> String: return b.text + "|" + b.tooltip_text.left(80))
	for b: Array in [["Tide", KEY_6, 6], ["Storm", KEY_7, 7]]:        # the page's own way: look at it, press its number
		for c: Button in root.find_children("*", "Button", true, false).filter(func(x: Button) -> bool: return x.is_visible_in_tree()):
			if not is_instance_valid(c):
				continue
			if c.tooltip_text.begins_with(b[0]):
				c.grab_focus()
				c.mouse_entered.emit()
				await p.idle(0.2)
				p.raw_key(b[1], true)
				await p.frames(3)
				p.raw_key(b[1], false)
				await p.idle(0.3)
				break
		print("[spells] %s laid on %d by its number: cell now %s" % [b[0], b[2], str(gear.quick(b[2])).left(80)])
	print("[spells] buttons for a spell there: %s" % str(btn_words))
	await p.close_all()
	var arm_staff := func() -> void:
		for _q in 14:
			if p.v._active_archetype() == "spell_staff":
				return
			await p.key("Q")
			await p.idle(0.7)
	await arm_staff.call()
	for k: Array in [["6", KEY_6], ["7", KEY_7]]:
		p.raw_key(k[1], true)
		await p.frames(3)
		p.raw_key(k[1], false)
		await p.idle(0.5)
		print("[spells] with the spells laid, key %s: ready '%s', in hand %s" % [k[0], sp.element_of(0), p.v._active_archetype()])
	var casts: Array = []
	sp.cast_submitted.connect(func(_s: int, o: Dictionary) -> void: casts.append("%s %s %s will %.0f" % [o.get("spell", "?"), "ok" if bool(o.get("ok", false)) else "REFUSED", o.get("why", ""), float(o.get("will", -1))]))
	var a := p.v.player_actor
	for i: int in ([2, 1, 0] if OS.get_cmdline_user_args().has("storm=first") else [0, 1, 2]):
		var w := p.foes().filter(func(r: Dictionary) -> bool: return String(r.kind) == "wolf")
		if w.is_empty():
			print("[spells] no wolf left")
			break
		sp.select_spell(0, i)                                     # HARNESS
		sp.will_of(int(a.actor_id)).cur = float(sp.will_of(int(a.actor_id)).max)
		a.vitals.hp = a.vitals.max_hp if "max_hp" in a.vitals else 100.0
		a.hp = 100.0
		var at: Vector3 = w[0]["pos"]
		await p.teleport(Vector3(at.x + 12.0, 0, at.z))
		await p.idle(0.7)
		await arm_staff.call()
		casts.clear()
		var hits: Array = []
		var cb := func(h: Dictionary) -> void: hits.append("%s>%s %.0f" % [h.get("source", "?"), String(h.get("target_id", "?")).right(9), float(h.get("damage", 0))])
		p.v.combat_encounters.combat_hit.connect(cb)
		var n0 := p.toasts.size()
		var dists: Array = []
		var t := Time.get_ticks_msec()
		var foes0 := p.foes().size()
		while Time.get_ticks_msec() - t < 40000 and not a.is_down() and p.foes().size() == foes0:
			var f := p.nearest_foe(30.0)
			if f.is_empty():
				break
			dists.append(snappedf(a.global_position.distance_to(f["pos"]), 0.1))
			await aim((f["pos"] as Vector3) + Vector3(0, 0.55, 0))
			if by_g:
				p.raw_key(KEY_G, true)
			else:
				p.mouse(MOUSE_BUTTON_LEFT, true)
			await p.idle(0.15)
			if dists.size() <= 2:
				print("[spells]    pressed: archetype %s, state %s, heavy %s, will %s, last fired %s" % [p.v._active_archetype(), str(a.fsm.state), str(a.fsm.heavy), str(sp.will_of(int(a.actor_id))).left(80), str(p.v.last_projectile_fired).left(120)])
			f = p.nearest_foe(30.0)
			if not f.is_empty():
				await aim((f["pos"] as Vector3) + Vector3(0, 0.55, 0))
			if by_g:
				p.raw_key(KEY_G, false)
			else:
				p.mouse(MOUSE_BUTTON_LEFT, false)
			await p.idle(0.9)
		p.v.combat_encounters.combat_hit.disconnect(cb)
		print("[spells] %s, standing still: %s in %.0f s, casts %d, hits %d %s, foes down %d, hp %.0f; from %s m; the caster: %s; told %s" % [["Flame", "Tide", "Storm"][i], "HE IS DOWN" if a.is_down() else "over", (Time.get_ticks_msec() - t) / 1000.0, dists.size(), hits.size(), str(hits).left(300), foes0 - p.foes().size(), a.hp, str(dists.slice(0, 14)), str(casts).left(900), told(n0)])
		for _w in 60:
			if not a.is_down():
				break
			await p.idle(0.5)
		await p.idle(1.0)
	print("errors %d %s" % [p.trap.count, str(p.trap.lines).left(400)])
	quit(0)
