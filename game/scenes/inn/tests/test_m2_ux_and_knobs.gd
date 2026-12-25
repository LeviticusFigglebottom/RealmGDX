extends SceneTree
## Integration Step 1a automated test: M2 UX bugs (dialogue two-shot framing & pause-menu prompt suppression) and
## validated runtime config overrides (config_overrides / CLI --knob key=val applied before _make_region()).
##
## Run headless:
##   godot --headless --fixed-fps 60 --path game --script res://scenes/inn/tests/test_m2_ux_and_knobs.gd
## Optional CLI knob smoke check:
##   godot --headless --fixed-fps 60 --path game --script res://scenes/inn/tests/test_m2_ux_and_knobs.gd -- \
##     --cli-knob-check --knob magic.fire_spread_rate=2.0 --knob sim.fire_response=none \
##     --knob magic.will_regen=3.0 --knob time.day_length_min=10
## Exit code = number of failed checks (0 = PASS).

const SCENE := "res://scenes/inn/inn_evening.tscn"
const InnT := preload("res://scenes/inn/inn_evening.gd")

var fails := 0
var checks := 0


func _initialize() -> void:
	_go.call_deferred()


func ok(cond: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	if not cond:
		fails += 1
	var suffix := (" " + str(detail)) if str(detail) != "" else ""
	print("  [%s] %s%s" % ["PASS" if cond else "FAIL", what, suffix])


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func _go() -> void:
	AudioServer.set_bus_mute(0, true)
	var args := OS.get_cmdline_user_args()
	if "--cli-knob-check" in args:
		await _test_cli_knob_smoke()
		print("M2 UX AND KNOBS (CLI) %s %d/%d" % ["PASS" if fails == 0 else "FAIL", checks - fails, checks])
		quit(fails)
		return
	await _test_ux_camera_and_pause()
	_test_knob_parsing_and_validation()
	await _test_runtime_knob_overrides()
	print("M2 UX AND KNOBS %s %d/%d" % ["PASS" if fails == 0 else "FAIL", checks - fails, checks])
	quit(fails)


# ------------------------------------------------------------------ U1 & U2: Dialogue camera + Pause menu prompts

func _test_ux_camera_and_pause() -> void:
	print("== U1/U2: dialogue camera framing (Marta) & pause-menu prompt suppression")
	var sc: Node = load(SCENE).instantiate()
	root.add_child(sc)
	await frames(30)
	var b = sc.bubble
	var pc: PlayerController = sc.pc
	var a: RigActor = pc.actor
	var marta: RigActor = b.npcs[b.store.person_by_key(&"marta")]
	var space: PhysicsDirectSpaceState3D = root.get_world_3d().direct_space_state

	# Stand in front of the bar facing Marta (same position as Capture 06) and open dialogue.
	a.global_position = marta.global_position + Vector3(-2.0, 0.1, -0.2)
	a.velocity = Vector3.ZERO
	b.teleported(a)
	await frames(6)
	var to_m := marta.global_position + Vector3(0, 1.3, 0) - (a.global_position + Vector3(0, 1.55, 0))
	pc.cam_yaw = atan2(-to_m.x, -to_m.z)
	pc.cam_pitch = atan2(to_m.y, Vector2(to_m.x, to_m.z).length())
	await frames(6)
	await process_frame

	sc.send(&"dialogue_choice", {"npc": marta.actor_id, "choice": "open"})
	await frames(6)
	await process_frame
	await process_frame

	var dc: Camera3D = sc.dialogue_cam
	var cur := root.get_viewport().get_camera_3d()
	var ph := a.global_position + Vector3(0, 1.45, 0)
	var mh := marta.global_position + Vector3(0, 1.45, 0)
	var q: Dictionary = sc.shot_quality(dc.global_position, ph, mh, a, marta) if dc != null else {}
	var d_marta := dc.global_position.distance_to(mh) if dc != null else 0.0
	var d_player := dc.global_position.distance_to(ph) if dc != null else 0.0

	# Independent sphere clearance probe around the dialogue camera against solid world geometry (layer 1).
	var sph := SphereShape3D.new()
	sph.radius = InnT.TWO_SHOT_CLEARANCE
	var sq := PhysicsShapeQueryParameters3D.new()
	sq.shape = sph
	sq.collision_mask = 1
	sq.transform = Transform3D(Basis(), dc.global_position) if dc != null else Transform3D()
	var cam_clear_world := dc != null and space.intersect_shape(sq, 1).is_empty()

	ok(dc != null and cur == dc, "U1 dialogue opens onto dedicated DialogueCam", dc.name if dc != null else "null")
	ok(d_marta >= 1.9 and d_marta <= 4.0 and d_player >= 1.2,
		"U1 dialogue camera sits at comfortable two-shot distance from Marta and player",
		"d_marta=%.2f m, d_player=%.2f m" % [d_marta, d_player])
	ok(bool(q.get("ok", false)) and not bool(q.get("wall", true)) and cam_clear_world and bool(q.get("wall_clear", false)),
		"U1 dialogue camera passes wall LOS and sphere wall-clearance check (no wall/counter clipping)",
		"wall=%s wall_clear=%s probe=%s" % [q.get("wall"), q.get("wall_clear"), cam_clear_world])
	ok(bool(q.get("in_frame", false)) and float(q.get("head_frac", 1.0)) < InnT.TWO_SHOT_HEAD_FRAC
		and float(q.get("npc_head_frac", 1.0)) < InnT.TWO_SHOT_SPEAKER_HEAD_FRAC
		and float(q.get("face_hidden", 1.0)) <= InnT.TWO_SHOT_FACE_HIDDEN
		and float(q.get("bystander_near", 0.0)) >= InnT.TWO_SHOT_BYSTANDER_MIN
		and float(q.get("bystander_occludes", 1.0)) <= InnT.TWO_SHOT_FACE_HIDDEN
		and not bool(q.get("bystander_ray", true)),
		"U1 Marta and player cleanly framed with no head filling screen and no bystander photobombing",
		"player_head=%.1f%% marta_head=%.1f%% face_hidden=%.1f%% bystander_near=%.2fm occ=%.1f%%" % [
			100.0 * float(q.get("head_frac", 0.0)), 100.0 * float(q.get("npc_head_frac", 0.0)),
			100.0 * float(q.get("face_hidden", 0.0)), float(q.get("bystander_near", 0.0)),
			100.0 * float(q.get("bystander_occludes", 0.0))])
	var prompt: Label = sc.hud.get("_prompt")
	var cross: Control = sc.hud.get("_cross")
	var help: Control = sc.hud.get("_help")
	ok(not prompt.visible and prompt.text == "" and not cross.visible,
		"U1 world prompt and crosshair are hidden during dialogue",
		"prompt.vis=%s cross.vis=%s" % [prompt.visible, cross.visible])

	# Negative control: reverting to the old close offset right in front of Marta's face MUST fail our criteria.
	sc.control_oldclose = true
	var close_xf: Transform3D = sc.two_shot(a, marta)
	var q_close: Dictionary = sc.shot_quality(close_xf.origin, ph, mh, a, marta)
	var d_close := close_xf.origin.distance_to(mh)
	sc.control_oldclose = false
	ok(d_close < 1.0 and not bool(q_close.get("ok", true)) and float(q_close.get("npc_head_frac", 0.0)) > 1.3 * float(q.get("npc_head_frac", 1.0)),      # against the real shot: heads are smaller than when the limit was the measure
		"U1 negative control: old close camera offset fails comfortable two-shot distance & head-size gates",
		"old_close d_marta=%.2f m ok=%s marta_head=%.1f%%" % [d_close, q_close.get("ok"), 100.0 * float(q_close.get("npc_head_frac", 0.0))])

	# Close dialogue and verify immediate camera return (no stale DialogueCam on next frame or pause).
	sc.send(&"dialogue_choice", {"npc": marta.actor_id, "choice": "farewell"})
	await frames(2)
	sc.panel.close()
	await process_frame
	ok(root.get_viewport().get_camera_3d() == pc.cam,
		"U1 closing dialogue immediately restores player camera", root.get_viewport().get_camera_3d().name)

	# U2: Stand cleanly in front of Marta facing her across the bar with active interaction prompt + help + bark.
	a.global_position = marta.global_position + Vector3(-1.8, 0.1, -1.0)
	a.velocity = Vector3.ZERO
	b.teleported(a)
	await frames(4)
	to_m = marta.global_position + Vector3(0, 1.3, 0) - (a.global_position + Vector3(0, 1.55, 0))
	pc.cam_yaw = atan2(-to_m.x, -to_m.z)
	pc.cam_pitch = atan2(to_m.y, Vector2(to_m.x, to_m.z).length())
	await frames(6)
	await process_frame

	help.visible = true
	var bark: Label3D = BarkLabel.spawn(b, marta.global_position + Vector3(0, 1.7, 0), "Ale's fresh tonight.", 10.0, 20, marta.actor_id)
	await process_frame

	var pre_prompt_vis := prompt.visible
	var pre_prompt_txt: String = sc.hud.prompt_text()   # P4: one key cap + words per action; all actions
	var pre_cross_vis := cross.visible
	var pre_help_vis := help.visible
	var pre_bark_vis := bark.visible
	ok(pre_prompt_vis and pre_prompt_txt.contains("Marta") and not pre_prompt_txt.contains("purse")   # lead round seven: the purse only while crouched
		 and pre_cross_vis and pre_help_vis and pre_bark_vis,
		"U2 facing Marta before pause shows interaction prompt, crosshair, help and 3D bark",
		"'%s'" % pre_prompt_txt)

	# Open pause menu: ALL world prompts, crosshair, help overlay and 3D barks must hide cleanly.
	sc.menu.open()
	await process_frame
	var p_prompt_vis := prompt.visible
	var p_prompt_txt := prompt.text
	var p_cross_vis := cross.visible
	var p_help_vis := help.visible
	var p_bark_vis := bark.visible
	# Even if HUD update_from runs while paused (e.g. non-paused multiplayer tick), prompts & reticle stay hidden.
	sc.hud.update_from(a, 0.016)
	var p2_prompt_vis := prompt.visible
	var p2_prompt_txt := prompt.text
	var p2_cross_vis := cross.visible
	var p2_help_vis := help.visible
	ok(sc.menu.visible and paused and not p_prompt_vis and p_prompt_txt == "" and not p_cross_vis and not p_help_vis and not p_bark_vis,
		"U2 opening pause menu hides world prompt, crosshair, help overlay and 3D barks",
		"prompt.vis=%s cross.vis=%s help.vis=%s bark.vis=%s" % [p_prompt_vis, p_cross_vis, p_help_vis, p_bark_vis])
	ok(not p2_prompt_vis and p2_prompt_txt == "" and not p2_cross_vis and not p2_help_vis,
		"U2 HUD update_from while pause_menu.visible keeps prompt, crosshair and help hidden",
		"prompt.vis=%s cross.vis=%s help.vis=%s" % [p2_prompt_vis, p2_cross_vis, p2_help_vis])

	# Close pause menu (Resume): prompts, crosshair, help and barks immediately restore.
	sc.menu.close()
	await process_frame
	var r_prompt_vis := prompt.visible
	var r_prompt_txt: String = sc.hud.prompt_text()
	var r_cross_vis := cross.visible
	var r_help_vis := help.visible
	var r_bark_vis := bark.visible
	ok(not sc.menu.visible and not paused and r_prompt_vis and r_prompt_txt.contains("Marta") and not r_prompt_txt.contains("purse") and r_cross_vis and r_help_vis and r_bark_vis,
		"U2 closing pause menu immediately restores world prompt, crosshair, help and 3D barks",
		"'%s'" % r_prompt_txt)

	# Negative control: with keep_prompts=true, opening pause menu leaves the world prompt leaking behind it.
	sc.menu.keep_prompts = true
	sc.menu.open()
	await process_frame
	var leak_detected := prompt.visible and prompt.text.contains("Marta")
	sc.menu.keep_prompts = false
	sc.menu.close()
	await process_frame
	ok(leak_detected, "U2 negative control: disabling pause prompt suppression leaks Marta prompt behind pause menu")

	if is_instance_valid(bark):
		bark.queue_free()
	sc.queue_free()
	await process_frame
	await process_frame


# ------------------------------------------------------------------ K0: CLI --knob parsing & schema validation

func _test_knob_parsing_and_validation() -> void:
	print("== K0: CLI --knob parsing & schema validation")
	var parsed: Dictionary = InnT.parse_knob_args(PackedStringArray([
		"--knob", "magic.fire_spread_rate=2.0",
		"--knob=sim.fire_response=none",
		"--knob", "magic.will_regen=3.0",
		"--knob=time.day_length_min=10",
		"ignored_flag",
	]))
	ok(parsed.size() == 4 and String(parsed.get("magic.fire_spread_rate", "")) == "2.0"
		and String(parsed.get("sim.fire_response", "")) == "none"
		and String(parsed.get("magic.will_regen", "")) == "3.0"
		and String(parsed.get("time.day_length_min", "")) == "10",
		"K0 parse_knob_args extracts both '--knob k=v' and '--knob=k=v' tokens", parsed)

	var warns_valid: Array = []
	var clean: Dictionary = InnT.validate_knob_overrides(parsed, warns_valid)
	ok(warns_valid.is_empty()
		and is_equal_approx(float(clean.get("magic.fire_spread_rate", 0.0)), 2.0)
		and String(clean.get("sim.fire_response", "")) == "none"
		and is_equal_approx(float(clean.get("magic.will_regen", 0.0)), 3.0)
		and is_equal_approx(float(clean.get("time.day_length_min", 0.0)), 10.0),
		"K0 validate_knob_overrides coerces CLI strings to schema types with 0 warnings", clean)

	var warns_bad: Array = []
	var guarded: Dictionary = InnT.validate_knob_overrides({
		"not.a.real.knob": 42,
		"sim.fire_response": "bogus_mode",
		"time.day_length_min": 0.0,
		"magic.fire_spread_rate": 99.0,
	}, warns_bad)
	ok(not guarded.has("not.a.real.knob") and not guarded.has("sim.fire_response")
		and is_equal_approx(float(guarded.get("time.day_length_min", 0.0)), 10.0)
		and is_equal_approx(float(guarded.get("magic.fire_spread_rate", 0.0)), 2.0)
		and warns_bad.size() == 4,
		"K0 schema validation rejects unknown keys & bad enums and clamps out-of-range numbers",
		"guarded=%s warns=%d" % [guarded, warns_bad.size()])


# ------------------------------------------------------------------ K1-K4: Live runtime config overrides

var _stage_at := 0

func _stage(what: String) -> void:
	var now := Time.get_ticks_msec()
	print("  [stage] %s (the one before took %.1f s)" % [what, (now - _stage_at) / 1000.0])
	_stage_at = now


func _run_knob_world(overrides: Dictionary) -> Dictionary:
	_stage("an inn, %d settings of its own" % overrides.size())
	var sc: Node = load(SCENE).instantiate()
	sc.set("auto_local_player", false)
	sc.apply_config_overrides(overrides)
	root.add_child(sc)
	await process_frame
	while not sc.mview.stream.complete():
		await frames(2)
	_stage("drawn; will and the clock")
	var b = sc.get("bubble")
	var reg: MatterRegistry = sc.get("registry")
	var region: MatterRegion = sc.get("region")
	var out := {
		spread = float(sc.get("fire_spread_applied")),
		store_spread = float(b.store.knob("magic.fire_spread_rate", -1.0)),
		wood_ignite_reg = float(reg.rows["wood"].ignite),
		wood_ignite_sim = float(region.sim.get_material(region.ids["wood"]).get("ignite", -1.0)),
		mode = String(b.fire.mode),
		min_real_s = float(b.game_min_real_s),
	}
	var p: Dictionary = b.join_player(0, "KnobTester", "a grey cloak", sc.get("_mat_voxel"), sc.get("_mat_glow"))
	await frames(5)
	var a: RigActor = p.actor

	# K3: will regen over 2 s (120 physics frames at 60 Hz)
	var w: Dictionary = b.magic.will_of(a.actor_id)
	w.cur = 10.0
	w.last_cast = -1e9
	await frames(120)
	out.will_gain = float(w.cur) - 10.0

	# K4: game clock progression over 10 s (600 physics frames at 60 Hz)
	var t0: int = b.store.tick
	await frames(600)
	out.ticks_10s = b.store.tick - t0

	# K2: ignite the strongroom door and observe fire response behavior
	_stage("the strongroom's door burns")
	var alarms := [0]
	b.fire.alarm_raised.connect(func(_id: int, _f: Dictionary) -> void: alarms[0] += 1)
	var sd: Dictionary = sc.get("strong_door")
	var lo: Vector3i = sd.cells_lo
	var hi: Vector3i = sd.cells_hi
	var mid := Vector3((lo.x + hi.x) * 0.5, lo.y + 4, (lo.z + hi.z) * 0.5) - Vector3(sc.get("REGION_LO"))
	var slot: int = region.begin_act(a.actor_id, &"kindle")
	region.add_heat(slot, region.cell_to_world(mid), 4.0, 600.0)
	var acting := {}
	for k in 45:
		await frames(30)
		if k % 9 == 8:
			_stage("the fire, %d s of 22" % ((k + 1) / 2))
		for id in b.fire.intents:
			var kind := String(b.fire.intents[id].kind)
			if kind != "idle":
				acting[kind] = int(acting.get(kind, 0)) + 1
	out.fires = b.watch.fires.size()
	out.alarms = alarms[0]
	out.acting = acting
	out.throws = int(b.fire.throws)

	sc.queue_free()
	await process_frame
	await process_frame
	return out


func _test_runtime_knob_overrides() -> void:
	print("== K1-K4: live config_overrides effect vs default world")
	var base := await _run_knob_world({"sim.fire_response_delay_s": 2.0})
	var over := await _run_knob_world({
		"sim.fire_response_delay_s": 2.0,
		"magic.fire_spread_rate": 2.0,
		"sim.fire_response": "none",
		"magic.will_regen": 3.0,
		"time.day_length_min": 10.0,
	})
	print("  default  %s" % [base])
	print("  override %s" % [over])

	ok(is_equal_approx(float(base.spread), 1.0) and is_equal_approx(float(over.spread), 2.0)
		and is_equal_approx(float(over.store_spread), 2.0)
		and float(over.wood_ignite_sim) < float(base.wood_ignite_sim) - 50.0
		and is_equal_approx(float(over.wood_ignite_sim), float(over.wood_ignite_reg)),
		"K1 magic.fire_spread_rate resolves before _make_region() and lowers MatterSim wood ignite temp",
		"sim %.0f C vs default %.0f C" % [over.wood_ignite_sim, base.wood_ignite_sim])

	var base_fight := int(base.acting.get("fetch", 0)) + int(base.acting.get("throw", 0))
	var over_fight := int(over.acting.get("fetch", 0)) + int(over.acting.get("throw", 0))
	ok(String(base.mode) == "organised" and int(base.fires) > 0 and int(base.alarms) > 0 and base_fight > 0,
		"K2 sim.fire_response='organised' (default) raises alarms and dispatches firefighters",
		"alarms=%d fight=%d acting=%s" % [base.alarms, base_fight, base.acting])
	ok(String(over.mode) == "none" and int(over.fires) > 0 and int(over.alarms) == 0 and over_fight == 0 and int(over.throws) == 0,
		"K2 sim.fire_response='none' suppresses alarms and firefighting (flee only)",
		"alarms=%d fight=%d throws=%d acting=%s" % [over.alarms, over_fight, over.throws, over.acting])

	ok(float(over.will_gain) > float(base.will_gain) * 2.5 and float(base.will_gain) > 0.0,
		"K3 magic.will_regen=3.0 triples caster will regeneration rate",
		"%.2f vs %.2f in 2 s" % [over.will_gain, base.will_gain])

	ok(int(over.ticks_10s) >= int(base.ticks_10s) * 3 and is_equal_approx(float(over.min_real_s), 10.0 * 60.0 / 1440.0),
		"K4 time.day_length_min=10.0 triples game-clock progression speed",
		"%d vs %d ticks in 10 s (min_real_s=%.3f vs %.3f)" % [over.ticks_10s, base.ticks_10s, over.min_real_s, base.min_real_s])


func _test_cli_knob_smoke() -> void:
	print("== CLI --knob live smoke check")
	var sc: Node = load(SCENE).instantiate()
	sc.set("auto_local_player", false)
	root.add_child(sc)
	await process_frame
	while not sc.mview.stream.complete():
		await frames(2)
	var b = sc.get("bubble")
	var region: MatterRegion = sc.get("region")
	var wood_ign := float(region.sim.get_material(region.ids["wood"]).get("ignite", -1.0))
	ok(is_equal_approx(float(sc.get("fire_spread_applied")), 2.0) and is_equal_approx(wood_ign, 135.0),
		"CLI --knob magic.fire_spread_rate=2.0 reaches _make_region() MatterSim", "ignite=%.0f C" % wood_ign)
	ok(String(b.fire.mode) == "none", "CLI --knob sim.fire_response=none reaches FireResponse", b.fire.mode)
	ok(is_equal_approx(float(b.magic.knobs.get("magic.will_regen", 0.0)), 3.0),
		"CLI --knob magic.will_regen=3.0 reaches MagicSystem", b.magic.knobs.get("magic.will_regen"))
	ok(is_equal_approx(float(b.game_min_real_s), 10.0 * 60.0 / 1440.0),
		"CLI --knob time.day_length_min=10 reaches InnBubble clock", b.game_min_real_s)
	sc.queue_free()
	await process_frame
	await process_frame
