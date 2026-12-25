class_name OneVoice
extends RefCounted
## One strong thing at a time (cloud MQ, docs/cloud/mq/PLAY.md "Who speaks to him in a day"). Three systems come to the
## player of themselves: the great lines (StoryEngine), the town's matters (ValleyMatters: a quarrel, a runner) and the land's
## threads (ValleyOnward: a sign by the road). A man in a great line is not talked at by all three:
##   a day of his line's (StoryEngine.story_day: taken up, a meeting due or held, an ending)   the other two keep still
##   another day while a line is open                                                         one of the two, whichever comes first
##   no line open                                                                             as each bounds itself
## and one mouth says one of them: spoken() keeps a townsman from piling the town's talk, a quarrel and a thread on one greeting.
## Nothing of its own is kept: each day is read off what the three have saved. What is held back comes another day.

## Tests only: everybody speaks whenever he likes, as before.
static var planted_crowd := false


## May `who` ("matters" or "onward") come to the local player of itself today?
static func may(lv: Node, who: String) -> bool:
	var zzt := Time.get_ticks_usec()
	var e := StoryEngine.of(lv.get(&"session") as Object) if lv != null and lv.get(&"session") != null else null
	zzt = LoadTrace.zz(zzt, "one_voice.gd may:19")
	if planted_crowd or e == null:
		return true
	zzt = LoadTrace.zz(zzt, "one_voice.gd may:21")
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "one_voice.gd may:22")
	if e.story_day(slot):
		return false
	zzt = LoadTrace.zz(zzt, "one_voice.gd may:24")
	return e.active_count(slot) == 0 or not came(lv, "onward" if who == "matters" else "matters")


## Has `who` come to him today already?
static func came(lv: Node, who: String) -> bool:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "one_voice.gd came:30")
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "one_voice.gd came:31")
	if who == "stories":
		return StoryEngine.of(s).story_day(slot)
	zzt = LoadTrace.zz(zzt, "one_voice.gd came:33")
	if who == "matters":
		var t := TownMatters.of(s)
		return t != null and t.came_day(slot) == t.day
	zzt = LoadTrace.zz(zzt, "one_voice.gd came:36")
	var log := OnwardLog.of(s)
	zzt = LoadTrace.zz(zzt, "one_voice.gd came:37")
	return log != null and int(log.slot(slot).get("sign_day", -1)) == ValleyPlaces.today(lv)


## Has this greeting already one of the three in it, or the end of a notice he left (ValleyPleas)? (`out`: ValleyTalk's response while it is dressed)
static func spoken(out: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	return not planted_crowd and (out.get("lines", []) as Array).any(func(l: Variant) -> bool: return l is Dictionary and String((l as Dictionary).get("kind", "")) in ["stories", "onward", "matters", "pleas"])
