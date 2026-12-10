extends SceneTree
## M2 gate: "trait-driven differences are measurable". For one NPC (Marta, then Brannoc), each of the 8 trait axes
## is pushed to +90 and to -90 (others as cast) and we measure:
##   1. words: total-variation distance between the two distributions of realised lines (greet, self, rumour
##      openers, refusals) over 300 seeds; the axis "moves speech" if TV >= 0.15;
##   2. evening schedule: activity-hours over 12 seeds (18:00..02:00) per variant;
##   3. judgement: canonical J (deed_surfacing.json) of an Assault by Kind vs Cruel, the cast's Theft by Honest vs
##      Deceitful judges;
##   4. persuasion: bribe p for Greedy vs Generous, threaten p for Timid vs Bold.
##   godot --headless --path game --script res://people/tests/test_traits.gd

const Seed := preload("res://people/inn_seed.gd")
const Sim := preload("res://people/people_sim.gd")
const E := preload("res://people/people_enums.gd")
const J := preload("res://people/deed_judge.gd")
const Ctx := preload("res://dialogue/dialogue_context.gd")
const Grammar := preload("res://dialogue/text_grammar.gd")
const Svc := preload("res://dialogue/dialogue_service.gd")
const U := preload("res://people/tests/t_util.gd")

const SYMS := ["greet.open", "rumour.intro", "refusal.any", "self.role", "smalltalk.weather", "rumour.outro"]


func _init() -> void:
	var u = U.new("traits")
	var g = Grammar.shared()
	var s = Seed.build()
	var player: int = s.player_join(0, "Tester", {"location": s.venue})
	var marta: int = s.person_by_key(&"marta")
	var syms: Array = SYMS.filter(func(x): return g.has_symbol(x))
	u.check(syms.size() >= 3, "probe symbols exist", syms)
	# 1. speech
	var moved := 0
	var report := []
	for axis in 8:
		var pos := _dist(s, g, marta, player, axis, 90, syms)
		var neg := _dist(s, g, marta, player, axis, -90, syms)
		var tv := _tv(pos, neg)
		report.append("%s/%s %.2f" % [E.TRAIT_POLES[axis][0], E.TRAIT_POLES[axis][1], tv])
		if tv >= 0.15:
			moved += 1
	print("speech TV per axis: ", report)
	u.check(moved >= 6, "at least 6 of 8 trait axes measurably change what Marta says (TV >= 0.15)", moved)
	# 2. schedule: Brannoc as cast vs Brannoc made timid, generous, pious
	var bran: int = s.person_by_key(&"brannoc")
	var a := _evenings(bran, [])
	var b := _evenings(bran, [[0, -80], [3, -80], [4, 80]])
	print("Brannoc evenings as cast: ", a, "   timid+generous+pious: ", b)
	u.check(int(a.get("dice", 0)) > int(b.get("dice", 0)) + 10, "bold/greedy Brannoc dices far more than his timid, generous, pious twin")
	var tob := _evenings(0, [], &"tobble")
	var odi := _evenings(0, [], &"odile")
	print("Tobble: ", tob, "   Odile: ", odi)
	u.check(int(tob.get("drink", 0)) > int(odi.get("drink", 0)), "Tobble (drinker) drinks more than Sister Odile")
	# 3. judgement
	var theft := 0
	for id in s.events.keys():
		var ev: Dictionary = s.events[id]
		if int(ev.kind) == E.event_kind(&"Deed") and int(ev.deed_kind) == E.deed_kind(&"Theft"):
			theft = id
	var mags: int = s.person_by_key(&"mags")
	var keep: Array = s.persons[mags].traits.duplicate()
	var assault: Dictionary = s.events[theft].duplicate(true)       # the same table, a fist instead of loaded dice
	assault.deed_kind = E.deed_kind(&"Assault")
	s.persons[mags].traits[1] = 90
	var j_kind := J.judge(s, mags, assault)
	s.persons[mags].traits[1] = -90
	var j_cruel := J.judge(s, mags, assault)
	s.persons[mags].traits[2] = 90
	s.persons[mags].traits[1] = 0
	var j_honest := J.judge(s, mags, s.events[theft])
	s.persons[mags].traits[2] = -90
	var j_liar := J.judge(s, mags, s.events[theft])
	s.persons[mags].traits = keep
	print("J: assault kind %d cruel %d; theft honest %d deceitful %d" % [j_kind, j_cruel, j_honest, j_liar])
	u.check(j_kind < j_cruel, "a Kind judge condemns an assault harder than a Cruel one", "%d < %d" % [j_kind, j_cruel])
	u.check(j_honest < j_liar, "an Honest judge condemns it harder than a Deceitful one", "%d < %d" % [j_honest, j_liar])
	# 4. persuasion
	var svc = Svc.new(s)
	var c: Dictionary = Ctx.build(s, mags, player)
	s.persons[mags].traits[3] = 80
	var p_greedy: float = svc.attitude_p("bribe", player, mags, Ctx.build(s, mags, player), {"amount": 10})
	s.persons[mags].traits[3] = -80
	var p_gen: float = svc.attitude_p("bribe", player, mags, Ctx.build(s, mags, player), {"amount": 10})
	s.persons[mags].traits = keep.duplicate()
	s.persons[mags].traits[0] = -80
	var p_timid: float = svc.attitude_p("threaten", player, mags, Ctx.build(s, mags, player))
	s.persons[mags].traits[0] = 80
	var p_bold: float = svc.attitude_p("threaten", player, mags, Ctx.build(s, mags, player))
	s.persons[mags].traits = keep
	print("bribe p greedy %.2f generous %.2f; threaten p timid %.2f bold %.2f" % [p_greedy, p_gen, p_timid, p_bold])
	u.check(p_greedy > p_gen + 0.05, "a Greedy NPC takes a bribe more readily than a Generous one")
	u.check(p_timid > p_bold + 0.05, "a Timid NPC folds to a threat more readily than a Bold one")
	quit(u.finish())


func _dist(s: Object, g: Object, id: int, player: int, axis: int, v: int, syms: Array) -> Dictionary:
	var keep: Array = s.persons[id].traits.duplicate()
	s.persons[id].traits[axis] = v
	var c: Dictionary = Ctx.build(s, id, player)
	var out := {}
	for sym: String in syms:
		for k in 300:
			var t: String = g.realise(sym, c, k * 7919 + 13, {})
			out[t] = int(out.get(t, 0)) + 1
	s.persons[id].traits = keep
	return out


func _tv(a: Dictionary, b: Dictionary) -> float:
	var na := 0.0
	var nb := 0.0
	for k in a:
		na += a[k]
	for k in b:
		nb += b[k]
	var keys := {}
	for k in a:
		keys[k] = true
	for k in b:
		keys[k] = true
	var d := 0.0
	for k in keys:
		d += absf(float(a.get(k, 0)) / na - float(b.get(k, 0)) / nb)
	return d * 0.5


## Activity-hours over 12 seeded evenings (18:00 to 02:00) for one person, with trait overrides [[axis, v]].
func _evenings(id: int, over: Array, key: StringName = &"") -> Dictionary:
	var tally := {}
	for sd in 12:
		var s = Seed.build(0x5EED + sd * 101)
		var pid: int = id if key == &"" else s.person_by_key(key)
		for o: Array in over:
			s.persons[pid].traits[o[0]] = o[1]
		for h in 8:
			Sim.hourly(s)
			var a := String(s.schedule.get(pid, {}).get("activity", ""))
			tally[a] = int(tally.get(a, 0)) + 1
			s.set_tick(s.tick + 60)
	return tally
