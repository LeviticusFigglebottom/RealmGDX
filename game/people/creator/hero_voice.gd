class_name HeroVoice
extends Node
## P5 creator, round two: the character's chosen voice (appearance.voice: id and pitch, HeroLook.voice_notes) is the
## voice of the player's own barks in play. One node per player body (no singletons): it listens to its RigActor
## (a hurt grunt on hit_taken, a gasp when winded, a cry when downed) and speaks lines the scene hands it (the
## hamlet's shiver barks). Each bark is ProceduralFoley.synthesize_bark from the voice's notes, played from the body
## (AudioStreamPlayer3D on the Voice bus); its words go to the scene's SoundBank caption path when one is given.
## Deterministic: the seed is the appearance seed, the slot and a per-node bark count (no RNG).

const HURT_COOLDOWN := 0.9
const LINES := {
	&"hurt": ["Hngh!", "Agh!", "Ngh!"],
	&"winded": ["Hah... hah..."],
	&"downed": ["Ahh...!"],
}

var actor: RigActor
var slot := 0
var appearance: Dictionary = {}
var character_name := ""
var sound_bank: SoundBank
var spoken: Array = []           # every bark: {kind, text, notes, cadence, seed}
var _player: AudioStreamPlayer3D
var _count := 0
var _cool := 0.0


## Mounts a voice on `player_actor` when `slot_id` has a creator (null otherwise: the scene is as before).
static func mount(player_actor: RigActor, slot_id: int, bank: SoundBank = null) -> HeroVoice:
	var c := HeroLook.creator_for_slot(slot_id)
	if player_actor == null or not (c.get("appearance") is Dictionary) or (c.appearance as Dictionary).is_empty():
		return null
	var hv := HeroVoice.new()
	hv.name = "HeroVoice"
	hv.actor = player_actor
	hv.slot = slot_id
	hv.appearance = c.appearance
	hv.character_name = String(c.get("name", ""))
	hv.sound_bank = bank
	player_actor.add_child(hv)
	return hv


func _ready() -> void:
	_player = AudioStreamPlayer3D.new()
	_player.name = "VoicePlayer"
	_player.bus = &"Voice" if AudioServer.get_bus_index(&"Voice") != -1 else &"Master"
	_player.position = Vector3(0.0, 1.55, 0.0)
	_player.unit_size = 6.0
	add_child(_player)
	if actor != null:
		actor.hit_taken.connect(_on_hit_taken)
		actor.downed.connect(_on_downed)
		actor.noise.connect(_on_noise)


func _on_downed(_info: Dictionary) -> void:
	speak(&"downed")


func _on_noise(kind: StringName, _at: Vector3) -> void:
	if kind == &"winded" and _cool <= 0.0:
		_cool = HURT_COOLDOWN
		speak(&"winded")


func _process(dt: float) -> void:
	_cool = maxf(0.0, _cool - dt)


func _on_hit_taken(info: Dictionary) -> void:
	if _cool > 0.0 or float(info.get("damage", 0.0)) <= 0.0:
		return
	_cool = HURT_COOLDOWN
	speak(&"hurt")


## The scene's SoundBank: the nearest ancestor of the body holding one in `sound_bank` (null when none does).
func _find_bank() -> SoundBank:
	var n: Node = actor.get_parent()
	while n != null:
		var b: Variant = n.get(&"sound_bank") if &"sound_bank" in n else null
		if b is SoundBank:
			return b
		n = n.get_parent()
	return null


## Speaks a bark in the character's voice. `text` empty: the kind's own line. Returns the bark row.
func speak(kind: StringName, text := "") -> Dictionary:
	var lines: Array = LINES.get(kind, [])
	var line := text if text != "" else (String(lines[_count % lines.size()]) if not lines.is_empty() else "")
	var syl := clampi(line.split(" ", false).size() + (1 if kind == &"hurt" else 2), 1, 6)
	var vn := HeroLook.voice_notes(appearance, syl)
	var bark_seed := RealmRng.hash_string("hero_voice:%d:%d:%d:%s" % [int(appearance.get("seed", 0)), slot, _count, kind])
	_count += 1
	var wav := ProceduralFoley.synthesize_bark(vn.notes, float(vn.cadence), bark_seed)
	if _player != null and _player.is_inside_tree():
		_player.stream = wav
		_player.play()
	if (sound_bank == null or not is_instance_valid(sound_bank)) and actor != null:
		sound_bank = _find_bank()
	if sound_bank != null and is_instance_valid(sound_bank) and line != "":
		sound_bank.emit_bark_caption(slot, StringName("bark_player_%s" % kind), line, character_name, SoundBank.BUS_VOICE)
	var row := {"kind": kind, "text": line, "notes": vn.notes, "cadence": float(vn.cadence), "seed": bark_seed,
		"stream_len": wav.get_length() if wav != null else 0.0}
	spoken.append(row)
	return row
