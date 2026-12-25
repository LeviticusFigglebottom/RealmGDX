class_name ValleyLivesLife
extends RefCounted
## The town's births and deaths where the player meets them (docs/cloud/x/lives.md), a ValleyLife provider ("lives")
## over TownLives (the rules, in Belorgard's PersonStore):
##   - news: who died, when the burial is, who has the post now, a child born: a toast and a journal line while the
##     player is in town, one line for all of it when he comes back from longer away;
##   - the burying ground by the wayside shrine: at noon on the day the key stands with the bereaved (they remember it,
##     once); the graves stay and their stones can be read;
##   - a cradle by the parent's door for two weeks: a few coppers for the child, once;
##   - talk: people speak of the dead by what they thought of them, of a child to come and a child come, and an heir says
##     who they are by what the late keeper told of the player. Each says it once;
##   - an heir is dressed and named in the residents' table and drawn anew.
## Per player slot; nothing here is state: what is said, given and attended is kept in the store's `lives`.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const _ChronicleFormat := preload("res://core/chronicle_format.gd")
const PlayerWords := preload("res://ui/kit/player_words.gd")
const HOLDER := "TownLivesProps"
const REACH_GRAVE := 2.0
const REACH_BURIAL := 5.0
const REACH_CRADLE := 1.8
const NEAR_M := 12.0
const TICK_S := 0.5
const NEWS_S := 7.0                     # a piece of news has the player's ear this long before the next

var last_text := ""                     # the last thing said (tests and tools)
var _acc := 0.0
var _rev := -1
var _quiet := 0.0
var _res_id := 0
var _shown := ""
var _props: StandIns = null


static func _deeds(lv: Node) -> ValleyDeeds:
	var _qt := ValleyLife.QB()
	var _qr: ValleyDeeds = _deeds_q81(lv)
	ValleyLife.QE("valley_lives_life._deeds", _qt)
	return _qr


static func _deeds_q81(lv: Node) -> ValleyDeeds:
	var s: Variant = lv.get(&"session") if lv != null and is_instance_valid(lv) else null
	return (s as Object).get(&"deeds") as ValleyDeeds if s is Object and is_instance_valid(s) else null


static func lives(lv: Node) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = lives_q81(lv)
	ValleyLife.QE("valley_lives_life.lives", _qt)
	return _qr


static func lives_q81(lv: Node) -> Dictionary:
	var dl := _deeds(lv)
	return dl.store.lives if dl != null and dl.store != null else {}


static func _residents(lv: Node) -> ValleyResidents:
	var _qt := ValleyLife.QB()
	var _qr: ValleyResidents = _residents_q81(lv)
	ValleyLife.QE("valley_lives_life._residents", _qt)
	return _qr


static func _residents_q81(lv: Node) -> ValleyResidents:
	var ai: Variant = lv.get(&"ai_director")
	return (ai as AiDirector).residents if ai is AiDirector and is_instance_valid((ai as AiDirector).residents) else null


static func _slot(lv: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _slot_q81(lv)
	ValleyLife.QE("valley_lives_life._slot", _qt)
	return _qr


static func _slot_q81(lv: Node) -> int:
	return int(lv.get(&"local_slot"))


## Before the residents are drawn: the town's lives begin, and every heir stands at the post they took.
static func open_town(lv: Node, table: ResidentScheduleTable) -> void:
	var _qt := ValleyLife.QB()
	open_town_q81(lv, table)
	ValleyLife.QE("valley_lives_life.open_town", _qt)


static func open_town_q81(lv: Node, table: ResidentScheduleTable) -> void:
	var dl := _deeds(lv)
	if dl == null or AwayTown.is_away(lv):
		return
	dl.begin_lives(table.people)
	for row: Dictionary in table.people:
		TownLives.dress(dl.store.lives, row)
	dl.name_councillors()


static func today(lv: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = today_q81(lv)
	ValleyLife.QE("valley_lives_life.today", _qt)
	return _qr


static func today_q81(lv: Node) -> int:
	var dl := _deeds(lv)
	return dl.chronicle_tick() / 1440 if dl != null else 0


## The hour the people keep (ValleyClock), so that the graveside and the key agree.
static func minute(lv: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = minute_q81(lv)
	ValleyLife.QE("valley_lives_life.minute", _qt)
	return _qr


static func minute_q81(lv: Node) -> int:
	var r := _residents(lv)
	return r.clock.minute_of_day() if r != null and r.clock != null else FlagonDoor.valley_minute_of_day(lv)


# ------------------------------------------------------------------ where

static func grave_at(lv: Node, at: int) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = grave_at_q81(lv, at)
	ValleyLife.QE("valley_lives_life.grave_at", _qt)
	return _qr


static func grave_at_q81(lv: Node, at: int) -> Vector3:
	var r := _residents(lv)
	return r.places.ground(r.places.anchor("burying", "grave", at)) if r != null else Vector3.INF


## The cradle stands beside the stool at the parent's door.
static func cradle_at(lv: Node, b: Dictionary) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = cradle_at_q81(lv, b)
	ValleyLife.QE("valley_lives_life.cradle_at", _qt)
	return _qr


static func cradle_at_q81(lv: Node, b: Dictionary) -> Vector3:
	var r := _residents(lv)
	if r == null:
		return Vector3.INF
	var h := r.places.home(String(b["lot"]))
	return r.places.ground((h["door"] as Vector2) + (h["out"] as Vector2) * 1.0 + (h["side"] as Vector2) * 2.4)


## Whether grave `n` is being filled now, and `slot` has not stood there yet.
static func burying(lv: Node, st: Dictionary, n: int, slot: int) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = burying_q81(lv, st, n, slot)
	ValleyLife.QE("valley_lives_life.burying", _qt)
	return _qr


static func burying_q81(lv: Node, st: Dictionary, n: int, slot: int) -> bool:
	var hrs: Array = TownLives.rule("burial")
	var f := TownLives.funeral(st, n)
	return not f.is_empty() and int(f["day"]) == today(lv) and not (slot in (f["came"] as Array)) \
		and AiData.in_window(minute(lv), AiData.parse_hm(String(hrs[0])), AiData.parse_hm(String(hrs[1])))


static func _by_day(lv: Node) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _by_day_q81(lv)
	ValleyLife.QE("valley_lives_life._by_day", _qt)
	return _qr


static func _by_day_q81(lv: Node) -> bool:
	var h: Array = TownLives.rule("home_hours")
	return AiData.in_window(minute(lv), AiData.parse_hm(String(h[0])), AiData.parse_hm(String(h[1])))


# ------------------------------------------------------------------ the interact key

func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = interact_candidates_q81(lv, pos, _fwd)
	ValleyLife.QE("valley_lives_life.interact_candidates", _qt)
	return _qr


func interact_candidates_q81(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var out: Array = []
	var st := lives(lv)
	if st.is_empty() or AwayTown.is_away(lv) or _residents(lv) == null:
		return out
	var slot := _slot(lv)
	for g: Dictionary in st["graves"]:
		var at := grave_at(lv, int(g["at"]))
		if Vector2(at.x - pos.x, at.z - pos.z).length() > NEAR_M:
			continue
		var now := burying(lv, st, int(g["n"]), slot)
		out.append({"id": "lives:grave:%d" % int(g["n"]), "what": "burial" if now else "grave", "n": int(g["n"]),
			"pos": Vector3(at.x, pos.y, at.z), "reach": REACH_BURIAL if now else REACH_GRAVE, "fixed": true, "bias_deg": 60.0 if now else 0.0})
	if _by_day(lv):
		for b: Dictionary in st["babies"]:
			var at := cradle_at(lv, b)
			if Vector2(at.x - pos.x, at.z - pos.z).length() <= NEAR_M:
				out.append({"id": "lives:cradle:%d" % int(b["n"]), "what": "cradle", "n": int(b["n"]), "pos": Vector3(at.x, pos.y, at.z),
					"reach": REACH_CRADLE, "fixed": true})
	return out


static func _grave(st: Dictionary, n: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _grave_q81(st, n)
	ValleyLife.QE("valley_lives_life._grave", _qt)
	return _qr


static func _grave_q81(st: Dictionary, n: int) -> Dictionary:
	for g: Dictionary in st.get("graves", []):
		if int(g["n"]) == n:
			return g
	return {}


func interact_prompt(lv: Node, t: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = interact_prompt_q81(lv, t)
	ValleyLife.QE("valley_lives_life.interact_prompt", _qt)
	return _qr


func interact_prompt_q81(lv: Node, t: Dictionary) -> String:
	var st := lives(lv)
	var n := int(t.get("n", 0))
	match String(t.get("what", "")):
		"burial":
			return TownLives.word("prompt_burial").format({"first": String(_grave(st, n).get("first", ""))})
		"grave":
			return TownLives.word("prompt_grave")
		"cradle":
			var b := TownLives.baby(st, n)
			var given: bool = _slot(lv) in (b.get("gifts", []) as Array)
			return TownLives.word("prompt_cradle_look" if given else "prompt_cradle").format({"first": String(b.get("first", "")), "cost": VoiceWords.money(int(TownLives.rule("gift_cost")))})
	return ""


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = use_interact_target_q81(lv, t)
	ValleyLife.QE("valley_lives_life.use_interact_target", _qt)
	return _qr


func use_interact_target_q81(lv: Node, t: Dictionary) -> bool:
	var st := lives(lv)
	var n := int(t.get("n", 0))
	match String(t.get("what", "")):
		"burial":
			attend(lv, TownLives.funeral(st, n))
		"grave":
			_say(lv, stone_words(_grave(st, n)))
		"cradle":
			visit(lv, TownLives.baby(st, n))
		_:
			return false
	return true


static func stone_words(g: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = stone_words_q81(g)
	ValleyLife.QE("valley_lives_life.stone_words", _qt)
	return _qr


static func stone_words_q81(g: Dictionary) -> String:
	var rel := String(g.get("rel", ""))
	return TownLives.word("stone_kin" if rel != "" else "stone").format({"name": String(g["name"]), "trade": TownLives.trade(String(g["key"])), "rel": rel,
		"kin": String(g.get("kin", "")), "age": int(g["age"]), "date": day_words(int(g["day"]))})


## "the 13th of Frostcome, Year 6".
static func day_words(day: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = day_words_q81(day)
	ValleyLife.QE("valley_lives_life.day_words", _qt)
	return _qr


static func day_words_q81(day: int) -> String:
	var t := PlayerWords.date_words(_ChronicleFormat.format_calendar_tick(day * 1440))
	if not t.begins_with("Day "):
		return t
	return ScreenWords.w("valley.lives.the_ordinal_of", {"ordinal": _ChronicleFormat.ordinal(int(t.get_slice(" ", 1))), "rest": t.substr(t.find(" of "))})


## Standing with the bereaved, once: whoever stood there thinks a little better of him, the kin most.
func attend(lv: Node, f: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	attend_q81(lv, f)
	ValleyLife.QE("valley_lives_life.attend", _qt)


func attend_q81(lv: Node, f: Dictionary) -> void:
	var slot := _slot(lv)
	if f.is_empty() or slot in (f["came"] as Array):
		return
	(f["came"] as Array).append(slot)
	var dl := _deeds(lv)
	var pid := dl.join_slot(slot)
	var kin := ""
	for key: String in f["with"]:
		var id := int(dl.store.person_by_key(StringName(key)))
		var blood: bool = key in (f["kin"] as Array)
		if id != 0:
			dl.store.nudge_rel(id, pid, int(TownLives.rule("kin_opinion_pm" if blood else "friend_opinion_pm")), 10)
			if kin == "" or blood and not (kin in (f["kin"] as Array)):
				kin = key
	_say(lv, TownLives.word("attended" if kin != "" else "attended_alone").format({"kin": String(TownLives.holder(lives(lv), kin).get("first", ""))}))


## The cradle: the first time a few coppers are left for the child, after that he only looks in.
func visit(lv: Node, b: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	visit_q81(lv, b)
	ValleyLife.QE("valley_lives_life.visit", _qt)


func visit_q81(lv: Node, b: Dictionary) -> void:
	if b.is_empty():
		return
	var slot := _slot(lv)
	var dl := _deeds(lv)
	var cost := int(TownLives.rule("gift_cost"))
	var words := {"first": String(b["first"]), "parent": String(b["parent"]), "cost": VoiceWords.money(cost)}
	if slot in (b["gifts"] as Array):
		var look: Array = (TownLives.cfg()["words"] as Dictionary)["cradle_look"]
		_say(lv, String(LineMemory.of(lv.get(&"session") as Object).pick(slot, "lives_cradle", look).get("text", "")).format(words))
		return
	var pid := dl.join_slot(slot)
	if dl.purse_coin(slot) < cost:
		_say(lv, TownLives.word("gift_poor").format(words))
		return
	var id := int(dl.store.person_by_key(StringName(String(b["key"]) if String(b["key"]) != "" else String(b["kin"]))))
	dl.reconcile_purse(slot)
	PeopleSim._move_coin(dl.store, pid, id if String(b["key"]) != "" else 0, cost)
	dl.reconcile_purse(slot)
	if id != 0:
		dl.store.nudge_rel(id, pid, int(TownLives.rule("gift_opinion_pm")), 10)
	(b["gifts"] as Array).append(slot)
	_say(lv, TownLives.word("gift").format(words))


# ------------------------------------------------------------------ every half second

func on_valley_tick(lv: Node, dt: float) -> void:
	var _qt := ValleyLife.QB()
	on_valley_tick_q81(lv, dt)
	ValleyLife.QE("valley_lives_life.on_valley_tick", _qt)


func on_valley_tick_q81(lv: Node, dt: float) -> void:
	_acc += dt
	if _acc < TICK_S:
		return
	_acc = 0.0
	var r := _residents(lv)
	var st := lives(lv)
	if r == null or AwayTown.is_away(lv):
		return
	if st.is_empty():
		open_town(lv, r.table)                  # a load of a save from before the town had lives
		return
	st["spare"] = _spare(lv)
	if int(st["rev"]) != _rev or r.get_instance_id() != _res_id:
		_rev = int(st["rev"])
		_res_id = r.get_instance_id()
		for a: ValleyResidents.Agent in r.agents:
			if TownLives.dress(st, a.person):
				r.recast(a)
				if r.gate != null:
					r.gate.reserve_names([a.speaker])
	_draw(lv, st)
	_quiet -= TICK_S
	if _quiet <= 0.0:
		_tell(lv, st)


## Whom only the scene knows to be bound to a player: the tie he came with, those he courts or wed, his open order.
static func _spare(lv: Node) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _spare_q81(lv)
	ValleyLife.QE("valley_lives_life._spare", _qt)
	return _qr


static func _spare_q81(lv: Node) -> Array:
	var out: Array = []
	var slot := _slot(lv)
	var op := lv.get_node_or_null(^"ValleyOpening") as ValleyOpening
	if op != null and op.partner_key(slot) != "":
		out.append(op.partner_key(slot))
	var fam := lv.get_node_or_null(NodePath(ValleyFamily.NODE_NAME)) as ValleyFamily
	if fam != null:
		var fs := fam.state(slot)
		out.append(String((fs.get("spouse", {}) as Dictionary).get("key", "")))
		for s: Dictionary in (fs.get("suitors", {}) as Dictionary).values():
			out.append(String(s.get("key", "")))
	var land := lv.get_node_or_null(^"ValleyLand") as ValleyLand
	if land != null:
		out.append(land.order_giver(slot))
	out.append_array((lives(lv).get("away", {}) as Dictionary).keys())      # whoever walks with a player (ValleyFriends)
	return out.filter(func(k: String) -> bool: return k != "")


# ------------------------------------------------------------------ what stands there

func _draw(lv: Node, st: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_draw_q81(lv, st)
	ValleyLife.QE("valley_lives_life._draw", _qt)


func _draw_q81(lv: Node, st: Dictionary) -> void:
	var day_now := _by_day(lv)
	var sig := "%d:%s:%s" % [_rev, day_now, _res_id]
	if sig == _shown or not StandIns.shown():
		return
	_shown = sig
	if _props == null or not is_instance_valid(_props):
		_props = StandIns.make(lv, HOLDER)
	_props.clear()
	for g: Dictionary in st["graves"]:
		_props.prop("grave", StandIns.low_ground(lv.get(&"world") as Object, grave_at(lv, int(g["at"])), 0.6), 0.0, true)
	if not day_now:
		return                                  # the cradle goes in at dusk
	for b: Dictionary in st["babies"]:
		var at := cradle_at(lv, b)
		var h := _residents(lv).places.home(String(b["lot"]))
		var out := h["out"] as Vector2
		_props.prop("cradle", at, atan2(out.x, out.y) + PI * 0.5, true)
		if String(b["key"]) == "":              # a mother of one of the households: she sits by it
			var seat := h["seat"] as Vector2
			var side := h["side"] as Vector2
			var by := _residents(lv).places.ground(seat + side * 1.9 + out * 0.5)
			_props.person("mother_%d" % int(b["n"]), {"role": &"commoner", "sex": &"f", "age_band": &"adult"}, by, StandIns.yaw_to(by, at), &"tend")


# ------------------------------------------------------------------ told

func _say(lv: Node, text: String) -> void:
	var _qt := ValleyLife.QB()
	_say_q81(lv, text)
	ValleyLife.QE("valley_lives_life._say", _qt)


func _say_q81(lv: Node, text: String) -> void:
	if text == "":
		return
	last_text = text
	var hud: Variant = lv.get(&"hud")
	if hud != null and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", text)


## The news this slot has not had: the day's own, one a beat; older than a day, all in one line.
func _tell(lv: Node, st: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_tell_q81(lv, st)
	ValleyLife.QE("valley_lives_life._tell", _qt)


func _tell_q81(lv: Node, st: Dictionary) -> void:
	var slot := str(_slot(lv))
	var seen := int((st["seen"] as Dictionary).get(slot, 0))
	var fresh := (st["news"] as Array).filter(func(x: Dictionary) -> bool: return int(x["id"]) > seen)
	if fresh.is_empty():
		return
	_quiet = NEWS_S
	var d := today(lv)
	var old: Array = []
	for x: Dictionary in fresh:
		if d - int(x["day"]) > 1:
			old.append(x)
	if not old.is_empty():
		var bits: PackedStringArray = []
		for x: Dictionary in old:
			var b := news_words(st, x, true)
			if b != "":
				bits.append(b)
				_journal(lv, x, news_words(st, x, false))
		(st["seen"] as Dictionary)[slot] = int((old.back() as Dictionary)["id"])
		if not bits.is_empty():
			_say(lv, TownLives.word("away").format({"list": ", ".join(bits.slice(-4)) + "."}))
		return
	var x: Dictionary = fresh[0]
	(st["seen"] as Dictionary)[slot] = int(x["id"])
	var t := news_words(st, x, false)
	_say(lv, t)
	_journal(lv, x, t)


static func _journal(lv: Node, x: Dictionary, text: String) -> void:
	var _qt := ValleyLife.QB()
	_journal_q81(lv, x, text)
	ValleyLife.QE("valley_lives_life._journal", _qt)


static func _journal_q81(lv: Node, x: Dictionary, text: String) -> void:
	var title := TownLives.word("journal_" + String(x["kind"]))
	var s: Variant = lv.get(&"session")
	if title == "" or text == "" or s == null or (s as Object).get(&"surfaces") == null:
		return
	s.surfaces.submit(_slot(lv), &"add_journal", {"kind": &"town", "title": title, "body": text})
	s.surfaces.flush()


## One piece of news in words: in full, or in a few for the line that sums up an absence. "" when it is stale.
static func news_words(st: Dictionary, x: Dictionary, brief: bool) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = news_words_q81(st, x, brief)
	ValleyLife.QE("valley_lives_life.news_words", _qt)
	return _qr


static func news_words_q81(st: Dictionary, x: Dictionary, brief: bool) -> String:
	match String(x["kind"]):
		"death", "burial":
			var f := TownLives.funeral(st, int(x["n"]))
			var g := _grave(st, int(x["n"]))
			if f.is_empty() and g.is_empty():
				return ""
			var src := f if not f.is_empty() else g
			if String(x["kind"]) == "burial":
				return "" if brief else TownLives.word("news_burial").format({"name": String(src["name"])})
			if brief or f.is_empty():
				return TownLives.word("away_death").format({"name": String(src["name"])}) + ("" if brief else ".")
			var rel := String(f["rel"])
			return TownLives.word("news_death_war" if String(f["cause"]) == "war" else ("news_death_kin" if rel != "" else "news_death")).format({"name": String(f["name"]),
				"trade": TownLives.trade(String(f["key"])), "rel": rel, "cause": cause(f),
				"kin": String(TownLives.holder(st, String((f["kin"] as Array)[0]))["speaker"]) if rel != "" else ""})
		"heir":
			var h: Dictionary = x["post"]
			var how := "news_heir_sworn" if bool(h["sworn"]) else ("news_heir" if String(h["rel"]) != "" else "news_heir_new")
			return TownLives.word("away_heir" if brief else how).format({"heir": String(h["name"]), "late": String(h["late"]), "rel": String(h["rel"]),
				"trade": TownLives.trade(String(x["key"]))})
		"birth":
			var b := TownLives.baby(st, int(x["n"]))
			if b.is_empty():
				return ""
			return TownLives.word("away_birth" if brief else "news_birth").format(_birth_words(b))
	return ""


static func cause(f: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = cause_q81(f)
	ValleyLife.QE("valley_lives_life.cause", _qt)
	return _qr


static func cause_q81(f: Dictionary) -> String:
	return String((TownLives.cfg()["causes"] as Dictionary).get(String(f["cause"]), "")).replace("their", "her" if String(f["sex"]) == "f" else "his")


static func _birth_words(b: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _birth_words_q81(b)
	ValleyLife.QE("valley_lives_life._birth_words", _qt)
	return _qr


static func _birth_words_q81(b: Dictionary) -> Dictionary:
	return {"first": String(b.get("first", "")), "parent": String(b["parent"]), "pfirst": String(b["parent"]).get_slice(" ", 0),
		"child": "daughter" if String(b.get("sex", "")) == "f" else "son"}


# ------------------------------------------------------------------ talk

## ValleyTalk._decorate's hook: one line of the town's lives as a talk opens, each matter once a speaker.
static func talk_decorate(talk: ResidentTalk, resp: Dictionary, npc: int, opening: bool) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = talk_decorate_q81(talk, resp, npc, opening)
	ValleyLife.QE("valley_lives_life.talk_decorate", _qt)
	return _qr


static func talk_decorate_q81(talk: ResidentTalk, resp: Dictionary, npc: int, opening: bool) -> Dictionary:
	if not opening or bool(resp.get("closed", false)):
		return resp
	var lv := talk.host_node()
	var st := lives(lv)
	if st.is_empty() or AwayTown.is_away(lv):
		return resp
	var said := line_for(lv, st, talk.player_slot, npc)
	if said == "":
		return resp
	var lines: Array = resp.get("lines", [])
	lines.append({"who": npc, "text": said, "kind": "lives"})
	resp["lines"] = lines
	return resp


static func line_for(lv: Node, st: Dictionary, slot: int, npc: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = line_for_q81(lv, st, slot, npc)
	ValleyLife.QE("valley_lives_life.line_for", _qt)
	return _qr


static func line_for_q81(lv: Node, st: Dictionary, slot: int, npc: int) -> String:
	var dl := _deeds(lv)
	var who: Dictionary = (dl.store.extra as Dictionary).get(npc, {})
	var key := String(who.get("key", ""))
	if String(who.get("age_band", "")) == "child":
		return ""
	var said: Dictionary = st["said"]
	var post: Dictionary = (st["posts"] as Dictionary).get(key, {})
	if not post.is_empty() and String(post["late"]) != "" and _once(said, int(post["n"]), slot, npc, "heir"):
		var op := int(dl.store.opinion(npc, dl.person_of(slot)))
		return _spoken(lv, slot, npc, "heir_warm" if op >= 60 else ("heir_cold" if op <= -60 else "heir_plain"), {"late": String(post["late"]), "hfirst": String(post["first"])})
	var dead := (st["funerals"] as Array).duplicate()
	dead.reverse()                              # the newest first
	for f: Dictionary in dead:
		var words := {"first": String(f["first"]), "name": String(f["name"]), "age": int(f["age"]), "cause": cause(f),
			"when": "today" if int(f["day"]) == today(lv) else "tomorrow"}
		if slot in (f["came"] as Array) and key in (f["with"] as Array) and _once(said, int(f["n"]), slot, npc, "thanks"):
			return _spoken(lv, slot, npc, "thanks", words)
		if not _once(said, int(f["n"]), slot, npc, "death"):
			continue
		var pool := "death_plain"
		if key in (f["kin"] as Array):
			pool = "death_kin"
		elif int(f["person"]) != 0:
			var op := int(dl.store.opinion(npc, int(f["person"])))
			pool = "death_fond" if op >= 300 else ("death_cold" if op <= -100 else "death_plain")
		var t := _spoken(lv, slot, npc, pool, words)
		if int(f["day"]) > today(lv) or (int(f["day"]) == today(lv) and minute(lv) < 11 * 60):
			t += " " + _spoken(lv, slot, npc, "burial_ahead", words)
		return t
	for b: Dictionary in st["babies"]:
		if _once(said, int(b["n"]), slot, npc, "birth"):
			return _spoken(lv, slot, npc, "birth_self" if String(b["key"]) == key else "birth_other", _birth_words(b))
	for x: Dictionary in st["expect"]:
		if _once(said, int(x["n"]), slot, npc, "expect"):
			return _spoken(lv, slot, npc, "expect_self" if String(x["key"]) == key else "expect_other", _birth_words(x))
	return ""


static func _once(said: Dictionary, n: int, slot: int, npc: int, what: String) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _once_q81(said, n, slot, npc, what)
	ValleyLife.QE("valley_lives_life._once", _qt)
	return _qr


static func _once_q81(said: Dictionary, n: int, slot: int, npc: int, what: String) -> bool:
	var k := "%d:%d:%d:%s" % [n, slot, npc, what]
	if said.has(k):
		return false
	said[k] = true
	return true


static func _spoken(lv: Node, slot: int, npc: int, pool: String, words: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _spoken_q81(lv, slot, npc, pool, words)
	ValleyLife.QE("valley_lives_life._spoken", _qt)
	return _qr


static func _spoken_q81(lv: Node, slot: int, npc: int, pool: String, words: Dictionary) -> String:
	var lines: Array = (TownLives.cfg()["talk"] as Dictionary)[pool]
	return String(LineMemory.of(lv.get(&"session") as Object).pick(slot, "lives_" + pool, lines, {"speaker": npc}).get("text", "")).format(words)
