extends PlaceMoment
## The chalk horse gets up (GREAT_SIX.md 4). By day he cuts it clean: from the bench one sees where the line goes on, at the hoof one cuts, and
## not both at once. By night he lies in its eye, which is at the foot of the hill, and does not stir. In the morning the slope is green, and
## prints go off over the grass, from one who saw something to the next; each knows a part of its name. At dawn it stands on a rise. Called by
## its whole name it comes along behind him, in its own way (the tale's `gait`), or it is let go, or it goes home by itself, offended.
## Kept: `s1` `s2` `s3` stretches cut; `gone` the day it went; `heard` how many he has asked; `wrong` names called amiss; `named` 1.

const PARTS := 3
const TALL := 3.6                         # so many times a horse

var held := -1.0                          # how long he has lain still (-1: he does not lie)
var led := false
var beat := 0
var horse: Dictionary = {}                # its row (host_of): {pos, yaw, ...}
var _ways: Array[Vector3] = []            # where the three stand, and the rise
var _fast := 0.0
var _slow := 0.0
var _halt := 0.0                          # it stands, so much longer (gait halts)
var _went := 0.0
var _call := false
var _seen := false


func ready() -> void:
	held = -1.0
	led = false
	beat = 0
	horse = {}
	_fast = 0.0
	_slow = 0.0
	_halt = 0.0
	_went = 0.0
	_seen = false
	_ways = _lay_out()
	thing("eye", eye(), yaw, Vector2(1.0, 0.8), 0.4, func(c: PoiCanvas) -> void:
		for k in range(-5, 6):
			for i in range(-7, 8):
				var d := Vector2(float(i) / 7.0, float(k) / 5.0).length()
				if d < 1.0:
					c.fill("dark" if d < 0.34 else ("snow" if num("s3") == 1 and num("gone") == 0 or ended() != 0 else "ash"), c.cx + i, c.gy, c.cz + k, c.cx + i, c.gy, c.cz + k), false, num("s3") + 2 * int(num("gone") > 0) + 4 * ended())
	if num("gone") > 0 and ended() == 0:
		for i in mini(num("heard"), PARTS) + 1:
			_track(i)
		for i in PARTS:
			var q: Vector3 = _ways[i]
			var w: Dictionary = (_asked(i)["who"] as Dictionary)
			folk("w%d" % i, w, q, atan2(mid.x - q.x, mid.y - q.z), "idle_look", String(_asked(i).get("holds", "")))
	elif ended() != 0 and String(end_row()["id"]) == "free":
		_track(0)


# ------------------------------------------------------------------ where things are

func hoof() -> Vector3:
	return hook_at("act:ritual", 1.5, 7.0)


func bench() -> Vector3:
	return hook_at("act:rest", -3.0, 10.6)


## In the grass before the hill, on the hoof's side: there one can come to it by night.
func eye() -> Vector3:
	return at(3.4 * (-1.0 if local(bench()).x > 0.0 else 1.0), 12.4)


func foot_of_hill() -> Vector3:
	return at(0.0, 13.2)


func rise() -> Vector3:
	return _ways[PARTS]


## Three who stand about on dry open ground before the hill, one after the other round it, and at the end the highest place there is.
func _lay_out() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for a: float in doc["bearings"]:
		out.append(_open_ground(a, false))
	out.append(_open_ground(float(doc["rise_at"]), true))
	return out


func _open_ground(bearing: float, high: bool) -> Vector3:
	var best := Vector3.INF
	var most := -INF
	for da: float in [0.0, 0.14, -0.14, 0.28, -0.28, 0.42, -0.42]:
		for m: float in [rule("ask_m"), rule("ask_m") * 0.85, rule("ask_m") * 1.15, rule("ask_m") * 0.7]:
			var way := Vector3(sin(yaw + bearing + da), 0.0, cos(yaw + bearing + da))
			var p := Vector3(mid.x, floor_y, mid.y) + way * m
			p.y = PlaceMoments.ground(lv, p)
			var k := (p.y * 2.0 if high else 0.0) - absf(da) * 6.0 - absf(m - rule("ask_m")) * 0.1 - (0.0 if _walks(p) else 1000.0)
			if k > most:
				most = k
				best = p
	return best


## Dry, off the roads' beds and the houses, and as even as a man stands on.
func _walks(p: Vector3) -> bool:
	var t: WildPlaces.Terrain = pm.pl.bodies.terrain
	if t != null and (t.river_edge(p.x, p.z) < 3.0 or not t.building_clear(p.x, p.z) or t.road_edge(p.x, p.z) < 1.0):
		return false
	var w: Variant = lv.get(&"world")
	var reg: Variant = (w as Object).get(&"region") if w is Object else null
	if reg is Object and is_instance_valid(reg) and (reg as Object).has_method(&"water_y") and float((reg as Object).call(&"water_y", p.x, p.z)) > -1000.0:
		return false
	for o: Vector2 in [Vector2(2, 0), Vector2(-2, 0), Vector2(0, 2), Vector2(0, -2)]:
		if absf(PlaceMoments.ground(lv, p + Vector3(o.x, 0.0, o.y)) - p.y) > 1.1:
			return false
	return true


func _asked(i: int) -> Dictionary:
	return (tale_row().get("asked", doc["asked"]) as Array)[i]


## The prints of leg `i`: from the hill to the first who saw it, from him to the next, from the last to the rise. A yard across, in pairs.
func _track(i: int) -> void:
	var from: Vector3 = at(-half.x * 0.5, half.y + 3.0) if i == 0 else _ways[i - 1]
	var to: Vector3 = _ways[i]
	var way := Vector2(to.x - from.x, to.z - from.z)
	var dir := way.normalized()
	var n := int((way.length() - 6.0) / 2.6)
	var at_all: Array[Transform3D] = []
	for q in n:
		var u := (3.0 + 2.6 * float(q)) / way.length()
		var off := sin(u * PI) * sin(u * 7.0 + float(i)) * 2.4 + (0.7 if q % 2 == 0 else -0.7)
		var p := from + (to - from) * u + Vector3(-dir.y, 0.0, dir.x) * off
		p.y = PlaceMoments.ground(lv, p) - 0.04
		at_all.append(Transform3D(Basis(Vector3.UP, atan2(dir.x, dir.y)), p))
	many("prints%d" % i, at_all, Vector2(0.7, 0.7), 0.4, func(c: PoiCanvas) -> void:
		for q2 in 22:                      # an unshod hoof, open behind
			var a := -2.4 + 4.8 * float(q2) / 21.0
			for r: float in [2.6, 3.4]:
				c.fill("dark" if r < 3.0 else "soil", c.cx + roundi(sin(a) * r), c.gy, c.cz + roundi(cos(a) * r), c.cx + roundi(sin(a) * r), c.gy, c.cz + roundi(cos(a) * r)))


# ------------------------------------------------------------------ the key

func cut() -> int:
	return num("s1") + num("s2") + num("s3")


func people_up() -> bool:
	return PoiBodyStand.hour_in(hour(), 6.0, 20.0)


## It stands on its rise at dawn, when he has asked all three; and stays while he leads it.
func stands() -> bool:
	return num("gone") > 0 and num("heard") >= PARTS and ended() == 0 and (led or in_hours("dawn"))


func spots() -> Array:
	if ended() != 0:
		return []
	if num("gone") == 0:
		if cut() < PARTS:
			return [{"key": "cut", "at": hoof(), "text": word("cut")}, {"key": "look", "at": bench(), "text": word("look")}]
		return [{"key": "eye", "at": eye(), "text": word("eye")}] if held < 0.0 else []
	var out: Array = []
	if led:
		out.append({"key": "home", "at": foot_of_hill(), "text": word("home"), "reach": 2.5})
		return out
	if num("heard") < PARTS:
		if people_up():
			out.append({"key": "ask", "at": _ways[num("heard")] + _to_hill(_ways[num("heard")]) * 1.1, "text": word("ask")})
		if num("heard") == 0:
			out.append({"key": "bare", "at": eye(), "text": word("bare")})
	elif stands():
		out.append({"key": "call", "at": call_at(), "text": word("call" if num("named") == 0 else "again"), "reach": 3.0})
	else:
		out.append({"key": "bare", "at": eye(), "text": word("bare")})
	return out


func _to_hill(p: Vector3) -> Vector3:
	var d := foot_of_hill() - p
	d.y = 0.0
	return d.normalized()


func call_at() -> Vector3:
	var p := rise() + _to_hill(rise()) * 6.0
	return Vector3(p.x, PlaceMoments.ground(lv, p), p.z)


func use(key: String) -> void:
	match key:
		"look":
			show(word("bench_title"), word("clue%d" % cut()))
		"cut":
			if not in_hours():
				say("too_dark")
				return
			var rows: Array = []
			for q in 3:
				rows.append({"id": "c%d" % q, "text": word("line%d%d" % [cut(), q])})
			ask(word("cut_title"), word("cut_text"), rows + [{"id": "leave", "text": word("not_now")}])
		"eye":
			if not in_hours("night"):
				say("eye_by_day")
				return
			held = 0.0
			beat = 0
			sound("pe_gear_leather_1", eye())
			say("lies")
		"bare":
			say("bare_says" if num("heard") < PARTS else "wait_dawn")
		"ask":
			var a := _asked(num("heard"))
			put("heard", num("heard") + 1)
			sound("pe_babble_%d" % (3 + num("heard") * 4), _ways[num("heard") - 1], -6.0)
			_track(num("heard"))
			show(String(a["title"]), String(a["text"]))
		"call":
			if num("named") == 1:
				_come()
			else:
				_ask_name()
		"home":
			if flat(horse_at(), foot_of_hill()) < 16.0:
				end("home")
			else:
				say("not_there")


func _ask_name() -> void:
	var rows: Array = []
	var names: Array = tale_row().get("names", doc["names"])
	for q in names.size():
		rows.append({"id": "n%d" % q, "text": "\"%s!\"" % String(names[q])})
	rows.append({"id": "free", "text": word("free"), "hint": word("free_hint")})
	ask(word("name_title"), word("name_text"), rows + [{"id": "leave", "text": word("not_now")}])


func chose(id_c: String) -> void:
	if id_c == "free":
		sound("horse_neigh_1", horse_at(), 6.0, 0.55, 150.0)      # theme-lint: ok (this place's own beast)
		end("free")
	elif id_c.begins_with("n"):
		if int(id_c.right(1)) == int(rule("name_is")):
			put("named", 1)
			_come()
			return
		put("wrong", num("wrong") + 1)
		sound("horse_snort_1", horse_at(), 6.0, 0.55, 60.0)      # theme-lint: ok (this place's own beast)
		if num("wrong") >= 3:
			end("sulks")
		else:
			say("not_it" if num("wrong") == 1 else "not_it_2")
	elif id_c.begins_with("c"):
		var n := cut()
		pass_minutes(int(rule("cut_min")))
		sound("pe_tool_hoe_2", hoof(), 2.0)
		if int(id_c.right(1)) == int((tale_row().get("lines", doc["lines"]) as Array)[n]):
			put("s%d" % (n + 1), 1)
			sound("pe_tool_hoe_4", hoof(), 2.0)
			say("white%d" % (n + 1))
			if n + 1 == PARTS:
				ready()
		else:
			say("crooked")


# ------------------------------------------------------------------ what goes on by itself

func near(dt: float, p: Vector3) -> void:
	if held >= 0.0:
		_lie_still(dt, p)
	if ended() == 0:
		_tend_horse(dt, p)
	elif String(end_row()["id"]) == "free":     # in some dawns, for whoever is about
		var out := in_hours("dawn") and draw01("seen") < rule("seen_again")
		if out and not has_host():
			_put_horse(rise(), 0.0)
		elif not out and has_host():
			no_host("horse")      # theme-lint: ok (this place's own beast)


func has_host() -> bool:
	return not host_rows("horse").is_empty()      # theme-lint: ok (this place's own beast)


func _put_horse(at_p: Vector3, turn_y: float) -> void:
	horse = {"pos": at_p, "yaw": turn_y, "clip": "stand", "scale": TALL, "coat": int(rule("coat")), "tint": Color.WHITE * 1.5}
	host_of("horse", "horse", [horse], 420.0)      # theme-lint: ok (this place's own beast)


func horse_at() -> Vector3:
	return horse.get("pos", rise())


## He lies in the eye: whoever stirs lies in a hollow full of chalk, no more.
func _lie_still(dt: float, p: Vector3) -> void:
	if held > 1.0 and pace() > 0.4 or flat(p, eye()) > 2.2:      # (a breath to lie down in)
		held = -1.0
		say("stirred")
		return
	held += dt
	var n := int(held / rule("beat_s"))
	if n > beat:
		beat = n
		sound("drum_below", eye(), -4.0 + 3.0 * float(n), 0.6, 60.0)
		if n == 1:
			say("beat")
	if held >= rule("lies_s"):
		held = -1.0
		put("gone", maxi(day(), 1))
		sound("pl_quake_1", eye(), 4.0, 1.2, 80.0)
		pass_minutes(posmod(int(rule("wakes_h") * 60.0) - int(hour() * 60.0), 1440))
		again()
		show(word("green_title"), word("green"))


func _come() -> void:
	led = true
	beat = 0
	_went = 0.0
	_halt = 0.0
	_fast = 0.0
	_slow = 0.0
	sound("horse_nicker_1", horse_at(), 6.0, 0.55, 60.0)      # theme-lint: ok (this place's own beast)
	say("comes")


func _tend_horse(dt: float, p: Vector3) -> void:
	if not stands():
		if has_host():
			no_host("horse")      # theme-lint: ok (this place's own beast)
			horse = {}
		return
	if not has_host():
		_put_horse(rise(), atan2(_to_hill(rise()).x, _to_hill(rise()).z) + 1.3)
	if not _seen and flat(p, rise()) < 150.0:
		_seen = true
		sound("horse_neigh_2", rise(), 6.0, 0.5, 200.0)      # theme-lint: ok (this place's own beast)
		say("there")
	if not led:
		return
	var at_h := horse_at()
	var d := flat(p, at_h)
	if d > rule("loses_m"):
		_leave()
		return
	var gait := String(tale_row().get("gait", doc["gait"]))
	if gait == "run":                      # it was stolen at a gallop, and knows no other way of going with anybody
		_slow = _slow + dt if legs() < rule("runs_mps") else maxf(_slow - 2.0 * dt, 0.0)
		if _slow > rule("grazes_s") and flat(p, foot_of_hill()) > 12.0:
			_slow = -3.0
			_halt = 2.0
			sound("horse_snort_1", at_h, 4.0, 0.6, 60.0)      # theme-lint: ok (this place's own beast)
			say("grazes")
	else:
		_fast = _fast + dt if legs() > rule("fast_mps") else maxf(_fast - dt, 0.0)
		if _fast > rule("fast_s"):
			_leave()
			return
	if gait == "halts" and _halt <= 0.0 and _went > rule("halt_m") * float(beat + 1) and flat(p, foot_of_hill()) > 16.0:
		beat += 1
		_halt = rule("halt_s")
		sound("pl_breath_near_1", at_h, 4.0, 0.6, 40.0)
		say("halts")
	_halt = maxf(_halt - dt, 0.0)
	if _halt > 0.0 or d < rule("behind_m"):
		return
	var by := minf(rule("horse_mps") * dt, d - rule("behind_m"))      # theme-lint: ok (this place's own beast)
	var dir := Vector3(p.x - at_h.x, 0.0, p.z - at_h.z).normalized()
	var to := at_h + dir * by
	to.y = PlaceMoments.ground(lv, to)
	horse["pos"] = to
	horse["yaw"] = lerp_angle(float(horse["yaw"]), atan2(dir.x, dir.z), minf(dt * 4.0, 1.0))
	var was := int(_went / 3.2)
	_went += by
	if int(_went / 3.2) > was:
		sound("step_heavy_%d" % (1 + was % 2), to, 4.0, 0.6, 50.0)


## It turns round and goes back to its rise: he can say the name again.
func _leave() -> void:
	led = false
	beat = 0
	_put_horse(rise(), 0.0)
	sound("horse_snort_1", rise(), 4.0, 0.55, 90.0)      # theme-lint: ok (this place's own beast)
	say("leaves")
