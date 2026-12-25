class_name ServiceTerms
extends RefCounted
## Cloud U enlist: the rules of serving in a realm's host, node-free (data/combat/service.json; the words are the
## theme's, data/themes/<theme>/realm/service_words.json). ValleyService acts on them in the walked town, ServiceLog
## keeps each slot's service. Nothing here draws a random number and nothing holds a player: a service is the plain
## Dictionary of ServiceLog.blank().
##
##   WAGE       by rank and by the day; it accrues at each dawn and is handed over at the roll
##   LINE       a battle stood, a field won, enemies WarTip counted -> marks; marks and battles -> the next rank
##   DESERTION  the pay owed is forfeit, a fine, days still to serve (the other way back)
##   DISCHARGE  a sum by the day and by the battle

const PAY_KNOB := "player.service_pay_mult"
const NONE := ""
const SERVING := "serving"
const DESERTER := "deserter"
const MEN_KIND := "service_file"          # WarBand members lent by the host for a march (wage 0: the realm feeds them)


static func doc() -> Dictionary:
	var raw: Variant = DataRoot.shared_json("combat/service.json")
	return raw if raw is Dictionary else {}


static func words(key: String) -> String:
	var d: Dictionary = ThemeData.cached_json("realm/service_words.json")
	return String((d.get("words", {}) as Dictionary).get(key, key))


static func sub(key: String) -> Dictionary:
	var v: Variant = doc().get(key, {})
	return v if v is Dictionary else {}


## The host's player.service_pay_mult override when it has one, else the data's pay_mult (0 = nobody is taken on).
static func pay_mult(session: Object) -> float:
	var v: Variant = doc().get("pay_mult", 1.0)
	var gs: Variant = session.get(&"game_session") if session != null else null
	if gs is Object and gs != null:
		var ov: Variant = (gs as Object).get(&"config_overrides")
		if ov is Dictionary and (ov as Dictionary).has(PAY_KNOB):
			var o: Variant = (ov as Dictionary)[PAY_KNOB]
			if (o is int or o is float) and not (o is bool):
				v = o
	return clampf(float(v), 0.0, 10.0)


static func ranks() -> Array:
	return doc().get("ranks", []) as Array


static func rank_row(rank: int) -> Dictionary:
	var rs := ranks()
	return rs[clampi(rank, 0, rs.size() - 1)] as Dictionary if not rs.is_empty() else {}


static func rank_word(rank: int) -> String:
	return words("rank." + String(rank_row(rank).get("id", "")))


static func wage(rank: int, mult: float) -> int:
	return maxi(0, roundi(float(rank_row(rank).get("wage_cp", 0)) * mult))


static func terms_offered() -> Array:
	return doc().get("terms", []) as Array


static func bounty(days: int, mult: float) -> int:
	for t: Dictionary in terms_offered():
		if int(t.get("days", 0)) == days:
			return maxi(0, roundi(float(t.get("bounty_cp", 0)) * mult))
	return 0


## The deserter's fine: the bounty taken at signing and some days of a footman's wage.
static func desert_fine(bounty_cp: int, mult: float) -> int:
	return bounty_cp + int(sub("desert").get("fine_days", 5)) * wage(0, mult)


static func days_left(end_day: int, today: int) -> int:
	return maxi(int(sub("desert").get("min_days_left", 2)), end_day - today)


static func discharge_sum(days: int, battles: int, mult: float) -> int:
	var d := sub("discharge")
	return roundi(float(days * int(d.get("cp_per_day", 2)) + battles * int(d.get("cp_per_battle", 10))) * mult)


## Days of wage due from `accrued_day` to `today` (at most max_accrue_days, and none past `end_day`).
static func days_due(accrued_day: int, today: int, end_day: int) -> int:
	return clampi(mini(today, end_day) - accrued_day, 0, int(doc().get("max_accrue_days", 30)))


## Marks for one battle: `tip` is WarTip.bound's row (by_player, excess), `won`, `fell` (carried off it).
static func battle_marks(tip: Dictionary, won: bool) -> Dictionary:
	var m := sub("marks")
	var kills := clampi(int(tip.get("by_player", 0)) - int(tip.get("excess", 0)), 0, int(m.get("max_kills", 3)))
	return {"kills": kills, "marks": int(m.get("stood", 2)) + (int(m.get("won", 1)) if won else 0) + kills * int(m.get("kill", 1))}


## The rank `marks` and `battles` have earned from `rank` on (one step a battle).
static func risen(rank: int, marks: int, battles: int) -> int:
	if rank + 1 >= ranks().size():
		return rank
	var nx := rank_row(rank + 1)
	return rank + 1 if marks >= int(nx.get("marks", 0)) and battles >= int(nx.get("battles", 0)) else rank


## Hours of warning before the call: fewer when the hosts are near, never under one.
static func notice_hours(dist_km: float) -> int:
	var c := sub("call")
	return clampi(floori((dist_km - 1.5) / maxf(0.1, float(c.get("close_km_h", 1.2)))), 1, maxi(1, int(c.get("notice_h", 3))))
