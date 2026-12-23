class_name Greetings
extends RefCounted
## Passing greetings: somebody a player comes near may greet, the way his people do (a hand on the heart, a raised palm,
## a bow) and sometimes with a word. Never a chorus: one at a time, long pauses between, the same person not again for a
## good while. Whether he does is his own matter: how open his people are, his calling and mood, what he thinks of the
## player and whether they have spoken, the hour and the weather, and how the player comes: running, creeping, blade in
## hand, or wanted by the watch. Near a fight or a corpse nobody greets.
## The gestures lie here and are laid over any pose by lay(); the words are the culture file's `passing` lines (tags: hour,
## weather, mood; `to`: known | high), said through AmbientBarkGate, which keeps its own rules (one line on the screen, none
## twice in a day). Looks and words only: nothing in the simulation hears of it. The draws are RealmRng's.

const NEAR_M := 4.6                # here a meeting begins
const LEAVE_M := 8.0               # and here it is over
const PAUSE_S := 8.0               # after anybody's greeting nobody else greets for this long, and up to PAUSE_MORE_S on top
const PAUSE_MORE_S := 14.0
const AGAIN_S := 900.0             # the same person not again for this long
const NOT_NOW_S := 150.0           # who let him pass by decides anew after this
const HOLD_S := 2.8                # a gesture, from beginning to end
const EASE_S := 0.55
const TURN_MAX := deg_to_rad(62.0) # a head turns this far
const HEAD := deg_to_rad(1.0)

## Each people's: `open` how ready they are to greet, 0..1; `g` the common gesture, `high` the one for those they honour
## (and of their own nobles). Written as IdleManners' habits; `then`: where the hands go in the second half.
const FOLK := {
	"hearthfolk": {open = 0.5, g = &"brim", high = &"bow"},
	"fjordfolk": {open = 0.42, g = &"palm", high = &"fist"},
	"wellfolk": {open = 0.62, g = &"heart", high = &"heart_bow"},
	"fenfolk": {open = 0.3, g = &"nod", high = &"clasped_bow"},
	"canopy_kin": {open = 0.68, g = &"brow_hands", high = &"brow_bow"},
	"forgefolk": {open = 0.34, g = &"open_hand", high = &"fist"},
	"imperial": {open = 0.4, g = &"from_breast", high = &"heart_bow"},
	"clanfolk": {open = 0.52, g = &"wave", high = &"fist"},
	"hedgefolk": {open = 0.38, g = &"crooked", high = &"crooked_bow"},
	"steppe_riders": {open = 0.55, g = &"both_out", high = &"both_bow"},
}
const GESTURES := {
	&"nod": {head = Vector3(13, 0, 0)},
	&"brim": {r = [Vector3(-1.7, 8.1, 3.9), Vector3(-1.0, 0.1, 0.4)], head = Vector3(7, 0, 0)},
	&"bow": {trunk = Vector3(15, 0, 0), head = Vector3(10, 0, 0), r = [Vector3(0.5, 0.6, 3.5), Vector3(-1.0, -0.5, 0.0)]},
	&"palm": {r = [Vector3(-4.2, 6.2, 3.6), Vector3(-1.0, -0.8, 0.0)], head = Vector3(-5, 0, 0), trunk = Vector3(-2, 0, 0), flat = true},
	&"fist": {r = [Vector3(0.7, 3.0, 3.2), Vector3(-1.0, -0.5, 0.1)], head = Vector3(8, 0, 0), trunk = Vector3(3, 0, 0)},
	&"heart": {r = [Vector3(0.6, 2.7, 3.3), Vector3(-1.0, -0.7, 0.1)], head = Vector3(12, 0, 0), trunk = Vector3(6, 0, 0), flat = true},
	&"heart_bow": {r = [Vector3(0.6, 2.7, 3.3), Vector3(-1.0, -0.7, 0.1)], head = Vector3(13, 0, 0), trunk = Vector3(17, 0, 0), flat = true},
	&"clasped_bow": {both = [Vector3(1.0, -1.3, 3.2), Vector3(1.0, -0.6, -0.2)], head = Vector3(12, 0, 0), trunk = Vector3(10, 0, 0)},
	&"brow_hands": {both = [Vector3(0.8, 5.2, 4.6), Vector3(1.0, -0.9, 0.0)], head = Vector3(11, 0, 0), flat = true},
	&"brow_bow": {both = [Vector3(0.8, 6.0, 4.8), Vector3(1.0, -0.9, 0.0)], head = Vector3(12, 0, 0), trunk = Vector3(13, 0, 0), flat = true},
	&"open_hand": {r = [Vector3(-2.0, 1.3, 5.4), Vector3(-0.7, -1.0, 0.0)], head = Vector3(6, 0, 0), flat = true},
	&"from_breast": {r = [Vector3(0.4, 2.8, 3.4), Vector3(-1.0, -0.6, 0.1)], then = {r = [Vector3(-3.9, 2.6, 5.0), Vector3(-0.8, -1.0, 0.0)]}, head = Vector3(5, 0, 0), flat = true},
	&"wave": {r = [Vector3(-3.0, 7.0, 4.6), Vector3(-0.7, -1.0, 0.0)], stroke = Vector3(0.8, 0.0, 0.0), rate = 9.0, head = Vector3(-4, 0, 4), flat = true},
	&"crooked": {trunk = Vector3(7, 0, 5), head = Vector3(6, 0, 13), l = [Vector3(1.6, 2.2, 5.0), Vector3(1.0, -0.8, 0.0)]},
	&"crooked_bow": {trunk = Vector3(17, 0, 6), head = Vector3(4, 0, 10), l = [Vector3(5.0, 1.0, 1.0), Vector3(1.0, -0.4, -0.4)], r = [Vector3(0.6, 0.8, 3.5), Vector3(-1.0, -0.5, 0.0)]},
	&"both_out": {both = [Vector3(2.0, 1.4, 5.3), Vector3(0.7, -1.0, 0.0)], head = Vector3(8, 0, 0), trunk = Vector3(5, 0, 0), flat = true},
	&"both_bow": {both = [Vector3(1.8, 2.0, 5.5), Vector3(0.7, -1.0, 0.0)], head = Vector3(10, 0, 0), trunk = Vector3(15, 0, 0), flat = true},
}
const CALLING := {"merchant": 1.35, "innkeeper": 1.4, "priest": 1.2, "beggar": 1.25, "child": 1.2, "guard": 0.6, "soldier": 0.6, "noble": 0.45, "ruler": 0.3}

var world_seed := 1
var gate: AmbientBarkGate = null
## Callable(key: String) -> int: what this person thinks of the player, -1000..1000; invalid: nobody has an opinion.
var regard_of := Callable()
## Callable(key: String) -> bool: they have spoken before.
var known_to := Callable()
var greeted := 0
var log: Array[Dictionary] = []    # {key, gesture, line}: the last ones, for tests
var _now := 0.0
var _free_at := 0.0
var _n := 0
var _met := {}                     # key -> true while the meeting lasts
var _not_before := {}              # key -> when he may greet again


## Would he? {p: 0..1, words: bool, high: bool}. `ctx`: {role, age, mood -100..100, regard -1000..1000, known, hour, weather,
## gait (WildlifeHerds.gait_of), armed, wanted, crept}.
static func mind(culture: String, ctx: Dictionary) -> Dictionary:
	var out := {"p": 0.0, "words": true, "high": false}
	var regard := int(ctx.get("regard", 0))
	if bool(ctx.get("wanted", false)) or bool(ctx.get("crept", false)) or regard <= -200:
		return out
	var p := float((FOLK.get(culture, FOLK["hearthfolk"]) as Dictionary).open)
	var age := String(ctx.get("age", "adult"))
	p *= float(CALLING.get("child" if age == "child" else String(ctx.get("role", "")), 1.0))
	if regard >= 200:
		p *= 1.6
	if bool(ctx.get("known", false)):
		p *= 1.5
	var mood := int(ctx.get("mood", 0))
	if mood < -30:
		p *= 0.45
	elif mood > 30:
		p *= 1.25
	var hour := fposmod(float(ctx.get("hour", 12.0)), 24.0)
	if hour < 5.0 or hour >= 21.0:
		p *= 0.4
	if String(ctx.get("weather", "clear")) in ["rain", "storm", "snow"]:
		p *= 0.5
	if String(ctx.get("gait", "walk")) in ["run", "sprint"]:
		p *= 0.3
		out.words = false                  # he is gone before it is said
	if bool(ctx.get("armed", false)):
		p *= 0.3                           # a naked blade is watched, not greeted
		out.words = false
	out.p = clampf(p, 0.0, 0.92)
	out.high = regard >= 500 and age != "child"
	return out


## The lines he could say now, out of the culture's: what is meant for friends or the honoured goes to them alone.
static func lines_for(culture: String, known: bool, high: bool) -> Array:
	var out: Array = []
	for l: Variant in HamletPeople.culture_lines(culture, "passing"):
		var to := String((l as Dictionary).get("to", "")) if l is Dictionary else ""
		if to == "" or (to == "known" and known) or (to == "high" and high):
			out.append(l)
	return out


## One frame. `who`: {pos, fwd, gait, armed, wanted} the player before this screen; `people`: arrays of agents (residents,
## a settlement's crowd): objects with key, eid, pos, yaw, rig, look, drawn, talk_look. Returns who began to greet, or null.
func tick(dt: float, who: Dictionary, people: Array, hour: float, weather: String, mood_of := Callable()) -> Object:
	_now += dt
	if who.is_empty():
		return null
	var at: Vector3 = who.pos
	var fwd: Vector3 = who.get("fwd", Vector3.ZERO)
	var began: Object = null
	for crowd: Array in people:
		for a: Object in crowd:
			var pos: Vector3 = a.get(&"pos")
			var dx := pos.x - at.x
			var dz := pos.z - at.z
			var d2 := dx * dx + dz * dz
			if d2 > LEAVE_M * LEAVE_M:
				if not _met.is_empty():
					_met.erase(a.get(&"key"))
				continue
			if began != null or d2 > NEAR_M * NEAR_M or absf(pos.y - at.y) > 2.0 or _now < _free_at:
				continue
			var key := String(a.get(&"key"))
			if _met.has(key) or _now < float(_not_before.get(key, -1.0)):
				continue
			var rig := a.get(&"rig") as CrowdRig
			var look := a.get(&"look") as NpcLook
			if rig == null or look == null or not bool(a.get(&"drawn")) or not is_nan(float(a.get(&"talk_look"))):
				continue
			# each sees the other: he does not call after a back, nor greet out of the corner of his eye
			if fwd != Vector3.ZERO and Vector2(dx, dz).normalized().dot(Vector2(fwd.x, fwd.z).normalized()) < 0.25:
				continue
			if absf(wrapf(atan2(-dx, -dz) - float(a.get(&"yaw")), -PI, PI)) > deg_to_rad(80.0):
				continue
			_met[key] = true
			_not_before[key] = _now + NOT_NOW_S
			if not Trouble.near(pos).is_empty():
				continue
			var culture := String(look.recipe.get(&"culture", "hearthfolk"))
			var known := bool(known_to.call(key)) if known_to.is_valid() else false
			var m := mind(culture, {"role": String(look.recipe.get(&"role", "")), "age": String(look.recipe.get(&"age_band", "adult")),
				"mood": int(mood_of.call(key)) if mood_of.is_valid() else 0, "regard": int(regard_of.call(key)) if regard_of.is_valid() else 0,
				"known": known, "hour": hour, "weather": weather, "gait": String(who.get("gait", "walk")), "crept": bool(who.get("crept", false)),
				"armed": bool(who.get("armed", false)), "wanted": bool(who.get("wanted", false))})
			_n += 1
			var eid := int(a.get(&"eid"))
			if not RealmRng.draw_chance(world_seed, eid, RealmRng.STREAM_CNT_TEXT, int(hour * 60.0), 4000 + (_n & 0xFFF), float(m.p)):
				continue
			began = a
			_greet(a, rig, look, culture, m, known, at, fwd, hour, int(mood_of.call(key)) if mood_of.is_valid() else 0)
	return began


func _greet(a: Object, rig: CrowdRig, look: NpcLook, culture: String, m: Dictionary, known: bool, at: Vector3, fwd: Vector3, hour: float, mood: int) -> void:
	var key := String(a.get(&"key"))
	var eid := int(a.get(&"eid"))
	var row: Dictionary = FOLK.get(culture, FOLK["hearthfolk"])
	var g: StringName = row.high if bool(m.high) or String(look.recipe.get(&"role", "")) in ["noble", "ruler"] else row.g
	begin(rig, g, at)
	greeted += 1
	_not_before[key] = _now + AGAIN_S
	_free_at = _now + PAUSE_S + RealmRng.draw_float_range(world_seed, eid, RealmRng.STREAM_CNT_TEXT, _n, 4096, 0.0, PAUSE_MORE_S)
	var line := ""
	# a word with it two times in three
	if gate != null and bool(m.words) and RealmRng.draw_chance(world_seed, eid, RealmRng.STREAM_CNT_TEXT, _n, 8192, 0.66):
		var called: Variant = a.get(&"speaker")
		var nm := String(called) if called is String else String(a.get(&"name")).get_slice(" ", 0)
		line = gate.pick_passing(nm, lines_for(culture, known, bool(m.high)), eid, hour, mood)
		if line != "" and not gate.say(nm, line, {"speaker_pos": a.get(&"pos"), "listener_pos": at, "listener_forward": fwd,
				"head_node": rig, "head_height": rig.height * (0.74 if a.get(&"seated") == true else 1.0)}):
			line = ""
	log.append({"key": key, "gesture": g, "line": line})
	if log.size() > 64:
		log.pop_front()


# ---------- the body ----------

static func begin(rig: CrowdRig, gesture: StringName, toward: Vector3) -> void:
	rig.greeting = {g = gesture, u = 0.0, at = toward}


## Over a finished pose, just before it is set: the gesture, and the head (and eyes) toward whom it is for. `sitting`: only
## the head and a little of the trunk; a hand that holds something is left alone.
static func lay(p: Dictionary, rig: CrowdRig, look: NpcLook, dt: float, pos: Vector3, yaw: float, right := true, left := true, sitting := false) -> void:
	var now := rig.greeting
	if now.is_empty():
		return
	now.u = float(now.u) + dt
	var u := float(now.u)
	if u >= HOLD_S:
		rig.greeting = {}
		return
	var w := smoothstep(0.0, EASE_S, u) * (1.0 - smoothstep(HOLD_S - EASE_S * 1.3, HOLD_S, u))
	var h: Dictionary = GESTURES[now.g]
	var second := smoothstep(HOLD_S * 0.34, HOLD_S * 0.56, u)
	var trunk: Vector3 = h.get("trunk", Vector3.ZERO)
	p[&"torso"] = (p.get(&"torso", Vector3.ZERO) as Vector3) + trunk * HEAD * w * (0.4 if sitting else 1.0)
	var to: Vector3 = (now.at as Vector3) - pos
	var head := (p.get(&"head", Vector3.ZERO) as Vector3) + (h.get("head", Vector3.ZERO) as Vector3) * HEAD * w
	var want := clampf(wrapf(atan2(to.x, to.z) - yaw, -PI, PI), -TURN_MAX, TURN_MAX)
	head.y = lerpf(head.y, want, w)
	p[&"head"] = head
	if sitting or p.has(&"rest_r") or p.has(&"rest_l"):
		return
	var belly := 0.9 if look != null and bool(look.dim(&"belly", false)) else 0.0
	if h.get("flat", false):
		p.erase(&"soft_hands")
	for side: int in [-1, 1]:
		var k := "r" if side < 0 else "l"
		if not (right if side < 0 else left):
			continue
		var e: Array = h.get(k, h.get("both", []))
		if e.is_empty():
			continue
		var wr: Vector3 = e[0]
		var pole: Vector3 = e[1]
		var then: Array = (h.get("then", {}) as Dictionary).get(k, [])
		if not then.is_empty():
			wr = wr.lerp(then[0], second)
			pole = pole.lerp(then[1], second)
		if h.has("both") and side < 0:
			wr.x = -wr.x
			pole.x = -pole.x
		wr += (h.get("stroke", Vector3.ZERO) as Vector3) * sin(u * float(h.get("rate", 0.0)))
		if wr.z > 2.0 and wr.y < 5.0:
			wr.z += belly
		IdleManners._arm(p, side, wr, pole, w)
