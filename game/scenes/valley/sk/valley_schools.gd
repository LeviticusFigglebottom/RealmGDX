class_name ValleySchools
extends RefCounted
## Cloud SK (docs/cloud/sk/reach/schools.md): the teachers of the country's hamlets, villages, towns and cities, as he meets them: a row on the
## card of the house they keep (the town part "school", TownSchoolPart) or in their own talk (SettlementTalk), the teacher's card, the coin and
## the hours, and the drill he does by his own keys while they watch, after which a step is his. The rules are TownSchools'; what he has
## learned, of whom, and the drill he is at are kept by his SkillBook. Nothing tells of a teacher but the people of the place, when asked.
## A ValleyLife provider ("schools") for its tick and so that a valley has one of it. Per player slot (lv.local_slot); no RNG.

const PROVIDER := "schools"
const ASK := "school:ask"
const FAR_SAY_S := 6.0
const STEP_JUMP_M := 1.0             # a creeping step longer than this is a load or a fall

var last_line := ""                  # tests: the last thing said to the player,
var last_spec: Dictionary = {}       # and the card shown last
var _card: InteractionCardPresenter = null
var _teacher: Dictionary = {}
var _lv: WeakRef = null
var _plans: Dictionary = {}          # town sid -> its teachers, the whole country's at once
var _plans_of := ""
var _actor: Object = null            # the signals' owners now
var _book: Object = null
var _crept := 0.0
var _last_pos := Vector3.INF
var _far_t := 0.0


static func of(lv: Node) -> ValleySchools:
	var vl := ValleyLife.of(lv) if lv is LivingValley else null
	return vl.provider(PROVIDER) as ValleySchools if vl != null else null


static func _session(lv: Node) -> Object:
	return lv.get(&"session") as Object if lv != null else null


static func _slot(lv: Node) -> int:
	return int(lv.get(&"local_slot"))


static func book_of(lv: Node) -> SkillBook:
	var b := LoreSk.book(_session(lv))
	return b if b != null and b.has_slot(_slot(lv)) else null


static func _life(lv: Node) -> TownLife:
	var vl := ValleyLife.of(lv)
	return vl.provider("townlife") as TownLife if vl != null else null


# ------------------------------------------------------------------ who teaches

## The teachers of the country place `sid` ("s12"), [] at home and where nobody teaches.
func teachers(lv: Node, sid: String) -> Array:
	var tl := _life(lv)
	if tl == null or not sid.begins_with("s"):
		return []
	var rows := tl.towns(lv)
	var b := book_of(lv)
	var mine: Dictionary = b.state(_slot(lv)).get("schools", {}) if b != null else {}
	var day := _day(lv)
	var key := "%d:%s:%d:%d" % [tl.region_plans, tl._towns_key, mine.size(), TownSchools.road_week(day)]
	if key != _plans_of:
		_plans.clear()
		_plans_of = key
	if _plans.is_empty():
		var crowd := SettlementTalk.crowd_of(lv)
		if crowd == null or crowd.towns.is_empty():      # not yet: the places' people are asked for again
			return []
		var folk := {}
		for tw: SettlementCrowd.Town in crowd.towns:
			folk["s%d" % int(tw.rec.get("settlement_id", 0))] = tw.cast["residents"]
		var places: Array = []
		for e: Dictionary in rows:
			var k := String((e["town"] as Dictionary)["sid"])
			if folk.has(k):
				places.append({"town": e["town"], "businesses": e["businesses"], "residents": folk[k]})
		_plans = TownSchools.plan_all(int(_session(lv).get(&"world_seed")), places, mine, day)
	return _plans.get(sid, [])


func teacher(lv: Node, id: String) -> Dictionary:
	if id == TownSchools.ROAD_ID:
		return on_the_road(lv)
	for t: Dictionary in teachers(lv, id.get_slice(":", 0)):
		if String(t["id"]) == id:
			return t
	return {}


## The master who travels this country ({} where a city has its mages' house), wherever he is this week.
func on_the_road(lv: Node) -> Dictionary:
	teachers(lv, "s0")                      # (the plans are laid)
	for sid: String in _plans:
		for t: Dictionary in _plans[sid]:
			if String(t["id"]) == TownSchools.ROAD_ID:
				return t
	return {}


## The teacher who keeps the house `bid`, or is a guest there; {} when nobody there teaches.
func at_house(lv: Node, bid: String) -> Dictionary:
	for t: Dictionary in teachers(lv, bid.get_slice(":", 0)):
		if String(t["bid"]) == bid:
			return t
	return {}


## The teacher who is the resident `a` of a country place.
func at_person(lv: Node, a: SettlementCrowd.Agent) -> Dictionary:
	if a == null:
		return {}
	var nm := a.name.replace("~", "").replace("  ", " ").strip_edges()
	for t: Dictionary in teachers(lv, "s%d" % int(a.town.rec.get("settlement_id", 0))):
		if String(t["key"]) == a.key or (String(t["key"]) == "" and String(t["who"]) == nm):
			return t
	# Who leads the town's drill teaches what the yard teaches, there and then, whoever keeps its house (lane N, DrillYard): one school, one tally of lessons.
	if String((a.spots[a.entry] as Dictionary).get("row", "")) == DrillYard.LEAD and a.phase == SettlementCrowd.PH_AT:
		for t2: Dictionary in teachers(lv, "s%d" % int(a.town.rec.get("settlement_id", 0))):
			if String(t2["school"]) == "yard":
				return t2.merged({"who": nm}, true)
	return {}


## Whether a teacher of forbidden arts would so much as speak of it now: "" | "day" | "seen".
static func shy(lv: Node, t: Dictionary) -> String:
	if not bool(t["dark"]):
		return ""
	if not TownSchools.by_night(TownLife.hour_of(lv)):
		return "day"
	var crowd := SettlementTalk.crowd_of(lv)
	var me := (lv.get(&"player_actor") as Node3D).global_position
	for a: SettlementCrowd.Agent in (crowd.drawn_agents() if crowd != null else []):
		if a.phase != SettlementCrowd.PH_INDOORS and a.name != String(t["who"]) and a.pos.distance_to(me) <= float((TownSchools.rules()["dark"] as Dictionary)["alone_m"]):
			return "seen"
	return ""


static func is_pupil(lv: Node, t: Dictionary) -> bool:
	return bool(TownSchools.pupil(book_of(lv), _slot(lv), String(t["id"])).get("in", false))


## Whether there is anything left to have of `t`.
static func has_more(lv: Node, t: Dictionary) -> bool:
	var b := book_of(lv)
	if b == null:
		return false
	for s: String in t["skills"]:
		if TownSchools.step_why(b, _slot(lv), t, s) in ["", "lessons"] or float(b.lesson_would(_slot(lv), s, int(t["level"]), 100.0)["gained"]) > 0.0:
			return true
	return not _magic_left(lv, t).is_empty()


static func _magic_left(lv: Node, t: Dictionary) -> Array:
	var c := ValleyMagicLife.craft(lv)
	if c == null or not ValleyMagicLife._magic_on(lv) or not c.teaches("master"):
		return []
	return (t["magic"] as Array).filter(func(id: String) -> bool: return c.school_on(id) and not c.knows(_slot(lv), "schools", id))


## What the people of a place say of who teaches there: lines for a counter's "Ask about the town".
func about(lv: Node, sid: String) -> Array:
	var open: Array = []
	var out: Array = []
	var far := on_the_road(lv)
	if not far.is_empty():
		var here := String(far["sid"]) == sid
		out.append(TownSchools.word("about_road" if here else "about_road_far", {"who": far["who"], "house": far["house"], "town": far["town"], "what": TownSchools.list_words(far["magic"])}))
	for t: Dictionary in teachers(lv, sid):
		if String(t["id"]) == TownSchools.ROAD_ID:
			continue
		if bool(t["dark"]):
			out.append(TownSchools.word("about_dark", {"house": t["house"]}))
		elif String(t["key"]) != "":
			out.append(hint(t))
		else:
			open.append(TownSchools.word("about_one", {"who": t["who"], "what": TownSchools.list_words(t["skills"])}))
	if not open.is_empty():
		out.push_front(TownSchools.word("about", {"list": ", ".join(PackedStringArray(open))}))
	return out


## What a hamlet says of the one person who knows a thing well.
static func hint(t: Dictionary) -> String:
	var ws: Array = TownSchools.words().get("hamlet_hint", [])
	if ws.is_empty():
		return ""
	var line := String(ws[posmod(String(t["id"]).hash(), ws.size())]).format({"who": t["who"], "what": TownSchools.list_words(t["skills"])})
	return line


## SettlementTalk.book's hook: a hamlet's talk names whoever knows one thing well.
static func hamlet_lines(lv: Node, rec: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var me := of(lv)
	for t: Dictionary in (me.teachers(lv, "s%d" % int(rec.get("settlement_id", 0))) if me != null else []):
		if String(t["key"]) != "":
			out.append(hint(t))
	return out


# ------------------------------------------------------------------ in their own talk

## SettlementTalk._decorate's hook: the row that asks this one to teach, before the farewell.
static func decorate(talk: SettlementTalk, resp: Dictionary) -> Dictionary:
	var lv: Node = talk.host
	var me := of(lv)
	var crowd := talk.crowd()
	if me == null or crowd == null or bool(resp.get("closed", false)) or book_of(lv) == null:
		return resp
	var t := me.at_person(lv, crowd.agent(talk.talking_key))
	var menu: Array = (resp.get("menu", []) as Array).duplicate()
	if t.is_empty() or shy(lv, t) != "" or not has_more(lv, t) or menu.any(func(r: Dictionary) -> bool: return String(r.get("id", "")) == ASK):
		return resp
	var at := menu.size()
	for i in menu.size():
		if String((menu[i] as Dictionary).get("id", "")) == "farewell":
			at = i
			break
	menu.insert(at, {"id": ASK, "label": TownSchools.word("ask_talk_pupil" if is_pupil(lv, t) else "ask_talk")})
	var out := resp.duplicate()
	out["menu"] = menu
	return out


## SettlementTalk._scene_choice's hook: the talk closes and the teacher's card opens in its place.
static func talk_choice(talk: SettlementTalk) -> Dictionary:
	var lv: Node = talk.host
	var t := of(lv).at_person(lv, talk.crowd().agent(talk.talking_key))
	(func() -> void:
		talk.close()
		open(lv, t)).call_deferred()
	return {"npc": talk.talking, "player": talk._player_person(), "speaker": String(t.get("who", "")), "lines": [], "menu": [], "closed": true, "outcome": "lesson"}


# ------------------------------------------------------------------ the teacher's card

static func open(lv: Node, t: Dictionary) -> void:
	var me := of(lv)
	if me == null or t.is_empty() or book_of(lv) == null:
		return
	me._lv = weakref(lv)
	me._teacher = t
	me._show(lv, "")


static func _day(lv: Node) -> int:
	return SkillTeachers.day_of(int((_session(lv).get(&"chronicle") as Object).call(&"get_tick")))


static func _coin(lv: Node) -> int:
	return TownLife.money_of(_session(lv), _slot(lv))


## How he stands with `t`, as TownSchools.check asks it. The house's own opinion of him; a hamlet's teacher goes by the lessons he has had.
func _terms(lv: Node, t: Dictionary) -> Dictionary:
	var slot := _slot(lv)
	var law := ValleyLaw.of(_session(lv))
	var regard := 40 * TownSchools.lessons_had(book_of(lv), slot, t["id"])
	if String(t["bid"]) != "":
		regard = int(TownLifeLog.of(_session(lv)).biz(slot, String(t["bid"])).get("friend", 0)) * 5
	return {"wanted": law != null and law.wanted_here(slot), "regard": regard, "day": _day(lv), "coin": _coin(lv), "goods": 0}


## Why he teaches this one nothing at all now, "" when he would.
func _refuses(lv: Node, t: Dictionary) -> String:
	var no := shy(lv, t)
	if no != "":
		return no
	var p := _terms(lv, t)
	if bool(p["wanted"]) and not bool(t["dark"]):
		return "wanted"
	return "dislike" if int(p["regard"]) < int(SkillTeachers.rules().get("refuse_below", -1000)) else ""


func _show(lv: Node, said: String) -> void:
	var t := _teacher
	var b := book_of(lv)
	var slot := _slot(lv)
	var own := "schools.%s." % String(t["school"])
	var no := _refuses(lv, t)
	var mine := is_pupil(lv, t)
	var choices: Array = []
	var body := TownSchools.word("no." + no) if no != "" else ""
	if no == "" and not mine:
		body = TownSchools.word(own + "first")
		choices.append(_ask_choice(lv, t))
	elif no == "":
		var rows := _lesson_choices(lv, t, b, slot)
		var had := TownSchools.lessons_had(b, slot, t["id"])
		body = TownSchools.word(own + ("says" if had == 0 else "pupil" if has_more(lv, t) else "master"))
		choices.append_array(rows)
	choices.append({"id": "leave", "text": TownSchools.word("leave"), "enabled": true, "hint": ""})
	var n := TownSchools.lessons_had(b, slot, t["id"])
	var counts: Array = TownSchools.words().get("had", ["{n}"])
	var facts: Array = [{"k": TownSchools.word("facts.teaches"), "v": TownSchools.word("facts.to", {"what": TownSchools.list_words((t["skills"] as Array) + _magic_shown(lv, t)), "level": t["level"]})}]
	if mine:
		facts.append({"k": TownSchools.word("facts.had"), "v": String(counts[mini(n, counts.size() - 1)]).format({"n": n})})
		var shown := (t["skills"] as Array).filter(func(s: String) -> bool: return b.has_step(slot, s))
		if not shown.is_empty():
			facts.append({"k": TownSchools.word("facts.step"), "v": ", ".join(PackedStringArray(shown.map(func(s: String) -> String: return TownSchools.word("steps.%s.name" % s))))})
	facts.append({"k": TownSchools.word("facts.purse"), "v": "%d %s" % [_coin(lv), TownSchools.word("coin")]})
	_present(lv, {"title": String(t["who"]), "subtitle": TownSchools.word(own + "name"), "body": said + ("\n\n" if said != "" else "") + body, "choices": choices, "facts": facts})


## The schools of magic he teaches, as the card names them: none where the journey has no magic.
static func _magic_shown(lv: Node, t: Dictionary) -> Array:
	var c := ValleyMagicLife.craft(lv)
	return (t["magic"] as Array).filter(func(id: String) -> bool: return c.school_on(id)) if c != null and ValleyMagicLife._magic_on(lv) and c.teaches("master") else []


func _ask_choice(lv: Node, t: Dictionary) -> Dictionary:
	var a: Dictionary = t["ask"]
	var kind := String(a["kind"])
	var fill := {"price": int(a.get("cp", 0)), "time": SkillTeachers.time_words(int(a.get("minutes", 0))), "count": int(a.get("count", 0)), "goods": TownSchools.word("goods." + String(a.get("flora", ""))),
		"drill": TownSchools.word("drill." + String(a.get("drill", "")))}
	var time := String(fill["time"])
	fill["time"] = time.substr(0, 1).to_upper() + time.substr(1)
	var ok := true
	var hint_ := TownSchools.word("ask.%s_hint" % kind, fill)
	if kind == "coin" and _coin(lv) < int(a["cp"]):
		ok = false
		hint_ += " " + TownSchools.word("no.broke")
	elif kind == "flora":
		var have := StationCraft.flora_count(_session(lv), _slot(lv), String(a["flora"]))
		if have < int(a["count"]):
			ok = false
			hint_ = TownSchools.word("ask.flora_short", {"have": have, "count": int(a["count"])})
	return {"id": "ask", "text": TownSchools.word("ask." + kind, fill), "enabled": ok, "hint": hint_}


func _lesson_choices(lv: Node, t: Dictionary, b: SkillBook, slot: int) -> Array:
	var out: Array = []
	var p := _terms(lv, t)
	for s: String in t["skills"]:
		var step := TownSchools.step_why(b, slot, t, s)
		if step in ["", "lessons"]:
			var sw := "steps.%s." % s
			if step == "":
				out.append({"id": "step:" + s, "text": TownSchools.word("step", {"step": TownSchools.word(sw + "name")}), "enabled": true,
					"hint": TownSchools.word("step_hint", {"doc": TownSchools.word(sw + "doc"), "drill": TownSchools.word("drill." + String((b.steps[s] as Dictionary)["drill"]))})})
		var c := TownSchools.check(b, slot, t, s, p)
		var why := String(c["reason"])
		var time := SkillTeachers.time_words(int(c["minutes"]))
		var hint_ := TownSchools.word("lesson_hint", {"price": c["price_cp"], "time": time, "level": c["after"]})
		if why == "broke":
			hint_ += " " + TownSchools.word("no.broke")
		elif why != "":
			hint_ = TownSchools.word("no." + why)
		elif step == "lessons":
			hint_ += " " + TownSchools.word("step_wait")
		out.append({"id": "lesson:" + s, "text": TownSchools.word("lesson", {"skill": b.word("skills", s)}), "enabled": bool(c["ok"]), "hint": hint_})
	for m: String in _magic_left(lv, t):
		var craft := ValleyMagicLife.craft(lv)
		var c2 := craft.check(slot, "schools", m, "master", _magic_terms(t))
		var why2 := String(c2["reason"])
		var hint2 := TownSchools.word("magic_hint", {"effect": craft.word("effects", m), "price": c2["price_cp"], "time": SkillTeachers.time_words(int(c2["minutes"]))})
		if why2 == "broke":
			hint2 += " " + TownSchools.word("no.broke")
		elif why2 != "":
			hint2 = TownSchools.word("no." + why2, {"skill": b.word("skills", String(c2["skill"])), "level": c2["level"]})
		out.append({"id": "magic:" + m, "text": TownSchools.word("magic", {"school": ValleyMagicLife.school_name(m)}), "enabled": bool(c2["ok"]), "hint": hint2})
	return out


static func _magic_terms(t: Dictionary) -> Dictionary:
	return {"schools": t["magic"], "pace": float(t["price"]) / 100.0}


func _present(lv: Node, spec: Dictionary) -> void:
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "SchoolsCardPresenter"
		lv.add_child(_card)
		_card.choice_selected.connect(choose)
	var orch: Variant = lv.get(&"hud_orchestrator")
	_card.bind(orch if orch != null and is_instance_valid(orch) else null, _slot(lv))
	spec["show_hints"] = true
	spec["realm_material"] = "manuscript"
	last_spec = spec
	_card.present(spec)


func close_card() -> void:
	if _card != null and is_instance_valid(_card):
		_card.dismiss()


## The answer on the card. Everything is asked anew: a card stands open while the day moves.
func choose(id: String) -> void:
	var lv: Node = _lv.get_ref() as Node if _lv != null else null
	if lv == null or not is_instance_valid(lv) or id == "leave" or _teacher.is_empty():
		close_card()
		return
	if _refuses(lv, _teacher) != "":
		_show(lv, "")
		return
	match id.get_slice(":", 0):
		"ask":
			_be_taken_on(lv)
		"lesson":
			_learn(lv, id.get_slice(":", 1))
		"magic":
			_learn_magic(lv, id.get_slice(":", 1))
		"step":
			_begin_step(lv, id.get_slice(":", 1))


# ------------------------------------------------------------------ taken on, taught

func _be_taken_on(lv: Node) -> void:
	var t := _teacher
	if is_pupil(lv, t) or not bool(_ask_choice(lv, t)["enabled"]):
		_show(lv, "")
		return
	var a: Dictionary = t["ask"]
	match String(a["kind"]):
		"coin":
			_pay(lv, t, int(a["cp"]))
		"flora":
			StationCraft.take_flora(_session(lv), _slot(lv), String(a["flora"]), int(a["count"]))
		"work":
			_hours(lv, int(a["minutes"]), float(a.get("tire", 0.0)))
		"proof":
			TownSchools.begin_drill(book_of(lv), _slot(lv), t, "proof", "", String(a["drill"]))
			_begun(lv)
			return
	_taken(lv, t)
	_show(lv, TownSchools.word("taken", {"who": t["who"]}))


func _taken(lv: Node, t: Dictionary) -> void:
	TownSchools.take_on(book_of(lv), _slot(lv), t, _day(lv))


func _learn(lv: Node, skill: String) -> void:
	var t := _teacher
	var b := book_of(lv)
	var slot := _slot(lv)
	var c := TownSchools.check(b, slot, t, skill, _terms(lv, t))
	if not is_pupil(lv, t) or not bool(c["ok"]):
		_show(lv, "")
		return
	_pay(lv, t, int(c["price_cp"]))
	TownSchools.give(b, slot, t, skill, _day(lv))
	_hours(lv, int(c["minutes"]), 40.0)
	_remember(lv, t, skill)
	var done: Array = TownSchools.words().get("done", [""])
	last_line = String(done[posmod(TownSchools.lessons_had(b, slot, t["id"]) + String(t["id"]).hash(), done.size())])
	_show(lv, last_line)


func _learn_magic(lv: Node, school: String) -> void:
	var t := _teacher
	var c := ValleyMagicLife.craft(lv)
	if not is_pupil(lv, t) or not school in _magic_left(lv, t):
		_show(lv, "")
		return
	var r := c.learn(_slot(lv), "schools", school, "master", _magic_terms(t))
	if bool(r["ok"]):
		_hours(lv, int(r["minutes"]), 40.0)
		_remember(lv, t, school)
		last_line = TownSchools.word("first_magic")
	_show(lv, last_line if bool(r["ok"]) else "")


func _begin_step(lv: Node, skill: String) -> void:
	var t := _teacher
	var b := book_of(lv)
	if not is_pupil(lv, t) or TownSchools.step_why(b, _slot(lv), t, skill) != "":
		_show(lv, "")
		return
	var do := String((b.steps[skill] as Dictionary)["drill"])
	TownSchools.begin_drill(b, _slot(lv), t, "step", skill, do)
	var d := TownSchools.drill(do)
	if String(d["by"]) == "work":            # thought over together, not done with the body
		_hours(lv, int(d["minutes"]), float(d.get("tire", 0.0)))
		_done(lv, false)
		_show(lv, last_line)
		return
	_begun(lv)


func _begun(lv: Node) -> void:
	close_card()
	_crept = 0.0
	_last_pos = Vector3.INF
	_say(lv, TownSchools.word("drill." + String(TownSchools.at_drill(book_of(lv), _slot(lv))["do"])))


func _pay(lv: Node, t: Dictionary, cp: int) -> void:
	var tl := _life(lv)
	tl.pay(lv, -cp)
	if String(t["bid"]) != "":
		var b := tl.business(lv, String(t["bid"]))
		if not b.is_empty():
			var st := tl.state_of(lv, b)
			st["till"] = int(st.get("till", 0)) + cp
			TownLifeLog.of(_session(lv)).set_biz(_slot(lv), String(t["bid"]), st)


func _hours(lv: Node, minutes: int, tire: float) -> void:
	var tl := _life(lv)
	tl._pass_time(lv, minutes)
	if tire > 0.0:
		tl.apply_effects(lv, {}, {}, [{"tire": tire}])


static func _remember(lv: Node, t: Dictionary, what: String) -> void:
	TownMemory.note(_session(lv), _slot(lv), String(t["sid"]).trim_prefix("s").to_int(), String(t["who"]), "taught", TownSchools.word("what." + what))


# ------------------------------------------------------------------ the drill, by his own keys

func on_valley_tick(lv: Node, dt: float) -> void:
	var b := book_of(lv)
	if b == null:
		return
	_far_t = maxf(0.0, _far_t - dt)
	_lv = weakref(lv) if _lv == null or _lv.get_ref() != lv else _lv
	_watch(lv, b)
	var d := TownSchools.at_drill(b, _slot(lv))
	if d.is_empty() or String(TownSchools.drill(String(d["do"])).get("by", "")) != "creep":
		_last_pos = Vector3.INF
		return
	_creep(lv, float(TownSchools.drill(String(d["do"]))["near_m"]))


## The body, the book and what they tell: bound again when a load or a new body swaps them.
func _watch(lv: Node, b: SkillBook) -> void:
	var a: Variant = lv.get(&"player_actor")
	if a is RigActor and is_instance_valid(a) and a != _actor:
		if _actor != null and is_instance_valid(_actor) and _actor.is_connected(&"anim_event", _on_beat):
			_actor.disconnect(&"anim_event", _on_beat)
		_actor = a
		_actor.connect(&"anim_event", _on_beat)
	if b != _book:
		if _book != null and is_instance_valid(_book) and _book.is_connected(&"used", _on_used):
			_book.disconnect(&"used", _on_used)
		_book = b
		b.used.connect(_on_used)


## {lv, book, drill, rule} of the drill he is at when it goes by `by`, else {}.
func _at(by: String) -> Dictionary:
	var lv: Node = _lv.get_ref() as Node if _lv != null else null
	var b := book_of(lv) if lv != null and is_instance_valid(lv) else null
	var d := TownSchools.at_drill(b, _slot(lv)) if b != null else {}
	if d.is_empty():
		return {}
	var r := TownSchools.drill(String(d["do"]))
	return {"lv": lv, "book": b, "drill": d, "rule": r} if String(r["by"]) == by else {}


## What of a teacher's own skills the drill is for: the step's, or for a proof any he teaches.
func _wants(at: Dictionary) -> Array:
	var d: Dictionary = at["drill"]
	return [String(d["skill"])] if String(d["skill"]) != "" else teacher(at["lv"], String(d["at"])).get("skills", [])


func _on_beat(kind: StringName, info: Dictionary) -> void:
	if not kind in [&"strike", &"release"]:
		return
	var at := _at("swing" if kind == &"strike" else "loose")
	if at.is_empty():
		return
	var rule: Dictionary = at["rule"]
	if kind == &"strike" and (bool(rule.get("heavy", false)) and not bool(info.get("heavy", false)) or bool(info.get("ranged", false))):
		return
	if kind == &"release" and float(info.get("draw", 0.0)) < float(rule.get("draw", 0.0)):
		return
	if not family_in_hand(at["lv"]) in _wants(at):
		return
	_rep(at)


static func family_in_hand(lv: Node) -> String:
	return SkWeaponFx.family_in_hand(lv, _slot(lv))


func _on_used(slot: int, source: String) -> void:
	var at := _at("use")
	if at.is_empty() or slot != _slot(at["lv"]) or not source in (at["rule"]["sources"] as Array):
		return
	var want := String(at["drill"]["skill"])
	if want == "" or String(((at["book"] as SkillBook).sources[source] as Dictionary)["skill"]) == want:
		_rep(at)


func _creep(lv: Node, near_m: float) -> void:
	var a := lv.get(&"player_actor") as RigActor
	if a == null or not a.crouched:
		_last_pos = Vector3.INF
		return
	var p := a.global_position
	var step := Vector2(p.x - _last_pos.x, p.z - _last_pos.z).length() if _last_pos.is_finite() else 0.0
	_last_pos = p
	var crowd := SettlementTalk.crowd_of(lv)
	if step <= 0.0 or step > STEP_JUMP_M or crowd == null or not crowd.drawn_agents().any(func(o: SettlementCrowd.Agent) -> bool: return o.pos.distance_to(p) <= near_m):
		return
	_crept += step
	while _crept >= 1.0:
		_crept -= 1.0
		var at := _at("creep")
		if at.is_empty():
			return
		_rep(at)


func _rep(at: Dictionary) -> void:
	var lv: Node = at["lv"]
	var d: Dictionary = at["drill"]
	if bool((at["rule"] as Dictionary).get("watched", false)) and not _watched(lv, String(d["at"])):
		if _far_t <= 0.0:
			_far_t = FAR_SAY_S
			_say(lv, TownSchools.word("drill_far"))
		return
	var left := TownSchools.count(at["book"], _slot(lv))
	if left == 0:
		_done(lv, true)
	elif left > 0 and left <= 3 and int((at["rule"] as Dictionary)["n"]) <= 3:
		_say(lv, TownSchools.word("drill_left", {"doc": TownSchools.word("drill." + String(d["do"])), "left": left}))


## Whether he is where his teacher can see him: by the house he keeps, or by the teacher.
func _watched(lv: Node, id: String) -> bool:
	var t := teacher(lv, id)
	var me := (lv.get(&"player_actor") as Node3D).global_position
	var most := float(TownSchools.rules().get("watch_m", 30.0))
	if t.is_empty():
		return false
	if String(t["bid"]) != "":
		var b := _life(lv).business(lv, String(t["bid"]))
		return not b.is_empty() and Vector2(me.x, me.z).distance_to(Vector2((b["pos"] as Vector3).x, (b["pos"] as Vector3).z)) <= most
	var crowd := SettlementTalk.crowd_of(lv)
	var a := crowd.agent(String(t["key"])) if crowd != null else null
	return a != null and a.pos2.distance_to(Vector2(me.x, me.z)) <= most


## The last repetition: he is taken on, or the step is his from now on.
func _done(lv: Node, say: bool) -> void:
	var b := book_of(lv)
	var slot := _slot(lv)
	var d := TownSchools.at_drill(b, slot).duplicate()
	TownSchools.end_drill(b, slot)
	var t := teacher(lv, String(d.get("at", "")))
	if String(d.get("what", "")) == "proof":
		if t.is_empty():
			return
		_taken(lv, t)
		last_line = TownSchools.word("proof_done", {"who": t["who"]})
	elif b.give_step(slot, String(d.get("skill", ""))):
		var sw := "steps.%s." % String(d["skill"])
		last_line = TownSchools.word("step_done", {"step": TownSchools.word(sw + "name"), "doc": TownSchools.word(sw + "doc")})
		if not t.is_empty():
			_remember(lv, t, String(d["skill"]))
	if say:
		_say(lv, last_line)


func _say(lv: Node, line: String) -> void:
	last_line = line
	var hud: Variant = lv.get(&"hud")
	if line != "" and hud != null and is_instance_valid(hud) and hud.has_method(&"show_toast"):
		hud.call(&"show_toast", line)
