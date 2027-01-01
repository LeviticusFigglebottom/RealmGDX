class_name WildBestiary
extends DungeonBestiary
## One lair in the open country: the same bodies, minds, blows, arrows and loot as a dungeon's (DungeonBestiary), standing
## on the world's own ground instead of a level's floor cells. Between visitors they live: some sleep, one eats, the rest
## amble about the place. WildMonsters decides where a lair is and who keeps it; nothing here knows a species.

const CENTRE := Vector3(2048.0, 1024.0, 2048.0)     # the lair's middle in cells, so every cell near it is positive
const REACH_M := 60.0                 # ... of most (reach_m)
const STEP_UP := 9                    # cells: a rise steeper than this between two steps is a wall
const AMBLE_MPS := 0.8
const DRAW_M := 150.0
const TREAD_M := {"sneak": 2.0, "walk": 5.0, "run": 9.0, "sprint": 11.0}      # one in the ground sees nobody, it feels his tread
const SNEAK_WAKES_M := 4.5            # a sleeper hears him this near when he creeps, and at `wake_m` when he does not

var wild: Object = null                # ground_y_at(x, z), is_walkable(pos)
var centre := Vector3.ZERO
var wake_m := 15.0
signal warned(species: String, at: Vector3, how: String)      # it warns him ("warn") or makes its false charge ("charge")

var species := ""
var lair := ""
var night_only := false
var arts: Dictionary = {}              # what only its kind does (monsters/wilds.json `arts`, WildArts)
var art_t := 2.0                       # until it may be done again
var arts_done := 0
var sky := "clear"                     # the weather now (WildMonsters.sky)
var reach_m := REACH_M                 # ground further out than this is not theirs
var stops: Array = []                  # before which doors one that knocks stands: [stand, door, building id], the points in the world
var at_home := Callable()              # (building id) -> bool (WildMonsters.at_home)
var door_shut := Callable()            # (building id) -> bool (WildMonsters.door_shut)
var within := Callable()               # (Vector3) -> String: the house he stands in, "" for none (WildMonsters.within)
var sign_t := 0.0                      # until it gives itself away again (WildArts `sign`)
var signs := 0
var smoke_s := 0.0                     # so long the smoke still lies, at smoke_at
var smoke_at := Vector3.INF
var smoke_fx: WildSmoke = null
var visuals_on := false
var by_day := false                    # the sun is up: who burrows (`burrows` in its file) lies in the ground, and nothing of it shows but what grows on it
var life := Callable()                # (rec): who has a day of his own (BeastLairs) says where he is; without one it ambles
var warn: Dictionary = {}              # how this kind warns (monsters/wilds.json `warns`), {} when it comes at once
var mood := ""                         # "" at peace, "warn", "charge" (a false one), "held", "back", "angry"
var _mood_t := 0.0                     # how long
var _mood_d := INF                     # how near he was a step ago
var _bluffs := 0
var lone_s := 0.0                      # how long nobody has been near while it was at peace
var _amble: Dictionary = {}            # uid -> {to: Vector3 cell, wait: float}
var _heights: Dictionary = {}          # Vector2i cell -> stand y (cells), or -1: the ground does not move


## `bodies`: [{species, pos: Vector3, yaw, leads}], placed by WildMonsters. `name_of`: the key its bodies' ids start with.
func setup_wild(p_world: Object, name_of: String, bodies: Array, p_centre: Vector3, p_seed: int, build_visuals: bool, md: MonsterData) -> void:
	name = "Wild_%s" % name_of
	wild = p_world
	centre = p_centre
	world_seed = p_seed
	dungeon_seed = p_seed
	local_off = Vector3.ZERO
	world_base = p_centre - CENTRE * S
	top_level = true                      # the bodies are drawn from this node's own place, as a level's are from its root
	position = world_base
	monster_data = md
	var rows: Array = []
	var roster: Array = []
	var seen := {}
	for i in bodies.size():
		var b: Dictionary = bodies[i]
		var sid := String(b.species)
		var res := md.resolve_species(sid)
		var c := world_to_cell(b.pos as Vector3)
		rows.append({id = "wild_%s_%d" % [name_of, i + 1], uid = i + 1, species = sid, display_name = String(res.get("display_name", sid.capitalize())), room_id = name_of, matter = "",
			hoard = DungeonOccupants._hoard_of(res), cell = Vector3i(roundi(c.x), roundi(c.y), roundi(c.z)), yaw = float(b.yaw)})
		if not seen.has(sid):
			seen[sid] = true
			roster.append({species = sid, count = [1, 1], where = "hero_room" if bool(b.get("leads", false)) else "side_room", matter = ""})
	_roster = roster
	layout = {ok = not rows.is_empty(), occupants = rows, lair_rooms = {}, errors = [], layout_hash = ""}
	_bounds_lo = p_centre - Vector3(reach_m, 40.0, reach_m)
	_bounds_hi = p_centre + Vector3(reach_m, 40.0, reach_m)
	visuals_on = build_visuals
	add_to_group(PROJECTILE_GROUP)
	_spawn_occupants()
	for rec: Dictionary in occupants:
		rec.lurk = false                  # there is no ceiling to cling to out here
	if build_visuals:
		_build_visuals(MonsterPalette.new(md.palette_groups))
		for c: Node in get_children():
			if c is GeometryInstance3D:
				(c as GeometryInstance3D).visibility_range_end = DRAW_M
				(c as GeometryInstance3D).layers = 1
		if lair != "road" and not occupants.is_empty() and LairDress.wanted(String(occupants[0].figure)):      # met on the road it is far from home
			add_child(LairDress.make(p_world, p_centre, String(occupants[0].figure), p_seed, int(occupants[0].get("coat", 0))))
		if arts.has("grave") and not occupants.is_empty():
			add_child(GraveDress.make(p_world, cell_to_world(occupants[0].home), float(occupants[0].yaw), p_seed))


## The nearest place to stand on the column of `c`, or (-1, -1, -1): the world's ground, unless it is water, a cliff or
## too far from home.
func _stand_at(c: Vector3) -> Vector3i:
	var col := Vector2i(roundi(c.x), roundi(c.z))
	var y := int(_heights.get(col, -2))
	if y == -2:
		y = -1
		var w := cell_to_world(Vector3(col.x, c.y, col.y))
		if Vector2(w.x - centre.x, w.z - centre.z).length() < reach_m:
			var gy := float(wild.call(&"ground_y_at", w.x, w.z))
			if is_finite(gy) and bool(wild.call(&"is_walkable", Vector3(w.x, gy, w.z))):
				y = roundi(world_to_cell(Vector3(w.x, gy, w.z)).y)
		_heights[col] = y
	if y < 0 or absi(y - roundi(c.y)) > STEP_UP:
		return Vector3i(-1, -1, -1)
	return Vector3i(col.x, y, col.y)


const GroundLean := preload("res://creatures/ground_lean.gd")

## What goes on four legs or lies leans with its hill; what stands on two does not.
func _on_slope(rec: Dictionary, at: Vector3, clip: String, dt: float) -> Basis:
	var lies := clip in ["dead", "rest", "sleep", "heap"]
	if clip == "fly" or not lies and not _on_fours(String(rec.figure)):
		return Basis.IDENTITY
	var st := MonsterLook.stature(String(rec.figure))
	var w := world_base + at
	if not rec.has("leans"):
		rec["leans"] = {}
	return GroundLean.follow(rec["leans"] as Dictionary, Vector2(w.x, w.z), float(rec.drawn_yaw), float(st.get("height", 1.0)) * float(rec.size_k), lies, dt,
		func(x: float, z: float) -> float: return float(wild.call(&"ground_y_at", x, z)))


## Longer than high; the wolf and the spider state no stature, their feet tell it.
static func _on_fours(figure: String) -> bool:
	var st := MonsterLook.stature(figure)
	if st.has("length"):
		return float(st["length"]) >= float(st.get("height", 1.0))
	var f := CreatureGround.feet(figure)
	return f.y + f.z > 0.6


func floor_under(p: Vector3) -> float:
	var y := float(wild.call(&"ground_y_at", p.x, p.z))
	return y if is_finite(y) and absf(y - p.y) < 1.2 else INF


func buried(rec: Dictionary) -> bool:
	return by_day and not bool(rec.awake) and bool(CreatureLibrary.spec_of(String(rec.figure)).get("burrows", false))


func wake_radius(rec: Dictionary, row: Dictionary) -> float:
	if buried(rec):
		return float(TREAD_M.get(String(row.get("gait", "walk")), TREAD_M.walk))
	var sees := maxf(wake_m, float(rec.front_m) * 3.0)       # a great one sees him from further off
	if not bool(rec.awake):
		sees = minf(sees, WildArts.waits_until(self))
	var asleep := not bool(rec.awake) and String(rec.get("doing", "")) == "rest"
	if String(row.get("gait", "")) == "sneak":
		return SNEAK_WAKES_M if asleep else sees * 0.5
	return (sees * 0.75 if asleep else sees) * float(row.get("scent", 1.0))      # cloud WE: fog and storm hide him from it


func _ai_step(rows: Array, out: Dictionary) -> void:
	var k := float((rows[0] as Dictionary).get("scent", 1.0)) if not rows.is_empty() else 1.0
	for rec: Dictionary in occupants:
		(rec.ai as MonsterAI).sight_k = k
	if not warn.is_empty() and mood != "angry":
		_warn_step(rows)
	if not arts.is_empty():
		WildArts.step(self, rows)
	super._ai_step(rows, out)
	if gives_up:
		for rec: Dictionary in occupants:
			if bool(rec.alive) and bool(rec.awake):
				_let_go(rec, rows)
	for rec: Dictionary in occupants:
		if bool(rec.alive) and not bool(rec.awake) and mood == "":
			_live(rec)


const FLED_M := 9.0                   # who has fled this far and
const FLED_S := 5.0                   # is let be so long has got away: it forgets him and goes home
const STUCK_S := 2.0                  # who flees and gets no further turns on him instead,
const DIVES_S := 8.0                  # for so long
var gives_up := true

## A hurt one knew its enemy at any distance: it fled to the edge of its ground and hung there for good, out of reach.
func _let_go(rec: Dictionary, rows: Array) -> void:
	var ai: MonsterAI = rec.ai
	var step := 1.0 / AI_HZ
	if ai.state != &"flee" or ai.hp < float(rec.get("fled_hp", ai.hp)):
		rec["fled_s"] = 0.0
		rec["held_s"] = 0.0
	rec["fled_hp"] = ai.hp
	if ai.state != &"flee":
		return
	var here := cell_to_world(rec.cell)
	var d := _nearest_pos(rec, rows).distance_to(here)
	rec["fled_s"] = float(rec.get("fled_s", 0.0)) + (step if d > FLED_M else 0.0)
	rec["held_s"] = float(rec.get("held_s", 0.0)) + step if here.distance_to(rec.get("fled_at", here) as Vector3) < 0.05 else 0.0
	rec["fled_at"] = here
	if float(rec.fled_s) > FLED_S:
		rec.hurt_by_slot = -1
	if float(rec.held_s) > STUCK_S and d < LEASH_M:
		rec["held_s"] = 0.0
		ai.cornered_steps = int(DIVES_S * AI_HZ)


## Until it is angry a beast that warns does nothing but what _warn_step tells it.
func _step_one(rec: Dictionary, rows: Array, out: Dictionary, may_sense: bool) -> bool:
	if not warn.is_empty() and mood != "angry":
		return false
	if arts.has("grave") and WildArts.held_off(self, rec, rows):
		return false
	if smoke_s > 0.0 and WildArts.goes_round(self, rec, rows):
		return false
	return super._step_one(rec, rows, out, may_sense)


## Whom smoke hides from him he cannot keep his eyes on.
func get_lock_on_candidates(slot: int = 0, lockable_only := true) -> Array:
	var out := super.get_lock_on_candidates(slot, lockable_only)
	if smoke_s <= 0.0:
		return out
	var hero := _row_for(_rows, slot).get("actor") as RigActor
	if hero != null and is_instance_valid(hero):
		for row: Dictionary in out:
			if bool(row.valid) and WildArts.hidden(self, hero.global_position, row.pos as Vector3):
				row.valid = false
	return out


func _damage_occupant(rec: Dictionary, raw: float, dtype: String, slot: int, dir: Vector3, hit_stop_ms: int, source: String, poise_dmg := 0.0, contact: Variant = null) -> Dictionary:
	if (arts.get("undone_by", []) as Array).has(dtype):
		raw = maxf(raw, 1.0e5)                # water on a whirl of grit: it falls where it stands
	if arts.has("grave"):
		raw = WildArts.by_daylight(self, rec, raw, dtype)
	return super._damage_occupant(rec, raw, dtype, slot, dir, hit_stop_ms, source, poise_dmg, contact)


## One step of the warning, for all of them together. It stands tall and huffs while he is near; who comes on, waits it out or
## runs is charged, once, and the charge stops short of him; who still does not go is fought. Who backs away is let go at
## every point before that.
func _warn_step(rows: Array) -> void:
	var first := {}
	for rec: Dictionary in occupants:
		if not bool(rec.alive):
			continue
		if first.is_empty():
			first = rec
		if int(rec.hurt_by_slot) >= 0:
			_turn_on_him()
			return
	if first.is_empty():
		return
	var row := {}
	var d := INF
	for r: Dictionary in rows:
		var who := r.get("actor") as RigActor
		if who == null or not is_instance_valid(who) or who.is_down() or bool(r.get("untouchable", false)):
			continue
		for rec: Dictionary in occupants:
			var dd := cell_to_world(rec.cell).distance_to(who.global_position) if bool(rec.alive) else INF
			if dd < d:
				d = dd
				row = r
	var step := 1.0 / AI_HZ
	var near := float(warn.get("near_m", 6.0))
	var sees := float(warn.get("warn_m", 15.0)) * (0.5 if String(row.get("gait", "")) == "sneak" else 1.0)
	var his := (row.actor as RigActor).global_position if not row.is_empty() else Vector3.INF
	_mood_t += step
	match mood:
		"":
			if d <= sees:
				_set_mood("warn")
				_bluffs = int(warn.get("bluffs", 1))
				for rec: Dictionary in occupants:
					rec["from"] = Vector3(rec.cell)
		"warn":
			if d > float(warn.get("warn_m", 15.0)) * 1.25:
				_set_mood("")
			else:
				if d > _mood_d + 0.02:
					_mood_t = maxf(0.0, _mood_t - 2.0 * step)              # he is going: it waits
				var runs := String(row.get("gait", "")) in ["run", "sprint"] and d < near * 1.8 and absf(d - _mood_d) > 0.2
				if _mood_t > 1.2 and (d < near or runs or _mood_t > float(warn.get("patience_s", 8.0))):
					if _bluffs > 0:
						_bluffs -= 1
						_set_mood("charge")
					elif not runs:
						_turn_on_him()
						return
		"charge":
			var from := Vector3(first.cell)
			var to := world_to_cell(his) - from if his.is_finite() else Vector3.ZERO
			to.y = 0.0
			var left := to.length() * S - float(warn.get("stops_m", 2.6))
			if left <= 0.05 or _mood_t > 3.5 or not his.is_finite():
				_set_mood("held")
			else:
				first.cell = _move_clamped(first, from, from + to.normalized() * minf(left, float(warn.get("charge_mps", 4.6)) * step) / S)
				if Vector3(first.cell).distance_to(from) < 0.2:
					_set_mood("held")                              # something is in its way
		"held":
			if _mood_t > 1.4:
				_set_mood("back")
		"back":
			var here := Vector3(first.cell)
			var home := (first.get("from", here) as Vector3) - here
			home.y = 0.0
			if _mood_t > 4.0 or home.length() * S < 0.4 or d > near * 1.3:
				_set_mood("warn")
			else:
				first.cell = _move_clamped(first, here, here + home.normalized() * minf(home.length(), 0.9 * step / S))
	_mood_d = d
	lone_s = lone_s + step if mood == "" and d > float(warn.get("warn_m", 15.0)) * 1.25 + 4.0 else 0.0
	for rec: Dictionary in occupants:
		if not bool(rec.alive):
			continue
		rec["shows"] = _shown(rec, is_same(rec, first))
		if mood != "" and his.is_finite():
			_face(rec, his)


func _set_mood(to: String) -> void:
	mood = to
	_mood_t = 0.0
	if to == "warn" or to == "charge":
		warned.emit(species, cell_to_world(occupants[0].cell) if not occupants.is_empty() else centre, to)


## The clip a body shows in this mood; the pack stands while its leader charges.
func _shown(rec: Dictionary, leads: bool) -> String:
	var c: Dictionary = warn.get("shows", {}) as Dictionary
	match mood:
		"warn", "held":
			return String(c.get(mood, "threat"))
		"charge":
			return String(c.get("charge", "charge")) if leads else String(c.get("warn", "threat"))
		"back":
			return String(c.get("back", "walk")) if leads else String(c.get("warn", "threat"))
	return ""


## No more warnings: they fight by the same rules as everybody, and go on doing so.
func _turn_on_him() -> void:
	mood = "angry"
	for rec: Dictionary in occupants:
		rec["shows"] = ""
		rec["met"] = true
		if bool(rec.alive):
			rec.awake = true


## What it does with nobody about.
func _live(rec: Dictionary) -> void:
	if life.is_valid():
		life.call(rec)
		return
	var uid := int(rec.uid)
	if buried(rec) or posmod(uid, 3) == 0 and not bool(CreatureLibrary.spec_of(String(rec.figure)).get("burrows", false)):
		rec.doing = "rest"
		return
	var a: Dictionary = _amble.get(uid, {"n": 0, "wait": 2.0 + float(uid % 5), "to": Vector3(rec.home)})
	_amble[uid] = a
	var d := Vector3(float(a.to.x) - float(rec.cell.x), 0.0, float(a.to.z) - float(rec.cell.z))
	if float(a.wait) > 0.0:
		a.wait = float(a.wait) - 1.0 / AI_HZ
		rec.doing = "feed" if posmod(uid + int(a.n), 3) == 1 else "stand"
		if float(a.wait) <= 0.0:
			a.n = int(a.n) + 1
			var ang := RealmRng.draw_float_range(world_seed, uid, RealmRng.STREAM_MON_SPAWN, 9000 + int(a.n), 0, 0.0, TAU)
			var r := RealmRng.draw_float_range(world_seed, uid, RealmRng.STREAM_MON_SPAWN, 9000 + int(a.n), 1, 1.0, 6.0)
			a.to = Vector3(rec.home) + Vector3(cos(ang), 0.0, sin(ang)) * r / S
		return
	rec.doing = "walk"
	if d.length() < 3.0 or int(a.get("stuck", 0)) > 12:
		a.wait = 5.0 + RealmRng.draw_float_range(world_seed, uid, RealmRng.STREAM_MON_SPAWN, 9000 + int(a.n), 2, 0.0, 9.0)
		a.stuck = 0
		return
	var before := Vector3(rec.cell)
	rec.cell = _move_clamped(rec, before, before + d.normalized() * minf(d.length(), AMBLE_MPS / AI_HZ / S))
	a.stuck = int(a.get("stuck", 0)) + 1 if Vector3(rec.cell).distance_to(before) < 0.2 else 0
	rec.yaw = lerp_angle(float(rec.yaw), atan2(d.x, d.z), 0.35)


## The one body here stands where and as a beast of the herds stood (BeastHunt): the same place, turn and size.
func stand_as(at: Vector3, yaw: float, k: float) -> void:
	var rec: Dictionary = occupants[0]
	var c := world_to_cell(at)
	rec.cell = c
	rec.home = c
	rec.yaw = yaw
	rec["drawn_yaw"] = yaw
	rec.size_k = k
	rec.coat = 0
	(rec.ai as MonsterAI).cell_pos = c


## It was hurt before it turned on him.
func hurt_before(by: float, slot: int) -> void:
	var rec: Dictionary = occupants[0]
	var ai: MonsterAI = rec.ai
	ai.hp = maxf(1.0, ai.hp - by)
	rec.hurt_by_slot = maxi(0, slot)
	_turn_on_him()


## Whether a beast of the wild that is up and about (it hunts, or walks its round; not one asleep, nor a dead one) is within `m` of
## `pos`. What can wait waits then (a notice), and who has feet uses them. Asked of the lairs that stand now, a handful: cheap.
const QUIET_M := 60.0
static func at_hand(lv: Node, pos: Vector3, m := QUIET_M) -> bool:
	var w: Variant = lv.get(&"world") if is_instance_valid(lv) else null
	var wild: Variant = (w as Object).get(&"wild_monsters") if w is Object and is_instance_valid(w) else null
	return wild is WildMonsters and is_instance_valid(wild) and (wild as WildMonsters).all().any(func(b: WildBestiary) -> bool: return b.up_near(pos, m))


func up_near(pos: Vector3, m: float) -> bool:
	for rec: Dictionary in occupants:
		if bool(rec.alive) and (bool(rec.awake) or String(rec.get("doing", "rest")) in ["walk", "stand"]) and cell_to_world(rec.cell).distance_to(pos) < m:
			return true
	return false


## Metres from `p` to the nearest of them alive (INF when none is).
func nearest_m(p: Vector3) -> float:
	var best := INF
	for rec: Dictionary in occupants:
		if bool(rec.alive):
			best = minf(best, cell_to_world(rec.cell).distance_to(p))
	return best
