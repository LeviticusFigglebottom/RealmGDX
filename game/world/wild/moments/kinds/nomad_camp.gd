extends PlaceMoment
## The nomad camp: do as the dog does. Nobody tells a guest what is proper; they look at the sky. But the old dog goes the round that a guest
## should go, station by station, and waits at each. Who goes it after him in the same order may sit down, and is asked a question.
## Kept: `manners` (he has gone the round), `slips` (how often he went it wrong). A round that a load cuts off begins again.

enum {LIES, SHOWS, WATCHES}

const STATIONS := ["mare", "fire", "door", "felt"]

var mode := LIES
var step := 0                             # stations he has gone in this round
var dog := {}
var _go := 0                              # the dog's own station
var _wait := 0.0


func ready() -> void:
	mode = LIES
	step = 0
	dog = {"pos": _bed(), "yaw": yaw, "clip": "lie", "coat": 2}
	host_of("dog", "dog", [dog])
	if ended() != 0:
		dog["pos"] = foot(station("felt") + _side() * 0.9)
		thing("cushion", station("felt"), yaw, Vector2(0.6, 0.6), 0.5, func(c: PoiCanvas) -> void:
			box(c, "accent", Vector3(-0.42, 0.0, -0.36), Vector3(0.42, 0.2, 0.36))
			box(c, "bone", Vector3(-0.1, 0.2, -0.1), Vector3(0.1, 0.24, 0.1)))


func _bed() -> Vector3:                   # where he lies: by the way in
	return at(1.7, 6.6)


func _side() -> Vector3:
	var q := PoiBody.turn(Vector2(1.0, 0.0), yaw)
	return Vector3(q.x, 0.0, q.y)


func _hearth() -> Vector3:
	return at(0.0, 1.0)


func station(name: String) -> Vector3:
	match name:
		"mare":
			return hook_at("act:herd", 6.0, 9.0)
		"fire":
			return at(0.0, 3.6)
		"door":
			return hook_at("act:gift", 0.0, -4.0)
	return at(3.1, -0.6)


## The round, another in each tale: the first station is where the dog goes first.
func round_() -> Array:
	return tale_row().get("round", doc["round"])


func spots() -> Array:
	if ended() != 0:
		return []
	if num("manners") != 0:
		return [{"key": "sit", "at": station("felt"), "text": word("sit")}]
	match mode:
		LIES:
			return [{"key": "dog", "at": _bed(), "reach": 2.0, "text": word("dog")}]
		WATCHES:
			var out: Array = [{"key": "dog", "at": _bed(), "reach": 2.0, "text": word("dog_again")}]
			for s: String in STATIONS:
				out.append({"key": s, "at": station(s), "reach": 1.6, "text": word("do_" + s)})
			return out
	return []


func use(key: String) -> void:
	if key == "dog":
		_show()
	elif key == "sit":
		_question()
	elif key in STATIONS:
		_does(key)


func _show() -> void:
	mode = SHOWS
	step = 0
	_go = 0
	_wait = 0.0
	sound("dog_whine_1", dog["pos"], -4.0)
	say("shows" if num("slips") == 0 else "shows_again")


func _does(key: String) -> void:
	if key == String(round_()[step]):
		step += 1
		sound({"mare": "horse_nicker_1", "fire": "pe_tool_pour_1", "door": "pe_door_knock_1", "felt": "pe_step_cloth_common_1"}[key], station(key), -2.0)
		if step < round_().size():
			say("did_" + key)
			return
		put("manners", 1)
		sound("dog_bark_1", dog["pos"], -4.0)
		_question()
		return
	put("slips", mini(num("slips") + 1, 99))
	step = 0
	mode = LIES
	dog["pos"] = _bed()
	dog["clip"] = "lie"
	sound("horse_snort_1", station("mare"), 0.0)
	say("slip")


func _question() -> void:
	ask(word("ask_title"), word("ask_text"), [{"id": "one", "text": word("one")}, {"id": "other", "text": word("other")}])


func chose(id_c: String) -> void:
	if id_c in ["one", "other"]:
		end(id_c)


## The dog's round: to a station, there a while, and on; then home to his bed.
func near(dt: float, p: Vector3) -> void:
	if mode != SHOWS:
		return
	if flat(p, _hearth()) > rule("lost_m"):      # nobody is looking: he lies down again
		mode = LIES
		dog["pos"] = _bed()
		dog["clip"] = "lie"
		return
	if _wait > 0.0:
		_wait -= dt
		return
	var goal := _bed() if _go >= round_().size() else station(round_()[_go])
	var at_: Vector3 = dog["pos"]
	var left := flat(at_, goal)
	if left < 0.35:
		if _go >= round_().size():
			mode = WATCHES
			dog["clip"] = "lie"
			say("your_turn")
			return
		dog["clip"] = "sit" if round_()[_go] != "door" else "wag"
		say("dog_" + String(round_()[_go]))
		_go += 1
		_wait = rule("wait_s")
		return
	var way := Vector3(goal.x - at_.x, 0.0, goal.z - at_.z).normalized()
	var off := Vector3(at_.x - _hearth().x, 0.0, at_.z - _hearth().z)
	if off.length() < 2.0 and way.dot(off) < 0.0:      # not through the fire: round it
		way = (off.normalized().cross(Vector3.UP) * (1.0 if off.cross(way).y < 0.0 else -1.0) + off.normalized() * 0.2).normalized()
	var q := at_ + way * minf(rule("dog_mps") * dt, left)
	dog["pos"] = Vector3(q.x, foot(Vector3(q.x, at_.y, q.z)).y, q.z)
	dog["yaw"] = atan2(way.x, way.z)
