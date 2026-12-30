extends PlaceMoment
## The windmill: what the sails say. A mill that stands still speaks, and all who can see it read it: a sail stopped just before the top is
## joy, just past it is mourning, halfway between is only rest. He has the brake, the ear for the beat of the sails, and one valley that
## looks up. The brake bites a little late.
## Kept: `told` (he knows what it is about), `stops` (how often he has stopped her for nothing). Turning sails begin anew after a load.

const Mill := preload("res://world/pois/bodies/w/windmill.gd")
const QUARTER := PI * 0.5

enum {TURNS, BITES, STANDS}

var mode := TURNS
var ang := 0.3                            # how far she has turned since a sail was upright, taken by quarters
var speed := 0.0
var _hold := 0.0
var _drawn := 0.0                         # the angle her sails were built at


func ready() -> void:
	mode = TURNS
	speed = rule("sail_rps") if num("told") != 0 and ended() == 0 else 0.0
	_drawn = float(Mill.plan(pm.pl.bodies.spec_for(id))["ang"])
	if ended() != 0:
		var joy := String(end_row()["id"]) == "joy"
		thing("wreath", at(-1.75, 6.95), yaw, Vector2(0.6, 0.4), 1.9, func(c: PoiCanvas) -> void:
			box(c, "timber", Vector3(-0.06, 0.0, -0.06), Vector3(0.06, 1.7, 0.06))
			_wreath(c, "accent" if joy else "dark"), true, num(END))


static func _wreath(c: PoiCanvas, role: String) -> void:
	for q in 12:
		var a := float(q) * TAU / 12.0
		var p := Vector3(cos(a) * 0.3, 1.3 + sin(a) * 0.3, 0.12)
		box(c, role if q % 3 == 0 else "leaf", p, p + Vector3(0.1, 0.1, 0.1))


func brake() -> Vector3:                  # by the tail pole's post
	return at(-0.7, 7.0)


## Where a sail stands in its quarter: 0 upright, just under a quarter: the next is about to be.
func stands() -> float:
	return fposmod(ang, QUARTER)


## What she says, stopped like that: joy, mourning, upright or rest.
func says(a: float) -> String:
	var d := rad_to_deg(a)
	if d > 90.0 - rule("joy_deg") and d < 90.0 - rule("upright_deg"):
		return "joy"
	if d < rule("mourning_deg") and d > rule("upright_deg"):
		return "mourning"
	return "upright" if d <= rule("upright_deg") or d >= 90.0 - rule("upright_deg") else "rest"


func spots() -> Array:
	if ended() != 0:
		return []
	if num("told") == 0:
		return [{"key": "miller", "at": brake(), "text": word("miller")}] if in_hours() else []
	return [{"key": "pull", "at": brake(), "text": word("pull")}] if mode == TURNS and in_hours() else []


func use(key: String) -> void:
	match key:
		"miller":
			put("told", 1)
			speed = rule("sail_rps")
			show(word("told_title"), word("told_text") + "\n" + word("rule"))
		"pull":
			mode = BITES
			sound("pl_rope_1", brake(), 0.0)


func near(dt: float, _p: Vector3) -> void:
	if num("told") == 0 or ended() != 0:
		return
	if not in_hours():                      # by night she is tied
		return
	match mode:
		TURNS:
			speed = move_toward(speed, rule("sail_rps"), dt * 0.6)
		BITES:
			speed = move_toward(speed, 0.0, dt * rule("bite"))
			if speed <= 0.0:
				_stopped()
		STANDS:
			_hold -= dt
			if _hold <= 0.0:
				mode = TURNS
				say("goes_on")
	var was := stands()
	ang += speed * dt
	if stands() < was:                      # a sail goes over the top: heard down here
		sound("wing_flap_1", mid3(), 5.0, 0.55, 60.0)
	_turn_her()


func mid3() -> Vector3:
	return over(0.0, 6.0, -3.0)


## The body's own sails stand as this says, not as the wind says.
func _turn_her() -> void:
	var u: Dictionary = pm.pl.bodies._up.get(id, {})
	for q: Dictionary in u.get("parts", []):
		if String((q["p"] as Dictionary).get("id", "sails")) == "sails":
			q["speed"] = 0.0
			q["ang"] = wrapf(ang - _drawn, -PI, PI)


func _stopped() -> void:
	mode = STANDS
	_hold = rule("hold_s")
	sound("tree_creaks_1", mid3(), 2.0, 0.8)
	var what := says(stands())
	if what in ["joy", "mourning"]:
		end(what)
		return
	put("stops", mini(num("stops") + 1, 99))
	say(what)
