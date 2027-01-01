class_name HeroVoice
extends Node
## P5 creator, round two: the character's chosen voice (appearance.voice: id and pitch, HeroLook.voice_notes) is the
## voice of the player's own barks in play. One node per player body (no singletons): it listens to its RigActor
## (an effort on every heavy swing and every third light one, a hurt grunt on hit_taken, a gasp when winded, a cry
## when downed), greets whoever this slot starts talking to (the inn's own dialogue through the body's commands, a
## scene's ResidentTalk for this slot), and speaks lines the scene hands it (the hamlet's shiver barks). Each bark is ProceduralFoley.synthesize_bark from the voice's notes, played from the body
## (AudioStreamPlayer3D on the Voice bus); its words go to the scene's SoundBank caption path when one is given.
## Deterministic: the seed is the appearance seed, the slot, the kind and how often it was said (no RNG).
## A bark takes 20 to 35 ms to make, and a hurt or a heavy swing asks for one in the middle of a fight, so the next of
## every kind is made ahead on a worker (_make); one that is not ready yet sounds as soon as it is, no frame waits for it.

const HURT_COOLDOWN := 0.9
const EFFORT_COOLDOWN := 0.45
const GREET_COOLDOWN := 4.0
const LIGHT_EFFORT_EVERY := 3
const LINES := {
	&"effort": ["Hah!", "Hup!", "Hyah!"],
	&"hurt": ["Hngh!", "Agh!", "Ngh!"],
	&"winded": ["Hah... hah..."],
	&"panting": ["Hah... hah...", "Hhh... hah...", "Hah..."],
	&"downed": ["Ahh...!"],
	&"greet": ["Well met.", "Good day to you.", "A word, if you've time."],
}
## Kinds that are breath, not words: no caption (a caption line per swing would bury the log).
const NO_CAPTION := [&"effort"]
## Breath and pain are no speech: they sound among the blows (SFX). On the Voice bus the mix desk would take every third
## swing for a talk and turn the fight's music down.
const BREATH: Array[StringName] = [&"effort", &"hurt", &"winded", &"panting", &"downed"]
## What each kind is turned to; a bark comes out of the synthesis at about -16 LUFS, 6 dB over a blow.
const LEVEL_DB := {&"effort": -11.0, &"hurt": -7.0, &"winded": -12.0, &"panting": -10.0, &"downed": -5.0, &"greet": -6.0}
const MOUTH := Vector3(0.0, 1.55, 0.0)

var actor: RigActor
var slot := 0
var appearance: Dictionary = {}
var character_name := ""
var sound_bank: SoundBank
var spoken: Array = []           # every bark: {kind, text, notes, cadence, seed}
var _player: AudioStreamPlayer3D
var _counts: Dictionary[StringName, int] = {}          # how often each kind was said
var _ahead: Dictionary[StringName, Dictionary] = {}    # the next bark of each kind, made or being made (_make)
var _due: Dictionary = {}         # said, and not ready yet: it sounds when it is
var _cut: Array = []              # cut short before they sounded; their workers are let finish
var _cool := 0.0
var _effort_cool := 0.0
var _greet_cool := 0.0
var _light_swings := 0
var _talks: Array = []            # this slot's ResidentTalk controllers (weak refs), found lazily
var _talk_scan := 0.0
var _talk_scan_every := 1.0
var _was_talking := false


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
	_player.unit_size = 6.0
	add_child(_player)
	if actor != null:
		actor.hit_taken.connect(_on_hit_taken)
		actor.downed.connect(_on_downed)
		actor.noise.connect(_on_noise)
		actor.executed.connect(_on_executed)
		if actor.fsm != null:
			actor.fsm.swing_started.connect(_on_swing_started)
	for kind: StringName in LINES:
		_ahead[kind] = _make(kind, "", 0)


func _exit_tree() -> void:
	for job: Dictionary in _ahead.values() + _cut + [_due]:
		if not job.is_empty():
			WorkerThreadPool.wait_for_task_completion(int(job.task))
	_ahead.clear()
	_cut.clear()
	_due = {}


func _on_swing_started(_dir: StringName, heavy: bool) -> void:
	if not heavy:
		_light_swings += 1
		if _light_swings % LIGHT_EFFORT_EVERY != 1:
			return
	if _effort_cool > 0.0:
		return
	_effort_cool = EFFORT_COOLDOWN
	speak(&"effort")


## The inn's own talk goes through the body's commands: the opening choice of a conversation is a greeting.
func _on_executed(cmd: GameCommand) -> void:
	if cmd == null or cmd.op != &"dialogue_choice":
		return
	if String((cmd.args as Dictionary).get("choice", "")) == "open":
		greet()


## Greets (once per GREET_COOLDOWN): the character's own voice when a conversation opens.
func greet() -> Dictionary:
	if _greet_cool > 0.0:
		return {}
	_greet_cool = GREET_COOLDOWN
	return speak(&"greet")


func _on_downed(_info: Dictionary) -> void:
	speak(&"downed")


func _on_noise(kind: StringName, _at: Vector3) -> void:
	if kind == &"winded" and _cool <= 0.0:
		_cool = HURT_COOLDOWN
		speak(&"winded")
	elif kind == &"panting":                             # he swims with little wind left (RigActor._pants)
		speak(&"panting")


## This is a plain Node: a 3D player under it does not inherit the body's place and stood at the world's origin, 190 m
## from a fight at the crag. It is put to his mouth when he speaks and goes with him while he does.
func _follow() -> void:
	if actor != null and is_instance_valid(actor) and actor.is_inside_tree():
		_player.global_position = actor.global_position + MOUTH


static func bus_of(kind: StringName) -> StringName:
	var bus: StringName = SoundBank.BUS_SFX if kind in BREATH else SoundBank.BUS_VOICE
	return bus if AudioServer.get_bus_index(bus) != -1 else &"Master"


func _process(dt: float) -> void:
	if _player.playing:
		_follow()
	_cool = maxf(0.0, _cool - dt)
	_effort_cool = maxf(0.0, _effort_cool - dt)
	_greet_cool = maxf(0.0, _greet_cool - dt)
	if not _due.is_empty() and WorkerThreadPool.is_task_completed(int(_due.task)):
		_sound(_due)
		_due = {}
	for i in range(_cut.size() - 1, -1, -1):
		if WorkerThreadPool.is_task_completed(int(_cut[i].task)):
			WorkerThreadPool.wait_for_task_completion(int(_cut[i].task))        # (it is done: this gives the task back)
			_cut.remove_at(i)
	_watch_talk(dt)


## A scene's ResidentTalk (valley, hamlet) for this slot: a conversation opening is a greeting. Polled, so the
## dialogue code needs no hook. The controllers are looked up under the scene root, backing off (1 s doubling to
## 30 s) until found.
func _watch_talk(dt: float) -> void:
	_talk_scan -= dt
	if _talks.is_empty() and _talk_scan <= 0.0 and is_inside_tree():
		_talk_scan_every = minf(_talk_scan_every * 2.0, 30.0)
		_talk_scan = _talk_scan_every
		var scene_root: Node = get_tree().current_scene if get_tree().current_scene != null else get_tree().root
		for n: Node in scene_root.find_children("*", "Node", true, false):
			if n is ResidentTalk and int((n as ResidentTalk).player_slot) == slot:
				_talks.append(weakref(n))
	var now := false
	for w: WeakRef in _talks:
		var t := w.get_ref() as ResidentTalk
		if t != null and t.talking != 0:
			now = true
	if now and not _was_talking:
		greet()
	_was_talking = now
	if not _talks.is_empty() and _talks.all(func(w: WeakRef) -> bool: return w.get_ref() == null):
		_talks.clear()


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


## The `n`-th bark of `kind` on its way: {kind, line, notes, cadence, seed, task, out: [AudioStreamWAV]}.
func _make(kind: StringName, text: String, n: int) -> Dictionary:
	var lines: Array = LINES.get(kind, [])
	var own := ThemeData.word("hero.%s" % String(kind), "")      # B5: the theme's own words, "|" between them
	if own != "":
		lines = Array(own.split("|"))
	var line := text if text != "" else (String(lines[n % lines.size()]) if not lines.is_empty() else "")
	var syl := clampi(line.split(" ", false).size() + (1 if kind == &"hurt" else 2), 1, 6)
	var vn := HeroLook.voice_notes(appearance, syl)
	var notes: Array = vn.notes
	var cadence := float(vn.cadence)
	var bark_seed := RealmRng.hash_string("hero_voice:%d:%d:%d:%s" % [int(appearance.get("seed", 0)), slot, n, kind])
	var out: Array = [null]
	var task := WorkerThreadPool.add_task(func() -> void: out[0] = ProceduralFoley.synthesize_bark(notes, cadence, bark_seed), true, "HeroVoice")
	return {kind = kind, line = line, notes = notes, cadence = cadence, seed = bark_seed, task = task, out = out}


func _sound(job: Dictionary) -> void:
	WorkerThreadPool.wait_for_task_completion(int(job.task))        # (it is done: this gives the task back)
	if not _wanted(job.kind):
		return
	if _player != null and _player.is_inside_tree():
		_player.stream = (job.out as Array)[0]
		_player.bus = bus_of(job.kind)
		_player.volume_db = float(LEVEL_DB.get(job.kind, -6.0))
		_follow()
		_player.play()


## Breath and pain are always heard. Words without words (his greeting) only when the player wants made-up voices at all
## (audio.passing_voices); else the caption alone says them. Where no SoundBank is, nobody has been asked.
func _wanted(kind: StringName) -> bool:
	if kind in BREATH:
		return true
	if (sound_bank == null or not is_instance_valid(sound_bank)) and actor != null:
		sound_bank = _find_bank()
	return sound_bank == null or not is_instance_valid(sound_bank) or sound_bank.passing_voices(slot) != "off"


## Speaks a bark in the character's voice. `text` empty: the kind's own line. Returns the bark row.
func speak(kind: StringName, text := "") -> Dictionary:
	var n: int = _counts.get(kind, 0)
	_counts[kind] = n + 1
	var job: Dictionary = {}
	if text == "" and _ahead.has(kind):
		job = _ahead[kind]
		_ahead[kind] = _make(kind, "", n + 1)
	else:
		job = _make(kind, text, n)
	if not _due.is_empty():
		_cut.append(_due)               # cut short by this one before it sounded: nobody waits for it
		_due = {}
	if WorkerThreadPool.is_task_completed(int(job.task)):
		_sound(job)
	else:
		_due = job
	var line := String(job.line)
	if (sound_bank == null or not is_instance_valid(sound_bank)) and actor != null:
		sound_bank = _find_bank()
	if sound_bank != null and is_instance_valid(sound_bank) and line != "" and not kind in NO_CAPTION and not (kind == &"panting" and n > 0):
		sound_bank.emit_bark_caption(slot, StringName("bark_player_%s" % kind), line, character_name, SoundBank.BUS_VOICE)
	var row := {"kind": kind, "text": line, "notes": job.notes, "cadence": float(job.cadence), "seed": int(job.seed),
		"stream_len": ProceduralFoley.bark_seconds((job.notes as Array).size(), float(job.cadence))}
	spoken.append(row)
	return row
