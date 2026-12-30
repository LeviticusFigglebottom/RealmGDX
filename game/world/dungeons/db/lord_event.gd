class_name LordEvent
extends RefCounted
## A lord's fight as an event (docs/cloud/db/LORDS_THREE.md): his arrival, strokes that do something to the pieces of his hall
## (LordPieces), a charge, a phase that begins by a deed, and his end. Only where his row in bosses.json has a `hall` and the place he
## stands in was laid out with the pieces it `needs` (DbBossBook.card lays the hall's strokes and phases over his own); anywhere else he
## fights as he always did. DbBossLive owns it and asks: `holds` before the fight, `begin`, `tick` with the fight's clock, `ended`.
##   hall {needs, arrival {up_s, near, to_s, first, again_s}, strokes, phases, charge {from_m, to_m, mps, every_s, slam_s, miss_s},
##         stuck_s, roof {warn_s, lord, others, hero, tear_s}, most_down, end}
##   a phase: strokes [ids], breaks [ids of strokes and "charge" that work on pieces], charge (he may), deed {down: n}, tears (he takes a pillar in hand)

const S := 0.0625

var live: DbBossLive
var pieces: LordPieces
var H: Dictionary
var arriving := ""                       # "" | "still" | "up" | "to" | "first"
var charging := ""                       # "" | "scrape" | "run"
var stone: Array = []                    # [x, z, yaw] where he stands as a pillar for good
var seen_before := false
var _until := 0.0
var _way: Dictionary = {}
var _goal := ""
var _dir := Vector3.ZERO
var _ran := 0.0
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


## Before anybody has come: how he is there, or is not.
func _waits(_saved: Dictionary) -> void:
	arriving = "still"
	live.boss_rec()["db_seated"] = true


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
	pass


## What else of this lord the save keeps ("<word>=<value>").
func _own_tags() -> Array:
	return []


## Where a man who knows this lord would stand now, in cells; INF when any place is as good. (For the proof bots; a person sees it.)
func cover(_me: Vector3) -> Vector3:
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
	rec["rises"] = {from = live.best.sim_time, s = _until - live.best.sim_time}      # (for the body that will show it)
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
	_next_charge = live.best.sim_time + 4.0


func _arrive(rec: Dictionary, now: float) -> void:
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
				live.best._along(rec, _way, DungeonBestiary.AI_WALK_MPS * maxf(1.0, float(rec.pace)))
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
	pieces.tick(now, _roof_on)
	if live.finished:
		if _stone_at > 0.0 and now >= _stone_at:
			_stone_at = -1.0
			_turns_to_stone(rec)
		return
	if arriving != "":
		_arrive(rec, now)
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
		if String(rec.reel_kind) != "staggered":
			_lands(rec, st)
	if _loses_patience(rec, who, now, dt):
		return
	if bool(live.fight.phase_row().get("charge", false)) and now >= _next_charge and not who.is_empty() and _may_charge(rec, who):
		_scrape(rec, who, now)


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
	if not pieces.happens(id, ev, float(R.get("tear_s" if ev == "tear" else "warn_s", 1.2))):
		return
	if ev != "tear":
		rec.reel_t = maxf(float(rec.reel_t), float(H.get("stuck_s", 2.2)))     # his hands are fast in the stone
		rec.reel_kind = "recover"
	var st := String(pieces.state[id])
	_say_hall("cracks" if st != LordPieces.DOWN else "breaks")
	live._cue(live.fight.phase, "piece_" + st)
	write()


## The roof of pillar `id` over `roof` (cells) comes down: on him, on his people, on every hero under it.
func _roof_on(id: String, roof: Array) -> Array:
	var R: Dictionary = H.get("roof", {})
	var got: Array = []
	var best := live.best
	var slot := 0
	for row: Dictionary in best._rows:
		slot = int(row.get("slot", 0))
		var a := row.get("actor") as RigActor
		if a != null and is_instance_valid(a) and not bool(row.get("untouchable", false)) and _under(best.world_to_cell(a.global_position), roof):
			live._hurt(a, float(R.get("hero", 25.0)), "room/collapse")
			got.append("hero")
	for o: Dictionary in best.occupants:
		if not bool(o.alive) or not _under(o.cell as Vector3, roof):
			continue
		var ai: MonsterAI = o.ai
		var lord := String(o.id) == live.boss_id
		var share := float(R.get("lord" if lord else "others", 0.3))
		got.append(String(o.id))
		_by_stone = lord and ai.hp <= ai.max_hp * share
		if lord:
			_stop_charge(o)
		best._damage_occupant(o, ai.max_hp * share / maxf(ai.damage_multiplier("crush") * float(live._taken_k(o, "crush", slot)), 0.05), "crush", slot, Vector3.DOWN, 120, "room")
		if lord and bool(o.alive):
			live._say(DbBossBook.line(live.card, "room/collapse_boss"))
	return got


static func _under(c: Vector3, roof: Array) -> bool:
	return c.x >= roof[0].x and c.x <= roof[1].x and c.z >= roof[0].y and c.z <= roof[1].y


func _roof_down(_id: String, _hurt: Array) -> void:
	live._cue(live.fight.phase, "roof_down")
	if live.finished or live.fight == null:
		return
	live._phases(live.fight.on_deed({"down": pieces.count(LordPieces.DOWN)}), maxi(0, int(live.boss_rec().get("hurt_by_slot", 0))))
	write()


## A later phase begins (DbBossLive._phases): one that `tears` has him pull the nearest pillar out; its roof holds a while yet.
func phase_began(rec: Dictionary) -> void:
	_landing = ""
	_stop_charge(rec)
	if _at_stone:
		_at_stone = false
		rec["db_seated"] = false
	if bool(live.fight.phase_row().get("tears", false)) and pieces.count(LordPieces.DOWN) < int(H.get("most_down", 3)):
		var id := _nearest(rec)
		if id != "":
			rec["in_hand"] = "pillar"
			_break(rec, id, "tear")


# ------------------------------------------------------------------ the charge

func _may_charge(rec: Dictionary, who: Dictionary) -> bool:
	var C: Dictionary = H.get("charge", {})
	if float(rec.hold_t) > 0.0 or float(rec.reel_t) > 0.0 or (rec.ai as MonsterAI).state == &"telegraph":
		return false
	var at := (who.actor as Node3D).global_position
	var d := live.best.cell_to_world(rec.cell as Vector3).distance_to(at)
	return d >= float(C.get("from_m", 7.0)) and d <= float(C.get("to_m", 16.0)) and not live.best.wall_between(rec.cell as Vector3, live.best.world_to_cell(at)) \
		and live.sd.room_at(live.slot, at) == String(live.card.room)


func _scrape(rec: Dictionary, who: Dictionary, now: float) -> void:
	charging = "scrape"
	rec["db_seated"] = true
	_wind_up(rec, "charge", now)
	_until = now + float(rec.hold_t)
	live.best._face(rec, (who.actor as Node3D).global_position)


## The sign of stroke `st` is on him from now (outside the bestiary's own rhythm of blows).
func _wind_up(rec: Dictionary, st: String, now: float) -> void:
	var sh := live.fight.shape(st)
	var s := clampf(live.base_windup * float(live.fight.phase_row().get("windup_k", 1.0)) * float(sh.windup_k), 0.6, 2.6)
	rec.hold_t = s
	rec.windup_s = s
	rec.windup_at = now
	live._last_windup_at = now
	live._cur = sh.merged({into = {}, turns_s = 0.0, s = s})
	live._shape(rec, live._cur)
	rec["blow_yaw"] = float(rec.yaw)
	live._tell_stroke(st, String(sh.read))


func _charge(rec: Dictionary, who: Dictionary, now: float, dt: float) -> void:
	var C: Dictionary = H.get("charge", {})
	if String(rec.reel_kind) == "staggered" and float(rec.reel_t) > 0.0:
		_stop_charge(rec)                          # struck out of it
		return
	if charging == "scrape":
		if now < _until - 0.45 and not who.is_empty():
			live.best._face(rec, (who.actor as Node3D).global_position)      # after him, until he commits
			rec["blow_yaw"] = float(rec.yaw)
		if now >= _until:
			charging = "run"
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
		var id := pieces.in_the_way(at, to, r + 1.0)
		if id != "":
			_stop_charge(rec)
			rec.reel_t = float(C.get("slam_s", 1.8))
			rec.reel_kind = "recover"
			if (live.fight.phase_row().get("breaks", []) as Array).has("charge") and String(pieces.state[id]) != LordPieces.DOWN \
					and pieces.count(LordPieces.DOWN) < int(H.get("most_down", 3)):
				_break(rec, id, "stroke")
			return
		var next := live.best._move_clamped(rec, at, to)
		if (next - at).dot(_dir) < step * 0.5:       # the wall
			_stop_charge(rec)
			rec.reel_t = float(C.get("slam_s", 1.8))
			rec.reel_kind = "recover"
			live._cue(live.fight.phase, "wall")
			return
		rec.cell = next
		rec.yaw = atan2(_dir.x, _dir.z)
		_ran += step * S
		_meets(rec)
		if charging == "":
			return
		if _ran >= float(C.get("far_m", 14.0)):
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
	rec["db_seated"] = false
	rec.hold_t = 0.0
	_next_charge = live.best.sim_time + float((H.get("charge", {}) as Dictionary).get("every_s", 9.0))


# ------------------------------------------------------------------ his end

## He has had his last blow. Under a roof he stays under it; else the light finds him, and he is a pillar.
func ended(rec: Dictionary) -> void:
	_stop_charge(rec)
	_landing = ""
	rec["db_seated"] = false
	if String(H.get("end", "")) == "stone" and not _by_stone:
		_stone_at = live.best.sim_time + float(H.get("stone_s", 3.0))
		_say_hall("to_stone")
	elif _by_stone:
		_say_hall("under_stone")
	write()


func _turns_to_stone(rec: Dictionary) -> void:
	stone = [float(rec.cell.x), float(rec.cell.z), float(rec.yaw)]
	rec.corpse_t = SitePostsLive.GONE_T
	_stand_as_stone()
	live._cue(live.fight.phase, "stone")
	write()


## His figure in stone, one knee down and his arms up to the roof, for good. (A stand-in, until the creatures' lane has the pose.)
func _stand_as_stone() -> void:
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


## The hall's own words, once each.
var _said := {}

func _say_hall(what: String) -> void:
	if _said.has(what):
		return
	_said[what] = true
	var t := DbBossBook.line(live.card, "hall/" + what)
	if t != "":
		live._say(t)
