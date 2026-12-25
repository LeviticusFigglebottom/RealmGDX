class_name WorldRecorder
extends RefCounted
## Records what the mixer puts out, headless as well: the engine's dummy driver mixes in real time, and an effect on
## Master hears the mix before the bus's own volume and mute. For listening sheets made by the game itself and for the
## tests of the mix. Not in play.
##
##     var rec := WorldRecorder.new(); rec.start(60.0); ... rec.pump() each frame ...; var pcm := rec.stop()

var frames := PackedVector2Array()
var lost := 0
var _fx: AudioEffectCapture = null
var _bus := 0


func start(buffer_s := 2.0, bus: StringName = &"Master") -> void:
	_bus = AudioServer.get_bus_index(bus)
	_fx = AudioEffectCapture.new()
	_fx.buffer_length = buffer_s
	frames.clear()
	AudioServer.add_bus_effect(_bus, _fx)


## It stays behind whatever is hung on the bus later: begun before the mix desk came, it heard the limiter's way in, not out,
## and the sheets of a siege were clipped where the game is not. Under the mixer's lock, so that no frame falls between.
func pump() -> void:
	if _fx == null:
		return
	var last := AudioServer.get_bus_effect_count(_bus) - 1
	var moves := AudioServer.get_bus_effect(_bus, last) != _fx
	if moves:
		AudioServer.lock()
	var n := _fx.get_frames_available()
	if n > 0:
		frames.append_array(_fx.get_buffer(n))
	if moves:
		_take_off()
		AudioServer.add_bus_effect(_bus, _fx)
		AudioServer.unlock()


func _take_off() -> void:
	for i in range(AudioServer.get_bus_effect_count(_bus) - 1, -1, -1):
		if AudioServer.get_bus_effect(_bus, i) == _fx:
			AudioServer.remove_bus_effect(_bus, i)


func stop() -> PackedVector2Array:
	pump()
	if _fx != null:
		lost = _fx.get_discarded_frames()
		_take_off()
	_fx = null
	return frames


static func peak(pcm: PackedVector2Array) -> float:
	var top := 0.0
	for v in pcm:
		top = maxf(top, maxf(absf(v.x), absf(v.y)))
	return top


static func rms_db(pcm: PackedVector2Array, from := 0, to := -1) -> float:
	var sum := 0.0
	var end := pcm.size() if to < 0 else mini(to, pcm.size())
	for i in range(from, end):
		sum += pcm[i].length_squared() * 0.5
	return 10.0 * log(maxf(sum / maxf(end - from, 1), 1e-12)) / log(10.0)


## 16 bit stereo WAV at the mixer's own rate.
static func save_wav(pcm: PackedVector2Array, path: String) -> Error:
	var data := PackedByteArray()
	data.resize(pcm.size() * 4)
	for i in pcm.size():
		data.encode_s16(i * 4, int(clampf(pcm[i].x, -1.0, 1.0) * 32767.0))
		data.encode_s16(i * 4 + 2, int(clampf(pcm[i].y, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.stereo = true
	wav.mix_rate = int(AudioServer.get_mix_rate())
	wav.data = data
	return wav.save_to_wav(path)
