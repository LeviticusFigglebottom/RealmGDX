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
	var zzt := Time.get_ticks_usec()
	var vl := ValleyLife.of(lv)
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd of:36")
	return vl.provider(PROVIDER) as ValleyMagicLife if vl != null else null


static func craft(lv: Node) -> SpellCraft:
	var zzt := Time.get_ticks_usec()
	return SpellCraft.of(lv.get(&"session") as Object) if lv != null and lv.get(&"session") != null else null


## place id -> where it stands (ground). Read again for each world the valley builds.
func places(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var world: Variant = lv.get(&"world")
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd places:46")
	if world == null or not is_instance_valid(world) or (world as Object).get(&"landscape") == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd places:48")
	var key := ((world as Object).get(&"landscape") as Object).get_instance_id()
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd places:49")
	if key == _at_world and not _at.is_empty():
		return _at
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd places:51")
	_at_world = key
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd places:52")
	_at = {}
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd places:53")
	var rows: Dictionary = SpellCraft.rules().get("places", {})
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd places:54")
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
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd places:66")
	return _at


func open_now(lv: Node, place: String) -> bool:
	var zzt := Time.get_ticks_usec()
	if place != "alley":
		return true
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd open_now:72")
	if not craft(lv).teaches(place):
		return false
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd open_now:74")
	var ll := ValleyLawLife.of(lv)
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd open_now:75")
	return ll != null and ll.fence_here(lv)


# ------------------------------------------------------------------ the interact key

func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd interact_candidates:82")
	if not _magic_on(lv):
		return out
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd interact_candidates:84")
	var pl := places(lv)
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd interact_candidates:85")
	for id: String in pl:
		var p: Vector3 = pl[id]
		if Vector2(p.x - pos.x, p.z - pos.z).length() <= SEEN_M and open_now(lv, id):
			out.append({"id": "magic:" + id, "pos": Vector3(p.x, pos.y, p.z), "fixed": true, "place": id,
				"reach": float(((SpellCraft.rules()["places"] as Dictionary)[id] as Dictionary).get("reach_m", 2.0))})
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd interact_candidates:90")
	return out


static func _magic_on(lv: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	var c := craft(lv)
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _magic_on:95")
	return c != null and not SpellCraft.silent(c.session) and c.bridge() != null and c.bridge().systems_magic_enabled and c.bridge().composer.spellmaking_mode != "off"


func interact_prompt(lv: Node, t: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	return "[@interact] " + _place_word(craft(lv), String(t.get("place", "")), "prompt")


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	_place = String(t.get("place", ""))
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd use_interact_target:104")
	open_place(lv)
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd use_interact_target:105")
	return true


static func _place_word(c: SpellCraft, place: String, field: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String(((c.words().get("places", {}) as Dictionary).get(place, {}) as Dictionary).get(field, ""))


# ------------------------------------------------------------------ a spell leaves a player's hand

## The one place every spell of a player passes once it is paid for and gone (living_valley.gd: the touch, the bolt and
## the written spells): what it does to bodies (SpellField), what the law makes of it (MagicLaw), rot's stain.
## recipe: {substance, form, modifiers, will_cost, legality_class, plain}; `plain` = one of the known staff spells, whose
## hit the projectile or touch path already deals.
static func left_hand(lv: Node, slot: int, recipe: Dictionary, from: Vector3, to: Vector3, res: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var c := craft(lv)
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd left_hand:120")
	if c == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd left_hand:122")
	if String(recipe.get("substance", "")) == "rot":
		c.note_rot(slot)
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd left_hand:124")
	BodyMarks.on_cast(lv, slot, recipe, bool(res.get("matter", false)) and not bool(recipe.get("plain", false)))
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd left_hand:125")
	var judged := MagicLaw.on_cast(lv, slot, recipe, from, res, to)
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd left_hand:126")
	var ml := of(lv)
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd left_hand:127")
	if ml != null:
		ml.last_law = judged
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd left_hand:129")
	SpellField.of(lv).strike(slot, recipe, from, to, bool(res.get("matter", false)))
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd left_hand:130")
	OldRites.on_cast(lv, slot, recipe, from, to)          # a place of magic it was laid on
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd left_hand:131")
	if c.spend_pouch(slot, recipe) and ml != null:
		ml._say(lv, _pw(c, "spent", {"stuff": pouch_stuff_name(c, String(recipe["substance"])).to_lower()}))
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd left_hand:133")
	if String(judged["what"]) in ["warned", "charged"]:
		return                              # the town has spoken over this one: the hint waits for the next cast
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd left_hand:135")
	if c.note_cast(slot) and _magic_on(lv):
		ValleyFirstHour.tell(lv, c.word("hint", ""), "magic_table")


## The valley's frame (ValleyLife; underground LivingValley calls it itself): what spells left on bodies and on the ground.
func on_valley_tick(lv: Node, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	SpellField.of(lv).tick(dt)
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd on_valley_tick:142")
	MagicLaw.tick(lv, dt)
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd on_valley_tick:143")
	_blade_t -= dt
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd on_valley_tick:144")
	if _blade_t <= 0.0:
		_blade_t = SpellBinding.mind(lv)
		OldRites.shine(lv)
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd on_valley_tick:147")
	BodyMarks.of(lv).tick(lv, dt)
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd on_valley_tick:148")
	place_magic.tick(lv)
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd on_valley_tick:149")
	if String(lv.call(&"_active_archetype")) == "spell_staff":
		var c := craft(lv)
		if c != null:
			c.lay_spells(int(lv.get(&"local_slot")), _gear(lv))


## A written spell as it leaves the hand: with what the reagent pouch adds (SpellCraft.fed).
static func feed(lv: Node, slot: int, recipe: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var c := craft(lv)
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd feed:158")
	return c.fed(slot, recipe) if c != null else recipe


static func _pw(c: SpellCraft, id: String, fill: Dictionary = {}) -> String:
	var zzt := Time.get_ticks_usec()
	return c.word("pouch", id, fill)


static func pouch_stuff_name(c: SpellCraft, school: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String(((c.words().get("pouch", {}) as Dictionary).get("stuff", {}) as Dictionary).get(school, ""))


static func _pouch_line(c: SpellCraft, slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	var out := PackedStringArray()
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _pouch_line:171")
	for id: String in c.known(slot, "schools"):
		if c.pouch(slot, id) > 0:
			out.append("%s %d" % [school_name(id), c.pouch(slot, id)])
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _pouch_line:174")
	return ", ".join(out) if not out.is_empty() else _pw(c, "empty")


## The pouch's card: each school he knows, its stuff, how much he carries and what the pouch holds of it.
func _open_pouch(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var c := craft(lv)
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _open_pouch:180")
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _open_pouch:181")
	var b := LoreSk.book(c.session)
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _open_pouch:182")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _open_pouch:183")
	for id: String in c.known(slot, "schools"):
		var r := c.check_pouch(slot, id)
		if String(r["reason"]) == "not_here":
			continue
		var hint := _pw(c, "hint", {"have": r["have"], "casts": int(SpellCraft.pouch_rules()["casts"]), "now": r["now"]})
		if not bool(r["ok"]):
			hint += " " + _pw(c, String(r["reason"]), {"skill": b.word("skills", String(r["skill"])) if b != null else String(r["skill"]), "level": r["level"]})
		choices.append({"id": "pouch:" + id, "text": _pw(c, "row", {"stuff": pouch_stuff_name(c, id), "name": school_name(id)}), "enabled": bool(r["ok"]), "hint": hint})
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _open_pouch:191")
	choices.append({"id": "back", "text": c.word("back", ""), "enabled": true, "hint": ""})
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _open_pouch:192")
	_present(lv, "pouch", {"title": _pw(c, "menu"), "subtitle": "", "body": _pw(c, "menu_hint"), "choices": choices,
		"facts": [{"k": _pw(c, "holds"), "v": _pouch_line(c, slot)}]})


static func plain_recipe(school: String, form: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"ok": true, "substance": school, "form": form, "modifiers": [], "plain": true,
		"legality_class": "harmful" if form == "bolt" and school != "water" else "benign"}


# ------------------------------------------------------------------ the shrine's own card (ValleyPlaces, cloud Y)

const VIGIL := "magic_vigil:"

## What a wayside shrine teaches, as choices for its card: [{id, text, hint, enabled}]; [] once it is known.
static func shrine_choices(lv: Node) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd shrine_choices:208")
	var c := craft(lv)
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd shrine_choices:209")
	if c == null or not _magic_on(lv):
		return out
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd shrine_choices:211")
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd shrine_choices:212")
	for t: Dictionary in c.taught_at("shrine"):
		var id := String(t["id"])
		if c.knows(slot, String(t["kind"]), id):
			continue
		var r := c.check(slot, String(t["kind"]), id, "shrine")
		out.append({"id": VIGIL + id, "text": _place_word(c, "shrine", "vigil").format({"name": school_name(id)}), "enabled": bool(r["ok"]),
			"hint": "%s %s" % [c.word("effects", id), _cost(c, r) if bool(r["ok"]) else refusal(c, r)]})
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd shrine_choices:219")
	return out


## Takes a vigil: pays, learns, lets the hours pass. {ok, title, text} as ValleyPlaces' own outcomes are.
static func keep_vigil(lv: Node, choice_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var c := craft(lv)
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd keep_vigil:225")
	var id := choice_id.trim_prefix(VIGIL)
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd keep_vigil:226")
	if id == PlaceMagic.ACT + "wash":
		return PlaceMagic.wash(lv)
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd keep_vigil:228")
	var r := c.learn(int(lv.get(&"local_slot")), "schools", id, "shrine")
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd keep_vigil:229")
	if bool(r["ok"]):
		ValleyLawLife.pass_minutes(lv, int(r["minutes"]))
		BodyMarks.on_vigil(lv, int(lv.get(&"local_slot")))
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd keep_vigil:232")
	return {"ok": bool(r["ok"]), "title": _place_word(c, "shrine", "title"),
		"text": c.word("learned", "", {"name": school_name(id)}) if bool(r["ok"]) else refusal(c, r)}


# ------------------------------------------------------------------ the person who teaches (ValleyTalk)

const ASK := "tutor:ask"

## Who teaches the schools here now: {key, id, name}; the first of tutor.people who is alive, {} when none is.
static func tutor_of(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session") as Object if lv != null else null
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd tutor_of:243")
	var deeds: ValleyDeeds = s.get(&"deeds") as ValleyDeeds if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd tutor_of:244")
	var st: Object = deeds.ensure() if deeds != null else null
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd tutor_of:245")
	if st == null or not craft(lv).teaches("tutor"):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd tutor_of:247")
	for key: String in SpellCraft.tutor_rules().get("people", []):
		var id := deeds.person_by_key(key)
		var p: Dictionary = (st.get(&"persons") as Dictionary).get(id, {})
		if not p.is_empty() and (int(p["flags"]) & PersonStore.E.P_ALIVE) != 0:
			return {"key": key, "id": id, "name": String(st.call(&"display_name", id))}
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd tutor_of:252")
	return {}


## How that person stands to this slot's player (SpellCraft.tutor_terms).
static func terms_of(lv: Node, tutor: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var c := craft(lv)
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd terms_of:258")
	var st: Object = (c.session.get(&"deeds") as ValleyDeeds).ensure()
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd terms_of:259")
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd terms_of:260")
	return c.tutor_terms(slot, int(st.call(&"opinion", int(tutor["id"]), ValleyTalk.of(lv).call(&"_player_person"))), MagicLaw._charged(c, slot))


## "Matron ..., by the well": who teaches and where the day has them.
static func tutor_line(lv: Node, c: SpellCraft) -> String:
	var zzt := Time.get_ticks_usec()
	var t := tutor_of(lv)
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd tutor_line:266")
	if t.is_empty():
		return _tw(c, "none")
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd tutor_line:268")
	var where: Dictionary = (c.words().get("tutor", {}) as Dictionary).get("where", {})
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd tutor_line:269")
	var ai: Variant = lv.get(&"ai_director")
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd tutor_line:270")
	var res: ValleyResidents = (ai as Object).get(&"residents") as ValleyResidents if ai != null and is_instance_valid(ai) else null
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd tutor_line:271")
	var a := res.agent(String(t["key"])) if res != null else null
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd tutor_line:272")
	var at := "indoors"
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd tutor_line:273")
	if a != null and a.phase == ValleyResidents.PH_WALK:
		at = "walking"
	elif a != null and a.phase == ValleyResidents.PH_AT:
		at = a.zone if where.has(a.zone) else "walking"
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd tutor_line:277")
	return _tw(c, "at", {"name": t["name"], "where": where.get(at, "")})


static func _tw(c: SpellCraft, id: String, fill: Dictionary = {}) -> String:
	var zzt := Time.get_ticks_usec()
	return c.word("tutor", id, fill)


static func _more_to_teach(c: SpellCraft, slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return c.by_tutor_only() or c.taught_at("tutor").any(func(t: Dictionary) -> bool: return not c.knows(slot, String(t["kind"]), String(t["id"])))


## The healer's own card (ValleyNeeds) has the interact key as often as her talk: the same row there, while `key` is the
## one who teaches and stands before him (her door's card opens without her too).
static func healer_rows(lv: Node, key: String) -> Array:
	var zzt := Time.get_ticks_usec()
	var c := craft(lv)
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd healer_rows:292")
	if c == null or not _magic_on(lv) or String(tutor_of(lv).get("key", "")) != key or not _more_to_teach(c, int(lv.get(&"local_slot"))):
		return []
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd healer_rows:294")
	var ai: Variant = lv.get(&"ai_director")
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd healer_rows:295")
	var res: ValleyResidents = (ai as Object).get(&"residents") as ValleyResidents if ai != null and is_instance_valid(ai) else null
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd healer_rows:296")
	var a := res.agent(key) if res != null else null
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd healer_rows:297")
	var me: Variant = lv.get(&"player_actor")
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd healer_rows:298")
	if a == null or not a.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK] or me == null or (me as Node3D).global_position.distance_to(a.pos) > SEEN_M:
		return []
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd healer_rows:300")
	return [{"id": ASK, "text": _tw(c, "ask"), "enabled": true, "hint": ""}]


static func open_tutor(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var ml := of(lv)
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd open_tutor:305")
	if ml != null:
		ml._place = "tutor"
		ml.open_place(lv)


## ValleyTalk._decorate's hook: the tutor's menu offers the lesson while there is a school of theirs left to learn.
static func talk_decorate(talk: ValleyTalk, out: Dictionary, npc: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var lv: Node = talk.host
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd talk_decorate:313")
	if npc == 0 or bool(out.get("closed", false)) or not _magic_on(lv) or int(tutor_of(lv).get("id", 0)) != npc:
		return out
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd talk_decorate:315")
	var c := craft(lv)
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd talk_decorate:316")
	var menu: Array = (out.get("menu", []) as Array).duplicate()
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd talk_decorate:317")
	if not _more_to_teach(c, talk.player_slot) or menu.any(func(r: Dictionary) -> bool: return String(r["id"]) in ["family:back", ASK]):
		return out
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd talk_decorate:319")
	var at := menu.size()
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd talk_decorate:320")
	for i in menu.size():
		if String((menu[i] as Dictionary).get("id", "")) == "farewell":
			at = i
			break
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd talk_decorate:324")
	menu.insert(at, {"id": ASK, "label": _tw(c, "ask")})
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd talk_decorate:325")
	out["menu"] = menu
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd talk_decorate:326")
	return out


## ValleyTalk._scene_choice's hook: the talk closes and the lesson's card opens in its place.
static func talk_choice(talk: ValleyTalk, choice: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if choice != ASK:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd talk_choice:333")
	(func() -> void:
		talk.close()
		open_tutor(talk.host)).call_deferred()
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd talk_choice:336")
	return {"npc": talk.talking, "player": talk._player_person(), "speaker": talk._giver_name(talk.talking), "lines": [], "menu": [], "closed": true, "outcome": "lesson"}


## The tutor's card: what they say to one they regard so, each school with its price or their reason, a favour.
func _open_tutor(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var c := craft(lv)
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _open_tutor:342")
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _open_tutor:343")
	var t := tutor_of(lv)
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _open_tutor:344")
	if t.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _open_tutor:346")
	var terms := terms_of(lv, t)
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _open_tutor:347")
	var tw: Dictionary = c.words().get("tutor", {})
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _open_tutor:348")
	var no := String(terms["refuses"])
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _open_tutor:349")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _open_tutor:350")
	for row: Dictionary in c.taught_at("tutor"):
		var id := String(row["id"])
		if c.knows(slot, String(row["kind"]), id):
			continue
		var r := c.check(slot, String(row["kind"]), id, "tutor", terms)
		var price := _tw(c, "owed_cost", {"time": _time_words(int(r["minutes"]))}) if bool(r["owed"]) else _cost(c, r)
		choices.append({"id": "learn:%s:%s" % [row["kind"], id], "text": c.word("learn", String(row["kind"]), {"name": school_name(id)}), "enabled": bool(r["ok"]),
			"hint": "%s %s" % [c.word("effects", id), price if bool(r["ok"]) else _tutor_refusal(c, r)]})
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _open_tutor:358")
	if no == "" and not choices.is_empty():
		var f: Dictionary = SpellCraft.tutor_rules().get("favour", {})
		var have := StationCraft.flora_count(c.session, slot, String(f.get("flora", "")))
		var open := c.favour_open(slot)
		choices.append({"id": "favour", "text": _tw(c, "favour", {"count": int(f.get("count", 0))}), "enabled": open and have >= int(f.get("count", 0)),
			"hint": String((tw["refuse"] as Dictionary).get("favour_wait", "")) if not open else (_tw(c, "favour_hint") if have >= int(f.get("count", 0)) else _tw(c, "favour_short", {"have": have, "count": int(f.get("count", 0))}))})
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _open_tutor:364")
	if no == "" and c.by_tutor_only():
		var full := c.bridge().spellbook_of(slot).size() >= c.book_max()
		choices.append({"id": "write", "text": c.word("write", ""), "enabled": not full,
			"hint": refusal(c, {"reason": "book_full"}) if full else _cost(c, SpellCraft.rules().get("write", {}))})
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _open_tutor:368")
	choices.append({"id": "leave", "text": c.word("back", ""), "enabled": true, "hint": ""})
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _open_tutor:369")
	var band := int(terms["band"])
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _open_tutor:370")
	_present(lv, "place", {"title": String(t["name"]), "subtitle": _tw(c, "subtitle"),
		"body": String((tw["refuse"] as Dictionary).get(no, "")) if no != "" else String((tw["says"] as Array)[band]), "choices": choices,
		"facts": [{"k": _tw(c, "regard"), "v": String((tw["bands"] as Array)[band])}, {"k": _tw(c, "owed"), "v": str(c.owed(slot))},
			{"k": c.word("purse", ""), "v": "%d %s" % [c.coin(slot), c.word("coin", "")]}]})


static func _tutor_refusal(c: SpellCraft, r: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var own := String(((c.words().get("tutor", {}) as Dictionary).get("refuse", {}) as Dictionary).get(String(r["reason"]), ""))
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _tutor_refusal:378")
	return own if own != "" else refusal(c, r)


## Hands over the favour: the goods go, the regard warms, a lesson is owed.
func _favour(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var c := craft(lv)
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _favour:384")
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _favour:385")
	var t := tutor_of(lv)
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _favour:386")
	var f: Dictionary = SpellCraft.tutor_rules().get("favour", {})
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _favour:387")
	var n := int(f.get("count", 0))
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _favour:388")
	if t.is_empty() or String(terms_of(lv, t)["refuses"]) != "" or not c.favour_open(slot) or StationCraft.flora_count(c.session, slot, String(f.get("flora", ""))) < n:
		return
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _favour:390")
	StationCraft.take_flora(c.session, slot, String(f["flora"]), n)
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _favour:391")
	((c.session.get(&"deeds") as ValleyDeeds).ensure() as PersonStore).nudge_rel(int(t["id"]), ValleyTalk.of(lv)._player_person(), int(f.get("regard", 0)), 10)
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _favour:392")
	c.note_favour(slot)
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _favour:393")
	_say(lv, _tw(c, "favour_done", {"name": t["name"]}))


# ------------------------------------------------------------------ a tome

## The page of a book of magic, opened from the pack or the quick bar: what it teaches, what it asks, and the reading.
static func open_tome(lv: Node, tome_id: String, title: String) -> void:
	var zzt := Time.get_ticks_usec()
	var ml := of(lv)
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd open_tome:401")
	if ml == null or SpellCraft.tome(tome_id).is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd open_tome:403")
	ml._tome = tome_id
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd open_tome:404")
	ml._tome_title = title
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd open_tome:405")
	var orch: Variant = lv.get(&"hud_orchestrator")      # the pack he took it from is put away
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd open_tome:406")
	if orch != null and is_instance_valid(orch) and bool((orch as Object).call(&"is_any_modal_open")):
		(orch as Object).call(&"close_screens")
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd open_tome:408")
	ml._show_tome(lv)


## Why this is no place to read ("" when it is): a fight, the dark of a barrow.
static func _no_reading(lv: Node) -> String:
	var zzt := Time.get_ticks_usec()
	if bool(lv.get(&"_in_dungeon")):
		return "below"
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _no_reading:415")
	var foes: Variant = lv.call(&"_melee_foes") if lv.has_method(&"_melee_foes") else null
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _no_reading:416")
	return "fight" if foes != null and is_instance_valid(foes) and bool((foes as Object).call(&"is_player_in_combat", int(lv.get(&"local_slot")))) else ""


func _show_tome(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var c := craft(lv)
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _show_tome:421")
	var r := c.check_tome(int(lv.get(&"local_slot")), _tome)
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _show_tome:422")
	var schools := String(r["kind"]) == "schools"
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _show_tome:423")
	var nm := school_name(String(r["id"])) if schools else form_name(String(r["id"]))
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _show_tome:424")
	var b := LoreSk.book(c.session)
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _show_tome:425")
	var asks := {"skill": b.word("skills", String(r["skill"])) if b != null else String(r["skill"]), "level": int(r["level"])}
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _show_tome:426")
	var no := _no_reading(lv) if bool(r["ok"]) else String(r["reason"])
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _show_tome:427")
	_present(lv, "tome", {"title": _tome_title, "subtitle": c.word("tome", "subtitle"),
		"body": String(((c.words().get("tome", {}) as Dictionary).get("pages", {}) as Dictionary).get(_tome, "")),
		"facts": [{"k": c.word("tome", "teaches"), "v": nm}, {"k": c.word("tome", "asks"), "v": "%s %d" % [asks["skill"], asks["level"]]}],
		"choices": [{"id": "read", "text": c.word("tome", "read"), "enabled": no == "", "hint": "%s %s" % [c.word("effects" if schools else "forms", String(r["id"])),
				c.word("tome", "read_hint", {"time": _time_words(int(r["minutes"]))}) if no == "" else c.word("tome", no, asks)]},
			{"id": "leave", "text": c.word("tome", "close"), "enabled": true, "hint": ""}]})


func _read(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var c := craft(lv)
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _read:437")
	if _no_reading(lv) != "":
		return
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _read:439")
	var r := c.read_tome(int(lv.get(&"local_slot")), _tome)
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _read:440")
	if not bool(r["ok"]):
		return
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _read:442")
	ValleyLawLife.pass_minutes(lv, int(r["minutes"]))
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _read:443")
	_say(lv, c.word("tome", "learned", {"name": school_name(String(r["id"])) if String(r["kind"]) == "schools" else form_name(String(r["id"]))}))


# ------------------------------------------------------------------ names

static func _names(section: String, id: String, field: String) -> String:
	var zzt := Time.get_ticks_usec()
	var d: Variant = DataPacks.theme_json("magic/schools.json")
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _names:450")
	var r: Dictionary = ((d as Dictionary).get(section, {}) as Dictionary).get(id, {}) if d is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _names:451")
	return String(r.get(field, id.capitalize()))


static func school_name(id: String) -> String:
	var zzt := Time.get_ticks_usec()
	return _names("schools", id, "substance")


static func form_name(id: String) -> String:
	var zzt := Time.get_ticks_usec()
	return _names("forms", id, "name")


## A written spell's name as the HUD and the cards say it: "Frost Fan", "Hush Rot Dart".
static func spell_name(recipe: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var parts := PackedStringArray()
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd spell_name:465")
	for m: Variant in recipe.get("modifiers", []):
		parts.append(_names("modifiers", String(m), "name"))
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd spell_name:467")
	parts.append(school_name(String(recipe.get("substance", ""))))
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd spell_name:468")
	parts.append(form_name(String(recipe.get("form", ""))))
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd spell_name:469")
	return " ".join(parts)


static func _time_words(m: int) -> String:
	var zzt := Time.get_ticks_usec()
	if m < 60:
		return ScreenWords.w("valley.magic_life.minutes", {"n": m})
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _time_words:475")
	return ScreenWords.w("valley.craft_stations.an_hour") if m == 60 else ScreenWords.w("valley.magic_life.hours", {"n": int(round(m / 60.0))})


static func refusal(c: SpellCraft, r: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var why := String(r.get("reason", ""))
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd refusal:480")
	var b := LoreSk.book(c.session)
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd refusal:481")
	var sk := String(r.get("skill", ""))
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd refusal:482")
	var line := c.word("refuse", why, {"skill": b.word("skills", sk) if b != null and sk != "" else sk.capitalize(),
		"level": int(r.get("level", SpellCraft.rules().get("flourish_level", 0))), "price": int(r.get("price_cp", 0)),
		"coin": c.word("coin", ""), "max": c.book_max()})
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd refusal:485")
	return line if line != "" else UiStrings.new().tr_key("error.spell." + why)


# ------------------------------------------------------------------ the cards

func _present(lv: Node, step: String, spec: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	_step = step
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _present:492")
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "MagicCardPresenter"
		lv.add_child(_card)
		_card.choice_selected.connect(_on_choice.bind(weakref(lv)))
		_card.dismissed.connect(func() -> void: _step = "")
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _present:498")
	var orch: Variant = lv.get(&"hud_orchestrator")
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _present:499")
	_card.bind(orch if orch != null and is_instance_valid(orch) else null, int(lv.get(&"local_slot")))
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _present:500")
	spec["show_hints"] = true
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _present:501")
	spec["realm_material"] = "manuscript"
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _present:502")
	_card.present(spec)


func close_card() -> void:
	var zzt := Time.get_ticks_usec()
	if _card != null and is_instance_valid(_card):
		_card.dismiss()
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd close_card:508")
	_step = ""


func card() -> InteractionCardPresenter:
	var zzt := Time.get_ticks_usec()
	return _card if _card != null and is_instance_valid(_card) and _card.is_open() else null


func step() -> String:
	var zzt := Time.get_ticks_usec()
	return _step


func _names_line(c: SpellCraft, slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	var out := PackedStringArray()
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _names_line:521")
	for id: String in c.known(slot, "schools"):
		out.append(school_name(id))
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _names_line:523")
	for id: String in c.known(slot, "forms"):
		out.append(form_name(id))
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _names_line:525")
	return ", ".join(out)


func _book_line(c: SpellCraft, slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	var out := PackedStringArray()
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _book_line:530")
	for r: Dictionary in c.bridge().spellbook_of(slot):
		out.append(spell_name(r))
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _book_line:532")
	return ", ".join(out) if not out.is_empty() else c.word("book_empty", "")


func open_place(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	if _place == "tutor":
		_open_tutor(lv)
		return
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd open_place:539")
	var c := craft(lv)
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd open_place:540")
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd open_place:541")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd open_place:542")
	if _place == "table" and _gear(lv) != null and _gear(lv).spells().is_empty():
		choices.append({"id": "staff", "text": c.word("staff", ""), "enabled": c.coin(slot) >= c.staff_price(),
			"hint": c.word("staff_hint", "", {"price": c.staff_price(), "coin": c.word("coin", "")})})
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd open_place:545")
	if _place == "table":
		var full := c.bridge().spellbook_of(slot).size() >= c.book_max()
		var w: Dictionary = SpellCraft.rules().get("write", {})
		var alone := not c.by_tutor_only()
		choices.append({"id": "write", "text": c.word("write", ""), "enabled": alone and not full,
			"hint": _tw(c, "write_with", {"who": tutor_line(lv, c)}) if not alone else (refusal(c, {"reason": "book_full"}) if full else _cost(c, w))})
		if not c.bridge().spellbook_of(slot).is_empty():       # (nobody is told of powders before he has a spell to feed)
			choices.append({"id": "pouch", "text": _pw(c, "menu"), "enabled": true, "hint": _pw(c, "menu_hint")})
		choices.append({"id": "law", "text": c.word("law", "ask"), "enabled": true, "hint": MagicLaw.summary(c)})
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd open_place:554")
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
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd open_place:564")
	if _place == "table" and not c.bridge().spellbook_of(slot).is_empty():
		choices.append({"id": "strike", "text": c.word("strike_menu", ""), "enabled": true, "hint": ""})
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd open_place:566")
	if _place == "table":
		choices.append_array(SpellBindingCard.rows(c, slot))
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd open_place:568")
	var facts := [{"k": c.word("know", ""), "v": _names_line(c, slot)}, {"k": c.word("book", ""), "v": _book_line(c, slot)},
		{"k": c.word("purse", ""), "v": "%d %s" % [c.coin(slot), c.word("coin", "")]}]
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd open_place:570")
	if _place == "table":
		facts.append({"k": _tw(c, "teaches"), "v": tutor_line(lv, c)})
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd open_place:572")
	_present(lv, "place", {"title": _place_word(c, _place, "title"), "subtitle": _place_word(c, _place, "subtitle"),
		"body": _place_word(c, _place, "body"), "choices": choices, "facts": facts})


static func _gear(lv: Node) -> PlayerGear:
	var zzt := Time.get_ticks_usec()
	var g: Variant = lv.get(&"valley_gear")
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _gear:578")
	return (g as ValleyGear).gear if g is ValleyGear and is_instance_valid(g) else null


static func _cost(c: SpellCraft, r: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	return c.word("cost", "", {"price": int(r.get("price_cp", 0)), "coin": c.word("coin", ""), "time": _time_words(int(r.get("minutes", 0)))}) + "."


## The town's rule on magic, school by school, before anyone breaks it (MagicLaw).
func _open_law(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var c := craft(lv)
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _open_law:588")
	var facts := MagicLaw.table_facts(c)
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _open_law:589")
	facts.append({"k": c.word("law", "licence"), "v": MagicLaw.licence_line(c, int(lv.get(&"local_slot")))})
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _open_law:590")
	_present(lv, "law", {"title": c.word("law", "title"), "subtitle": c.word("law", "subtitle"), "body": c.word("law", "body"),
		"facts": facts, "choices": [{"id": "back", "text": c.word("back", ""), "enabled": true, "hint": ""}]})


## The writing steps: a school, a shape, plain or a flourish.
func _open_step(lv: Node, which: String) -> void:
	var zzt := Time.get_ticks_usec()
	var c := craft(lv)
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _open_step:597")
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _open_step:598")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _open_step:599")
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
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _open_step:619")
	choices.append({"id": "back", "text": c.word("back", ""), "enabled": true, "hint": ""})
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _open_step:620")
	var so_far := " ".join(PackedStringArray([school_name(_school) if which in ["form", "flourish"] else "", form_name(_form) if which == "flourish" else ""])).strip_edges()
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _open_step:621")
	_present(lv, which, {"title": c.word("strike_menu" if which == "strike" else "write", ""), "subtitle": so_far,
		"body": _place_word(c, _place, "body") if which == "school" else "", "choices": choices,
		"facts": [{"k": c.word("book", ""), "v": _book_line(c, slot)}]})


func _on_choice(id: String, lv_ref: WeakRef) -> void:
	var zzt := Time.get_ticks_usec()
	var lv: Node = lv_ref.get_ref() as Node
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _on_choice:628")
	if lv == null or not is_instance_valid(lv):
		return
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _on_choice:630")
	var c := craft(lv)
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _on_choice:631")
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _on_choice:632")
	close_card()
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _on_choice:633")
	if id.get_slice("|", 0) in SpellBindingCard.IDS:
		SpellBindingCard.choose(self, lv, id)
		return
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _on_choice:636")
	var part := id.split(":")
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _on_choice:637")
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
	var zzt := Time.get_ticks_usec()
	var r := c.write(slot, _school, _form, mods)
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _write:692")
	if not bool(r["ok"]):
		_say(lv, refusal(c, r))
		return
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _write:695")
	ValleyLawLife.pass_minutes(lv, int(r["minutes"]))
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _write:696")
	_say(lv, c.word("written", "", {"name": spell_name(r["recipe"])}))


## The hand's choice counts written spells after the known ones: a spell struck out may have been in it.
func _reselect(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var sp: Variant = lv.get(&"_spells")
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _reselect:702")
	if sp is ValleySpellCaster and is_instance_valid(sp):
		(sp as ValleySpellCaster).selection[int(lv.get(&"local_slot"))] = 0


func _say(lv: Node, line: String) -> void:
	var zzt := Time.get_ticks_usec()
	if line == "":
		return
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _say:709")
	for m: RegExMatch in RegEx.create_from_string("\\[@(\\w+)\\]").search_all(line):
		line = line.replace(m.get_string(), _KeyCap.action_text(StringName(m.get_string(1)), _KeyCap.pad_connected()))
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _say:711")
	last_line = line
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _say:712")
	var hud: Variant = lv.get(&"hud")
	zzt = LoadTrace.zz(zzt, "valley_magic_life.gd _say:713")
	if hud != null and is_instance_valid(hud) and hud.has_method(&"show_toast"):
		hud.call(&"show_toast", line)
