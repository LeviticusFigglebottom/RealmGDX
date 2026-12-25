class_name ValleyAwareness
extends Node
## Feeds the HUD's awareness eye in the valley, below ground and in the open country, for the scene's player slot
## (docs/GAPS.md G-28). It shows while the player sneaks (crouched), while a card that offers a wrong is open (a kept
## stall, the granary), and for DEED_S after a crime of his: who saw it. Otherwise it is away.
## The numbers are Awareness's: the crime path's own witnesses and the foes' own distances. Runtime only, never saved.

const NODE_NAME := "ValleyAwareness"
const EVERY_S := 0.2
const DEED_S := 6.0

const E := preload("res://people/people_enums.gd")
const Judge := preload("res://people/deed_judge.gd")

var host: LivingValley = null
var reading: Dictionary = {}           # what the eye shows now ({}: away)
var _acc := 0.0
var _seq := -1                         # the last deed looked at
var _deed: Dictionary = {}
var _deed_left := 0.0


static func of(valley: LivingValley) -> ValleyAwareness:
	var zzt := Time.get_ticks_usec()
	var n := valley.get_node_or_null(NODE_NAME)
	zzt = LoadTrace.zz(zzt, "valley_awareness.gd of:25")
	if n is ValleyAwareness:
		return n as ValleyAwareness
	zzt = LoadTrace.zz(zzt, "valley_awareness.gd of:27")
	var o := ValleyAwareness.new()
	zzt = LoadTrace.zz(zzt, "valley_awareness.gd of:28")
	o.name = NODE_NAME
	zzt = LoadTrace.zz(zzt, "valley_awareness.gd of:29")
	o.host = valley
	zzt = LoadTrace.zz(zzt, "valley_awareness.gd of:30")
	valley.add_child(o)
	zzt = LoadTrace.zz(zzt, "valley_awareness.gd of:31")
	return o


func tick(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_deed_left = maxf(0.0, _deed_left - dt)
	zzt = LoadTrace.zz(zzt, "valley_awareness.gd tick:36")
	_acc += dt
	zzt = LoadTrace.zz(zzt, "valley_awareness.gd tick:37")
	if _acc < EVERY_S:
		return
	zzt = LoadTrace.zz(zzt, "valley_awareness.gd tick:39")
	_acc = 0.0
	zzt = LoadTrace.zz(zzt, "valley_awareness.gd tick:40")
	_look_at_deeds()
	zzt = LoadTrace.zz(zzt, "valley_awareness.gd tick:41")
	reading = read()
	zzt = LoadTrace.zz(zzt, "valley_awareness.gd tick:42")
	if host.hud != null:
		host.hud.set_awareness(reading)


func read() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var a := host.player_actor
	zzt = LoadTrace.zz(zzt, "valley_awareness.gd read:48")
	if a == null or not is_instance_valid(a) or a.is_down() or host.on_the_road:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_awareness.gd read:50")
	var dp := host.deeds_presenter
	zzt = LoadTrace.zz(zzt, "valley_awareness.gd read:51")
	var card := dp.wrong_card() if dp != null and is_instance_valid(dp) and not host._in_dungeon else {}
	zzt = LoadTrace.zz(zzt, "valley_awareness.gd read:52")
	if card.is_empty() and not host._in_dungeon:
		card = ValleyThiefLife.wrong_card(host)      # cloud X stealth: somebody's pockets, the strongbox
	zzt = LoadTrace.zz(zzt, "valley_awareness.gd read:54")
	if card.is_empty() and _deed_left > 0.0:
		return _deed
	zzt = LoadTrace.zz(zzt, "valley_awareness.gd read:56")
	if not a.crouched and card.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_awareness.gd read:58")
	var out := {}
	zzt = LoadTrace.zz(zzt, "valley_awareness.gd read:59")
	if card.is_empty():
		out = Awareness.foes_reading(_foes(a))
	zzt = LoadTrace.zz(zzt, "valley_awareness.gd read:61")
	if not host._in_dungeon and int(out.get("level", 0)) < 4:
		var by_people := _people(a, dp, int(card.get("victim", 0)))
		if out.is_empty() or int(by_people.get("pm", -1)) > int(out.pm):
			out = by_people
	zzt = LoadTrace.zz(zzt, "valley_awareness.gd read:65")
	if out.is_empty():
		out = {"level": 0, "pm": 0, "line": Awareness.Words.w("hud.aware.none")}
	zzt = LoadTrace.zz(zzt, "valley_awareness.gd read:67")
	out["over_card"] = not card.is_empty()
	zzt = LoadTrace.zz(zzt, "valley_awareness.gd read:68")
	return out


func _people(a: RigActor, dp: ValleyDeedsPresenter, victim: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var dl := host.session.deeds as ValleyDeeds if host.session != null else null
	zzt = LoadTrace.zz(zzt, "valley_awareness.gd _people:73")
	if dl == null or dp == null or dl.store == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_awareness.gd _people:75")
	var obs := dp.observers()
	zzt = LoadTrace.zz(zzt, "valley_awareness.gd _people:76")
	var pos := a.global_position
	zzt = LoadTrace.zz(zzt, "valley_awareness.gd _people:77")
	var seen := Awareness.people(dl.store, dl.person_of(host.local_slot), victim, pos, obs, dp._los)
	zzt = LoadTrace.zz(zzt, "valley_awareness.gd _people:78")
	var law := ValleyLaw.of(host.session)
	zzt = LoadTrace.zz(zzt, "valley_awareness.gd _people:79")
	return Awareness.people_reading(dl.store, seen, law == null or (seen.who as Array).is_empty() or law.would_name(host.local_slot, pos, obs, seen.who))


func _foes(a: RigActor) -> Array:
	var zzt := Time.get_ticks_usec()
	var row := {"slot": host.local_slot, "gait": WildlifeHerds.gait_of(a), "actor": a}      # the body too: a posted guard asks where he stands (PostHold)
	zzt = LoadTrace.zz(zzt, "valley_awareness.gd _foes:84")
	if host._in_dungeon:
		var df := host._dungeon_foes()
		return df.awareness_rows(row, a.global_position) if df != null else []
	zzt = LoadTrace.zz(zzt, "valley_awareness.gd _foes:87")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_awareness.gd _foes:88")
	if host.combat_encounters != null and is_instance_valid(host.combat_encounters):
		out = host.combat_encounters.awareness_rows(a.global_position)
		var we := WeWeatherLife.on(host)
		var eyes := (we.eyes() if we != null else 1.0) * ValleyStealth.share(host)      # as the fighters' own tick has it
		for r: Dictionary in out:
			if not bool(r.get("wolf", false)):
				r["notice_m"] = float(r["notice_m"]) * eyes
			elif we != null:
				r["notice_m"] = float(r["notice_m"]) * we.scent()
	zzt = LoadTrace.zz(zzt, "valley_awareness.gd _foes:97")
	var wf := host._wild_foes()
	zzt = LoadTrace.zz(zzt, "valley_awareness.gd _foes:98")
	return out + wf.awareness_rows(row, a.global_position) if wf != null else out


## A crime of this slot's just recorded is on the eye for DEED_S: the deed's own witnesses. (What was done before this
## scene stood is not news.)
func _look_at_deeds() -> void:
	var zzt := Time.get_ticks_usec()
	var dl := host.session.deeds as ValleyDeeds if host.session != null else null
	zzt = LoadTrace.zz(zzt, "valley_awareness.gd _look_at_deeds:105")
	if dl == null or dl.store == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_awareness.gd _look_at_deeds:107")
	var rec: Dictionary = dl.log.back() if not dl.log.is_empty() else {}
	zzt = LoadTrace.zz(zzt, "valley_awareness.gd _look_at_deeds:108")
	var s := int(rec.get("seq", 0))
	zzt = LoadTrace.zz(zzt, "valley_awareness.gd _look_at_deeds:109")
	var first := _seq < 0
	zzt = LoadTrace.zz(zzt, "valley_awareness.gd _look_at_deeds:110")
	if s == _seq:
		return
	zzt = LoadTrace.zz(zzt, "valley_awareness.gd _look_at_deeds:112")
	_seq = s
	zzt = LoadTrace.zz(zzt, "valley_awareness.gd _look_at_deeds:113")
	if first or s == 0 or int(rec.get("slot", -1)) != host.local_slot or not Judge.is_crime(StringName(String(rec.get("kind", "")))):
		return
	zzt = LoadTrace.zz(zzt, "valley_awareness.gd _look_at_deeds:115")
	var v := int(rec.get("victim", 0))
	zzt = LoadTrace.zz(zzt, "valley_awareness.gd _look_at_deeds:116")
	if v != 0 and dl.store.persons.has(v) and (int(dl.store.persons[v].flags) & E.P_OUTLAW) != 0:
		return                          # an outlaw's death is no wrong
	zzt = LoadTrace.zz(zzt, "valley_awareness.gd _look_at_deeds:118")
	_deed = Awareness.deed_reading(dl.store, rec.get("witnesses", []), bool(rec.get("identified", true)))
	zzt = LoadTrace.zz(zzt, "valley_awareness.gd _look_at_deeds:119")
	_deed_left = DEED_S
