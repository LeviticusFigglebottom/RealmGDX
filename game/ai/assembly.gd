class_name Assembly
extends RefCounted
## People where something is decided: a council, a court, a market's ring. Who has the floor, and what everybody else does
## with hands and eyes meanwhile. The places are the hall's (docs/prod/settle/FORMS.md, "The floor where something is
## decided"): speakers, judge, hearers, keeper, and in a court the accused, a witness, a clerk, the watch.
##
##   var a := Assembly.new("council", seed)
##   a.seat("aldith", "speaker", at, yaw, {lean = 0.7})      # lean: how he takes the matter, -1 against .. 1 for
##   a.tick(dt)                                              # left alone, the floor goes round the speakers by itself
##   a.floor_to("aldith", 6.0, 0.8)                          # or whoever runs the matter says who speaks, and how hotly
##   a.call_for("vote" | "verdict" | "oath" | "hush", 5.0, "aldith", "guilty" | "fined" | "free")
##   a.stand("aldith")                                       # {pos, yaw, speed, sit, gone}: people get up, step forward, walk out
##   a.pose("aldith", pose, look, rig, sitting)              # over a finished pose, before it is set
##   a.seat("player", "player", at, yaw); a.move("player", at)      # all eyes are his while he has the floor
##
## Looks only: it decides nothing, and what is decided it is told. The same seed and calls give the same movements.

const D := PI / 180.0
const EASE_S := 0.5
const TURN_S := [5.0, 11.0]        # how long one speaks when nobody says
const GAP_S := [0.8, 2.2]          # and the breath between two
const NECK := 62.0                 # a head turns this far, degrees
const WALK := 1.05                 # m/s over the floor
const RISE_S := 0.7                # from the seat to the feet
const HOT := 0.6                   # from here on he goes up to the other, and somebody holds him back
const SINK_S := 1.6                # a hard judgement takes this long to reach the knees
const LED_S := 7.0                 # and then he is led away
## What a speaker's hands do, as IdleManners' habits. `hot`: only when it grows loud; `cool`: only when it does not.
const SPEAK := {
	&"open": {both = [Vector3(2.6, 1.6, 4.8), Vector3(0.7, -1.0, 0.0)], flat = true},
	&"lay_out": {r = [Vector3(-2.2, 1.0, 5.2), Vector3(-0.7, -1.0, 0.0)], stroke = Vector3(0.9, 0.0, 0.3), rate = 2.2, cool = true},
	&"belt_and_hand": {l = [Vector3(2.7, -1.5, 2.3), Vector3(1.0, 0.2, -0.9)], r = [Vector3(-1.6, 1.2, 4.9), Vector3(-0.8, -1.0, 0.0)], stroke = Vector3(0.3, 0.5, 0.0), rate = 3.6, soft = true},
	&"count_off": {l = [Vector3(1.0, 2.0, 4.3), Vector3(1.0, -0.8, 0.0)], r = [Vector3(-0.7, 2.5, 4.4), Vector3(-1.0, -0.8, 0.0)], stroke = Vector3(0.4, 0.15, 0.0), rate = 4.0, cool = true, soft = true},
	&"to_heart": {r = [Vector3(-0.5, 2.2, 3.3), Vector3(-1.0, -0.7, 0.9), Vector3(0, 0, 1), 0.6], trunk = Vector3(3, 0, 0), flat = true},
	&"point_down": {r = [Vector3(-1.4, 0.9, 5.3), Vector3(-0.8, -1.0, 0.0)], stroke = Vector3(0.0, 0.7, 0.0), rate = 5.5, trunk = Vector3(4, 0, 0), soft = true},
	&"palm_out": {r = [Vector3(-3.0, 3.6, 5.0), Vector3(-0.6, -1.0, 0.0), Vector3(0, 0, -1)], flat = true},
	&"fist": {r = [Vector3(-1.0, 1.9, 4.6), Vector3(-1.0, -0.9, 0.0)], l = [Vector3(0.6, 0.9, 4.4), Vector3(1.0, -0.8, 0.0)], stroke = Vector3(0.0, 0.8, 0.0), rate = 7.0, trunk = Vector3(7, 0, 0), soft = true, hot = true},
	&"sweep": {r = [Vector3(-4.4, 2.6, 4.2), Vector3(-0.8, -1.0, 0.0)], stroke = Vector3(1.5, 0.3, 0.0), rate = 2.6, trunk = Vector3(3, -8, 0), soft = true, hot = true},
	&"both_up": {both = [Vector3(3.2, 5.0, 4.6), Vector3(1.0, -0.7, 0.0)], trunk = Vector3(-3, 0, 0), flat = true, hot = true},
}
## What a listener does: `for` and `against` go to those who lean that way, the rest to anybody.
const LISTEN := {
	&"plain": {},
	&"clasped": {both = [Vector3(1.0, -1.5, 3.1), Vector3(1.0, -0.6, -0.2)], soft = true},
	&"folded": {r = [Vector3(1.1, 2.2, 3.1), Vector3(-1.0, -0.7, 0.2)], l = [Vector3(-0.8, 1.6, 3.7), Vector3(1.0, -0.8, 0.2)], soft = true},
	&"chin": {r = [Vector3(-0.7, 4.1, 3.6), Vector3(-0.6, -1.0, 0.2)], l = [Vector3(-1.4, 1.0, 3.2), Vector3(1.0, -0.8, 0.1)], head = Vector3(6, 0, 3), soft = true},
	&"belt": {both = [Vector3(2.7, -1.5, 2.3), Vector3(1.0, 0.2, -0.9)], soft = true},
	&"one_belt": {l = [Vector3(2.7, -1.5, 2.3), Vector3(1.0, 0.2, -0.9)], soft = true},
	&"lean_in": {trunk = Vector3(7, 0, 0), head = Vector3(-4, 0, 6)},
	&"nod": {nod = 7.0, side = 1},
	&"hear": {r = [Vector3(-0.6, 1.2, 4.6), Vector3(-0.8, -1.0, 0.0)], nod = 4.0, side = 1, soft = true},
	&"shake": {shake = 13.0, side = -1},
	&"turn_off": {head = Vector3(8, 0, -6), trunk = Vector3(-3, 0, 0), r = [Vector3(1.1, 2.2, 3.1), Vector3(-1.0, -0.7, 0.2)], l = [Vector3(-0.8, 1.6, 3.7), Vector3(1.0, -0.8, 0.2)], soft = true, side = -1},
	&"whisper": {r = [Vector3(0.4, 5.0, 3.9), Vector3(-1.0, -0.6, 0.1)], trunk = Vector3(2, 0, 0), beside = true, soft = true},
}
const AYE := {r = [Vector3(-6.2, 12.0, 1.2), Vector3(-1.0, 0.1, 0.2), Vector3(0, 0, -1)], head = Vector3(-3, 0, 4), flat = true, ease = 1.0}      # over the hats: that is what the back row counts
const NAY := {r = [Vector3(1.1, 2.2, 3.1), Vector3(-1.0, -0.7, 0.2)], l = [Vector3(-0.8, 1.6, 3.7), Vector3(1.0, -0.8, 0.2)], shake = 9.0, soft = true}
const OATH := {r = [Vector3(-4.4, 5.0, 3.8), Vector3(-0.5, -1.0, 0.0), Vector3(0, 0, -1)], l = [Vector3(0.5, 2.2, 3.3), Vector3(1.0, -0.7, 0.9), Vector3(0, 0, 1), 0.6], trunk = Vector3(-2, 0, 0), flat = true}
const KNOCK := {r = [Vector3(-1.3, 1.6, 5.0), Vector3(-0.9, -1.0, 0.0)], stroke = Vector3(0.0, 1.3, 0.0), rate = 9.0, soft = true}
const HOLD_STILL := {r = [Vector3(-3.0, 3.9, 5.0), Vector3(-0.6, -1.0, 0.0), Vector3(0, 0, -1)], flat = true}
const POINT := {r = [Vector3(-1.5, 3.3, 7.3), Vector3(-0.7, -1.0, 0.0)], trunk = Vector3(7, 0, 0), stroke = Vector3(0.0, 0.35, 0.0), rate = 6.0, soft = true}
const HOLD_BACK := {r = [Vector3(-6.3, 2.6, 2.6), Vector3(-0.3, -1.0, -0.4)], trunk = Vector3(0, -8, 0), soft = true}      # a hand round the arm of the one beside him
const HOLD_BACK_L := {l = [Vector3(6.3, 2.6, 2.6), Vector3(0.3, -1.0, -0.4)], trunk = Vector3(0, 8, 0), soft = true}
const TAKE_ARMS := {both = [Vector3(2.1, 3.1, 6.2), Vector3(0.8, -1.0, 0.0)], head = Vector3(5, 0, 5), trunk = Vector3(7, 0, 0), soft = true}      # who has him back
const HOLD_ARMS := {both = [Vector3(3.4, 2.0, 6.2), Vector3(0.9, -0.8, 0.0)], head = Vector3(5, 0, -5), trunk = Vector3(5, 0, 0), soft = true}      # and the other: hands outside and under those
const PAY := {r = [Vector3(-1.0, 0.4, 6.4), Vector3(-0.8, -1.0, 0.0)], trunk = Vector3(6, 0, 0), head = Vector3(12, 0, 0), soft = true}      # the coins on the table
const RISE_M := 0.42               # who gets up from a seat stands before it, not in it
const SQUAT_M := -0.1              # who sits on the ground has the seat a little behind the middle of the mat, the crossed legs before it
const PART_M := 0.95               # the two halves of a crowd draw this far apart, each
const HIDE_FACE := {both = [Vector3(1.0, 5.2, 3.6), Vector3(1.0, -0.9, 0.2)], head = Vector3(22, 0, 0), trunk = Vector3(9, 0, 0)}
const RELIEF := {r = [Vector3(-0.5, 2.2, 3.3), Vector3(-1.0, -0.7, 0.9), Vector3(0, 0, 1), 0.6], head = Vector3(-14, 0, 0), trunk = Vector3(-3, 0, 0), flat = true}
const BOUND := {both = [Vector3(0.6, -1.4, 3.3), Vector3(1.0, -0.5, -0.2)], head = Vector3(15, 0, 0), trunk = Vector3(5, 0, 0), soft = true}

var kind := "council"
var seed_val := 1
var t := 0.0
var seats := {}                    # id -> {place, pos, yaw, lean, n, late}
## What goes on: {what: speak | rest | vote | verdict | oath | hush, who: id, from, until, heat 0..1}
var now := {"what": "rest", "who": "", "from": 0.0, "until": 1.5, "heat": 0.0}
var _turn := 0
var _hands := 0.0                  # so long a hush waits for raised hands before the head rises
var _before := ""                  # who spoke before the one who speaks now
var mid := Vector3(0, 0, 0.1)      # the clear floor, and the way out of the hall
var way_out := Vector3(0, 0, 7.0)
var way_led := Vector3(-4.6, 0, 1.45)      # where the condemned are led off: past the crowd, along the rail
var rail_at := INF                 # how far down the hall the crowd's rail is, from `mid`; INF: none


func _init(p_kind := "council", p_seed := 1) -> void:
	kind = p_kind
	seed_val = p_seed


## `more`: {lean, sit: &"" | &"sit" | &"sit_cross" (how he sits at his place), staff: he has one in his hand}.
func seat(id: String, place: String, at: Vector3, yaw: float, more := {}) -> void:
	var n := seats.size()
	seats[id] = {"place": place, "pos": at, "yaw": yaw, "home": at, "face": yaw, "lean": float(more.get("lean", FigureFaces.roll(seed_val + n * 131, 811) * 2.0 - 1.0)), "n": seed_val * 31 + n * 977,
		"late": 0.15 + 0.75 * FigureFaces.roll(seed_val + n * 131, 812), "sit": StringName(more.get("sit", &"")), "rise": more.get("rise", Vector3(0, 0, RISE_M)), "staff": bool(more.get("staff", false)), "up": 0.0, "speed": 0.0, "off": false, "gone": false, "sunk": 0.0}


## Everybody at the places of AssemblyFloor, turned and put at `at`: ids[place] = the ids for that place, in its order.
func fill(floor_plan: Dictionary, ids: Dictionary, at := Transform3D.IDENTITY) -> void:
	mid = at * (floor_plan["mid"] as Vector3)
	way_out = at * (floor_plan["out"] as Vector3)
	way_led = at * (floor_plan.get("led", floor_plan["out"]) as Vector3)
	rail_at = AssemblyFloor.RAIL_Z - (floor_plan["mid"] as Vector3).z if floor_plan.get("rail", false) else INF
	var used := {}
	for r: Dictionary in floor_plan["rows"]:
		var k := int(used.get(r.place, 0))
		var them: Array = ids.get(r.place, [])
		if k < them.size():
			var n := seats.size()
			seat(String(them[k]), r.place, at * (r.pos as Vector3), at.basis.get_euler().y + float(r.yaw), {"sit": r.sit, "rise": r.get("rise", Vector3(0, 0, RISE_M)), "staff": r.place == "judge",
				"lean": float(r.side) * lerpf(0.25, 0.95, FigureFaces.roll(seed_val + n * 131, 817))})
		used[r.place] = k + 1


## Somebody who goes where he likes (the player): where he is now.
func move(id: String, to: Vector3, yaw := INF) -> void:
	if seats.has(id):
		seats[id]["pos"] = to
		if yaw != INF:
			seats[id]["yaw"] = yaw


func leave(id: String) -> void:
	seats.erase(id)
	if now.who == id:
		_begin("rest", "", 1.0, 0.0)


func _begin(what: String, who: String, secs: float, heat: float, outcome := "") -> void:
	if now.what == "speak" and now.who != who:
		_before = String(now.who)
	_hands = 0.0
	if what == "hush":
		for id: String in seats:
			if seats[id].get("does", {}) == AYE:
				_hands = 1.7
	now = {"what": what, "who": who, "from": t, "until": t + secs, "heat": clampf(heat, 0.0, 1.0), "outcome": outcome}


## `at`: whom he speaks to when it grows hot; without it the one who spoke before him.
func floor_to(id: String, secs: float, heat := 0.3, at := "") -> void:
	_begin("speak", id, secs, heat)
	if at != "":
		_before = at


## `who`: the one who swears or is judged; a vote and a hush need nobody.
func call_for(what: String, secs: float, who := "", outcome := "") -> void:
	_begin(what, who, secs, 0.0, outcome)


func tick(dt: float) -> void:
	t += dt
	_go(dt)
	if t < float(now.until):
		return
	if now.what != "rest":
		_begin("rest", "", lerpf(GAP_S[0], GAP_S[1], FigureFaces.roll(seed_val + _turn, 813)), 0.0)
		return
	var able: Array = seats.keys().filter(func(id: String) -> bool: return seats[id].place == "speaker")
	if able.is_empty():
		_begin("rest", "", 4.0, 0.0)
		return
	_turn += 1
	var next := String(able[(int(FigureFaces.roll(seed_val + _turn, 814) * 0.999 * float(maxi(1, able.size() - 1))) + 1 + able.find(_last)) % able.size()])
	_last = next
	_begin("speak", next, lerpf(TURN_S[0], TURN_S[1], FigureFaces.roll(seed_val + _turn, 815)), FigureFaces.roll(seed_val + _turn, 816))


var _last := ""


# ---------- getting up, stepping forward, walking out ----------

## Where `id` is at this moment and how: {pos, yaw, speed, sit, gone}. Whoever draws him puts him there and lets the feet walk.
func stand(id: String) -> Dictionary:
	var s: Dictionary = seats[id]
	var at: Vector3 = s.pos
	if s.sit == &"sit" and not s.off:      # up on his feet before the seat, and back over it as he sits down
		at += _rise(s) * smoothstep(0.0, 1.0, float(s.up) / RISE_S)
	elif s.sit == &"sit_cross" and s.get("down", true):
		at += Basis(Vector3.UP, float(s.face)) * Vector3(0, 0, SQUAT_M) * (1.0 - smoothstep(0.0, 1.0, float(s.up) / RISE_S)) + Vector3(0, 0.03, 0)
	return {"pos": at, "yaw": s.yaw, "speed": s.speed, "sit": s.sit if s.get("down", true) else &"", "gone": s.gone}


## From the seat to where he stands before it.
static func _rise(s: Dictionary) -> Vector3:
	return Basis(Vector3.UP, float(s.face)) * (s.rise as Vector3)


## Down the hall, from the head to the way in.
func _down() -> Vector3:
	var v := way_out - mid
	v.y = 0.0
	return v.normalized()


## Whose the judged one is: of those on his side the one nearest to where the crowd opens; "" when nobody came for him.
func kin() -> String:
	var best := ""
	var least := INF
	for id: String in seats:
		var s: Dictionary = seats[id]
		if s.place == "hearer" and float(s.lean) < 0.0:
			var d := (s.home as Vector3).distance_to(mid)
			if d < least:
				least = d
				best = id
	return best


## Where the freed one's kin comes to meet them: where the rail is open, on their own side of the player's place; without a
## rail before their own.
const MEET_M := 0.8
func _meeting(own: String) -> Vector3:
	var home: Vector3 = seats[own].home
	if rail_at == INF:
		return home
	var ax := _down()
	var lat := (home - mid) - ax * (home - mid).dot(ax)
	lat.y = 0.0
	return Vector3(mid.x, home.y, mid.z) + ax * (rail_at + 0.35) + lat.normalized() * 0.64


## The one who holds back the hot one: the nearest at his side, from 2.2 s on; "" while it is quiet.
func holder() -> String:
	if now.what != "speak" or float(now.heat) <= HOT or t - float(now.from) < 2.2 or not seats.has(now.who):
		return ""
	var home: Vector3 = seats[now.who].home
	var best := ""
	var near := 2.6
	for id: String in seats:
		var d := (seats[id].home as Vector3).distance_to(home) + (0.0 if seats[id].place == "speaker" else 1.0)      # who sits by him, before who stands behind
		if id != now.who and id != _before and seats[id].place in ["speaker", "hearer"] and d < near:
			near = d
			best = id
	return best


## Against what was decided: he does not stay to hear the rest. The nearest to the way out of those who mind the most.
func leaver() -> String:
	if now.what != "verdict" or now.outcome == "":
		return ""
	var best := ""
	var least := INF
	for id: String in seats:
		var s: Dictionary = seats[id]
		var minds := float(s.lean) * (-1.0 if now.outcome == "free" else 1.0)
		if s.place == "hearer" and minds < -0.2:
			var d := (s.home as Vector3).distance_to(way_out) + minds
			if d < least:
				least = d
				best = id
	return best


## Where he wants to be: {pos, yaw} (yaw INF: his own), {} for his own place; "up": he stands though he has a seat.
func _wants(id: String, s: Dictionary) -> Dictionary:
	var u := t - float(now.from)
	var home: Vector3 = s.home
	match String(now.what):
		"speak":
			if now.who == id and s.place in ["speaker", "witness", "wronged"]:
				var to := home.lerp(mid, 0.45)
				var face := atan2(mid.x - home.x, mid.z - home.z)
				var ax := _down()
				var spot := to
				if s.place == "speaker" and kind == "council":      # by the fire on his own side, half turned to the ring: the head stays in sight
					var off0 := (home - mid) * Vector3(1, 0, 1)
					var along0 := off0.dot(ax)
					var lat := off0 - ax * along0
					lat = lat.normalized() if lat.length() > 0.2 else ax.cross(Vector3.UP)
					to = mid + (lat * 0.95 + ax * clampf(along0 / 2.5, -0.2, 0.7)).normalized() * 1.05
					spot = to
					var over := mid - lat * 2.0 - ax * 1.0 - to
					face = atan2(over.x, over.z)
				if float(now.heat) > HOT and seats.has(_before) and _before != id:
					var him: Vector3 = seats[_before].home
					var way := him - home
					way.y = 0.0
					to = home + way.limit_length(maxf(0.0, minf(1.7, way.length() - 1.5)))
					if kind == "council":              # across the fire from him: never between the head and everybody else
						to = mid + (spot - mid) * 0.8
						way = him - to
					face = atan2(way.x, way.z)
				to.y = home.y
				return {"up": true, "pos": to, "yaw": face}
			if holder() == id:
				var hot: Dictionary = seats[now.who]
				var goal := _wants(String(now.who), hot)
				var y := float(goal.yaw)
				var beside := Basis(Vector3.UP, y)
				var sd := 1.0 if (beside.inverse() * (home - (goal.pos as Vector3))).x >= 0.0 else -1.0
				s["hold"] = sd
				return {"up": true, "pos": (goal.pos as Vector3) + beside * Vector3(0.62 * sd, 0.0, -0.16), "yaw": y}
		"oath":
			if now.who == id:
				return {"up": true}
		"hush":
			if s.place == "judge" and u >= _hands:
				return {"up": true}
		"verdict":
			if s.place == "judge":
				return {"up": true}
			var hard: bool = now.outcome == "guilty"
			var fined: bool = now.outcome == "fined"
			if now.outcome == "" or not seats.has(now.who):
				return {}
			var him0: Vector3 = seats[now.who].home
			var ax2 := _down()
			if s.place == "guard":
				var by := home - him0
				var wide := by - ax2 * by.dot(ax2)
				if fined:                       # they step back: he goes past them alone
					return {"pos": home + wide * 0.3 + ax2 * 0.5} if u > 2.6 else {}
				if not hard:                    # they step aside from him
					return {"pos": home + wide * 1.2 - ax2 * 0.3} if u > 2.6 else {}
				if u > LED_S:                   # one before him and one behind
					var go := (way_led - him0) * Vector3(1, 0, 1)
					return {"pos": way_led + go.normalized() * (1.05 if wide.dot(go) > 0.0 else -1.05), "yaw": INF, "leaves": true}
			var own_kin := kin()
			if now.who == id and hard and u > LED_S:
				return {"pos": way_led, "yaw": INF, "leaves": true}
			if now.who == id and fined and u > 2.8:                # he pays at the table and goes on his own feet
				var at_table := home - ax2 * 0.72
				return {"up": true, "pos": at_table, "yaw": atan2(-ax2.x, -ax2.z)} if u < 6.8 else {"pos": way_led, "yaw": INF, "leaves": true}
			if now.who == id and not fined and not hard and u > 4.4 and own_kin != "":      # and the first thing he does is go to his own
				var spot := _meeting(own_kin) - ax2 * MEET_M
				return {"pos": spot, "yaw": atan2(ax2.x, ax2.z) if (s.pos as Vector3).distance_to(spot) < 1.0 else INF}
			if id == own_kin and now.outcome == "free" and u > 4.0:
				return {"pos": _meeting(id), "yaw": atan2(-ax2.x, -ax2.z)}
			if s.place == "wronged" and now.outcome == "free" and u > 3.4:                  # she turns her back on it
				var away := home - him0
				away -= ax2 * away.dot(ax2)
				away = away.normalized() - ax2 * 0.35
				return {"pos": home + away * 0.5, "yaw": atan2(away.x, away.z)}
			if s.place == "hearer" and id != own_kin and u > 2.8 + 0.4 * float(s.late) + maxf(0.0, 3.2 - absf((home - mid).dot(ax2.cross(Vector3.UP)))) * 0.8:      # the outermost first, so nobody walks into another
				if leaver() == id and u > 4.2:
					return {"pos": way_out, "yaw": INF, "leaves": true}
				var off := home - mid
				off -= ax2 * off.dot(ax2)
				return {"pos": home + off.normalized() * PART_M}
			if now.who == id:
				return {"up": true}                # it is said to his face, standing
	return {}


func _go(dt: float) -> void:
	for id: String in seats:
		var s: Dictionary = seats[id]
		if s.place == "player" or s.gone:
			continue
		var w := _wants(id, s)
		var goal: Vector3 = w.get("pos", s.home)
		if s.sit == &"sit":                    # he walks off from before his seat, and comes back to there
			if not s.off and float(s.up) >= RISE_S and (goal - (s.home as Vector3)).length() > 0.03:
				s["off"] = true
				s["pos"] = (s.pos as Vector3) + _rise(s)
			elif s.off and goal.distance_to(s.home) <= 0.03:
				goal = (s.home as Vector3) + _rise(s)
				if (goal - (s.pos as Vector3)).length() < 0.03:
					s["off"] = false
					s["pos"] = s.home
					goal = s.home
		var to := goal - (s.pos as Vector3)
		var flat := Vector3(to.x, 0.0, to.z)
		var far := flat.length()
		var stands: bool = w.get("up", false) or far > 0.03
		s["down"] = not stands
		var pace := minf(1.0, RISE_M / maxf((s.rise as Vector3).length(), 0.1))      # a longer way from the seat takes longer
		s["up"] = clampf(float(s.up) + (dt if stands else -dt) * pace, 0.0, RISE_S) if s.sit != &"" else RISE_S
		var top := WALK * (1.25 if holder() == id else 1.0) if far > 0.03 and float(s.up) >= RISE_S else 0.0
		s["speed"] = move_toward(float(s.speed), minf(top, sqrt(2.0 * 2.2 * far) if far > 0.03 else 0.0), dt * 3.0)
		var step := minf(far, float(s.speed) * dt)
		if far > 0.001:
			s["pos"] = (s.pos as Vector3) + flat / far * step
			# the head's place is a step up: he goes down it with the last half metre
			s["pos"].y = move_toward((s.pos as Vector3).y, goal.y, dt * 0.8)
		var face := float(w.get("yaw", s.face))
		if (face == INF or far > 0.7) and far > 0.05:
			face = atan2(flat.x, flat.z)
		elif face == INF:
			face = float(s.yaw)
		s["yaw"] = float(s.yaw) + clampf(wrapf(face - float(s.yaw), -PI, PI), -3.4 * dt, 3.4 * dt)
		if w.get("leaves", false) and far < 0.4:
			s["gone"] = true
		var sinks: bool = now.what == "verdict" and now.outcome == "guilty" and now.who == id and t - float(now.from) > 2.6 and t - float(now.from) < LED_S - 1.2
		s["sunk"] = clampf(float(s.sunk) + (dt / SINK_S if sinks else -dt / 1.1), 0.0, 1.0)


## Whom `id` looks at now: {pos, id}, or {} for nobody in particular.
func looks_at(id: String) -> Dictionary:
	var s: Dictionary = seats[id]
	var on := ""
	match String(now.what):
		"speak", "oath":
			on = String(now.who)
			if on == id:                       # a speaker looks from one to another, longest at the judge, the witness at him alone
				var all: Array = seats.keys().filter(func(o: String) -> bool: return o != id and seats[o].place != "keeper")
				if all.is_empty():
					return {}
				var j := _of("judge")
				on = j if j != "" and (now.what == "oath" or FigureFaces.roll(int(s.n) + int(t / 2.6), 821) < 0.4) else String(all[int(FigureFaces.roll(int(s.n) + int(t / 2.6), 822) * 0.999 * all.size())])
		"verdict", "hush":
			on = _of("judge")
			if on == id:
				on = String(now.who) if seats.has(now.who) else ""
			elif now.what == "verdict" and now.outcome != "" and t - float(now.from) > 2.8 + float(s.late):      # it is said: now they look at him it is about, and he, set free, at his own
				on = String(now.who) if id != now.who else (kin() if now.outcome == "free" else "")
				if s.place == "wronged" and now.outcome == "free":
					on = ""
		"vote":
			on = _of("judge")
			if on == id or on == "":
				on = _beside(id, int(t / 1.4))
	if on == "" and now.what == "rest":
		on = _last if _last != id and FigureFaces.roll(int(s.n) + int(t / 3.0), 823) < 0.5 else _beside(id, 0)
	return {"pos": seats[on].pos, "id": on} if on != "" and seats.has(on) else {}


func _of(place: String) -> String:
	for id: String in seats:
		if seats[id].place == place:
			return id
	return ""


## His nearest neighbour, or with `other` the next one on.
func _beside(id: String, other: int) -> String:
	var at: Vector3 = seats[id].pos
	var near: Array = seats.keys().filter(func(o: String) -> bool: return o != id and (seats[o].pos as Vector3).distance_to(at) < 3.0)
	near.sort_custom(func(a: String, b: String) -> bool: return (seats[a].pos as Vector3).distance_squared_to(at) < (seats[b].pos as Vector3).distance_squared_to(at))
	return String(near[other % mini(2, near.size())]) if not near.is_empty() else ""


## What `id` does at this moment: a gesture row, {} for nothing in particular.
func does(id: String) -> Dictionary:
	var s: Dictionary = seats[id]
	var own: bool = now.who == id or (s.place == "judge" and String(now.what) in ["hush", "verdict"])      # his to begin
	var u := t - float(now.from) - (0.0 if own else float(s.late))
	if now.what == "hush" and s.place == "judge" and u < _hands:
		return {}
	if now.what == "hush" and not own and place_talks(s) and t - float(now.from) < (0.1 + 0.9 * float(s.late) if _hands > 0.0 else 0.3 + 3.0 * float(s.late)):
		return s.get("does", {})           # they fall silent one after another, each in the middle of something
	if u < 0.0:
		return {}                          # it has not reached him yet
	var place := String(s.place)
	match String(now.what):
		"vote":
			if place in ["speaker", "hearer", "judge"]:
				return AYE if float(s.lean) > 0.1 else (NAY if float(s.lean) < -0.1 else LISTEN[&"clasped"])
		"oath":
			if now.who == id:
				return OATH
		"hush", "verdict":
			if place == "judge":
				if s.staff:
					return {}              # the staff speaks (pose)
				return KNOCK if u < 2.2 else (HOLD_STILL if now.what == "hush" else SPEAK[&"open"])
			if now.what == "hush":
				return LISTEN[&"clasped"] if place == "speaker" else {}
			if now.outcome != "" and u > 2.6:
				var hard: bool = now.outcome == "guilty"
				var own_kin := kin()
				var fined: bool = now.outcome == "fined"
				var met: bool = now.outcome == "free" and own_kin != "" and seats.has(now.who) and (seats[now.who].pos as Vector3).distance_to(seats[own_kin].pos) < 1.15
				if now.who == id and fined:
					return PAY if u > 4.0 and u < 6.8 else {}
				if now.who == id:
					return {} if float(s.sunk) > 0.0 or hard else (TAKE_ARMS if met else (RELIEF if u < 4.6 else {}))
				if id == own_kin:
					return HIDE_FACE if hard else (HOLD_ARMS if met else (LISTEN[&"folded"] if fined else RELIEF))
				if place == "wronged":
					return RELIEF if hard else (LISTEN[&"nod"] if fined else HIDE_FACE)
				if place == "hearer" and u < 7.0:
					var glad := float(s.lean) * (-1.0 if now.outcome == "free" else 1.0)
					return LISTEN[&"nod"] if glad > 0.3 else (LISTEN[&"shake"] if glad < -0.3 else LISTEN[&"folded"])
	if now.who == id and now.what == "speak":
		var beat := 2.1 + 1.5 * FigureFaces.roll(int(s.n), 831)
		var k := int(u / beat)
		var hot := float(now.heat) > HOT
		if hot and u < 6.0 and u > 0.8 and seats.has(_before):
			return POINT
		var can: Array = SPEAK.keys().filter(func(g: StringName) -> bool: return not (SPEAK[g].get("hot", false) and not hot) and not (SPEAK[g].get("cool", false) and hot))
		if FigureFaces.roll(int(s.n) + k * 7 + int(now.from), 832) < 0.2:
			return {}                      # a word without the hands
		return SPEAK[can[int(FigureFaces.roll(int(s.n) + k * 7 + int(now.from), 833) * 0.999 * can.size())]]
	if holder() == id and float(s.speed) < 0.3 and (s.pos as Vector3).distance_to(seats[now.who].pos) < 0.9:
		return HOLD_BACK if float(s.get("hold", 1.0)) > 0.0 else HOLD_BACK_L
	if place == "accused":
		return BOUND
	if place in ["keeper", "guard", "clerk"]:
		return {}                          # they have their own work
	# a listener: something new every few seconds, by how he takes it
	var beat2 := 4.5 + 4.0 * FigureFaces.roll(int(s.n), 834)
	var at := t + 20.0 * FigureFaces.roll(int(s.n), 835)
	var k2 := int(at / beat2)
	var mine: Array = LISTEN.keys().filter(func(g: StringName) -> bool:
		var side := int(LISTEN[g].get("side", 0))
		return (side == 0 or (side > 0) == (float(s.lean) > 0.0)) and not (LISTEN[g].get("beside", false) and now.what != "speak"))
	return LISTEN[mine[int(FigureFaces.roll(int(s.n) + k2 * 13, 836) * 0.999 * mine.size())]]


static func place_talks(s: Dictionary) -> bool:
	return s.place in ["hearer", "speaker", "witness", "wronged"]


## Lays what `id` does over a pose. `sitting`: the arms stay where they rest, but who has the floor or votes lifts them.
func pose(id: String, p: Dictionary, look: NpcLook, rig: VoxelRig, sitting := false) -> void:
	if not seats.has(id):
		return
	var s: Dictionary = seats[id]
	sitting = sitting or (s.sit != &"" and s.get("down", true))
	if s.staff:
		_staff(p, s)
	if float(s.sunk) > 0.0:
		_sink(p, smoothstep(0.0, 1.0, float(s.sunk)), rig.leg_drop_m if rig != null else 0.5)
	var next := does(id)
	if sitting and p.has(&"rest_r") and not (now.who == id or String(now.what) in ["vote", "verdict", "hush"]):
		next = {"head": next.get("head", Vector3.ZERO), "nod": next.get("nod", 0.0), "shake": next.get("shake", 0.0)}
	# One movement ends before the next begins, whatever interrupts it.
	var dt := maxf(0.0, t - float(s.get("seen", t)))
	s["seen"] = t
	s["u"] = float(s.get("u", 0.0)) + dt
	var h: Dictionary = s.get("does", {})
	var share := float(s.get("share", 0.0))
	if h != next:
		share -= dt / (float(h.get("ease", EASE_S)) * 0.8)
		if share <= 0.0:
			h = next
			s["does"] = next
			s["u"] = 0.0
			share = 0.0
	else:
		share = minf(1.0, share + dt / float(h.get("ease", EASE_S)))
	s["share"] = share
	var u := float(s.u)
	var w := smoothstep(0.0, 1.0, share) * (0.85 + 0.15 * float(now.heat) if now.who == id else 1.0)
	IdleManners.hands(p, h, look, u, w, rig == null or rig.held(&"weapon_r") == null, rig == null or rig.held(&"weapon_l") == null, 0.0, rig)
	var head := (p.get(&"head", Vector3.ZERO) as Vector3)
	head.x += (float(h.get("nod", 0.0)) * maxf(0.0, sin(u * 5.2)) * _pulse(fposmod(u, 3.6), 1.2)) * D * w
	var at := looks_at(id)
	var want := 0.0
	if not at.is_empty() and not (h == BOUND and fposmod(t + float(s.late) * 9.0, 7.0) > 2.0):
		var to: Vector3 = (at.pos as Vector3) - (s.pos as Vector3)
		want = clampf(rad_to_deg(wrapf(atan2(to.x, to.z) - float(s.yaw), -PI, PI)), -NECK, NECK)
		if rig != null:
			rig.glance((at.pos as Vector3) + Vector3(0, 1.5, 0), 0.6)
	if h.get("beside", false):
		var by := _beside(id, 0)
		if by != "":
			var to2: Vector3 = (seats[by].pos as Vector3) - (s.pos as Vector3)
			want = lerpf(want, clampf(rad_to_deg(wrapf(atan2(to2.x, to2.z) - float(s.yaw), -PI, PI)), -NECK, NECK), w)
	s["neck"] = lerpf(float(s.get("neck", 0.0)), want, 1.0 - exp(-5.0 * dt))
	head.y = float(s.neck) * D + float(h.get("shake", 0.0)) * sin(u * 6.5) * _pulse(fposmod(u, 3.4), 1.45) * D * w
	p[&"head"] = head
	# the trunk goes a little with the head: nobody follows a talk with the neck alone
	if not sitting:
		p[&"torso"] = (p.get(&"torso", Vector3.ZERO) as Vector3) + Vector3(0, float(s.neck) * 0.22 * D, 0)


## The head's staff stands beside him in his fist; for silence and before a judgement it is lifted and struck on the floor,
## three times, so that one sees it from the back of the hall.
func _staff(p: Dictionary, s: Dictionary) -> void:
	var lift := 0.0
	if now.what in ["hush", "verdict"]:
		var u := t - float(now.from) - (RISE_S if s.sit != &"" else 0.0)
		if u > 0.0 and u < 2.4:
			var v := fposmod(u, 0.8) / 0.8
			lift = smoothstep(0.0, 0.6, v) * (1.0 - smoothstep(0.72, 0.84, v))
	var a := RigPoseKit.pose({r = {fist = RigPoseKit.to_board(Vector3(-5.6, 2.2 + 2.3 * lift, 4.2)), fwd = Vector3(-0.06, 1.0, 0.0), up = Vector3(0.35, 0.1, -0.9), pole = Vector3(-0.7, -1.0, -0.4)}})
	for b: StringName in a:
		var n := String(b)
		if n.begins_with("upper_arm") or n.begins_with("lower_arm") or n.begins_with("hand"):
			p[b] = (a[b] as Vector3) * D
	p.erase(&"rest_r")


## Down on his knees, by degrees.
static func _sink(p: Dictionary, w: float, drop: float) -> void:
	var low := ResidentPoses.apply(p.duplicate(), &"kneel", 0.0, drop)
	for key: StringName in [&"plant", &"feet", &"step"]:
		p.erase(key)
	for b: StringName in low:
		if b == &"hips_offset":
			p[b] = (p.get(b, Vector3.ZERO) as Vector3).lerp(low[b], w)
		elif low[b] is Vector3 and low[b] != p.get(b, Vector3.ZERO):
			p[b] = Basis(Quaternion(Basis.from_euler(p.get(b, Vector3.ZERO))).slerp(Quaternion(Basis.from_euler(low[b])), w)).get_euler()


## In and out over `long` seconds, 0 afterwards.
static func _pulse(u: float, long: float) -> float:
	return sin(PI * u / long) if u < long else 0.0
