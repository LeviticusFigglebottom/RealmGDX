extends SceneTree
## Regression gate for all 9 game grammar & deed-retelling fixes (docs/BACKLOG.md):
##   1. end_exclaim skipped after trailing "..." (no "..!")
##   2. _tidy folds ". ..." into "... "
##   3. _lower_first preserves known names from ctx and "{...name}" bindings
##   4. slur replaces "ss" before "s " (no "Pashh" double-hit)
##   5. _sentence_case pinned on leading "..." ("...tell" -> "...Tell"; mid-line "..." stays lower)
##   6. quirk_interject sentence-cases the tic ("Go home. hm" -> "Go home. Hm")
##   7. sentence-ending ".", "?", "!" never lower the following clause ("Is that you? The crows...", "Gods? Pfah...")
##   8. deed_line() fallback uses neutral deeds.what._generic (>=8 forms, never Assault), and every judged DeedKind resolves to its own symbol
##  10. a grievance brings its own article: no line sets another word of that kind before it, whatever the grievance
##  11. a gift is told as what was given: no coin where an errand was run or grain was brought (coin itself is the control)
##   9. first-person retelling for non-harmful deeds when target_id == npc ("you healed me", never "you healed Mags"), with 3rd-party negative control.
##  12. whatever moved a price, nobody names it by its raw token ("ever since caravanlost at Belorgard"); the bare token is the planted fault
##  13. who rules here is spoken to and not spoken of: no greeting says his own name to his face as if he were elsewhere, a child
##      has a child's words for him; the planted fault is the line as it was
## Run: godot --headless --path game --script res://dialogue/tests/test_grammar_fixes.gd

const Seed := preload("res://people/inn_seed.gd")
const E := preload("res://people/people_enums.gd")
const D := preload("res://people/people_data.gd")
const W := preload("res://people/crime_witness.gd")
const Ctx := preload("res://dialogue/dialogue_context.gd")
const Grammar := preload("res://dialogue/text_grammar.gd")
const Svc := preload("res://dialogue/dialogue_service.gd")
const U := preload("res://people/tests/t_util.gd")


class FakeRng:
	extends RefCounted
	var draws: Array = []

	func unit() -> float:
		return float(draws.pop_front()) if not draws.is_empty() else 0.0

	func below(_n: int) -> int:
		return 0


func _init() -> void:
	var u = U.new("grammar_fixes")
	_check_text_shaping(u)
	_check_deed_fallback(u)
	_check_first_person_helpful(u)
	_check_grievances(u)
	_check_gifts(u)
	_check_grief(u)
	_check_price_causes(u)
	_check_lord(u)
	quit(u.finish())


func _run_op(g: Object, op: String, line: String, sub: Variant, ctx: Dictionary = {}, unit_draw: float = 0.0) -> String:
	var sym := "quirk.tic" if op == "quirk_interject" else "test.sub"
	g.symbols = {}
	if sub != null:
		g.symbols[sym] = [{"t": String(sub), "w": 1.0, "tags": [], "when": [], "once": false}]
	g.voice = {"transforms": {"list": [{"id": "t", "when": "true", "op": op, "symbol": sym, "chance": 1.0}]}}
	var rng := FakeRng.new()
	rng.draws = [0.0, unit_draw] if op == "address" else [0.0, 0.0]
	return g._transforms(line, ctx, rng, {})


func _check_text_shaping(u: Object) -> void:
	var g: Object = Grammar.new("fantasy")
	# 1. end_exclaim skips trailing "..." while still converting single "." (negative control)
	u.check(_run_op(g, "end_exclaim", "Now...", null) == "Now...", "1. end_exclaim skips trailing ellipsis")
	u.check(_run_op(g, "end_exclaim", "Now.", null) == "Now!", "1. negative control: single period becomes '!'")
	# 2. _tidy folds ". ..." into "... " (and ". ......" collapses cleanly to "... ", never 5 dots)
	u.check(Grammar._tidy("Go home. ...or else") == "Go home... or else", "2. _tidy folds '. ...' into '... '")
	u.check(Grammar._tidy("Go home. ... or else") == "Go home... or else", "2. _tidy collapses double space after '. ...'")
	u.check(Grammar._tidy("Go home. ...") == "Go home...", "2. _tidy strips trailing space after folded '. ...'")
	u.check(Grammar._tidy("Go home. ......or else") == "Go home... or else", "2. _tidy folds '. ......' cleanly into '... ' (no 5-dot run)")
	u.check(Grammar._tidy("What? ...Oh, fine.") == "What? ...Oh, fine.", "2. negative control: '? ...' is preserved")
	# 3. _lower_first preserves known names & {...name} bindings, lowers non-names
	var ctx_names := {"speaker": {"name": "Ivy Moss", "first": "Ivy"}, "listener": {"name": "Aaron Wayfarer", "address": "friend"}, "place": {"faction": "The Crown"}}
	var names := Grammar._known_names(ctx_names)
	u.check(Grammar._lower_first("Ivy said so.", names) == "Ivy said so.", "3. _lower_first keeps known name 'Ivy'")
	u.check(Grammar._lower_first("Ivy's purse.", names) == "Ivy's purse.", "3. _lower_first keeps possessive known name")
	u.check(Grammar._lower_first("Aaron said so.", names) == "Aaron said so.", "3. _lower_first keeps first word of full name")
	u.check(Grammar._lower_first("The Crown taxes us.", names) == "The Crown taxes us.", "3. _lower_first keeps multi-word faction name")
	u.check(Grammar._lower_first("The sky is grey.", names) == "the sky is grey.", "3. negative control: bare determiner 'The' is lowered")
	u.check(Grammar._lower_first("Frey of Belimar died.", []) == "Frey of Belimar died." and Grammar._lower_first("Half of Belimar burnt.", []) == "half of Belimar burnt.",
		"3. somebody of somewhere is a name though nobody gave it; planted: half a town is none (PR BLIND_2 no. 7)")
	u.check(Grammar._lower_first("Edged blade.", ["Ed"]) == "edged blade.", "3. negative control: word-boundary check rejects 'Ed' in 'Edged'")
	u.check(Grammar._lower_first("{listener.name} said so.", []) == "{listener.name} said so.", "3. _lower_first keeps '{...name}' placeholder")
	u.check(_run_op(g, "prefix", "Ivy said so.", "Well", ctx_names) == "Well, Ivy said so.", "3. prefix transform preserves ctx name")
	u.check(_run_op(g, "address", "Ivy said so.", null, ctx_names, 0.2) == "Friend, Ivy said so.", "3. front address preserves ctx name")
	# 4. slur replaces "ss" before "s " (no "Pashh")
	u.check(_run_op(g, "slur", "Pass the glass.", null) == "Pash the glash.", "4. slur avoids double-hit ('Pash', not 'Pashh')")
	u.check(_run_op(g, "slur", "Pass is a mess.", null) == "Pash ish a mesh.", "4. slur handles both 'ss' and trailing 's '")
	# 5. _sentence_case pinned on leading "..." vs mid-line "..."
	u.check(Grammar._sentence_case("...tell") == "...Tell", "5. _sentence_case capitalises standalone '...tell' -> '...Tell'")
	u.check(Grammar._sentence_case("... tell") == "... Tell", "5. _sentence_case capitalises '... tell' -> '... Tell'")
	u.check(Grammar._sentence_case("...tell mother... tell them I...") == "...Tell mother... tell them I...", "5. mid-line ellipsis keeps lowercase continuation")
	u.check(Grammar._sentence_case("That's... kind.") == "That's... kind.", "5. negative control: mid-line ellipsis untouched")
	# 6. quirk_interject sentence-cases normal tics while preserving lowercase continuation on leading "..."
	u.check(_run_op(g, "quirk_interject", "Go home.", "hm") == "Go home. Hm", "6. quirk_interject sentence-cases 'hm' -> 'Hm'")
	u.check(_run_op(g, "quirk_interject", "Go home.", "*hums*") == "Go home. *Hums*", "6. quirk_interject sentence-cases '*hums*' -> '*Hums*'")
	u.check(Grammar._tidy(_run_op(g, "quirk_interject", "Go home.", "...could murder a pint.")) == "Go home... could murder a pint.", "6. quirk_interject keeps lowercase continuation on leading '...' after '.'")
	u.check(Grammar._tidy(_run_op(g, "quirk_interject", "Go home...", "...could murder a pint.")) == "Go home... could murder a pint.", "6. quirk_interject merges trailing '...' with leading '...' cleanly")
	u.check(Grammar._tidy(_run_op(g, "quirk_interject", "Go home?", "...could murder a pint.")) == "Go home? ...Could murder a pint.", "6. negative control: quirk_interject after '?' still sentence-cases")
	u.check(Grammar._tidy(_run_op(g, "suffix", "Go home.", "...or else.")) == "Go home... or else.", "6. suffix keeps lowercase continuation on leading '...' after '.'")
	# 7. never lower after ".", "?" or "!", only after comma / mid-sentence join
	u.check(g._join_prefix("Is that you?", "the crows are early.") == "Is that you? The crows are early.", "7. _join_prefix sentence-cases after '?'")
	u.check(g._join_prefix("One thing at a time.", "saints preserve us, well.") == "One thing at a time. Saints preserve us, well.", "7. _join_prefix sentence-cases after '.'")
	u.check(Grammar._sentence_case("Is that you? the crows are early.") == "Is that you? The crows are early.", "7. _sentence_case fixes internal '? '")
	u.check(Grammar._sentence_case("gods? pfah, go home.") == "Gods? Pfah, go home.", "7. _sentence_case fixes 'gods? pfah'")
	u.check(g._join_prefix("Well,", "Go home.") == "Well, go home.", "7. negative control: comma join still lowers")
	u.check(g._join_prefix("Well", "Go home.") == "Well, go home.", "7. negative control: bare mid-sentence prefix still lowers")
	# Adversarial edge cases: null/non-string ctx entries, empty slots, missing/unknown tags, 2-player repeat isolation
	u.check(Grammar._known_names({"speaker": {"name": null, "first": 42}, "names": ["", null, "lowercase", "Ivy Moss"]}) == ["Ivy Moss", "Ivy"],
		"adv. _known_names ignores null/non-string/lowercase entries")
	u.check(Grammar._lower_first("", ["Ivy"]) == "" and Grammar._sentence_case("") == "" and Grammar._tidy("") == "",
		"adv. empty string slots stay safe")
	u.check(is_equal_approx(g.tag_mult("nonexistent_tag_xyz", {}), 1.0),
		"adv. missing/unknown tag evaluates to neutral 1.0 multiplier")
	var Mem := preload("res://dialogue/dialogue_memory.gd")
	var m1 = Mem.new(101)
	var m2 = Mem.new(102)
	m1.set_day(1)
	m2.set_day(1)
	m1.note_fragment("greet.generic", 0)
	u.check(float(m1.penalty("greet.generic", 0, {})) < 0.05 and is_equal_approx(float(m2.penalty("greet.generic", 0, {})), 1.0),
		"adv. repeat suppression penalises player 1 while isolating player 2")


func _check_gifts(u: Object) -> void:
	var s = Seed.build()
	var player: int = s.player_join(0, "Aaron Wayfarer", {"location": s.venue})
	var mags: int = s.person_by_key(&"mags")
	var svc = Svc.new(s)
	var coin_said := {}
	for sub: String in ["errand", "grain", ""]:
		var said := []
		for n in 40:
			var ev_id: int = s.emit_event(&"Deed", [[player, E.R_AGENT], [mags, E.R_TARGET]], s.venue, E.FX_ONE, StringName(sub), [0, 0], [0, 0], E.E_DEED | E.E_WITNESSED, E.O_BUBBLE_DEED, E.deed_kind(&"Gift"))
			s.add_info(mags, ev_id, 0, 255, 0, 0, 200)
			var c: Dictionary = Ctx.build(s, mags, player, svc.memory(player))
			c.listener.address = "friend"
			var line: String = svc.deed_line(player, mags, s.info_row(mags, ev_id), c)
			if line.to_lower().contains("coin") or line.to_lower().contains("gave a gift"):
				said.append(line)
		coin_said[sub] = said
	u.check((coin_said["errand"] as Array).is_empty() and (coin_said["grain"] as Array).is_empty(), "11. an errand run or grain brought is not told as coin given", coin_said)
	u.check(not (coin_said[""] as Array).is_empty(), "11. control: coin given is told as coin given")


func _check_deed_fallback(u: Object) -> void:
	var s = Seed.build()
	var player: int = s.player_join(0, "Aaron Wayfarer", {"location": s.venue})
	var mags: int = s.person_by_key(&"mags")
	var svc = Svc.new(s)
	var g: Object = svc.grammar
	# 8a. Every judged DeedKind in deed_surfacing.json resolves to its own deeds.what.<Kind> symbol
	var ds: Dictionary = D.data("dialogue/deed_surfacing.json")
	var judged: Dictionary = ds.get("judgement", {}).get("deeds", {})
	u.check(judged.size() >= 38, "8. judged deed table loaded (%d kinds)" % judged.size())
	var missing := []
	for k: String in judged:
		var kind_name := k.trim_prefix("deed.")
		var resolved: String = svc.deed_what_symbol(kind_name)
		if resolved != "deeds.what.%s" % kind_name or not g.has_symbol(resolved):
			missing.append("%s->%s" % [kind_name, resolved])
	u.check(missing.is_empty(), "8. every judged DeedKind resolves to its own deeds.what.<Kind> symbol", missing)
	# 8b. deeds.what._generic exists with >= 8 forms
	u.check(g.has_symbol("deeds.what._generic"), "8. deeds.what._generic exists in grammar")
	var generic_frags: Array = g.symbols.get("deeds.what._generic", [])
	u.check(generic_frags.size() >= 8, "8. deeds.what._generic has >= 8 forms (%d)" % generic_frags.size())
	# 8c. Unknown / unmapped kind resolves to deeds.what._generic, NEVER Assault
	u.check(svc.deed_what_symbol("UnknownMysteryDeed") == "deeds.what._generic", "8. unknown kind resolves to deeds.what._generic")
	u.check(svc.deed_what_symbol("None") == "deeds.what._generic", "8. None kind resolves to deeds.what._generic")
	# 8d. Real deed_line() for an unmapped deed kind emits neutral _generic text and never Assault
	var ev_id: int = s.emit_event(&"Deed", [[player, E.R_AGENT], [mags, E.R_TARGET]], s.venue, E.FX_ONE, &"", [0, 0], [0, 0], E.E_DEED | E.E_WITNESSED, E.O_BUBBLE_DEED, E.deed_kind(&"None"))
	s.add_info(mags, ev_id, 0, 255, 0, 0, 200)
	var row: Dictionary = s.info_row(mags, ev_id)
	var c: Dictionary = Ctx.build(s, mags, player, svc.memory(player))
	c.listener.address = "friend"
	var line: String = svc.deed_line(player, mags, row, c)
	var low := line.to_lower()
	var assault_hits := []
	for bad_w in ["beat ", "thrashed", "knocked down", "laid into", "a hiding", "dog at a bone", "assault"]:
		if bad_w in low:
			assault_hits.append(bad_w)
	u.check(line.strip_edges() != "" and assault_hits.is_empty(), "8. unmapped deed kind retold via _generic, never Assault: '%s'" % line, assault_hits)
	c.fact = Ctx.fact(s, mags, row, player, svc.grammar)
	var none_react: String = svc.reaction(mags, s.event(ev_id), c)
	u.check(none_react == "gossip", "8. unmapped None deed targeting npc triggers neutral 'gossip', never 'thank' (got '%s')" % none_react)


## "We buried him on the hill" is said of somebody who died, and never by himself (QA audit 12: a beaten man of his own beating).
func _check_grief(u: Object) -> void:
	var s = Seed.build()
	var player: int = s.player_join(0, "Aaron Wayfarer", {"location": s.venue})
	var svc = Svc.new(s)
	var near := 0
	var said := {"living": 0, "self": 0, "dead": 0, "asked": 0}
	for npc: int in s.persons:
		if s.is_player(npc):
			continue
		for kind_name: String in ["Assault", "Wound", "Defeat", "Kill"]:
			for victim: int in [npc] + (s.persons.keys() as Array).filter(func(o: int) -> bool: return o != npc and (int(s.bonds(npc, o)) & (E.B_KIN | E.B_SPOUSE | E.B_LOVER)) != 0).slice(0, 1):
				s.submit_deed(W.deed(kind_name, player, [victim], s.venue, 0.7, [npc], 2, [0, 0], 0))
				s.advance_ticks(1)
				var id: int = (s.events_since(0, {"kind": "Deed"}, 99999) as Array).back()
				var c: Dictionary = Ctx.build(s, npc, player, svc.memory(player))
				var grief: bool = svc.reaction(npc, s.event(id), c) == "grief"
				said["asked"] += 1
				near += int(victim != npc)
				if victim == npc:
					said["self"] += int(grief)
				elif kind_name == "Kill":
					said["dead"] += int(grief)
				else:
					said["living"] += int(grief)
	u.check(near >= 4 and said["self"] == 0 and said["living"] == 0, "10. nobody buries himself, nor who was only knocked down", [near, said])
	u.check(said["dead"] > 0, "10. those close to a killed man still grieve", [said])


func _check_first_person_helpful(u: Object) -> void:
	var s = Seed.build()
	var player: int = s.player_join(0, "Aaron Wayfarer", {"location": s.venue})
	var mags: int = s.person_by_key(&"mags")
	var marta: int = s.person_by_key(&"marta")
	var svc = Svc.new(s)
	var mags_first: String = s.first_name(mags)
	# 9a. All helpful non-harmful kinds (+ Mediate/Escort) when target_id == npc: 1st person + 'thank' reaction
	for kind_name: String in ["Free", "Gift", "Heal", "Rescue", "Spared", "Trade", "Mediate", "Escort"]:
		s.submit_deed(W.deed(kind_name, player, [mags], s.venue, 0.7, [marta], 2, [0, 0], 0))
		s.advance_ticks(1)
		var ev_id := 0
		for id in s.events_since(0, {"kind": "Deed"}, 999):
			var ev: Dictionary = s.event(id)
			if int(ev.deed_kind) == E.deed_kind(StringName(kind_name)):
				ev_id = id
		var row_mags: Dictionary = s.info_row(mags, ev_id)
		var fact_mags: Dictionary = Ctx.fact(s, mags, row_mags, player, svc.grammar)
		u.check(int(fact_mags.get("target_id", 0)) == mags, "9. [%s] Ctx.fact records target_id == npc" % kind_name)
		var c_mags: Dictionary = Ctx.build(s, mags, player, svc.memory(player))
		c_mags.listener.address = "friend"
		c_mags.fact = fact_mags
		u.check(svc.reaction(mags, s.event(ev_id), c_mags) == "thank", "9. [%s] helpful deed targeting npc triggers 'thank' reaction" % kind_name)
		# Check across several ticks/seeds to cover all variants of each symbol (including Spared's "let me walk" and Mediate's "I was").
		var bad_lines := []
		var saw_first_person := false
		for k in 12:
			s.advance_ticks(1440)
			var line: String = svc.deed_line(player, mags, row_mags, c_mags)
			var low := line.to_lower()
			if " me" in low or " my " in low or " i " in low:
				saw_first_person = true
			if mags_first.to_lower() in low or " me was " in low or " me's" in low or "let them walk" in low or "pulled out me" in low or "let loose me" in low or "let go me" in low or "patched up me" in low:
				bad_lines.append(line)
		u.check(saw_first_person and bad_lines.is_empty(), "9. [%s] target_id == npc uses clean 1st person, never 3rd-person name '%s'" % [kind_name, mags_first], bad_lines)
	# 9b. Negative control: non-helpful non-harmful deeds (Accuse, Inform, Yield) targeting npc must NOT trigger 'thank'
	for kind_name: String in ["Accuse", "Inform", "Yield"]:
		s.submit_deed(W.deed(kind_name, player, [mags], s.venue, 0.7, [marta], 2, [0, 0], 0))
		s.advance_ticks(1)
		var ev_id := 0
		for id in s.events_since(0, {"kind": "Deed"}, 999):
			var ev: Dictionary = s.event(id)
			if int(ev.deed_kind) == E.deed_kind(StringName(kind_name)):
				ev_id = id
		var row_mags: Dictionary = s.info_row(mags, ev_id)
		var c_mags: Dictionary = Ctx.build(s, mags, player, svc.memory(player))
		c_mags.fact = Ctx.fact(s, mags, row_mags, player, svc.grammar)
		var react: String = svc.reaction(mags, s.event(ev_id), c_mags)
		u.check(react != "thank", "9. negative control: [%s] targeting npc does NOT trigger 'thank' reaction (got '%s')" % [kind_name, react])
	# 9c. Direct first-person rewrite edge cases from real deeds.json / lexicon.json templates
	u.check(Svc._first_person_rewrite("I-I saw it. I saw you. Me's purse walked off.") == "I-I saw it. I saw you. My purse walked off.",
		"9. mid-sentence 'Me's ' rewrites to 'My '")
	u.check(Svc._first_person_rewrite("You've been greasing palms - me's, for one.") == "You've been greasing palms - mine, for one.",
		"9. standalone possessive 'me's,' rewrites to 'mine,'")
	u.check(Svc._first_person_rewrite("You've fingers like a fiddler's, and me paid for the tune.") == "You've fingers like a fiddler's, and I paid for the tune.",
		"9. pickpocket 'and me paid' rewrites to 'and I paid'")
	u.check(Svc._first_person_rewrite("You knocked down me.") == "You knocked me down.",
		"9. assault 'knocked down me' rewrites to 'knocked me down'")
	u.check(Svc._first_person_rewrite("You cut down me at Brackenford.") == "You cut me down at Brackenford.",
		"9. kill 'cut down me' rewrites to 'cut me down'")
	# 9e. A quirk tic is the speaker's own or none (QA audit: "Fidgets" from most of the town)
	var c_tic: Dictionary = Ctx.build(s, mags, player, svc.memory(player))
	c_tic.speaker.quirks = []
	var none := String(svc.grammar.realise("quirk.tic", c_tic, 7, {"transforms": false}))
	c_tic.speaker.quirks = ["habit(hum)"]
	var own := String(svc.grammar.realise("quirk.tic", c_tic, 7, {"transforms": false}))
	u.check(none == "" and own != "", "9. no quirk, no tic; one who hums has his own", [none, own])
	# 9d. Negative control: third-party witness Marta talking about the player healing Mags MUST name Mags (3rd person)
	var heal_ev := 0
	for id in s.events_since(0, {"kind": "Deed"}, 999):
		if int(s.event(id).deed_kind) == E.deed_kind(&"Heal"):
			heal_ev = id
	var row_marta: Dictionary = s.info_row(marta, heal_ev)
	var c_marta: Dictionary = Ctx.build(s, marta, player, svc.memory(player))
	c_marta.listener.address = "friend"
	var marta_line: String = svc.deed_line(player, marta, row_marta, c_marta)
	u.check(mags_first in marta_line and not ("healed me" in marta_line.to_lower() or "mended me" in marta_line.to_lower() or "hands on me" in marta_line.to_lower()),
		"9. negative control: witness Marta names '%s' in 3rd person: '%s'" % [mags_first, marta_line])


func _check_grievances(u: Object) -> void:
	var twice := RegEx.create_from_string("(?i)\\b(my|your|his|her|their|our|the|a|an)\\s+(\\{subject\\.grievance|the |my |a |an )")
	var g: Object = Grammar.new("fantasy")
	var seen := 0
	var bad: Array = []
	for sym: String in g.symbols:
		for f: Variant in g.symbols[sym]:
			var t := String((f as Dictionary).get("t", ""))
			if not t.contains("subject.grievance"):
				continue
			seen += 1
			if twice.search(t) != null:
				bad.append(t)
			for w: String in Ctx.GRIEVANCES:
				var told := t.replace("{subject.grievance}", w)
				if twice.search(told) != null:
					bad.append(told)
	u.check(seen > 0 and bad.is_empty() and twice.search("Back to the day they stole my {subject.grievance}.") != null and twice.search("they stole my the money") != null,
		"10. every grievance reads well in every line that names one (planted: 'my the money' is caught)", [seen, bad])


func _check_price_causes(u: Object) -> void:
	var s = Seed.build()
	var player: int = s.player_join(0, "Aaron Wayfarer", {"location": s.venue})
	var mags: int = s.person_by_key(&"mags")
	var svc = Svc.new(s)
	var said := func(kind: String, planted: bool) -> String:
		var c: Dictionary = Ctx.build(s, mags, player, svc.memory(player))
		c.price = {"good": "iron", "now": 7, "base": 28, "delta_pct": "3%"}
		var cause: Dictionary = {"kind": kind, "place": "Belorgard", "named": true} if planted else Ctx.price_cause(svc.grammar, kind, "Belorgard")
		if cause.is_empty():
			return ""
		c.price.cause = cause
		return String(svc.call(&"_say", c, "prices.cause_phrase", 7, player))
	var raw := []
	var raw_planted := []
	var worded := 0
	for k: StringName in E.EVENT_KINDS:
		var name_ := String(k)
		var humps := 0
		for i in range(1, name_.length()):
			humps += int(name_[i] == name_[i].to_upper())
		if humps == 0:
			continue                        # one plain word ("Theft") may be the right word
		var line: String = said.call("event." + name_, false)
		worded += int(line != "")
		if line.to_lower().contains(name_.to_lower()):
			raw.append(line)
		if String(said.call("event." + name_, true)).to_lower().contains(name_.to_lower()):
			raw_planted.append(name_)
	u.check(raw.is_empty() and worded >= 5, "12. no price's cause is named by its raw token (%d kinds have words)" % worded, raw)
	u.check(String(said.call("event.CaravanLost", false)).contains("caravan from Belorgard"), "12. a lost caravan is told as one", said.call("event.CaravanLost", false))
	var cheap_for: Array = ["event.CaravanLost", "event.BuildingBurned", "event.WarDeclared"].filter(func(k: String) -> bool: return not Ctx.price_cause(svc.grammar, k, "Belorgard", false).is_empty())
	u.check(cheap_for.is_empty() and not Ctx.price_cause(svc.grammar, "event.OreStrike", "Belorgard", false).is_empty() and Ctx.price_cause(svc.grammar, "event.OreStrike", "Belorgard", true).is_empty(),
		"12. a loss is no reason for a low price, a find none for a high one", cheap_for)
	u.check(raw_planted.has("CaravanLost"), "12. planted: the bare token is caught", raw_planted)


func _check_lord(u: Object) -> void:
	var s = Seed.build()
	var player: int = s.player_join(0, "Delia of Corilwyn", {"location": s.venue})
	var mags: int = s.person_by_key(&"mags")
	KnownHere.apply(s, player, {"background": {"archetype": "adopt_notable", "station": "rule", "sex": "f", "character_name": "Delia of Corilwyn"}})
	var svc = Svc.new(s)
	var heard := {}
	for band: String in ["child", "adult", "elder"]:
		(s.extra[mags] as Dictionary)["age_band"] = band
		var said := {}
		for i in 120:
			said[String(svc.call(&"_say", Ctx.build(s, mags, player, svc.memory(player)), KnownHere.greeting(s, player), i, player))] = true
		heard[band] = said.keys()
	var all: Array = heard["child"] + heard["adult"] + heard["elder"]
	var named := func(x: String) -> bool: return x.contains("Delia")
	var mine := ["hold your horse", "bow", "shout", "in the way"]
	var childish := func(x: String) -> bool: return mine.any(func(w: String) -> bool: return x.contains(w))
	u.check(all.size() >= 12 and not all.any(named) and all.all(func(x: String) -> bool: return x.to_lower().contains("my lady")), "13. whoever rules is spoken to by the title, not spoken of by name", all)
	u.check((heard["child"] as Array).all(childish) and not (heard["adult"] as Array).any(childish) and not (heard["adult"] as Array).any(func(x: String) -> bool: return x.contains("knees")),
		"13. a child greets him as a child does, and only the old speak of old knees", heard)
	u.check(named.call("My lady. If I'd known Delia was coming I'd have swept the step."), "13. planted: the line as it was is caught")
