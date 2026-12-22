extends SceneTree
## Comprehensive Headless Gate Suite for Dynamic 37-Biome Ambient Soundscape,
## Spatial Reverb & Weather Acoustics Director (docs/GAME_PLAN.md §7.1 Risk #12).
##
## Verifies:
##   1. All 37/37 canonical biomes map deterministically to valid acoustic family + diurnal profile
##      (`underdeep` strictly maps to `underdeep_cavern_drips` + `underdeep_crypt` & blocks rain).
##   2. Every ambient bed (8), weather/shelter overlay (5), and diurnal modulator (2) WAV buffer:
##      sample_count > 0, peak <= 0.85, |dc_offset| < 0.005, seamless boundary |end - start| < 0.05,
##      zero NaN/clipping, 15/15 pairwise distinct SHA-256 digests, and spectral sanity.
##   3. Asset-first disk upgrade hook (override dir .wav + SoundBank studio assets).
##   4. Live WeatherClimateSim + Indoor/Outdoor Occlusion + 5 Reverb Presets + CaptionStrip
##      deduplicated environmental captions (clear -> outdoor storm -> sheltered timber interior).
##   5. 2-player (slot 0 muted ambience vs slot 1 full ambience) ClientPrefsStore & CaptionStrip
##      isolation + zero-leak teardown (orphan_delta == 0 & AudioServer bus effects restored).
##   6. Static hygiene lint across game/audio/soundscape/** (0 raw keys, 0 player singletons,
##      0 raw RNG, 0 var_to_bytes, 0 to_dict/from_dict).
##   7. Bit-identical master SHA-256 DETERMINISTIC_DIGEST across repeated headless runs.

const TEST_SEED := 37012

var _passed := 0
var _failed := 0
var _digest_payload: Dictionary = {}


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		printerr("FAIL [%s]%s" % [label, (": " + detail) if detail != "" else ""])


func _initialize() -> void:
	var scratch_dir := ProjectSettings.globalize_path("user://soundscape_gate_tmp")
	_clear_dir(scratch_dir)
	DirAccess.make_dir_recursive_absolute(scratch_dir)

	var synth := BiomeSoundscapeSynth.new(true)
	_test_37_biome_catalog(synth)
	_test_all_15_wav_buffers_and_hygiene()
	_test_asset_first_upgrade_hook(synth, scratch_dir)
	_test_weather_occlusion_presets_and_captions()
	_test_multiplayer_slot_isolation_and_teardown()
	_test_static_hygiene()

	_clear_dir(scratch_dir)

	var digest := RealmRng.hash_variant(_digest_payload)
	print("SOUNDSCAPE_INTEGRATED_TESTS: passed=%d failed=%d" % [_passed, _failed])
	print("DETERMINISTIC_DIGEST=%s" % digest)
	quit(0 if _failed == 0 else 1)


func _clear_dir(abs_dir: String) -> void:
	if not DirAccess.dir_exists_absolute(abs_dir):
		return
	for fn: String in DirAccess.get_files_at(abs_dir):
		DirAccess.remove_absolute(abs_dir.path_join(fn))
	for sub: String in DirAccess.get_directories_at(abs_dir):
		_clear_dir(abs_dir.path_join(sub))
		DirAccess.remove_absolute(abs_dir.path_join(sub))


# ==============================================================================
# 1. All 37/37 Canonical Biomes Acoustic Mapping & Underdeep Invariant
# ==============================================================================

func _test_37_biome_catalog(synth: BiomeSoundscapeSynth) -> void:
	var bids := synth.all_biome_ids()
	_check(bids.size() == _biome_n(), "biomes.count_37", "got %d" % bids.size())

	var fam_counts := synth.family_distribution()
	var all_fams_used := true
	for fam: StringName in BiomeSoundscapeSynth.BIOME_BED_FAMILIES:
		if int(fam_counts.get(String(fam), 0)) <= 0:
			all_fams_used = false
			printerr("Unused acoustic bed family: %s" % String(fam))
	_check(all_fams_used, "biomes.all_8_families_populated", str(fam_counts))

	var valid_mappings := 0
	var biome_map_digest: Dictionary = {}
	for bid: String in bids:
		var prof := synth.resolve_biome_profile(bid)
		var bed := prof.get("bed_family", &"") as StringName
		var rev := prof.get("default_reverb", &"") as StringName
		var ok_bed := bed in BiomeSoundscapeSynth.BIOME_BED_FAMILIES
		var ok_rev := SpatialAcousticsDirector.is_valid_preset(rev)
		var ok_diu := true
		if bool(prof.get("blocks_open_sky_rain", false)):
			ok_diu = (prof.get("diurnal_day_layer", &"") == &"" and prof.get("diurnal_night_layer", &"") == &"")
		else:
			ok_diu = (prof.get("diurnal_day_layer", &"") == &"diurnal_day_birds" and prof.get("diurnal_night_layer", &"") == &"diurnal_night_crickets")
		if ok_bed and ok_rev and ok_diu:
			valid_mappings += 1
		biome_map_digest[bid] = {
			"bed": String(bed),
			"reverb": String(rev),
			"blocks_rain": bool(prof.get("blocks_open_sky_rain", false)),
			"day_act": float(prof.get("day_activity", 0.0)),
			"night_act": float(prof.get("night_activity", 0.0)),
		}
	_check(valid_mappings == _biome_n(), "biomes.all_37_valid_acoustic_and_diurnal_profiles", "%d/37" % valid_mappings)

	# Strict Underdeep invariant
	var ud := synth.resolve_biome_profile("underdeep")
	_check(ud["bed_family"] == &"underdeep_cavern_drips", "biomes.underdeep_bed_family", str(ud["bed_family"]))
	_check(ud["default_reverb"] == &"underdeep_crypt", "biomes.underdeep_reverb", str(ud["default_reverb"]))
	_check(bool(ud["blocks_open_sky_rain"]), "biomes.underdeep_blocks_open_sky_rain")

	# Spot-check iconic biomes across distinct families
	_check(synth.resolve_biome_profile("temperate_meadow")["bed_family"] == &"meadow_breeze_birds", "biomes.meadow_family")
	_check(synth.resolve_biome_profile("deepwood")["bed_family"] == &"forest_canopy_rustle", "biomes.deepwood_family")
	_check(synth.resolve_biome_profile("alpine")["bed_family"] == &"alpine_high_wind", "biomes.alpine_family")
	_check(synth.resolve_biome_profile("fen")["bed_family"] == &"wetland_water_frogs", "biomes.fen_family")
	_check(synth.resolve_biome_profile("coastal_cliffs")["bed_family"] == &"coastal_surf_gulls", "biomes.coastal_family")
	_check(synth.resolve_biome_profile("desert_dunes")["bed_family"] == &"desert_dry_wind", "biomes.desert_family")
	_check(synth.resolve_biome_profile("glacier")["bed_family"] == &"tundra_ice_creak", "biomes.glacier_family")

	_digest_payload["biomes_37"] = biome_map_digest


# ==============================================================================
# 2. All 15 Synthesized Looping WAV Buffers: Hygiene, Seamlessness & Uniqueness
# ==============================================================================

func _test_all_15_wav_buffers_and_hygiene() -> void:
	var layers := BiomeSoundscapeSynth.all_layers()
	_check(layers.size() == 15, "synth.layer_count_15", "got %d" % layers.size())

	var unique_shas: Dictionary = {}
	var layer_digests: Dictionary = {}
	var hygiene_bad := 0
	var seam_bad := 0
	var thunder_bands := PackedFloat32Array()
	var sand_bands := PackedFloat32Array()

	for lid: StringName in layers:
		var wav := BiomeSoundscapeSynth.synthesize_layer(lid, TEST_SEED, BiomeSoundscapeSynth.DEFAULT_LOOP_SEC)
		var st := BiomeSoundscapeSynth.inspect_wav(wav)
		var n := int(st["sample_count"])
		var peak := float(st["peak_abs"])
		var dc := absf(float(st["dc_offset"]))
		var rms := float(st["rms"])
		var seam := float(st["loop_seam_delta"])
		var ok_h := (
			wav != null
			and n > 0
			and wav.mix_rate == BiomeSoundscapeSynth.SAMPLE_RATE
			and wav.format == AudioStreamWAV.FORMAT_16_BITS
			and (not wav.stereo)
			and wav.loop_mode == AudioStreamWAV.LOOP_FORWARD
			and wav.loop_begin == 0
			and wav.loop_end == n
			and (not bool(st["has_nan"]))
			and (not bool(st["clipped"]))
			and peak <= BiomeSoundscapeSynth.HARD_CLIP_LIMIT
			and peak >= 0.30
			and rms >= 0.01
			and dc < BiomeSoundscapeSynth.MAX_DC_OFFSET
		)
		if not ok_h:
			hygiene_bad += 1
			printerr("WAV HYGIENE FAIL %s: n=%d peak=%.4f dc=%.5f rms=%.4f" % [String(lid), n, peak, dc, rms])
		if seam >= BiomeSoundscapeSynth.MAX_LOOP_SEAM:
			seam_bad += 1
			printerr("WAV SEAM FAIL %s: |end-start|=%.5f >= %.3f" % [String(lid), seam, BiomeSoundscapeSynth.MAX_LOOP_SEAM])

		var sha := BiomeSoundscapeSynth.pcm_sha256(wav)
		unique_shas[sha] = String(lid)
		layer_digests[String(lid)] = sha

		if lid == &"storm_thunder_rumble":
			thunder_bands = BiomeSoundscapeSynth.analyze_spectrum_bands(wav)
		elif lid == &"sandstorm_grit_hiss":
			sand_bands = BiomeSoundscapeSynth.analyze_spectrum_bands(wav)

	_check(hygiene_bad == 0, "synth.all_15_wav_clip_dc_rms_hygiene_ok", "bad=%d" % hygiene_bad)
	_check(seam_bad == 0, "synth.all_15_wav_seamless_loop_boundary_lt_0_05", "bad=%d" % seam_bad)
	_check(unique_shas.size() == 15, "synth.all_15_pairwise_distinct_sha256", "unique=%d/15" % unique_shas.size())

	# Spectral contrast proof: thunder dominates sub/bass (bands 0-1), sandstorm dominates upper-mid/brilliance (bands 4-6)
	var thunder_low := (thunder_bands[0] + thunder_bands[1]) * 0.5
	var thunder_hi := (thunder_bands[5] + thunder_bands[6]) * 0.5
	var sand_hi := (sand_bands[4] + sand_bands[5] + sand_bands[6]) / 3.0
	_check(thunder_low > thunder_hi * 1.5, "synth.spectral_thunder_is_bass_heavy", "lo=%.3f hi=%.3f" % [thunder_low, thunder_hi])
	_check(sand_hi > 0.35, "synth.spectral_sandstorm_has_high_grit", "hi=%.3f" % sand_hi)

	# Determinism & seed sensitivity check
	var r1 := BiomeSoundscapeSynth.pcm_sha256(BiomeSoundscapeSynth.synthesize_layer(&"coastal_surf_gulls", TEST_SEED))
	var r2 := BiomeSoundscapeSynth.pcm_sha256(BiomeSoundscapeSynth.synthesize_layer(&"coastal_surf_gulls", TEST_SEED))
	var r_alt := BiomeSoundscapeSynth.pcm_sha256(BiomeSoundscapeSynth.synthesize_layer(&"coastal_surf_gulls", TEST_SEED + 77))
	_check(r1 == r2 and r1 != r_alt, "synth.deterministic_same_seed_distinct_alt_seed")

	_digest_payload["wav_15_sha256"] = layer_digests


# ==============================================================================
# 3. Asset-First Disk Upgrade Hook (Override Dir .wav + SoundBank Studio Beds)
# ==============================================================================

func _test_asset_first_upgrade_hook(synth: BiomeSoundscapeSynth, scratch_dir: String) -> void:
	var bank := SoundBank.new()
	bank.setup()
	synth.clear_cache()

	# Procedural fallback when no disk asset exists for meadow_breeze_birds
	var before := synth.resolve_layer_stream(&"meadow_breeze_birds", bank, TEST_SEED, false, "", false)
	_check(String(before["source"]) == "procedural" and before["stream"] is AudioStreamWAV, "upgrade.default_procedural")

	# Drop a real RIFF PCM .wav file into isolated user:// override dir -> automatic disk upgrade!
	var amb_dir := scratch_dir.path_join("amb")
	DirAccess.make_dir_recursive_absolute(amb_dir)
	var custom_wav := BiomeSoundscapeSynth.synthesize_layer(&"hearth_fire_crackle", TEST_SEED + 9, 1.5)
	var custom_sha := BiomeSoundscapeSynth.pcm_sha256(custom_wav)
	var wav_path := amb_dir.path_join("meadow_breeze_birds.wav")
	_write_riff_wav(wav_path, custom_wav)

	var after := synth.resolve_layer_stream(&"meadow_breeze_birds", bank, TEST_SEED, false, scratch_dir, false)
	var loaded_wav := after.get("stream", null) as AudioStreamWAV
	_check(String(after["source"]) == "disk" and loaded_wav != null, "upgrade.override_disk_hit", str(after["source"]))
	_check(loaded_wav != null and BiomeSoundscapeSynth.pcm_sha256(loaded_wav) == custom_sha, "upgrade.override_exact_wav_pcm")

	# Studio SoundBank alias upgrade (game/audio/amb/amb_crypt.mp3 & game/audio/sfx/fire_hearth.mp3)
	synth.clear_cache()
	var studio_crypt := synth.resolve_layer_stream(&"underdeep_cavern_drips", bank, TEST_SEED, false, "", true)
	var studio_hearth := synth.resolve_layer_stream(&"hearth_fire_crackle", bank, TEST_SEED, false, "", true)
	_check(String(studio_crypt["source"]) == "disk", "upgrade.soundbank_studio_crypt_disk", str(studio_crypt["source"]))
	_check(String(studio_hearth["source"]) == "disk", "upgrade.soundbank_studio_hearth_disk", str(studio_hearth["source"]))

	synth.clear_cache()
	bank.clear_cache()
	bank.free()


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


# ==============================================================================
# 4. Live WeatherClimateSim + Indoor/Outdoor Occlusion + 5 Presets + Captions
# ==============================================================================

func _test_weather_occlusion_presets_and_captions() -> void:
	var prefs := ClientPrefsStore.new(true)
	prefs.set_pref(0, "accessibility.bark_captions", true)
	prefs.set_pref(0, "accessibility.subtitles", true)

	var bank := SoundBank.new()
	root.add_child(bank)
	bank.setup(SoundBank.DEFAULT_SOUNDS_JSON, SoundBank.DEFAULT_REQUESTS_REL, prefs, 0)

	var strip := CaptionStrip.new()
	root.add_child(strip)

	var dir := SpatialAcousticsDirector.new()
	dir.auto_tick = false
	root.add_child(dir)
	dir.setup(bank, prefs, 0, TEST_SEED)
	dir.attach_caption_strip(strip, 0)

	var sim := WeatherClimateSim.new(202604, "temperate_meadow", 600, true)

	# Phase A: Clear outdoor meadow at 10:00 (open_meadow preset, day birds active, no rain/hearth)
	sim.set_slot_shelter(0, 0)
	sim.set_weather_override("clear", "Spring", 10, 75, 220, 185, 0, 800, 0)
	dir.sync_from_weather(sim, &"", false, 0, true)
	for _i in 40:
		dir.tick(0.1)
	var st_clear := dir.export_state_dict()
	_check(dir.current_preset() == SpatialAcousticsDirector.PRESET_OPEN_MEADOW, "flow.clear_open_meadow_preset")
	_check(dir.layer_gain(&"rain_patter_steady") < 0.01, "flow.clear_zero_rain")
	_check(dir.layer_gain(&"storm_thunder_rumble") < 0.01, "flow.clear_zero_thunder")
	_check(dir.layer_gain(&"diurnal_day_birds") > 0.20, "flow.clear_day_birds_active", "got %.3f" % dir.layer_gain(&"diurnal_day_birds"))
	_check(float((st_clear["dsp"] as Dictionary)["lpf_cutoff_hz"]) > 15000.0, "flow.clear_open_lpf_bright")

	# Phase B: Outdoor Storm in meadow (rain & thunder high, outdoor hearth quenched, thunder caption emitted!)
	sim.set_slot_shelter(0, 0)
	sim.set_weather_override("storm", "Spring", 14, 280, 240, 105, 9500, 100, 0)
	dir.sync_from_weather(sim, &"", true, 0, true)
	for _i in 40:
		dir.tick(0.1)
	var st_storm_out := dir.export_state_dict()
	var out_rain := dir.layer_gain(&"rain_patter_steady")
	var out_thunder := dir.layer_gain(&"storm_thunder_rumble")
	var out_hearth := dir.layer_gain(&"hearth_fire_crackle")
	var out_lpf := float((st_storm_out["dsp"] as Dictionary)["lpf_cutoff_hz"])
	_check(out_rain > 0.75, "flow.outdoor_storm_rain_high", "rain=%.3f" % out_rain)
	_check(out_thunder > 0.70, "flow.outdoor_storm_thunder_high", "thunder=%.3f" % out_thunder)
	_check(out_hearth < 0.01, "flow.outdoor_storm_hearth_suppressed", "hearth=%.3f" % out_hearth)
	_check("[Storm thunder rolls overhead]" in strip.active_caption_texts(), "flow.caption_storm_thunder_visible", str(strip.active_caption_texts()))

	# Deduplication / anti-spam proof: repeated syncs inside cooldown must NOT spam duplicate thunder captions!
	var cap_count_before_spam := dir.caption_count_for_slot(0)
	for _s in 8:
		dir.sync_from_weather(sim, &"", true, 0, true)
		dir.tick(0.1)
	_check(dir.caption_count_for_slot(0) == cap_count_before_spam, "flow.caption_dedup_no_spam", "%d vs %d" % [dir.caption_count_for_slot(0), cap_count_before_spam])

	# Phase C: Step indoors into sheltered timber interior during the SAME storm!
	# The strip shows one caption at a time and holds one more (docs/UI_GODOT_AUDIT_SPEC.md section 7), so the
	# thunder line is let run out here and the checks below read the shown caption and the waiting one.
	strip.step(30.0)
	sim.set_slot_shelter(0, 7800)
	dir.sync_from_weather(sim, SpatialAcousticsDirector.PRESET_TIMBER_INTERIOR, true, 0, true)
	for _i in 45:
		dir.tick(0.1)
	var st_storm_in := dir.export_state_dict()
	var in_rain := dir.layer_gain(&"rain_patter_steady")
	var in_hearth := dir.layer_gain(&"hearth_fire_crackle")
	var in_lpf := float((st_storm_in["dsp"] as Dictionary)["lpf_cutoff_hz"])
	var in_room := float((st_storm_in["dsp"] as Dictionary)["room_size"])
	_check(dir.current_preset() == SpatialAcousticsDirector.PRESET_TIMBER_INTERIOR, "flow.indoor_preset_timber")
	_check(in_rain < out_rain * 0.50 and in_rain > 0.10, "flow.indoor_rain_muffled_by_roof", "out=%.3f in=%.3f" % [out_rain, in_rain])
	_check(in_lpf < 2500.0 and in_lpf < out_lpf * 0.25, "flow.indoor_lpf_muffles_highs", "out=%.0f in=%.0f" % [out_lpf, in_lpf])
	_check(in_hearth > 0.55, "flow.indoor_hearth_rises", "hearth=%.3f" % in_hearth)
	_check(in_room > 0.30, "flow.indoor_reverb_room_size_rises", "room=%.3f" % in_room)
	var cap_texts := strip.active_caption_texts()
	cap_texts.append(strip.pending_caption_text())
	_check("[Rain patters against the roof]" in cap_texts, "flow.caption_roof_rain_visible", str(cap_texts))
	_check("[Hearth fire crackles warmly]" in cap_texts, "flow.caption_hearth_visible", str(cap_texts))

	# Phase D: Underdeep subterranean caverns -> blocks open-sky rain strictly + underdeep_crypt reverb + drip caption!
	sim.set_biome("underdeep", true)
	dir.sync_from_weather(sim, &"", false, 0, true)
	for _i in 45:
		dir.tick(0.1)
	var st_underdeep := dir.export_state_dict()
	_check(dir.current_preset() == SpatialAcousticsDirector.PRESET_UNDERDEEP_CRYPT, "flow.underdeep_crypt_preset")
	_check(dir.current_bed_family() == &"underdeep_cavern_drips", "flow.underdeep_bed_drips")
	_check(dir.layer_gain(&"rain_patter_steady") < 0.005, "flow.underdeep_blocks_rain")
	_check(dir.layer_gain(&"storm_thunder_rumble") < 0.005, "flow.underdeep_blocks_thunder")
	_check(float((st_underdeep["dsp"] as Dictionary)["room_size"]) > 0.80, "flow.underdeep_crypt_large_reverb")
	var drip_texts := strip.active_caption_texts()
	drip_texts.append(strip.pending_caption_text())
	_check("[Cavern water drips in the dark]" in drip_texts, "flow.caption_cavern_drips", str(drip_texts))

	# Phase E: Night crickets & severe alpine blizzard / desert sandstorm
	sim.set_biome("temperate_meadow", true)
	sim.set_slot_shelter(0, 0)
	sim.set_weather_override("clear", "Summer", 23, 45, 210, 165, 0, 800, 0)
	dir.sync_from_weather(sim, &"", false, 0, true)
	for _i in 40:
		dir.tick(0.1)
	_check(dir.layer_gain(&"diurnal_night_crickets") > 0.25 and dir.layer_gain(&"diurnal_day_birds") < 0.01, "flow.night_crickets_swap")

	sim.set_biome("alpine", true)
	sim.set_weather_override("blizzard", "Winter", 16, 360, 310, -110, 9600, 24, 0)
	dir.sync_from_weather(sim, &"", false, 0, true)
	for _i in 40:
		dir.tick(0.1)
	_check(dir.layer_gain(&"blizzard_howl") > 0.60, "flow.alpine_blizzard_howl_active", "got %.3f" % dir.layer_gain(&"blizzard_howl"))

	sim.set_biome("desert_dunes", true)
	sim.set_weather_override("sandstorm", "Summer", 15, 320, 120, 410, 0, 18, 0)
	dir.sync_from_weather(sim, &"", false, 0, true)
	for _i in 40:
		dir.tick(0.1)
	_check(dir.layer_gain(&"sandstorm_grit_hiss") > 0.60, "flow.desert_sandstorm_hiss_active", "got %.3f" % dir.layer_gain(&"sandstorm_grit_hiss"))

	# Verify all 5 reverb presets have valid distinct acoustic room ordering
	var p_open := SpatialAcousticsDirector.get_preset_spec(&"open_meadow")
	var p_forest := SpatialAcousticsDirector.get_preset_spec(&"dense_forest")
	var p_timber := SpatialAcousticsDirector.get_preset_spec(&"timber_interior")
	var p_chapel := SpatialAcousticsDirector.get_preset_spec(&"stone_hall_chapel")
	var p_crypt := SpatialAcousticsDirector.get_preset_spec(&"underdeep_crypt")
	_check(
		float(p_crypt["room_size"]) > float(p_chapel["room_size"])
		and float(p_chapel["room_size"]) > float(p_timber["room_size"])
		and float(p_timber["room_size"]) > float(p_open["room_size"]),
		"presets.monotonic_room_size_ordering"
	)
	_check(
		float(p_open["lpf_cutoff_hz"]) > float(p_forest["lpf_cutoff_hz"])
		and float(p_forest["lpf_cutoff_hz"]) > float(p_timber["lpf_cutoff_hz"])
		and float(p_timber["lpf_cutoff_hz"]) > float(p_chapel["lpf_cutoff_hz"])
		and float(p_chapel["lpf_cutoff_hz"]) > float(p_crypt["lpf_cutoff_hz"]),
		"presets.monotonic_occlusion_lpf_ordering"
	)

	_digest_payload["scenario_states"] = {
		"clear": st_clear,
		"storm_outdoor": st_storm_out,
		"storm_indoor": st_storm_in,
		"underdeep": st_underdeep,
		"occlusion_curve_00": SpatialAcousticsDirector.occlusion_transfer(0.0, true, false),
		"occlusion_curve_50": SpatialAcousticsDirector.occlusion_transfer(0.5, true, false),
		"occlusion_curve_80": SpatialAcousticsDirector.occlusion_transfer(0.8, true, false),
		"occlusion_curve_100": SpatialAcousticsDirector.occlusion_transfer(1.0, true, false),
	}

	# Clean teardown of this test block
	dir.detach_caption_strip(strip)
	dir.teardown(true)
	root.remove_child(dir)
	dir.free()
	root.remove_child(strip)
	strip.free()
	bank.clear_cache()
	root.remove_child(bank)
	bank.free()


# ==============================================================================
# 5. 2-Player Per-Slot ClientPrefsStore Isolation + Zero-Leak Orphan Check
# ==============================================================================

func _test_multiplayer_slot_isolation_and_teardown() -> void:
	var amb_idx_pre := AudioServer.get_bus_index(SoundBank.BUS_AMBIENCE)
	var fx_before := AudioServer.get_bus_effect_count(amb_idx_pre) if amb_idx_pre != -1 else 0
	var orphans_before := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	var prefs := ClientPrefsStore.new(true)
	# Slot 0: muted ambience, all captions disabled
	prefs.set_pref(0, "audio.master_volume", 1.0)
	prefs.set_pref(0, "audio.ambience_volume", 0.0)
	prefs.set_pref(0, "audio.sfx_volume", 0.5)
	prefs.set_pref(0, "accessibility.bark_captions", false)
	prefs.set_pref(0, "accessibility.subtitles", false)

	# Slot 1: full ambience, bark_captions enabled
	prefs.set_pref(1, "audio.master_volume", 1.0)
	prefs.set_pref(1, "audio.ambience_volume", 1.0)
	prefs.set_pref(1, "audio.sfx_volume", 0.9)
	prefs.set_pref(1, "accessibility.bark_captions", true)
	prefs.set_pref(1, "accessibility.subtitles", true)

	# Slot 2: bark_captions off, subtitles on (subtitles fallback check)
	prefs.set_pref(2, "accessibility.bark_captions", false)
	prefs.set_pref(2, "accessibility.subtitles", true)

	var bank := SoundBank.new()
	root.add_child(bank)
	bank.setup(SoundBank.DEFAULT_SOUNDS_JSON, SoundBank.DEFAULT_REQUESTS_REL, prefs, 0)

	var strip0 := CaptionStrip.new()
	var strip1 := CaptionStrip.new()
	root.add_child(strip0)
	root.add_child(strip1)

	var dir := SpatialAcousticsDirector.new()
	dir.auto_tick = false
	root.add_child(dir)
	dir.setup(bank, prefs, 0, TEST_SEED)
	dir.attach_caption_strip(strip0, 0)
	dir.attach_caption_strip(strip1, 1)

	dir.set_environment("coastal_cliffs", "storm", SpatialAcousticsDirector.PRESET_OPEN_MEADOW, 14, 24.0, 0.9, 0.0, false, 0.85, 0, true)
	dir.set_environment("coastal_cliffs", "storm", SpatialAcousticsDirector.PRESET_OPEN_MEADOW, 14, 24.0, 0.9, 0.0, false, 0.85, 1, true)
	dir.set_environment("coastal_cliffs", "storm", SpatialAcousticsDirector.PRESET_OPEN_MEADOW, 14, 24.0, 0.9, 0.0, false, 0.85, 2, true)
	for _i in 35:
		dir.tick(0.1)

	# Pure per-slot mixer isolation checks
	var g0 := dir.slot_audio_gains(0)
	var g1 := dir.slot_audio_gains(1)
	_check(bool(g0["ambience_muted"]) and float(g0["effective_ambience"]) == 0.0, "mp.slot0_ambience_muted", str(g0))
	_check(float((g0["effective_layers"] as Dictionary)["biome_bed"]) == 0.0, "mp.slot0_effective_bed_zero")
	_check((not bool(g1["ambience_muted"])) and float(g1["effective_ambience"]) == 1.0, "mp.slot1_ambience_full", str(g1))
	_check(float((g1["effective_layers"] as Dictionary)["biome_bed"]) > 0.35, "mp.slot1_effective_bed_audible")

	# AudioServer listener slot switch check
	dir.apply_prefs(0)
	var st_s0 := bank.bus_status()
	_check(bool((st_s0[SoundBank.BUS_AMBIENCE] as Dictionary)["mute"]), "mp.audioserver_slot0_amb_muted")

	dir.set_listener_slot(1)
	var st_s1 := bank.bus_status()
	_check(not bool((st_s1[SoundBank.BUS_AMBIENCE] as Dictionary)["mute"]), "mp.audioserver_slot1_amb_unmuted")
	_check(absf(float((st_s1[SoundBank.BUS_AMBIENCE] as Dictionary)["linear"]) - 1.0) < 0.01, "mp.audioserver_slot1_amb_full_gain")
	# Switching active listener to slot 1 must NEVER alter slot 0's stored mix!
	_check(float(dir.slot_audio_gains(0)["effective_ambience"]) == 0.0, "mp.slot0_unaffected_by_slot1_switch")

	# Per-slot CaptionStrip isolation checks
	_check(strip0.visible_caption_count() == 0, "mp.slot0_captions_suppressed", str(strip0.active_caption_texts()))
	_check(strip1.visible_caption_count() == 1 and "[Storm thunder rolls overhead]" in strip1.active_caption_texts(), "mp.slot1_caption_delivered", str(strip1.active_caption_texts()))
	_check(dir.caption_count_for_slot(2) == 1, "mp.slot2_subtitles_fallback_allowed", "got %d" % dir.caption_count_for_slot(2))

	_digest_payload["mp_isolation"] = {"slot0": g0, "slot1": g1}

	# Full zero-leak teardown & orphan_delta == 0 check
	dir.detach_caption_strip(strip0)
	dir.detach_caption_strip(strip1)
	dir.teardown(true)
	root.remove_child(dir)
	dir.free()

	root.remove_child(strip0)
	strip0.free()
	root.remove_child(strip1)
	strip1.free()

	bank.clear_cache()
	root.remove_child(bank)
	bank.free()

	var amb_idx_post := AudioServer.get_bus_index(SoundBank.BUS_AMBIENCE)
	var fx_after := AudioServer.get_bus_effect_count(amb_idx_post) if amb_idx_post != -1 else 0
	var orphans_after := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var orphan_delta := orphans_after - orphans_before
	_check(fx_after == fx_before, "teardown.bus_effects_restored", "before=%d after=%d" % [fx_before, fx_after])
	_check(orphan_delta == 0, "teardown.orphan_delta_zero", "before=%d after=%d delta=%d" % [orphans_before, orphans_after, orphan_delta])


# ==============================================================================
# 6. Static Hygiene Lint Across game/audio/soundscape/**
# ==============================================================================

func _test_static_hygiene() -> void:
	var targets := [
		"res://audio/soundscape/biome_soundscape_synth.gd",
		"res://audio/soundscape/spatial_acoustics_director.gd",
	]
	var raw_key_re := RegEx.new()
	raw_key_re.compile(r"\b(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)\b")
	var rng_re := RegEx.new()
	rng_re.compile(r"\b(randf|randi|randfn|randf_range|randi_range|pick_random|randomize|RandomNumberGenerator)\b")
	var var_bytes_re := RegEx.new()
	var_bytes_re.compile(r"\bvar_to_bytes\b")
	var dict_codec_re := RegEx.new()
	dict_codec_re.compile(r"^\s*(static\s+)?func\s+(to_dict|from_dict)\s*\(")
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
		var vtb_hits := 0
		var codec_hits := 0
		for line: String in src.split("\n"):
			var trimmed := line.strip_edges()
			if trimmed.begins_with("#"):
				continue
			if raw_key_re.search(trimmed) != null:
				key_hits += 1
				printerr("STATIC RAW KEY HIT %s: %s" % [fname, trimmed])
			if rng_re.search(trimmed) != null:
				rng_hits += 1
				printerr("STATIC RAW RNG HIT %s: %s" % [fname, trimmed])
			if var_bytes_re.search(trimmed) != null:
				vtb_hits += 1
				printerr("STATIC VAR_TO_BYTES HIT %s: %s" % [fname, trimmed])
			if dict_codec_re.search(trimmed) != null:
				codec_hits += 1
				printerr("STATIC TO/FROM_DICT HIT %s: %s" % [fname, trimmed])
			for sr: RegEx in s_regs:
				if sr.search(trimmed) != null:
					sing_hits += 1
					printerr("STATIC SINGLETON HIT %s: %s" % [fname, trimmed])
		_check(key_hits == 0, "static.zero_raw_keys.%s" % fname, "hits=%d" % key_hits)
		_check(rng_hits == 0, "static.zero_raw_rng.%s" % fname, "hits=%d" % rng_hits)
		_check(sing_hits == 0, "static.zero_player_singleton.%s" % fname, "hits=%d" % sing_hits)
		_check(vtb_hits == 0, "static.zero_var_to_bytes.%s" % fname, "hits=%d" % vtb_hits)
		_check(codec_hits == 0, "static.zero_to_from_dict.%s" % fname, "hits=%d" % codec_hits)

	var synth_src := FileAccess.get_file_as_string(targets[0])
	_check(synth_src.find("RealmRng") >= 0, "static.synth_uses_realm_rng")


## How many biomes the catalogue lists (data/biomes/_index.json): every system must know each of them, however many there are.
static func _biome_n() -> int:
	var idx: Variant = DataRoot.load_json("biomes/_index.json")
	return maxi(37, ((idx as Dictionary).get("biomes", []) as Array).size() if idx is Dictionary else 0)
