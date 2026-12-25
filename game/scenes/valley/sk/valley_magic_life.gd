class_name ValleyMagicLife
extends RefCounted
## Cloud SK magic (docs/cloud/sk/MAGIC.md): the places of the walked valley where magic is learned and spells are
## written, on the interact key (a ValleyLife provider, "magic"). The rules are SpellCraft's; the words the theme's.
##   table   the writing table by the wise-woman's bench: shapes, and the writing of spells;
##   tutor   a person of the town (walked.json tutor.people, the first one alive): the schools, asked for in talk, at a
##           price that follows how they regard the learner, for a favour instead of coin, or not at all;
##   tome    a book from a stall, a chest, a grave or a story, read from the pack (ValleyGear.use, open_tome);
##   shrine  a wayside shrine: a choice on that place's own card (cloud Y's ValleyPlaces; shrine_choices, keep_vigil);
##   alley   the back alley, while the man who deals there is about.
## Each card is one step: what is here -> a school -> a shape -> plain or a flourish. Per player slot (lv.local_slot).

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const _KeyCap := preload("res://ui/kit/ui_keycap.gd")
const PROVIDER := "magic"
const SEEN_M := 5.0

var place_magic := PlaceMagic.new()   # the places of magic among the 88 and the marks they leave
var last_line := ""                # tests: the last thing said to the player
var last_law: Dictionary = {}      # tests: what the law made of the last spell cast here (MagicLaw.on_cast)
var _card: InteractionCardPresenter = null
var _step := ""                    # "place" | "school" | "form" | "flourish" | "strike" | "law" | "tome"
var _place := ""
var _school := ""
var _form := ""
var _tome := ""
var _tome_title := ""
var _at: Dictionary = {}           # place -> Vector3
var _at_world := 0
var silent_day := -1               # the day a hallowed blade was last said to be silent (SpellBinding.on_blow)
var _blade_t := 0.0                # seconds until the town next looks at the blade in his hand (SpellBinding.mind)


static func of(lv: Node) -> ValleyMagicLife:
	var _qt := ValleyLife.QB()
	var _qr: ValleyMagicLife = of_q64(lv)
	ValleyLife.QE("valley_magic_life.of", _qt)
	return _qr


static func of_q64(lv: Node) -> ValleyMagicLife:
	var vl := ValleyLife.of(lv)
	return vl.provider(PROVIDER) as ValleyMagicLife if vl != null else null


static func craft(lv: Node) -> SpellCraft:
	var _qt := ValleyLife.QB()
	var _qr: SpellCraft = craft_q64(lv)
	ValleyLife.QE("valley_magic_life.craft", _qt)
	return _qr


static func craft_q64(lv: Node) -> SpellCraft:
	return SpellCraft.of(lv.get(&"session") as Object) if lv != null and lv.get(&"session") != null else null


## place id -> where it stands (ground). Read again for each world the valley builds.
func places(lv: Node) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = places_q64(lv)
	ValleyLife.QE("valley_magic_life.places", _qt)
	return _qr


func places_q64(lv: Node) -> Dictionary:
	var world: Variant = lv.get(&"world")
	if world == null or not is_instance_valid(world) or (world as Object).get(&"landscape") == null:
		return {}
	var key := ((world as Object).get(&"landscape") as Object).get_instance_id()
	if key == _at_world and not _at.is_empty():
		return _at
	_at_world = key
	_at = {}
	var rows: Dictionary = SpellCraft.rules().get("places", {})
	for id: String in rows:
		var r: Dictionary = rows[id]
		var base: Variant = null
		if r.has("near_prop"):
			base = ValleyGroundedProps.use_point_of(lv, String(r["near_prop"]))
		elif r.has("law_place"):
			var ll := ValleyLawLife.of(lv)
			base = ll.places(lv).get(String(r["law_place"]), null) if ll != null else null
		if not (base is Vector3):
			continue
		var off: Array = r.get("offset", [0.0, 0.0])
		_at[id] = ValleyLawLife._ground(lv, Vector2((base as Vector3).x + float(off[0]), (base as Vector3).z + float(off[1])))
	return _at


func open_now(lv: Node, place: String) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = open_now_q64(lv, place)
	ValleyLife.QE("valley_magic_life.open_now", _qt)
	return _qr


func open_now_q64(lv: Node, place: String) -> bool:
	if place != "alley":
		return true
	if not craft(lv).teaches(place):
		return false
	var ll := ValleyLawLife.of(lv)
	return ll != null and ll.fence_here(lv)


# ------------------------------------------------------------------ the interact key

func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = interact_candidates_q64(lv, pos, _fwd)
	ValleyLife.QE("valley_magic_life.interact_candidates", _qt)
	return _qr


func interact_candidates_q64(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var out: Array = []
	if not _magic_on(lv):
		return out
	var pl := places(lv)
	for id: String in pl:
		var p: Vector3 = pl[id]
		if Vector2(p.x - pos.x, p.z - pos.z).length() <= SEEN_M and open_now(lv, id):
			out.append({"id": "magic:" + id, "pos": Vector3(p.x, pos.y, p.z), "fixed": true, "place": id,
				"reach": float(((SpellCraft.rules()["places"] as Dictionary)[id] as Dictionary).get("reach_m", 2.0))})
	return out


static func _magic_on(lv: Node) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _magic_on_q64(lv)
	ValleyLife.QE("valley_magic_life._magic_on", _qt)
	return _qr


static func _magic_on_q64(lv: Node) -> bool:
	var c := craft(lv)
	return c != null and not SpellCraft.silent(c.session) and c.bridge() != null and c.bridge().systems_magic_enabled and c.bridge().composer.spellmaking_mode != "off"


func interact_prompt(lv: Node, t: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = interact_prompt_q64(lv, t)
	ValleyLife.QE("valley_magic_life.interact_prompt", _qt)
	return _qr


func interact_prompt_q64(lv: Node, t: Dictionary) -> String:
	return "[@interact] " + _place_word(craft(lv), String(t.get("place", "")), "prompt")


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = use_interact_target_q64(lv, t)
	ValleyLife.QE("valley_magic_life.use_interact_target", _qt)
	return _qr


func use_interact_target_q64(lv: Node, t: Dictionary) -> bool:
	_place = String(t.get("place", ""))
	open_place(lv)
	return true


static func _place_word(c: SpellCraft, place: String, field: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _place_word_q64(c, place, field)
	ValleyLife.QE("valley_magic_life._place_word", _qt)
	return _qr


static func _place_word_q64(c: SpellCraft, place: String, field: String) -> String:
	return String(((c.words().get("places", {}) as Dictionary).get(place, {}) as Dictionary).get(field, ""))


# ------------------------------------------------------------------ a spell leaves a player's hand

## The one place every spell of a player passes once it is paid for and gone (living_valley.gd: the touch, the bolt and
## the written spells): what it does to bodies (SpellField), what the law makes of it (MagicLaw), rot's stain.
## recipe: {substance, form, modifiers, will_cost, legality_class, plain}; `plain` = one of the known staff spells, whose
## hit the projectile or touch path already deals.
static func left_hand(lv: Node, slot: int, recipe: Dictionary, from: Vector3, to: Vector3, res: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	left_hand_q64(lv, slot, recipe, from, to, res)
	ValleyLife.QE("valley_magic_life.left_hand", _qt)


static func left_hand_q64(lv: Node, slot: int, recipe: Dictionary, from: Vector3, to: Vector3, res: Dictionary) -> void:
	var c := craft(lv)
	if c == null:
		return
	if String(recipe.get("substance", "")) == "rot":
		c.note_rot(slot)
	BodyMarks.on_cast(lv, slot, recipe, bool(res.get("matter", false)) and not bool(recipe.get("plain", false)))
	var judged := MagicLaw.on_cast(lv, slot, recipe, from, res, to)
	var ml := of(lv)
	if ml != null:
		ml.last_law = judged
	SpellField.of(lv).strike(slot, recipe, from, to, bool(res.get("matter", false)))
	OldRites.on_cast(lv, slot, recipe, from, to)          # a place of magic it was laid on
	if c.spend_pouch(slot, recipe) and ml != null:
		ml._say(lv, _pw(c, "spent", {"stuff": pouch_stuff_name(c, String(recipe["substance"])).to_lower()}))
	if String(judged["what"]) in ["warned", "charged"]:
		return                              # the town has spoken over this one: the hint waits for the next cast
	if c.note_cast(slot) and _magic_on(lv):
		ValleyFirstHour.tell(lv, c.word("hint", ""), "magic_table")


## The valley's frame (ValleyLife; underground LivingValley calls it itself): what spells left on bodies and on the ground.
func on_valley_tick(lv: Node, dt: float) -> void:
	var _qt := ValleyLife.QB()
	on_valley_tick_q64(lv, dt)
	ValleyLife.QE("valley_magic_life.on_valley_tick", _qt)


func on_valley_tick_q64(lv: Node, dt: float) -> void:
	SpellField.of(lv).tick(dt)
	MagicLaw.tick(lv, dt)
	_blade_t -= dt
	if _blade_t <= 0.0:
		_blade_t = SpellBinding.mind(lv)
		OldRites.shine(lv)
	BodyMarks.of(lv).tick(lv, dt)
	place_magic.tick(lv)
	if String(lv.call(&"_active_archetype")) == "spell_staff":
		var c := craft(lv)
		if c != null:
			c.lay_spells(int(lv.get(&"local_slot")), _gear(lv))


## A written spell as it leaves the hand: with what the reagent pouch adds (SpellCraft.fed).
static func feed(lv: Node, slot: int, recipe: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = feed_q64(lv, slot, recipe)
	ValleyLife.QE("valley_magic_life.feed", _qt)
	return _qr


static func feed_q64(lv: Node, slot: int, recipe: Dictionary) -> Dictionary:
	var c := craft(lv)
	return c.fed(slot, recipe) if c != null else recipe


static func _pw(c: SpellCraft, id: String, fill: Dictionary = {}) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _pw_q64(c, id, fill)
	ValleyLife.QE("valley_magic_life._pw", _qt)
	return _qr


static func _pw_q64(c: SpellCraft, id: String, fill: Dictionary = {}) -> String:
	return c.word("pouch", id, fill)


static func pouch_stuff_name(c: SpellCraft, school: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = pouch_stuff_name_q64(c, school)
	ValleyLife.QE("valley_magic_life.pouch_stuff_name", _qt)
	return _qr


static func pouch_stuff_name_q64(c: SpellCraft, school: String) -> String:
	return String(((c.words().get("pouch", {}) as Dictionary).get("stuff", {}) as Dictionary).get(school, ""))


static func _pouch_line(c: SpellCraft, slot: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _pouch_line_q64(c, slot)
	ValleyLife.QE("valley_magic_life._pouch_line", _qt)
	return _qr


static func _pouch_line_q64(c: SpellCraft, slot: int) -> String:
	var out := PackedStringArray()
	for id: String in c.known(slot, "schools"):
		if c.pouch(slot, id) > 0:
			out.append("%s %d" % [school_name(id), c.pouch(slot, id)])
	return ", ".join(out) if not out.is_empty() else _pw(c, "empty")


## The pouch's card: each school he knows, its stuff, how much he carries and what the pouch holds of it.
func _open_pouch(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_open_pouch_q64(lv)
	ValleyLife.QE("valley_magic_life._open_pouch", _qt)


func _open_pouch_q64(lv: Node) -> void:
	var c := craft(lv)
	var slot := int(lv.get(&"local_slot"))
	var b := LoreSk.book(c.session)
	var choices: Array = []
	for id: String in c.known(slot, "schools"):
		var r := c.check_pouch(slot, id)
		if String(r["reason"]) == "not_here":
			continue
		var hint := _pw(c, "hint", {"have": r["have"], "casts": int(SpellCraft.pouch_rules()["casts"]), "now": r["now"]})
		if not bool(r["ok"]):
			hint += " " + _pw(c, String(r["reason"]), {"skill": b.word("skills", String(r["skill"])) if b != null else String(r["skill"]), "level": r["level"]})
		choices.append({"id": "pouch:" + id, "text": _pw(c, "row", {"stuff": pouch_stuff_name(c, id), "name": school_name(id)}), "enabled": bool(r["ok"]), "hint": hint})
	choices.append({"id": "back", "text": c.word("back", ""), "enabled": true, "hint": ""})
	_present(lv, "pouch", {"title": _pw(c, "menu"), "subtitle": "", "body": _pw(c, "menu_hint"), "choices": choices,
		"facts": [{"k": _pw(c, "holds"), "v": _pouch_line(c, slot)}]})


static func plain_recipe(school: String, form: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = plain_recipe_q64(school, form)
	ValleyLife.QE("valley_magic_life.plain_recipe", _qt)
	return _qr


static func plain_recipe_q64(school: String, form: String) -> Dictionary:
	return {"ok": true, "substance": school, "form": form, "modifiers": [], "plain": true,
		"legality_class": "harmful" if form == "bolt" and school != "water" else "benign"}


# ------------------------------------------------------------------ the shrine's own card (ValleyPlaces, cloud Y)

const VIGIL := "magic_vigil:"

## What a wayside shrine teaches, as choices for its card: [{id, text, hint, enabled}]; [] once it is known.
static func shrine_choices(lv: Node) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = shrine_choices_q64(lv)
	ValleyLife.QE("valley_magic_life.shrine_choices", _qt)
	return _qr


static func shrine_choices_q64(lv: Node) -> Array:
	var out: Array = []
	var c := craft(lv)
	if c == null or not _magic_on(lv):
		return out
	var slot := int(lv.get(&"local_slot"))
	for t: Dictionary in c.taught_at("shrine"):
		var id := String(t["id"])
		if c.knows(slot, String(t["kind"]), id):
			continue
		var r := c.check(slot, String(t["kind"]), id, "shrine")
		out.append({"id": VIGIL + id, "text": _place_word(c, "shrine", "vigil").format({"name": school_name(id)}), "enabled": bool(r["ok"]),
			"hint": "%s %s" % [c.word("effects", id), _cost(c, r) if bool(r["ok"]) else refusal(c, r)]})
	return out


## Takes a vigil: pays, learns, lets the hours pass. {ok, title, text} as ValleyPlaces' own outcomes are.
static func keep_vigil(lv: Node, choice_id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = keep_vigil_q64(lv, choice_id)
	ValleyLife.QE("valley_magic_life.keep_vigil", _qt)
	return _qr


static func keep_vigil_q64(lv: Node, choice_id: String) -> Dictionary:
	var c := craft(lv)
	var id := choice_id.trim_prefix(VIGIL)
	if id == PlaceMagic.ACT + "wash":
		return PlaceMagic.wash(lv)
	var r := c.learn(int(lv.get(&"local_slot")), "schools", id, "shrine")
	if bool(r["ok"]):
		ValleyLawLife.pass_minutes(lv, int(r["minutes"]))
		BodyMarks.on_vigil(lv, int(lv.get(&"local_slot")))
	return {"ok": bool(r["ok"]), "title": _place_word(c, "shrine", "title"),
		"text": c.word("learned", "", {"name": school_name(id)}) if bool(r["ok"]) else refusal(c, r)}


# ------------------------------------------------------------------ the person who teaches (ValleyTalk)

const ASK := "tutor:ask"

## Who teaches the schools here now: {key, id, name}; the first of tutor.people who is alive, {} when none is.
static func tutor_of(lv: Node) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = tutor_of_q64(lv)
	ValleyLife.QE("valley_magic_life.tutor_of", _qt)
	return _qr


static func tutor_of_q64(lv: Node) -> Dictionary:
	var s: Object = lv.get(&"session") as Object if lv != null else null
	var deeds: ValleyDeeds = s.get(&"deeds") as ValleyDeeds if s != null else null
	var st: Object = deeds.ensure() if deeds != null else null
	if st == null or not craft(lv).teaches("tutor"):
		return {}
	for key: String in SpellCraft.tutor_rules().get("people", []):
		var id := deeds.person_by_key(key)
		var p: Dictionary = (st.get(&"persons") as Dictionary).get(id, {})
		if not p.is_empty() and (int(p["flags"]) & PersonStore.E.P_ALIVE) != 0:
			return {"key": key, "id": id, "name": String(st.call(&"display_name", id))}
	return {}


## How that person stands to this slot's player (SpellCraft.tutor_terms).
static func terms_of(lv: Node, tutor: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = terms_of_q64(lv, tutor)
	ValleyLife.QE("valley_magic_life.terms_of", _qt)
	return _qr


static func terms_of_q64(lv: Node, tutor: Dictionary) -> Dictionary:
	var c := craft(lv)
	var st: Object = (c.session.get(&"deeds") as ValleyDeeds).ensure()
	var slot := int(lv.get(&"local_slot"))
	return c.tutor_terms(slot, int(st.call(&"opinion", int(tutor["id"]), ValleyTalk.of(lv).call(&"_player_person"))), MagicLaw._charged(c, slot))


## "Matron ..., by the well": who teaches and where the day has them.
static func tutor_line(lv: Node, c: SpellCraft) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = tutor_line_q64(lv, c)
	ValleyLife.QE("valley_magic_life.tutor_line", _qt)
	return _qr


static func tutor_line_q64(lv: Node, c: SpellCraft) -> String:
	var t := tutor_of(lv)
	if t.is_empty():
		return _tw(c, "none")
	var where: Dictionary = (c.words().get("tutor", {}) as Dictionary).get("where", {})
	var ai: Variant = lv.get(&"ai_director")
	var res: ValleyResidents = (ai as Object).get(&"residents") as ValleyResidents if ai != null and is_instance_valid(ai) else null
	var a := res.agent(String(t["key"])) if res != null else null
	var at := "indoors"
	if a != null and a.phase == ValleyResidents.PH_WALK:
		at = "walking"
	elif a != null and a.phase == ValleyResidents.PH_AT:
		at = a.zone if where.has(a.zone) else "walking"
	return _tw(c, "at", {"name": t["name"], "where": where.get(at, "")})


static func _tw(c: SpellCraft, id: String, fill: Dictionary = {}) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _tw_q64(c, id, fill)
	ValleyLife.QE("valley_magic_life._tw", _qt)
	return _qr


static func _tw_q64(c: SpellCraft, id: String, fill: Dictionary = {}) -> String:
	return c.word("tutor", id, fill)


static func _more_to_teach(c: SpellCraft, slot: int) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _more_to_teach_q64(c, slot)
	ValleyLife.QE("valley_magic_life._more_to_teach", _qt)
	return _qr


static func _more_to_teach_q64(c: SpellCraft, slot: int) -> bool:
	return c.by_tutor_only() or c.taught_at("tutor").any(func(t: Dictionary) -> bool: return not c.knows(slot, String(t["kind"]), String(t["id"])))


## The healer's own card (ValleyNeeds) has the interact key as often as her talk: the same row there, while `key` is the
## one who teaches and stands before him (her door's card opens without her too).
static func healer_rows(lv: Node, key: String) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = healer_rows_q64(lv, key)
	ValleyLife.QE("valley_magic_life.healer_rows", _qt)
	return _qr


static func healer_rows_q64(lv: Node, key: String) -> Array:
	var c := craft(lv)
	if c == null or not _magic_on(lv) or String(tutor_of(lv).get("key", "")) != key or not _more_to_teach(c, int(lv.get(&"local_slot"))):
		return []
	var ai: Variant = lv.get(&"ai_director")
	var res: ValleyResidents = (ai as Object).get(&"residents") as ValleyResidents if ai != null and is_instance_valid(ai) else null
	var a := res.agent(key) if res != null else null
	var me: Variant = lv.get(&"player_actor")
	if a == null or not a.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK] or me == null or (me as Node3D).global_position.distance_to(a.pos) > SEEN_M:
		return []
	return [{"id": ASK, "text": _tw(c, "ask"), "enabled": true, "hint": ""}]


static func open_tutor(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	open_tutor_q64(lv)
	ValleyLife.QE("valley_magic_life.open_tutor", _qt)


static func open_tutor_q64(lv: Node) -> void:
	var ml := of(lv)
	if ml != null:
		ml._place = "tutor"
		ml.open_place(lv)


## ValleyTalk._decorate's hook: the tutor's menu offers the lesson while there is a school of theirs left to learn.
static func talk_decorate(talk: ValleyTalk, out: Dictionary, npc: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = talk_decorate_q64(talk, out, npc)
	ValleyLife.QE("valley_magic_life.talk_decorate", _qt)
	return _qr


static func talk_decorate_q64(talk: ValleyTalk, out: Dictionary, npc: int) -> Dictionary:
	var lv: Node = talk.host
	if npc == 0 or bool(out.get("closed", false)) or not _magic_on(lv) or int(tutor_of(lv).get("id", 0)) != npc:
		return out
	var c := craft(lv)
	var menu: Array = (out.get("menu", []) as Array).duplicate()
	if not _more_to_teach(c, talk.player_slot) or menu.any(func(r: Dictionary) -> bool: return String(r["id"]) in ["family:back", ASK]):
		return out
	var at := menu.size()
	for i in menu.size():
		if String((menu[i] as Dictionary).get("id", "")) == "farewell":
			at = i
			break
	menu.insert(at, {"id": ASK, "label": _tw(c, "ask")})
	out["menu"] = menu
	return out


## ValleyTalk._scene_choice's hook: the talk closes and the lesson's card opens in its place.
static func talk_choice(talk: ValleyTalk, choice: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = talk_choice_q64(talk, choice)
	ValleyLife.QE("valley_magic_life.talk_choice", _qt)
	return _qr


static func talk_choice_q64(talk: ValleyTalk, choice: String) -> Dictionary:
	if choice != ASK:
		return {}
	(func() -> void:
		talk.close()
		open_tutor(talk.host)).call_deferred()
	return {"npc": talk.talking, "player": talk._player_person(), "speaker": talk._giver_name(talk.talking), "lines": [], "menu": [], "closed": true, "outcome": "lesson"}


## The tutor's card: what they say to one they regard so, each school with its price or their reason, a favour.
func _open_tutor(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_open_tutor_q64(lv)
	ValleyLife.QE("valley_magic_life._open_tutor", _qt)


func _open_tutor_q64(lv: Node) -> void:
	var c := craft(lv)
	var slot := int(lv.get(&"local_slot"))
	var t := tutor_of(lv)
	if t.is_empty():
		return
	var terms := terms_of(lv, t)
	var tw: Dictionary = c.words().get("tutor", {})
	var no := String(terms["refuses"])
	var choices: Array = []
	for row: Dictionary in c.taught_at("tutor"):
		var id := String(row["id"])
		if c.knows(slot, String(row["kind"]), id):
			continue
		var r := c.check(slot, String(row["kind"]), id, "tutor", terms)
		var price := _tw(c, "owed_cost", {"time": _time_words(int(r["minutes"]))}) if bool(r["owed"]) else _cost(c, r)
		choices.append({"id": "learn:%s:%s" % [row["kind"], id], "text": c.word("learn", String(row["kind"]), {"name": school_name(id)}), "enabled": bool(r["ok"]),
			"hint": "%s %s" % [c.word("effects", id), price if bool(r["ok"]) else _tutor_refusal(c, r)]})
	if no == "" and not choices.is_empty():
		var f: Dictionary = SpellCraft.tutor_rules().get("favour", {})
		var have := StationCraft.flora_count(c.session, slot, String(f.get("flora", "")))
		var open := c.favour_open(slot)
		choices.append({"id": "favour", "text": _tw(c, "favour", {"count": int(f.get("count", 0))}), "enabled": open and have >= int(f.get("count", 0)),
			"hint": String((tw["refuse"] as Dictionary).get("favour_wait", "")) if not open else (_tw(c, "favour_hint") if have >= int(f.get("count", 0)) else _tw(c, "favour_short", {"have": have, "count": int(f.get("count", 0))}))})
	if no == "" and c.by_tutor_only():
		var full := c.bridge().spellbook_of(slot).size() >= c.book_max()
		choices.append({"id": "write", "text": c.word("write", ""), "enabled": not full,
			"hint": refusal(c, {"reason": "book_full"}) if full else _cost(c, SpellCraft.rules().get("write", {}))})
	choices.append({"id": "leave", "text": c.word("back", ""), "enabled": true, "hint": ""})
	var band := int(terms["band"])
	_present(lv, "place", {"title": String(t["name"]), "subtitle": _tw(c, "subtitle"),
		"body": String((tw["refuse"] as Dictionary).get(no, "")) if no != "" else String((tw["says"] as Array)[band]), "choices": choices,
		"facts": [{"k": _tw(c, "regard"), "v": String((tw["bands"] as Array)[band])}, {"k": _tw(c, "owed"), "v": str(c.owed(slot))},
			{"k": c.word("purse", ""), "v": "%d %s" % [c.coin(slot), c.word("coin", "")]}]})


static func _tutor_refusal(c: SpellCraft, r: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _tutor_refusal_q64(c, r)
	ValleyLife.QE("valley_magic_life._tutor_refusal", _qt)
	return _qr


static func _tutor_refusal_q64(c: SpellCraft, r: Dictionary) -> String:
	var own := String(((c.words().get("tutor", {}) as Dictionary).get("refuse", {}) as Dictionary).get(String(r["reason"]), ""))
	return own if own != "" else refusal(c, r)


## Hands over the favour: the goods go, the regard warms, a lesson is owed.
func _favour(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_favour_q64(lv)
	ValleyLife.QE("valley_magic_life._favour", _qt)


func _favour_q64(lv: Node) -> void:
	var c := craft(lv)
	var slot := int(lv.get(&"local_slot"))
	var t := tutor_of(lv)
	var f: Dictionary = SpellCraft.tutor_rules().get("favour", {})
	var n := int(f.get("count", 0))
	if t.is_empty() or String(terms_of(lv, t)["refuses"]) != "" or not c.favour_open(slot) or StationCraft.flora_count(c.session, slot, String(f.get("flora", ""))) < n:
		return
	StationCraft.take_flora(c.session, slot, String(f["flora"]), n)
	((c.session.get(&"deeds") as ValleyDeeds).ensure() as PersonStore).nudge_rel(int(t["id"]), ValleyTalk.of(lv)._player_person(), int(f.get("regard", 0)), 10)
	c.note_favour(slot)
	_say(lv, _tw(c, "favour_done", {"name": t["name"]}))


# ------------------------------------------------------------------ a tome

## The page of a book of magic, opened from the pack or the quick bar: what it teaches, what it asks, and the reading.
static func open_tome(lv: Node, tome_id: String, title: String) -> void:
	var _qt := ValleyLife.QB()
	open_tome_q64(lv, tome_id, title)
	ValleyLife.QE("valley_magic_life.open_tome", _qt)


static func open_tome_q64(lv: Node, tome_id: String, title: String) -> void:
	var ml := of(lv)
	if ml == null or SpellCraft.tome(tome_id).is_empty():
		return
	ml._tome = tome_id
	ml._tome_title = title
	var orch: Variant = lv.get(&"hud_orchestrator")      # the pack he took it from is put away
	if orch != null and is_instance_valid(orch) and bool((orch as Object).call(&"is_any_modal_open")):
		(orch as Object).call(&"close_screens")
	ml._show_tome(lv)


## Why this is no place to read ("" when it is): a fight, the dark of a barrow.
static func _no_reading(lv: Node) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _no_reading_q64(lv)
	ValleyLife.QE("valley_magic_life._no_reading", _qt)
	return _qr


static func _no_reading_q64(lv: Node) -> String:
	if bool(lv.get(&"_in_dungeon")):
		return "below"
	var foes: Variant = lv.call(&"_melee_foes") if lv.has_method(&"_melee_foes") else null
	return "fight" if foes != null and is_instance_valid(foes) and bool((foes as Object).call(&"is_player_in_combat", int(lv.get(&"local_slot")))) else ""


func _show_tome(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_show_tome_q64(lv)
	ValleyLife.QE("valley_magic_life._show_tome", _qt)


func _show_tome_q64(lv: Node) -> void:
	var c := craft(lv)
	var r := c.check_tome(int(lv.get(&"local_slot")), _tome)
	var schools := String(r["kind"]) == "schools"
	var nm := school_name(String(r["id"])) if schools else form_name(String(r["id"]))
	var b := LoreSk.book(c.session)
	var asks := {"skill": b.word("skills", String(r["skill"])) if b != null else String(r["skill"]), "level": int(r["level"])}
	var no := _no_reading(lv) if bool(r["ok"]) else String(r["reason"])
	_present(lv, "tome", {"title": _tome_title, "subtitle": c.word("tome", "subtitle"),
		"body": String(((c.words().get("tome", {}) as Dictionary).get("pages", {}) as Dictionary).get(_tome, "")),
		"facts": [{"k": c.word("tome", "teaches"), "v": nm}, {"k": c.word("tome", "asks"), "v": "%s %d" % [asks["skill"], asks["level"]]}],
		"choices": [{"id": "read", "text": c.word("tome", "read"), "enabled": no == "", "hint": "%s %s" % [c.word("effects" if schools else "forms", String(r["id"])),
				c.word("tome", "read_hint", {"time": _time_words(int(r["minutes"]))}) if no == "" else c.word("tome", no, asks)]},
			{"id": "leave", "text": c.word("tome", "close"), "enabled": true, "hint": ""}]})


func _read(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_read_q64(lv)
	ValleyLife.QE("valley_magic_life._read", _qt)


func _read_q64(lv: Node) -> void:
	var c := craft(lv)
	if _no_reading(lv) != "":
		return
	var r := c.read_tome(int(lv.get(&"local_slot")), _tome)
	if not bool(r["ok"]):
		return
	ValleyLawLife.pass_minutes(lv, int(r["minutes"]))
	_say(lv, c.word("tome", "learned", {"name": school_name(String(r["id"])) if String(r["kind"]) == "schools" else form_name(String(r["id"]))}))


# ------------------------------------------------------------------ names

static func _names(section: String, id: String, field: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _names_q64(section, id, field)
	ValleyLife.QE("valley_magic_life._names", _qt)
	return _qr


static func _names_q64(section: String, id: String, field: String) -> String:
	var d: Variant = DataPacks.theme_json("magic/schools.json")
	var r: Dictionary = ((d as Dictionary).get(section, {}) as Dictionary).get(id, {}) if d is Dictionary else {}
	return String(r.get(field, id.capitalize()))


static func school_name(id: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = school_name_q64(id)
	ValleyLife.QE("valley_magic_life.school_name", _qt)
	return _qr


static func school_name_q64(id: String) -> String:
	return _names("schools", id, "substance")


static func form_name(id: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = form_name_q64(id)
	ValleyLife.QE("valley_magic_life.form_name", _qt)
	return _qr


static func form_name_q64(id: String) -> String:
	return _names("forms", id, "name")


## A written spell's name as the HUD and the cards say it: "Frost Fan", "Hush Rot Dart".
static func spell_name(recipe: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = spell_name_q64(recipe)
	ValleyLife.QE("valley_magic_life.spell_name", _qt)
	return _qr


static func spell_name_q64(recipe: Dictionary) -> String:
	var parts := PackedStringArray()
	for m: Variant in recipe.get("modifiers", []):
		parts.append(_names("modifiers", String(m), "name"))
	parts.append(school_name(String(recipe.get("substance", ""))))
	parts.append(form_name(String(recipe.get("form", ""))))
	return " ".join(parts)


static func _time_words(m: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _time_words_q64(m)
	ValleyLife.QE("valley_magic_life._time_words", _qt)
	return _qr


static func _time_words_q64(m: int) -> String:
	if m < 60:
		return ScreenWords.w("valley.magic_life.minutes", {"n": m})
	return ScreenWords.w("valley.craft_stations.an_hour") if m == 60 else ScreenWords.w("valley.magic_life.hours", {"n": int(round(m / 60.0))})


static func refusal(c: SpellCraft, r: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = refusal_q64(c, r)
	ValleyLife.QE("valley_magic_life.refusal", _qt)
	return _qr


static func refusal_q64(c: SpellCraft, r: Dictionary) -> String:
	var why := String(r.get("reason", ""))
	var b := LoreSk.book(c.session)
	var sk := String(r.get("skill", ""))
	var line := c.word("refuse", why, {"skill": b.word("skills", sk) if b != null and sk != "" else sk.capitalize(),
		"level": int(r.get("level", SpellCraft.rules().get("flourish_level", 0))), "price": int(r.get("price_cp", 0)),
		"coin": c.word("coin", ""), "max": c.book_max()})
	return line if line != "" else UiStrings.new().tr_key("error.spell." + why)


# ------------------------------------------------------------------ the cards

func _present(lv: Node, step: String, spec: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_present_q64(lv, step, spec)
	ValleyLife.QE("valley_magic_life._present", _qt)


func _present_q64(lv: Node, step: String, spec: Dictionary) -> void:
	_step = step
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "MagicCardPresenter"
		lv.add_child(_card)
		_card.choice_selected.connect(_on_choice.bind(weakref(lv)))
		_card.dismissed.connect(func() -> void: _step = "")
	var orch: Variant = lv.get(&"hud_orchestrator")
	_card.bind(orch if orch != null and is_instance_valid(orch) else null, int(lv.get(&"local_slot")))
	spec["show_hints"] = true
	spec["realm_material"] = "manuscript"
	_card.present(spec)


func close_card() -> void:
	var _qt := ValleyLife.QB()
	close_card_q64()
	ValleyLife.QE("valley_magic_life.close_card", _qt)


func close_card_q64() -> void:
	if _card != null and is_instance_valid(_card):
		_card.dismiss()
	_step = ""


func card() -> InteractionCardPresenter:
	var _qt := ValleyLife.QB()
	var _qr: InteractionCardPresenter = card_q64()
	ValleyLife.QE("valley_magic_life.card", _qt)
	return _qr


func card_q64() -> InteractionCardPresenter:
	return _card if _card != null and is_instance_valid(_card) and _card.is_open() else null


func step() -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = step_q64()
	ValleyLife.QE("valley_magic_life.step", _qt)
	return _qr


func step_q64() -> String:
	return _step


func _names_line(c: SpellCraft, slot: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _names_line_q64(c, slot)
	ValleyLife.QE("valley_magic_life._names_line", _qt)
	return _qr


func _names_line_q64(c: SpellCraft, slot: int) -> String:
	var out := PackedStringArray()
	for id: String in c.known(slot, "schools"):
		out.append(school_name(id))
	for id: String in c.known(slot, "forms"):
		out.append(form_name(id))
	return ", ".join(out)


func _book_line(c: SpellCraft, slot: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _book_line_q64(c, slot)
	ValleyLife.QE("valley_magic_life._book_line", _qt)
	return _qr


func _book_line_q64(c: SpellCraft, slot: int) -> String:
	var out := PackedStringArray()
	for r: Dictionary in c.bridge().spellbook_of(slot):
		out.append(spell_name(r))
	return ", ".join(out) if not out.is_empty() else c.word("book_empty", "")


func open_place(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	open_place_q64(lv)
	ValleyLife.QE("valley_magic_life.open_place", _qt)


func open_place_q64(lv: Node) -> void:
	if _place == "tutor":
		_open_tutor(lv)
		return
	var c := craft(lv)
	var slot := int(lv.get(&"local_slot"))
	var choices: Array = []
	if _place == "table" and _gear(lv) != null and _gear(lv).spells().is_empty():
		choices.append({"id": "staff", "text": c.word("staff", ""), "enabled": c.coin(slot) >= c.staff_price(),
			"hint": c.word("staff_hint", "", {"price": c.staff_price(), "coin": c.word("coin", "")})})
	if _place == "table":
		var full := c.bridge().spellbook_of(slot).size() >= c.book_max()
		var w: Dictionary = SpellCraft.rules().get("write", {})
		var alone := not c.by_tutor_only()
		choices.append({"id": "write", "text": c.word("write", ""), "enabled": alone and not full,
			"hint": _tw(c, "write_with", {"who": tutor_line(lv, c)}) if not alone else (refusal(c, {"reason": "book_full"}) if full else _cost(c, w))})
		if not c.bridge().spellbook_of(slot).is_empty():       # (nobody is told of powders before he has a spell to feed)
			choices.append({"id": "pouch", "text": _pw(c, "menu"), "enabled": true, "hint": _pw(c, "menu_hint")})
		choices.append({"id": "law", "text": c.word("law", "ask"), "enabled": true, "hint": MagicLaw.summary(c)})
	for t: Dictionary in c.taught_at(_place):
		var kind := String(t["kind"])
		var id := String(t["id"])
		if c.knows(slot, kind, id):
			continue
		var r := c.check(slot, kind, id, _place)
		var nm := school_name(id) if kind == "schools" else form_name(id)
		var tells := c.word("effects" if kind == "schools" else "forms", id)
		choices.append({"id": "learn:%s:%s" % [kind, id], "text": c.word("learn", kind, {"name": nm}), "enabled": bool(r["ok"]),
			"hint": "%s %s" % [tells, _cost(c, r) if bool(r["ok"]) else refusal(c, r)]})
	if _place == "table" and not c.bridge().spellbook_of(slot).is_empty():
		choices.append({"id": "strike", "text": c.word("strike_menu", ""), "enabled": true, "hint": ""})
	if _place == "table":
		choices.append_array(SpellBindingCard.rows(c, slot))
	var facts := [{"k": c.word("know", ""), "v": _names_line(c, slot)}, {"k": c.word("book", ""), "v": _book_line(c, slot)},
		{"k": c.word("purse", ""), "v": "%d %s" % [c.coin(slot), c.word("coin", "")]}]
	if _place == "table":
		facts.append({"k": _tw(c, "teaches"), "v": tutor_line(lv, c)})
	_present(lv, "place", {"title": _place_word(c, _place, "title"), "subtitle": _place_word(c, _place, "subtitle"),
		"body": _place_word(c, _place, "body"), "choices": choices, "facts": facts})


static func _gear(lv: Node) -> PlayerGear:
	var _qt := ValleyLife.QB()
	var _qr: PlayerGear = _gear_q64(lv)
	ValleyLife.QE("valley_magic_life._gear", _qt)
	return _qr


static func _gear_q64(lv: Node) -> PlayerGear:
	var g: Variant = lv.get(&"valley_gear")
	return (g as ValleyGear).gear if g is ValleyGear and is_instance_valid(g) else null


static func _cost(c: SpellCraft, r: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _cost_q64(c, r)
	ValleyLife.QE("valley_magic_life._cost", _qt)
	return _qr


static func _cost_q64(c: SpellCraft, r: Dictionary) -> String:
	return c.word("cost", "", {"price": int(r.get("price_cp", 0)), "coin": c.word("coin", ""), "time": _time_words(int(r.get("minutes", 0)))}) + "."


## The town's rule on magic, school by school, before anyone breaks it (MagicLaw).
func _open_law(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_open_law_q64(lv)
	ValleyLife.QE("valley_magic_life._open_law", _qt)


func _open_law_q64(lv: Node) -> void:
	var c := craft(lv)
	var facts := MagicLaw.table_facts(c)
	facts.append({"k": c.word("law", "licence"), "v": MagicLaw.licence_line(c, int(lv.get(&"local_slot")))})
	_present(lv, "law", {"title": c.word("law", "title"), "subtitle": c.word("law", "subtitle"), "body": c.word("law", "body"),
		"facts": facts, "choices": [{"id": "back", "text": c.word("back", ""), "enabled": true, "hint": ""}]})


## The writing steps: a school, a shape, plain or a flourish.
func _open_step(lv: Node, which: String) -> void:
	var _qt := ValleyLife.QB()
	_open_step_q64(lv, which)
	ValleyLife.QE("valley_magic_life._open_step", _qt)


func _open_step_q64(lv: Node, which: String) -> void:
	var c := craft(lv)
	var slot := int(lv.get(&"local_slot"))
	var choices: Array = []
	match which:
		"school":
			for id: String in c.known(slot, "schools"):
				choices.append({"id": "school:" + id, "text": school_name(id), "enabled": true, "hint": c.word("effects", id)})
		"form":
			for id: String in c.known(slot, "forms"):
				var rec := c.bridge().compose_for_slot(slot, _school, id, [], {"rank": SpellCraft.rank_of(id, []), "with_tutor": true}, false)
				var ok := bool(rec.get("ok", false))
				choices.append({"id": "form:" + id, "text": form_name(id), "enabled": ok,
					"hint": ScreenWords.w("valley.magic_life.form_and_will", {"form": c.word("forms", id), "cost": int(rec.get("will_cost", 0))}) if ok else refusal(c, {"reason": String(rec.get("error", ""))})})
		"flourish":
			choices.append({"id": "mod:", "text": c.word("plain", ""), "enabled": true, "hint": ""})
			for id: String in c.flourishes(slot, _school, _form):
				var rec := c.bridge().compose_for_slot(slot, _school, _form, [id], {"rank": SpellCraft.rank_of(_form, [id]), "with_tutor": true}, false)
				choices.append({"id": "mod:" + id, "text": _names("modifiers", id, "name"), "enabled": true, "hint": ScreenWords.w("valley.magic_life.will", {"cost": int(rec.get("will_cost", 0))})})
		"strike":
			var i := 0
			for r: Dictionary in c.bridge().spellbook_of(slot):
				choices.append({"id": "strike:%d" % i, "text": c.word("strike_out", "", {"name": spell_name(r)}), "enabled": true, "hint": ""})
				i += 1
	choices.append({"id": "back", "text": c.word("back", ""), "enabled": true, "hint": ""})
	var so_far := " ".join(PackedStringArray([school_name(_school) if which in ["form", "flourish"] else "", form_name(_form) if which == "flourish" else ""])).strip_edges()
	_present(lv, which, {"title": c.word("strike_menu" if which == "strike" else "write", ""), "subtitle": so_far,
		"body": _place_word(c, _place, "body") if which == "school" else "", "choices": choices,
		"facts": [{"k": c.word("book", ""), "v": _book_line(c, slot)}]})


func _on_choice(id: String, lv_ref: WeakRef) -> void:
	var _qt := ValleyLife.QB()
	_on_choice_q64(id, lv_ref)
	ValleyLife.QE("valley_magic_life._on_choice", _qt)


func _on_choice_q64(id: String, lv_ref: WeakRef) -> void:
	var lv: Node = lv_ref.get_ref() as Node
	if lv == null or not is_instance_valid(lv):
		return
	var c := craft(lv)
	var slot := int(lv.get(&"local_slot"))
	close_card()
	if id.get_slice("|", 0) in SpellBindingCard.IDS:
		SpellBindingCard.choose(self, lv, id)
		return
	var part := id.split(":")
	match part[0]:
		"staff":
			var bought := c.buy_staff(slot, _gear(lv))
			_say(lv, c.word("staff_bought", "") if bool(bought["ok"]) else refusal(c, bought))
		"write":
			_open_step(lv, "school")
		"strike":
			if part.size() < 2:
				_open_step(lv, "strike")
				return
			var gone := c.bridge().forget_composed(slot, int(part[1]))
			_reselect(lv)
			_say(lv, c.word("struck", "", {"name": spell_name(gone)}))
			open_place(lv)
		"back":
			open_place(lv)
		"law":
			_open_law(lv)
		"pouch":
			if part.size() > 1:
				var f := c.fill_pouch(slot, part[1])
				if bool(f["ok"]):
					_say(lv, _pw(c, "filled", {"stuff": pouch_stuff_name(c, part[1]), "now": f["now"], "name": school_name(part[1])}))
			_open_pouch(lv)
		"school":
			_school = part[1]
			_open_step(lv, "form")
		"form":
			_form = part[1]
			if c.flourishes(slot, _school, _form).is_empty():
				_write(lv, c, slot, [])
			else:
				_open_step(lv, "flourish")
		"mod":
			_write(lv, c, slot, [part[1]] if part[1] != "" else [])
		"favour":
			_favour(lv)
			open_place(lv)
		"read":
			_read(lv)
		"learn":
			var t := tutor_of(lv) if _place == "tutor" else {}
			var r := c.learn(slot, part[1], part[2], _place, terms_of(lv, t) if not t.is_empty() else {})
			if not bool(r["ok"]):
				_say(lv, _tutor_refusal(c, r) if _place == "tutor" else refusal(c, r))
				return
			ValleyLawLife.pass_minutes(lv, int(r["minutes"]))
			var nm := school_name(part[2]) if part[1] == "schools" else form_name(part[2])
			_say(lv, _tw(c, "learned", {"name": t["name"], "school": nm}) if not t.is_empty() else c.word("learned", "", {"name": nm}))
			if t.is_empty():
				open_place(lv)      # (a lesson has taken its hour, and the day has moved the teacher on)


func _write(lv: Node, c: SpellCraft, slot: int, mods: Array) -> void:
	var _qt := ValleyLife.QB()
	_write_q64(lv, c, slot, mods)
	ValleyLife.QE("valley_magic_life._write", _qt)


func _write_q64(lv: Node, c: SpellCraft, slot: int, mods: Array) -> void:
	var r := c.write(slot, _school, _form, mods)
	if not bool(r["ok"]):
		_say(lv, refusal(c, r))
		return
	ValleyLawLife.pass_minutes(lv, int(r["minutes"]))
	_say(lv, c.word("written", "", {"name": spell_name(r["recipe"])}))


## The hand's choice counts written spells after the known ones: a spell struck out may have been in it.
func _reselect(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_reselect_q64(lv)
	ValleyLife.QE("valley_magic_life._reselect", _qt)


func _reselect_q64(lv: Node) -> void:
	var sp: Variant = lv.get(&"_spells")
	if sp is ValleySpellCaster and is_instance_valid(sp):
		(sp as ValleySpellCaster).selection[int(lv.get(&"local_slot"))] = 0


func _say(lv: Node, line: String) -> void:
	var _qt := ValleyLife.QB()
	_say_q64(lv, line)
	ValleyLife.QE("valley_magic_life._say", _qt)


func _say_q64(lv: Node, line: String) -> void:
	if line == "":
		return
	for m: RegExMatch in RegEx.create_from_string("\\[@(\\w+)\\]").search_all(line):
		line = line.replace(m.get_string(), _KeyCap.action_text(StringName(m.get_string(1)), _KeyCap.pad_connected()))
	last_line = line
	var hud: Variant = lv.get(&"hud")
	if hud != null and is_instance_valid(hud) and hud.has_method(&"show_toast"):
		hud.call(&"show_toast", line)
