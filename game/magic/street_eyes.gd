class_name StreetEyes
extends RefCounted
## Cloud SK (30 December): a spell cast among people is seen, and the street answers it (docs/cloud/sk/reach/magic_people.md). The law
## (MagicLaw) says what it costs him; this says what everybody else does. Told of every spell that leaves a player's hand and strikes
## nobody of the town (a wound has TownFighters' alarm).
##
##   mood     what the place thinks of this school, by its own law (MagicLaw.regime_here): "free" | "licensed" | "feared" | "banned";
##            by the shrine or a temple a profane or a harmful one is taken one step worse, and by an academy one step better;
##            a licence in his pocket makes "licensed" free;
##   near     whoever stands within START_M of a spell that can hurt starts back a few steps, the bold ones aside;
##   fear     where the school is feared or banned they run, the timid also from a harmful one that is allowed;
##   look     where it is free, and it harms nobody, some come nearer to see it, MOST_LOOK at once, and children first;
##   guard    has his word for a harmful one, unless the law has spoken already;
##   again    nobody answers twice within AGAIN_S, and after SEEN_OFTEN shows in a day nobody comes to look: they know it.
##
## In Belorgard they walk and run (TownFighters.runs). A country town's people live by the clock (SettlementCrowd) and answer with
## head and voice only. Two voices a cast at most, none over the law's. No RNG; per valley; nothing is saved.

const META := &"street_eyes"
const START_M := 4.5
const FEAR_M := 14.0
const LOOK_M := 16.0
const LOOK_AT_M := 3.6                 # they stop this far from him
const LOOK_S := 6.0
const HEAD_S := 5.0                    # a country town's people look round so long
const MOST_LOOK := 3
const AGAIN_S := 8.0
const SEEN_OFTEN := 4
const HOLY_M := 14.0
const ORDER := ["free", "licensed", "feared", "banned"]

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const E := preload("res://people/people_enums.gd")

## A cast taken for a wound (MagicLaw "harm") that has met nobody of the town after this long is judged as the cast it was.
const MET_S := 1.6

static var planted_no_second := false  # tests only: it is never judged then (a cast past somebody's shoulder was free of the law)
static var planted_blind := false      # tests only: nobody in the street takes notice, as until 30 December

var last: Dictionary = {}              # tests: {mood, back: [keys], fled, look, said: [lines]}
var _again: Dictionary = {}            # key -> until when they have had their answer
var _shows: Dictionary = {}            # "day" and how many shows were come to on it
var _taken: Array[Dictionary] = []     # casts taken for a wound: {lv, slot, recipe, from, to, res, until, met}
var _heads: Array[Dictionary] = []     # {crowd, key, until}: the country's people who look round


static func of(lv: Node) -> StreetEyes:
	if not lv.has_meta(META):
		lv.set_meta(META, StreetEyes.new())
	return lv.get_meta(META) as StreetEyes


## `judged`: MagicLaw.on_cast's answer.
func on_cast(lv: LivingValley, slot: int, recipe: Dictionary, pos: Vector3, judged: Dictionary) -> void:
	last = {"mood": "", "back": [], "fled": [], "look": [], "said": []}
	if planted_blind or String(judged.get("what", "")) in ["harm", "defence", "outside"] or slot != lv.local_slot or not MagicLaw.in_town(lv, pos):
		return
	var pr := lv._deeds_presenter()
	var c := ValleyMagicLife.craft(lv)
	if pr == null or c == null or lv.player_actor == null:
		return
	var harm := MagicLaw.harmful(recipe)
	var mood := mood_of(lv, slot, recipe, pos)
	last["mood"] = mood
	var quiet := String(judged.get("what", "")) in ["warned", "charged"]
	var far := MagicLaw.witness_radius(c, recipe)
	var now := Time.get_ticks_msec() / 1000.0 if lv.town_fighters() == null else lv.town_fighters()._t
	var seen: Array = []
	for o: Dictionary in pr.observers():
		var d := (o["pos"] as Vector3).distance_to(pos)
		if d <= far and bool(o.get("awake", true)) and not bool(o.get("lies", false)) and now >= float(_again.get(String(o["key"]), -INF)) and pr._los(o["pos"], pos):
			seen.append({"key": String(o["key"]), "id": int(o["id"]), "d": d})
	seen.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x.d) < float(y.d) if not is_equal_approx(x.d, y.d) else String(x.key) < String(y.key))
	_belorgard(lv, seen, mood, harm, MagicLaw.practising(lv, pos, Vector3.INF), quiet, now)
	_country(lv, pos, seen, mood, harm, quiet, now)


## What the people here think of this spell.
static func mood_of(lv: LivingValley, slot: int, recipe: Dictionary, pos: Vector3) -> String:
	var c := ValleyMagicLife.craft(lv)
	var at := ORDER.find(MagicLaw.regime_here(lv, String(recipe.get("substance", ""))))
	if at == 1 and (c.licensed(slot) or not MagicLaw.harmful(recipe)):
		at = 0
	var profane := bool(recipe.get("profane", false)) or String(recipe.get("substance", "")) == "rot"
	if String(recipe.get("substance", "")) != "sanctity" and (profane or MagicLaw.harmful(recipe)) and _by(lv, pos, ["temple", "shrine", "chapel"]):
		at += 1
	elif at in [1, 2] and _by(lv, pos, ["academy", "mages_academy", "mage_tower"]):
		at -= 1
	return ORDER[clampi(at, 0, 3)]


## Does one of these houses stand near?
static func _by(lv: LivingValley, pos: Vector3, kinds: Array) -> bool:
	var res := lv.ai_director.residents if is_instance_valid(lv.ai_director) else null
	var flat := Vector2(pos.x, pos.z)
	if res != null and "shrine" in kinds and res.places != null and res.places.has_anchor("shrine", "kneel") and res.places.anchor("shrine", "kneel").distance_to(flat) <= HOLY_M:
		return true
	var tw := _town(lv)
	if tw == null:
		return false
	for b: Dictionary in tw.rec.get("buildings", []):
		if (String(b.get("archetype", "")) in kinds or String(b.get("kind", "")) in kinds or String(b.get("role", "")) in kinds) and b.get("pos") is Vector2 and (b["pos"] as Vector2).distance_to(flat) <= HOLY_M * 2.0:
			return true
	return false


static func _town(lv: LivingValley) -> SettlementCrowd.Town:
	var life := ValleyLawLife.of(lv)
	return life.towns_of(lv).town(int(life.towns_of(lv).here().sid)) if life != null else null


# ------------------------------------------------------------------ Belorgard

func _belorgard(lv: LivingValley, seen: Array, mood: String, harm: bool, yard: bool, quiet: bool, now: float) -> void:
	var tf := lv.town_fighters()
	var res := tf._res()
	var store := tf._store()
	if res == null or store == null:
		return
	var hero := lv.player_actor.global_position
	var day := res.clock.day()
	if int(_shows.get("day", -1)) != day:
		_shows = {"day": day, "n": 0}
	var came := false
	for o: Dictionary in seen:
		var a := res.agent(String(o.key))
		if a == null or tf.in_a_fight(a) or a.hidden_as_duelist or a.summoned or res.external_hold.has(a.eid) or tf.dead.fallen().has(a.key):
			continue
		var tr: Array = store.get(&"persons")[int(o.id)].traits if int(o.id) > 0 else [0, 0, 0, 0, 0, 0, 0, 0]
		var bold := E.pole(tr, &"bold")
		if tf._is_guard(a):
			if harm and not quiet and not yard and mood != "free":
				_say(tf, a, "guard", 2)
				_again[a.key] = now + AGAIN_S
			continue
		var what := answer(mood, harm, float(o.d), bold, yard)
		if what == "look" and ((last["look"] as Array).size() >= MOST_LOOK or int(_shows["n"]) >= SEEN_OFTEN or a.phase != ValleyResidents.PH_AT and a.phase != ValleyResidents.PH_WALK):
			what = ""
		if what == "":
			continue
		_again[a.key] = now + AGAIN_S
		match what:
			"flee":
				tf._get_away(a, hero)
				(last["fled"] as Array).append(a.key)
				_say(tf, a, "fear", 3, quiet)
			"back":
				tf.step_back(a, hero)
				(last["back"] as Array).append(a.key)
				_say(tf, a, "start", 3, quiet)
			"look":
				tf.come_to_look(a, hero, LOOK_AT_M, LOOK_S)
				(last["look"] as Array).append(a.key)
				came = true
				_say(tf, a, "look", 3, quiet)
	if came:
		_shows["n"] = int(_shows["n"]) + 1


## What one who sees it does (pure): "" | "flee" | "back" | "look".
static func answer(mood: String, harm: bool, d: float, bold: int, yard := false) -> String:
	if mood in ["feared", "banned"]:
		if d <= FEAR_M and not (bold >= 30 and d > START_M):
			return "flee" if bold < 30 else "back"
		return ""
	if harm and not yard:
		if d <= START_M:
			return "flee" if bold <= -30 else "back"
		return ""
	return "look" if not harm and d <= LOOK_M and d > LOOK_AT_M else ""


func _say(tf: TownFighters, a: ValleyResidents.Agent, what: String, n: int, quiet := false) -> void:
	if quiet or (last["said"] as Array).size() >= 2:
		return
	tf._call_out(a, "magic_" + what, n)
	(last["said"] as Array).append(tf.last_said)


# ------------------------------------------------------------------ a town of the country

func _country(lv: LivingValley, pos: Vector3, seen: Array, mood: String, harm: bool, quiet: bool, now: float) -> void:
	var crowd := SettlementTalk.crowd_of(lv)
	if crowd == null:
		return
	for o: Dictionary in seen:
		var a := crowd.agent(String(o.key))
		if a == null or a.held or not a.drawn:
			continue
		var what := answer(mood, harm, float(o.d), 0)
		if what == "":
			continue
		_again[a.key] = now + AGAIN_S
		crowd.hold(a.key, true)
		a.talk_look = atan2(pos.x - a.pos.x, pos.z - a.pos.z)
		_heads.append({"crowd": crowd, "key": a.key, "until": now + HEAD_S})
		(last[{"flee": "fled", "back": "back", "look": "look"}[what]] as Array).append(a.key)
		if not quiet and (last["said"] as Array).size() < 2:
			var line := ScreenWords.w("valley.town_fighters.magic_%s_%d" % [{"flee": "fear", "back": "start", "look": "look"}[what], 1 + posmod(a.eid + int(now), 3)])
			BarkLabel.spawn(crowd, a.pos + Vector3(0.0, 1.95, 0.0), line, 3.0, 60, a.eid)
			WorldSound.utter(lv, {"id": a.eid, "sex": String(a.r.get("sex", "m"))}, line, a.pos + Vector3.UP * 1.55, true)
			(last["said"] as Array).append(line)


## This cast looks like striking one of the town; whether it does is known in a moment. `met`: TownFighters.came_to_them before it struck.
func taken_for_harm(lv: LivingValley, slot: int, recipe: Dictionary, from: Vector3, to: Vector3, res: Dictionary, met: int) -> void:
	_taken.append({"lv": weakref(lv), "slot": slot, "recipe": recipe, "from": from, "to": to, "res": res, "until": lv.town_fighters()._t + MET_S, "met": met})


func tick(now: float) -> void:
	for i in range(_taken.size() - 1, -1, -1):
		var t := _taken[i]
		var lv := (t.lv as WeakRef).get_ref() as LivingValley
		if lv == null or lv.town_fighters().came_to_them != int(t.met) or planted_no_second:
			_taken.remove_at(i)
		elif now >= float(t.until):
			_taken.remove_at(i)
			var judged := MagicLaw.on_cast(lv, int(t.slot), t.recipe, t.from, t.res, t.to)
			var ml := ValleyMagicLife.of(lv)
			if ml != null:
				ml.last_law = judged
			if String(judged["what"]) == "charged":
				lv.town_fighters().cast_charged(int((judged["rec"] as Dictionary).get("event", 0)))
			on_cast(lv, int(t.slot), t.recipe, t.from, judged)
	for i in range(_heads.size() - 1, -1, -1):
		var h := _heads[i]
		if now >= float(h.until):
			_heads.remove_at(i)
			if is_instance_valid(h.crowd):
				(h.crowd as SettlementCrowd).hold(String(h.key), false)
