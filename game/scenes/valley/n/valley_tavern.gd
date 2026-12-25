class_name ValleyTavern
extends RefCounted
## Lane N, the evenings at the Flagon (ledger A107 and A108; docs/cloud/n/reach/tavern.md). Rules and words that
## ValleyFamily's dice table and performer's barrel read; every function is static and takes the family node.
##   the house     its share of a win grows with the keeper's greed (`table.house`), and the card says it
##   sleight       the player may cheat: turn one of his dice, or look at the next card. One look a round decides
##                 whether anyone sees it: folk near the table, the stake, how often tonight, his roguery. Caught, the
##                 stake is gone, the table is closed to him for some days and those who saw it tell it on (a Lie deed)
##   cards         one-and-twenty against the house (FamilyHeirPetsSim.play_cards)
##   ballads       three subjects a night out of the town's own matters (ValleyFamily's stage): each pays and pleases
##                 differently, and a song about his own deed carries word of it to those who had not heard
## Saved: `sleight` on the rounds and `subject` on the performances of the family's saved ledgers; nothing of its own.
## Data and words: `table` and `stage` of data/ai/valley_family.json. Deterministic (RealmRng, STREAM_PLR_GAMBLE).

const OPPONENT := 101
const GUARDISH := [&"role.guard", &"role.noble", &"role.priest"]

## Planted faults for the tests.
static var planted_never_caught := false      ## nobody ever sees a turned die
static var planted_deaf_town := false         ## every song pleases everybody alike


# ------------------------------------------------------------------ the house

static func _greed(vf: ValleyFamily) -> int:
	var zzt := Time.get_ticks_usec()
	if not vf._there.is_empty():
		return ValleyTownHouse.greed(vf.host, vf._there)
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd _greed:28")
	var store: Object = vf._store()
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd _greed:29")
	if store == null:
		return 0
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd _greed:31")
	var id := int(store.call(&"person_by_key", StringName(String(ValleyFamily.sec("table").get("keeper", "")))))
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd _greed:32")
	return ValleyFamily.E.pole(vf._traits(id), &"greedy") if id != 0 else 0


## The house's share of a win (per mille), by the keeper's greed.
static func house_cut_pm(vf: ValleyFamily) -> int:
	var zzt := Time.get_ticks_usec()
	var h: Dictionary = ValleyFamily.sec("table").get("house", {})
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd house_cut_pm:38")
	return clampi(int(h.get("cut_pm", 50)) + _greed(vf) * int(h.get("per_greed_pm", 1)), 0, int(h.get("max_pm", 120)))


static func house_line(vf: ValleyFamily) -> String:
	var zzt := Time.get_ticks_usec()
	var pm := house_cut_pm(vf)
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd house_line:43")
	return ValleyFamily.word("house_none") if pm < 10 else ValleyFamily.word("house_cut") % int(round(pm / 10.0))


# ------------------------------------------------------------------ cheating

static func _sl() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return ValleyFamily.sec("table").get("sleight", {})


## The day the table is open to `slot` again after he was caught, or -1 (read from the saved rounds).
static func closed_until(vf: ValleyFamily, slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var till := -1
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd closed_until:55")
	for r_v: Variant in (vf.state(slot).get("gambling_ledger", []) as Array):
		var r := r_v as Dictionary
		if String(r.get("sleight", "")) == "caught" and int(r.get("town", 0)) == vf.town_id():
			till = maxi(till, int(r.get("round_id", 0)) / 1000 + int(_sl().get("closed_days", 4)))
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd closed_until:59")
	return till if till > vf.day() else -1


static func tries_tonight(vf: ValleyFamily, slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var n := 0
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd tries_tonight:64")
	for r_v: Variant in (vf.state(slot).get("gambling_ledger", []) as Array):
		var r := r_v as Dictionary
		if int(r.get("round_id", 0)) / 1000 == vf.day() and String(r.get("sleight", "")) != "":
			n += 1
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd tries_tonight:68")
	return n


## Folk who could see the table now.
static func eyes(vf: ValleyFamily) -> int:
	var zzt := Time.get_ticks_usec()
	return mini(vf.folk(vf.table_at(), float(_sl().get("eyes_m", 10.0))).size(), int(_sl().get("eyes_max", 6)))


## The chance somebody sees it (0..1).
static func seen_chance(vf: ValleyFamily, slot: int) -> float:
	var zzt := Time.get_ticks_usec()
	var s := _sl()
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd seen_chance:79")
	var c := float(s.get("base", 0.2)) + float(s.get("per_eye", 0.04)) * eyes(vf) + float(s.get("per_try", 0.08)) * tries_tonight(vf, slot) \
		+ float(s.get("per_stake_cp", 0.004)) * vf.stake_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd seen_chance:81")
	var ss := vf._session()
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd seen_chance:82")
	var bk: SkillBook = ss.game_session.get_subsystem(SkillBook.SUB_NAME) as SkillBook if ss != null and ss.game_session != null else null
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd seen_chance:83")
	if bk != null and bk.has_slot(slot):
		c -= float(s.get("per_roguery", 0.004)) * bk.level(slot, "roguery")
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd seen_chance:85")
	return clampf(c, float(s.get("min", 0.05)), float(s.get("max", 0.9)))


static func risk_words(vf: ValleyFamily, slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	var c := seen_chance(vf, slot)
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd risk_words:90")
	return ValleyFamily.word("risk_low" if c < 0.22 else ("risk_some" if c < 0.45 else "risk_high"))


## "" when he plays straight, else "unseen" | "caught" for round `round_id`.
static func try_sleight(vf: ValleyFamily, slot: int, round_id: int) -> String:
	var zzt := Time.get_ticks_usec()
	if not vf.sleight_on(slot):
		return ""
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd try_sleight:97")
	if planted_never_caught:
		return "unseen"
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd try_sleight:99")
	var roll := RealmRng.draw_f01(vf._seed(), RealmRng.hash_string("sleight:%d" % slot), RealmRng.STREAM_PLR_GAMBLE, round_id, 0)
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd try_sleight:100")
	return "caught" if roll < seen_chance(vf, slot) else "unseen"


## What follows a cheat seen: those who saw it know a cheat, and tell it (a Lie before witnesses, no crime).
static func on_caught(vf: ValleyFamily, slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	if not vf._there.is_empty():      # a country town: its own word of him, and the keeper's, get worse
		ValleyTownHouse.fame(vf.host, slot, vf._there, int(ValleyTownHouse.doc().get("fame_cheat", -4)))
		ValleyTownHouse.keeper_minds(vf.host, vf._there, int(ValleyTownHouse.doc().get("keeper_cheat", -15)))
		return
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd on_caught:109")
	var s := vf._session()
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd on_caught:110")
	if s == null or s.deeds == null or vf.host == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd on_caught:112")
	var dp: Variant = vf.host.call(&"_deeds_presenter") if vf.host.has_method(&"_deeds_presenter") else null
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd on_caught:113")
	var obs: Array = (dp as ValleyDeedsPresenter).observers() if dp is ValleyDeedsPresenter else []
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd on_caught:114")
	s.deeds.record(slot, &"Lie", {"pos": vf.table_pos, "observers": obs, "subkind": "dice",
		"victim_key": String(ValleyFamily.sec("table").get("keeper", "")), "magnitude": float(_sl().get("magnitude", 1.0))})


# ------------------------------------------------------------------ one-and-twenty

static func cards_text(cards: Array) -> String:
	var zzt := Time.get_ticks_usec()
	var out := PackedStringArray()
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd cards_text:122")
	for c: Variant in cards:
		out.append(str(int(c)))
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd cards_text:124")
	return ", ".join(out)


## The card's body while a hand is on the table.
static func hand_body(vf: ValleyFamily, slot: int, hand: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var fam := vf._family()
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd hand_body:130")
	var mine := fam.hand_of(slot, OPPONENT, int(hand["round_id"]), "player", int(hand["draws"]))
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd hand_body:131")
	var out := ValleyFamily.word("hand") % [cards_text(mine), FamilyHeirPetsSim.hand_total(mine),
		fam.card_of(slot, OPPONENT, int(hand["round_id"]), "house", 0)]
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd hand_body:133")
	if String(hand.get("sleight", "")) == "unseen":
		out += "\n" + ValleyFamily.word("hand_peek") % fam.card_of(slot, OPPONENT, int(hand["round_id"]), "player", int(hand["draws"]))
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd hand_body:135")
	return out


# ------------------------------------------------------------------ ballads

static func _names(vf: ValleyFamily) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var store: Object = vf._store()
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd _names:142")
	return (store.get(&"town_names") as Dictionary) if store != null else {}


static func _town_mood(vf: ValleyFamily) -> int:
	var zzt := Time.get_ticks_usec()
	var store: Object = vf._store()
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd _town_mood:147")
	return int(store.get(&"town_pressure")) if store != null else 0


## The newest deed of the player's the town would hear sung: {event, title} or {}.
static func own_deed(vf: ValleyFamily, slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := vf._session()
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd own_deed:153")
	if s == null or s.deeds == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd own_deed:155")
	var titles: Dictionary = ValleyFamily.sec("stage").get("own_deeds", {})
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd own_deed:156")
	var recs: Array = s.deeds.log
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd own_deed:157")
	for i in range(recs.size() - 1, -1, -1):
		var r := recs[i] as Dictionary
		if int(r.get("slot", -1)) != slot or not bool(r.get("identified", true)):
			continue
		for k: String in [String(r.get("subkind", "")), String(r.get("chronicle", "")), String(r.get("kind", ""))]:
			if k != "" and titles.has(k):
				return {"event": int(r.get("event", 0)), "title": String(titles[k])}
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd own_deed:164")
	return {}


## Tonight's three subjects: [{id, title, hint, factor}]. The old song is always there; one about the ruler (praise or
## mockery, turn about by the night); one about the town's own matter, or his own deed when he has one worth a song and
## the night is his (turn about when both are there).
static func subjects(vf: ValleyFamily, slot: int, night: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var sg: Dictionary = ValleyFamily.sec("stage")
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd subjects:172")
	var sub: Dictionary = sg.get("subjects", {})
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd subjects:173")
	var there := ValleyTownHouse.matters(vf.host, vf._there) if not vf._there.is_empty() else {}      # that town, its ruler and its troubles
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd subjects:174")
	var nm: Dictionary = there.get("names", _names(vf))
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd subjects:175")
	var mood := int(there["mood"]) if not there.is_empty() else _town_mood(vf)
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd subjects:176")
	var out: Array = [_subject(sub, "old", {}, mood)]
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd subjects:177")
	if String(nm.get("ruler", "")) != "":
		out.append(_subject(sub, "praise" if posmod(night, 2) == 0 else "mock", nm, mood))
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd subjects:179")
	var store: Object = vf._store()
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd subjects:180")
	var topic := ""
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd subjects:181")
	if store != null:
		for r: Variant in (there["reasons"] if not there.is_empty() else store.get(&"town_reasons")) as Array:
			if (sg.get("town_songs", {}) as Dictionary).has(String(r)) and (String(r) != "war" or String(nm.get("enemy", "")) != ""):
				topic = String(r)
				break
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd subjects:186")
	var own := own_deed(vf, slot)
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd subjects:187")
	if not own.is_empty() and (topic == "" or posmod(night, 3) != 0):
		var o := _subject(sub, "own", nm, mood)
		o["title"] = String(own["title"]).format(_names(vf))      # his deeds were done at home
		o["event"] = int(own["event"])
		out.append(o)
	elif topic != "":
		var t := _subject(sub, "town", nm, mood)
		t["title"] = String((sg["town_songs"] as Dictionary)[topic]).format(nm)
		out.append(t)
	else:
		out.append(_subject(sub, "founding", nm, mood))
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd subjects:198")
	return out


static func _subject(sub: Dictionary, id: String, nm: Dictionary, mood: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var d: Dictionary = sub.get(id, {})
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd _subject:203")
	var hard := mood < int(ValleyFamily.sec("stage").get("hard_mood", -10))
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd _subject:204")
	return {"id": id, "title": String(d.get("title", id)).format(nm), "hint": String(d.get("hint_hard" if hard and d.has("hint_hard") else "hint", "")),
		"factor": float(d.get("pay_hard" if hard else "pay", 1.0)), "hard": hard}


static func subject_of(vf: ValleyFamily, slot: int, night: int, id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for s_v: Variant in subjects(vf, slot, night):
		if String((s_v as Dictionary)["id"]) == id:
			return s_v
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd subject_of:212")
	return {}


## Whether he sang this subject within `stage.stale_nights` nights: a song heard yesterday moves nobody.
static func stale(vf: ValleyFamily, slot: int, night: int, id: String) -> bool:
	var zzt := Time.get_ticks_usec()
	for p_v: Variant in (vf.state(slot).get("performances", []) as Array):
		var p := p_v as Dictionary
		if String(p.get("subject", "")) == id and int(p.get("town", 0)) == vf.town_id() and night - int(p.get("night", -999999)) <= int(ValleyFamily.sec("stage").get("stale_nights", 2)):
			return true
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd stale:221")
	return false


## The crowd answers the subject: each listener's opinion of the singer moves by what was sung and who they are, and a
## song about his own deed tells it to who had not heard. Returns {"liked", "soured", "told"}.
static func crowd_answers(vf: ValleyFamily, slot: int, subject: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var res := {"liked": 0, "soured": 0, "told": 0}
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd crowd_answers:228")
	if not vf._there.is_empty():
		return _strangers_answer(vf, slot, subject, res)
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd crowd_answers:230")
	var r := vf._residents()
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd crowd_answers:231")
	var s := vf._session()
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd crowd_answers:232")
	var pid := vf._player_person(slot)
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd crowd_answers:233")
	if r == null or s == null or s.deeds == null or pid == 0:
		return res
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd crowd_answers:235")
	var store: Object = vf._store()
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd crowd_answers:236")
	var d: Dictionary = (ValleyFamily.sec("stage").get("subjects", {}) as Dictionary).get(String(subject["id"]), {})
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd crowd_answers:237")
	var hard := bool(subject.get("hard", false))
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd crowd_answers:238")
	var folk := int(d.get("folk_hard" if hard and d.has("folk_hard") else "folk", 0))
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd crowd_answers:239")
	var court := int(d.get("court", folk))
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd crowd_answers:240")
	for a: ValleyResidents.Agent in r.agents:
		if a.pos.distance_to(vf.stage_pos) > float(ValleyFamily.sec("stage").get("crowd_m", 20.0)) \
				or not (a.phase == ValleyResidents.PH_AT or a.phase == ValleyResidents.PH_WALK):
			continue
		var id := s.deeds.person_by_key(a.key)
		if id == 0:
			continue
		var by := folk
		if StringName(String((store.call(&"person", id) as Dictionary).get("role", ""))) in GUARDISH and not planted_deaf_town:
			by = court
		if String(subject["id"]) == "own" and int(store.call(&"opinion", id, pid)) < 0:
			by = -absi(folk) / 2          # nobody likes to hear a man they dislike sing his own praise
		if by != 0:
			store.call(&"nudge_rel", id, pid, by, 3, 0)
			res["liked" if by > 0 else "soured"] += 1
		var ev := int(subject.get("event", 0))
		if ev != 0 and (store.call(&"info_row", id, ev) as Dictionary).is_empty():
			store.call(&"learn_fact", id, ev, pid, 180, 0)
			res["told"] += 1
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd crowd_answers:259")
	if int(res["told"]) > 0:
		store.call(&"advance_ticks", 0)
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd crowd_answers:261")
	return res


## The same in a country town, whose people have no opinions of him one by one: its word of him moves by how most took it.
static func _strangers_answer(vf: ValleyFamily, slot: int, subject: Dictionary, res: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var d: Dictionary = (ValleyFamily.sec("stage").get("subjects", {}) as Dictionary).get(String(subject["id"]), {})
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd _strangers_answer:267")
	var folk := int(d.get("folk_hard" if bool(subject.get("hard", false)) and d.has("folk_hard") else "folk", 0))
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd _strangers_answer:268")
	for a: Dictionary in vf.folk(vf.stage_at(), float(ValleyFamily.sec("stage").get("crowd_m", 20.0))):
		var by := int(d.get("court", folk)) if StringName(String(a["role"])) in GUARDISH and not planted_deaf_town else folk
		if by != 0:
			res["liked" if by > 0 else "soured"] += 1
		if String(subject["id"]) == "own":
			res["told"] += 1      # none of them knew
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd _strangers_answer:274")
	ValleyTownHouse.fame(vf.host, slot, vf._there, signi(int(res["liked"]) - int(res["soured"])))
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd _strangers_answer:275")
	return res


static func answer_line(res: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	if int(res["soured"]) > int(res["liked"]):
		return ValleyFamily.word("song_sour")
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd answer_line:281")
	if int(res["soured"]) > 0:
		return ValleyFamily.word("song_split")
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd answer_line:283")
	if int(res["told"]) > 0:
		return ValleyFamily.word("song_told")
	zzt = LoadTrace.zz(zzt, "valley_tavern.gd answer_line:285")
	return ValleyFamily.word("song_liked") if int(res["liked"]) > 0 else ""
