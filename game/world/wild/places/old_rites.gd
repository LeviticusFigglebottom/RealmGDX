class_name OldRites
extends RefCounted
## Cloud SK (docs/cloud/sk/MAGIC_PLACES.md): the old rites, the one thing that can be done at a kind of place and nowhere else, on top
## of the card it has (ValleyPlaces). Rules, prices, wins and words: data/surfacing/old_rites.json, a row a kind.
##
## A rite is a spell laid on the thing itself with the cast key (`on_cast`, told of every spell that leaves a player's hand by
## ValleyMagicLife.left_hand) or a choice on the card (`choices`, `take`). It is done once and for good: the place's shared state
## (WildPlacesStore, LAIR) keeps `rite_<id>`: the day. The body shows it (OldRitesMarks, from the spec's marks) and the card speaks of
## it from then on. What is won is only what the game has: a school or shape he did not know (SpellCraft), practice, coin, a good, a
## blessing. No state of its own but the lights at home; nothing is drawn at random.

const REL := "surfacing/old_rites.json"
const PRE := "rite:"                      # a rite's choice on the card
const KEY := "rite_"                      # ... and its day in the place's state
const NEAR_M := 14.0                      # a caster further from the place than this is casting at something else
const OFF_M := 1.3                        # how far beside the thing a spell may pass and still be laid on it
const CARD_AFTER_S := 0.9                 # the spell is seen to land before the card tells of it
const HOME_LIGHT := &"old_rite_lights"    # lv meta: place id -> the light over a landmark that has no body to show it

const _Shapes := preload("res://world/pois/bodies/sk/shapes.gd")

static var _doc: Dictionary = {}
static var last: Dictionary = {}          # tests: the last rite done, or why a spell was not one: {ok, id, rite, why, ..}


static func doc() -> Dictionary:
	if _doc.is_empty():
		var v: Variant = DataRoot.load_json(REL)
		_doc = v if v is Dictionary else {"kinds": {}, "words": {}}
	return _doc


static func kind(poi: String) -> Dictionary:
	return (doc().get("kinds", {}) as Dictionary).get(poi, {})


static func word(id: String) -> String:
	return String((doc().get("words", {}) as Dictionary).get(id, ""))


# ------------------------------------------------------------------ the rules (pure)

static func is_done(pst: Dictionary, rite: String) -> bool:
	return pst.has(KEY + rite)


## The rites done at a place, in the data's order: what its body is grown with.
static func done(poi: String, pst: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for r: Dictionary in kind(poi).get("rites", []):
		if is_done(pst, String(r["id"])):
			out.append(String(r["id"]))
	return out


## The rites that can still be done here: not done, not shut by another, and what they need is done.
static func open(poi: String, pst: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var rows: Array = kind(poi).get("rites", [])
	for r: Dictionary in rows:
		var id := String(r["id"])
		if is_done(pst, id) or (r.has("needs") and not is_done(pst, String(r["needs"]))):
			continue
		if rows.any(func(o: Dictionary) -> bool: return is_done(pst, String(o["id"])) and id in (o.get("closes", []) as Array)):
			continue
		out.append(r)
	return out


## Is this choice of the card over, because of what was done here?
static func is_shut(poi: String, pst: Dictionary, choice: String) -> bool:
	for r: Dictionary in kind(poi).get("rites", []):
		if is_done(pst, String(r["id"])):
			for s: String in r.get("shuts", []):
				if choice == s or (s == "vigil" and choice.begins_with(ValleyMagicLife.VIGIL)):
					return true
	return false


## What the card says of the place because of the last rite done here ("" none).
static func after(poi: String, pst: Dictionary) -> String:
	var out := ""
	for r: Dictionary in kind(poi).get("rites", []):
		if is_done(pst, String(r["id"])):
			out = String(r.get("after", ""))
	return out


## Does a spell that goes from `from` to `to` touch the thing that stands at `thing`, `tall` metres high?
static func laid_on(from: Vector3, to: Vector3, thing: Vector3, tall: float, wide := 0.0) -> bool:
	var q := Geometry3D.get_closest_points_between_segments(from, to, thing + Vector3(0.0, -0.8, 0.0), thing + Vector3(0.0, tall, 0.0))
	return q[0].distance_to(q[1]) <= OFF_M + wide


## What is wrong with the data, for the test: [] when every row can be done.
static func check(d: Dictionary, wp: WildPlaces, schools: Array, forms: Array, skills: Array) -> Array[String]:
	var errs: Array[String] = []
	var boons: Dictionary = wp.data.get("boons", {})
	var items: Dictionary = wp.data.get("items", {})
	for poi: String in d.get("kinds", {}):
		var k: Dictionary = d["kinds"][poi]
		if not wp.places.has(poi):
			errs.append("%s: no such place" % poi)
			continue
		if String(k.get("said", "")) == "":
			errs.append("%s: nobody tells of it" % poi)
		var ids: Array = (k.get("rites", []) as Array).map(func(r: Dictionary) -> String: return String(r["id"]))
		var acts: Array = wp.choices_of(poi, []).map(func(c: Dictionary) -> String: return String(c["id"]))
		for r: Dictionary in k.get("rites", []):
			var at := "%s.%s" % [poi, r["id"]]
			if ids.count(r["id"]) != 1:
				errs.append(at + ": twice")
			for s: Variant in r.get("cast", []):
				if s not in schools:
					errs.append("%s: no school %s" % [at, s])
			if r.has("cast") and String(r.get("at", "")).trim_prefix("act:") not in acts:
				errs.append("%s: no thing to lay it on (%s)" % [at, r.get("at", "")])
			if not r.has("cast") and (String(r.get("text", "")) == "" or String(r.get("hint", "")) == ""):
				errs.append(at + ": a choice without words")
			if (String(r.get("hours", "")) != "" or r.has("sky") or r.has("band")) and String(r.get("refused_hours", k.get("early", ""))) == "":
				errs.append(at + ": the wrong hour is not explained")
			for w: String in ["result", "after"]:
				if String(r.get(w, "")) == "":
					errs.append("%s: no %s" % [at, w])
			if r.has("needs") and r["needs"] not in ids:
				errs.append("%s: needs %s, which is no rite here" % [at, r["needs"]])
			for o: Variant in r.get("closes", []):
				if o not in ids or r["id"] not in (_row(k, String(o)).get("closes", []) as Array):
					errs.append("%s: closes %s, which does not close it" % [at, o])
			for o: Variant in r.get("shuts", []):
				if o not in acts and o != "vigil":
					errs.append("%s: shuts %s, which is not on the card" % [at, o])
			var price: Dictionary = r.get("price", {})
			var win: Dictionary = r.get("win", {})
			if price.is_empty() != win.is_empty():
				errs.append(at + ": a win without a price, or a price for nothing")
			for b: Dictionary in [price, win]:
				if b.has("boon") and not boons.has(b["boon"]):
					errs.append("%s: no blessing %s" % [at, b["boon"]])
			if win.has("item") and not items.has(win["item"]):
				errs.append("%s: no good %s" % [at, win["item"]])
			if win.has("pouch") and win["pouch"] not in schools:
				errs.append(at + ": no such stuff")
			if r.has("sky") and not PoiSky.MILD.has(r["sky"]):
				errs.append("%s: no such weather (%s)" % [at, r["sky"]])
			if win.has("learn"):
				var l: Array = win["learn"]
				if l.size() != 2 or l[1] not in (schools if l[0] == "schools" else forms):
					errs.append("%s: teaches nothing the game has (%s)" % [at, l])
				if String(r.get("known", "")) == "" or not win.has("practice"):
					errs.append(at + ": nothing for him who knows it already")
			if win.has("practice") and (win["practice"] as Dictionary).get("skill", "") not in skills:
				errs.append(at + ": no such skill")
	return errs


static func _row(k: Dictionary, id: String) -> Dictionary:
	for r: Dictionary in k.get("rites", []):
		if String(r["id"]) == id:
			return r
	return {}


# ------------------------------------------------------------------ the card (ValleyPlaces._place_spec, choose)

## The card of a place with its rites: what people say or what was done, the choices that are over, the rites that are choices.
static func on_card(lv: Node, pl: ValleyPlaces, id: String, card: Dictionary) -> void:
	var poi := String(pl.place_by_id(id).get("poi", ""))
	if kind(poi).is_empty() or not answers(lv):
		return
	var pst := pl.store(lv).place(id)
	var left := open(poi, pst)
	var told := after(poi, pst)
	if told != "":
		card["body"] = (String(card["body"]) + " " + told).strip_edges()
	if not left.is_empty() and done(poi, pst).is_empty():
		(card["facts"] as Array).insert(0, {"k": word("said"), "v": String(kind(poi)["said"])})
	var rows: Array = card["choices"]
	for c: Dictionary in rows:
		if is_shut(poi, pst, String(c["id"])):
			c["enabled"] = false
			c["hint"] = word("gone")
	var at := maxi(0, rows.size() - 1)                    # before "go on your way"
	for r: Dictionary in left:
		if r.has("cast"):
			continue
		var awake := _awake(lv, pl, id, r)
		rows.insert(at, {"id": PRE + String(r["id"]), "text": String(r["text"]), "hint": String(r["hint"]) if awake else String(r["refused_hours"]), "enabled": awake})
		at += 1


## Is it its hour, its weather, and (a body that comes and goes) is it there?
static func _awake(lv: Node, pl: ValleyPlaces, id: String, r: Dictionary) -> bool:
	if not pl.wp.in_hours(String(r.get("hours", "")), ValleyPlaces.hour(lv)):
		return false
	if r.has("sky") and not bool(pl.sky_of_place(lv, pl.plan_row(id)).get(String(r["sky"]), false)):
		return false
	return not bool(r.get("band", false)) or PoiBody.band_at(String(pl.plan_row(id).get("poi", "")), ValleyPlaces.hour(lv)) >= 0


## Is there any magic in this journey to answer?
static func answers(lv: Node) -> bool:
	return ValleyMagicLife._magic_on(lv)


## A rite chosen on the card: its outcome as ValleyPlaces' own are ({ok, title, text}).
static func take(lv: Node, pl: ValleyPlaces, id: String, choice_id: String) -> Dictionary:
	var poi := String(pl.place_by_id(id).get("poi", ""))
	for r: Dictionary in open(poi, pl.store(lv).place(id)):
		if PRE + String(r["id"]) == choice_id and not r.has("cast"):
			return _do(lv, pl, id, r)
	return {"ok": false, "title": "", "text": word("gone")}


# ------------------------------------------------------------------ a spell laid on the thing

## Told of every spell that has left a player's hand. True when it was a rite.
static func on_cast(lv: Node, slot: int, recipe: Dictionary, from: Vector3, to: Vector3) -> bool:
	if slot != ValleyPlaces._slot(lv) or not answers(lv):
		return false
	var vl := ValleyLife.of(lv)
	var pl := vl.provider(ValleyPlaces.PROVIDER) as ValleyPlaces if vl != null else null
	if pl == null or pl.store(lv) == null:
		return false
	var school := String(recipe.get("substance", ""))
	for p: Dictionary in pl.plan_list:
		var at: Vector3 = p["pos"]
		var poi := String(p["poi"])
		if Vector2(at.x - from.x, at.z - from.z).length() > NEAR_M + PoiBody.half_of(poi).length() or absf(at.y - from.y) > 12.0 or kind(poi).is_empty():
			continue
		var id := String(p["id"])
		var deaf := false
		for r: Dictionary in open(poi, pl.store(lv).place(id)):
			if not r.has("cast"):
				continue
			var thing := thing_of(pl, id, r)
			if not thing.is_finite() or not laid_on(from, to, thing, float(r.get("tall_m", 2.5)), _wide_of(p)):
				continue
			if school not in (r["cast"] as Array):
				deaf = true
				continue
			if not _awake(lv, pl, id, r):
				last = {"ok": false, "id": id, "rite": r["id"], "why": "hours"}
				pl._toast(lv, String(r.get("refused_hours", kind(poi).get("early", ""))))
				return false
			var res := _do(lv, pl, id, r)
			if bool(res["ok"]):
				_tell_later(lv, pl, id, res)
			else:
				pl._toast(lv, String(res["text"]))
			return bool(res["ok"])
		if deaf:
			last = {"ok": false, "id": id, "why": "deaf"}
			var used: Dictionary = pl.store(lv).slot(slot)["used"]
			if int(used.get(id + "|deaf", -1)) != ValleyPlaces.today(lv):
				used[id + "|deaf"] = ValleyPlaces.today(lv)
				pl._toast(lv, String(kind(poi).get("deaf", "")))
	return false


## Where the thing of a rite stands (its foot): before the hook its body has for it; at home, where the valley's own landmark has
## no body, the data's `thing_home`. INF when neither.
static func thing_of(pl: ValleyPlaces, id: String, r: Dictionary) -> Vector3:
	if is_instance_valid(pl.bodies) and pl.bodies.is_up(id):
		if bool(r.get("middle", false)):
			return pl.bodies.node_of(id).global_position
		for h: Dictionary in pl.bodies.hooks_of(id, String(r["at"])):
			var yaw := float(h["yaw"])
			return (h["pos"] as Vector3) + Vector3(sin(yaw), 0.0, cos(yaw)) * float(r.get("at_m", 1.0))
	var p := pl.plan_row(id)
	if not p.is_empty() and not PoiBody.has_body(String(p["poi"])):
		return p["pos"]                                   # its body is still to come: what marks it stands on its point
	var off: Array = kind(String(p.get("poi", ""))).get("thing_home", [])
	if off.size() != 3 or not bool(p.get("anchor", false)):
		return Vector3.INF
	return (p["pos"] as Vector3) + Vector3(float(off[0]), 0.0, float(off[1]))


## How wide the thing is about its foot: the landmark at home is a ring, a body's hook stands before one thing.
static func _wide_of(p: Dictionary) -> float:
	var off: Array = kind(String(p.get("poi", ""))).get("thing_home", [])
	return float(off[2]) if off.size() == 3 and bool(p.get("anchor", false)) else 0.0


## The card opens once the spell has been seen to land; in a fight, or with another page open, only a line is told.
static func _tell_later(lv: Node, pl: ValleyPlaces, id: String, res: Dictionary) -> void:
	await lv.get_tree().create_timer(CARD_AFTER_S).timeout
	if not is_instance_valid(lv) or not lv.is_inside_tree():
		return
	if _fighting(lv) or (lv.has_method(&"_is_any_modal_open") and bool(lv.call(&"_is_any_modal_open"))):
		pl._toast(lv, String(res["text"]))
	else:
		pl.open_card(lv, "place", id, {"title": String(res["title"]), "text": String(res["text"])})


static func _fighting(lv: Node) -> bool:
	return lv.has_method(&"is_in_fight") and bool(lv.call(&"is_in_fight"))


# ------------------------------------------------------------------ done

static func _do(lv: Node, pl: ValleyPlaces, id: String, r: Dictionary) -> Dictionary:
	var poi := String(pl.place_by_id(id)["poi"])
	var title := WildPlaces.cap(String((pl.wp.places[poi] as Dictionary).get("title", poi)))
	var price: Dictionary = r.get("price", {})
	var win: Dictionary = r.get("win", {})
	var slot := ValleyPlaces._slot(lv)
	var out := {"ok": false, "id": id, "rite": String(r["id"]), "title": title, "text": ""}
	if not r.has("cast") and _fighting(lv):
		out["text"] = word("fight")
		return out
	if not _awake(lv, pl, id, r):                         # the card may have stood open past its hour
		out["text"] = String(r.get("refused_hours", kind(poi).get("early", "")))
		return out
	if int(price.get("cost_cp", 0)) > pl._money(lv):
		out["text"] = word("broke")
		return out
	out["ok"] = true
	var pst := pl.store(lv).place(id)
	pst[KEY + String(r["id"])] = ValleyPlaces.today(lv)
	# the price
	pl._pay(lv, int(win.get("coin_cp", 0)) - int(price.get("cost_cp", 0)))
	var hurt := float(price.get("hurt", 0.0)) * (float(price.get("iron", 1.0)) if SpellField.wears_iron(lv, slot) else 1.0)
	pl._heal(lv, float(win.get("heal", 0.0)) - hurt)
	if int(price.get("minutes", 0)) > 0 and int(ValleyPlaces._session(lv).surfaces.slots.count()) <= 1:      # ValleyPlaces' own rule: one player's hours are not the other's
		ValleyLawLife.pass_minutes(lv, int(price["minutes"]))
	# the win
	var fill := {"coin": int(win.get("coin_cp", 0)), "boon_text": "", "item_name": pl.wp.item_name(String(win.get("item", "")))}
	for b: Dictionary in [price, win]:
		if b.has("boon"):
			var held: Dictionary = pl.store(lv).slot(slot)["boons"]
			held[String(b["boon"])] = maxi(int(held.get(String(b["boon"]), -1)), ValleyPlaces.today(lv) + int(b.get("boon_days", 1)) - 1)
	if win.has("boon"):
		fill["boon_text"] = "(%s: %s.)" % [pl.wp.boon_name(String(win["boon"])), String((pl.wp.data["words"]["does"] as Dictionary).get(pl.boon_does(String(win["boon"])), ""))]
	var text := WildPlaces.fill(String(r["result"]), fill).strip_edges()
	if win.has("item") and not bool(pl.give(lv, [{"id": String(win["item"]), "count": int(win.get("count", 1))}]).get("ok", false)):
		text += " " + String((pl.wp.data["words"] as Dictionary).get("no_pack", ""))
	if win.has("pouch"):
		ValleyMagicLife.craft(lv).gift_pouch(slot, String(win["pouch"]))
	if win.has("reveal"):
		var found := pl.reveal_near(lv, pl.place_by_id(id)["pos"], 100000.0, int(win["reveal"]))
		out["revealed"] = found
		if not found.is_empty():
			text += " " + WildPlaces.fill(String((pl.wp.data["words"] as Dictionary)["boon_reveal"]), {"list": ValleyPlaces._titles(found)})
	text += _teach(lv, slot, r, win, out)
	out["text"] = text.strip_edges()
	# what stays
	if is_instance_valid(pl.bodies) and String(r.get("at", "")) != "":
		pl.bodies.answer(id, String(r["at"]).trim_prefix("act:"))
	var line := String(r.get("rumour", ""))
	if line != "":
		pl.store(lv).add_log(ValleyPlaces.today(lv), "rite", id, line)
		pl._rumour(lv, "wild_place:%s:rite:%s" % [id, r["id"]], line)
	last = out
	return out


## The school or the shape he did not know; what he knew already, or what nobody can teach in this journey, is practice.
static func _teach(lv: Node, slot: int, r: Dictionary, win: Dictionary, out: Dictionary) -> String:
	var c := ValleyMagicLife.craft(lv)
	var said := ""
	if win.has("learn"):
		var l: Array = win["learn"]
		if c.gift(slot, String(l[0]), String(l[1])):
			out["learned"] = String(l[1])
			return " " + word("learned").format({"name": _name(c, l)})
		if c.knows(slot, String(l[0]), String(l[1])):
			said = " " + String(r.get("known", ""))
	if win.has("practice"):
		var pr: Dictionary = win["practice"]
		var b := SkillBook.of(c.session)
		var got := b.practise(slot, String(pr["skill"]), float(pr["xp"]), "rite") if b != null else {}
		out["practised"] = float(got.get("gained", 0.0))
		if float(out["practised"]) > 0.0:
			said += " " + word("practised").format({"skill": b.word("skills", String(pr["skill"]))})
	return said


static func _name(c: SpellCraft, l: Array) -> String:
	return ValleyMagicLife.school_name(String(l[1])) if l[0] == "schools" else ValleyMagicLife.form_name(String(l[1]))


# ------------------------------------------------------------------ what is seen at home

## The valley's own landmarks have no body that could show it (PoiBody leaves them as they are): a low light stands over what was
## woken there. Looked at now and then (ValleyMagicLife.on_valley_tick); it comes back with a load and goes with one that lacks it.
static func shine(lv: Node) -> void:
	var vl := ValleyLife.of(lv)
	var pl := vl.provider(ValleyPlaces.PROVIDER) as ValleyPlaces if vl != null else null
	if pl == null or pl.store(lv) == null:
		return
	if not lv.has_meta(HOME_LIGHT):
		lv.set_meta(HOME_LIGHT, {})
	var lit: Dictionary = lv.get_meta(HOME_LIGHT)
	for p: Dictionary in pl.plan_list:
		var id := String(p["id"])
		var off: Array = kind(String(p["poi"])).get("thing_home", [])
		if off.size() != 3 or not bool(p.get("anchor", false)):
			continue
		var on := not done(String(p["poi"]), pl.store(lv).places.get(id, {})).is_empty()
		var n: Variant = lit.get(id)
		var there := is_instance_valid(n)
		if on and not there:
			var o := OmniLight3D.new()
			o.name = "OldRite"
			o.light_color = _Shapes.glow("spores")
			o.light_energy = 0.9
			o.omni_range = 7.0
			o.distance_fade_enabled = true
			o.distance_fade_begin = 60.0
			o.distance_fade_length = 15.0
			lv.add_child(o)
			o.global_position = (p["pos"] as Vector3) + Vector3(float(off[0]), 1.3, float(off[1]))
			lit[id] = o
		elif there and not on:
			(n as Node).queue_free()
			lit.erase(id)
