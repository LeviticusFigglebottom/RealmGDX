class_name ValleyMagicLife
extends RefCounted
## Cloud SK magic (docs/cloud/sk/MAGIC.md): the places of the walked valley where magic is learned and spells are
## written, on the interact key (a ValleyLife provider, "magic"). The rules are SpellCraft's; the words the theme's.
##   table   the writing table by the wise-woman's bench: schools, shapes, and the writing of spells;
##   shrine  a wayside shrine: a choice on that place's own card (cloud Y's ValleyPlaces; shrine_choices, keep_vigil);
##   alley   the back alley, while the man who deals there is about.
## Each card is one step: what is here -> a school -> a shape -> plain or a flourish. Per player slot (lv.local_slot).

const _KeyCap := preload("res://ui/kit/ui_keycap.gd")
const PROVIDER := "magic"
const SEEN_M := 5.0

var last_line := ""                # tests: the last thing said to the player
var last_law: Dictionary = {}      # tests: what the law made of the last spell cast here (MagicLaw.on_cast)
var _card: InteractionCardPresenter = null
var _step := ""                    # "place" | "school" | "form" | "flourish" | "strike" | "law"
var _place := ""
var _school := ""
var _form := ""
var _at: Dictionary = {}           # place -> Vector3
var _at_world := 0
var silent_day := -1               # the day a hallowed blade was last said to be silent (SpellBinding.on_blow)
var _blade_t := 0.0                # seconds until the town next looks at the blade in his hand (SpellBinding.mind)


static func of(lv: Node) -> ValleyMagicLife:
	var vl := ValleyLife.of(lv)
	return vl.provider(PROVIDER) as ValleyMagicLife if vl != null else null


static func craft(lv: Node) -> SpellCraft:
	return SpellCraft.of(lv.get(&"session") as Object) if lv != null and lv.get(&"session") != null else null


## place id -> where it stands (ground). Read again for each world the valley builds.
func places(lv: Node) -> Dictionary:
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
	if place != "alley":
		return true
	var ll := ValleyLawLife.of(lv)
	return ll != null and ll.fence_here(lv)


# ------------------------------------------------------------------ the interact key

func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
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
	var c := craft(lv)
	return c != null and c.bridge() != null and c.bridge().systems_magic_enabled and c.bridge().composer.spellmaking_mode != "off"


func interact_prompt(lv: Node, t: Dictionary) -> String:
	return "[@interact] " + _place_word(craft(lv), String(t.get("place", "")), "prompt")


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	_place = String(t.get("place", ""))
	open_place(lv)
	return true


static func _place_word(c: SpellCraft, place: String, field: String) -> String:
	return String(((c.words().get("places", {}) as Dictionary).get(place, {}) as Dictionary).get(field, ""))


# ------------------------------------------------------------------ a spell leaves a player's hand

## The one place every spell of a player passes once it is paid for and gone (living_valley.gd: the touch, the bolt and
## the written spells): what it does to bodies (SpellField), what the law makes of it (MagicLaw), rot's stain.
## recipe: {substance, form, modifiers, will_cost, legality_class, plain}; `plain` = one of the known staff spells, whose
## hit the projectile or touch path already deals.
static func left_hand(lv: Node, slot: int, recipe: Dictionary, from: Vector3, to: Vector3, res: Dictionary) -> void:
	var c := craft(lv)
	if c == null:
		return
	if String(recipe.get("substance", "")) == "rot":
		c.note_rot(slot)
	BodyMarks.on_cast(lv, slot, recipe, bool(res.get("matter", false)) and not bool(recipe.get("plain", false)))
	var judged := MagicLaw.on_cast(lv, slot, recipe, from, res)
	var ml := of(lv)
	if ml != null:
		ml.last_law = judged
	SpellField.of(lv).strike(slot, recipe, from, to, bool(res.get("matter", false)))
	if String(judged["what"]) in ["warned", "charged"]:
		return                              # the town has spoken over this one: the hint waits for the next cast
	if c.note_cast(slot) and _magic_on(lv):
		ValleyFirstHour.tell(lv, c.word("hint", ""), "magic_table")


## The valley's frame (ValleyLife; underground LivingValley calls it itself): what spells left on bodies and on the ground.
func on_valley_tick(lv: Node, dt: float) -> void:
	SpellField.of(lv).tick(dt)
	MagicLaw.tick(lv, dt)
	_blade_t -= dt
	if _blade_t <= 0.0:
		_blade_t = SpellBinding.mind(lv)
	BodyMarks.of(lv).tick(lv, dt)
	if String(lv.call(&"_active_archetype")) == "spell_staff":
		var c := craft(lv)
		if c != null:
			c.lay_spells(int(lv.get(&"local_slot")), _gear(lv))


static func plain_recipe(school: String, form: String) -> Dictionary:
	return {"ok": true, "substance": school, "form": form, "modifiers": [], "plain": true,
		"legality_class": "harmful" if form == "bolt" and school != "water" else "benign"}


# ------------------------------------------------------------------ the shrine's own card (ValleyPlaces, cloud Y)

const VIGIL := "magic_vigil:"

## What a wayside shrine teaches, as choices for its card: [{id, text, hint, enabled}]; [] once it is known.
static func shrine_choices(lv: Node) -> Array:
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
	var c := craft(lv)
	var id := choice_id.trim_prefix(VIGIL)
	var r := c.learn(int(lv.get(&"local_slot")), "schools", id, "shrine")
	if bool(r["ok"]):
		ValleyLawLife.pass_minutes(lv, int(r["minutes"]))
		BodyMarks.on_vigil(lv, int(lv.get(&"local_slot")))
	return {"ok": bool(r["ok"]), "title": _place_word(c, "shrine", "title"),
		"text": c.word("learned", "", {"name": school_name(id)}) if bool(r["ok"]) else refusal(c, r)}


# ------------------------------------------------------------------ names

static func _names(section: String, id: String, field: String) -> String:
	var d: Variant = DataPacks.theme_json("magic/schools.json")
	var r: Dictionary = ((d as Dictionary).get(section, {}) as Dictionary).get(id, {}) if d is Dictionary else {}
	return String(r.get(field, id.capitalize()))


static func school_name(id: String) -> String:
	return _names("schools", id, "substance")


static func form_name(id: String) -> String:
	return _names("forms", id, "name")


## A written spell's name as the HUD and the cards say it: "Frost Fan", "Hush Rot Dart".
static func spell_name(recipe: Dictionary) -> String:
	var parts := PackedStringArray()
	for m: Variant in recipe.get("modifiers", []):
		parts.append(_names("modifiers", String(m), "name"))
	parts.append(school_name(String(recipe.get("substance", ""))))
	parts.append(form_name(String(recipe.get("form", ""))))
	return " ".join(parts)


static func _time_words(m: int) -> String:
	if m < 60:
		return "%d minutes" % m
	return "an hour" if m == 60 else "%d hours" % int(round(m / 60.0))


static func refusal(c: SpellCraft, r: Dictionary) -> String:
	var why := String(r.get("reason", ""))
	var b := LoreSk.book(c.session)
	var sk := String(r.get("skill", ""))
	var line := c.word("refuse", why, {"skill": b.word("skills", sk) if b != null and sk != "" else sk.capitalize(),
		"level": int(r.get("level", SpellCraft.rules().get("flourish_level", 0))), "price": int(r.get("price_cp", 0)),
		"coin": c.word("coin", ""), "max": c.book_max()})
	return line if line != "" else UiStrings.new().t("error.spell." + why)


# ------------------------------------------------------------------ the cards

func _present(lv: Node, step: String, spec: Dictionary) -> void:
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
	if _card != null and is_instance_valid(_card):
		_card.dismiss()
	_step = ""


func card() -> InteractionCardPresenter:
	return _card if _card != null and is_instance_valid(_card) and _card.is_open() else null


func step() -> String:
	return _step


func _names_line(c: SpellCraft, slot: int) -> String:
	var out := PackedStringArray()
	for id: String in c.known(slot, "schools"):
		out.append(school_name(id))
	for id: String in c.known(slot, "forms"):
		out.append(form_name(id))
	return ", ".join(out)


func _book_line(c: SpellCraft, slot: int) -> String:
	var out := PackedStringArray()
	for r: Dictionary in c.bridge().spellbook_of(slot):
		out.append(spell_name(r))
	return ", ".join(out) if not out.is_empty() else c.word("book_empty", "")


func open_place(lv: Node) -> void:
	var c := craft(lv)
	var slot := int(lv.get(&"local_slot"))
	var choices: Array = []
	if _place == "table" and _gear(lv) != null and _gear(lv).spells().is_empty():
		choices.append({"id": "staff", "text": c.word("staff", ""), "enabled": c.coin(slot) >= c.staff_price(),
			"hint": c.word("staff_hint", "", {"price": c.staff_price(), "coin": c.word("coin", "")})})
	if _place == "table":
		var full := c.bridge().spellbook_of(slot).size() >= c.book_max()
		var w: Dictionary = SpellCraft.rules().get("write", {})
		choices.append({"id": "write", "text": c.word("write", ""), "enabled": not full,
			"hint": refusal(c, {"reason": "book_full"}) if full else _cost(c, w)})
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
	_present(lv, "place", {"title": _place_word(c, _place, "title"), "subtitle": _place_word(c, _place, "subtitle"),
		"body": _place_word(c, _place, "body"), "choices": choices,
		"facts": [{"k": c.word("know", ""), "v": _names_line(c, slot)}, {"k": c.word("book", ""), "v": _book_line(c, slot)},
			{"k": c.word("purse", ""), "v": "%d %s" % [c.coin(slot), c.word("coin", "")]}]})


static func _gear(lv: Node) -> PlayerGear:
	var g: Variant = lv.get(&"valley_gear")
	return (g as ValleyGear).gear if g is ValleyGear and is_instance_valid(g) else null


static func _cost(c: SpellCraft, r: Dictionary) -> String:
	return c.word("cost", "", {"price": int(r.get("price_cp", 0)), "coin": c.word("coin", ""), "time": _time_words(int(r.get("minutes", 0)))}) + "."


## The town's rule on magic, school by school, before anyone breaks it (MagicLaw).
func _open_law(lv: Node) -> void:
	var c := craft(lv)
	var facts := MagicLaw.table_facts(c)
	facts.append({"k": c.word("law", "licence"), "v": MagicLaw.licence_line(c, int(lv.get(&"local_slot")))})
	_present(lv, "law", {"title": c.word("law", "title"), "subtitle": c.word("law", "subtitle"), "body": c.word("law", "body"),
		"facts": facts, "choices": [{"id": "back", "text": c.word("back", ""), "enabled": true, "hint": ""}]})


## The writing steps: a school, a shape, plain or a flourish.
func _open_step(lv: Node, which: String) -> void:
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
					"hint": "%s Will %d." % [c.word("forms", id), int(rec.get("will_cost", 0))] if ok else refusal(c, {"reason": String(rec.get("error", ""))})})
		"flourish":
			choices.append({"id": "mod:", "text": c.word("plain", ""), "enabled": true, "hint": ""})
			for id: String in c.flourishes(slot, _school, _form):
				var rec := c.bridge().compose_for_slot(slot, _school, _form, [id], {"rank": SpellCraft.rank_of(_form, [id]), "with_tutor": true}, false)
				choices.append({"id": "mod:" + id, "text": _names("modifiers", id, "name"), "enabled": true, "hint": "Will %d." % int(rec.get("will_cost", 0))})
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
		"learn":
			var r := c.learn(slot, part[1], part[2], _place)
			if not bool(r["ok"]):
				_say(lv, refusal(c, r))
				return
			ValleyLawLife.pass_minutes(lv, int(r["minutes"]))
			_say(lv, c.word("learned", "", {"name": school_name(part[2]) if part[1] == "schools" else form_name(part[2])}))
			open_place(lv)


func _write(lv: Node, c: SpellCraft, slot: int, mods: Array) -> void:
	var r := c.write(slot, _school, _form, mods)
	if not bool(r["ok"]):
		_say(lv, refusal(c, r))
		return
	ValleyLawLife.pass_minutes(lv, int(r["minutes"]))
	_say(lv, c.word("written", "", {"name": spell_name(r["recipe"])}))


## The hand's choice counts written spells after the known ones: a spell struck out may have been in it.
func _reselect(lv: Node) -> void:
	var sp: Variant = lv.get(&"_spells")
	if sp is ValleySpellCaster and is_instance_valid(sp):
		(sp as ValleySpellCaster).selection[int(lv.get(&"local_slot"))] = 0


func _say(lv: Node, line: String) -> void:
	if line == "":
		return
	for m: RegExMatch in RegEx.create_from_string("\\[@(\\w+)\\]").search_all(line):
		line = line.replace(m.get_string(), _KeyCap.action_text(StringName(m.get_string(1)), _KeyCap.pad_connected()))
	last_line = line
	var hud: Variant = lv.get(&"hud")
	if hud != null and is_instance_valid(hud) and hud.has_method(&"show_toast"):
		hud.call(&"show_toast", line)
