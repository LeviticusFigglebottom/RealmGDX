class_name LordEvent
extends RefCounted
## A lord's fight as an event (docs/cloud/db/LORDS_THREE.md): his arrival, strokes that do something to the pieces of his hall
## (LordPieces), a charge, a phase that begins by a deed, and his end. Only where his row in bosses.json has a `hall` and the place he
## stands in was laid out with the pieces it `needs` (DbBossBook.card lays the hall's strokes and phases over his own); anywhere else he
## fights as he always did. DbBossLive owns it and asks: `holds` before the fight, `begin`, `tick` with the fight's clock, `ended`.
##   hall {needs, arrival {up_s, near, to_s, first, again_s}, strokes, phases, charge {from_m, to_m, mps, every_s, slam_s, miss_s},
##         stuck_s, roof {his_s: the first stone, on him alone, stones: how many, stone_m, stone_warn_s, stones_every_s, ways_m, warn_s: the words, arms_s: how long he is at it when he tears one out, lord, lord_first: the first of them, lord_torn: over the pillar he tore out, others, hero, tear_s}, care {blows, back_m, mps, for_s}, most_down, end}
##   a phase: own (its own move), shows (how often it comes before the part can end), strokes [ids], breaks [ids of strokes and "charge" that work on pieces], charge (he may), deed {down: n}, tears (he takes a pillar in hand)

const S := 0.0625

var live: DbBossLive
var pieces: LordPieces
var H: Dictionary
var by_deed := false                      # the phase that begins now begins by what became of the hall, not by blows
var arriving := ""                       # "" | "still" | "up" | "to" | "first"
var charging := ""                       # "" | "scrape" | "run"
var stone: Array = []                    # [x, z, yaw] where he stands as a pillar for good
var seen_before := false
var _until := 0.0
var _way: Dictionary = {}
var _goal := ""
var _dir := Vector3.ZERO
var _ran := 0.0
var _run_to := 0.0
var _to_him := 0.0
var _hit: Dictionary = {}                # slots his charge has met
var _next_charge := 0.0
var _landing := ""                       # the stroke now on his body, until it lands
var _was := 0.0
var _kept_off := 0.0                     # so long a pillar has stood between them, near him
var _at_stone := false                   # the stroke on him is meant for the pillar
var _by_stone := false
var _stone_at := -1.0


static func make(of_live: DbBossLive, drawn := false) -> LordEvent:
	var hall: Dictionary = (of_live.card.def as Dictionary).get("event", {})
	if hall.is_empty():
		return null
	var n: LordEvent = LordEvent.new()
	match String(hall.get("play", "")):
		"roost":
			n = LordRoost.new()
		"sluice":
			n = LordSluice.new()
		"ship":
			n = (load("res://world/dungeons/db/lord_ship.gd") as GDScript).new() as LordEvent
		"blight":
			n = (load("res://world/dungeons/db/lord_blight.gd") as GDScript).new() as LordEvent
		"sheets":
			n = (load("res://world/dungeons/db/lord_sheets.gd") as GDScript).new() as LordEvent
		"sees":
			n = (load("res://world/dungeons/db/lord_sees.gd") as GDScript).new() as LordEvent
		"writes":
			n = (load("res://world/dungeons/db/lord_writes.gd") as GDScript).new() as LordEvent
		"bier":
			n = (load("res://world/dungeons/db/lord_bier.gd") as GDScript).new() as LordEvent
	n.live = of_live
	n.H = hall
	var saved := read(of_live._save(), of_live.site_id)
	n.seen_before = saved.has("seen")
	n.pieces = LordPieces.make(of_live, saved, drawn)
	if n.pieces != null:
		of_live.add_child(n.pieces)
		n.pieces.fell.connect(n._roof_down)
	n.lay(saved, drawn)
	if saved.has("stone"):
		n.stone = String(saved.stone).split_floats("_")
		n._stand_as_stone()
	elif not of_live.boss_rec().is_empty() and of_live.resumed > 0 and not of_live.finished:
		n._goes_on(saved)
	elif not of_live.boss_rec().is_empty() and of_live.resumed == 0 and not of_live.finished and of_live.fight != null:
		n._waits(saved)
	return n


## What an event keeps of its hall that is no piece of LordPieces, before anything of it is asked.
func lay(_saved: Dictionary, _drawn: bool) -> void:
	pass


# ------------------------------------------------------------------ what his body is to show

## rec.show {clip, from, s, dead} (agreed with the creatures' lane, 29 December): the clip `clip` once over `s` seconds of the fight's
## time from `from` on, its last moment held until this is gone or another; a loop has s 0. It goes before every other pose. `dead`: it
## is his death, and goes before the bestiary's own as well.
## A body without that clip shows its common poses: the fight does not wait for one.
static var has_clip := Callable()        # (species: String, clip: String) -> bool: a test's; unset: what the body's file says
static var draw_still := Callable()      # (parent: Node3D, body: String, clip: String, at: Vector3, yaw: float) -> bool: a test's; unset: LordShow.stand_still where it is there, else the boxes
var _show_till := -1.0

func _show(rec: Dictionary, clip: String, s := 0.0, for_s := -1.0, dead := false) -> void:
	_show_till = live.best.sim_time + for_s if for_s > 0.0 else -1.0
	if clip == "":
		rec.erase("show")
	else:
		rec["show"] = {clip = clip, from = live.best.sim_time, s = s, dead = dead}


static func clip_of(rec: Dictionary) -> String:
	return String((rec.get("show", {}) as Dictionary).get("clip", ""))


## Has his body that end of its own? Its file says so (data/creatures/<body>.json, `ends`: the clips a dead one shows).
func _drawn_as(rec: Dictionary, clip: String) -> bool:
	if has_clip.is_valid():
		return bool(has_clip.call(String(rec.get("species", "")), clip))
	if String(rec.get("look_as", "")) != "":                 # a person: her look names them
		var of := _theirs(PEOPLE, &"ends")
		return of.is_valid() and (of.call(String(rec.species), String(rec.look_as)) as Array).has(clip)
	return (_body(rec).get("ends", []) as Array).has(clip)


## What the file of his body says of it: {ends, fire}.
static func _body(rec: Dictionary) -> Dictionary:
	var f := "creatures/%s.json" % String(rec.get("figure", rec.get("species", "")))
	if not _bodies.has(f):
		var v: Variant = DataRoot.load_json(f) if FileAccess.file_exists(DataRoot.dir().path_join(f)) else {}
		var d: Dictionary = v if v is Dictionary else {}
		_bodies[f] = {ends = d.get("ends", []), fire = d.has("fire")}
	return _bodies[f]

static var _bodies := {}                 # body file -> what this class asks of it

const PEOPLE := "res://world/dungeons/person_foe.gd"
const BODIES := "res://creatures/lord_show.gd"

## A static function of the creatures' lane, invalid where their script is not there or has none of that name (it comes with their batch 11).
static func _theirs(path: String, fn: StringName) -> Callable:
	var sc := load(path) as GDScript if ResourceLoader.exists(path) else null
	if sc == null or not sc.get_script_method_list().any(func(m: Dictionary) -> bool: return m.name == fn):
		return Callable()
	return Callable(sc, fn)


## May this ending be had now? (Beside what the fight's own rules say.)
func end_open(_id: String) -> bool:
	return true


## He has gone by an ending, not by a blow.
func let_go(_result: String) -> void:
	pass


## Before anybody has come: how he is there, or is not.
func _waits(_saved: Dictionary) -> void:
	arriving = "still"
	_stands_far(live.boss_rec())
	_show(live.boss_rec(), "pillar")
	live.boss_rec()["db_seated"] = true


const FAR_MORE_M := 3.0                  # so much more than the reach at which he wakes lies between the door and him

## He stands across the hall from the door, not beside it: else he wakes as one comes in, and nobody has taken him for a pillar.
func _stands_far(rec: Dictionary) -> void:
	var door := _door_cell()
	if live.best.paths == null or not door.is_finite():
		return
	var want := (float((H.get("arrival", {}) as Dictionary).get("near", 9.0)) + FAR_MORE_M) / S
	if (rec.cell as Vector3).distance_to(door) >= want:
		return
	var mid := live.best.world_to_cell(live._centre_world())
	var on := ((mid - door) * Vector3(1, 0, 1)).normalized()
	var got := Vector3.INF
	for k: float in [120.0, 96.0, 72.0, 48.0, 24.0, 0.0]:
		for side: float in [0.0, 40.0, -40.0]:
			var c := live.best.paths.roomy(mid + on * k + on.rotated(Vector3.UP, PI * 0.5) * side, live.best._wide(rec))
			if c.is_finite() and in_hall(c) and pieces.standing().all(func(id: String) -> bool: return _middle(id).distance_to(c) > 32.0) \
					and (not got.is_finite() or c.distance_to(door) > got.distance_to(door)):
				got = c
	if got.is_finite() and got.distance_to(door) > (rec.cell as Vector3).distance_to(door):
		rec.cell = got
		rec.home = got
		live.best._face(rec, live.best.cell_to_world(door))


## Where one comes into his hall, in cells; INF when the plan does not say.
func _door_cell() -> Vector3:
	if (live.plan.get("levels", []) as Array).is_empty():
		return Vector3.INF
	var tree := SiteMission._tree(SiteMission.graph(live.plan), String((live.plan.levels[0] as Dictionary).entry))
	return SceneParts._door(live.plan, live.built, tree, String(live.card.room))


# ------------------------------------------------------------------ what the save knows

## {piece id: state, "seen": "1", "stone": "x_z_yaw", "hp": share} of `site_id`.
static func read(save: SiteDungeonSave, site_id: String) -> Dictionary:
	var out := {}
	for t: Variant in (save.site_state(site_id).get("boss_hall", []) as Array) if save != null else []:
		out[String(t).get_slice("=", 0)] = String(t).get_slice("=", 1)
	return out


func write() -> void:
	var sess := live._session()
	if sess == null or not sess.has_method(&"submit_sim_command"):
		return
	var tags: Array = []
	var st := pieces.to_save() if pieces != null else {}
	for id: String in st:
		tags.append("%s=%s" % [id, st[id]])
	if not stone.is_empty():
		tags.append("stone=%.1f_%.1f_%.3f" % stone)
	if live.engaged or seen_before:
		tags.append("seen=1")
	tags.append_array(_own_tags())
	var rec := live.boss_rec()
	if live.engaged and not live.finished and not rec.is_empty() and live.fight.phase > 0:
		tags.append("hp=%.3f" % ((rec.ai as MonsterAI).hp / maxf((rec.ai as MonsterAI).max_hp, 1.0)))
	tags.sort()
	sess.call(&"submit_sim_command", 0, &"site_dungeon_progress", {site_id = live.site_id, action = "boss_hall", arg = ";".join(PackedStringArray(tags))})


## A load in the middle of the fight.
func _goes_on(_saved: Dictionary) -> void:
	if bool(live.fight.phase_row().get("tears", false)):
		live.boss_rec()["in_hand"] = "pillar"


## What else of this lord the save keeps ("<word>=<value>").
func _own_tags() -> Array:
	return []


## Where a man who knows this lord would stand now, in cells; INF when any place is as good. (For the proof bots; a person sees it.)
func cover(_me: Vector3, _by_pieces := true) -> Vector3:
	return Vector3.INF


## A point of his own (DbBossLive.use): {text}.
func used(_pid: String) -> String:
	return ""


# ------------------------------------------------------------------ his arrival

## Before the fight: true while nothing about him says that he is one (he stands among the pillars like another).
func holds(who: Dictionary) -> bool:
	if arriving != "still":
		return false
	var a := who.get("actor") as Node3D
	if a == null:
		return true
	var rec := live.boss_rec()
	var near := float((H.get("arrival", {}) as Dictionary).get("near", 9.0))
	return a.global_position.distance_to(live.best.cell_to_world(rec.cell as Vector3)) > near


func begin(who: Dictionary) -> void:
	if arriving != "still":
		return
	var rec := live.boss_rec()
	arriving = "up"
	var A: Dictionary = H.get("arrival", {})
	_until = live.best.sim_time + float(A.get("again_s" if seen_before else "up_s", 2.6))
	rec["db_seated"] = true
	rec["rises"] = {from = live.best.sim_time, s = _until - live.best.sim_time}
	_show(rec, "rise", _until - live.best.sim_time, _until - live.best.sim_time)
	if not who.is_empty():
		live.best._face(rec, (who.actor as Node3D).global_position)
	_say_hall("arrives")
	live._cue(0, "arrival")
	write()


## His stroke is meant for a pillar: he does not turn after the hero.
func at_stone() -> bool:
	return arriving != "" or _at_stone


## A blow that lands on him before he is done puts an end to his arrival: he fights.
func struck() -> void:
	if arriving != "":
		_free()


func _free() -> void:
	arriving = ""
	var rec := live.boss_rec()
	rec["db_seated"] = false
	rec.erase("rises")
	_show(rec, "")
	_next_charge = live.best.sim_time + 4.0


## He walks along `way` at `mps` for `dt` seconds. (The bestiary's own step is a tenth of a second long whoever asks for it, and this is asked every frame.)
func _goes(rec: Dictionary, way: Dictionary, mps: float, dt: float) -> void:
	if dt > 0.0:
		live.best._along(rec, way, mps * dt * DungeonBestiary.AI_HZ)


func _arrive(rec: Dictionary, now: float, dt: float) -> void:
	var A: Dictionary = H.get("arrival", {})
	match arriving:
		"up":
			if now >= _until:
				_goal = _nearest(rec) if not seen_before else ""
				if _goal == "":
					_free()
					return
				arriving = "to"
				_until = now + float(A.get("to_s", 4.0))
				_way = {}
		"to":
			var at := _middle(_goal)
			live.best._face(rec, live.best.cell_to_world(at))
			if pieces.met(rec.cell, float(rec.yaw), _reach(rec) * 0.8, 40.0, "stroke") == _goal:
				arriving = "first"
				_wind_up(rec, String(A.get("first", "")), now)
				_until = now + float(rec.hold_t)
			elif now >= _until:
				_free()
			else:
				if _way.is_empty():
					_way = {way = live.best.paths.way(rec.cell, at, live.best._wide(rec)), i = 0}
				_goes(rec, _way, DungeonBestiary.AI_WALK_MPS * maxf(1.0, float(rec.pace)), dt)
		"first":
			if now >= _until:
				_free()
				_lands(rec, String(A.get("first", "")))


func _nearest(rec: Dictionary) -> String:
	var got := ""
	var bd := INF
	for id: String in pieces.standing():
		var d := _middle(id).distance_to(rec.cell as Vector3)
		if d < bd:
			bd = d
			got = id
	return got


func _middle(id: String) -> Vector3:
	var p: Dictionary = pieces.specs[id]
	return Vector3(float(p.at[0]), pieces._floor, float(p.at[1]))


## How far his arm goes, in cells from his middle, with the stroke now on him.
func _reach(rec: Dictionary) -> float:
	return (float(rec.radius) + float(rec.reach_m) + float(rec.get("blow_reach_add_m", 0.0)) + 0.35) / S


# ------------------------------------------------------------------ the fight

func tick(rec: Dictionary, who: Dictionary, now: float) -> void:
	var dt := clampf(now - _was, 0.0, 0.2) if _was > 0.0 else 0.0
	_was = now
	_keeps_roofs_off(rec, now)
	pieces.tick(now, _roof_on)
	if _show_till > 0.0 and now >= _show_till:
		_show(rec, "")
	if live.finished:
		if _stone_at > 0.0 and now >= _stone_at:
			_stone_at = -1.0
			_turns_to_stone(rec)
		if bool((rec.get("show", {}) as Dictionary).get("dead", false)) and _drawn_as(rec, clip_of(rec)):
			rec.corpse_t = minf(float(rec.corpse_t), 0.5)         # (the floor does not take one who is stone)
		return
	_keeps_on(rec)
	if arriving != "":
		_arrive(rec, now, dt)
		return
	if not _tearing.is_empty():
		_tears(rec, now, dt)
		return
	if charging != "":
		_charge(rec, who, now, dt)
		return
	# a stroke that works on pieces: he has let it go
	var cur := String(live._cur.get("stroke", ""))
	if float(rec.hold_t) > 0.0 and cur != "":
		_landing = cur
	elif _landing != "" and float(rec.hold_t) <= 0.0:
		var st := _landing
		_landing = ""
		if _at_stone:
			_at_stone = false
			rec["db_seated"] = false
		var forced := _forced
		_forced = false
		if forced:
			rec["db_seated"] = false
		if String(rec.reel_kind) != "staggered":
			if forced and not who.is_empty():
				_strikes_himself(rec, who, st)
			_saw(st)
			_lands(rec, st)
			_throws_stones(rec, st, who, now)
	if _holds_his_hall(rec, who, now, dt) or _comes_to_it(rec, who, now) or _gives_ground(rec, who, now, dt) or _loses_patience(rec, who, now, dt):
		return
	if bool(live.fight.phase_row().get("charge", false)) and now >= _next_charge and not who.is_empty() and _may_charge(rec, who):
		_scrape(rec, who, now)


## A lord does not leave the hall that was made for him, whoever draws him: he stops at its edge. Who stays outside for longer than a
## moment is not waited for either: he goes back to where nobody at the door sees him, and stands there until somebody comes in.
var _inside := Vector3.INF
var _out_s := 0.0
var _off_to: Dictionary = {}             # {to, way}
static var planted_roams := false        # (test: he follows anybody anywhere)

func in_hall(c: Vector3) -> bool:
	var rm: Dictionary = (live.built.rooms as Dictionary)[String(live.card.room)]
	var o: Vector3i = live.built.get("origin", Vector3i.ZERO)
	return c.x >= rm.lo.x - o.x and c.x < rm.hi.x - o.x and c.z >= rm.lo.z - o.z and c.z < rm.hi.z - o.z


func _holds_his_hall(rec: Dictionary, who: Dictionary, now: float, dt: float) -> bool:
	if planted_roams:
		return false
	if in_hall(rec.cell as Vector3):
		_inside = rec.cell
	elif _inside.is_finite():
		rec.cell = _inside
	var there := false                                    # (anybody: of two players one may stand at the door, and nearer)
	for row: Dictionary in live.best._rows:
		var a := row.get("actor") as RigActor
		there = there or a != null and is_instance_valid(a) and not a.is_down() and not bool(row.get("untouchable", false)) and in_hall(live.best.world_to_cell(a.global_position))
	_out_s = 0.0 if there else _out_s + dt
	if there or _out_s < 1.5 or float(rec.hold_t) > 0.0 or (rec.ai as MonsterAI).state == &"telegraph":
		if not _off_to.is_empty():
			_off_to = {}
			rec["db_seated"] = false
			_next_charge = maxf(_next_charge, now + 1.5)
		return false
	if _off_to.is_empty():
		var hero := live.best.world_to_cell((who.actor as Node3D).global_position) if not who.is_empty() else rec.cell as Vector3
		var at := out_of_sight(rec, hero)
		_off_to = {to = at, way = live.best.paths.way(rec.cell, at, live.best._wide(rec)) if live.best.paths != null and at.is_finite() else PackedVector3Array(), i = 0}
		rec["db_seated"] = true
		live._cue(live.fight.phase, "goes_back")
	if at_rest(rec):
		return true
	rec.reel_t = 0.0
	_goes(rec, _off_to, 3.0, dt)
	return true


## While he goes back and looks he has his arm before his face: a blow of a hand's weapon finds that, not him.
func guard_k() -> float:
	if not _tearing.is_empty():
		return float((H.get("care", {}) as Dictionary).get("tears_k", 0.35))      # his back is to them, and his mind on the pillar: the way into his last part is not its end
	if _back.is_empty() and _roof_over == "":
		return 1.0
	_meets_blow(live.boss_rec())
	return float((H.get("care", {}) as Dictionary).get("guard_k", 0.4))


## A blow that is met does not throw him off his feet either (asked just before it is reckoned; `_counts_blows` sets it right again).
func _meets_blow(rec: Dictionary) -> void:
	if float(rec.max_poise) > 0.0:
		rec.poise = float(rec.max_poise) + 1.0e4


func at_rest(rec: Dictionary) -> bool:
	return not _off_to.is_empty() and (not (_off_to.to as Vector3).is_finite() or (_off_to.to as Vector3).distance_to(rec.cell as Vector3) < 6.0)


## The nearest place of the hall that nobody at `from` can see, else the one farthest from him.
func out_of_sight(rec: Dictionary, from: Vector3) -> Vector3:
	var rm: Dictionary = (live.built.rooms as Dictionary)[String(live.card.room)]
	var o: Vector3i = live.built.get("origin", Vector3i.ZERO)
	var best_at := Vector3.INF
	var least := INF
	for x in range(rm.lo.x - o.x + 14, rm.hi.x - o.x - 13, 10):
		for z in range(rm.lo.z - o.z + 14, rm.hi.z - o.z - 13, 10):
			var c := Vector3(x, (rec.cell as Vector3).y, z)
			if live.best.paths == null or not live.best.paths.room_at(c, live.best._wide(rec)):
				continue
			var cost := c.distance_to(rec.cell as Vector3) if live.best.wall_between(c, from) else 10000.0 - c.distance_to(from)
			if cost < least:
				least = cost
				best_at = c
	return best_at


## He does not stand and be hewn at, and with every piece of roof that has come down he is more careful. After so many blows he goes back
## out of reach, his face to who struck him, looks a moment, and comes again from there (his charge, while he has it). `hall.care`
## {blows [with the roof whole, after one fall, after two], back_m, mps, for_s, looks_s, guard_k: what a blow is worth meanwhile, from_m: so near he may still charge, meets_m: so near he does not wait longer}; a phase he was brought to by blows counts for as much as a fall.
var _bled := 0                           # blows since he last went back
var _hp_was := -1.0
var _back: Dictionary = {}               # {way, until}
var _torn := ""                          # the pillar he took in hand
var _held_until := -1.0                  # the room holds him till then
static var planted_bold := false         # (test: he never does)

## Each part of his fight has a move of its own (a phase's `own`, a stroke or "charge"), seen `shows` times before the part can end: once
## to learn it, once to use it (the lead, 30 December). Until then no blow takes him past the part's end; at it he has had enough, and
## goes back out of reach. The end comes down in steps, a showing at a time (of two: half the part's health before the second), so that every
## opening pays (CREATURES, 30 December). What the room does to him counts always: that is the player's own doing.
var _part_from := 1.0                    # his health as this part began, a share of the whole
## What a fight says of itself afterwards, in numbers (the bots' tables); `times`: how often his own move was begun.
func tally() -> Dictionary:
	return {}


var _shown_own := 0                      # how often this part's own move has been carried out
static var planted_cut_short := false    # (test: the parts end by his health alone)

func owes() -> bool:
	var row := live.fight.phase_row()
	return not planted_cut_short and not _let_off and String(row.get("own", "")) != "" and _shown_own < int(row.get("shows", 2))


func _new_part(rec: Dictionary) -> void:
	_shown_own = 0
	var ai := rec.get("ai") as MonsterAI
	_part_from = ai.hp / maxf(ai.max_hp, 1.0) if ai != null else 1.0
	_let_off = false
	_at_floor = -1.0
	_back_at = -1
	_made_room = false
	rec.erase("hp_floor")


func _saw(move: String) -> void:
	if move == String(live.fight.phase_row().get("own", "")):
		_shown_own += 1
		_made_room = false


func _keeps_on(rec: Dictionary) -> void:
	var ai := rec.ai as MonsterAI
	var phs := live.fight.phases()
	var ends := float((phs[live.fight.phase + 1] as Dictionary).at) + 0.004 if live.fight.phase + 1 < phs.size() else 0.02
	if not owes():
		rec.erase("hp_floor")
		if _deed_due and live.best.sim_time >= _held_until:      # a deed that would have ended the part while it still owed its move
			_deed_due = false
			by_deed = true
			live._phases(live.fight.on_deed({"down": pieces.count(LordPieces.DOWN)}), maxi(0, int(rec.get("hurt_by_slot", 0))))
			by_deed = false
		return
	var shows := maxi(1, int(live.fight.phase_row().get("shows", 2)))
	var least := ai.max_hp * (ends + maxf(0.0, _part_from - ends) * float(maxi(0, shows - 1 - _shown_own)) / float(shows))
	var earned := _roof_over == "" and live.best.sim_time < _held_until      # (stunned at a pillar, against a wall: that is the hero's own doing, and pays down to the part's end)
	if earned:
		least = ai.max_hp * ends
	rec["turned_as"] = String((H.get("care", {}) as Dictionary).get("turned_as", "metal"))      # (what a blow that does nothing now rings on)
	rec["hp_floor"] = minf(least, ai.hp)       # (what the room took from him is not given back)
	if ai.hp > least + 0.5 or earned:
		_at_floor = -1.0
	else:
		# He goes back out of reach, and comes again with what he owes. Without a charge that is once for each showing: told to at every
		# step, he went round the hall before the player until the part let him off (CREATURES played it, 30 December: 21 s).
		if _back.is_empty() and (_meets_him() or _back_at != _shown_own or planted_goes_round):
			_bled = 99
			_back_at = _shown_own
		if _at_floor < 0.0:
			_at_floor = live.best.sim_time
		elif live.best.sim_time - _at_floor > OWES_AT_MOST_S:      # it does not come, whatever the reason: nobody hews at one who cannot be hurt
			_let_off = true


var _deed_due := false
var _let_off := false                    # this part owes nothing more
var _at_floor := -1.0
var _back_at := -1                       # how often he had shown it when he last went back at the part's end
static var planted_goes_round := false   # (test: he goes back at every step)
const OWES_AT_MOST_S := 20.0


## Who cannot be hurt until he has shown his move is never kept from it (the lead, 30 December): chest to chest, in a corner, behind a
## pillar. When he has had enough and it has not come by itself, he does it from where he stands; and one who must run for it and has no
## room makes some, by a sweep that has its sign like any other and throws back whoever it finds (`care.makes_room`, a stroke of his).
## Found by CREATURES: walking to and fro in a corner, 1.5 m from the hero, he stood 22 s and could not be hurt.
const OWN_AFTER_S := 1.5
const WALKS_MORE_S := 1.0                # so long he may still be on his way back
var _made_room := false
var _forced := false                     # the stroke on him is none of the bestiary's: he strikes with it himself
static var planted_kept_from_it := false # (test: he waits for room, as he did)

func _comes_to_it(rec: Dictionary, who: Dictionary, now: float) -> bool:
	if planted_kept_from_it or _at_floor < 0.0 or now - _at_floor < OWN_AFTER_S or who.is_empty() or not owes():
		return false
	if float(rec.hold_t) > 0.0 or float(rec.reel_t) > 0.0 or (rec.ai as MonsterAI).state == &"telegraph":
		return false
	if not _back.is_empty():
		if now - _at_floor < OWN_AFTER_S + WALKS_MORE_S:
			return false
		_back = {}
		rec["db_seated"] = false
	return _own_now(rec, who, now)


## May he turn to a move of his own now? Between two strokes as well: toe to toe one wind-up follows on the last of the other, and who waited
## for a moment without either never came to it.
func _between(rec: Dictionary) -> bool:
	return float(rec.hold_t) <= 0.0 and live.best.sim_time >= live.turns_until and (float(rec.reel_t) <= 0.0 or float(rec.reel_t) < 0.14 and String(rec.reel_kind) != "staggered")


## ... and then his head is out of the stroke that was coming: else it fell without a sign when he was let go.
func _leaves_it(rec: Dictionary) -> void:
	rec.reel_t = 0.0
	if (rec.ai as MonsterAI).state == &"telegraph":
		(rec.ai as MonsterAI).call("_transition", &"stalk")


## He begins the move he owes. False: it is on its way by another road.
func _own_now(rec: Dictionary, who: Dictionary, now: float) -> bool:
	var own := String(live.fight.phase_row().own)
	var m := live.best.cell_to_world(rec.cell as Vector3).distance_to((who.actor as Node3D).global_position)
	var C: Dictionary = H.get("care", {})
	if own == "charge":
		var sweep := String(C.get("makes_room", ""))
		if m >= float(C.get("from_m", 2.5)) or _made_room or sweep == "":
			_scrape(rec, who, now)
			return true
		_made_room = true
		own = sweep
		_say_hall("makes_room")
	elif m > _reach(rec) * S + 1.0 and now - _at_floor < OWN_AFTER_S + 2.0:
		return false                           # (he is on his way to him)
	rec["db_seated"] = true
	live.best._face(rec, (who.actor as Node3D).global_position)
	_wind_up(rec, own, now)
	_landing = own
	_forced = true
	return true


func _strikes_himself(rec: Dictionary, who: Dictionary, st: String) -> void:
	var C: Dictionary = H.get("care", {})
	if _made_room and st == String(C.get("makes_room", "")):
		rec["blow_knock"] = float(C.get("throws", 6.0))
	live.best._blow(rec, who.actor as RigActor, float(((rec.ai as MonsterAI).species_data.get("stats", {}) as Dictionary).get("damage", 12.0)))
	rec.erase("blow_knock")


## The stroke that was on his body has fallen: what this part owes is counted, and one he was brought to himself he strikes himself.
## (For a lord whose event has a tick of its own; `busy`: what is on him now is no stroke of his rounds.)
func _lets_go(rec: Dictionary, who: Dictionary, busy := false) -> void:
	var cur := String(live._cur.get("stroke", ""))
	if busy:
		_landing = ""
	elif float(rec.hold_t) > 0.0 and cur != "":
		_landing = cur
	elif _landing != "" and float(rec.hold_t) <= 0.0:
		var st := _landing
		_landing = ""
		if _forced:
			rec["db_seated"] = false
		if String(rec.reel_kind) != "staggered":
			if _forced and not who.is_empty():
				_strikes_himself(rec, who, st)
			_saw(st)
		_forced = false


## A blow of a hand's weapon did nothing to him (DungeonBestiary: `blocked`): it sparks and rings, and once it is said why.
func turned_blow() -> void:
	_say_hall("turns_blows")


## Has he an answer to one who runs after him?
func _meets_him() -> bool:
	return bool(live.fight.phase_row().get("charge", false))


func _comes_again(rec: Dictionary, who: Dictionary, now: float) -> bool:
	if not _meets_him() or not _may_charge(rec, who, float((H.get("care", {}) as Dictionary).get("from_m", 2.5))):
		return false
	_scrape(rec, who, now)
	return true


func _counts_blows(rec: Dictionary) -> void:
	var hp := (rec.ai as MonsterAI).hp
	if _hp_was > 0.0 and hp < _hp_was - 0.01:
		_bled += 1
	_hp_was = hp
	rec.poise = minf(float(rec.poise), float(rec.max_poise))


func _gives_ground(rec: Dictionary, who: Dictionary, now: float, dt: float) -> bool:
	var C: Dictionary = H.get("care", {})
	_counts_blows(rec)
	var care := maxi(pieces.count(LordPieces.DOWN), live.fight.phase)
	if C.is_empty() or planted_bold:
		_bled = 0
		return false
	# an opening he gave himself ends with the last blow he will stand for; one the room made (his hands in the stone, his head
	# against a wall, the roof on him) holds as long as it holds
	if now < _held_until and _roof_over == "" and _bled >= int(C.get("held_blows", 3)):      # and even so he does not lie there and be hewn at: he throws the man off
		_held_until = now
	var busy := float(rec.hold_t) > 0.0 or now < _held_until or (rec.ai as MonsterAI).state == &"telegraph"
	if not _back.is_empty():
		var there := (_back.to as Vector3).distance_to(rec.cell as Vector3) < 6.0
		if there and not _back.has("looks"):          # there he stands a moment and looks for the next way in
			_back["looks"] = true
			_back["until"] = now + float(C.get("looks_s", 1.0))
		# whoever runs after him runs into his next charge
		var near := there and not who.is_empty() and live.best.cell_to_world(rec.cell as Vector3).distance_to((who.actor as Node3D).global_position) < float(C.get("meets_m", 5.0))
		if busy or float(rec.reel_t) > 0.0 or who.is_empty() or now >= float(_back.until) or near and _meets_him():
			_back = {}
			rec["db_seated"] = false
			return not busy and float(rec.reel_t) <= 0.0 and _comes_again(rec, who, now)
		if not there:
			_goes(rec, _back, float(C.get("mps", 3.6)), dt)
		live.best._face(rec, (who.actor as Node3D).global_position)
		return true
	var most: Array = C.get("blows", [5, 3, 2])
	if busy or who.is_empty() or _bled < int(most[mini(care, most.size() - 1)]):
		return false
	var hero := live.best.world_to_cell((who.actor as Node3D).global_position)
	var off := ((rec.cell as Vector3) - hero) * Vector3(1, 0, 1)
	var far := float(C.get("back_m", 7.5)) / S
	for less: float in [1.0, 0.7, 0.45]:                 # (cornered he takes what room there is, past the man if need be: else he would stand and never come to his own move)
		for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5, 2.2, -2.2, PI]:
			var to := hero + off.normalized().rotated(Vector3.UP, turn) * far * less
			to.y = (rec.cell as Vector3).y
			var at := live.best.paths.roomy(to, live.best._wide(rec)) if live.best.paths != null else Vector3.INF
			if not at.is_finite() or at.distance_to(hero) < far * less * 0.75 or live.best.wall_between(at, hero) or not in_hall(at):
				continue
			_bled = 0
			rec.reel_t = 0.0
			_back = {to = at, way = live.best.paths.way(rec.cell, at, live.best._wide(rec)), i = 0, until = now + float(C.get("for_s", 2.4))}
			rec["db_seated"] = true
			_say_hall("careful")
			live._cue(live.fight.phase, "gives_ground")
			return true
	_bled = 0                                # nowhere to go: he stays and fights
	return false


## Whoever keeps a pillar between them: he does not walk round it for ever, he strikes at the pillar. (Two who went round one were at it for good.)
func _loses_patience(rec: Dictionary, who: Dictionary, now: float, dt: float) -> bool:
	var st := String((H.get("arrival", {}) as Dictionary).get("first", ""))
	if who.is_empty() or float(rec.hold_t) > 0.0 or float(rec.reel_t) > 0.0 or (rec.ai as MonsterAI).state == &"telegraph" \
			or not ((live.fight.phase_row().get("breaks", []) as Array).has(st)) or pieces.count(LordPieces.DOWN) >= int(H.get("most_down", 3)):
		_kept_off = 0.0
		return false
	var hero := live.best.world_to_cell((who.actor as Node3D).global_position)
	var to := (hero - (rec.cell as Vector3)) * Vector3(1, 0, 1)
	var id := pieces.met(rec.cell, atan2(to.x, to.z), _reach(rec), 30.0, "stroke") if to.length() * S < 6.0 and live.best.wall_between(rec.cell, hero) else ""
	_kept_off = _kept_off + dt if id != "" else maxf(0.0, _kept_off - dt * 0.5)
	if _kept_off < float(H.get("patience_s", 1.2)) or id == "":
		return false
	_kept_off = 0.0
	_at_stone = true
	rec["db_seated"] = true
	live.best._face(rec, live.best.cell_to_world(_middle(id)))
	_wind_up(rec, st, now)
	_landing = st
	return true


const STONES_WARN_S := 1.4
## With the pillar in his hands he breaks the floor where it comes down: `stones` of the stroke fly up about whoever he meant, and fall.
func _throws_stones(rec: Dictionary, st: String, who: Dictionary, now: float) -> void:
	var n := int(((live.card.def as Dictionary).get("strokes", {}) as Dictionary).get(st, {}).get("stones", 0))
	if n <= 0 or who.is_empty():
		return
	var warn := STONES_WARN_S
	var at := (who.actor as Node3D).global_position
	var his := live.best.cell_to_world(rec.cell as Vector3)
	for i in n:
		var a := TAU * (float(i) / n + 0.13 * _shown_own)
		var p := at + Vector3(sin(a), 0.0, cos(a)) * (0.0 if i == 0 else 2.4)
		if DbBossLive._flat(p, his) > (_reach(rec) * S + STONES_OFF_M if now < _held_until else float(rec.radius) + 1.8):
			live.hazards.append({kind = "collapse", at = p, lands = now + warn + 0.12 * i, until = now + warn + 0.12 * i, hit = false})
	live._cue(live.fight.phase, "stones_fly")


func _lands(rec: Dictionary, st: String) -> void:
	var row := live.fight.phase_row()
	if not (row.get("breaks", []) as Array).has(st) or pieces.count(LordPieces.DOWN) >= int(H.get("most_down", 3)):
		return
	var sh := live.fight.shape(st)
	var id := pieces.met(rec.cell, float(rec.get("blow_yaw", rec.yaw)), _reach(rec), float(sh.cone_deg), "stroke")
	if id == "":
		return
	_break(rec, id, "stroke")


func _break(rec: Dictionary, id: String, ev: String) -> void:
	var R: Dictionary = H.get("roof", {})
	if not pieces.happens(id, ev, float(R.get("tear_s" if ev == "tear" else "warn_s", 1.2)), _stones_of.bind(rec, id, ev)):
		return
	if ev == "tear":
		_torn = id
	elif String(pieces.state[id]) == LordPieces.DOWN and not planted_roof_on_his_stun:
		# First the roof, then his stun: while it hangs over him he has his arms up to it and is no opening, and it is what stuns him. Nobody
		# has to stand under falling stone to have what he has earned (the lead, 30 December).
		_roof_over = id
		rec.reel_t = float(R.get("his_s", 0.6)) + 0.1
		rec.reel_kind = "recover"
		_held_until = live.best.sim_time + float(rec.reel_t)
	else:
		_stuns(rec)
	var st := String(pieces.state[id])
	if st == LordPieces.DOWN:
		_said.erase("breaks")                    # (every roof is told, not the first alone)
		_say_hall("breaks", float(R.get("tear_s" if ev == "tear" else "warn_s", 1.2)))
	else:
		_say_hall("cracks")
	live._cue(live.fight.phase, "piece_" + st)
	write()


## The roof of pillar `id` as single stones (the lead, 30 December: a quarter of the hall in one slab cannot be walked out of). The first is
## his: on him alone, at once, as he breaks the pillar; tearing it out he has till `tear_s`, and the first comes down where it stood. The
## others one after the other, each with its shadow for `stone_warn_s`, with ways between them, the ones about a hero first, and none
## within reach of him while he stands stunned.
func _stones_of(rec: Dictionary, id: String, ev: String) -> Array:
	var R: Dictionary = H.get("roof", {})
	var half := int(float(R.get("stone_m", 1.9)) * 0.5 / S)
	var warn := float(R.get("stone_warn_s", 1.4))
	var out: Array = []
	var square := func(c: Vector3) -> Array: return [Vector2i(int(c.x) - half, int(c.z) - half), Vector2i(int(c.x) + half, int(c.z) + half)]
	var t := float(R.get("tear_s", 6.0))
	if ev == "tear":
		var heap := LordPieces._rect((pieces.specs[id] as Dictionary).get("heap", {}))      # (where the heap will lie: on him too, if he is there yet)
		out.append({roof = heap if not heap.is_empty() else square.call(_middle(id)), from_s = t - warn, at_s = t, heap = true, his = false})
	else:
		var his := float(R.get("his_s", 0.6))
		out.append({roof = square.call(rec.cell as Vector3), from_s = 0.0, at_s = his, heap = true, his = true})
		t = his + warn
	var b := LordPieces._rect((pieces.specs[id] as Dictionary).roof)
	var step := float(R.get("ways_m", 4.0)) / S
	var spots: Array = []
	for i in int(float((b[1] - b[0]).x) / step):
		for k in int(float((b[1] - b[0]).y) / step):
			var c := Vector3(b[0].x + (i + 0.5) * step, pieces._floor, b[0].y + (k + 0.5) * step)
			if c.distance_to(_middle(id)) < 34.0 or ev != "tear" and LordPieces._gap(square.call(c), rec.cell as Vector3) < _reach(rec) + STONES_OFF_M / S:
				continue
			var near := 1.0e9
			for row: Dictionary in live.best._rows:
				var a := row.get("actor") as Node3D
				if a != null and is_instance_valid(a):
					near = minf(near, live.best.world_to_cell(a.global_position).distance_to(c))
			spots.append([near, c])
	spots.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]))
	for n in mini(spots.size(), int(R.get("stones", 7)) - 1):
		var at := t + float(R.get("stones_every_s", 0.4)) * (n + int(ev == "tear"))
		out.append({roof = square.call(spots[n][1]), from_s = at - warn, at_s = at, heap = false, his = false})
	return out


const STONES_OFF_M := 1.0
var _roof_over := ""                     # the pillar he has just broken, until its roof is down
static var planted_roof_on_his_stun := false   # (test: his stun begins with the breaking, and the roof falls into it)

## His hands are fast in the stone, or the roof has met him: he stands there for whoever has earned it.
func _stuns(rec: Dictionary) -> void:
	rec.reel_t = maxf(float(rec.reel_t), float(H.get("stuck_s", 2.2)))
	if String(rec.reel_kind) != "staggered":
		rec.reel_kind = "recover"
	_held_until = live.best.sim_time + float(rec.reel_t)
	_bled = 0


## No other roof comes down within reach of him while he stands stunned: it holds until he has done.
func _keeps_roofs_off(rec: Dictionary, now: float) -> void:
	var open_till := _held_until
	if String(rec.get("reel_kind", "")) == "staggered" or now < live.turns_until:      # (struck off his feet, or turning the face of a new part)
		open_till = maxf(open_till, now + float(rec.get("reel_t", 0.0)))
	if planted_roof_on_his_stun or live.finished or now >= open_till:
		return
	for f: Dictionary in pieces.falls:
		if String(f.id) != _roof_over and LordPieces._gap(f.roof as Array, rec.cell as Vector3) < _reach(rec):
			var later := maxf(float(f.at), open_till + 0.4)
			if not f.has("seen"):
				f["from"] = float(f.from) + later - float(f.at)
			f["at"] = later


## A stone of pillar `id`'s roof comes down on `roof` (cells): on him, on his people, on every hero under it; one that is `his` on him alone,
## wherever he stands. Of one roof he is struck once.
var _struck_by := {}

func _roof_on(id: String, roof: Array, his := false) -> Array:
	var R: Dictionary = H.get("roof", {})
	var got: Array = []
	var best := live.best
	var slot := 0
	for row: Dictionary in best._rows:
		slot = int(row.get("slot", 0))
		var a := row.get("actor") as RigActor
		if not his and a != null and is_instance_valid(a) and not bool(row.get("untouchable", false)) and _under(best.world_to_cell(a.global_position), roof):
			live._hurt(a, float(R.get("hero", 25.0)), "room/collapse")
			got.append("hero")
	for o: Dictionary in best.occupants:
		var lord := String(o.id) == live.boss_id
		if not bool(o.alive) or his and not lord or not his and not _under(o.cell as Vector3, roof) or lord and _struck_by.has(id):
			continue
		var ai: MonsterAI = o.ai
		if lord:
			_struck_by[id] = true
		var what := "lord" if lord else "others"
		if lord and id == _torn and R.has("lord_torn"):
			what = "lord_torn"
		elif lord and pieces.count(LordPieces.DOWN) <= 1 and R.has("lord_first"):
			what = "lord_first"
		var share := float(R.get(what, 0.3))
		got.append(String(o.id))
		_by_stone = lord and ai.hp <= ai.max_hp * share
		if lord:
			_stop_charge(o)
		best._damage_occupant(o, ai.max_hp * share / maxf(ai.damage_multiplier("crush") * float(live._taken_k(o, "crush", slot)), 0.05), "crush", slot, Vector3.DOWN, 120, "room")
		if lord and bool(o.alive):
			_held_until = best.sim_time + maxf(float(o.reel_t), 1.0)
			live._say(DbBossBook.line(live.card, "room/collapse_boss"))
	return got


static func _under(c: Vector3, roof: Array) -> bool:
	return c.x >= roof[0].x and c.x <= roof[1].x and c.z >= roof[0].y and c.z <= roof[1].y


func _roof_down(id: String, _hurt: Array) -> void:
	live._cue(live.fight.phase, "roof_down")
	if live.finished or live.fight == null:
		return
	if id == _roof_over:
		_roof_over = ""
		if bool(live.boss_rec().get("alive", false)):
			_stuns(live.boss_rec())
	if owes() or live.best.sim_time < _held_until:      # (the next part begins when he has done standing there)
		_deed_due = true
		write()
		return
	by_deed = true
	live._phases(live.fight.on_deed({"down": pieces.count(LordPieces.DOWN)}), maxi(0, int(live.boss_rec().get("hurt_by_slot", 0))))
	by_deed = false
	write()


## A later phase begins (DbBossLive._phases): one that `tears` has him pull the nearest pillar out; its roof holds a while yet.
## Does the part he has just come into begin with a move of his own (he goes up, he goes for a pillar)?
func starts_at_once() -> bool:
	var row := live.fight.phase_row()
	return bool(row.get("flies", false)) or bool(row.get("tears", false))


func phase_began(rec: Dictionary) -> void:
	_landing = ""
	_forced = false
	_new_part(rec)
	_deed_due = live.fight.deed_done({"down": pieces.count(LordPieces.DOWN)})      # (what already lies ends this part too, once he has shown what is its own)
	if not _back.is_empty():
		_back = {}
		rec["db_seated"] = false
	_stop_charge(rec)
	if _at_stone:
		_at_stone = false
		rec["db_seated"] = false
	if bool(live.fight.phase_row().get("tears", false)) and pieces.count(LordPieces.DOWN) < int(H.get("most_down", 3)):
		var id := _nearest(rec)
		if id != "":
			rec["db_seated"] = true
			_tearing = {id = id, way = live.best.paths.way(rec.cell, _middle(id), live.best._wide(rec)) if live.best.paths != null else PackedVector3Array(), i = 0, until = live.best.sim_time + 5.0, out = -1.0}


## He goes to it, puts his arms round it, and has it out: for so long he stands still and strikes nobody.
var _tearing: Dictionary = {}

func _tears(rec: Dictionary, now: float, dt: float) -> void:
	var id := String(_tearing.id)
	rec.hold_t = 0.0
	live.best._face(rec, live.best.cell_to_world(_middle(id)))
	if float(_tearing.out) < 0.0:
		if now < float(_tearing.until) and pieces.met(rec.cell, float(rec.yaw), _reach(rec) * 0.8, 40.0, "tear") != id:
			_goes(rec, _tearing, 4.2, dt)
			return
		var s := float((H.get("roof", {}) as Dictionary).get("arms_s", 1.6))
		_tearing["out"] = now + s
		_show(rec, "tear", s, s)
	elif now >= float(_tearing.out):
		_tearing = {}
		rec["db_seated"] = false
		rec["in_hand"] = "pillar"
		_break(rec, id, "tear")


# ------------------------------------------------------------------ the charge

func _may_charge(rec: Dictionary, who: Dictionary, from_m := -1.0) -> bool:
	var C: Dictionary = H.get("charge", {})
	if who.is_empty():
		return false
	if float(rec.hold_t) > 0.0 or float(rec.reel_t) > 0.0 or (rec.ai as MonsterAI).state == &"telegraph":
		return false
	var at := (who.actor as Node3D).global_position
	var d := live.best.cell_to_world(rec.cell as Vector3).distance_to(at)
	return d >= (from_m if from_m >= 0.0 else float(C.get("from_m", 7.0))) and d <= float(C.get("to_m", 16.0)) and not live.best.wall_between(rec.cell as Vector3, live.best.world_to_cell(at)) \
		and live.sd.room_at(live.slot, at) == String(live.card.room)


func _scrape(rec: Dictionary, who: Dictionary, now: float) -> void:
	charging = "scrape"
	rec["db_seated"] = true
	_wind_up(rec, "charge", now)
	_until = now + float(rec.hold_t)
	_show(rec, "scrape", float(rec.hold_t))
	live.best._face(rec, (who.actor as Node3D).global_position)


## The sign of stroke `st` is on him from now (outside the bestiary's own rhythm of blows).
## `far`: how far from his middle it finds somebody, where the event itself says whom it finds (0: as the bestiary does).
func _wind_up(rec: Dictionary, st: String, now: float, far := 0.0) -> void:
	var sh := live.fight.shape(st)
	var band: Array = DbBossBook.rules().get("tell_s", [0.63, 2.6])      # (one number for every stroke of every lord: BU19)
	var s := clampf(live.base_windup * float(live.fight.phase_row().get("windup_k", 1.0)) * float(sh.windup_k), float(band[0]), float(band[1]))
	rec.hold_t = s
	rec.windup_s = s
	rec.windup_at = now
	live._last_windup_at = now
	live._cur = sh.merged({into = {}, turns_s = 0.0, s = s})
	live._shape(rec, live._cur)
	rec["blow_yaw"] = float(rec.yaw)
	live._runs_out(rec, live._cur, s, far)
	live._tell_stroke(st, String(sh.read))


func _charge(rec: Dictionary, who: Dictionary, now: float, dt: float) -> void:
	var C: Dictionary = H.get("charge", {})
	if String(rec.reel_kind) == "staggered" and float(rec.reel_t) > 0.0:
		_stop_charge(rec)                          # struck out of it
		return
	if charging == "scrape":
		if not who.is_empty():
			_to_him = live.best.cell_to_world(rec.cell as Vector3).distance_to((who.actor as Node3D).global_position)
		if now < _until - 0.45 and not who.is_empty():
			live.best._face(rec, (who.actor as Node3D).global_position)      # after him, until he commits
			rec["blow_yaw"] = float(rec.yaw)
		if now >= _until:
			charging = "run"
			_saw("charge")
			_run_to = _to_him + float((H.get("charge", {}) as Dictionary).get("over_m", 3.0))      # to where he stood, and no further than he can be stopped by
			_show(rec, "charge")
			_dir = Vector3(sin(float(rec.yaw)), 0.0, cos(float(rec.yaw)))
			_ran = 0.0
			_hit = {}
			live._cue(live.fight.phase, "charge")
		return
	var left := float(C.get("mps", 7.5)) * dt / S
	var r := float(rec.radius) / S
	while left > 0.01:
		var step := minf(left, 2.0)
		left -= step
		var at := rec.cell as Vector3
		var to := at + _dir * step
		var id := pieces.in_the_way(at, to, r * float(C.get("wide_k", 0.6)))      # (what stands on his line, not what he brushes by)
		if id != "":
			_stop_charge(rec)
			rec.reel_t = float(C.get("slam_s", 1.8))
			rec.reel_kind = "recover"
			_held_until = now + float(rec.reel_t)
			if (live.fight.phase_row().get("breaks", []) as Array).has("charge") and String(pieces.state[id]) != LordPieces.DOWN \
					and pieces.count(LordPieces.DOWN) < int(H.get("most_down", 3)):
				_break(rec, id, "stroke")
			return
		var next := live.best._move_clamped(rec, at, to)
		if (next - at).dot(_dir) < step * 0.5:       # the wall
			_stop_charge(rec)
			rec.reel_t = float(C.get("wall_s", 1.0))        # (a wall of the place gives way to nobody, and he has his arms up)
			rec.reel_kind = "recover"
			live._cue(live.fight.phase, "wall")
			return
		rec.cell = next
		rec.yaw = atan2(_dir.x, _dir.z)
		_ran += step * S
		_meets(rec)
		if charging == "":
			return
		if _ran >= minf(_run_to, float(C.get("far_m", 14.0))):
			_stop_charge(rec)
			rec.reel_t = float(C.get("miss_s", 1.0))
			rec.reel_kind = "recover"
			return


## Whoever stands in his way is run down, once: aside is the answer, and a roll goes through.
func _meets(rec: Dictionary) -> void:
	for row: Dictionary in live.best._rows:
		var a := row.get("actor") as RigActor
		var slot := int(row.get("slot", 0))
		if a == null or not is_instance_valid(a) or bool(row.get("untouchable", false)) or a.is_down() or _hit.has(slot):
			continue
		var d := (a.global_position - live.best.cell_to_world(rec.cell as Vector3)) * Vector3(1, 0, 1)
		if d.length() > float(rec.radius) + DungeonBestiary.PLAYER_RADIUS_M + 0.25:
			continue
		_hit[slot] = true
		var was := [float(rec.reel_t), String(rec.reel_kind)]
		live.best._blow(rec, a, float(((rec.ai as MonsterAI).species_data.get("stats", {}) as Dictionary).get("damage", 12.0)), true)
		rec.reel_t = was[0]
		rec.reel_kind = was[1]


func _stop_charge(rec: Dictionary) -> void:
	if charging == "":
		return
	charging = ""
	_show(rec, "")
	rec["db_seated"] = false
	rec.hold_t = 0.0
	_next_charge = live.best.sim_time + float((H.get("charge", {}) as Dictionary).get("every_s", 9.0))


# ------------------------------------------------------------------ his end

## He has had his last blow. Under a roof he stays under it; else the light finds him, and he is a pillar.
func ended(rec: Dictionary) -> void:
	_stop_charge(rec)
	_tearing = {}
	_show(rec, "")
	_back = {}
	_off_to = {}
	_landing = ""
	_forced = false
	_roof_over = ""
	rec["db_seated"] = false
	if String(H.get("end", "")) == "stone" and not _by_stone:
		_stone_at = live.best.sim_time + float(H.get("stone_s", 3.0))
		_show(rec, "to_stone", float(H.get("stone_s", 3.0)), -1.0, true)
		_say_hall("to_stone")
	elif _by_stone:
		_say_hall("under_stone")
	write()


func _turns_to_stone(rec: Dictionary) -> void:
	stone = [float(rec.cell.x), float(rec.cell.z), float(rec.yaw)]
	if _drawn_as(rec, "to_stone"):
		rec.corpse_t = 0.0                       # his body stays there as it is, in the last moment of that clip
		_stand_as_stone(true)
	else:
		rec.corpse_t = SitePostsLive.GONE_T
		_stand_as_stone()
	live._cue(live.fight.phase, "stone")
	write()


## His figure in stone, one knee down and his arms up to the roof, for good. `by_body`: his own body shows it. Else, on a later visit,
## whoever draws the lords is asked for it (`draw_still`), and a figure of boxes stands in where nobody does.
func _stand_as_stone(by_body := false) -> void:
	if stone.size() != 3:
		stone = []
		return
	var r := 13
	var p := {id = "lord", kind = "pillar", at = [int(stone[0]), int(stone[1])], half = [r, r], states = ["stone"], on = {}, figure = true}
	pieces.specs["lord"] = p
	pieces.state["lord"] = "stone"
	pieces._stand("lord")
	var shown := pieces._shown["lord"] as Node3D
	var b := LordPieces._box(p)
	for row: Dictionary in live.best._rows if live.best != null else []:           # nobody is shut into it
		var a := row.get("actor") as RigActor
		if a != null and is_instance_valid(a):
			var c := pieces.beside(live.best.world_to_cell(a.global_position), b)
			if c.is_finite():
				a.global_position = live.best.cell_to_world(c)
	shown.set_meta(&"lord_in_stone", true)
	var by := draw_still if draw_still.is_valid() else _theirs(BODIES, &"stand_still")
	if not by_body and by.is_valid() and pieces._drawn:
		by_body = bool(by.call(pieces, DbBossBook.body_of(live.plan), "to_stone", live.sd.cell_world(live.slot, Vector3(stone[0], pieces._floor, stone[1])), float(stone[2])))
	if by_body:                                  # the stone is still in the way; only the boxes are not seen
		for c: Node in shown.get_children():
			if c is VisualInstance3D:
				(c as VisualInstance3D).visible = false


## The hall's own words, once each.
var _said := {}

func _say_hall(what: String, sign_s := -1.0) -> void:
	if _said.has(what):
		return
	_said[what] = true
	var t := DbBossBook.line(live.card, "hall/" + what)
	if t != "" and sign_s > 0.0:
		live._say_sign(t, sign_s)
	elif t != "":
		live._say(t)
