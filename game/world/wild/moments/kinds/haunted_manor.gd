extends PlaceMoment
## The haunted manor: the twelfth line. There is no floor left in the house, so by night they dance before it. The lord gives him a card with a
## pencil on a thread: seven lines are filled in, four he dances himself, and the twelfth is empty. He keeps within two steps of whoever has his
## hand, all the way round; at the bell he changes to the one who is looked at. Each of the four says one thing about the evening on which
## the family died, and none says all; out of the four one can find it (the file's `doc` has it for each tale). Then he writes a name.
## Kept: `met` (he has the card), `danced` (0 to 4), `missed` (names that were wrong). A dance that a load cuts off begins again.

enum {QUIET, DANCES, CHANGES}

const Room := preload("res://world/wild/moments/moment_room.gd")
const COUPLES := 3
const SEES_M := 62.0                     # beyond this nobody is there to be seen, and nobody is

var mode := QUIET
var mid_ := Vector3.INF
var pos_: Array[Vector3] = []             # where the four are
var phi := 0.0                            # how far round the one who has his hand has come
var way_ := 1.0
var gone_s := 0.0                         # so long they have danced
var off_ := 0.0                           # so long he has been too far off
var patience := 0
var hush := 0.0                           # so long yet nobody moves
var _said := false
var _turned := false
var _floor := INF
var _on := false
var _spin := 0.0
var _here := false                        # he is near enough for them
var _was := {}                            # name -> where they were a frame ago
var _solid: Array[String] = []            # who has not been made pale yet


func ready() -> void:
	if mid_ == Vector3.INF or _floor != floor_y:      # (its ground has come)
		_floor = floor_y
		mid_ = Room.even(self, doc["out_m"], 7.0)
	mode = QUIET
	hush = 0.0
	pos_ = [stand(0), stand(1), stand(2), stand(3)]
	_on = in_hours()
	_here = flat(me(), mid_) < SEES_M
	_lay()


func how() -> String:
	return String(end_row().get("id", ""))


func angle_of(i: int) -> float:           # each of the four has a place at the edge
	return yaw + TAU * (float(i) + 0.5) / 4.0


func stand(i: int) -> Vector3:
	return foot(mid_ + Vector3(sin(angle_of(i)), 0.0, cos(angle_of(i))) * rule("edge_m"))


## Which of the four dances `n`th in this tale; -1 after the last.
func partner(n: int) -> int:
	var o: Array = tale_row().get("order", doc["order"])
	return int(o[n]) if n < o.size() else -1


func now_() -> int:
	return partner(num("danced"))


func who(i: int, large := false) -> String:
	var w := word("who%d" % i)
	return w.left(1).to_upper() + w.substr(1) if large else w


# ------------------------------------------------------------------ what is there

func _lay() -> void:
	var ball := _on and ended() == 0 and _here
	if ball:
		var them: Array = doc["guests"]
		for i in 5:
			_ghost("guest%d" % i, them[i], pos_[i] if i < 4 else mid_, _to_mid(pos_[i]) if i < 4 else yaw)
			if i != 1:                             # (the old gentleman holds his stick himself)
				var n := i
				thing("has%d" % i, mid_, yaw, Vector2(1.0, 1.0), 2.2, func(c: PoiCanvas) -> void:
					_draw_has(c, n))
				for g: GeometryInstance3D in get_thing("has%d" % i).find_children("*", "GeometryInstance3D", true, false):
					g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # they have none either
		_has(4, mid_, yaw)
		for q in COUPLES * 2:
			var x := _couple(q)
			_ghost("dances%d" % q, (doc["couples"] as Array)[q], x.origin, x.basis.get_euler().y)
		lamp("shine", mid_ + Vector3(0.0, 5.0, 0.0), "crystal", 3.6, 19.0)
		lamp("before", mid_ + Vector3(2.0, 2.6, 8.5).rotated(Vector3.UP, yaw), "crystal", 1.8, 15.0)
		lamp("door", at(0.0, half.y - 4.0) + Vector3(0.0, 2.2, 0.0), "lamp", 1.4, 9.0)
	else:
		folks.clear()
		_solid.clear()
		_was.clear()
		for k: String in ["has0", "has2", "has3", "has4", "shine", "before", "door", "candle"]:
			gone(k)
	if ended() != 0:
		_after()


func _after() -> void:
	var what := String(end_row().get("stays", "bench"))
	var n := thing("stays", mid_, yaw, Vector2(2.6, 1.6), 2.8, func(c: PoiCanvas) -> void:
		_draw_stays(c, what), false, hash(what))
	n.scale = Vector3.ONE * 0.5                # drawn twice as large
	if _on and _here:
		for i in int(end_row().get("sit", 0)):
			var p := mid_ + Vector3(-0.42 + 0.84 * float(i), 0.0, 0.0).rotated(Vector3.UP, yaw)
			_ghost("sits%d" % i, (doc["guests"] as Array)[4] if i == 0 else doc["nurse"], p, yaw, false)
			folks.seat("sits%d" % i)
		lamp("candle" if how() == "other" else "shine", mid_ + Vector3(0.4, 1.5 if how() == "other" else 3.2, 0.3 if how() == "other" else 2.6).rotated(Vector3.UP, yaw), "lamp" if how() == "other" else "crystal", 1.4 if how() == "other" else 2.6, 9.0)


## One of the pale ones: a person in what was worn then, through whom one sees a little.
func _ghost(name: String, who_: Dictionary, p: Vector3, yaw_: float, hands := true) -> void:
	if not folks.has_person(name):
		folk(name, who_, p, yaw_, ("staff" if who_.get("holds", "") == "staff" else "warm_hands") if hands else "idle_look", String(who_.get("holds", "")))
	if not name in _solid:
		_solid.append(name)


func _pale() -> void:
	for name: String in _solid.duplicate():
		var r := folks.rig_of(name)
		if r != null:
			r.set_fade(rule("pale"), -9)
			r.set_pallor(1.0)
			r.set_casts_shadow(false)
			_solid.erase(name)


## They look where they look, and go where they go, and that is not the same when one dances.
func _go(name: String, p: Vector3, yaw_: float, dt: float) -> void:
	var v: Vector3 = (p - (_was.get(name, p) as Vector3)) / maxf(dt, 0.001)
	_was[name] = p
	var own := v.rotated(Vector3.UP, -yaw_) if v.length() < 3.0 else Vector3.ZERO
	folks.move_person(name, p, yaw_, own.z if absf(own.z) > 0.6 else 0.0)
	folks.step_aside(name, own.x if absf(own.x) > 0.1 else 0.0)


## What one knows them by, in the hand or on the hat.
func _has(i: int, p: Vector3, yaw_: float) -> void:
	var n := get_thing("has%d" % i)
	if n == null:
		return
	var r := folks.rig_of("guest%d" % i)
	var tall := r.height if r != null else 1.7
	var off := Vector3(-0.2, tall * 0.66, 0.44)
	var turned := yaw_
	if i == 3:                                 # on one side of the hat, and back from there
		off = Vector3(0.13, tall * 0.93, 0.0)
		turned += 0.6
	elif i == 0:
		off = Vector3(-0.12, tall * 0.61, 0.4)
	n.global_transform = Transform3D(Basis(Vector3.UP, turned).scaled(Vector3.ONE * (0.25 if i != 0 else 0.2)), p + off.rotated(Vector3.UP, yaw_))


func _to_mid(p: Vector3) -> float:
	return StandIns.yaw_to(p, mid_)


## One of the pale couples, who go round and round each other.
func _couple(q: int) -> Transform3D:
	var a := TAU * float(q / 2) / float(COUPLES) + _spin * 0.25
	var b := _spin * 0.9 * (1.0 if q / 2 != 1 else -1.0) + float(q / 2) + (PI if q % 2 == 1 else 0.0)
	var c := mid_ + Vector3(sin(a), 0.0, cos(a)) * rule("couples_m")
	return Transform3D(Basis(Vector3.UP, b + PI), c + Vector3(sin(b), 0.0, cos(b)) * 0.42)


## Four times as large as it is.
static func _draw_has(c: PoiCanvas, i: int) -> void:
	match i:
		0:                                     # a fan
			for q in 9:
				var a := -1.1 + 0.275 * float(q)
				bar(c, "accent" if q % 2 == 0 else "bone", Vector3.ZERO, Vector3(sin(a) * 0.9, cos(a) * 0.9, 0.0), 1)
				if q < 8:
					for m: float in [0.55, 0.7, 0.85]:
						bar(c, "accent", Vector3(sin(a) * m, cos(a) * m, 0.0), Vector3(sin(a + 0.27) * m, cos(a + 0.27) * m, 0.0))
		2:                                     # a candle in its dish
			c.disc("straw", c.cx, c.cz, 3.0, c.gy, c.gy)
			box(c, "bone", Vector3(-0.1, 0.1, -0.1), Vector3(0.1, 0.9, 0.1))
			box(c, "lamp", Vector3(-0.06, 1.0, -0.06), Vector3(0.06, 1.3, 0.06))
		3:                                     # a plume
			for q in 8:
				var t := float(q) / 7.0
				lump(c, "accent", Vector3(0.0, 0.2 + 1.3 * sin(t * 1.9), -0.95 * t), Vector3(0.1, 0.24, 0.2), 0.1)
		4:                                     # the card, and the pencil on its thread
			box(c, "bone", Vector3(-0.3, 0.0, 0.0), Vector3(0.3, 0.9, 0.05))
			box(c, "timber", Vector3(0.42, 0.0, 0.0), Vector3(0.45, 0.5, 0.05))


static func _draw_stays(c: PoiCanvas, what: String) -> void:
	if what == "place":                        # laid for one
		for x: float in [-1.35, 1.2]:
			for z: float in [-0.75, 0.6]:
				box(c, "timber", Vector3(x, 0.0, z), Vector3(x + 0.15, 1.35, z + 0.15))
		box(c, "canvas", Vector3(-1.6, 1.38, -1.0), Vector3(1.6, 1.48, 1.0))
		for z: float in [-1.02, 1.0]:              # the cloth hangs over
			box(c, "canvas", Vector3(-1.6, 1.0, z), Vector3(1.6, 1.4, z))
		c.disc("bone", c.cx, c.cz + 3, 3.4, c.vy(1.55), c.vy(1.55))
		c.ring("web", c.cx, c.cz + 3, 3.4, 2.4, c.vy(1.65), c.vy(1.65))
		box(c, "web", Vector3(-0.62, 1.55, 0.1), Vector3(-0.6, 1.57, 0.7))
		box(c, "web", Vector3(0.62, 1.55, 0.1), Vector3(0.64, 1.57, 0.7))
		box(c, "straw", Vector3(0.8, 1.55, -0.5), Vector3(1.1, 1.6, -0.2))
		box(c, "bone", Vector3(0.9, 1.65, -0.4), Vector3(0.98, 2.2, -0.32))
		c.flame(Vector3(0.95, 2.45, -0.35), 0.16)
		box(c, "web", Vector3(-0.98, 1.55, -0.3), Vector3(-0.96, 1.8, -0.28))      # a glass
		c.ring("web", c.cx - 8, c.cz - 2, 1.8, 0.9, c.vy(1.85), c.vy(2.05))
		box(c, "snow", Vector3(-0.35, 1.55, -0.45), Vector3(0.35, 1.9, -0.42))      # a card with a name
		return
	for q in 3:
		box(c, "plank", Vector3(-2.2, 0.76, -0.5 + 0.4 * float(q)), Vector3(2.2, 0.8, -0.24 + 0.4 * float(q)))
	for y: float in [1.15, 1.55]:
		box(c, "plank", Vector3(-2.2, y, -0.78), Vector3(2.2, y + 0.2, -0.76))
	for x: float in [-1.95, 1.8]:
		box(c, "timber", Vector3(x, 0.0, -0.8), Vector3(x + 0.18, 1.8, -0.66))
		box(c, "timber", Vector3(x, 0.0, 0.3), Vector3(x + 0.18, 1.2, 0.46))
		box(c, "timber", Vector3(x, 1.2, -0.7), Vector3(x + 0.18, 1.28, 0.5))


# ------------------------------------------------------------------ the key

func spots() -> Array:
	if ended() != 0:
		return []
	if not _on:
		return [{"key": "day", "at": mid_, "reach": 2.4, "text": word("day")}]
	if num("met") == 0:
		return [{"key": "lord", "at": mid_, "reach": 2.4, "text": word("lord")}]
	if num("danced") >= 4:
		return [{"key": "write", "at": mid_, "reach": 2.4, "text": word("write")}]
	if hush > 0.0:
		return []
	match mode:
		QUIET:
			return [{"key": "hand%d" % now_(), "at": pos_[now_()], "reach": 1.9, "text": word("hand", {"who": who(now_())})}]
		CHANGES:
			var out: Array = []
			for i in 4:
				if i != partner(num("danced") - 1):
					out.append({"key": "hand%d" % i, "at": pos_[i], "reach": 1.9, "text": word("hand", {"who": who(i)})})
			return out
	return []


func use(key: String) -> void:
	match key:
		"day":
			say("by_day")
		"lord":
			put("met", 1)
			show(word("met_title"), word("met_text", {"who": who(now_())}))
		"write":
			_write()
		_:
			if key.begins_with("hand"):
				_take(int(key.trim_prefix("hand")))


func _write() -> void:
	var told: Array[String] = []
	for n in 4:
		told.append(who(partner(n), true) + ": " + word("told%d" % (n + 1)))
	ask(word("ask_title"), word("ask_text") + "\n" + "\n".join(told), [
		{"id": "n1", "text": word("n1")}, {"id": "n2", "text": word("n2")}, {"id": "n3", "text": word("n3")}, {"id": "n4", "text": word("n4")},
		{"id": "me", "text": word("me")}, {"id": "leave", "text": word("not_yet")}])


func chose(id_c: String) -> void:
	if num("danced") < 4 or ended() != 0:
		return
	if id_c == "me":
		end("other")
	elif id_c == "n%d" % int(rule("answer")):
		end("one")
	elif id_c in ["n1", "n2", "n3", "n4"]:
		put("missed", mini(num("missed") + 1, 99))
		put("danced", 0)
		mode = QUIET
		hush = 2.5
		cue("breaks", mid_, 2.0)
		say("wrong" if num("missed") == 1 else "wrong_more")


# ------------------------------------------------------------------ the dance

func _take(i: int) -> void:
	if i != now_():
		cue("no", pos_[i], -2.0)
		tell(word("promised", {"who": who(i, true), "next": who(now_())}))
		return
	mode = DANCES
	phi = angle_of(i)
	way_ = 1.0 if num("danced") % 2 == 0 else -1.0
	gone_s = 0.0
	off_ = 0.0
	patience = 0
	_said = false
	_turned = false
	cue("band", mid_, -2.0)
	tell(word("begins", {"who": who(i, true)}))


func near(dt: float, p: Vector3) -> void:
	var on := in_hours()
	var d := flat(p, mid_)
	var here := d < SEES_M + (8.0 if _here else 0.0)
	if on != _on or here != _here:
		_on = on
		_here = here
		mode = QUIET
		pos_ = [stand(0), stand(1), stand(2), stand(3)]
		_lay()
	if not _solid.is_empty():
		_pale()
	if not _on or ended() != 0 or not _here:
		return
	hush = maxf(hush - dt, 0.0)
	if hush <= 0.0:
		_spin += dt
	for q in COUPLES * 2:
		var x := _couple(q)
		_go("dances%d" % q, x.origin, atan2(x.basis.z.x, x.basis.z.z), dt)
	if mode == DANCES and pm._asking != self:
		_dance(dt, p)
	var has := now_() if mode == DANCES else -1
	var looks_ := partner(num("danced") - 1) if mode == CHANGES else -1
	for i in 4:
		var yaw_ := _to_mid(pos_[i])
		if i == has:
			yaw_ = StandIns.yaw_to(pos_[i], p)
		elif i == looks_ and now_() >= 0:
			yaw_ = StandIns.yaw_to(pos_[i], pos_[now_()])      # the next one is whoever is looked at
		elif i != has and flat(pos_[i], stand(i)) > 0.05:
			var s := stand_flat(i) - pos_[i]
			pos_[i] += s.normalized() * minf(s.length(), 1.6 * dt)
		_go("guest%d" % i, pos_[i], yaw_, dt)
		_has(i, pos_[i], yaw_)


func stand_flat(i: int) -> Vector3:
	var a := angle_of(i)
	return Vector3(mid_.x + sin(a) * rule("edge_m"), pos_[i].y, mid_.z + cos(a) * rule("edge_m"))


func _dance(dt: float, p: Vector3) -> void:
	var i := now_()
	var d := flat(p, pos_[i])
	if d > rule("lost_m"):
		_stop(i)
		return
	if d > rule("close_m"):                    # whoever has his hand waits, and the band as well, twice
		off_ += dt
		if off_ > rule("wait_s"):
			off_ = 0.0
			patience += 1
			if patience > 2:
				_stop(i)
			else:
				tell(word("waits", {"who": who(i, true)}))
		return
	off_ = maxf(off_ - dt, 0.0)
	gone_s += dt
	phi += way_ * rule("mps") / rule("round_m") * dt
	var r := lerpf(rule("edge_m"), rule("round_m"), clampf(gone_s / 2.0, 0.0, 1.0))
	var q := mid_ + Vector3(sin(phi), 0.0, cos(phi)) * r
	pos_[i] = Vector3(q.x, PlaceMoments.ground(lv, q), q.z)
	if not _said and gone_s > rule("dance_s") * 0.25:
		_said = true
		tell(who(i, true) + ": " + word("told%d" % (num("danced") + 1)))
	if not _turned and gone_s > rule("dance_s") * 0.6:
		_turned = true
		way_ = -way_
		say("turns")
	if gone_s < rule("dance_s"):
		return
	put("danced", num("danced") + 1)
	cue("bell", mid_, 0.0)
	if num("danced") >= 4:
		mode = QUIET
		tell(word("last_bell", {"who": who(i, true)}))
	else:
		mode = CHANGES
		tell(word("bell", {"who": who(i, true), "next": who(now_())}))


func _stop(i: int) -> void:
	mode = QUIET
	hush = 1.5
	cue("breaks", mid_, 0.0)
	tell(word("lost", {"who": who(i, true)}))
