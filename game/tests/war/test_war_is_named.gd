extends "res://tests/war/test_enlist_journey.gd"
## Cloud Z, QA AUDIT_6 no. 5 (the lead, 23 December): whoever begins "A Land at War" is told which war it is. New Journey by its
## buttons, two days in the town: the card he arrives with, the goal line, the board, the notices, the serjeant, and a talk with
## every resident who can be met, opened and asked what a stranger asks. A sentence names the war when it says "war" (or a word
## for it) and one of the two realms by name.
##   NAMED   the arrival or the goal says it, the board or a notice says it, and at least FOLK people say it in their talk
##   PLANT   the same sentences with the realms' names taken out count nothing
##   seeds:  WAR_NAMED_SEED (1)

const FOLK := 5
const WARLIKE: Array[String] = ["war", "fight", "host", "march", "siege", "besieg", "battle", "banner", "levy", "soldier", "army"]

var _said: Array = []            # [where, sentence]


func _names() -> Array[String]:
	var out: Array[String] = []
	var sv := _sv()
	var ch: Object = v.session.chronicle
	var realms: Array = ch.call(&"get_realms")
	var ours: Array = []
	for b: Dictionary in sv.banners():
		if ValleyService.calls_to(b) != "":
			ours.append(int(b.get("realm", b.get("id", 0))))
	var home := int((ch.call(&"get_settlement", v.session.active_settlement_id) as Dictionary).get("owner", 0)) if ch.has_method(&"get_settlement") else 0
	ours.append(home)
	for r: Dictionary in realms:
		if int(r.get("id", 0)) in ours and not Array(r.get("enemies", [])).is_empty():
			out.append(String(r.get("name", "")))
			for e: Variant in r["enemies"]:
				for q: Dictionary in realms:
					if int(q.get("id", 0)) == int(e):
						out.append(String(q.get("name", "")))
	var short: Array[String] = []
	for n: String in out:
		var s := n.get_slice(" of ", 1) if n.contains(" of ") else n
		if s != "" and not short.has(s):
			short.append(s)
	return short


static func count(said: Array, names: Array) -> Array:
	return said.filter(func(row: Array) -> bool:
		var t := String(row[1])
		var low := t.to_lower()
		return names.any(func(n: String) -> bool: return t.contains(n)) and WARLIKE.any(func(w: String) -> bool: return low.contains(w)))


func _hear(where: String, text: String) -> void:
	for line: String in text.split("\n"):
		for part: String in line.split(". "):
			if part.strip_edges() != "":
				_said.append([where, part.strip_edges()])


func _round() -> void:
	_hear("goal", ValleyFirstHour.of(v).goal())
	for q: Dictionary in v.session.notice_feed.get_journal(v.local_slot):
		_hear("notice", String(q.get("text", "")))
	for n: Dictionary in v.quest_board_notices() if v.has_method(&"quest_board_notices") else []:
		_hear("board", str(n))
	var talk := ValleyTalk.of(v)
	for k: String in v.ai_director.residents.by_key:
		var npc: int = v.session.deeds.person_by_key(k)
		if npc == 0:
			continue
		var r: Dictionary = talk.talk_to(npc)
		if r.is_empty() or not talk.is_open():
			continue
		for l: Dictionary in r.get("lines", []):
			_hear("talk:" + k, String(l.get("text", "")))
		for m: Dictionary in r.get("menu", []):
			var id := String(m.get("id", ""))
			if id.begins_with("topic:"):
				var a: Dictionary = talk.choose(id)
				for l2: Dictionary in a.get("lines", []):
					_hear("talk:" + k, String(l2.get("text", "")))
				if not talk.is_open():
					break
		if talk.is_open():
			talk.close()
		await _frames(1)


func _run() -> void:
	var sd := OS.get_environment("WAR_NAMED_SEED")
	if not _ok("NAMED", "New Journey, \"A Land at War\", boots the valley", await _boot("war_named", "war", int(sd) if sd != "" else 1)):
		_finish_named()
		return
	_hear("arrival", str(p.boot_info))
	_hear("arrival", "\n".join(_texts_now()))
	await _close_cards()
	var names := _names()
	await _round()
	v.living_clock.advance_minutes(1440)
	await _frames(20)
	await _close_cards()
	await _round()
	var hit := count(_said, names)
	var by := {}
	for h: Array in hit:
		by[h[0]] = int(by.get(h[0], 0)) + 1
	for h: Array in hit.slice(0, 14):
		print("  %s: %s" % [h[0], String(h[1]).left(200)])
	var folk := by.keys().filter(func(w: String) -> bool: return w.begins_with("talk:")).size()
	print("  realms %s; %d sentences heard, %d name the war: %s" % [names, _said.size(), hit.size(), by])
	_ok("NAMED", "what he is told on arriving, or his goal, names the war", by.has("arrival") or by.has("goal"), str(by.keys()))
	_ok("NAMED", "a notice names it", by.has("notice") or by.has("board"), str(by.keys()))
	_ok("NAMED", "at least %d people of the town name it when he talks with them" % FOLK, folk >= FOLK, "%d of the town" % folk)
	_ok("PLANT", "without the realms' names nothing is counted", count(_said, []).is_empty() and count(_said.map(func(r: Array) -> Array:
		var t := String(r[1])
		for n: String in names:
			t = t.replace(n, "that realm")
		return [r[0], t]), names).is_empty())
	_finish_named()


func _texts_now() -> Array:
	var out: Array = []
	_texts(root, out)
	return out


func _finish_named() -> void:
	await _quit_journey()
	print("war_is_named: %d/%d checks pass" % [_checks - _fails, _checks])
	quit(1 if _fails > 0 else 0)
