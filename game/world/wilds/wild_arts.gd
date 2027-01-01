class_name WildArts
extends RefCounted
## What one kind of the open country does and no other (data/monsters/wilds.json `arts`, by species). Each is a rule of the fight or
## of its night, asked by WildBestiary at its own ten steps a second; none draws a number that anything else draws.
##
##   calls      {from_m, to_m, every_s, shows, shows_m}   by night, unseen, it calls him from the dark; seen, it stands up and beckons (`shows`).
##              It does not come: it waits until he is within to_m
##   smoke      {radius_m, lasts_s, again_s, hurt}         once one of the band is hurt to `hurt` of its health or has fallen, the nearest throws wet
##              leaves on the fire he carries: nobody on the far side of that smoke can be locked on, and the band goes round through it
##   knocks     {reach_m, near_m, far_m, stops, waits_s, home_s}   by night it goes from door to door of the houses near its lair, knocks once at each,
##              waits, and is home by day. WildMonsters lies its lair by doors
##   undone_by  [kinds of harm]                            one touch of it is the end of the body; "water": rain too
##   grave      {burns, asleep_k, walking_k, whines_m}     a dead man who has a grave (GraveDress) can be beaten by who knows how: at first light he lets
##              be whom he fights and walks home; under a roof he does not follow, he knocks there; by day he lies in his grave, where one of
##              `burns` ends him and any other harm counts asleep_k times and wakes him. A dog whines where he comes by
##   sign       {from_m, every_s}                         unaware of him it gives itself away now and then, by what it does when alone: whoever comes
##              near hears of it (animal_voices.json arts `sign`) while there is still time to go round

const KNOCK_S := 4.5                    # its clip, and when the knuckle meets the wood
const KNOCK_AT := 1.17
const WALK_MPS := 0.95
const SEES_THROUGH_M := 2.4             # so near he sees a man in smoke
const ROUND_MPS := 2.8
const ROUND_FROM_M := 13.0              # who stands further off than this waits
const BEHIND := 2.2                     # rad off his facing at which one that came round strikes


static func step(b: WildBestiary, rows: Array) -> void:
	var dt := 1.0 / b.AI_HZ
	if b.arts.has("calls"):
		_calls(b, rows, dt)
	if b.arts.has("sign"):
		_sign(b, rows, dt)
	if b.arts.has("smoke"):
		_smoke(b, rows, dt)
	if (b.arts.get("undone_by", []) as Array).has("water") and b.sky in ["rain", "storm", "snow"]:
		for rec: Dictionary in b.occupants:
			if bool(rec.alive):
				(rec.ai as MonsterAI).hp = 0.0
				rec.alive = false
				rec.corpse_t = 0.0


static func _nearest(b: WildBestiary, rows: Array, from: Vector3) -> RigActor:
	var best: RigActor = null
	for r: Dictionary in rows:
		var a := r.get("actor") as RigActor
		if a != null and is_instance_valid(a) and not a.is_down() and not bool(r.get("untouchable", false)) \
				and (best == null or a.global_position.distance_to(from) < best.global_position.distance_to(from)):
			best = a
	return best


# ------------------------------------------------------------------ the voice

static func _calls(b: WildBestiary, rows: Array, dt: float) -> void:
	var c: Dictionary = b.arts.calls
	var one := {}
	for rec: Dictionary in b.occupants:
		rec["shows"] = ""
		if bool(rec.alive) and bool(rec.awake):
			one = {}
			b.art_t = 0.0
			return
		if bool(rec.alive) and one.is_empty():
			one = rec
	var at := b.cell_to_world(one.cell) if not one.is_empty() else Vector3.INF
	var hero := _nearest(b, rows, at) if not one.is_empty() else null
	var d := hero.global_position.distance_to(at) if hero != null else INF
	if d > float(c.from_m) or b.by_day:
		return
	if d < float(c.shows_m):
		one["shows"] = String(c.shows)
		b._face(one, hero.global_position)
	b.art_t -= dt
	if b.art_t <= 0.0:
		b.arts_done += 1
		var every: Array = c.every_s
		b.art_t = RealmRng.draw_float_range(b.world_seed, int(one.uid), RealmRng.STREAM_MON_SPAWN, 9700 + b.arts_done, 0, float(every[0]), float(every[1]))
		b.warned.emit(b.species, at, "call")


## How near he must come before the one that calls him stops calling (INF: it does not call).
static func waits_until(b: WildBestiary) -> float:
	return float((b.arts.calls as Dictionary).to_m) if b.arts.has("calls") and not b.by_day else INF


# ------------------------------------------------------------------ what gives it away

static func _sign(b: WildBestiary, rows: Array, dt: float) -> void:
	b.sign_t = maxf(0.0, b.sign_t - dt)
	if b.sign_t > 0.0 or b.mood != "" or (b.arts.has("grave") and b.by_day):      # by day his grave is the sign
		return
	var one := {}
	for rec: Dictionary in b.occupants:
		if bool(rec.alive) and bool(rec.awake):
			return
		if bool(rec.alive) and one.is_empty():
			one = rec
	if one.is_empty():
		return
	var at := b.cell_to_world(one.cell)
	var hero := _nearest(b, rows, at)
	var s: Dictionary = b.arts.sign
	if hero == null or hero.global_position.distance_to(at) > float(s.from_m):
		return
	b.signs += 1
	var every: Array = s.every_s
	b.sign_t = RealmRng.draw_float_range(b.world_seed, int(one.uid), RealmRng.STREAM_MON_SPAWN, 9800 + b.signs, 0, float(every[0]), float(every[1]))
	b.warned.emit(b.species, at, "sign")


# ------------------------------------------------------------------ the smoke

static func _smoke(b: WildBestiary, rows: Array, dt: float) -> void:
	var s: Dictionary = b.arts.smoke
	b.art_t = maxf(0.0, b.art_t - dt)
	b.smoke_s = maxf(0.0, b.smoke_s - dt)
	if b.smoke_s <= 0.0 and b.smoke_fx != null:
		b.smoke_fx.emitting = false
		b.smoke_fx = null                   # its last wreaths blow off; it frees itself (WildSmoke)
	if b.art_t > 0.0 or b.sky in ["rain", "storm"]:
		return
	var pressed := false
	var thrower := {}
	for rec: Dictionary in b.occupants:
		var ai: MonsterAI = rec.ai
		pressed = pressed or not bool(rec.alive) or ai.hp < ai.max_hp * float(s.hurt)
	if not pressed:
		return
	var near := INF
	var hero: RigActor = null
	for rec: Dictionary in b.occupants:
		if not bool(rec.alive) or not bool(rec.awake) or float(rec.reel_t) > 0.0 or float(rec.hold_t) > 0.0:
			continue
		var at := b.cell_to_world(rec.cell)
		var h := _nearest(b, rows, at)
		if h != null and h.global_position.distance_to(at) < near:
			near = h.global_position.distance_to(at)
			thrower = rec
			hero = h
	if thrower.is_empty() or near > 9.0:
		return
	var from := b.cell_to_world(thrower.cell)
	b.art_t = float(s.again_s)
	b.smoke_s = float(s.lasts_s)
	b.smoke_at = from.lerp(hero.global_position, 0.45)
	b.smoke_at.y = from.y
	b.warned.emit(b.species, from, "smoke")
	if b.is_inside_tree() and b.visuals_on:
		b.smoke_fx = WildSmoke.make(float(s.radius_m), float(s.lasts_s))
		b.add_child(b.smoke_fx)
		b.smoke_fx.global_position = b.smoke_at


## Whether smoke stands between `eye` and `p`, or round `p`; not for one he could touch.
static func hidden(b: WildBestiary, eye: Vector3, p: Vector3) -> bool:
	if b.smoke_s <= 0.0 or eye.distance_to(p) < SEES_THROUGH_M:
		return false
	var r := float((b.arts.smoke as Dictionary).radius_m)
	var a := Vector2(eye.x, eye.z)
	var c := Vector2(p.x, p.z)
	return Geometry2D.get_closest_point_to_segment(Vector2(b.smoke_at.x, b.smoke_at.z), a, c).distance_to(Vector2(b.smoke_at.x, b.smoke_at.z)) < r


## One the smoke hides uses it: round to where he does not look. True when that was this step.
static func goes_round(b: WildBestiary, rec: Dictionary, rows: Array) -> bool:
	if b.smoke_s <= 0.0 or not bool(rec.alive) or not bool(rec.awake) or float(rec.hold_t) > 0.0 or float(rec.reel_t) > 0.0 or (rec.ai as MonsterAI).state == &"telegraph":
		return false
	var me := b.cell_to_world(rec.cell)
	var hero := _nearest(b, rows, me)
	if hero == null or not hidden(b, hero.global_position, me):
		return false
	var hp := hero.global_position
	var from := Vector3(me.x - hp.x, 0.0, me.z - hp.z)
	var facing := hero.global_transform.basis.z
	facing.y = 0.0
	if from.length() > ROUND_FROM_M or facing.angle_to(from) > BEHIND:
		return false
	var side := signf(facing.cross(from).y) if absf(facing.cross(from).y) > 0.01 else (1.0 if int(rec.uid) % 2 == 0 else -1.0)
	var r := maxf(from.length() - ROUND_MPS * 0.6 / b.AI_HZ, SEES_THROUGH_M + 0.4)       # nearer with every step of the way round
	var want := hp + from.normalized().rotated(Vector3.UP, side * ROUND_MPS / b.AI_HZ / r * 2.0) * r
	var go := Vector3(want.x - me.x, 0.0, want.z - me.z).limit_length(ROUND_MPS / b.AI_HZ)
	rec.cell = b._move_clamped(rec, Vector3(rec.cell), Vector3(rec.cell) + go / b.S)
	b._face(rec, hp)
	return true


# ------------------------------------------------------------------ the round of the doors

## Whether any of `residents` (a settlement's cast with today's hours, TownCity.household_today) is at home in `bid` at `hour`.
static func anybody_in(residents: Array, bid: String, hour: int) -> bool:
	return residents.any(func(r: Dictionary) -> bool: return String(r.get("home", "")) == bid and SettlementDoors.place_at(r, hour) == ["home", bid])


## The same of the house `bid` of the country, asked of the town's own day.
static func somebody_home(lv: Node, bid: String) -> bool:
	var hv := ValleyLife.of(lv).provider("home_visits") as HomeVisits if lv != null and is_instance_valid(lv) else null
	var h := hv.town_house(lv, bid) if hv != null else {}
	if h.is_empty():
		return false
	var cast := TownCity.household_today(lv, h["rec"], bid, hv._cast(lv, h))
	return anybody_in(cast.get("residents", []), bid, int(TownLife.hour_of(lv)))


## The house whose walls `p` stands within, "" for none: his own, a home of the first town, any building of the country's towns.
static func house_round(lv: Node, p: Vector3) -> String:
	if lv == null or not is_instance_valid(lv):
		return ""
	if ValleyHouseInside.sheltered(lv):
		return "his own"
	var hv := ValleyLife.of(lv).provider("home_visits") as HomeVisits
	var id := hv.inside_of(lv, p) if hv != null else ""
	var w := lv.get(&"world") as ValleyWorld
	if id != "" or w == null or w.region == null or w.region.design == null:
		return id
	return house_of_town(w.region.design.settlement_recs, p)


## The same of the towns' own plans: past the door and within the building's extent, on its ground floor.
static func house_of_town(recs: Array, p: Vector3) -> String:
	var q := Vector2(p.x, p.z)
	for rec: Dictionary in recs:
		if (rec["pos"] as Vector2).distance_to(q) > float(rec.get("radius", 60.0)) + 60.0:
			continue
		for b: Dictionary in rec["buildings"]:
			var half := SettlementPlanner.own_half(b)
			var d := q - (b["pos"] as Vector2)
			var out := SettlementPlanner.in_world(b, Vector2(0, 1))
			if absf(d.dot(SettlementPlanner.in_world(b, Vector2(1, 0)))) < half.x and absf(d.dot(out)) < half.y and absf(p.y - float(b["y"])) < 3.0 \
					and (q - (b["door"] as Vector2)).dot(out) < -0.2:
				return String(b["id"])
	return ""


## `life` of one that knocks (WildBestiary): b.stops are the places before the doors, [stand, door, building id].
static func round_of_doors(rec: Dictionary, b: WildBestiary) -> void:
	var dt := 1.0 / b.AI_HZ
	var k: Dictionary = b.arts.knocks
	if not rec.has("round"):
		rec["round"] = {"i": 0, "wait": 3.0, "side": 1.0 if int(rec.uid) % 2 == 0 else -1.0, "since": 0.0, "due": -1.0, "lies": float(rec.yaw)}
	var r: Dictionary = rec["round"]
	if float(r.due) >= 0.0:
		r.due = float(r.due) - dt
		if float(r.due) < 0.0:
			b.warned.emit(b.species, b.cell_to_world(rec.cell), "knock")
	while int(r.i) < b.stops.size() and float(r.since) == 0.0 and b.at_home.is_valid() and not bool(b.at_home.call(String(b.stops[int(r.i)][2]))):
		r.i = int(r.i) + 1                    # nobody is in: there he does not knock
	if b.arts.has("grave") and not b.by_day and float(r.wait) <= 0.0 and float(r.due) < 0.0 and int(r.i) < b.stops.size() and int(r.get("whined", -1)) != int(r.i) \
			and b.cell_to_world(rec.cell).distance_to(b.stops[int(r.i)][0] as Vector3) < float((b.arts.grave as Dictionary).whines_m):
		r["whined"] = int(r.i)
		b.warned.emit(b.species, b.stops[int(r.i)][1] as Vector3, "dog")
		# (not while he stands at a door yet: the next house is often nearer than a dog hears, and its whine went over his knock)
	var homeward := b.by_day or int(r.i) >= b.stops.size()
	if float(r.wait) > 0.0 and not (b.by_day and int(r.i) < b.stops.size()):
		r.wait = float(r.wait) - dt
		rec.doing = "rest" if homeward and Vector3(rec.cell).distance_to(Vector3(rec.home)) * b.S < 1.0 else "stand"
		return
	var to := Vector3(rec.home) if homeward else b.world_to_cell(b.stops[int(r.i)][0] as Vector3)
	var d := Vector3(to.x - float(rec.cell.x), 0.0, to.z - float(rec.cell.z))
	r.since = float(r.since) + dt
	if d.length() * b.S < 0.35:
		r.since = 0.0
		if homeward:
			r.i = b.stops.size() if b.by_day else 0
			r.wait = float(k.home_s)
			rec.yaw = float(r.lies)
			rec.doing = "rest"
			return
		b._face(rec, b.stops[int(r.i)][1] as Vector3)
		if b.door_shut.is_valid() and bool(b.door_shut.call(String(b.stops[int(r.i)][2]))):      # else he only stands before it a while
			rec.seen_clip = "knock"
			rec.seen_s = KNOCK_S
			rec.seen_t = 0.0
			r.due = KNOCK_AT
		r.wait = KNOCK_S + float(k.waits_s)
		r.i = int(r.i) + 1
		return
	if float(r.since) > 150.0 and not homeward:       # no way to that one
		r.since = 0.0
		r.i = int(r.i) + 1
		return
	rec.doing = "walk"
	var before := Vector3(rec.cell)
	var step := minf(d.length(), WALK_MPS / b.AI_HZ / b.S)
	var side := float(r.side)
	if fmod(float(r.since), 70.0) > 69.9:
		r.side = -side                        # not that way round
	for i in 8:                               # round what stands in his way, always the same way: a man who turned back at each corner stays before the wall
		var dir := d.normalized().rotated(Vector3.UP, side * i * PI / 6.0)
		var there := b._move_clamped(rec, before, before + dir * step)
		if Vector2(there.x - before.x - dir.x * step, there.z - before.z - dir.z * step).length() < 0.35:
			rec.cell = there
			rec.yaw = lerp_angle(float(rec.yaw), atan2(dir.x, dir.z), 0.3)
			return


# ------------------------------------------------------------------ the grave

const SEES_IN_M := 24.0

## What he may not do: fight by daylight, unless he was woken in his grave, or follow a man under a roof. True when that was this step.
static func held_off(b: WildBestiary, rec: Dictionary, rows: Array) -> bool:
	if not bool(rec.alive) or float(rec.hold_t) > 0.0 or float(rec.reel_t) > 0.0:
		return false
	if not bool(rec.awake) and b.sim_time > float(rec.get("risen_at", INF)) + 1.0:
		rec.erase("risen_at")                 # let be, he lies down again
	if b.by_day and not rec.has("risen_at"):
		_lets_be(rec)
		return true
	if b.within.is_valid():
		var hero := _nearest(b, rows, b.cell_to_world(rec.cell))
		if hero != null and hero.global_position.distance_to(b.cell_to_world(rec.cell)) < SEES_IN_M:
			var bid := String(b.within.call(hero.global_position))
			if bid != "":
				if bool(rec.awake):
					_to_that_door(b, rec, bid)
				_lets_be(rec)
				return true
	return false


static func _lets_be(rec: Dictionary) -> void:
	rec.awake = false
	rec.hurt_by_slot = -1
	rec["hunt"] = {}
	(rec.ai as MonsterAI).target_slot = -1


## He goes to the door the man went in by, if it is one of his, and knocks there next.
static func _to_that_door(b: WildBestiary, rec: Dictionary, bid: String) -> void:
	var r: Dictionary = rec.get("round", {})
	for i in b.stops.size():
		if String(b.stops[i][2]) == bid and not r.is_empty():
			r.i = i
			r.wait = 0.0
			r.since = 0.0


## The dead man who lies in his grave within `reach` of `p` and has not been woken: [his band, him], [] for none.
static func asleep_at(wild: WildMonsters, p: Vector3, reach: float) -> Array:
	for w: Variant in wild.all():
		var b := w as WildBestiary
		if not b.arts.has("grave") or not b.by_day:
			continue
		for rec: Dictionary in b.occupants:
			if bool(rec.alive) and not bool(rec.awake) and not rec.has("risen_at") and String(rec.get("doing", "")) == "rest" and b.cell_to_world(rec.cell).distance_to(p) < reach:
				return [b, rec]
	return []


## Fire put to him there. True when that was his end.
static func set_alight(b: WildBestiary, rec: Dictionary, slot: int) -> bool:
	b._damage_occupant(rec, 10.0, "heat", slot, Vector3.FORWARD, 0, "torch")
	if bool(rec.alive):
		return false
	b.warned.emit(b.species, b.cell_to_world(rec.cell), "burns")
	if b.is_inside_tree() and b.visuals_on:
		var fx := WildSmoke.make(1.3, 14.0)
		b.add_child(fx)
		fx.global_position = b.cell_to_world(rec.cell)
	return true


## What a blow of `dtype` that would take `raw` takes from him by day.
static func by_daylight(b: WildBestiary, rec: Dictionary, raw: float, dtype: String) -> float:
	if not b.by_day or not bool(rec.alive) or rec.has("risen_at"):
		return raw
	var g: Dictionary = b.arts.grave
	if (g.burns as Array).has(dtype):
		return maxf(raw, 1.0e5)
	if String(rec.get("doing", "")) != "rest":
		return raw * float(g.walking_k)       # on his way home he does not turn round
	rec["risen_at"] = b.sim_time
	return raw * float(g.asleep_k)
