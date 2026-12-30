extends "res://tests/qa/pt10/pu_saves.gd"
## QA AUDIT_13, the repair join: what the lead's order of 29 December, 20:55 UTC, names, one part a run, by keys. part=
##   stable  her at Harrow's Stable, from eight sides, he looks at her and presses E: in the saddle, or what else?
##   stairs  every house on piles of the nearest place that has them: W up its steps to the door, S-ways down again (HARNESS: set down before it)
##   cast    the staff in hand: 5, 6, 7 and Tab, then G and the left button; bare hands and G; the sword and G; after a refusal, again
##   bench   the bench: the page of crafting, what is pressed there, and what comes of it; the smithy's forge by E
##   door    out of the Flagon; E pressed all the while the card is up; then E at the door as a man does: does it take him in?
##   death   two highwaymen (HARNESS: set there), the fight, a killing seen from near: every joint's worst height over the ground as he lies
## out=<dir>: pictures (needs a window; llvmpipe / NOT GPU-verified). seed=N
var what := ""
var outd := ""
var pics := 0


func o_(t: String) -> void:
	print("[%s] %s | %s | %s" % [what, p.clock_str(), p.place(), t])


func shot(n: String) -> void:
	if outd == "" or DisplayServer.get_name() == "headless":
		return
	for _i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	pics += 1
	root.get_texture().get_image().save_jpg(outd.path_join("%s_%02d_%s.jpg" % [what, pics, n]), 0.85)


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("part="):
			what = s.trim_prefix("part=")
		elif s.begins_with("out="):
			outd = s.trim_prefix("out=")
	p = PT.new(self, "pz_" + what)
	var guided := Array(OS.get_cmdline_user_args()).has("way=guided")
	if not await p.boot_clicks("" if guided else "sandbox", 1):
		quit(1)
		return
	await p.idle(3.0)
	await p.key("ENTER")
	await p.idle(1.0)
	await p.close_all()
	if not guided:
		ValleyOrientation.pass_minutes(p.v, int(fposmod(10.0 - float(p.v.atmosphere_rig.get_hour()), 24.0) * 60.0))      # HARNESS: ten in the morning
	await p.idle(2.0)
	await p.close_all()
	w = p.v.world
	await call(StringName("do_" + what))
	print("[%s] errors %d %s" % [what, p.trap.count, str(p.trap.lines).left(1500)])
	print("[%s] DONE" % what)
	quit(0)


# ------------------------------------------------------------------ the stable
func do_stable() -> void:
	var m := ValleyMounts.of(p.v)
	m.grant_horse(0, "bramble", "earned")                     # HARNESS: hers to ride
	m.saddle_horse(0)
	await p.idle(1.0)
	var ok := 0
	for k in 8:
		var hb := m.body(0)
		var a := p.v.player_actor
		var deg := k * 45.0
		var from := hb.global_position + hb.forward().rotated(Vector3.UP, deg_to_rad(deg)) * 3.2
		await p.teleport(from)
		var there := Vector2(a.global_position.x - from.x, a.global_position.z - from.z).length()
		var left := await p.walk_keys(hb.global_position, 1.35, 5.0)
		p.look_at(hb.global_position)
		await p.idle(0.6)
		var pr := p.hud_prompt()
		var md := Vector2(m.master_pos.x - a.global_position.x, m.master_pos.z - a.global_position.z).length()
		var row := "she %.0f deg off his look; Maud %.1f m, %.0f deg off; rail %.1f m; reach %.2f; own target %s; can_mount %s" % [ValleyMounts._look_off(a, hb.global_position), md, ValleyMounts._look_off(a, m.master_pos), Vector2(m.stable_anchor().x - a.global_position.x, m.stable_anchor().z - a.global_position.z).length(), ValleyMounts._reach(a.global_position, hb), str(m.interact_target(0)), str(m.can_mount(0))]
		var d := a.global_position.distance_to(hb.global_position)
		await p.key("E")
		await p.idle(3.5)
		var up := m.is_mounted(0)
		ok += int(up)
		o_("  " + row)
		o_("from %d deg (0 her head, 90 her left) set %.1f m off the wish, walked to %.2f m (%.2f): prompt '%s' -> %s%s" % [deg, there, d, left, pr, "IN THE SADDLE" if up else "NOT", "" if up else "; panel '%s', card %s, toasts %s" % [p.panel(), p.card_text().left(160), str(p.toasts.slice(-2).map(func(x: Dictionary) -> String: return String(x.text)))]])
		if up:
			var h0 := hb.global_position
			var far := 0.0
			for turn: float in [0.0, 90.0, 180.0, 270.0]:
				p.look_at(h0 + hb.forward().rotated(Vector3.UP, deg_to_rad(turn)) * 9.0)
				p.raw_key(KEY_W, true)
				await p.idle(2.5)
				p.raw_key(KEY_W, false)
				far = maxf(far, h0.distance_to(hb.global_position))
				if far > 2.0:
					break
			o_("   she goes %.1f m by W, his seat %s" % [far, m.is_mounted(0)])
			await p.key("E")
			await p.idle(2.5)
			o_("   E again: mounted %s, he stands %.2f m from her, on the floor %s" % [m.is_mounted(0), a.global_position.distance_to(hb.global_position), a.is_on_floor()])
			if m.is_mounted(0):
				await p.close_all()
				m.dismount(0, true)
				await p.idle(1.0)
			m.stall_again(0, "bramble")                          # HARNESS: back to her place, saddled
			await p.idle(0.5)
			m.saddle_horse(0)
			await p.idle(0.5)
		else:
			await p.close_all()
	o_("%d of 8 sides put him in the saddle at the first press" % ok)


# ------------------------------------------------------------------ the stairs of houses on piles
func do_stairs() -> void:
	var dz: RegionDesign = w.region.design
	var all: Array = []
	var kit: Object = w.region.get(&"sites_kit")
	for rec: Dictionary in dz.settlement_recs:
		var types := {}
		for st: Dictionary in dz.sites:
			if String(st.get("settlement", "")) == String(rec["id"]):
				for q: Dictionary in st.get("parts", []):
					types[String(q["type"])] = int(types.get(String(q["type"]), 0)) + 1
		o_("%s: %s" % [rec["id"], str(types).left(900)])
		if OS.get_cmdline_user_args().has("only=list"):
			continue
		var c: Vector2 = rec["pos"]
		await down(Vector3(c.x, w.ground_y_at(c.x, c.y) + 0.1, c.y))          # (HARNESS: there, so that its houses are grown and their doors known)
		await p.idle(6.0)
		for dr: Dictionary in SettlementDoors.doors_of(dz, rec, kit):
			var rise := float(dr["floor_y"]) - float(dr["ground_y"])
			if rise > 0.5:
				all.append([rise, dr, String(rec["id"])])
	var by := {}
	for r: Array in all:
		by[r[2]] = int(by.get(r[2], 0)) + 1
	o_("%d doors stand over steps of more than half a metre: %s" % [all.size(), str(by)])
	var done := {}
	var n := 0
	var bad := 0
	for r: Array in all:
		if int(done.get(r[2], 0)) >= 3 or n >= 12:
			continue
		done[r[2]] = int(done.get(r[2], 0)) + 1
		n += 1
		var dr: Dictionary = r[1]
		var od: Vector3 = dr["out_dir"]
		var foot: Vector3 = Vector3(dr["outside"]) + od * 1.2
		await down(Vector3(foot.x, w.ground_y_at(foot.x, foot.z) + 0.1, foot.z))
		var a := p.v.player_actor
		var y0 := a.global_position.y
		var t := Time.get_ticks_msec()
		var th: Vector3 = dr["threshold"]
		var left := await p.walk_keys(th, 0.35, 12.0)
		var y1 := a.global_position.y
		await shot("stairs_up")
		var secs := (Time.get_ticks_msec() - t) / 1000.0
		var pr := p.hud_prompt()
		var up := absf(y1 - float(dr["floor_y"])) < 0.35
		var left2 := await p.walk_keys(foot, 0.5, 12.0)
		var dn := absf(a.global_position.y - y0) < 0.6 and left2 < 1.0
		bad += int(not up or not dn)
		o_("%s %s, %.2f m up: %s (y %.2f of %.2f, %.2f m short, %.1f s, prompt '%s'); down %s (%.2f m short)%s" % [r[2], dr["id"], r[0], "UP" if up else "NOT UP", y1 - y0, float(dr["floor_y"]) - y0, left, secs, pr, "yes" if dn else "NO", left2, "" if up and dn else "  <<<<< " + p._what_blocks(th)])
	o_("%d of %d not walked" % [bad, n])


# ------------------------------------------------------------------ casting
func inhand() -> String:
	var a := p.v.player_actor
	return String(a.weapon.get_meta(&"archetype", "?")) if a.weapon != null else "nothing"


func do_cast() -> void:
	p.v.valley_gear.lend_practice_arms("Ser Aldric", "staff")          # HARNESS
	await p.teleport(Vector3(60.0, 0, 70.0))
	await p.idle(1.0)
	var sp: ValleySpellCaster = p.v._valley_spells()
	var said: Array = []
	sp.cast_submitted.connect(func(_s: int, r: Dictionary) -> void: said.append("%s %s%s" % [r.get("spell", "?"), "ok" if bool(r.get("ok", false)) else "REFUSED", (": " + String(r.get("why", ""))) if String(r.get("why", "")) != "" else ""]))
	sp.cast_refused.connect(func(_s: int, s2: String, why: String) -> void: said.append("%s refused: %s" % [s2, why]))
	var gear: PlayerGear = p.v.valley_gear.gear
	var cells := {}
	for c in range(1, 10):
		var q: Dictionary = gear.quick(c)
		if not q.is_empty():
			cells[c] = "%s %s" % [q.get("kind", "?"), q.get("name", q.get("item_id", "?"))]
	o_("his quick bar: %s" % str(cells))
	for hand_: String in ["staff", "bare", "sword"]:
		if hand_ == "bare":                                          # as a player: Q once more on the same, or the pack's "Put away"
			await p.key("I")
			await p.idle(1.0)
			for x: Button in root.find_children("*", "Button", true, false):
				if x.is_visible_in_tree() and not x.disabled and x.text.begins_with("Put away"):
					x.pressed.emit()
					break
			await p.idle(0.5)
			await p.close_all()
			await p.idle(0.8)
		else:
			for _q in 8:
				if inhand().contains("staff") == (hand_ == "staff") and inhand() != "nothing":
					break
				await p.key("Q")
				await p.idle(1.0)
		o_("HAND %s: in hand %s, by the bar %s" % [hand_, inhand(), p.v._active_archetype()])
		for c: int in [5, 6, 7, 8, 9]:
			cells[c] = str(gear.quick(c)).left(70)
			p.raw_key(KEY_0 + c, true)
			await p.frames(3)
			p.raw_key(KEY_0 + c, false)
			await p.idle(0.7)
			var bits: Array = []
			for how: String in ["G", "LMB"]:
				if how == "LMB" and hand_ == "sword":
					continue
				said.clear()
				var a := p.v.player_actor
				await aim(a.global_position + Vector3(6.0, -0.3, 0))
				var n0 := p.toasts.size()
				var will0 := float(sp.will_of(int(a.actor_id)).cur)
				if how == "G":
					p.raw_key(KEY_G, true)
				else:
					p.mouse(MOUSE_BUTTON_LEFT, true)
				await p.idle(0.7 if how == "LMB" else 0.2)
				if how == "G":
					p.raw_key(KEY_G, false)
				else:
					p.mouse(MOUSE_BUTTON_LEFT, false)
				await p.idle(1.6)
				bits.append("%s: %s, will %.0f->%.0f, told %s" % [how, str(said), will0, float(sp.will_of(int(a.actor_id)).cur), str(p.toasts.slice(n0).map(func(x: Dictionary) -> String: return String(x.text).left(90)))])
				await p.idle(4.0)
			o_("   key %d (%s): ready '%s', in hand %s; %s" % [c, cells[c], sp.element_of(0), inhand(), " || ".join(bits)])
			await p.close_all()
	# spent to the last: ten casts at once, a wait, and again
	for _q in 8:
		if inhand().contains("staff"):
			break
		await p.key("Q")
		await p.idle(1.0)
	said.clear()
	for _k in 14:
		await p.key("G")
		await p.idle(0.7)
	o_("fourteen casts one after another: %s" % str(said))
	await p.idle(12.0)
	said.clear()
	await p.key("G")
	await p.idle(1.5)
	o_("after a rest of 12 s: %s" % str(said))


# ------------------------------------------------------------------ the bench
func all_buttons() -> Array:
	var out: Array = []
	for x: Node in root.find_children("*", "Button", true, false):
		if (x as Button).is_visible_in_tree():
			out.append(x)
	return out


func do_bench() -> void:
	for turn in 2:
		if turn == 0:
			o_("the page by its key, wherever he stands")
			await p.key("APOSTROPHE")
		else:
			await p.teleport(Vector3(0, 0, 0))
			var best := INF
			var at := Vector3.INF
			for st: Variant in p.v.activity_stations.get_children():
				o_("station %s" % str(st.name))
			break
		await p.idle(1.5)
		o_("panel '%s'; the screen: %s" % [p.panel(), p.screen_text(2500)])
		o_("buttons: %s" % str(all_buttons().map(func(b: Button) -> String: return "%s%s" % [b.text if b.text != "" else "<%s>" % b.name, "(off)" if b.disabled else ""])).left(2500))
		await shot("bench")
		var it0 := p.items()
		for b: Button in all_buttons():
			if is_instance_valid(b) and not b.disabled and ["Forge", "Make", "Craft", "Brew", "Cook", "Start", "Work"].any(func(q: String) -> bool: return b.text.begins_with(q)) and not b.text.contains("Crafting"):
				var tx := b.text
				b.pressed.emit()
				await p.idle(1.0)
				o_("pressed '%s': items %s; toasts %s" % [tx, p._dict_diff(it0, p.items()), str(p.toasts.slice(-3).map(func(x: Dictionary) -> String: return String(x.text)))])
				break
		await p.close_all()
	var a := p.v.player_actor
	var f0 := a.global_position
	await p.walk_keys(f0 + Vector3(5, 0, 0), 1.0, 5.0)
	o_("after the page he walks %.1f m" % f0.distance_to(a.global_position))


# ------------------------------------------------------------------ the Flagon's door under the loading card
func do_door() -> void:
	var la: RealmLauncher = p.j.launcher
	var tries: Array = []
	for round_ in 3:
		var e := FlagonDoor.of(p.v).entry()
		await p.teleport((e["door"] as Vector3) + (e["out_dir"] as Vector3) * 1.3)
		p.look_at(e["door"])
		await p.idle(0.8)
		o_("round %d, at the door: '%s'" % [round_, p.hud_prompt()])
		await p.key("E")
		var t := Time.get_ticks_msec()
		var spam := 0
		while Time.get_ticks_msec() - t < 90000 and (la.active_scene_id != "inn" or la.is_veiled() or la.active_world == null):
			if round_ > 0:                                                  # E all the while
				p.raw_key(KEY_E, true)
				await process_frame
				p.raw_key(KEY_E, false)
				spam += 1
			await process_frame
		if la.active_scene_id != "inn":
			o_("round %d: THE DOOR IS DEAD (E did not take him in within 90 s; card '%s')" % [round_, p.panel()])
			tries.append(false)
			return
		var sc: Node = la.active_world
		for _i in 60:
			await process_frame
		var pc: PlayerController = sc.pc
		print("[door] in the room, E pressed %d times under the card; input %s, talk %s" % [spam, pc.input_enabled, sc.panel.visible])
		if sc.panel.visible:
			for _e in 3:
				await key_("ESC")
		# out by the door: he stands before it already (he has just come in): E toward the way out
		var a: RigActor = pc.actor
		var pr := ""
		p.raw_key(KEY_W, true)
		t = Time.get_ticks_msec()
		while Time.get_ticks_msec() - t < 9000:
			var to: Vector3 = sc.bubble.spawn_at - a.global_position
			pc.cam_yaw = atan2(-to.x, -to.z)
			await physics_frame
			if Vector2(to.x, to.z).length() < 0.5:
				break
		p.raw_key(KEY_W, false)
		for _q in 16:
			pc.cam_yaw += TAU / 16.0
			for _i in 15:
				await process_frame
			pr = String(sc.hud.prompt_text())
			if pr.containsn("step out") or pr.containsn("leave") or pr.containsn("outside") or pr.containsn("square") or pr.containsn("go out"):
				break
		print("[door] the words at the way out: '%s'" % pr)
		p.raw_key(KEY_E, true)
		await physics_frame
		await physics_frame
		p.raw_key(KEY_E, false)
		var up := false
		for _i in 60:
			await process_frame
			if la.is_veiled() or la.active_scene_id != "inn":
				up = true
				break
		if not up:
			print("[door] HARNESS lets him out (he stands %.1f m from where he came in)" % a.global_position.distance_to(sc.bubble.spawn_at))
			la.leave_interior_veiled({})
		t = Time.get_ticks_msec()
		spam = 0
		var there := 0
		var under := 0
		while Time.get_ticks_msec() - t < 120000 and (there < 90 or la.is_veiled()):          # the impatient man: E all the while, and 90 frames after
			if la.active_world is LivingValley and (la.active_world as LivingValley)._ready_done and la.active_scene_id != "inn":
				there += 1
				var lv := la.active_world as LivingValley
				if there == 1:                                        # HARNESS: he stands at the door again already while the card is up
					var e2 := FlagonDoor.of(lv).entry()
					var q2: Vector3 = (e2["door"] as Vector3) + (e2["out_dir"] as Vector3) * 1.3
					lv.world.teleport_player(lv.player_actor, Vector3(q2.x, lv.world.ground_y_at(q2.x, q2.z) + 0.1, q2.z))
					lv.player_ctrl.cam_yaw = atan2((e2["out_dir"] as Vector3).x, (e2["out_dir"] as Vector3).z)
				if la.is_veiled():
					under += 1
			p.raw_key(KEY_E, true)
			await process_frame
			p.raw_key(KEY_E, false)
			await process_frame
			spam += 1
			if there > 0 and la.active_scene_id == "inn":
				break
		print("[door] after %d ms and %d presses of E, %d of them at the door under the card: now in '%s', veiled %s" % [Time.get_ticks_msec() - t, spam, under, la.active_scene_id, la.is_veiled()])
		for _i in 120:
			await process_frame
		if la.active_world is LivingValley:
			p.v = la.active_world as LivingValley
			await p.idle(2.0)
			o_("outside again; '%s', panel '%s', input %s, _entering %s" % [p.hud_prompt(), p.panel(), p.v.player_ctrl.input_enabled, FlagonDoor.of(p.v).get(&"_entering")])
			var f0 := p.v.player_actor.global_position
			await p.close_all()
			tries.append(true)
		else:
			print("[door] a press under the card took him in again (scene %s)" % la.active_scene_id)
			break
	print("[door] %s" % str(tries))


func key_(k: String) -> void:
	for on: bool in [true, false]:
		p.raw_key(int(PT.KEYS[k]), on)
		for _i in 3:
			await process_frame
	for _i in 20:
		await process_frame


# ------------------------------------------------------------------ a death from near
func do_death() -> void:
	var r := road_out()
	var i := int(r.size() * 0.4)
	await down(ground(r[i]))
	p.v.valley_gear.lend_practice_arms("Ser Aldric")                    # HARNESS
	var we := ValleyLife.of(p.v).provider("wild") as WildEncounters
	var at2 := ground(r[i + 4])
	we.stand_at(p.v, "highwaymen", {}, at2, 2)                       # HARNESS
	await p.idle(1.0)
	await p.go(at2, 2.0)
	await p.key("E")
	await p.idle(0.8)
	o_("the card: %s %s" % [p.card_text().left(200), str(p.card_ids())])
	if p.card_ids().has("fight"):
		await p.press_card("fight")
	await p.idle(0.6)
	await p.close_all()
	var watch := {}
	var a := p.v.player_actor
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 90000 and not a.is_down():
		a.vitals.hp = a.vitals.max_hp                                     # HARNESS: he lives to see it
		var f := p.nearest_foe(20.0)
		if f.is_empty():
			break
		if a.global_position.distance_to(f["pos"]) > 2.0:
			await p.walk_keys(f["pos"], 1.7, 3.0)
		p.look_at(f["pos"])
		p.mouse(MOUSE_BUTTON_LEFT, true)
		for _q in 6:
			await physics_frame
		p.mouse(MOUSE_BUTTON_LEFT, false)
		for _q in 26:
			await physics_frame
			for x: Node in p.v.find_children("*", "RigActor", true, false):
				var ra := x as RigActor
				if ra != a and (ra.is_down() or ra.dead) and not watch.has(ra) and ra.global_position.distance_to(a.global_position) < 8.0:
					watch[ra] = Engine.get_physics_frames()
					await fall_of(ra)
	o_("over; %d fell" % watch.size())


func fall_of(ra: RigActor) -> void:
	var rows: Array = []
	var g := ra.global_position.y
	for k in 180:
		await physics_frame
		if not is_instance_valid(ra):
			break
		if k % 12 == 0:
			rows.append("%.1fs air %.2f dead %s %s" % [k / 60.0, ra.anim.air_w, ra.dead, limbs(ra, g)])
		if k in [10, 30, 60, 170]:
			await shot("death")
	o_("he falls (%s): %s" % [ra.name, " || ".join(rows)])


## Each limb's end over the ground he lies on (m), as drawn.
func limbs(ra: RigActor, g: float) -> String:
	var out: Array = []
	for i in RigParts.BONES.size():
		var n := String(RigParts.BONES[i])
		if ["head", "torso", "hips", "hand_l", "hand_r", "foot_l", "foot_r", "lower_leg_l", "lower_leg_r", "lower_arm_l", "lower_arm_r"].has(n):
			out.append("%s %.2f" % [n, ra.rig._bone_list[i].global_position.y - g])
	return ", ".join(out)


func aim(at: Vector3) -> void:
	var pc := p.v.player_ctrl
	for _i in 6:
		var ray: Dictionary = p.v._player_aim_ray()
		var f: Vector3 = ray.get("dir", ray.get("forward", Vector3.FORWARD))
		var to: Vector3 = at - (ray.get("from", ray.get("origin", pc.cam.global_position)) as Vector3)
		pc.cam_yaw += wrapf(atan2(-to.x, -to.z) - atan2(-f.x, -f.z), -PI, PI)
		pc.cam_pitch += atan2(to.y, Vector2(to.x, to.z).length()) - asin(clampf(f.normalized().y, -1.0, 1.0))
		await p.frames(3)


# ------------------------------------------------------------------ who has called his name, beside the horse (AUDIT_13 row 6)
func do_called() -> void:
	var m := ValleyMounts.of(p.v)
	m.grant_horse(0, "bramble", "earned")                     # HARNESS
	m.saddle_horse(0)
	var hb := m.body(0)
	var a := p.v.player_actor
	await p.teleport(hb.global_position + hb.forward().rotated(Vector3.UP, deg_to_rad(90.0)) * 2.4)
	await p.walk_keys(hb.global_position, 1.35, 4.0)
	var k := KinCaller.of(p.v)
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 90000 and not (k.state == "here" and k.pos.distance_to(a.global_position) < 3.0):
		p.look_at(hb.global_position)
		await p.idle(0.3)
	o_("who calls him: '%s', %.1f m off, after %d s" % [k.state, k.pos.distance_to(a.global_position), (Time.get_ticks_msec() - t) / 1000])
	if k.state != "here":
		return
	var right := 0
	var n := 0
	for deg: float in [90.0, 135.0, 225.0, 270.0, 90.0]:
		await p.teleport(hb.global_position + hb.forward().rotated(Vector3.UP, deg_to_rad(deg)) * 2.4)
		await p.walk_keys(hb.global_position, 1.35, 4.0)
		p.look_at(hb.global_position)
		var t2 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t2 < 9000 and k.pos.distance_to(a.global_position) > 2.6:
			await p.idle(0.3)                                             # she comes after him
		p.look_at(hb.global_position)
		await p.idle(0.8)
		var at_her := p.hud_prompt()
		p.look_at(k.pos)
		await p.idle(0.8)
		var at_caller := p.hud_prompt()
		var ok1 := at_her.containsn("mount")
		var ok2 := at_caller.containsn("called your name")
		n += 2
		right += int(ok1) + int(ok2)
		o_("%d deg: the horse %.1f m, the caller %.1f m (%s). Eyes on the horse: '%s'%s; eyes on the caller: '%s'%s" % [deg, a.global_position.distance_to(hb.global_position), k.pos.distance_to(a.global_position), k.state, at_her, "" if ok1 else " <<<<<", at_caller, "" if ok2 else " <<<<<"])
	p.look_at(hb.global_position)
	await p.idle(0.8)
	await p.key("E")
	await p.idle(3.5)
	o_("the words follow his eyes %d of %d; E with his eyes on the horse: mounted %s, panel '%s'" % [right, n, m.is_mounted(0), p.panel()])
