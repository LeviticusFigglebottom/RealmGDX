extends SceneTree
## Comprehensive headless verification suite for Step 4e Runtime Audio Bank &
## Procedural Batch-1 Foley Synthesizer (JOB-034, GAPS G-26 & G-33).
##
## Covers:
##   1. Unified manifest loading (71 sounds.json + 75 data/audio/sound_requests.json = 146 cues),
##      variant folding, aliases, and semantic cover-tag lookup
##   2. Asset-first resolution of all 71 existing on-disk studio .mp3 assets + caching
##   3. ProceduralFoley synthesis & DSP hygiene across ALL 75 Batch-1 cues (zero NaN/Inf,
##      |sample| <= 0.95, zero DC offset, smooth endpoints / seamless loop boundaries,
##      75/75 unique PCM digests, cross-run bit-identical master SHA-256)
##   4. Deferred MaterialAudio surfaces, water swim/submerge/surface, extra UI/skeleton/workplace,
##      and deterministic voiced bark synthesis
##   5. Live disk-drop asset upgrade (.wav in isolated user:// override dir overrides procedural)
##   6. Idempotent headless-safe 5-bus AudioServer hierarchy & ClientPrefsStore per-slot routing
##   7. Bounded 3D spatial AudioStreamPlayer3D pooling, 2D UI pooling, looping ambience & music crossfade
##   8. MaterialAudio bridge & per-slot accessibility caption emission (subtitles, bark_captions, speaker names)
##   9. Negative controls (unknown/empty cues, invalid bus, NaN/Inf args) & static zero-raw-RNG / zero-singleton scan

var _passed := 0
var _failed := 0
var _batch1_digests: PackedStringArray = PackedStringArray()


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		printerr("FAIL [%s]%s" % [label, (": " + detail) if detail != "" else ""])


func _initialize() -> void:
	var scratch_dir := ProjectSettings.globalize_path("user://step4e_audio_bank_tmp")
	_clear_dir(scratch_dir)
	DirAccess.make_dir_recursive_absolute(scratch_dir)

	var prefs := ClientPrefsStore.new()
	var bank := SoundBank.new()
	root.add_child(bank)

	_test_manifests_and_covers(bank, prefs)
	_test_existing_71_disk_assets(bank)
	_test_all_75_batch1_procedural_and_hygiene(bank)
	_test_extra_cues_and_bark_synth()
	_test_disk_drop_auto_upgrade(bank, scratch_dir)
	_test_cleared_while_it_reads()
	_test_five_bus_and_client_prefs(bank, prefs)
	_test_pooling_and_crossfade(bank)
	_test_material_bridge_and_captions(bank, prefs)
	_test_negative_controls(bank)
	_test_warm()
	_test_static_hygiene()

	# Clean teardown (0 orphan nodes, 0 leaked temp files)
	bank.unbridge_all_material_audio()
	bank.clear_cache()
	root.remove_child(bank)
	bank.free()
	_clear_dir(scratch_dir)

	var batch1_master_sha := RealmRng.hash_variant({"batch1_pcm": "\n".join(_batch1_digests)})
	print("BATCH1_PCM_COUNT=%d BATCH1_PCM_DIGEST=%s" % [_batch1_digests.size(), batch1_master_sha])
	print("AUDIO_BANK_TESTS: passed=%d failed=%d digest=%s" % [_passed, _failed, batch1_master_sha])
	quit(0 if _failed == 0 else 1)


func _clear_dir(abs_dir: String) -> void:
	if not DirAccess.dir_exists_absolute(abs_dir):
		return
	for fn: String in DirAccess.get_files_at(abs_dir):
		DirAccess.remove_absolute(abs_dir.path_join(fn))
	for sub: String in DirAccess.get_directories_at(abs_dir):
		_clear_dir(abs_dir.path_join(sub))
		DirAccess.remove_absolute(abs_dir.path_join(sub))


# ---- 1. Unified Manifests, Variants & Covers ----
func _test_manifests_and_covers(bank: SoundBank, prefs: ClientPrefsStore) -> void:
	var res := bank.setup(SoundBank.DEFAULT_SOUNDS_JSON, SoundBank.DEFAULT_REQUESTS_REL, prefs, 0)
	_check(bool(res["ok"]), "manifest.ok")
	_check(int(res["existing_count"]) == 146, "manifest.existing_146", "got %d" % int(res["existing_count"]))
	_check(int(res["requests_count"]) == 0, "manifest.requests_0", "got %d" % int(res["requests_count"]))
	_check(bank.entry_count() == 146, "manifest.total_146", "got %d" % bank.entry_count())

	# Variant base cues from sounds.json
	_check(bank.has_cue(&"step_stone"), "variant.has_step_stone")
	_check(bank.has_cue(&"step_wood"), "variant.has_step_wood")
	_check(bank.has_cue(&"drip"), "variant.has_drip")
	_check(bank.has_cue(&"rat_squeak"), "variant.has_rat_squeak")
	var v_a := bank.resolve_cue_name(&"step_stone", 42, 0, 1)
	var v_b := bank.resolve_cue_name(&"step_stone", 42, 0, 1)
	_check(v_a == v_b and String(v_a).begins_with("step_stone_"), "variant.deterministic_pick", str(v_a))

	# Aliases (ValleySurfaces / MaterialAudio -> Batch-1)
	_check(bank.resolve_cue_name(&"coin_clink") == &"ui_coin_clink", "alias.coin_clink")
	_check(bank.resolve_cue_name(&"hover_click") == &"ui_click", "alias.hover_click")
	_check(bank.resolve_cue_name(&"parchment_turn") == &"page_turn", "alias.parchment_turn")

	# Semantic cover tags across all 7 domains
	var expected_covers := {
		"weapon:blade:swing": &"wpn_swing_blade",
		"weapon:heavy:swing": &"wpn_swing_heavy",
		"weapon:ranged:swing": &"wpn_ranged_release",
		"weapon:blade:parry": &"combat_parry",
		"armour:gear.ferrous": &"hit_plate",
		"armour:flesh": &"hit_flesh",
		"armour:gear.hide": &"hit_leather",
		"armour:gear.bone": &"hit_bone_chitin",
		"spell:heat:cast": &"spell_heat_cast",
		"spell:cold:impact": &"spell_cold_impact",
		"spell:sanctity:cast": &"spell_sanctity_cast",
		"spell:mind:impact": &"spell_mind_impact",
		"matter:ignition": &"matter_ignite",
		"matter:fire_spread": &"matter_fire_spread",
		"matter:sanctity_ward": &"matter_sanctity_ward",
		"body:humanoid:hurt": &"actor_humanoid_hurt",
		"body:spirit:death": &"actor_spirit_death",
		"body:insectoid_8:hurt": &"actor_insect_hurt",
		"biome:temperate": &"amb_temperate",
		"ui:parchment_turn": &"page_turn",
		"ui:coin_clink": &"ui_coin_clink",
		"ui:toast_notice": &"ui_notice_chime",
	}
	for tag: String in expected_covers.keys():
		var got := bank.resolve_cover(tag, 0, 0, 0)
		_check(got == expected_covers[tag], "cover.%s" % tag, "want %s got %s" % [expected_covers[tag], got])
	var sub_amb := bank.resolve_cover("biome:subterranean", 0, 0, 0)
	_check(sub_amb in [&"amb_hall", &"amb_tunnel", &"amb_crypt", &"amb_drains"], "cover.biome_subterranean", str(sub_amb))


# ---- 2. All 146 On-Disk MP3 Assets (71 Legacy Studio + 75 Synthesized Batch-1 Pack) ----
func _test_existing_71_disk_assets(bank: SoundBank) -> void:
	var existing := bank.existing_cues()
	_check(existing.size() == 146, "existing.count_146", "got %d" % existing.size())
	var disk_ok := 0
	var loop_ok := 0
	for cue: StringName in existing:
		var info := bank.resolve_stream_info(cue, 0, 0, 0)
		var st: AudioStream = info["stream"]
		var kind := String(info["kind"])
		var want_loop := (kind == "music" or kind == "amb" or kind == "loop")
		if st != null and String(info["source"]) == "disk":
			disk_ok += 1
		if st is AudioStreamMP3 and (st as AudioStreamMP3).loop == want_loop:
			loop_ok += 1
	_check(disk_ok == 146, "existing.all_146_loaded_from_disk", "loaded %d/146" % disk_ok)
	_check(loop_ok == 146, "existing.all_146_loop_flags_exact", "ok %d/146" % loop_ok)

	# Second lookup hits cache
	var cached_info := bank.resolve_stream_info(&"page_turn", 0, 0, 0)
	_check(bool(cached_info["cached"]) and String(cached_info["source"]) == "disk", "existing.cache_hit")


# ---- 3. ALL 75 Batch-1 Cues: On-Disk MP3 + ProceduralFoley Fallback Hygiene & Determinism ----
func _test_all_75_batch1_procedural_and_hygiene(bank: SoundBank) -> void:
	_check(ProceduralFoley.BATCH1_CUES.size() == 75, "batch1.foley_const_75")

	var seen_digests: Dictionary = {}
	var bad_hygiene := 0
	var bad_loop := 0
	var bad_oneshot_env := 0
	var disk_count := 0
	var proc_count := 0

	for cue_str: String in ProceduralFoley.BATCH1_CUES:
		var cue := StringName(cue_str)
		var info := bank.resolve_stream_info(cue, 0, 0, 0)
		if String(info["source"]) == "disk" and info["stream"] is AudioStreamMP3:
			disk_count += 1
		var entry := bank.get_entry(cue)
		var wav := ProceduralFoley.synthesize_with_spec(entry, 0)
		if wav != null:
			proc_count += 1
		else:
			printerr("Batch-1 cue %s failed ProceduralFoley fallback synthesis" % cue)
			continue
		var stats := ProceduralFoley.inspect_pcm(wav)
		var n := int(stats["samples"])
		var peak := float(stats["peak_abs"])
		var dc := absf(float(stats["dc_offset"]))
		var rms := float(stats["rms"])
		var clipped := bool(stats["clipped"])
		var has_nan := bool(stats["has_nan"])
		var ok_h := (
			n >= 256
			and wav.mix_rate == ProceduralFoley.SAMPLE_RATE
			and wav.format == AudioStreamWAV.FORMAT_16_BITS
			and (not wav.stereo)
			and (not has_nan)
			and (not clipped)
			and peak <= ProceduralFoley.CLIP_LIMIT
			and peak >= 0.15
			and rms >= 0.004
			and dc < 0.0025
		)
		if not ok_h:
			bad_hygiene += 1
			printerr("HYGIENE FAIL %s: n=%d peak=%.4f dc=%.5f rms=%.5f nan=%s clip=%s" % [cue, n, peak, dc, rms, str(has_nan), str(clipped)])

		var kind := String(info["kind"])
		if kind == "amb" or kind == "loop":
			var seam := float(stats["loop_seam_delta"])
			if wav.loop_mode != AudioStreamWAV.LOOP_FORWARD or wav.loop_begin != 0 or wav.loop_end != n or seam > 0.28:
				bad_loop += 1
				printerr("LOOP FAIL %s: mode=%d begin=%d end=%d n=%d seam=%.4f" % [cue, int(wav.loop_mode), wav.loop_begin, wav.loop_end, n, seam])
		else:
			var f_abs := float(stats["first_abs"])
			var l_abs := float(stats["last_abs"])
			if wav.loop_mode != AudioStreamWAV.LOOP_DISABLED or f_abs > 0.01 or l_abs > 0.01:
				bad_oneshot_env += 1
				printerr("ENV FAIL %s: mode=%d first=%.4f last=%.4f" % [cue, int(wav.loop_mode), f_abs, l_abs])

		var sha := ProceduralFoley.pcm_sha256(wav)
		seen_digests[sha] = String(cue)
		_batch1_digests.append("%s:%s" % [String(cue), sha])

	_check(disk_count == 75, "batch1.all_75_loaded_from_disk_mp3", "got %d/75" % disk_count)
	_check(proc_count == 75, "batch1.all_75_synthesized_wav", "got %d/75" % proc_count)
	_check(bad_hygiene == 0, "batch1.zero_nan_clip_dc_hygiene", "bad=%d" % bad_hygiene)
	_check(bad_loop == 0, "batch1.all_13_loops_seamless", "bad=%d" % bad_loop)
	_check(bad_oneshot_env == 0, "batch1.all_62_sfx_smooth_envelopes", "bad=%d" % bad_oneshot_env)
	_check(seen_digests.size() == 75, "batch1.all_75_unique_digests", "unique=%d/75" % seen_digests.size())

	# Cache hit check
	var hit := bank.resolve_stream_info(&"wpn_swing_blade", 0, 0, 0)
	_check(bool(hit["cached"]) and String(hit["source"]) == "disk", "batch1.cache_hit")

	# Re-synthesize sample across every category via ProceduralFoley -> exact bit-identical SHA-256
	var probe_cues: Array[StringName] = [
		&"step_grass", &"ui_level_unlock", &"wpn_swing_heavy", &"combat_parry",
		&"spell_charge_impact", &"matter_fire_spread", &"actor_spirit_death", &"amb_temperate",
	]
	var before: Dictionary = {}
	for pc: StringName in probe_cues:
		before[pc] = ProceduralFoley.pcm_sha256(ProceduralFoley.synthesize_with_spec(bank.get_entry(pc), 0))
	bank.clear_cache()
	var rerun_match := 0
	for pc: StringName in probe_cues:
		var sha2 := ProceduralFoley.pcm_sha256(ProceduralFoley.synthesize_with_spec(bank.get_entry(pc), 0))
		if sha2 == String(before[pc]):
			rerun_match += 1
	_check(rerun_match == probe_cues.size(), "batch1.clear_cache_bit_identical", "%d/%d" % [rerun_match, probe_cues.size()])

	# Different seed changes output deterministically
	var s0 := ProceduralFoley.pcm_sha256(ProceduralFoley.synthesize(&"wpn_swing_blade", 0))
	var s7 := ProceduralFoley.pcm_sha256(ProceduralFoley.synthesize(&"wpn_swing_blade", 7))
	var s7_again := ProceduralFoley.pcm_sha256(ProceduralFoley.synthesize(&"wpn_swing_blade", 7))
	_check(s0 != s7 and s7 == s7_again, "batch1.seed_variation_deterministic")


# ---- 4. Extra Cues (Deferred Surfaces, Water Swim, Extra UI, Skeleton, Bark) ----
func _test_extra_cues_and_bark_synth() -> void:
	var extras: Array[StringName] = [
		&"step_mud", &"clink_glass", &"impact_stone", &"rustle_leaf",
		&"water_splash", &"water_submerge", &"water_surface",
		&"ui_parchment_rustle", &"ui_quill_scratch", &"ui_latch_click", &"ui_wax_seal",
		&"actor_skeleton_hurt", &"actor_skeleton_death",
		&"amb_wind", &"amb_forest", &"amb_moor", &"amb_river",
		&"anvil_hit", &"saw_cut", &"wheat_scythe", &"fine_horn", &"sleep_chime",
	]
	var ok_cnt := 0
	for cue: StringName in extras:
		var wav := ProceduralFoley.synthesize(cue, 11)
		var st := ProceduralFoley.inspect_pcm(wav)
		if int(st["samples"]) >= 256 and not bool(st["has_nan"]) and not bool(st["clipped"]) and absf(float(st["dc_offset"])) < 0.0025 and float(st["rms"]) >= 0.003:
			ok_cnt += 1
	_check(ok_cnt == extras.size(), "extra.all_cues_hygiene_ok", "%d/%d" % [ok_cnt, extras.size()])

	var b1 := ProceduralFoley.synthesize_bark([210.0, 234.0, 186.0], 0.085, 99)
	var b2 := ProceduralFoley.synthesize_bark([210.0, 234.0, 186.0], 0.085, 99)
	var bst := ProceduralFoley.inspect_pcm(b1)
	_check(ProceduralFoley.pcm_sha256(b1) == ProceduralFoley.pcm_sha256(b2), "bark.deterministic_pcm")
	_check(not bool(bst["has_nan"]) and not bool(bst["clipped"]) and absf(float(bst["dc_offset"])) < 0.0025 and float(bst["rms"]) > 0.01, "bark.hygiene_ok")


# ---- 5. Asset-First Automatic Disk-Drop Upgrade (Isolated user:// Dir) ----
func _test_disk_drop_auto_upgrade(bank: SoundBank, scratch_dir: String) -> void:
	var sfx_dir := scratch_dir.path_join("sfx")
	DirAccess.make_dir_recursive_absolute(sfx_dir)

	# Synthesize a known distinct WAV and write it as a real RIFF PCM .wav file on disk
	var custom_wav := ProceduralFoley.synthesize(&"ui_notice_chime", 12345, 0.25)
	var custom_sha := ProceduralFoley.pcm_sha256(custom_wav)
	var wav_path := sfx_dir.path_join("saw_cut.wav")
	_write_riff_wav(wav_path, custom_wav)

	# (A64: step_mud and clink_glass, which stood here, have a file of their own since people_sounds.json; the rule is asked of
	# two cues that have none yet, and the two are held to their files below.)
	# Before override: deferred extra cue saw_cut resolves procedurally
	bank.override_asset_dir = ""
	bank.clear_cache()
	var before := bank.resolve_stream_info(&"saw_cut", 0, 0, 0)
	_check(String(before["source"]) == "procedural", "upgrade.before_procedural")

	# After dropping .wav into override dir: saw_cut upgrades to disk automatically!
	bank.override_asset_dir = scratch_dir
	bank.clear_cache()
	var after := bank.resolve_stream_info(&"saw_cut", 0, 0, 0)
	_check(String(after["source"]) == "disk", "upgrade.after_disk", str(after["source"]))
	var loaded_wav := after["stream"] as AudioStreamWAV
	_check(loaded_wav != null and ProceduralFoley.pcm_sha256(loaded_wav) == custom_sha, "upgrade.loaded_exact_wav_bytes")

	# Other deferred extra cues remain procedural and promoted/legacy sounds.json assets remain disk!
	var other_extra := bank.resolve_stream_info(&"wheat_scythe", 0, 0, 0)
	var legacy_mp3 := bank.resolve_stream_info(&"page_turn", 0, 0, 0)
	var synth_mp3 := bank.resolve_stream_info(&"ui_panel_open", 0, 0, 0)
	_check(String(other_extra["source"]) == "procedural", "upgrade.other_extra_still_procedural")
	for own: StringName in [&"step_mud", &"clink_glass"]:
		_check(String(bank.resolve_stream_info(own, 0, 0, 0)["source"]) == "disk", "upgrade.%s_has_its_own_file" % own)
	_check(String(legacy_mp3["source"]) == "disk", "upgrade.legacy_mp3_still_disk")
	_check(String(synth_mp3["source"]) == "disk", "upgrade.batch1_mp3_on_disk")

	bank.override_asset_dir = ""
	bank.clear_cache()


## A bank outside the tree (no _exit_tree) that is cleared and let go while warm() still reads: freed under the worker's feet
## it hung or fell over (test_audio_pack_146 did, one run in one). Planted: clear_cache() that does not wait fails the second row.
func _test_cleared_while_it_reads() -> void:
	var b := SoundBank.new()
	b.setup(SoundBank.DEFAULT_SOUNDS_JSON, SoundBank.DEFAULT_REQUESTS_REL, null, 0)
	b.add_manifest("res://audio/deed_sounds.json")
	b.warm("deed_sounds.json")
	_check(not b.is_warm(), "warm.a_reader_is_at_work")
	b.clear_cache()
	_check(b.is_warm() and b.cache_size() == 0, "warm.cleared_only_when_the_reader_is_done", "warm=%s cache=%d" % [b.is_warm(), b.cache_size()])
	if b.is_warm():
		b.free()


static func _write_riff_wav(path: String, wav: AudioStreamWAV) -> void:
	var pcm := wav.data
	var data_size := pcm.size()
	var sr := wav.mix_rate
	var channels := 2 if wav.stereo else 1
	var bits := 16 if wav.format == AudioStreamWAV.FORMAT_16_BITS else 8
	var byte_rate := sr * channels * (bits / 8)
	var block_align := channels * (bits / 8)
	var hdr := PackedByteArray()
	hdr.resize(44)
	var riff := "RIFF".to_ascii_buffer()
	var wave := "WAVE".to_ascii_buffer()
	var fmt := "fmt ".to_ascii_buffer()
	var data_tag := "data".to_ascii_buffer()
	for i in 4:
		hdr[i] = riff[i]
		hdr[8 + i] = wave[i]
		hdr[12 + i] = fmt[i]
		hdr[36 + i] = data_tag[i]
	hdr.encode_u32(4, 36 + data_size)
	hdr.encode_u32(16, 16)
	hdr.encode_u16(20, 1)
	hdr.encode_u16(22, channels)
	hdr.encode_u32(24, sr)
	hdr.encode_u32(28, byte_rate)
	hdr.encode_u16(32, block_align)
	hdr.encode_u16(34, bits)
	hdr.encode_u32(40, data_size)
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer(hdr)
	f.store_buffer(pcm)
	f.close()


# ---- 6. 5-Bus AudioServer Hierarchy & ClientPrefsStore Binding ----
func _test_five_bus_and_client_prefs(bank: SoundBank, prefs: ClientPrefsStore) -> void:
	var count_before := AudioServer.bus_count
	bank.ensure_buses()
	var count_after_1 := AudioServer.bus_count
	bank.ensure_buses()
	var count_after_2 := AudioServer.bus_count
	_check(count_after_1 == count_after_2 and count_after_1 >= count_before, "buses.idempotent_no_duplicates", "%d vs %d" % [count_after_1, count_after_2])

	var status := bank.bus_status()
	for b: StringName in SoundBank.MIXER_BUSES:
		_check(int((status[b] as Dictionary)["index"]) >= 0, "buses.exists.%s" % b)
	for sb: StringName in SoundBank.SUB_BUSES:
		_check((status[sb] as Dictionary)["send"] == &"Master", "buses.send_to_master.%s" % sb)

	# Default ClientPrefsStore values -> AudioServer
	prefs.reset_slot(0)
	prefs.reset_slot(1)
	bank.bind_prefs(prefs, 0)
	var st_def := bank.bus_status()
	_check(absf(float((st_def[&"Master"] as Dictionary)["linear"]) - 1.0) < 0.01, "prefs.default_master")
	_check(absf(float((st_def[&"Music"] as Dictionary)["linear"]) - 0.7) < 0.01, "prefs.default_music")
	_check(absf(float((st_def[&"Ambience"] as Dictionary)["linear"]) - 0.8) < 0.01, "prefs.default_ambience")

	# Per-slot independent mixes (slot 0 vs slot 1)
	prefs.set_pref(0, "audio.master_volume", 0.5)
	prefs.set_pref(0, "audio.music_volume", 0.0)
	prefs.set_pref(0, "audio.sfx_volume", 0.25)
	prefs.set_pref(0, "audio.voice_volume", 0.8)
	prefs.set_pref(0, "audio.ambience_volume", 0.4)

	prefs.set_pref(1, "audio.master_volume", 1.0)
	prefs.set_pref(1, "audio.music_volume", 0.9)
	prefs.set_pref(1, "audio.sfx_volume", 0.6)
	prefs.set_pref(1, "audio.voice_volume", 0.0)
	prefs.set_pref(1, "audio.ambience_volume", 1.0)

	bank.apply_prefs(0)
	var st0 := bank.bus_status()
	_check(absf(float((st0[&"Master"] as Dictionary)["linear"]) - 0.5) < 0.01, "prefs.slot0_master")
	_check(bool((st0[&"Music"] as Dictionary)["mute"]), "prefs.slot0_music_muted")
	_check(absf(float((st0[&"SFX"] as Dictionary)["linear"]) - 0.25) < 0.01, "prefs.slot0_sfx")
	_check(not bool((st0[&"Voice"] as Dictionary)["mute"]), "prefs.slot0_voice_unmuted")

	bank.set_listener_slot(1)
	var st1 := bank.bus_status()
	_check(bank.active_listener_slot() == 1, "prefs.listener_slot_1")
	_check(not bool((st1[&"Music"] as Dictionary)["mute"]) and absf(float((st1[&"Music"] as Dictionary)["linear"]) - 0.9) < 0.01, "prefs.slot1_music")
	_check(bool((st1[&"Voice"] as Dictionary)["mute"]), "prefs.slot1_voice_muted")

	# Slot 0 gains untouched by slot 1
	var g0 := bank.bus_gains_for_slot(0)
	var g1 := bank.bus_gains_for_slot(1)
	_check(absf(float(g0[&"SFX"]) - 0.25) < 1e-4 and absf(float(g1[&"SFX"]) - 0.6) < 1e-4, "prefs.per_slot_isolation")

	# Restore clean defaults for remaining tests
	prefs.reset_slot(0)
	prefs.reset_slot(1)
	bank.set_listener_slot(0)


# ---- 7. 3D Spatial Pool, 2D UI Pool & Ambience/Music Crossfade ----
func _test_pooling_and_crossfade(bank: SoundBank) -> void:
	var pool_sz := bank.pool_3d_count()
	_check(pool_sz == SoundBank.DEFAULT_POOL_3D_SIZE, "pool3d.default_32", "got %d" % pool_sz)

	# Burst 42 sounds (> pool size 32) -> pool stays strictly bounded at 32 with wrap-around
	var cues: Array[StringName] = [&"wpn_swing_blade", &"hit_plate", &"spell_heat_cast", &"step_stone", &"matter_ignite"]
	var used_indices: Dictionary = {}
	var last_ok := true
	for i in 42:
		var r := bank.play_3d(cues[i % cues.size()], Vector3(float(i), 1.0, float(-i)), &"SFX", 0, 0)
		if not bool(r["ok"]):
			last_ok = false
		used_indices[int(r["player_index"])] = true
	_check(last_ok, "pool3d.burst_42_all_ok")
	_check(bank.pool_3d_count() == pool_sz, "pool3d.bounded_no_growth")
	_check(used_indices.size() >= mini(pool_sz, 32), "pool3d.rotates_across_pool", "used=%d" % used_indices.size())

	# 2D UI pool playback
	var ui_r := bank.play_ui(&"ui_coin_clink", 0, 0, &"SFX", -2.0, 1.0)
	_check(bool(ui_r["ok"]) and ui_r["bus"] == &"SFX" and bank.pool_ui_count() == SoundBank.DEFAULT_POOL_UI_SIZE, "pool_ui.ok")

	# Looping ambience A/B crossfade
	var a1 := bank.set_ambience(&"amb_temperate", 2.0, 0, 0, -6.0)
	_check(bool(a1["ok"]) and bank.current_ambience() == &"amb_temperate", "amb.start_temperate")
	bank.tick_crossfade(1.0)
	var mid := bank.ambience_state()
	var ch_t := int(mid["active_channel"])
	var db_mid := float(mid["ch0_db"] if ch_t == 0 else mid["ch1_db"])
	_check(db_mid > -70.0 and db_mid < -5.9, "amb.mid_fade_rising", "db=%.2f" % db_mid)
	bank.tick_crossfade(2.0)
	var full := bank.ambience_state()
	var db_full := float(full["ch0_db"] if ch_t == 0 else full["ch1_db"])
	_check(absf(db_full - (-6.0)) < 0.25, "amb.reached_target_db", "db=%.2f" % db_full)

	# Crossfade to highland
	var a2 := bank.set_ambience(&"amb_highland", 2.0, 0, 0, -6.0)
	_check(bool(a2["ok"]) and bank.current_ambience() == &"amb_highland" and int(a2["active_channel"]) != ch_t, "amb.switch_channel_highland")
	bank.tick_crossfade(3.0)
	var done := bank.ambience_state()
	var old_db := float(done["ch0_db"] if ch_t == 0 else done["ch1_db"])
	var new_ch := int(done["active_channel"])
	var new_db := float(done["ch0_db"] if new_ch == 0 else done["ch1_db"])
	_check(old_db <= SoundBank.SILENT_DB + 0.5, "amb.old_channel_silenced", "old_db=%.2f" % old_db)
	_check(absf(new_db - (-6.0)) < 0.25, "amb.new_channel_at_target", "new_db=%.2f" % new_db)

	# Same-cue call is idempotent no-op
	var noop := bank.set_ambience(&"amb_highland", 2.0, 0, 0, -6.0)
	_check(String(noop["source"]) == "unchanged", "amb.same_cue_noop")

	# Fade to silence
	bank.set_ambience(&"", 1.0)
	bank.tick_crossfade(2.0)
	var silent := bank.ambience_state()
	_check(bank.current_ambience() == &"" and float(silent["ch0_db"]) <= SoundBank.SILENT_DB + 0.5 and float(silent["ch1_db"]) <= SoundBank.SILENT_DB + 0.5, "amb.fade_to_silence")

	# Music crossfade with existing disk .mp3
	var m1 := bank.set_music(&"inn_theme", 1.0)
	_check(bool(m1["ok"]) and String(m1["source"]) == "disk" and bank.current_music() == &"inn_theme", "music.inn_theme_disk")
	bank.tick_crossfade(1.5)
	var m2 := bank.set_music(&"shop_theme", 1.0)
	_check(bool(m2["ok"]) and String(m2["source"]) == "disk" and bank.current_music() == &"shop_theme", "music.shop_theme_disk")
	bank.set_music(&"", 0.0)


# ---- 8. MaterialAudio Bridge & Per-Slot Accessibility Captions ----
func _test_material_bridge_and_captions(bank: SoundBank, prefs: ClientPrefsStore) -> void:
	bank.clear_slot_logs()
	var mat := MaterialAudio.new()
	bank.bridge_material_audio(mat)
	bank.bridge_material_audio(mat)  # idempotent double-bridge guard

	# Configure 3 slots with distinct accessibility preferences
	prefs.set_pref(0, "accessibility.subtitles", true)
	prefs.set_pref(0, "accessibility.bark_captions", true)
	prefs.set_pref(0, "accessibility.caption_speaker_names", true)

	prefs.set_pref(1, "accessibility.subtitles", false)
	prefs.set_pref(1, "accessibility.bark_captions", false)
	prefs.set_pref(1, "accessibility.caption_speaker_names", true)

	prefs.set_pref(2, "accessibility.subtitles", true)
	prefs.set_pref(2, "accessibility.bark_captions", true)
	prefs.set_pref(2, "accessibility.caption_speaker_names", false)

	var emitted: Array[Dictionary] = []
	var on_cap := func(slot: int, cue_name: StringName, text: String, bus: StringName) -> void:
		emitted.append({"slot": slot, "cue": cue_name, "text": text, "bus": bus})
	bank.caption_emitted.connect(on_cap)

	# Bridge MaterialAudio surface + SFX events (including alias coin_clink -> ui_coin_clink)
	mat.play_surface(0, VoxelPalette.Surface.GRASS, &"step", Vector3(2, 0, 3))
	mat.play_sfx(0, &"coin_clink", Vector3(1, 0, 1))
	mat.play_surface(1, VoxelPalette.Surface.STONE, &"step", Vector3(5, 0, 6))

	var h0 := bank.history_for_slot(0)
	var h1 := bank.history_for_slot(1)
	_check(h0.size() == 2, "bridge.slot0_two_sfx", "got %d" % h0.size())
	_check(h0[0]["resolved_name"] == &"step_grass", "bridge.step_grass_resolved")
	_check(h0[1]["resolved_name"] == &"ui_coin_clink", "bridge.coin_clink_alias_resolved")
	_check(h1.size() == 1 and String(h1[0]["resolved_name"]).begins_with("step_stone_"), "bridge.slot1_stone_disk", str(h1[0]["resolved_name"]))

	# Bridge MaterialAudio voiced barks across 3 slots
	mat.voice_bark(0, &"innkeeper", &"hearthfolk", "Key's on the peg.")
	mat.voice_bark(1, &"guard", &"guard", "Halt! Answer the fine.")
	mat.voice_bark(2, &"merchant", &"merchant", "Fair weight.")

	var c0 := bank.captions_for_slot(0)
	var c1 := bank.captions_for_slot(1)
	var c2 := bank.captions_for_slot(2)
	_check(c0.size() == 1 and String(c0[0]["text"]) == "innkeeper: Key's on the peg." and c0[0]["bus"] == &"Voice", "caption.slot0_bark_with_speaker", str(c0))
	_check(c1.is_empty(), "caption.slot1_suppressed_when_disabled", str(c1))
	_check(c2.size() == 1 and String(c2[0]["text"]) == "Fair weight.", "caption.slot2_without_speaker", str(c2))

	# Explicit dialogue subtitles check `accessibility.subtitles` independently of `bark_captions`
	prefs.set_pref(0, "accessibility.bark_captions", false)
	prefs.set_pref(0, "accessibility.subtitles", true)
	var sub_ok := bank.emit_subtitle(0, &"dlg_bailiff", "The road north is flooded.", "Bailiff")
	var bark_blocked := bank.emit_bark_caption(0, &"bark_guard", "Keep moving.", "Guard")
	var sub_blocked := bank.emit_subtitle(1, &"dlg_bailiff", "The road north is flooded.", "Bailiff")
	_check(sub_ok, "caption.subtitle_allowed_when_bark_off")
	_check(not bark_blocked, "caption.bark_blocked_when_bark_off")
	_check(not sub_blocked, "caption.subtitle_blocked_on_slot1")
	_check(emitted.size() == 3, "caption.signal_exact_count_3", "got %d" % emitted.size())

	# Per-slot variant sequence isolation: hammering slot 1 must not shift slot 0's sequence
	var bank_a := SoundBank.new()
	var bank_b := SoundBank.new()
	bank_a.setup()
	bank_b.setup()
	var seq_a0: Array[StringName] = []
	for k in 6:
		seq_a0.append(bank_a.play_3d(&"step_stone", Vector3.ZERO, &"SFX", 77, 0)["resolved_name"])
	for noise_k in 15:
		bank_b.play_3d(&"step_stone", Vector3.ONE, &"SFX", 77, 1)
	var seq_b0: Array[StringName] = []
	for k in 6:
		seq_b0.append(bank_b.play_3d(&"step_stone", Vector3.ZERO, &"SFX", 77, 0)["resolved_name"])
	_check(seq_a0 == seq_b0, "isolation.slot1_does_not_perturb_slot0_variants", "%s vs %s" % [str(seq_a0), str(seq_b0)])
	bank_a.free()
	bank_b.free()

	bank.caption_emitted.disconnect(on_cap)
	bank.unbridge_material_audio(mat)


# ---- 9. Negative Controls ----
func _test_negative_controls(bank: SoundBank) -> void:
	# Unknown cue -> graceful fallback AudioStreamWAV, zero crashes/errors, full DSP hygiene
	var unk := bank.resolve_stream_info(&"totally_unknown_cue_xyz_999", 5, 0, 0)
	var unk_wav := unk["stream"] as AudioStreamWAV
	_check(unk_wav != null and String(unk["source"]) == "fallback", "neg.unknown_cue_fallback")
	var unk_st := ProceduralFoley.inspect_pcm(unk_wav)
	_check(not bool(unk_st["has_nan"]) and not bool(unk_st["clipped"]) and absf(float(unk_st["dc_offset"])) < 0.0025 and float(unk_st["rms"]) > 0.003, "neg.unknown_cue_hygiene")

	# Empty cue & invalid bus & NaN/Inf numeric arguments
	var r_empty := bank.play_ui(&"", 0, 0, &"InvalidBusName", NAN, INF)
	_check(bool(r_empty["ok"]) and r_empty["bus"] == &"SFX", "neg.empty_cue_and_bad_bus_safe")
	var r_3d_nan := bank.play_3d(&"unknown_3d_cue", Vector3.ZERO, &"BogusBus", 0, 0, -5.0, -INF, NAN)
	_check(bool(r_3d_nan["ok"]) and r_3d_nan["bus"] == &"SFX", "neg.nan_inf_3d_safe")

	# NaN/negative crossfade delta safely ignored
	bank.tick_crossfade(NAN)
	bank.tick_crossfade(-1.0)
	bank.tick_crossfade(INF)
	_check(true, "neg.bad_crossfade_deltas_safe")

	# Empty caption suppressed
	_check(not bank.emit_caption(0, &"ui_click", "   ", &"SFX"), "neg.empty_caption_suppressed")

	# Cover lookup miss -> empty StringName, play_cover still falls back cleanly
	_check(bank.resolve_cover("no:such:tag") == &"", "neg.unknown_cover_empty")
	var r_cov := bank.play_cover("no:such:tag", Vector3.ZERO, true, &"SFX", 0, 0)
	_check(bool(r_cov["ok"]), "neg.play_cover_unknown_graceful")


# ---- 10. Static Hygiene Scan (Zero Raw RNG, Zero Player Singletons, RealmRng Present) ----
## After warm() no effect is read from the disk in the frame that needs it: neither one with a row nor an animal's voice without.
func _test_warm() -> void:
	var cues := {}
	var todo: Array = [DataRoot.load_json("ai/animal_voices.json")]
	while not todo.is_empty():
		var v: Variant = todo.pop_back()
		if v is Array:
			todo.append_array(v as Array)
		elif v is Dictionary:
			var d := v as Dictionary
			if d.get("cue") is String:
				for k in range(1, int(d.get("n", 1)) + 1):
					cues["%s_%d" % [d["cue"], k]] = true
			todo.append_array(d.values())
	var cold: Array[int] = []
	for plant: bool in [false, true]:
		var b := SoundBank.new()
		root.add_child(b)
		b.load_manifests()
		b.warm_unlisted = not plant
		b.warm()
		b._take_warm(true)
		var n := 0
		for c: String in cues:
			n += int(not bool(b.resolve_stream_info(StringName(c), 3)["cached"]))
		cold.append(n)
		root.remove_child(b)
		b.free()
	_check(cues.size() > 80 and cold[0] == 0, "warm.every_voice_is_read_before_it_is_needed", "%d of %d cold" % [cold[0], cues.size()])
	_check(cold[1] > 50, "warm.planted_voices_without_a_row_left_out", "%d cold" % cold[1])


func _test_static_hygiene() -> void:
	var targets := ["res://audio/procedural_foley.gd", "res://audio/sound_bank.gd"]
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
		_check(src.find("RealmRng") >= 0, "static.uses_realm_rng.%s" % path.get_file())
		var rng_hits := 0
		var sing_hits := 0
		for line: String in src.split("\n"):
			var trimmed := line.strip_edges()
			if trimmed.begins_with("#"):
				continue
			if rng_re.search(trimmed) != null:
				rng_hits += 1
				printerr("STATIC RNG HIT %s: %s" % [path, trimmed])
			for sr: RegEx in s_regs:
				if sr.search(trimmed) != null:
					sing_hits += 1
					printerr("STATIC SINGLETON HIT %s: %s" % [path, trimmed])
		_check(rng_hits == 0, "static.zero_raw_rng.%s" % path.get_file(), "hits=%d" % rng_hits)
		_check(sing_hits == 0, "static.zero_player_singleton.%s" % path.get_file(), "hits=%d" % sing_hits)
