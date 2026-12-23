extends SceneTree
## Combat, row 7: the balance table's other half, all that is loosed, thrown or cast. In the live valley the hero looses
## for LOOSE_S seconds with each of them as a player does (button down, held until it is full or let go at once, button up,
## again as soon as his body is free), his wind and his Will his own: that gives the blows a second and the damage of one.
## Against each species that is then RECKONED, not fought: its health, what it is weak to or turns (monsters/*.json), and
## the seconds it needs to come from START_M metres at its own pace. No miss, no head shot, no armour, no cover.
## U| and V| the same again as he meets them: told of the shots they come on faster, and slantwise if that is their kind's way
## (encounter_tuning barrow.under_fire): each shot is flown at where the foe would be if it kept its line, and goes by when it
## has turned meanwhile. V| also counts the arrows, and the foes of which he has the better with half the breath left.
##   W|  an arm: shots, seconds a shot, damage a shot, damage a second, metres a second, wind and Will left, what stopped him
##   R|  a foe: health, seconds until it is on him, then per arm: shots to fell it / seconds
##   S|  an arm: of how many foes it fells before they reach him, the middle foe's seconds
## godot --headless --fixed-fps 60 --path game --script res://scenes/valley/tests/measure_shots_and_foes.gd

const LOOSE_S := 30.0
const START_M := 15.0
const DT := 1.0 / 60.0
const UnderFire := preload("res://combat/under_fire.gd")
const BOWS: Array[String] = ["wpn.ranged.shortbow", "wpn.ranged.longbow", "wpn.ranged.crossbow", "wpn.ranged.sling"]
const THROWN: Array[String] = ["wpn.thrown.knife", "wpn.thrown.javelin", "wpn.thrown.axe", "wpn.thrown.rock"]

var lv: LivingValley
var a: RigActor
var _md: MonsterData


func _init() -> void:
	_run.call_deferred()


func _settle(n: int) -> void:
	for _i in n:
		await process_frame
		await physics_frame


## Looses for LOOSE_S: {n, s, dmg, mps, wind, will, why}. `full`: held until it is drawn full, else let go at once.
func _loose(full: bool, cast: bool) -> Dictionary:
	var r := {n = 0, s = 0.0, dmg = 0.0, mps = 0.0, wind = 1.0, will = 1.0, why = "", variant = "", deg = 0.0}
	a.vitals.reset()
	lv.last_projectile_fired = {}
	var t := 0.0
	var held := -1.0
	var last := 0.0
	var will: Dictionary = lv._valley_spells().will_of(a.actor_id)
	will.cur = will.max
	while t < LOOSE_S:
		await physics_frame
		t += DT
		if not lv.last_projectile_fired.is_empty():
			r.n += 1
			r.dmg += float(lv.last_projectile_fired.get("damage", 0.0))
			r.mps = float(lv.last_projectile_fired.get("speed_mps", 0.0))
			r.deg = float(lv.last_projectile_fired.get("strays_deg", 0.0))
			r.variant = String(lv.last_projectile_fired.get("variant", ""))
			r.s = t
			last = t
			lv.last_projectile_fired = {}
		if held >= 0.0:
			held += DT
			if held >= (2.2 if full else 0.05) or (full and a.fsm.is_ranged_draw() and a.fsm.draw_amount() >= 0.999):
				a.command(&"attack_release", {})
				held = -1.0
		elif a.fsm.state == ActionFSM.State.IDLE:
			if cast:
				if lv._valley_spells().will_short(lv.local_slot):
					r.why = "no Will after %.0f s" % t
					break
				lv.action_press_cast()
			else:
				a.command(&"attack_press", {"dir": &"auto"})
				held = 0.0
		if t - last > 8.0:
			r.why = "nothing leaves his hand (%s)" % ActionFSM.State.keys()[a.fsm.state]
			break
	a.command(&"attack_release", {})
	await _settle(30)
	lv.last_projectile_fired = {}
	r.wind = a.vitals.stamina / a.vitals.max_stamina
	r.will = float(will.cur) / maxf(1.0, float(will.max))
	if int(r.n) > 0:
		r.dmg = float(r.dmg) / int(r.n)
	return r


func _arm(name: String, dtype: String, r: Dictionary, out: Array) -> void:
	var per := float(r.s) / maxf(1.0, float(r.n))
	print("W|%s|%s|%d shots|%.2f s a shot|%.1f damage|%.1f a second|%.0f m/s|wind %d%%, Will %d%% left|%s" % [name, dtype, r.n, per, r.dmg, float(r.dmg) / maxf(per, 0.01),
		r.mps, roundi(100.0 * float(r.wind)), roundi(100.0 * float(r.will)), r.why])
	if int(r.n) > 0:
		out.append({name = name, dtype = dtype, per = per, dmg = r.dmg, mps = float(r.mps), deg = float(r.deg), breath = (1.0 - float(r.wind)) / maxf(1.0, float(r.n)), most = int(r.n) if String(r.why).begins_with("no Will") else 1 << 20})


## What the body feels of it: a bolt goes through what is hard.
func _eff(rs: Dictionary, m: Dictionary) -> float:
	var t := _times(rs.get("matter", {}), String(m.dtype))
	return lerpf(t, 1.0, 0.6) if String(m.name).begins_with("crossbow") and t < 1.0 and not String(rs.get("archetype_id", "")) in (EncounterTuning.bite().bolt_not as Array) else t


func _times(m: Dictionary, dtype: String) -> float:
	return float((m.get("weak", {}) as Dictionary).get(dtype, (m.get("resist", {}) as Dictionary).get(dtype, 1.0)))


## One comes on under fire from START_M: {fell, s, loosed, hit, at_m}. He looses every m.per, leads it well, and never misses
## one that keeps its line.
func _under_fire(id: String, kind: String, hp: float, pace: float, m: Dictionary, times: float) -> Dictionary:
	var cfg := EncounterTuning.under_fire()
	var heedless: bool = (cfg.heedless as Array).has(kind)
	var weaves: bool = not heedless and (cfg.weave as Array).has(kind)
	var rec := {id = id}
	var out := {fell = false, s = 0.0, loosed = 0, hit = 0, at_m = START_M}
	var pos := Vector2(START_M, 0.0)
	var vel := Vector2.ZERO
	var flying: Array[Dictionary] = []
	var t := 0.0
	var next := float(m.per)
	while t < 60.0 and pos.length() > 1.5:
		var mps := pace * (1.0 if heedless or t < float(m.per) or pos.length() < float(cfg.near_m) else float(cfg.hurry))
		var dir := -pos.normalized()
		if weaves and t >= float(m.per) and pos.length() >= float(cfg.near_m):
			dir = dir.rotated(UnderFire.side(rec, t, cfg) * float(cfg.weave_rad))
		vel = dir * mps
		pos += vel * DT
		t += DT
		if t >= next and int(out.loosed) < int(m.most):
			next += float(m.per)
			out.loosed += 1
			var fly := pos.length() / maxf(float(m.mps), 1.0)
			# (a hasty one strays: to the side of his 0.4 m, or over and under his 1.6 m)
			var off := LivingValley.strayed(Vector3(0.0, 0.0, 1.0), float(m.get("deg", 0.0)), int(out.loosed)) * pos.length()
			var by := off.x if absf(off.y) < 0.8 else 9.0
			flying.append({at = pos + vel * fly + vel.normalized().orthogonal() * by, t = t + fly})
		for f: Dictionary in flying.duplicate():
			if t >= float(f.t):
				flying.erase(f)
				if pos.distance_to(f.at) < 0.4:
					out.hit += 1
					hp -= float(m.dmg) * times
		if hp <= 0.0:
			out.fell = true
			break
	out.s = t
	out.at_m = pos.length()
	return out


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	print("== measure_shots_and_foes ==")
	ArrowStock.endless = true
	var base := OS.get_user_data_dir().path_join("shots_and_foes")
	DirAccess.make_dir_recursive_absolute(base)
	lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 42
	lv.autosave_root = base.path_join("saves")
	lv.prefs_dir = base.path_join("prefs")
	lv.enable_autosave = false
	lv.quick_save_base = base.path_join("quick.rlmsav")
	root.add_child(lv)
	var t0 := Time.get_ticks_msec()
	while not lv._ready_done and Time.get_ticks_msec() - t0 < 240000:
		await process_frame
	await _settle(20)
	if lv.hud_orchestrator != null and ValleyOrientation.is_asking(lv):
		ValleyOrientation.of(lv).choose("skip")
		await _settle(3)
	lv.player_ctrl.input_enabled = false
	a = lv.player_actor
	var dummy: Vector3 = lv.combat_encounters.get_target_status("dummy_timber")["pos"]
	lv.world.teleport_player(a, dummy + Vector3(0.0, 0.2, 9.0))
	lv.player_ctrl.set_view(&"fp")
	lv.player_ctrl.cam_yaw = 0.0
	lv.player_ctrl.cam_pitch = 0.5                    # over his head: nobody is in the way of what he looses
	await _settle(20)
	var arms: Array = []
	for id: String in BOWS:
		lv.action_equip_weapon_in_slot(1, id, "steel")
		lv.action_select_weapon_slot(1)
		await _settle(30)
		_arm(id.trim_prefix("wpn.ranged.") + " drawn", "pierce", await _loose(true, false), arms)
		_arm(id.trim_prefix("wpn.ranged.") + " snapped", "pierce", await _loose(false, false), arms)
	for id: String in THROWN:
		var g := lv.valley_gear.gear
		if g.in_hand() != null:
			g.unequip("main_hand")
		var first: ItemModel = null
		for i in 30:
			var it := GearMaker.make(g.ledger.data, id, GearMaker.context(lv.session, 0, "middling", 700 + i))
			if it != null and bool(g.take_new(it, false).get("ok", true)) and first == null:
				first = it
		if first == null:
			print("W|%s|no such thing in the gear" % id)
			continue
		g.equip(first.item_id)
		await _settle(30)
		_arm(id.trim_prefix("wpn.thrown.") + " thrown hard", "pierce", await _loose(true, false), arms)
	lv.action_equip_weapon_in_slot(1, "spell_staff", "steel")
	lv.action_select_weapon_slot(1)
	await _settle(30)
	for i in 3:
		lv.action_select_spell(i)
		await _settle(3)
		var el := lv._valley_spells().element_of(lv.local_slot)
		_arm(String(lv._valley_spells().spell_of(lv.local_slot).name), String(DungeonBestiary.ELEMENT_DTYPE.get(el, "arcane")), await _loose(false, true), arms)
	_md = MonsterData.new()
	_md.load_all()
	var heads := PackedStringArray()
	for m: Dictionary in arms:
		heads.append(String(m.name))
		m["before"] = 0
		m["secs"] = []
		m["u"] = {fell = 0, easy = 0, loosed = 0, hit = 0, arrows = []}
	print("R|foe|health|on him after s|", "|".join(heads))
	var foes := 0
	for sp: String in _md.species.keys():
		var rs: Dictionary = _md.resolve_species(sp)
		if not bool(rs.get("ok", false)):
			continue
		foes += 1
		var ai := MonsterAI.new(7, 1, rs)
		var row := EncounterTuning.kind(String((_md.species[sp] as Dictionary).get("archetype", ""))).duplicate()
		row.merge(EncounterTuning.species(sp), true)
		var pace := maxf(float(row.get("pace_mps", DungeonBestiary.AI_WALK_MPS)), 0.1)
		var come := START_M / pace
		var cells := PackedStringArray()
		for m: Dictionary in arms:
			var need := ceili(ai.max_hp / maxf(float(m.dmg) * _eff(rs, m), 0.01))
			var sec := need * float(m.per)
			cells.append("%d/%.0f%s" % [need, sec, "" if need <= int(m.most) else " no Will"])
			m.before += int(sec <= come and need <= int(m.most))
			(m.secs as Array).append(sec)
		print("R|%s|%.0f|%.1f|" % [sp, ai.max_hp, come], "|".join(cells))
		var uc := PackedStringArray()
		for m: Dictionary in arms:
			var u := _under_fire(sp, String((_md.species[sp] as Dictionary).get("archetype", "")), ai.max_hp, pace, m, _eff(rs, m))
			uc.append("%s %d of %d %.0fm" % ["fell" if u.fell else "-", u.hit, u.loosed, u.at_m])
			m.u.fell += int(u.fell)
			m.u.easy += int(bool(u.fell) and float(u.loosed) * float(m.breath) < 0.5)
			m.u.loosed += int(u.loosed)
			m.u.hit += int(u.hit)
			if u.fell:
				m.u.arrows.append(u.loosed)
		print("U|%s|" % sp, "|".join(uc))
	for m: Dictionary in arms:
		(m.secs as Array).sort()
		print("S|%s|fells %d of %d before they are on him|the middle foe in %.0f s" % [m.name, m.before, foes, float((m.secs as Array)[(m.secs as Array).size() / 2])])
	for m: Dictionary in arms:
		(m.u.arrows as Array).sort()
		print("V|%s|under fire: fells %d of %d before they are on him, %d with half his breath left|%d%% of the shots meet|%d shots for the middle one felled" % [m.name, m.u.fell, foes, m.u.easy,
			roundi(100.0 * float(m.u.hit) / maxf(1.0, float(m.u.loosed))), 0 if (m.u.arrows as Array).is_empty() else int((m.u.arrows as Array)[(m.u.arrows as Array).size() / 2])])
	# From the hip never beats aimed: SN1 for each that is drawn or wound, SN2 planted: as fast, as strong and as true as before.
	var bad := 0
	for id: String in BOWS:
		var n := id.trim_prefix("wpn.ranged.")
		var aimed: Dictionary = arms.filter(func(m: Dictionary) -> bool: return m.name == n + " drawn")[0]
		var hip: Dictionary = arms.filter(func(m: Dictionary) -> bool: return m.name == n + " snapped")[0]
		var ok := int(hip.u.fell) < int(aimed.u.fell) and float(hip.dmg) / float(hip.per) < float(aimed.dmg) / float(aimed.per)
		bad += int(not ok)
		print("  [%s] SN1 %s: from the hip %d, aimed %d (%.0f %%)" % ["PASS" if ok else "FAIL", n, hip.u.fell, aimed.u.fell, 100.0 * float(hip.u.fell) / maxf(1.0, float(aimed.u.fell))])
	var bolt: Dictionary = arms.filter(func(m: Dictionary) -> bool: return m.name == "crossbow drawn")[0]
	var quick: Dictionary = arms.filter(func(m: Dictionary) -> bool: return m.name == "crossbow snapped")[0]
	var seen := float(bolt.dmg) / float(quick.per) > float(bolt.dmg) / float(bolt.per)
	bad += int(not seen)
	print("  [%s] SN2 planted: with the force of an aimed bolt the hip would win (%.1f a second against %.1f)" % ["PASS" if seen else "FAIL", float(bolt.dmg) / float(quick.per), float(bolt.dmg) / float(bolt.per)])
	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	await _settle(3)
	quit(bad)
