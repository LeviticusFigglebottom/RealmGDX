class_name ValleyOwnLife
extends RefCounted
## Cloud X (docs/cloud/x/OWN_LIFE.md): a journey that takes over somebody who lives here begins in that life. He wakes where that person
## wakes, at first light; what the station needs is his by the deeds that exist (once, on a fresh journey, nothing taken from his purse);
## and a real person of that life is there, says what presses today, answers what he asks, and names one matter that truly runs. A
## ValleyLife provider. The talk is data (data/quests/talks/own_life.json) and runs on StoryScene; the words by station are the theme's
## lives/own_life.json; what is true is asked of the running game when it is said (own_life_facts.gd), the matter of the notice board
## (own_life_matter.gd).
##
## Per player slot: TownLifeLog's part `own_life` {v, group, role, pid, caller, sex, age, home, state: due | told | over, matter, title,
## answer: "" | yes | no, day, seed}. Made once, on a fresh journey (`journey.own_life`, ValleySession.boot); an older save has neither and
## plays on without it. No draws: which wording is said follows from the world's seed, the person and the day. MULTIPLAYER_READY.

const Facts := preload("res://world/ownlife/own_life_facts.gd")
const Matter := preload("res://world/ownlife/own_life_matter.gd")
const ThemeD := preload("res://themes/theme_data.gd")
const SUB := "lives/own_life.json"
const PART := "own_life"
const NAME := "own_life"
const KEY := "own_life_caller"
const SCENE := "own_life"
const SCENE_AGAIN := "own_life_again"
const SCENE_AFTER := "own_life_after"
const VERSION := 1
const EVERY_S := 0.25
const NO_HOUSES_S := 1.0              # a town that has still no house for sale by then has none (the second theme's camp)
const STANDING := ["disliked", "court_grumbles", "liked", "court_likes"]      # how he stands with those above and under him
const SAID := 2                       # things said unasked before the matter; the rest waits for his questions
const AWAKE_S := 4.0                  # he looks round before anybody speaks
const STAYS_M := 14.0                 # whoever has been heard does not vanish beside him, whatever the hour

## Tests only: a house is told of and not handed over; whoever died comes all the same; the facts are not asked.
static var planted := ""

var figure: StoryFigure = null
var _story: StoryScene = null
var _lv: Node = null
var _t := 0.0
var _placed_rig: Variant = null
var _facts: Array = []
var _awake := 0.0
var _ended := {}                      # {tick, how}: what became of the matter he left, as of that step


static func doc() -> Dictionary:
	var v: Variant = ThemeD.cached_json(SUB)
	return v if v is Dictionary else {}


static func of(lv: Node) -> ValleyOwnLife:
	var vl := ValleyLife.of(lv) if lv != null else null
	return vl.provider(NAME) as ValleyOwnLife if vl != null else null


## The town this life is lived in when that is not Belorgard: the Chronicle's id, 0 for the basin and every other journey. (WORLDGEN's
## HomePlace.of takes this over when it is there.)
static func home_sid(lv: Node) -> int:
	var s: Object = lv.get(&"session") if lv != null else null
	var j: Variant = s.get(&"journey") if s != null else null
	return String((j as Dictionary).get("home", "0")).to_int() if j is Dictionary else 0


static func _here(lv: Node) -> int:
	var h := home_sid(lv)
	return h if h != 0 else int((lv.get(&"session") as ValleySession).active_settlement_id)


## May a life of this role begin in that place? In Belorgard every one; elsewhere those whose row says from which size of place on (`from_tier`).
static func may_begin(role: String, at_home: bool, tier: int) -> bool:
	if at_home:
		return true
	var l: Dictionary = (doc().get("lives", {}) as Dictionary).get(group_of(role), {})
	return l.has("from_tier") and tier >= int(l["from_tier"])


## The Chronicle's people without the player and whoever comes to him: both have a body of their own, and would walk the street a second time.
static func without_himself(lv: Node, notables: Array) -> Array:
	if home_sid(lv) == 0 or planted == "twins":
		return notables
	var not_these := [int(((lv.get(&"session") as ValleySession).journey as Dictionary).get("person_id", 0)), String(record(lv).get("pid", "0")).to_int()]
	return notables.filter(func(n: Variant) -> bool: return not (n is Dictionary and int((n as Dictionary)["id"]) in not_these))


## The crowd's own record of that town, {} until it stands there.
static func _town_rec(lv: Node, sid: int) -> Dictionary:
	var sc := SettlementTalk.crowd_of(lv)
	for t: SettlementCrowd.Town in (sc.towns if sc != null else []):
		if int(t.rec.get("settlement_id", 0)) == sid and not t.rec.has("of"):
			return t.rec
	return {}


## The station a role belongs to ("noble", "beggar", ...), "" for one that has no beginning of its own yet.
static func group_of(role: String) -> String:
	if not ThemeTown.runs("life:" + NAME):
		return ""                         # a theme whose own town does not name it begins as it always did
	for g: String in (doc().get("lives", {}) as Dictionary):
		if role in ((doc()["lives"] as Dictionary)[g] as Dictionary).get("roles", []):
			return g
	return ""


## The kinds of shop that are his from before, the first the town has; [] for a life without one.
static func shop_of(role: String) -> Array:
	return ((doc().get("lives", {}) as Dictionary).get(group_of(role), {}) as Dictionary).get("shop", [])


static func life(rec: Dictionary) -> Dictionary:
	return (doc().get("lives", {}) as Dictionary).get(String(rec.get("group", "")), {})


## The hour such a journey opens at, `other` for everybody else's.
static func wake_hour(bg: Dictionary, other: float) -> float:
	return float(doc().get("wake_hour", other)) if bool(bg.get("takeover", false)) and group_of(String(bg.get("role", ""))) != "" else other


static func _slot(lv: Node) -> int:
	return int(lv.get(&"local_slot"))


## Where a life without a bed of its own begins its day: before its shop, else at the place its row names.
static func _place(lv: Node, rec: Dictionary) -> Vector3:
	if not (life(rec).get("shop", []) as Array).is_empty():
		var b := TownOwn.start_shop(ValleyLife.of(lv).provider("townlife"), lv)
		if b.get("pos") is Vector3:
			return b["pos"]
	if home_sid(lv) != 0:                                  # Belorgard's places are not his: in the middle of his own town
		var tr := _town_rec(lv, home_sid(lv))
		return _ground(lv, Vector3((tr["pos"] as Vector2).x, 0.0, (tr["pos"] as Vector2).y)) if not tr.is_empty() else Vector3.INF
	return TownDuty._spot(lv, {"at": life(rec).get("wakes_at", ["well", "stand", 0])})


## The slot's record, {} when he began otherwise. Never creates one.
static func record(lv: Node) -> Dictionary:
	var s: Object = lv.get(&"session") if lv != null else null
	if s == null:
		return {}
	var r: Dictionary = (TownLifeLog.of(s).slot(_slot(lv))["parts"] as Dictionary).get(PART, {})
	for k: String in ["v", "day", "age"]:                 # JSON numbers come back as floats
		if r.has(k):
			r[k] = int(r[k])
	return r


# ------------------------------------------------------------------ the first morning

func on_valley_tick(lv: Node, dt: float) -> void:
	_lv = lv
	_t -= dt
	_awake += dt
	var pa := lv.get(&"player_actor") as Node3D
	if is_instance_valid(figure) and pa != null:
		figure.tick(dt, pa.global_position)
	if _t > 0.0:
		return
	_t = EVERY_S
	var rec := record(lv)
	if rec.is_empty():
		_begin(lv)
		rec = record(lv)
	if rec.is_empty():
		return
	_stand(lv, rec)
	_talk(lv, rec)


func on_loaded(lv: Node) -> void:
	_drop(lv)
	_awake = 0.0
	_ended = {}
	if _story != null:
		_story.fresh()


func _begin(lv: Node) -> void:
	var s: ValleySession = lv.get(&"session")
	var j: Variant = s.journey if s != null else null
	if not (j is Dictionary) or String((j as Dictionary).get(PART, "")) == "" or lv.get(&"player_actor") == null:
		return
	var role := String((j as Dictionary)[PART])
	var group := group_of(role)
	if group == "" or TownDuty._residents(lv) == null or ValleyHomes.of(s) == null or (ValleyHomes.of(s).ensure_houses(lv.get(&"world")) == 0 and _awake < NO_HOUSES_S):
		return                                             # the town is not up yet: next tick
	var home := home_sid(lv)
	if home != 0 and (_town_rec(lv, home).is_empty() or (ValleyLife.of(lv).provider("townlife") as TownLife).town_of(lv, "s%d" % home).is_empty()):
		return                                             # nor is his own, far from Belorgard
	(j as Dictionary)[PART] = ""
	var rec := {"v": VERSION, "group": group, "role": role, "pid": "0", "caller": "", "sex": "m", "age": 40, "as": "anybody", "home": "", "state": "due", "matter": "", "title": "",
		"answer": "", "day": TownLife.today(lv)}
	TownLifeLog.of(s).slot(_slot(lv))["parts"][PART] = rec
	_awake = 0.0
	_hand_over(lv, rec)
	var who := _caller(s, rec, _slot(lv), _here(lv), home != 0)
	if not who.is_empty():
		rec.merge({"pid": str(int(who["id"])), "caller": String(who["name"]), "sex": String(who["sex"]), "age": int(who["age"]), "as": String(who["as"])}, true)
	_wake(lv, rec)


## What the station needs is his: a house, a horse, by the books that keep them.
func _hand_over(lv: Node, rec: Dictionary) -> void:
	var s: ValleySession = lv.get(&"session")
	var slot := _slot(lv)
	var l := life(rec)
	var homes := ValleyHomes.of(s)
	for site: Variant in (l.get("house", []) as Array if planted != "no_house" else []):
		var h := homes.house(String(site))
		if not h.is_empty() and homes.hand_down(slot, int(h["bid"])):
			rec["home"] = String(site)
			break
	var mounts := ValleyMounts.of(lv)
	if String(l.get("mount", "")) != "" and mounts != null and not mounts.owns_horse(slot):
		mounts.grant_horse(slot, String(l["mount"]), "earned")


## Who comes: {id, name, sex, age}. A servant of his house as New Journey names them (TownFolk), another beggar of the town, else the first
## grown neighbour of a role the station's row asks for. One of the common people is raised to a Person of the Chronicle, once.
## In another town only of the common people: a notable walks its streets already (`without_himself`).
static func _caller(s: ValleySession, rec: Dictionary, slot: int, sid: int, common := false) -> Dictionary:
	var ch: Object = s.chronicle
	var me := int(s.journey.get("person_id", 0))
	var pick := M6SpawnPicker.new()
	var all: Array = pick.takeover_everyone(ch, sid, slot).filter(func(c: Dictionary) -> bool: return int(c["id"]) != me and not LostPeople.is_lost(ch, int(c["id"])))
	var mine := ""
	var known := {}
	for n: Dictionary in ch.call(&"get_notables", 0):
		known[int(n["id"])] = true
		if int(n["id"]) == me:
			mine = String(n["name"])
	if common and planted != "twins":
		all = all.filter(func(c: Dictionary) -> bool: return not known.has(int(c["id"])))
	var next := 0                                                    # the heir of his own realm, whatever heirs live here besides
	for r: Dictionary in ch.call(&"get_realms"):
		if int(r.get("leader", 0)) == me:
			next = int(r.get("heir", 0))
	for want: Variant in (life(rec).get("callers", []) as Array) + ["anybody"]:      # of his own life, else a neighbour: a town has people
		for c: Dictionary in all:
			var fits := String(want) == "servant" and String(c.get("station", "")) == "servant" and String(c.get("master", "")) == mine \
				or String(want) != "servant" and String(c.get("station", "")) != "servant" and String(c["role"]) == String(want) and (String(want) != "heir" or int(c["id"]) == next) \
				or String(want) == "anybody" and not String(c["role"]) in ["ruler", "child"]
			if fits and int(c["age"]) >= 16 and TownFolk.raise(ch, sid, int(c["id"]), String(c["role"])) == "":
				return c.merged({"as": String(want)})
	return {}


## He is set down where that life wakes: by his own bed, or at the place its row names.
func _wake(lv: Node, rec: Dictionary) -> void:
	var at := _bed(lv, rec)
	if not at.is_finite():
		at = _place(lv, rec)
	if not at.is_finite():
		return
	var a := lv.get(&"player_actor") as RigActor
	(lv.get(&"world") as ValleyWorld).teleport_player(a, at + Vector3(0.0, 0.05, 0.0))
	a.velocity = Vector3.ZERO
	var to := _stands_at(lv, rec)
	if to.is_finite():
		a.face_yaw = atan2(to.x - at.x, to.z - at.z)
		var pc := lv.get(&"player_ctrl") as PlayerController
		if pc != null:
			pc.cam_yaw = a.face_yaw + PI


func _frame(lv: Node, rec: Dictionary) -> Dictionary:
	var hl := ValleyLife.of(lv).provider("property") as ValleyHomesLife
	return hl.room.frame(lv, String(rec["home"])) if hl != null and String(rec["home"]) != "" else {}


func _bed(lv: Node, rec: Dictionary) -> Vector3:
	var f := _frame(lv, rec)
	return ValleyHouseRoom.look_at_kind(f, "bed") if not f.is_empty() else Vector3.INF


## Where whoever comes stands: before he has gone out, inside his door; afterwards on its step by day, or beside where he woke.
func _stands_at(lv: Node, rec: Dictionary) -> Vector3:
	var f := _frame(lv, rec)
	if not f.is_empty():
		var inside := ValleyHouseRoom.in_house(f, (lv.get(&"player_actor") as Node3D).global_position)
		var along: Vector3 = (f["out"] as Vector3) * (-1.1 if String(rec["state"]) == "due" or inside else 1.3)
		var p := (f["door"] as Vector3) + along + (Vector3.ZERO if along.dot(f["out"]) < 0.0 else (f["side"] as Vector3) * 1.2)
		return p if along.dot(f["out"]) < 0.0 else _ground(lv, p)
	var at := _place(lv, rec)
	return _beside(lv, at) if at.is_finite() else Vector3.INF


## The ground beside `at` from where whoever stands there is seen from it: by the granary a post stood between, and nobody spoke
## to him unasked. Looked for once a place.
var _by := {}

func _beside(lv: Node, at: Vector3) -> Vector3:
	if _by.get("at", Vector3.INF) != at:
		_by = {"at": at, "pos": _ground(lv, at + Vector3(1.7, 0.0, 0.6))}
		var space := (lv.get(&"player_actor") as Node3D).get_world_3d().direct_space_state
		for i in 12:
			var turn := Vector3(1.7, 0.0, 0.6).rotated(Vector3.UP, (0.5 if i % 2 == 0 else -0.5) * float((i + 1) / 2) * 1.0)
			var p := _ground(lv, at + turn)
			var clear := absf(p.y - at.y) < 0.7
			for h: float in [0.6, 1.5]:
				clear = clear and space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * h, p + Vector3.UP * h, 1)).is_empty()
			if clear:
				_by["pos"] = p
				break
	return _by["pos"]


static func _ground(lv: Node, p: Vector3) -> Vector3:
	return Vector3(p.x, float((lv.get(&"world") as ValleyWorld).ground_y_at(p.x, p.z)), p.z)


## Whether this journey began, or is about to begin, in a life taken over.
static func begins(lv: Node) -> bool:
	var s: Object = lv.get(&"session") if lv != null else null
	var j: Variant = s.get(&"journey") if s != null else null
	return j is Dictionary and String((j as Dictionary).get(PART, "")) != "" or not record(lv).is_empty()


## Who still has his morning's word for him, and where they stand: {who, at}; {} once they have been heard, and in every other journey.
static func waits(lv: Node) -> Dictionary:
	var me := of(lv)
	var rec := record(lv)
	if me == null or rec.is_empty() or String(rec["state"]) != "due" or not is_instance_valid(me.figure):
		return {}
	return {"who": String(rec["caller"]), "at": me.figure.global_position}


# ------------------------------------------------------------------ whoever comes

## They are there on the first morning until he has heard them, and by day afterwards. Whoever died or is lost does not come.
func wanted(lv: Node, rec: Dictionary) -> bool:
	if String(rec["caller"]) == "" or String(rec["state"]) == "over" or bool(lv.get(&"_in_dungeon")):
		return false
	if not _lives(lv, int(String(rec["pid"]))):
		return planted == "dead_come"
	var h := TownLife.hour_of(lv)
	if is_instance_valid(figure) and figure.global_position.distance_to((lv.get(&"player_actor") as Node3D).global_position) < STAYS_M:
		return true
	return String(rec["state"]) == "due" or (h >= float(doc().get("day_from", 7)) and h < float(doc().get("day_until", 20)))


## Living, and not lost: a Person of the Chronicle, or, until the hour strikes on which it raises them, one of the town's common people.
## Asked once in a minute of the valley's clock.
var _alive := {}

func _lives(lv: Node, pid: int) -> bool:
	var s: ValleySession = lv.get(&"session")
	var now := int(s.chronicle.call(&"get_tick"))
	if int(_alive.get("tick", -1)) != now or int(_alive.get("pid", 0)) != pid:
		var has := func(list: Array) -> bool: return list.any(func(n: Dictionary) -> bool: return int(n["id"]) == pid)
		_alive = {"tick": now, "pid": pid, "yes": not LostPeople.is_lost(s.chronicle, pid)
			and (has.call(s.chronicle.call(&"get_notables", 0)) or has.call(s.chronicle.call(&"commoners", _here(lv))))}
	return bool(_alive["yes"])


func _stand(lv: Node, rec: Dictionary) -> void:
	var at := _stands_at(lv, rec) if wanted(lv, rec) else Vector3.INF
	if not at.is_finite():
		_drop(lv)
		return
	var me := (lv.get(&"player_actor") as Node3D).global_position
	if not is_instance_valid(figure):
		figure = StoryFigure.make("OwnLifeCaller", {"person_seed": int(String(rec["pid"])) & 0x7FFFFFFF, "lineage_seed": int(String(rec["pid"])) & 0x7FFF,
			"culture": StringName(String(_town_rec(lv, home_sid(lv)).get("culture", "hearthfolk"))), "role": StringName(String(life(rec).get("looks", "commoner"))), "wealth": StringName(String(life(rec).get("wealth", "common"))),
			"sex": StringName(String(rec["sex"])), "age_band": &"elder" if int(rec["age"]) >= 60 else &"adult"})
		(lv.get(&"world") as Node).add_child(figure)
		figure.global_position = at
	elif figure.global_position.distance_to(at) > 0.3 and me.distance_to(figure.global_position) > 14.0:
		figure.global_position = at                       # out of his sight they have gone where they wait by day
	if me.distance_to(figure.global_position) < 8.0:
		figure.face(me)
	var ts := _scene(lv).scenes()
	if ts != null and (ts.placed(_slot(lv), KEY).is_empty() or _placed_rig != figure.rig):
		_placed_rig = figure.rig
		ts.place_person(_slot(lv), KEY, String(rec["caller"]), figure, {"reach_m": 2.8, "rig": figure.rig})


func _drop(lv: Node) -> void:
	if is_instance_valid(figure):
		figure.queue_free()
	figure = null
	_placed_rig = null
	var ts := _scene(lv).scenes() if lv != null else null
	if ts != null:
		ts.remove_person(_slot(lv), KEY)


# ------------------------------------------------------------------ what they say

func _scene(lv: Node) -> StoryScene:
	if _story == null or _story.valley != lv:
		_story = StoryScene.new(lv, NAME, self, _slot(lv))
		_story.heard.connect(_on_heard)
	return _story


func _talk(lv: Node, rec: Dictionary) -> void:
	var st := _scene(lv)
	st.keep("own_life_ask", String(rec["state"]) == "told", KEY, String((doc().get("words", {}) as Dictionary).get("ask", "")), SCENE_AGAIN)
	st.tick([KEY])
	# He may go on asking after his yes or no; when that talk is over, it is over, and the later word may come.
	if String(rec["state"]) == "told" and String(rec["answer"]) != "" and not ValleyTalk.of(lv).is_open():
		st.overtaken([SCENE])


func _on_heard(scene: String, _answered: bool) -> void:
	var rec := record(_lv)
	if scene == SCENE_AFTER and not rec.is_empty():
		rec["after"] = "told"
	if scene == SCENE and not rec.is_empty() and String(rec["state"]) == "due":
		rec["state"] = "told"
		rec["named"] = not life(rec).has("more")


## What the scene asks (TalkScenes.Owner): whether it is his first morning, and every sentence that depends on the day.
func talk_fact(slot: int, name: StringName, _person_key: String) -> Variant:
	var rec := record(_lv)
	if rec.is_empty():
		return false
	match String(name):
		"due": return String(rec["state"]) == "due" and _awake >= AWAKE_S
		"came_of_it": return _came_of_it(rec)
		"call_after": return _words(rec, "call_after", 0)
		"matter_open": return String(rec["answer"]) == "" and not _matter(rec).is_empty()
		"no_matter": return _matter(rec).is_empty()
		"call": return _words(rec, "call", 0)
		"who_he_is": return _pick(rec, (life(rec).get("who", {}) as Dictionary).get(String(rec.get("as", "anybody")), [""]), 4).format(_who(rec))
		"turns": return life(rec).has("more")          # he is told in three turns; who has nothing to be told of, in one
		"stands", "more": return stands(rec, slot, String(name))
		"standing":                          # unasked one sentence of it, or that there is nothing to say
			var some := _of(rec, slot, STANDING, "")
			return some if some != "" else sentence(rec, "nobody", {}).get_slice(". ", 0).trim_suffix(".") + "."
		"pressing": return _of_first(rec, slot, ["siege", "famine", "plague", "war_new", "war", "debt"])
		"said_1", "said_2": return said(_lv, rec, slot, String(name).right(1).to_int() - 1)
		"matter": return matter_words(rec)
		"go_on", "later", "later_said", "wait", "yes", "no", "yes_said", "no_said", "none": return _words(rec, String(name), 1)
		"ask_money", "ask_home", "ask_people", "bye": return _words(rec, String(name), 0)
		"has_home": return _words(rec, "ask_home", 0) != ""
		"money": return _of(rec, slot, ["treasury", "means", "means_low", "debt"], "no_debt")
		"home": return (_of(rec, slot, ["house", "shop", "mount"], "") + " " + _arms(rec, slot)).strip_edges()
		"people": return _of(rec, slot, ["court_grumbles", "court_likes", "disliked", "liked", "wed", "wed_far", "heir", "heir_own"], "nobody")
	return false


func talk_act(slot: int, name: StringName, _person_key: String) -> Dictionary:
	var rec := record(_lv)
	match String(name):
		"take":
			var m := _matter(rec)
			if String(m.get("kind", "")) == "duty":              # whoever gives it gives it himself: the line on the screen leads to him
				rec["answer"] = "yes"
				return {"ok": true, "says": [_words(rec, "yes_said", 1)]}
			var ok: bool = not m.is_empty() and bool((_lv.get(&"session") as ValleySession).quest_board.accept(slot, String(m["quest_id"])).get("ok", false))
			rec["answer"] = "yes" if ok else ""
			return {"ok": ok, "says": [_words(rec, "yes_said" if ok else "gone", 1)]}
		"name":                              # he has asked for it: now he knows of it, and may leave it to others
			rec["named"] = true
			return {"ok": true}
		"refuse":
			rec["answer"] = "no"
			return {"ok": true, "says": [_words(rec, "no_said", 1)]}
	return {"ok": false}


## How the matter he left to others ended, told once on a later day; "" for nothing to tell.
func _came_of_it(rec: Dictionary) -> String:
	if String(rec["state"]) != "told" or String(rec["answer"]) == "yes" or (String(rec["answer"]) == "" and not bool(rec.get("named", false))) or String(rec.get("after", "")) == "told" or TownLife.today(_lv) <= int(rec["day"]):
		return ""
	var s: ValleySession = _lv.get(&"session")
	var now := int(s.chronicle.call(&"get_tick"))
	if int(_ended.get("tick", -1)) != now:               # asked several times a second, and the whole board is read for it: once in the Chronicle's step
		_ended = {"tick": now, "how": Matter.without_him(s, _slot(_lv), String(rec["matter"]))}
	var how: Dictionary = _ended["how"]
	if how.is_empty():
		return ""
	return ("%s %s" % [_words(rec, "after", 1).format({"title": String(rec["title"])}), String(how["text"]) if String(how["text"]) != "" else _words(rec, "after_none", 2)]).strip_edges()


## The matter is chosen once, when it is first asked for, and stands while it runs.
func _matter(rec: Dictionary) -> Dictionary:
	var s: ValleySession = _lv.get(&"session")
	var his_work := String((doc().get("words", {}) as Dictionary).get("duty", ""))
	if String(rec["matter"]) == "duty":
		return Matter.duty(_lv, 1, his_work) if String(rec["answer"]) == "" else {}
	for n: Dictionary in Matter.open_to(_lv, _slot(_lv)):
		if String(n["quest_id"]) == String(rec["matter"]) and not bool(n.get("accepted", false)):
			return _as_matter(s, n)
	if String(rec["matter"]) != "" or String(rec["answer"]) != "":
		return {}
	var m := Matter.pick(_lv, _slot(_lv), life(rec).get("fits", {}), his_work, life(rec).get("never", []), String(rec["caller"]))
	if not m.is_empty():
		rec["matter"] = String(m["quest_id"])
		rec["title"] = String(m["title"])
	return m


func _as_matter(s: ValleySession, n: Dictionary) -> Dictionary:
	return {"quest_id": String(n["quest_id"]), "kind": Matter.kind_of(s, _slot(_lv), n), "title": String(n["title"]), "offer": Matter.offer_of(n),
		"objective": String(n["objective"]), "days": int(n.get("days_remaining", 0)), "town": String(n.get("settlement_name", ""))}


## Its cause in this person's own words, what it says itself, and by when.
func matter_words(rec: Dictionary) -> String:
	var m := _matter(rec)
	if m.is_empty():
		return ""
	var lead: Dictionary = life(rec).get("leads", {})
	var by := int(m["days"])
	var offer := String(m["offer"]).strip_edges()
	if String(m["kind"]) in (doc().get("read_out", []) as Array):      # written by its people in their own voice: it is read to him, not said
		offer = "\"%s\"" % offer
	return ("%s %s%s" % [_pick(rec, lead.get(String(m["kind"]), lead.get("any", [""])), 2).format(_who(rec)), offer,
		" " + _pick(rec, (doc()["words"] as Dictionary)["days_one" if by == 1 else "days"], 3).format({"days": by}) if by > 0 and by < 30 else ""]).strip_edges()


# ------------------------------------------------------------------ sentences

## The `i`-th of what presses hardest, "" past the end.
func said(lv: Node, rec: Dictionary, slot: int, i: int) -> String:
	if i == 0 or _facts.is_empty():
		_facts = Facts.rows(lv, slot, String(life(rec).get("station", "")))
	var out: Array = []
	for f: Dictionary in _facts:
		var w := sentence(rec, String(f["id"]), f["with"])
		if w != "" and out.size() < SAID:
			out.append(w)
	return String(out[i]) if i < out.size() else ""


## How his house stands, in a breath: the first sentence of his life (`stands`) every word of which is so today.
func stands(rec: Dictionary, slot: int, key := "stands") -> String:
	var has := _who(rec)
	has["arms"] = Facts.arms(_lv.get(&"session"), slot)
	for f: Dictionary in Facts.rows(_lv, slot, String(life(rec).get("station", ""))):
		var with: Dictionary = f["with"]
		match String(f["id"]):
			"means", "means_low": has["sum"] = with["sum"]
			"treasury": has.merge({"chest": with["sum"], "realm": with["realm"]}, true)
			"house", "shop", "mount": has.merge(with, true)
	for t: String in life(rec).get(key, []):
		if RegEx.create_from_string("\\{([a-z_]+)\\}").search_all(t).all(func(m: RegExMatch) -> bool: return String(has.get(m.get_string(1), "")) != ""):
			return t.format(has)
	return ""


## What presses hardest of `ids` alone, "" when none of them is so.
func _of_first(rec: Dictionary, slot: int, ids: Array) -> String:
	for f: Dictionary in Facts.rows(_lv, slot, String(life(rec).get("station", ""))):
		if String(f["id"]) in ids:
			return sentence(rec, String(f["id"]), f["with"])
	return ""


func _of(rec: Dictionary, slot: int, ids: Array, other: String) -> String:
	var out: Array = []
	var of_him := false                     # somebody has an opinion of him: then it is not said that nobody has
	for f: Dictionary in Facts.rows(_lv, slot, String(life(rec).get("station", ""))):
		if String(f["id"]) in ids:
			var w := sentence(rec, String(f["id"]), f["with"])
			if w != "":
				out.append(w)
				of_him = of_him or String(f["id"]) in STANDING
	if out.size() < 2 and other != "" and not (other == "nobody" and of_him):
		out.append(sentence(rec, other, {}))
	return " ".join(PackedStringArray(out.filter(func(t: String) -> bool: return t != "")))


func _arms(rec: Dictionary, slot: int) -> String:
	var has := Facts.arms(_lv.get(&"session"), slot)
	return sentence(rec, "arms" if has != "" else "no_arms", {"arms": has})


## The fact `id` as this caller says it: the life's own wording, else the one for everybody.
func sentence(rec: Dictionary, id: String, with: Dictionary) -> String:
	var says: Dictionary = life(rec).get("says", {})
	var pool: Array = says.get(id, (doc().get("says", {}) as Dictionary).get(id, []))
	return _pick(rec, pool, hash(id) & 0xFF).format(with.merged(_who(rec)))


func _words(rec: Dictionary, key: String, salt: int) -> String:
	return _pick(rec, life(rec).get(key, (doc().get("words", {}) as Dictionary).get(key, [""])), salt).format(_who(rec))


## How they address him and how he is called.
func _who(rec: Dictionary) -> Dictionary:
	var s: ValleySession = _lv.get(&"session")
	var bg: Dictionary = s.journey.get("background", {}) if s.journey.get("background") is Dictionary else {}
	var l := life(rec)
	return {"name": String(bg.get("character_name", "")).get_slice(" of ", 0), "caller": String(rec["caller"]).get_slice(" of ", 0), "sir": String(l.get("sir_f" if String(bg.get("sex", "m")) == "f" else "sir", ""))}


func _pick(rec: Dictionary, pool: Variant, salt: int) -> String:
	if pool is String:
		return String(pool)
	var a := pool as Array
	return "" if a == null or a.is_empty() else String(a[posmod(int((_lv.get(&"session") as ValleySession).world_seed) * 7 + int(String(rec["pid"])) % 9973 + int(rec["day"]) + salt * 31, a.size())])
