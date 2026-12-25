class_name ValleyJourneysEnd
extends Node
## Cloud X (G107, P123): with `combat.permadeath` on (an Ironman journey) a fall is a death, and a death ends the journey.
## LivingValley asks here from its one defeat path, wherever he fell: the road, a camp, below ground, the Vault.
##   seal   a breath into the fall: nobody comes after him, so the journey's file is closed there and then
##          (AutosaveManager.on_player_death_ironman). To quit or to break the game off while he lies there undoes nothing.
##   wake   when he would have woken: an heir takes up the road at home (ValleyFamily, the sim's own succession) and that
##          is saved at once; without one a card tells who he was and what he did, and the title comes after it.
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


static func of(host: Node) -> ValleyJourneysEnd:
	var zzt := Time.get_ticks_usec()
	return host.get_node_or_null(NodePath(NODE_NAME)) as ValleyJourneysEnd if host != null else null


static func _need(host: Node) -> ValleyJourneysEnd:
	var zzt := Time.get_ticks_usec()
	var n := of(host)
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _need:34")
	if n == null:
		n = ValleyJourneysEnd.new()
		n.name = NODE_NAME
		n._host = host
		host.add_child(n)
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _need:39")
	return n


static func is_over(host: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	var n := of(host)
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd is_over:44")
	return n != null and n._over


## True when the fall planned in `plan` is a death by the journey's own rule.
static func takes(host: Node, plan: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var s: Variant = host.get(&"session")
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd takes:50")
	var gs: Variant = (s as Object).get(&"game_session") if s is Object else null
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd takes:51")
	return gs is GameSession and AutosaveManager.is_ironman_session(gs as GameSession) and StringName(plan.get("victor", &"")) != &"brawl"


static func _has_heir(host: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	var fam := ValleyFamily.of(host)
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _has_heir:56")
	return fam != null and not fam.grown_heir(int(host.get(&"local_slot"))).is_empty()      # a child too small takes up no road (lane N)


## He lies there since `down_s`: the file of a journey with nobody to follow is closed once.
static func seal(host: Node, plan: Dictionary, down_s: float) -> void:
	var zzt := Time.get_ticks_usec()
	if down_s < SEAL_AFTER_S or is_over(host) or not takes(host, plan) or _has_heir(host):
		return
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd seal:63")
	_need(host)._close_file()


## What comes of the fall in `plan` when it is a death. False: it is a defeat like any other.
static func wake(host: Node, plan: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	if of(host) != null and of(host)._over and not of(host).told.is_empty():
		return true                            # told already: he lies there while the card is read
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd wake:70")
	if not takes(host, plan):
		return false
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd wake:72")
	var n := _need(host)
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd wake:73")
	n.told = n._story(plan)
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd wake:74")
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
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd wake:86")
	return true


func _close_file() -> void:
	var zzt := Time.get_ticks_usec()
	if _over:
		return
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _close_file:92")
	_over = true
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _close_file:93")
	var am := _host.get(&"autosave_manager") as AutosaveManager
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _close_file:94")
	var gs := (_host.get(&"session") as Object).get(&"game_session") as GameSession
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _close_file:95")
	if am != null and bool(_host.get(&"enable_autosave")):
		closed = am.on_player_death_ironman(gs.world_id, true, "defeat")
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _close_file:97")
	_host.set(&"enable_autosave", false)           # nothing is written of a journey that is over
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _close_file:98")
	gs.before_save = Callable()
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _close_file:99")
	var l := FlagonDoor.launcher_of(_host)
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _close_file:100")
	if l != null and l.has_method(&"_clear_travel_snapshot"):
		l.call(&"_clear_travel_snapshot")


## The heir takes up the road at home; whoever felled the parent goes back to his post. Written at once, whatever the gap.
func _hand_on(plan: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var slot := int(_host.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _hand_on:107")
	var fam := ValleyFamily.of(_host)
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _hand_on:108")
	var row := ValleyDefeatT.row_of(plan, slot)
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _hand_on:109")
	row["outcome"] = "died"
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _hand_on:110")
	row["coin_taken"] = 0
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _hand_on:111")
	row["hours"] = 0
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _hand_on:112")
	row["wound"] = ""
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _hand_on:113")
	_host.call(&"rise_from_death", fam.succeed_on_death.bind(slot))
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _hand_on:114")
	var j: Dictionary = (_host.get(&"session") as Object).get(&"journey")
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _hand_on:115")
	var log: Array = j["defeats"] if j.get("defeats") is Array else []
	# The parent's wounds were the parent's: the heir's body starts whole, and stays so after a load.
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _hand_on:117")
	for r: Variant in log:
		if r is Dictionary and int((r as Dictionary).get("slot", -1)) == slot:
			(r as Dictionary)["wound"] = ""
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _hand_on:120")
	log.append(row)
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _hand_on:121")
	j["defeats"] = log
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _hand_on:122")
	if not bool(_host.get(&"_in_save")):
		_host.call(&"request_valley_autosave", AutosaveManager.TRIGGER_EXIT, ScreenWords.w("valley.journeys_end.the_heir_takes_up_the_road"), true, {"force": true})
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _hand_on:124")
	_host.set(&"_rising", false)
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _hand_on:125")
	_show.call_deferred(true, String(fam.state(slot).get("full_name", "")))


# ------------------------------------------------------------------ what is told

## {name, how, days, coin, deeds: [line]} of the one who has just died.
func _story(plan: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var w := ThemeData.table(WORDS)
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _story:133")
	var s: Object = _host.get(&"session")
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _story:134")
	var slot := int(_host.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _story:135")
	var d := s.get(&"deeds") as ValleyDeeds
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _story:136")
	var store: Object = d.store if d != null else null
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _story:137")
	var pid := d.person_of(slot) if d != null else 0
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _story:138")
	var who := String(store.call(&"display_name", pid)) if store != null and pid != 0 else ""
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _story:139")
	var fam := ValleyFamily.of(_host)
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _story:140")
	if fam != null and String(fam.state(slot).get("full_name", "")) != "":
		who = String(fam.state(slot)["full_name"])
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _story:142")
	if who == "":
		who = String(w.get("nobody", ""))
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _story:144")
	var where := String(w.get("place_open", ""))
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _story:145")
	if String(plan.get("place", "")) != "":
		where = String(plan["place"])
	elif bool(_host.get(&"_in_dungeon")):
		where = String(w.get("place_below", "{place}")).format({"place": String(_host.call(&"dungeon_place_name"))})
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _story:149")
	var hows: Dictionary = w.get("how", {})
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _story:150")
	var how := String(hows.get(String(plan.get("victor", "")), hows.get("other", ""))).format({"name": who, "where": where})
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _story:151")
	var now := int((s.get(&"chronicle") as Object).call(&"get_tick"))
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _story:152")
	var began := _began(store, pid, s)
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _story:153")
	var days := maxi(1, floori(float(now - began) / 1440.0) + 1)
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _story:154")
	var coin := int((s.get(&"surfaces") as Object).call(&"coin_of", slot))
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _story:155")
	return {"name": who, "how": how, "days": days, "coin": coin, "deeds": _deeds(store, pid, began, w)}


## When this life on the road began: with the journey, or when the parent before him died.
static func _began(store: Object, pid: int, s: Object) -> int:
	var zzt := Time.get_ticks_usec()
	var persons: Dictionary = store.get(&"persons") if store != null else {}
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _began:161")
	var parent: Dictionary = persons.get(int((persons.get(pid, {}) as Dictionary).get("parent", 0)), {})
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _began:162")
	if int(parent.get("death_tick", 0)) > 0:
		return int(parent["death_tick"])
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _began:164")
	var j: Dictionary = s.get(&"journey")
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _began:165")
	return int((j.get("start", {}) as Dictionary).get("tick", 0)) if j.get("start") is Dictionary else 0


## His deeds by the town's own record, the weightiest first (the order of the words' table), each counted once.
static func _deeds(store: Object, pid: int, since: int, w: Dictionary) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var n := {}
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _deeds:171")
	if store != null and pid != 0:
		for id: Variant in (store.get(&"events") as Dictionary):
			var ev: Dictionary = (store.get(&"events") as Dictionary)[id]
			var k := int(ev.get("deed_kind", 0))
			if k > 0 and k < E.DEED_KINDS.size() and int(ev.get("tick", 0)) >= since and PersonStoreT._actor(ev, E.R_AGENT) == pid:
				var kind := String(E.DEED_KINDS[k])
				n[kind] = int(n.get(kind, 0)) + 1
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _deeds:178")
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _deeds:179")
	var rows: Dictionary = w.get("deeds", {})
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _deeds:180")
	for kind: Variant in rows:
		if n.has(String(kind)) and out.size() < MOST_DEEDS:
			var pair: Array = rows[kind]
			out.append(String(pair[0]) if int(n[kind]) == 1 else String(pair[1]).format({"n": int(n[kind])}))
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _deeds:184")
	return out


func _show(heir: bool, heir_name: String) -> void:
	var zzt := Time.get_ticks_usec()
	var w := ThemeData.table(WORDS)
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _show:189")
	var args := {"name": told["name"], "heir": heir_name, "days": told["days"], "coin": told["coin"]}
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _show:190")
	var deeds: Array[String] = told["deeds"]
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _show:191")
	var body := "%s\n\n%s" % [String(told["how"]), VoiceWords.fill(String(w.get("lived", "")), args)]
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _show:192")
	body += "\n\n" + (String(w.get("no_deeds", "")).format(args) if deeds.is_empty()
		else String(w.get("deeds_lead", "")).format(args) + "\n" + "\n".join(deeds))
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _show:194")
	var part: Dictionary = w.get("heir" if heir else "end", {})
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _show:195")
	body += "\n\n" + String(part.get("line", "")).format(args)
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _show:196")
	told["body"] = body
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _show:197")
	told["heir"] = heir_name
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _show:198")
	if _card == null:
		_card = InteractionCardPresenter.new()
		add_child(_card)
		_card.choice_selected.connect(func(_id: String) -> void: _card.dismiss(); _put_away())
		_card.dismissed.connect(_put_away)
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _show:203")
	var orch: Variant = _host.get(&"hud_orchestrator")
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _show:204")
	_card.bind(orch as Object if orch is Object and is_instance_valid(orch) else null, int(_host.get(&"local_slot")))
	zzt = LoadTrace.zz(zzt, "valley_journeys_end.gd _show:205")
	_card.present({"title": String(part.get("title", "")).format(args), "subtitle": String(told["name"]), "body": body,
		"choices": [{"id": "on", "text": String(part.get("choice", "")).format(args), "enabled": true, "hint": String(part.get("hint", ""))}],
		"show_hints": true, "realm_material": "manuscript"})


func is_card_open() -> bool:
	var zzt := Time.get_ticks_usec()
	return _card != null and _card.is_open()


## Read: the heir walks on; with nobody to follow, the title.
func _put_away() -> void:
	var zzt := Time.get_ticks_usec()
	if _over:
		_host.call_deferred(&"request_return_to_menu")
