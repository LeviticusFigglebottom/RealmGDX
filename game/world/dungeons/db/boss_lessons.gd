class_name BossLessons
extends RefCounted
## What a lord's strokes say to the one who fights him (the lead, 30 December 2026).
##   sign     at the move two or three words, the answer alone ("Get clear!"), and gone with the blow. At every such blow until he has answered
##            that stroke rightly twice in this journey; then the lord's body alone tells it. The stroke that felled him is told again.
##            The journal's hints: "none" shows none, "light" only until the first right answer.
##   lesson   once in a journey, when the blow has fallen, the whole sentence ("The troll raises both fists ... No guard will hold that."), as a
##            line that may wait; and it stands in the journal under the lord's name (SiteReadings).
##   mark     the arc over his head that fills while he gathers his blow says nearly the same: it comes and goes by the same rule, so that in the
##            end the body alone tells it (DungeonBestiary.mark_shown). A blow too quick for words still has it until it is learnt.
## Kept by player in SiteDungeonSave `boss_strokes`: "<lord>/<stroke>|told", "|answer" (told with the answer that
## was read of him somewhere: said once more when that is learnt later), "|right1", "|right2".

const LETTERS_PER_S := 15.0
const LEAST_S := 0.8
const STEP_S := 0.05                    # the step of the fight in which the move is first seen
const RIGHT := 2
const NEAR_M := 2.0                     # beyond his reach: whoever stood further off has answered nothing
const AFTER_S := 0.15
const BROKE_S := 4.0                    # so long the stroke that broke his guard is the cause of what follows
const HURT_S := 15.0                    # a plain blow fells him: what took most of him in so long is told
const FEINT := "feint"
const NO_GUARD: Array[StringName] = [&"", &"unarmed", &"fist", &"bow", &"ranged", &"thrown", &"magic"]
const _JourneyKnobs := preload("res://core/journey_knobs.gd")

static var planted_long := false        # tests only: the whole sentence is the sign, as before
static var planted_always := false      # tests only: it is told for ever

var live: DbBossLive
var _broke: Dictionary = {}             # the stroke that last broke his guard: {st, read, at}
var _wounds: Array[Dictionary] = []     # what has hurt him lately: {st, read, line, hp, at}
var why := ""                           # what was said to the one it felled: the stroke, and what answers it
var _now: Dictionary = {}               # the stroke that is on him: {st, read, slot, actor, hp, at, s, near, over, res}


func _init(l: DbBossLive) -> void:
	live = l
	live.best.enemy_attack_resolved.connect(_blow)


# ------------------------------------------------------------------ the words

## Two or three words that answer stroke `st` of the card's lord, read as `read`; true for one who can or cannot raise a guard to it.
static func short(card: Dictionary, st: String, read: String, guard_break: bool, can_guard: bool) -> String:
	var own := DbBossBook.line(card, "signs/%s" % st)
	if own != "":
		return own
	var r := read if read != "" else ("dodge" if guard_break else "parry")
	if r == "parry" and (guard_break or not can_guard):
		r = "dodge"
	return DbBossBook.line(card, "short/%s" % r)


## Whether `text` can be read in `s` seconds.
static func readable(text: String, s: float) -> bool:
	return s + STEP_S >= maxf(LEAST_S, text.length() / LETTERS_PER_S)


static func sentence(card: Dictionary, st: String, read: String, with_answer: bool) -> String:
	if st == FEINT:
		return DbBossBook.line(card, "feint_lesson")
	var t := DbBossBook.line(card, "tells/%s" % st)
	if read != "":
		t += " " + DbBossBook.line(card, "reads/%s" % read)
	if with_answer:
		t += " " + DbBossBook.line(card, "answer/%s" % st)
	return t.strip_edges()


## A shield, or a weapon that a blow can be caught on.
static func can_guard(a: RigActor) -> bool:
	return a != null and is_instance_valid(a) and (not a.arm_shield().is_empty() or a.family not in NO_GUARD)


# ------------------------------------------------------------------ what he has learnt

static func key(card: Dictionary, st: String) -> String:
	return "%s/%s" % [String(card.get("id", "")), st]


## How often he has answered stroke `k` rightly in this journey, wherever he met it (0 to RIGHT).
static func rights(save: SiteDungeonSave, slot: int, k: String) -> int:
	var n := 0
	if save != null:
		for sid: String in save.site_ids():
			var has := save.boss_strokes(slot, sid)
			n += int(has.has(k + "|right1")) + int(has.has(k + "|right2"))
	return mini(n, RIGHT)


static func told(save: SiteDungeonSave, slot: int, k: String, what := "told") -> bool:
	return save != null and save.site_ids().any(func(sid: String) -> bool: return save.boss_strokes(slot, sid).has("%s|%s" % [k, what]))


## "full", "light" or "none" (which the quests call "off").
static func hints(session: Object) -> String:
	return "none" if _hints(session) == "off" else _hints(session)


static func _hints(session: Object) -> String:
	if session == null:
		return "full"
	var ov := _JourneyKnobs.overrides_of(session)
	if ov.has("quests.journal_hints"):
		return QuestDirector.normalize_journal_hint_mode(ov["quests.journal_hints"], "light")
	var qd: Variant = session.get(&"quest_director")
	return (qd as QuestDirector).journal_hint_mode() if qd is QuestDirector else "light"


## Whether the sign is still shown after `n` right answers.
static func shown(mode: String, n: int) -> bool:
	return planted_always or mode != "none" and n < (1 if mode == "light" else RIGHT)


## The journal's rows of the lord of `plan`: [{at: "", text}], one for each stroke he has been told of there.
static func learnt(plan: Dictionary, near: Dictionary, save: SiteDungeonSave, slot: int, site_id: String) -> Dictionary:
	var has := save.boss_strokes(slot, site_id)
	if has.is_empty() or plan.is_empty():
		return {}
	var card := DbBossBook.card(plan, near)
	if card.is_empty():
		return {}
	var out: Array[Dictionary] = []
	var fight := DbBossFight.new(card.def, {}, [])
	for m: String in has:
		var st := m.get_slice("|", 0).get_slice("/", 1)
		if m.ends_with("|told") and m.begins_with(String(card.id) + "/"):
			var t := sentence(card, st, String(fight.shape(st).read), not save.boss_known(slot, site_id).is_empty())
			if t != "":
				out.append({"room": "", "at": "", "text": t})
	return {"name": String(card.name), "parts": out} if not out.is_empty() else {}


func _learn(st: String, what: String) -> void:
	var session := live._session()
	if session != null and session.has_method(&"submit_sim_command"):
		session.call(&"submit_sim_command", int(_now.slot), &"site_dungeon_progress", {site_id = live.site_id, action = "boss_stroke", arg = "%s|%s" % [key(live.card, st), what]})


# ------------------------------------------------------------------ the fight

## Stroke `st` is on him from now: its sign, if he still needs one and can read it before it falls.
func begins(st: String, read: String, slot: int, feint := false) -> void:
	var rec := live.boss_rec()
	var a: RigActor = null
	for row: Dictionary in live.best._rows:
		if int(row.get("slot", 0)) == slot:
			a = row.get("actor") as RigActor
	var s := float(rec.get("hold_t", 0.0))
	var charge := live.event != null and live.event.charging != ""
	var far := INF if a == null or not is_instance_valid(a) else a.global_position.distance_to(live.best.cell_to_world(rec.cell as Vector3))
	_now = {st = st, read = read, slot = slot, actor = a, hp = a.vitals.hp if a != null and a.vitals != null else 0.0, at = live.best.sim_time, s = s,
		near = charge or far <= (14.0 if read == "turn" else float(rec.radius) + float(rec.reach_m) + float(rec.get("blow_reach_add_m", 0.0)) + NEAR_M), over = -1.0, res = "", feint = feint}
	var session := live._session()
	var words := short(live.card, st, read, bool(rec.get("guard_break_blow", false)), can_guard(a)) if not planted_long else sentence(live.card, st, read, false)
	var needs := shown(hints(session), rights(live._save(), slot, key(live.card, st)))
	rec["mark_off"] = -1 if needs else slot
	if needs and (planted_long or readable(words, s)):
		live._say_tell(words)
	else:
		live._unsay_tell()


## A new wind-up, before it is known for a stroke with a lesson: its mark is only the hints' affair.
func unlearnt(rec: Dictionary, slot: int) -> void:
	rec["mark_off"] = -1 if shown(hints(live._session()), 0) else slot


func _blow(ev: Dictionary) -> void:
	if String(ev.get("attacker_id", "")) != live.boss_id:
		return
	_wound(String(_now.get("st", "")), String(_now.get("read", "")), "", float(ev.get("hp_lost", 0.0)))
	if String(ev.get("result", "")) == "guard_break" and not _now.is_empty():
		_broke = {"st": String(_now.st), "read": String(_now.read), "at": live.best.sim_time}
	if _now.is_empty():
		if String(ev.get("result", "")) in ["downed", "killed"]:
			_plain_end()
		return
	_now.res = String(ev.get("result", ""))
	if String(_now.res) in ["downed", "killed"]:
		_over()


func _wound(st: String, read: String, line: String, hp: float) -> void:
	while not _wounds.is_empty() and live.best.sim_time - float(_wounds[0].at) > HURT_S:
		_wounds.pop_front()
	if hp > 0.0:
		_wounds.append({"st": st, "read": read, "line": line, "hp": hp, "at": live.best.sim_time})


## What his hall or his own doing took of him (DbBossLive._hurt), with its line.
func harmed(line: String, hp: float) -> void:
	_wound("", "", line, hp)


## A plain blow has felled him: into the guard another had just broken, or after what took the most of him; or plain blows alone did it.
func _plain_end() -> void:
	if not _broke.is_empty() and live.best.sim_time - float(_broke.at) < BROKE_S:
		_say_why(String(_broke.st), String(_broke.read))
		return
	var took := {}
	var most := ""
	var of := {}
	for w: Dictionary in _wounds:
		var k := String(w.st) + String(w.line)
		took[k] = float(took.get(k, 0.0)) + float(w.hp)
		of[k] = w
		if k != "" and (most == "" or float(took[k]) > float(took[most])):
			most = k
	if most != "" and float(took[most]) >= float(took.get("", 0.0)):
		if String(of[most].st) != "":
			_say_why(String(of[most].st), String(of[most].read))
			return
		why = DbBossBook.line(live.card, String(of[most].line))
	else:
		why = DbBossBook.line(live.card, "plain_felled")
	if hints(live._session()) != "none":
		live._say(why)


## Who is felled is told by what, every time, and what answers it, in the words the fight has for that stroke.
func _say_why(st: String, read: String) -> void:
	why = sentence(live.card, st, read, true)
	if hints(live._session()) != "none":
		live._say(why)


## A gaze is no blow: whether it found him, he bowed his head behind his guard, or he looked away.
func gazed(slot: int, found: bool) -> void:
	if not _now.is_empty() and int(_now.slot) == slot:
		_now.res = "hit" if found else "missed"


func step(rec: Dictionary, now: float) -> void:
	if _now.is_empty():
		return
	if float(_now.over) < 0.0:
		if float(rec.hold_t) <= 0.0 and (live.event == null or live.event.charging == ""):
			_now.over = now
	elif now >= float(_now.over) + AFTER_S:
		_over()


## The blow has fallen: whether he answered it, and the whole sentence, once.
func _over() -> void:
	var n := _now
	var st := String(n.st)
	var a := n.actor as RigActor if is_instance_valid(n.actor) else null
	var fell := String(n.res) != "" or float(n.over) >= float(n.at) + float(n.s) - 0.12
	if not fell or a == null:                      # he was struck out of it: nobody has answered anything
		_now = {}
		return
	var unhurt := a.vitals == null or a.vitals.hp >= float(n.hp) - 0.01
	var right := bool(n.near) and (String(n.res) in ["parried", "blocked", "dodged", "missed"] or String(n.res) == "" and unhurt)
	var save := live._save()
	if a.is_down() or String(n.res) in ["downed", "killed"]:
		_learn(st, "felled")
		_say_why(st, String(n.read))
	elif right and rights(save, int(n.slot), key(live.card, st)) < RIGHT:
		_learn(st, "right")
	var fell_now := a.is_down() or String(n.res) in ["downed", "killed"]
	for of: String in ([st, FEINT] if bool(n.feint) else [st]):
		var knows := live.known(int(n.slot)) and of != FEINT and DbBossBook.line(live.card, "answer/%s" % of) != ""
		var new := not told(save, int(n.slot), key(live.card, of))
		if new or knows and not told(save, int(n.slot), key(live.card, of), "answer"):
			if new:
				_learn(of, "told")
			if knows:
				_learn(of, "answer")
			if hints(live._session()) != "none" and not fell_now:
				var brief := DbBossBook.line(live.card, "after/%s" % of)      # (where a lord has one: the whole of it stands in the journal)
				live._say(brief if brief != "" else sentence(live.card, of, String(n.read), knows))
	_now = {}
