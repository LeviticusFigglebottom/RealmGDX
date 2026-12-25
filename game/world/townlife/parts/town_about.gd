class_name TownAbout
extends RefCounted
## Cloud CT part "about" (INBOX 11:05 ET item 3): at a generated town's business, "Ask about <town>" opens a page of
## what the keeper says of the town (TownIdentity.about): what it is known for, what it lacks, its neighbours, what it
## thinks of you, and the one thing only it has. Words: towns/identity.json `ask`. Belorgard's businesses do not offer
## it (the hub is not a generated town). Nothing is saved: the words follow the world and the slot's fame.

const PART := "about"


func extra_choices(tl: Object, lv: Node, biz: Dictionary, _st: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	var town: Dictionary = (tl as TownLife).town_of(lv, String(biz.get("sid", "")))
	zzt = LoadTrace.zz(zzt, "town_about.gd extra_choices:13")
	if not bool(town.get("own_people", false)):
		return []
	zzt = LoadTrace.zz(zzt, "town_about.gd extra_choices:15")
	var ad: Dictionary = TownIdentity.doc().get("ask", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_about.gd extra_choices:16")
	var v := {"town": String(town.get("name", ""))}
	zzt = LoadTrace.zz(zzt, "town_about.gd extra_choices:17")
	return [{"id": PART + ":town", "text": TownIdentity.fill(String(ad.get("label", "")), v), "enabled": true,
		"hint": TownIdentity.fill(String(ad.get("hint", "")), v)}]


func choose(tl: Object, lv: Node, biz: Dictionary, _id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var t := tl as TownLife
	zzt = LoadTrace.zz(zzt, "town_about.gd choose:23")
	var sid := String(biz.get("sid", ""))
	zzt = LoadTrace.zz(zzt, "town_about.gd choose:24")
	var town: Dictionary = t.town_of(lv, sid)
	zzt = LoadTrace.zz(zzt, "town_about.gd choose:25")
	var lines := about_lines(t, lv, town)
	zzt = LoadTrace.zz(zzt, "town_about.gd choose:26")
	var ad: Dictionary = TownIdentity.doc().get("ask", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_about.gd choose:27")
	var v := {"town": String(town.get("name", ""))}
	zzt = LoadTrace.zz(zzt, "town_about.gd choose:28")
	t.show_page(lv, PART, {"title": TownIdentity.fill(String(ad.get("title", "")), v), "subtitle": String(biz.get("keeper", "")),
		"body": "\n\n".join(PackedStringArray(lines)), "facts": [],
		"choices": [TownBoard._choice(TownBoard.PART + ":find", TownBoard.word("find"), TownBoard.word("find_hint", v)), TownBoard._choice(TownBoard.PART + ":trade", TownBoard.word("trade"), TownBoard.word("trade_hint")),
			{"id": "back", "text": TownCatalog.word("back"), "enabled": true, "hint": ""}], "show_hints": true})
	zzt = LoadTrace.zz(zzt, "town_about.gd choose:32")
	return {"ok": true, "text": "\n".join(PackedStringArray(lines)), "lines": lines}


## What a keeper of `town` says of it now, for the local slot.
static func about_lines(t: TownLife, lv: Node, town: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "town_about.gd about_lines:38")
	var slot := int(lv.get(&"local_slot")) if lv.get(&"local_slot") != null else 0
	zzt = LoadTrace.zz(zzt, "town_about.gd about_lines:39")
	var sid := String(town.get("sid", ""))
	zzt = LoadTrace.zz(zzt, "town_about.gd about_lines:40")
	var log := TownLifeLog.of(s)
	zzt = LoadTrace.zz(zzt, "town_about.gd about_lines:41")
	var trouble := false
	zzt = LoadTrace.zz(zzt, "town_about.gd about_lines:42")
	for e: Dictionary in t.towns(lv):
		if String((e["town"] as Dictionary).get("sid", "")) != sid:
			continue
		for b: Dictionary in (e["businesses"] as Array):
			var st := log.biz(slot, String(b["bid"]))
			if not st.is_empty() and (t.banned(st) or int(st.get("friend", 0)) < 0):
				trouble = true
	zzt = LoadTrace.zz(zzt, "town_about.gd about_lines:49")
	var lines := TownIdentity.about(town, t.towns(lv), log.fame(slot, sid), trouble, sid == TownLife.VALLEY_SID and KnownHere.taken_over(s.get(&"journey")))
	zzt = LoadTrace.zz(zzt, "town_about.gd about_lines:50")
	for hn: String in t.handlers.keys():   # what is going on there now (TownMatter)
		if (t.handlers[hn] as Object).has_method(&"about_more"):
			lines.append_array((t.handlers[hn] as Object).call(&"about_more", t, lv, sid) as Array)
	zzt = LoadTrace.zz(zzt, "town_about.gd about_lines:53")
	return lines
