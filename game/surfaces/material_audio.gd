class_name MaterialAudio
extends RefCounted
## M4 Material SFX table & culture-flavoured bark voice dispatcher (GAME_PLAN §6 M4, GAPS G-26).
## Strictly multiplayer-ready (all audio cues carry player_slot / actor_id) and deterministic
## via canonical Step 0 RealmRng (zero raw randf()/randi()).

signal sfx_played(event: Dictionary)
signal bark_voiced(event: Dictionary)

## Surface kind (VoxelPalette.Surface) -> SFX cue set.
const SURFACE_SFX := {
	VoxelPalette.Surface.STONE: {step = &"step_stone", land = &"land_stone", hit = &"impact_stone"},
	VoxelPalette.Surface.WOOD:  {step = &"step_wood",  land = &"land_wood",  hit = &"impact_wood"},
	VoxelPalette.Surface.SOIL:  {step = &"step_dirt",  land = &"land_dirt",  hit = &"impact_dirt"},
	VoxelPalette.Surface.MUD:   {step = &"step_mud",   land = &"land_mud",   hit = &"impact_mud"},
	VoxelPalette.Surface.METAL: {step = &"step_metal", land = &"land_metal", hit = &"clang_metal"},
	VoxelPalette.Surface.GLASS: {step = &"step_glass", land = &"land_glass", hit = &"clink_glass"},
	VoxelPalette.Surface.CLOTH: {step = &"step_cloth", land = &"land_cloth", hit = &"thud_cloth"},
	VoxelPalette.Surface.GRASS: {step = &"step_grass", land = &"land_grass", hit = &"rustle_leaf"},
	VoxelPalette.Surface.SEEP:  {step = &"step_water", land = &"splash",     hit = &"splash"},
}

## Culture-flavoured bark voice timbre presets (short gibberish syllables, GAPS G-26).
const VOICE_PROFILES := {
	&"hearthfolk": {base_hz = 210.0, step_hz = 24.0, syllables = 3, cadence = 0.085},
	&"guard":      {base_hz = 155.0, step_hz = 18.0, syllables = 4, cadence = 0.075},
	&"merchant":   {base_hz = 245.0, step_hz = 32.0, syllables = 3, cadence = 0.070},
	&"artisan":    {base_hz = 175.0, step_hz = 20.0, syllables = 2, cadence = 0.095},
	&"shiver":     {base_hz = 260.0, step_hz = 40.0, syllables = 4, cadence = 0.055},
}

var log: Array[Dictionary] = []
var _seq := 0
var _slot_seq: Dictionary = {}   # player_slot -> isolated per-slot counter (no cross-slot pitch/bark coupling)


func _next_slot_seq(player_slot: int) -> int:
	var n: int = int(_slot_seq.get(player_slot, 0)) + 1
	_slot_seq[player_slot] = n
	return n


func surface_cue(surface: int, action := &"step") -> StringName:
	var row: Dictionary = SURFACE_SFX.get(surface, SURFACE_SFX[VoxelPalette.Surface.STONE])
	return row.get(action, &"step_stone")


func play_surface(player_slot: int, surface: int, action := &"step", at := Vector3.ZERO) -> Dictionary:
	return play_sfx(player_slot, surface_cue(surface, action), at, surface)


func play_sfx(player_slot: int, cue: StringName, at := Vector3.ZERO, surface := -1) -> Dictionary:
	_seq += 1
	var sseq := _next_slot_seq(player_slot)
	var pitch := 0.94 + float(posmod(sseq * 37 + player_slot * 13, 13)) * 0.01
	var ev := {
		seq = _seq,
		slot_seq = sseq,
		kind = &"sfx",
		player_slot = player_slot,
		cue = cue,
		surface = surface,
		pitch = pitch,
		pos = at,
	}
	log.append(ev)
	sfx_played.emit(ev)
	return ev


## Generates a deterministic syllable pitch contour for a voiced bark line (zero recorded VO needed).
## Uses canonical Step 0 RealmRng (STREAM_CNT_TEXT) for cross-platform determinism and per-slot isolation.
func voice_bark(player_slot: int, speaker: StringName, voice_profile: StringName, text: String) -> Dictionary:
	_seq += 1
	var sseq := _next_slot_seq(player_slot)
	var vp: Dictionary = VOICE_PROFILES.get(voice_profile, VOICE_PROFILES[&"hearthfolk"])
	var syl_count: int = int(vp.syllables)
	var notes: Array[float] = []
	var text_seed: int = RealmRng.hash_string(text)
	var seed_h: int = RealmRng.draw_u64(text_seed, player_slot, RealmRng.STREAM_CNT_TEXT, sseq, 0) & 0x7FFFFFFF
	for i in syl_count:
		var step: int = ((seed_h >> (i * 3)) & 7) - 3
		notes.append(float(vp.base_hz) + float(step) * float(vp.step_hz))
	var ev := {
		seq = _seq,
		slot_seq = sseq,
		kind = &"bark",
		player_slot = player_slot,
		speaker = speaker,
		profile = voice_profile,
		text = text,
		notes_hz = notes,
		cadence_s = float(vp.cadence),
	}
	log.append(ev)
	bark_voiced.emit(ev)
	return ev


func events_for_slot(player_slot: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for ev: Dictionary in log:
		if int(ev.player_slot) == player_slot:
			out.append(ev)
	return out
