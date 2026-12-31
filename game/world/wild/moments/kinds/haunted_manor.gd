extends PlaceMoment
## The haunted manor: the twelfth line. There is no floor left in the house, so by night they dance before it. The lord gives him a card with a
## pencil on a thread: seven lines are filled in, four he dances himself, and the twelfth is empty. He keeps within two steps of whoever has his
## hand, all the way round; at the bell he changes to the one who is looked at. Each of the four says one thing about the evening on which
## the family died, and none says all; out of the four one can find it (the file's `doc` has it for each tale). Then he writes a name.
## Kept: `met` (he has the card), `danced` (0 to 4), `missed` (names that were wrong). A dance that a load cuts off begins again.

enum {QUIET, DANCES, CHANGES}

const Room := preload("res://world/wild/moments/moment_room.gd")
const COUPLES := 5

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


func ready() -> void:
	if mid_ == Vector3.INF or _floor != floor_y:      # (its ground has come)
		_floor = floor_y
		mid_ = Room.even(self, doc["out_m"], 7.0)
	mode = QUIET
	hush = 0.0
	pos_ = [stand(0), stand(1), stand(2), stand(3)]
	_on = in_hours()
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
	var ball := _on and ended() == 0
	for i in 4:
		if ball:
			var n := i
			thing("guest%d" % i, pos_[i], _to_mid(pos_[i]), Vector2(0.7, 0.7), 2.4, func(c: PoiCanvas) -> void:
				_draw_guest(c, n))
		else:
			gone("guest%d" % i)
	if ball:
		thing("lord", mid_, yaw, Vector2(0.6, 0.6), 2.3, func(c: PoiCanvas) -> void:
			_draw_guest(c, 4))
		var all: Array[Transform3D] = []
		for q in COUPLES * 2:
			all.append(_couple(q))
		many("couples", all, Vector2(0.5, 0.5), 2.1, func(c: PoiCanvas) -> void:
			_draw_guest(c, -1))
		lamp("shine", mid_ + Vector3(0.0, 3.0, 0.0), "crystal", 1.6, 13.0)
		lamp("door", at(0.0, half.y - 4.0) + Vector3(0.0, 2.2, 0.0), "lamp", 1.4, 9.0)
	elif ended() == 0:
		for k: String in ["lord", "couples", "shine", "door"]:
			gone(k)
	else:
		_after()


func _after() -> void:
	var what := String(end_row().get("stays", "bench"))
	thing("stays", mid_, yaw, Vector2(1.5, 1.0), 1.6, func(c: PoiCanvas) -> void:
		_draw_stays(c, what), false, hash(what))
	var sits := int(end_row().get("sit", 0)) if _on else 0
	for i in 2:
		if i < sits:
			thing("sits%d" % i, foot(mid_) + Vector3(-0.45 + 0.9 * float(i), 0.0, 0.0).rotated(Vector3.UP, yaw), yaw, Vector2(0.6, 0.8), 1.9, func(c: PoiCanvas) -> void:
				_draw_sitter(c, i), false, i)
		else:
			gone("sits%d" % i)
	if how() == "other":
		if _on:
			lamp("candle", mid_ + Vector3(0.0, 1.5, 0.0), "lamp", 1.2, 6.0)
		else:
			gone("candle")


func _to_mid(p: Vector3) -> float:
	return StandIns.yaw_to(p, mid_)


## One of the pale couples, who go round and round each other.
func _couple(q: int) -> Transform3D:
	var a := TAU * float(q / 2) / float(COUPLES) + _spin * 0.35
	var b := _spin * 1.3 + float(q / 2) + (PI if q % 2 == 1 else 0.0)
	var c := mid_ + Vector3(sin(a), 0.0, cos(a)) * rule("couples_m")
	return Transform3D(Basis(Vector3.UP, b + PI), c + Vector3(sin(b), 0.0, cos(b)) * 0.32)


## 0 to 3 the four with whom he dances, 4 the lord, -1 any of the others: a dress to the ground, or a coat, and no more face than a cloud has.
static func _draw_guest(c: PoiCanvas, who_: int) -> void:
	var dress := who_ in [-1, 0, 2]
	lump(c, "web", Vector3(0.0, 0.5, 0.0), Vector3(0.36 if dress else 0.24, 0.52, 0.32 if dress else 0.2), 0.05)
	lump(c, "snow", Vector3(0.0, 1.12, 0.0), Vector3(0.22, 0.3, 0.16), 0.0)
	lump(c, "snow", Vector3(0.0, 1.55, 0.0), Vector3(0.14, 0.17, 0.14), 0.0)
	if who_ >= 0 and who_ < 4:
		bar(c, "snow", Vector3(0.18, 1.2, 0.05), Vector3(0.3, 1.05, 0.5))      # the hand that is held out
	match who_:
		0:                                     # a fan
			for q in 5:
				bar(c, "accent", Vector3(-0.22, 1.15, 0.28), Vector3(-0.22 + 0.32 * sin(-0.9 + 0.45 * float(q)), 1.15 + 0.36 * cos(-0.9 + 0.45 * float(q)), 0.3))
		1:                                     # a stick
			bar(c, "timber", Vector3(-0.3, 0.0, 0.3), Vector3(-0.3, 0.98, 0.25))
			box(c, "straw", Vector3(-0.36, 0.98, 0.2), Vector3(-0.24, 1.05, 0.32))
		2:                                     # a candle, and an apron
			box(c, "canvas", Vector3(-0.2, 0.3, 0.3), Vector3(0.2, 0.95, 0.36))
			box(c, "bone", Vector3(-0.28, 1.1, 0.3), Vector3(-0.22, 1.35, 0.36))
			box(c, "lamp", Vector3(-0.28, 1.4, 0.3), Vector3(-0.22, 1.5, 0.36))
		3:                                     # a plume
			c.disc("dark", c.cx, c.cz, 2.2, c.vy(1.72), c.vy(1.8))
			bar(c, "accent", Vector3(0.1, 1.85, 0.0), Vector3(0.1, 2.15, -0.1))
			bar(c, "accent", Vector3(0.1, 2.15, -0.1), Vector3(0.1, 2.05, -0.35))
		4:                                     # the card in his hand
			lump(c, "ash", Vector3(0.0, 1.42, 0.1), Vector3(0.12, 0.14, 0.08), 0.0)
			box(c, "bone", Vector3(0.16, 1.05, 0.34), Vector3(0.36, 1.3, 0.36))


static func _draw_sitter(c: PoiCanvas, i: int) -> void:
	lump(c, "snow", Vector3(0.0, 0.85, -0.1), Vector3(0.2, 0.34, 0.16), 0.0)
	lump(c, "snow", Vector3(0.0, 1.3, -0.08), Vector3(0.14, 0.17, 0.14), 0.0)
	box(c, "web", Vector3(-0.18, 0.5, -0.15), Vector3(0.18, 0.62, 0.35))
	box(c, "web", Vector3(-0.18, 0.05, 0.3), Vector3(-0.04, 0.5, 0.42))
	box(c, "web", Vector3(0.04, 0.05, 0.3), Vector3(0.18, 0.5, 0.42))
	if i == 1:                                 # she knits
		box(c, "cloth", Vector3(-0.15, 0.66, 0.15), Vector3(0.15, 0.72, 0.4))
		bar(c, "bone", Vector3(-0.2, 0.75, 0.25), Vector3(0.2, 0.95, 0.3))


static func _draw_stays(c: PoiCanvas, what: String) -> void:
	if what == "place":                        # laid for one
		for x: float in [-0.65, 0.55]:
			for z: float in [-0.35, 0.25]:
				box(c, "timber", Vector3(x, 0.0, z), Vector3(x + 0.1, 0.7, z + 0.1))
		box(c, "canvas", Vector3(-0.8, 0.75, -0.5), Vector3(0.8, 0.85, 0.5))
		c.disc("bone", c.cx, c.cz + 1, 1.8, c.vy(0.9), c.vy(0.9))
		box(c, "bone", Vector3(0.45, 0.9, -0.2), Vector3(0.5, 1.2, -0.15))
		c.flame(Vector3(0.5, 1.32, -0.15), 0.12)
		box(c, "snow", Vector3(-0.5, 0.9, 0.0), Vector3(-0.3, 1.02, 0.02))      # a card with a name
		return
	box(c, "plank", Vector3(-1.1, 0.42, -0.25), Vector3(1.1, 0.5, 0.15))
	box(c, "plank", Vector3(-1.1, 0.7, -0.35), Vector3(1.1, 0.95, -0.3))
	for x: float in [-0.95, 0.85]:
		box(c, "timber", Vector3(x, 0.0, -0.3), Vector3(x + 0.12, 0.9, -0.2))
		box(c, "timber", Vector3(x, 0.0, 0.05), Vector3(x + 0.12, 0.42, 0.15))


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
	if on != _on:
		_on = on
		mode = QUIET
		pos_ = [stand(0), stand(1), stand(2), stand(3)]
		_lay()
	if not _on or ended() != 0 or flat(p, mid_) > 60.0:
		return
	hush = maxf(hush - dt, 0.0)
	if hush <= 0.0:
		_spin += dt
		for q in COUPLES * 2:
			put_one("couples", q, _couple(q))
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
		var n := get_thing("guest%d" % i)
		if n != null:
			n.global_transform = Transform3D(Basis(Vector3.UP, yaw_), pos_[i])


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
