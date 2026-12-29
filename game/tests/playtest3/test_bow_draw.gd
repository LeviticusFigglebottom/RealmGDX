extends SceneTree
## The bow cannot be spammed (the owner on the dungeons: "you could just spam them"). By the attack button, on bare ground:
##   BW1  twenty seconds of tapping do far less than twenty seconds of full draws, and most taps go astray at ten metres
##   BW2  a full draw goes true and is the bow's own strength
##   BW3  a string held at full takes breath, and past the time a steady arm has the arrow strays; it never winds him
##   BW4  one who is struck by an arrow out of the dark brings those beside him who see it, not those behind a wall
##   BWQ  planted: as it was, tapping beats drawing and nothing strays
##   BWR  planted: deaf companions stand by
## Prints the table before and after.
## Run: godot --headless --fixed-fps 60 --path game --script res://tests/playtest3/test_bow_draw.gd

const SECS := 20.0
const MARK_M := 10.0
const MARK_HALF_M := 0.25

var arena: RigArena
var a: RigActor
var d: InnDiscipline
var fails := 0
var checks := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(tag: String, good: bool, msg: String) -> void:
	checks += 1
	fails += 0 if good else 1
	print("  %s %s: %s" % ["ok  " if good else "FAIL", tag, msg])


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _rest() -> void:
	a.command(&"attack_release")
	for i in 200:
		if a.fsm.state == ActionFSM.State.IDLE:
			break
		await physics_frame
	a.vitals.reset()
	d.shots.clear()


## Degrees each arrow left the way to the mark by.
func _off(shot: Dictionary) -> float:
	var top := InnDiscipline.BOW_SPEED
	var low := BowDraw.speed_mps(0.0, top)
	var amount := inverse_lerp(low, top, (shot.velocity as Vector3).length())
	return rad_to_deg((shot.velocity as Vector3).angle_to(d._way(amount, root.get_viewport().get_camera_3d()).velocity))


## `hold_f` ticks on the string, over and over, as fast as his hands go.
func _shoot(hold_f: int, secs := SECS) -> Dictionary:
	await _rest()
	var ticks := int(secs * 60.0)
	var breath := 100.0
	var spent := 0.0
	var i := 0
	while i < ticks:
		var was := a.fsm.swing_id
		a.command(&"attack_press", {"dir": &"right"})
		while a.fsm.swing_id == was and i < ticks:          # (asked for while the hand is at the quiver it comes after that)
			await physics_frame
			i += 1
			if a.fsm.state == ActionFSM.State.IDLE:
				a.command(&"attack_press", {"dir": &"right"})
		for k in hold_f:
			await physics_frame
			i += 1
			breath = minf(breath, a.vitals.stamina)
		a.command(&"attack_release")
		await physics_frame
		i += 1
		breath = minf(breath, a.vitals.stamina)
	await _frames(30)
	var dmg := 0.0
	var on := 0
	var on_dmg := 0.0
	var worst := 0.0
	var most := 0.0
	for s: Dictionary in d.shots:
		var off := _off(s)
		worst = maxf(worst, off)
		dmg += float(s.damage)
		most = maxf(most, float(s.damage))
		if tan(deg_to_rad(off)) * MARK_M <= MARK_HALF_M:
			on += 1
			on_dmg += float(s.damage)
	var n := maxi(d.shots.size(), 1)
	return {"n": d.shots.size(), "per_min": float(d.shots.size()) * 60.0 / secs, "each": dmg / n, "dps": dmg / secs, "on": float(on) / n, "on_dps": on_dmg / secs, "worst": worst, "most": most, "breath": breath}


func _line(what: String, r: Dictionary) -> String:
	return "%-22s %3.0f arrows a minute, %4.1f each, %3.0f%% on a man at 10 m, %4.1f damage a second there, breath down to %.0f" % [what, r.per_min, r.each, 100.0 * float(r.on), r.on_dps, r.breath]


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	arena = RigArena.new()
	arena.empty = true
	root.add_child(arena)
	await _frames(2)
	a = RigWorld.spawn_player(arena, arena.ground(96, 96, 0.5), PI, arena.mat, arena.glow).actor
	d = InnDiscipline.new()
	d.actor = a
	a.add_child(d)
	var lo := WeaponLoadoutController.new(0)
	lo.equip_slot(1, "recurve_bow", "steel", "")
	lo.select_slot(1)
	d.sync_from_loadout(lo, null)
	await _frames(20)
	_ok("BW0", d.is_ranged() and d.in_hand() and a.fsm.is_ranged_draw(), "a bow in his hand")
	var full_f := int(a.fsm.tuning["draw_full_f"]) + 2
	var tap := await _shoot(2)
	var half := await _shoot(26)
	var full := await _shoot(full_f)
	var burst := [await _shoot(2, 6.0), await _shoot(full_f, 6.0)]

	# as it was
	var now: Dictionary = a.fsm.tuning
	a.fsm.tuning = now.duplicate(true)
	a.fsm.tuning["recovery_f"] = 18
	a.fsm.tuning.erase("chain_from_f")
	BowDraw.planted_old = true
	var tap0 := await _shoot(2)
	var full0 := await _shoot(full_f)
	burst.append_array([await _shoot(2, 6.0), await _shoot(full_f, 6.0)])
	BowDraw.planted_old = false
	await _rest()
	a.fsm.tuning = now

	print(_line("  before, tapped", tap0))
	print(_line("  before, drawn", full0))
	print(_line("  after, tapped", tap))
	print(_line("  after, half drawn", half))
	print(_line("  after, drawn", full))
	print("  the first six seconds, damage a second on a man at 10 m: before tapped %.1f drawn %.1f, after tapped %.1f drawn %.1f" % [burst[2].on_dps, burst[3].on_dps, burst[0].on_dps, burst[1].on_dps])
	_ok("BW1", int(tap.n) > 5 and float(tap.on_dps) < 0.35 * float(full.on_dps) and float(tap.on) < 0.6, "tapping is worth %.1f a second, drawing %.1f" % [tap.on_dps, full.on_dps])
	_ok("BW1", float(half.on_dps) < float(full.on_dps), "half draws %.1f" % half.on_dps)
	_ok("BW2", int(full.n) >= 8 and float(full.worst) < 0.2 and is_equal_approx(float(full.most), float(full0.most)), "a full draw goes true (%.2f degrees) and strikes as before (%.1f, %.1f)" % [full.worst, full.most, full0.most])
	_ok("BWQ", float(burst[2].on_dps) > float(burst[3].on_dps) and float(tap0.on) > 0.95, "planted: for six seconds tapping does %.1f a second, drawing %.1f" % [burst[2].on_dps, burst[3].on_dps])

	await _rest()
	a.command(&"attack_press", {"dir": &"right"})
	await _frames(full_f + 4)
	var fresh := a.vitals.stamina
	await _frames(120)
	var held := a.vitals.stamina
	await _frames(600)
	var last := a.vitals.stamina
	var drawn := a.fsm.draw_amount()
	a.command(&"attack_release")
	for i in 60:
		if not d.shots.is_empty():
			break
		await physics_frame
	var off := _off(d.shots[0]) if not d.shots.is_empty() else -1.0
	_ok("BW3", fresh - held > 15.0 and last <= 1.01 and not a.vitals.is_winded() and drawn >= 1.0, "two seconds at full take %.0f; after twelve %.1f is left, and the string still held" % [fresh - held, last])
	_ok("BW3", off > 0.0 and BowDraw.stray_deg(1.0, 8.0, 0.0) >= 2.9, "that arrow leaves the mark by %.1f degrees" % off)
	arena.queue_free()
	await _frames(3)
	_room()
	print("BOW DRAW: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


## Three bodies of a real dungeon that have noticed nobody, one of them shot.
func _room() -> void:
	var vs := DelveBotRun.boot("")
	var plan := SitePresetProof.plan_for("widows_light")
	var w := DelveBotWorld.new()
	root.add_child(w)
	w.setup(vs)
	w.set_sites([{site_id = plan.site_id, plan = plan, slot = 1}])
	var tried := 0
	var came := 0
	var deaf := 0
	var through := 0
	for lv in 3:
		w.mount(1, lv)
		var st: Dictionary = w.site_dungeons.state(1)
		var best := st.get("bestiary", null) as DungeonBestiary
		if best == null:
			continue
		print("  level %d: %d bodies" % [lv, best.occupants.size()])
		for rec: Dictionary in best.occupants:
			if not bool(rec.alive):
				continue
			var near: Array = []
			for o: Dictionary in best.occupants:
				o["awake"] = false
				o.erase("called_slot")
				o.erase("cried_wake")
				if o != rec and bool(o.alive) and not bool(o.get("lurk", false)) and (Vector3(o.cell) - Vector3(rec.cell)).length() * DungeonBestiary.S <= DungeonBestiary.STRUCK_SEEN_M:
					near.append(o)
			if near.is_empty() or float(rec.ai.hp) < 3.0:
				continue
			DungeonBestiary.planted_deaf = true
			best._damage_occupant(rec, 1.0, "pierce", 0, Vector3.FORWARD, 50, "arrow")
			deaf += near.filter(func(o: Dictionary) -> bool: return int(o.get("called_slot", -1)) == 0).size()
			DungeonBestiary.planted_deaf = false
			rec["awake"] = false
			best._damage_occupant(rec, 1.0, "pierce", 0, Vector3.FORWARD, 50, "arrow")
			var cry := float(rec.get("call_m", 0.0))
			for o: Dictionary in near:
				var apart := best.parted(Vector3(rec.cell), Vector3(o.cell))
				var called := int(o.get("called_slot", -1)) == 0
				tried += int(not apart)
				came += int(called and not apart)
				through += int(called and apart and cry <= 0.0)
	_ok("BW4", tried > 0 and came == tried and through == 0, "%d stood by one who was shot and saw it: %d come, %d through a wall" % [tried, came, through])
	_ok("BWR", deaf == 0, "planted, deaf: %d come" % deaf)
	w.release()
	root.remove_child(w)
	w.free()
	vs.release()
