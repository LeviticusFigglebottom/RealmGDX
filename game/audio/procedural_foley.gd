class_name ProceduralFoley
extends RefCounted
## Deterministic 16-bit PCM AudioStreamWAV procedural foley synthesizer for RealmGDX
## (JOB-034, GAPS G-26).
##
## Covers all 75 Batch-1 cues in data/audio/sound_requests.json (weapon swings, armour & material
## impacts, block/parry, 9 spell schools cast/impact, 7 MatterSim reactions, 8 actor body groups
## hurt/death, 11 outdoor biome ambience loops, 6 medieval UI cues, outdoor grass footstep) plus
## deferred MaterialAudio surface cues, water swim/submerge/surface, skeleton rattle, workplace
## foley, and voiced gibberish bark synthesis.
##
## Determinism & DSP guarantees:
##   - Uses ONLY canonical RealmRng (res://core/rng.gd) — ZERO raw engine RNG calls.
##   - 100% bit-identical 16-bit mono PCM across repeated runs for the same (cue, seed).
##   - Strictly clip-free (|sample| <= 0.95), zero NaN/Inf, zero DC offset.
##   - Smooth raised-cosine fade-in/fade-out on one-shots; seamless overlap-wrapped periodicity
##     with LOOP_FORWARD metadata on loop/ambience beds.

const SAMPLE_RATE := 22050
const MAX_PEAK := 0.92
const CLIP_LIMIT := 0.95
const DEFAULT_SFX_SEC := 0.55
const DEFAULT_LOOP_SEC := 3.0
const DEFAULT_AMB_SEC := 4.0
const TWO_PI := TAU

## All 75 Batch-1 cues declared in data/audio/sound_requests.json (canonical order).
const BATCH1_CUES: PackedStringArray = [
	"step_grass",
	"ui_click",
	"ui_panel_open",
	"ui_panel_close",
	"ui_coin_clink",
	"ui_notice_chime",
	"wpn_swing_blade",
	"wpn_swing_short",
	"wpn_swing_heavy",
	"wpn_swing_blunt",
	"wpn_swing_polearm",
	"wpn_ranged_release",
	"wpn_thrown_release",
	"wpn_swing_unarmed",
	"hit_flesh",
	"thud_cloth",
	"hit_leather",
	"hit_plate",
	"hit_bone_chitin",
	"clang_metal",
	"impact_wood",
	"combat_parry",
	"actor_humanoid_hurt",
	"actor_humanoid_death",
	"matter_ignite",
	"matter_fire_spread",
	"amb_temperate",
	"amb_highland",
	"amb_wetland",
	"ui_level_unlock",
	"spell_heat_cast",
	"spell_heat_impact",
	"spell_cold_cast",
	"spell_cold_impact",
	"spell_charge_cast",
	"spell_charge_impact",
	"spell_water_cast",
	"spell_water_impact",
	"spell_earth_cast",
	"spell_earth_impact",
	"spell_rot_cast",
	"spell_rot_impact",
	"spell_sanctity_cast",
	"spell_sanctity_impact",
	"matter_quench_steam",
	"matter_freeze",
	"matter_electric_arc",
	"matter_corrode",
	"matter_sanctity_ward",
	"actor_beast_hurt",
	"actor_beast_death",
	"actor_reptile_hurt",
	"actor_reptile_death",
	"actor_insect_hurt",
	"actor_insect_death",
	"actor_spirit_hurt",
	"actor_spirit_death",
	"amb_dark",
	"amb_coastal",
	"amb_cold",
	"amb_arid",
	"spell_air_cast",
	"spell_air_impact",
	"spell_mind_cast",
	"spell_mind_impact",
	"actor_avian_hurt",
	"actor_avian_death",
	"actor_ooze_hurt",
	"actor_ooze_death",
	"actor_construct_hurt",
	"actor_construct_death",
	"amb_hot",
	"amb_volcanic",
	"amb_arcane",
	"amb_tropical",
]

## Extra non-Batch-1 procedural cues (deferred MaterialAudio surfaces, swim, UI, workplace, skeleton).
const EXTRA_CUES: PackedStringArray = [
	"step_mud", "land_mud", "impact_mud",
	"step_metal", "land_metal",
	"step_glass", "land_glass", "clink_glass",
	"step_cloth", "land_cloth",
	"land_grass", "rustle_leaf",
	"impact_stone", "land_dirt", "impact_dirt",
	"water_splash", "water_submerge", "water_surface", "splash",
	"ui_parchment_rustle", "ui_quill_scratch", "ui_latch_click", "ui_wax_seal",
	"actor_skeleton_hurt", "actor_skeleton_death", "bone_rattle",
	"amb_wind", "amb_forest", "amb_moor", "amb_river",
	"anvil_hit", "saw_cut", "wheat_scythe", "fine_horn", "sleep_chime", "coin_clink",
]


static func known_cues() -> PackedStringArray:
	var out := PackedStringArray()
	out.append_array(BATCH1_CUES)
	out.append_array(EXTRA_CUES)
	return out


## Synthesizes a deterministic AudioStreamWAV from a manifest entry dictionary
## (as loaded from data/audio/sound_requests.json or game/audio/sounds.json).
static func synthesize_with_spec(spec: Dictionary, seed: int = 0) -> AudioStreamWAV:
	var cue_str := String(spec.get("name", "fallback")).strip_edges().to_lower()
	var kind := String(spec.get("kind", "sfx")).strip_edges().to_lower()
	var req_sec := float(spec.get("seconds", -1.0))
	var dur := -1.0
	if kind == "amb":
		dur = DEFAULT_AMB_SEC
	elif kind == "loop":
		dur = DEFAULT_LOOP_SEC
	elif kind == "music":
		dur = DEFAULT_AMB_SEC
	elif req_sec > 0.0:
		dur = clampf(req_sec, 0.18, 2.4)
	return synthesize(StringName(cue_str), seed, dur, kind)


## Synthesizes a deterministic 16-bit mono AudioStreamWAV for `cue_name`.
static func synthesize(cue_name: StringName, seed: int = 0, duration_override: float = -1.0, kind_hint: String = "") -> AudioStreamWAV:
	var name := String(cue_name).strip_edges().to_lower()
	if name == "":
		name = "fallback"
	var kind := kind_hint.strip_edges().to_lower()
	if kind == "":
		kind = _infer_kind(name)
	var is_loop := (kind == "amb" or kind == "loop" or kind == "music")
	var duration := _resolve_duration(name, kind, duration_override)
	var n_samples := maxi(256, int(round(duration * float(SAMPLE_RATE))))
	var overlap := 0
	if is_loop:
		overlap = mini(n_samples / 4, int(round(0.32 * float(SAMPLE_RATE))))
	var total_n := n_samples + overlap
	var buf := PackedFloat32Array()
	buf.resize(total_n)
	buf.fill(0.0)

	var cue_hash := RealmRng.hash_string(name)
	var target_peak := _dispatch_recipe(buf, total_n, n_samples, name, kind, seed, cue_hash)
	return _finalize_wav(buf, n_samples, is_loop, overlap, target_peak)


## Synthesizes a deterministic medieval gibberish bark voice stream from MaterialAudio.voice_bark() notes.
static func _bark_cadence(cadence_s: float) -> float:
	return clampf(cadence_s if is_finite(cadence_s) else 0.08, 0.04, 0.20)


## How long the bark of so many syllables is.
static func bark_seconds(syllables: int, cadence_s: float = 0.08) -> float:
	return clampf(float(syllables) * (_bark_cadence(cadence_s) + 0.03) + 0.08, 0.22, 1.8)


static func synthesize_bark(notes_hz: Array, cadence_s: float = 0.08, seed: int = 0) -> AudioStreamWAV:
	var syls: Array[float] = []
	for nv: Variant in notes_hz:
		var f := float(nv)
		if is_finite(f) and f > 40.0:
			syls.append(clampf(f, 75.0, 620.0))
	if syls.is_empty():
		syls = [195.0, 220.0, 185.0]
	var cad := _bark_cadence(cadence_s)
	var dur := bark_seconds(syls.size(), cadence_s)
	var n_samples := int(round(dur * float(SAMPLE_RATE)))
	var buf := PackedFloat32Array()
	buf.resize(n_samples)
	buf.fill(0.0)

	var bark_hash := RealmRng.hash_string("bark_voice_%d_%d" % [syls.size(), int(round(syls[0]))])
	var cursor := 0.02
	for idx in syls.size():
		var f0: float = syls[idx]
		var f_end: float = f0 * (0.90 + 0.22 * _rng_f(seed, bark_hash, 10 + idx))
		var v_pick: int = int(floor(_rng_f(seed, bark_hash, 40 + idx) * 4.0))
		var form1: float = 500.0
		var form2: float = 1250.0
		match v_pick:
			0:
				form1 = 680.0
				form2 = 1150.0
			1:
				form1 = 480.0
				form2 = 1750.0
			2:
				form1 = 420.0
				form2 = 900.0
			_:
				form1 = 560.0
				form2 = 1480.0
		_add_vocal_formant(buf, n_samples, cursor, cad * 1.05, f0, f_end, form1, form2, 0.28, 0.0, 0.72, seed, bark_hash, 100 + idx)
		cursor += cad + 0.022
	return _finalize_wav(buf, n_samples, false, 0, 0.68)


## Returns a deterministic SHA-256 hex digest of the stream's PCM payload & format metadata.
static func pcm_sha256(stream: AudioStreamWAV) -> String:
	if stream == null:
		return ""
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	var hdr := "wav:%d:%d:%d:%d:%d:%d|" % [
		stream.mix_rate,
		int(stream.format),
		1 if stream.stereo else 0,
		int(stream.loop_mode),
		stream.loop_begin,
		stream.loop_end,
	]
	ctx.update(hdr.to_utf8_buffer())
	ctx.update(stream.data)
	return ctx.finish().hex_encode()


## Inspects a 16-bit mono AudioStreamWAV for audio hygiene (peak, DC offset, RMS, seam delta, clipping).
static func inspect_pcm(stream: AudioStreamWAV) -> Dictionary:
	if stream == null or stream.data.is_empty():
		return {
			"samples": 0,
			"peak_abs": 0.0,
			"dc_offset": 0.0,
			"rms": 0.0,
			"clipped": false,
			"has_nan": false,
			"loop_mode": 0,
			"loop_seam_delta": 0.0,
		}
	var bytes: PackedByteArray = stream.data
	var n: int = bytes.size() / 2
	var peak := 0.0
	var sum_v := 0.0
	var sum_sq := 0.0
	var first_v := 0.0
	var last_v := 0.0
	for i in n:
		var s16: int = bytes.decode_s16(i * 2)
		var v: float = float(s16) / 32767.0
		if i == 0:
			first_v = v
		if i == n - 1:
			last_v = v
		var av := absf(v)
		if av > peak:
			peak = av
		sum_v += v
		sum_sq += v * v
	var mean := sum_v / float(maxi(1, n))
	var rms := sqrt(sum_sq / float(maxi(1, n)))
	return {
		"samples": n,
		"peak_abs": peak,
		"dc_offset": mean,
		"rms": rms,
		"clipped": peak > CLIP_LIMIT + 1e-4,
		"has_nan": (not is_finite(peak)) or (not is_finite(mean)) or (not is_finite(rms)),
		"loop_mode": int(stream.loop_mode),
		"loop_seam_delta": absf(first_v - last_v),
		"first_abs": absf(first_v),
		"last_abs": absf(last_v),
	}


# ==============================================================================
# Recipe dispatch (every one of the 75 Batch-1 cues + secondary/fallback cues)
# ==============================================================================

static func _infer_kind(name: String) -> String:
	if name.begins_with("amb_"):
		return "amb"
	if name == "matter_fire_spread" or name == "matter_sanctity_ward":
		return "loop"
	if name.ends_with("_theme"):
		return "music"
	return "sfx"


static func _resolve_duration(name: String, kind: String, override_sec: float) -> float:
	if override_sec > 0.0 and is_finite(override_sec):
		return clampf(override_sec, 0.12, 12.0)
	if kind == "amb" or kind == "music":
		return DEFAULT_AMB_SEC
	if kind == "loop":
		return DEFAULT_LOOP_SEC
	match name:
		"ui_click", "ui_latch_click":
			return 0.30
		"ui_panel_close", "wpn_swing_short", "wpn_swing_unarmed", "ui_wax_seal":
			return 0.40
		"step_grass", "ui_panel_open", "wpn_swing_blade", "wpn_thrown_release", "hit_flesh", "thud_cloth", "hit_leather", "ui_parchment_rustle", "ui_quill_scratch":
			return 0.50
		"ui_coin_clink", "coin_clink", "wpn_swing_blunt", "wpn_ranged_release", "hit_bone_chitin", "impact_wood", "actor_humanoid_hurt", "actor_insect_hurt":
			return 0.60
		"wpn_swing_heavy", "wpn_swing_polearm", "hit_plate", "clang_metal", "actor_beast_hurt", "actor_avian_hurt", "actor_ooze_hurt", "actor_construct_hurt":
			return 0.70
		"combat_parry", "spell_charge_cast", "spell_air_cast", "actor_reptile_hurt", "actor_spirit_hurt":
			return 0.80
		"ui_notice_chime", "spell_heat_cast", "spell_cold_cast", "spell_water_cast", "spell_air_impact":
			return 0.90
		"spell_cold_impact", "spell_earth_cast", "spell_rot_cast", "matter_electric_arc", "spell_mind_cast", "spell_mind_impact":
			return 1.00
		"spell_heat_impact", "spell_water_impact", "spell_earth_impact", "spell_rot_impact", "spell_sanctity_cast", "spell_sanctity_impact", "actor_insect_death":
			return 1.10
		"matter_ignite", "ui_level_unlock", "spell_charge_impact", "matter_freeze":
			return 1.20
		"actor_humanoid_death":
			return 1.30
		"actor_beast_death", "actor_avian_death", "actor_ooze_death":
			return 1.40
		"matter_corrode", "actor_reptile_death", "actor_construct_death":
			return 1.50
		"actor_spirit_death":
			return 1.60
		"matter_quench_steam":
			return 1.80
		_:
			return DEFAULT_SFX_SEC


static func _dispatch_recipe(buf: PackedFloat32Array, total_n: int, loop_n: int, name: String, kind: String, seed: int, cue_hash: int) -> float:
	var dur: float = float(total_n) / float(SAMPLE_RATE)
	var loop_dur: float = float(loop_n) / float(SAMPLE_RATE)
	var j: float = 0.96 + 0.08 * _rng_f(seed, cue_hash, 1)  # subtle deterministic pitch jitter per seed

	match name:
		# ---------------- Surface (Batch 1 + deferred MaterialAudio + water) ----------------
		"step_grass", "land_grass":
			var heavy := (name == "land_grass")
			_add_thud(buf, total_n, 0.015, 0.14 if heavy else 0.09, 125.0 * j, 48.0, 0.75 if heavy else 0.45)
			_add_filtered_noise_env(buf, total_n, 0.01, dur * 0.85, 2200.0 * j, 3400.0 * j, 1.4, "bp", 0.06, 0.45, 0.55, seed, cue_hash, 10)
			_add_filtered_noise_env(buf, total_n, 0.04, dur * 0.75, 4200.0, 2600.0, 1.1, "hp", 0.10, 0.35, 0.32, seed, cue_hash, 11)
			_add_micro_grains(buf, total_n, 0.03, dur * 0.65, 10, 2400.0, 4800.0, 0.018, 0.25, seed, cue_hash, 12)
			return 0.68

		"step_mud", "land_mud", "impact_mud":
			_add_thud(buf, total_n, 0.01, 0.16, 130.0 * j, 45.0, 0.72)
			_add_filtered_noise_env(buf, total_n, 0.02, dur * 0.70, 520.0, 1450.0, 3.2, "bp", 0.08, 0.40, 0.50, seed, cue_hash, 10)
			_add_bubbles(buf, total_n, 0.04, dur * 0.75, 7, 220.0, 760.0, 0.36, seed, cue_hash, 11)
			return 0.70

		"step_metal", "land_metal":
			_add_modal_bank(buf, total_n, 0.008, [460.0 * j, 980.0 * j, 1720.0 * j, 2890.0 * j], [0.45, 0.38, 0.28, 0.18], [0.12, 0.10, 0.08, 0.06], 0.0)
			_add_thud(buf, total_n, 0.005, 0.09, 240.0 * j, 80.0, 0.55)
			return 0.72

		"step_glass", "land_glass", "clink_glass":
			_add_modal_bank(buf, total_n, 0.006, [2150.0 * j, 3410.0 * j, 4980.0 * j, 6720.0 * j], [0.45, 0.42, 0.30, 0.20], [0.22, 0.18, 0.14, 0.10], 0.0)
			_add_micro_grains(buf, total_n, 0.02, dur * 0.50, 8, 3200.0, 6800.0, 0.014, 0.35, seed, cue_hash, 10)
			return 0.68

		"step_cloth", "land_cloth":
			_add_thud(buf, total_n, 0.01, 0.10, 110.0 * j, 52.0, 0.55)
			_add_filtered_noise_env(buf, total_n, 0.01, dur * 0.70, 950.0, 620.0, 1.0, "bp", 0.08, 0.35, 0.45, seed, cue_hash, 10)
			return 0.62

		"rustle_leaf":
			_add_filtered_noise_env(buf, total_n, 0.01, dur * 0.90, 3200.0, 4800.0, 1.3, "hp", 0.10, 0.35, 0.50, seed, cue_hash, 10)
			_add_micro_grains(buf, total_n, 0.02, dur * 0.80, 14, 2800.0, 6200.0, 0.015, 0.32, seed, cue_hash, 11)
			return 0.62

		"impact_stone":
			_add_thud(buf, total_n, 0.006, 0.16, 185.0 * j, 55.0, 0.82)
			_add_modal_bank(buf, total_n, 0.006, [520.0 * j, 1140.0 * j, 2260.0 * j], [0.35, 0.28, 0.20], [0.06, 0.045, 0.03], 0.0)
			_add_micro_grains(buf, total_n, 0.04, dur * 0.65, 10, 1400.0, 3600.0, 0.016, 0.26, seed, cue_hash, 10)
			return 0.78

		"land_dirt", "impact_dirt":
			_add_thud(buf, total_n, 0.008, 0.18, 135.0 * j, 42.0, 0.80)
			_add_filtered_noise_env(buf, total_n, 0.01, dur * 0.75, 1100.0, 480.0, 1.1, "lp", 0.04, 0.35, 0.55, seed, cue_hash, 10)
			_add_micro_grains(buf, total_n, 0.05, dur * 0.70, 12, 1200.0, 3400.0, 0.02, 0.28, seed, cue_hash, 11)
			return 0.76

		"splash", "water_splash":
			_add_thud(buf, total_n, 0.008, 0.12, 190.0 * j, 70.0, 0.55)
			_add_filtered_noise_env(buf, total_n, 0.006, dur * 0.88, 700.0, 3400.0, 1.8, "bp", 0.05, 0.25, 0.75, seed, cue_hash, 10)
			_add_filtered_noise_env(buf, total_n, 0.03, dur * 0.85, 2600.0, 900.0, 1.2, "bp", 0.08, 0.45, 0.55, seed, cue_hash, 11)
			_add_bubbles(buf, total_n, 0.05, dur * 0.82, 14, 420.0, 1900.0, 0.42, seed, cue_hash, 12)
			return 0.76

		"water_submerge":
			_add_thud(buf, total_n, 0.01, 0.22, 160.0 * j, 48.0, 0.70)
			_add_filtered_noise_env(buf, total_n, 0.01, dur * 0.90, 2200.0, 280.0, 2.2, "lp", 0.06, 0.35, 0.70, seed, cue_hash, 10)
			_add_bubbles(buf, total_n, 0.08, dur * 0.85, 16, 180.0, 720.0, 0.52, seed, cue_hash, 11)
			return 0.74

		"water_surface":
			_add_filtered_noise_env(buf, total_n, 0.01, dur * 0.85, 320.0, 3600.0, 1.9, "bp", 0.12, 0.30, 0.70, seed, cue_hash, 10)
			_add_bubbles(buf, total_n, 0.04, dur * 0.80, 12, 500.0, 2100.0, 0.40, seed, cue_hash, 11)
			return 0.72

		# ---------------- UI Cues (Batch 1 + medieval extras) ----------------
		"ui_click":
			_add_modal_bank(buf, total_n, 0.005, [340.0 * j, 760.0 * j, 1620.0 * j], [0.55, 0.45, 0.30], [0.022, 0.016, 0.010], 0.0)
			_add_filtered_noise_env(buf, total_n, 0.004, 0.04, 1800.0, 900.0, 1.6, "bp", 0.08, 0.20, 0.35, seed, cue_hash, 10)
			return 0.58

		"ui_latch_click":
			_add_modal_bank(buf, total_n, 0.005, [1180.0 * j, 2480.0 * j, 4120.0 * j], [0.42, 0.48, 0.32], [0.045, 0.035, 0.022], 0.0)
			_add_modal_bank(buf, total_n, 0.065, [1420.0 * j, 3100.0 * j], [0.35, 0.28], [0.055, 0.038], 0.0)
			return 0.60

		"ui_panel_open":
			_add_modal_bank(buf, total_n, 0.010, [480.0 * j, 1120.0 * j, 2250.0 * j], [0.42, 0.35, 0.22], [0.035, 0.025, 0.018], 0.0)
			_add_filtered_noise_env(buf, total_n, 0.045, dur * 0.82, 1600.0, 4200.0, 1.4, "bp", 0.14, 0.30, 0.58, seed, cue_hash, 10)
			_add_filtered_noise_env(buf, total_n, 0.070, dur * 0.72, 3400.0, 2100.0, 1.1, "hp", 0.18, 0.35, 0.34, seed, cue_hash, 11)
			return 0.62

		"ui_panel_close":
			_add_thud(buf, total_n, 0.012, 0.14, 155.0 * j, 58.0, 0.72)
			_add_modal_bank(buf, total_n, 0.012, [210.0 * j, 440.0 * j, 820.0 * j], [0.50, 0.34, 0.18], [0.065, 0.045, 0.025], 0.0)
			_add_filtered_noise_env(buf, total_n, 0.006, 0.12, 1400.0, 500.0, 1.2, "lp", 0.06, 0.25, 0.38, seed, cue_hash, 10)
			return 0.64

		"ui_coin_clink", "coin_clink":
			_add_modal_bank(buf, total_n, 0.010, [2920.0 * j, 4380.0 * j, 6190.0 * j, 7950.0 * j], [0.44, 0.48, 0.32, 0.18], [0.22, 0.18, 0.13, 0.09], 0.0)
			_add_modal_bank(buf, total_n, 0.095, [3180.0 * j, 4740.0 * j, 6680.0 * j, 8420.0 * j], [0.38, 0.42, 0.28, 0.16], [0.30, 0.24, 0.17, 0.11], 0.0)
			return 0.66

		"ui_notice_chime":
			var f_bell := 880.0 * j
			_add_modal_bank(buf, total_n, 0.012, [f_bell, f_bell * 2.0, f_bell * 2.756, f_bell * 4.07], [0.55, 0.30, 0.18, 0.10], [0.62, 0.38, 0.24, 0.14], 0.0)
			_add_modal_bank(buf, total_n, 0.010, [f_bell * 5.4], [0.12], [0.035], 0.0)
			return 0.62

		"ui_level_unlock":
			# Crisp wax seal stamp thump -> warm bronze chime overtone
			_add_thud(buf, total_n, 0.015, 0.12, 165.0 * j, 62.0, 0.72)
			_add_modal_bank(buf, total_n, 0.015, [280.0 * j, 640.0 * j], [0.40, 0.24], [0.045, 0.03], 0.0)
			var f_chime := 587.33 * j  # D5 warm bronze
			_add_modal_bank(buf, total_n, 0.11, [f_chime, f_chime * 1.5, f_chime * 2.0, f_chime * 2.756, f_chime * 4.0], [0.50, 0.32, 0.26, 0.15, 0.09], [0.85, 0.72, 0.54, 0.34, 0.22], 0.0)
			return 0.68

		"ui_parchment_rustle":
			_add_filtered_noise_env(buf, total_n, 0.01, dur * 0.90, 2400.0, 4600.0, 1.3, "bp", 0.18, 0.35, 0.55, seed, cue_hash, 10)
			_add_micro_grains(buf, total_n, 0.03, dur * 0.80, 12, 3000.0, 6500.0, 0.014, 0.25, seed, cue_hash, 11)
			return 0.58

		"ui_quill_scratch":
			_add_filtered_noise_env(buf, total_n, 0.02, dur * 0.38, 3600.0, 5200.0, 2.2, "bp", 0.10, 0.25, 0.45, seed, cue_hash, 10)
			_add_filtered_noise_env(buf, total_n, dur * 0.46, dur * 0.42, 4200.0, 2900.0, 2.0, "bp", 0.10, 0.28, 0.42, seed, cue_hash, 11)
			return 0.56

		"ui_wax_seal":
			_add_thud(buf, total_n, 0.01, 0.14, 150.0 * j, 55.0, 0.78)
			_add_modal_bank(buf, total_n, 0.01, [240.0 * j, 520.0 * j, 1050.0 * j], [0.45, 0.30, 0.18], [0.05, 0.03, 0.018], 0.0)
			return 0.66

		# ---------------- Weapon Swings & Releases (8 families) ----------------
		"wpn_swing_blade":
			_add_whoosh(buf, total_n, 0.02, dur * 0.88, 520.0 * j, 2850.0 * j, 780.0 * j, 2.8, 0.30, 0.75, seed, cue_hash, 10)
			_add_modal_bank(buf, total_n, 0.07, [1680.0 * j, 3320.0 * j], [0.16, 0.11], [0.14, 0.10], 180.0)
			return 0.74

		"wpn_swing_short":
			_add_whoosh(buf, total_n, 0.01, dur * 0.85, 1100.0 * j, 4200.0 * j, 1500.0 * j, 3.2, 0.24, 0.72, seed, cue_hash, 10)
			return 0.68

		"wpn_swing_heavy":
			_add_whoosh(buf, total_n, 0.02, dur * 0.90, 170.0 * j, 980.0 * j, 240.0 * j, 2.6, 0.38, 0.85, seed, cue_hash, 10)
			_add_whoosh(buf, total_n, 0.06, dur * 0.80, 620.0 * j, 1850.0 * j, 540.0 * j, 3.8, 0.42, 0.42, seed, cue_hash, 11)
			_add_thud(buf, total_n, 0.18, 0.24, 110.0 * j, 55.0, 0.35)
			return 0.80

		"wpn_swing_blunt":
			_add_whoosh(buf, total_n, 0.02, dur * 0.88, 150.0 * j, 760.0 * j, 190.0 * j, 2.2, 0.36, 0.84, seed, cue_hash, 10)
			_add_thud(buf, total_n, 0.14, 0.22, 95.0 * j, 48.0, 0.42)
			return 0.78

		"wpn_swing_polearm":
			_add_whoosh(buf, total_n, 0.02, dur * 0.92, 260.0 * j, 1550.0 * j, 380.0 * j, 2.0, 0.36, 0.76, seed, cue_hash, 10)
			_add_filtered_noise_env(buf, total_n, 0.08, dur * 0.72, 1900.0, 1100.0, 1.3, "bp", 0.25, 0.35, 0.38, seed, cue_hash, 11)
			return 0.75

		"wpn_ranged_release":
			# Bowstring snap + taut decaying twang + arrow fletching zip
			_add_modal_bank(buf, total_n, 0.010, [145.0 * j, 290.0 * j, 442.0 * j, 610.0 * j], [0.58, 0.36, 0.22, 0.12], [0.24, 0.17, 0.12, 0.08], -22.0)
			_add_whoosh(buf, total_n, 0.025, dur * 0.65, 2200.0 * j, 5200.0 * j, 1400.0 * j, 3.0, 0.18, 0.55, seed, cue_hash, 10)
			return 0.76

		"wpn_thrown_release":
			# Brisk spinning whoosh with subtle AM rotation flutter
			_add_whoosh(buf, total_n, 0.015, dur * 0.88, 700.0 * j, 2600.0 * j, 950.0 * j, 2.6, 0.28, 0.74, seed, cue_hash, 10)
			_apply_am_flutter(buf, total_n, 18.0 * j, 0.38)
			return 0.72

		"wpn_swing_unarmed":
			_add_whoosh(buf, total_n, 0.012, dur * 0.84, 340.0 * j, 1450.0 * j, 420.0 * j, 1.7, 0.26, 0.74, seed, cue_hash, 10)
			return 0.68

		# ---------------- Armour & Material Impacts, Blocks & Parry ----------------
		"hit_flesh":
			_add_thud(buf, total_n, 0.005, 0.16, 175.0 * j, 46.0, 0.88)
			_add_filtered_noise_env(buf, total_n, 0.004, 0.15, 1900.0, 520.0, 1.6, "bp", 0.04, 0.25, 0.56, seed, cue_hash, 10)
			_add_bubbles(buf, total_n, 0.018, 0.18, 5, 550.0, 1450.0, 0.22, seed, cue_hash, 11)
			return 0.82

		"thud_cloth":
			_add_thud(buf, total_n, 0.006, 0.15, 120.0 * j, 44.0, 0.82)
			_add_filtered_noise_env(buf, total_n, 0.008, 0.22, 1300.0, 420.0, 1.0, "lp", 0.05, 0.30, 0.58, seed, cue_hash, 10)
			_add_filtered_noise_env(buf, total_n, 0.020, 0.14, 3200.0, 1800.0, 1.5, "bp", 0.10, 0.30, 0.24, seed, cue_hash, 11)
			return 0.76

		"hit_leather":
			_add_thud(buf, total_n, 0.005, 0.13, 210.0 * j, 62.0, 0.78)
			_add_filtered_noise_env(buf, total_n, 0.003, 0.10, 2600.0, 950.0, 2.2, "bp", 0.03, 0.18, 0.68, seed, cue_hash, 10)
			_add_modal_bank(buf, total_n, 0.005, [310.0 * j, 690.0 * j], [0.35, 0.24], [0.05, 0.03], -40.0)
			return 0.78

		"hit_plate":
			_add_thud(buf, total_n, 0.004, 0.12, 260.0 * j, 85.0, 0.65)
			var f_p := 420.0 * j
			_add_modal_bank(buf, total_n, 0.005,
				[f_p, f_p * 1.47, f_p * 2.09, f_p * 2.83, f_p * 3.74, f_p * 5.12],
				[0.48, 0.42, 0.36, 0.28, 0.22, 0.14],
				[0.36, 0.30, 0.24, 0.18, 0.13, 0.09], 0.0)
			_add_filtered_noise_env(buf, total_n, 0.003, 0.09, 3600.0, 1600.0, 1.8, "hp", 0.04, 0.15, 0.45, seed, cue_hash, 10)
			return 0.84

		"hit_bone_chitin":
			_add_thud(buf, total_n, 0.006, 0.10, 230.0 * j, 75.0, 0.56)
			_add_modal_bank(buf, total_n, 0.005, [780.0 * j, 1520.0 * j, 2640.0 * j, 4120.0 * j], [0.42, 0.40, 0.30, 0.20], [0.042, 0.034, 0.025, 0.018], 0.0)
			_add_micro_grains(buf, total_n, 0.015, 0.32, 11, 1600.0, 5200.0, 0.016, 0.55, seed, cue_hash, 10)
			return 0.80

		"clang_metal":
			var f_m := 560.0 * j
			_add_modal_bank(buf, total_n, 0.005,
				[f_m, f_m * 1.53, f_m * 2.27, f_m * 3.19, f_m * 4.41, f_m * 5.88],
				[0.46, 0.44, 0.38, 0.30, 0.22, 0.15],
				[0.34, 0.28, 0.22, 0.16, 0.12, 0.08], 0.0)
			_add_filtered_noise_env(buf, total_n, 0.003, 0.08, 4200.0, 2200.0, 2.0, "hp", 0.04, 0.15, 0.42, seed, cue_hash, 10)
			return 0.82

		"impact_wood":
			_add_thud(buf, total_n, 0.005, 0.13, 195.0 * j, 72.0, 0.78)
			_add_modal_bank(buf, total_n, 0.005, [185.0 * j, 390.0 * j, 760.0 * j, 1340.0 * j], [0.54, 0.42, 0.26, 0.16], [0.085, 0.062, 0.040, 0.025], 0.0)
			_add_filtered_noise_env(buf, total_n, 0.004, 0.07, 1600.0, 700.0, 1.8, "bp", 0.05, 0.20, 0.42, seed, cue_hash, 10)
			return 0.80

		"combat_parry":
			# Bright steel-on-steel shimmer & high clink
			var f_par := 1120.0 * j
			_add_modal_bank(buf, total_n, 0.005,
				[f_par, f_par * 1.41, f_par * 2.07, f_par * 2.89, f_par * 3.82, f_par * 4.95],
				[0.44, 0.48, 0.42, 0.34, 0.24, 0.16],
				[0.52, 0.44, 0.36, 0.28, 0.20, 0.14], 0.0)
			_add_modal_bank(buf, total_n, 0.028, [2640.0 * j, 4180.0 * j], [0.28, 0.22], [0.35, 0.25], 0.0)
			_add_filtered_noise_env(buf, total_n, 0.003, 0.07, 5000.0, 3200.0, 2.2, "hp", 0.04, 0.18, 0.45, seed, cue_hash, 10)
			return 0.82

		# ---------------- Actor Hurt & Death (8 body groups + skeleton) ----------------
		"actor_humanoid_hurt":
			_add_vocal_formant(buf, total_n, 0.015, 0.26, 155.0 * j, 98.0 * j, 540.0, 1180.0, 0.42, 0.0, 0.82, seed, cue_hash, 10)
			_add_filtered_noise_env(buf, total_n, 0.04, 0.34, 1400.0, 820.0, 1.5, "bp", 0.12, 0.35, 0.36, seed, cue_hash, 11)
			return 0.76

		"actor_humanoid_death":
			_add_vocal_formant(buf, total_n, 0.02, 0.62, 132.0 * j, 68.0 * j, 480.0, 1040.0, 0.48, 12.0, 0.78, seed, cue_hash, 10)
			_add_thud(buf, total_n, 0.68, 0.28, 115.0 * j, 38.0, 0.78)
			_add_filtered_noise_env(buf, total_n, 0.68, 0.36, 950.0, 340.0, 1.1, "lp", 0.06, 0.35, 0.48, seed, cue_hash, 11)
			return 0.78

		"actor_beast_hurt":
			_add_vocal_formant(buf, total_n, 0.015, 0.38, 145.0 * j, 265.0 * j, 620.0, 1520.0, 0.35, 36.0, 0.84, seed, cue_hash, 10)
			_add_vocal_formant(buf, total_n, 0.22, 0.28, 250.0 * j, 115.0 * j, 520.0, 1280.0, 0.40, 42.0, 0.56, seed, cue_hash, 11)
			return 0.78

		"actor_beast_death":
			_add_vocal_formant(buf, total_n, 0.02, 0.78, 180.0 * j, 62.0 * j, 460.0, 1120.0, 0.45, 28.0, 0.78, seed, cue_hash, 10)
			_add_thud(buf, total_n, 0.80, 0.32, 98.0 * j, 34.0, 0.84)
			_add_filtered_noise_env(buf, total_n, 0.78, 0.42, 850.0, 280.0, 1.1, "lp", 0.08, 0.35, 0.46, seed, cue_hash, 11)
			return 0.80

		"actor_reptile_hurt":
			_add_filtered_noise_env(buf, total_n, 0.015, 0.64, 2400.0 * j, 4600.0 * j, 2.8, "bp", 0.08, 0.32, 0.78, seed, cue_hash, 10)
			_add_vocal_formant(buf, total_n, 0.02, 0.40, 102.0 * j, 74.0 * j, 420.0, 1680.0, 0.55, 48.0, 0.56, seed, cue_hash, 11)
			return 0.76

		"actor_reptile_death":
			_add_filtered_noise_env(buf, total_n, 0.02, 0.96, 3800.0 * j, 1250.0 * j, 2.4, "bp", 0.08, 0.40, 0.70, seed, cue_hash, 10)
			_add_vocal_formant(buf, total_n, 0.02, 0.82, 96.0 * j, 52.0 * j, 390.0, 1420.0, 0.60, 32.0, 0.52, seed, cue_hash, 11)
			_add_thud(buf, total_n, 0.92, 0.32, 108.0 * j, 36.0, 0.82)
			return 0.78

		"actor_insect_hurt":
			_add_chirp_burst(buf, total_n, 0.01, 0.36, 7, 1950.0 * j, 3700.0 * j, 0.032, 0.62, seed, cue_hash, 10)
			_add_micro_grains(buf, total_n, 0.015, 0.46, 16, 2800.0, 6400.0, 0.012, 0.52, seed, cue_hash, 11)
			return 0.74

		"actor_insect_death":
			# Shell crunch + frantic fading leg rattle
			_add_thud(buf, total_n, 0.01, 0.12, 220.0 * j, 75.0, 0.58)
			_add_micro_grains(buf, total_n, 0.01, 0.30, 14, 1800.0, 5600.0, 0.018, 0.66, seed, cue_hash, 10)
			_add_micro_grains(buf, total_n, 0.24, 0.78, 22, 2600.0, 6200.0, 0.010, 0.42, seed, cue_hash, 11)
			return 0.76

		"actor_spirit_hurt":
			_add_spectral_wail(buf, total_n, 0.02, 0.64, 520.0 * j, 860.0 * j, 410.0 * j, 6.2, 0.68, seed, cue_hash, 10)
			_add_filtered_noise_env(buf, total_n, 0.01, 0.68, 1600.0, 3400.0, 3.5, "bp", 0.14, 0.40, 0.46, seed, cue_hash, 11)
			_apply_echo(buf, total_n, 0.11, 0.42)
			return 0.72

		"actor_spirit_death":
			_add_spectral_wail(buf, total_n, 0.02, 1.25, 740.0 * j, 290.0 * j, 190.0 * j, 4.8, 0.72, seed, cue_hash, 10)
			_add_filtered_noise_env(buf, total_n, 0.08, 1.35, 2400.0, 620.0, 2.8, "bp", 0.18, 0.45, 0.48, seed, cue_hash, 11)
			_apply_echo(buf, total_n, 0.14, 0.48)
			return 0.74

		"actor_avian_hurt":
			_add_chirp_burst(buf, total_n, 0.012, 0.34, 1, 2750.0 * j, 1650.0 * j, 0.24, 0.75, seed, cue_hash, 10)
			# Feathered wing flaps
			for k in 3:
				_add_whoosh(buf, total_n, 0.10 + float(k) * 0.15, 0.16, 220.0, 920.0, 260.0, 1.8, 0.35, 0.48, seed, cue_hash, 20 + k)
			return 0.74

		"actor_avian_death":
			_add_chirp_burst(buf, total_n, 0.015, 0.58, 1, 2450.0 * j, 820.0 * j, 0.48, 0.72, seed, cue_hash, 10)
			for k in 4:
				_add_whoosh(buf, total_n, 0.22 + float(k) * 0.17, 0.18, 200.0, 780.0, 220.0, 1.6, 0.35, 0.40 * (1.0 - float(k) * 0.18), seed, cue_hash, 20 + k)
			_add_thud(buf, total_n, 0.84, 0.24, 125.0 * j, 45.0, 0.68)
			return 0.76

		"actor_ooze_hurt":
			_add_filtered_noise_env(buf, total_n, 0.01, 0.56, 360.0, 1450.0, 4.0, "bp", 0.10, 0.35, 0.64, seed, cue_hash, 10)
			_add_bubbles(buf, total_n, 0.02, 0.58, 14, 190.0 * j, 860.0 * j, 0.68, seed, cue_hash, 11)
			return 0.74

		"actor_ooze_death":
			_add_thud(buf, total_n, 0.015, 0.22, 140.0 * j, 48.0, 0.66)
			_add_filtered_noise_env(buf, total_n, 0.015, 1.22, 1650.0, 320.0, 2.8, "bp", 0.06, 0.45, 0.68, seed, cue_hash, 10)
			_add_bubbles(buf, total_n, 0.05, 1.25, 28, 150.0 * j, 1050.0 * j, 0.62, seed, cue_hash, 11)
			return 0.78

		"actor_construct_hurt":
			_add_thud(buf, total_n, 0.008, 0.20, 145.0 * j, 46.0, 0.84)
			_add_filtered_noise_env(buf, total_n, 0.02, 0.54, 420.0, 1150.0, 2.4, "bp", 0.08, 0.35, 0.58, seed, cue_hash, 10)
			_add_micro_grains(buf, total_n, 0.03, 0.55, 14, 900.0, 3400.0, 0.024, 0.52, seed, cue_hash, 11)
			return 0.80

		"actor_construct_death":
			_add_thud(buf, total_n, 0.01, 0.28, 125.0 * j, 34.0, 0.86)
			_add_thud(buf, total_n, 0.36, 0.26, 105.0 * j, 32.0, 0.74)
			_add_thud(buf, total_n, 0.74, 0.22, 92.0 * j, 30.0, 0.58)
			_add_filtered_noise_env(buf, total_n, 0.02, 1.32, 980.0, 240.0, 1.4, "lp", 0.05, 0.45, 0.64, seed, cue_hash, 10)
			_add_micro_grains(buf, total_n, 0.04, 1.32, 34, 700.0, 3800.0, 0.022, 0.56, seed, cue_hash, 11)
			return 0.84

		"actor_skeleton_hurt", "actor_skeleton_death", "bone_rattle":
			var death := (name == "actor_skeleton_death")
			var cnt := 26 if death else 13
			_add_modal_bank(buf, total_n, 0.01, [920.0 * j, 1780.0 * j, 2940.0 * j], [0.42, 0.38, 0.24], [0.045, 0.032, 0.022], 0.0)
			_add_micro_grains(buf, total_n, 0.02, dur * 0.86, cnt, 1100.0, 4600.0, 0.016, 0.62, seed, cue_hash, 10)
			if death:
				_add_thud(buf, total_n, 0.48, 0.20, 150.0, 52.0, 0.52)
			return 0.76

		# ---------------- MatterSim Reactions (7 cues) ----------------
		"matter_ignite":
			_add_whoosh(buf, total_n, 0.01, 0.72, 180.0 * j, 1650.0 * j, 360.0 * j, 1.6, 0.22, 0.82, seed, cue_hash, 10)
			_add_filtered_noise_env(buf, total_n, 0.06, dur * 0.88, 1200.0, 650.0, 1.1, "bp", 0.10, 0.40, 0.52, seed, cue_hash, 11)
			_add_micro_grains(buf, total_n, 0.08, dur * 0.86, 26, 2400.0, 6800.0, 0.011, 0.52, seed, cue_hash, 12)
			return 0.80

		"matter_fire_spread":
			# Roaring timber fire loop (seamlessly wrapped!)
			_add_ambient_noise_bed(buf, total_n, loop_dur, 180.0, 420.0, 1.2, "lp", 0.35, 0.62, seed, cue_hash, 10)
			_add_ambient_noise_bed(buf, total_n, loop_dur, 650.0, 1400.0, 1.6, "bp", 0.50, 0.48, seed, cue_hash, 11)
			_add_micro_grains(buf, total_n, 0.02, dur - 0.04, 64, 2400.0, 7400.0, 0.009, 0.58, seed, cue_hash, 12)
			return 0.72

		"matter_quench_steam":
			_add_filtered_noise_env(buf, total_n, 0.01, dur * 0.94, 4800.0, 1950.0, 1.2, "hp", 0.04, 0.45, 0.84, seed, cue_hash, 10)
			_add_filtered_noise_env(buf, total_n, 0.02, dur * 0.85, 2200.0, 900.0, 1.8, "bp", 0.06, 0.42, 0.52, seed, cue_hash, 11)
			_add_bubbles(buf, total_n, 0.03, dur * 0.70, 16, 600.0, 2200.0, 0.28, seed, cue_hash, 12)
			return 0.76

		"matter_freeze":
			_add_filtered_noise_env(buf, total_n, 0.02, dur * 0.85, 3600.0, 5800.0, 2.6, "bp", 0.14, 0.35, 0.48, seed, cue_hash, 10)
			_add_crystalline_chimes(buf, total_n, 0.02, dur * 0.86, 16, 1900.0 * j, 6200.0 * j, 0.14, 0.64, seed, cue_hash, 11)
			_add_micro_grains(buf, total_n, 0.04, dur * 0.80, 20, 3200.0, 7200.0, 0.012, 0.46, seed, cue_hash, 12)
			return 0.76

		"matter_electric_arc":
			_add_electric_crackle(buf, total_n, 0.01, dur * 0.92, 120.0 * j, 34, 0.78, seed, cue_hash, 10)
			return 0.78

		"matter_corrode":
			_add_filtered_noise_env(buf, total_n, 0.02, dur * 0.92, 2800.0, 4400.0, 1.6, "hp", 0.10, 0.40, 0.58, seed, cue_hash, 10)
			_add_bubbles(buf, total_n, 0.03, dur * 0.90, 30, 320.0, 1650.0, 0.58, seed, cue_hash, 11)
			return 0.72

		"matter_sanctity_ward":
			# Quiet continuous hallowed shimmer loop (integer harmonic cycles over loop_dur!)
			_add_periodic_pad(buf, total_n, loop_dur, [293.66, 440.0, 587.33, 880.0], [0.36, 0.28, 0.20, 0.12], 0.50, seed, cue_hash, 10)
			_add_ambient_noise_bed(buf, total_n, loop_dur, 2400.0, 4200.0, 3.2, "bp", 0.25, 0.18, seed, cue_hash, 11)
			return 0.54

		# ---------------- Magic Spells (9 schools x cast/impact = 18 cues) ----------------
		"spell_heat_cast":
			_add_whoosh(buf, total_n, 0.01, dur * 0.88, 220.0 * j, 2200.0 * j, 480.0 * j, 2.0, 0.28, 0.82, seed, cue_hash, 10)
			_add_micro_grains(buf, total_n, 0.06, dur * 0.80, 18, 2200.0, 6400.0, 0.012, 0.45, seed, cue_hash, 11)
			return 0.80

		"spell_heat_impact":
			_add_thud(buf, total_n, 0.006, 0.26, 165.0 * j, 36.0, 0.90)
			_add_whoosh(buf, total_n, 0.01, dur * 0.86, 1400.0 * j, 2800.0 * j, 280.0 * j, 1.5, 0.14, 0.78, seed, cue_hash, 10)
			_add_micro_grains(buf, total_n, 0.08, dur * 0.82, 24, 2400.0, 7000.0, 0.011, 0.52, seed, cue_hash, 11)
			return 0.86

		"spell_cold_cast":
			_add_whoosh(buf, total_n, 0.01, dur * 0.88, 1200.0 * j, 4400.0 * j, 1800.0 * j, 2.8, 0.30, 0.66, seed, cue_hash, 10)
			_add_crystalline_chimes(buf, total_n, 0.03, dur * 0.82, 14, 2200.0 * j, 6400.0 * j, 0.16, 0.62, seed, cue_hash, 11)
			return 0.76

		"spell_cold_impact":
			_add_thud(buf, total_n, 0.006, 0.14, 210.0 * j, 68.0, 0.66)
			_add_crystalline_chimes(buf, total_n, 0.008, dur * 0.82, 18, 1800.0 * j, 6800.0 * j, 0.14, 0.72, seed, cue_hash, 10)
			_add_micro_grains(buf, total_n, 0.01, dur * 0.72, 22, 3400.0, 7600.0, 0.013, 0.58, seed, cue_hash, 11)
			return 0.82

		"spell_charge_cast":
			_add_electric_crackle(buf, total_n, 0.01, dur * 0.88, 140.0 * j, 26, 0.80, seed, cue_hash, 10)
			_add_whoosh(buf, total_n, 0.05, dur * 0.72, 1600.0 * j, 5200.0 * j, 2400.0 * j, 3.0, 0.35, 0.44, seed, cue_hash, 11)
			return 0.80

		"spell_charge_impact":
			_add_thud(buf, total_n, 0.005, 0.34, 150.0 * j, 32.0, 0.92)
			_add_electric_crackle(buf, total_n, 0.004, dur * 0.65, 110.0 * j, 30, 0.82, seed, cue_hash, 10)
			_add_filtered_noise_env(buf, total_n, 0.03, dur * 0.92, 650.0, 120.0, 1.1, "lp", 0.04, 0.45, 0.74, seed, cue_hash, 11)
			_apply_echo(buf, total_n, 0.13, 0.35)
			return 0.86

		"spell_water_cast":
			_add_whoosh(buf, total_n, 0.01, dur * 0.88, 420.0 * j, 2400.0 * j, 650.0 * j, 2.2, 0.30, 0.76, seed, cue_hash, 10)
			_add_bubbles(buf, total_n, 0.04, dur * 0.80, 16, 380.0, 1750.0, 0.46, seed, cue_hash, 11)
			return 0.76

		"spell_water_impact":
			_add_thud(buf, total_n, 0.008, 0.22, 160.0 * j, 46.0, 0.76)
			_add_filtered_noise_env(buf, total_n, 0.008, dur * 0.90, 2600.0, 520.0, 1.4, "bp", 0.04, 0.42, 0.82, seed, cue_hash, 10)
			_add_bubbles(buf, total_n, 0.05, dur * 0.86, 24, 340.0, 2100.0, 0.54, seed, cue_hash, 11)
			return 0.82

		"spell_earth_cast":
			_add_filtered_noise_env(buf, total_n, 0.01, dur * 0.92, 140.0, 380.0, 1.8, "lp", 0.16, 0.35, 0.84, seed, cue_hash, 10)
			_add_thud(buf, total_n, 0.08, 0.42, 72.0 * j, 34.0, 0.62)
			_add_micro_grains(buf, total_n, 0.06, dur * 0.84, 22, 520.0, 2200.0, 0.025, 0.42, seed, cue_hash, 11)
			return 0.80

		"spell_earth_impact":
			_add_thud(buf, total_n, 0.006, 0.36, 118.0 * j, 30.0, 0.92)
			_add_filtered_noise_env(buf, total_n, 0.01, dur * 0.88, 680.0, 160.0, 1.2, "lp", 0.04, 0.45, 0.72, seed, cue_hash, 10)
			_add_micro_grains(buf, total_n, 0.04, dur * 0.84, 28, 650.0, 2900.0, 0.022, 0.50, seed, cue_hash, 11)
			return 0.86

		"spell_rot_cast":
			_add_filtered_noise_env(buf, total_n, 0.01, dur * 0.88, 1200.0, 3400.0, 2.4, "bp", 0.14, 0.35, 0.64, seed, cue_hash, 10)
			_add_bubbles(buf, total_n, 0.03, dur * 0.84, 22, 240.0, 1200.0, 0.64, seed, cue_hash, 11)
			return 0.76

		"spell_rot_impact":
			_add_thud(buf, total_n, 0.008, 0.16, 145.0 * j, 52.0, 0.62)
			_add_filtered_noise_env(buf, total_n, 0.01, dur * 0.90, 3800.0, 1600.0, 1.8, "hp", 0.05, 0.42, 0.68, seed, cue_hash, 10)
			_add_bubbles(buf, total_n, 0.03, dur * 0.88, 26, 220.0, 1550.0, 0.66, seed, cue_hash, 11)
			return 0.78

		"spell_sanctity_cast":
			var f_s := 523.25 * j  # C5 temple bell
			_add_modal_bank(buf, total_n, 0.04, [f_s, f_s * 1.5, f_s * 2.0, f_s * 2.756, f_s * 4.0], [0.52, 0.34, 0.28, 0.16, 0.10], [0.82, 0.68, 0.54, 0.36, 0.22], 0.0)
			_add_filtered_noise_env(buf, total_n, 0.02, dur * 0.85, 2200.0, 4400.0, 3.0, "bp", 0.25, 0.40, 0.32, seed, cue_hash, 10)
			_apply_echo(buf, total_n, 0.12, 0.32)
			return 0.74

		"spell_sanctity_impact":
			var f_si := 783.99 * j  # G5 bright cleansing bell
			_add_modal_bank(buf, total_n, 0.008, [f_si, f_si * 2.0, f_si * 2.756, f_si * 4.07], [0.54, 0.34, 0.22, 0.14], [0.76, 0.52, 0.34, 0.20], 0.0)
			_add_filtered_noise_env(buf, total_n, 0.006, dur * 0.72, 5200.0, 2400.0, 2.2, "hp", 0.04, 0.40, 0.54, seed, cue_hash, 10)
			_add_crystalline_chimes(buf, total_n, 0.02, dur * 0.65, 10, 2400.0, 5800.0, 0.18, 0.36, seed, cue_hash, 11)
			return 0.78

		"spell_air_cast":
			_add_whoosh(buf, total_n, 0.01, dur * 0.88, 600.0 * j, 3600.0 * j, 900.0 * j, 3.2, 0.26, 0.80, seed, cue_hash, 10)
			_add_whoosh(buf, total_n, 0.06, dur * 0.78, 1200.0 * j, 4800.0 * j, 1500.0 * j, 3.8, 0.32, 0.44, seed, cue_hash, 11)
			return 0.76

		"spell_air_impact":
			_add_thud(buf, total_n, 0.008, 0.18, 130.0 * j, 44.0, 0.72)
			_add_whoosh(buf, total_n, 0.01, dur * 0.86, 2600.0 * j, 1400.0 * j, 420.0 * j, 1.8, 0.12, 0.76, seed, cue_hash, 10)
			_add_micro_grains(buf, total_n, 0.04, dur * 0.78, 16, 2600.0, 6200.0, 0.014, 0.34, seed, cue_hash, 11)
			return 0.78

		"spell_mind_cast":
			# Hushed whisper swirl + eerie glass-rim resonance
			_add_spectral_wail(buf, total_n, 0.03, dur * 0.88, 660.0 * j, 740.0 * j, 620.0 * j, 3.5, 0.52, seed, cue_hash, 10)
			_add_whoosh(buf, total_n, 0.02, dur * 0.88, 1500.0, 3800.0, 1900.0, 3.6, 0.45, 0.56, seed, cue_hash, 11)
			_apply_echo(buf, total_n, 0.11, 0.40)
			return 0.70

		"spell_mind_impact":
			# Reversed-air swell hush + hollow shimmering pulse
			_add_whoosh(buf, total_n, 0.02, dur * 0.55, 900.0, 3400.0, 2600.0, 3.4, 0.78, 0.64, seed, cue_hash, 10)
			_add_modal_bank(buf, total_n, dur * 0.42, [494.0 * j, 741.0 * j, 1185.0 * j], [0.44, 0.34, 0.22], [0.46, 0.36, 0.24], -14.0)
			_apply_echo(buf, total_n, 0.13, 0.42)
			return 0.72

		# ---------------- Outdoor Biome Ambience Loops (11 Batch-1 + 4 aliases) ----------------
		"amb_temperate", "amb_forest":
			# Gentle breeze rustling leaves/grass + distant skylark chirps
			_add_ambient_noise_bed(buf, total_n, loop_dur, 420.0, 980.0, 1.4, "bp", 0.25, 0.52, seed, cue_hash, 10)
			_add_ambient_noise_bed(buf, total_n, loop_dur, 2200.0, 3600.0, 1.2, "bp", 0.50, 0.28, seed, cue_hash, 11)
			_add_chirp_burst(buf, total_n, 0.35, dur - 0.70, 5, 2900.0, 4400.0, 0.08, 0.22, seed, cue_hash, 12)
			return 0.52

		"amb_highland", "amb_moor":
			# Cool mountain wind sighing through pines + faint gravel stream
			_add_ambient_noise_bed(buf, total_n, loop_dur, 320.0, 780.0, 2.4, "bp", 0.25, 0.58, seed, cue_hash, 10)
			_add_ambient_noise_bed(buf, total_n, loop_dur, 1400.0, 2400.0, 1.3, "bp", 0.50, 0.26, seed, cue_hash, 11)
			_add_ambient_noise_bed(buf, total_n, loop_dur, 90.0, 210.0, 1.2, "lp", 0.25, 0.30, seed, cue_hash, 12)
			return 0.54

		"amb_wetland":
			# Gentle water lapping + reeds + distant frog croaks
			_add_ambient_noise_bed(buf, total_n, loop_dur, 260.0, 620.0, 1.5, "bp", 0.50, 0.46, seed, cue_hash, 10)
			_add_bubbles(buf, total_n, 0.15, dur - 0.30, 18, 280.0, 1100.0, 0.26, seed, cue_hash, 11)
			# Subtle low rhythmic frog croaks
			for k in 3:
				var t0 := 0.55 + float(k) * (loop_dur / 3.1)
				if t0 < dur - 0.35:
					_add_vocal_formant(buf, total_n, t0, 0.18, 125.0, 155.0, 420.0, 960.0, 0.15, 28.0, 0.24, seed, cue_hash, 30 + k)
			return 0.52

		"amb_dark":
			# Desolate moaning witchwood wind + sparse dry scrapes
			_add_ambient_noise_bed(buf, total_n, loop_dur, 180.0, 460.0, 3.6, "bp", 0.25, 0.54, seed, cue_hash, 10)
			_add_periodic_pad(buf, total_n, loop_dur, [110.0, 164.81], [0.22, 0.14], 0.25, seed, cue_hash, 11)
			_add_micro_grains(buf, total_n, 0.20, dur - 0.40, 10, 1800.0, 4200.0, 0.025, 0.22, seed, cue_hash, 12)
			return 0.50

		"amb_coastal":
			# Steady rolling ocean surf surges + salty sea breeze
			_add_ambient_noise_bed(buf, total_n, loop_dur, 120.0, 520.0, 1.2, "lp", 0.25, 0.66, seed, cue_hash, 10)
			_add_ambient_noise_bed(buf, total_n, loop_dur, 900.0, 2600.0, 1.4, "bp", 0.25, 0.42, seed, cue_hash, 11)
			return 0.58

		"amb_cold":
			# Biting arctic whistling wind + faint creaking ice
			_add_ambient_noise_bed(buf, total_n, loop_dur, 580.0, 1380.0, 4.2, "bp", 0.25, 0.56, seed, cue_hash, 10)
			_add_ambient_noise_bed(buf, total_n, loop_dur, 1900.0, 3400.0, 1.8, "bp", 0.50, 0.22, seed, cue_hash, 11)
			_add_crystalline_chimes(buf, total_n, 0.40, dur - 0.80, 5, 1600.0, 3400.0, 0.14, 0.18, seed, cue_hash, 12)
			return 0.54

		"amb_arid":
			# Dusty warm wind sighing with faint canyon formant
			_add_ambient_noise_bed(buf, total_n, loop_dur, 380.0, 920.0, 2.8, "bp", 0.25, 0.54, seed, cue_hash, 10)
			_add_ambient_noise_bed(buf, total_n, loop_dur, 1800.0, 3000.0, 1.5, "bp", 0.50, 0.26, seed, cue_hash, 11)
			return 0.50

		"amb_hot":
			# Warm sand hiss + distant dry cicadas humming
			_add_ambient_noise_bed(buf, total_n, loop_dur, 1900.0, 3600.0, 1.4, "bp", 0.25, 0.42, seed, cue_hash, 10)
			_add_periodic_pad(buf, total_n, loop_dur, [3850.0, 4120.0], [0.16, 0.14], 4.0, seed, cue_hash, 11)
			_add_ambient_noise_bed(buf, total_n, loop_dur, 280.0, 560.0, 1.6, "bp", 0.25, 0.30, seed, cue_hash, 12)
			return 0.50

		"amb_volcanic":
			# Deep subterranean rumble + faint steam vents + grit wind
			_add_ambient_noise_bed(buf, total_n, loop_dur, 48.0, 140.0, 1.4, "lp", 0.25, 0.68, seed, cue_hash, 10)
			_add_ambient_noise_bed(buf, total_n, loop_dur, 1800.0, 3400.0, 1.6, "bp", 0.50, 0.24, seed, cue_hash, 11)
			_add_micro_grains(buf, total_n, 0.20, dur - 0.40, 12, 1200.0, 3200.0, 0.02, 0.20, seed, cue_hash, 12)
			return 0.56

		"amb_arcane":
			# Thin high wind + faint crystalline glass shimmers + quiet drips
			_add_ambient_noise_bed(buf, total_n, loop_dur, 900.0, 1800.0, 3.6, "bp", 0.25, 0.34, seed, cue_hash, 10)
			_add_periodic_pad(buf, total_n, loop_dur, [528.0, 792.0, 1320.0], [0.22, 0.16, 0.10], 0.50, seed, cue_hash, 11)
			_add_crystalline_chimes(buf, total_n, 0.30, dur - 0.60, 8, 2200.0, 5600.0, 0.26, 0.28, seed, cue_hash, 12)
			return 0.52

		"amb_tropical":
			# Humid canopy insect chorus + occasional leaf water drips + breeze
			_add_ambient_noise_bed(buf, total_n, loop_dur, 600.0, 1400.0, 1.3, "bp", 0.25, 0.42, seed, cue_hash, 10)
			_add_periodic_pad(buf, total_n, loop_dur, [3200.0, 4600.0], [0.15, 0.12], 3.0, seed, cue_hash, 11)
			_add_bubbles(buf, total_n, 0.20, dur - 0.40, 16, 680.0, 2200.0, 0.26, seed, cue_hash, 12)
			_add_chirp_burst(buf, total_n, 0.45, dur - 0.90, 4, 2100.0, 3800.0, 0.10, 0.22, seed, cue_hash, 13)
			return 0.52

		"amb_wind":
			_add_ambient_noise_bed(buf, total_n, loop_dur, 260.0, 840.0, 3.0, "bp", 0.25, 0.60, seed, cue_hash, 10)
			return 0.52

		"amb_river":
			_add_ambient_noise_bed(buf, total_n, loop_dur, 480.0, 1800.0, 1.2, "bp", 0.50, 0.56, seed, cue_hash, 10)
			_add_bubbles(buf, total_n, 0.10, dur - 0.20, 26, 420.0, 1800.0, 0.28, seed, cue_hash, 11)
			return 0.54

		# ---------------- ValleySurfaces workplace & world cues ----------------
		"anvil_hit":
			var f_a := 740.0 * j
			_add_modal_bank(buf, total_n, 0.005, [f_a, f_a * 1.48, f_a * 2.13, f_a * 3.05, f_a * 4.22], [0.52, 0.42, 0.34, 0.24, 0.16], [0.46, 0.36, 0.26, 0.18, 0.12], 0.0)
			_add_thud(buf, total_n, 0.004, 0.08, 280.0 * j, 95.0, 0.52)
			return 0.80

		"saw_cut":
			_add_filtered_noise_env(buf, total_n, 0.01, dur * 0.42, 1600.0, 2800.0, 2.2, "bp", 0.12, 0.25, 0.64, seed, cue_hash, 10)
			_add_filtered_noise_env(buf, total_n, dur * 0.48, dur * 0.44, 2400.0, 1300.0, 2.0, "bp", 0.12, 0.28, 0.58, seed, cue_hash, 11)
			return 0.70

		"wheat_scythe":
			_add_whoosh(buf, total_n, 0.01, dur * 0.85, 900.0 * j, 3400.0 * j, 1200.0 * j, 2.0, 0.28, 0.68, seed, cue_hash, 10)
			_add_micro_grains(buf, total_n, 0.08, dur * 0.65, 16, 2600.0, 5800.0, 0.014, 0.34, seed, cue_hash, 11)
			return 0.68

		"fine_horn":
			_add_vocal_formant(buf, total_n, 0.02, dur * 0.86, 220.0 * j, 216.0 * j, 520.0, 1080.0, 0.12, 0.0, 0.78, seed, cue_hash, 10)
			return 0.72

		"sleep_chime":
			var f_sl := 440.0 * j
			_add_modal_bank(buf, total_n, 0.02, [f_sl, f_sl * 1.5, f_sl * 2.0, f_sl * 3.0], [0.48, 0.32, 0.22, 0.12], [0.68, 0.55, 0.42, 0.26], 0.0)
			return 0.60

		_:
			# Graceful category-aware fallback for any unknown or uncatalogued cue
			if kind == "amb" or kind == "loop" or kind == "music":
				_add_ambient_noise_bed(buf, total_n, loop_dur, 320.0 * j, 820.0 * j, 1.8, "bp", 0.25, 0.46, seed, cue_hash, 90)
				return 0.48
			_add_modal_bank(buf, total_n, 0.008, [260.0 * j, 580.0 * j, 1180.0 * j], [0.46, 0.34, 0.20], [0.06, 0.04, 0.025], 0.0)
			_add_filtered_noise_env(buf, total_n, 0.006, minf(0.18, dur * 0.65), 1400.0 * j, 620.0 * j, 1.4, "bp", 0.08, 0.35, 0.38, seed, cue_hash, 91)
			return 0.56


# ==============================================================================
# Deterministic RNG & DSP Primitives (ZERO raw engine RNG!)
# ==============================================================================

static func _rng_f(seed: int, cue_hash: int, key: int) -> float:
	return RealmRng.draw_f01(seed, cue_hash, RealmRng.STREAM_CNT_TEXT, key, 0)


static func _rng_state(seed: int, cue_hash: int, layer: int) -> int:
	return RealmRng.draw_u64(seed, cue_hash, RealmRng.STREAM_CNT_TEXT, layer, 0)


## Exact inline SplitMix64 noise stream step matching RealmRng.splitmix64().
## Mutates a 1-element int array state [st] or used inline in tight loops.
static func _add_thud(buf: PackedFloat32Array, total_n: int, start_s: float, dur_s: float, f_start: float, f_end: float, amp: float) -> void:
	var i0 := clampi(int(round(start_s * float(SAMPLE_RATE))), 0, total_n)
	var len_n := maxi(1, int(round(dur_s * float(SAMPLE_RATE))))
	var i1 := mini(total_n, i0 + len_n)
	var inv_sr := 1.0 / float(SAMPLE_RATE)
	var phase := 0.0
	var decay := 5.5 / maxf(dur_s, 0.02)
	for i in range(i0, i1):
		var t := float(i - i0) * inv_sr
		var u := t / maxf(dur_s, 0.001)
		var f := f_end + (f_start - f_end) * exp(-u * 6.5)
		phase += TWO_PI * f * inv_sr
		var att := minf(1.0, t / 0.003)
		var env := att * exp(-t * decay)
		buf[i] += sin(phase) * env * amp


static func _add_modal_bank(buf: PackedFloat32Array, total_n: int, start_s: float, freqs: Array, amps: Array, decays: Array, bend_hz: float) -> void:
	var i0 := clampi(int(round(start_s * float(SAMPLE_RATE))), 0, total_n)
	if i0 >= total_n:
		return
	var inv_sr := 1.0 / float(SAMPLE_RATE)
	var count := mini(freqs.size(), mini(amps.size(), decays.size()))
	for m in count:
		var f0 := float(freqs[m])
		var a := float(amps[m])
		var d_s := maxf(float(decays[m]), 0.005)
		var max_t := minf(d_s * 5.2, float(total_n - i0) * inv_sr)
		var i1 := mini(total_n, i0 + int(round(max_t * float(SAMPLE_RATE))))
		var phase := 0.0
		var inv_d := 1.0 / d_s
		for i in range(i0, i1):
			var t := float(i - i0) * inv_sr
			var f := maxf(25.0, f0 + bend_hz * minf(1.0, t * inv_d))
			phase += TWO_PI * f * inv_sr
			var att := minf(1.0, t / 0.002)
			buf[i] += sin(phase) * att * exp(-t * inv_d * 3.0) * a


## Swept Cytomic TPT SVF filtered noise with attack/peak/decay envelope.
static func _add_filtered_noise_env(buf: PackedFloat32Array, total_n: int, start_s: float, dur_s: float, fc_start: float, fc_end: float, q: float, mode: String, attack_frac: float, decay_frac: float, amp: float, seed: int, cue_hash: int, layer: int) -> void:
	var i0 := clampi(int(round(start_s * float(SAMPLE_RATE))), 0, total_n)
	var len_n := maxi(16, int(round(dur_s * float(SAMPLE_RATE))))
	var i1 := mini(total_n, i0 + len_n)
	var inv_len := 1.0 / float(maxi(1, i1 - i0))
	var sr_f := float(SAMPLE_RATE)
	var max_fc := 0.45 * sr_f
	var k := clampf(1.0 / maxf(q, 0.5), 0.12, 2.0)
	var st := _rng_state(seed, cue_hash, layer)
	var ic1 := 0.0
	var ic2 := 0.0
	var a1 := 0.0
	var a2 := 0.0
	var a3 := 0.0
	var mode_id := 0 if mode == "lp" else (2 if mode == "hp" else 1)
	var att_f := clampf(attack_frac, 0.02, 0.85)
	var dec_start := clampf(1.0 - decay_frac, att_f, 0.98)

	for i in range(i0, i1):
		var rel := i - i0
		var u := float(rel) * inv_len
		if (rel & 15) == 0:
			var fc := clampf(lerpf(fc_start, fc_end, u), 25.0, max_fc)
			var g := tan(PI * fc / sr_f)
			a1 = 1.0 / (1.0 + g * (g + k))
			a2 = g * a1
			a3 = g * a2
		st += -7046029254386353131
		var z: int = st
		z = (z ^ (((z >> 1) & 0x7fffffffffffffff) >> 29)) * -4658895280553007687
		z = (z ^ (((z >> 1) & 0x7fffffffffffffff) >> 26)) * -7723592293110705685
		z = z ^ (((z >> 1) & 0x7fffffffffffffff) >> 30)
		var v0 := float((z >> 16) & 0xFFFF) * (2.0 / 65536.0) - 1.0
		var v3 := v0 - ic2
		var v1 := a1 * ic1 + a2 * v3
		var v2 := ic2 + a2 * ic1 + a3 * v3
		ic1 = 2.0 * v1 - ic1
		ic2 = 2.0 * v2 - ic2
		var sig := v2 if mode_id == 0 else ((v0 - k * v1 - v2) if mode_id == 2 else v1)
		var env := 1.0
		if u < att_f:
			env = sin((u / att_f) * PI * 0.5)
		elif u > dec_start:
			env = cos(((u - dec_start) / maxf(1.0 - dec_start, 0.001)) * PI * 0.5)
		buf[i] += sig * env * amp


## Bell-shaped pitch-swept bandpass whoosh (weapon swings, wind gusts, flame surges).
static func _add_whoosh(buf: PackedFloat32Array, total_n: int, start_s: float, dur_s: float, fc_lo: float, fc_peak: float, fc_tail: float, q: float, peak_pos: float, amp: float, seed: int, cue_hash: int, layer: int) -> void:
	var i0 := clampi(int(round(start_s * float(SAMPLE_RATE))), 0, total_n)
	var len_n := maxi(16, int(round(dur_s * float(SAMPLE_RATE))))
	var i1 := mini(total_n, i0 + len_n)
	var inv_len := 1.0 / float(maxi(1, i1 - i0))
	var sr_f := float(SAMPLE_RATE)
	var max_fc := 0.45 * sr_f
	var k := clampf(1.0 / maxf(q, 0.5), 0.14, 2.0)
	var pp := clampf(peak_pos, 0.08, 0.90)
	var st := _rng_state(seed, cue_hash, layer)
	var ic1 := 0.0
	var ic2 := 0.0
	var a1 := 0.0
	var a2 := 0.0
	var a3 := 0.0

	for i in range(i0, i1):
		var rel := i - i0
		var u := float(rel) * inv_len
		if (rel & 15) == 0:
			var fc: float
			if u < pp:
				var r := u / pp
				fc = lerpf(fc_lo, fc_peak, r * r)
			else:
				var r := (u - pp) / maxf(1.0 - pp, 0.001)
				fc = lerpf(fc_peak, fc_tail, sqrt(r))
			var g := tan(PI * clampf(fc, 25.0, max_fc) / sr_f)
			a1 = 1.0 / (1.0 + g * (g + k))
			a2 = g * a1
			a3 = g * a2
		st += -7046029254386353131
		var z: int = st
		z = (z ^ (((z >> 1) & 0x7fffffffffffffff) >> 29)) * -4658895280553007687
		z = (z ^ (((z >> 1) & 0x7fffffffffffffff) >> 26)) * -7723592293110705685
		z = z ^ (((z >> 1) & 0x7fffffffffffffff) >> 30)
		var v0 := float((z >> 16) & 0xFFFF) * (2.0 / 65536.0) - 1.0
		var v3 := v0 - ic2
		var v1 := a1 * ic1 + a2 * v3
		var v2 := ic2 + a2 * ic1 + a3 * v3
		ic1 = 2.0 * v1 - ic1
		ic2 = 2.0 * v2 - ic2
		var env: float
		if u < pp:
			env = sin((u / pp) * PI * 0.5)
		else:
			env = cos(((u - pp) / maxf(1.0 - pp, 0.001)) * PI * 0.5)
		buf[i] += v1 * env * env * amp


static func _apply_am_flutter(buf: PackedFloat32Array, total_n: int, rate_hz: float, depth: float) -> void:
	var inv_sr := 1.0 / float(SAMPLE_RATE)
	var d := clampf(depth, 0.0, 0.85)
	for i in total_n:
		var m := 1.0 - d * 0.5 * (1.0 - cos(TWO_PI * rate_hz * float(i) * inv_sr))
		buf[i] *= m


## Formant-filtered glottal vocal / growl / bark primitive (two parallel SVF formants).
static func _add_vocal_formant(buf: PackedFloat32Array, total_n: int, start_s: float, dur_s: float, f0_start: float, f0_end: float, form1: float, form2: float, breath: float, growl_hz: float, amp: float, seed: int, cue_hash: int, layer: int) -> void:
	var i0 := clampi(int(round(start_s * float(SAMPLE_RATE))), 0, total_n)
	var len_n := maxi(16, int(round(dur_s * float(SAMPLE_RATE))))
	var i1 := mini(total_n, i0 + len_n)
	var inv_sr := 1.0 / float(SAMPLE_RATE)
	var inv_len := 1.0 / float(maxi(1, i1 - i0))
	var sr_f := float(SAMPLE_RATE)
	var g1 := tan(PI * clampf(form1, 120.0, 0.42 * sr_f) / sr_f)
	var k1 := 0.22
	var a11 := 1.0 / (1.0 + g1 * (g1 + k1))
	var a12 := g1 * a11
	var a13 := g1 * a12
	var g2 := tan(PI * clampf(form2, 240.0, 0.42 * sr_f) / sr_f)
	var k2 := 0.26
	var a21 := 1.0 / (1.0 + g2 * (g2 + k2))
	var a22 := g2 * a21
	var a23 := g2 * a22

	var st := _rng_state(seed, cue_hash, layer)
	var phase := 0.0
	var ic1a := 0.0
	var ic2a := 0.0
	var ic1b := 0.0
	var ic2b := 0.0

	for i in range(i0, i1):
		var rel := i - i0
		var u := float(rel) * inv_len
		var t := float(rel) * inv_sr
		var f0 := lerpf(f0_start, f0_end, u)
		if growl_hz > 0.0:
			f0 *= 1.0 + 0.09 * sin(TWO_PI * growl_hz * t)
		phase += f0 * inv_sr
		if phase >= 1.0:
			phase -= floorf(phase)
		# Soft glottal sawtooth + breath noise
		st += -7046029254386353131
		var z: int = st
		z = (z ^ (((z >> 1) & 0x7fffffffffffffff) >> 29)) * -4658895280553007687
		z = (z ^ (((z >> 1) & 0x7fffffffffffffff) >> 26)) * -7723592293110705685
		z = z ^ (((z >> 1) & 0x7fffffffffffffff) >> 30)
		var nz := float((z >> 16) & 0xFFFF) * (2.0 / 65536.0) - 1.0
		var glot := (2.0 * phase - 1.0) * 0.65 + sin(TWO_PI * phase) * 0.35
		var src := glot * (1.0 - breath) + nz * breath

		var v3a := src - ic2a
		var v1a := a11 * ic1a + a12 * v3a
		var v2a := ic2a + a12 * ic1a + a13 * v3a
		ic1a = 2.0 * v1a - ic1a
		ic2a = 2.0 * v2a - ic2a

		var v3b := src - ic2b
		var v1b := a21 * ic1b + a22 * v3b
		var v2b := ic2b + a22 * ic1b + a23 * v3b
		ic1b = 2.0 * v1b - ic1b
		ic2b = 2.0 * v2b - ic2b

		var env := sin(minf(1.0, u / 0.12) * PI * 0.5) * cos(maxf(0.0, (u - 0.55) / 0.45) * PI * 0.5)
		buf[i] += (v1a * 0.65 + v1b * 0.45) * env * amp


## Eerie dual-detuned resonant spectral wail with vibrato (ghosts, mind magic).
static func _add_spectral_wail(buf: PackedFloat32Array, total_n: int, start_s: float, dur_s: float, f_start: float, f_mid: float, f_end: float, vib_hz: float, amp: float, seed: int, cue_hash: int, layer: int) -> void:
	var i0 := clampi(int(round(start_s * float(SAMPLE_RATE))), 0, total_n)
	var len_n := maxi(16, int(round(dur_s * float(SAMPLE_RATE))))
	var i1 := mini(total_n, i0 + len_n)
	var inv_sr := 1.0 / float(SAMPLE_RATE)
	var inv_len := 1.0 / float(maxi(1, i1 - i0))
	var p1 := _rng_f(seed, cue_hash, layer) * TWO_PI
	var p2 := _rng_f(seed, cue_hash, layer + 1) * TWO_PI
	var p3 := _rng_f(seed, cue_hash, layer + 2) * TWO_PI

	for i in range(i0, i1):
		var rel := i - i0
		var u := float(rel) * inv_len
		var t := float(rel) * inv_sr
		var f := lerpf(f_start, f_mid, u * 2.0) if u < 0.5 else lerpf(f_mid, f_end, (u - 0.5) * 2.0)
		var vib := 1.0 + 0.035 * sin(TWO_PI * vib_hz * t)
		var fm := f * vib
		p1 += TWO_PI * fm * inv_sr
		p2 += TWO_PI * (fm * 1.012) * inv_sr
		p3 += TWO_PI * (fm * 1.498) * inv_sr
		var env := sin(minf(1.0, u / 0.18) * PI * 0.5) * cos(maxf(0.0, (u - 0.45) / 0.55) * PI * 0.5)
		buf[i] += (sin(p1) * 0.50 + sin(p2) * 0.35 + sin(p3) * 0.20) * env * amp


## Scheduled deterministic transient micro-grains (fire crackles, rubble, chitin clicks, ice snaps).
static func _add_micro_grains(buf: PackedFloat32Array, total_n: int, start_s: float, span_s: float, count: int, fc_min: float, fc_max: float, grain_dur: float, amp: float, seed: int, cue_hash: int, layer: int) -> void:
	if span_s <= 0.005 or count <= 0:
		return
	var sr_f := float(SAMPLE_RATE)
	var inv_sr := 1.0 / sr_f
	var g_len := clampi(int(round(grain_dur * sr_f)), 16, 1024)
	for g_idx in count:
		var k_base := layer * 97 + g_idx * 3
		var u_t := _rng_f(seed, cue_hash, k_base)
		var u_f := _rng_f(seed, cue_hash, k_base + 1)
		var u_a := 0.35 + 0.65 * _rng_f(seed, cue_hash, k_base + 2)
		var t0 := start_s + u_t * span_s
		var i0 := clampi(int(round(t0 * sr_f)), 0, total_n - 1)
		var i1 := mini(total_n, i0 + g_len)
		var fc := lerpf(fc_min, fc_max, u_f)
		var g_c := tan(PI * clampf(fc, 80.0, 0.45 * sr_f) / sr_f)
		var k := 0.25
		var a1 := 1.0 / (1.0 + g_c * (g_c + k))
		var a2 := g_c * a1
		var a3 := g_c * a2
		var st := _rng_state(seed, cue_hash, k_base + 777)
		var ic1 := 0.0
		var ic2 := 0.0
		var decay := 5.0 / maxf(grain_dur, 0.004)
		for i in range(i0, i1):
			var dt := float(i - i0) * inv_sr
			st += -7046029254386353131
			var z: int = st
			z = (z ^ (((z >> 1) & 0x7fffffffffffffff) >> 29)) * -4658895280553007687
			z = (z ^ (((z >> 1) & 0x7fffffffffffffff) >> 26)) * -7723592293110705685
			z = z ^ (((z >> 1) & 0x7fffffffffffffff) >> 30)
			var v0 := float((z >> 16) & 0xFFFF) * (2.0 / 65536.0) - 1.0
			var v3 := v0 - ic2
			var v1 := a1 * ic1 + a2 * v3
			var v2 := ic2 + a2 * ic1 + a3 * v3
			ic1 = 2.0 * v1 - ic1
			ic2 = 2.0 * v2 - ic2
			buf[i] += v1 * exp(-dt * decay) * u_a * amp


## Upward-sweeping liquid bubble pops / droplets (water, ooze, acid, mud, rain drips).
static func _add_bubbles(buf: PackedFloat32Array, total_n: int, start_s: float, span_s: float, count: int, f_min: float, f_max: float, amp: float, seed: int, cue_hash: int, layer: int) -> void:
	if span_s <= 0.005 or count <= 0:
		return
	var sr_f := float(SAMPLE_RATE)
	var inv_sr := 1.0 / sr_f
	for b_idx in count:
		var kb := layer * 89 + b_idx * 4
		var t0 := start_s + _rng_f(seed, cue_hash, kb) * span_s
		var f0 := lerpf(f_min, f_max * 0.65, _rng_f(seed, cue_hash, kb + 1))
		var b_dur := lerpf(0.016, 0.048, _rng_f(seed, cue_hash, kb + 2))
		var b_amp := (0.35 + 0.65 * _rng_f(seed, cue_hash, kb + 3)) * amp
		var i0 := clampi(int(round(t0 * sr_f)), 0, total_n - 1)
		var len_n := maxi(12, int(round(b_dur * sr_f)))
		var i1 := mini(total_n, i0 + len_n)
		var inv_l := 1.0 / float(maxi(1, i1 - i0))
		var phase := 0.0
		for i in range(i0, i1):
			var u := float(i - i0) * inv_l
			var f := minf(f_max, f0 * (1.0 + 1.45 * u * u))
			phase += TWO_PI * f * inv_sr
			var env := sin(u * PI)
			buf[i] += sin(phase) * env * b_amp


## Staggered high inharmonic crystalline ice / arcane glass chimes.
static func _add_crystalline_chimes(buf: PackedFloat32Array, total_n: int, start_s: float, span_s: float, count: int, f_min: float, f_max: float, decay_s: float, amp: float, seed: int, cue_hash: int, layer: int) -> void:
	if span_s <= 0.005 or count <= 0:
		return
	var sr_f := float(SAMPLE_RATE)
	var inv_sr := 1.0 / sr_f
	var max_n := int(round(decay_s * 4.5 * sr_f))
	var inv_d := 1.0 / maxf(decay_s, 0.01)
	for c_idx in count:
		var kc := layer * 73 + c_idx * 3
		var t0 := start_s + _rng_f(seed, cue_hash, kc) * span_s
		var f := lerpf(f_min, f_max, _rng_f(seed, cue_hash, kc + 1))
		var ca := (0.35 + 0.65 * _rng_f(seed, cue_hash, kc + 2)) * amp
		var i0 := clampi(int(round(t0 * sr_f)), 0, total_n - 1)
		var i1 := mini(total_n, i0 + max_n)
		var p1 := 0.0
		var p2 := 0.0
		for i in range(i0, i1):
			var dt := float(i - i0) * inv_sr
			p1 += TWO_PI * f * inv_sr
			p2 += TWO_PI * (f * 1.495) * inv_sr
			var env := minf(1.0, dt / 0.003) * exp(-dt * inv_d * 3.0)
			buf[i] += (sin(p1) * 0.68 + sin(p2) * 0.32) * env * ca


## Chirp / shriek burst (raptor hawk, skylark birdsong, insect chittering).
static func _add_chirp_burst(buf: PackedFloat32Array, total_n: int, start_s: float, span_s: float, count: int, f_a: float, f_b: float, chirp_dur: float, amp: float, seed: int, cue_hash: int, layer: int) -> void:
	if count <= 0:
		return
	var sr_f := float(SAMPLE_RATE)
	var inv_sr := 1.0 / sr_f
	var len_n := maxi(16, int(round(chirp_dur * sr_f)))
	for idx in count:
		var kc := layer * 61 + idx * 3
		var t0 := start_s if count == 1 else (start_s + _rng_f(seed, cue_hash, kc) * maxf(0.01, span_s))
		var i0 := clampi(int(round(t0 * sr_f)), 0, total_n - 1)
		var i1 := mini(total_n, i0 + len_n)
		var inv_l := 1.0 / float(maxi(1, i1 - i0))
		var jitter := 0.90 + 0.20 * _rng_f(seed, cue_hash, kc + 1)
		var ca := (0.55 + 0.45 * _rng_f(seed, cue_hash, kc + 2)) * amp
		var phase := 0.0
		for i in range(i0, i1):
			var u := float(i - i0) * inv_l
			var f := lerpf(f_a, f_b, u) * jitter
			phase += TWO_PI * f * inv_sr
			var env := sin(u * PI)
			buf[i] += (sin(phase) * 0.72 + sin(phase * 2.0) * 0.28) * env * ca


## Jagged electric arc crackle + buzz (charge spell & MatterSim electric arc).
static func _add_electric_crackle(buf: PackedFloat32Array, total_n: int, start_s: float, dur_s: float, buzz_hz: float, sparks: int, amp: float, seed: int, cue_hash: int, layer: int) -> void:
	var i0 := clampi(int(round(start_s * float(SAMPLE_RATE))), 0, total_n)
	var len_n := maxi(16, int(round(dur_s * float(SAMPLE_RATE))))
	var i1 := mini(total_n, i0 + len_n)
	var inv_sr := 1.0 / float(SAMPLE_RATE)
	var inv_l := 1.0 / float(maxi(1, i1 - i0))
	var st := _rng_state(seed, cue_hash, layer)
	var phase := 0.0
	for i in range(i0, i1):
		var rel := i - i0
		var u := float(rel) * inv_l
		phase += buzz_hz * inv_sr
		if phase >= 1.0:
			phase -= floor(phase)
		st += -7046029254386353131
		var z: int = st
		z = (z ^ (((z >> 1) & 0x7fffffffffffffff) >> 29)) * -4658895280553007687
		z = (z ^ (((z >> 1) & 0x7fffffffffffffff) >> 26)) * -7723592293110705685
		z = z ^ (((z >> 1) & 0x7fffffffffffffff) >> 30)
		var nz := float((z >> 16) & 0xFFFF) * (2.0 / 65536.0) - 1.0
		var sq := 1.0 if phase < 0.5 else -1.0
		var env := sin(minf(1.0, u / 0.08) * PI * 0.5) * exp(-u * 2.6)
		buf[i] += (sq * 0.30 + nz * 0.70) * env * amp * 0.55
	_add_micro_grains(buf, total_n, start_s, dur_s * 0.90, sparks, 2800.0, 8200.0, 0.010, amp * 0.85, seed, cue_hash, layer + 10)


## Loop-periodic slowly LFO-modulated filtered noise bed (for seamless amb/loop beds).
static func _add_ambient_noise_bed(buf: PackedFloat32Array, total_n: int, loop_dur: float, fc_min: float, fc_max: float, q: float, mode: String, lfo_hz: float, amp: float, seed: int, cue_hash: int, layer: int) -> void:
	var sr_f := float(SAMPLE_RATE)
	var inv_sr := 1.0 / sr_f
	var max_fc := 0.45 * sr_f
	var k := clampf(1.0 / maxf(q, 0.5), 0.14, 2.0)
	var mode_id := 0 if mode == "lp" else (2 if mode == "hp" else 1)
	# Quantize LFO rate to an integer number of cycles across loop_dur for smooth loop modulation.
	var cycles := maxf(1.0, round(lfo_hz * loop_dur))
	var q_lfo := cycles / maxf(loop_dur, 0.25)
	var lfo_ph := _rng_f(seed, cue_hash, layer + 500) * TWO_PI
	var st := _rng_state(seed, cue_hash, layer)
	var ic1 := 0.0
	var ic2 := 0.0
	var a1 := 0.0
	var a2 := 0.0
	var a3 := 0.0

	for i in total_n:
		if (i & 31) == 0:
			var t := float(i) * inv_sr
			var m := 0.5 + 0.5 * sin(TWO_PI * q_lfo * t + lfo_ph)
			var fc := clampf(lerpf(fc_min, fc_max, m), 25.0, max_fc)
			var g := tan(PI * fc / sr_f)
			a1 = 1.0 / (1.0 + g * (g + k))
			a2 = g * a1
			a3 = g * a2
		st += -7046029254386353131
		var z: int = st
		z = (z ^ (((z >> 1) & 0x7fffffffffffffff) >> 29)) * -4658895280553007687
		z = (z ^ (((z >> 1) & 0x7fffffffffffffff) >> 26)) * -7723592293110705685
		z = z ^ (((z >> 1) & 0x7fffffffffffffff) >> 30)
		var v0 := float((z >> 16) & 0xFFFF) * (2.0 / 65536.0) - 1.0
		var v3 := v0 - ic2
		var v1 := a1 * ic1 + a2 * v3
		var v2 := ic2 + a2 * ic1 + a3 * v3
		ic1 = 2.0 * v1 - ic1
		ic2 = 2.0 * v2 - ic2
		var sig := v2 if mode_id == 0 else ((v0 - k * v1 - v2) if mode_id == 2 else v1)
		buf[i] += sig * amp


## Loop-exact integer-cycle harmonic pad / shimmer / insect hum (zero phase seam!).
static func _add_periodic_pad(buf: PackedFloat32Array, total_n: int, loop_dur: float, freqs: Array, amps: Array, am_hz: float, seed: int, cue_hash: int, layer: int) -> void:
	var inv_sr := 1.0 / float(SAMPLE_RATE)
	var q_am := maxf(1.0, round(am_hz * loop_dur)) / maxf(loop_dur, 0.25)
	var cnt := mini(freqs.size(), amps.size())
	for k in cnt:
		var f_raw := float(freqs[k])
		var f_q := maxf(1.0, round(f_raw * loop_dur)) / maxf(loop_dur, 0.25)
		var a := float(amps[k])
		var ph := _rng_f(seed, cue_hash, layer + k) * TWO_PI
		for i in total_n:
			var t := float(i) * inv_sr
			var mod := 0.72 + 0.28 * sin(TWO_PI * q_am * t + float(k))
			buf[i] += sin(TWO_PI * f_q * t + ph) * mod * a


## Short deterministic single-tap echo tail (for spirits, sanctity, mind, thunder).
static func _apply_echo(buf: PackedFloat32Array, total_n: int, delay_s: float, feedback: float) -> void:
	var d_n := clampi(int(round(delay_s * float(SAMPLE_RATE))), 64, total_n / 2)
	var fb := clampf(feedback, 0.0, 0.65)
	for i in range(d_n, total_n):
		buf[i] += buf[i - d_n] * fb


# ==============================================================================
# Finalization: seamless overlap wrap, DC removal, smooth fade, normalization, PCM16
# ==============================================================================

static func _finalize_wav(buf: PackedFloat32Array, n_samples: int, is_loop: bool, overlap: int, target_peak: float) -> AudioStreamWAV:
	var out := PackedFloat32Array()
	out.resize(n_samples)

	# 1. Finite guard + overlap-wrap (loops) or direct copy (one-shots)
	for i in n_samples:
		var v := buf[i]
		out[i] = v if is_finite(v) else 0.0

	if is_loop and overlap > 0 and n_samples + overlap <= buf.size():
		var inv_ov := 1.0 / float(overlap)
		for i in overlap:
			var tail := buf[n_samples + i]
			if not is_finite(tail):
				tail = 0.0
			var w := 0.5 - 0.5 * cos(PI * float(i) * inv_ov)
			out[i] = out[i] * w + tail * (1.0 - w)
		# Constant mean subtraction preserves exact loop boundary continuity and yields zero DC.
		var sum_l := 0.0
		for i in n_samples:
			sum_l += out[i]
		var mean_l := sum_l / float(n_samples)
		for i in n_samples:
			out[i] -= mean_l
	else:
		# One-shot: 1-pole DC blocker -> smooth raised-cosine fade-in/out -> exact zero-DC Tukey fix.
		var prev_x := 0.0
		var prev_y := 0.0
		for i in n_samples:
			var x := out[i]
			var y := x - prev_x + 0.996 * prev_y
			prev_x = x
			prev_y = y
			out[i] = y
		var fi_n := clampi(int(round(0.003 * float(SAMPLE_RATE))), 16, n_samples / 8)
		var fo_n := clampi(int(round(0.018 * float(SAMPLE_RATE))), 32, n_samples / 4)
		for i in fi_n:
			var w := 0.5 - 0.5 * cos(PI * float(i) / float(fi_n))
			out[i] *= w
		for i in fo_n:
			var idx := n_samples - 1 - i
			var w := 0.5 - 0.5 * cos(PI * float(i) / float(fo_n))
			out[idx] *= w
		out[0] = 0.0
		out[n_samples - 1] = 0.0

		var sum_s := 0.0
		var sum_w := 0.0
		for i in n_samples:
			sum_s += out[i]
			var wi := 1.0
			if i < fi_n:
				wi = 0.5 - 0.5 * cos(PI * float(i) / float(fi_n))
			elif i >= n_samples - fo_n:
				wi = 0.5 - 0.5 * cos(PI * float(n_samples - 1 - i) / float(fo_n))
			sum_w += wi
		if sum_w > 1.0 and absf(sum_s / float(n_samples)) > 1e-6:
			var corr := sum_s / sum_w
			for i in n_samples:
				var wi := 1.0
				if i < fi_n:
					wi = 0.5 - 0.5 * cos(PI * float(i) / float(fi_n))
				elif i >= n_samples - fo_n:
					wi = 0.5 - 0.5 * cos(PI * float(n_samples - 1 - i) / float(fo_n))
				out[i] -= corr * wi
		out[0] = 0.0
		out[n_samples - 1] = 0.0

	# 2. Linear peak normalization into safe [0, MAX_PEAK] (strictly <= 0.95, preserves zero DC & seam)
	var peak := 0.0
	for i in n_samples:
		var av := absf(out[i])
		if av > peak:
			peak = av
	var desired := clampf(target_peak, 0.25, MAX_PEAK)
	if peak > 1e-6:
		var scale := desired / peak
		for i in n_samples:
			out[i] = clampf(out[i] * scale, -MAX_PEAK, MAX_PEAK)

	# 3. Encode signed 16-bit little-endian PCM
	var pcm := PackedByteArray()
	pcm.resize(n_samples * 2)
	for i in n_samples:
		var s16 := clampi(int(round(out[i] * 32767.0)), -32767, 32767)
		pcm.encode_s16(i * 2, s16)

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = pcm
	if is_loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = n_samples
	else:
		wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
	return wav
