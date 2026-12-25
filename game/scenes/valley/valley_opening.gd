class_name ValleyOpening
extends Node
## WS2: the OPENING (docs/OPENING.md §2) for the player in the valley session. `Opening.apply` used to run only in the
## inn's people store (scenes/inn/inn_bubble.gd join_player); now it also runs in Belorgard's people (WS5's
## ValleyPeople store, `session.deeds.store`) with the wizard's background, so the tie lives in the valley too:
## a pilgrim is Sister Odile's old pupil, a sellsword owes Marta Quillfeather a hundred and twenty coppers, and so on.
##
## The preset is the journey's OPENING preset (`ValleySession.opening_preset_id()`, from the wizard's background,
## WS1). A quick launch with no background uses `player.background_mode` (generated: GEN_Background key 0, a pure
## function of the store seed and the player's Person id). An OpeningArrivalDirector on the same store keeps the
## arrival pillars per slot, and `enrich(slot, response)` puts the tie line first in a valley conversation (WS3).
##
## Belorgard's store is rebuilt from the Chronicle's day after a load or a travel return (WS5 does not save it), so
## `apply_all()` runs on every boot and `_process` re-applies when the store object changes. Deterministic: same
## seed, same store, same Person id give the same tie. Per player slot; no singletons.

const NODE_NAME := "ValleyOpening"
const OpeningT := preload("res://people/opening.gd")
const DirectorT := preload("res://people/opening_director.gd")

var host: Node = null
var director: OpeningArrivalDirector = null
## player_slot -> the Opening.apply result {background, name, tie: {kind, partner, ...}, hook, person, preset}
var results: Dictionary = {}
var _store_ref: WeakRef = null


static func of(valley: Node) -> ValleyOpening:
	var zzt := Time.get_ticks_usec()
	var n := valley.get_node_or_null(NODE_NAME)
	zzt = LoadTrace.zz(zzt, "valley_opening.gd of:30")
	if n is ValleyOpening:
		return n as ValleyOpening
	zzt = LoadTrace.zz(zzt, "valley_opening.gd of:32")
	var o := ValleyOpening.new()
	zzt = LoadTrace.zz(zzt, "valley_opening.gd of:33")
	o.name = NODE_NAME
	zzt = LoadTrace.zz(zzt, "valley_opening.gd of:34")
	o.host = valley
	zzt = LoadTrace.zz(zzt, "valley_opening.gd of:35")
	valley.add_child(o)
	zzt = LoadTrace.zz(zzt, "valley_opening.gd of:36")
	return o


func _session() -> Object:
	var zzt := Time.get_ticks_usec()
	return host.get("session") as Object if host != null else null


func _deeds() -> ValleyDeeds:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_opening.gd _deeds:45")
	return s.get("deeds") as ValleyDeeds if s != null else null


func _store() -> Object:
	var zzt := Time.get_ticks_usec()
	var d := _deeds()
	zzt = LoadTrace.zz(zzt, "valley_opening.gd _store:50")
	return d.store if d != null else null


## Applies the OPENING for the scene's local player slot.
func apply_all() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_opening.gd apply_all:56")
	if s == null or _deeds() == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_opening.gd apply_all:58")
	_deeds().ensure()
	# The valley scene runs one local slot (LivingValley.local_slot); a co-op host calls apply_slot per joined slot.
	zzt = LoadTrace.zz(zzt, "valley_opening.gd apply_all:60")
	apply_slot(int(host.get("local_slot")))
	zzt = LoadTrace.zz(zzt, "valley_opening.gd apply_all:61")
	return results


## The tie for `slot` in Belorgard's people: joins the player (WS5's join_slot) and runs Opening.apply once.
func apply_slot(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var d := _deeds()
	zzt = LoadTrace.zz(zzt, "valley_opening.gd apply_slot:67")
	if d == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_opening.gd apply_slot:69")
	var st: Object = d.ensure()
	zzt = LoadTrace.zz(zzt, "valley_opening.gd apply_slot:70")
	if _store_ref == null or _store_ref.get_ref() != st:
		# A new store (first boot, or WS5 rebuilt it after a load): every tie goes in again.
		results.clear()
		_store_ref = weakref(st)
		director = DirectorT.new(st, int(st.get("seed")))
	zzt = LoadTrace.zz(zzt, "valley_opening.gd apply_slot:75")
	if results.has(slot):
		return results[slot]
	zzt = LoadTrace.zz(zzt, "valley_opening.gd apply_slot:77")
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_opening.gd apply_slot:78")
	var bg: Dictionary = (s.get("journey") as Dictionary).get("background", {}) if s.get("journey") is Dictionary and (s.get("journey") as Dictionary).get("background") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "valley_opening.gd apply_slot:79")
	var nm := String(bg.get("character_name", ""))
	zzt = LoadTrace.zz(zzt, "valley_opening.gd apply_slot:80")
	var pid := d.join_slot(slot, nm)
	zzt = LoadTrace.zz(zzt, "valley_opening.gd apply_slot:81")
	var preset := String(s.call(&"opening_preset_id")) if s.has_method(&"opening_preset_id") else ""
	# Cloud PR: a journey in the life of someone who already lived here has no stranger's tie; the town knows them.
	zzt = LoadTrace.zz(zzt, "valley_opening.gd apply_slot:83")
	var op: Dictionary = KnownHere.apply(st, pid, s.get("journey"), int(s.get("active_settlement_id"))) if KnownHere.taken_over(s.get("journey")) else OpeningT.apply(st, pid, "preset" if preset != "" else "", preset)
	zzt = LoadTrace.zz(zzt, "valley_opening.gd apply_slot:84")
	st.call(&"advance_ticks", 0)
	zzt = LoadTrace.zz(zzt, "valley_opening.gd apply_slot:85")
	d.adopt_purse(slot)                  # WS5c: the background's coin is the one purse in the valley, not a payment
	zzt = LoadTrace.zz(zzt, "valley_opening.gd apply_slot:86")
	op["person"] = pid
	zzt = LoadTrace.zz(zzt, "valley_opening.gd apply_slot:87")
	op["preset"] = preset
	zzt = LoadTrace.zz(zzt, "valley_opening.gd apply_slot:88")
	director.register_player(slot, pid, op)
	zzt = LoadTrace.zz(zzt, "valley_opening.gd apply_slot:89")
	results[slot] = op
	zzt = LoadTrace.zz(zzt, "valley_opening.gd apply_slot:90")
	var known: Dictionary = (s as Object).get_meta(&"tie_partners") if (s as Object).has_meta(&"tie_partners") else {}
	zzt = LoadTrace.zz(zzt, "valley_opening.gd apply_slot:91")
	known[slot] = partner_key(slot)          # JourneyPurse.capture takes it along: the Flagon knows whose old pupil he is
	zzt = LoadTrace.zz(zzt, "valley_opening.gd apply_slot:92")
	(s as Object).set_meta(&"tie_partners", known)
	zzt = LoadTrace.zz(zzt, "valley_opening.gd apply_slot:93")
	return op


func _process(_dt: float) -> void:
	# WS5 rebuilds Belorgard's store when the Chronicle went back (a load): put the ties back in the new one.
	var zzt := Time.get_ticks_usec()
	if _store_ref != null and _store() != null and _store_ref.get_ref() != _store():
		apply_all()


func result_for(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return results.get(slot, {})


## The tie partner's Person id in Belorgard's store for `slot` (0 when none).
func partner_of(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	return int((result_for(slot).get("tie", {}) as Dictionary).get("partner", 0))


## The partner's key in Belorgard's people (valley_cast.json key, = the drawn resident's key), "" when none.
func partner_key(slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	var st := _store()
	zzt = LoadTrace.zz(zzt, "valley_opening.gd partner_key:114")
	var p := partner_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_opening.gd partner_key:115")
	if st == null or p == 0:
		return ""
	zzt = LoadTrace.zz(zzt, "valley_opening.gd partner_key:117")
	return String((st.get("extra") as Dictionary).get(p, {}).get("key", ""))


## For WS3: a valley conversation's response with the tie line first (the director's arrival enrichment).
func enrich(slot: int, resp: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if director == null or not results.has(slot):
		return resp
	zzt = LoadTrace.zz(zzt, "valley_opening.gd enrich:124")
	return director.enrich_dialogue_response(slot, int(results[slot]["person"]), resp)
