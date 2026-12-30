class_name TownWorks
extends RefCounted
## Cloud PR (the lead, 30 December; SIM_CONTRACT 20.26): the crown's works in a town, as one meets them. What a crown does not need goes out
## as wages, and while a player is in the world the Chronicle names what they are paid for (EK_TOWN_WORKS: roofs, granary, well, road, bridge).
## Here the board of a country town says so, and any keeper asked about the town; in the player's own town TownYear has it in a greeting.
## Reads only; nothing is saved. Words: data/themes/<theme>/towns/year.json `board_*`.

const PART := "works"


## The works of the town `sid` (a Chronicle settlement) on `today`: TownYear.work_of's rows, the running one first; [] when there is none.
static func now(ch: Object, sid: int, today: int) -> Array:
	var out: Array = TownYear.rows(ch, sid, today).filter(func(r: Dictionary) -> bool: return r.has("work") and today <= int(r["last"]))
	out.reverse()                     # the newest first
	return out


## What the board says of it, "" when there is nothing.
static func notice(ch: Object, sid: int, today: int) -> String:
	var l := now(ch, sid, today)
	if l.is_empty():
		return ""
	var left := int(l[0]["last"]) - today + 1
	return String(TownYear.doc().get("board_" + String(l[0]["work"]), "")).format({"who": l[0]["who"], "days": TownYear.age_words(left) if left > 1 else "", "until": TownYear.until_words(left)})


func about_more(_tl: Object, lv: Node, sid: String) -> Array:
	var s: Object = lv.get(&"session")
	var ch: Variant = s.get(&"chronicle") if s != null else null
	if not (ch is Object):
		return []
	var home := sid == TownLife.VALLEY_SID
	var n := notice(ch, int(s.get(&"active_settlement_id")) if home else int(sid.trim_prefix("s")), TownLife.today(lv))
	return [n] if n != "" else []
