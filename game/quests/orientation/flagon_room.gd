class_name FlagonRoom
extends RefCounted
## Marta's word about the room under the eaves (QA AUDIT_PLAYTEST_2: the card sends the player to her for it, and her talk had
## nothing of it). One set of words for both places she is spoken to: inside the Flagon (InnEvening) and in the village
## (ValleyTalk). The bed's two rules are the door card's (ValleyRest): from dusk, and not while the watch is after him
## (cloud Z, on the join). She names the price and the hour he will wake; "I'll take it" is the one yes a paid night asks for.

const ASK := "flagon:room"
const TAKE := "flagon:room_take"
const NOT_NOW := "flagon:room_no"
const INN_ID := &"sunken_flagon"


## `menu` with her row, before the attitudes and the farewell. A closed talk and a menu without a farewell stay as they are.
static func with_row(menu: Array) -> Array:
	var out: Array = menu.duplicate()
	for i in menu.size():
		var id := String((menu[i] as Dictionary).get("id", ""))
		if id == ASK:
			return out
		if id == "farewell" or id.begins_with("attitude:"):
			out.insert(i, {"id": ASK, "label": _words("ask")})
			return out
	return out


## Why she lets no room at `minute` of the day to `slot`: "not_yet", "wanted", or "" when she does.
static func refusal(session: Object, slot: int, minute: int) -> String:
	if not ValleyOrientation.may_sleep_at(posmod(minute, 1440)):
		return "not_yet"
	var law: ValleyLaw = ValleyLaw.of(session) if session != null else null
	return "wanted" if law != null and law.refuses_rest(slot) else ""


## Her answer to `choice` (ASK or NOT_NOW): `resp` with new lines and rows. `menu` is the talk's own, for the way back;
## `why`: refusal()'s word, when she lets none; `terms`: what she says of a rank's price (ValleyRegard.room_words).
static func answer(resp: Dictionary, choice: String, menu: Array, rate: int, have: int, wake: String, why := "", terms := "") -> Dictionary:
	var out := resp.duplicate(true)
	out["closed"] = false
	out["outcome"] = ""
	var said := _words("not_now_answer")
	out["menu"] = with_row(menu)
	if choice == ASK and why != "":
		said = _words(why)
	elif choice == ASK and have >= rate:
		var paid := "_paid" if rate == 0 and terms != "" else ""      # for nothing, and not for her boy's sake: somebody else pays (ValleyRegard.room_words)
		said = _words("offer" + paid, rate, have, wake) + (" " + terms if terms != "" else "")
		out["paid"] = paid != ""
		out["menu"] = [{"id": TAKE, "label": _words("take" + paid, rate, have, wake)}, {"id": NOT_NOW, "label": _words("not_now")}]
	elif choice == ASK:
		said = _words("too_poor", rate, have, wake)
	out["lines"] = [{"who": int(resp.get("npc", 0)), "text": said, "kind": "room"}]
	return out


## Where the room is one he walks up to, her "yes" row gives him the key and no night: it does not speak of sleep.
static func row_for_key(resp: Dictionary, rate: int) -> void:
	for r: Dictionary in resp.get("menu", []):
		if String(r["id"]) == TAKE:
			r["label"] = _words("take_key_paid" if bool(resp.get("paid", false)) else "take_key", rate)


static func words_of(id: String) -> String:
	return _words(id)


## Her words are data (quests/data/orientation.json `room`).
static func _words(id: String, rate := -1, have := 0, wake := "") -> String:
	if rate == 0 and id in ["offer", "take", "take_key"]:      # he looks for her boy, or has brought him home
		return WilkinLine.words("room_" + id, {"wake": wake})
	var d: Dictionary = OrientationLine.data().get("room", {})
	return String(d.get(id, "")).format({"rate": rate, "wake": wake, "have": String(d.get("nothing", "")) if have <= 0 else str(have)})


## "I'll take it" at another price (TalkStakes).
static func take_label(rate: int, wake: String) -> String:
	return _words("take", rate, 0, wake)


## The hour a night begun at `minute` of the day ends ("07:00").
static func wake_at(minute: int) -> String:
	var m := posmod(minute + ValleyOrientation.sleep_minutes(posmod(minute, 1440)), 1440)
	return "%02d:%02d" % [m / 60, m % 60]
