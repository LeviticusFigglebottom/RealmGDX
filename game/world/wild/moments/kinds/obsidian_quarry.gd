extends PlaceMoment
## The obsidian quarry: the eleventh. On the knapping stone in the middle of the floor stands a block of black glass. It winks: from one side,
## and only from there, an edge flashes at him, and there it wants to be struck. He goes round it until it does. Whatever number the good one
## has, the old knapper counts it as the eleventh. And whoever holds that one before his eye sees something through it (or in it, for it is
## a mirror as well) that is not there without it.
## Kept: `good` (0 to 3 struck where it flashed; at 3 he has the blade), `broke` (how many broke).

const GOOD := 3

var glass := false                        # he holds it before his eye
var k_ := 0.0                             # how strongly it winks at him now, 0 to 1
var sides: Array[float] = []              # for each good blow the side it must come from, a yaw in the world
var _film: CanvasLayer = null
var _told := -1
var _seen := false
var _floor := INF
var _last := 0.0


func ready() -> void:
	_down()
	_told = -1
	_seen = false
	if sides.is_empty() or _floor != floor_y:          # (its ground has come)
		_floor = floor_y
		_find_sides()
	thing("stone", block(), yaw, Vector2(0.7, 0.7), 1.6, _draw_block.bind(num("good") if ended() == 0 else GOOD), true, num("good") + 10 * num(END))
	if ended() == 0:
		thing("spark", block() + Vector3(0.0, 1.05, 0.0), yaw, Vector2(0.4, 0.4), 0.6, _draw_spark)
		get_thing("spark").scale = Vector3.ONE * 0.001
	else:
		thing("row", foot(block() + _over() * 1.25 * _open()), yaw, Vector2(0.35, 1.0), 0.4, _draw_row.bind(11 if String(end_row()["id"]) == "give" else 10), false, num(END))


static func _draw_block(c: PoiCanvas, good: int) -> void:
	box(c, "stone", Vector3(-0.42, 0.0, -0.42), Vector3(0.42, 0.5, 0.42))
	box(c, "hide", Vector3(-0.3, 0.5, -0.36), Vector3(0.3, 0.56, 0.36))
	if good < GOOD:
		var r := 0.34 - 0.06 * float(good)
		lump(c, "dark", Vector3(0.0, 0.85, 0.0), Vector3(r, 0.42 - 0.05 * float(good), r), 0.25)
		for q in 3:
			var a := float(q) * 2.1 + float(good)
			box(c, "stone2", Vector3(cos(a) * r - 0.06, 0.65, sin(a) * r - 0.06), Vector3(cos(a) * r + 0.06, 1.0, sin(a) * r + 0.06))


static func _draw_spark(c: PoiCanvas) -> void:
	box(c, "snow", Vector3(-0.06, 0.0, -0.06), Vector3(0.06, 0.5, 0.06))
	box(c, "snow", Vector3(-0.3, 0.2, -0.06), Vector3(0.3, 0.3, 0.06))
	box(c, "snow", Vector3(-0.06, 0.2, -0.3), Vector3(0.06, 0.3, 0.3))


## All his flakes in a row in the sand, the broken ones too, as she lays them out.
static func _draw_row(c: PoiCanvas, n: int) -> void:
	for q in n:
		var z := -0.85 + 0.165 * float(q)
		var long := 0.12 + 0.05 * float((q * 7) % 3) if q < 10 else 0.3
		box(c, "dark", Vector3(-long, 0.0, z), Vector3(long, 0.05, z + 0.05))


func _over() -> Vector3:
	var q := PoiBody.turn(Vector2(1.0, 0.0), yaw)
	return Vector3(q.x, 0.0, q.y)


## The awning's side of the floor is one, the open side the other.
func _open() -> float:
	return -signf(local(knapper()).x - 0.01)


func block() -> Vector3:
	return at(0.0, rule("block_z"))


func knapper() -> Vector3:
	var h := hook("person:knapper")
	return h["pos"] if not h.is_empty() else over(-5.0, 0.0, 5.5)      # (asked from above one would stand on the awning)


## Sides from which a man can stand at it: nothing in the way there, and never the one he has just come from.
func _find_sides() -> void:
	sides.clear()
	var was := -1
	for g in GOOD:
		var from := int(draw01("side%d" % g, false) * 12.0)
		for q in 12:
			var n := (from + q * 5) % 12
			var gap := absi(n - was)
			if (was >= 0 and mini(gap, 12 - gap) < 3) or not _free(TAU / 12.0 * float(n)):
				continue
			was = n
			break
		sides.append(TAU / 12.0 * float(maxi(was, 0)))


func _free(a: float) -> bool:
	for m: float in [1.1, 1.6]:
		if absf(foot(block() + Vector3(sin(a), 0.0, cos(a)) * m).y - block().y) > 0.4:
			return false
	return true


func where_to() -> Vector3:               # where it winks from now
	var a := sides[mini(num("good"), GOOD - 1)]
	return foot(block() + Vector3(sin(a), 0.0, cos(a)) * 1.35)


func has_blade() -> bool:
	return num("good") >= GOOD and ended() == 0


# ------------------------------------------------------------------ the key

func spots() -> Array:
	if ended() != 0:
		return []
	if not has_blade():
		return [{"key": "strike", "at": block(), "reach": 2.2, "text": word("strike" if num("good") + num("broke") > 0 else "strike_first")}]
	if not glass:
		return [{"key": "up", "at": block(), "reach": 2.6, "text": word("up")}]
	if finds():
		return [{"key": "there", "at": me(), "text": word("there")}]
	return []


func use(key: String) -> void:
	match key:
		"strike":
			if not in_hours():
				say("dark")
				return
			if time - _last < 0.7:
				return
			_last = time
			_strike()
		"up":
			glass = true
			_seen = false
			sound("pl_glass_ping_2", me(), -6.0)
			_put_film()
			_show_other()
			say("held_up")
		"there":
			sound("pl_crystal_chime_1", other(), -4.0)
			ask(word("there_title"), word("there_text"), [{"id": "keep", "text": word("keep")}, {"id": "give", "text": word("give")}])


func chose(id_c: String) -> void:
	if id_c in ["keep", "give"] and has_blade():
		_down()
		end(id_c)


func _strike() -> void:
	cue("blow", block(), 0.0)
	if absf(angle_difference(StandIns.yaw_to(block(), me()), sides[num("good")])) > deg_to_rad(rule("flash_deg")):
		put("broke", mini(num("broke") + 1, 99))
		sound("pl_glass_break_%d" % (1 + num("broke") % 2), block(), 0.0)
		give({"hurt": 0.02})
		say("wrong" + str(1 + (num("broke") - 1) % 4))
		return
	put("good", num("good") + 1)
	sound("pl_crystal_chime_%d" % clampi(num("good"), 1, 3), block(), 4.0)
	ready()
	if num("good") >= GOOD:
		say("eleven" if num("good") + num("broke") != 11 else "true_eleven")
	else:
		say("good%d" % num("good"))


# ------------------------------------------------------------------ what one sees by it

## What there is to be seen: her, at the awning; somebody in the wall of glass; somebody behind him.
func other() -> Vector3:
	match tale % 3:
		1:
			var h := hook_at("act:help", -1.6, -0.6)
			var back := PoiBody.turn(Vector2(0.0, -1.0), yaw)
			return Vector3(h.x + back.x * 1.1, floor_y, h.z + back.y * 1.1)
		2:
			return over(local(knapper()).x + 0.1, 0.0, local(knapper()).y + 1.6)
	return knapper()


## He has it in the glass: he looks at it, or, where it is the mirror that shows it, turns his back to it.
func finds() -> bool:
	var to := Vector2(other().x - me().x, other().z - me().z)
	if to.length() > rule("sees_m") or to.length() < 0.6:
		return false
	var d := to.normalized().dot(looks())
	return d < -rule("sees_dot") if tale % 3 == 2 else d > rule("sees_dot")


func _show_other() -> void:
	lamp("shine", other() + Vector3(0.0, 1.5, 0.0), "glow" if tale % 3 == 1 else "lamp", 2.4, 6.0)
	if tale % 3 != 0:
		host_of("other", String(doc["shade"]), [{"pos": other(), "yaw": StandIns.yaw_to(other(), block()), "clip": "stand"}])


func _put_film() -> void:
	_film = CanvasLayer.new()
	_film.name = "Glass"
	_film.layer = -1
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var col := pm.colour(self, "dark")
	r.color = Color(col, 0.5)
	_film.add_child(r)
	node.add_child(_film)


func _down() -> void:
	glass = false
	if is_instance_valid(_film):
		_film.queue_free()
	_film = null
	no_host("other")
	gone("shine")


func near(_dt: float, p: Vector3) -> void:
	if ended() != 0:
		return
	if has_blade():
		if glass and flat(p, block()) > rule("sees_m") + 8.0:
			_down()
			say("put_away")
		elif glass and finds() and not _seen:
			_seen = true
			say("seen")
		return
	var sp := get_thing("spark")
	if sp == null:
		return
	var d := flat(p, block())
	var off := absf(angle_difference(StandIns.yaw_to(block(), p), sides[num("good")]))
	var want := 0.0
	if d < 6.0 and in_hours():
		want = 1.0 if off < deg_to_rad(rule("flash_deg") * 0.8) else 0.22 * (1.0 - smoothstep(0.3, 1.1, off))
	k_ = move_toward(k_, want, _dt * 5.0)
	sp.scale = Vector3.ONE * maxf(k_ * (0.85 + 0.15 * sin(time * 17.0)), 0.001)
	if k_ > 0.05:
		lamp("wink", block() + Vector3(0.0, 1.2, 0.0), "lamp", 3.0 * k_, 4.0)
	elif has_thing("wink"):
		gone("wink")
	if want == 1.0 and d < 2.4 and _told != num("good"):
		_told = num("good")
		sound("pl_glass_ping_1", block(), -8.0)
		if num("good") == 0:
			say("winks")
