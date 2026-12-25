class_name ValleyFriends
extends RefCounted
## Any grown resident of Belorgard may be asked along by a player they think well of (docs/cloud/x/companions.md, ledger
## P17). Owned by ValleyCompanionLife (`friends`); data and words in data/progression/companion_friends.json.
##
##   - The row "Will you come along with me?" stands in the talk of a resident whose opinion of him is `ask.line_pm` or
##     more, once a person and day. `answer()` is the rule, pure: a yes with their terms (for nothing or a daily wage, how
##     many days, who has the post meanwhile), or a no with the first reason that is true of them.
##   - Who comes is one more row of CompanionParty's catalogue ("res_<key>#<n>", n: which holder of the post they are),
##     their traits the ones they always had, and walks in the war band as every companion does. Their wage is the band's
##     own (WarBand.settle_days). While they are away TownLives.plan keeps them out of the town (`lives.away`) and has a
##     neighbour mind the stall; nobody sworn to a post the town leans on comes at all.
##   - They go home when their days are up, when they are sent, unpaid, or hurt; the post was never anybody else's. One who
##     dies on the road is dead in the town too: the burial and the heir are TownLives'.

const DATA := "progression/companion_friends.json"
const PREFIX := "res_"
const MENU := "friends:"
const E := preload("res://people/people_enums.gd")
const AXES: Array[String] = ["bold", "kind", "honest", "greedy", "pious", "ambitious", "loyal", "hot"]

## Tests only, the planted faults: every reason to stay is ignored; the post is nobody's while they are away.
static var planted_no_reasons := false
static var planted_no_post := false

var _life: WeakRef = null
var life: ValleyCompanionLife:
	get:
		return _life.get_ref() as ValleyCompanionLife if _life != null else null
## Every answer given: {key, yes, reason, wage, days, line}. Tests read it.
var answers: Array = []
var _band_id := 0

## Read once, as the class is loaded, and never written after.
static var _doc: Dictionary = _read()


static func _read() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var d: Variant = DataRoot.load_json(DATA)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd _read:40")
	return d if d is Dictionary else {}


static func doc() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return _doc


static func sec(key: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return doc().get(key, {}) as Dictionary


static func num(section: String, key: String) -> int:
	var zzt := Time.get_ticks_usec()
	return int(sec(section).get(key, 0))


static func word(section: String, key: String, vars := {}) -> String:
	var zzt := Time.get_ticks_usec()
	return String(sec(section).get(key, "")).format(vars)


static func is_resident(cid: String) -> bool:
	var zzt := Time.get_ticks_usec()
	return cid.begins_with(PREFIX)


## The resident's key in "res_<key>#<n>".
static func key_of(cid: String) -> String:
	var zzt := Time.get_ticks_usec()
	return cid.trim_prefix(PREFIX).get_slice("#", 0)


static func of(host: Node) -> ValleyFriends:
	var zzt := Time.get_ticks_usec()
	var vl := ValleyLife.of(host) if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_friends.gd of:70")
	var p: Variant = vl.provider("companions") if vl != null else null
	zzt = LoadTrace.zz(zzt, "valley_friends.gd of:71")
	return (p as ValleyCompanionLife).friends if p is ValleyCompanionLife else null


# ------------------------------------------------------------------ the rule

## What somebody says when asked. `f`: key, age_band, traits (Array of 8), opinion (pm), born / expects / spouse (bool),
## dead (whom they buried lately, ""), crime (what stands against him in words, ""), party_full, band_full, away (the groups
## of those gone already). Returns {yes, reason, free, wage, days, group}.
static func answer(f: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var key := String(f.get("key", ""))
	zzt = LoadTrace.zz(zzt, "valley_friends.gd answer:81")
	var who: Dictionary = sec("people").get(key, {})
	zzt = LoadTrace.zz(zzt, "valley_friends.gd answer:82")
	var group := String(who.get("group", "hand"))
	zzt = LoadTrace.zz(zzt, "valley_friends.gd answer:83")
	var t: Array = f.get("traits", [])
	zzt = LoadTrace.zz(zzt, "valley_friends.gd answer:84")
	var a := sec("ask")
	zzt = LoadTrace.zz(zzt, "valley_friends.gd answer:85")
	var op := int(f.get("opinion", 0))
	zzt = LoadTrace.zz(zzt, "valley_friends.gd answer:86")
	var away: Array = f.get("away", [])
	zzt = LoadTrace.zz(zzt, "valley_friends.gd answer:87")
	var why := ""
	zzt = LoadTrace.zz(zzt, "valley_friends.gd answer:88")
	if sec("keepers").has(key):
		why = "keeper"
	elif String(f.get("age_band", "adult")) == "elder":
		why = "age"
	elif who.is_empty():
		why = "keeper"
	elif bool(f.get("spouse", false)):
		why = "spouse"
	elif bool(f.get("born", false)):
		why = "born"
	elif bool(f.get("expects", false)):
		why = "expect"
	elif String(f.get("dead", "")) != "":
		why = "mourning"
	elif E.pole(t, &"bold") <= int(a["fear_bold"]):
		why = "fear"
	elif String(f.get("crime", "")) != "" and E.pole(t, &"honest") >= int(a["honest"]):
		why = "crime"
	elif E.pole(t, &"ambitious") <= int(a["content_ambition"]):
		why = "content"
	elif bool(f.get("party_full", false)):
		why = "party_full"
	elif bool(f.get("band_full", false)):
		why = "band_full"
	elif group in away:
		why = "group"
	elif away.size() >= int(a["away_max"]):
		why = "away_max"
	zzt = LoadTrace.zz(zzt, "valley_friends.gd answer:116")
	if why != "" and not (planted_no_reasons and not (why in ["party_full", "band_full"])):
		return {"yes": false, "reason": why, "free": false, "wage": 0, "days": 0, "group": group}
	zzt = LoadTrace.zz(zzt, "valley_friends.gd answer:118")
	var loyal := E.pole(t, &"loyal") >= int(a["loyal"])
	zzt = LoadTrace.zz(zzt, "valley_friends.gd answer:119")
	var free := op >= int(a["free_pm"]) or (loyal and op >= int(a["free_loyal_pm"]))
	zzt = LoadTrace.zz(zzt, "valley_friends.gd answer:120")
	var base := float((a["wage"] as Dictionary).get(group, 6))
	zzt = LoadTrace.zz(zzt, "valley_friends.gd answer:121")
	var wage := 0 if free else clampi(roundi(base * (1.0 + float(E.pole(t, &"greedy")) / 200.0)), int(a["wage_min"]), int(a["wage_max"]))
	zzt = LoadTrace.zz(zzt, "valley_friends.gd answer:122")
	return {"yes": true, "reason": "", "free": free, "wage": wage, "days": int(a["days"]) + (int(a["days_loyal"]) if loyal else 0), "group": group}


# ------------------------------------------------------------------ what is true of them now

static func _deeds(lv: Node) -> ValleyDeeds:
	var zzt := Time.get_ticks_usec()
	var s: Variant = lv.get(&"session") if lv != null and is_instance_valid(lv) else null
	zzt = LoadTrace.zz(zzt, "valley_friends.gd _deeds:129")
	return (s as Object).get(&"deeds") as ValleyDeeds if s is Object and is_instance_valid(s) else null


static func _residents(lv: Node) -> ValleyResidents:
	var zzt := Time.get_ticks_usec()
	var ai: Variant = lv.get(&"ai_director")
	zzt = LoadTrace.zz(zzt, "valley_friends.gd _residents:134")
	return (ai as AiDirector).residents if ai is AiDirector and is_instance_valid((ai as AiDirector).residents) else null


static func away_of(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return ValleyLivesLife.lives(lv).get("away", {})


static func _day(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	var dl := _deeds(lv)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd _day:143")
	return dl.chronicle_tick() / 1440 if dl != null else 0


## The rule's facts for `npc` (a Person of the town) and the talk's player.
func facts(lv: Node, slot: int, npc: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var dl := _deeds(lv)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd facts:149")
	var st: Object = dl.store
	zzt = LoadTrace.zz(zzt, "valley_friends.gd facts:150")
	var x: Dictionary = (st.extra as Dictionary).get(npc, {})
	zzt = LoadTrace.zz(zzt, "valley_friends.gd facts:151")
	var key := String(x.get("key", ""))
	zzt = LoadTrace.zz(zzt, "valley_friends.gd facts:152")
	var lives := ValleyLivesLife.lives(lv)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd facts:153")
	var p: Dictionary = st.persons[npc]
	zzt = LoadTrace.zz(zzt, "valley_friends.gd facts:154")
	var out := {"key": key, "npc": npc, "age_band": String(x.get("age_band", "adult")), "traits": Array(p.traits), "opinion": int(st.opinion(npc, dl.person_of(slot))),
		"spouse": ValleyFamily.of(lv).is_spouse(slot, npc), "born": false, "expects": false, "dead": "", "crime": _crime_known(lv, slot, npc)}
	zzt = LoadTrace.zz(zzt, "valley_friends.gd facts:156")
	var day := _day(lv)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd facts:157")
	for b: Dictionary in lives.get("babies", []):
		out["born"] = bool(out["born"]) or String(b["key"]) == key
	zzt = LoadTrace.zz(zzt, "valley_friends.gd facts:159")
	for b: Dictionary in lives.get("expect", []):
		out["expects"] = bool(out["expects"]) or String(b["key"]) == key
	zzt = LoadTrace.zz(zzt, "valley_friends.gd facts:161")
	for g: Dictionary in lives.get("funerals", []):
		if key in (g["kin"] as Array) and day - int(g["died"]) <= num("ask", "mourn_days"):
			out["dead"] = String(g["first"])
	zzt = LoadTrace.zz(zzt, "valley_friends.gd facts:164")
	var gone: Array = []
	zzt = LoadTrace.zz(zzt, "valley_friends.gd facts:165")
	for k: String in away_of(lv):
		var gr := String((sec("people").get(k, {}) as Dictionary).get("group", "hand"))
		if not (gr in gone):
			gone.append(gr)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd facts:169")
	out["away"] = gone
	zzt = LoadTrace.zz(zzt, "valley_friends.gd facts:170")
	var cp := life.party(lv)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd facts:171")
	out["party_full"] = cp.get_party(slot).size() >= cp.companion_cap
	zzt = LoadTrace.zz(zzt, "valley_friends.gd facts:172")
	var b := ValleyWarBand.of(lv).band()
	zzt = LoadTrace.zz(zzt, "valley_friends.gd facts:173")
	out["band_full"] = b != null and b.living(slot).size() >= b.cap_for(slot)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd facts:174")
	return out


## What they hold against him before the law: the charges on his sheet, else a crime of his they know of; "" for neither.
static func _crime_known(lv: Node, slot: int, npc: int) -> String:
	var zzt := Time.get_ticks_usec()
	var law := ValleyLaw.of(lv.get(&"session") as Object)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd _crime_known:180")
	if law == null:
		return ""
	zzt = LoadTrace.zz(zzt, "valley_friends.gd _crime_known:182")
	if not law.open_charges(slot).is_empty():
		return law.charge_words(slot)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd _crime_known:184")
	var dl := _deeds(lv)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd _crime_known:185")
	for r: Dictionary in dl.log:
		var ev := int(r.get("event", 0))
		if int(r.get("slot", -1)) == slot and ev != 0 and bool(r.get("identified", true)) and ValleyLaw.Judge.is_crime(StringName(String(r.get("kind", "")))) \
				and not law.is_answered(slot, ev) and not (dl.store.info_row(npc, ev) as Dictionary).is_empty() and PeopleSim._is_crime_event(dl.store.event(ev), dl.store):
			return ValleyLaw._crime_word(String(r["kind"]), String(r.get("subkind", "")))
	zzt = LoadTrace.zz(zzt, "valley_friends.gd _crime_known:190")
	return ""


# ------------------------------------------------------------------ in talk

static func _offer(cp: CompanionParty, slot: int, key: String, day: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var o: Dictionary = (cp.heart(slot).get("asked", {}) as Dictionary).get(key, {})
	zzt = LoadTrace.zz(zzt, "valley_friends.gd _offer:197")
	return o if int(o.get("day", -1)) == day else {}


## ValleyTalk._decorate's hook: the row to ask them along (once a day), or to take them at the word they gave today; and
## what is left to say to one who turned on him and is home again.
static func talk_decorate(talk: ResidentTalk, resp: Dictionary, npc: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var lv := talk.host_node()
	zzt = LoadTrace.zz(zzt, "valley_friends.gd talk_decorate:204")
	var fr := of(lv)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd talk_decorate:205")
	if fr == null or npc == 0 or bool(resp.get("closed", false)) or AwayTown.is_away(lv) or String(resp.get("outcome", "")).begins_with("friends:taken"):
		return resp
	zzt = LoadTrace.zz(zzt, "valley_friends.gd talk_decorate:207")
	var rows := fr.rows(lv, talk.player_slot, npc)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd talk_decorate:208")
	var menu: Array = resp.get("menu", [])
	zzt = LoadTrace.zz(zzt, "valley_friends.gd talk_decorate:209")
	if rows.is_empty() or menu.is_empty() or menu.any(func(r: Dictionary) -> bool: return String(r.get("id", "")).begins_with(MENU)):
		return resp
	zzt = LoadTrace.zz(zzt, "valley_friends.gd talk_decorate:211")
	menu = menu.duplicate()
	zzt = LoadTrace.zz(zzt, "valley_friends.gd talk_decorate:212")
	var at := menu.size()
	zzt = LoadTrace.zz(zzt, "valley_friends.gd talk_decorate:213")
	for i in menu.size():
		var id := String((menu[i] as Dictionary).get("id", ""))
		if id == "farewell" or id.begins_with("attitude:"):
			at = i
			break
	zzt = LoadTrace.zz(zzt, "valley_friends.gd talk_decorate:218")
	for i in rows.size():
		menu.insert(at + i, rows[i])
	zzt = LoadTrace.zz(zzt, "valley_friends.gd talk_decorate:220")
	resp["menu"] = menu
	zzt = LoadTrace.zz(zzt, "valley_friends.gd talk_decorate:221")
	return resp


func rows(lv: Node, slot: int, npc: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var dl := _deeds(lv)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd rows:226")
	var cp := life.party(lv)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd rows:227")
	if dl == null or dl.store == null or cp == null or not cp.has_slot(slot) or not dl.store.persons.has(npc):
		return []
	zzt = LoadTrace.zz(zzt, "valley_friends.gd rows:229")
	var x: Dictionary = (dl.store.extra as Dictionary).get(npc, {})
	zzt = LoadTrace.zz(zzt, "valley_friends.gd rows:230")
	var key := String(x.get("key", ""))
	zzt = LoadTrace.zz(zzt, "valley_friends.gd rows:231")
	var cid := cid_for(lv, key)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd rows:232")
	var met := life.heart.met(cp, slot, cid)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd rows:233")
	if not met.is_empty():
		return life.heart.met_rows(lv, cid).map(func(r: Dictionary) -> Dictionary: return {"id": MENU + String(r["id"]), "label": String(r["text"])})
	zzt = LoadTrace.zz(zzt, "valley_friends.gd rows:235")
	if not (String(x.get("age_band", "adult")) in ["adult", "elder"]) or not (ValleyLivesLife.lives(lv).get("base", {}) as Dictionary).has(key) and key != ValleyMounts.MASTER_KEY:
		return []
	zzt = LoadTrace.zz(zzt, "valley_friends.gd rows:237")
	if away_of(lv).has(key) or not cp.get_companion(slot, cid).is_empty() or String((cp.get_departed(slot).get(cid, {}) as Dictionary).get("status", "")) == "walked_out":
		return []
	zzt = LoadTrace.zz(zzt, "valley_friends.gd rows:239")
	var o := _offer(cp, slot, key, _day(lv))
	zzt = LoadTrace.zz(zzt, "valley_friends.gd rows:240")
	if o.is_empty():
		if int(dl.store.opinion(npc, dl.person_of(slot))) < num("ask", "line_pm"):
			return []
		return [{"id": MENU + "ask", "label": word("words", "ask")}]
	zzt = LoadTrace.zz(zzt, "valley_friends.gd rows:244")
	if not bool(o.get("yes", false)):
		return []
	zzt = LoadTrace.zz(zzt, "valley_friends.gd rows:246")
	var w := int(o.get("wage", 0))
	zzt = LoadTrace.zz(zzt, "valley_friends.gd rows:247")
	return [{"id": MENU + "take", "label": word("words", "take_wage" if w > 0 else "take_free", {"wage": VoiceWords.money(w)})},
		{"id": MENU + "no", "label": word("words", "no")}]


## "res_<key>#<n>": n tells an heir from the keeper before them.
static func cid_for(lv: Node, key: String) -> String:
	var zzt := Time.get_ticks_usec()
	return "%s%s#%d" % [PREFIX, key, int(((ValleyLivesLife.lives(lv).get("posts", {}) as Dictionary).get(key, {}) as Dictionary).get("n", 0))]


func _pick(lv: Node, slot: int, pool: String, lines: Array, npc: int, vars := {}) -> String:
	var zzt := Time.get_ticks_usec()
	return String(life.memory(lv).pick(slot, "friends." + pool, lines, {"speaker": npc, "tags": LineMemory.moment_of(lv)}).get("text", "")).format(vars)


## ValleyTalk._scene_choice's hook: the "friends:" rows.
static func talk_choice(talk: ResidentTalk, choice: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var lv := talk.host_node()
	zzt = LoadTrace.zz(zzt, "valley_friends.gd talk_choice:263")
	var fr := of(lv)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd talk_choice:264")
	var npc := talk.talking
	zzt = LoadTrace.zz(zzt, "valley_friends.gd talk_choice:265")
	if fr == null or npc == 0:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_friends.gd talk_choice:267")
	var slot := talk.player_slot
	zzt = LoadTrace.zz(zzt, "valley_friends.gd talk_choice:268")
	var arg := choice.trim_prefix(MENU)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd talk_choice:269")
	var said := ""
	zzt = LoadTrace.zz(zzt, "valley_friends.gd talk_choice:270")
	var outcome := MENU + arg
	zzt = LoadTrace.zz(zzt, "valley_friends.gd talk_choice:271")
	var closed := false
	zzt = LoadTrace.zz(zzt, "valley_friends.gd talk_choice:272")
	match arg:
		"ask":
			said = fr.ask(lv, slot, npc)
		"no":
			said = fr._pick(lv, slot, "later", doc().get("later", []), npc)
		"take":
			var r := fr.take(lv, slot, npc)
			said = String(r["line"])
			closed = bool(r["ok"])
			outcome = "friends:taken" if closed else "friends:refused"
		_:
			if arg.begins_with("met_"):
				said = fr.life.heart.met_choice(lv, cid_for(lv, talk._resident_key(npc)), arg)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd talk_choice:285")
	var svc := talk._service()
	zzt = LoadTrace.zz(zzt, "valley_friends.gd talk_choice:286")
	var pid := talk._player_person()
	zzt = LoadTrace.zz(zzt, "valley_friends.gd talk_choice:287")
	var c: Dictionary = ResidentTalk.Ctx.build(talk._store(), npc, pid, svc.call(&"memory", pid), svc.call(&"overrides_for", pid))
	zzt = LoadTrace.zz(zzt, "valley_friends.gd talk_choice:288")
	var sess: Dictionary = (svc.get(&"sessions") as Dictionary).get("%d:%d" % [pid, npc], {})
	zzt = LoadTrace.zz(zzt, "valley_friends.gd talk_choice:289")
	if closed:
		(svc.get(&"sessions") as Dictionary).erase("%d:%d" % [pid, npc])
	zzt = LoadTrace.zz(zzt, "valley_friends.gd talk_choice:291")
	return {"npc": npc, "player": pid, "speaker": String(talk._store().call(&"display_name", npc)), "lines": [{"who": npc, "text": said, "kind": "friends"}],
		"menu": [] if closed else svc.call(&"_menu", pid, npc, c, sess), "closed": closed, "outcome": outcome}


## He asks; they answer, and the answer holds for the day. Returns what they say.
func ask(lv: Node, slot: int, npc: int) -> String:
	var zzt := Time.get_ticks_usec()
	var cp := life.party(lv)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd ask:298")
	var f := facts(lv, slot, npc)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd ask:299")
	var key := String(f["key"])
	zzt = LoadTrace.zz(zzt, "valley_friends.gd ask:300")
	var day := _day(lv)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd ask:301")
	var a := answer(f)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd ask:302")
	var h := cp.heart(slot, true)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd ask:303")
	var asked := {}
	zzt = LoadTrace.zz(zzt, "valley_friends.gd ask:304")
	for k: String in (h.get("asked", {}) as Dictionary):      # yesterday's answers are forgotten
		if int((h["asked"][k] as Dictionary).get("day", -1)) == day:
			asked[k] = h["asked"][k]
	zzt = LoadTrace.zz(zzt, "valley_friends.gd ask:307")
	h["asked"] = asked
	zzt = LoadTrace.zz(zzt, "valley_friends.gd ask:308")
	var line := ""
	zzt = LoadTrace.zz(zzt, "valley_friends.gd ask:309")
	if not bool(a["yes"]):
		var why := String(a["reason"])
		var pool: Variant = sec("refuse").get(why, [])
		if why == "keeper":
			pool = sec("keepers").get(key, sec("refuse")["content"])
		elif why == "group":
			pool = (sec("refuse")["group"] as Dictionary)[String(a["group"])]
		line = _pick(lv, slot, "%s.%s" % [why, key if why == "keeper" else String(a["group"])] if why in ["keeper", "group"] else why, pool, npc, {"dead": String(f["dead"]), "what": String(f["crime"])})
	else:
		var minds := minder(lv, key)
		var post := String((sec("people").get(key, {}) as Dictionary).get("post", ""))
		if minds != "":
			post = _pick(lv, slot, "minded", doc().get("minded", []), npc, {"minder": String(TownLives.holder(ValleyLivesLife.lives(lv), minds)["first"])})
		line = _pick(lv, slot, "free" if bool(a["free"]) else "wage", sec("accept")["free" if bool(a["free"]) else "wage"], npc,
			{"days": VoiceWords.count(int(a["days"]), "day"), "wage": VoiceWords.money(int(a["wage"])), "post": post})
		line = line.left(1).to_upper() + line.substr(1)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd ask:325")
	asked[key] = {"day": day, "yes": bool(a["yes"]), "reason": String(a["reason"]), "wage": int(a["wage"]), "days": int(a["days"])}
	zzt = LoadTrace.zz(zzt, "valley_friends.gd ask:326")
	a["key"] = key
	zzt = LoadTrace.zz(zzt, "valley_friends.gd ask:327")
	a["line"] = line
	zzt = LoadTrace.zz(zzt, "valley_friends.gd ask:328")
	answers.append(a)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd ask:329")
	return line


## Which neighbour stands at `key`'s stall meanwhile ("" where the post needs nobody, or nobody is free).
static func minder(lv: Node, key: String) -> String:
	var zzt := Time.get_ticks_usec()
	if not bool((sec("people").get(key, {}) as Dictionary).get("minded", false)):
		return ""
	zzt = LoadTrace.zz(zzt, "valley_friends.gd minder:336")
	return TownLives._stand_in(ValleyLivesLife.lives(lv), key)


# ------------------------------------------------------------------ taken on

## He takes them at their word: the first day's wage in hand, and they come from where they stand. {ok, line}.
func take(lv: Node, slot: int, npc: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var cp := life.party(lv)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd take:344")
	var dl := _deeds(lv)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd take:345")
	var f := facts(lv, slot, npc)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd take:346")
	var key := String(f["key"])
	zzt = LoadTrace.zz(zzt, "valley_friends.gd take:347")
	var o := _offer(cp, slot, key, _day(lv))
	zzt = LoadTrace.zz(zzt, "valley_friends.gd take:348")
	var again := answer(f)                    # what was true this morning may not be now
	zzt = LoadTrace.zz(zzt, "valley_friends.gd take:349")
	if o.is_empty() or not bool(o.get("yes", false)):
		return {"ok": false, "line": ""}
	zzt = LoadTrace.zz(zzt, "valley_friends.gd take:351")
	if not bool(again["yes"]):
		(cp.heart(slot, true)["asked"] as Dictionary).erase(key)
		return {"ok": false, "line": ask(lv, slot, npc)}
	zzt = LoadTrace.zz(zzt, "valley_friends.gd take:354")
	var wage := int(o["wage"])
	zzt = LoadTrace.zz(zzt, "valley_friends.gd take:355")
	var have := life._purse(lv, slot)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd take:356")
	if have < wage:
		return {"ok": false, "line": _pick(lv, slot, "poor", doc().get("poor", []), npc, {"short": VoiceWords.money(wage - have)})}
	zzt = LoadTrace.zz(zzt, "valley_friends.gd take:358")
	var cid := cid_for(lv, key)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd take:359")
	cp.catalog[cid] = catalog_row(lv, npc, cid, f)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd take:360")
	var s := lv.get(&"session") as ValleySession
	zzt = LoadTrace.zz(zzt, "valley_friends.gd take:361")
	life._asking = cid
	zzt = LoadTrace.zz(zzt, "valley_friends.gd take:362")
	var res := s.submit_sim_command(slot, &"recruit_companion", {"companion_id": cid})
	zzt = LoadTrace.zz(zzt, "valley_friends.gd take:363")
	life._asking = ""
	zzt = LoadTrace.zz(zzt, "valley_friends.gd take:364")
	if not bool(res.get("ok", false)):
		return {"ok": false, "line": _pick(lv, slot, "party_full", sec("refuse")["party_full"], npc)}
	zzt = LoadTrace.zz(zzt, "valley_friends.gd take:366")
	life._debit(lv, slot, wage)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd take:367")
	var until := _day(lv) + int(o["days"])
	zzt = LoadTrace.zz(zzt, "valley_friends.gd take:368")
	cp.note_member(slot, cid, "stay", {"key": key, "until": until, "wage": wage, "told": false, "days": int(o["days"])})
	zzt = LoadTrace.zz(zzt, "valley_friends.gd take:369")
	var r := _residents(lv)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd take:370")
	var ag := r.agent(key) if r != null else null
	zzt = LoadTrace.zz(zzt, "valley_friends.gd take:371")
	var at := ag.pos if ag != null else (lv.get(&"player_actor") as Node3D).global_position
	zzt = LoadTrace.zz(zzt, "valley_friends.gd take:372")
	var yaw := ag.yaw if ag != null else 0.0
	zzt = LoadTrace.zz(zzt, "valley_friends.gd take:373")
	_send_off(lv, slot, cid, key)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd take:374")
	var wb := ValleyWarBand.of(lv)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd take:375")
	wb.muster_companions(slot)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd take:376")
	_dress_band(lv, slot, cid)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd take:377")
	wb.spawn_member_at(slot, cid, at, yaw)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd take:378")
	var nm := String(dl.store.display_name(npc))
	zzt = LoadTrace.zz(zzt, "valley_friends.gd take:379")
	life._known[cid] = {"name": nm, "gear": ""}
	zzt = LoadTrace.zz(zzt, "valley_friends.gd take:380")
	if not life._joined.has(slot):
		life._joined[slot] = {}
	zzt = LoadTrace.zz(zzt, "valley_friends.gd take:382")
	(life._joined[slot] as Dictionary)[cid] = life._tick(lv)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd take:383")
	(cp.heart(slot, true)["asked"] as Dictionary).erase(key)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd take:384")
	return {"ok": true, "line": _pick(lv, slot, "went", doc().get("went", []), npc)}


## The town does without them: their day is an empty bed (TownLives.plan), and a neighbour has the stall.
func _send_off(lv: Node, slot: int, cid: String, key: String) -> void:
	var zzt := Time.get_ticks_usec()
	var lives := ValleyLivesLife.lives(lv)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd _send_off:390")
	if lives.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_friends.gd _send_off:392")
	if not lives.has("away"):
		lives["away"] = {}
	zzt = LoadTrace.zz(zzt, "valley_friends.gd _send_off:394")
	(lives["away"] as Dictionary)[key] = {"slot": slot, "cid": cid, "since": _day(lv), "minds": minder(lv, key)}
	zzt = LoadTrace.zz(zzt, "valley_friends.gd _send_off:395")
	lives["rev"] = int(lives["rev"]) + 1
	zzt = LoadTrace.zz(zzt, "valley_friends.gd _send_off:396")
	_flag(lv, key, true)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd _send_off:397")
	var r := _residents(lv)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd _send_off:398")
	var a := r.agent(key) if r != null else null
	zzt = LoadTrace.zz(zzt, "valley_friends.gd _send_off:399")
	if a != null and not planted_no_post:
		r.external_hold.erase(a.eid)          # the talk's hold: they are not there to be held
		r._begin(a, {"zone": "homes", "activity": "asleep"}, true)


## Whether the Person `pid` is out on the road with a player: the night, the bench and their own door ask it.
static func on_road(st: Object, pid: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return st != null and (st.persons as Dictionary).has(pid) and (int(st.persons[pid].flags) & E.P_COMPANION) != 0


static func _flag(lv: Node, key: String, on: bool) -> void:
	var zzt := Time.get_ticks_usec()
	var st: Object = _deeds(lv).store
	zzt = LoadTrace.zz(zzt, "valley_friends.gd _flag:411")
	var pid := int(st.person_by_key(StringName(key)))
	zzt = LoadTrace.zz(zzt, "valley_friends.gd _flag:412")
	if pid != 0:
		var fl := int(st.persons[pid].flags)
		st.persons[pid].flags = (fl | E.P_COMPANION) if on else (fl & ~E.P_COMPANION)       # no levy takes them on the road
		st._touch("persons", pid)


## Their row in the party's catalogue: the Person's own name and traits, a hand's or a guard's weapon, the trade's perk.
func catalog_row(lv: Node, npc: int, cid: String, f: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var dl := _deeds(lv)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd catalog_row:421")
	var key := String(f["key"])
	zzt = LoadTrace.zz(zzt, "valley_friends.gd catalog_row:422")
	var who: Dictionary = sec("people").get(key, {})
	zzt = LoadTrace.zz(zzt, "valley_friends.gd catalog_row:423")
	var group := String(who.get("group", "hand"))
	zzt = LoadTrace.zz(zzt, "valley_friends.gd catalog_row:424")
	var traits := {}
	zzt = LoadTrace.zz(zzt, "valley_friends.gd catalog_row:425")
	for i in AXES.size():
		traits[AXES[i]] = clampi(int((f["traits"] as Array)[i]), -100, 100)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd catalog_row:427")
	var perk: Dictionary = (sec("perks")[group] as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd catalog_row:428")
	perk["desc"] = String(perk["desc"]).format({"first": dl.store.first_name(npc)})
	zzt = LoadTrace.zz(zzt, "valley_friends.gd catalog_row:429")
	var look := {}
	zzt = LoadTrace.zz(zzt, "valley_friends.gd catalog_row:430")
	var r := _residents(lv)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd catalog_row:431")
	var a := r.agent(key) if r != null else null
	zzt = LoadTrace.zz(zzt, "valley_friends.gd catalog_row:432")
	if a != null:
		for k: String in ["person_seed", "lineage_seed", "role", "wealth", "sex", "age_band", "named", "culture"]:
			var v: Variant = r._look_person(a).get(k, null)
			if v is int:
				look[k] = v
			else:
				look[k] = String(v)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd catalog_row:439")
	return {"companion_id": cid, "person_id": npc, "name": String(dl.store.display_name(npc)), "archetype": group, "weapon_family": String(who.get("weapon", "")),
		"quirk": String(sec("quirks")[group]), "initial_approval": clampi(int(f["opinion"]) / 10, num("ask", "start_min"), num("ask", "start_max")), "traits": traits,
		"loyalty_perk": perk, "barks": sec("barks").duplicate(true), "voice": "res_" + group, "look": look, "kit": "guard" if group == "guard" else "town"}


## What makes the band's row of them theirs: the wage (WarBand settles it at dawn) and, for townsfolk, a townsman's kit.
func _dress_band(lv: Node, slot: int, cid: String) -> void:
	var zzt := Time.get_ticks_usec()
	var b := ValleyWarBand.of(lv).band()
	zzt = LoadTrace.zz(zzt, "valley_friends.gd _dress_band:447")
	var m := b.member(slot, cid) if b != null else {}
	zzt = LoadTrace.zz(zzt, "valley_friends.gd _dress_band:448")
	var stay := _stay(life.party(lv), slot, cid)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd _dress_band:449")
	if m.is_empty() or stay.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_friends.gd _dress_band:451")
	m["wage_cp"] = int(stay["wage"])
	zzt = LoadTrace.zz(zzt, "valley_friends.gd _dress_band:452")
	m["owed_cp"] = int(m.get("owed_cp", 0))
	zzt = LoadTrace.zz(zzt, "valley_friends.gd _dress_band:453")
	m["unpaid_days"] = int(m.get("unpaid_days", 0))
	zzt = LoadTrace.zz(zzt, "valley_friends.gd _dress_band:454")
	if int(b.state(slot).get("wage_day", -1)) < 0:
		b.state(slot)["wage_day"] = _day(lv)


static func _stay(cp: CompanionParty, slot: int, cid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return cp.get_companion(slot, cid).get("stay", {}) if cp != null else {}


## How one of the band's own looks, from the party's catalogue ({} for anybody but a resident).
static func look_in(cp: CompanionParty, cid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if cp == null or not is_resident(cid):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_friends.gd look_in:466")
	var out := {}
	zzt = LoadTrace.zz(zzt, "valley_friends.gd look_in:467")
	var lk: Dictionary = (cp.catalog.get(cid, {}) as Dictionary).get("look", {})
	zzt = LoadTrace.zz(zzt, "valley_friends.gd look_in:468")
	for k: String in lk:
		if k.ends_with("_seed"):
			out[k] = int(lk[k])
		elif k == "named":
			out[k] = String(lk[k])
		else:
			out[k] = StringName(String(lk[k]))
	zzt = LoadTrace.zz(zzt, "valley_friends.gd look_in:475")
	return out


# ------------------------------------------------------------------ on the card

## Their terms as the card shows them ("" for anybody but a resident).
func terms_words(lv: Node, slot: int, cid: String) -> String:
	var zzt := Time.get_ticks_usec()
	var stay := _stay(life.party(lv), slot, cid)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd terms_words:483")
	if stay.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "valley_friends.gd terms_words:485")
	var n := int(stay["until"]) - _day(lv)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd terms_words:486")
	var left := word("words", "left_last") if n <= 1 else word("words", "left", {"days": VoiceWords.count(n, "day")})
	zzt = LoadTrace.zz(zzt, "valley_friends.gd terms_words:487")
	return word("words", "terms_wage" if int(stay["wage"]) > 0 else "terms_free", {"wage": VoiceWords.money(int(stay["wage"])), "left": left})


## "Ask them to stay on": open on the last day, when nothing stands between them. {} while it is not the hour for it.
func stay_choice(lv: Node, slot: int, cid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var cp := life.party(lv)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd stay_choice:493")
	var stay := _stay(cp, slot, cid)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd stay_choice:494")
	if stay.is_empty() or int(stay["until"]) - _day(lv) > 1:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_friends.gd stay_choice:496")
	var m := cp.get_companion(slot, cid)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd stay_choice:497")
	var first := String(_deeds(lv).store.first_name(int(m["person_id"])))
	zzt = LoadTrace.zz(zzt, "valley_friends.gd stay_choice:498")
	var ok := int(m["approval"]) >= num("ask", "start_min")
	zzt = LoadTrace.zz(zzt, "valley_friends.gd stay_choice:499")
	return {"id": "stay", "text": word("words", "stay", {"first": first}), "enabled": ok,
		"hint": word("words", "stay_hint_wage" if int(stay["wage"]) > 0 else "stay_hint_free", {"wage": VoiceWords.money(int(stay["wage"])), "days": VoiceWords.count(int(stay["days"]), "day")}) if ok
			else String((life.doc["strained_toast"] as String) % String(m["name"]))}


func stay_on(lv: Node, slot: int, cid: String) -> void:
	var zzt := Time.get_ticks_usec()
	var cp := life.party(lv)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd stay_on:506")
	var stay := _stay(cp, slot, cid).duplicate()
	zzt = LoadTrace.zz(zzt, "valley_friends.gd stay_on:507")
	stay["until"] = _day(lv) + int(stay["days"])
	zzt = LoadTrace.zz(zzt, "valley_friends.gd stay_on:508")
	stay["told"] = false
	zzt = LoadTrace.zz(zzt, "valley_friends.gd stay_on:509")
	cp.note_member(slot, cid, "stay", stay)


# ------------------------------------------------------------------ home again

## Every frame's look (twice a second): who has served their days goes home; whoever is out of the party is out of the
## road too; and the band is bound for those who leave it unpaid or dead.
func tick(lv: Node, cp: CompanionParty, slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	_bind_band(lv)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd tick:518")
	var day := _day(lv)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd tick:519")
	for m: Dictionary in cp.get_party(slot):
		var stay: Dictionary = m.get("stay", {})
		if stay.is_empty():
			continue
		var cid := String(m["companion_id"])
		if int(stay["wage"]) > 0 and not ValleyWarBand.of(lv).band().member(slot, cid).has("wage_cp"):
			_dress_band(lv, slot, cid)
		if day >= int(stay["until"]):
			_go(lv, cp, slot, cid, "served")
		elif day == int(stay["until"]) - 1 and not bool(stay["told"]):
			stay["told"] = true
			cp.note_member(slot, cid, "stay", stay)
			life._say(lv, slot, "", String(m["name"]), "last_day", word("words", "last_day", {"name": String(m["name"])}), null)
		elif bool(m.get("wounded", false)):
			life._say(lv, slot, "", String(m["name"]), "home", word("words", "wounded_home", {"name": String(m["name"])}), null)
			_go(lv, cp, slot, cid, "wounded")
		elif not away_of(lv).has(String(stay["key"])):
			_send_off(lv, slot, cid, String(stay["key"]))      # a journey saved before the town knew
	zzt = LoadTrace.zz(zzt, "valley_friends.gd tick:537")
	for key: String in away_of(lv).keys():
		var a: Dictionary = away_of(lv)[key]
		if int(a["slot"]) == slot and cp.get_companion(slot, String(a["cid"])).is_empty():
			_came_home(lv, cp, slot, key, String(a["cid"]))


func _go(lv: Node, cp: CompanionParty, slot: int, cid: String, why: String) -> void:
	var zzt := Time.get_ticks_usec()
	cp.dismiss_companion(slot, cid, why)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd _go:545")
	life._reconcile_departures(lv, cp, slot)


## They are home (or dead): the bed and the stall are theirs again, and they remember how it ended.
func _came_home(lv: Node, cp: CompanionParty, slot: int, key: String, cid: String) -> void:
	var zzt := Time.get_ticks_usec()
	var dl := _deeds(lv)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd _came_home:551")
	var lives := ValleyLivesLife.lives(lv)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd _came_home:552")
	(lives["away"] as Dictionary).erase(key)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd _came_home:553")
	lives["rev"] = int(lives["rev"]) + 1
	zzt = LoadTrace.zz(zzt, "valley_friends.gd _came_home:554")
	_flag(lv, key, false)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd _came_home:555")
	var d: Dictionary = cp.get_departed(slot).get(cid, {})
	zzt = LoadTrace.zz(zzt, "valley_friends.gd _came_home:556")
	var nm := String(d.get("name", ""))
	zzt = LoadTrace.zz(zzt, "valley_friends.gd _came_home:557")
	var pid := int(dl.store.person_by_key(StringName(key)))
	zzt = LoadTrace.zz(zzt, "valley_friends.gd _came_home:558")
	if String(d.get("status", "")) == "dead":
		if pid != 0:
			dl.store.persons[pid].flags = int(dl.store.persons[pid].flags) & ~E.P_ALIVE        # TownLives buries them and finds the heir
			dl.store._touch("persons", pid)
		life._say(lv, slot, "", nm, "home", word("words", "gone_too", {"name": nm}), null)
		return
	zzt = LoadTrace.zz(zzt, "valley_friends.gd _came_home:564")
	var why := String(d.get("reason", ""))
	zzt = LoadTrace.zz(zzt, "valley_friends.gd _came_home:565")
	if pid != 0:
		var move := num("ask", "home_opinion_pm") if why == "served" else (num("ask", "unpaid_opinion_pm") if why in ["unpaid"] or String(d.get("status", "")) == "walked_out" else 0)
		if move != 0:
			dl.store.nudge_rel(pid, dl.person_of(slot), move, 5)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd _came_home:569")
	if nm != "" and String(d.get("status", "")) == "dismissed":
		life._say(lv, slot, "", nm, "home", word("words", "unpaid" if why == "unpaid" else "home_toast", {"name": nm}), null)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd _came_home:571")
	var r := _residents(lv)
	zzt = LoadTrace.zz(zzt, "valley_friends.gd _came_home:572")
	var a := r.agent(key) if r != null else null
	zzt = LoadTrace.zz(zzt, "valley_friends.gd _came_home:573")
	if a != null:
		a.zone = ""                            # the day's own work is asked for again, and they set out from their door
		a.activity = ""


func _bind_band(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var b := ValleyWarBand.of(lv).band()
	zzt = LoadTrace.zz(zzt, "valley_friends.gd _bind_band:580")
	if b == null or b.get_instance_id() == _band_id:
		return
	zzt = LoadTrace.zz(zzt, "valley_friends.gd _bind_band:582")
	_band_id = b.get_instance_id()
	zzt = LoadTrace.zz(zzt, "valley_friends.gd _bind_band:583")
	b.member_left.connect(_on_member_left)


## The band let one of them go unpaid (WarBand.settle_days): they are out of the party too, and home.
func _on_member_left(slot: int, m: Dictionary, why: String) -> void:
	var zzt := Time.get_ticks_usec()
	var cid := String(m.get("companion_id", ""))
	zzt = LoadTrace.zz(zzt, "valley_friends.gd _on_member_left:589")
	if why != "deserted" or not is_resident(cid) or life == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_friends.gd _on_member_left:591")
	var cp := life.party(life._lv) if is_instance_valid(life._lv) else null
	zzt = LoadTrace.zz(zzt, "valley_friends.gd _on_member_left:592")
	if cp != null:
		cp.dismiss_companion(slot, cid, "unpaid")
