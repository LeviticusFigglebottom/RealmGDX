class_name SkillTreeModel
extends SessionCardsModel
## Cloud SK: the skill trees' screen model, headless. The PC's panel draws it; this never draws.
##   summary_card()        character level, XP to the next, free attribute and focus points, choices waiting
##   attribute_cards()     six attributes: value, the skills under each
##   skill_cards()         every skill: level, learning limit, focus, how fast it is learning now, next tier, chosen perks
##   tree(skill)           ten tiers: level, both perks (name, what it does), which is chosen, locked / open / chosen
##   page(skill)           one skill whole: words, its lines, the focus button and what it gives, the tree
##   now(most)             what stands open to him at this moment, at most `most`, each with what he will feel; the rest is one press further
##   next_choice()         the lowest waiting tier's two perks ({} when none)
##   recent()              what changed and why (newest first): levels and their practice, tiers, choices, points
##   choose / raise_attribute / add_focus   the player's actions (the same calls the choice card makes)
## Names and perk words come from the theme's skill tree files (SkillBook.word); the frame's words from en_ui.json.

const FORMAT := "realm-skill-tree-model/1"


func _init(p_session: Object, p_slot: int = 0, p_strings: UiStrings = null) -> void:
	super(p_session, p_slot, p_strings)


func _book() -> SkillBook:
	return SkillBook.of(session) if session != null else null


func _pace(b: SkillBook, s: String) -> Array:
	var r := b.rate(player_slot, s)
	if r <= 0.0:
		return ["blocked", "skilltree.pace.stopped"]
	var base := b.rate(player_slot, s) / maxf(0.0001, b.rate_mult * float(b.skill_mult.get(s, 1.0)))
	if b.limit(player_slot, s) - b.level(player_slot, s) <= int(b.rules.get("rate", {}).get("taper_band", 10)):
		return ["caution", "skilltree.pace.slowing"]
	return ["active", "skilltree.pace.fast"] if base >= 1.2 else ["info", "skilltree.pace.steady"]


func summary_card() -> Dictionary:
	var b := _book()
	if b == null or not b.has_slot(player_slot):
		return card("skilltree.summary", t("skilltree.title"), [t("error.action.not_ready")], status("idle"), false)
	var pts := b.free_points(player_slot)
	var waiting := b.pending(player_slot).size()
	var lines: Array = [
		t("skilltree.char_level", {"level": b.char_level(player_slot), "xp": int(ceil(b.char_xp_to_next(player_slot)))}),
		t("skilltree.points", {"attr": int(pts["attr"]), "focus": int(pts["focus"])}),
	]
	if waiting > 0:
		lines.append(t("skilltree.waiting", {"count": waiting}))
	var st := status("ready", "skilltree.status.choice") if waiting > 0 else status("info")
	var c := card("skilltree.summary", t("skilltree.title"), lines, st, true)
	c["char_level"] = b.char_level(player_slot)
	c["free_attr"] = int(pts["attr"])
	c["free_focus"] = int(pts["focus"])
	c["waiting"] = waiting
	return c


func attribute_cards() -> Array:
	var out: Array = []
	var b := _book()
	if b == null or not b.has_slot(player_slot):
		return out
	var pts := b.free_points(player_slot)
	for a_v: Variant in b.attributes:
		var a := String((a_v as Dictionary)["id"])
		var names: Array = []
		for s: Variant in (a_v as Dictionary).get("skills", []):
			names.append(b.word("skills", String(s)))
		var v := b.attr(player_slot, a)
		var can := int(pts["attr"]) > 0 and v < int(b.rules.get("attr_max", 10))
		var full := v >= int(b.rules.get("attr_max", 10))
		var lines: Array = [t("skilltree.attr_value", {"value": v, "max": int(b.rules.get("attr_max", 10))}), b.word("attributes", a, "doc")]
		if not full:                             # what one more point gives, in the numbers the learning goes by
			var r: Dictionary = b.rules.get("rate", {})
			var now := float(r.get("base", 0.4)) + float(r.get("per_attr", 0.15)) * v
			lines.append(t("skilltree.attr_gives", {"skills": ", ".join(names), "limit": int((b.rules.get("limit", {}) as Dictionary).get("per_attr", 20)),
				"faster": roundi(float(r.get("per_attr", 0.15)) / maxf(0.01, now) * 100.0)}))
		var why := "" if can else t("skilltree.reason.attr_full" if full else "skilltree.reason.no_attr_points")
		var c := card("skilltree.attr." + a, b.word("attributes", a), lines, status("ready" if can else "info"), can, why)
		c["attribute"] = a
		c["value"] = v
		out.append(c)
	return out


func skill_cards() -> Array:
	var out: Array = []
	var b := _book()
	if b == null or not b.has_slot(player_slot):
		return out
	for s: String in b.skill_order:
		var lv := b.level(player_slot, s)
		var lim := b.limit(player_slot, s)
		var pace := _pace(b, s)
		var into := b.xp(player_slot, s) - float(b.total_xp_for(lv))
		var next_tier := mini(b.tier_count(), lv / b.tier_step() + 1)
		var lines: Array = [
			t("skilltree.level_line", {"level": lv, "limit": lim}),
			t("skilltree.progress", {"have": int(into), "need": b.xp_step(lv)}),
			t("skilltree.focus_line", {"focus": b.focus(player_slot, s), "max": int(b.rules.get("focus_max", 5))}),
			t(String(pace[1])),
		]
		var chosen_names: Array = []
		for t_i in range(1, b.tier_count() + 1):
			var pid := b.chosen(player_slot, s, t_i)
			if pid != "":
				chosen_names.append(b.word("perks", pid))
		if not chosen_names.is_empty():
			lines.append(t("skilltree.chosen", {"perks": ", ".join(chosen_names)}))
		if b.has_step(player_slot, s):              # what a teacher of the country showed him, his for good
			lines.append(t("skilltree.shown", {"step": TownSchools.word("steps.%s.name" % s), "doc": TownSchools.word("steps.%s.doc" % s)}))
		if lv < b.tier_count() * b.tier_step():
			lines.append(t("skilltree.next_tier", {"level": next_tier * b.tier_step()}))
		var c := card("skilltree.skill." + s, b.word("skills", s), lines, status(String(pace[0]), String(pace[1])), true)
		c["skill"] = s
		c["attribute"] = b.attribute_of(s)
		c["level"] = lv
		c["limit"] = lim
		c["focus"] = b.focus(player_slot, s)
		c["waits"] = b.pending(player_slot).any(func(w: Dictionary) -> bool: return String(w["skill"]) == s)
		c["perks_chosen"] = chosen_names.size()
		out.append(c)
	return out


## `open`: he may choose it now, so it says when it would add nothing.
func _perk_row(b: SkillBook, pid: String, open: bool) -> Dictionary:
	return {"id": pid, "name": b.word("perks", pid), "doc": b.perk_doc(player_slot, pid) if open else b.word("perks", pid, "doc")}


func tree(skill_id: String) -> Array:
	var out: Array = []
	var b := _book()
	if b == null or not b.has_slot(player_slot) or not b.skills.has(skill_id):
		return out
	var lv := b.level(player_slot, skill_id)
	for t_i in range(1, b.tier_count() + 1):
		var pr := b.pair(skill_id, t_i)
		var ch := b.chosen(player_slot, skill_id, t_i)
		var at := t_i * b.tier_step()
		var state := "chosen" if ch != "" else ("open" if lv >= at else "locked")
		out.append({"tier": t_i, "level": at, "state": state, "chosen": ch,
			"a": _perk_row(b, String(pr[0]), state == "open"), "b": _perk_row(b, String(pr[1]), state == "open"),
			"status": status("active" if state == "chosen" else "ready" if state == "open" else "idle", "skilltree.tier." + state)})
	return out


## One skill as a page shows it: {skill, title, doc, lines, waiting, focus: {enabled, text, reason, gives}, tiers}.
func page(skill_id: String) -> Dictionary:
	var b := _book()
	if b == null or not b.has_slot(player_slot) or not b.skills.has(skill_id):
		return {}
	var free := int(b.free_points(player_slot)["focus"])
	var f := b.focus(player_slot, skill_id)
	var top := int(b.rules.get("focus_max", 5))
	var lines: Array = [t("skilltree.level_line", {"level": b.level(player_slot, skill_id), "limit": b.limit(player_slot, skill_id)}),
		t("skilltree.progress", {"have": int(b.xp(player_slot, skill_id) - float(b.total_xp_for(b.level(player_slot, skill_id)))), "need": b.xp_step(b.level(player_slot, skill_id))}),
		t(String(_pace(b, skill_id)[1]))]
	var gives := ""
	if f < top:                                  # what one more focus gives, in the numbers the learning goes by
		var per := float((b.rules.get("rate", {}) as Dictionary).get("per_focus", 0.25))
		gives = t("skilltree.focus_gives", {"limit": int((b.rules.get("limit", {}) as Dictionary).get("per_focus", 30)),
			"faster": roundi(per / (1.0 + per * f) * 100.0)})
	var tiers := tree(skill_id)
	return {"skill": skill_id, "title": b.word("skills", skill_id), "doc": b.word("skills", skill_id, "doc"), "lines": lines,
		"waiting": tiers.filter(func(x: Dictionary) -> bool: return String(x["state"]) == "open").size(),
		"focus": {"enabled": free > 0 and f < top, "text": t("skilltree.focus_line", {"focus": f, "max": top}), "gives": gives,
			"reason": t("skilltree.reason.focus_full") if f >= top else (t("skilltree.reason.no_focus_points") if free <= 0 else ""), "free": free},
		"tiers": tiers}


## What he can do about himself now, for the top of the page (lead, 31 December: two or three things, each with what he will feel of it):
## {open: [..], more: how many stand open beside these, next: {..}}. An open row is {kind, skill, title, feel, act}:
##   "perk"   a choice that waits: `a` and `b` ({id, name, doc})   act ["choose", skill, tier]
##   "focus"  a free focus point, on what he has practised most     act ["add_focus", skill]
##   "attr"   a free attribute point, under that same skill         act ["raise_attribute", attribute]
## `next` is the nearest choice still to come in what he does most, {} while something is open: {skill, title, level, at, a, b}.
func now(most := 3) -> Dictionary:
	var b := _book()
	var out := {"open": [], "more": 0, "next": {}}
	if b == null or not b.has_slot(player_slot):
		return out
	var all: Array = []
	for p: Dictionary in b.pending(player_slot):
		var s := String(p["skill"])
		all.append({"kind": "perk", "skill": s, "title": t("skilltree.now.perk", {"name": b.word("skills", s)}), "feel": "",
			"a": _perk_row(b, String(p["a"]), true), "b": _perk_row(b, String(p["b"]), true), "act": ["choose", s, int(p["tier"])]})
	var does := b.skill_order.duplicate()            # what he has practised most first; the book's own order between equals
	does.sort_custom(func(x: String, y: String) -> bool:
		var dx := b.xp(player_slot, x) - b.xp(player_slot, y)
		return dx > 0.0 if not is_zero_approx(dx) else b.skill_order.find(x) < b.skill_order.find(y))
	var pts := b.free_points(player_slot)
	for s: String in does:
		if int(pts["focus"]) > 0 and bool((page(s)["focus"] as Dictionary)["enabled"]):
			all.append({"kind": "focus", "skill": s, "title": t("skilltree.now.focus", {"name": b.word("skills", s)}), "feel": String((page(s)["focus"] as Dictionary)["gives"]), "act": ["add_focus", s]})
			break
	if int(pts["attr"]) > 0:
		for s: String in does:
			var a := b.attribute_of(s)
			if b.attr(player_slot, a) < int(b.rules.get("attr_max", 10)):
				var c: Dictionary = attribute_cards().filter(func(x: Dictionary) -> bool: return String(x["attribute"]) == a)[0]
				all.append({"kind": "attr", "skill": s, "title": t("skilltree.now.attr", {"name": b.word("attributes", a)}), "feel": String((c["lines"] as Array).back()), "act": ["raise_attribute", a]})
				break
	out["open"] = all.slice(0, most)
	out["more"] = maxi(0, all.size() - most)
	if all.is_empty() and not planted_empty:
		for s: String in does:
			var tier := b.level(player_slot, s) / b.tier_step() + 1
			if tier <= b.tier_count():
				var pr := b.pair(s, tier)
				out["next"] = {"skill": s, "title": t("skilltree.now.next", {"name": b.word("skills", s), "level": tier * b.tier_step(), "have": b.level(player_slot, s)}),
					"level": b.level(player_slot, s), "at": tier * b.tier_step(), "a": _perk_row(b, String(pr[0]), false), "b": _perk_row(b, String(pr[1]), false)}
				break
	return out


static var planted_empty := false        # tests: nothing open and nothing said of what comes next


func next_choice() -> Dictionary:
	var b := _book()
	if b == null or not b.has_slot(player_slot):
		return {}
	var pend := b.pending(player_slot)
	if pend.is_empty():
		return {}
	var p: Dictionary = pend[0]
	return {"skill": String(p["skill"]), "skill_name": b.word("skills", String(p["skill"])), "tier": int(p["tier"]),
		"level": int(p["tier"]) * b.tier_step(), "a": _perk_row(b, String(p["a"]), true), "b": _perk_row(b, String(p["b"]), true),
		"waiting": pend.size()}


## Newest first: [{text, kind, skill}] in the player's words.
func recent() -> Array:
	var out: Array = []
	var b := _book()
	if b == null or not b.has_slot(player_slot):
		return out
	var lg := b.recent(player_slot)
	lg.reverse()
	for e_v: Variant in lg:
		var e: Dictionary = e_v
		var s := String(e.get("skill", ""))
		var text := ""
		match String(e.get("kind", "")):
			"level":
				text = t("skilltree.recent.level", {"skill": b.word("skills", s), "level": int(e.get("value", 0)),
					"why": _why(String(e.get("why", "")))})
			"chosen":
				text = t("skilltree.recent.chosen", {"skill": b.word("skills", s), "perk": b.word("perks", String(e.get("value", "")))})
			"unpicked":
				text = t("skilltree.recent.unpicked", {"skill": b.word("skills", s), "perk": b.word("perks", String(e.get("value", "")))})
			"char_level":
				text = t("skilltree.recent.char_level", {"level": int(e.get("value", 0))})
			_:
				continue
		out.append({"text": text, "kind": String(e.get("kind", "")), "skill": s})
	return out


## A source id in the player's words (the source's own `doc` is for designers): "weapon_hit:blade" -> "fighting".
func _why(source_id: String) -> String:
	var key := "skilltree.why." + source_id.get_slice(":", 0)
	return t(key) if strings.has_key(key) else t("skilltree.why.practice")


func choose(skill_id: String, tier: int, side: String) -> Dictionary:
	var b := _book()
	return b.choose(player_slot, skill_id, tier, side) if b != null else {"ok": false, "reason": "not_ready"}


func raise_attribute(attr_id: String) -> Dictionary:
	var b := _book()
	return b.raise_attribute(player_slot, attr_id) if b != null else {"ok": false, "reason": "not_ready"}


func add_focus(skill_id: String) -> Dictionary:
	var b := _book()
	return b.add_focus(player_slot, skill_id) if b != null else {"ok": false, "reason": "not_ready"}


func snapshot() -> Dictionary:
	return {"format": FORMAT, "slot": player_slot, "summary": summary_card(), "attributes": attribute_cards(),
		"skills": skill_cards(), "next_choice": next_choice(), "recent": recent()}
