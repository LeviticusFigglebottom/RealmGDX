class_name LineClimb
extends RefCounted
## The hero on a ladder or a rope (ClimbLine): one of these while he is on it, made by `seek`, stepped by RigActor._move.
## Toward it is up, away from it is down, jump lets go (and pushes off), crouch slides down; a hard blow makes him fall. He
## holds on to the rungs themselves: hands and soles go from rung to rung as he passes them, whatever his speed, and stay on
## them while he does. Wind: a rope costs much, a ladder little; without wind he can only go down.

const OFF := 6.0 / 16.0           # m his middle is from the rungs
const REACH := 0.42               # m from the place he would stand on it, at which he takes it
const TAKE_S := 0.46              # s until he hangs on it with all four
const UP := {&"ladder": 0.75, &"rope": 0.5, &"rock": 0.42}
const DOWN := {&"ladder": 0.95, &"rope": 0.7, &"rock": 0.5}
const SLIDES := 2.4               # m/s with crouch
const WIND := {&"ladder": 1.6, &"rope": 6.0, &"rock": 8.0}      # a metre up
const HOLD_WIND := {&"ladder": 0.0, &"rope": 1.2, &"rock": 1.6}  # a second
const TOP_GAP := 0.95             # m under a ladder's top his soles stop when there is no floor to get onto
const SWING := 0.36               # share of a limb's turn it is off its rung
const AGAIN_S := 0.6

static var on := true             # negative control

var line: ClimbLine
var s := 0.0                      # m up it, his soles
var t := 0.0                      # s since he took it
var from := Vector3.ZERO
var stride := 0.25                # m a limb goes at once: whole rungs
var over := false                 # he came onto it from the floor above
var goes := 0.0                   # m/s now
var caught := false               # in this tick a hand and the foot across from it came to rest on the next rung
var slides := false               # he goes down it with his soles outside the rails
var kg := 0.0
var slips := 0.0                  # s his hands have been slipping (a rock, no wind left)
const SLIPS_S := 1.1


## The line `a` would take now, going `want` (flat), or null. In the air he catches one he is at without being asked.
static func seek(a: RigActor, want: Vector3) -> LineClimb:
	if not on or not a.is_inside_tree():
		return null
	var dir := Vector3(want.x, 0.0, want.z).normalized()
	for n in a.get_tree().get_nodes_in_group(ClimbLine.GROUP):
		var c := n as ClimbLine
		if c == null or not c.is_visible_in_tree():
			continue
		var p := c.of(a.global_position)
		if p.x < c.hangs_from - RigActor.HEIGHT * 0.8 or p.x > c.high + 0.3 or absf(p.y) > maxf(c.wide * 0.5, 0.2) + 0.1:
			continue
		var out := c.global_basis.z
		var flat := Vector3(out.x, 0.0, out.z).normalized()
		var above := c.top_out and p.x > c.high - 0.35
		if above:                                     # from the floor above, over the edge: he turns round and goes down it
			if p.z > 0.1 or p.z < -0.75 or dir.dot(flat) < 0.6 or not a.is_on_floor():
				continue
		else:
			if p.z < -0.05 or p.z > OFF + REACH:
				continue
			if a.is_on_floor():
				if dir.dot(-flat) < 0.6 or p.x > c.high - 0.6:
					continue
			elif p.z > OFF + 0.2 or dir.dot(flat) > 0.3:
				continue
		var l := LineClimb.new()
		l.line = c
		l.from = a.global_position
		l.s = clampf(p.x, l.lowest(), l.highest())
		if above:
			l.over = true
			l.s = l.highest()
		return l
	return null


func lowest() -> float:
	return maxf(0.0, line.hangs_from - 0.35)


func highest() -> float:
	return maxf(line.high - TOP_GAP, lowest())


## Where his soles are when he hangs at `s`.
func stand() -> Vector3:
	return line.at(s, OFF)


## Where his soles are now: on it, or on the way to it (over an edge he goes out first and then down).
func where() -> Vector3:
	var to := stand()
	var u := clampf(t / takes(), 0.0, 1.0)
	if u >= 1.0:
		return to
	var side := smoothstep(0.0, 0.6, u) if over else smoothstep(0.0, 1.0, u)
	var down := smoothstep(0.4, 1.0, u) if over else side
	return Vector3(lerpf(from.x, to.x, side), lerpf(from.y, to.y, down), lerpf(from.z, to.z, side))


func takes() -> float:
	return 0.6 if over else TAKE_S


## How much of him hangs on it, 0..1.
func held() -> float:
	return smoothstep(0.0, 1.0, t / takes())


func faces() -> float:
	var z := -line.global_basis.z
	return atan2(z.x, z.z)


## One tick. `push` 1 up .. -1 down. Returns what ended it (&"" while he stays): &"foot", &"top", &"fell".
func step(push: float, slide: bool, winded: bool, dt: float) -> StringName:
	t += dt
	var was := s
	var how := _step(push, slide, winded, dt)
	slides = slide and goes < -1.0 and how == &""
	caught = not slides and held() >= 1.0 and rests(was, s, stride)
	return how


## Whether, on the way from `a` to `b` metres up, a pair of limbs has come to its next rung: up, at the end of its reach; down,
## as it is let down onto the one below (see `hold`).
static func rests(a: float, b: float, p_stride: float) -> bool:
	for turn: float in [0.0, 0.5]:
		var off := turn - (SWING if b > a else 0.0)
		if floorf(a / p_stride + off) != floorf(b / p_stride + off):
			return true
	return false


func _step(push: float, slide: bool, winded: bool, dt: float) -> StringName:
	var heavy := 1.0 + minf(kg, 60.0) / 90.0
	var v := 0.0
	if slide:
		v = -SLIDES
	elif push > 0.0 and not winded:
		v = push * float(UP[line.kind]) / heavy
	elif push < 0.0:
		v = push * float(DOWN[line.kind])
	elif winded and line.kind == &"rope":
		v = -0.5                                     # his hands slip
	slips = slips + dt if winded and line.kind == &"rock" else 0.0
	if slips > SLIPS_S:
		return &"fell"
	goes = lerpf(goes, v, 1.0 - exp(-12.0 * dt)) * held()
	if v == 0.0 and absf(goes) < 0.12 and line.kind != &"rock":               # at rest every limb is on its rung
		goes = 0.0
		var u := fposmod(s / stride, 0.5)
		s = move_toward(s, s + ((0.5 + SWING) * 0.5 - u) * stride, 0.35 * dt)
	s += goes * dt
	if line.hangs_from > 0.0 and s < line.hangs_from - 0.6:
		return &"fell"                              # (cut over his head: what he held is falling)
	if s <= lowest() and v < 0.0:
		s = lowest()
		return &"foot"
	if s >= highest():
		s = highest()
		if push > 0.0 and line.top_out:
			return &"top"
	return &""


## Metres over his soles at which a limb holds: `turn` 0 or 0.5 for the pair it goes with, `mean` its middle height.
func hold(turn: float, mean: float) -> float:
	var c := s / stride + turn
	var n := floorf(c)
	var f := c - n
	var base := roundf((mean + stride * 0.5) / line.rung) * line.rung if line.kind != &"rope" else mean + stride * 0.5
	return clampf(stride * (n - 1.0 + smoothstep(0.0, SWING, f)) + base, 0.0, line.high) - s


## How far off its rung a limb is on its way, 0..1.
func lifted(turn: float) -> float:
	var f := fposmod(s / stride + turn, 1.0)
	return sin(PI * f / SWING) if f < SWING else 0.0
