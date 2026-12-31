class_name ValleyJourneysEnd
extends Node
## Cloud X (G107, P123): with `combat.permadeath` on (an Ironman journey) a fall is a death, and a death ends the journey.
## LivingValley asks here from its one defeat path, wherever he fell: the road, a camp, below ground, the Vault.
##   seal   a breath into the fall: nobody comes after him, so the journey's file is closed there and then
##          (AutosaveManager.on_player_death_ironman). To quit or to break the game off while he lies there undoes nothing.
##   wake   when he would have woken: an heir takes up the road at home (ValleyFamily, the sim's own succession) and that
##          is saved at once; without one a card tells who he was and what he did, and the title comes after it.
##   ask    more than one is grown (lane N, FamilyHeirs; docs/cloud/n/reach/heirs.md): the death is saved with the question open
##          (journey.heir_wait), the card asks who, and asks again after a load, until he has chosen.
## Fists kill nobody (victor kind `brawl`), and neither does a friendly bout: those stay the defeats they were.
## Words: themes/<theme>/realm/journeys_end.json. Per player slot; draws no number.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const WORDS := "realm/journeys_end.json"
const NODE_NAME := "ValleyJourneysEnd"
const SEAL_AFTER_S := 1.0           # a bout says by then that it was one
const MOST_DEEDS := 5
const E := preload("res://people/people_enums.gd")
const PersonStoreT := preload("res://people/person_store.gd")
const ValleyDefeatT := preload("res://scenes/valley/valley_defeat.gd")

var told: Dictionary = {}           # what the card says (tests)
var closed: Dictionary = {}         # AutosaveManager's answer when the file was closed
var _host: Node = null
var _card: InteractionCardPresenter = null
var _over := false                  # the journey itself is over (no heir)
var _asking := false                # the card on the screen asks who takes up the road


static func of(host: Node) -> ValleyJourneysEnd:
	return host.get_node_or_null(NodePath(NODE_NAME)) as ValleyJourneysEnd if host != null else null


static func _need(host: Node) -> ValleyJourneysEnd:
	var n := of(host)
	if n == null:
		n = ValleyJourneysEnd.new()
		n.name = NODE_NAME
		n._host = host
		host.add_child(n)
	return n


static func is_over(host: Node) -> bool:
	var n := of(host)
	return n != null and n._over


## True when the fall planned in `plan` is a death by the journey's own rule.
static func takes(host: Node, plan: Dictionary) -> bool:
	var s: Variant = host.get(&"session")
	var gs: Variant = (s as Object).get(&"game_session") if s is Object else null
	return gs is GameSession and AutosaveManager.is_ironman_session(gs as GameSession) and StringName(plan.get("victor", &"")) != &"brawl" \
		and StringName(plan.get("outcome", &"")) != &"taken"          # the watch locks him up, it does not kill him


static func _has_heir(host: Node) -> bool:
	var fam := ValleyFamily.of(host)
	return fam != null and not fam.grown_heir(int(host.get(&"local_slot"))).is_empty()      # a child too small takes up no road (lane N)


## He lies there since `down_s`: the file of a journey with nobody to follow is closed once.
static func seal(host: Node, plan: Dictionary, down_s: float) -> void:
	if down_s < SEAL_AFTER_S or is_over(host) or not takes(host, plan) or _has_heir(host):
		return
	_need(host)._close_file()


## What comes of the fall in `plan` when it is a death. False: it is a defeat like any other.
static func wake(host: Node, plan: Dictionary) -> bool:
	if of(host) != null and of(host)._over and not of(host).told.is_empty():
		return true                            # told already: he lies there while the card is read
	if not takes(host, plan):
		return false
	var n := _need(host)
	n.told = n._story(plan)
	if _has_heir(host):
		var w := ThemeData.table(WORDS)
		var minutes := int((CombatData.defeat().get("permadeath", {}) as Dictionary).get("heir_hours", 6)) * 60
		if bool(host.get(&"defeat_behind_fade")):      # the hours, the succession and its save, a part a frame (ValleyPassage)
			host.set(&"_rising", true)
			ValleyPassage.go(host, minutes, String(w.get("hours_title", "")), String(w.get("hours_line", "")).format({"name": n.told["name"]}), n._hand_on.bind(plan))
		else:
			ValleyOrientation.pass_minutes(host, minutes)
			n._hand_on(plan)
	else:
		n._close_file()
		n._show(false, "")
	return true


func _close_file() -> void:
	if _over:
		return
	_over = true
	var am := _host.get(&"autosave_manager") as AutosaveManager
	var gs := (_host.get(&"session") as Object).get(&"game_session") as GameSession
	if am != null and bool(_host.get(&"enable_autosave")):
		closed = am.on_player_death_ironman(gs.world_id, true, "defeat")
	_host.set(&"enable_autosave", false)           # nothing is written of a journey that is over
	gs.before_save = Callable()
	var l := FlagonDoor.launcher_of(_host)
	if l != null and l.has_method(&"_clear_travel_snapshot"):
		l.call(&"_clear_travel_snapshot")


## The heir takes up the road at home; whoever felled the parent goes back to his post. Written at once, whatever the gap.
func _hand_on(plan: Dictionary) -> void:
	var slot := int(_host.get(&"local_slot"))
	var fam := ValleyFamily.of(_host)
	var row := ValleyDefeatT.row_of(plan, slot)
	row["outcome"] = "died"
	row["coin_taken"] = 0
	row["hours"] = 0
	row["wound"] = ""
	var heirs := FamilyHeirs.of(fam, slot)
	var ask := heirs.size() > 1
	_host.call(&"rise_from_death", fam.stand_at_home.bind(slot) if ask else fam.succeed_on_death.bind(slot))
	var j := _journey(_host)
	var log: Array = j["defeats"] if j.get("defeats") is Array else []
	# The parent's wounds were the parent's: the heir's body starts whole, and stays so after a load.
	for r: Variant in log:
		if r is Dictionary and int((r as Dictionary).get("slot", -1)) == slot:
			(r as Dictionary)["wound"] = ""
	log.append(row)
	j["defeats"] = log
	if ask:
		j[WAIT] = {"slot": slot, "told": told.duplicate(true)}
	_write()
	_host.set(&"_rising", false)
	if ask:
		ask_again.call_deferred(_host)
	else:
		_show.call_deferred(true, String(fam.state(slot).get("full_name", "")), FamilyHeirs.only_words(fam.state(slot).get("children", [])))


func _write() -> void:
	if not bool(_host.get(&"_in_save")):
		_host.call(&"request_valley_autosave", AutosaveManager.TRIGGER_EXIT, ScreenWords.w("valley.journeys_end.the_heir_takes_up_the_road"), true, {"force": true})


# ------------------------------------------------------------------ who takes up the road

const WAIT := "heir_wait"            # journey[WAIT] {slot, told}: the parent is dead, nobody has the road yet
const HOLD_S := 1.0                  # nobody strikes whoever stands behind the card

static func _journey(host: Node) -> Dictionary:
	var s: Variant = host.get(&"session") if host != null else null
	var j: Variant = (s as Object).get(&"journey") if s is Object and is_instance_valid(s) else null
	return j if j is Dictionary else {}


## The question of a death stands open: the card is put before him, whenever nothing else is (a load, a page over it, Esc).
static func ask_again(host: Node) -> void:
	var w: Variant = _journey(host).get(WAIT)
	if not (w is Dictionary) or not is_instance_valid(host) or not host.is_inside_tree():
		return
	var slot := int((w as Dictionary).get("slot", 0))
	var fam := ValleyFamily.of(host)
	var n := _need(host)
	host.set(&"_revive_grace_t", maxf(HOLD_S, float(host.get(&"_revive_grace_t"))))
	var a := host.get(&"player_actor") as Node3D
	if a != null:
		a.visible = false                     # the one he was is dead, and nobody else stands there yet
	if (n._asking and n._card.is_open()) or ValleyPassage.is_running(host) or bool(host.call(&"_is_any_modal_open")):
		return
	if FamilyHeirs.planted == "once" and n.told.is_empty():
		return
	n.told = _told_of((w as Dictionary).get("told", {}))
	n._put(FamilyHeirs.card(fam, slot, n.told), slot)
	n._asking = true


## The death's story as a save gives it back.
static func _told_of(d: Dictionary) -> Dictionary:
	var deeds: Array[String] = []
	for t: Variant in d.get("deeds", []):
		deeds.append(String(t))
	return {"name": String(d.get("name", "")), "how": String(d.get("how", "")), "days": int(d.get("days", 1)), "coin": int(d.get("coin", 0)), "deeds": deeds}


func is_asking() -> bool:
	return _asking and _card != null and _card.is_open()


func _choose(id: String) -> void:
	var slot := int(_host.get(&"local_slot"))
	var fam := ValleyFamily.of(_host)
	_asking = false
	# The death's own save may still be written behind the card: it is brought to its end first, with the question in it. A save asked for
	# beside one in flight is put off, and whoever then left for the title was asked again whom he had named.
	if FamilyHeirs.planted != "beside":
		AutosaveManager.settle_all()
	_journey(_host).erase(WAIT)
	_host.call(&"rise_from_death", fam.succeed_on_death.bind(slot, id.trim_prefix("heir:")))
	var a := _host.get(&"player_actor") as Node3D
	if a != null:
		a.visible = true
	_write()
	_show(true, String(fam.state(slot).get("full_name", "")))


# ------------------------------------------------------------------ what is told

## {name, how, days, coin, deeds: [line]} of the one who has just died.
func _story(plan: Dictionary) -> Dictionary:
	var w := ThemeData.table(WORDS)
	var s: Object = _host.get(&"session")
	var slot := int(_host.get(&"local_slot"))
	var d := s.get(&"deeds") as ValleyDeeds
	var store: Object = d.store if d != null else null
	var pid := d.person_of(slot) if d != null else 0
	var who := String(store.call(&"display_name", pid)) if store != null and pid != 0 else ""
	var fam := ValleyFamily.of(_host)
	if fam != null and String(fam.state(slot).get("full_name", "")) != "":
		who = String(fam.state(slot)["full_name"])
	if who == "":
		who = String(w.get("nobody", ""))
	var where := String(w.get("place_open", ""))
	if String(plan.get("place", "")) != "":
		where = String(plan["place"])
	elif bool(_host.get(&"_in_dungeon")):
		where = String(w.get("place_below", "{place}")).format({"place": String(_host.call(&"dungeon_place_name"))})
	var hows: Dictionary = w.get("how", {})
	var how := String(hows.get(String(plan.get("victor", "")), hows.get("other", ""))).format({"name": who, "where": where})
	var now := int((s.get(&"chronicle") as Object).call(&"get_tick"))
	var began := _began(store, pid, s)
	var days := maxi(1, floori(float(now - began) / 1440.0) + 1)
	var coin := int((s.get(&"surfaces") as Object).call(&"coin_of", slot))
	return {"name": who, "how": how, "days": days, "coin": coin, "deeds": _deeds(store, pid, began, w)}


## When this life on the road began: with the journey, or when the parent before him died.
static func _began(store: Object, pid: int, s: Object) -> int:
	var persons: Dictionary = store.get(&"persons") if store != null else {}
	var parent: Dictionary = persons.get(int((persons.get(pid, {}) as Dictionary).get("parent", 0)), {})
	if int(parent.get("death_tick", 0)) > 0:
		return int(parent["death_tick"])
	var j: Dictionary = s.get(&"journey")
	return int((j.get("start", {}) as Dictionary).get("tick", 0)) if j.get("start") is Dictionary else 0


## His deeds by the town's own record, the weightiest first (the order of the words' table), each counted once.
static func _deeds(store: Object, pid: int, since: int, w: Dictionary) -> Array[String]:
	var n := {}
	if store != null and pid != 0:
		for id: Variant in (store.get(&"events") as Dictionary):
			var ev: Dictionary = (store.get(&"events") as Dictionary)[id]
			var k := int(ev.get("deed_kind", 0))
			if k > 0 and k < E.DEED_KINDS.size() and int(ev.get("tick", 0)) >= since and PersonStoreT._actor(ev, E.R_AGENT) == pid:
				var kind := String(E.DEED_KINDS[k])
				n[kind] = int(n.get(kind, 0)) + 1
	var out: Array[String] = []
	var rows: Dictionary = w.get("deeds", {})
	for kind: Variant in rows:
		if n.has(String(kind)) and out.size() < MOST_DEEDS:
			var pair: Array = rows[kind]
			out.append(String(pair[0]) if int(n[kind]) == 1 else String(pair[1]).format({"n": int(n[kind])}))
	return out


func _show(heir: bool, heir_name: String, alone := "") -> void:
	var w := ThemeData.table(WORDS)
	var args := {"name": told["name"], "heir": heir_name, "days": told["days"], "coin": told["coin"]}
	var deeds: Array[String] = told["deeds"]
	var body := "%s\n\n%s" % [String(told["how"]), VoiceWords.fill(String(w.get("lived", "")), args)]
	body += "\n\n" + (String(w.get("no_deeds", "")).format(args) if deeds.is_empty()
		else String(w.get("deeds_lead", "")).format(args) + "\n" + "\n".join(deeds))
	var part: Dictionary = w.get("heir" if heir else "end", {})
	body += "\n\n" + String(part.get("line", "")).format(args) + (" " + alone if alone != "" else "")
	told["body"] = body
	told["heir"] = heir_name
	_put({"title": String(part.get("title", "")).format(args), "subtitle": String(told["name"]), "body": body,
		"choices": [{"id": "on", "text": String(part.get("choice", "")).format(args), "enabled": true, "hint": String(part.get("hint", ""))}],
		"show_hints": true, "realm_material": "manuscript"}, int(_host.get(&"local_slot")))


func _put(spec: Dictionary, slot: int) -> void:
	if _card == null:
		_card = InteractionCardPresenter.new()
		add_child(_card)
		_card.choice_selected.connect(_on_choice)
		_card.dismissed.connect(_put_away)
	var orch: Variant = _host.get(&"hud_orchestrator")
	_card.bind(orch as Object if orch is Object and is_instance_valid(orch) else null, slot)
	_card.present(spec)


func _on_choice(id: String) -> void:
	if _asking:
		_choose(id)
	else:
		_card.dismiss()
		_put_away()


## The last card, that is; not the question before it (is_asking).
func is_card_open() -> bool:
	return _card != null and _card.is_open() and not _asking


## Read: the heir walks on; with nobody to follow, the title.
func _put_away() -> void:
	if _over:
		_host.call_deferred(&"request_return_to_menu")
