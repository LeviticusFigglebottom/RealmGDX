extends PlaceMoment
## The stilt village: the roll. On the carved post on the bank stand seven names, and in the hall, from dusk on, whoever calls them is
## answered from the empty huts. One of the seven is not as the others: silent, or there twice, or too early. Which one, he has to have heard.
## Kept: `read` (he knows the names), `wrong` (how often he has named another). A roll that a load cuts off is called from the top.

enum {QUIET, CALLS, ASKS}

var mode := QUIET
var now_n := -1
var _t := 0.0


func ready() -> void:
	mode = QUIET
	now_n = -1
	if ended() != 0:
		var p := foot(post() + _across() * 0.8)
		thing("eighth", p, yaw, Vector2(0.5, 0.4), 1.8, func(c: PoiCanvas) -> void:
			box(c, "timber", Vector3(-0.12, 0.0, -0.08), Vector3(0.12, 1.4, 0.08))
			box(c, "bone", Vector3(-0.08, 1.05, 0.09), Vector3(0.08, 1.11, 0.13)), true)
		if String(end_row()["id"]) == "tell":
			lamp("light", hall() + Vector3(0.0, 1.9, 0.0), "lamp", 1.2, 9.0)


func post() -> Vector3:
	return hook_at("act:read", 1.6, 11.5)


func hall() -> Vector3:
	return hook_at("inside", 0.0, -0.5)


func _across() -> Vector3:
	var q := PoiBody.turn(Vector2(1.0, 0.0), yaw)
	return Vector3(q.x, 0.0, q.y)


func names() -> Array:
	return doc["names"]


## Which of them it is: this place's own, and never the first.
func odd() -> int:
	return 1 + int(draw01("odd", false) * float(names().size() - 1))


## Where the nth answers from: a hut, round about over the water.
func from_hut(n: int) -> Vector3:
	var a := PI * (0.65 + 1.7 * float(n) / float(names().size()))
	return over(sin(a) * 9.0, 2.6, cos(a) * 9.0)


func spots() -> Array:
	if ended() != 0:
		return []
	if num("read") == 0:
		return [{"key": "names", "at": post(), "text": word("names")}]
	if mode == QUIET:
		return [{"key": "call", "at": hall(), "text": word("call")}, {"key": "names", "at": post(), "text": word("names")}]
	if mode == ASKS:
		return [{"key": "say", "at": hall(), "text": word("say")}]
	return []


func use(key: String) -> void:
	match key:
		"names":
			put("read", 1)
			show(word("post_title"), word("post_text", {"names": ", ".join(PackedStringArray(names()))}))
		"call":
			if not in_hours():
				say("by_day")
				return
			mode = CALLS
			now_n = -1
			_t = 0.5
		"say":
			var rows: Array = []
			for i in names().size():
				rows.append({"id": "n%d" % i, "text": String(names()[i])})
			ask(word("which_title"), word("which"), rows)


func chose(id_c: String) -> void:
	if id_c in ["tell", "hush"]:
		end(id_c)
	elif id_c.begins_with("n") and mode == ASKS:
		mode = QUIET
		if int(id_c.trim_prefix("n")) == odd():
			ask(word("odd_title", {"name": String(names()[odd()])}), word("odd_text", {"name": String(names()[odd()])}), [{"id": "tell", "text": word("tell")}, {"id": "hush", "text": word("hush")}])
		else:
			put("wrong", mini(num("wrong") + 1, 99))
			cue("boards", hall(), 0.0)
			say("not_that")


func near(dt: float, p: Vector3) -> void:
	if mode != CALLS:
		return
	if flat(p, hall()) > rule("hears_m"):
		mode = QUIET
		say("left")
		return
	_t -= dt
	if _t > 0.0:
		return
	now_n += 1
	if now_n >= names().size():
		mode = ASKS
		say("roll_done")
		return
	_t = rule("call_s")
	var who := {"name": String(names()[now_n])}
	if now_n == odd():
		if int(rule("silent")) == 0:
			cue("answer", from_hut(now_n), 0.0, 1.0, 60.0)
		say("odd_answer", who)
	else:
		cue("answer", from_hut(now_n), 0.0, 0.85 + 0.05 * float(now_n % 5), 60.0)
		tell(WildPlaces.fill(String((doc["answers"] as Array)[now_n % (doc["answers"] as Array).size()]), who))
