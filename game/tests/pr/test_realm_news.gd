extends SceneTree
## Cloud PR gate (the lead, 1 January): a lord killed, an heir married, a petition answered, a claim pressed are heard of in town, at court and on the road.
##   RN1 every kind out of hand-made events, with its names; PLANTED: another realm's, a secret one, one too old and a raiders' captain are not told
##   RN2 every kind has words for the herald, the road and the court, none with a brace left open; the player's hand is told of where he had one
##   RN3 a real journey: its ruler is killed by the player's deed; the day after the herald says killed, and not "is no more"; once only; the board has it
##   RN4 the crier's list and the clerk's line tell the same, and some on the road do, others not; after the days are over nobody does
##   RN5 years of a real world: whatever it makes by itself is told in whole sentences; how often, printed
##   RN7 what the home council granted or refused is told on the road, and not twice at the hall
##   RN6 after a load nothing is cried again
##   godot --headless --path game --script res://tests/pr/test_realm_news.gd [-- years=10 preset=old_empire seed=12]   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const DAY := 1440
const A := 5 << 20            # made-up ids: only the names' table and the type matter
const B := A + 1
const PLAYER := 777

var u: RefCounted
var evs: Array = []
var why := {}


func _initialize() -> void:
	_go.call_deferred()


func _e(id: int, kind: String, text: String, acts: Array, more := {}) -> void:
	var d := {"id": id, "kind": (load("res://people/people_enums.gd") as GDScript).get(&"EVENT_KINDS").find(StringName(kind)), "text": text, "tick": 100 * DAY - 600, "place": 31, "importance": 0.5, "secret": false, "subkind": 0,
		"realms": PackedInt64Array([A]), "actors": acts.map(func(i: int) -> Dictionary: return {"id": i, "type": 5 if i in [A, B] else (3 if i == 31 else 1), "role": 0})}
	d.merge(more, true)
	evs.append(d)


func _rows(days := 3) -> Array:
	var ps: Array[int] = [PLAYER]
	return RealmNews.pick(evs, A, 100 * DAY, days, {A: "the Kingdom of Ald", B: "the Duchy of Orr"}, {31: {"name": "Keld", "owner": A}, 32: {"name": "Morr", "owner": B}}, ps,
		func(id: int) -> int: return int(why.get(id, 0)))


func _one(what: String, want: Array) -> bool:
	var r := _rows()
	var ok := r.size() == 1 and String(r[0]["what"]) == what
	for w: String in RealmNews.ORDER if ok else []:
		if w != what:
			continue
		for where: String in ["cried", "court"]:
			var t := RealmNews.line(null, where, r[0])
			ok = ok and t != "" and not t.contains("{") and not t.contains("  ") and want.any(func(n: String) -> bool: return t.contains(n))
		for n in 2:
			var t2 := RealmNews.line(null, "road", r[0], n)
			ok = ok and t2 != "" and not t2.contains("{")
	if not ok:
		print("   ", what, " -> ", r)
	evs.clear()
	why.clear()
	return ok


func _made_up() -> void:
	var bad := []
	var t := func(what: String, want: Array) -> void:
		if not _one(what, want):
			bad.append(what)
	_e(1, "Death", "DEATH     Odo of Keld (ruler) dies aged 61 at Keld", [11])
	_e(2, "Succession", "CROWN     Una of Keld succeeds Odo of Keld in the Kingdom of Ald", [A, 12, 11])
	why[2] = 1
	t.call("died", ["Una of Keld"])
	_e(1, "Death", "DEATH     Odo of Keld (ruler) dies aged 61 at Keld", [11, PLAYER])
	_e(2, "Succession", "CLAIM     Una of Keld takes the rule of the Kingdom of Ald from Odo of Keld, raised by Wanderer", [A, 12, 11, PLAYER], {"subkind": 2})
	var hand := _rows()
	u.check(hand.size() == 1 and int(hand[0]["by_player"]) == PLAYER and RealmNews.line(null, "road", hand[0]).contains("a stranger had a hand") and not RealmNews.line(null, "cried", hand[0]).contains("stranger"), "RN2 his hand is told of on the road and at court, and the herald keeps it out of the cry", hand)
	t.call("slain", ["Una of Keld"])
	_e(1, "FellInBattle", "FALLEN    Odo of Keld (ruler) falls leading the host of the Kingdom of Ald", [11, A], {"place": 0})
	_e(2, "Succession", "CROWN     Una of Keld succeeds Odo of Keld in the Kingdom of Ald", [A, 12, 11])
	why[2] = 1
	t.call("battle", ["Una of Keld"])
	_e(2, "Succession", "COUP      Una of Keld seizes the rule of the Kingdom of Ald from Odo of Keld", [A, 12, 11, 13], {"subkind": 1})
	t.call("coup", ["Una of Keld"])
	_e(2, "Succession", "CLAIM     Una of Keld takes the rule of the Kingdom of Ald from Odo of Keld, raised by Ivo", [A, 12, 11, 13], {"subkind": 2})
	t.call("claim", ["Una of Keld"])
	_e(2, "Succession", "VOTE      Una of Keld takes the seat of Odo of Keld in the Kingdom of Ald", [A, 12, 11], {"subkind": 3})
	t.call("voted", ["Una of Keld"])
	_e(1, "Execution", "GALLOWS   Odo of Keld is hanged at Keld by order of Una of Ald", [11, 12])
	t.call("lord_hanged", ["Odo of Keld"])
	_e(1, "FellInBattle", "FALLEN    Odo of Keld (noble) falls leading the host of the Kingdom of Ald", [11, A], {"place": 0})
	t.call("lord_fell", ["Odo of Keld"])
	_e(1, "Death", "DEATH     Odo of Keld (noble) dies aged 61 at Keld", [11, 13])
	t.call("lord_slain", ["Odo of Keld"])
	_e(1, "Married", "MARRIAGE  Una of Keld weds Ivo of Morr at Keld", [12, 13])
	t.call("wed", ["Ivo of Morr"])
	_e(1, "Married", "MARRIAGE  Una of Keld weds Ivo of Morr at Keld", [12, 13])
	_e(2, "MarriagePact", "PACT      the Kingdom of Ald and the Duchy of Orr are bound by marriage", [A, B, 12, 13])
	why[2] = 1
	t.call("pact", ["Duchy of Orr"])
	_e(1, "SuccessionCrisis", "CRISIS    Ivo of Morr disputes the succession in the Kingdom of Ald", [13, A])
	t.call("crisis", ["Ivo of Morr"])
	_e(1, "Inheritance", "CLAIM     the Duchy of Orr claims the Kingdom of Ald by the blood of Ivo of Morr, child of Odo of Keld", [B, A, 13, 11])
	t.call("blood", ["Duchy of Orr"])
	_e(1, "Riot", "RIOT      Keld is heard, and goes home", [31, 12, A], {"subkind": 2})
	t.call("heard", ["Keld"])
	_e(1, "Riot", "RIOT      Keld is not heard, and goes home", [31, 12, A], {"subkind": 3})
	t.call("unheard", ["Keld"])
	u.check(bad.is_empty(), "RN1 every kind is read from its event, and RN2 has words for herald, road and court", bad)
	_e(1, "Married", "MARRIAGE  Una of Morr weds Ivo of Morr at Morr", [12, 13], {"realms": PackedInt64Array([B])})
	_e(2, "SuccessionCrisis", "CRISIS    Ivo of Morr disputes the succession in the Kingdom of Ald", [13, A], {"secret": true})
	_e(3, "Death", "DEATH     Odo the Red (criminal) dies aged 31 at Keld", [11, PLAYER])
	_e(4, "Married", "MARRIAGE  Una of Keld weds Ivo of Keld at Keld", [12, 13], {"importance": 0.1})
	_e(5, "Riot", "RIOT      Morr is heard, and goes home", [32, 12, B], {"subkind": 2, "place": 32})
	var none := _rows()
	evs.clear()
	_e(1, "SuccessionCrisis", "CRISIS    Ivo of Morr disputes the succession in the Kingdom of Ald", [13, A], {"tick": 90 * DAY})
	u.check(none.is_empty() and _rows().is_empty() and _rows(12).size() == 1, "RN1 planted: another realm's, a secret, a raiders' captain, a common wedding and an old matter are not told", none)
	evs.clear()
	var doc := RealmNews.doc(null)
	var holes := []
	for w: String in RealmNews.ORDER:
		for where: String in ["cried", "road", "court"] if not w.begins_with("motion_") else ["road"]:
			if not (doc[where] as Dictionary).has(w):
				holes.append(where + "." + w)
		if w != "crisis" and not w.begins_with("motion_") and not (doc["titles"] as Dictionary).has(w):      # a rival's herald is the watch's own
			holes.append("titles." + w)
	u.check(holes.is_empty(), "RN2 no kind without words", holes)


func _owner(s: ValleySession) -> int:
	for st: Dictionary in s.chronicle.call(&"get_settlements"):
		if int(st["id"]) == int(s.active_settlement_id):
			return int(st["owner"])
	return 0


func _realm(s: ValleySession, id: int) -> Dictionary:
	for r: Dictionary in s.chronicle.call(&"get_realms"):
		if int(r["id"]) == id:
			return r
	return {}


func _go() -> void:
	u = U.new("realm_news")
	var years := 10
	var preset := "old_empire"
	var seed_v := 12
	for a in OS.get_cmdline_user_args():
		if a.begins_with("years="):
			years = int(a.get_slice("=", 1))
		elif a.begins_with("preset="):
			preset = a.get_slice("=", 1)
		elif a.begins_with("seed="):
			seed_v = int(a.get_slice("=", 1))
	_made_up()
	var s := ValleySession.new()
	var got := s.boot({"preset": preset, "seed": seed_v, "jump_in_year": 2, "player_slots": [0]})
	if not bool(got.get("ok", false)):
		u.check(false, "RN3 a journey", got)
		quit(u.finish())
		return
	var ch: Object = s.chronicle
	var rw: RealmWatch = s.realm_watch
	rw.update(true)
	var rid := _owner(s)
	var old := _realm(s, rid)
	var did: Dictionary = (s.quest_director as Object).call(&"deed_kill_bandit_captain", ch, 0, int(old["capital"]), int(old["leader"]), s.quest_log)      # as the crown story does it (ValleyStories "kill")
	var n0 := rw.log.size()
	for _d in 2:
		ch.call(&"advance_days", 1)
		rw.update(false)
	var cried: Array = rw.log.slice(n0).filter(func(x: Dictionary) -> bool: return String(x["id"]).begins_with("ruler|%d" % rid) or String(x["id"]).begins_with("news|"))
	var now := _realm(s, rid)
	var first: Dictionary = cried[0] if not cried.is_empty() else {}
	u.check(int(now["leader"]) != int(old["leader"]) and cried.size() == 1 and String(first.get("kind", "")) == "slain" and String(first["text"]).contains("%s has been killed" % String(old["leader_name"])) and String(first["text"]).contains(String(now["leader_name"])),
		"RN3 the herald says that the ruler was killed, and who rules", [did, cried])
	var board: Array = (s.quest_board as Object).get(&"proclamations")
	u.check(board.any(func(p: Dictionary) -> bool: return String(p["text"]) == String(first.get("text", "-"))), "RN3 and it hangs on the board", board.size())
	var sid := int(s.active_settlement_id)
	var host := _Host.new()
	host.session = s
	var crier := TownCity.news(host, sid)
	var clerk := ValleyFactionHall.court_news(s)
	u.check(not crier.is_empty() and String(crier[0]["text"]).contains("has been killed") and not String(crier[0]["text"]).contains("Hear ye") and crier.filter(func(c: Dictionary) -> bool: return String(c["text"]).contains(String(now["leader_name"]))).size() == 1,
		"RN4 the crier tells it, and once", crier)
	u.check(clerk.contains(String(old["leader_name"])) and clerk.contains("looks at you a moment longer"), "RN4 the clerk tells it, and has an eye on him", clerk)
	var told := 0
	for i in 200:
		var l := RealmNews.road_line(s, sid, "party%d" % i)
		told += 1 if l.contains(String(now["leader_name"])) and l.contains("a stranger had a hand") else 0
	u.check(told > 80 and told < 160, "RN4 some on the road bring it, not all", told)
	var mem := {}
	var words := {}
	for i in 200:
		var l := RealmNews.road_line(s, sid, "party%d" % i, mem)
		if l.contains(String(now["leader_name"])):
			words[l] = int(words.get(l, 0)) + 1
	u.check(words.size() == 2 and words.values() == [1, 1], "RN4 no two in the same words, and then it is talked out", words)
	# RN6: saved, loaded, looked at again.
	rw.from_save_dict(rw.to_save_dict())
	var n1 := rw.log.size()
	rw.update(false)
	u.check(rw.log.slice(n1).filter(func(x: Dictionary) -> bool: return String(x["id"]).begins_with("news|") or String(x["id"]).begins_with("ruler|")).is_empty(), "RN6 after a load nothing of it is cried again", rw.log.slice(n1))
	for _d in 15:
		ch.call(&"advance_days", 1)
	u.check(RealmNews.of(s, sid, 14).filter(func(r: Dictionary) -> bool: return String(r["what"]) == "slain").is_empty(), "RN4 after two weeks nobody speaks of it", RealmNews.of(s, sid, 14))
	# RN7: the home council said yes, and no.
	var c := ValleyCouncil.of(s)
	var heard := []
	for yes: bool in [true, false]:
		c.outcomes.clear()
		c._outcome("sitting", c.town_faction(), "m1", "fund_watch", "Fund Town Watch", "", c.today())["passed"] = yes
		var l7 := RealmNews.road_line(s, sid, _one_who_tells(s, sid))
		heard.append(l7)
	var away := RealmNews.of(s, sid + 1, 3).filter(func(r: Dictionary) -> bool: return String(r["what"]).begins_with("motion_"))
	u.check(String(heard[0]).contains("Fund Town Watch") and String(heard[1]).contains("said no") and ValleyFactionHall.court_news(s) == "" and away.is_empty(),
		"RN7 the road knows what the home council granted and refused; the hall does not say it twice; planted: no other town's people tell it as theirs", heard)
	c.outcomes.clear()
	host.free()
	# RN5
	var count := {}
	var slips := []
	var seen := {}
	var realms := 0
	var us := 0
	for _i in years * 120:
		ch.call(&"advance_days", 3)
		var setl := {}
		for st: Dictionary in ch.call(&"get_settlements"):
			setl[int(st["id"])] = st
		for r: Dictionary in ch.call(&"get_realms"):
			if not bool(r.get("alive", false)):
				continue
			realms += 1
			var t0 := Time.get_ticks_usec()
			var rows := RealmNews.of_realm(ch, int(r["id"]), setl, 3)
			us = maxi(us, Time.get_ticks_usec() - t0)
			for row: Dictionary in rows:
				if seen.has([int(r["id"]), int(row["event"])]):
					continue
				seen[[int(r["id"]), int(row["event"])]] = true
				var what := String(row["what"])
				count[what] = int(count.get(what, 0)) + 1
				for where: String in ["cried", "road", "court"]:
					var l := RealmNews.line(s, where, row, int(count[what]))
					if l == "" or l.contains("{") or l.contains("  ") or l.contains(" ,") or l.contains(" ."):
						slips.append([what, where, l])
				if int(count[what]) == 1:
					print("     %s: %s" % [what, RealmNews.line(s, "cried", row)])
	var all := 0
	for k: String in count:
		all += int(count[k])
	print("     %d years: %s; a realm hears of %.1f things a year; the longest look %d us" % [years, count, float(all) * 120.0 / maxf(1.0, float(realms)), us])
	u.check(all > 0 and slips.is_empty(), "RN5 what the world makes by itself is told in whole sentences", slips.slice(0, 4))
	s.release()
	quit(u.finish())


func _one_who_tells(s: ValleySession, sid: int) -> String:
	for i in 40:
		if RealmNews.road_line(s, sid, "party%d" % i) != "":
			return "party%d" % i
	return ""


class _Host extends Node:
	var session: Object
