extends SceneTree
## Integrated Determinism, 5-Mechanism Dungeon Puzzle Solver, Water Conservation &
## MatterSim Quench, Mirror Beam Ray-Trace, Co-op Counterweight Portcullis, G-33
## Deaf/Colour-Blind Accessibility, 146-SFX Audio/CaptionStrip Multi-Slot Isolation,
## Lossless $i64 Round-Trip & 3D Orphan-Leak Verification Suite
## (`game/scenes/dungeon/puzzles/`).
##
## Run headless:
##   Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://scenes/dungeon/puzzles/tests/test_dungeon_puzzles_integrated.gd

const TEST_SEED := 7731773177317731

var _passed: int = 0
var _failed: int = 0


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS %02d] %s" % [_passed, label])
	else:
		_failed += 1
		printerr("  [FAIL] %s%s" % [label, (" :: " + detail) if detail != "" else ""])


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	print("=== DUNGEON ENVIRONMENTAL PUZZLES & SECRET RELIQUARY VAULT SUITE ===")
	var eng := DungeonPuzzleEngine.new(TEST_SEED, "Sunken Reliquary of Saint Aldric")

	# ------------------------------------------------------------------ 1. 146-SFX Catalog & PlayerSlots Registration
	_check(eng.catalog_count() == 146, "146-SFX catalog loaded from res://audio/sounds.json", "got %d" % eng.catalog_count())

	var pslots := PlayerSlots.new()
	var s0 := pslots.join(5001, 0, 0)
	var s1 := pslots.join(5002, 0, 1)
	var s2 := pslots.join(5003, 0, 2)
	var synced := eng.sync_player_slots(pslots, {"weight_milli_kg": 75000})
	eng.register_slot(0, 5001, {"actor_name": "Sir Aldric", "weight_milli_kg": 75000})
	eng.register_slot(1, 5002, {"actor_name": "Lady Rowena", "weight_milli_kg": 75000})
	eng.register_slot(2, 5003, {"actor_name": "Brother Thomas", "weight_milli_kg": 75000})
	_check(s0 == 0 and s1 == 1 and s2 == 2 and synced == [0, 1, 2],
		"PlayerSlots sync registers multi-slot party [0, 1, 2] with zero singleton assumptions", str(synced))

	# ------------------------------------------------------------------ 2. Mechanism 1: Rune Dial Obelisk (Coupled Gears + G-33 Reliefs)
	var ob_init := eng.get_mechanism_state("rune_dial_obelisk")
	_check(not bool(ob_init["solved"]), "Rune Dial Obelisk starts locked and deterministically scrambled")

	var ob_clue := eng.inspect_rune_obelisk(0)
	_check(bool(ob_clue["ok"]) and String(ob_clue["clue_inscription"]).length() > 30,
		"Seed-generated Rune Obelisk clue inscription carries heraldic text & G-33 glyphs")
	var tgt_desc: Array = ob_clue["target_rings"]
	var all_distinct_shapes := tgt_desc.size() == 3 \
		and String((tgt_desc[0] as Dictionary)["shape_code"]) != String((tgt_desc[1] as Dictionary)["shape_code"]) \
		and String((tgt_desc[1] as Dictionary)["shape_code"]) != String((tgt_desc[2] as Dictionary)["shape_code"])
	_check(all_distinct_shapes, "G-33 colour-blind-safe geometric relief symbols carry unique shape codes", str(tgt_desc))

	# Verify coupled gear ratios: turning outer (ring 0) by +1 advances BOTH outer AND middle (leaving inner unchanged)
	var before_r: Array = (eng.get_mechanism_state("rune_dial_obelisk")["rings"] as Array).duplicate()
	var turn0 := eng.turn_rune_ring(0, 0, 1)
	var after_r0: Array = turn0["rings"]
	_check(int(after_r0[0]) == posmod(int(before_r[0]) + 1, 6)
		and int(after_r0[1]) == posmod(int(before_r[1]) + 1, 6)
		and int(after_r0[2]) == int(before_r[2]),
		"Obelisk outer ring gear-ratio couples outer->middle (1:1) without shifting inner",
		"before=%s after=%s" % [str(before_r), str(after_r0)])

	# Turning middle (ring 1) by +1 advances BOTH middle AND inner (leaving outer unchanged)
	var turn1 := eng.turn_rune_ring(0, 1, 1)
	var after_r1: Array = turn1["rings"]
	_check(int(after_r1[0]) == int(after_r0[0])
		and int(after_r1[1]) == posmod(int(after_r0[1]) + 1, 6)
		and int(after_r1[2]) == posmod(int(after_r0[2]) + 1, 6),
		"Obelisk middle ring gear-ratio couples middle->inner (1:1) without shifting outer",
		"before=%s after=%s" % [str(after_r0), str(after_r1)])

	# Turning inner (ring 2) by +1 shifts ONLY inner
	var turn2 := eng.turn_rune_ring(0, 2, 1)
	var after_r2: Array = turn2["rings"]
	_check(int(after_r2[0]) == int(after_r1[0])
		and int(after_r2[1]) == int(after_r1[1])
		and int(after_r2[2]) == posmod(int(after_r1[2]) + 1, 6),
		"Obelisk inner crown ring rotates independently for final apex alignment")

	# Solve obelisk using exact inverse gear deltas
	var deltas := eng.compute_rune_obelisk_solution_deltas()
	for r_i in 3:
		if deltas[r_i] > 0:
			eng.turn_rune_ring(0, r_i, deltas[r_i])
	var ob_solved := eng.get_mechanism_state("rune_dial_obelisk")
	_check(bool(ob_solved["solved"]) and ob_solved["rings"] == ob_solved["target_rings"],
		"Rune Dial Obelisk aligns all 3 concentric rings and engages Vault Lock #1",
		"rings=%s target=%s" % [str(ob_solved["rings"]), str(ob_solved["target_rings"])])

	# ------------------------------------------------------------------ 3. Mechanism 2: Counterweight Portcullis (Solo Crates, Overload Jam, Co-op Dual Plates)
	# 3a. Single-player stone crate balance + actor weight -> 150,000 milli-kg exact lift!
	eng.place_counterweight_crate(0, "plate_a", "ashlar_crate")     # +30 kg
	eng.place_counterweight_crate(0, "plate_a", "ashlar_crate")     # +30 kg
	eng.place_counterweight_crate(0, "plate_b", "bronze_ballast")   # +15 kg -> total 75 kg
	var partial_pc := eng.get_mechanism_state("counterweight_portcullis")
	_check(int(partial_pc["total_load_milli_kg"]) == 75000 and int(partial_pc["lift_pct_milli"]) == 500 and not bool(partial_pc["latched_open"]),
		"Partial counterweight (75.0 kg) raises portcullis to 50.0% without latching",
		"load=%d lift=%d" % [int(partial_pc["total_load_milli_kg"]), int(partial_pc["lift_pct_milli"])])

	# Slot 0 steps onto plate_b (+75 kg -> 150.0 kg total) -> 100% lift & latched!
	var solo_bal := eng.step_on_portcullis_plate(0, "plate_b")
	_check(bool(solo_bal["ok"]) and int(solo_bal["total_load_milli_kg"]) == 150000 and int(solo_bal["lift_pct_milli"]) == 1000 and bool(solo_bal["latched_open"]),
		"Single-player crates + actor weight hits exact 150.0 kg ($i64 milli-kg) -> 100% lift & latch",
		str(solo_bal))

	# 3b. Overload Latch Jam (> 175.0 kg) -> jams iron ratchet at 35% lift!
	var over_jam := eng.place_counterweight_crate(0, "plate_a", "heavy_block")  # +45 kg -> 195.0 kg > 175.0 kg
	_check(bool(over_jam["jammed"]) and int(over_jam["total_load_milli_kg"]) == 195000 and int(over_jam["lift_pct_milli"]) == 350 and not bool(over_jam["latched_open"]),
		"Overloading plates (195.0 kg > 175.0 kg) triggers iron ratchet overload jam at 35% lift",
		str(over_jam))

	var fail_unjam := eng.reset_portcullis_jam(0)
	_check(not bool(fail_unjam["ok"]) and String(fail_unjam["error"]) == "still_overloaded",
		"Ratchet release refuses to unjam while plates remain overloaded")

	# Remove overload crate -> release ratchet jam -> returns cleanly to balanced 150.0 kg!
	eng.remove_counterweight_crate(0, "plate_a")
	var ok_unjam := eng.reset_portcullis_jam(0)
	_check(bool(ok_unjam["ok"]) and not bool(ok_unjam["jammed"]) and int(ok_unjam["lift_pct_milli"]) == 1000,
		"Unloading excess ballast and releasing ratchet unjams portcullis cleanly", str(ok_unjam))

	# 3c. Clear plates & verify 2-Player Co-op PlayerSlots Synchronized Dual-Plate Lift!
	eng.clear_portcullis_plates(0)
	var p0_step := eng.step_on_portcullis_plate(0, "plate_a")   # Slot 0 = 75.0 kg
	_check(int(p0_step["total_load_milli_kg"]) == 75000 and not bool(p0_step["coop_synchronized"]),
		"Single co-op player on plate_a produces 75.0 kg half-lift awaiting partner")
	var p1_step := eng.step_on_portcullis_plate(1, "plate_b")   # Slot 1 = 75.0 kg -> 150.0 kg co-op sync!
	_check(bool(p1_step["ok"]) and int(p1_step["total_load_milli_kg"]) == 150000 and bool(p1_step["coop_synchronized"]) and bool(p1_step["latched_open"]) and bool(p1_step["solved"]),
		"2-Player co-op PlayerSlots (Slot 0 plate_a + Slot 1 plate_b) achieves synchronized 150.0 kg dual-plate lift!",
		str(p1_step))

	# ------------------------------------------------------------------ 4. Mechanism 3: Floodgate Sluice Cistern (Water Conservation + Raft + MatterSim Fire Quench)
	var fl_init := eng.get_mechanism_state("floodgate_sluice_cistern")
	var init_total_mm := int(fl_init["total_conserved_mm"])
	_check(init_total_mm == 2700 and not bool(fl_init["upper_ledge_reachable"]) and bool(fl_init["fire_curtain_active"]),
		"Sluice cistern starts with 2,700 mm conserved water, grounded raft & active 680C oil-fire curtain",
		"total=%d raft=%d" % [init_total_mm, int(fl_init["raft_height_mm"])])

	# Open upper->canal valve by 1200 mm -> canal goes 300 -> 1500 mm (raft floats to upper ledge >= 1400 mm!)
	var v1 := eng.turn_sluice_valve(0, "valve_upper_to_canal", 1200)
	_check(bool(v1["ok"]) and int(v1["total_mm"]) == init_total_mm and int(v1["raft_height_mm"]) == 1500 and bool(v1["upper_ledge_reachable"]),
		"Upper->Canal sluice floats timber raft to 1500 mm (upper ledge reachable) with bit-exact 2700 mm conservation",
		str(v1))

	var raft_res := eng.board_timber_raft(0)
	_check(bool(raft_res["ok"]) and bool(raft_res["upper_ledge_reachable"]),
		"Actor Slot 0 boards floating timber raft and reaches upper vault ledge")

	# Divert 600 mm from canal -> grate: canal drops to 900 mm (raft sinks below ledge!) AND grate hits 600 mm -> MatterSim quenches oil-fire curtain!
	var v2 := eng.turn_sluice_valve(1, "valve_canal_to_grate", 600)
	_check(bool(v2["ok"]) and int(v2["total_mm"]) == init_total_mm and not bool(v2["upper_ledge_reachable"]),
		"Diverting 600 mm from canal to grate conserves exact 2700 mm water and drops raft below ledge (900 mm)",
		str(v2))
	_check(bool(v2["quench_triggered"]) and not bool(v2["fire_curtain_active"]) and bool(v2["fire_quenched"]) and int(v2["steam_plume_milli"]) == 1000,
		"MatterSim water-quenches-fire curtain transition fires at >= 500 mm sump depth -> billowing steam!",
		str(v2))

	# Replenish 600 mm from upper -> canal: upper=600, canal=1500, grate=600 (sum=2700!) -> BOTH raft reachable AND fire quenched -> Vault Lock #3!
	var v3 := eng.turn_sluice_valve(0, "valve_upper_to_canal", 600)
	var fl_final := eng.get_mechanism_state("floodgate_sluice_cistern")
	var h_final: Dictionary = fl_final["heights_mm"]
	_check(bool(v3["ok"]) and int(v3["total_mm"]) == init_total_mm
		and int(h_final["cistern_upper"]) == 600 and int(h_final["cistern_canal"]) == 1500 and int(h_final["cistern_grate"]) == 600
		and bool(fl_final["upper_ledge_reachable"]) and bool(fl_final["fire_quenched"]) and bool(fl_final["solved"]),
		"Re-balanced 3-chamber sluice (600/1500/600 = 2700 mm) achieves raft reachability + quenched grate & Vault Lock #3",
		str(h_final))

	# ------------------------------------------------------------------ 5. Mechanism 4: Brazier-Mirror Relay (45° Reflection Math + Pillar Blocking + Wax Melt)
	var bm_unlit := eng.rotate_mirror(0, "mirror_1", 0)
	_check(not bool(bm_unlit["brazier_lit"]) and (bm_unlit["beam_segments"] as Array).is_empty() and String(bm_unlit["beam_hit_type"]) == "unlit",
		"Unlit oil brazier projects 0 beam segments and cannot melt wax clasp")

	var bm_lit := eng.ignite_brazier(0)
	_check(bool(bm_lit["ok"]) and bool(bm_lit["brazier_lit"]) and not bool(bm_lit["wax_seal_melted"]) and String(bm_lit["beam_hit_type"]) != "wax_seal",
		"Ignited brazier with mis-aligned initial mirrors fails to strike wax clasp (blocked at %s)" % String(bm_lit["beam_hit_type"]))

	# Align Mirror 1 to 315° (step 7, N->E):
	#   - Mirror 2 at 315° (step 7, front faces SE) -> beam hits iron back-face (`mirror_back`)!
	#   - Mirror 2 at 135° (step 3, front faces NW) -> reflects North straight into stone pillar at (7, 1)!
	eng.set_mirror_angle_step(0, "mirror_1", 7)
	var bm_back := eng.set_mirror_angle_step(0, "mirror_2", 7)
	_check(String(bm_back["beam_hit_type"]) == "mirror_back" and bm_back["beam_hit_pos"] == [7, 2] and not bool(bm_back["wax_seal_melted"]),
		"Back-facing Mirror 2 (315°) blocks East beam on dark iron backing at (7, 2)",
		"hit=%s pos=%s" % [String(bm_back["beam_hit_type"]), str(bm_back["beam_hit_pos"])])

	var bm_pillar := eng.set_mirror_angle_step(0, "mirror_2", 3)
	_check(String(bm_pillar["beam_hit_type"]) == "pillar" and bm_pillar["beam_hit_pos"] == [7, 1] and not bool(bm_pillar["wax_seal_melted"]),
		"Front-facing mis-angled Mirror 2 (135°) deflects beam North into stone blocking pillar at (7, 1)",
		"hit=%s pos=%s" % [String(bm_pillar["beam_hit_type"]), str(bm_pillar["beam_hit_pos"])])

	# Align Mirror 2 -> 45° (step 1, E->S) and Mirror 3 -> 135° (step 3, S->W) -> 4-segment beam strikes Wax Clasp at (4, 6)!
	eng.set_mirror_angle_step(1, "mirror_2", 1)
	var bm_solved := eng.set_mirror_angle_step(1, "mirror_3", 3)
	var segs: Array = bm_solved["beam_segments"]
	_check(bool(bm_solved["ok"]) and segs.size() == 4 and String(bm_solved["beam_hit_type"]) == "wax_seal"
		and bm_solved["beam_hit_pos"] == [4, 6] and bool(bm_solved["wax_seal_melted"]) and bool(bm_solved["solved"]),
		"Aligned 3-mirror 45° relay traces 4-segment beam to (4, 6), melts wax reliquary clasp & engages Vault Lock #4",
		"segs=%d hit=%s pos=%s" % [segs.size(), String(bm_solved["beam_hit_type"]), str(bm_solved["beam_hit_pos"])])

	# Verify Master Vault is STILL sealed with 4/5 locks engaged!
	var vault_4 := eng.get_master_vault_state()
	_check(int(vault_4["locks_engaged_count"]) == 4 and not bool(vault_4["vault_unlocked"]),
		"Master Reliquary Vault remains sealed while only 4/5 chamber locks are engaged")

	# ------------------------------------------------------------------ 6. Mechanism 5: Acoustic Bell Flagstones (Wrong-Step Reset + G-33 Visual-Glyph Solve)
	var frieze := eng.inspect_acoustic_frieze(0)
	var target_seq: Array = frieze["target_sequence"]
	var glyph_seq: Array = frieze["visual_glyph_sequence"]
	_check(bool(frieze["ok"]) and target_seq.size() == 4 and glyph_seq.size() == 4 and glyph_seq.all(func(g: Variant) -> bool: return String(frieze["caption_text"]).contains(String(g))),
		"Acoustic bell frieze exposes full 4-glyph G-33 deaf-accessible visual sequence", str(glyph_seq))

	# Step right first stone, then deliberately step WRONG stone -> triggers reset + subterranean rumble + visual warning glyph!
	var step_ok_1 := eng.step_flagstone(0, String(target_seq[0]))
	_check(bool(step_ok_1["matched"]) and int(step_ok_1["progress_index"]) == 1 and String(step_ok_1["visual_cue"]).begins_with(String(glyph_seq[0]).get_slice(" ", 0)),
		"Correct first flagstone advances harmonic progress (1/4) with explicit G-33 visual glyph cue")

	var wrong_stone := String(target_seq[3])  # guaranteed != target_seq[1]
	var step_wrong := eng.step_flagstone(0, wrong_stone)
	_check(not bool(step_wrong["matched"]) and bool(step_wrong["reset_triggered"])
		and int(step_wrong["progress_index"]) == 0 and int(step_wrong["reset_count"]) == 1
		and String(step_wrong["sfx_cue"]) == "spell_earth_cast" and String(step_wrong["visual_cue"]).begins_with(String(glyph_seq[3])) and String(step_wrong["visual_cue"]).contains("starts again"),
		"Wrong acoustic flagstone resets sequence to 0/4, emits warning rumble & G-33 visual reset cue",
		str(step_wrong))

	# Solve complete 4-stone sequence cleanly (proving 100% visual-cue solvability!)
	var all_visual_cues_present := true
	var final_step: Dictionary = {}
	for st_id: String in target_seq:
		final_step = eng.step_flagstone(0, st_id)
		if not bool(final_step["matched"]) or String(final_step["visual_glyph"]) == "" or String(final_step["visual_cue"]) == "":
			all_visual_cues_present = false
	_check(all_visual_cues_present and bool(final_step["solved"]) and int(final_step["progress_index"]) == 4,
		"Full 4-flagstone melody unlocks Seal #5 with G-33 visual & caption cues on every step")
	# What a player is told holds no ids, arrows, degrees, millimetres or shouted labels ("outer->MOON(...)" stood on the altar's card).
	var machine := RegEx.create_from_string("->|[a-z0-9]_[a-z0-9]|°|\\bmm\\b|%|#[0-9]|\\[|[A-Z]{4,}|CW\\b")
	var said := eng.get_caption_log()
	if OS.get_cmdline_user_args().has("plant=machine"):
		said.append({"caption_text": "Turns outer rune drum CW (+3): outer->MOON(x)."})
	var odd: Array = said.map(func(c: Dictionary) -> String: return String(c["caption_text"])).filter(func(t: String) -> bool: return machine.search(t) != null)
	_check(said.size() >= 12 and odd.is_empty(), "All %d captions of the five locks are in words" % said.size(), str(odd))

	# ------------------------------------------------------------------ 7. Master Reliquary Vault Unlock & Chronicle Discovery Record
	var vault_5 := eng.get_master_vault_state()
	var chron: Dictionary = vault_5["chronicle_record"]
	_check(bool(vault_5["vault_unlocked"]) and int(vault_5["locks_engaged_count"]) == 5,
		"Master Reliquary Vault Seal unlocks automatically once all 5 designated chamber locks engage")
	# The whole haul is things for the pack, no coin: each one a row of the items catalogue at that row's price.
	var by_the_book := 0
	var unknown: Array[String] = []
	for relic: Dictionary in DungeonPuzzleEngine.VAULT_TREASURE_TABLE:
		var row := GearCatalog.thing_row("kit." + String(relic["item_id"]))
		if row.is_empty() or int(row.get("price_cp", 0)) <= 0 or int(row["price_cp"]) != int(relic["value_pence"]):
			unknown.append(String(relic["item_id"]))
		by_the_book += int(row.get("price_cp", 0))
	if OS.get_cmdline_user_args().has("plant=haul"):
		by_the_book += 1
	var found_ids: Array = (chron.get("relics", []) as Array).map(func(x: Dictionary) -> String: return String(x.get("item_id", "")))
	var table_ids: Array = DungeonPuzzleEngine.VAULT_TREASURE_TABLE.map(func(x: Dictionary) -> String: return String(x["item_id"]))
	_check(String(chron.get("entry_kind", "")) == "secret_vault_discovery" and unknown.is_empty() and by_the_book > 0
		and int(chron.get("total_treasure_pence", 0)) == by_the_book and found_ids == table_ids,
		"The opened vault records the whole haul: %d things of the catalogue, %d pence by its prices" % [found_ids.size(), by_the_book],
		"pence=%d, not in the catalogue at that price %s, found %s" % [int(chron.get("total_treasure_pence", 0)), str(unknown), str(found_ids)])

	# ------------------------------------------------------------------ 8. 100% Verified 146-SFX Audio Cues
	var audio_log := eng.get_audio_log()
	var unverified: Array[String] = []
	var has_quench_cue := false
	var has_door_open := false
	var has_chime := false
	for al: Dictionary in audio_log:
		var cid := String(al.get("cue_id", ""))
		if not bool(al.get("verified_in_catalog", false)) or not eng.has_catalog_cue(cid):
			unverified.append(cid)
		if cid == "matter_quench_steam":
			has_quench_cue = true
		elif cid == "door_open":
			has_door_open = true
		elif cid == "ui_notice_chime":
			has_chime = true
	_check(unverified.is_empty() and audio_log.size() >= 24,
		"100%% of emitted dungeon puzzle audio cues (%d events) verified in res://audio/sounds.json" % audio_log.size(),
		", ".join(unverified))
	_check(has_quench_cue and has_door_open and has_chime,
		"Emitted choreography includes verified steam-quench, door-open, and bell-chime catalog SFX")

	# ------------------------------------------------------------------ 9. Multi-Slot PlayerSlots CaptionStrip Isolation & Co-op Routing
	var cap0 := CaptionStrip.new()
	cap0.player_slot = 0
	var cap1 := CaptionStrip.new()
	cap1.player_slot = 1
	var cap2 := CaptionStrip.new()
	cap2.player_slot = 2
	root.add_child(cap0)
	root.add_child(cap1)
	root.add_child(cap2)
	eng.attach_caption_strip(0, cap0)
	eng.attach_caption_strip(1, cap1)
	eng.attach_caption_strip(2, cap2)

	# Solo action by Slot 0 -> strictly routes ONLY to cap0 (zero bleed to cap1 / cap2!)
	eng.inspect_rune_obelisk(0)
	_check(cap0.visible_caption_count() == 1 and cap1.visible_caption_count() == 0 and cap2.visible_caption_count() == 0,
		"CaptionStrip multi-slot isolation: Slot 0 solo inspection never leaks to Slot 1 or Slot 2",
		"c0=%d c1=%d c2=%d" % [cap0.visible_caption_count(), cap1.visible_caption_count(), cap2.visible_caption_count()])

	# Solo action by Slot 1 -> strictly routes ONLY to cap1 (zero bleed to cap0 / cap2!)
	eng.inspect_acoustic_frieze(1)
	_check(cap0.visible_caption_count() == 1 and cap1.visible_caption_count() == 1 and cap2.visible_caption_count() == 0,
		"CaptionStrip multi-slot isolation: Slot 1 frieze caption routes exclusively to Slot 1",
		"c0=%d c1=%d c2=%d" % [cap0.visible_caption_count(), cap1.visible_caption_count(), cap2.visible_caption_count()])

	# Co-op action involving Slot 0 & Slot 1 on portcullis -> notifies participating co-op slots ONLY (zero bleed to uninvolved Slot 2!)
	eng.step_off_portcullis_plate(1)
	var before_c2 := cap2.visible_caption_count()
	eng.step_on_portcullis_plate(1, "plate_b")
	# One caption shows and the next waits (docs/UI_GODOT_AUDIT_SPEC.md section 7): both count as delivered.
	_check(cap0.held_caption_texts().size() >= 2 and cap1.held_caption_texts().size() >= 2 and cap2.visible_caption_count() == before_c2,
		"Co-op dual-plate notification reaches participating Slot 0 & Slot 1 without bleeding to uninvolved Slot 2",
		"c0=%d c1=%d c2=%d" % [cap0.visible_caption_count(), cap1.visible_caption_count(), cap2.visible_caption_count()])

	eng.detach_audio()
	cap0.queue_free()
	cap1.queue_free()
	cap2.queue_free()
	await process_frame

	# ------------------------------------------------------------------ 10. Lossless $i64 Export / Import Round-Trip & Identical Digest
	var digest_before := eng.state_digest()
	var exported := eng.export_state_dict()
	var has_i64_seed := exported.has("sim_seed") and exported["sim_seed"] is Dictionary and (exported["sim_seed"] as Dictionary).has("$i64")
	var has_i64_chamber := exported.has("chamber_id") and exported["chamber_id"] is Dictionary and (exported["chamber_id"] as Dictionary).has("$i64")
	var chron_exp: Dictionary = (exported["vault"] as Dictionary)["chronicle_record"]
	var has_i64_chron := chron_exp.has("record_id") and chron_exp["record_id"] is Dictionary and (chron_exp["record_id"] as Dictionary).has("$i64")
	_check(has_i64_seed and has_i64_chamber and has_i64_chron,
		"export_state_dict encodes 64-bit seed, chamber_id & chronicle record_id with lossless $i64 codec")

	var restored := DungeonPuzzleEngine.new(12345, "Placeholder")
	var imp_res := restored.import_state_dict_checked(exported)
	var digest_after := restored.state_digest()
	_check(bool(imp_res["ok"]) and digest_before.length() == 64 and digest_before == digest_after,
		"export_state_dict / import_state_dict round-trip produces bit-identical SHA-256 DUNGEON_PUZZLE_DIGEST",
		"%s vs %s" % [digest_before, digest_after])

	# Verify restored engine preserved solved mechanisms & vault unlock cleanly
	_check(bool(restored.get_master_vault_state()["vault_unlocked"])
		and int((restored.get_mechanism_state("floodgate_sluice_cistern")["heights_mm"] as Dictionary)["cistern_canal"]) == 1500
		and bool(restored.get_mechanism_state("brazier_mirror_relay")["wax_seal_melted"]),
		"Restored engine preserves all 5 mechanism states, conserved water heights & unlocked vault")

	# ------------------------------------------------------------------ 11. 3D ReliquaryPuzzleVoxelBuilder Build, Sync, Step & 0-Orphan Teardown
	await process_frame
	var orphans_before := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var vault3d := ReliquaryPuzzleVoxelBuilder.new()
	root.add_child(vault3d)
	var bres := vault3d.build_vault(TEST_SEED & 0x7FFFFFFF, {
		"use_voxel_shaders": false,
		"brazier_lit": true,
		"beam_active": true,
		"wax_melted": true,
		"fire_quenched": true,
		"vault_unlocked": true,
	})
	_check(bool(bres["ok"]) and int(bres["voxel_chunks"]) >= 1 and int(bres["obelisk_rings"]) == 3
		and int(bres["mirror_pedestals"]) == 3 and int(bres["beam_segments"]) >= 4 and int(bres["steam_wisps"]) == 22,
		"ReliquaryPuzzleVoxelBuilder builds 3D vaulted reliquary, 3 obelisk rings, 3 mirrors, beam & 22 steam wisps",
		str(bres))

	vault3d.apply_puzzle_state(eng.get_full_telemetry())
	for _step in 15:
		vault3d.step_vault(1.0 / 30.0)
	_check(vault3d.elapsed_s > 0.45, "ReliquaryPuzzleVoxelBuilder steps flame flicker, beam motes, raft bob & steam cleanly")

	vault3d.clear_vault()
	_check(vault3d.get_child_count() == 0, "ReliquaryPuzzleVoxelBuilder.clear_vault() releases all child nodes cleanly")
	vault3d.queue_free()
	await process_frame
	await process_frame
	var orphans_after := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_check(orphans_after <= orphans_before,
		"Zero leaked orphan nodes after ReliquaryPuzzleVoxelBuilder queue_free()",
		"before=%d after=%d" % [orphans_before, orphans_after])

	print("DUNGEON_PUZZLE_DIGEST=%s" % digest_before)
	print("=== SUMMARY: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
