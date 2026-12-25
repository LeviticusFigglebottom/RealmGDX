class_name LoopVoice
extends AudioStreamPlayer3D
## A loop with a player of its own, at the thing that makes it (a torch in a hand, a queen's hum, hands on a ladder's rails).
## The bank's pool plays a loop once and nobody can stop it there. It begins and ends over FADE_S: cut in one frame it clicks.
##
##   var v := LoopVoice.at(torch, bank, &"torch_burns", 12.0)      plays at once, goes where `torch` goes
##   v.hold(false)                                                 fades and stands still, may begin again
##   v.leave()                                                     fades and is gone
## The stream comes from the bank's warmed store, so a scene that has not warmed yet waits for it and nothing is read here.

const FADE_S := 0.04
const SILENT := -60.0

var cue := &""
var db := 0.0                     # its loudness when it stands whole
var fade_s := FADE_S
var share := 0.0                  # 0..1 of it that is heard now
var _bank: SoundBank = null
var _wanted := false
var _goes := false


static func at(under: Node, bank: SoundBank, p_cue: StringName, reach := 24.0, p_db := 0.0, begin := true) -> LoopVoice:
	var v := LoopVoice.new()
	v.name = "Loop_%s" % p_cue
	v.cue = p_cue
	v.db = p_db
	v.max_distance = reach
	v.volume_db = SILENT
	v.bus = SoundBank.BUS_SFX if AudioServer.get_bus_index(SoundBank.BUS_SFX) >= 0 else &"Master"
	v._bank = bank
	v._wanted = begin
	under.add_child(v)
	return v


func hold(yes: bool) -> void:
	_wanted = yes and not _goes


func leave() -> void:
	_goes = true
	_wanted = false


func _process(dt: float) -> void:
	if _wanted and stream == null and is_instance_valid(_bank) and _bank.is_warm():
		stream = _bank.resolve_stream_info(cue).get("stream") as AudioStream
		_wanted = stream != null                       # (no such file: silent, and asked once)
	if _wanted and not playing and stream != null:
		play()
	share = move_toward(share, 1.0 if _wanted and playing else 0.0, dt / maxf(fade_s, 0.001))
	volume_db = maxf(SILENT, db + linear_to_db(maxf(share, 0.0001)))
	if share <= 0.0 and not _wanted:
		if playing:
			stop()
		if _goes:
			queue_free()
