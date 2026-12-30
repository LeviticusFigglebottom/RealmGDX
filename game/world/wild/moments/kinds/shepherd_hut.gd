extends PlaceMoment
## The shepherd's hut: six went out and seven came in. He drives the flock to the hurdle by walking behind it; one that is in draws the
## others. Then they are let past him one by one and he must say which is no sheep.
## Kept: `folded` (they are in), `missed` (how often he held the wrong one). A drive and a count that a load cuts off begin again.

enum {OUT, IN, PASS}

var mode := OUT
var flock: Array = []                     # rows of the host: {pos, yaw, clip, coat, inside}
var now_n := -1                           # who goes past him
var _t := 0.0
var _field := Vector3.INF
var _floor := INF
var _moving := false


func ready() -> void:
	if _field == Vector3.INF or _floor != floor_y:      # (its ground has come)
		_floor = floor_y
		_field = way_out(gate(), doc["field_m"], [0.0, 0.35, -0.35, 0.7, -0.7])
	now_n = -1
	var n := int(rule("went_out")) + 1
	if ended() != 0 and String(end_row()["id"]) == "go":
		n -= 1
	mode = IN if num("folded") != 0 or ended() != 0 else OUT
	flock = []
	for i in n:
		var a := float(i) * TAU / float(n)
		var p := foot(_field + Vector3(cos(a), 0.0, sin(a)) * (1.3 + 0.9 * float(i % 3))) if mode == OUT else pen(i)
		flock.append({"pos": p, "yaw": a, "clip": "graze", "coat": 1 if i == odd() else 0, "inside": mode != OUT})
	host_of("flock", "sheep", flock)


func gate() -> Vector3:
	return hook_at("act:fold", 3.6, 4.0)


func pen(i: int) -> Vector3:              # a place inside the hurdles
	var h := hook_at("beast:sheep2", 3.6, 1.5)
	return foot(h + Vector3(0.75 * float(i % 3 - 1), 0.0, -0.55 * float(i / 3)))


## Which of them it is: this place's own.
func odd() -> int:
	return 1 + int(draw01("odd", false) * (rule("went_out") - 1.0))


func inside() -> int:
	return flock.filter(func(r: Dictionary) -> bool: return bool(r["inside"])).size()


func spots() -> Array:
	if ended() != 0:
		return []
	match mode:
		IN:
			return [{"key": "count", "at": gate(), "reach": 1.9, "text": word("count")}]
		PASS:
			return [{"key": "hold", "at": gate(), "reach": 1.9, "text": word("hold")}] if now_n >= 0 else []
	return [{"key": "look", "at": gate(), "reach": 1.9, "text": word("look")}] if inside() == 0 else []


func use(key: String) -> void:
	match key:
		"look":
			sound("dog_bark_1", gate(), 0.0)
			say("drive", {"dir": pm.pl._dir_word(gate(), _field)})
		"count":
			mode = PASS
			now_n = -1
			_t = 0.6
			sound("hand_wood_1", gate())
			say("pass")
		"hold":
			if now_n == odd():
				ask(word("odd_title"), word("odd_text"), [{"id": "stay", "text": word("stay")}, {"id": "go", "text": word("go")}])
			else:
				put("missed", mini(num("missed") + 1, 99))
				sound("sheep_alarm_1", gate())
				say("only_sheep")
				_all_in()


func chose(id_c: String) -> void:
	if id_c in ["stay", "go"]:
		end(id_c)


func _all_in() -> void:
	mode = IN
	now_n = -1
	for i in flock.size():
		flock[i]["pos"] = pen(i)
		flock[i]["clip"] = "graze"


func near(dt: float, p: Vector3) -> void:
	if ended() != 0:
		return
	if mode == OUT:
		_drive(dt, p)
	elif mode == PASS and pm._asking != self:
		_go_past(dt)


## Sheep go away from him, keep together, and follow whichever is in already.
func _drive(dt: float, p: Vector3) -> void:
	var c := Vector3.ZERO
	var out := 0
	for r: Dictionary in flock:
		if not bool(r["inside"]):
			c += r["pos"]
			out += 1
	c /= maxf(float(out), 1.0)
	var led := out < flock.size()
	var went := false
	for i in flock.size():
		var r: Dictionary = flock[i]
		var at_: Vector3 = r["pos"]
		if bool(r["inside"]):
			_walk(r, pen(i), 1.8, dt)
			continue
		var go := Vector3.ZERO
		var d := flat(at_, p)
		if d < rule("shy_m"):
			go += Vector3(at_.x - p.x, 0.0, at_.z - p.z).normalized() * (1.0 + (rule("shy_m") - d) * 0.5)
			went = true
		if flat(at_, c) > 2.4 and (d < rule("shy_m") + 3.0 or flat(at_, c) > 5.0):
			go += Vector3(c.x - at_.x, 0.0, c.z - at_.z).normalized() * 0.8
		var g := flat(at_, gate())
		if g < (rule("led_m") if led else rule("gate_m")):
			go += Vector3(gate().x - at_.x, 0.0, gate().z - at_.z).normalized() * 1.5
		if go.length() > 0.1:
			_walk(r, at_ + go.normalized() * 3.0, minf(go.length() * 1.3, 3.2), dt)
		else:
			r["clip"] = "graze"
		if flat(r["pos"], gate()) < 1.3:
			r["inside"] = true
			sound(["sheep_baa_1", "sheep_baa_2", "sheep_baa_3"][i % 3], gate(), -2.0)
	if went and not _moving:
		say("they_go")
	_moving = _moving or went
	if inside() == flock.size():
		mode = IN
		put("folded", 1)
		say("seven")


func _walk(r: Dictionary, to: Vector3, mps: float, dt: float) -> void:
	var at_: Vector3 = r["pos"]
	var left := flat(at_, to)
	if left < 0.1:
		r["clip"] = "stand"
		return
	var q := at_ + Vector3(to.x - at_.x, 0.0, to.z - at_.z).normalized() * minf(mps * dt, left)
	r["pos"] = Vector3(q.x, PlaceMoments.ground(lv, q), q.z)
	r["yaw"] = atan2(to.x - at_.x, to.z - at_.z)


## One by one past his knee; each has something about it, and one of them has something else.
func _go_past(dt: float) -> void:
	_t -= dt
	if now_n >= 0:
		_walk(flock[now_n], gate() + (_field - gate()).normalized() * 0.9, 2.2, dt)
	if _t > 0.0:
		return
	if now_n >= 0:
		flock[now_n]["pos"] = pen(now_n)      # and round by the other hurdle, in again
	now_n += 1
	if now_n >= flock.size():
		say("all_past")
		_all_in()
		return
	_t = rule("pass_s")
	tell("%d. %s" % [now_n + 1, word("odd_one") if now_n == odd() else String((doc["sheep"] as Array)[now_n % (doc["sheep"] as Array).size()])])
