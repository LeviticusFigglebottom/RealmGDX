extends PlaceMoment
## The great bones, by night: he lies down in the soot between the ribs, and a heart goes under him, and other ribs come up out of the grass
## and close over him like a hand. Nobody means him harm: he is taken for something that is missed. To get out he has to go as one goes from
## the side of a sleeper: only while it beats, for the beat covers his steps. A step in the pause, or a run, and it quickens; at the third it
## takes him by the collar and puts him back. Outside he sees what he lay in, and whose place that was.
## Kept: `lain` (he has heard it), `back` (how often it has put him back), `out` (he has got away: only the last word is open). The way
## itself is never kept: after a load he lies down again.

enum {QUIET, HELD}

const GAPS := 10                          # so many between the ribs, on either side
const GAP_M := 1.24
const FINGER_X := 2.3                     # where one comes out of the ground, from the middle
const DEEP_M := 3.6
const WIDE_M := 3.1                       # past this he is between the bones

var mode := QUIET
var stir := 0                             # 0 asleep .. 2 nearly awake
var beat_t := 0.0                         # seconds since the last beat began
var calm := 0                             # beats since he was last heard
var beats := 0
var _moved := 0.0                         # metres gone in this pause
var _was := Vector3.INF
var _rise := 0.0                          # how far the fingers are out of the grass, 0 .. 1
var _dub := false
var _over_t := 0.0
var _bed := Vector3.ZERO
var _feet: Array[Vector3] = []            # where the fingers come out of the ground


func ready() -> void:
	mode = QUIET
	stir = 0
	_moved = 0.0
	_was = Vector3.INF
	var q := local(hook_at("act:respects", 0.0, 0.2))      # before the block at the far end of the ribs
	_bed = at(q.x, q.y + 1.2)
	_feet.clear()
	for i in GAPS * 2:
		var p := over(FINGER_X if i % 2 == 0 else -FINGER_X, 0.0, mouth_z() - 2.2 - GAP_M * float(i / 2))
		_feet.append(Vector3(p.x, PlaceMoments.ground(lv, p), p.z))
	var how := String(end_row().get("id", ""))
	if how == "":
		thing("hollow", bed(), yaw, Vector2(1.3, 1.3), 0.4, _draw_hollow)
		no_fingers()
		return
	_rise = 1.0
	_fingers(0.0 if how == "stay" else rule("open_rad"))
	thing("kept" if how == "stay" else "left", bed(), yaw, Vector2(1.3, 1.3), 0.8, _draw_left.bind(posmod(tale, 3), how == "stay"))


func no_fingers() -> void:
	_rise = 0.0
	gone("fingers")
	gone("heart")


# ------------------------------------------------------------------ what is drawn

static func _draw_hollow(c: PoiCanvas) -> void:
	c.disc("dark", c.cx, c.cz, 8.4, c.gy, c.gy)
	c.ring("dark", c.cx, c.cz, 9.4, 6.4, c.gy, c.gy + 1)
	for q in 5:                               # a few that never went out
		var a := float(q) * 2.4
		var i := c.vi(cos(a) * 0.7)
		var k := c.vk(sin(a) * 0.7)
		c.fill("ember", i, c.gy + 1, k, i, c.gy + 1, k)


## What lies in it from then on: a stone, a copper, half a loaf; or, where the hand has opened, a boot's print, the empty floor, a spur.
static func _draw_left(c: PoiCanvas, n: int, stays: bool) -> void:
	c.disc("dark", c.cx, c.cz, 8.4, c.gy, c.gy)
	c.ring("dark", c.cx, c.cz, 9.4, 6.4, c.gy, c.gy + 1)
	if stays:
		match n:
			0:
				lump(c, "stone", Vector3(0.0, 0.32, 0.0), Vector3(0.36, 0.34, 0.36), 0.08)
			1:
				box(c, "stone", Vector3(-0.3, 0.12, -0.3), Vector3(0.3, 0.2, 0.3))
				box(c, "gold", Vector3(-0.1, 0.25, -0.1), Vector3(0.12, 0.28, 0.12))      # theme-lint: ok (a shade's role)
			2:
				lump(c, "crop", Vector3(0.0, 0.24, 0.0), Vector3(0.42, 0.2, 0.26), 0.05)
		return
	match n:
		0:
			box(c, "soil", Vector3(-0.12, 0.12, -0.3), Vector3(0.12, 0.16, 0.12))
			box(c, "soil", Vector3(-0.12, 0.12, 0.2), Vector3(0.12, 0.16, 0.36))
		1:
			for q in 9:
				box(c, "stone", Vector3(-0.5 + 0.4 * float(q % 3), 0.12, -0.5 + 0.4 * float(q / 3)), Vector3(-0.3 + 0.4 * float(q % 3), 0.15, -0.3 + 0.4 * float(q / 3)))
		2:
			box(c, "rust", Vector3(-0.3, 0.14, 0.0), Vector3(0.12, 0.2, 0.08))
			box(c, "rust", Vector3(-0.3, 0.14, 0.24), Vector3(0.12, 0.2, 0.32))
			box(c, "rust", Vector3(0.12, 0.14, 0.0), Vector3(0.36, 0.26, 0.32))


## One of the bones that come out of the grass: its foot at the middle, outward +x, its tip over the middle of the nave. Drawn at twice
## its size and set down at half, or beside the ribs it would look like a stair.
static func _draw_finger(c: PoiCanvas) -> void:
	var pts: Array[Vector3] = [Vector3(0.0, -0.3, 0.0), Vector3(0.42, 0.8, 0.0), Vector3(0.5, 1.7, 0.0), Vector3(0.1, 2.5, 0.0), Vector3(-0.8, 3.0, 0.0), Vector3(-1.9, 3.15, 0.0)]
	for q in pts.size() - 1:
		bar(c, "bone", pts[q] * 2.0, pts[q + 1] * 2.0, 3 if q < 3 else 2)
	lump(c, "bone", Vector3(1.0, 3.4, 0.0), Vector3(0.32, 0.4, 0.32), 0.1)


## Where they stand, `open` radians outwards from closed.
func _fingers(open: float) -> void:
	var at_: Array[Transform3D] = []
	for i in GAPS:
		for e in 2:
			at_.append(_finger(i, e, open))
	many("fingers", at_, Vector2(4.4, 0.7), 7.0, _draw_finger)


func _finger(i: int, e: int, open: float) -> Transform3D:
	var p := _feet[i * 2 + e] - Vector3(0.0, DEEP_M * (1.0 - _rise), 0.0)
	return Transform3D(Basis(Vector3.UP, yaw + (0.0 if e == 0 else PI)) * Basis(Vector3.BACK, -open) * Basis.from_scale(Vector3.ONE * 0.5), p)


func _breathe(open: float) -> void:
	for i in GAPS:
		for e in 2:
			put_one("fingers", i * 2 + e, _finger(i, e, open))


# ------------------------------------------------------------------ where things are

func bed() -> Vector3:                    # the hollow he lies in
	return _bed


func mouth_z() -> float:                  # where the ribs end and the grass begins
	return rule("mouth_z")


func mouth() -> Vector3:
	return at(0.0, mouth_z())


func period() -> float:
	return float((doc["period_s"] as Array)[mini(stir, 2)])


## It beats: now he can go.
func covers() -> bool:
	return mode == HELD and beat_t < rule("beat_s")


# ------------------------------------------------------------------ the key

func spots() -> Array:
	if ended() != 0 or mode == HELD:
		return []
	if num("out") != 0:
		return [{"key": "look", "at": mouth(), "reach": 2.6, "text": word("look")}]
	return [{"key": "lie", "at": bed(), "text": word("lie")}]


func use(key: String) -> void:
	match key:
		"lie":
			if not in_hours():
				cue("heart", bed(), -8.0, 0.7)
				say("by_day")
				return
			mode = HELD
			stir = 0
			calm = 0
			beats = 0
			beat_t = 0.0
			_dub = false
			_moved = 0.0
			_was = Vector3.INF
			_rise = 0.0
			_fingers(0.0)
			cue("closes", bed(), 4.0, 0.7)
			_thud()
			say("begins" if num("lain") == 0 else "begins_again")
			put("lain", 1)
		"look":
			ask(word("look_title"), word("look_text"), [{"id": "stay", "text": word("stay")}, {"id": "open", "text": word("open")}])


func chose(id_c: String) -> void:
	if num("out") != 0 and id_c in ["stay", "open"]:
		cue("closes" if id_c == "stay" else "opens", bed(), 4.0, 0.7)
		end(id_c)


# ------------------------------------------------------------------ the heart

func near(dt: float, p: Vector3) -> void:
	if ended() != 0:
		_ever(dt, p)
		return
	if mode != HELD or pm._asking == self:
		return
	_rise = minf(1.0, _rise + dt / rule("rise_s"))
	beat_t += dt
	if not _dub and beat_t > 0.34:
		_dub = true
		cue("heart", bed(), 0.0, 0.62, 60.0)
	if beat_t >= period():
		_beat()
	var went := flat(p, _was) if _was != Vector3.INF else 0.0
	_was = p
	var l := local(p)
	var lie := local(bed())
	if l.y > mouth_z() - 0.4:
		_away()
		return
	if absf(l.x - lie.x) > WIDE_M or l.y < lie.y - 2.4 or flat(p, bed()) > 40.0:
		_back()
		return
	if covers() and legs() > rule("runs_mps"):
		_moved += went                    # that is no walking
	elif beat_t > rule("beat_s") + rule("grace_s"):
		_moved += went
	if _moved > rule("heard_m"):
		_heard()
	var pulse := maxf(0.0, 1.0 - absf(beat_t - 0.2) / 0.5)
	_breathe(0.10 - 0.05 * float(stir) - 0.10 * pulse)
	lamp("heart", bed() + Vector3(0.0, 0.5, 0.0), "ember", 0.5 + 1.6 * pulse, 9.0)


func _thud() -> void:
	cue("heart", bed(), 5.0, 0.7, 60.0)


func _beat() -> void:
	beat_t = 0.0
	_dub = false
	beats += 1
	_moved = 0.0
	_thud()
	calm += 1
	if calm > int(rule("calm_beats")) and stir > 0:
		calm = 0
		stir -= 1
		say("calmer")


## A step where there was nothing to cover it.
func _heard() -> void:
	_moved = 0.0
	calm = 0
	stir += 1
	cue("stirs", bed(), 0.0, 0.7)
	if stir >= 3:
		_back()
		return
	say("slip%d" % stir)


## By the collar, and back.
func _back() -> void:
	var a := lv.get(&"player_actor") as Node3D
	bear(bed() + Vector3(0.0, 0.12, 0.0) - me())
	if a is CharacterBody3D:
		(a as CharacterBody3D).velocity = Vector3.ZERO
	put("back", mini(num("back") + 1, 99))
	pass_minutes(int(rule("back_min")))
	cue("lifts", bed(), 2.0, 0.8)
	stir = 0
	calm = 0
	beats = 0
	beat_t = 0.0
	_dub = false
	_moved = 0.0
	_was = Vector3.INF
	say("back")


func _away() -> void:
	mode = QUIET
	put("out", 1)
	no_fingers()
	say("out")


## Where it has something to hold it goes on beating, by night, for whoever stands near.
func _ever(dt: float, p: Vector3) -> void:
	if String(end_row()["id"]) != "stay" or not in_hours() or flat(p, bed()) > 22.0:
		return
	_over_t += dt
	if _over_t > float((doc["period_s"] as Array)[0]) + 0.6:
		_over_t = 0.0
		cue("heart", bed(), -4.0, 0.7, 40.0)
	lamp("heart", bed() + Vector3(0.0, 0.5, 0.0), "ember", 0.4 + 0.9 * maxf(0.0, 1.0 - _over_t / 0.7), 7.0)
