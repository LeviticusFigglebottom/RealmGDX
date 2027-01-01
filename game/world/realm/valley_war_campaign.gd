class_name ValleyWarCampaign
extends Node
## Cloud U (INBOX_U 2026-12-22 09:55 ET, AUDIT_2 #1): a declared war that happens, within an evening of play.
##
## The Chronicle does the war (chronicle/src/players.cpp "a ruler's war"): the decree raises both hosts, both wait
## for the first dawn, the realm the decree named marches out to meet the host, they fight, each day the hosts are
## paid, and terms of peace follow the war's score. This node is what the player meets of it in the walked valley,
## one large thing at a time, each said before it happens:
##   1. the declaration: when the host marches (dawn), how many each side calls out, what it costs a day;
##   2. dawn: the host marches out by the road (road parties draw it: RoadParties.chronicle_on_road). A slot that
##      chose "March with the levy" (ValleyWarBand.march_choice) is asked once: march now or stay;
##   3. the march: the slot stands with the levy on the muster field's edge and the hours pass, one an update, with a
##      line each hour, until the hosts are within ValleyBattle's meeting reach: the instanced battle opens around
##      the slot (ValleyBattle.open_battle, WarTip bounds his part). Bounded: march_cap_h;
##   4. scouts' warning (two hours ahead) to every slot, marching or not: nobody at the forge is surprised;
##   5. a battle fought without the slot: the news, both hosts' numbers before and after;
##   6. after any battle, the ruler is shown the terms (DirectiveDesk.terms_options) on a card: take or pay a
##      tribute, take or cede a town, a plain peace, or fight on. The peace and its price reach the treasury (O), the
##      notice board, the journal's rumours and RealmWatch's levy home (who came back, who fell);
##   7. the peace: what the war cost, in coin (the levy's hire included), from the declaration to the end;
##   8. before the march, the neighbours who fear the realm: envoys are seen on the road, and a card names who will
##      answer beside the enemy and with how many men. Until 08:00 the heralds may be called back;
##   9. a lost war: under the walls of the capital the victor dictates a peace (land, coin, standing) and the reign
##      goes on; a realm with nothing left falls, and the life goes on without a crown. Each is told once, on a card.
## Of these cards the herald's (a war brought to him), the league rider's and the envoy's terms are carried by a person who walks
## into the town and is heard by the interact key (WarMessenger); not heard in time, the card opens by itself.
## A card open when the journey is saved is asked again after the load (WarCampaignLog `cards`).
## Nothing here draws a random number; the Chronicle decides. One large event at a time: a card waits while another
## card, a battle or the pause is open (`_busy`), and only the first war of the realm is marched with.
## Saved per slot by WarCampaignLog (GameSession subsystem `war_campaign`, PLYR): what has been told (capped), the
## war's treasury at its start, the march in progress. Ticked from ValleyWarBand.frame. MULTIPLAYER_READY: per slot.

const NODE_NAME := "ValleyWarCampaign"
const TOLD_CAP := 96
const VOX_PER_M := 16.0
const MARCH_CAP_H := 48            # the march ends at a siege's lines after two days, whatever happens
const WARN_KM := 2.6               # two hours of two hosts closing at 600 m an hour each
const EVENTS_BACK := 4000           # how far back the Chronicle's record is read for a peace or a march just made
const DIR_DICTATED := 13           # core_tokens.h DIR_TERMS_DICTATED
const DIR_SENT_HOME := 20          # core_tokens.h DIR_SEND_HOME: an envoy sent home without what he asked
const AC_WAR_ANSWERED := 3         # core_tokens.h AC_WAR_ANSWERED
## The Chronicle's events that take a crown (theme-neutral kind names).
const REIGN_ENDS: Array[String] = ["RealmFell", "Succession", "Inheritance", "Annexed", "RevoltRecognised", "SettlementCaptured"]
const CALL_DAYS := 3                # players.cpp kCallDays: how long a league waits for an answer
const TERMS_AGAIN_H := 24          # "Fight on": the terms are offered again after a day, or after the next battle

var host: Node = null
var auto_tick := true
var log_lines: Array = []          # every line told, newest last (tests read it): {t, slot, kind, text}
var _last_tick := -1
var _last_pledge := 0
var _queue: Array = []             # cards waiting: {slot, kind, key, spec}
var _card: InteractionCardPresenter = null
var _card_slot := 0
var _card_kind := ""
var _card_key := ""
var messenger: WarMessenger = null
var _card_sid := 0                 # the town a siege's card asks about
var _loads_seen := -1              # WarCampaignLog.loads when this node last looked (-1: a new node asks again what the log holds)
var _march_wait := 0               # frames between two marching hours (ValleyBattle reads each hour)


static var _words: Dictionary = {}
static var planted_no_tribute := false      # op_lint: static ok, a test's planted fault


## A word of the war that belongs to the theme (data/themes/<active>/realm/war_words.json): its money, its crown.
static func words(key: String) -> String:
	if _words.is_empty():
		var d: Variant = ThemeData.load_json("realm/war_words.json")
		if d is Dictionary:
			_words = ((d as Dictionary).get("words", {}) as Dictionary).duplicate()
	return String(_words.get(key, key))


static func of(p_host: Node) -> ValleyWarCampaign:
	var n := p_host.get_node_or_null(NODE_NAME)
	if n is ValleyWarCampaign:
		return n as ValleyWarCampaign
	var v := ValleyWarCampaign.new()
	v.name = NODE_NAME
	v.host = p_host
	p_host.add_child(v)
	return v


func _session() -> Object:
	var s: Variant = host.get(&"session") if host != null else null
	return s as Object if s != null and is_instance_valid(s) else null


func _ch() -> Object:
	var s := _session()
	return s.get(&"chronicle") as Object if s != null else null


func local_slot() -> int:
	var v: Variant = host.get(&"local_slot") if host != null else 0
	return int(v) if v != null else 0


## True when a pledge to march may open the battle around `slot` (ValleyBattle's march rule asks this): in a war the
## crown declared, only while the slot is on the road with the host (the campaign asks it to fall in). A host of a war
## that others brought is met as before (the war band's own rule), and so is a host without the campaign node.
static func on_march(p_host: Node, slot: int) -> bool:
	var n := p_host.get_node_or_null(NODE_NAME) as ValleyWarCampaign
	if n == null or not (n.slot_state(slot)["march"] as Dictionary).is_empty():
		return true
	var desk := n._desk()
	return desk == null or not desk.wars(slot).any(func(w: Dictionary) -> bool: return bool(w.get("decree", false)))


func slot_state(slot: int) -> Dictionary:
	var lg := WarCampaignLog.of(_session())
	return lg.slot(slot) if lg != null else {"told": {}, "cost0": {}, "march": {}, "cards": []}


func _told(slot: int, key: String) -> bool:
	return (slot_state(slot)["told"] as Dictionary).has(key)


func _mark(slot: int, key: String) -> void:
	var told: Dictionary = slot_state(slot)["told"]
	told[key] = _now()
	if told.size() > TOLD_CAP:
		var oldest := ""
		var ot := 1 << 62
		for k: String in told:
			if int(told[k]) < ot:
				ot = int(told[k])
				oldest = k
		told.erase(oldest)


func _now() -> int:
	var ch := _ch()
	return int(ch.call(&"get_tick")) if ch != null else 0


# ------------------------------------------------------------------ the frame

func frame(_dt: float) -> void:
	if not auto_tick:
		return
	_after_load()
	_step_march()
	var now := _now()
	var vb := _vb()
	var pledged := int(vb.marching.get(local_slot(), 0)) if vb != null else 0
	if now != _last_tick or pledged != _last_pledge:     # the Chronicle steps an hour at a time: a pledge is answered at once
		_last_tick = now
		_last_pledge = pledged
		poll()
	if messenger == null:
		messenger = WarMessenger.make(self)
	messenger.frame(_dt)
	_show_next()


## True while the player is below ground: nobody finds him there.
func away_below() -> bool:
	var vd: Variant = host.get(&"_in_dungeon") if host != null else null
	return vd is bool and bool(vd)


## A battle's news given to the messenger: he is heard first; then, or when he has waited too long, the board and the feed
## have it (word_out).
func send_word(slot: int, text: String) -> void:
	log_lines.append({"t": _now(), "slot": slot, "kind": "battle", "text": RealmWatch._sentence_case(text)})
	if messenger == null:
		messenger = WarMessenger.make(self)
	messenger.send(slot, RealmWatch._sentence_case(text))


## The news is out: by the messenger's mouth (`how` ""), or as `how` (a key of the theme's words) says: left at the board
## because nobody came to hear him, or over the wall of a ringed town.
func word_out(slot: int, text: String, how: String) -> void:
	_tell(slot, "word_heard" if how == "" else "word_left", text if how == "" else words(how) % text)


# ------------------------------------------------------------------ what somebody brings (WarMessenger)

func queued() -> Array:
	return _queue


## The card of `kind` and `key` that still waits, {} for none.
func queued_card(kind: String, key: String) -> Dictionary:
	for q: Dictionary in _queue:
		if String(q.kind) == kind and String(q.key) == key:
			return q
	return {}


func is_asking(kind: String, key: String) -> bool:
	return is_card_open() and _card_kind == kind and _card_key == key


## The bringer of `q` sets out at `now`: kept in the log, so that a load does not start his time again.
func set_out_at(q: Dictionary, now: int) -> void:
	q["since"] = now
	for c: Dictionary in slot_state(int(q.slot))["cards"]:
		if String(c.kind) == String(q.kind) and String(c.key) == String(q.key):
			c["since"] = now


## The league's call `key` was let wait: its rider stands by the inn.
func call_waits(slot: int, key: String) -> bool:
	return _told(slot, "call_wait|" + key)


func waiting_calls(slot: int) -> Array[String]:
	var out: Array[String] = []
	for t: String in slot_state(slot)["told"]:
		if t.begins_with("call_wait|"):
			out.append(t.trim_prefix("call_wait|"))
	return out


## The ruler hears the one who brings `kind`: his card opens, in today's numbers.
func hear(kind: String, key: String) -> void:
	var slot := local_slot()
	if kind == "call" and call_waits(slot, key):
		(slot_state(slot)["told"] as Dictionary).erase("call_wait|" + key)      # asked in again before his day is up
		for k: Dictionary in _desk().calls(slot):
			if key == _call_key(k):
				_offer_call(slot, k, key)
	for i in _queue.size():
		var q: Dictionary = _queue[i]
		if String(q.kind) == kind and String(q.key) == key:
			_queue.remove_at(i)
			_open_card(q)
			return


## The matter may be settled another way (a decree at the map table): looked at again at once, and what is stale goes.
func look_again() -> void:
	_last_tick = -1


func _drop_stale() -> void:
	for i in range(_queue.size() - 1, -1, -1):
		var q: Dictionary = _queue[i]
		if WarMessenger.ROLES.has(String(q.kind)) and _stale(q):
			_queue.remove_at(i)
			_drop(q)


## A card that will not be shown. News it carried is told all the same: nothing is lost.
func _drop(q: Dictionary) -> void:
	_news_out(q)
	_answered(int(q.slot), String(q.kind), String(q.key))


## The news somebody carried is out: at his card, or when it goes unasked.
func _news_out(q: Dictionary) -> void:
	var news := String(q.get("text", ""))
	if news == "" or not WarMessenger.ROLES.has(String(q.kind)):
		return
	q["text"] = ""
	for c: Dictionary in slot_state(int(q.slot))["cards"]:
		if String(c.kind) == String(q.kind) and String(c.key) == String(q.key):
			c["text"] = ""
	_tell(int(q.slot), "declared" if String(q.kind) == "brought" else String(q.kind), news)


## `q` with its numbers of this hour: a man may have waited since they were written. {} when there is nothing left to ask.
func _fresh(q: Dictionary) -> Dictionary:
	var w := read_world()
	if w.is_empty() or not WarMessenger.ROLES.has(String(q.kind)):
		return q
	_ask_again(int(q.slot), w, String(q.kind), String(q.key), String(q.get("text", "")))
	var n := queued_card(String(q.kind), String(q.key))
	_queue.erase(n)
	return n


## A load put another journey's (or an earlier hour's) cards in the log: what this node held before it goes, unanswered,
## and the cards that were open when the journey was saved are asked again.
func _after_load() -> void:
	var lg := WarCampaignLog.of(_session())
	if lg == null or lg.loads == _loads_seen:
		return
	_loads_seen = lg.loads
	_queue.clear()
	if messenger != null:
		messenger.reset()
	if is_card_open():
		_card.dismiss()
	_card_kind = ""
	_last_tick = -1
	var slot := local_slot()
	var asked: Array = (slot_state(slot)["cards"] as Array).duplicate(true)
	slot_state(slot)["cards"] = []
	var w := read_world()
	if w.is_empty():
		return
	for q: Dictionary in asked:
		_ask_again(slot, w, String(q.kind), String(q.key), String(q.get("text", "")))
		var again := queued_card(String(q.kind), String(q.key))
		if not again.is_empty() and int(q.get("since", 0)) > 0:
			set_out_at(again, int(q.since))


func _ask_again(slot: int, w: Dictionary, kind: String, key: String, text: String) -> void:
	if kind == "fallen" or kind == "dictated":
		_offer_news(slot, kind, key, text)
		return
	if kind == "embassy":
		EnvoyDesk.offer(self, slot, EnvoyDesk.waiting(self, slot, key), key, text)
		return
	if kind == "call":
		for k: Dictionary in _desk().calls(slot):
			if key == _call_key(k):
				_offer_call(slot, k, key, text)
		return
	for war: Dictionary in w.wars:
		if String(war.key) != key:
			continue
		var vars := _vars(w, war)
		match kind:
			"march": _maybe_ask_march(slot, key, vars, _toward(w, war), int(w.army))
			"terms": _offer_terms(slot, w, war, key)
			"answer": _offer_answer(slot, w, war)
			"brought": _offer_brought(slot, w, war, text)
			"siege":
				var sid := int(text.get_slice("|", 0))
				_offer_ride(slot, war, sid, String(((w.setl as Dictionary).get(sid, {}) as Dictionary).get("name", "")), text.ends_with("|1"))


## Puts a card in the line and in the slot's log, so that a save keeps it until it is answered. A card somebody is on the
## road with already (the terms after a second battle) takes the new words; he does not come twice.
func _enqueue(q: Dictionary) -> void:
	var held := queued_card(String(q.kind), String(q.key)) if WarMessenger.ROLES.has(String(q.kind)) else {}
	if not held.is_empty():
		held["spec"] = q.spec
		return
	_queue.append(q)
	var cards: Array = slot_state(int(q.slot))["cards"]
	if not cards.any(func(c: Dictionary) -> bool: return String(c.kind) == String(q.kind) and String(c.key) == String(q.key)):
		cards.append({"kind": String(q.kind), "key": String(q.key), "text": String(q.get("text", ""))})
		if cards.size() > WarCampaignLog.CARDS_CAP:
			cards.pop_front()


func _answered(slot: int, kind: String, key: String) -> void:
	var st := slot_state(slot)
	st["cards"] = (st["cards"] as Array).filter(func(c: Dictionary) -> bool: return String(c.kind) != kind or String(c.key) != key)


## One look at the world (once a Chronicle minute): what each slot here should be told or asked.
func poll() -> void:
	var w := read_world()
	if w.is_empty():
		return
	var slot := local_slot()
	for war: Dictionary in w.wars:
		_war_step(slot, w, war)
	_call_step(slot, w)
	EnvoyDesk.step(self, slot)
	_peace_step(slot, w)
	_reign_step(slot)
	_drop_stale()


## A league partner at war calls on the ruler (Chronicle.war_calls): told and asked once, again a day after he let the rider
## wait, and told when his silence has answered for him.
func _call_step(slot: int, w: Dictionary) -> void:
	var desk := _desk()
	if desk == null:
		return
	var told: Dictionary = slot_state(slot)["told"]
	var open := {}
	for k: Dictionary in desk.calls(slot):
		var key := _call_key(k)
		open[key] = true
		var shut := int(told.get("call_wait|" + key, -1))
		if not _told(slot, "call|" + key):
			_mark(slot, "call|" + key)
			_offer_call(slot, k, key, words("call_pact" if bool(k.get("pact", false)) else "call") % [String(k.partner_name), String(k.threat_name)])      # told by the rider
		elif shut >= 0 and _now() - shut >= TERMS_AGAIN_H * 60:
			told.erase("call_wait|" + key)
			_offer_call(slot, k, key)
	for t: String in told.keys():
		if not t.begins_with("call|") or open.has(t.trim_prefix("call|")):
			continue
		var threat := int(t.get_slice("|", 2))
		var answered := int(told.get("call_done|" + t.trim_prefix("call|"), -1)) >= 0 or (w.enemies as Array).has(threat)
		told.erase(t)
		told.erase("call_wait|" + t.trim_prefix("call|"))
		told.erase("call_done|" + t.trim_prefix("call|"))
		if not answered and _now() >= int(t.get_slice("|", 3)) + CALL_DAYS * 1440:
			_tell(slot, "call_lapsed", words("call.lapsed") % _realm_name(threat))


static func _after(line: String) -> String:
	return "" if line == "" else " " + line


func _realm_name(id: int) -> String:
	for r: Dictionary in _ch().call(&"get_realms"):
		if int(r.id) == id:
			return String(r.get("name", ""))
	return ""


## A Chronicle minute as a player reads it: "tomorrow, 08:00", "in 3 days, 18:20".
static func when(tick: int, now: int) -> String:
	@warning_ignore("integer_division")
	var days := tick / 1440 - now / 1440
	@warning_ignore("integer_division")
	var clock := "%02d:%02d" % [(tick % 1440) / 60, tick % 60]
	return words("when.today") % clock if days <= 0 else words("when.tomorrow") % clock if days == 1 else words("when.days") % [clock, days]


static func _call_key(k: Dictionary) -> String:
	return "%d|%d|%d" % [int(k.partner), int(k.threat), int(k.since)]


## `news`: what the town's board has once the rider is heard.
func _offer_call(slot: int, k: Dictionary, key: String, news := "") -> void:
	var town := int(k.town)
	var why := String(DirectiveDesk.REASONS.get(String(k.reason), "")) if not bool(k.ok) else ""
	if String(k.reason) == "cant_feed":
		why = words("cant_feed") % [int(k.feed_need), int(float(_desk().realm_state(slot).get("treasury", 0.0)))]
	var pact := "_pact" if bool(k.get("pact", false)) else ""
	_enqueue({"slot": slot, "kind": "call", "key": key, "text": news, "from": int(k.partner), "from_name": String(k.partner_name), "until": int(k.until), "spec": {
		"title": words("call.title" + pact), "subtitle": String(k.partner_name), "body": words("call.body" + pact) % [String(k.partner_name), String(k.threat_name), when(int(k.until), _now())],
		"facts": [{"k": String(k.partner_name), "v": words("stands.men") % int(k.men)}, {"k": words("stands.fact.host"), "v": words("stands.men") % int(k.our_men)},
			{"k": String(k.threat_name), "v": words("stands.men") % int(k.threat_men)}],
		"choices": [{"id": "%s:%d" % [DirectiveDesk.WAR_ID, town], "text": words("call.march" + pact), "hint": words("call.march.hint") % String(k.threat_name) if why == "" else why, "enabled": bool(k.ok)},
			{"id": "%s:%d" % [DirectiveDesk.LEAVE_ID, town], "text": words("call.leave" + pact), "hint": words("call.leave.hint" + pact), "enabled": true},
			{"id": "call_later", "text": words("call.later"), "hint": words("call.later.hint"), "enabled": true}],
		"show_hints": true, "realm_material": words("card_material")}})


## Why a war was declared, in a sentence a herald would say: the grievance the Chronicle names, then the temper of the ruler who
## declared it (SPEC_LEDGER V155). "" where nothing is known.
static func why_war(row: Dictionary) -> String:
	if not row.has("why_ruler"):
		return ""
	var who := String(row.why_ruler)
	var kind := String(DirectiveDesk._event_kind_name(int(row.get("why_kind", 0)))) if row.has("why_kind") else ""
	var key := {"SettlementCaptured": "town", "Sacked": "sack", "Revolt": "rising", "Inheritance": "claim", "AllianceCall": "league", "Battle": "battle", "Peace": "old_war", "SiegeLaid": "siege",
		"Famine": "hunger", "Succession": "new_crown"}.get(kind, "none") as String     # theme-lint: ok (a key of war_words)
	if kind == "PolicyEnacted" and int(row.get("why_subkind", 0)) == DIR_SENT_HOME:      # theme-lint: ok (an event kind)
		key = "none" if planted_no_tribute else ("tribute_mine" if bool(row.get("why_mine", false)) else "tribute")      # (he carried that answer: EnvoyBearer)
	if bool(row.get("why_ours", false)) and key in ["town", "sack", "battle", "siege"]:
		key = "more"                                  # their own victory once: they come for the rest
	var line := words("why." + key)
	if line.count("%s") == 2:
		line = line % [who, String(row.get("why_town", ""))]
	elif line.count("%s") == 1:
		line = line % who
	return line + " " + words("why.temper." + String(row.get("why_temper", "plain"))) % who


## War brought to his realm: both hosts by number, who stands with him, and what he can still do tonight.
## `news`: what the town's board has once the herald is heard.
func _offer_brought(slot: int, w: Dictionary, war: Dictionary, news := "") -> void:
	var row: Dictionary = war.row
	var beside: Array = row.get("beside", [])
	var vars := _vars(w, war)
	var facts: Array = [{"k": words("stands.fact.host"), "v": words("stands.men") % int(vars.men)}, {"k": String(vars.enemy), "v": words("stands.men") % int(vars.their_men)}]
	for a: Dictionary in beside:
		facts.append({"k": String(a.get("realm_name", "")), "v": words("stands.men") % int(a.get("men", 0))})
	var choices: Array = [{"id": "stand", "text": words("brought.stand"), "hint": words("brought.stand.hint"), "enabled": true}]
	var desk := _desk()
	for o: Dictionary in (desk.league_options(slot) if desk != null else []):
		if String(o.id).begins_with(DirectiveDesk.LEAGUE_ID) and bool(o.enabled) and String(o.realm_name) == String(war.enemy_name):
			choices.append({"id": String(o.id), "text": words("brought.league"), "hint": String(o.hint), "enabled": true})
	_enqueue({"slot": slot, "kind": "brought", "key": String(war.key), "text": news, "from": int(war.enemy), "from_name": String(war.enemy_name), "until": int(row.get("march_tick", 0)), "spec": {
		"title": words("brought.title"), "subtitle": String(vars.enemy),
		"body": words("brought.body") % String(vars.enemy) + _after(why_war(row)) + (words("brought.beside") % RealmWatch._sentence_case(DirectiveDesk.answer_names(beside)) if not beside.is_empty() else words("brought.alone")),
		"facts": facts, "choices": choices, "show_hints": true, "realm_material": words("card_material")}})


## A reign never ends without a word (cloud U): whatever took the crown (a claimant, a rising, a union, a war), the one who
## wore it is told once, in the Chronicle's own words for it.
func _reign_step(slot: int) -> void:
	var ch := _ch()
	var me := _vb().realm_battle().person_of(slot)
	var st := slot_state(slot)
	var was := int(st.get("reign", 0))
	var rules := 0
	var old: Dictionary = {}
	for r: Dictionary in ch.call(&"get_realms"):
		if me != 0 and int(r.get("leader", 0)) == me and bool(r.get("alive", false)):
			rules = int(r.id)
		if int(r.id) == was:
			old = r
	if rules != 0 or was == 0:
		st["reign"] = rules
		return
	st["reign"] = 0
	if _told(slot, "fallen|%d" % was) or old.is_empty():
		return
	_mark(slot, "fallen|%d" % was)
	var how := ""
	var evs: Array = ch.call(&"events_since", maxi(0, int(ch.call(&"event_count")) - EVENTS_BACK), 0.0, false)
	for i in range(evs.size() - 1, -1, -1):
		var ev: Dictionary = evs[i]
		if String(DirectiveDesk._event_kind_name(int(ev.get("kind", 0)))) in REIGN_ENDS and Array(ev.get("actors", [])).any(func(a: Variant) -> bool: return _actor_id(a) == was):
			how = _sentence(DirectiveDesk._body(String(ev.get("text", "")), int(ev.get("tick", 0))))
			break
	var txt := words("reign_over" if bool(old.get("alive", false)) else "reign_over_gone") % [String(old.get("name", "")), how]
	_tell(slot, "fallen", txt)
	_offer_news(slot, "fallen", "%d|0|0" % was, txt)


## The valley realm's wars as the campaign reads them: {realm, realm_name, capital, army, armies, wars: [{key,
## enemy, enemy_name, since, decree, score, won, lost, town, town_name, terms, upkeep_day, enemy_army}], treasury}.
## `realm` (0: the town's own) reads another realm's: a slot enlisted under a foreign banner marches with its host.
func read_world(realm_id := 0) -> Dictionary:
	var ch := _ch()
	var s := _session()
	if ch == null or s == null or not ch.has_method(&"war_terms"):
		return {}
	var sid := int(s.get(&"active_settlement_id"))
	var setl := {}
	for st: Dictionary in ch.call(&"get_settlements"):
		setl[int(st.id)] = st
	RealmWatch.name_towns(s, setl)
	var here: Dictionary = setl.get(sid, {})
	var vr := realm_id if realm_id != 0 else int(here.get("owner", 0))
	var realms := {}
	var me := _vb().realm_battle().person_of(local_slot())
	for r: Dictionary in ch.call(&"get_realms"):
		realms[int(r.id)] = r
		if realm_id == 0 and me != 0 and int(r.get("leader", 0)) == me and bool(r.get("alive", false)):
			vr = int(r.id)                         # a ruler away from home (at a siege) still rules his own realm
	if vr == 0:
		return {}
	var realm: Dictionary = realms.get(vr, {})
	var armies := {}
	for p: Dictionary in ch.call(&"get_parties"):
		if String(p.get("kind", "")) == "army":
			armies[int(p.id)] = p
	var pol: Dictionary = ch.call(&"get_realm_policy", vr)
	var out := {"realm": vr, "realm_name": String(realm.get("name", "the realm")), "army": int(realm.get("army", 0)),
		"armies": armies, "setl": setl, "here": here, "treasury": int(float(pol.get("treasury", 0.0))), "wars": [],
		"enemies": Array(realm.get("enemies", PackedInt64Array())), "capital": int(realm.get("capital", 0))}
	var desk := _desk()
	var rows: Array = desk.wars(local_slot()) if desk != null else []
	var by_enemy := {}
	for row: Dictionary in rows:
		by_enemy[int(row.get("realm", 0))] = row
	var since: Array = Array(realm.get("war_since", PackedInt64Array()))
	var enemies: Array = out.enemies
	for i in enemies.size():
		var eid := int(enemies[i])
		var e: Dictionary = realms.get(eid, {})
		var row: Dictionary = by_enemy.get(eid, {})
		var st := int(since[i]) if i < since.size() else int(row.get("since", 0))
		out.wars.append({"key": "%d|%d|%d" % [vr, eid, st], "enemy": eid, "enemy_name": String(e.get("name", "the enemy")),
			"since": st, "decree": bool(row.get("decree", false)), "score": int(row.get("score", 0)), "won": int(row.get("won", 0)),
			"lost": int(row.get("lost", 0)), "town": int(row.get("town", 0)), "town_name": String(row.get("town_name", "")),
			"terms": row.get("terms", []), "upkeep_day": int(row.get("upkeep_day", 0)), "enemy_army": int(e.get("army", 0)),
			"row": row})
	return out


func _desk() -> DirectiveDesk:
	var s := _session()
	return s.call(&"directive_desk") as DirectiveDesk if s != null and s.has_method(&"directive_desk") else null


func _vb() -> ValleyBattle:
	return ValleyBattle.of(host) if host != null else null


static func _dist_m(a: Dictionary, b: Dictionary) -> float:
	return Vector2(float(int(a.get("x", 0)) - int(b.get("x", 0))), float(int(a.get("z", 0)) - int(b.get("z", 0)))).length() / VOX_PER_M


func _vars(w: Dictionary, war: Dictionary) -> Dictionary:
	var ours: Dictionary = (w.armies as Dictionary).get(int(w.army), {})
	var theirs: Dictionary = (w.armies as Dictionary).get(int(war.enemy_army), {})
	var cap: Dictionary = (w.setl as Dictionary).get(int(w.capital), {})
	return {"realm": String(w.realm_name), "enemy": String(war.enemy_name), "men": int(ours.get("troops", 0)),
		"their_men": int(theirs.get("troops", 0)), "a_day": int(war.upkeep_day), "capital": String(cap.get("name", "the capital"))}


func _toward(w: Dictionary, war: Dictionary) -> String:
	var ours: Dictionary = (w.armies as Dictionary).get(int(w.army), {})
	var goal: Dictionary = (w.setl as Dictionary).get(int(ours.get("goal", 0)), {})
	return String(goal.get("name", war.town_name)) if not goal.is_empty() else String(war.town_name)


func _war_step(slot: int, w: Dictionary, war: Dictionary) -> void:
	var key := String(war.key)
	var st := slot_state(slot)
	var cost0: Dictionary = st["cost0"]
	if not cost0.has(key):
		cost0[key] = int(w.treasury) + int((war.row as Dictionary).get("levy_cost", 0))     # before the levy was paid
	var ours: Dictionary = (w.armies as Dictionary).get(int(w.army), {})
	var theirs: Dictionary = (w.armies as Dictionary).get(int(war.enemy_army), {})
	var cap: Dictionary = (w.setl as Dictionary).get(int(w.capital), {})
	var vars := _vars(w, war)
	# 1. the declaration
	if not _told(slot, "decl|" + key):
		_mark(slot, "decl|" + key)
		if int(war.won) + int(war.lost) > 0 and _now() - int(war.since) > 1440:
			# A war older than this life (a crown taken up in the middle of it, or a place come to): its battles are history,
			# not news. Told once with its count; the terms the count gives are offered as after any battle.
			_mark(slot, "battles|%s|%d|%d" % [key, int(war.won), int(war.lost)])
			@warning_ignore("integer_division")
			_tell(slot, "war_old", words("war_old") % [vars.realm, vars.enemy, (_now() - int(war.since)) / 1440, int(war.won), int(war.lost), vars.men, vars.their_men])
			_offer_terms(slot, w, war, "old|" + key)
		elif bool((war.row as Dictionary).get("brought", false)):
			_offer_brought(slot, w, war, words("brought") % [vars.enemy, vars.realm, vars.capital, vars.men, vars.their_men, vars.a_day] + _after(why_war(war.row)))
		elif bool(war.decree):
			var out_before := not theirs.is_empty() and int(theirs.get("created", 0)) < int(war.since)     # their host was in the field before the heralds rode
			_tell(slot, "declared", words("declared_out" if out_before else "declared") % [
				vars.enemy, vars.realm, vars.capital, vars.men, vars.enemy, vars.their_men, vars.a_day])
		else:
			_tell(slot, "declared", "War with %s. The host of %s is %s." % [vars.enemy, vars.realm,
				("in the field: %d men" % vars.men) if not ours.is_empty() else "not yet called out"])
	# 1c. envoys and scouts: who will answer beside the enemy, an hour or more after the heralds rode, before the march
	var row: Dictionary = war.row
	var marches := int(row.get("march_tick", 0))
	var answer: Array = row.get("answer", [])
	if bool(war.decree) and _now() < marches and not answer.is_empty() and not _told(slot, "answer|" + key) and _now() - int(war.since) >= 45:
		_mark(slot, "answer|" + key)
		_tell(slot, "envoys", words("envoys") % [vars.enemy, DirectiveDesk.answer_names(answer), vars.enemy, vars.their_men + DirectiveDesk.answer_men(answer), vars.men])
		_offer_answer(slot, w, war)
	if marches > 0 and _now() >= marches and not _told(slot, "answered|" + key):
		_mark(slot, "answered|" + key)
		var joined := _joined(war, int(war.enemy), int(w.realm))
		if joined != "":
			_tell(slot, "answered", words("answered") % [joined, vars.enemy, vars.their_men])
		var beside := _joined(war, int(w.realm), int(war.enemy))
		if beside != "":
			_tell(slot, "league", words("league.joined") % [beside, vars.men])
	# 1b. the slot said it would march (the muster card): when, and where to be
	var vbp := _vb()
	if not ours.is_empty() and vbp != null and int(vbp.marching.get(slot, 0)) == int(ours.id) and not _told(slot, "pledge|%d" % int(ours.id)) \
			and not cap.is_empty() and _dist_m(ours, cap) <= 60.0:
		_mark(slot, "pledge|%d" % int(ours.id))
		_tell(slot, "pledge", "You will march with the levy. The host leaves %s in the morning at 08:00; be up and about the town then, and you will be asked to fall in." % vars.capital)
	# 2. the host marches (it has left its capital)
	if not ours.is_empty() and not cap.is_empty() and _dist_m(ours, cap) > 60.0 and not _told(slot, "march|%d" % int(ours.id)):
		_mark(slot, "march|%d" % int(ours.id))
		var goal: Dictionary = (w.setl as Dictionary).get(int(ours.get("goal", 0)), {})
		var toward := String(goal.get("name", "")) if not goal.is_empty() else String(war.town_name)
		_tell(slot, "marched", "The host of %s marches out of %s by the road toward %s, %d men under the banners." % [
			vars.realm, vars.capital, toward if toward != "" else vars.enemy, vars.men])
		_maybe_ask_march(slot, key, vars, toward, int(ours.id))
	elif not ours.is_empty() and _told(slot, "march|%d" % int(ours.id)) and int(war.won) + int(war.lost) == 0:
		# Pledged after the host left, or asked and the card closed without an answer: asked (again after half an hour)
		# while the hosts have not met.
		var at := int((st["told"] as Dictionary).get("march_asked|%d" % int(ours.id), -1))
		if (at < 0 or _now() - at >= 30) and not _told(slot, "march_answer|%d" % int(ours.id)):
			_maybe_ask_march(slot, key, vars, _toward(w, war), int(ours.id))
	# 4. scouts' warning
	if not ours.is_empty() and not theirs.is_empty():
		var d_km := _dist_m(ours, theirs) / 1000.0
		var wk := "warn|%d|%d" % [int(ours.id), int(theirs.id)]
		# Two neighbours' capitals can lie nearer than that: until the hour of the march both hosts stand at home, and he is told that hour.
		if d_km <= WARN_KM and _now() >= marches and not _told(slot, wk) and not (_vb() != null and _vb().is_active()):
			_mark(slot, wk)
			_tell(slot, "warning", "Scouts ride in: the host of %s is %.1f km from ours. The two will meet within two hours%s." % [
				vars.enemy, d_km, " - you stand in the line" if not (st["march"] as Dictionary).is_empty() else ""])
	# 5. battles: the count of battles won and lost moved
	var bk := "battles|%s|%d|%d" % [key, int(war.won), int(war.lost)]
	if int(war.won) + int(war.lost) > 0 and not _told(slot, bk):
		_mark(slot, bk)
		var vb2 := _vb()
		var fought_here := vb2 != null and not vb2.history.is_empty() and int((vb2.history.back() as Dictionary).get("ours", 0)) == int(w.army)
		if not fought_here:
			var tell_it := func(t: String) -> void: send_word(slot, t) if _rules(slot, int(w.realm)) else _tell(slot, "battle", t)
			tell_it.call("News of the battle: the host of %s %s %s. Ours now %d men, theirs %d. The war stands at %d won, %d lost." % [
				vars.realm, "beat" if _last_won(slot, war) else "was beaten by", vars.enemy, vars.men, vars.their_men, int(war.won), int(war.lost)])
		_end_march(slot, "", int(w.realm))
		_offer_terms(slot, w, war, bk)
	elif int(war.won) + int(war.lost) > 0:
		var last := int((slot_state(slot)["told"] as Dictionary).get("terms_refused|" + key, -1))
		if last >= 0 and _now() - last >= TERMS_AGAIN_H * 60:
			(slot_state(slot)["told"] as Dictionary).erase("terms_refused|" + key)
			_offer_terms(slot, w, war, "again|%s|%d" % [key, _now()])
	_siege_step(slot, w, war)


## Whether the newest battle of the war was ours: the count told before it had one battle won fewer (a town taken or a battle
## lost earlier moves the score, not this).
func _last_won(slot: int, war: Dictionary) -> bool:
	if int(war.won) == 0 or int(war.lost) == 0:
		return int(war.won) > 0
	return _told(slot, "battles|%s|%d|%d" % [String(war.key), int(war.won) - 1, int(war.lost)])


## 6. The siege (docs/cloud/u/SIEGE.md): when our host stands before one of their towns, or theirs before one of ours that
## is not this one, the ruler is told once and asked to ride there. In his own town ValleySiege's lines are the place.
func _siege_step(slot: int, w: Dictionary, war: Dictionary) -> void:
	var s := _session()
	if s == null or int(war.won) + int(war.lost) == 0 or not _rules(slot, int(w.realm)):
		return
	for t: Dictionary in (w.setl as Dictionary).values():
		var ours := int(t.get("besieger", 0)) != 0 and int(t.besieger) == int(w.army) and int(t.get("owner", 0)) == int(war.enemy)
		var theirs := int(t.get("besieger", 0)) != 0 and int(t.besieger) == int(war.enemy_army) and int(t.get("owner", 0)) == int(w.realm)
		var k := "siege|%s|%d|%d" % [String(war.key), int(t.id), int(war.won) * 100 + int(war.lost)]
		if not (ours or theirs):
			continue
		var shut := int((slot_state(slot)["told"] as Dictionary).get("siege_shut|%d" % int(t.id), -1))
		if _told(slot, k) and (shut < 0 or _now() - shut < TERMS_AGAIN_H * 60):
			continue
		(slot_state(slot)["told"] as Dictionary).erase("siege_shut|%d" % int(t.id))
		var again := _told(slot, k)      # (a card closed without a word is asked again after a day; the news itself is told once)
		_mark(slot, k)
		var vars := _vars(w, war)
		if not again:
			_tell(slot, "siege", words("siege_ours" if ours else "siege_theirs") % [String(vars.realm if ours else vars.enemy), String(t.name)])
		if int(t.id) != int(s.get(&"active_settlement_id")):
			_offer_ride(slot, war, int(t.id), String(t.name), ours)


func _rules(slot: int, realm: int) -> bool:
	var me := _vb().realm_battle().person_of(slot)
	for r: Dictionary in _ch().call(&"get_realms"):
		if int(r.id) == realm:
			return me != 0 and int(r.get("leader", 0)) == me
	return false


## Whether a ride can end in town `sid`: with the open country on only its own towns are places, the rest of the realm lies beyond the
## road posts (LivingValley._travel_to_hamlet refuses them).
func in_reach(sid: int) -> bool:
	var w: Variant = host.get(&"world")
	if not (w is ValleyWorld) or (w as ValleyWorld).region == null:
		return true
	var idx := hamlet_index(_session(), sid)
	return idx >= 0 and (w as ValleyWorld).hamlet_in_country(idx)


func _offer_ride(slot: int, war: Dictionary, sid: int, town: String, ours: bool) -> void:
	if not in_reach(sid):                     # no card that promises a road there is none of: the captains see to it, and he is told so once
		if not _told(slot, "far_siege|%s|%d" % [String(war.key), sid]):
			_mark(slot, "far_siege|%s|%d" % [String(war.key), sid])
			_tell(slot, "siege", words("siege_card.far_ours" if ours else "siege_card.far_theirs") % town)
		return
	var plan: Dictionary = _session().call(&"plan_settlement_travel", slot, sid, "trot")
	if not bool(plan.get("ok", false)):
		return
	_enqueue({"slot": slot, "kind": "siege", "key": String(war.key), "text": "%d|%d" % [sid, 1 if ours else 0], "sid": sid, "spec": {
		"title": words("siege_card.title") % town, "subtitle": "", "body": words("siege_card.ours" if ours else "siege_card.theirs") % town,
		"facts": [{"k": "The road", "v": "%.1f h" % float(plan.get("travel_hours", 0.0))}, {"k": "The war costs", "v": words("a_day") % int(war.upkeep_day)}],
		"choices": [{"id": "ride:%d" % sid, "text": words("siege_card.ride"), "hint": words("siege_card.ride_hint"), "enabled": true},
			{"id": "siege_stay", "text": words("siege_card.stay"), "hint": words("siege_card.stay_hint"), "enabled": true}],
		"show_hints": true, "realm_material": words("card_material")}})


## The valley map's index of settlement `sid`, -1 when it is not one of the map's own hamlets.
static func hamlet_index(s: Object, sid: int) -> int:
	var vm: Variant = s.get(&"valley_map") if s != null else null
	if vm == null:
		return -1
	var hs: Array = (vm as Object).get(&"hamlets")
	for i in hs.size():
		if int((hs[i] as Dictionary).get("settlement_id", 0)) == sid:
			return i
	return -1


## Rides to town `sid`. One of the valley map's hamlets is reached as any journey is (ValleyRoadTravel: the road's
## encounters, the news). A town of the wider realm is reached as the atlas reaches it (`travel_settlement`), with the
## living clock run on by the road's hours and the ground built again as that town's.
func ride(slot: int, sid: int) -> Dictionary:
	var s := _session()
	var idx := hamlet_index(s, sid)
	var r: Dictionary = {}
	if not in_reach(sid):
		r = {"ok": false, "error": words("siege_card.no_road")}
	elif idx >= 0:
		r = ValleyRoadTravel.of(host).travel(slot, idx)
	else:
		var plan: Dictionary = s.call(&"plan_settlement_travel", slot, sid, "trot")
		if bool(plan.get("ok", false)):
			ValleyOrientation.pass_minutes(host, maxi(30, roundi(float(plan.travel_hours) * 60.0)))
			r = s.call(&"submit_sim_command", slot, &"travel_settlement", {"to_settlement_id": sid, "gait": "trot", "advance_chronicle": false, "mode": "road"})
			if bool(r.get("ok", false)):
				host.call(&"_rebuild_world_for_hamlet", 0)
				s.call(&"sync_all")
				_tell(slot, "ride", words("siege_card.arrived") % String(s.call(&"settlement_name", sid)))
		else:
			r = plan
	r["gone"] = bool(r.get("ok", false))
	r["line"] = String(r.get("error", ""))
	return r


func _peace_step(slot: int, w: Dictionary) -> void:
	var cost0: Dictionary = slot_state(slot)["cost0"]
	var live := {}
	for war: Dictionary in w.wars:
		live[String(war.key)] = true
	for key: String in cost0.keys():
		if live.has(key):
			continue
		if not key.begins_with("%d|" % int(w.realm)):
			_fallen_step(slot, w, key)
			continue
		var spent := int(cost0[key]) - int(w.treasury)
		cost0.erase(key)
		_end_march(slot, "", int(w.realm))
		if _told(slot, "peace|" + key):
			continue
		_mark(slot, "peace|" + key)
		var dictated := _dictated_text(int(w.realm), int(key.get_slice("|", 2)))
		var eid := int(key.get_slice("|", 1))
		var ename := "the enemy"
		for r: Dictionary in _ch().call(&"get_realms"):
			if int(r.id) == eid:
				ename = String(r.get("name", ename))
		_tell(slot, "peace", words("peace") % [
			ename, String(w.realm_name), int(w.treasury) + spent, int(w.treasury), "-" if spent >= 0 else "+", absi(spent)])
		if dictated != "":
			var txt := words("dictated") % [ename, dictated]
			_tell(slot, "dictated", txt)
			_offer_news(slot, "dictated", key, txt)


## The valley's town has another lord and the realm of war `key` is gone: the reign is over, told once.
func _fallen_step(slot: int, w: Dictionary, key: String) -> void:
	var rid := int(key.get_slice("|", 0))
	var rname := ""
	for r: Dictionary in _ch().call(&"get_realms"):
		if int(r.id) == rid:
			if bool(r.get("alive", false)):
				return                             # the realm lives on elsewhere
			rname = String(r.get("name", ""))
	(slot_state(slot)["cost0"] as Dictionary).erase(key)
	_end_march(slot, "", rid)
	if rname == "" or _told(slot, "fallen|%d" % rid):
		return
	_mark(slot, "fallen|%d" % rid)
	var txt := words("fallen") % [rname, String(w.realm_name), String((w.here as Dictionary).get("name", ""))]
	_tell(slot, "fallen", txt)
	_offer_news(slot, "fallen", key, txt)


## The Chronicle's own words of a peace dictated to `realm` since `since` ("" when the war ended otherwise).
func _dictated_text(realm: int, since: int) -> String:
	var ch := _ch()
	var n := int(ch.call(&"event_count"))
	var evs: Array = ch.call(&"events_since", maxi(0, n - EVENTS_BACK), 0.0, false)
	for i in range(evs.size() - 1, -1, -1):
		var ev: Dictionary = evs[i]
		if int(ev.get("tick", 0)) < since:
			break
		if int(ev.get("subkind", 0)) == DIR_DICTATED and String(DirectiveDesk._event_kind_name(int(ev.get("kind", 0)))) == "PolicyEnacted" \
				and Array(ev.get("actors", [])).any(func(a: Variant) -> bool: return _actor_id(a) == realm):
			return _sentence(DirectiveDesk._body(String(ev.get("text", "")), int(ev.get("tick", 0))))
	return ""


## Who joined the host of realm `side` against `against` at the march, from the Chronicle's record ("" for nobody).
func _joined(war: Dictionary, side: int, against: int) -> String:
	var ch := _ch()
	var names: Array = []
	var n := int(ch.call(&"event_count"))
	for ev: Dictionary in ch.call(&"events_since", maxi(0, n - EVENTS_BACK), 0.0, false):
		if int(ev.get("tick", 0)) < int(war.since) or int(ev.get("subkind", 0)) != AC_WAR_ANSWERED \
				or String(DirectiveDesk._event_kind_name(int(ev.get("kind", 0)))) != "AllianceCall":
			continue
		var ids: Array = Array(ev.get("actors", [])).map(func(a: Variant) -> int: return _actor_id(a))
		if ids.size() >= 3 and int(ids[0]) == side and int(ids[1]) == against:
			for r: Dictionary in ch.call(&"get_realms"):
				if int(r.id) == int(ids[2]):
					names.append(String(r.get("name", "")))
	return words("answer_join").join(PackedStringArray(names))


static func _actor_id(a: Variant) -> int:
	return int((a as Dictionary).get("id", 0)) if a is Dictionary else int(a)


static func _sentence(t: String) -> String:
	var x := t.strip_edges()
	return (x.left(1).to_upper() + x.substr(1) + ("" if x.ends_with(".") else ".")) if x != "" else ""


# ------------------------------------------------------------------ the march

func _maybe_ask_march(slot: int, key: String, vars: Dictionary, toward: String, army: int) -> void:
	# Only a war the crown declared asks: in a war others brought, the pledge itself opens the battle (on_march).
	if on_march(host, slot):
		return
	var vb := _vb()
	if vb == null or int(vb.marching.get(slot, 0)) != army or not (slot_state(slot)["march"] as Dictionary).is_empty():
		return
	if _queue.any(func(q: Dictionary) -> bool: return String(q.kind) == "march") or card_kind() == "march":
		return
	_mark(slot, "march_asked|%d" % army)
	_enqueue({"slot": slot, "kind": "march", "key": key, "army": army, "spec": {
		"title": "The host marches",
		"subtitle": "%s against %s" % [String(vars.realm), String(vars.enemy)],
		"body": "The levy falls in behind the banners on the road toward %s. You said you would march with it: the hours pass on the road until the hosts meet, and you and your band stand in its line. Or stay, and hear the news here." % toward,
		"facts": [{"k": "Our host", "v": "%d men" % int(vars.men)}, {"k": "Theirs", "v": "%d men" % int(vars.their_men)},
			{"k": "The war costs", "v": words("a_day") % int(vars.a_day)}],
		"choices": [{"id": "march_now", "text": "March with the host now", "hint": "Up to %d hours on the road" % MARCH_CAP_H, "enabled": true},
			{"id": "march_stay", "text": "Stay in the valley", "hint": "The host marches without you", "enabled": true}],
		"show_hints": true, "realm_material": words("card_material")}})


static var planted_home_edge := false      # tests: wherever he stands, he falls in at the home town's edge, as before


## "At the edge of the town" is the town he stands in (Z, 1 January): in a place of the open country its own road outside the houses, else
## `home`, the muster field of the home town.
static func town_edge(p_host: Node, from: Vector3, home: Vector3) -> Vector3:
	var w := p_host.get(&"world") as ValleyWorld if p_host != null else null
	if w == null or planted_home_edge:
		return home
	var idx := w.hamlet_index_at(from)
	var at := w.hamlet_arrival(idx) if idx != w.built_hamlet_idx and idx >= 0 else Vector3.INF
	return at if at.is_finite() else home


## Begins the march: the slot stands at the muster field's edge with the levy; the hours pass in _step_march.
## `realm_id`: the realm whose host it is (0: the town's own; ValleyService gives the one the slot is enlisted in).
func begin_march(slot: int, realm_id := 0) -> Dictionary:
	var w := read_world(realm_id)
	if w.is_empty() or int(w.army) == 0:
		return {"ok": false, "reason": "no_host"}
	var st := slot_state(slot)
	st["march"] = {"army": int(w.army), "h": 0, "t0": _now(), "realm": realm_id}
	var vb := _vb()
	if vb != null:
		vb.march_with(slot, int(w.army))
	var mf := ValleyMusterField.of(host) if host != null else null
	var actor: Node3D = host.get(&"player_actor") as Node3D if host != null and slot == local_slot() else null
	if mf != null and actor != null:
		var p := town_edge(host, actor.global_position, mf.field_pos())
		var wd := host.get(&"world") as ValleyWorld
		if wd != null and actor is RigActor:
			wd.teleport_player(actor as RigActor, p + Vector3(0.0, 0.5, 0.0))      # held until the ground there is in
		else:
			actor.global_position = p + Vector3(0.0, 0.5, 0.0)
	_tell(slot, "march_begin", "You fall in with the levy at the edge of the town. The road and the hours pass.")
	return {"ok": true}


## The march of `slot` is over without a word (ValleyService: discharged, struck off, or the battle done).
func leave_march(slot: int) -> void:
	_end_march(slot, "")


## `news_of`: the town's realm whose news ends the march; a march with another realm's host goes on.
func _end_march(slot: int, line: String, news_of := 0) -> void:
	var st := slot_state(slot)
	if (st["march"] as Dictionary).is_empty():
		return
	var under := int((st["march"] as Dictionary).get("realm", 0))
	if news_of != 0 and under != 0 and under != news_of:
		return
	st["march"] = {}
	if line != "":
		_tell(slot, "march_end", line)


## While a slot marches: one hour a step (every few frames so ValleyBattle sees each hour), until the hosts are
## within its meeting reach (then the battle opens around the slot), the war ends, or MARCH_CAP_H hours pass.
func _step_march() -> void:
	var slot := local_slot()
	var m: Dictionary = slot_state(slot)["march"]
	if m.is_empty():
		return
	var vb := _vb()
	if vb == null or vb.is_active() or _busy(true):
		return
	if _march_wait > 0:
		_march_wait -= 1
		return
	var rb := vb.realm_battle()
	var meet := rb.find_meeting(slot, int(m.army))
	if not meet.is_empty():
		var r := vb.open_battle(slot, meet)
		if bool(r.get("ok", false)):
			_tell(slot, "march_battle", ("After %d hours on the road the hosts meet." % int(m.h) if int(m.h) > 1 else "The hosts meet within the hour.") + " The lines dress for battle.")
			slot_state(slot)["march"] = {}
			return
	var w := read_world(int(m.get("realm", 0)))
	if w.is_empty() or int(w.army) != int(m.army) or (w.wars as Array).is_empty():
		_end_march(slot, "The march is over: the host is gone from the field.")
		return
	if int(m.h) >= MARCH_CAP_H:
		_end_march(slot, "After %d hours the host settles before the walls; you come back to the valley." % int(m.h))
		return
	var clock: Variant = host.get(&"living_clock") if host != null else null
	if clock == null:
		return
	ValleyOrientation.pass_minutes(host, 60)        # the sky's hour with the Chronicle's
	m["h"] = int(m.h) + 1
	_march_wait = 2
	var ours: Dictionary = (w.armies as Dictionary).get(int(w.army), {})
	var near := INF
	for war: Dictionary in w.wars:
		var th: Dictionary = (w.armies as Dictionary).get(int(war.enemy_army), {})
		if not th.is_empty():
			near = minf(near, _dist_m(ours, th) / 1000.0)
	var line := "On the march with the host: %d h." % int(m.h)
	if near < INF:
		line += " Their host is %.1f km ahead." % near
	_caption(line)


# ------------------------------------------------------------------ terms

func _offer_terms(slot: int, w: Dictionary, war: Dictionary, key: String) -> void:
	var desk := _desk()
	if desk == null:
		return
	var rows: Array = []
	for o: Dictionary in desk.terms_options(slot):
		if bool(o.get("enabled", false)) and int(String(o.id).get_slice(":", 1)) == int(war.town):
			rows.append(o)
	if rows.is_empty():
		return
	var won := int(war.score) > 0
	var choices: Array = []
	for o: Dictionary in rows:
		choices.append({"id": String(o.id), "text": String(o.label), "hint": String(o.hint).get_slice(". Price:", 1).strip_edges().trim_prefix(" "), "enabled": true})
	choices.append({"id": "fight_on", "text": "Fight on", "hint": words("fight_on.hint") % int(war.upkeep_day), "enabled": true})
	_enqueue({"slot": slot, "kind": "terms", "key": String(war.key), "from": int(war.enemy), "from_name": String(war.enemy_name), "spec": {
		"title": "%s %s" % [String(war.enemy_name), "sues for peace" if won else "names its terms"],
		"subtitle": "Terms of peace",
		"body": words("terms_body_won" if won else "terms_body_lost") % String(war.enemy_name),
		"facts": [{"k": "The war", "v": "%d won, %d lost (score %d)" % [int(war.won), int(war.lost), int(war.score)]},
			{"k": "The treasury", "v": words("treasury") % int(w.treasury)}, {"k": "It costs", "v": words("a_day") % int(war.upkeep_day)}],
		"choices": choices, "show_hints": true, "realm_material": words("card_material")}})


## The envoys' card: who stands beside the enemy, in numbers, and the last chance to call the war off.
func _offer_answer(slot: int, w: Dictionary, war: Dictionary) -> void:
	var row: Dictionary = war.row
	var answer: Array = row.get("answer", [])
	if answer.is_empty():
		return
	var vars := _vars(w, war)
	var facts: Array = [{"k": "Our host", "v": "%d men" % int(vars.men)}, {"k": String(vars.enemy), "v": "%d men" % int(vars.their_men)}]
	for a: Dictionary in answer:
		facts.append({"k": String(a.get("realm_name", "")), "v": "%d men" % int(a.get("men", 0))})
	var recall := ""
	var desk := _desk()
	for o: Dictionary in (desk.terms_options(slot) if desk != null else []):
		if String(o.id).begins_with("terms_recall_war:") and bool(o.get("enabled", false)) and String(o.get("realm_name", "")) == String(war.enemy_name):
			recall = String(o.id)
	var choices: Array = [{"id": "stand", "text": words("answer.stand"), "hint": words("answer.stand.hint"), "enabled": true}]
	if recall != "":
		choices.append({"id": recall, "text": words("answer.recall"), "hint": words("answer.recall.hint"), "enabled": true})
	_enqueue({"slot": slot, "kind": "answer", "key": String(war.key), "spec": {
		"title": words("answer.title"), "subtitle": "%s against %s" % [String(vars.realm), String(vars.enemy)],
		"body": words("answer.body") % [DirectiveDesk.answer_names(answer), String(vars.enemy)],
		"facts": facts, "choices": choices, "show_hints": true, "realm_material": words("card_material")}})


## A card that only tells (a peace dictated, a crown lost): one way on.
func _offer_news(slot: int, kind: String, key: String, text: String) -> void:
	if text == "":
		return
	_enqueue({"slot": slot, "kind": kind, "key": key, "text": text, "spec": {
		"title": words(kind + "_card.title"), "subtitle": words("fallen_card.sub") if kind == "fallen" else "", "body": RealmWatch._sentence_case(text), "facts": [],
		"choices": [{"id": "go_on", "text": words(kind + "_card.go"), "hint": "", "enabled": true}],
		"show_hints": false, "realm_material": words("card_material")}})


func choose(slot: int, kind: String, key: String, choice_id: String) -> Dictionary:
	_answered(slot, kind, key)
	if kind == "siege" and not choice_id.begins_with("ride:"):
		_tell(slot, "siege_stay", words("siege_card.stayed"))
	if kind == "embassy":
		return EnvoyDesk.answer(self, slot, key, choice_id)
	if kind == "envoys":
		return EnvoyDesk.choose(self, slot, int(key), choice_id)
	if kind == "own_works":
		return WorksDesk.choose(self, slot, int(key), choice_id)
	if kind in ["fallen", "dictated", "stands"] or (kind in ["answer", "brought"] and choice_id == "stand"):
		return {"ok": true}
	if kind == "call" or kind == "brought":
		if choice_id == "call_later":
			_mark(slot, "call_wait|" + key)
			return {"ok": true}
		var dk := _desk()
		var res := dk.issue(slot, choice_id) if dk != null else {"ok": false}
		if not bool(res.get("ok", false)):
			_tell(slot, "call_refused", String(res.get("reason_text", "")))
			if kind == "call":
				_mark(slot, "call_wait|" + key)
			return res
		if kind == "call":
			_mark(slot, "call_done|" + key)
			(slot_state(slot)["told"] as Dictionary).erase("call_wait|" + key)
			_tell(slot, "call_answered", words("call.marched" if choice_id.begins_with(DirectiveDesk.WAR_ID) else "call.left") % String(res.get("text", "")).trim_suffix("."))
		else:
			_tell(slot, "league_called", String(res.get("text", "")))
		poll()
		return res
	if kind == "siege":
		if not choice_id.begins_with("ride:"):
			return {"ok": true}
		ride.call_deferred(slot, int(choice_id.get_slice(":", 1)))      # the ride builds the ground the card stands on anew
		return {"ok": true, "deferred": true}
	if kind == "march":
		var vb0 := _vb()
		var aid := int(vb0.marching.get(slot, 0)) if vb0 != null else 0
		if aid != 0:
			_mark(slot, "march_answer|%d" % aid)
		if choice_id == "march_now":
			return begin_march(slot)
		var vb := _vb()
		if vb != null:
			vb.march_with(slot, 0)
		_tell(slot, "march_stay", "You stay in the valley; the host marches without you.")
		return {"ok": true}
	if kind == "terms" or kind == "answer":
		if choice_id == "fight_on":
			_mark(slot, "terms_refused|" + key)
			_tell(slot, "fight_on", "You send the envoy away. The war goes on.")
			return {"ok": true}
		var desk := _desk()
		var r := desk.issue(slot, choice_id) if desk != null else {"ok": false}
		if bool(r.get("ok", false)):
			var pol := desk.realm_state(slot)
			_tell(slot, "terms", words("terms_done") % [String(r.get("text", "Peace is made.")).trim_suffix("."), int(float(pol.get("treasury", 0.0)))])
			poll()
		else:
			_tell(slot, "terms_refused", String(r.get("reason_text", "The terms are not taken.")))
		return r
	return {"ok": false}


# ------------------------------------------------------------------ surfaces

## True while something else holds the screen (a card, the pause, a battle): one large event at a time.
func _busy(for_march := false) -> bool:
	if host == null:
		return true
	if _card != null and is_instance_valid(_card) and _card.is_open():
		return true
	if host.has_method(&"_is_any_modal_open") and bool(host.call(&"_is_any_modal_open")):
		return true
	var vb := _vb()
	return not for_march and vb != null and vb.is_active()


## Played minutes a journey has before envoys and orders reach him: first he learns who he is (cloud PR; a ruler's realm
## may be at war the day he wakes to his life).
const ARRIVE_MIN := 15
const ASKED_FOR := ["stands", "envoys", "own_works"]      # what he asks for himself at the table opens at any minute


func _just_arrived() -> bool:
	var s: Object = host.get(&"session") as Object if host != null else null
	var j: Variant = s.get(&"journey") if s != null else null
	if not (j is Dictionary) or not ((j as Dictionary).get("start") is Dictionary):
		return false
	var since := _now() - int(((j as Dictionary)["start"] as Dictionary).get("tick", 0))
	return since > -1440 and since < ARRIVE_MIN


## The first card nobody is bringing on foot (WarMessenger): it opens by itself, one at a time.
func _show_next() -> void:
	if _queue.is_empty() or _busy():
		return
	var early := _just_arrived()
	for i in _queue.size():
		if early and not String(_queue[i].kind) in ASKED_FOR:
			continue
		if messenger != null and messenger.brings(_queue[i]):
			continue
		var q: Dictionary = _queue[i]
		_queue.remove_at(i)
		_open_card(q)
		return


func _open_card(asked: Dictionary) -> void:
	if int(asked.slot) != local_slot() or _stale(asked):
		_drop(asked)
		return
	var q := _fresh(asked)
	if q.is_empty():
		_drop(asked)
		return
	_news_out(q)
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "WarCampaignCard"
		add_child(_card)
		_card.choice_selected.connect(_on_card_choice)
		_card.dismissed.connect(_on_card_dismissed)
	_card.bind(host.get(&"hud_orchestrator"), int(q.slot))
	_card_slot = int(q.slot)
	_card_kind = String(q.kind)
	_card_key = String(q.key)
	_card_sid = int(q.get("sid", 0))
	_card.present(q.spec)
	if host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


## "How the war stands" (WarStands), asked for at the map table or of the recruiting serjeant: shown as soon as the card it
## was asked from has closed.
func show_stands(slot: int) -> void:
	var d := WarStands.spec(self, slot)
	_queue.push_front({"slot": slot, "kind": "stands", "key": "", "spec": {"title": d.title, "subtitle": d.subtitle, "body": d.body, "facts": d.facts,
		"choices": [{"id": "go_on", "text": words("stands.close"), "hint": "", "enabled": true}], "show_hints": false, "realm_material": words("card_material")}})


## The envoys' cards (EnvoyDesk): the courts within reach, or one of them (`realm`), as soon as the card it was asked from has closed.
func show_envoys(slot: int, realm := 0) -> void:
	_queue.push_front({"slot": slot, "kind": "envoys", "key": str(realm), "spec": EnvoyDesk.spec(self, slot, realm)})


## The ruler's own works (WorksDesk): his towns, or one of them (`town`); `said`: what came of the order just given.
func show_works(slot: int, town := 0, said := "") -> void:
	_queue.push_front({"slot": slot, "kind": "own_works", "key": str(town), "spec": WorksDesk.spec(self, slot, town, said)})


## A card whose moment has passed is dropped, not shown: a march once the hosts have met or the slot no longer marches;
## terms once the war is over or the ruler can no longer offer them.
func _stale(q: Dictionary) -> bool:
	if String(q.kind) in ["fallen", "dictated", "stands", "envoys", "own_works"]:
		return false
	if String(q.kind) == "embassy":
		return EnvoyDesk.waiting(self, int(q.slot), String(q.key)).is_empty()
	if String(q.kind) == "call":
		var dk := _desk()
		return dk == null or not dk.calls(int(q.slot)).any(func(k: Dictionary) -> bool: return String(q.key) == _call_key(k))
	var w := read_world()
	var war: Dictionary = {}
	for x: Dictionary in w.get("wars", []):
		if String(x.key) == String(q.key):
			war = x
	if war.is_empty():
		return true
	if String(q.kind) == "siege":
		var t: Dictionary = (w.setl as Dictionary).get(int(q.get("sid", 0)), {})
		return int(t.get("besieger", 0)) == 0 or int(_session().get(&"active_settlement_id")) == int(q.get("sid", 0))
	if String(q.kind) == "answer" or String(q.kind) == "brought":
		return _now() >= int((war.row as Dictionary).get("march_tick", 0))
	if String(q.kind) == "march":
		var vb := _vb()
		return int(war.won) + int(war.lost) > 0 or vb == null or int(vb.marching.get(int(q.slot), 0)) != int(q.get("army", 0)) or int(w.army) != int(q.get("army", 0))
	if String(q.kind) == "terms":
		var desk := _desk()
		return desk == null or not desk.terms_options(int(q.slot)).any(func(o: Dictionary) -> bool: return bool(o.get("enabled", false)) and int(String(o.id).get_slice(":", 1)) == int(war.town))
	return false


func is_card_open() -> bool:
	return _card != null and is_instance_valid(_card) and _card.is_open()


func card_kind() -> String:
	return _card_kind if is_card_open() else ""


func pending() -> Array:
	return _queue.map(func(q: Dictionary) -> String: return String(q.kind))


func _on_card_choice(choice_id: String) -> void:
	var kind := _card_kind
	_card_sid = 0
	_card.dismiss()
	choose(_card_slot, kind, _card_key, choice_id)


func _on_card_dismissed() -> void:
	_answered(_card_slot, _card_kind, _card_key)
	if _card_kind == "terms":
		_mark(_card_slot, "terms_refused|" + _card_key)      # closed without a choice: as "Fight on"
	if _card_kind == "embassy":
		_mark(_card_slot, "embassy_wait|" + _card_key)
	if _card_kind == "call":
		_mark(_card_slot, "call_wait|" + _card_key)          # closed without a word: the rider waits, and is asked in again
	if _card_kind == "siege" and _card_sid != 0:
		_mark(_card_slot, "siege_shut|%d" % _card_sid)       # closed without a word: asked again after a day
	_card_kind = ""
	if host != null and host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


func _tell(slot: int, kind: String, said: String) -> void:
	var text := RealmWatch._sentence_case(said)
	log_lines.append({"t": _now(), "slot": slot, "kind": kind, "text": text})
	if log_lines.size() > 200:
		log_lines.pop_front()
	var s := _session()
	var rw: RealmWatch = s.get(&"realm_watch") as RealmWatch if s != null else null
	var sid := int(s.get(&"active_settlement_id")) if s != null else 0
	if rw != null:
		var hid := "campaign|%s|%d|%d" % [kind, slot, _now()]
		rw._post_board(hid, "war", "The war", text, _now())          # the notice board (RealmWatch's own surface)
		rw._notify(slot, "event.War", text, sid, _now(), 0.85)       # the toast / notice feed
		if kind in ["battle", "word_heard", "word_left", "peace", "terms"]:
			rw._rumour(slot, "war_%s_%d" % [kind, _now()], text, sid, _now())   # the journal's rumours: the talk of the town
	_caption(text)


func _caption(text: String) -> void:
	var cs: Variant = host.get(&"caption_strip") if host != null else null
	if cs != null and is_instance_valid(cs) and (cs as Object).has_method(&"push_caption"):
		(cs as Object).call(&"push_caption", &"war", text, SoundBank.BUS_VOICE, "", false)
