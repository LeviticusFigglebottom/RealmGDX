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
	var zzt := Time.get_ticks_usec()
	var s: Variant = lv.get(&"session") if lv != null and is_instance_valid(lv) else null
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd _deeds:37")
	return (s as Object).get(&"deeds") as ValleyDeeds if s is Object and is_instance_valid(s) else null


static func lives(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var dl := _deeds(lv)
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd lives:42")
	return dl.store.lives if dl != null and dl.store != null else {}


static func _residents(lv: Node) -> ValleyResidents:
	var zzt := Time.get_ticks_usec()
	var ai: Variant = lv.get(&"ai_director")
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd _residents:47")
	return (ai as AiDirector).residents if ai is AiDirector and is_instance_valid((ai as AiDirector).residents) else null


static func _slot(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	return int(lv.get(&"local_slot"))


## Before the residents are drawn: the town's lives begin, and every heir stands at the post they took.
static func open_town(lv: Node, table: ResidentScheduleTable) -> void:
	var zzt := Time.get_ticks_usec()
	var dl := _deeds(lv)
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd open_town:57")
	if dl == null or AwayTown.is_away(lv):
		return
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd open_town:59")
	dl.begin_lives(table.people)
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd open_town:60")
	for row: Dictionary in table.people:
		TownLives.dress(dl.store.lives, row)
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd open_town:62")
	dl.name_councillors()


static func today(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	var dl := _deeds(lv)
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd today:67")
	return dl.chronicle_tick() / 1440 if dl != null else 0


## The hour the people keep (ValleyClock), so that the graveside and the key agree.
static func minute(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	var r := _residents(lv)
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd minute:73")
	return r.clock.minute_of_day() if r != null and r.clock != null else FlagonDoor.valley_minute_of_day(lv)


# ------------------------------------------------------------------ where

static func grave_at(lv: Node, at: int) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var r := _residents(lv)
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd grave_at:80")
	return r.places.ground(r.places.anchor("burying", "grave", at)) if r != null else Vector3.INF


## The cradle stands beside the stool at the parent's door.
static func cradle_at(lv: Node, b: Dictionary) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var r := _residents(lv)
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd cradle_at:86")
	if r == null:
		return Vector3.INF
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd cradle_at:88")
	var h := r.places.home(String(b["lot"]))
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd cradle_at:89")
	return r.places.ground((h["door"] as Vector2) + (h["out"] as Vector2) * 1.0 + (h["side"] as Vector2) * 2.4)


## Whether grave `n` is being filled now, and `slot` has not stood there yet.
static func burying(lv: Node, st: Dictionary, n: int, slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var hrs: Array = TownLives.rule("burial")
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd burying:95")
	var f := TownLives.funeral(st, n)
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd burying:96")
	return not f.is_empty() and int(f["day"]) == today(lv) and not (slot in (f["came"] as Array)) \
		and AiData.in_window(minute(lv), AiData.parse_hm(String(hrs[0])), AiData.parse_hm(String(hrs[1])))


static func _by_day(lv: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	var h: Array = TownLives.rule("home_hours")
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd _by_day:102")
	return AiData.in_window(minute(lv), AiData.parse_hm(String(h[0])), AiData.parse_hm(String(h[1])))


# ------------------------------------------------------------------ the interact key

func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd interact_candidates:109")
	var st := lives(lv)
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd interact_candidates:110")
	if st.is_empty() or AwayTown.is_away(lv) or _residents(lv) == null:
		return out
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd interact_candidates:112")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd interact_candidates:113")
	for g: Dictionary in st["graves"]:
		var at := grave_at(lv, int(g["at"]))
		if Vector2(at.x - pos.x, at.z - pos.z).length() > NEAR_M:
			continue
		var now := burying(lv, st, int(g["n"]), slot)
		out.append({"id": "lives:grave:%d" % int(g["n"]), "what": "burial" if now else "grave", "n": int(g["n"]),
			"pos": Vector3(at.x, pos.y, at.z), "reach": REACH_BURIAL if now else REACH_GRAVE, "fixed": true, "bias_deg": 60.0 if now else 0.0})
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd interact_candidates:120")
	if _by_day(lv):
		for b: Dictionary in st["babies"]:
			var at := cradle_at(lv, b)
			if Vector2(at.x - pos.x, at.z - pos.z).length() <= NEAR_M:
				out.append({"id": "lives:cradle:%d" % int(b["n"]), "what": "cradle", "n": int(b["n"]), "pos": Vector3(at.x, pos.y, at.z),
					"reach": REACH_CRADLE, "fixed": true})
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd interact_candidates:126")
	return out


static func _grave(st: Dictionary, n: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for g: Dictionary in st.get("graves", []):
		if int(g["n"]) == n:
			return g
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd _grave:133")
	return {}


func interact_prompt(lv: Node, t: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var st := lives(lv)
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd interact_prompt:138")
	var n := int(t.get("n", 0))
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd interact_prompt:139")
	match String(t.get("what", "")):
		"burial":
			return TownLives.word("prompt_burial").format({"first": String(_grave(st, n).get("first", ""))})
		"grave":
			return TownLives.word("prompt_grave")
		"cradle":
			var b := TownLives.baby(st, n)
			var given: bool = _slot(lv) in (b.get("gifts", []) as Array)
			return TownLives.word("prompt_cradle_look" if given else "prompt_cradle").format({"first": String(b.get("first", "")), "cost": VoiceWords.money(int(TownLives.rule("gift_cost")))})
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd interact_prompt:148")
	return ""


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var st := lives(lv)
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd use_interact_target:153")
	var n := int(t.get("n", 0))
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd use_interact_target:154")
	match String(t.get("what", "")):
		"burial":
			attend(lv, TownLives.funeral(st, n))
		"grave":
			_say(lv, stone_words(_grave(st, n)))
		"cradle":
			visit(lv, TownLives.baby(st, n))
		_:
			return false
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd use_interact_target:163")
	return true


static func stone_words(g: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var rel := String(g.get("rel", ""))
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd stone_words:168")
	return TownLives.word("stone_kin" if rel != "" else "stone").format({"name": String(g["name"]), "trade": TownLives.trade(String(g["key"])), "rel": rel,
		"kin": String(g.get("kin", "")), "age": int(g["age"]), "date": day_words(int(g["day"]))})


## "the 13th of Frostcome, Year 6".
static func day_words(day: int) -> String:
	var zzt := Time.get_ticks_usec()
	var t := PlayerWords.date_words(_ChronicleFormat.format_calendar_tick(day * 1440))
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd day_words:175")
	if not t.begins_with("Day "):
		return t
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd day_words:177")
	return ScreenWords.w("valley.lives.the_ordinal_of", {"ordinal": _ChronicleFormat.ordinal(int(t.get_slice(" ", 1))), "rest": t.substr(t.find(" of "))})


## Standing with the bereaved, once: whoever stood there thinks a little better of him, the kin most.
func attend(lv: Node, f: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd attend:183")
	if f.is_empty() or slot in (f["came"] as Array):
		return
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd attend:185")
	(f["came"] as Array).append(slot)
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd attend:186")
	var dl := _deeds(lv)
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd attend:187")
	var pid := dl.join_slot(slot)
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd attend:188")
	var kin := ""
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd attend:189")
	for key: String in f["with"]:
		var id := int(dl.store.person_by_key(StringName(key)))
		var blood: bool = key in (f["kin"] as Array)
		if id != 0:
			dl.store.nudge_rel(id, pid, int(TownLives.rule("kin_opinion_pm" if blood else "friend_opinion_pm")), 10)
			if kin == "" or blood and not (kin in (f["kin"] as Array)):
				kin = key
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd attend:196")
	_say(lv, TownLives.word("attended" if kin != "" else "attended_alone").format({"kin": String(TownLives.holder(lives(lv), kin).get("first", ""))}))


## The cradle: the first time a few coppers are left for the child, after that he only looks in.
func visit(lv: Node, b: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if b.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd visit:203")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd visit:204")
	var dl := _deeds(lv)
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd visit:205")
	var cost := int(TownLives.rule("gift_cost"))
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd visit:206")
	var words := {"first": String(b["first"]), "parent": String(b["parent"]), "cost": VoiceWords.money(cost)}
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd visit:207")
	if slot in (b["gifts"] as Array):
		var look: Array = (TownLives.cfg()["words"] as Dictionary)["cradle_look"]
		_say(lv, String(LineMemory.of(lv.get(&"session") as Object).pick(slot, "lives_cradle", look).get("text", "")).format(words))
		return
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd visit:211")
	var pid := dl.join_slot(slot)
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd visit:212")
	if dl.purse_coin(slot) < cost:
		_say(lv, TownLives.word("gift_poor").format(words))
		return
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd visit:215")
	var id := int(dl.store.person_by_key(StringName(String(b["key"]) if String(b["key"]) != "" else String(b["kin"]))))
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd visit:216")
	dl.reconcile_purse(slot)
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd visit:217")
	PeopleSim._move_coin(dl.store, pid, id if String(b["key"]) != "" else 0, cost)
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd visit:218")
	dl.reconcile_purse(slot)
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd visit:219")
	if id != 0:
		dl.store.nudge_rel(id, pid, int(TownLives.rule("gift_opinion_pm")), 10)
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd visit:221")
	(b["gifts"] as Array).append(slot)
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd visit:222")
	_say(lv, TownLives.word("gift").format(words))


# ------------------------------------------------------------------ every half second

func on_valley_tick(lv: Node, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_acc += dt
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd on_valley_tick:229")
	if _acc < TICK_S:
		return
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd on_valley_tick:231")
	_acc = 0.0
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd on_valley_tick:232")
	var r := _residents(lv)
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd on_valley_tick:233")
	var st := lives(lv)
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd on_valley_tick:234")
	if r == null or AwayTown.is_away(lv):
		return
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd on_valley_tick:236")
	if st.is_empty():
		open_town(lv, r.table)                  # a load of a save from before the town had lives
		return
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd on_valley_tick:239")
	st["spare"] = _spare(lv)
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd on_valley_tick:240")
	if int(st["rev"]) != _rev or r.get_instance_id() != _res_id:
		_rev = int(st["rev"])
		_res_id = r.get_instance_id()
		for a: ValleyResidents.Agent in r.agents:
			if TownLives.dress(st, a.person):
				r.recast(a)
				if r.gate != null:
					r.gate.reserve_names([a.speaker])
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd on_valley_tick:248")
	_draw(lv, st)
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd on_valley_tick:249")
	_quiet -= TICK_S
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd on_valley_tick:250")
	if _quiet <= 0.0:
		_tell(lv, st)


## Whom only the scene knows to be bound to a player: the tie he came with, those he courts or wed, his open order.
static func _spare(lv: Node) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd _spare:257")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd _spare:258")
	var op := lv.get_node_or_null(^"ValleyOpening") as ValleyOpening
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd _spare:259")
	if op != null and op.partner_key(slot) != "":
		out.append(op.partner_key(slot))
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd _spare:261")
	var fam := lv.get_node_or_null(NodePath(ValleyFamily.NODE_NAME)) as ValleyFamily
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd _spare:262")
	if fam != null:
		var fs := fam.state(slot)
		out.append(String((fs.get("spouse", {}) as Dictionary).get("key", "")))
		for s: Dictionary in (fs.get("suitors", {}) as Dictionary).values():
			out.append(String(s.get("key", "")))
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd _spare:267")
	var land := lv.get_node_or_null(^"ValleyLand") as ValleyLand
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd _spare:268")
	if land != null:
		out.append(land.order_giver(slot))
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd _spare:270")
	out.append_array((lives(lv).get("away", {}) as Dictionary).keys())      # whoever walks with a player (ValleyFriends)
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd _spare:271")
	return out.filter(func(k: String) -> bool: return k != "")


# ------------------------------------------------------------------ what stands there

func _draw(lv: Node, st: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var day_now := _by_day(lv)
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd _draw:278")
	var sig := "%d:%s:%s" % [_rev, day_now, _res_id]
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd _draw:279")
	if sig == _shown or not StandIns.shown():
		return
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd _draw:281")
	_shown = sig
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd _draw:282")
	if _props == null or not is_instance_valid(_props):
		_props = StandIns.make(lv, HOLDER)
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd _draw:284")
	_props.clear()
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd _draw:285")
	for g: Dictionary in st["graves"]:
		_props.prop("grave", StandIns.low_ground(lv.get(&"world") as Object, grave_at(lv, int(g["at"])), 0.6), 0.0, true)
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd _draw:287")
	if not day_now:
		return                                  # the cradle goes in at dusk
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd _draw:289")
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
	var zzt := Time.get_ticks_usec()
	if text == "":
		return
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd _say:306")
	last_text = text
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd _say:307")
	var hud: Variant = lv.get(&"hud")
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd _say:308")
	if hud != null and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", text)


## The news this slot has not had: the day's own, one a beat; older than a day, all in one line.
func _tell(lv: Node, st: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var slot := str(_slot(lv))
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd _tell:315")
	var seen := int((st["seen"] as Dictionary).get(slot, 0))
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd _tell:316")
	var fresh := (st["news"] as Array).filter(func(x: Dictionary) -> bool: return int(x["id"]) > seen)
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd _tell:317")
	if fresh.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd _tell:319")
	_quiet = NEWS_S
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd _tell:320")
	var d := today(lv)
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd _tell:321")
	var old: Array = []
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd _tell:322")
	for x: Dictionary in fresh:
		if d - int(x["day"]) > 1:
			old.append(x)
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd _tell:325")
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
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd _tell:336")
	var x: Dictionary = fresh[0]
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd _tell:337")
	(st["seen"] as Dictionary)[slot] = int(x["id"])
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd _tell:338")
	var t := news_words(st, x, false)
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd _tell:339")
	_say(lv, t)
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd _tell:340")
	_journal(lv, x, t)


static func _journal(lv: Node, x: Dictionary, text: String) -> void:
	var zzt := Time.get_ticks_usec()
	var title := TownLives.word("journal_" + String(x["kind"]))
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd _journal:345")
	var s: Variant = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd _journal:346")
	if title == "" or text == "" or s == null or (s as Object).get(&"surfaces") == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd _journal:348")
	s.surfaces.submit(_slot(lv), &"add_journal", {"kind": &"town", "title": title, "body": text})
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd _journal:349")
	s.surfaces.flush()


## One piece of news in words: in full, or in a few for the line that sums up an absence. "" when it is stale.
static func news_words(st: Dictionary, x: Dictionary, brief: bool) -> String:
	var zzt := Time.get_ticks_usec()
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
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd news_words:379")
	return ""


static func cause(f: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	return String((TownLives.cfg()["causes"] as Dictionary).get(String(f["cause"]), "")).replace("their", "her" if String(f["sex"]) == "f" else "his")


static func _birth_words(b: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"first": String(b.get("first", "")), "parent": String(b["parent"]), "pfirst": String(b["parent"]).get_slice(" ", 0),
		"child": "daughter" if String(b.get("sex", "")) == "f" else "son"}


# ------------------------------------------------------------------ talk

## ValleyTalk._decorate's hook: one line of the town's lives as a talk opens, each matter once a speaker.
static func talk_decorate(talk: ResidentTalk, resp: Dictionary, npc: int, opening: bool) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not opening or bool(resp.get("closed", false)):
		return resp
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd talk_decorate:397")
	var lv := talk.host_node()
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd talk_decorate:398")
	var st := lives(lv)
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd talk_decorate:399")
	if st.is_empty() or AwayTown.is_away(lv):
		return resp
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd talk_decorate:401")
	var said := line_for(lv, st, talk.player_slot, npc)
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd talk_decorate:402")
	if said == "":
		return resp
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd talk_decorate:404")
	var lines: Array = resp.get("lines", [])
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd talk_decorate:405")
	lines.append({"who": npc, "text": said, "kind": "lives"})
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd talk_decorate:406")
	resp["lines"] = lines
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd talk_decorate:407")
	return resp


static func line_for(lv: Node, st: Dictionary, slot: int, npc: int) -> String:
	var zzt := Time.get_ticks_usec()
	var dl := _deeds(lv)
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd line_for:412")
	var who: Dictionary = (dl.store.extra as Dictionary).get(npc, {})
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd line_for:413")
	var key := String(who.get("key", ""))
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd line_for:414")
	if String(who.get("age_band", "")) == "child":
		return ""
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd line_for:416")
	var said: Dictionary = st["said"]
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd line_for:417")
	var post: Dictionary = (st["posts"] as Dictionary).get(key, {})
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd line_for:418")
	if not post.is_empty() and String(post["late"]) != "" and _once(said, int(post["n"]), slot, npc, "heir"):
		var op := int(dl.store.opinion(npc, dl.person_of(slot)))
		return _spoken(lv, slot, npc, "heir_warm" if op >= 60 else ("heir_cold" if op <= -60 else "heir_plain"), {"late": String(post["late"]), "hfirst": String(post["first"])})
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd line_for:421")
	var dead := (st["funerals"] as Array).duplicate()
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd line_for:422")
	dead.reverse()                              # the newest first
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd line_for:423")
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
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd line_for:440")
	for b: Dictionary in st["babies"]:
		if _once(said, int(b["n"]), slot, npc, "birth"):
			return _spoken(lv, slot, npc, "birth_self" if String(b["key"]) == key else "birth_other", _birth_words(b))
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd line_for:443")
	for x: Dictionary in st["expect"]:
		if _once(said, int(x["n"]), slot, npc, "expect"):
			return _spoken(lv, slot, npc, "expect_self" if String(x["key"]) == key else "expect_other", _birth_words(x))
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd line_for:446")
	return ""


static func _once(said: Dictionary, n: int, slot: int, npc: int, what: String) -> bool:
	var zzt := Time.get_ticks_usec()
	var k := "%d:%d:%d:%s" % [n, slot, npc, what]
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd _once:451")
	if said.has(k):
		return false
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd _once:453")
	said[k] = true
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd _once:454")
	return true


static func _spoken(lv: Node, slot: int, npc: int, pool: String, words: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var lines: Array = (TownLives.cfg()["talk"] as Dictionary)[pool]
	zzt = LoadTrace.zz(zzt, "valley_lives_life.gd _spoken:459")
	return String(LineMemory.of(lv.get(&"session") as Object).pick(slot, "lives_" + pool, lines, {"speaker": npc}).get("text", "")).format(words)
