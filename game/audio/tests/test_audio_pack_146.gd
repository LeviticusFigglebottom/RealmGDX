extends SceneTree
## Comprehensive Headless Verification Suite for the Complete 146-Sound Combat, Magic,
## MatterSim, Surface, Biome Ambience & UI Audio Pack (JOB-034).
##
## Verifies:
##   1. All 146/146 entries in game/audio/sounds.json exist on disk, load via SoundBank as
##      valid AudioStreamMP3 with get_length() > 0.05, exact loop flags, and 146/146 unique
##      non-empty MP3 byte streams.
##   2. SoundBank resolves EVERY required audio_audit domain (32 weapon phases, 12 armour
##      materials, 18 spell phases, 7 MatterSim reactions, 38 actor body hurt/death tags,
##      12 biome families, 7 UI cues, 11 on-disk surface cues) directly from disk MP3s.
##   3. WorldAudioBridge dispatches cues cleanly across weapon families (swing/hit/block/parry),
##      armour materials, actor vocalizations, 9 spell schools, 7 MatterSim reactions, 12 biomes,
##      and 7 medieval UI cues with 0 errors and 0 orphan nodes.
##   4. Static hygiene check (0 raw keys, 0 player singletons, 0 raw RNG).
##   5. Bit-identical DETERMINISTIC_DIGEST across repeated headless runs.
##
## Run headless:
##   godot --headless --path game -s res://audio/tests/test_audio_pack_146.gd

const TEST_SEED := 146034

var _passed := 0
var _failed := 0
var _digest_payload: Dictionary = {}


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		printerr("FAIL [%s]%s" % [label, (": " + detail) if detail != "" else ""])


func _mp3_sha256(mp3: AudioStreamMP3) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(mp3.data)
	return ctx.finish().hex_encode()


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	var orphans_before := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	var prefs := ClientPrefsStore.new(true)
	var bank := SoundBank.new()
	root.add_child(bank)
	var load_res := bank.setup(SoundBank.DEFAULT_SOUNDS_JSON, SoundBank.DEFAULT_REQUESTS_REL, prefs, 0)
	_check(bool(load_res["ok"]), "init.manifests_loaded")
	_check(int(load_res["existing_count"]) == 146, "init.sounds_json_146", "got %d" % int(load_res["existing_count"]))
	_check(int(load_res["requests_count"]) == 0, "init.requests_queue_empty", "got %d" % int(load_res["requests_count"]))
	_check(bank.entry_count() == 146, "init.bank_total_146", "got %d" % bank.entry_count())

	_test_all_146_disk_mp3s(bank)
	_test_all_domain_covers_resolved(bank)
	_test_world_audio_bridge_full_dispatch(bank, prefs)
	_test_static_hygiene()

	bank.unbridge_all_material_audio()
	bank.clear_cache()
	root.remove_child(bank)
	bank.free()

	var orphans_after := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var orphan_delta := orphans_after - orphans_before
	_check(orphan_delta == 0, "teardown.zero_orphan_nodes", "before=%d after=%d delta=%d" % [orphans_before, orphans_after, orphan_delta])
	_digest_payload["orphan_delta"] = orphan_delta

	var digest := RealmRng.hash_variant(_digest_payload)
	print("AUDIO_PACK_146_TESTS: passed=%d failed=%d" % [_passed, _failed])
	print("DETERMINISTIC_DIGEST=%s" % digest)
	quit(0 if _failed == 0 else 1)


# ==============================================================================
# 1. All 146/146 sounds.json Entries Load On-Disk as Valid AudioStreamMP3
# ==============================================================================

func _test_all_146_disk_mp3s(bank: SoundBank) -> void:
	var cues := bank.existing_cues()
	_check(cues.size() == 146, "pack146.cue_count_146", "got %d" % cues.size())
	_check(bank.cues_by_kind("music").size() == 4, "pack146.kind_music_4", "got %d" % bank.cues_by_kind("music").size())
	_check(bank.cues_by_kind("amb").size() == 20, "pack146.kind_amb_20", "got %d" % bank.cues_by_kind("amb").size())
	_check(bank.cues_by_kind("loop").size() == 15, "pack146.kind_loop_15", "got %d" % bank.cues_by_kind("loop").size())
	_check(bank.cues_by_kind("sfx").size() == 107, "pack146.kind_sfx_107", "got %d" % bank.cues_by_kind("sfx").size())

	var file_exists_ok := 0
	var mp3_loaded_ok := 0
	var length_ok := 0
	var loop_flag_ok := 0
	var unique_shas: Dictionary = {}
	var ordered_hashes: PackedStringArray = PackedStringArray()

	for cue: StringName in cues:
		var path := bank.asset_path_for(cue)
		if FileAccess.file_exists(path):
			file_exists_ok += 1
		else:
			printerr("MISSING MP3 FILE: %s (%s)" % [String(cue), path])
			continue

		var info := bank.resolve_stream_info(cue, TEST_SEED, 0, 0)
		var st: AudioStream = info.get("stream", null) as AudioStream
		var kind := String(info.get("kind", "sfx"))
		var want_loop := (kind == "music" or kind == "amb" or kind == "loop")
		if String(info.get("source", "")) == "disk" and st is AudioStreamMP3:
			mp3_loaded_ok += 1
			var mp3 := st as AudioStreamMP3
			var len_s := mp3.get_length()
			if len_s > 0.05 and not mp3.data.is_empty():
				length_ok += 1
			else:
				printerr("INVALID MP3 LENGTH: %s len=%.4f bytes=%d" % [String(cue), len_s, mp3.data.size()])
			if mp3.loop == want_loop:
				loop_flag_ok += 1
			else:
				printerr("WRONG LOOP FLAG: %s kind=%s loop=%s" % [String(cue), kind, str(mp3.loop)])
			var sha := _mp3_sha256(mp3)
			unique_shas[sha] = String(cue)
			ordered_hashes.append("%s:%s:%d" % [String(cue), sha, 1 if mp3.loop else 0])
		else:
			printerr("NOT DISK MP3: %s source=%s type=%s" % [String(cue), String(info.get("source", "")), str(st)])

	_check(file_exists_ok == 146, "pack146.all_146_files_on_disk", "%d/146" % file_exists_ok)
	_check(mp3_loaded_ok == 146, "pack146.all_146_loaded_as_mp3", "%d/146" % mp3_loaded_ok)
	_check(length_ok == 146, "pack146.all_146_length_gt_0_05s", "%d/146" % length_ok)
	_check(loop_flag_ok == 146, "pack146.all_146_loop_flags_exact", "%d/146" % loop_flag_ok)
	_check(unique_shas.size() == 146, "pack146.all_146_unique_mp3_bytes", "unique=%d/146" % unique_shas.size())

	_digest_payload["mp3_pack_146"] = "\n".join(ordered_hashes)


# ==============================================================================
# 2. SoundBank Resolves Every Required Gameplay Category From Disk Without Gaps
# ==============================================================================

func _test_all_domain_covers_resolved(bank: SoundBank) -> void:
	var required_tags: Array[String] = []

	# 8 weapon families x 4 phases = 32
	for fam: String in ["blade", "short", "heavy", "blunt", "polearm", "ranged", "thrown", "unarmed"]:
		for ph: String in ["swing", "hit", "block", "parry"]:
			required_tags.append("weapon:%s:%s" % [fam, ph])

	# 12 armour materials
	for mat: String in [
		"flesh", "gear.fiber", "gear.hide", "gear.hardened_hide", "gear.fur",
		"gear.timber", "gear.bone", "gear.chitin", "gear.ferrous",
		"gear.ferrous_fine", "gear.alloy_soft", "gear.noble",
	]:
		required_tags.append("armour:%s" % mat)

	# 9 spell schools x 2 phases = 18
	for sch: String in ["heat", "cold", "charge", "water", "earth", "air", "rot", "sanctity", "mind"]:
		required_tags.append("spell:%s:cast" % sch)
		required_tags.append("spell:%s:impact" % sch)

	# 7 MatterSim reactions
	for rxn: String in ["ignition", "fire_spread", "quench_steam", "freeze", "electric_arc", "corrosion", "sanctity_ward"]:
		required_tags.append("matter:%s" % rxn)

	# 19 body plans (humanoid + 18 data/monsters/bodies.json) x 2 phases = 38
	var bodies_raw: Variant = DataRoot.load_json("monsters/bodies.json")
	var body_ids: Array[String] = ["humanoid"]
	if bodies_raw is Dictionary and (bodies_raw as Dictionary).get("plans") is Dictionary:
		var plans: Dictionary = (bodies_raw as Dictionary)["plans"]
		var keys := plans.keys()
		keys.sort()
		for bk: Variant in keys:
			var s := String(bk)
			if not (s in body_ids):
				body_ids.append(s)
	_check(body_ids.size() == 19, "covers.body_plans_count_19", "got %d" % body_ids.size())
	for bid: String in body_ids:
		required_tags.append("body:%s:hurt" % bid)
		required_tags.append("body:%s:death" % bid)

	# 12 biome families
	for bfam: String in [
		"temperate", "highland", "wetland", "dark", "coastal", "cold",
		"arid", "hot", "volcanic", "arcane", "tropical", "subterranean",
	]:
		required_tags.append("biome:%s" % bfam)

	# 7 UI cues
	for ui_tag: String in ["panel_open", "panel_close", "hover_click", "parchment_turn", "coin_clink", "toast_notice", "level_unlock"]:
		required_tags.append("ui:%s" % ui_tag)

	# 11 on-disk surface cues
	for surf_tag: String in [
		"step_stone", "land_stone", "step_wood", "land_wood", "impact_wood",
		"step_dirt", "clang_metal", "thud_cloth", "step_grass", "step_water", "splash",
	]:
		required_tags.append("surface:%s" % surf_tag)

	var resolved_ok := 0
	var cover_digest: Dictionary = {}
	for tag: String in required_tags:
		var cue := bank.resolve_cover(tag, TEST_SEED, 0, 0)
		if cue == &"" and tag.begins_with("surface:"):
			cue = bank.resolve_cue_name(StringName(tag.substr(8)), TEST_SEED, 0, 0)
		var info := bank.resolve_stream_info(cue, TEST_SEED, 0, 0)
		var mp3 := info.get("stream", null) as AudioStreamMP3
		if cue != &"" and String(info.get("source", "")) == "disk" and mp3 != null and mp3.get_length() > 0.05:
			resolved_ok += 1
			cover_digest[tag] = String(info["resolved_name"])
		else:
			printerr("COVER FAIL %s -> cue=%s source=%s" % [tag, String(cue), String(info.get("source", ""))])

	_check(resolved_ok == required_tags.size(), "covers.all_137_domain_tags_resolved_disk_mp3", "%d/%d" % [resolved_ok, required_tags.size()])
	_digest_payload["domain_covers"] = cover_digest


# ==============================================================================
# 3. WorldAudioBridge Full Dispatch Across Combat, Magic, MatterSim, Biomes & UI
# ==============================================================================

func _test_world_audio_bridge_full_dispatch(bank: SoundBank, prefs: ClientPrefsStore) -> void:
	var bridge := WorldAudioBridge.new()
	bridge.auto_tick = false
	root.add_child(bridge)
	bridge.setup(bank, prefs, 0, TEST_SEED)

	var dispatch_trace: PackedStringArray = PackedStringArray()

	# A. Weapon swings, hits, parries & blocks
	var w_ok := 0
	var fams: Array[StringName] = [&"blade", &"short", &"heavy", &"blunt", &"polearm", &"ranged", &"thrown", &"unarmed"]
	for f: StringName in fams:
		var r := bridge.on_weapon_swing(f, Vector3(1, 0, 1), f == &"heavy", 0, 101)
		var mp3 := r.get("stream", null) as AudioStreamMP3
		if bool(r.get("ok", false)) and String(r.get("source", "")) == "disk" and mp3 != null and mp3.get_length() > 0.05:
			w_ok += 1
			dispatch_trace.append("swing:%s->%s:%.4f" % [String(f), String(r["resolved_name"]), float(r["pitch"])])
	_check(w_ok == fams.size(), "bridge.all_8_weapon_swings_disk_mp3", "%d/%d" % [w_ok, fams.size()])

	var arm_ok := 0
	var mats: Array[String] = ["flesh", "gear.fiber", "gear.hide", "gear.ferrous", "gear.bone", "gear.timber"]
	for m: String in mats:
		var r := bridge.on_combat_hit(m, Vector3(2, 1, 2), 0)
		var mp3 := r.get("stream", null) as AudioStreamMP3
		if bool(r.get("ok", false)) and String(r.get("source", "")) == "disk" and mp3 != null and mp3.get_length() > 0.05:
			arm_ok += 1
			dispatch_trace.append("hit:%s->%s" % [m, String(r["resolved_name"])])
	_check(arm_ok == mats.size(), "bridge.all_6_armour_hits_disk_mp3", "%d/%d" % [arm_ok, mats.size()])

	var r_parry := bridge.on_combat_parry(&"blade", Vector3(1, 1, 0), 0, 101)
	var r_blk_m := bridge.on_combat_block("metal", Vector3(1, 1, 0), false, 0, 101)
	var r_blk_w := bridge.on_combat_block("gear.timber", Vector3(1, 1, 0), true, 0, 101)
	_check(
		r_parry.get("resolved_name", &"") == &"combat_parry" and String(r_parry.get("source", "")) == "disk"
		and r_blk_m.get("resolved_name", &"") == &"clang_metal" and String(r_blk_m.get("source", "")) == "disk"
		and r_blk_w.get("resolved_name", &"") == &"impact_wood" and String(r_blk_w.get("source", "")) == "disk",
		"bridge.parry_and_block_helpers_disk_mp3"
	)
	dispatch_trace.append("parry->%s|blk_m->%s|blk_w->%s" % [String(r_parry["resolved_name"]), String(r_blk_m["resolved_name"]), String(r_blk_w["resolved_name"])])

	# B. Actor hurt/death across all 8 body families
	var voc_ok := 0
	var body_fams: Array[String] = ["humanoid", "beast", "reptile", "insect", "spirit", "avian", "ooze", "construct"]
	for bf: String in body_fams:
		for ph: String in ["hurt", "death"]:
			var r := bridge.on_actor_vocal(bf, ph, Vector3(0, 1, 0), 0, 202)
			var mp3 := r.get("stream", null) as AudioStreamMP3
			if bool(r.get("ok", false)) and String(r.get("source", "")) == "disk" and mp3 != null and mp3.get_length() > 0.05:
				voc_ok += 1
				dispatch_trace.append("vocal:%s:%s->%s" % [bf, ph, String(r["resolved_name"])])
	_check(voc_ok == body_fams.size() * 2, "bridge.all_16_actor_vocals_disk_mp3", "%d/%d" % [voc_ok, body_fams.size() * 2])

	# C. All 9 magic spell schools (cast & impact)
	var sp_ok := 0
	var schools: Array[String] = ["heat", "cold", "charge", "water", "earth", "air", "rot", "sanctity", "mind"]
	for sch: String in schools:
		for ph: String in ["cast", "impact"]:
			var r := bridge.on_spell_event(sch, ph, Vector3(3, 1, 3), 0)
			var mp3 := r.get("stream", null) as AudioStreamMP3
			if bool(r.get("ok", false)) and String(r.get("source", "")) == "disk" and mp3 != null and mp3.get_length() > 0.05:
				sp_ok += 1
				dispatch_trace.append("spell:%s:%s->%s" % [sch, ph, String(r["resolved_name"])])
	_check(sp_ok == 18, "bridge.all_18_spell_events_disk_mp3", "%d/18" % sp_ok)

	# D. All 7 MatterSim reactions
	var mat_ok := 0
	var rxns: Array[StringName] = [&"ignition", &"fire_spread", &"quench_steam", &"freeze", &"electric_arc", &"corrosion", &"sanctity_ward"]
	for rxn: StringName in rxns:
		var r := bridge.on_matter_reaction(rxn, Vector3(4, 0, 4), 0)
		var mp3 := r.get("stream", null) as AudioStreamMP3
		if bool(r.get("ok", false)) and String(r.get("source", "")) == "disk" and mp3 != null and mp3.get_length() > 0.05:
			mat_ok += 1
			dispatch_trace.append("matter:%s->%s" % [String(rxn), String(r["resolved_name"])])
	_check(mat_ok == 7, "bridge.all_7_matter_reactions_disk_mp3", "%d/7" % mat_ok)

	# E. All 12 biome families ambience crossfades
	var bio_ok := 0
	var biomes: Array[String] = [
		"temperate", "highland", "wetland", "dark", "coastal", "cold",
		"arid", "hot", "volcanic", "arcane", "tropical", "subterranean",
	]
	for b: String in biomes:
		var r := bridge.set_biome_ambience(b, 1.0)
		var mp3 := r.get("stream", null) as AudioStreamMP3
		if bool(r.get("ok", false)) and String(r.get("source", "")) == "disk" and mp3 != null and mp3.loop and mp3.get_length() >= 10.0:
			bio_ok += 1
			dispatch_trace.append("biome:%s->%s" % [b, String(r["resolved_name"])])
	bridge.set_biome_ambience("", 0.0)
	_check(bio_ok == 12, "bridge.all_12_biome_ambiences_looping_disk_mp3", "%d/12" % bio_ok)

	# F. All 7 UI events (panel open/close, click, coin clink, notice, level unlock, parchment)
	var ui_ok := 0
	var ui_actions: Array[StringName] = [&"click", &"panel_open", &"panel_close", &"coin_clink", &"toast_notice", &"level_unlock", &"parchment_turn"]
	for act: StringName in ui_actions:
		var r := bridge.on_ui_event(act, 0, -1.0)
		var mp3 := r.get("stream", null) as AudioStreamMP3
		if bool(r.get("ok", false)) and String(r.get("source", "")) == "disk" and mp3 != null and mp3.get_length() > 0.05:
			ui_ok += 1
			dispatch_trace.append("ui:%s->%s:%.4f" % [String(act), String(r["resolved_name"]), float(r["pitch"])])
	_check(ui_ok == 7, "bridge.all_7_ui_cues_disk_mp3", "%d/7" % ui_ok)

	bridge.detach_all()
	root.remove_child(bridge)
	bridge.free()

	_digest_payload["bridge_dispatch"] = "\n".join(dispatch_trace)


# ==============================================================================
# 4. Static Hygiene Scan (0 Raw Keys, 0 Player Singletons, 0 Raw RNG)
# ==============================================================================

func _test_static_hygiene() -> void:
	var targets := ["res://audio/sound_bank.gd", "res://audio/world_audio_bridge.gd"]
	var raw_key_re := RegEx.new()
	raw_key_re.compile(r"\b(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)\b")
	var rng_re := RegEx.new()
	rng_re.compile(r"\b(randf|randi|randfn|randf_range|randi_range|pick_random|randomize|RandomNumberGenerator)\b")
	var singleton_patterns := [
		r"static var (the_)?player\b",
		r"static var (local_)?(player|controller)s?\s*[:=]",
		r"static var player_\w+",
		r"/root/(Player|player)",
		r"get_first_node_in_group",
		r"add_to_group\(&?\"player\"\)",
		r"\b(is_local_player|local_player)\b",
	]
	var s_regs: Array[RegEx] = []
	for pat: String in singleton_patterns:
		var r := RegEx.new()
		r.compile(pat)
		s_regs.append(r)

	for path: String in targets:
		var src := FileAccess.get_file_as_string(path)
		var fname := path.get_file()
		var key_hits := 0
		var rng_hits := 0
		var sing_hits := 0
		for line: String in src.split("\n"):
			var trimmed := line.strip_edges()
			if trimmed.begins_with("#"):
				continue
			if raw_key_re.search(trimmed) != null:
				key_hits += 1
			if rng_re.search(trimmed) != null:
				rng_hits += 1
			for sr: RegEx in s_regs:
				if sr.search(trimmed) != null:
					sing_hits += 1
		_check(key_hits == 0, "static.zero_raw_keys.%s" % fname, "hits=%d" % key_hits)
		_check(rng_hits == 0, "static.zero_raw_rng.%s" % fname, "hits=%d" % rng_hits)
		_check(sing_hits == 0, "static.zero_player_singleton.%s" % fname, "hits=%d" % sing_hits)
