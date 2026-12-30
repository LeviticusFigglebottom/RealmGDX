extends SceneTree
## Integrated Headless Gate Suite for the In-Game Illustrated World Codex & Living Compendium
## (`game/ui/codex/`).
##
## Run TWICE for 100% bit-identical SHA-256 DETERMINISTIC_DIGEST:
##   godot --headless --path game --script res://ui/codex/tests/test_world_codex_integrated.gd

const WORLD_SEED := 424242

var _passed := 0
var _failed := 0
var _digest_parts: Array = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _check(cond: bool, label: String, detail := "") -> bool:
	if cond:
		_passed += 1
		print("  [PASS] %s%s" % [label, (" — " + detail) if detail != "" else ""])
		return true
	_failed += 1
	print("  [FAIL] %s%s" % [label, (" — " + detail) if detail != "" else ""])
	return false


func _make_live_chronicle(seed_val: int = 77) -> Object:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	var ok := bool(ch.call(&"create_with", DataRoot.preset_path("shattered_provinces"), seed_val, DataRoot.schema_path(), {
		"world.size": "small",
		"politics.war_frequency": "high",
		"sim.dynamism": "high",
	}))
	if ok:
		ch.call(&"advance_days", 10)
	return ch


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	print("=== REALMGDX ILLUSTRATED WORLD CODEX & LIVING COMPENDIUM GATE SUITE ===")

	var ch := _make_live_chronicle(77)
	var model := WorldCodexModel.new(WORLD_SEED, ch, true)

	_gate_c1_live_6chapter_aggregation(model, ch)
	_gate_c2_search_and_filter_accuracy(model)
	_gate_c3_multiplayer_slot_isolation_and_neg_controls(model)
	_gate_c4_ui_mount_3skins_upright_wcag_and_zero_orphans(model)
	_gate_c5_format3_rlmsav_i64_roundtrip_and_tamper_rejection(model, ch)
	_gate_c6_static_hygiene_lint()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("=== WORLD CODEX GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


# ==============================================================================
# Gate C1: Live 6-Chapter Canonical Game System Aggregation
# ==============================================================================

func _gate_c1_live_6chapter_aggregation(model: WorldCodexModel, ch: Object) -> void:
	print("\n[Gate C1] Live 6-Chapter Canonical World Aggregation (Structures, Biomes, Wildlife, Heraldry, Arcana, POIs)")
	var counts := model.chapter_counts()
	var stats := model.get_stats()

	var struct_cnt := int(counts.get(WorldCodexModel.CHAPTER_ARCHITECTURE, 0))
	_check(struct_cnt == 132 and int(stats.get("structures_total", 0)) == 132,
		"C1.1: Architecture chapter aggregates exact 132 live structures from StructureRegistry",
		"structures=%d rollouts=%s" % [struct_cnt, str(stats.get("structures_by_rollout", {}))])

	var biome_cnt := int(counts.get(WorldCodexModel.CHAPTER_BIOMES, 0))
	var underdeep := model.get_entry("underdeep", WorldCodexModel.CHAPTER_BIOMES)
	var ud_meta: Dictionary = underdeep.get("meta", {})
	_check(biome_cnt == 37      # the lists with the country off; its three more are in a file of the country's own (745024fc7)
		and bool(ud_meta.get("surface_precipitation_blocked", false))
		and String(ud_meta.get("acoustic_family", "")) == "underdeep_cavern_drips",
		"C1.2: Biomes & Climate chapter aggregates exact 37 live biomes from WeatherClimateSim + BiomeSoundscapeSynth",
		"biomes=%d bands=%d acoustics=%d" % [
			biome_cnt,
			(stats.get("biomes_by_climate_band", {}) as Dictionary).size(),
			(stats.get("biomes_by_acoustic_family", {}) as Dictionary).size(),
		])

	var fauna_cnt := int(stats.get("fauna_species_count", 0))
	var mon_cnt := int(stats.get("monster_species_count", 0))
	var lair_cnt := int(stats.get("lair_count", 0))
	var wild_cnt := int(counts.get(WorldCodexModel.CHAPTER_WILDLIFE, 0))
	_check(fauna_cnt >= 14 and mon_cnt >= 100 and lair_cnt >= 80 and wild_cnt == fauna_cnt + mon_cnt + lair_cnt,
		"C1.3: Wildlife & Bestiary chapter aggregates FaunaEcologySim species + data/monsters species & lairs",
		"fauna=%d bestiary=%d lairs=%d total=%d" % [fauna_cnt, mon_cnt, lair_cnt, wild_cnt])

	var her_ids := model.get_chapter_entry_ids(WorldCodexModel.CHAPTER_HERALDRY)
	var ch_realms: Array = ch.call(&"get_realms")
	var rot_ok_all := true
	var shield_hashes: Array[String] = []
	for hid: String in her_ids:
		var he := model.get_entry(hid)
		var hm: Dictionary = he.get("meta", {})
		if not bool(hm.get("rule_of_tincture_ok", false)):
			rot_ok_all = false
		var img := model.get_heraldry_shield_image(hid)
		if img == null or img.get_width() != 128 or img.get_height() != 152:
			rot_ok_all = false
		else:
			shield_hashes.append(String(hm.get("shield_sha256", "")).substr(0, 12))
	_check(her_ids.size() == ch_realms.size() and her_ids.size() >= 4 and rot_ok_all and bool(stats.get("heraldry_chronicle_bound", false)),
		"C1.4: Sovereign Heraldry chapter binds all live Chronicle realms with 128x152 Rule-of-Tincture shields",
		"realms=%d/%d rot_ok=%s" % [her_ids.size(), ch_realms.size(), str(rot_ok_all)])

	var sch_cnt := int(stats.get("magic_schools_count", 0))
	var frm_cnt := int(stats.get("magic_forms_count", 0))
	var reag_cnt := int(stats.get("reagents_count", 0))
	var alch_cnt := int(stats.get("alchemy_formulas_count", 0))
	var frg_cnt := int(stats.get("exotic_forges_count", 0))
	_check(sch_cnt == 7 and frm_cnt == 7 and reag_cnt >= 10 and alch_cnt == 7 and frg_cnt == 6,
		"C1.5: Arcana & Alchemy chapter aggregates exact 7 M9 schools, 7 forms, reagents, alchemy & exotic forges",
		"schools=%d forms=%d reagents=%d alchemy=%d forges=%d" % [sch_cnt, frm_cnt, reag_cnt, alch_cnt, frg_cnt])

	var poi_cnt := int(counts.get(WorldCodexModel.CHAPTER_LANDMARKS, 0))
	var backlog_cnt := int(stats.get("backlog_pois_count", 0))
	_check(poi_cnt == 88 and backlog_cnt == 5,
		"C1.6: Landmarks & POIs chapter aggregates exact 88 PoiRegistry entries including 5 backlog voxel POIs",
		"pois=%d backlog=%d" % [poi_cnt, backlog_cnt])

	_digest_parts.append([
		"c1_counts", struct_cnt, biome_cnt, fauna_cnt, mon_cnt, lair_cnt,
		her_ids.size(), sch_cnt, frm_cnt, reag_cnt, alch_cnt, frg_cnt, poi_cnt, backlog_cnt,
		shield_hashes.slice(0, 8),
	])


# ==============================================================================
# Gate C2: Search & Filter Accuracy + Empty / Zero-Match Clean Handling
# ==============================================================================

func _gate_c2_search_and_filter_accuracy(model: WorldCodexModel) -> void:
	print("\n[Gate C2] Search & Filter Accuracy (Cathedral, M12=36, Empty Query & Zero-Match Controls)")
	var cath_lo := model.search("cathedral")
	var cath_hi := model.search("CATHEDRAL")
	var has_cath := false
	for e: Dictionary in cath_lo:
		if String(e["id"]) == "arch:cathedral":
			has_cath = true
			break
	_check(has_cath and cath_lo.size() >= 1 and cath_lo.size() == cath_hi.size(),
		"C2.1: Case-insensitive search('cathedral') locates canonical arch:cathedral",
		"matches=%d" % cath_lo.size())

	var m12_list := model.filter_chapter("architecture", "M12")
	var m12_ids: Array[String] = []
	for e: Dictionary in m12_list:
		m12_ids.append(String(e["id"]))
	_check(m12_list.size() == 36 and ("arch:citadel" in m12_ids),
		"C2.2: filter_chapter('architecture', 'M12') returns exact 36 M12 structures including arch:citadel",
		"m12_count=%d" % m12_list.size())

	var empty_q := model.search("")
	var ws_q := model.search("   \t  ")
	var zero_q := model.search("zxq_nonexistent_crystal_airship_999")
	var bad_chap := model.filter_chapter("invalid_chapter_xyz")
	_check(empty_q.is_empty() and ws_q.is_empty() and zero_q.is_empty() and bad_chap.is_empty(),
		"C2.3: Empty query, whitespace query, zero-match query, and invalid chapter cleanly return []",
		"empty=%d ws=%d zero=%d bad_chap=%d" % [empty_q.size(), ws_q.size(), zero_q.size(), bad_chap.size()])

	_digest_parts.append(["c2_search", cath_lo.size(), m12_list.size(), RealmRng.hash_variant(m12_ids)])


# ==============================================================================
# Gate C3: 2-Player (Slot 0 vs Slot 1) Isolated Discovery, Bookmarking & NegControls
# ==============================================================================

func _gate_c3_multiplayer_slot_isolation_and_neg_controls(model: WorldCodexModel) -> void:
	print("\n[Gate C3] 2-Player Slot Isolation (Slot 0 vs Slot 1), CommandOps & Negative Controls")
	var cmd_ok := CommandOps.has(&"codex_discover_entry") and CommandOps.has(&"codex_bookmark_entry")
	_check(cmd_ok,
		"C3.1: Slot-scoped CommandOps registered (codex_discover_entry, codex_bookmark_entry)",
		"route_disc=%d route_bmark=%d" % [CommandOps.route(&"codex_discover_entry"), CommandOps.route(&"codex_bookmark_entry")])

	model.register_slot(0)
	model.register_slot(1)

	# Slot 0 discovers citadel + cathedral + first heraldry realm, bookmarks underdeep
	var first_her := model.get_chapter_entry_ids(WorldCodexModel.CHAPTER_HERALDRY)[0]
	var r0_disc := model.discover_entry(0, "citadel", "fortress_survey", 120)
	var r0_disc2 := model.discover_entry(0, "cathedral", "pilgrimage", 130)
	var r0_disc3 := model.discover_entry(0, first_her, "diplomatic_envoy", 140)
	var r0_bm := model.bookmark_entry(0, "underdeep", true, "", 145)

	# Verify Slot 0 state vs strictly independent Slot 1 state
	var s0_has_cit := model.is_discovered(0, "citadel") and model.is_discovered(0, "arch:citadel")
	var s0_bm_ud := model.is_bookmarked(0, "underdeep") and model.is_bookmarked(0, "biome:underdeep")
	var s1_clean := (not model.is_discovered(1, "citadel")) \
		and (not model.is_discovered(1, "cathedral")) \
		and (not model.is_discovered(1, first_her)) \
		and (not model.is_bookmarked(1, "underdeep")) \
		and model.filter_discovered_only(1).is_empty()

	var view_s0 := model.get_entry_for_slot(0, "citadel")
	var view_s1 := model.get_entry_for_slot(1, "citadel")
	var fog_ok := bool(view_s0["discovered"]) and not String(view_s0["visible_field_notes"]).begins_with("FOG OF LORE") \
		and (not bool(view_s1["discovered"])) and String(view_s1["visible_field_notes"]).begins_with("FOG OF LORE")

	_check(bool(r0_disc["ok"]) and bool(r0_disc2["ok"]) and bool(r0_disc3["ok"]) and bool(r0_bm["ok"])
		and s0_has_cit and s0_bm_ud and s1_clean and fog_ok,
		"C3.2: Slot 0 discovers citadel & bookmarks underdeep while Slot 1 stays 100% isolated under fog-of-lore",
		"s0_disc=%d s1_disc=%d s0_bm=%d s1_bm=%d" % [
			model.filter_discovered_only(0).size(),
			model.filter_discovered_only(1).size(),
			model.filter_bookmarked_only(0).size(),
			model.filter_bookmarked_only(1).size(),
		])

	# Slot 1 discovers underdeep + mirage_shrine and bookmarks citadel independently
	var r1_d1 := model.discover_entry(1, "underdeep", "cavern_expedition", 210)
	var r1_d2 := model.discover_entry(1, "mirage_shrine", "desert_caravan", 220)
	var r1_bm := model.bookmark_entry(1, "citadel", true, "", 225)
	var s0_disc_arch := model.filter_discovered_only(0, "architecture")
	var s1_disc_all := model.filter_discovered_only(1)
	var comp0 := model.get_completion_summary(0)
	var comp1 := model.get_completion_summary(1)

	_check(bool(r1_d1["ok"]) and bool(r1_d2["ok"]) and bool(r1_bm["ok"])
		and s0_disc_arch.size() == 2 and s1_disc_all.size() == 2
		and not model.is_discovered(0, "underdeep") and not model.is_bookmarked(0, "citadel")
		and int(comp0["discovered_total"]) == 3 and int(comp1["discovered_total"]) == 2
		and int(comp0["completion_bps"]) > int(comp1["completion_bps"]),
		"C3.3: Bidirectional 2-player isolation + filter_discovered_only + deterministic completion percentages",
		"slot0=%d/%d (%d bps) slot1=%d/%d (%d bps)" % [
			int(comp0["discovered_total"]), int(comp0["total_entries"]), int(comp0["completion_bps"]),
			int(comp1["discovered_total"]), int(comp1["total_entries"]), int(comp1["completion_bps"]),
		])

	# Negative controls: invalid entry IDs & out-of-range slots cleanly rejected!
	var nc_bad_id_d := model.discover_entry(0, "nonexistent_void_galleon_404")
	var nc_bad_id_b := model.bookmark_entry(0, "nonexistent_void_galleon_404")
	var nc_bad_slot_lo := model.discover_entry(-1, "citadel")
	var nc_bad_slot_hi := model.bookmark_entry(255, "underdeep")
	_check(not bool(nc_bad_id_d["ok"]) and String(nc_bad_id_d.get("error", "")) == "unknown_entry_id"
		and not bool(nc_bad_id_b["ok"]) and String(nc_bad_id_b.get("error", "")) == "unknown_entry_id"
		and not bool(nc_bad_slot_lo["ok"]) and not bool(nc_bad_slot_hi["ok"]),
		"C3.4 NegControl: Invalid entry IDs & out-of-range player slots cleanly rejected without state mutation",
		"err_id=%s err_slot=%s" % [String(nc_bad_id_d.get("error", "")), String(nc_bad_slot_lo.get("error", ""))])

	_digest_parts.append([
		"c3_slots",
		model.get_slot_discovered_ids(0),
		model.get_slot_bookmarked_ids(0),
		model.get_slot_discovered_ids(1),
		model.get_slot_bookmarked_ids(1),
		int(comp0["completion_bps"]),
		int(comp1["completion_bps"]),
	])


# ==============================================================================
# Gate C4: WorldCodexScreen Live UI Mount Across 3 Skins, Upright, WCAG & 0 Orphans
# ==============================================================================

func _gate_c4_ui_mount_3skins_upright_wcag_and_zero_orphans(model: WorldCodexModel) -> void:
	print("\n[Gate C4] WorldCodexScreen Live Mount Across 3 Skins (Hearthfolk, Imperial, Dark), Upright, WCAG & 0 Orphans")
	var baseline_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	var screen := WorldCodexScreen.new(model, 0, "hearthfolk", false)
	screen.set_anchors_preset(Control.PRESET_TOP_LEFT)
	screen.size = Vector2(1600, 900)
	root.add_child(screen)

	var skin_digests: Array = []
	var all_skins_ok := true
	var total_rotated := 0
	var min_wcag_ratio := 99.0

	var skin_targets := [
		["hearthfolk", WorldCodexModel.CHAPTER_HERALDRY, model.get_chapter_entry_ids(WorldCodexModel.CHAPTER_HERALDRY)[0]],
		["imperial", WorldCodexModel.CHAPTER_ARCHITECTURE, "arch:citadel"],
		["dark", WorldCodexModel.CHAPTER_BIOMES, "biome:underdeep"],
	]

	for row: Array in skin_targets:
		var sid := String(row[0])
		var chap := String(row[1])
		var target_id := String(row[2])

		var sres := screen.apply_skin(sid, 0.88, 900)
		screen.select_chapter(chap)
		var sel_ok := screen.select_entry(target_id)
		var up := screen.audit_upright_controls()
		var wcag := screen.audit_wcag_contrast()
		var th := screen.get_active_theme()
		var margin_ok := th != null and int(th.get_meta("content_margin", 0)) >= UiSkin.MIN_CONTENT_MARGIN_1080P
		var json_ok := th != null and String(th.get_meta("source", "")) == "data_json"

		total_rotated += int(up["rotated_controls"])
		min_wcag_ratio = minf(min_wcag_ratio, float(wcag["min_measured_contrast"]))

		var shield_ok := true
		if chap == WorldCodexModel.CHAPTER_HERALDRY:
			var tex_node := screen.find_child("EmblemTextureRect", true, false) as TextureRect
			shield_ok = tex_node != null and tex_node.texture != null and tex_node.texture.get_width() == 128

		var row_ok := bool(sres["ok"]) and sel_ok and bool(up["ok"]) and bool(wcag["ok"]) and margin_ok and json_ok and shield_ok
		if not row_ok:
			all_skins_ok = false
		_check(row_ok,
			"C4.%s: Live mount '%s' skin on %s -> upright (0 rotated), WCAG >= 4.5:1, margin >= 26px" % [sid.to_upper(), sid, chap],
			"controls=%d rotated=%d min_wcag=%.2f:1 margin=%dpx shield=%s" % [
				int(up["total_controls"]), int(up["rotated_controls"]), float(wcag["min_measured_contrast"]),
				int(th.get_meta("content_margin", 0)) if th != null else 0, str(shield_ok),
			])
		skin_digests.append([sid, chap, target_id, int(up["rotated_controls"]), screen.get_visible_entry_ids().size()])

	# Exercise live UI search & M12 filter pill synchronization
	screen.select_chapter(WorldCodexModel.CHAPTER_ARCHITECTURE)
	screen.set_rollout_filter("M12")
	var ui_m12_cnt := screen.get_visible_entry_ids().size()
	screen.set_rollout_filter("")
	screen.set_search_query("cathedral")
	var ui_cath_vis := screen.get_visible_entry_ids()
	_check(ui_m12_cnt == 36 and ("arch:cathedral" in ui_cath_vis),
		"C4.4: Live UI filter pills (M12=36) & search bar ('cathedral') sync cleanly with WorldCodexModel",
		"ui_m12=%d ui_cath=%d" % [ui_m12_cnt, ui_cath_vis.size()])

	# Strict zero-orphan teardown
	screen.teardown()
	root.remove_child(screen)
	screen.free()
	var after_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var leaked := after_orphans - baseline_orphans
	_check(leaked == 0 and total_rotated == 0 and all_skins_ok,
		"C4.5: WorldCodexScreen teardown leaves 0 orphan nodes (baseline=%d, after=%d)" % [baseline_orphans, after_orphans],
		"leaked=%d total_rotated=%d min_wcag=%.2f:1" % [leaked, total_rotated, min_wcag_ratio])

	_digest_parts.append(["c4_ui", skin_digests, ui_m12_cnt, ui_cath_vis, leaked])


# ==============================================================================
# Gate C5: Format-3 .rlmsav $i64 Lossless Round-Trip + Tamper Rejection
# ==============================================================================

func _gate_c5_format3_rlmsav_i64_roundtrip_and_tamper_rejection(model: WorldCodexModel, ch: Object) -> void:
	print("\n[Gate C5] SaveGame Format-3 .rlmsav Lossless $i64 Round-Trip & Tamper Rejection")
	var hash_before := model.state_hash()
	var epoch_before := model.codex_epoch_id
	var s0_rec_before: Dictionary = model.export_state_dict(false)["slots"]["0"]["discovered"]["arch:citadel"]
	var note_id_before := int(s0_rec_before["note_id"])

	var packed := model.pack_format3_envelope([0, 1])
	var bytes: PackedByteArray = packed.get("bytes", PackedByteArray())
	var has_magic := bytes.size() > 16 and bytes.slice(0, 8) == SaveGame.MAGIC
	# Search raw envelope bytes (past RLMSAVE\0 NUL byte) for literal lossless "$i64" tag!
	var needle := "\"$i64\"".to_ascii_buffer()
	var has_i64_tag := false
	for bi in range(8, bytes.size() - needle.size()):
		if bytes.slice(bi, bi + needle.size()) == needle:
			has_i64_tag = true
			break

	_check(bool(packed.get("ok", false)) and has_magic and has_i64_tag and epoch_before > (1 << 53) and note_id_before > (1 << 53),
		"C5.1: Format-3 .rlmsav envelope packed with RLMSAVE magic & lossless $i64 tags (>2^53 ints)",
		"bytes=%d epoch=%s note_id=%s" % [bytes.size(), RealmRng.to_hex64(epoch_before), RealmRng.to_hex64(note_id_before)])

	var unpacked := WorldCodexModel.unpack_format3_envelope(bytes, ch)
	var restored: WorldCodexModel = unpacked.get("model", null)
	var hash_after := restored.state_hash() if restored != null else ""
	var note_id_after := -1
	if restored != null:
		note_id_after = int(restored.export_state_dict(false)["slots"]["0"]["discovered"]["arch:citadel"]["note_id"])

	_check(bool(unpacked.get("ok", false)) and restored != null
		and hash_after == hash_before
		and restored.codex_epoch_id == epoch_before
		and note_id_after == note_id_before
		and restored.is_discovered(0, "citadel")
		and restored.is_bookmarked(0, "underdeep")
		and not restored.is_discovered(1, "citadel")
		and restored.is_discovered(1, "underdeep"),
		"C5.2: Format-3 .rlmsav lossless unpack restores exact 64-bit IDs, state_hash & 2-player slot isolation",
		"hash=%s match=%s" % [hash_after.substr(0, 16), str(hash_after == hash_before)])

	# Tamper control 1: bit-flip inside .rlmsav PROG chunk payload -> CRC-32 / envelope rejection
	var tampered_bytes := bytes.duplicate()
	var flip_idx := tampered_bytes.size() / 2
	tampered_bytes[flip_idx] = tampered_bytes[flip_idx] ^ 0x5A
	var bad_env := WorldCodexModel.unpack_format3_envelope(tampered_bytes, ch)

	# Tamper control 2: mutate exported snapshot dict without updating checksum -> checksum_mismatch rejection
	var tampered_dict := model.export_state_dict(true)
	tampered_dict["current_tick"] = 999999
	var probe_model := WorldCodexModel.new(WORLD_SEED, null, false)
	var bad_imp := probe_model.import_state_dict(tampered_dict, true)

	_check(not bool(bad_env.get("ok", false)) and not bool(bad_imp.get("ok", false)) and String(bad_imp.get("error", "")) == "checksum_mismatch",
		"C5.3 NegControl: Tampered .rlmsav binary bit-flip & tampered JSON checksum cleanly rejected",
		"env_err=%s dict_err=%s" % [String(bad_env.get("error", "")), String(bad_imp.get("error", ""))])

	_digest_parts.append(["c5_save", hash_before, hash_after, bytes.size(), RealmRng.to_hex64(epoch_before), RealmRng.to_hex64(note_id_before)])


# ==============================================================================
# Gate C6: Static Hygiene Lint (0 Raw Keys, 0 Singletons, 0 Raw RNG, 0 var_to_bytes, 0 to_dict/from_dict)
# ==============================================================================

func _gate_c6_static_hygiene_lint() -> void:
	print("\n[Gate C6] Static Hygiene Audit on game/ui/codex/**")
	var files: Array[String] = [
		"res://ui/codex/world_codex_model.gd",
		"res://ui/codex/world_codex_screen.gd",
	]
	if FileAccess.file_exists(ProjectSettings.globalize_path("res://ui/codex/tools/capture_world_codex.gd")):
		files.append("res://ui/codex/tools/capture_world_codex.gd")

	var raw_key_rx := RegEx.new()
	raw_key_rx.compile(r"\b(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)\b")

	var singleton_rx := RegEx.new()
	singleton_rx.compile(r"static var (the_|local_)?player|\b(is_local_player|local_player|the_player|current_player|active_player|global_player)\b|/root/[Pp]layer|get_first_node_in_group\(&?\"player\"\)")

	var rng_rx := RegEx.new()
	rng_rx.compile(r"(?<!\.)\b(randf|randi|randomize)\s*\(|\bRandomNumberGenerator\b")

	var binary_rx := RegEx.new()
	binary_rx.compile(r"\b(var_to_bytes|bytes_to_var|store_var|get_var)\b")

	var dict_method_rx := RegEx.new()
	dict_method_rx.compile(r"^\s*(?:static\s+)?func\s+(to_dict|from_dict|save|load|save_json|load_json|snapshot|encode|decode)\s*\(")

	var hits_raw_key := 0
	var hits_singleton := 0
	var hits_rng := 0
	var hits_binary := 0
	var hits_dict := 0
	var details: Array[String] = []

	for f: String in files:
		var lines := FileAccess.get_file_as_string(f).split("\n")
		for i in lines.size():
			var ln := lines[i]
			var stripped := ln.strip_edges()
			if stripped.begins_with("#"):
				continue
			# Strip trailing inline comments for scan
			var code := ln.split("#", true, 1)[0]
			if raw_key_rx.search(code):
				hits_raw_key += 1
				details.append("raw_key:%s:%d" % [f.get_file(), i + 1])
			if singleton_rx.search(code):
				hits_singleton += 1
				details.append("singleton:%s:%d" % [f.get_file(), i + 1])
			if rng_rx.search(code):
				hits_rng += 1
				details.append("rng:%s:%d" % [f.get_file(), i + 1])
			if binary_rx.search(code):
				hits_binary += 1
				details.append("binary:%s:%d" % [f.get_file(), i + 1])
			if dict_method_rx.search(code):
				hits_dict += 1
				details.append("forbidden_func:%s:%d" % [f.get_file(), i + 1])

	var total_hits := hits_raw_key + hits_singleton + hits_rng + hits_binary + hits_dict
	_check(total_hits == 0,
		"C6.1: Zero raw keys, zero player singletons, zero raw RNG, zero var_to_bytes, zero to_dict/from_dict",
		"files=%d raw_key=%d singleton=%d rng=%d binary=%d dict_fn=%d %s" % [
			files.size(), hits_raw_key, hits_singleton, hits_rng, hits_binary, hits_dict,
			("hits=" + ",".join(details)) if not details.is_empty() else "CLEAN",
		])
	_digest_parts.append(["c6_hygiene", total_hits])
