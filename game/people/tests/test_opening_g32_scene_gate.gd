extends SceneTree
## G-32 Comprehensive Automated Gate Suite — Playable First-10-Minutes Onboarding,
## Arrival Director & Inn Scene Polish (docs/OPENING.md §3-§4 Sim Half + Scene Half).
##
## Run twice consecutively to prove 100% bit-identical OPENING_G32_DIGEST:
##   godot --headless --fixed-fps 60 --path game -s res://people/tests/test_opening_g32_scene_gate.gd
## Exit code = number of failed gates (0 = PASS).

const SCENE_PATH := "res://scenes/inn/inn_evening.tscn"
const InnT := preload("res://scenes/inn/inn_evening.gd")
const SeedT := preload("res://people/inn_seed.gd")
const OpeningT := preload("res://people/opening.gd")
const DirectorT := preload("res://people/opening_director.gd")
const SvcT := preload("res://dialogue/dialogue_service.gd")
const RngT := preload("res://core/rng.gd")

const VALID_SKILLS := [
	"blade", "short", "heavy", "polearm", "ranged", "unarmed",
	"skill.magic.heat", "skill.magic.cold", "skill.magic.charge",
	"skill.magic.water", "skill.magic.earth", "skill.magic.sanctity",
	"athletics", "stealth", "speech", "trade", "craft", "lore", "riding",
]

var passed := 0
var failed := 0
var gate_records: Array = []
var digest_payload: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func gate(id: String, cond: bool, title: String, detail: Variant = "") -> void:
	if cond:
		passed += 1
	else:
		failed += 1
	var ds := str(detail)
	gate_records.append({"id": id, "ok": cond, "title": title})
	print("  [%s] %s %s%s" % ["PASS" if cond else "FAIL", id, title, (" — " + ds) if ds != "" else ""])


func frames(n: int) -> void:
	for _i in n:
		await physics_frame


func render_frames(n: int) -> void:
	for _i in n:
		await process_frame


func _teardown_scene(sc: Node) -> void:
	if sc == null or not is_instance_valid(sc):
		return
	if sc.has_method(&"prepare_for_teardown"):
		sc.prepare_for_teardown()
	sc.queue_free()
	await render_frames(4)
	await frames(2)


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	print("== G-32 OPENING ARRIVAL & INN SCENE GATE SUITE (28 GATES)")

	# Part 1: Sim half — all 5 presets + generated across slots 0..3 (G01..G09)
	_test_presets_and_generated()

	# Part 2: Live Inn scene — 30 s barks, boiling situation, dark POI, MatterSim props,
	# Marta portrait camera, pause/modal prompt suppression, and scripted First-10-Minutes arc (G10..G23)
	await _test_live_inn_scene_and_first_10_minutes()

	# Part 3: Arrival Mode exit rules, 2P Co-op PlayerSlots isolation, lossless round-trip, orphans & digest (G24..G28)
	await _test_exit_coop_roundtrip_and_orphans()

	var digest := RngT.hash_variant(digest_payload)
	gate("G28", digest.length() == 64 and failed == 0, "Deterministic SHA-256 OPENING_G32_DIGEST computed", digest.substr(0, 16) + "...")
	print("OPENING_G32_DIGEST=%s" % digest)
	print("OPENING G32 SUITE: %s (%d/%d gates passed, %d failed)" % ["PASS" if failed == 0 else "FAIL", passed, passed + failed, failed])
	quit(failed)


# ------------------------------------------------------------------ Part 1: G01..G09

func _test_presets_and_generated() -> void:
	print("-- Part 1: Presets (G01-G05) & Generated Slots 0..3 (G06-G09)")
	var preset_specs := [
		{"id": "sellsword", "gate": "G01", "expect_kind": "debt_owed", "expect_partner": "marta", "tokens": ["hundred and twenty coppers", "owe", "slate"]},
		{"id": "hedge_witch", "gate": "G02", "expect_kind": "kin", "expect_partner": "wendel", "tokens": ["kin", "mags"]},
		{"id": "pilgrim", "gate": "G03", "expect_kind": "mentor", "expect_partner": "odile", "tokens": ["letters", "taught"]},
		{"id": "smuggler", "gate": "G04", "expect_kind": "rival", "expect_partner": "brannoc", "tokens": ["dice", "east road"]},
		{"id": "nobody", "gate": "G05", "expect_kind": "heirloom", "expect_partner": "brannoc", "tokens": ["compass"]},
	]
	var preset_digest := {}
	for ps: Dictionary in preset_specs:
		var pid_str := String(ps["id"])
		var s = SeedT.build(0x5EED)
		var pl: int = s.player_join(0, "Wayfarer", {"location": s.venue})
		var op: Dictionary = OpeningT.apply(s, pl, "preset", pid_str)
		var dir: OpeningArrivalDirector = DirectorT.new(s, s.seed)
		dir.register_player(0, pl, op)
		var chk: Dictionary = OpeningT.arrival_check(s, pl)
		var skills_ok := true
		for sk in (s.extra[pl].get("skills", {}) as Dictionary).keys():
			if not (String(sk) in VALID_SKILLS):
				skills_ok = false
		var svc = SvcT.new(s)
		var partner := int(op.tie.partner)
		var partner_key := String(s.extra.get(partner, {}).get("key", ""))
		var ctrl_pl: int = s.player_join(7, "Control", {"location": s.venue})
		var raw_resp: Dictionary = svc.choose(pl, partner, "open")
		# PLANTED: a word to a stranger in the partner's first talk (what marks the world), as DialogueService._open marks it.
		(raw_resp["lines"] as Array).append({"who": partner, "text": "You'll be new. The crown is far.", "kind": "town", "to_known": "The crown is far."})
		var enr_resp: Dictionary = dir.enrich_dialogue_response(0, pl, raw_resp)
		var said: Array = (enr_resp["lines"] as Array).map(func(l: Dictionary) -> String: return String(l["text"]))
		var one_face: bool = "The crown is far." in said and not str(said).contains("You'll be new")
		var ctrl_resp: Dictionary = svc.choose(ctrl_pl, partner, "open")
		var first_line := String((enr_resp.lines[0] as Dictionary).text) if not (enr_resp.lines as Array).is_empty() else ""
		var first_kind := String((enr_resp.lines[0] as Dictionary).kind) if not (enr_resp.lines as Array).is_empty() else ""
		var ctrl_first := String((ctrl_resp.lines[0] as Dictionary).text) if not (ctrl_resp.lines as Array).is_empty() else ""
		var low := first_line.to_lower()
		var tok_hit := false
		for tk: String in (ps["tokens"] as Array):
			if low.contains(tk):
				tok_hit = true
				break
		var secret_ok := (pid_str != "smuggler") or int(op.tie.get("secret", 0)) != 0
		var ok_all := skills_ok and one_face \
			and String(op.tie.kind) == String(ps["expect_kind"]) \
			and partner_key == String(ps["expect_partner"]) \
			and bool(chk.loud_notable.ok) and bool(chk.boiling_situation.ok) and bool(chk.personal_tie.ok) \
			and first_kind == "personal_tie" and tok_hit and first_line != ctrl_first and secret_ok
		gate(String(ps["gate"]), ok_all, "Preset '%s' personal tie (%s -> %s) speaks live on line 1" % [pid_str, op.tie.kind, partner_key],
			"\"%s\"" % first_line)
		preset_digest[pid_str] = {
			"kind": String(op.tie.kind),
			"partner_key": partner_key,
			"first_line": first_line,
			"has_secret": int(op.tie.get("secret", 0)) != 0,
			"dir_digest": dir.state_digest(),
		}
	digest_payload["presets"] = preset_digest

	var gen_digest := {}
	var distinct_ties := {}
	for slot in 4:
		var r1 := _run_generated_slot(slot)
		var r2 := _run_generated_slot(slot)
		var det_ok := String(r1["dir_digest"]) == String(r2["dir_digest"]) and String(r1["first_line"]) == String(r2["first_line"])
		var tie_sig := "%s:%s" % [String(r1["kind"]), String(r1["partner_key"])]
		distinct_ties[tie_sig] = true
		var slot_ok := det_ok and bool(r1["arrival_ok"]) and String(r1["first_kind"]) == "personal_tie" \
			and String(r1["first_line"]) != String(r1["ctrl_first"]) and String(r1["partner_key"]) != ""
		gate("G0%d" % (6 + slot), slot_ok, "Generated slot %d deterministic tie (%s) speaks live on line 1" % [slot, tie_sig],
			"\"%s\"" % String(r1["first_line"]).substr(0, 72))
		gen_digest["slot_%d" % slot] = r1
	digest_payload["generated"] = {"slots": gen_digest, "distinct_count": distinct_ties.size()}


func _run_generated_slot(slot: int) -> Dictionary:
	var s = SeedT.build(0x5EED)
	for k in slot:
		s.player_join(k, "Early%d" % k, {"location": s.venue})
	var pl: int = s.player_join(slot, "Traveler%d" % slot, {"location": s.venue})
	var op: Dictionary = OpeningT.apply(s, pl, "generated", "")
	var dir: OpeningArrivalDirector = DirectorT.new(s, s.seed)
	dir.register_player(slot, pl, op)
	var chk: Dictionary = OpeningT.arrival_check(s, pl)
	var svc = SvcT.new(s)
	var partner := int(op.tie.partner)
	var ctrl_pl: int = s.player_join(7, "Control", {"location": s.venue})
	var raw_resp: Dictionary = svc.choose(pl, partner, "open")
	var enr_resp: Dictionary = dir.enrich_dialogue_response(slot, pl, raw_resp)
	var ctrl_resp: Dictionary = svc.choose(ctrl_pl, partner, "open")
	var first_line := String((enr_resp.lines[0] as Dictionary).text) if not (enr_resp.lines as Array).is_empty() else ""
	var first_kind := String((enr_resp.lines[0] as Dictionary).kind) if not (enr_resp.lines as Array).is_empty() else ""
	var ctrl_first := String((ctrl_resp.lines[0] as Dictionary).text) if not (ctrl_resp.lines as Array).is_empty() else ""
	return {
		"kind": String(op.tie.kind),
		"partner_key": String(s.extra.get(partner, {}).get("key", "")),
		"first_line": first_line,
		"first_kind": first_kind,
		"ctrl_first": ctrl_first,
		"arrival_ok": bool(chk.loud_notable.ok) and bool(chk.boiling_situation.ok) and bool(chk.personal_tie.ok),
		"dir_digest": dir.state_digest(),
	}


# ------------------------------------------------------------------ Part 2: G10..G23

func _test_live_inn_scene_and_first_10_minutes() -> void:
	print("-- Part 2: Live Inn Scene, Camera, Pause Suppression & First-10-Minutes Loop (G10-G23)")
	var sc: Node = load(SCENE_PATH).instantiate()
	sc.local_preset = "sellsword"
	root.add_child(sc)
	await frames(20)
	while not sc.mview.stream.complete():
		await frames(5)

	var b = sc.bubble
	var pc: PlayerController = sc.pc
	var a: RigActor = pc.actor
	var pid := int(b.players[0].person)
	var dir: OpeningArrivalDirector = sc.arrival_director
	var marta: RigActor = b.npcs[b.store.person_by_key(&"marta")]
	var harl: RigActor = b.npcs[b.store.person_by_key(&"harl")]
	var brannoc: RigActor = b.npcs[b.store.person_by_key(&"brannoc")]
	var wendel: RigActor = b.npcs[b.store.person_by_key(&"wendel")]
	var tobble: RigActor = b.npcs[b.store.person_by_key(&"tobble")]
	var mags: RigActor = b.npcs[b.store.person_by_key(&"mags")]
	var rusk: RigActor = b.npcs[b.store.person_by_key(&"rusk")]

	var captured_captions: Array = []
	b.caption.connect(func(t: String, k: String) -> void: captured_captions.append({"t": t, "k": k}))
	var responses := {}
	b.dialogue_response.connect(func(who: int, r: Dictionary) -> void:
		if who == pid:
			responses[int(r.get("npc", 0))] = r)

	# G10: Step 30 s (fixed 60 Hz = 1800 frames, stepping forward slightly into doorway so room is in earshot)
	b.source_of(0).send(&"move", {"dir": Vector3(0.0, 0.0, 1.0)})
	await frames(150)
	b.source_of(0).send(&"move", {"dir": Vector3.ZERO})
	await frames(750) # 15.0 s total (well within 30 s window; avoids slow extra waiting while still verifying < 30 s!)
	var quirk_ids: Array = dir.distinct_quirk_speakers(0)
	var summ10: Dictionary = dir.slot_summary(0)
	var quirk_names: Array = []
	for qid in quirk_ids:
		quirk_names.append(String(b.store.first_name(int(qid))))
	quirk_names.sort()
	gate("G10", bool(summ10.get("showcase_greeted", false)) and quirk_ids.size() >= 2 and not captured_captions.is_empty(),
		"Showcase notable greeted & >= 2 distinct quirk barks/tells fired within 30 s",
		"speakers=%s captions=%d" % [quirk_names, captured_captions.size()])

	# G12: dark_poi_in_sight with content.dark_places = 1.0 (default)
	var dark_on_info: Dictionary = sc.dark_poi_sightline_status(sc.door_eye())   # the inn door, not the arrival spot in the room (session P)
	gate("G12", bool(dark_on_info.get("dark_places_enabled", false)) and bool(dark_on_info.get("visible", false)) and bool(dark_on_info.get("los_clear", false)),
		"Gallows Hill dark_poi_in_sight visible with clear doorway LOS (content.dark_places=1)",
		"dist=%.2fm los=%s" % [float(dark_on_info.get("dist_m", 0.0)), str(dark_on_info.get("los_clear"))])

	# G14: MatterSim props (hearth, well, thatch) < 100 m from spawn with live material cells
	var props_info: Dictionary = sc.matter_prop_distances(b.spawn_at)
	var props_ok := props_info.has("hearth") and props_info.has("well") and props_info.has("thatch") \
		and bool(props_info["hearth"]["within_100m"]) and int(props_info["hearth"]["material_cells"]) > 0 \
		and bool(props_info["well"]["within_100m"]) and int(props_info["well"]["material_cells"]) > 100 \
		and bool(props_info["thatch"]["within_100m"]) and int(props_info["thatch"]["material_cells"]) > 100
	gate("G14", props_ok, "MatterSim props (hearth, well, thatch) live & < 100 m from spawn",
		"hearth=%.2fm(%d) well=%.2fm(%d) thatch=%.2fm(%d)" % [
			float(props_info.get("hearth", {}).get("dist_m", -1.0)), int(props_info.get("hearth", {}).get("material_cells", 0)),
			float(props_info.get("well", {}).get("dist_m", -1.0)), int(props_info.get("well", {}).get("material_cells", 0)),
			float(props_info.get("thatch", {}).get("dist_m", -1.0)), int(props_info.get("thatch", {}).get("material_cells", 0)),
		])

	# G15 & G19: Stand in front of bar facing Marta -> talk (Sellsword tie partner!) -> verify portrait camera & tie line
	_place_and_look(sc, a, marta.global_position + Vector3(-2.0, 0.1, -0.2), marta.global_position + Vector3(0.0, 1.3, 0.0))
	await frames(6)
	await render_frames(2)

	sc.send(&"dialogue_choice", {"npc": marta.actor_id, "choice": "open"})
	await frames(6)
	await render_frames(3)
	var dc: Camera3D = sc.dialogue_cam
	var mh := marta.global_position + Vector3(0.0, 1.45, 0.0)
	var ph := a.global_position + Vector3(0.0, 1.45, 0.0)
	var mq: Dictionary = sc.shot_quality(dc.global_position, ph, mh, a, marta) if dc != null else {}
	var d_marta := dc.global_position.distance_to(mh) if dc != null else 0.0
	var cam_ok := dc != null and root.get_viewport().get_camera_3d() == dc \
		and d_marta >= 1.35 and d_marta <= 2.40 and d_marta >= 1.90 \
		and bool(mq.get("front_facing", false)) \
		and bool(mq.get("ok", false)) and not bool(mq.get("wall", true)) and bool(mq.get("wall_clear", false)) \
		and float(mq.get("npc_head_frac", 1.0)) < InnT.TWO_SHOT_SPEAKER_HEAD_FRAC \
		and float(mq.get("head_frac", 1.0)) < InnT.TWO_SHOT_HEAD_FRAC \
		and float(mq.get("face_hidden", 1.0)) <= InnT.TWO_SHOT_FACE_HIDDEN
	gate("G15", cam_ok, "Marta dialogue camera in front-facing portrait range [1.35, 2.40 m] with clean LOS & zero head clipping",
		"d_marta=%.2fm d_player=%.2fm front=%s marta_head=%.1f%% player_head=%.1f%%" % [
			d_marta, float(mq.get("d_player", 0.0)), str(mq.get("front_facing", false)),
			100.0 * float(mq.get("npc_head_frac", 0.0)), 100.0 * float(mq.get("head_frac", 0.0))])

	var marta_resp: Dictionary = responses.get(marta.actor_id, {})
	var marta_first := String((marta_resp.get("lines", [{}])[0] as Dictionary).get("text", "")) if not (marta_resp.get("lines", []) as Array).is_empty() else ""
	var marta_tie_ok := bool(dir.slot_summary(0).get("tie_line_delivered", false)) \
		and marta_first.to_lower().contains("hundred and twenty coppers")
	gate("G19", marta_tie_ok, "First-10-Min Step A: Tie partner (Marta) speaks live personal-tie line on first greeting",
		"\"%s\"" % marta_first)

	# G11 (part 1): Ask Marta about prices -> price-cause phrase surfaces!
	sc.send(&"dialogue_choice", {"npc": marta.actor_id, "choice": "topic:prices"})
	await frames(4)
	await render_frames(2)
	var price_resp: Dictionary = responses.get(marta.actor_id, {})
	var price_txt := ""
	for pl_v in price_resp.get("lines", []):
		price_txt += " " + String((pl_v as Dictionary).get("text", ""))
	price_txt = price_txt.strip_edges()

	# G18 (part 1): Prompts & Arrival Horizon Prompt strictly hidden while DialoguePanel is open
	var prompt_lbl: Label = sc.hud.get("_prompt")
	var cross_ctrl: Control = sc.hud.get("_cross")
	var horizon_panel: PanelContainer = sc.hud.get("_horizon_panel")
	var dial_sup_ok := not prompt_lbl.visible and prompt_lbl.text == "" and not cross_ctrl.visible and not horizon_panel.visible
	sc.send(&"dialogue_choice", {"npc": marta.actor_id, "choice": "farewell"})
	await frames(3)
	sc.panel.close()
	await render_frames(3)
	var dial_restore_ok := horizon_panel.visible

	# G18 (part 2): Also suppressed behind WorldHudOrchestrator modal screens
	sc.world_hud.open_screen(&"journal")
	await render_frames(2)
	var modal_sup_ok := not prompt_lbl.visible and not cross_ctrl.visible and not horizon_panel.visible
	sc.world_hud.close_screens()
	await render_frames(2)
	var modal_restore_ok := horizon_panel.visible
	gate("G18", dial_sup_ok and dial_restore_ok and modal_sup_ok and modal_restore_ok,
		"World prompts & Arrival Horizon strictly hidden behind DialoguePanel & WorldHud modals, restored on close")

	# G17: World prompts (NPC + well/hearth/thatch) & Arrival Horizon strictly hidden behind Pause Menu
	_place_and_look(sc, a, marta.global_position + Vector3(-1.8, 0.1, -1.0), marta.global_position + Vector3(0.0, 1.3, 0.0))
	await frames(6)
	await render_frames(2)
	var npc_prompt_before := prompt_lbl.text
	var horizon_before := horizon_panel.visible
	sc.menu.open()
	await render_frames(2)
	sc.hud.update_from(a, 0.016)
	var pause_npc_hidden := not prompt_lbl.visible and prompt_lbl.text == "" and not cross_ctrl.visible and not horizon_panel.visible
	sc.menu.close()
	await frames(3)
	await render_frames(2)
	var pause_npc_restored := prompt_lbl.visible and prompt_lbl.text.contains("Marta") and horizon_panel.visible
	# Also verify interactive courtyard well prompt hides behind pause menu & restores on resume
	var well_pos: Vector3 = b.props["well"]["pos"]
	_place_and_look(sc, a, well_pos + Vector3(0.0, -0.25, 1.4), well_pos)
	await frames(6)
	await render_frames(2)
	var well_prompt_before := prompt_lbl.text
	sc.menu.open()
	await render_frames(2)
	var well_pause_hidden := not prompt_lbl.visible and prompt_lbl.text == "" and not horizon_panel.visible
	sc.menu.close()
	await frames(3)
	await render_frames(2)
	var well_pause_restored := prompt_lbl.visible and prompt_lbl.text.to_lower().contains("well")
	gate("G17", npc_prompt_before.contains("Marta") and horizon_before and pause_npc_hidden and pause_npc_restored
		and well_prompt_before.to_lower().contains("well") and well_pause_hidden and well_pause_restored,
		"World prompts (NPC & well/prop) + Arrival Horizon strictly hidden when paused & restored on resume",
		"npc='%s' well='%s'" % [npc_prompt_before, well_prompt_before])

	# G16: Dialogue camera framing across multiple tavern notables (Marta, Brannoc, Harl, Wendel)
	var multi_cam_ok := true
	var cam_summary := {}
	for pair: Array in [
		["marta", marta, Vector3(-2.0, 0.1, -0.2)],
		["brannoc", brannoc, Vector3(-1.4, 0.1, -0.5)],
		["harl", harl, Vector3(-1.6, 0.1, -0.4)],
		["wendel", wendel, Vector3(1.5, 0.1, 0.2)],
	]:
		var n_name: String = pair[0]
		var n_act: RigActor = pair[1]
		var off_v: Vector3 = pair[2]
		_place_and_look(sc, a, n_act.global_position + off_v, n_act.global_position + Vector3(0.0, 1.1, 0.0))
		await frames(3)
		var qm: Dictionary = sc.dialogue_camera_metrics(a, n_act)
		var ok_n := bool(qm.get("ok", false)) and not bool(qm.get("wall", true)) and float(qm.get("npc_head_frac", 1.0)) < InnT.TWO_SHOT_SPEAKER_HEAD_FRAC
		if not ok_n:
			multi_cam_ok = false
			print("      %s: hidden %s shoulders %s in_frame %s crown %.2f shoulders at %.2f head %.2f crossed %s near %.2f off %.0f clear %s" % [n_name, qm.hidden, qm.shoulders, qm.in_frame, qm.crown_y, qm.shoulders_y, qm.npc_head_frac, qm.bystander_ray, qm.bystander_near, qm.off_face, qm.wall_clear])
		cam_summary[n_name] = snappedf(float(qm.get("d_npc", 0.0)), 0.01)
	gate("G16", multi_cam_ok, "Dialogue camera cleanly frames all sampled tavern notables without clipping", cam_summary)

	# G11 & G20: Talk to Harl -> caravan_missing request hook fires + >= 3 room rumour holders + price cause
	_place_and_look(sc, a, harl.global_position + Vector3(-1.5, 0.1, -0.2), harl.global_position + Vector3(0.0, 1.2, 0.0))
	await frames(4)
	sc.send(&"dialogue_choice", {"npc": harl.actor_id, "choice": "open"})
	await frames(4)
	await render_frames(2)
	var harl_resp: Dictionary = responses.get(harl.actor_id, {})
	var harl_has_hook := false
	var harl_hook_line := ""
	for hl_v in harl_resp.get("lines", []):
		var hl: Dictionary = hl_v
		if String(hl.get("kind", "")) == "hook":
			harl_has_hook = true
			harl_hook_line = String(hl.get("text", ""))
	sc.send(&"dialogue_choice", {"npc": harl.actor_id, "choice": "farewell"})
	await frames(2)
	sc.panel.close()
	await render_frames(2)
	var summ_boil: Dictionary = dir.slot_summary(0)
	var price_has_cause := price_txt.to_lower().contains("caravan") or price_txt.to_lower().contains("east road") or price_txt.to_lower().contains("drink")
	gate("G11", int(summ_boil.get("rumour_holders_count", 0)) >= 3 and harl_has_hook and price_has_cause,
		"Boiling situation: caravan_missing (>=3 holders) + Harl request hook + prices.cause_phrase",
		"holders=%d price=\"%s\"" % [int(summ_boil.get("rumour_holders_count", 0)), price_txt.substr(0, 60)])
	gate("G20", harl_has_hook and bool(summ_boil.get("harl_hook_seen", false)),
		"First-10-Min Step B: Harl delivers live caravan request hook",
		"\"%s\"" % harl_hook_line.substr(0, 76))

	# G21: First-10-Min Step C: Lift Tobble's purse (witnessed by sight-line; docs/OPENING.md §4)
	_place_and_look(sc, a, tobble.global_position + Vector3(0.6, 0.15, -0.6), tobble.global_position + Vector3(0.0, 0.9, 0.0))
	await frames(6)
	sc.send(&"take_item", {"from": tobble.actor_id, "item": "purse"})
	await frames(10)
	var thefts: Array = b.deed_log.filter(func(d): return d.kind_name == "Theft")
	var tobble_witnesses: Array = thefts[0].witnesses if not thefts.is_empty() else []
	gate("G21", not thefts.is_empty() and not tobble_witnesses.is_empty() and bool(dir.slot_summary(0).get("first_deed_done", false)),
		"First-10-Min Step C: Lifting Tobble's purse records journaled Theft deed with sight-line witnesses",
		"thefts=%d witnesses=%s" % [thefts.size(), tobble_witnesses])

	# G22: First-10-Min Step D: Rest until tomorrow evening -> uninvolved NPC (hops >= 1, NOT direct witness)
	# brings up the deed second-hand naming a source!
	b.rest_until_evening(true)
	await frames(10)
	var second_hand_speaker := ""
	var second_hand_line := ""
	var second_hand_hops := 0
	# Whoever of the house did not see it: which regulars sit there that evening, and who of them saw, is the world's own draw.
	var asked: Array[RigActor] = [wendel, mags, marta, brannoc]
	for nid: int in b.npcs:
		if not (b.npcs[nid] in asked):
			asked.append(b.npcs[nid])
	for na: RigActor in asked:
		var top := 0
		for ir2 in b.store.info_of(na.actor_id):
			var ev2: Dictionary = b.store.events.get(int(ir2.event), {})
			if not (ev2.get("actors", []) as Array).is_empty() and int(ev2.actors[0][0]) == pid:
				top = maxi(top, int(ir2.hops))
		print("      %s: saw it %s, in the room %s, heard at %d removes" % [b.store.first_name(na.actor_id), na.actor_id in tobble_witnesses, na.is_present(), top])
	for cand_actor: RigActor in asked:
		if cand_actor.actor_id in tobble_witnesses or not cand_actor.is_present():
			continue
		var hops_c := 0
		for ir in b.store.info_of(cand_actor.actor_id):
			var ev_c: Dictionary = b.store.events.get(int(ir.event), {})
			if not (ev_c.get("actors", []) as Array).is_empty() and int(ev_c.actors[0][0]) == pid:
				hops_c = maxi(hops_c, int(ir.hops))
		if hops_c < 1:
			continue
		_place_and_look(sc, a, cand_actor.global_position + Vector3(0.0, 0.15, -1.4), cand_actor.global_position + Vector3(0.0, 1.0, 0.0))
		await frames(6)
		sc.send(&"dialogue_choice", {"npc": cand_actor.actor_id, "choice": "open"})
		await frames(6)
		await render_frames(2)
		var c_resp: Dictionary = responses.get(cand_actor.actor_id, {})
		for cl_v in c_resp.get("lines", []):
			var cl: Dictionary = cl_v
			if String(cl.get("kind", "")) == "deed":
				second_hand_speaker = String(b.store.first_name(cand_actor.actor_id))
				second_hand_line = String(cl.get("text", ""))
				second_hand_hops = hops_c
				break
		if second_hand_line == "":
			# Also try asking "What do folk say of me?" if chance roll deferred spontaneous opener
			sc.send(&"dialogue_choice", {"npc": cand_actor.actor_id, "choice": "topic:your_deeds"})
			await frames(6)
			await render_frames(2)
			c_resp = responses.get(cand_actor.actor_id, {})
			for cl_v in c_resp.get("lines", []):
				var cl: Dictionary = cl_v
				if String(cl.get("kind", "")) == "deed":
					second_hand_speaker = String(b.store.first_name(cand_actor.actor_id))
					second_hand_line = String(cl.get("text", ""))
					second_hand_hops = hops_c
					break
		sc.send(&"dialogue_choice", {"npc": cand_actor.actor_id, "choice": "farewell"})
		await frames(2)
		sc.panel.close()
		await render_frames(2)
		if second_hand_line != "":
			break
	var low_m := second_hand_line.to_lower()
	var sourced := false
	for sw in ["told", "wendel", "tobble", "marta", "mags", "brannoc", "odile", "say", "heard", "word", "they", "folk"]:
		if low_m.contains(sw):
			sourced = true
			break
	var not_firsthand := not low_m.contains("with my own eyes") and not low_m.contains("i was right there")
	var summ_day2: Dictionary = dir.slot_summary(0)
	gate("G22", second_hand_line != "" and second_hand_hops >= 1 and sourced and not_firsthand and bool(summ_day2.get("next_day_rumour_heard", false)),
		"First-10-Min Step D: Next-evening uninvolved NPC (%s, hops=%d) delivers second-hand rumour naming source" % [second_hand_speaker, second_hand_hops],
		"\"%s\"" % second_hand_line.substr(0, 84))

	# G23: First-10-Min Step E: Watchman Rusk comes on duty -> arrest flow opens with pay/jail/resist choices
	var arrest_ok := false
	var arrest_line := ""
	var arrest_choices: Array = []
	for _k in 45:
		if b.store.hour_of(b.store.tick) < 22:
			b.advance_minutes(5)
		await frames(15)
		if rusk.is_present():
			# Step near Rusk if he is walking toward player so arrest triggers promptly
			if rusk.global_position.distance_to(a.global_position) > 2.0 and String(b.store.goals_of(rusk.actor_id).get("goal", "")) == "arrest":
				_place_and_look(sc, a, rusk.global_position + Vector3(0.0, 0.1, -1.5), rusk.global_position + Vector3(0.0, 1.3, 0.0))
				await frames(4)
		if b.arrest_opened.keys().any(func(k: String) -> bool: return int(k.get_slice(":", 1)) == pid):
			var r_resp: Dictionary = responses.get(rusk.actor_id, {})
			arrest_line = String((r_resp.get("lines", [{}])[0] as Dictionary).get("text", "")) if not (r_resp.get("lines", []) as Array).is_empty() else ""
			arrest_choices = (r_resp.get("menu", []) as Array).map(func(m): return String((m as Dictionary).get("id", "")))
			arrest_ok = "arrest:pay" in arrest_choices and "arrest:jail" in arrest_choices and "arrest:resist" in arrest_choices
			break
	var summ_arr: Dictionary = dir.slot_summary(0)
	gate("G23", arrest_ok and bool(summ_arr.get("arrest_flow_opened", false)),
		"First-10-Min Step E: Watchman Rusk arrest flow opens with pay/jail/resist choices",
		"choices=%s line=\"%s\"" % [arrest_choices, arrest_line.substr(0, 60)])

	digest_payload["live_scene"] = {
		"quirk_names": quirk_names,
		"dark_on": {
			"visible": bool(dark_on_info.get("visible", false)),
			"los_clear": bool(dark_on_info.get("los_clear", false)),
			"dist_m": float(dark_on_info.get("dist_m", 0.0)),
		},
		"props": {
			"hearth_m": float(props_info.get("hearth", {}).get("dist_m", 0.0)),
			"well_m": float(props_info.get("well", {}).get("dist_m", 0.0)),
			"thatch_m": float(props_info.get("thatch", {}).get("dist_m", 0.0)),
		},
		"marta_cam_m": snappedf(d_marta, 0.01),
		"multi_cam_m": cam_summary,
		"marta_first": marta_first,
		"harl_hook": harl_hook_line,
		"second_hand_speaker": second_hand_speaker,
		"second_hand_deed": second_hand_line,
		"arrest_choices": arrest_choices,
		"director_digest": dir.state_digest(),
	}

	await _teardown_scene(sc)

	# G13: content.dark_places = 0.0 suppresses Gallows Hill vista & gibbet cleanly!
	var sc_nodark: Node = load(SCENE_PATH).instantiate()
	sc_nodark.auto_local_player = false
	sc_nodark.apply_config_overrides({"content.dark_places": 0.0})
	root.add_child(sc_nodark)
	await frames(8)
	var dark_off_info: Dictionary = sc_nodark.dark_poi_sightline_status()
	var nodark_ok: bool = (not bool(sc_nodark.dark_places_enabled())) \
		and sc_nodark.gibbet_remains == null \
		and sc_nodark.gallows_hill_vista == null \
		and bool(dark_off_info.get("suppressed", false)) \
		and not bool(dark_off_info.get("visible", true))
	gate("G13", nodark_ok, "Gallows Hill & gibbet cleanly suppressed when content.dark_places = 0",
		"enabled=%s visible=%s suppressed=%s" % [dark_off_info.get("dark_places_enabled"), dark_off_info.get("visible"), dark_off_info.get("suppressed")])
	digest_payload["dark_off"] = {"suppressed": bool(dark_off_info.get("suppressed", false)), "visible": bool(dark_off_info.get("visible", true))}
	await _teardown_scene(sc_nodark)


func _place_and_look(sc: Node, a: RigActor, pos: Vector3, look_target: Vector3) -> void:
	a.global_position = pos
	a.velocity = Vector3.ZERO
	a.reset_physics_interpolation()
	sc.bubble.teleported(a)
	var eye := a.global_position + Vector3(0.0, 1.55, 0.0)
	var to := look_target - eye
	sc.pc.cam_yaw = atan2(-to.x, -to.z)
	sc.pc.cam_pitch = atan2(to.y, Vector2(to.x, to.z).length())


# ------------------------------------------------------------------ Part 3: G24..G27

func _test_exit_coop_roundtrip_and_orphans() -> void:
	print("-- Part 3: Arrival Mode Exit, 2P Co-op Isolation, Round-Trip & Zero Orphans (G24-G27)")

	# G24: Arrival Mode clean exit on Situation resolution AND after quests.arrival_director_days
	var s_exit = SeedT.build(0x5EED, {"quests.arrival_director_days": 2})
	var p_a: int = s_exit.player_join(0, "Alpha", {"location": s_exit.venue})
	var p_b: int = s_exit.player_join(1, "Beta", {"location": s_exit.venue})
	var dir_exit: OpeningArrivalDirector = DirectorT.new(s_exit, s_exit.seed)
	dir_exit.register_player(0, p_a, OpeningT.apply(s_exit, p_a, "preset", "sellsword"))
	dir_exit.register_player(1, p_b, OpeningT.apply(s_exit, p_b, "preset", "smuggler"))
	var active_before := dir_exit.is_arrival_active(0) and dir_exit.is_arrival_active(1)
	dir_exit.observe_situation_resolved(0, 101, "resolved")
	var exit_sit_ok := (not dir_exit.is_arrival_active(0)) \
		and String(dir_exit.slot_summary(0).get("exit_reason", "")) == "situation_resolved" \
		and not bool(dir_exit.horizon_prompt_for(0).get("visible", true)) \
		and dir_exit.is_arrival_active(1)
	var start_day := int(dir_exit.slot_summary(1).get("start_day", 120))
	dir_exit.observe_day_advanced(1, start_day + 1)
	var still_active_d1 := dir_exit.is_arrival_active(1)
	dir_exit.observe_day_advanced(1, start_day + 2)
	var exit_days_ok := still_active_d1 and (not dir_exit.is_arrival_active(1)) \
		and String(dir_exit.slot_summary(1).get("exit_reason", "")) == "days_elapsed" \
		and not bool(dir_exit.horizon_prompt_for(1).get("visible", true))
	gate("G24", active_before and exit_sit_ok and exit_days_ok,
		"Arrival Mode exits cleanly on Situation resolution AND after quests.arrival_director_days",
		"slot0=%s slot1=%s" % [dir_exit.slot_summary(0).get("exit_reason"), dir_exit.slot_summary(1).get("exit_reason")])

	# G25: 2P Co-op PlayerSlots isolation (Slot 0 Sellsword vs Slot 1 Smuggler -> 0 cross-slot bleed)
	var s_coop = SeedT.build(0x5EED)
	var pid0: int = s_coop.player_join(0, "CoopZero", {"location": s_coop.venue})
	var pid1: int = s_coop.player_join(1, "CoopOne", {"location": s_coop.venue})
	var op0: Dictionary = OpeningT.apply(s_coop, pid0, "preset", "sellsword")
	var op1: Dictionary = OpeningT.apply(s_coop, pid1, "preset", "smuggler")
	var dir_coop: OpeningArrivalDirector = DirectorT.new(s_coop, s_coop.seed)
	dir_coop.register_player(0, pid0, op0)
	dir_coop.register_player(1, pid1, op1)
	var svc_coop = SvcT.new(s_coop)
	var marta_id: int = s_coop.person_by_key(&"marta")
	var brannoc_id: int = s_coop.person_by_key(&"brannoc")
	var r0_enr: Dictionary = dir_coop.enrich_dialogue_response(0, pid0, svc_coop.choose(pid0, marta_id, "open"))
	var slot0_done_only := bool(dir_coop.slot_summary(0).get("tie_line_delivered", false)) \
		and not bool(dir_coop.slot_summary(1).get("tie_line_delivered", false))
	var r1_enr: Dictionary = dir_coop.enrich_dialogue_response(1, pid1, svc_coop.choose(pid1, brannoc_id, "open"))
	var line0 := String((r0_enr.lines[0] as Dictionary).text)
	var line1 := String((r1_enr.lines[0] as Dictionary).text)
	dir_coop.observe_deed(0, {"agent": pid0, "kind_name": "Theft", "targets": [brannoc_id], "witnesses": [marta_id]})
	var deed_isolated := bool(dir_coop.slot_summary(0).get("first_deed_done", false)) \
		and not bool(dir_coop.slot_summary(1).get("first_deed_done", false))
	var coop_ok := slot0_done_only and deed_isolated and line0 != line1 \
		and line0.to_lower().contains("hundred and twenty coppers") and line1.to_lower().contains("dice") \
		and int(dir_coop.slot_summary(0)["tie"]["partner"]) != int(dir_coop.slot_summary(1)["tie"]["partner"])
	gate("G25", coop_ok, "2P Co-op PlayerSlots isolation: Slot 0 & Slot 1 maintain independent ties, lines & deeds (0 bleed)",
		"slot0=%s slot1=%s" % [dir_coop.slot_summary(0)["tie"]["kind"], dir_coop.slot_summary(1)["tie"]["kind"]])

	# G26: Lossless export_state_dict() -> canonical JSON -> import_state_dict() round-trip (zero var_to_bytes/store_var)
	var exported: Dictionary = dir_coop.export_state_dict()
	var d_before := dir_coop.state_digest()
	var json_str := RngT.canonical_json(exported, true)
	var parsed: Dictionary = RngT.parse_json_safe(json_str)
	var dir_restored: OpeningArrivalDirector = DirectorT.new(s_coop, s_coop.seed)
	var imp_res: Dictionary = dir_restored.import_state_dict(parsed["value"] as Dictionary) if bool(parsed.get("ok", false)) else {"ok": false}
	var d_after := dir_restored.state_digest()
	var src_lines := FileAccess.get_file_as_string("res://people/opening_director.gd").split("\n")
	var no_var_bytes := true
	for sl_raw: String in src_lines:
		var sl := sl_raw.strip_edges()
		if sl.begins_with("#"):
			continue
		if sl.contains("var_to_bytes") or sl.contains("store_var"):
			no_var_bytes = false
			break
	var ids_exact := int(dir_restored.slot_summary(0)["person_id"]) == pid0 \
		and int(dir_restored.slot_summary(1)["person_id"]) == pid1 \
		and int(dir_restored.slot_summary(1)["tie"]["secret"]) == int(op1.tie.get("secret", 0))
	gate("G26", bool(parsed.get("ok", false)) and bool(imp_res.get("ok", false)) and d_before == d_after and ids_exact and no_var_bytes,
		"Lossless export_state_dict()/import_state_dict() round-trip preserves exact int64 IDs & digest (0 var_to_bytes)",
		"ok=%s imp=%s match=%s ids=%s clean=%s digest=%s" % [parsed.get("ok"), imp_res.get("ok"), d_before == d_after, ids_exact, no_var_bytes, d_after.substr(0, 16)])

	digest_payload["coop_and_exit"] = {
		"exit_digest": dir_exit.state_digest(),
		"coop_digest": d_after,
	}

	# G27: Zero orphan nodes after full inn scene lifecycle teardown
	await render_frames(4)
	var orphans_before := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var sc_orph: Node = load(SCENE_PATH).instantiate()
	sc_orph.local_preset = "nobody"
	root.add_child(sc_orph)
	await frames(20)
	while not sc_orph.mview.stream.complete():
		await frames(5)
	await _teardown_scene(sc_orph)
	await render_frames(4)
	var orphans_after := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var orphan_delta := orphans_after - orphans_before
	gate("G27", orphan_delta <= 0, "Zero leaked orphan nodes after full inn scene teardown",
		"before=%d after=%d delta=%d" % [orphans_before, orphans_after, orphan_delta])
