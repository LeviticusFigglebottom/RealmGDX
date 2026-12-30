extends SceneTree
## Wolves and a rider (the lead, 12-23; QA had measured 13 springs at a rider and not one bite on anybody): a wolf bites the
## horse. In the real valley, by the pack that lives there.
##   HB1  on foot it is as it was: they bite him
##   HB2  in the saddle, standing: within 25 s she is bitten, he is not; he is told; she shies and is slower for it
##   HB3  left standing there she throws him in the end: he is alive on his feet's side of her, she runs, and she is not dead
##   HB4  with nothing left she carries nobody, and says why; rested a little she does
##   HB5  he who gallops away gets away, on a sound horse and on one that is nearly spent
##   HB9  the HUD can ask how she fares while he rides
##   HB6  the save: her wounds come back; a sound horse is written as she always was
##   HB7  Maud dresses her wounds for coin; a night in the stall does it without
##   HB8  in a lair: what is lower than her belly has the horse, a bear or a troll has him
##   HB10 the spring at a rider is a leap, at a man on foot the low lunge
##   HB11 thrown, in the open, before a fence and in a corner: two and a half seconds later she is 12 m off
##   HB12 his spring ends at her, outside her body, also while her rider may not be touched (a truce, just come in)
##   HBP  planted: a jaw that passes over her back or a yard before her nose has nothing
##   godot --headless --path game --script res://mounts/tests/test_horse_bitten.gd

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"

var lv: LivingValley
var vm: ValleyMounts
var ce: ValleyCombatEncounters
var a: RigActor
var hb: HorseBody
var _pass := 0
var _fail := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, cond: bool, what: String) -> void:
	print("  [%s] %s %s" % ["PASS" if cond else "FAIL", id, what])
	_pass += int(cond)
	_fail += int(not cond)


func _ticks(n: int) -> void:
	for _i in n:
		await physics_frame


## The pack whole, at home and not roused; he and she by it.
func _meet(ride: bool) -> void:
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	if vm.is_mounted(0):
		vm.dismount(0, true)
	var pl := ValleyLife.of(lv).provider("places") as ValleyPlaces
	if pl != null:                                 # the pack's rest by day called off, as test_every_foe_hurts does
		pl._rests = ["%d:%d:%d" % [lv.session.get_instance_id(), ValleyPlaces.today(lv), int(ValleyPlaces.hour(lv) * 2.0)], false]
	ce.set_wolves_wary(false)
	ce._wolf_pack_break_off()
	for w: Dictionary in ce._wolves:
		w["hp"] = float(w["max_hp"])
		w["alive"] = true
		w["state"] = "patrol"
		w["aggro"] = false
		w["pos"] = w["home_pos"]
	a.vitals.reset()
	a.vitals.hp = a.vitals.max_hp
	hb.wounds.hp = HorseWounds.most()
	hb.wounds.bad_bites = 0
	hb.stamina = 100.0
	hb.blown = false
	vm._told_hurt.clear()
	var w0: Vector3 = ce._wolves[0]["pos"]
	var at := Vector3(w0.x + 6.0, 0.0, w0.z - 2.0)
	at.y = lv.world.ground_y_at(at.x, at.z) + 0.1
	hb.mode = &"idle"
	hb.place(at + (Vector3(1.5, 0.0, 0.0) if ride else Vector3(60.0, 0.0, 0.0)), 0.0)
	lv.world.teleport_player(a, at)
	await _ticks(20)
	if ride:
		for i in 300:                                  # (a bite just had leaves him reeling a moment)
			if bool(vm.can_mount(0)["ok"]):
				break
			ce._wolf_pack_break_off()
			await physics_frame
		var r := vm.mount(0)
		if not bool(r["ok"]):
			print("    not mounted: ", r)
		await _ticks(70)


## [where, which way, how far]: the longest straight she could run within 60 m of the pack's home.
func _open_run() -> Array:
	var home: Vector3 = ce._wolves[0]["home_pos"]
	var out: Array = [a.global_position, Vector3.FORWARD, 0.0]
	for k in 36:
		var p := home + Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 12.0) * (20.0 + 20.0 * float(k / 12))
		p.y = lv.world.ground_y_at(p.x, p.z)
		for i in 12:
			var d := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 12.0)
			if hb.refuses_at(p, atan2(d.x, d.z)):
				continue
			var m := hb.clear_run(p, d, 110.0)
			if m > float(out[2]):
				out = [p, d, m]
	return out


## He steers as a rider does: away from them, round what stands in the way.
func _steer(away: float) -> void:
	for off: float in [0.0, 0.3, -0.3, 0.6, -0.6, 0.9, -0.9, 1.3, -1.3, 1.8, -1.8, 2.4, -2.4]:
		var d := Vector3(sin(away + off), 0.0, cos(away + off))
		var free := true
		for k in 6:
			var p := hb.global_position + d * (2.0 * k)
			free = free and hb._blocked_along(d, 1.0, Vector3(p.x, lv.world.ground_y_at(p.x, p.z), p.z)) == &""
		if free:
			lv.player_ctrl.cam_yaw = away + off + PI
			return


## How far a wolf's middle is from the line of her back, seen from above (m).
func _off_her(p: Vector3) -> float:
	var q := hb.global_transform.affine_inverse() * p
	return Vector2(q.x, q.z - clampf(q.z, -0.75, 0.62)).length()


func _pack_dist() -> float:
	var out := INF
	for w: Dictionary in ce._wolves:
		out = minf(out, (w["pos"] as Vector3).distance_to(a.global_position))
	return out


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	lv = (ResourceLoader.load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	var tmp := OS.get_user_data_dir().path_join("horse_bitten_tmp")
	lv.valley_seed = 11
	lv.autosave_root = tmp.path_join("saves")
	lv.prefs_dir = tmp.path_join("prefs")
	lv.enable_autosave = false
	root.add_child(lv)
	await _ticks(20)
	a = lv.player_actor
	ce = lv.combat_encounters
	vm = ValleyMounts.of(lv)
	vm.grant_horse(0, "bramble", "earned")
	vm.saddle_horse(0)
	hb = vm.body(0)
	await _ticks(10)
	var bites: Array[float] = []
	vm.horse_bitten.connect(func(_s: int, _h: String, lost: float) -> void: bites.append(lost))
	var on_him := [0]
	a.hit_taken.connect(func(_i: Dictionary) -> void: on_him[0] += 1)
	var thrown := [0]
	vm.thrown.connect(func(_s: int, _h: String) -> void: thrown[0] += 1)

	await _meet(false)
	for i in 1500:
		await physics_frame
		if int(on_him[0]) >= 2:
			break
	_ok("HB1", int(on_him[0]) >= 1 and bites.is_empty(), "on foot: %d blows on him, %d on her" % [on_him[0], bites.size()])

	await _meet(true)
	on_him[0] = 0
	bites.clear()
	var first := -1.0
	var shied := 0.0
	var yaw := hb.heading
	var deepest := INF
	for i in 1500:
		await physics_frame
		for w: Dictionary in ce._wolves:
			if String(w["state"]) == "active":
				deepest = minf(deepest, _off_her(w["pos"]))
		if first < 0.0 and not bites.is_empty():
			first = float(i) / 60.0
			_ok("HB2", vm.last_toast == MountData.prompt("bitten"), "he is told: \"%s\"" % vm.last_toast)
		shied = maxf(shied, absf(angle_difference(yaw, hb.heading)))
		if int(thrown[0]) > 0:
			break
	_ok("HB2", first >= 0.0 and first < 25.0 and int(on_him[0]) == 0, "in the saddle: she is bitten after %.1f s, %d times in all (%.0f of %.0f left), he %d times" % [first, bites.size(), hb.wounds.hp, HorseWounds.most(), on_him[0]])
	_ok("HB2", shied > 0.02 and hb.wounds.pace() < 1.0, "she shies %.0f degrees and has %.0f %% of her pace" % [rad_to_deg(shied), hb.wounds.pace() * 100.0])

	_ok("HB12", is_finite(deepest) and deepest > 0.75, "springing at her no wolf's middle comes nearer to the line of her back than %.2f m (his nose is 0.92 m before it)" % deepest)
	var i3 := 0
	while int(thrown[0]) == 0 and i3 < 3600:
		await physics_frame
		i3 += 1
	var said := vm.last_toast
	var from := hb.global_position
	await _ticks(360)
	_ok("HB3", int(thrown[0]) == 1 and not vm.is_mounted(0) and said == MountData.prompt("threw") and a.vitals.hp >= 1.0 and hb.wounds.hp >= 0.0,
		"after %d bites she throws him: \"%s\", he has %.0f, she %.0f" % [bites.size(), said, a.vitals.hp, hb.wounds.hp])
	_ok("HB3", hb.global_position.distance_to(from) > 8.0, "she has run %.1f m in 6 s" % hb.global_position.distance_to(from))

	await _meet(false)
	hb.wounds.hp = 0.0
	hb.place(a.global_position + Vector3(1.3, 0.0, 0.0), 0.0)
	var no := vm.can_mount(0)
	var prompt := vm.prompt_for(0)
	vm.try_interact(0)
	hb.wounds.rest(240.0, false)
	_ok("HB4", String(no["error"]) == "hurt" and vm.last_toast == MountData.prompt("spent") and bool(vm.can_mount(0)["ok"]), "\"%s\": \"%s\"; four hours later %s" % [prompt, vm.last_toast, vm.can_mount(0)])

	for left: float in [1.0, 0.01]:                    # sound, and with next to nothing left
		await _meet(true)
		bites.clear()
		for i in 600:                                    # until they are after him
			await physics_frame
			if ce._wolves.any(func(w: Dictionary) -> bool: return bool(w["aggro"]) and String(w["state"]) == "circle"):
				break
		hb.wounds.hp = HorseWounds.most() * left
		var bitten0 := bites.size()
		# (from the edge of the wood, with open ground before her: round boles she finds by herself is motion's row)
		var run := _open_run()
		var flee := atan2((run[1] as Vector3).x, (run[1] as Vector3).z)
		hb.place(run[0], flee)
		print("    %.0f m of open ground before her" % float(run[2]))
		for k in ce._wolves.size():
			var wp: Vector3 = (run[0] as Vector3) - (run[1] as Vector3) * 6.0 + (run[1] as Vector3).cross(Vector3.UP) * (float(k) - 1.0) * 2.0
			ce._wolves[k]["pos"] = Vector3(wp.x, lv.world.ground_y_at(wp.x, wp.z), wp.z)
		hb.refusals.clear()
		Input.action_press(&"move_forward")
		Input.action_press(&"sprint")
		var start := a.global_position
		var fastest := 0.0
		for i in 720:
			if i % 6 == 0:
				_steer(flee)
			await physics_frame
			fastest = maxf(fastest, hb.speed)
		Input.action_release(&"move_forward")
		Input.action_release(&"sprint")
		var wolf := float(ce._brain.pack("deepwood").get("chase_speed_mps", 5.4))
		_ok("HB5", vm.is_mounted(0) and bites.size() - bitten0 <= 1 and _pack_dist() > 20.0 and fastest > wolf + 1.0,
			"with %.0f %% of her strength, twelve seconds at a gallop: %.1f m/s (a wolf %.1f), %.0f m on, the nearest wolf %.0f m behind, %d bites, she refused %s" % [left * 100.0, fastest, wolf, a.global_position.distance_to(start), _pack_dist(), bites.size() - bitten0, hb.refusals])
	await _meet(true)
	var shown: Array[StringName] = []
	for left: float in [1.0, 0.5, 0.2]:
		hb.wounds.hp = HorseWounds.most() * left
		shown.append(vm.ridden_hurt(0))
	vm.dismount(0, true)
	shown.append(vm.ridden_hurt(0))
	_ok("HB9", shown == ([&"", &"hurt", &"badly", &""] as Array[StringName]), "what the HUD may show: sound, hurt, badly, on foot: %s" % [shown])

	await _meet(false)
	var sound := vm.capture_slot(0)
	hb.wounds.hp = HorseWounds.most() - 41.5
	var hurt := vm.capture_slot(0)
	hb.wounds.hp = HorseWounds.most()
	vm.apply_restored(0, JSON.parse_string(JSON.stringify(hurt)))
	hb = vm.body(0)
	var back := hb.wounds.hp
	_ok("HB6", not str(sound).contains("wounds") and ValleyMountSave.validate(hurt) == "" and absf(back - (HorseWounds.most() - 41.5)) < 0.06, "she comes back with %.1f of %.0f" % [back, HorseWounds.most()])

	vm.saddle_horse(0)
	hb.place(vm.stable_anchor() + Vector3(-4.5, 0.0, 9.25), 0.0)
	var surf: ValleySurfaces = lv.session.surfaces
	surf.credit_coin(0, 100 - surf.coin_of(0))
	var cp := hb.wounds.dressing_cp()
	var d := vm.dress_wounds(0)
	_ok("HB7", bool(d["ok"]) and surf.coin_of(0) == 100 - cp and hb.wounds.share() >= 1.0, "dressed for %d copper" % cp)
	hb.wounds.hp = 0.0
	hb.mode = &"stabled"
	hb.wounds.rest(480.0, true)
	_ok("HB7", hb.wounds.share() >= 1.0, "eight hours in the stall: %.0f %%" % (hb.wounds.share() * 100.0))

	await _meet(true)
	lv.world.ensure_dungeon(0)
	var best: DungeonBestiary = null
	for e: Dictionary in lv.world.region.design.entrances:
		var st: Variant = lv.world.site_dungeon_slot(int(e["slot"]), 0)
		if st != null and lv.world.site_dungeons.state(int(e["slot"])).get("bestiary") is DungeonBestiary:
			best = lv.world.site_dungeons.state(int(e["slot"])).bestiary
			if not best.occupants.is_empty():
				break
	var rec: Dictionary = best.occupants[0]
	var got: Array[String] = []
	for tall: float in [0.8, 2.6]:
		var hp0 := a.vitals.hp
		var her := hb.wounds.hp
		rec["height_m"] = tall
		rec["lunging"] = false
		rec.cell = best.world_to_cell(a.global_position + Vector3(0.9, 0.0, 0.0))
		best._blow(rec, a, 12.0)
		got.append("%s" % ("him" if a.vitals.hp < hp0 else "her" if hb.wounds.hp < her else "nobody"))
	_ok("HB8", got == (["her", "him"] as Array[String]), "0.8 m tall has %s, 2.6 m tall has %s" % got)

	var w := {"alive": true, "state": "active", "state_t": 0.12, "active_sec": 0.36, "leap": true, "lunge_path": 4.0, "lunge_left": 2.0}
	var has := (CreatureLibrary.spec_of("wolf")["clips"] as Dictionary).has("leap")
	var clip := String(BeastDraw.clip_for("wolf", w, 1.0)[0])
	var up := ce._wolf_jaw_up(w)
	w["leap"] = false
	_ok("HB10", clip == ("leap" if has else "lunge") and up > 0.35 and ce._wolf_jaw_up(w) == 0.0 and String(BeastDraw.clip_for("wolf", w, 1.0)[0]) == "lunge",
		"at a rider the wolf springs with its %s, the jaw %.2f m higher; at a man on foot with its lunge, low" % ["own clip" if has else "whole body (no clip here yet)", up])
	var mid := hb.global_position
	var over := [mid + Vector3(-0.4, 1.9, -0.5), mid + Vector3(0.1, 1.9, -0.5)]
	var ahead := [mid + hb.forward() * 2.6 + Vector3.UP * 0.6, mid + hb.forward() * 2.3 + Vector3.UP * 0.6]
	var side := [mid + Vector3(-0.9, 1.1, 0.0), mid + Vector3(-0.4, 1.1, 0.0)]
	_ok("HBP", not hb.wounds.met(over, over, 0.16).is_finite() and not hb.wounds.met(ahead, ahead, 0.16).is_finite() and hb.wounds.met(side, side, 0.16).is_finite(), "over her and before her: nothing; at her flank: her")
	# the same spring by itself, with him in her saddle: she is bitten, or he only comes up against her
	await _meet(true)
	_ok("HB12", a.carrier == hb, "he sits on her")
	for spared: bool in [true, false]:
		var bs := BeastStriker.new()
		bs.begin({"id": "lunge", "windup_s": 0.6, "active_s": 0.3, "damage": 10.0})
		while bs.state() != ActionFSM.State.ACTIVE:
			bs.tick(1.0 / 60.0)
		var across := Vector3(hb.forward().z, 0.0, -hb.forward().x)
		var hp1 := hb.wounds.hp
		var ends := -1.0
		for k in 20:
			var wp := hb.global_position + across * (2.2 - 0.11 * k) + Vector3.UP * 0.55
			var got1 := bs.sweep(wp, atan2(-across.x, -across.z), [a], {a: true} if spared else {}, "wolf", null)
			if not got1.is_empty():
				ends = 2.2 - 0.11 * k
				_ok("HB12", String((got1[0] as Dictionary)["result"]) == ("mount_spared" if spared else "mount"), "%s: %s" % ["spared" if spared else "not spared", (got1[0] as Dictionary)["result"]])
				break
		_ok("HB12", ends > 0.75 and (hb.wounds.hp < hp1) == not spared, "%s, his spring ends %.2f m from her middle, she lost %.0f" % ["spared" if spared else "not spared", ends, hp1 - hb.wounds.hp])
	# she is gone after the throw, wherever it was: in the open, a fence before her nose, a corner of two
	for place: String in ["open", "a fence at her nose", "a corner"]:
		await _meet(true)
		await _ticks(30)
		var f := hb.forward()
		var beside := Vector3(f.z, 0.0, -f.x)
		var body := StaticBody3D.new()
		body.collision_layer = 1
		for wall: Array in ([] if place == "open" else [[f * 2.3, 12.0]] if place != "a corner" else [[f * 2.3, 12.0], [beside * 1.6, 8.0]]):
			var cs := CollisionShape3D.new()
			var bx := BoxShape3D.new()
			bx.size = Vector3(float(wall[1]), 3.0, 0.3)
			cs.shape = bx
			var at: Vector3 = wall[0]
			cs.transform = Transform3D(Basis(Vector3.UP, atan2(at.x, at.z)), hb.global_position + at)
			body.add_child(cs)
		root.add_child(body)
		await _ticks(2)
		var was := hb.global_position
		vm._throw_rider(0, hb, f)
		await _ticks(150)
		var gone := Vector2(hb.global_position.x - was.x, hb.global_position.z - was.z).length()
		_ok("HB11", gone >= 12.0, "thrown, %s: two and a half seconds later she is %.1f m off, at %.1f m/s, turned by %.1f rad" % [place, gone, hb.speed, absf(angle_difference(atan2(f.x, f.z), hb.heading))])
		body.queue_free()
	print("SUMMARY: %d passed, %d failed" % [_pass, _fail])
	lv.prepare_for_teardown()
	lv.queue_free()
	await _ticks(4)
	quit(_fail)
