class_name TownFighters
extends RefCounted
## Belorgard's people when somebody raises a hand to them (lane people, 29 December).
##
## A townsman is a cheap figure (ValleyResidents.Agent) until a blow is lifted against him. From that moment the same person
## stands in the fighting body every outlaw of the valley has (EncounterActor, through ValleyCombatEncounters'
## spawn_battle_fighter): own face, own clothes, the same place and the same pose. When it is over and nobody looks, or
## behind their own door, the figure goes on with their day.
##
##   his blow must be MEANT: they are locked on, or it is a heavy one, or the second within WARN_S. A first light cut, punch or
##   shove they start back from, turn to him and say so; it does no harm. While a foe is at him, nobody of the town is in the
##   way of his blade unless he has locked on them. No child is ever a target.
##   struck: the bold, the hot-headed and the watch strike back; the others run home, and whoever is caught up with and struck
##   again gives up: hands up, head down, till he lets them be. Who goes down comes to again.
##   those who saw it: kin and friends who are bold help (two at most), one runs for the watch when no guard was in earshot, the
##   rest get out of the way and look back. A guard who comes (ValleyWatchPursuit, on foot) while blows still fall fights; whoever
##   lowers his hands and stands still, or kneels, is spoken to instead (the arrest card): the watch and the town always take a yield.
##
##   killed: whoever lies there and is struck again with an edge, by a press of its own after they fell, dies of it (TownDead), but
##   not while the first evening or a running quest without another ending needs them.
##   from afar (cloud SK, 30 December): an arrow, a thrown weapon and a spell are blows like any other. They are always meant, for
##   nobody looses one lightly; in the training yard, and with water, the first is the warning. With a foe at him nobody of the town
##   is in their way unless he has locked on them. A burn goes on by itself, but whoever lies there dies only of a new shot or spell.
##
## Local slot; a wound lasts the day (`_hurt`); the dead are in the save (`lives.fallen`).

const HOLD := {"town_fight": true}
const MOST := 6                       # bodies at once
const RAISE_M := 2.7                  # a weapon lifted this near to somebody, and
const RAISE_COS := 0.62               # this far (52 degrees) before him, is lifted against them
const LOCK_RAISE_M := 4.5
const WARN_S := 10.0
const FOE_NEAR_M := 9.0
const FOE_LEFT_S := 3.0               # so long after the last foe near him his blows are still that fight's
const DOWN_S := 40.0
const UP_S := 1.3
const CALM_S := 7.0                   # nothing more has come: they go back to their day
const BEG_S := 6.0                    # struck again as they ran: they beg this long after the last blow,
const BEG_M := 4.5                    # or till he is this far off; then they run on
const GIVE_UP_M := 18.0
const FIGHT_S := 25.0                 # as long after the last blow the angry stay angry
const FLEE_MPS := 4.3
const WALK_MPS := 1.44
const UNSEEN_M := 45.0
const HELPERS := 2
const FRIEND_PM := 200                # so well they must think of the one struck to step in for them
const HOT_S := 6.0                    # so long after his last blow a guard who comes up comes to fight
const STILL_S := 4.0                  # hands down and standing this long: the watch stops
const GUARD_IN_M := 6.0
const SEEN_NEAR_M := 13.0             # whoever saw it from nearer than this gets out of the way
const AWAY_M := 15.0
const RUN_MPS := 3.9
const LOOK_BACK_S := 9.0
const GET_UP_S := 0.18                # one after another they leave a hall with a dead man in it
const KNEEL_M := 0.62                 # off the middle of the body, at its side
const KNEEL_OFF_HIM_M := 1.0
const KNEELS_S := 60.0
const WAS_THERE_S := 90.0             # who sat in the hall when it began may still be the one who comes back in, on his way home or not
const COMES_BACK_M := 40.0             # ... however far he had run by then
const NEXT_TO_M := 14.0                # with no friend of theirs in the hall, the nearest within this kneels by the dead
const HUSH_S := 12.0
const CUPS: Array[StringName] = [&"tankard"]      # let go of before anybody fights, runs or kneels
const BY_HER_BAR_M := 20.0            # the keeper stays by her bar while he is about and somebody lies dead in her hall
const HP := {"adult": 46.0, "youth": 38.0, "elder": 30.0}
const GUARD_HP := 78.0

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const E := preload("res://people/people_enums.gd")
const Cups := preload("res://scenes/valley/cups_dropped.gd")

var _lv: WeakRef = null
var dead: TownDead = null
var rows: Dictionary = {}             # eid -> {a: Agent, f: fighter record, warned_at, last_at, told, guard}
var _warned: Dictionary = {}          # eid -> when he last lifted a hand to them (outlives the body)
var _hurt: Dictionary = {}            # key -> {day, frac}
var runs: Dictionary = {}             # eid -> {a, way, i, what: "watch" | "away", left, ev, teller}: the cheap figures on the run
var _swing := -1
var _blow_at := -1000.0               # his last blow that was meant and landed
var _still_s := 0.0
var _foe_seen := -1000.0              # when a foe was last at him
var _t := 0.0
var last_said := "":                  # tests
	set(x):
		last_said = x
		said.append(x)
		if said.size() > 16:
			said.pop_front()
var said: Array[String] = []          # tests: the last sixteen
var warnings := 0                     # tests
var tripped := 0                      # tests
var cups := Cups.new()
var _wait: Dictionary = {}            # {a, heavy, frames}: whom he lifts it against, while the worker describes their body
var _eyed: ValleyResidents.Agent = null      # whoever stands within a blow before him: their body is described before he strikes
var _eye_t := 0.0
const EYE_S := 0.2
var _hall_t := 0.0
var _hall_dead := false               # somebody lies dead in the Flagon's hall
var planted_nearest := false          # tests only: over the fallen the blow is for whoever sits nearest, as until 29 December
var planted_quarrel_shields := false  # tests only: nobody who argues in the street can be struck
var _sat_there := {}                      # eid -> when he was last seen in the hall as somebody was struck there
var planted_forgets := false          # tests only: whoever is back at his day was never there
var planted_sit_on := false           # tests only: they sit on by the dead
const WAIT_FRAMES := 5                # a fist needs 0.12 s to land: after these the body is described at once
var last_build_ms := 0.0              # tests and measuring: what the last change of bodies cost its frame
var last_parts: Array = []            # measuring: [described beforehand, looking them over ms, the fighter ms, the face taken over ms]
static var planted_unentered := false   # tests only (test_town_dead TD10): who was never talked with is in no book, as until 30 December
static var planted_all_meant := false # tests only (test_struck_people): every blow counts as meant


func _init(lv: Node) -> void:
	_lv = weakref(lv)
	dead = TownDead.new(self)


func valley() -> LivingValley:
	return _lv.get_ref() as LivingValley if _lv != null else null


func _enc() -> ValleyCombatEncounters:
	var lv := valley()
	return lv.combat_encounters if lv != null and is_instance_valid(lv.combat_encounters) else null


func _res() -> ValleyResidents:
	var lv := valley()
	return lv.ai_director.residents if lv != null and is_instance_valid(lv.ai_director) and is_instance_valid(lv.ai_director.residents) else null


## Is this one struck, fighting, down or running from him now? Then nobody asks them for a talk or a remedy.
func in_a_fight(a: ValleyResidents.Agent) -> bool:
	return rows.has(a.eid) or (runs.has(a.eid) and not _looks_on(a))


func row_of(key: String) -> Dictionary:
	for e: int in rows:
		if (rows[e]["a"] as ValleyResidents.Agent).key == key:
			return rows[e]
	return {}


# ------------------------------------------------------------------ every frame

func tick(dt: float) -> void:
	_t += dt
	var lv := valley()
	var res := _res()
	if lv == null or res == null or _enc() == null or lv.player_actor == null:
		return
	var hero := lv.player_actor
	_eye_t -= dt
	if _eye_t <= 0.0:
		_eye_t = EYE_S
		_stand_targets(lv)
		_look_ahead(hero)
		_in_a_fight_now(hero)
	if hero.fsm != null and hero.fsm.state == ActionFSM.State.WINDUP and hero.fsm.swing_id != _swing and _strikes():
		_swing = hero.fsm.swing_id
		raised(hero, hero.fsm.heavy)
	elif not _wait.is_empty():
		_wait["frames"] = int(_wait["frames"]) + 1
		_try_body(hero)
	_still_s = _still_s + dt if Vector2(hero.velocity.x, hero.velocity.z).length() < 0.6 and hero.fsm != null and hero.fsm.state in [ActionFSM.State.IDLE, ActionFSM.State.BLOCK] else 0.0
	_the_watch_comes(hero)
	dead.tick(dt)
	_empty_the_hall(dt)
	for e: int in rows.keys():
		_go_on(rows[e], res, hero)
	for e: int in runs.keys():
		_run_on(runs[e], res, hero, dt)
	_round_the_kneeler()
	_show_fear()
	cups.tick(dt, lv.sound_bank)
	StreetEyes.of(lv).tick(_t)


## A bow is drawn and a staff casts: their shots are no blow of this kind.
func _strikes() -> bool:
	return not (valley().fight_archetype(0) in ["recurve_bow", "spell_staff"])


## He lifts his weapon (or his fist): is it against one of the town, and does he mean it?
func raised(hero: RigActor, heavy: bool) -> void:
	var lv := valley()
	var locked := lv.player_ctrl.lock.target_id if lv.player_ctrl != null and lv.player_ctrl.lock != null else ""
	var busy := _in_a_fight_now(hero)
	for e: int in rows:                  # with a foe at him, what he meant a minute ago he does not mean now
		if busy and _id(e) != locked:
			(rows[e]["f"] as Dictionary)["meant"] = bool((rows[e]["f"] as Dictionary).get("aggro", false))
	var a := _before(hero, locked)
	if a == null or (busy and _id(a.eid) != locked):
		return
	if rows.has(a.eid):
		_lifted_against(a, rows[a.eid], heavy or _id(a.eid) == locked)
		return
	_drop_wait()
	_wait = {"a": a, "sure": heavy or _id(a.eid) == locked, "frames": 0}
	if rows.size() >= MOST or not _described_soon(a):
		_wait["frames"] = WAIT_FRAMES
	_try_body(hero)


## The describing takes the worker some 20 ms, and a slow frame has none to wait in: it is asked for as soon as somebody stands
## within a blow's reach before him, or is locked on (the weapon may be drawn and swung in one press). Measured: 1.5 to 5 ms
## in the frame of the change instead of 20 to 27.
func _look_ahead(hero: RigActor) -> void:
	var lv := valley()
	var locked := lv.player_ctrl.lock.target_id if lv.player_ctrl != null and lv.player_ctrl.lock != null else ""
	var a: ValleyResidents.Agent = _before(hero, locked) if hero.rig != null else null
	if a == null and hero.rig != null and hero.fsm != null and hero.fsm.is_attack() and (not _strikes() or Throwing.model(lv._equipped_world_weapon) != ""):
		a = _under_aim()
	if a != null and rows.has(a.eid):
		a = null
	if a == _eyed or not _wait.is_empty():
		return
	if _eyed != null and _res()._rigs != null:
		_res()._rigs.forget("fight:%d" % _eyed.eid)
	_eyed = a
	if a != null:
		_described_soon(a)


func _described_soon(a: ValleyResidents.Agent) -> bool:
	return _res().look_again_soon(a, "fight:%d" % a.eid)


func _drop_wait() -> void:
	if not _wait.is_empty() and _res()._rigs != null:
		_res()._rigs.forget("fight:%d" % (_wait["a"] as ValleyResidents.Agent).eid)
		_eyed = null
	_wait = {}


## The body of whom he lifts it against, as soon as it is described, and in time for the blow.
func _try_body(hero: RigActor) -> void:
	var a: ValleyResidents.Agent = _wait["a"]
	var rigs: CrowdRigFactory = _res()._rigs
	var made: Dictionary = rigs.take_desc("fight:%d" % a.eid) if rigs != null else {}
	if made.is_empty() and int(_wait["frames"]) < WAIT_FRAMES and hero.fsm.state == ActionFSM.State.WINDUP:
		return
	var sure := bool(_wait["sure"])
	_drop_wait()
	var r := _step_in(a, made)
	if r.is_empty():                     # every body is taken: this one runs
		_get_away(a, hero.global_position)
	else:
		_lifted_against(a, r, sure)


## `with`: "" for the weapon in his hand, else what came from afar ("shot" | "spell"); `deadly`: whether it can end a life.
func _lifted_against(a: ValleyResidents.Agent, r: Dictionary, sure: bool, with := "", deadly := true) -> void:
	var lv := valley()
	var f: Dictionary = r["f"]
	if String(f["state"]) == "floored":              # a press of its own, over one who lies there: that is meant for their life
		var what := dead.needed_by(a.key)
		var spared := what != "" or TownDead.young(a.age)
		f["meant"] = not spared and (deadly if with != "" else valley().fight_archetype(0) != "unarmed")
		(f["actor"] as EncounterActor).set(&"mortal", bool(f["meant"]))
		if spared:
			dead.stays(a, what)
		return
	var meant := planted_all_meant or sure or _t - float(_warned.get(a.eid, -1000.0)) <= WARN_S or bool(f.get("aggro", false))
	_warned[a.eid] = _t
	r["last_at"] = _t
	f["meant"] = meant
	if not meant:
		warnings += 1
		f["state"] = "startled"
		f["state_t"] = 0.0
		if with != "":
			_say(a, "warned_" + with, 2)
			return
		_say(a, "warned_fist" if lv.fight_archetype(0) == "unarmed" else "warned", 2 if lv.fight_archetype(0) == "unarmed" else 3)


# ------------------------------------------------------------------ from afar: arrows, thrown things, spells (cloud SK)

const AIM_M := 45.0
const LIES_R := 0.3
const STANDS_R := 0.3
const LIGHT_SCHOOLS := ["water"]      # it soaks and shoves: the first is a warning, as a light cut is
const HARMLESS := ["sanctity"]        # it mends the living

static var planted_afar := false       # tests only: shots and spells pass the town by, as until 30 December
var _targets: TownTargets = null
var came_to_them := 0                  # how often anything of his from afar has reached one of the town (StreetEyes: did the cast meet anybody?)


func _stand_targets(lv: LivingValley) -> void:
	if not is_instance_valid(_targets):
		_targets = TownTargets.new(self)
		lv.add_child(_targets)


func _locked() -> String:
	var lv := valley()
	return lv.player_ctrl.lock.target_id if lv.player_ctrl != null and lv.player_ctrl.lock != null else ""


func by_eid(eid: int) -> ValleyResidents.Agent:
	if rows.has(eid):
		return rows[eid]["a"]
	for a: ValleyResidents.Agent in _res().agents:
		if a.eid == eid:
			return a
	return null


## May a blow find this one at all? Never a child, nobody indoors, nobody another matter holds (a talk, an errand).
func _open_to_blows(a: ValleyResidents.Agent, warrant: String) -> bool:
	if a.age == "child" or not (a.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK]):
		return false
	return rows.has(a.eid) or runs.has(a.eid) or a.key == warrant \
		or not (a.hidden_as_duelist or a.summoned or (_res().external_hold.has(a.eid) and not _quarrels(a)))


## Those who go about their day within `reach` of `at`, as SpellField sees a body; whoever has a fighter's body is in the encounters' list.
func rows_near(at: Vector3, reach: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var res := _res()
	if planted_afar or res == null or valley().player_actor == null:
		return out
	var locked := _locked()
	var busy := _in_a_fight_now(valley().player_actor)
	var warrant := _warrant_key()
	for a: ValleyResidents.Agent in res.agents:
		if absf(a.pos.x - at.x) > reach + STANDS_R or absf(a.pos.z - at.z) > reach + STANDS_R or rows.has(a.eid) or (busy and _id(a.eid) != locked):
			continue
		if _open_to_blows(a, warrant):
			out.append({"host": self, "id": _id(a.eid), "rec": {}, "agent": a, "pos": a.pos, "h": _tall(a), "r": STANDS_R, "side": "town", "dead_k": 1.0, "name": a.speaker})
	return out


static func _tall(a: ValleyResidents.Agent) -> float:
	var h := a.rig.height if a.rig != null and is_instance_valid(a.rig) else 1.7
	return h * 0.75 if a.seated else h


## The first of the town that the way from..to of a shot of his meets: whoever goes about their day, or lies struck down (whoever stands
## in a fighter's body has a collider of their own). The answer of a TARGET_GROUP body.
func swept(from: Vector3, to: Vector3, proj: Object) -> Dictionary:
	var lv := valley()
	if planted_afar or lv == null or _res() == null or lv.player_actor == null or lv._in_dungeon:
		return {}
	if proj != null and int(proj.get(&"shooter_id")) != lv.player_actor.actor_id:
		return {}
	var best := {}
	var mid := (from + to) * 0.5
	for x: Dictionary in rows_near(mid, from.distance_to(to) * 0.5 + 0.2):
		best = _nearer(best, from, to, (x.pos as Vector3) + Vector3.UP * STANDS_R, (x.pos as Vector3) + Vector3.UP * (float(x.h) - STANDS_R * 0.6), STANDS_R, String(x.id), (x.pos as Vector3).y + float(x.h) * 0.84)
	for e: int in rows:
		var f: Dictionary = rows[e]["f"]
		var body: Variant = f.get("actor")
		if String(f["state"]) != "floored" or not is_instance_valid(body) or (body as RigActor).downed_t < RigActor.MERCY_S:
			continue
		for hb: Hurtbox in (body as RigActor)._hurt_areas():
			if hb.zone != &"arm":
				best = _nearer(best, from, to, hb.centre(), hb.centre() + Vector3.UP * 0.02, LIES_R, _id(e), INF)
	return best


static func _nearer(best: Dictionary, from: Vector3, to: Vector3, a: Vector3, b: Vector3, r: float, id: String, head_y: float) -> Dictionary:
	var cp := Geometry3D.get_closest_points_between_segments(from, to, a, b)
	var d := cp[0].distance_to(cp[1])
	if d > r:
		return best
	var way := to - from
	var long := way.length()
	var t := clampf((cp[0].distance_to(from) - sqrt(maxf(0.0, r * r - d * d))) / maxf(long, 1e-5), 0.0, 1.0)
	if not best.is_empty() and float(best["t"]) <= t:
		return best
	var at := from + way * t
	var n := at - cp[1]
	return {"t": t, "position": at, "normal": n.normalized() if n.length_squared() > 1e-8 else -way.normalized(), "target_id": id, "impact_material": "flesh", "is_headshot": at.y >= head_y}


func _under_aim() -> ValleyResidents.Agent:
	var ray := valley().player_ctrl.aim_ray() if valley().player_ctrl != null else {}
	if ray.is_empty():
		return null
	var from: Vector3 = ray["origin"]
	var hit := swept(from, from + (ray["forward"] as Vector3) * AIM_M, null)
	return by_eid(int(String(hit["target_id"]).get_slice(":", 1))) if not hit.is_empty() else null


## A shot of his has struck something (LivingValley._on_player_projectile_impacted, before its harm is dealt): was it one of the town?
## Then they stand there in the body that can be hurt, and the encounters deal it as they do to an outlaw.
func shot_meets(info: Dictionary) -> void:
	var id := String(info.get("target_id", ""))
	var col: Variant = info.get("collider")
	if id == "" and is_instance_valid(col) and col is Node:
		id = String((col as Node).get_meta(&"combat_target_id", ""))
	if planted_afar or not id.begins_with("resident:"):
		return
	var a := by_eid(int(id.get_slice(":", 1)))
	if a == null:
		return
	info["target_id"] = id
	var school := SpellField.school_of(String(info.get("element", ""))) if String(info.get("variant", "")) == "spell_bolt" else ""
	struck_from_afar(a, "spell" if String(info.get("variant", "")) == "spell_bolt" else "shot", school, false, info.get("position", a.pos))


## Something of his from afar has reached `a`. Returns their row when it does them harm, {} when it does not (a warning, a foe is at him,
## they lie there and must live, it was water on a burning coat). `spreads`: it goes on about him by itself, a mantle.
func struck_from_afar(a: ValleyResidents.Agent, with: String, school := "", spreads := false, at := Vector3.INF) -> Dictionary:
	var lv := valley()
	var hero := lv.player_actor
	var had: Dictionary = rows.get(a.eid, {})
	var field := SpellField.of(lv)
	if school in LIGHT_SCHOOLS and field.has_status(_id(a.eid), "burning"):
		field.put_out(_id(a.eid))
		if not had.is_empty():
			had["f"]["meant"] = false
		_say(a, "doused", 2)
		return {}
	if school in HARMLESS:
		_mended(had)
		return {}
	var locked := _locked() == _id(a.eid)
	if not locked and _in_a_fight_now(hero) and (had.is_empty() or not bool(had["f"].get("aggro", false))):
		if not had.is_empty():
			had["f"]["meant"] = false
		return {}
	var r := had
	if r.is_empty():
		var rigs := _res()._rigs
		var made: Dictionary = rigs.take_desc("fight:%d" % a.eid) if rigs != null else {}
		r = _step_in(a, made)
		if _eyed == a:
			_eyed = null
	if r.is_empty():                     # every body is taken: this one runs
		_get_away(a, hero.global_position)
		return {}
	var f: Dictionary = r["f"]
	if String(f["state"]) == "floored" and (f["actor"] as RigActor).downed_t < RigActor.MERCY_S:
		f["meant"] = false                   # what felled them is still in the air
		return {}
	var light := school in LIGHT_SCHOOLS
	var sure := locked or not (light or spreads or MagicLaw.practising(lv, hero.global_position, at))
	came_to_them += 1
	_lifted_against(a, r, sure, with, not light)
	return r if bool(f.get("meant", false)) else {}


## A burning house has burnt `a` (ValleyFireCrew): they are hurt and alight, cry, and run home; who goes down of it comes to again. Whose
## fire it was the matter's own deeds have written down (Arson, Wound), so nothing is booked here, and nobody goes for him for it.
func burnt_by_fire(a: ValleyResidents.Agent, harm: float) -> void:
	if planted_afar or a.age == "child" or rows.has(a.eid) or not _open_to_blows(a, ""):
		return
	var r := _step_in(a)
	if r.is_empty():
		_get_away(a, valley().player_actor.global_position)
		return
	var f: Dictionary = r["f"]
	r["told"] = true
	r["by_fire"] = true
	f["meant"] = true
	_enc()._apply_damage_to_target(f, {"raw_damage": harm, "armor_pierce": 0.5, "poise_damage": 0.0, "source": SpellField.SRC_TICK, "school": "heat",
		"hit_pos": a.pos + Vector3.UP, "attacker_slot": valley().local_slot, "attacker_pos": a.pos})
	if String(f["state"]) != "floored":
		SpellField.of(valley()).set_alight(f)
		_run_home(r, FLEE_MPS)
		_say(a, "burns", 2)


const CAST_FLIES_S := 6.0             # longer than any spell is on its way
static var planted_twice := false      # tests only: the cast and its wound are both charged
var _charged_casts: Array[Dictionary] = []      # {ev, until, rune}: casts the law has charged whose effect is still to come


## The law has charged the cast itself (MagicLaw), deed event `ev`; its effect may still meet somebody. `rune`: it lies there and waits (0: no rune).
func cast_charged(ev: int, rune := 0) -> void:
	if ev != 0:
		_charged_casts.append({"ev": ev, "until": INF if rune != 0 else _t + CAST_FLIES_S, "rune": rune, "sprung": rune == 0})


## The rune `id` goes off: what it does now is still that one cast.
func rune_sprung(id: int) -> void:
	for c: Dictionary in _charged_casts:
		if int(c.rune) == id and id != 0:
			c["sprung"] = true
			c["until"] = _t + 1.0


## One cast, one charge: it has wounded somebody (deed event `wound`), and the wound is the graver, so the charge for the cast is lifted.
func _one_charge(wound: int) -> void:
	var law := ValleyLaw.of(valley().session)
	for i in range(_charged_casts.size() - 1, -1, -1):
		var c := _charged_casts[i]
		if _t > float(c.until):
			_charged_casts.remove_at(i)
		elif bool(c.sprung) and wound != 0 and law != null and not planted_twice:
			law.forgive(valley().local_slot, int(c.ev))
			_charged_casts.remove_at(i)


## Sanctity on one of the town: it mends them, and whoever lies struck down gets up.
func _mended(r: Dictionary) -> void:
	if r.is_empty():
		return
	var f: Dictionary = r["f"]
	f["hp"] = minf(float(f["max_hp"]), float(f["hp"]) + MEND_HP)
	if String(f["state"]) == "floored":
		f["state_t"] = maxf(float(f["state_t"]), DOWN_S)
		_say(r["a"], "mended", 2)


const MEND_HP := 16.0


static func _id(eid: int) -> String:
	return "resident:%d" % eid


## Whom he has before him: the one he has locked, else the nearest within reach and before his face. Never a child, nobody
## another matter holds (a talk, an errand), and nobody indoors.
func _before(hero: RigActor, locked: String) -> ValleyResidents.Agent:
	var res := _res()
	var at := hero.global_position
	var face := Vector3(sin(hero.face_yaw), 0.0, cos(hero.face_yaw))
	var best: ValleyResidents.Agent = null
	var best_d := INF
	if locked == "" and not planted_nearest:       # over one who lies there and looking at them, it is for them, whoever sits nearer
		for e: int in rows:
			if String(rows[e]["f"]["state"]) == "floored" and is_instance_valid(rows[e]["f"].get("actor")):      # (read back, the bodies of before go first)
				var off := valley().player_ctrl._fallen_off(rows[e]["f"]["actor"] as RigActor)
				if off < best_d:
					best = rows[e]["a"]
					best_d = off
		if best != null:
			return best
	var warrant := _warrant_key()        # the guard who comes for him is on an errand, and may be struck on it
	for a: ValleyResidents.Agent in res.agents:
		if a.age == "child" or not (a.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK]):
			continue
		if not rows.has(a.eid) and not runs.has(a.eid) and (a.hidden_as_duelist or a.summoned or (res.external_hold.has(a.eid) and not _quarrels(a))) and a.key != warrant:
			continue
		var to := a.pos - at
		if absf(to.y) > 1.8:
			continue
		to.y = 0.0
		var d := to.length()
		if _id(a.eid) == locked and d <= LOCK_RAISE_M:
			return a
		if d < best_d and d <= RAISE_M and (d < 0.3 or to.dot(face) / d >= RAISE_COS):
			best = a
			best_d = d
	return best


## Two who stand and argue in the street (ValleyMatters) are struck as anybody is: that ends the quarrel, their hold is this one's then.
func _quarrels(a: ValleyResidents.Agent) -> bool:
	var h: Variant = _res().external_hold.get(a.eid, null)
	return not planted_quarrel_shields and h is Dictionary and (h as Dictionary).has("matters")


## Whose body lies on the ground now: arrests nobody, asks nothing.
func is_floored(key: String) -> bool:
	var r := row_of(key)
	return not r.is_empty() and String(r["f"]["state"]) == "floored"


## Whose body in the fight this is ({} for nobody's).
func row_by(body: Object) -> Dictionary:
	for e: int in rows:
		if body != null and is_instance_valid(rows[e]["f"].get("actor")) and rows[e]["f"]["actor"] == body:
			return rows[e]
	return {}


## Is he fighting somebody else? Also for a moment after: a foe that reels, turns to another or has just gone down is no reason
## for the next cut of the same flurry to be meant for whoever stands beside.
const ARMS_S := 8.0                   # after his last blow, or while one of the watch is at him


## The town is in arms against him: no errand is told him now (ValleyFirstHour's goal line rests).
func in_arms() -> bool:
	if _t - _blow_at <= ARMS_S:
		return true
	for eid: int in rows:
		var r: Dictionary = rows[eid]
		if _is_guard(r["a"]) and String((r["f"] as Dictionary).get("state", "")) != "floored":
			return true
	return false


func _in_a_fight_now(hero: RigActor) -> bool:
	if _foe_at(hero.global_position):
		_foe_seen = _t
	return _t - _foe_seen <= FOE_LEFT_S


## A foe or a beast that is at him, near.
func _foe_at(at: Vector3) -> bool:
	var lv := valley()
	var all: Array = _enc().get_lock_on_candidates(0, false)
	var wild := lv._wild_foes()
	if wild != null:
		all = all + wild.get_lock_on_candidates(0)
	for r: Dictionary in all:
		if bool(r.get("valid", false)) and String(r.get("kind", "")) != ValleyCombatEncounters.TOWNSMAN and bool(r.get("aggro", r.get("hostile", false))) \
				and (r.get("feet", r["point"]) as Vector3).distance_to(at) <= FOE_NEAR_M:
			return true
	return false


# ------------------------------------------------------------------ into the other body and back

func _step_in(a: ValleyResidents.Agent, made := {}) -> Dictionary:
	var us := Time.get_ticks_usec()
	var r := _new_body(a, made)
	last_build_ms = (Time.get_ticks_usec() - us) / 1000.0
	return r


func _new_body(a: ValleyResidents.Agent, made: Dictionary) -> Dictionary:
	if rows.size() >= MOST:
		return {}
	var enc := _enc()
	var res := _res()
	if _pid(a) == 0 and not planted_unentered:       # never talked with: they are one of the town from the first blow, or nobody would bury them
		ValleyTalk.of(valley()).enter(a)
	var guard := _is_guard(a)
	var most := GUARD_HP if guard else float(HP.get(a.age, 46.0))
	var us := Time.get_ticks_usec()
	var look: Variant = made["look"] if made.has("look") else res.look_again(a)
	last_parts = [made.has("look"), (Time.get_ticks_usec() - us) / 1000.0]
	us = Time.get_ticks_usec()
	var spec := {
		"id": _id(a.eid), "brain_id": "townsman", "kind": ValleyCombatEncounters.TOWNSMAN, "display_name": a.speaker, "faction": "belorgard",
		"pos": a.pos, "look": look, "rig_desc": made.get("desc"), "archetype": "ash_spear" if a.held_r == &"spear" else ("arming_sword" if guard else "unarmed"),
		"hostile": false, "at_ease": true, "hp": most, "poise": 40.0 if guard else 22.0, "attack_damage": 9.0 if guard else 5.0, "attack_poise": 8.0,
		"move_speed": 3.2, "armor_type": "leather" if guard else "cloth", "armor_dr": 0.15 if guard else 0.0, "person_key": a.key,
	}
	var f := enc.spawn_battle_fighter(spec)
	if f.is_empty():
		return {}
	last_parts.append((Time.get_ticks_usec() - us) / 1000.0)
	us = Time.get_ticks_usec()
	var was: Dictionary = _hurt.get(a.key, {})
	if int(was.get("day", -1)) == res.clock.day():
		f["hp"] = maxf(1.0, most * float(was["frac"]))
	f["yaw"] = a.yaw
	var actor := f["actor"] as EncounterActor
	actor.place(a.pos, a.yaw)
	if a.held_r != &"" and not guard:        # what they had in their hands is still there: the smith's hammer, the tankard
		actor.rig.hold(&"weapon_r", AiProps.make_prop(a.held_r))
	if a.held_l != &"":
		actor.rig.hold(&"weapon_l", AiProps.make_prop(a.held_l))
	runs.erase(a.eid)
	res.external_hold[a.eid] = HOLD
	a.hidden_as_duelist = true
	if a.rig != null and is_instance_valid(a.rig):
		actor.take_over(a.rig)
		a.rig.visible = false
	last_parts.append((Time.get_ticks_usec() - us) / 1000.0)
	res.places.release_seat(a.key)
	a.seated = false
	a.pose_kind = &""
	var r := {"a": a, "f": f, "last_at": _t, "told": false, "guard": guard, "going": ""}
	rows[a.eid] = r
	return r


func _step_out(r: Dictionary, indoors: bool) -> void:
	var a: ValleyResidents.Agent = r["a"]
	var f: Dictionary = r["f"]
	var res := _res()
	SpellField.of(valley()).let_go(_id(a.eid))      # (the next body of the same name owes nothing to this one)
	_hurt[a.key] = {"day": res.clock.day(), "frac": float(f["hp"]) / float(f["max_hp"])}
	a.pos = f["pos"]
	a.yaw = float(f["yaw"])
	rows.erase(a.eid)
	_enc().remove_battle_fighter(String(f["id"]))
	if indoors:
		a.phase = ValleyResidents.PH_INDOORS
		a.final_phase = ValleyResidents.PH_INDOORS
		a.seat_id = ""
	elif a.rig != null and is_instance_valid(a.rig):
		a.rig.visible = true
	res.back_to_day(a)


func _is_guard(a: ValleyResidents.Agent) -> bool:
	return PeopleSim._is_guard(_store(), _pid(a)) if _pid(a) != 0 else false


func _store() -> Object:
	var lv := valley()
	return lv.session.deeds.ensure() if lv != null and lv.session != null and lv.session.deeds != null else null


func _pid(a: ValleyResidents.Agent) -> int:
	var s := _store()
	return int(s.call(&"person_by_key", StringName(a.key))) if s != null else 0


# ------------------------------------------------------------------ what they do

func _go_on(r: Dictionary, res: ValleyResidents, hero: RigActor) -> void:
	var a: ValleyResidents.Agent = r["a"]
	var f: Dictionary = r["f"]
	if not is_instance_valid(f.get("actor")) or res.agent(a.key) != a:
		rows.erase(a.eid)
		return
	res.external_hold[a.eid] = HOLD          # (the watch's own errand gives its man back in the middle of a fight)
	a.hidden_as_duelist = true
	a.pos = f["pos"]
	a.yaw = float(f["yaw"])
	var state := String(f["state"])
	var far := a.pos.distance_to(hero.global_position)
	if state == "floored":
		if float(f["state_t"]) >= DOWN_S:
			var actor := f["actor"] as EncounterActor
			actor.take_over(actor.rig, UP_S)
			actor.get_up(1.0)
			f["hp"] = float(f["max_hp"]) * 0.35
			f["meant"] = false
			actor.set(&"mortal", false)
			r["lay"] = false
			f["state"] = "idle"
			if bool(r["guard"]) and int(r.get("ev", 0)) != 0:      # he is the watch: he needs nobody to tell him who it was
				var law := ValleyLaw.of(valley().session)
				if law != null and not law.is_answered(valley().local_slot, int(r["ev"])):
					law.inform(valley().local_slot, int(r["ev"]), _pid(a), a.key)
					r["last_at"] = _t
					return
			_run_home(r, WALK_MPS)
		return
	_enc().stands_again(f)
	if state == "startled":
		return
	if bool(r.get("begs", false)):
		if far > BEG_M or _t - float(r["last_at"]) > BEG_S:
			r["begs"] = false
			_run_home(r, FLEE_MPS)
		elif not (state in ["begs", "staggered"]):
			f["state"] = "begs"
			f["state_t"] = 0.0
		return
	var wants_him := bool(r["guard"]) and _warrant_key() == a.key
	if bool(f["aggro"]):
		if hero.is_down() or hero.yielded or far > maxf(GIVE_UP_M, float(r.get("from_m", 0.0)) + 6.0) or _t - float(r["last_at"]) > FIGHT_S or (bool(r["guard"]) and _still_s > STILL_S):
			f["aggro"] = false
			f["state"] = "idle"
			f["state_t"] = 0.0
		return
	if wants_him and far <= GIVE_UP_M:           # the warrant is his: he comes up to him and has his word (the arrest card)
		if far > 2.3:
			if String(r["going"]) != "him" or int(f.get("way_i", 0)) >= (f.get("way", PackedVector2Array()) as PackedVector2Array).size():
				_send(r, "him", Vector2(hero.global_position.x, hero.global_position.z), ValleyWatchPursuit.STRIDE_MPS)
		else:
			if not hero.is_down():
				hero.rise()                      # taken: he is told to get up, and answers standing
			f["way"] = PackedVector2Array()
			f["yaw"] = PathWalk.turn(float(f["yaw"]), atan2(hero.global_position.x - a.pos.x, hero.global_position.z - a.pos.z), 1.0 / 60.0)
		return
	if String(r["going"]) == "him":
		r["going"] = ""
	if String(r["going"]) == "":
		if _t - float(r["last_at"]) < CALM_S:
			f["home_pos"] = f["pos"]
			return
		if _hall_dead and _in_hall(a.pos):       # nobody goes back to his cup beside the dead; the watch stays by them a while
			if not bool(r["guard"]) or _t - float(r["last_at"]) > KNEELS_S:
				_run_home(r, WALK_MPS)
			return
		_send(r, "place", a.target, WALK_MPS)
		return
	if state == "idle":                      # out of a stagger or a fright: on he goes
		f["state"] = "on_foot"
		f["state_t"] = 0.0
	var way: PackedVector2Array = f.get("way", PackedVector2Array())
	var there := int(f.get("way_i", 0)) >= way.size()
	if String(r["going"]) == "home" and there:
		_step_out(r, true)
	elif String(r["going"]) == "place" and _unseen(a.pos):
		_step_out(r, false)


func _unseen(at: Vector3) -> bool:
	var lv := valley()
	var cam := lv.get_viewport().get_camera_3d() if lv.is_inside_tree() else null
	if cam == null or cam.global_position.distance_to(at) > UNSEEN_M:
		return true
	return not cam.is_position_in_frustum(at + Vector3.UP * 0.2) and not cam.is_position_in_frustum(at + Vector3.UP) \
		and not cam.is_position_in_frustum(at + Vector3.UP * 1.7)


func _send(r: Dictionary, what: String, to: Vector2, pace: float) -> void:
	var f: Dictionary = r["f"]
	var res := _res()
	var from := Vector2((f["pos"] as Vector3).x, (f["pos"] as Vector3).z)
	r["going"] = what
	f["way"] = res.nav.plain_path(from, to) if res.nav != null else PackedVector2Array([to])
	f["way_i"] = 0
	f["way_mps"] = pace
	if String(f["state"]) != "staggered":
		f["state"] = "on_foot"
		f["state_t"] = 0.0


func _run_home(r: Dictionary, pace: float) -> void:
	var a: ValleyResidents.Agent = r["a"]
	_send(r, "home", _res().places.home(String(a.person.get("home", "")))["door"] as Vector2, pace)


## A blow has landed on one of them (ValleyDeedsPresenter.on_combat_hit).
func on_hit(hit: Dictionary) -> void:
	var r: Dictionary = {}
	for e: int in rows:
		if _id(e) == String(hit.get("target_id", "")):
			r = rows[e]
	if r.is_empty():
		return
	var a: ValleyResidents.Agent = r["a"]
	var f: Dictionary = r["f"]
	r["last_at"] = _t
	var burns := String(hit.get("source", "")) == SpellField.SRC_TICK      # what burns on is no new blow of his
	if not burns:
		_blow_at = _t
		r["from_m"] = a.pos.distance_to(valley().player_actor.global_position)      # struck from afar they come that far for him
	_res().hush_s = HUSH_S
	if bool(hit.get("finished", false)):
		dead.died(r)
		return
	if String(f["state"]) == "floored" and not bool(r.get("lay", false)):
		r["lay"] = true
		f["meant"] = false                   # what felled them is over: the rest of the flurry is not for their life
		_cry_down(a)
	if not bool(r["told"]):
		r["told"] = true
		var dp := valley()._deeds_presenter()
		if dp != null:
			var rec := dp.struck_townsman(a.key)
			r["ev"] = int(rec.get("event", 0))
			if String(hit.get("source", "")) in [SpellField.SRC_HIT, SpellField.SRC_SPREAD]:
				_one_charge(int(rec.get("event", 0)))
			_alarm(rec, a)
	if String(f["state"]) == "floored" or bool(f["aggro"]) or burns:
		return
	if String(r["going"]) == "home":
		if not bool(r.get("begs", false)):
			r["begs"] = true
			_say(a, "begs", 2)
		return
	var tr: Array = _store().persons[_pid(a)].traits if _pid(a) != 0 else [0, 0, 0, 0, 0, 0, 0, 0]
	if bool(r["guard"]) or E.pole(tr, &"bold") >= 30 or E.pole(tr, &"hot") >= 50:
		f["aggro"] = true
		f["home_pos"] = f["pos"]
		if String(f["state"]) != "staggered":
			f["state"] = "chase"
			f["state_t"] = 0.0
		_say(a, "fights", 2)
	else:
		_run_home(r, FLEE_MPS)
		_say(a, "burns" if String(hit.get("school", "")) == "heat" else "flees", 2)


# ------------------------------------------------------------------ those who see it

func _warrant_key() -> String:
	var lv := valley()
	var dl: ValleyDeeds = lv.session.deeds if lv != null and lv.session != null else null
	return String(dl.arrest_goal(lv.local_slot).get("guard_key", "")) if dl != null else ""


## `victim` has been struck and it is known who saw it (`rec`, the deed as it was written down).
func _alarm(rec: Dictionary, victim: ValleyResidents.Agent, killing := false) -> void:
	var res := _res()
	var s := _store()
	if rec.is_empty() or s == null:
		return
	var hero := valley().player_actor.global_position
	if _in_hall(victim.pos):
		for x: ValleyResidents.Agent in res.agents:
			if x.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK] and _in_hall(x.pos):
				_sat_there[x.eid] = _t
	var vid := _pid(victim)
	var helpers := 0
	for e: int in rows:
		helpers += 1 if bool(rows[e].get("helps", false)) else 0
	var sent := String(rec.get("hue_and_cry", "")) != "" or runs.values().any(func(x: Dictionary) -> bool: return String(x["what"]) == "watch")
	var saw: Array = rec.get("witnesses", [])
	var keeper := InnDeedsBridge.keeper(s)
	var room := killing and _in_hall(victim.pos)
	if not planted_keeper_walks:                      # nobody finishes a tune, a habit or a quarrel over a blow that falls beside them
		for x: ValleyResidents.Agent in res.agents:
			var h: Variant = res.external_hold.get(x.eid, null)
			if h is Dictionary and ((h as Dictionary).has("habits") or (h as Dictionary).has("matters")) and (x.pos.distance_to(hero) <= SEEN_NEAR_M or room and _in_hall(x.pos)):
				res.external_hold.erase(x.eid)
				x.pose_kind = &""
	var near: Array = res.agents.filter(func(x: ValleyResidents.Agent) -> bool:
		return x != victim and x.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK] and not rows.has(x.eid) \
			and (_looks_on(x) or not runs.has(x.eid) and not res.external_hold.has(x.eid)) and not x.hidden_as_duelist and not _is_guard(x))
	near.sort_custom(func(x: ValleyResidents.Agent, y: ValleyResidents.Agent) -> bool: return x.pos.distance_squared_to(hero) < y.pos.distance_squared_to(hero))
	if room:
		_watch_rises(victim)
	var mourner: ValleyResidents.Agent = null
	var about: Array = near.duplicate()      # and whoever got away from him when they were struck down
	for y: Dictionary in runs.values():
		if String(y["what"]) == "away" and y["a"] != victim:
			about.append(y["a"])
	for x: ValleyResidents.Agent in about:
		var id := _pid(x)
		if room and id != 0 and id != keeper and x.age != "child" and _was_there(x) and int(s.call(&"opinion", id, vid)) >= FRIEND_PM \
				and (mourner == null or int(s.call(&"opinion", id, vid)) > int(s.call(&"opinion", _pid(mourner), vid))):
			mourner = x
	if room and mourner == null and not planted_sit_on:             # nobody there was fond of them: the nearest who is no fighter, if he sat close by
		for x: ValleyResidents.Agent in about:
			var id := _pid(x)
			if id != 0 and id != keeper and x.age != "child" and _was_there(x) and x.pos.distance_to(victim.pos) <= (NEXT_TO_M if _in_hall(x.pos) else COMES_BACK_M) \
					and E.pole(s.get(&"persons")[id].traits, &"bold") < 30 \
					and (mourner == null or x.pos.distance_squared_to(victim.pos) < mourner.pos.distance_squared_to(victim.pos)):
				mourner = x
	var comes_back := mourner != null and (runs.has(mourner.eid) or not _in_hall(mourner.pos))      # out of doors by now, running or not
	var lies: Dictionary = dead.bodies.get(victim.key, {})
	var mid := TownDead.middle(lies) if not lies.is_empty() else victim.pos          # they lie a pace away from where their feet stood
	if comes_back:
		var back := _run(mourner, _beside(mid, victim.pos, mourner.pos, hero), "kneel")
		back["body"] = mid
	var hall := _in_hall(victim.pos) and not planted_sit_on
	for x: ValleyResidents.Agent in near:
		if comes_back and x == mourner:
			continue
		var id := _pid(x)
		var d := x.pos.distance_to(hero)
		if id != 0 and id == keeper and _in_hall(x.pos):          # her house: she stays behind her bar, and calls
			if room:
				_call_out(x, "keeper", 2)
				_run(x, _res().places.anchor("inn_bar", "bar"), "bar")
			continue
		if x.age == "child" or id == 0:
			if d <= SEEN_NEAR_M:
				_get_away(x, hero)
			continue
		if not (id in saw) and not (hall and _in_hall(x.pos)):       # (under one roof the cry reaches every table)
			continue
		var tr: Array = s.get(&"persons")[id].traits
		var close := int(s.call(&"opinion", id, vid)) >= FRIEND_PM or (int(s.call(&"bonds", id, vid)) & (E.B_KIN | E.B_SPOUSE)) != 0
		if helpers < HELPERS and close and E.pole(tr, &"bold") >= 30 and d <= SEEN_NEAR_M * 1.5:
			var r := _step_in(x)
			if not r.is_empty():
				helpers += 1
				r["helps"] = true
				r["told"] = true
				_turn_on_him(r)
				_say(x, "helps", 2)
				continue
		if x == mourner:
			var by := _run(x, _beside(mid, victim.pos, x.pos, hero), "kneel")
			by["body"] = mid
		elif not sent and _run_for_the_watch(x, int(rec.get("event", 0)), id):
			sent = true
		elif d <= SEEN_NEAR_M:
			_get_away(x, hero)
	if _in_hall(victim.pos) and _t - _trip_at > TRIP_AGAIN_S:
		_one_trips()


## In a hall that runs somebody trips, once: not the first out and nobody old.
func _one_trips() -> void:
	var may: Array = runs.values().filter(func(x: Dictionary) -> bool: return String(x["what"]) == "away" and float(x["v"]) == 0.0 and (x["a"] as ValleyResidents.Agent).age == "adult" and _in_hall((x["a"] as ValleyResidents.Agent).pos))
	if may.size() < 4:
		return
	may.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return (x["a"] as ValleyResidents.Agent).eid < (y["a"] as ValleyResidents.Agent).eid)
	may[may.size() / 2]["trips_in"] = 0.9
	_trip_at = _t


const TRIP_AGAIN_S := 60.0
var _trip_at := -INF


## In the hall now, running from it, or in it when the blows began.
func _was_there(x: ValleyResidents.Agent) -> bool:
	return _in_hall(x.pos) or runs.has(x.eid) or _t - float(_sat_there.get(x.eid, -INF)) < WAS_THERE_S and not planted_forgets


## In the Flagon's own hall.
func _in_hall(at: Vector3) -> bool:
	var land: Variant = valley().world.get(&"landscape") if valley().world != null else null
	return land is Object and is_instance_valid(land) and (land as Object).has_method(&"in_tavern") and bool((land as Object).call(&"in_tavern", at))


## A place at the side of one who lies there (`mid` the middle, `feet` where they stood): the mourner's own side if it is free, not in
## a table and not in him who stands over the dead.
func _beside(mid: Vector3, feet: Vector3, from: Vector3, hero := Vector3.INF) -> Vector2:
	var at := Vector2(mid.x, mid.z)
	var off := Vector2(from.x - mid.x, from.z - mid.z)
	var along := Vector2(feet.x - mid.x, feet.z - mid.z)
	var side := along.normalized().orthogonal() if along.length() > 0.3 else (off.normalized() if off.length() > 0.05 else Vector2.RIGHT)
	if side.dot(off) < 0.0:
		side = -side
	var nav := _res().nav
	var his := Vector2(hero.x, hero.z)
	var far := at + side * KNEEL_M            # between tables, with him in the only gap: as far from him as may be, never inside him
	for m: float in [KNEEL_M, KNEEL_M + 0.25]:
		for turn: float in [0.0, 0.5, -0.5, PI, PI + 0.5, PI - 0.5, 1.0, -1.0, PI + 1.0, PI - 1.0, PI * 0.5, -PI * 0.5]:
			var to := at + side.rotated(turn) * m
			var free := nav == null or nav.box_index_at(to, 0.2) < 0
			if free and (hero == Vector3.INF or to.distance_to(his) >= KNEEL_OFF_HIM_M):
				return to
			if hero != Vector3.INF and to.distance_to(his) > far.distance_to(his) and (free or far.distance_to(his) < 0.7):
				far = to
	return far


## Who fights in the hall goes round one who kneels there, not through them.
func _round_the_kneeler() -> void:
	for x: Dictionary in runs.values():
		var a: ValleyResidents.Agent = x["a"]
		if String(x["what"]) != "kneel" or a.pose_kind != &"kneel" or planted_through_the_kneeler:
			continue
		for r: Dictionary in rows.values():
			var f: Dictionary = r["f"]
			var off := (f["pos"] as Vector3) - a.pos
			off.y = 0.0
			if String(f["state"]) != "floored" and off.length() < ROUND_M:
				var out := off.normalized() if off.length() > 0.02 else Vector3(cos(a.yaw), 0.0, -sin(a.yaw))
				f["pos"] = (f["pos"] as Vector3) + out * (ROUND_M - off.length())


const ROUND_M := 0.6
var planted_through_the_kneeler := false       # tests only: as until 30 December


static var planted_kneels_walking := false      # op_lint: static ok, tests only (test_killing_in_the_hall KH6): as it was until 30 December


## While somebody lies dead in the hall nobody sits there over a cup: one after another they get up and go home, and whoever's day
## leads there later turns away. The keeper stays in her house, the watch has its errand, who kneels by the dead is let be.
func _empty_the_hall(dt: float) -> void:
	_hall_t -= dt
	if _hall_t > 0.0 or planted_sit_on:
		return
	_hall_t = GET_UP_S
	var lies := false
	for key: String in dead.fallen():
		var p: Array = dead.fallen()[key]["pos"]
		lies = lies or _in_hall(Vector3(float(p[0]), float(p[1]), float(p[2])))
	_hall_dead = lies
	if lies and _in_hall(valley().player_actor.global_position):
		_res().hush_s = HUSH_S
	if not lies:
		return
	var res := _res()
	var keeper := InnDeedsBridge.keeper(_store())
	for a: ValleyResidents.Agent in res.agents:
		if a.prop in CUPS and _in_hall(a.pos):       # nor does anybody stand there with one, the keeper as little as who walks out
			a.prop = &""
		if not (a.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK]) or rows.has(a.eid) or runs.has(a.eid) or a.hidden_as_duelist \
				or res.external_hold.has(a.eid) or _is_guard(a):
			continue
		if _pid(a) == keeper and keeper != 0:      # held by a word with somebody when the blow fell, she heard no alarm: to her bar now, and she stays there
			if _in_hall(a.pos) and not planted_keeper_walks and a.pos.distance_to(valley().player_actor.global_position) < BY_HER_BAR_M:
				_run(a, res.places.anchor("inn_bar", "bar"), "bar")
				return
			continue
		if _in_hall(a.pos) or _in_hall(Vector3(a.target.x, dead_floor_y(), a.target.y)):
			_run(a, res.places.home(String(a.person.get("home", "")))["door"] as Vector2, "home")
			return


static var planted_keeper_walks := false      # op_lint: static ok, tests only (test_killing_in_the_hall KH3): as until 30 December


func dead_floor_y() -> float:
	return (FlagonDoor.of(valley()).entry().get("door", Vector3.ZERO) as Vector3).y + 0.1


func _turn_on_him(r: Dictionary) -> void:
	var f: Dictionary = r["f"]
	var a: ValleyResidents.Agent = r["a"]
	if a.held_r in CUPS:                 # nobody goes for him with a tankard in the fist
		if not bool(r["guard"]):           # (the watch have their sword there)
			(f["actor"] as EncounterActor).rig.hold(&"weapon_r", null)
		if a.rig != null and is_instance_valid(a.rig):
			a.rig.hold(&"weapon_r", null)
		a.held_r = &""
		a.prop = &""
	r["last_at"] = _t
	f["aggro"] = true
	f["meant"] = true
	f["home_pos"] = f["pos"]
	f["state"] = "chase"
	f["state_t"] = 0.0


## A guard with his warrant has come up on foot while blows still fall: he fights.
func _the_watch_comes(hero: RigActor) -> void:
	if _t - _blow_at > HOT_S or hero.is_down() or hero.yielded:          # (on his knees he is arrested, not fought)
		return
	var key := _warrant_key()
	var a := _res().agent(key) if key != "" else null
	if a == null or rows.has(a.eid) or not (a.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK]) or a.pos.distance_to(hero.global_position) > GUARD_IN_M:
		return
	var r := _step_in(a)
	if not r.is_empty():
		r["told"] = true
		_turn_on_him(r)
		_say(a, "watch", 2)


func _run(a: ValleyResidents.Agent, to: Vector2, what: String) -> Dictionary:
	var res := _res()
	res.external_hold[a.eid] = HOLD
	res.places.release_seat(a.key)
	a.seated = false
	a.pose_kind = &""
	var takes := a.prop in CUPS and what in ["away", "watch"] and cups.room() and not runs.values().any(func(y: Dictionary) -> bool: return y["a"] != a and y.has("cup"))
	var cup := a.prop
	if a.prop in CUPS and not takes:
		a.prop = &""
	a.phase = ValleyResidents.PH_WALK
	var here := Vector2(a.pos.x, a.pos.z)
	var x := {"a": a, "way": res.nav.find_path(here, to) if res.nav != null else PackedVector2Array([to]), "i": 0, "what": what, "left": LOOK_BACK_S, "v": 0.0}
	if takes:                            # one of them has it in the hand still, and sees at the door that he has
		x["cup"] = cup
	runs[a.eid] = x
	return x


## The nearest guard out of doors hears it from `a`, when `a` has got to him.
func _run_for_the_watch(a: ValleyResidents.Agent, ev: int, teller: int) -> bool:
	var best: ValleyResidents.Agent = null
	for g: ValleyResidents.Agent in _res().agents:
		if g.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK] and _is_guard(g) and not rows.has(g.eid) \
				and (best == null or g.pos.distance_squared_to(a.pos) < best.pos.distance_squared_to(a.pos)):
			best = g
	if best == null or ev == 0:
		return false
	var x := _run(a, Vector2(best.pos.x, best.pos.z), "watch")
	x["guard"] = best
	x["ev"] = ev
	x["teller"] = teller
	return true


## Out of his reach: straight away from him if the way is free, else the freest of the other ways.
func _get_away(a: ValleyResidents.Agent, from: Vector3) -> void:
	if planted_sit_on:
		return
	var here := Vector2(a.pos.x, a.pos.z)
	var off := here - Vector2(from.x, from.z)
	off = off.normalized() if off.length() > 0.05 else Vector2(sin(a.yaw), cos(a.yaw))
	var best := here + off * AWAY_M
	var best_d := -1.0
	for turn: float in [0.0, 0.6, -0.6, 1.2, -1.2]:
		var to := here + off.rotated(turn) * AWAY_M
		if _res().nav != null and _res().nav.box_index_at(to, 0.4) >= 0:
			continue
		var d := to.distance_to(Vector2(from.x, from.z)) - absf(turn)
		for y: Dictionary in runs.values():                    # nobody stops where another already stops
			var end: PackedVector2Array = y["way"]
			if y["a"] != a and not end.is_empty() and end[end.size() - 1].distance_to(to) < APART_M + 0.2:
				d -= 1.5
		if d > best_d:
			best = to
			best_d = d
	_run(a, best, "away")


## A few steps back from him, their eyes on him, and on with their day (StreetEyes).
func step_back(a: ValleyResidents.Agent, from: Vector3) -> void:
	var off := Vector2(a.pos.x - from.x, a.pos.z - from.z)
	off = off.normalized() if off.length() > 0.05 else Vector2(sin(a.yaw), cos(a.yaw))
	for turn: float in [0.0, 0.7, -0.7, 1.3, -1.3]:
		var to := Vector2(a.pos.x, a.pos.z) + off.rotated(turn) * STEP_BACK_M
		if _res().nav == null or _res().nav.box_index_at(to, 0.4) < 0:
			var x := _run(a, to, "away")
			x["left"] = 2.5
			return


## They walk up to within `near` of him, look on for `secs`, and go back to their day.
func come_to_look(a: ValleyResidents.Agent, at: Vector3, near: float, secs: float) -> void:
	var off := Vector2(a.pos.x - at.x, a.pos.z - at.z)
	if off.length() <= near:
		return
	var x := _run(a, Vector2(at.x, at.z) + off.normalized() * near, "look")
	x["left"] = secs
	x["mps"] = WALK_MPS * 1.2


const STEP_BACK_M := 2.6


## Come to see a spell (StreetEyes): on nobody's errand, so whatever happens next they answer as the rest do.
func _looks_on(a: ValleyResidents.Agent) -> bool:
	return runs.has(a.eid) and String(runs[a.eid]["what"]) == "look"


func _run_on(x: Dictionary, res: ValleyResidents, hero: RigActor, dt: float) -> void:
	var a: ValleyResidents.Agent = x["a"]
	if res.agent(a.key) != a:
		runs.erase(a.eid)
		return
	res.external_hold[a.eid] = HOLD
	if x.has("cup") and (not _in_hall(a.pos) or a.phase != ValleyResidents.PH_WALK):
		if a.rig != null and a.rig.visible and a.rig.held(&"weapon_r") != null:
			cups.let_fall(valley(), x["cup"], a.rig.held(&"weapon_r").global_position, Vector3(a.vel.x, 0.3, a.vel.y) * 0.5 if a.vel != Vector2.ZERO else Vector3(sin(a.yaw), 0.3, cos(a.yaw)) * 0.5 * float(x["v"]), a.pos.y)
		x.erase("cup")
	a.prop = x["cup"] if x.has("cup") else (&"" if a.prop in CUPS else a.prop)      # (the day's plan had put it back into the hand)
	if x.has("trips_in"):
		x["trips_in"] = float(x["trips_in"]) - dt
		if float(x["trips_in"]) <= 0.0:              # a foot on a hem, a bench's leg: down with the shoulders, two short steps, and on
			x.erase("trips_in")
			x["v"] = float(x["v"]) * 0.3
			tripped += 1
			if a.anim != null:
				a.anim.hit_react(Vector3(0.0, 0.0, 1.0), 1.5)
	var here := Vector2(a.pos.x, a.pos.z)
	if String(x["what"]) == "watch":
		var g: ValleyResidents.Agent = x["guard"]
		var to := Vector2(g.pos.x, g.pos.z)
		if here.distance_to(to) <= 2.2:
			var law := ValleyLaw.of(valley().session)
			if law != null:
				law.fetch(valley().local_slot, g.key, int(x["ev"]), int(x["teller"]))
			x["what"] = "away"
			x["way"] = PackedVector2Array()
		elif int(x["i"]) >= (x["way"] as PackedVector2Array).size():       # he has walked on: after him
			x["way"] = res.nav.find_path(here, to) if res.nav != null else PackedVector2Array([to])
			x["i"] = 0
	var way: PackedVector2Array = x["way"]
	if int(x["i"]) >= way.size() and String(x["what"]) == "home":
		a.speed_now = 0.0
		a.phase = ValleyResidents.PH_INDOORS
		a.final_phase = ValleyResidents.PH_INDOORS
		a.seat_id = ""
		runs.erase(a.eid)
		res.back_to_day(a)
		return
	if int(x["i"]) >= way.size() and String(x["what"]) == "kneel":
		var by: Vector3 = x["body"]
		if x["v"] != 0.0:
			x["left"] = KNEELS_S
		x["v"] = 0.0
		a.speed_now = 0.0
		a.yaw = PathWalk.turn(a.yaw, atan2(by.x - a.pos.x, by.z - a.pos.z), dt)
		if not planted_kneels_walking:
			a.phase = ValleyResidents.PH_AT       # there, not on the way: who walks has no pose, and the mourner stood upright by the dead
			a.talk_look = NAN
		a.pose_kind = &"kneel"
		x["left"] = float(x["left"]) - dt
		if float(x["left"]) <= 0.0:
			a.pose_kind = &""
			runs.erase(a.eid)
			res.back_to_day(a)
		return
	if int(x["i"]) >= way.size():
		x["v"] = 0.0
		a.speed_now = 0.0
		if String(x["what"]) == "bar" and _hall_dead and a.pos.distance_to(hero.global_position) < BY_HER_BAR_M:
			x["left"] = 1.0
		x["left"] = float(x["left"]) - dt
		var at := hero.global_position
		a.yaw = PathWalk.turn(a.yaw, atan2(at.x - a.pos.x, at.z - a.pos.z), dt)
		if float(x["left"]) <= 0.0 and _t - _blow_at > LOOK_BACK_S:
			runs.erase(a.eid)
			res.back_to_day(a)
		return
	x["v"] = move_toward(float(x["v"]), float(x.get("mps", RUN_MPS)) * (0.8 if a.age == "elder" else 1.0), 7.0 * dt)
	var stood := here
	here = _behind_whom(x, here, way[int(x["i"])], dt)
	var step := float(x["v"]) * dt
	while step > 0.0 and int(x["i"]) < way.size():
		var wp := way[int(x["i"])]
		var d := here.distance_to(wp)
		if d <= step:
			here = wp
			step -= d
			x["i"] = int(x["i"]) + 1
		else:
			var dir := (wp - here) / d
			here += dir * step
			step = 0.0
			a.yaw = PathWalk.turn(a.yaw, atan2(dir.x, dir.y), dt)
	a.pos = res.places.ground(_round_whom(x, stood, here, dt))
	a.speed_now = float(x["v"])


## Fear in body and face, in the frame of its cause, and gone when it is over: the same for the cheap figure on the run and for the
## fighting body, so that the change from one to the other is not seen.
var _afraid: Dictionary = {}          # eid -> agent: whose face and body carry it now
static var planted_calm := false      # op_lint: static ok, tests only (test_killing_in_the_hall KH13): they fled as if they went to market

func _show_fear() -> void:
	var now := {}
	for x: Dictionary in runs.values():
		var a: ValleyResidents.Agent = x["a"]
		var what := String(x["what"])
		if what in ["away", "watch"]:
			_wears(a, &"flees" if float(x["v"]) > 0.4 else &"", &"afraid")
			now[a.eid] = a
		elif what in ["kneel", "home"]:
			_wears(a, &"", &"grief" if what == "kneel" else &"sad")
			now[a.eid] = a
	for r: Dictionary in rows.values():
		var f: Dictionary = r["f"]
		var actor := f.get("actor") as EncounterActor
		if actor == null or not is_instance_valid(actor) or actor.anim == null:
			continue
		var state := String(f["state"])
		var act: StringName = &""
		if state in ["startled", "begs"]:
			act = StringName(state)
			r["scared_at"] = _t
		elif not bool(f["aggro"]) and not bool(r["guard"]) and state != "floored" and _t - float(r.get("scared_at", -INF)) < SCARED_S and String(r["going"]) == "home":
			act = &"flees"
		actor.anim.fear = &"" if planted_calm else act
		actor.anim.hurt = state != "floored" and not bool(f["aggro"]) and float(f["hp"]) < 0.5 * float(f["max_hp"]) and not planted_calm
		if actor.rig != null and _t - float(r.get("scared_at", -INF)) < SCARED_S and not planted_calm:
			actor.rig.set_mood(&"afraid", 0.5)
	for e: int in _afraid:
		if not now.has(e):
			_wears(_afraid[e], &"", &"rest")
	_afraid = now


func _wears(a: ValleyResidents.Agent, act: StringName, mood: StringName) -> void:
	a.fear = &"" if planted_calm else act
	if a.rig != null and is_instance_valid(a.rig):
		a.rig.set_mood(&"rest" if planted_calm else mood)


const SCARED_S := 12.0
const APART_M := 0.54                 # between two who run: shoulder at shoulder, a press and no queue, but nobody in the other
const SQUEEZE_S := 1.5                # so long he lets others go first; then he pushes past them, so that no door stays shut by two
const BODIES_M := 0.44                # nearer than this they stand in one another, however great the haste
const STUCK_S := 3.0
static var planted_through_each_other := false      # op_lint: static ok, tests only (test_killing_in_the_hall KH12): as it was until 30 December


## Many run for one door: whoever has another close before him runs no faster than that one, waits while he is in his back, and steps
## aside where there is room. Of two who are in each other's way the one with the shorter way left goes first. Where he is now.
func _behind_whom(x: Dictionary, here: Vector2, wp: Vector2, dt: float) -> Vector2:
	if planted_through_each_other:
		return here
	var a: ValleyResidents.Agent = x["a"]
	var dir := (wp - here).normalized()
	var left := _way_left(x, here)
	var waits := false
	var aside := Vector2.ZERO
	for y: Dictionary in runs.values():
		var b: ValleyResidents.Agent = y["a"]
		var off := Vector2(b.pos.x, b.pos.z) - here
		var d := off.length()
		if b == a or d > APART_M + 0.4 or absf(b.pos.y - a.pos.y) > 1.0:
			continue
		var his := _way_left(y, here + off)
		var first := his > left or his == left and b.eid > a.eid
		if off.dot(dir) < -0.1 * d or first and d >= APART_M:
			continue
		if d < APART_M:
			waits = waits or not first            # (who goes first does not stop for one who waits: he runs round him)
			aside -= off / d if d > 0.02 else dir.orthogonal()
		else:
			x["v"] = minf(float(x["v"]), maxf(float(y["v"]), 0.8))
	if not waits:
		x["squeeze"] = 0.0
		return _aside(here, aside, dt)
	x["squeeze"] = float(x.get("squeeze", 0.0)) + dt
	if float(x["squeeze"]) > SQUEEZE_S:
		return here
	x["v"] = 0.0
	return _aside(here, aside, dt)


## Whatever haste and pushing make of this step (`stood` -> `here`): it ends in nobody. Whoever would come nearer than two bodies are
## thick slides round the other; only one who has been stuck so for long goes through, so that no door is ever shut for good.
func _round_whom(x: Dictionary, stood: Vector2, here: Vector2, dt: float) -> Vector2:
	if planted_through_each_other:
		return here
	var a: ValleyResidents.Agent = x["a"]
	var to := here
	for y: Dictionary in runs.values():
		var b: ValleyResidents.Agent = y["a"]
		var mid := Vector2(b.pos.x, b.pos.z)
		var was := stood.distance_to(mid)
		if b == a or absf(b.pos.y - a.pos.y) > 1.0 or to.distance_to(mid) >= minf(BODIES_M, was):
			continue
		var out := (stood - mid) / was if was > 0.02 else Vector2.RIGHT.rotated(float(a.eid % 7))
		var side := signf(out.cross(here - mid))
		to = mid + out.rotated((side if side != 0.0 else 1.0) * minf(1.6 * dt / BODIES_M, 0.2)) * minf(BODIES_M, maxf(was, 0.05) + 1.2 * dt)
	if to == here:
		x["stuck"] = maxf(float(x.get("stuck", 0.0)) - dt, 0.0)
		return here
	x["stuck"] = float(x.get("stuck", 0.0)) + dt
	if float(x["stuck"]) > STUCK_S:
		return here
	var nav := _res().nav
	return to if nav == null or nav.box_index_at(to, 0.2) < 0 else stood


func _aside(here: Vector2, off: Vector2, dt: float) -> Vector2:
	var to := here + off.limit_length(1.0) * 2.4 * dt
	var nav := _res().nav
	return to if nav == null or nav.box_index_at(to, 0.2) < 0 else here


func _way_left(x: Dictionary, here: Vector2) -> float:
	var way: PackedVector2Array = x["way"]
	var m := 0.0
	for i in range(int(x["i"]), way.size()):
		m += here.distance_to(way[i])
		here = way[i]
	return m


## As _say, for somebody who stands in their own figure.
## A man of the watch who sits in the hall over his cup, off duty or not, gets up when somebody is struck down there, and takes him on.
func _watch_rises(victim: ValleyResidents.Agent) -> void:
	for g: ValleyResidents.Agent in _res().agents:
		if g == victim or not (g.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK]) or not _is_guard(g) or not _in_hall(g.pos):
			continue
		var gr: Dictionary = rows.get(g.eid, {})
		if gr.is_empty() and not g.hidden_as_duelist:
			gr = _step_in(g)
		if not gr.is_empty() and not bool(gr["f"]["aggro"]) and not (String(gr["f"]["state"]) in ["floored", "dead"]):
			gr["told"] = true
			_turn_on_him(gr)
			_say(g, "watch", 2)


## Somebody is struck down and not dead: the nearest who sees it cries that, and by name. (Murder is cried over the dead.)
func _cry_down(victim: ValleyResidents.Agent) -> void:
	var near: ValleyResidents.Agent = null
	for x: ValleyResidents.Agent in _res().agents:
		if x == victim or x.hidden_as_duelist or x.age == "child" or _pid(x) == 0 or not (x.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK]) \
				or x.pos.distance_to(victim.pos) > SEEN_NEAR_M or _in_hall(x.pos) != _in_hall(victim.pos):
			continue
		if near == null or x.pos.distance_squared_to(victim.pos) < near.pos.distance_squared_to(victim.pos):
			near = x
	if _in_hall(victim.pos):
		_watch_rises(victim)
	if near != null:
		_call_out(near, "struck_down", 2, {"name": String(_store().call(&"first_name", _pid(victim))) if _pid(victim) != 0 else victim.speaker})


func _call_out(a: ValleyResidents.Agent, what: String, n: int, with := {}) -> void:
	var lv := valley()
	last_said = ScreenWords.w("valley.town_fighters.%s_%d" % [what, 1 + posmod(a.eid + int(_t), n)], with)
	BarkLabel.spawn(_res(), a.pos + Vector3(0.0, 1.95, 0.0), last_said, 3.4, 90, a.eid)
	WorldSound.utter(lv, {"id": a.eid, "sex": String((a.person.get("look", {}) as Dictionary).get("sex", "m"))}, last_said, a.pos + Vector3.UP * 1.55, true)


func _say(a: ValleyResidents.Agent, what: String, n: int) -> void:
	var lv := valley()
	last_said = ScreenWords.w("valley.town_fighters.%s_%d" % [what, 1 + posmod(a.eid + int(_t), n)])
	var r: Dictionary = rows.get(a.eid, {})
	if r.is_empty():
		return
	var f: Dictionary = r["f"]
	BarkLabel.spawn((f["actor"] as Node3D).get_parent(), a.pos + Vector3(0.0, 1.95, 0.0), last_said, 2.6, 60, a.eid)
	WorldSound.utter(lv, {"id": a.eid, "sex": String((a.person.get("look", {}) as Dictionary).get("sex", "m"))}, last_said, a.pos + Vector3.UP * 1.55, true)
