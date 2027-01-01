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
	var n := valley.get_node_or_null(NODE_NAME)
	if n is ValleyOpening:
		return n as ValleyOpening
	var o := ValleyOpening.new()
	o.name = NODE_NAME
	o.host = valley
	valley.add_child(o)
	return o


func _session() -> Object:
	return host.get("session") as Object if host != null else null


func _deeds() -> ValleyDeeds:
	var s := _session()
	return s.get("deeds") as ValleyDeeds if s != null else null


func _store() -> Object:
	var d := _deeds()
	return d.store if d != null else null


## Applies the OPENING for the scene's local player slot.
func apply_all() -> Dictionary:
	var s := _session()
	if s == null or _deeds() == null:
		return {}
	_deeds().ensure()
	# The valley scene runs one local slot (LivingValley.local_slot); a co-op host calls apply_slot per joined slot.
	apply_slot(int(host.get("local_slot")))
	return results


## The tie for `slot` in Belorgard's people: joins the player (WS5's join_slot) and runs Opening.apply once.
func apply_slot(slot: int) -> Dictionary:
	var d := _deeds()
	if d == null:
		return {}
	var st: Object = d.ensure()
	if _store_ref == null or _store_ref.get_ref() != st:
		# A new store (first boot, or WS5 rebuilt it after a load): every tie goes in again.
		results.clear()
		_store_ref = weakref(st)
		director = DirectorT.new(st, int(st.get("seed")))
	if results.has(slot):
		return results[slot]
	var s := _session()
	var bg: Dictionary = (s.get("journey") as Dictionary).get("background", {}) if s.get("journey") is Dictionary and (s.get("journey") as Dictionary).get("background") is Dictionary else {}
	var nm := String(bg.get("character_name", ""))
	var pid := d.join_slot(slot, nm)
	var preset := String(s.call(&"opening_preset_id")) if s.has_method(&"opening_preset_id") else ""
	# Cloud PR: a journey in the life of someone who already lived here has no stranger's tie; the town knows them.
	var op: Dictionary = KnownHere.apply(st, pid, s.get("journey"), int(s.get("active_settlement_id"))) if KnownHere.taken_over(s.get("journey")) else OpeningT.apply(st, pid, "preset" if preset != "" else "", preset, _named_partner(s))
	st.call(&"advance_ticks", 0)
	d.adopt_purse(slot)                  # WS5c: the background's coin is the one purse in the valley, not a payment
	op["person"] = pid
	op["preset"] = preset
	director.register_player(slot, pid, op)
	if _named_partner(s) != "*":
		(director._slots[slot] as Dictionary)["tie_line_delivered"] = true      # TownKin has their words
	results[slot] = op
	var known: Dictionary = (s as Object).get_meta(&"tie_partners") if (s as Object).has_meta(&"tie_partners") else {}
	known[slot] = partner_key(slot)          # JourneyPurse.capture takes it along: the Flagon knows whose old pupil he is
	(s as Object).set_meta(&"tie_partners", known)
	return op


## The one of the walked town the journey's own past is with (JourneyStart.own_town_tie); "*" for a journey without: drawn here.
static func _named_partner(s: Object) -> String:
	var j: Variant = s.get("journey")
	var o: Variant = (j as Dictionary).get("opening") if j is Dictionary else null
	if not (o is Dictionary):
		return "*"
	# The journey's own record names whom he owes, or who holds his compass, and TownKin brings them: nobody else claims the same.
	var other := (j as Dictionary).has("kin") and String((o as Dictionary).get("kind", "")) in ["debt_owed", "heirloom"]
	return String((o as Dictionary).get("partner_key", "" if other else "*"))


func _process(_dt: float) -> void:
	# WS5 rebuilds Belorgard's store when the Chronicle went back (a load): put the ties back in the new one.
	if _store_ref != null and _store() != null and _store_ref.get_ref() != _store():
		apply_all()


func result_for(slot: int) -> Dictionary:
	return results.get(slot, {})


## The tie partner's Person id in Belorgard's store for `slot` (0 when none).
func partner_of(slot: int) -> int:
	return int((result_for(slot).get("tie", {}) as Dictionary).get("partner", 0))


## The partner's key in Belorgard's people (valley_cast.json key, = the drawn resident's key), "" when none.
func partner_key(slot: int) -> String:
	var st := _store()
	var p := partner_of(slot)
	if st == null or p == 0:
		return ""
	return String((st.get("extra") as Dictionary).get(p, {}).get("key", ""))


## For WS3: a valley conversation's response with the tie line first (the director's arrival enrichment).
func enrich(slot: int, resp: Dictionary) -> Dictionary:
	if director == null or not results.has(slot):
		return resp
	return _beside(director.enrich_dialogue_response(slot, int(results[slot]["person"]), resp))


## One past, one teacher: where the journey's own card names somebody else for the same tie (JourneyStart.resolve_opening_tie, whom
## TownKin sends to meet him), this one says how they know him beside that other (towns/kin.json `beside`).
func _beside(resp: Dictionary) -> Dictionary:
	var tie: Dictionary = resp.get("personal_tie", {}) if resp.get("personal_tie") is Dictionary else {}
	var j: Variant = _session().get("journey")
	var op: Dictionary = (j as Dictionary).get("opening", {}) if j is Dictionary and (j as Dictionary).get("opening") is Dictionary else {}
	var other := String(op.get("partner_name", ""))
	var words := String((TownKin.doc().get("beside", {}) as Dictionary).get(String(tie.get("kind", "")), ""))
	if tie.is_empty() or other == "" or words == "" or String(op.get("kind", "")) != String(tie["kind"]) or other == String(_store().call(&"display_name", int(tie["partner"]))):
		return resp
	for l: Dictionary in resp["lines"]:
		if String(l.get("kind", "")) == "personal_tie":
			l["text"] = words.format({"who": other.get_slice(" ", 0)})
	return resp
