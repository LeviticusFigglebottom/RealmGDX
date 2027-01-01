extends PlaceMoment
## The granite tor: the rocking stone (MOMENTS.md 13). Seven pushes, each as the stone goes away from him, and it booms; then a gap
## opens under it for a breath. What swings is reckoned from the push, so the stone he sees, the sound at its far end and the rule agree.

const STONE := "stone"
const HALF := Vector2(0.95, 0.75)

var swing := 0.0                          # how far it goes, in good pushes (0 still)
var began := 0.0                          # when this swing went through the middle, away from him
var gap_until := -1.0
var _knocked := -1                        # the half swing whose end was last heard
var _at := Vector3.ZERO
var _to := 0.0


func ready() -> void:
	var h := hook("act:ritual")
	var from: Vector3 = h["pos"] if not h.is_empty() else at(0.0, 0.0)
	_to = yaw + PI                         # away from him, over the drop
	for far: float in [1.05, 0.85, 0.65, 0.45]:      # on the seat itself: half a step on is the drop, and some seats are narrow
		var p := from + Vector3(sin(_to), 0.0, cos(_to)) * far
		_at = foot(Vector3(p.x, from.y + 1.0, p.z))
		if absf(_at.y - from.y) < 0.9:
			break
	thing(STONE, _at, _to, HALF, 1.3, func(c: PoiCanvas) -> void:
		lump(c, "rubble", Vector3(0.0, 0.62, 0.0), Vector3(0.86, 0.6, 0.66), 0.25), true)
	swing = 0.0
	gap_until = -1.0


func phase() -> float:                    # 0 to 1: through the middle going away at 0, back at 0.5
	return fposmod((time - began) / rule("period_s"), 1.0)


## Is it going away from him, near the middle of its way?
func is_right() -> bool:
	return swing <= 0.0 or cos(phase() * TAU) >= rule("window")


func gapes() -> bool:
	return gap_until > time


## The gap stands open while the stone leans far out.
func open_now() -> bool:
	return gapes() and sin(phase() * TAU) > 0.35


func spots() -> Array:
	if ended() != 0:
		return []
	var a := hook_at("act:ritual", 0.0, 0.0)
	return [{"key": "reach", "at": a, "text": word("reach")} if gapes() else {"key": "push", "at": a, "text": word("push" if swing <= 0.0 else "push_on")}]


func use(key: String) -> void:
	if key == "reach":
		if open_now():
			end("reached")
			return
		say("pinched")
		sound("bone_snap", _at, -10.0)
		give({"hurt": 0.08})
		swing = rule("need") - 3.0
		gap_until = -1.0
		return
	if not is_right():
		if swing >= 2.0:
			say("bad")
			give({"hurt": 0.02})
		swing = 0.0
		sound("pl_stone_settle_1", _at)
		return
	if swing <= 0.0:
		began = time
		_knocked = 0
		say("first")
	swing += 1.0
	sound("hand_strain_1", _at, -8.0)
	if swing == ceilf(rule("need") * 0.5):
		say("mid")
	if swing >= rule("need"):
		sound("pl_quake_1", _at, 4.0, 1.0, 200.0)
		say("boom")
		gap_until = time + rule("gap_swings") * rule("period_s")


func near(_dt: float, p: Vector3) -> void:
	var n := get_thing(STONE)
	if n == null:
		return
	var lean := 0.0
	if ended() != 0:                       # it nods in every wind from then on
		lean = minf(float(wind()["mps"]) / 9.0, 1.0) * 0.35 * sin(time * TAU / rule("period_s"))
	elif swing > 0.0:
		lean = swing / rule("need") * sin(phase() * TAU)
		var turn_no := int((time - began) / rule("period_s") * 2.0 + 0.5)      # its far ends, away and back
		if turn_no != _knocked:
			_knocked = turn_no
			sound("pl_stone_settle_2" if turn_no % 2 == 1 else "pl_stone_settle_3", _at, -14.0 + swing * 2.0, 1.15 if turn_no % 2 == 1 else 0.9, 60.0)
		if gap_until > 0.0 and not gapes():
			gap_until = -1.0
			swing = 0.0
			say("late")
		elif flat(p, _at) > 6.0:            # nobody leans on it any more
			swing = 0.0
			gap_until = -1.0
	n.transform.basis = Basis(Vector3.UP, _to) * Basis(Vector3.RIGHT, deg_to_rad(rule("tilt_deg")) * lean)
