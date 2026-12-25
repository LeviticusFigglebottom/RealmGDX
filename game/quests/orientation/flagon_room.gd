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
	var zzt := Time.get_ticks_usec()
	var out: Array = menu.duplicate()
	zzt = LoadTrace.zz(zzt, "flagon_room.gd with_row:17")
	for i in menu.size():
		var id := String((menu[i] as Dictionary).get("id", ""))
		if id == ASK:
			return out
		if id == "farewell" or id.begins_with("attitude:"):
			out.insert(i, {"id": ASK, "label": _words("ask")})
			return out
	zzt = LoadTrace.zz(zzt, "flagon_room.gd with_row:24")
	return out


## Why she lets no room at `minute` of the day to `slot`: "not_yet", "wanted", or "" when she does.
static func refusal(session: Object, slot: int, minute: int) -> String:
	var zzt := Time.get_ticks_usec()
	if not ValleyOrientation.may_sleep_at(posmod(minute, 1440)):
		return "not_yet"
	zzt = LoadTrace.zz(zzt, "flagon_room.gd refusal:31")
	var law: ValleyLaw = ValleyLaw.of(session) if session != null else null
	zzt = LoadTrace.zz(zzt, "flagon_room.gd refusal:32")
	return "wanted" if law != null and law.refuses_rest(slot) else ""


## Her answer to `choice` (ASK or NOT_NOW): `resp` with new lines and rows. `menu` is the talk's own, for the way back;
## `why`: refusal()'s word, when she lets none; `terms`: what she says of a rank's price (ValleyRegard.room_words).
static func answer(resp: Dictionary, choice: String, menu: Array, rate: int, have: int, wake: String, why := "", terms := "") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := resp.duplicate(true)
	zzt = LoadTrace.zz(zzt, "flagon_room.gd answer:39")
	out["closed"] = false
	zzt = LoadTrace.zz(zzt, "flagon_room.gd answer:40")
	out["outcome"] = ""
	zzt = LoadTrace.zz(zzt, "flagon_room.gd answer:41")
	var said := _words("not_now_answer")
	zzt = LoadTrace.zz(zzt, "flagon_room.gd answer:42")
	out["menu"] = with_row(menu)
	zzt = LoadTrace.zz(zzt, "flagon_room.gd answer:43")
	if choice == ASK and why != "":
		said = _words(why)
	elif choice == ASK and have >= rate:
		said = _words("offer", rate, have, wake) + (" " + terms if terms != "" else "")
		out["menu"] = [{"id": TAKE, "label": _words("take", rate, have, wake)}, {"id": NOT_NOW, "label": _words("not_now")}]
	elif choice == ASK:
		said = _words("too_poor", rate, have, wake)
	zzt = LoadTrace.zz(zzt, "flagon_room.gd answer:50")
	out["lines"] = [{"who": int(resp.get("npc", 0)), "text": said, "kind": "room"}]
	zzt = LoadTrace.zz(zzt, "flagon_room.gd answer:51")
	return out


## Her words are data (quests/data/orientation.json `room`).
static func _words(id: String, rate := 0, have := 0, wake := "") -> String:
	var zzt := Time.get_ticks_usec()
	var d: Dictionary = OrientationLine.data().get("room", {})
	zzt = LoadTrace.zz(zzt, "flagon_room.gd _words:57")
	return String(d.get(id, "")).format({"rate": rate, "wake": wake, "have": String(d.get("nothing", "")) if have <= 0 else str(have)})


## The hour a night begun at `minute` of the day ends ("07:00").
static func wake_at(minute: int) -> String:
	var zzt := Time.get_ticks_usec()
	var m := posmod(minute + ValleyOrientation.sleep_minutes(posmod(minute, 1440)), 1440)
	zzt = LoadTrace.zz(zzt, "flagon_room.gd wake_at:63")
	return "%02d:%02d" % [m / 60, m % 60]
