class_name VoiceConductor
extends RefCounted
## Playtest 3 item E: centralized speech & ambient chatter arbiter (no singletons — held on SoundBank / WorldSound).
## Stops the multi-layer gibberish pile-up where SoundBank._voice_player (polyphony 4), FolkVoices (at_once 2),
## PeopleVoice (_someone_speaks max 3), and crowd loops (pe_crowd_*) all talked over each other at once.
##
## Rules enforced:
##   1. Active dialogue (talking == true) or focused speech silences ambient chatter and ducks crowd murmur loops (-18 dB).
##   2. Ambient non-urgent barks are paced one at a time with a global breathing gap (AMBIENT_GAP_S) and per-speaker
##      cooldown (SPEAKER_GAP_S), so tavern/town speech feels conversational instead of overlapping babble.
##   3. Urgent calls (crime alarms, combat shouts, priority >= 80) may preempt ambient chatter immediately, though not
##      while he is in a talk (FolkVoices has always kept quiet then: the caption says it).
##      A line refused is dropped, not queued: its caption is still shown. The turn is spent by `spoke`, only when a
##      mouth really opened, so a call too far off to be heard does not silence the one beside him.
##   4. Tests only: `planted_unregulated = true` disables arbitration to prove the pile-up regression is caught.

const AMBIENT_GAP_S := 1.8
const SPEAKER_GAP_S := 4.5
const CROWD_DUCK_DB := -18.0

## Planted-fault hook for tests: when true, arbitration allows unregulated overlapping chatter.
var planted_unregulated := false

var talking := false
var active_dialogue_until := -1.0
var last_ambient_at := -100.0
var last_speaker_at: Dictionary = {}      # speaker_key (int or String) -> timestamp (seconds)
var now_s := 0.0
var granted := 0
var blocked := {"talking": 0, "busy": 0, "global_gap": 0, "speaker_gap": 0}


func advance(dt: float, p_talking: bool = false) -> void:
	if dt > 0.0:
		now_s += dt
	talking = p_talking


func set_talking(on: bool) -> void:
	talking = on


## Marks an active dialogue/focused voice line as playing for `duration_s`.
func begin_dialogue_voice(duration_s: float = 1.5) -> void:
	active_dialogue_until = maxf(active_dialogue_until, now_s + maxf(duration_s, 0.25))


## True when dialogue is open or a focused dialogue voice line is actively playing.
func dialogue_busy() -> bool:
	if planted_unregulated:
		return false
	return talking or now_s < active_dialogue_until


## Extra dB offset to apply to ambient crowd murmur loops (pe_crowd_*) when dialogue is active.
func crowd_loop_duck_db() -> float:
	return CROWD_DUCK_DB if dialogue_busy() else 0.0


## Requests permission for an ambient voice line (`speaker_key`: person id or name).
## `ambient_active`: count of currently playing ambient mouths/voices.
## `urgent`: crime/combat callouts may bypass ambient cooldowns when dialogue is not open.
func request_ambient(speaker_key: Variant, ambient_active: int, urgent := false) -> bool:
	if not may_speak(speaker_key, ambient_active, urgent):
		return false
	spoke(speaker_key)
	return true


## The same question without taking the turn: whoever asks calls `spoke` once the voice is heard.
func may_speak(speaker_key: Variant, ambient_active: int, urgent := false) -> bool:
	if planted_unregulated:
		return true
	if dialogue_busy():
		blocked["talking"] = int(blocked["talking"]) + 1
		return false
	if not urgent:
		if ambient_active >= 1:
			blocked["busy"] = int(blocked["busy"]) + 1
			return false
		if now_s - last_ambient_at < AMBIENT_GAP_S:
			blocked["global_gap"] = int(blocked["global_gap"]) + 1
			return false
		var sk := str(speaker_key)
		if sk != "" and sk != "0" and now_s - float(last_speaker_at.get(sk, -100.0)) < SPEAKER_GAP_S:
			blocked["speaker_gap"] = int(blocked["speaker_gap"]) + 1
			return false
	return true


func spoke(speaker_key: Variant) -> void:
	granted += 1
	if planted_unregulated:
		return
	last_ambient_at = now_s
	if last_speaker_at.size() > 64:            # whoever may speak again need not be remembered
		for k: String in last_speaker_at.keys():
			if now_s - float(last_speaker_at[k]) >= SPEAKER_GAP_S:
				last_speaker_at.erase(k)
	var sk := str(speaker_key)
	if sk != "" and sk != "0":
		last_speaker_at[sk] = now_s


func reset() -> void:
	talking = false
	active_dialogue_until = -1.0
	last_ambient_at = -100.0
	last_speaker_at.clear()
	now_s = 0.0
	granted = 0
	blocked = {"talking": 0, "busy": 0, "global_gap": 0, "speaker_gap": 0}
