extends SceneTree
## P3 combat-feel gate (headless): data/combat/impact_feel.json through CombatImpactFeel, the new feedback VFX
## (spawn_impact, spawn_ring, set_opening), the camera kick spring and CombatFeelHooks on a stand-in host.
##   godot --headless --path game --script res://combat/feel/tests/test_combat_impact_feel.gd

var _passed := 0
var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


## What of the spray's rows does not say the same as gore.json, or breaks its own rules for the level.
static func _gore_differs(gore_doc: Dictionary, feel_doc: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	var rows: Dictionary = (feel_doc.vfx as Dictionary).get("spray", {})
	var said := 0
	for e: Dictionary in gore_doc.get("events", []):
		if not (String(e.event) in ["hit_flesh", "heavy_hit"]):
			continue
		for lvl: String in ["off", "low", "full"]:
			said += 1
			if String((e.get("particles", {}) as Dictionary).get(lvl, "?")) != String((rows.get(lvl, {}) as Dictionary).get("particles", "")):
				out.append("%s/%s" % [e.event, lvl])
	if said != 6:
		out.append("gore.json says %d of 6" % said)
	for lvl: String in rows:
		var r: Dictionary = rows[lvl]
		if (int(r.get("drops", 0)) > 0) != (lvl == "full"):
			out.append(lvl + " drops")
		if lvl != "full" and float(r.life_s) * 1.2 > 0.5:
			out.append(lvl + " stays")
		for c_v: Variant in r.colors:
			var c := Color.html(String(c_v))
			if lvl == "off" and c.r - c.g > 0.12:
				out.append("off is red")
			if c.r > 0.45 and c.g < 0.25 and c.b < 0.25:
				out.append(lvl + " too red")
	return out


func _gate(id: String, ok: bool, title: String, detail := "") -> void:
	if ok:
		_passed += 1
		print("  [PASS] [%s] %s -- %s" % [id, title, detail])
	else:
		_failed += 1
		print("  [FAIL] [%s] %s -- %s" % [id, title, detail])


## A stand-in for LivingValley: what CombatFeelHooks reads and writes.
class FakeHost:
	extends Node
	var _hitstop_t := 0.0
	var _target_bar_t := 0.0
	var player_actor: Node = null
	var player_ctrl: Node = null
	var combat_feedback_vfx: CombatFeedbackVfx = null
	var audio_bridge: Node = null
	var hud: Node = null
	var aim_hud: Node = null
	var nudged: Dictionary = {}
	var cut: Dictionary = {}

	func _melee_foes() -> Variant:
		return self

	func get_lock_on_candidates(_s: int, _l := true) -> Array:
		return []

	func nudge_target(id: String, d: Vector3) -> void:
		nudged[id] = (nudged.get(id, Vector3.ZERO) as Vector3) + d

	func cut_stagger(id: String, left: float) -> void:
		cut[id] = left

	func _toward_camera(_at: Vector3) -> Vector3:
		return Vector3.UP


## A stand-in hero for the counter-hit rule: is_player() and an fsm with is_attack().
class FakeFsm:
	extends RefCounted
	var attacking := false
	var state := ActionFSM.State.IDLE
	var state_t := 0.0

	func windup_sec() -> float:
		return 0.3

	func is_attack() -> bool:
		return attacking


class FakeHero:
	extends RefCounted
	var player := true
	var fsm := FakeFsm.new()

	func is_player() -> bool:
		return player


## A body with P2's rig timing signal (combat-anim `RigActor.anim_event`).
class FakeRig:
	extends Node
	signal anim_event(kind: StringName, info: Dictionary)


class FakeCtrl:
	extends Node
	var motion_reduction := false
	var kicks: Array = []
	var shakes: Array = []
	var fovs: Array = []

	func add_kick(p: float, y := 0.0) -> void:
		if not motion_reduction:
			kicks.append(Vector2(p, y))

	func add_shake(s: float) -> void:
		if not motion_reduction:
			shakes.append(s)

	func add_fov_punch(d: float) -> void:
		if not motion_reduction:
			fovs.append(d)

	func is_locked() -> bool:
		return false


func _run() -> void:
	print("=== P3 COMBAT IMPACT FEEL ===")
	_gate("FEEL-01", not CombatImpactFeel.doc().is_empty() and CombatImpactFeel.doc().get("id", "") == "impact_feel", "impact_feel.json loads")

	# Hit-stop rises with weight and with a heavy attack; ripostes and kills add; capped.
	var hs: Array = []
	for w: String in ["light", "medium", "heavy", "colossal"]:
		hs.append(roundi(CombatImpactFeel.hitstop_s({"kind": "hit_dealt", "weight": w}) * 1000.0))
	var mono: bool = hs[0] < hs[1] and hs[1] < hs[2] and hs[2] < hs[3]
	var heavy_more := CombatImpactFeel.hitstop_s({"kind": "hit_dealt", "weight": "medium", "heavy": true}) > CombatImpactFeel.hitstop_s({"kind": "hit_dealt", "weight": "medium"})
	var rip := roundi(CombatImpactFeel.hitstop_s({"kind": "hit_dealt", "weight": "medium", "riposte": true}) * 1000.0)
	var parry := roundi(CombatImpactFeel.hitstop_s({"kind": "parry"}) * 1000.0)
	var capped := CombatImpactFeel.hitstop_s({"kind": "hit_dealt", "weight": "colossal", "heavy": true, "riposte": true, "kill": true}) <= 0.2001
	_gate("FEEL-02", mono and heavy_more and rip > hs[1] and parry >= 140 and capped,
		"Hit-stop scales with the blow's weight (light < medium < heavy < colossal), heavy attacks, ripostes; parry holds longest; capped at 200 ms",
		"dealt ms %s, riposte %d, parry %d" % [str(hs), rip, parry])

	# Reduced motion: no kick, no shake, no FOV punch; hit-stop shortened but kept.
	var rm := CombatImpactFeel.resolve({"kind": "hit_dealt", "weight": "colossal", "heavy": true, "riposte": true, "reduced_motion": true})
	var full := CombatImpactFeel.resolve({"kind": "hit_dealt", "weight": "colossal", "heavy": true, "riposte": true})
	_gate("FEEL-03", float(rm.kick_deg) == 0.0 and float(rm.shake) == 0.0 and float(rm.fov_punch) == 0.0 and float(rm.hitstop_s) <= 0.0901
			and float(rm.hitstop_s) > 0.0 and float(full.kick_deg) > 0.0 and float(full.shake) > 0.0,
		"accessibility.motion_reduction removes kick, shake and FOV punch and caps hit-stop at 90 ms",
		"full kick %.2f shake %.2f fov %.1f hs %d ms / reduced hs %d ms" % [float(full.kick_deg), float(full.shake), float(full.fov_punch),
			roundi(float(full.hitstop_s) * 1000.0), roundi(float(rm.hitstop_s) * 1000.0)])

	# Camera: a blow taken rocks the view back (negative), the hero's blow rides it (positive); heavier is bigger.
	var c_l := CombatImpactFeel.camera({"kind": "hit_taken", "weight": "light"})
	var c_c := CombatImpactFeel.camera({"kind": "hit_taken", "weight": "colossal"})
	var d_m := CombatImpactFeel.camera({"kind": "hit_dealt", "weight": "medium"})
	_gate("FEEL-04", float(c_l.kick_deg) < 0.0 and float(c_c.kick_deg) < float(c_l.kick_deg) and float(c_c.shake) > float(c_l.shake) and float(d_m.kick_deg) > 0.0,
		"Camera kick and shake scale with the blow; taken kicks back, dealt kicks forward",
		"taken light %.1f/%.2f colossal %.1f/%.2f, dealt medium %.1f" % [float(c_l.kick_deg), float(c_l.shake), float(c_c.kick_deg), float(c_c.shake), float(d_m.kick_deg)])

	# Material classes and no gore.
	var classes := {}
	for m: String in ["metal", "plate", "wood", "bone", "leather", "cloth", "stone", "flesh"]:
		classes[m] = CombatImpactFeel.material_class(m)
	_gate("FEEL-05", classes.metal == "sparks" and classes.wood == "chips" and classes.bone == "shards" and classes.leather == "dust"
			and classes.stone == "grit" and classes.flesh == "spray",
		"Impact VFX by material (sparks on metal, chips on wood, shards on bone, dust on leather, grit on stone, a spray on flesh)", str(classes))
	# gameplay.gore: impact_feel.json shows what gore.json says of that level, and never a saturated or a bright red.
	var gore_doc := CombatData.combat("gore")
	var off_words := _gore_differs(gore_doc, CombatImpactFeel.doc())
	var wrong: Dictionary = CombatImpactFeel.doc().duplicate(true)
	((wrong.vfx as Dictionary).spray as Dictionary).low = (((wrong.vfx as Dictionary).spray as Dictionary).full as Dictionary).duplicate()
	var planted := _gore_differs(gore_doc, wrong)
	_gate("FEEL-05b", off_words.is_empty() and planted.size() >= 2, "Flesh under a blow follows gameplay.gore as gore.json says it; the default leaves nothing and is gone in half a second",
		"differs: %s; planted, full in low's place: %s" % [", ".join(off_words), ", ".join(planted)])

	# Audio: every layer is a real catalogue cue; heavier blows have more layers. The catalogue is sounds.json plus
	# creature_sounds.json (Lead ruling 2026-12-18: the wolf's growl and the spider's hiss live in the creatures'
	# file, and the wind-up tells name them so CreatureVoices does not say them a second time).
	var cat := {}
	for cat_path: String in ["res://audio/sounds.json", "res://audio/creature_sounds.json"]:
		var sj: Variant = JSON.parse_string(FileAccess.get_file_as_string(cat_path))
		var sl: Array = (sj as Dictionary).get("sounds", []) if sj is Dictionary else (sj if sj is Array else [])
		for e_v: Variant in sl:
			cat[String((e_v as Dictionary).get("name", ""))] = true
	var missing := PackedStringArray()
	var n_layers := {}
	for w: String in ["light", "medium", "heavy", "colossal"]:
		for l: Dictionary in CombatImpactFeel.whoosh(w, false) + CombatImpactFeel.whoosh(w, true):
			if not cat.has(String(l.cue)):
				missing.append(String(l.cue))
		for m: String in ["metal", "wood", "bone", "leather", "stone", "flesh"]:
			for kind: String in ["hit_dealt", "hit_taken", "player_blocked", "player_guard_broken", "parry", "blocked_by_enemy", "guard_break_dealt"]:
				for flags: Dictionary in [{}, {"riposte": true}, {"kill": true}, {"heavy": true}]:
					var ev := {"kind": kind, "weight": w, "material": m}
					ev.merge(flags)
					var layers := CombatImpactFeel.audio(ev)
					if kind == "hit_dealt" and flags.is_empty() and m == "metal":
						n_layers[w] = layers.size()
					for l: Dictionary in layers:
						if not cat.has(String(l.cue)):
							missing.append(String(l.cue))
	var tells: Dictionary = (CombatImpactFeel.doc().audio as Dictionary).get("telegraph_tell", {})
	for k: String in ["light", "heavy"]:
		for l: Variant in tells.get(k, []):
			if not cat.has(String((l as Dictionary).cue)):
				missing.append(String((l as Dictionary).cue))
	for k: Variant in (tells.get("by_kind", {}) as Dictionary).values():
		if not cat.has(String(k)):
			missing.append(String(k))
	var voices: Dictionary = (CombatImpactFeel.doc().audio as Dictionary).get("creature_voice", {})
	for k: String in voices:
		if k != "doc":
			for c: Variant in (voices[k] as Dictionary).values():
				if not cat.has(String(c)):
					missing.append(String(c))
	_gate("FEEL-06", missing.is_empty() and int(n_layers.light) < int(n_layers.colossal),
		"Layered whoosh and impact audio by weapon weight and material; every cue exists in sounds.json",
		"layers on metal: %s; missing: %s" % [str(n_layers), ", ".join(missing)])

	# Words, not numbers.
	var w_ok: bool = CombatImpactFeel.word({"kind": "hit_dealt", "damage_frac": 0.03}) == "Grazed" and CombatImpactFeel.word({"kind": "hit_dealt", "damage_frac": 0.3}) == "Crushing blow" \
		and CombatImpactFeel.word({"kind": "hit_dealt", "riposte": true}) == "Riposte!" and CombatImpactFeel.word({"kind": "parry"}).begins_with("Parried")
	var any_digit := false
	for ev2: Dictionary in [{"kind": "hit_dealt", "damage_frac": 0.1}, {"kind": "guard_break_dealt"}, {"kind": "blocked_by_enemy"}, {"kind": "hit_dealt", "kill": true}]:
		var wd := CombatImpactFeel.word(ev2)
		for ch in wd:
			if ch >= "0" and ch <= "9":
				any_digit = true
	_gate("FEEL-07", w_ok and not any_digit, "The target bar says a word for a blow, never a damage number")

	# Knockback scales and a riposte throws.
	var k_l := CombatImpactFeel.knock_m({"kind": "hit_dealt", "weight": "light"})
	var k_c := CombatImpactFeel.knock_m({"kind": "hit_dealt", "weight": "colossal", "heavy": true})
	var k_r := CombatImpactFeel.knock_m({"kind": "hit_dealt", "weight": "light", "riposte": true})
	var k_t := CombatImpactFeel.knock_m({"kind": "hit_taken", "weight": "colossal"})
	_gate("FEEL-08", k_l < k_c and k_r >= k_c * 0.9 and k_t == 0.0, "Knockback on the enemy grows with weight; a riposte throws",
		"light %.2f m, colossal heavy %.2f m, riposte %.2f m" % [k_l, k_c, k_r])

	# ---- VFX
	var vfx := CombatFeedbackVfx.new()
	root.add_child(vfx)
	var cls: Dictionary = CombatImpactFeel.doc().vfx.classes
	var counts := {}
	for c2: String in ["sparks", "chips", "shards", "dust", "grit", "spray", "runes"]:
		vfx.clear_all()
		counts[c2] = vfx.spawn_impact(Vector3(0, 1, -4), Vector3.UP, c2, CombatImpactFeel.splinters(c2, "low"), 1.5, Vector3.RIGHT, "s_" + c2)
	var cap_ok := true
	for v: Variant in counts.values():
		if int(v) > CombatFeedbackVfx.MAX_IMPACT_CUBES or int(v) < 4:
			cap_ok = false
	# The splinters of a cut fly on with the blade, and the core is no larger than a fist and gone in four frames.
	vfx.clear_all()
	vfx.spawn_impact(Vector3(0, 1, -4), Vector3.UP, "sparks", cls["sparks"], 1.5, Vector3.RIGHT, "s_row")
	var with_it := 0
	var flying := 0
	var core := 0.0
	for c3: Dictionary in vfx._cubes:
		if bool(c3.get("core", false)):
			core = maxf(core, float(c3["size"]))
			continue
		flying += 1
		with_it += int((c3["vel"] as Vector3).normalized().x > 0.6)
	for i in 4:
		vfx.step(1.0 / 60.0)
	var core_left := vfx._cubes.any(func(c4: Dictionary) -> bool: return bool(c4.get("core", false)))
	_gate("FEEL-09b", flying >= 3 and flying <= 5 and with_it >= flying - 1 and core > 0.0 and core <= 0.13 and not core_left, "Three to five sparks fly on along the blow; the core is a fist at most and gone in four frames",
		"%d of %d with the blow, core %.3f m, still there %s" % [with_it, flying, core, core_left])
	# Only steel on steel is bright: no core and nothing near white on flesh, cloth, wood, bone or stone.
	var bright: Array[String] = []
	var by_own_light: Array[String] = []             # drawn in the wrong mesh: a splinter that glows, a spark that does not
	for c5: String in ["sparks", "chips", "dust", "grit", "spray"]:
		vfx.clear_all()
		vfx.spawn_impact(Vector3(0, 1, -4), Vector3.UP, c5, CombatImpactFeel.splinters(c5, "low"), 1.5, Vector3.RIGHT, "b_" + c5)
		if vfx._cubes.any(func(c6: Dictionary) -> bool: return bool(c6.get("core", false)) or (c6["color"] as Color).get_luminance() > 0.8):
			bright.append(c5)
		vfx.step(1.0 / 60.0)
		if vfx._matter_mmi.visible != (c5 != "sparks"):
			by_own_light.append(c5)
	_gate("FEEL-09d", bright == ["sparks"] and by_own_light.is_empty(), "Only metal flashes, and only sparks shine in the dark", "bright: %s, in the wrong light: %s" % [bright, by_own_light])
	# The glint: a line, thin and cold, for two frames.
	vfx.clear_all()
	var glint: Dictionary = CombatImpactFeel.doc().vfx.glint
	var drawn := vfx.spawn_glint(Vector3(0, 1, -4), Vector3(0.9, 1.2, -4), glint)
	var line: Vector3 = vfx._cubes[0]["line"]
	var cold: Color = vfx._cubes[0]["color"]
	vfx.step(1.0 / 60.0)
	var there := vfx._cubes.size()
	vfx.step(1.0 / 60.0)
	_gate("FEEL-09e", drawn == 1 and line.x < 0.02 and line.z > 0.3 and cold.b > cold.r and cold.get_luminance() < 0.8 and there == 1 and vfx._cubes.is_empty(), "A blade that lands in the dark glints along its edge, two frames", "%s, %s" % [line, cold])
	# Drops lie on the floor at gore full only.
	var lain := {}
	for lvl: String in ["off", "low", "full"]:
		vfx.clear_all()
		vfx.spawn_impact(Vector3(0, 1, -4), Vector3.UP, "spray" if lvl != "off" else "dust", CombatImpactFeel.splinters("spray", lvl), 1.0, Vector3.RIGHT, "gore_" + lvl, 0.0)
		for i in 90:
			vfx.step(1.0 / 60.0)
		lain[lvl] = vfx.stain_count()
	_gate("FEEL-09c", int(lain.off) == 0 and int(lain.low) == 0 and int(lain.full) >= 1 and int(lain.full) <= 3, "Drops stay on the floor at gore full only, one to three a blow", str(lain))
	vfx.clear_all()
	var r_n := vfx.spawn_ring(Vector3(0, 0.5, -4), 0.5, Color.WHITE, 8, 0.35, "ring")
	vfx.set_opening("bandit", Vector3(0, 0, -4), 1.7, 1.0)
	vfx.step(1.0 / 60.0)
	var op_cubes := vfx.telegraph_cube_count()
	vfx.step(1.0 / 60.0)
	_gate("FEEL-09", cap_ok and r_n == 8 and op_cubes == 8 and vfx.opening_count() == 0,
		"spawn_impact draws every material class within %d cubes; a ring; an opening wedge that drops when not refreshed" % CombatFeedbackVfx.MAX_IMPACT_CUBES,
		"cubes %s, ring %d, opening boxes %d" % [str(counts), r_n, op_cubes])
	var steps := 0
	while vfx.live_cube_count() > 0 and steps < 120:
		vfx.step(1.0 / 60.0)
		steps += 1
	_gate("FEEL-10", vfx.live_cube_count() == 0 and steps < 60, "Impact cubes are gone within a second", "%d frames" % steps)

	# ---- the camera spring
	var pc := PlayerController.new()
	pc.add_kick(2.0, 0.0)
	var peak := 0.0
	var t_peak := 0.0
	var settled_at := -1.0
	for i in 30:
		var rot := pc._kick_rot(1.0 / 120.0, 0.0)
		var deg := rad_to_deg(rot.x)
		if deg > peak:
			peak = deg
			t_peak = float(i + 1) / 120.0
		if settled_at < 0.0 and i > 4 and absf(deg) < 0.1:
			settled_at = float(i + 1) / 120.0
	pc.motion_reduction = true
	pc.add_kick(2.0)
	var rm_rot := pc._kick_rot(1.0 / 60.0, 1.0)
	pc.free()
	_gate("FEEL-11", absf(peak - 2.0) < 0.35 and t_peak < 0.07 and settled_at > 0.0 and settled_at <= 0.2 and rm_rot == Vector3.ZERO,
		"The camera kick peaks at about the angle asked for within 70 ms, settles by 200 ms, and is off under motion reduction",
		"peak %.2f deg at %d ms, settled at %d ms" % [peak, roundi(t_peak * 1000.0), roundi(settled_at * 1000.0)])

	# ---- the hooks on a stand-in host
	var host := FakeHost.new()
	var ctrl := FakeCtrl.new()
	host.player_ctrl = ctrl
	host.combat_feedback_vfx = vfx
	root.add_child(host)
	root.add_child(ctrl)
	var hooks := CombatFeelHooks.new().bind(host, 0)
	var ctx0 := hooks.riposte_context({"id": "b", "state": "chase"})
	var ctx1 := hooks.riposte_context({"id": "b", "state": "staggered"})
	var feel := hooks.on_player_hit({"hit": true, "target_id": "b", "damage": 30.0, "max_hp": 100.0, "hp": 20.0, "impact_material": "metal",
		"spark_pos": Vector3(0, 1, -3), "staggered": false}, {"archetype": "great_dane_axe", "heavy": true, "riposte": true, "dir": Vector3.FORWARD})
	for i in 20:
		hooks.tick(1.0 / 60.0, [], false)
	_gate("FEEL-12", not bool(ctx0.riposte) and bool(ctx1.riposte) and float(ctx1.damage_mult) > 1.0 and host._hitstop_t >= 0.15
			and ctrl.kicks.size() == 1 and ctrl.shakes.size() == 1 and host.nudged.has("b") and host.cut.has("b") and String(feel.word) == "Riposte!",
		"Hooks: a reeling target is a riposte; the blow sets hit-stop, kicks and shakes the camera, shoves the target and ends its opening",
		"hitstop %d ms, kick %s, shove %.2f m" % [roundi(host._hitstop_t * 1000.0), str(ctrl.kicks), (host.nudged.get("b", Vector3.ZERO) as Vector3).length()])
	# A parry opens the attacker and the riposte window.
	host._hitstop_t = 0.0
	hooks.on_enemy_blow({"result": "parry", "attacker_id": "bandit_skirmisher", "attacker_name": "Crag Skirmisher"}, Vector3(0, 1, -1))
	var open_now: bool = hooks.has_opening("bandit_skirmisher") and hooks.riposte_window_open()
	var ctx2 := hooks.riposte_context({"id": "bandit_skirmisher", "state": "chase"})
	_gate("FEEL-13", open_now and bool(ctx2.riposte) and host._hitstop_t >= 0.14 and ctrl.fovs.size() >= 1,
		"Hooks: a parry freezes longest, punches the FOV, opens the attacker and the riposte window",
		"hitstop %d ms" % roundi(host._hitstop_t * 1000.0))
	ctrl.motion_reduction = true
	var n_k := ctrl.kicks.size()
	hooks.on_enemy_blow({"result": "hit", "attacker_id": "bandit_cleaver", "attack_id": "overhead_chop"}, Vector3(0, 1, -1))
	_gate("FEEL-14", ctrl.kicks.size() == n_k, "Hooks: under motion reduction a blow taken moves no camera")
	# P2 hooks: a body with `anim_event` times the tell and whoosh; state edges then do not fire them twice.
	var rig := FakeRig.new()
	var rrow := {"id": "bandit_cleaver", "valid": true, "hostile": true, "state": "chase", "node": rig, "feet": Vector3(0, 0, -2)}
	hooks.tick(1.0 / 60.0, [rrow], false)
	var n0 := hooks.log.size()
	rig.anim_event.emit(&"windup_start", {"windup_s": 0.85})
	var after_sig := hooks.log.size()
	rrow["state"] = "windup"
	hooks.tick(1.0 / 60.0, [rrow], false)
	var after_edge := hooks.log.size()
	rig.anim_event.emit(&"strike", {})
	_gate("FEEL-15", after_sig == n0 + 1 and after_edge == after_sig and hooks.log.size() == after_edge + 1
			and String(hooks.log[n0].ev) == "enemy_windup" and String(hooks.log[-1].ev) == "enemy_strike",
		"Hooks: P2's anim_event (windup_start, strike) drives the tell and whoosh; the state edge does not repeat them",
		"log %d -> %d -> %d -> %d" % [n0, after_sig, after_edge, hooks.log.size()])
	# Round two: weight at third-person range (a second burst, heel dust, a heavy audio layer).
	var f_rip := CombatImpactFeel.resolve({"kind": "hit_dealt", "weight": "medium", "riposte": true, "material": "metal"})
	var f_hvy := CombatImpactFeel.resolve({"kind": "hit_dealt", "weight": "medium", "heavy": true, "material": "metal"})
	var f_lt := CombatImpactFeel.resolve({"kind": "hit_dealt", "weight": "medium", "material": "metal"})
	var cues_of := func(f: Dictionary) -> Array:
		var o: Array = []
		for l: Dictionary in f.audio:
			o.append(String(l.cue))
		return o
	var heavy_cue := String((CombatImpactFeel.doc().audio.heavy_layer as Array)[0].cue)
	vfx.clear_all()
	var n_imp := vfx.spawn_impact(Vector3(0, 1, -4), Vector3.UP, "sparks", cls["sparks"], 1.0, Vector3.RIGHT, "w_a")
	var n_hb := vfx.spawn_heavy_burst(Vector3(0, 1, -4), Vector3.UP, "sparks", cls["sparks"], float(f_rip.vfx.burst), Vector3.RIGHT, "w_b")
	var n_gr := vfx.spawn_heel_dust(Vector3(0, 0, -4), Vector3.RIGHT, CombatImpactFeel.doc().vfx.heel_dust, "w_c")
	var n_none := vfx.spawn_heavy_burst(Vector3(0, 1, -4), Vector3.UP, "sparks", cls["sparks"], float(f_lt.vfx.burst), Vector3.RIGHT, "w_d")
	vfx.clear_all()
	var before_c := vfx.live_cube_count()
	hooks.on_player_hit({"hit": true, "target_id": "b2", "damage": 30.0, "max_hp": 100.0, "hp": 60.0, "impact_material": "metal",
		"spark_pos": Vector3(0, 1, -3)}, {"archetype": "arming_sword", "riposte": false, "heavy": true, "dir": Vector3.FORWARD})
	var hook_cubes := vfx.live_cube_count() - before_c
	_gate("FEEL-16", float(f_rip.vfx.burst) > float(f_hvy.vfx.burst) and float(f_hvy.vfx.burst) > 1.0 and float(f_lt.vfx.burst) == 1.0
			and n_hb > n_imp and n_hb <= CombatFeedbackVfx.MAX_HEAVY_CUBES and n_gr == 8 and n_none == 0
			and (cues_of.call(f_hvy) as Array).has(heavy_cue) and (cues_of.call(f_rip) as Array).has(heavy_cue) and not (cues_of.call(f_lt) as Array).has(heavy_cue)
			and hook_cubes > n_imp + 8,
		"Heavy blows and ripostes: more of the material thrown wider, dust from under the heels on a hard knockback, and a deeper audio layer; a light blow has none",
		"burst riposte %.2f heavy %.2f light %.2f; cubes impact %d, heavy burst %d, heel dust %d; heavy hook spawned %d" % [
			float(f_rip.vfx.burst), float(f_hvy.vfx.burst), float(f_lt.vfx.burst), n_imp, n_hb, n_gr, hook_cubes])
	# Round two: caught mid-swing. A blow on the hero while his own attack runs does more and feels heavier.
	var hero := FakeHero.new()
	var m_idle := EncounterTuning.counter_mult(hero)
	hero.fsm.attacking = true
	hero.fsm.state = ActionFSM.State.RECOVER
	hero.fsm.state_t = 0.2
	var m_rec := EncounterTuning.counter_mult(hero, 0.5)          # his swing began before the tell: a trade
	hero.fsm.state = ActionFSM.State.WINDUP
	hero.fsm.state_t = 0.1
	var m_swing := EncounterTuning.counter_mult(hero, 0.6)        # he began 0.5 s into a 0.6 s tell (after_tell_s 0.4)
	var m_trade := EncounterTuning.counter_mult(hero, 0.15)       # the tell began after his swing: a trade
	hero.player = false
	var m_npc := EncounterTuning.counter_mult(hero)
	var rd := RefCounted.new()
	var m_null := EncounterTuning.counter_mult(rd)
	host._hitstop_t = 0.0
	ctrl.motion_reduction = false
	hooks.on_enemy_blow({"result": "hit", "attacker_id": "bandit_skirmisher", "attack_id": "light_slash"}, Vector3(0, 1, -1))
	var hs_plain := host._hitstop_t
	host._hitstop_t = 0.0
	hooks.on_enemy_blow({"result": "hit", "attacker_id": "bandit_skirmisher", "attack_id": "light_slash", "counter": true}, Vector3(0, 1, -1))
	var hs_ctr := host._hitstop_t
	_gate("FEEL-17", m_idle == 1.0 and m_rec == 1.0 and m_trade == 1.0 and m_swing >= 1.25 and m_npc == 1.0 and m_null == 1.0 and hs_ctr > hs_plain and bool(hooks.log[-1].get("counter", false)),
		"Caught mid-swing: a blow on the hero while his own attack winds up or swings into a tell already showing (not a trade) does x counter_hit.mult and lands heavier; never on an NPC",
		"mult idle %.2f swinging %.2f trade %.2f npc %.2f; hit-stop %d -> %d ms" % [m_idle, m_swing, m_trade, m_npc, roundi(hs_plain * 1000.0), roundi(hs_ctr * 1000.0)])
	rig.free()
	host.queue_free()
	ctrl.queue_free()
	vfx.queue_free()
	await process_frame
	await process_frame
	print("P3 COMBAT IMPACT FEEL: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
