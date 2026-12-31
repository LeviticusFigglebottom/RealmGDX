class_name TalkWays
extends RefCounted
## "I'm looking for somewhere.": the way to a door of the place he stands in, told by what he will pass ("past the well"), and
## marked on his map. Asked of everybody but small children and strangers to the place, from the first word on. The words are in
## data/dialogue/talk_menu.json ("ways"); the places are the world's own: Belorgard's zones and doors, or a settlement's houses.
## `ctx` is TalkMenu's; `ctx["world"]` the walked country, `ctx["rec"]` a settlement's record ({} in Belorgard).

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const QuestGoal := preload("res://quests/quest_goal.gd")
const ORDER: Array[String] = ["task", "inn", "smith", "healer", "market"]
const HERE_M := 9.0
const BEND_M := 6.0                 # so far a thing stands from the door for it to be passed, not reached
const ASIDE_M := 14.0               # and so near the straight way

## Tests only: the mark goes to the place he asks from.
static var planted := false


static func words() -> Dictionary:
	return TalkMenu.doc()["ways"]


## The row on the page, [] where nobody could tell him anything.
static func first_row(ctx: Dictionary) -> Array:
	if TalkMenu._at_home(ctx):               # (one of the town asks nobody the way in it)
		return []
	return [{"id": TalkMenu.WHERE, "label": ScreenWords.w("talk.menu.where")}] if not rows(ctx).is_empty() else []


static func rows(ctx: Dictionary) -> Array:
	if bool((ctx["store"] as Object).call(&"is_visitor", int(ctx["npc"]))):
		return []
	var to := places(ctx)
	var own := String(ctx.get("trade", ""))
	var out: Array = []
	for k: String in ORDER:
		if to.has(k) and not (own == "innkeeper" and k == "inn") and not (own == k):
			out.append({"id": "%s:%s" % [TalkMenu.WHERE, k], "label": ScreenWords.w("talk.menu.where_" + k, {"who": String((to[k] as Dictionary).get("who", ""))}), "order": out.size(), "at": out.size()})
	return out


## What they say, and what is written on the map.
static func answer(ctx: Dictionary, k: String) -> Array:
	var to: Dictionary = places(ctx).get(k, {})
	if to.is_empty():
		return []
	var hero := _hero(ctx)
	var at: Vector2 = to["at"]
	var w := words()
	var d := hero.distance_to(at)
	var turn := absi(("%s|%s" % [ctx.get("key", ""), k]).hash())
	var said := ""
	if d < HERE_M:
		said = _pick(w["here"], turn)
	else:
		var past := passed(ctx, hero, at)
		var a := {"dir": ScreenWords.w("talk.menu.dir_%d" % _eighth(at - hero)), "side": "", "past": ""}
		if past.is_empty():
			said = _pick(w["straight" if d < 60.0 else "far"], turn).format(a)
		else:
			a["past"] = past["noun"]
			var bend := (past["at"] as Vector2 - hero).cross(at - (past["at"] as Vector2))      # x east, y south: a turn to the right is positive
			a["side"] = ScreenWords.w("talk.menu.right" if bend > 0.0 else "talk.menu.left")
			said = _pick(w["past"], turn).format(a)
		var look: Array = (w["look"] as Dictionary).get(k, [])
		if not look.is_empty():
			said += " " + _pick(look, turn / 7)
	var out: Array = [said]
	if mark(ctx, String(to["noun"]) if k != "task" else String(to["who"]), at if not planted else hero):
		out.append({"who": 0, "text": ScreenWords.w("talk.menu.marked", {"place": to["noun"] if k != "task" else to["who"]}), "kind": "note"})
	return out


## The thing he passes on the way from `a` to `b`, {noun, at}: near the straight way, neither where he stands nor at the door. {} for none.
static func passed(ctx: Dictionary, a: Vector2, b: Vector2) -> Dictionary:
	var best := {}
	var bd := ASIDE_M
	var dir := (b - a).normalized()
	for m: Dictionary in marks(ctx):
		var p: Vector2 = m["at"]
		var along := (p - a).dot(dir)
		if along < BEND_M or along > a.distance_to(b) - BEND_M or p.distance_to(b) < BEND_M:
			continue
		var off := absf((p - a).cross(dir))
		if off < bd:
			bd = off
			best = m
	return best


static func mark(ctx: Dictionary, label: String, at: Vector2) -> bool:
	var s: Object = ctx.get("session", null)
	var mk := MapKnowledge.of(s) if s != null else null
	if mk == null or not mk.has_slot(int(ctx["slot"])):
		return false
	for p: Dictionary in (mk.slot(int(ctx["slot"]))["pins"] as Array).duplicate():
		if String(p["label"]) == label:
			mk.unpin(int(ctx["slot"]), int(p["id"]))
	return mk.pin(int(ctx["slot"]), Vector3(at.x, 0.0, at.y), label, TalkMenu.now_of(ctx)) != 0


# ------------------------------------------------------------------ the places

## What he can be sent to from here: {inn / smith / healer / market / task: {at, noun, who?}}.
static func places(ctx: Dictionary) -> Dictionary:
	var out := _belorgard(ctx) if (ctx.get("rec", {}) as Dictionary).is_empty() else _settlement(ctx)
	var t := _task(ctx)
	if not t.is_empty() and not out.is_empty():
		out["task"] = t
	return out


## Whoever the task he follows leads to, while they are in this place and somebody would know where.
static func _task(ctx: Dictionary) -> Dictionary:
	var lv: Node = ctx.get("world", null)
	if not (lv is LivingValley):
		return {}
	var g := QuestGoal.goal(lv, int(ctx["slot"]))
	if g.is_empty() or not bool(g["person"]):
		return {}
	var at := Vector2((g["pos"] as Vector3).x, (g["pos"] as Vector3).z)
	if at.distance_to(_hero(ctx)) > 220.0:
		return {}
	for c: Dictionary in ctx["folk"]:
		if Vector2((c["pos"] as Vector3).x, (c["pos"] as Vector3).z).distance_to(at) < 0.6 and String(c["key"]) != String(ctx["key"]):
			return {"at": at, "who": String(c["name"]), "noun": String(c["name"])}
	return {}


static func _belorgard(ctx: Dictionary) -> Dictionary:
	var lv: Node = ctx.get("world", null)
	var pl := _zones(lv)
	if pl == null:
		return {}
	var n: Dictionary = words()["nouns"]
	var out := {"smith": {"at": pl.anchor("forge", "stand"), "noun": n["forge"]}, "market": {"at": pl.anchor("market", "browse"), "noun": n["market"]}}
	var e := FlagonDoor.of(lv).entry() if lv is LivingValley else {}
	out["inn"] = {"at": _flat(e["outside"]) if not e.is_empty() else pl.anchor("inn_bar", "door"), "noun": n["flagon"]}
	var h: Vector3 = ValleyNeeds.of(lv).point("healer_door") if lv is LivingValley else Vector3.ZERO
	if h.is_finite() and h != Vector3.ZERO:
		out["healer"] = {"at": _flat(h), "noun": n["healer"]}
	return out


static func _zones(lv: Node) -> BelorgardPlaces:
	var ai: Variant = lv.get(&"ai_director") if lv != null else null
	var res: Variant = (ai as Object).get(&"residents") if is_instance_valid(ai) else null
	return (res as Object).get(&"places") as BelorgardPlaces if is_instance_valid(res) else null


static func _settlement(ctx: Dictionary) -> Dictionary:
	var out := {}
	var n: Dictionary = words()["nouns"]
	var types: Dictionary = words()["types"]
	var hero := _hero(ctx)
	for b: Dictionary in (ctx["rec"] as Dictionary).get("buildings", []):
		var k := "inn" if String(b.get("role", "")) == "inn" else String(types.get(String(b.get("type", "")), ""))
		if k == "" or not (b.get("door") is Vector2):
			continue
		if not out.has(k) or hero.distance_to(b["door"]) < hero.distance_to(out[k]["at"]):
			out[k] = {"at": b["door"], "noun": n[k]}
	for p: Dictionary in (ctx["rec"] as Dictionary).get("centre_pieces", []):
		if String(p["type"]) == "market_stall" and not out.has("market"):
			out["market"] = {"at": p["pos"], "noun": n["market"]}
	return out


## What everybody knows and he can see: [{at, noun}].
static func marks(ctx: Dictionary) -> Array:
	var out: Array = []
	var seen: Dictionary = words()["seen"]
	if (ctx.get("rec", {}) as Dictionary).is_empty():
		var pl := _zones(ctx.get("world", null))
		if pl != null:
			for z: String in words()["zones"]:
				if pl.zones.has(z):
					out.append({"at": pl.zones[z]["origin"], "noun": words()["zones"][z]})
		return out
	for list: String in ["buildings", "centre_pieces"]:
		for b: Dictionary in (ctx["rec"] as Dictionary).get(list, []):
			var t := "inn" if String(b.get("role", "")) == "inn" else String(b.get("type", ""))
			if seen.has(t) and not out.any(func(o: Dictionary) -> bool: return o["noun"] == seen[t]):
				out.append({"at": b["pos"], "noun": seen[t]})
			elif seen.has(t):                                  # two of a kind tell nobody the way
				for o: Dictionary in out:
					if o["noun"] == seen[t]:
						o["two"] = true
	return out.filter(func(o: Dictionary) -> bool: return not o.has("two"))


static func _hero(ctx: Dictionary) -> Vector2:
	var h: Vector3 = ctx.get("hero", Vector3.ZERO)
	return _flat(h)


static func _flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


static func _pick(list: Array, turn: int) -> String:
	return String(list[posmod(turn, list.size())])


## 0 north, 2 east, 4 south, 6 west.
static func _eighth(d: Vector2) -> int:
	return posmod(roundi(atan2(d.x, -d.y) / (PI / 4.0)), 8)
