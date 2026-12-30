extends PlaceMoment
## The salt pans: one star too many (MOMENTS.md 12). On a clear, still night each pan holds the sky; one of them holds a star that is not
## above. He counts from pan to pan, and reaches in. Wind blurs them, cloud empties them. In one tale the star goes on into the next pan when
## he reaches for it (`hops`), in one it comes out in his hand and is missing overhead (`held`), and he may give it back.
## The water with the stars is this moment's own: sheets laid where the body's pans lie low, wherever its seed has put them.

const GLOW := "white_hand"
const HALF := Vector2(1.1, 0.8)

var _pans: PackedVector3Array = []
var _shown := -1                          # what the sheets were last drawn for: 0 nothing, 1 the sky, 2 blurred
var _stir := -1.0                         # until when they shiver, after a wrong reach
var _next := 0.0
var _clear := false                       # the sky and the air, as they were a fifth of a second ago: asked every frame it is dear
var _still := false
var _asked := -1.0


## The light of a white hand: it goes out when nobody tends it any more (a load, another thing in his hands).
class HandGlow extends OmniLight3D:
	var left := 1.0
	func _process(dt: float) -> void:
		left -= dt
		if left <= 0.0:
			queue_free()


func ready() -> void:
	_shown = -1
	if _pans.is_empty():
		_pans = _find()
	if ended() != 0 and String(end_row()["id"]) == "white" and day() < num("end_day") + int(rule("glow_days")) and pm.carried.is_empty():
		pm.carried = {"what": GLOW, "kind": kind, "until": num("end_day") + int(rule("glow_days")), "color": pm.colour(self, "crystal")}


## Low flat places with a bank round them, at least three metres from one another: the body's pans, asked of its own floor.
func _find() -> PackedVector3Array:
	var y := {}
	for i in range(-29, 30):
		for k in range(-23, 9):
			y[Vector2i(i, k)] = at(float(i) * 0.5, float(k) * 0.5).y
	var out: PackedVector3Array = []
	for tries: float in [0.05, 0.17, 0.4, 9.0]:          # (a heap of salt in it, or a land that slopes: then less even will do)
		for k in range(-20, 6):
			for i in range(-26, 27):
				var lo := INF
				var hi := -INF
				for dk in range(-1, 2):
					for di in range(-2, 3):
						var h: float = y[Vector2i(i + di, k + dk)]
						lo = minf(lo, h)
						hi = maxf(hi, h)
				if hi - lo > tries or tries < 1.0 and _banks(y, Vector2i(i, k), hi) < 4:
					continue
				var p := over(float(i) * 0.5, hi - floor_y - 0.09, float(k) * 0.5)
				var free := true
				for o in out:
					free = free and flat(o, p) > rule("apart_m")
				if free:
					out.append(p)
					if out.size() >= int(rule("pans")):
						return out
	return out


## On how many of its four sides a bank stands within a pan's breadth.
static func _banks(y: Dictionary, q: Vector2i, h: float) -> int:
	var n := 0
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		for s in range(2, 16):
			var o: float = y.get(q + d * s, -INF)
			if o == -INF:
				break
			if o > h + 0.1 and o < h + 0.6:
				n += 1
				break
	return n


## Where the star is now: it has gone on by as many pans as it was reached for.
func star_pan() -> int:
	if _pans.is_empty():
		return 0
	return (int(draw01("star", false) * float(_pans.size())) + num("hops")) % _pans.size()


func is_night() -> bool:
	return in_hours()


func clear_sky() -> bool:
	_ask_air()
	return _clear


func still_air() -> bool:
	_ask_air()
	return _still


func _ask_air() -> void:
	if _asked >= 0.0 and time - _asked < 0.2:
		return
	_asked = time
	_clear = String(sky()["state"]) in ["clear", "heatwave"]
	_still = float(wind()["mps"]) <= rule("still_mps")


func mirrors() -> bool:
	return is_night() and clear_sky() and still_air()


## The one star that burns in the pan now (gone when he holds it).
func star_burns() -> bool:
	return mirrors() and num("held") == 0


func spots() -> Array:
	if ended() != 0:
		return []
	var out: Array = []
	for i in _pans.size():
		var seen := num("seen") - 1 == i and mirrors() and num("held") == 0
		out.append({"key": ("reach%d" if seen else "look%d") % i, "at": _pans[i], "reach": 1.6,
			"text": word("reach") if seen else word("look" if num("held") == 0 else "look_held")})
	return out


func use(key: String) -> void:
	var i := int(key.right(1))
	if not mirrors():
		say("day" if not is_night() else ("cloud" if not clear_sky() else "wind"))
		return
	if num("held") == 1:
		if i == star_pan():
			ask(word("held_title"), word("held_text"), [{"id": "keep", "text": word("keep")}, {"id": "back", "text": word("back")}])
		else:
			say("not_here")
		return
	if key.begins_with("look"):
		put("seen", i + 1)
		var n := 7 + int(draw01("count%d" % i) * 9.0)
		sound("pl_crystal_chime_1" if i == star_pan() else "pl_drip_1", _pans[i], -6.0)
		say("odd" if i == star_pan() else "even", {"n": _count(n), "more": _count(n + 1)})
		return
	put("seen", 0)
	if i != star_pan():
		_stir = time + 5.0
		sound("pe_step_water_light_1", _pans[i])
		say("picture")
		give({"hurt": 0.01})
		return
	if num("hops") < int(rule("hops")):
		put("hops", num("hops") + 1)
		sound("pl_glass_ping_1", _pans[star_pan()], 0.0, 1.2)
		say("hop")
		_shown = -1
		return
	if int(rule("holds")) == 1:
		put("held", 1)
		sound("glow_wakes_1", _pans[i])
		say("out")
		_shown = -1
		return
	sound("pl_fey_bells_1", _pans[i])
	end("white")


func chose(id_c: String) -> void:
	sound("pl_fey_bells_1", _pans[star_pan()])
	end("white" if id_c == "keep" else "back")


func _count(n: int) -> String:
	return String((doc["counts"] as Array)[clampi(n - 7, 0, 9)])


func near(_dt: float, p: Vector3) -> void:
	var now := 0
	if mirrors() and time > _stir:
		now = 1
	elif is_night() and clear_sky():
		now = 2
	if now != _shown:
		_shown = now
		_sheets(now)
	if ended() != 0:                       # the pan that never quite dries
		if is_night():
			lamp("star", _pans[star_pan()] + Vector3(0.0, 0.35, 0.0), "crystal", 0.9 + 0.15 * sin(time * 1.3), 2.4)
		else:
			gone("star")
		return
	if star_burns() and now == 1:          # it is not still, as the others are: it opens and shuts, slowly
		lamp("star", _pans[star_pan()] + Vector3(0.0, 0.3, 0.0), "crystal", 0.7 + 0.5 * sin(time * 1.7), 1.7)
		if time > _next and flat(p, _pans[star_pan()]) < 22.0:
			_next = time + 9.0
			sound("pl_glass_ping_2", _pans[star_pan()], -8.0, 1.4, 22.0)
	else:
		gone("star")


## The night's water: dark, with the stars in it (or their smear, when the air goes over it).
func _sheets(how: int) -> void:
	for i in _pans.size():
		if how == 0 and not (ended() != 0 and i == star_pan()):
			gone("sheet%d" % i)
			continue
		var odd := i == star_pan() and num("held") == 0 and how != 2
		thing("sheet%d" % i, _pans[i], yaw, HALF + Vector2(0.3, 0.3), 0.5, func(c: PoiCanvas) -> void:
			for k in range(c.vk(-HALF.y), c.vk(HALF.y) + 1):
				for q in range(c.vi(-HALF.x), c.vi(HALF.x) + 1):
					var e := Vector2(float(q - c.cx) / c.vn(HALF.x), float(k - c.cz) / c.vn(HALF.y)).length()
					if e < 0.9 + 0.12 * c.h(q, k, 3):
						c.fill("water", q, c.gy, k, q, c.gy, k)
						if how > 0 and e < 0.8 and c.h(q, k, 11) < 0.035:
							c.fill("lamp", q - int(how == 2), c.gy, k, q + int(how == 2), c.gy, k)
			if odd:
				c.fill("crystal", c.cx - 1, c.gy, c.cz - 1, c.cx, c.gy + 1, c.cz), false, how * 2 + int(odd) + 1)


## His hand shines by night for some days, wherever he goes (PlaceMoments.tick calls it for what is carried).
static func carry(p_pm: PlaceMoments, p_lv: Node, _dt: float) -> void:
	var b := p_pm.carried
	if ValleyPlaces.today(p_lv) >= int(b["until"]):
		p_pm.carried = {}
		return
	var a := p_lv.get(&"player_actor") as Node3D
	var l := a.get_node_or_null(^"WhiteHand") as HandGlow
	if l == null:
		l = HandGlow.new()
		l.name = "WhiteHand"
		l.light_color = b["color"]
		l.shadow_enabled = false
		l.omni_range = 7.0
		a.add_child(l)
		l.position = Vector3(0.3, 0.95, -0.25)
	l.left = 1.0
	l.light_energy = 0.9 * ValleyPlaces.darkness(ValleyPlaces.hour(p_lv))
