class_name ValleyAwareness
extends Node
## Feeds the HUD's awareness eye in the valley, below ground and in the open country, for the scene's player slot
## (docs/GAPS.md G-28). It shows while the player sneaks (crouched), while a card that offers a wrong is open (a kept
## stall, the granary), and for DEED_S after a crime of his: who saw it. Otherwise it is away.
## The numbers are Awareness's: the crime path's own witnesses and the foes' own distances. Runtime only, never saved.

const NODE_NAME := "ValleyAwareness"
const EVERY_S := 0.2
const DEED_S := 6.0
static var planted_says_it_too := false      # tests only: the eye repeats the notice's words

const E := preload("res://people/people_enums.gd")
const Judge := preload("res://people/deed_judge.gd")

var host: LivingValley = null
var reading: Dictionary = {}           # what the eye shows now ({}: away)
var _acc := 0.0
var _seq := -1                         # the last deed looked at
var _deed: Dictionary = {}
var _deed_left := 0.0


static func of(valley: LivingValley) -> ValleyAwareness:
	var n := valley.get_node_or_null(NODE_NAME)
	if n is ValleyAwareness:
		return n as ValleyAwareness
	var o := ValleyAwareness.new()
	o.name = NODE_NAME
	o.host = valley
	valley.add_child(o)
	return o


func tick(dt: float) -> void:
	_deed_left = maxf(0.0, _deed_left - dt)
	_acc += dt
	if _acc < EVERY_S:
		return
	_acc = 0.0
	_look_at_deeds()
	reading = read()
	if host.hud != null:
		host.hud.set_awareness(reading)


func read() -> Dictionary:
	var a := host.player_actor
	if a == null or not is_instance_valid(a) or a.is_down() or host.on_the_road:
		return {}
	if _told_by_the_card():
		return {}
	var dp := host.deeds_presenter
	var card := dp.wrong_card() if dp != null and is_instance_valid(dp) and not host._in_dungeon else {}
	if card.is_empty() and not host._in_dungeon:
		card = ValleyThiefLife.wrong_card(host)      # cloud X stealth: somebody's pockets, the strongbox
	if card.is_empty() and _deed_left > 0.0:
		return _deed
	if not a.crouched and card.is_empty():
		return {}
	var out := {}
	if card.is_empty():
		out = Awareness.foes_reading(_foes(a))
	if not host._in_dungeon and int(out.get("level", 0)) < 4:
		var by_people := _people(a, dp, int(card.get("victim", 0)))
		if out.is_empty() or int(by_people.get("pm", -1)) > int(out.pm):
			out = by_people
	if out.is_empty():
		out = {"level": 0, "pm": 0, "line": Awareness.Words.w("hud.aware.none")}
	out["over_card"] = not card.is_empty()
	return out


## The open card says itself who sees him (ValleyDeedsPresenter.steal_question): the eye under it does not say it again.
func _told_by_the_card() -> bool:
	var c: Variant = host.hud_orchestrator.interaction_card if host.hud_orchestrator != null else null
	return c is Object and is_instance_valid(c) and bool((c as Object).call(&"is_open")) and ((c as Object).get(&"_spec") as Dictionary).get("tells_who_sees", false)


func _people(a: RigActor, dp: ValleyDeedsPresenter, victim: int) -> Dictionary:
	var dl := host.session.deeds as ValleyDeeds if host.session != null else null
	if dl == null or dp == null or dl.store == null:
		return {}
	var obs := dp.observers()
	var pos := a.global_position
	var seen := Awareness.people(dl.store, dl.person_of(host.local_slot), victim, pos, obs, dp._los)
	var law := ValleyLaw.of(host.session)
	return Awareness.people_reading(dl.store, seen, law == null or (seen.who as Array).is_empty() or law.would_name(host.local_slot, pos, obs, seen.who))


func _foes(a: RigActor) -> Array:
	var row := {"slot": host.local_slot, "gait": WildlifeHerds.gait_of(a), "actor": a}      # the body too: a posted guard asks where he stands (PostHold)
	if host._in_dungeon:
		var df := host._dungeon_foes()
		return df.awareness_rows(row, a.global_position) if df != null else []
	var out: Array = []
	if host.combat_encounters != null and is_instance_valid(host.combat_encounters):
		out = host.combat_encounters.awareness_rows(a.global_position)
		var we := WeWeatherLife.on(host)
		var eyes := (we.eyes() if we != null else 1.0) * ValleyStealth.share(host)      # as the fighters' own tick has it
		for r: Dictionary in out:
			if not bool(r.get("wolf", false)):
				r["notice_m"] = float(r["notice_m"]) * eyes
			elif we != null:
				r["notice_m"] = float(r["notice_m"]) * we.scent()
	var wf := host._wild_foes()
	return out + wf.awareness_rows(row, a.global_position) if wf != null else out


## A crime of this slot's just recorded is on the eye for DEED_S: the deed's own witnesses. (What was done before this
## scene stood is not news.)
func _look_at_deeds() -> void:
	var dl := host.session.deeds as ValleyDeeds if host.session != null else null
	if dl == null or dl.store == null:
		return
	var rec: Dictionary = dl.log.back() if not dl.log.is_empty() else {}
	var s := int(rec.get("seq", 0))
	var first := _seq < 0
	if s == _seq:
		return
	_seq = s
	if first or s == 0 or int(rec.get("slot", -1)) != host.local_slot or not Judge.is_crime(StringName(String(rec.get("kind", "")))):
		return
	var v := int(rec.get("victim", 0))
	if v != 0 and dl.store.persons.has(v) and (int(dl.store.persons[v].flags) & E.P_OUTLAW) != 0:
		return                          # an outlaw's death is no wrong
	_deed = Awareness.deed_reading(dl.store, rec.get("witnesses", []), bool(rec.get("identified", true)))
	_deed_left = DEED_S
	if String(host.call(&"_deeds_presenter").get(&"last_stand")) != "" and not planted_says_it_too:
		_deed["line"] = ""                    # the deed's notice names who saw it; the eye only stands open
