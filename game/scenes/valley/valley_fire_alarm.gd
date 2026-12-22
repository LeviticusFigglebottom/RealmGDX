class_name ValleyFireAlarm
extends RefCounted
## What Belorgard does when a house burns: nobody makes small talk. Whoever can see or hear it leaves what they were at.
## The Bold go close enough for the bucket crew to take them (ValleyFireCrew), the rest stand and stare from where the
## heat does not reach, the household cries for its things, the watch comes from its rounds. When it is out they say so and
## go back to their day.
## It works through the residents' own day: ValleyResidents.plan_of asks `plan_for` first, so walking, seats, doors and the
## way back are the schedule's. Which lines are said: data/ai/ambient_barks.json "fire". Nothing is saved: a loaded fire
## that still burns calls again.

const CATCHES_S := 3.0            # a flame this old is a fire, not a spark
const OUT_S := 12.0               # nothing has burned for this long: it is over
const AFTER_S := 25.0             # they stand and look at it a while longer
const HEARD_M := 45.0             # the cry carries this far
const WATCH_HEARD_M := 110.0      # and the bell to the watch
const CALLED_MAX := 14            # besides the household and the watch: a crowd, not the whole town
const NEAR_M := 14.0              # where the Bold go: inside FireResponse.SEE_RADIUS_M, so that the crew has them
const FAR_M := 25.0               # where the rest stand: outside it, or the brain would have them flee again and again
const ACTIVITY := "fire_watch"

var residents: ValleyResidents
var fire := {}                    # {site, at (world), since, last, out: bool} while one burns or has just gone out
var called: Dictionary[int, Dictionary] = {}      # resident id -> the plan the fire gives them
var _seen := {}                   # site id -> seconds it has burned without a pause
var _burning := {}                # as the crew last saw it ...
var _told := 0.0                  # ... and when: sites that are gone or asleep tell nothing any more
var _now := 0.0


func bind(p_residents: ValleyResidents) -> void:
	residents = p_residents
	residents.alarm = self


## `burning`: {site id: where it burns (world)} of the sites with a fire now; the crew says so a few times a second.
func sees(burning: Dictionary) -> void:
	_burning = burning
	_told = _now


## With the residents' own frame.
func tick(dt: float) -> void:
	_now += dt
	if _now - _told > 2.0:
		_burning = {}
	if _burning.is_empty() and fire.is_empty():
		_seen.clear()
		return
	var burning := _burning
	for id: String in _seen.keys():
		if not burning.has(id):
			_seen.erase(id)
	for id: String in burning:
		_seen[id] = float(_seen.get(id, 0.0)) + dt
	if fire.is_empty():
		for id: String in burning:
			if float(_seen[id]) >= CATCHES_S:
				_raise(id, burning[id] as Vector3)
				return
		return
	if burning.has(String(fire.site)):
		fire.last = _now
		fire.out = false
	elif _now - float(fire.last) > OUT_S:
		fire.out = true
	if bool(fire.out) and _now - float(fire.last) > OUT_S + AFTER_S:
		fire = {}
		called.clear()


func burns() -> bool:
	return not fire.is_empty() and not bool(fire.out)


## Within earshot of it.
func hears(p: Vector3) -> bool:
	return not fire.is_empty() and Vector2(p.x - (fire.at as Vector3).x, p.z - (fire.at as Vector3).z).length() <= HEARD_M


func plan_for(eid: int) -> Dictionary:
	return called.get(eid, {})


## Which lines fit this one now, "" when the fire is nothing to them.
func words_of(a: ValleyResidents.Agent) -> String:
	if fire.is_empty() or not (called.has(a.eid) or hears(a.pos)):
		return ""
	if bool(fire.out):
		return "out"
	if String(a.person.get("home", "")) == String(fire.site):
		return "own"
	if residents.external_hold.has(a.eid):
		return "buckets"
	var role := String(a.person.get("role", ""))
	if role == "guard":
		return "watch"
	return "cry" if bold_of(role) >= 50 else "fear"


static func bold_of(role: String) -> int:
	return int(ValleyFireCrew.BOLD_BY_ROLE.get(role, 50))


func _raise(site: String, at: Vector3) -> void:
	fire = {site = site, at = at, since = _now, last = _now, out = false}
	called.clear()
	var rows: Array = []
	for a: ValleyResidents.Agent in residents.agents:
		if a.eid == 0 or a.phase == ValleyResidents.PH_AWAY or bool(a.act.get("duelist", false)):
			continue
		var d: float = Vector2(a.pos.x - at.x, a.pos.z - at.z).length()
		var own: bool = String(a.person.get("home", "")) == site
		var guard: bool = String(a.person.get("role", "")) == "guard"
		if d <= (WATCH_HEARD_M if guard or own else HEARD_M):
			rows.append([0 if own else (1 if guard else 2), d, a.eid, a])
	rows.sort()
	var others := 0
	var k := 0
	for r: Array in rows:
		if int(r[0]) == 2:
			others += 1
			if others > CALLED_MAX:
				break
		var a2: ValleyResidents.Agent = r[3]
		called[a2.eid] = _place(a2, at, k)
		k += 1


## Where they go: on their own side of the fire, clear of the houses, an arm's length from the next.
func _place(a: ValleyResidents.Agent, at: Vector3, k: int) -> Dictionary:
	var c := Vector2(at.x, at.z)
	var here := Vector2(a.pos.x, a.pos.z)
	var side: Vector2 = (here - c).normalized() if here.distance_to(c) > 0.5 else Vector2.RIGHT
	var far: float = (NEAR_M if bold_of(String(a.person.get("role", ""))) >= 50 else FAR_M) + float(k % 3) * 1.3
	var best := here
	for i: int in 24:
		var turn: float = (0.11 + 0.16 * float(int(float(i + 1) / 2.0))) * (1.0 if i % 2 == 0 else -1.0)
		var p: Vector2 = c + side.rotated(turn if i > 0 else 0.0) * far
		var free := residents.nav == null or residents.nav.box_index_at(p, 0.5) < 0
		for q: Dictionary in called.values():
			free = free and (q.at as Vector2).distance_to(p) >= 1.2
		if free:
			best = p
			break
	return {"zone": "fire:" + String(fire.site), "activity": ACTIVITY, "source": "alarm", "at": best, "look": c}
