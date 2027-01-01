class_name FacePlay
extends RefCounted
## What a face is doing: moods that flow into one another, blinks, speech, and eyes that go to whoever speaks. VoxelRig owns
## one, calls step() on frames when somebody is near enough to see it, and sets the bones that changed. Looks only: nothing
## in the simulation reads any of it, and its chance comes from the clock and the rig's own number.
##
## A mood is a set of CHANNELS (0 = as the person's face is at rest):
##   brow     both brows up (+) or down (-)            brow_in  their inner ends up (+, sorrow) or down (-, anger)
##   brow_x   the left brow up and the right one down  lid      the upper lids: -1 shut, 0 rest, +0.4 wide
##   low      the lower lids raised, 0..1              open     the mouth, 0..1
##   smile    its corners up (+) or down (-)           wide     its corners out (+) or in (-)
##   skew     the smile on one side only               press    the lips pressed together, 0..1
##   sway     the head's own small unsteadiness (drink)

const MOODS := {
	&"rest": {},
	&"pleased": {smile = 0.6, low = 0.3, brow = 0.15, wide = 0.15},
	&"joy": {smile = 1.0, low = 0.65, brow = 0.4, open = 0.32, wide = 0.45, lid = -0.05},
	&"laugh": {smile = 1.0, low = 0.95, lid = -0.6, brow = 0.5, open = 0.75, wide = 0.35},
	&"angry": {brow = -0.75, brow_in = -1.0, lid = -0.18, low = 0.45, smile = -0.45, wide = 0.3, open = 0.2},
	&"stern": {brow = -0.35, brow_in = -0.55, lid = -0.12, press = 0.6, smile = -0.15},
	&"sad": {brow_in = 0.85, brow = 0.05, lid = -0.28, smile = -0.6, wide = -0.1},
	&"grief": {brow_in = 1.2, brow = 0.1, lid = -0.62, low = 0.5, smile = -1.0, open = 0.3, wide = 0.25},
	&"afraid": {brow = 0.8, brow_in = 0.75, lid = 0.42, smile = -0.45, open = 0.28, wide = 0.35},
	&"surprised": {brow = 1.0, lid = 0.38, open = 0.5, wide = -0.35},
	&"hurt": {brow = -0.55, brow_in = -0.25, lid = -0.95, low = 1.0, open = 0.42, wide = 0.65, smile = -0.35},
	&"pain": {brow = -0.4, brow_in = 0.5, lid = -0.6, low = 0.9, open = 0.22, wide = 0.6, smile = -0.4},
	&"sly": {lid = -0.34, low = 0.35, brow_x = 0.7, skew = 0.95, smile = 0.15},
	&"lying": {brow = 0.3, brow_in = 0.4, lid = 0.06, low = 0.2, smile = 0.3, wide = 0.25, press = 0.35},      # a smile the brow has no part in; the eyes go elsewhere (_look)
	&"bored": {lid = -0.44, brow = 0.12, brow_x = 0.25, smile = -0.22, press = 0.1},
	&"drunk": {lid = -0.42, brow = 0.45, brow_x = 0.35, smile = 0.45, skew = 0.35, open = 0.14, sway = 1.0},
	&"disgust": {brow = -0.45, brow_x = 0.25, low = 0.6, lid = -0.25, skew = -0.4, smile = -0.5, press = 0.2},
	&"weary": {lid = -0.36, brow_in = 0.4, smile = -0.12},
	&"curious": {brow = 0.35, brow_x = 0.55, lid = 0.12, smile = 0.08},
	&"asleep": {lid = -1.0, brow = 0.05},
	&"dead": {lid = -0.7, open = 0.22, smile = -0.1},
	&"worried": {brow_in = 0.9, brow = 0.25, lid = 0.06, smile = -0.35, press = 0.12},
	&"relieved": {brow_in = 0.55, brow = 0.1, lid = -0.24, low = 0.25, smile = 0.28},      # glad, and tired of having waited
}
## What weighs on the speaker: it does not leave the face when the words are out, while the talk stands open.
const GRAVE: Array[StringName] = [&"worried", &"afraid", &"grief", &"sad"]
const CHANNELS: Array[StringName] = [&"brow", &"brow_in", &"brow_x", &"lid", &"low", &"open", &"smile", &"wide", &"skew", &"press", &"sway"]
## Mouths of speech: [open, wide]; a syllable goes to one of them and back toward shut.
const SAID := [[0.62, 0.1], [0.4, 0.5], [0.5, -0.5], [0.28, 0.25], [0.75, 0.0], [0.34, -0.35]]

var rest := {}                     # FigureFaces.temper: this person's own
var at := PackedFloat32Array()     # the channels now
var geo := {}                      # FaceMesh.rig
var units := 1.0 / 16.0 * RigPhysique.HEAD
var gaze := Vector2.ZERO           # radians, x to the person's left, y up
var blink := 0.0                   # 1 = shut by a blink
var id := 0
var look_at := Vector3.INF         # world: somebody to look at, until look_until
var look_until := 0
var _aim := Vector2.ZERO
var _aim_ms := 0
var _blink_ms := -1
var _next_blink := 0
var _said := Vector2.ZERO          # mouth of speech, open and wide
var _word := -1
var _was := 0


func _init() -> void:
	at.resize(CHANNELS.size())


func setup(face: Dictionary, rig: Dictionary, size: float, number: int) -> void:
	rest = FigureFaces.temper(face)
	geo = rig
	units = size / 16.0
	id = number
	_next_blink = Time.get_ticks_msec() + 400 + number % 3000


## Moves on to `now` (ms). `mood` a key of MOODS; `talking`; `head` the head bone in the world. Returns true when the face
## moved enough to be drawn again.
func step(now: int, mood: StringName, talking: bool, loud: bool, head: Transform3D) -> bool:
	var dt := clampf((now - _was) / 1000.0, 0.0, 0.2) if _was > 0 else 1.0
	_was = now
	var want: Dictionary = MOODS.get(mood, MOODS[&"rest"])
	var ease := 1.0 - exp(-dt * (16.0 if mood == &"hurt" else 7.0))
	var moved := 0.0
	var calm := mood == &"rest"
	for i in CHANNELS.size():
		var c := CHANNELS[i]
		var to := float(want.get(c, 0.0)) + float(rest.get(c, 0.0)) * (1.0 if calm else 0.35)
		var d := (to - at[i]) * ease
		at[i] += d
		moved = maxf(moved, absf(d))
	# speech
	var say := Vector2.ZERO
	if talking:
		var beat := now / 135 + id * 7
		if beat != _word:
			_word = beat
			var r := posmod(beat * 7919 + (beat >> 3) * 104729 + id * 31, 97)
			_said = Vector2.ZERO if r < 20 else Vector2(SAID[r % 6][0], SAID[r % 6][1]) * (0.75 + 0.25 * float(r % 5) / 4.0) * (1.35 if loud else 1.0)
		say = _said
	else:
		_said = Vector2.ZERO
	var k := 1.0 - exp(-dt * 19.0)
	var ds := (say - _mouth) * k
	_mouth += ds
	moved = maxf(moved, ds.length())
	# blinks: shut in a twelfth of a second, open a little slower; now and then twice
	var b := 0.0
	if _blink_ms < 0 and now >= _next_blink:
		_blink_ms = now
	if _blink_ms >= 0:
		var t := now - _blink_ms
		b = smoothstep(0.0, 70.0, t) * (1.0 - smoothstep(105.0, 230.0, t))
		if t > 230:
			_blink_ms = -1
			var r := posmod(now * 31 + id * 17, 1000)
			_next_blink = now + (180 if r < 120 else (1700 + r * 4) / (2 if mood == &"lying" or mood == &"afraid" else 1))
	moved = maxf(moved, absf(b - blink))
	blink = b
	moved = maxf(moved, _look(now, dt, head, mood))
	return moved > 0.0012


var _mouth := Vector2.ZERO


## Eyes: at somebody who speaks or is near, else here and there; they jump, rest, and jump again.
func _look(now: int, dt: float, head: Transform3D, mood: StringName) -> float:
	if mood == &"asleep" or mood == &"dead":
		_aim = Vector2(0, -0.1)
	elif look_at != Vector3.INF and now < look_until:
		var p := head.affine_inverse() * look_at - Vector3(0, 3.85 * units, 0)
		if p.z > 0.05 and absf(atan2(p.x, p.z)) < 1.1:
			_aim = Vector2(clampf(atan2(p.x, p.z), -0.42, 0.42), clampf(atan2(p.y, Vector2(p.x, p.z).length()), -0.3, 0.26))
			if (now / 900 + id) % 5 == 0:
				_aim += Vector2(0.09, -0.05)      # nobody stares
			if mood == &"lying" and (now / 640 + id) % 5 < 3:
				_aim = Vector2(0.36 if (now / 3200 + id) % 2 == 0 else -0.36, -0.14)      # away and down, and a look back to see whether it is believed
		else:
			look_until = 0
	elif now >= _aim_ms:
		var r := posmod(now * 7 + id * 131, 1009)
		_aim_ms = now + 700 + r * 3
		_aim = Vector2.ZERO if r % 3 != 0 else Vector2((float(r % 101) / 100.0 - 0.5) * 0.55, (float(r % 37) / 36.0 - 0.6) * 0.22)
	var d := (_aim - gaze) * (1.0 - exp(-dt * 24.0))
	gaze += d
	return d.length()


## The face that goes with a line somebody says, by what it is about and how the speaker feels (-100 .. 100).
const _CUES := [
	[&"grief", ["buried", "my son", "my daughter", "died in", "is dead", "are dead", "we lost", "mourn", "her grave", "his grave"]],
	[&"afraid", ["bandit", "wolves", "monster", "haunted", "ghost", "curse", "run while", "they come at night", "not safe", "dragon"]],
	[&"angry", ["thief", "murderer", "get out", "liar", "how dare", "cheat", "swindle"]],
	[&"sly", ["between you and me", "a little coin", "don't tell", "do not tell", "they say", "i hear that", "for the right price", "secret"]],
	[&"joy", ["wedding", "feast", "bless you", "thank you", "good news", "harvest was good", "well met", "ha!"]],
	[&"weary", ["tired", "my back", "long day", "no rest", "these old bones"]],
]


static func mood_of(text: String, feeling := 0) -> StringName:
	var t := text.to_lower()
	for c: Array in _CUES:
		for w: String in c[1]:
			if t.contains(w):
				return c[0]
	if feeling <= -45:
		return &"angry"
	if feeling <= -15:
		return &"stern"
	if feeling >= 45:
		return &"joy"
	if feeling >= 15:
		return &"pleased"
	return &"curious" if t.ends_with("?") else &"rest"


func now_of(c: StringName) -> float:
	return at[CHANNELS.find(c)]


## The face at once as a mood has it, with nothing of the clock in it (sheets, tests).
func freeze(mood: StringName, open := -1.0, look := Vector2.ZERO) -> void:
	var want: Dictionary = MOODS.get(mood, {})
	for i in CHANNELS.size():
		at[i] = float(want.get(CHANNELS[i], 0.0)) + float(rest.get(CHANNELS[i], 0.0)) * (1.0 if mood == &"rest" else 0.35)
	if open >= 0.0:
		at[5] = open
	_mouth = Vector2.ZERO
	blink = 0.0
	gaze = look


## Where each of the twelve bones is, in the head's space (FigureOps.EXTRA's order).
func bones() -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	if geo.is_empty():
		for i in 12:
			out.append(Transform3D.IDENTITY)
		return out
	var u := units
	var brow := at[0]
	var brow_in := at[1]
	var brow_x := at[2]
	var lid := at[3]
	var low := clampf(at[4], 0.0, 1.0)
	var smile := at[6]
	var skew := at[8]
	var press := clampf(at[9], 0.0, 1.0)
	var open := clampf(at[5] + _mouth.x, 0.0, 1.0)
	var wide := at[7] + _mouth.y * 0.8
	press *= 1.0 - open
	for j in 2:
		var c: Vector3 = geo.balls[j]
		out.append(_about(c, Basis.from_euler(Vector3(-gaze.y, gaze.x, 0.0))))
	for j in 2:
		# the lid goes with the eye when it looks up or down, and wholly shuts in a blink
		var shut := clampf(-lid - gaze.y * 0.55, -0.45, 1.0)
		shut = lerpf(shut, 1.0, blink)
		out.append(_about(geo.balls[j], Basis(geo.axes[j], shut * float(geo.shut) * (1.0 - low * 0.22 * maxf(shut, 0.0)))))
	for j in 2:
		out.append(_about(geo.balls[j], Basis(geo.axes[j], -float(geo.shut) * 0.24 * maxf(low, blink * 0.35))))
	for j in 2:
		if (geo.brow_at as Array).size() < 2:
			out.append(Transform3D.IDENTITY)
			continue
		var s := -1.0 if j == 0 else 1.0
		var up: Vector3 = geo.brow_up[j]
		var y := (brow * 0.27 + brow_x * s * 0.15 + blink * -0.02 - absf(brow_in) * 0.02) * u
		var turn := brow_in * -0.30 * s + brow_x * 0.06
		var b := Basis(geo.brow_out[j], turn)
		var t := _about(geo.brow_at[j], b)
		t.origin += up * y + Vector3(s, 0, 0) * minf(brow_in, 0.0) * 0.10 * u       # anger draws them together
		out.append(t)
	# lips: the lower one goes down with the jaw, the upper one lifts a little; both roll in when pressed
	var lift := open * 0.13 + maxf(smile, 0.0) * 0.05
	out.append(Transform3D(Basis.IDENTITY, Vector3(0, lift - press * 0.025, -press * 0.05) * u))
	out.append(Transform3D(Basis.IDENTITY, Vector3(0, -open * 0.62 + press * 0.05 + maxf(smile, 0.0) * 0.03, -open * 0.10 - press * 0.05) * u))
	for j in 2:
		var s := -1.0 if j == 0 else 1.0
		var mine := smile + skew * maxf(s * signf(skew + 0.0001), 0.0) * absf(signf(skew))
		var out_v: Vector3 = geo.corner_out[j]
		var o := (wide * 0.16 + maxf(mine, 0.0) * 0.12 - open * 0.05) * u
		out.append(Transform3D(Basis.IDENTITY, out_v * o + Vector3(0, mine * 0.24 - open * 0.17, minf(-absf(mine) * 0.03, 0.0)) * u))
	return out


static func _about(p: Vector3, b: Basis) -> Transform3D:
	return Transform3D(b, p - b * p)
