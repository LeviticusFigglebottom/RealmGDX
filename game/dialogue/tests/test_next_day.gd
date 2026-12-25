extends SceneTree
## M2 gate: "one deed changes what an NPC says the next day" (DIALOGUE.md §6, deed_surfacing.json).
## Two worlds from the same seed. In world B the player lifts Old Wendel's purse at 19:00 (seen only by Wendel and
## Brannoc); in world A the player only drinks. Mags (Wendel's niece, not there) is talked to at 21:00 and again the
## next evening. Pass when:
##   - day 0: Mags's opener is the same in A and B (she has not heard);
##   - day 1: Mags in B carries a deed line (kind "deed") with a source framing ("told", "Wendel", "they say"...),
##     her opener differs from A's, and her opinion of the player has fallen;
##   - the victim himself raises it on day 0 (hops 0, "I saw" framing) - a deed surfaces only through memory.
##   godot --headless --path game --script res://dialogue/tests/test_next_day.gd

const Seed := preload("res://people/inn_seed.gd")
const W := preload("res://people/crime_witness.gd")
const Svc := preload("res://dialogue/dialogue_service.gd")
const U := preload("res://people/tests/t_util.gd")


func _init() -> void:
	var u = U.new("next_day")
	var a := _world(false)
	var b := _world(true)
	print("A day0 Mags: ", a.d0)
	print("B day0 Mags: ", b.d0)
	print("B day0 Wendel: ", b.victim0)
	print("A day1 Mags: ", a.d1)
	print("B day1 Mags: ", b.d1)
	u.check(a.d0 == b.d0, "day 0: Mags says the same in both worlds (she has not heard)")
	u.check(not b.d0_kinds.has("deed"), "day 0: no deed line from Mags", b.d0_kinds)
	u.check(b.victim0_kinds.has("deed"), "day 0: the victim raises it himself", b.victim0)
	u.check(b.d1_kinds.has("deed"), "day 1: Mags brings up the theft", b.d1_kinds)
	u.check(not a.d1_kinds.has("deed"), "day 1: nothing to bring up in the quiet world", a.d1_kinds)
	u.check(a.d1 != b.d1, "day 1: what Mags says differs because of one deed")
	var line: String = b.deed_text
	var low := line.to_lower()
	var sourced := false
	for w in ["told", "wendel", "say", "heard", "word", "uncle", "talk", "they", "folk"]:
		sourced = sourced or low.contains(w)
	u.check(sourced, "day 1 deed line is second-hand with a source framing", line)
	u.check(int(b.hops) >= 1, "Mags's memory row is second-hand (hops >= 1)", b.hops)
	u.check(int(b.op1) < int(a.op1), "Mags thinks less of the player in world B", "%d < %d" % [b.op1, a.op1])
	quit(u.finish())


func _world(steal: bool) -> Dictionary:
	var s = Seed.build()
	var player: int = s.player_join(0, "Aaron Wayfarer", {"location": s.venue, "look_phrase": "a red hood"})
	var svc = Svc.new(s)
	var wendel: int = s.person_by_key(&"wendel")
	var brannoc: int = s.person_by_key(&"brannoc")
	var mags: int = s.person_by_key(&"mags")
	s.advance_to(s.tick + 60)
	var out := {}
	if steal:
		s.submit_deed(W.deed("Theft", player, [wendel], s.venue, 0.5, [brannoc], 2, [4, 0], 0, "purse"))
	s.advance_to(s.tick + 120)                       # 21:00
	var r0: Dictionary = svc.choose(player, mags, "open")
	svc.choose(player, mags, "farewell")
	out.d0 = r0.lines.map(func(l): return l.text)
	out.d0_kinds = r0.lines.map(func(l): return l.kind)
	if steal:
		var rv: Dictionary = svc.choose(player, wendel, "open")
		svc.choose(player, wendel, "farewell")
		out.victim0 = rv.lines.map(func(l): return l.text)
		out.victim0_kinds = rv.lines.map(func(l): return l.kind)
	s.advance_to((s.day_of(s.tick) + 1) * 1440 + 19 * 60)
	var r1: Dictionary = svc.choose(player, mags, "open")
	out.d1 = r1.lines.map(func(l): return l.text)
	out.d1_kinds = r1.lines.map(func(l): return l.kind)
	out.deed_text = ""
	for l in r1.lines:
		if l.kind == "deed":
			out.deed_text = l.text
	out.hops = -1
	for r in s.info_of(mags):
		var ev: Dictionary = s.event(int(r.event))
		if ev.actors.size() > 0 and int(ev.actors[0][0]) == player:
			out.hops = int(r.hops)
	out.op1 = s.opinion(mags, player)
	return out
