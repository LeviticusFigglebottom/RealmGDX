class_name TownSchoolPart
extends RefCounted
## Cloud SK (docs/cloud/sk/reach/schools.md): the town part "school": whoever keeps a house of a country place and teaches is asked at that
## house's own card, and a counter's "Ask about the town" says who teaches what. The teaching is ValleySchools'.

const PART := "school"


func extra_choices(tl: Object, lv: Node, biz: Dictionary, st: Dictionary) -> Array:
	var sc := ValleySchools.of(lv)
	var t := sc.at_house(lv, String(biz["bid"])) if sc != null else {}
	if t.is_empty() or (tl as TownLife).banned(st) or ValleySchools.book_of(lv) == null or not ValleySchools.has_more(lv, t) or ValleySchools.shy(lv, t) != "":
		return []
	var open := (tl as TownLife).is_open_now(lv, biz)
	var mine := ValleySchools.is_pupil(lv, t)
	var what := TownSchools.list_words((t["skills"] as Array) + ValleySchools._magic_shown(lv, t))
	return [{"id": PART + ":ask", "text": TownSchools.word("row_pupil" if mine else "row", {"who": t["who"]}), "enabled": open,
		"hint": TownSchools.word("row_hint", {"what": what.substr(0, 1).to_upper() + what.substr(1)}) if open else TownSchools.word("no.shut")}]


func choose(tl: Object, lv: Node, biz: Dictionary, _id: String) -> Dictionary:
	var t := ValleySchools.of(lv).at_house(lv, String(biz["bid"]))
	if t.is_empty():
		return {"ok": false, "text": ""}
	(tl as TownLife).put_down()
	ValleySchools.open(lv, t)
	return {"ok": true, "text": ""}


func about_more(_tl: Object, lv: Node, sid: String) -> Array:
	var sc := ValleySchools.of(lv)
	return sc.about(lv, sid) if sc != null else []
