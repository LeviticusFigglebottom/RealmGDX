class_name OneVoice
extends RefCounted
## One strong thing at a time (cloud MQ, docs/cloud/mq/PLAY.md "Who speaks to him in a day"). Three systems come to the
## player of themselves: the great lines (StoryEngine), the town's matters (ValleyMatters: a quarrel, a runner) and the land's
## threads (ValleyOnward: a sign by the road). A man in a great line is not talked at by all three:
##   a day of his line's (StoryEngine.story_day: taken up, a meeting due or held, an ending)   the other two keep still
##   another day while a line is open                                                         one of the two, whichever comes first
##   no line open                                                                             as each bounds itself
## and one mouth says one of them: spoken() keeps a townsman from piling the town's talk, a quarrel and a thread on one greeting.
## Before all of them goes the journey's own first line: while it is his (OrientationLine.holds_others, which says why) none of the
## three comes, nor the plot's man (PlotLife).
## Nothing of its own is kept: each day is read off what the three have saved. What is held back comes another day.

## Tests only: everybody speaks whenever he likes, as before.
static var planted_crowd := false


## May `who` ("matters" or "onward") come to the local player of itself today?
static func may(lv: Node, who: String) -> bool:
	var e := StoryEngine.of(lv.get(&"session") as Object) if lv != null and lv.get(&"session") != null else null
	if planted_crowd or e == null:
		return true
	var slot := int(lv.get(&"local_slot"))
	if held(lv):
		return false
	if e.story_day(slot):
		return false
	return e.active_count(slot) == 0 or not came(lv, "onward" if who == "matters" else "matters")


const ALONE_MIN := 2 * 1440              # so long the town leaves a newcomer alone who has not taken Wilkin's matter up

## Has he still his first worry, so that nobody else brings him one? Who walks past Marta, or has not answered her, hears of the
## town again after two days: her door must not shut everybody's mouth for good. (The great lines wait on: StoryEngine.holds.)
static func held(lv: Node) -> bool:
	var l := OrientationLine.of(lv.get(&"session") as Object) if lv != null and lv.get(&"session") != null else null
	var slot := int(lv.get(&"local_slot")) if lv != null else 0
	if planted_crowd or l == null:
		return false
	var since := l.free_for(slot)
	if not l.holds_others(slot):        # the day he brought Wilkin home, or is free of a line he let lie, one matter comes to him: none while a great line's caller is there
		return since >= 0 and since < OrientationLine.HOME_DAY_MIN and ValleyStories.calling(lv) != ""
	if since >= 0:
		return true                     # just home: Marta's thanks have the evening
	return WilkinLine.taken_up(l.facts(slot)) or int((lv.get(&"session") as Object).call(&"_current_chronicle_tick")) - int(l.state(slot).get("offered_tick", 0)) < ALONE_MIN


## Has `who` come to him today already?
static func came(lv: Node, who: String) -> bool:
	var s: Object = lv.get(&"session")
	var slot := int(lv.get(&"local_slot"))
	if who == "stories":
		return StoryEngine.of(s).story_day(slot)
	if who == "matters":
		var t := TownMatters.of(s)
		return t != null and t.came_day(slot) == t.day
	var log := OnwardLog.of(s)
	return log != null and int(log.slot(slot).get("sign_day", -1)) == ValleyPlaces.today(lv)


## Has this greeting already one of the three in it, or the end of a notice he left (ValleyPleas)? (`out`: ValleyTalk's response while it is dressed)
static func spoken(out: Dictionary) -> bool:
	return not planted_crowd and (out.get("lines", []) as Array).any(func(l: Variant) -> bool: return l is Dictionary and String((l as Dictionary).get("kind", "")) in ["stories", "onward", "matters", "pleas", "place_word"])
