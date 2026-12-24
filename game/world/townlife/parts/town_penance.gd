class_name TownPenance
extends RefCounted
## Cloud CT part "penance" (row A48, "confession clears infamy"): in a temple one confesses what the town's book holds against
## him, and the priest names three ways to begin: coin for the bread line, an afternoon on the temple's steps, or going to
## somebody he wronged and saying so. Each takes a little off his bad name, by ValleyLaw.atone (cloud X: the book's one
## owner, its bound and its week); a charge, a bounty and a sentence are never touched. Words and numbers: `towns/penance.json`.
## The rows are not there at all in a tree whose law knows no atone.
##
## Per player slot: TownLifeLog.part(slot, "penance"): {who (resident key), name, day} while a word is owed, else empty.
## Whom he wronged is read from the town's own book of deeds (PersonStore.events). No draws. MULTIPLAYER_READY.

const _ThemeData = preload("res://themes/theme_data.gd")
const E := preload("res://people/people_enums.gd")
const SUB := "towns/penance.json"
const PART := "penance"
const PREFIX := "penance:"

static var _doc: Dictionary = {}


static func doc() -> Dictionary:
	if _doc.is_empty():
		var v: Variant = _ThemeData.load_json(SUB)
		_doc = v if v is Dictionary else {}
	return _doc


static func word(key: String, v: Dictionary = {}) -> String:
	return TownModel.fill(String((doc().get("words", {}) as Dictionary).get(key, "")), v)


## What a name of `infamy` (0..1) is called in town.
static func weight(infamy: float) -> String:
	var i := 0
	for c: Variant in doc().get("cuts", []):
		i += int(infamy >= float(c))
	var w: Array = doc().get("weight", [""])
	return String(w[mini(i, w.size() - 1)])


## What the bread line is worth to a name of `infamy`.
static func alms_price(infamy: float) -> int:
	var c: Dictionary = doc()["alms"]
	return int(c["base"]) + roundi(float(c["per_full"]) * clampf(infamy, 0.0, 1.0))


# ------------------------------------------------------------------ the record and whom he wronged

static func _law(lv: Node) -> Object:
	var s: Object = lv.get(&"session") if lv != null else null
	var l: Object = ValleyLaw.of(s) if s != null else null
	return l if l != null and l.has_method(&"atone") and l.has_method(&"atone_state") else null


## The word still owed: {who, name, day}, {} when none is (or its days have gone by).
static func owed(lv: Node) -> Dictionary:
	var parts: Dictionary = TownLifeLog.of(lv.get(&"session")).slot(TownLife._slot(lv))["parts"]
	var r: Dictionary = parts.get(PART, {}) as Dictionary
	if String(r.get("who", "")) == "" or TownLife.today(lv) - int(r.get("day", 0)) > int(doc().get("lapse_days", 7)):
		return {}
	return r


## The last person of this town he did harm to, by the town's own book, who is here to be spoken to: {key, name}, or {}.
static func wronged(lv: Node) -> Dictionary:
	var ai: Variant = lv.get(&"ai_director")
	var people: Object = (ai as Object).get(&"residents") if ai is Object and is_instance_valid(ai) else null
	var d: ValleyDeeds = lv.get(&"session").get(&"deeds") as ValleyDeeds
	if people == null or d == null or d.store == null:
		return {}
	var gone: Dictionary = {}
	var rw: Variant = lv.get(&"session").get(&"realm_watch")
	if rw is Object and rw != null:
		gone = (rw as Object).get(&"absent_keys") as Dictionary
	var by_id := {}
	for key: String in (people.get(&"by_key") as Dictionary):
		var id := d.person_by_key(key)
		if id != 0 and not gone.has(key) and int(d.store.persons.get(id, {}).get("health", 255)) > 0:
			by_id[id] = {"key": key, "name": String((people.call(&"agent", key) as Object).get(&"speaker"))}
	return last_victim(d.store.events, d.person_of(TownLife._slot(lv)), by_id)


## Pure: of `events`, the newest harm done by `me` to somebody of `here` ({person id: row}); {} without one.
static func last_victim(events: Dictionary, me: int, here: Dictionary) -> Dictionary:
	var ids := events.keys()
	ids.sort()
	ids.reverse()
	for id: Variant in ids:
		var ev: Dictionary = events[id]
		var dk := int(ev.get("deed_kind", 0))
		if dk <= 0 or dk >= E.DEED_KINDS.size() or not DeedJudge.is_harmful(E.DEED_KINDS[dk]):
			continue
		var acts: Array = ev.get("actors", [])
		if not acts.any(func(a: Array) -> bool: return int(a[0]) == me and int(a[1]) == E.R_AGENT):
			continue
		for a: Array in acts:
			if int(a[1]) != E.R_AGENT and int(a[1]) != E.R_WITNESS and here.has(int(a[0])):
				return here[int(a[0])]
	return {}


## Why nobody hears him now, in words; "" when he is heard.
static func refusal(lv: Node, st: Dictionary) -> String:
	var o := owed(lv)
	match String(st.get("why", "")):
		"early":
			return word("early", {"days": VoiceWords.count(int(st.get("days", 1)), "day")})
		"":
			return word("owed", {"who": String(o["name"])}) if not o.is_empty() else ""
	return word(String(st["why"]))


# ------------------------------------------------------------------ the temple's card (TownLife asks its parts)

func extra_choices(_tl: Object, lv: Node, biz: Dictionary, st: Dictionary) -> Array:
	if not (String(biz.get("kind", "")) in (doc().get("at", []) as Array)) or (_tl as TownLife).banned(st) or not (_tl as TownLife).is_open_now(lv, biz):
		return []
	var law := _law(lv)
	var a: Dictionary = law.call(&"atone_state", TownLife._slot(lv)) as Dictionary if law != null else {"why": "nobody"}
	if String(a.get("why", "")) in ["nobody", "clean"]:      # an honest man's card stays as short as it was
		return []
	var no := refusal(lv, a)
	return [{"id": PREFIX + "confess", "text": word("row", {"keeper": String(biz["keeper"])}), "enabled": no == "", "hint": no if no != "" else word("row_hint")}]


func choose(tl: Object, lv: Node, biz: Dictionary, id: String) -> Dictionary:
	var t := tl as TownLife
	var slot := TownLife._slot(lv)
	var law := _law(lv)
	var a: Dictionary = law.call(&"atone_state", slot) as Dictionary if law != null else {"why": "nobody"}
	if law == null or refusal(lv, a) != "" or not t.is_open_now(lv, biz):
		t.present_main(lv, "")
		return {"ok": false, "text": refusal(lv, a) if law != null else ""}
	var inf := float(a.get("left", 0.0))
	var who := wronged(lv)
	var price := alms_price(inf)
	match id.trim_prefix(PREFIX):
		"confess":
			_page(t, lv, biz, inf, who, price)
			return {"ok": true, "text": ""}
		"alms":
			if TownLife.money_of(lv.get(&"session"), slot) < price:
				return {"ok": false, "text": ""}
			t.pay(lv, -price)
			var bst := t.state_of(lv, biz)
			bst["till"] = int(bst.get("till", 0)) + price
			TownLifeLog.of(lv.get(&"session")).set_biz(slot, String(biz["bid"]), bst)
			return _done(t, lv, word("alms_done"), float((doc()["alms"] as Dictionary)["share"]))
		"work":
			var w: Dictionary = doc()["work"]
			t._pass_time(lv, int(w["minutes"]))
			t.apply_effects(lv, biz, {}, [{"tire": float(w["tire"])}])
			return _done(t, lv, word("work_done"), float(w["share"]))
		"word":
			if who.is_empty():
				return {"ok": false, "text": ""}
			TownLifeLog.of(lv.get(&"session")).slot(slot)["parts"][PART] = {"who": String(who["key"]), "name": String(who["name"]), "day": TownLife.today(lv)}
			t._toast(lv, word("word_toast", {"who": String(who["name"])}))
			t.present_main(lv, word("word_set"))
			return {"ok": true, "text": word("word_set")}
	return {"ok": false, "text": ""}


func _page(t: TownLife, lv: Node, biz: Dictionary, inf: float, who: Dictionary, price: int) -> void:
	var money := String(TownCatalog.top().get("money_word", ""))
	var able := TownLife.money_of(lv.get(&"session"), TownLife._slot(lv)) >= price
	var rows: Array = []
	if not who.is_empty():
		rows.append({"id": PREFIX + "word", "text": word("word", {"who": who["name"]}), "enabled": true, "hint": word("word_hint", {"who": who["name"]})})
	rows.append({"id": PREFIX + "work", "text": word("work"), "enabled": true, "hint": word("work_hint")})
	rows.append({"id": PREFIX + "alms", "text": word("alms", {"price": price, "money": money}), "enabled": able,
		"hint": word("alms_hint") if able else TownModel.fill(TownCatalog.word("short"), {"price": price, "money": money})})
	rows.append({"id": "back", "text": TownCatalog.word("back"), "enabled": true, "hint": ""})
	t.show_page(lv, PART, {"title": word("title"), "subtitle": String(biz["keeper"]), "body": word("body", {"keeper": String(biz["keeper"])}),
		"facts": [{"k": word("fact_weight"), "v": weight(inf)}], "choices": rows, "show_hints": true})


## The penance is done: what the book says of it, on the card.
func _done(t: TownLife, lv: Node, said: String, share: float) -> Dictionary:
	var r := _law(lv).call(&"atone", TownLife._slot(lv), share) as Dictionary
	var text := said + " " + _after(r)
	t.present_main(lv, text)
	return {"ok": bool(r.get("ok", false)), "text": text, "lowered": float(r.get("lowered", 0.0))}


static func _after(r: Dictionary) -> String:
	if not bool(r.get("ok", false)):
		return word("unheard") if String(r.get("why", "")) in ["open", "serving"] else ""
	return word("cleared") if float(r.get("left", 0.0)) <= 0.0 else word("lowered", {"weight": weight(float(r["left"]))})


# ------------------------------------------------------------------ the word to the one he wronged, in their own talk

func decorate_talk(_tl: Object, lv: Node, out: Dictionary, key: String) -> Dictionary:
	var o := owed(lv)
	if o.is_empty() or key != String(o["who"]) or _law(lv) == null:
		return out
	out["menu"] = [{"id": PREFIX + "say", "label": word("say")}] + (out.get("menu", []) as Array)
	return out


## What the one he wronged answers: [lines, outcome]. Somebody who thinks very ill of him gives him little for it.
func answer(tl: Object, lv: Node, _choice: String) -> Array:
	var o := owed(lv)
	var d: ValleyDeeds = lv.get(&"session").get(&"deeds") as ValleyDeeds
	if o.is_empty() or d == null or _law(lv) == null:
		return [[], ""]
	var w: Dictionary = doc()["word"]
	var slot := TownLife._slot(lv)
	var them := d.person_by_key(String(o["who"]))
	var me := d.person_of(slot)
	var cold := int(d.store.opinion(them, me)) < int(w["cold_below"])
	(TownLifeLog.of(lv.get(&"session")).slot(slot)["parts"] as Dictionary).erase(PART)
	d.store.nudge_rel(them, me, int(w["regard"]))
	var r := _law(lv).call(&"atone", slot, float(w["share_cold" if cold else "share"])) as Dictionary
	(tl as TownLife)._toast(lv, _after(r))
	var says: Array = (doc()["words"] as Dictionary)["cold" if cold else "warm"]
	return [[String(says[posmod(them, says.size())])], "penance_cold" if cold else "penance_warm"]
