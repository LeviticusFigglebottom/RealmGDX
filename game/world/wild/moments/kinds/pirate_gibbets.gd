extends PlaceMoment
## The pirate gibbets: before the water comes back (MOMENTS.md 17). Twice a day the sea draws back from the posts, and in the sand is the end of
## a chain. Each pull brings a fathom, and on it something worth more than all before; between two pulls the chain has to come to rest, or it
## runs back. From the first pull on the water is on its way: it is heard, then seen, then there. He takes what he has up the beach in time,
## or he loses it, and that tide with it.
## Kept: `got` the pulls of the tide he left with, `tide` the last window the water had him in. A chain half drawn slides back at a load.

const FATHOM := 0.62                      # how far up the sand each pull brings its end
const HALF := Vector2(8.0, 2.5)

var pulls := 0
var began := -1.0                         # when he first pulled, of this moment's time (-1: not yet)
var rest_at := 0.0                        # from when on the chain lies still
var _heard := 0                           # how much of the coming water has been told
var _drawn := -1
var _flood := -1.0                        # when the water had him
var _out := 9.0                           # where the edge of the water lies, before the body's middle
var _tug := false


func ready() -> void:
	pulls = 0
	began = -1.0
	_heard = 0
	_drawn = -1
	_flood = -1.0
	_out = _edge()
	thing("sea", over(0.0, 0.05, _out + HALF.y), yaw, HALF + Vector2(0.2, 0.3), 0.5, func(c: PoiCanvas) -> void:
		var sea := c.shade("water", 0)     # one shade: column by column it was striped like a mat
		for i in range(c.vi(-HALF.x), c.vi(HALF.x)):
			var e := int(c.h(i / 5, 2) * 3.0) + int(c.h(i, 3) * 2.0)
			c.fill_id(sea, i, c.gy, c.vk(-HALF.y) + e, i, c.gy, c.vk(HALF.y))
			c.fill("snow", i, c.gy, c.vk(-HALF.y) + e, i, c.gy, c.vk(-HALF.y) + e + int(c.h(i, 5) * 2.0)))
	_chain()


## The end of the chain in the sand, and the place he pulls from.
func end_at() -> Vector3:
	return at(0.2, 6.1)


func dry() -> Vector3:                    # up the beach, out of the water's reach
	return at(2.7, -4.4)


## Which low water this is: two a day, 0 for none.
func window() -> int:
	for q in 2:
		if in_hours(["by_day", "by_night"][q]):
			var late := q == 1 and hour() < 12.0        # past midnight it is still the last day's
			return (day() - int(late)) * 2 + q + 1
	return 0


func low() -> bool:
	return began >= 0.0 or window() != 0 and window() != num("tide")


## How long the water takes today, from the first pull: no two tides are alike, and he has to hear it.
func comes_s() -> float:
	return rule("comes_s") + rule("comes_more_s") * draw01("tide%d" % window())


func rests() -> bool:
	return time >= rest_at


func spots() -> Array:
	if ended() != 0 or _flood >= 0.0:
		return []
	if not low():
		return [{"key": "look", "at": end_at(), "text": word("look")}]
	var out: Array = [{"key": "pull", "at": end_at(), "text": word("pull" if pulls == 0 else "pull_on")}]
	if pulls > 0:
		out.append({"key": "away", "at": dry(), "text": word("away"), "reach": 2.2})
	return out


func use(key: String) -> void:
	match key:
		"look":
			sound("water_splash_1", end_at(), -6.0)
			say("high" if window() == 0 else "had")
		"away":
			_leave()
		"pull":
			if began < 0.0:
				began = time
				_heard = 0
			elif not rests():
				pulls = maxi(pulls - 1, 0)
				rest_at = time + rule("rest_s")
				sound("pl_chain_2", end_at(), 2.0, 0.8)
				say("runs")
				_chain()
				return
			pulls += 1
			rest_at = time + rule("rest_s")
			_tug = pulls in (tale_row().get("tugs", []) as Array)
			if _tug:
				rest_at += rule("rest_s")
			sound("pl_chain_1", end_at(), 2.0)
			sound("hand_strain_1", end_at(), -6.0)
			_chain()
			if pulls >= 7:
				_leave()
			else:
				tell(word("p%d" % pulls) + (" " + word("tug") if _tug else ""))


## Up the beach with what he has: each thing is worth twice the one before.
func _leave() -> void:
	put("got", pulls)
	put("tide", window())
	give({"pay_cp": (1 << mini(pulls, 6)) - 1})
	began = -1.0
	end("all" if pulls >= 7 else ("most" if pulls >= 4 else "some"), {"n": str((1 << mini(pulls, 6)) - 1)})


## What lies on the sand: the links he has drawn, and what hangs in them. For good, as long as he got it.
func _chain() -> void:
	var n := num("got") if ended() != 0 else pulls
	if n == _drawn:
		return
	_drawn = n
	gone("chain")
	if ended() == 0 and num("got") == 0 or n > 0:
		var long := 0.35 + FATHOM * float(n)
		thing("chain", _lie(n), yaw, Vector2(0.6, long * 0.5 + 0.7), 0.7, _draw_links.bind(n, long), false, n)


static func _draw_links(c: PoiCanvas, n: int, long: float) -> void:
	var from := c.vk(long * 0.5)
	for q in c.vn(long):
		if q % 3 != 2:
			var i := c.cx + roundi(sin(float(q) * 0.35) * 1.6)
			c.fill("rust" if q / 3 % 2 == 0 else "iron", i - 1, c.gy, from - q, i, c.gy, from - q)      # theme-lint: ok (a palette role, or this place's own names)
	c.ring("rust", c.cx, from, 3.0, 1.6, c.gy, c.gy)      # its end: a ring to take hold of, half out of the sand
	c.fill("bone", c.cx - 1, c.gy, from + 2, c.cx + 1, c.gy + 2, from + 2)
	for q in n:
		var k := from - c.vn(0.35 + FATHOM * (float(q) + 0.6))
		match q:
			0:
				c.ring("iron", c.cx + 3, k, 1.8, 0.8, c.gy, c.gy)      # theme-lint: ok (a palette role, or this place's own names)
			1:
				c.fill("hide", c.cx - 3, c.gy, k, c.cx - 2, c.gy + 2, k + 1)
			2:
				c.fill("cloth", c.cx + 2, c.gy, k, c.cx + 3, c.gy + 1, k + 1)
			3:
				c.fill("iron", c.cx - 4, c.gy, k, c.cx - 2, c.gy, k)      # theme-lint: ok (a palette role, or this place's own names)
			4:
				c.fill("plank", c.cx + 2, c.gy, k - 1, c.cx + 4, c.gy + 1, k + 1)
			5:
				c.fill("gold", c.cx - 3, c.gy, k, c.cx - 2, c.gy, k)      # theme-lint: ok (a palette role, or this place's own names)
			6:
				c.fill("iron", c.cx - 3, c.gy, k - 1, c.cx + 3, c.gy + 2, k + 1)      # theme-lint: ok (a palette role, or this place's own names)


func _lie(n: int) -> Vector3:
	return at(0.2, 6.1 - (0.35 + FATHOM * float(n)) * 0.5)


## Where the water's edge lies now: at the posts' feet, far out, or on its way back.
func _edge() -> float:
	if began >= 0.0:
		var k := clampf((time - began) / comes_s(), 0.0, 1.0)
		return lerpf(11.5, 4.2, smoothstep(0.35, 1.0, k))
	return 11.5 if low() and ended() == 0 or window() != 0 else 2.6


func near(dt: float, p: Vector3) -> void:
	_out = move_toward(_out, _edge(), dt * 1.6)
	var sea := get_thing("sea")
	if sea != null:
		var up := 0.0
		if _flood >= 0.0:                  # it goes over him, to the neck, and draws off
			up = sin(clampf((time - _flood) / 3.0, 0.0, 1.0) * PI) * 1.25
			if time - _flood > 3.0:
				_flood = -1.0
		sea.global_position = over(0.0 if _flood < 0.0 else 2.0, 0.05 + up + 0.03 * sin(time * 1.4), _out + HALF.y - (2.5 if _flood >= 0.0 else 0.0))
	var ch := get_thing("chain")
	if ch != null and began >= 0.0:        # it runs and jerks until it lies still: one sees when to pull
		var run := clampf((rest_at - time) / rule("rest_s"), 0.0, 1.0)
		ch.global_position = _lie(_drawn) + Vector3(sin(time * 31.0) * 0.05 * run, 0.0, cos(time * 23.0) * 0.07 * run)
	if began < 0.0:
		return
	var left := comes_s() - (time - began)
	if _heard == 0 and left < comes_s() * 0.5:
		_heard = 1
		sound("tide_turn", over(0.0, 0.0, 14.0), 4.0, 1.0, 60.0)
		say("turns")
	elif _heard == 1 and left < 6.0:
		_heard = 2
		sound("tide_rise", over(2.0, 0.0, 10.0), 6.0, 1.15, 60.0)
		say("runs_in")
	elif _heard == 2 and left < 2.5:
		_heard = 3
		sound("pe_step_water_common_1", end_at(), 4.0)
		say("ankles")
	if left > 0.0:
		return
	var there := flat(p, end_at()) < 4.5
	put("tide", window())
	began = -1.0
	if there:
		_flood = time
		sound("water_submerge_1", end_at(), 4.0)
		sound("cough", p, 0.0)
		say("caught" if pulls > 0 else "caught_empty")
		give({"hurt": 0.1, "pay_cp": ((1 << mini(pulls, 6)) - 1) / 2})      # half of what hung there he held on to
	else:
		say("gone")
	pulls = 0
	_chain()
