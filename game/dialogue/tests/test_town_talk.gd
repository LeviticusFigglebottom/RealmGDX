extends SceneTree
## Cloud P part 1: the walked town says what it feels (game/dialogue/town_talk.gd, game/people/town_story.gd,
## data/themes/<theme>/dialogue/town.json). Each check carries a planted fault it must catch ("planted" lines).
##   TT01 TownStory stages: coming -> here -> easing -> over -> dropped; a threat that passes is dropped; plenty eases
##        and drops; the stages that begin are returned (the notice board posts them)
##   TT02 every reachable (matter, stage) has its talk, bark and notice symbol, every matter its price talk, every
##        deed its remark, in both themes (planted: a symbol removed is reported)
##   TT03 every symbol realises for a sample speaker in both themes with no unfilled {slot}, and a siege names the
##        Chronicle's enemy, a fire's ruins the burned building (planted: an unknown slot leaves the line unsaid)
##   TT04 the prehistoric lines hold no fantasy term (planted: "grain" is caught)
##   TT05 who speaks of what: a guard speaks of the siege more than a merchant, who speaks of hunger more; a timid
##        speaker of what is coming more than a bold one (planted: two guards show no gap)
##   TT06 no repeats: five lines from one speaker in a row are all different with the player's memory (planted:
##        without it, twelve draws repeat)
##   TT07 a quiet town has its own talk and barks, and no crisis greeting
##   TT08 the player's deed is remarked on by who knows of it: fought the fire, brought grain, left (planted: a
##        speaker who never heard of it says nothing)
##   TT09 the story and names survive a snapshot; an older three-entry snapshot opens with no story
##   TT10 conversations: a troubled town's greeting names it, the "How are things?" topic answers, a merchant's
##        prices start with the trouble; a quiet town's conversation is unchanged (no town line, no town topic)
##   TT11 BarkDirector: a troubled town's idle barks are about it, a quiet town's never are
##   TT12 the Chronicle's town news has its own rumour lines ("+rumour.body" in town.json, appended to rumour.json's
##        symbol): a lost caravan is told as one (planted: without its lines it never is)
##   godot --headless --path game --script res://dialogue/tests/test_town_talk.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const E := preload("res://people/people_enums.gd")
const People := preload("res://people/valley_people.gd")
const Store := preload("res://people/person_store.gd")
const Story := preload("res://people/town_story.gd")
const Talk := preload("res://dialogue/town_talk.gd")
const Grammar := preload("res://dialogue/text_grammar.gd")
const Mem := preload("res://dialogue/dialogue_memory.gd")
const Svc := preload("res://dialogue/dialogue_service.gd")
const Barks := preload("res://dialogue/bark_director.gd")

const DAY := 1440
const REASONS := ["siege", "famine", "plague", "fire", "ruins", "war", "hunger", "unrest", "want", "plenty"]
## The stages each matter can reach (TownPressure.looming sees only these coming; plenty and want never linger).
const REACH := {
	"siege": ["coming", "here", "easing", "over"], "famine": ["coming", "here", "easing", "over"],
	"hunger": ["coming", "here", "easing", "over"], "unrest": ["coming", "here", "easing", "over"],
	"plague": ["here", "easing", "over"], "fire": ["here", "easing", "over"], "ruins": ["here", "easing", "over"], "war": ["here", "easing", "over"],
	"want": ["here", "easing"], "plenty": ["here", "easing"],
}
const DEEDS := ["fought_fire", "rebuilt", "set_fire", "brought_grain", "stole_in_need", "gave", "left"]
const NAMES := {"settlement": "Testford", "realm": "the Realm of Ash", "ruler": "Queen Maud", "enemy": "the Vardic Host",
	"building": "the tithe granary"}


func _initialize() -> void:
	_go.call_deferred()


func _store() -> Object:
	var s: Object = People.build(4242, 200 * DAY + 9 * 60)
	s.town_names = NAMES.duplicate()
	return s


func _person(s: Object, key: String) -> int:
	return int(s.person_by_key(StringName(key)))


## A story with exactly `stage` for `reason` (stepped there the way the valley steps it).
func _stage(s: Object, reason: String, stage: String) -> void:
	s.town_story = {}
	var t := int(s.tick)
	match stage:
		"coming":
			Story.step(s.town_story, 7, [], [reason], t)
		"here":
			Story.step(s.town_story, 7, [reason], [], t)
		"easing":
			Story.step(s.town_story, 7, [reason], [], t - DAY)
			Story.step(s.town_story, 7, [], [], t)
		"over":
			Story.step(s.town_story, 7, [reason], [], t - 8 * DAY)
			Story.step(s.town_story, 7, [], [], t - 7 * DAY)
			Story.step(s.town_story, 7, [], [], t)


func _go() -> void:
	var u = U.new("town_talk")
	var gf: Object = Grammar.new("fantasy")
	var gp: Object = Grammar.new("prehistoric")
	_tt01(u)
	_tt02(u, gf, gp)
	_tt03(u, gf, gp)
	_tt04(u)
	_tt05(u, gf)
	_tt06(u, gf)
	_tt07(u, gf)
	_tt08(u, gf)
	_tt09(u)
	_tt10(u)
	_tt11(u)
	_tt12(u, gf)
	quit(u.finish())


# ------------------------------------------------------------------ TT01

func _tt01(u: Object) -> void:
	var st := {}
	var t := 1000 * DAY
	var b1: Array = Story.step(st, 3, [], ["siege"], t)
	var s1 := Story.stage_of(st, "siege")
	var b2: Array = Story.step(st, 3, ["siege"], [], t + DAY)
	var s2 := Story.stage_of(st, "siege")
	var b3: Array = Story.step(st, 3, [], ["siege"], t + 9 * DAY)   # lifted, the war goes on
	var s3 := Story.stage_of(st, "siege")
	Story.step(st, 3, [], [], t + 10 * DAY)
	var s3b := Story.stage_of(st, "siege")
	var b4: Array = Story.step(st, 3, [], [], t + 15 * DAY)
	var s4 := Story.stage_of(st, "siege")
	Story.step(st, 3, [], [], t + 37 * DAY)
	var s5 := Story.stage_of(st, "siege")
	u.check(s1 == "coming" and s2 == "here" and s3 == "easing" and s3b == "easing" and s4 == "over" and s5 == "",
		"TT01 siege: coming, here, easing, over, then the town stops talking of it", [s1, s2, s3, s3b, s4, s5])
	u.check(str(b1) == str([["siege", "coming"]]) and str(b2) == str([["siege", "here"]]) and str(b3) == str([["siege", "easing"]])
		and str(b4) == str([["siege", "over"]]), "TT01 the stages that begin are returned", [b1, b2, b3, b4])
	var st2 := {}
	Story.step(st2, 3, [], ["famine"], t)
	Story.step(st2, 3, [], [], t + DAY)
	u.check(Story.stage_of(st2, "famine") == "", "TT01 a famine seen coming that passes by is dropped, not over")
	var st3 := {}
	Story.step(st3, 3, ["plenty"], [], t)
	Story.step(st3, 3, [], [], t + DAY)
	var p1 := Story.stage_of(st3, "plenty")
	Story.step(st3, 3, [], [], t + 7 * DAY)
	u.check(p1 == "easing" and Story.stage_of(st3, "plenty") == "", "TT01 plenty eases, then drops (no over)", p1)
	var st5 := {}
	Story.step(st5, 3, ["plenty", "war"], [], t)
	var live1: Array = Story.live_matters(st5, t + 3 * DAY).map(func(m): return m.reason)
	var live2: Array = Story.live_matters(st5, t + 11 * DAY).map(func(m): return m.reason)
	u.check("plenty" in live1 and not ("plenty" in live2) and "war" in live2,
		"TT01 plenty that lasts settles into ordinary life (live matters), a war does not", [live1, live2])
	var ms: Array = Story.matters({"m": {"war": {"st": "here", "at": t, "from": t}, "siege": {"st": "here", "at": t, "from": t},
		"hunger": {"st": "coming", "at": t, "from": t}, "fire": {"st": "over", "at": t, "from": t}}}, t)
	u.check(String(ms[0].reason) == "siege" and String(ms[1].reason) == "war" and String(ms[2].reason) == "hunger" and String(ms[3].reason) == "fire",
		"TT01 matters: here worst first, then coming, then over", ms.map(func(m): return m.reason))
	var st4 := {}
	Story.step(st4, 3, ["siege"], [], t, [99])
	u.check(str(Story.left_during(st4, 3, 99)) == str(["siege", t]), "TT01 a player away while the siege is here is remembered", Story.left_during(st4, 3, 99))
	Story.step(st4, 5, [], [], t + DAY)
	u.check(Story.stage_of(st4, "siege") == "" and not Story.left_during(st4, 3, 99).is_empty(),
		"TT01 a new town starts its own story; the old town's memory of who left is kept")


# ------------------------------------------------------------------ TT02

static func _required() -> Array:
	var out: Array = ["town.quiet", "town.bark.quiet", "town.price.quiet", "menu.town"]
	for r: String in REASONS:
		out.append("town.price.%s" % r)
		out.append("town.notice.title.%s" % r)
		for st: String in REACH[r]:
			out.append("town.%s.%s" % [r, st])
			out.append("town.bark.%s.%s" % [r, st])
			out.append("town.notice.%s.%s" % [r, st])
	for d: String in DEEDS:
		out.append("town.deed.%s" % d)
	return out


static func _missing(g: Object) -> Array:
	var miss: Array = []
	for sym: String in _required():
		if not g.has_symbol(sym) or (g.symbols[sym] as Array).is_empty():
			miss.append(sym)
	return miss


func _tt02(u: Object, gf: Object, gp: Object) -> void:
	var mf := _missing(gf)
	var mp := _missing(gp)
	u.check(mf.is_empty(), "TT02 fantasy has every town symbol (%d)" % _required().size(), mf)
	u.check(mp.is_empty(), "TT02 prehistoric has every town symbol (%d)" % _required().size(), mp)
	var gx: Object = Grammar.new("fantasy")
	gx.symbols.erase("town.famine.easing")
	u.check(_missing(gx) == ["town.famine.easing"], "TT02 planted: a removed symbol is reported", _missing(gx))


# ------------------------------------------------------------------ TT03

func _tt03(u: Object, gf: Object, gp: Object) -> void:
	var s: Object = _store()
	var sp := _person(s, "torwald_reed")
	for g: Object in [gf, gp]:
		var bad: Array = []
		for sym: String in _required():
			var parts := sym.split(".")
			var ctx: Dictionary = load("res://dialogue/dialogue_context.gd").bark_ctx(s, sp, 0)
			var reason := parts[1] if parts.size() >= 3 and parts[1] in REASONS else (parts[2] if parts.size() >= 4 and parts[2] in REASONS else "")
			ctx["town"] = Talk.town_ctx(s, sp, {"reason": reason, "stage": "here", "days": 4})
			ctx["town"]["loss"] = "Edda"
			for k in 4:
				var line: String = g.realise(sym, ctx, 77 + k * 1013)
				if line == "" or "{" in line or "}" in line or "#" in line:
					bad.append("%s: '%s'" % [sym, line])
					break
		u.check(bad.is_empty(), "TT03 every town symbol realises with no unfilled slot (%s)" % ("fantasy" if g == gf else "prehistoric"), bad.slice(0, 6))
	_stage(s, "siege", "here")
	var named := false
	for k in 60:
		var l: Dictionary = Talk.line(s, gf, sp, 0, "talk", 1000 + k)
		if "the vardic host" in String(l.get("text", "")).to_lower():
			named = true
			break
	u.check(named, "TT03 a siege is said with the Chronicle enemy's name")
	_stage(s, "ruins", "here")
	var bnamed := false
	var lab := _person(s, "harl_tenpenny")
	for k in 80:
		if "the tithe granary" in String(Talk.line(s, gf, lab, 0, "talk", 3000 + k).get("text", "")):
			bnamed = true
			break
	u.check(bnamed, "TT03 the ruins are said with the burned building's name")
	# planted: a line that needs a name the town lacks is skipped, never printed with a hole
	var gx: Object = Grammar.new("fantasy")
	gx.symbols["town.siege.here"] = [Grammar._norm("They are {town.nonesuch} at the gate.")]
	var holed := String(Talk.line(s, gx, sp, 0, "talk", 5).get("text", ""))
	_stage(s, "siege", "here")
	holed = String(Talk.line(s, gx, sp, 0, "talk", 5).get("text", ""))
	u.check(not ("{" in holed) and not ("nonesuch" in holed), "TT03 planted: an unknown slot is never printed", holed)


# ------------------------------------------------------------------ TT04

static func _fantasy_hits(doc: Dictionary, terms: Array) -> Array:
	var hits: Array = []
	var rx := RegEx.new()
	rx.compile("(?i)\\b(" + "|".join(terms.map(func(x): return String(x).replace(" ", "\\s+"))) + ")\\b")
	for sym: String in doc.symbols:
		for fr: Variant in doc.symbols[sym]:
			var t := String(fr) if fr is String else String((fr as Dictionary).get("t", ""))
			var m := rx.search(t)
			if m != null:
				hits.append("%s: %s" % [sym, m.get_string()])
	return hits


func _tt04(u: Object) -> void:
	# Cloud Z: the prehistoric theme is one data theme (data/themes/prehistoric, B5); its town talk moved there.
	var pre: Dictionary = DataRoot.load_json("themes/prehistoric/theme.json")
	var terms: Array = (pre.get("forbidden_fantasy_terms", []) as Array).duplicate()
	terms.append_array(["fantasy", "cottage", "market town", "penny", "pennies", "crowns", "reeve", "bailiff", "monarchy",
		"belfry", "nave", "lantern", "chimney", "parish", "guild", "guildhall"])
	var doc: Dictionary = DataRoot.load_json("themes/prehistoric/dialogue/town.json")
	var hits := _fantasy_hits(doc, terms)
	u.check(hits.is_empty(), "TT04 the prehistoric town lines hold no fantasy term (%d terms)" % terms.size(), hits)
	var planted := doc.duplicate(true)
	(planted.symbols["town.quiet"] as Array).append("A sack of grain, cheap.")
	u.check(_fantasy_hits(planted, terms).size() == 1, "TT04 planted: 'grain' in a prehistoric line is caught", _fantasy_hits(planted, terms))


# ------------------------------------------------------------------ TT05

func _share(s: Object, sp: int, reason: String, n: int = 400) -> float:
	var k := 0
	for i in n:
		if String(Talk.pick_matter(s, sp, 17 + i * 7919).get("reason", "")) == reason:
			k += 1
	return float(k) / float(n)


func _tt05(u: Object, gf: Object) -> void:
	var s: Object = _store()
	s.town_story = {}
	Story.step(s.town_story, 7, ["siege", "hunger"], [], int(s.tick))
	var guard := _person(s, "torwald_reed")
	var guard2 := _person(s, "garren_pike")
	var merch := _person(s, "maelis_coin")
	var g := _share(s, guard, "siege")
	var m := _share(s, merch, "siege")
	u.check(g > m + 0.15, "TT05 a guard speaks of the siege more than a merchant", "guard %.2f merchant %.2f" % [g, m])
	var mh := _share(s, merch, "hunger")
	var gh := _share(s, guard, "hunger")
	u.check(mh > gh + 0.15, "TT05 a merchant speaks of hunger more than a guard", "merchant %.2f guard %.2f" % [mh, gh])
	var g2 := _share(s, guard2, "siege")
	u.check(absf(g - g2) < 0.12, "TT05 planted: two guards show no such gap", "%.2f vs %.2f" % [g, g2])
	# temper: the same person made timid, then bold, facing a famine coming and unrest here
	s.town_story = {}
	Story.step(s.town_story, 7, ["unrest"], ["famine"], int(s.tick))
	var who := _person(s, "vela_loom")
	var tr: Array = s.persons[who].traits
	var saved := tr.duplicate()
	_set_pole(tr, &"timid", 90)
	var timid := _share(s, who, "famine")
	_set_pole(tr, &"bold", 90)
	var bold := _share(s, who, "famine")
	s.persons[who].traits = saved
	u.check(timid > bold + 0.1, "TT05 a timid speaker speaks of what is coming more than a bold one", "timid %.2f bold %.2f" % [timid, bold])


## Sets the trait axis holding `pole` so that pole reads `v` (E.pole).
static func _set_pole(tr: Array, pole: StringName, v: int) -> void:
	for i in E.TRAIT_POLES.size():
		var ax: Array = E.TRAIT_POLES[i]
		if StringName(ax[0]) == pole:
			tr[i] = v
		elif StringName(ax[1]) == pole:
			tr[i] = -v


# ------------------------------------------------------------------ TT06

func _tt06(u: Object, gf: Object) -> void:
	var s: Object = _store()
	_stage(s, "famine", "here")
	var sp := _person(s, "wendel_marsh")
	var mem: Object = Mem.new(1)
	mem.set_day(int(s.day_of(s.tick)))
	var seen := {}
	var dup := 0
	var said: Array = []
	for k in 5:
		var t := String(Talk.line(s, gf, sp, 0, "talk", 900 + k * 31, mem).get("text", ""))
		said.append(t)
		if seen.has(t):
			dup += 1
		seen[t] = true
	u.check(dup == 0 and not seen.has(""), "TT06 five lines in a row from one speaker, none repeated", said)
	var seen2 := {}
	var dup2 := 0
	for k in 12:
		var t := String(Talk.line(s, gf, sp, 0, "talk", 900 + k * 31, null).get("text", ""))
		if seen2.has(t):
			dup2 += 1
		seen2[t] = true
	u.check(dup2 > 0, "TT06 planted: with no memory, twelve draws repeat", dup2)


# ------------------------------------------------------------------ TT07

func _tt07(u: Object, gf: Object) -> void:
	var s: Object = _store()
	s.town_story = {}
	var sp := _person(s, "vela_loom")
	var t: Dictionary = Talk.line(s, gf, sp, 0, "talk", 5)
	var b: Dictionary = Talk.line(s, gf, sp, 0, "bark", 5, null, {}, 30)
	var g: Dictionary = Talk.line(s, gf, sp, 0, "greet", 5)
	u.check(String(t.get("symbol", "")) == "town.quiet" and String(t.get("text", "")) != "", "TT07 a quiet town has its own talk", t)
	u.check(String(b.get("symbol", "")) == "town.bark.quiet" and String(b.get("text", "")).length() <= 30, "TT07 and its own short barks", b)
	u.check(g.is_empty(), "TT07 and no crisis greeting", g)


# ------------------------------------------------------------------ TT08

func _deed(s: Object, pid: int, kind: StringName, sub: StringName) -> int:
	return int(s.emit_event(&"Deed", [[pid, E.R_AGENT]], int(s.venue), E.FX_ONE, sub, [0, 0], [0, 0], 0, E.O_BUBBLE_DEED, E.deed_kind(kind)))


func _tt08(u: Object, gf: Object) -> void:
	var s: Object = _store()
	var pid: int = s.player_join(0, "Wynn Ashby", {"location": s.venue})
	var knows := _person(s, "orin_forge")
	var never := _person(s, "dain_copper")
	var ev := _deed(s, pid, &"Extinguish", &"")
	s.add_info(knows, ev, 0, 255)
	_stage(s, "fire", "easing")
	var d1: Dictionary = Talk.deed_line(s, gf, knows, pid, {"reason": "fire", "stage": "easing"}, 11)
	var d0: Dictionary = Talk.deed_line(s, gf, never, pid, {"reason": "fire", "stage": "easing"}, 11)
	u.check(String(d1.get("deed", "")) == "fought_fire" and String(d1.get("text", "")) != "", "TT08 one who saw the player fight the fire says so", d1)
	u.check(d0.is_empty(), "TT08 planted: one who never heard of it says nothing", d0)
	var ev2 := _deed(s, pid, &"Gift", &"grain")
	s.add_info(knows, ev2, 1, 200)
	_stage(s, "famine", "here")
	var g: Dictionary = Talk.line(s, gf, knows, pid, "greet", 3)
	u.check(String(g.get("deed", "")) == "brought_grain", "TT08 in a famine, the greeting is about the grain the player brought", g)
	var dd: Dictionary = Talk.player_deed(s, knows, pid, {"reason": "siege"})
	u.check(String(dd.get("key", "")) == "brought_grain", "TT08 grain is remembered in a siege too", dd)
	# left: away while the siege was here
	var s2: Object = _store()
	var p2: int = s2.player_join(0, "Wynn Ashby", {"location": s2.venue})
	s2.town_story = {}
	Story.step(s2.town_story, 7, ["siege"], [], int(s2.tick) - 3 * DAY, [p2])
	Story.step(s2.town_story, 7, [], [], int(s2.tick))
	var lg: Dictionary = Talk.line(s2, gf, _person(s2, "vela_loom"), p2, "greet", 9)
	u.check(String(lg.get("deed", "")) == "left" and String(lg.get("text", "")) != "", "TT08 one who left during the siege hears of it", lg)


# ------------------------------------------------------------------ TT09

func _tt09(u: Object) -> void:
	var s: Object = _store()
	_stage(s, "war", "here")
	var copy: Object = Store.new()
	copy.load_snapshot(s.snapshot())
	u.check(str(copy.town_story) == str(s.town_story) and str(copy.town_names) == str(s.town_names), "TT09 the story and the names survive a snapshot")
	var d: Dictionary = bytes_to_var(s.snapshot())
	d.meta.town = [-12, -120, ["war"]]
	var old: Object = Store.new()
	old.load_snapshot(var_to_bytes(d))
	u.check(old.town_story.is_empty() and old.town_names.is_empty() and int(old.town_pressure) == -12, "TT09 an older three-entry snapshot opens with no story")


# ------------------------------------------------------------------ TT10

func _tt10(u: Object) -> void:
	var s: Object = _store()
	var pid: int = s.player_join(0, "Wynn Ashby", {"location": s.venue})
	var svc: Object = Svc.new(s, Grammar.new("fantasy"))
	var merch := _person(s, "maelis_coin")
	# quiet: unchanged
	s.town_story = {}
	var q: Dictionary = svc.choose(pid, merch, "open")
	var q_town := (q.lines as Array).filter(func(l): return String(l.kind) == "town").size()
	var q_menu := (q.menu as Array).filter(func(m): return String(m.id) == "topic:town").size()
	u.check(q_town == 0 and q_menu == 0, "TT10 a quiet town's conversation has no town line and no town topic", [q_town, q_menu])
	svc.choose(pid, merch, "farewell")
	# troubled
	_stage(s, "famine", "here")
	var o: Dictionary = svc.choose(pid, merch, "open")
	var town_lines := (o.lines as Array).filter(func(l): return String(l.kind) == "town")
	var has_topic := (o.menu as Array).any(func(m): return String(m.id) == "topic:town")
	u.check(town_lines.size() == 1, "TT10 a troubled town's greeting names the trouble", o.lines)
	u.check(has_topic, "TT10 the town topic is on the menu")
	var t: Dictionary = svc.choose(pid, merch, "topic:town")
	u.check(not (t.lines as Array).is_empty() and String(t.lines[0].text) != "", "TT10 'How are things here?' is answered", t.lines)
	var p: Dictionary = svc.choose(pid, merch, "topic:prices")
	var first := String(p.lines[0].text) if not (p.lines as Array).is_empty() else ""
	var price_lines: Array = []
	for fr: Dictionary in svc.grammar.symbols["town.price.famine"]:
		price_lines.append(String(fr.t))
	u.check((p.lines as Array).size() >= 2 and first in price_lines, "TT10 the merchant's prices start with the famine", p.lines)
	for st: String in ["here", "easing", "over"]:
		_stage(s, "war", st)
		var said := String(Talk.line(s, svc.grammar, merch, 0, "prices", 7).get("symbol", ""))
		u.check(said == ("town.price.war" if st == "here" else "town.price.quiet"), "TT10 a war, %s: whether the keeper blames it for the prices" % st, said)
	Talk.planted_ever_dear = true
	u.check(String(Talk.line(s, svc.grammar, merch, 0, "prices", 7).get("symbol", "")) == "town.price.war", "TT10 planted: as it was, a war that is over still makes things dear")
	Talk.planted_ever_dear = false


# ------------------------------------------------------------------ TT11

func _tt11(u: Object) -> void:
	var s: Object = _store()
	var bd: Object = Barks.new(s, Grammar.new("fantasy"))
	var ids: Array = []
	for id_v: Variant in s.persons:
		if not s.is_player(int(id_v)):
			ids.append(int(id_v))
	s.town_story = {}
	var quiet_town := 0
	for k in 200:
		bd.t = float(k) * 13.0
		if bd._idle_symbol(int(ids[k % ids.size()])) == Barks.TOWN_SYMBOL:
			quiet_town += 1
	_stage(s, "siege", "here")
	var siege_town := 0
	for k in 200:
		bd.t = float(k) * 13.0
		if bd._idle_symbol(int(ids[k % ids.size()])) == Barks.TOWN_SYMBOL:
			siege_town += 1
	u.check(quiet_town == 0 and siege_town >= 80, "TT11 idle barks: about the siege often, never about trouble in a quiet town", [quiet_town, siege_town])
	# the director speaks it
	var hearer: int = s.player_join(0, "Wynn Ashby", {"location": s.venue})
	var speakers := {}
	for i in mini(6, ids.size()):
		speakers[int(ids[i])] = Vector3(float(i), 0, 0)
	for k in 400:
		bd.update(0.5, [{"id": hearer, "pos": Vector3.ZERO}], speakers)
	var siege_lines := {}
	for fr: Dictionary in bd.grammar.symbols["town.bark.siege.here"]:
		siege_lines[String(fr.t)] = true
	var heard := 0
	for l: Dictionary in bd.log:
		if siege_lines.has(String(l.text)):
			heard += 1
	u.check(heard >= 1, "TT11 the bark director speaks the siege bark", heard)


# ------------------------------------------------------------------ TT12

static func _caravan_told(g: Object) -> int:
	var s: Object = People.build(4242, 200 * DAY + 9 * 60)
	var ctx: Dictionary = load("res://dialogue/dialogue_context.gd").bark_ctx(s, int(s.person_by_key(&"vela_loom")), 0)
	ctx["fact"] = {"kind": "situation.caravan_missing", "place": "Testford", "at": "at Testford", "told": true, "glad": false}   # as DialogueContext.fact names it (KIND_ALIAS)
	var n := 0
	for k in 30:
		var t: String = g.realise("rumour.body", ctx, 300 + k * 7919)
		if "caravan" in t.to_lower() or "carts" in t.to_lower() or "wagons" in t.to_lower():
			n += 1
	return n


func _tt12(u: Object, gf: Object) -> void:
	var added := (gf.symbols["rumour.body"] as Array).filter(func(f): return "event.CaravanLost" in str(f.when)).size()
	var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DataRoot.path("themes/fantasy/dialogue/rumour.json")))
	var own: int = (base.symbols["rumour.body"] as Array).size()
	u.check(added >= 2 and (gf.symbols["rumour.body"] as Array).size() > own, "TT12 town.json adds news lines to rumour.body, keeping rumour.json's own %d" % own, added)
	var told := _caravan_told(gf)
	u.check(told >= 10, "TT12 a lost caravan is told as one (%d of 30)" % told)
	var gx: Object = Grammar.new("fantasy")
	gx.symbols["rumour.body"] = (gx.symbols["rumour.body"] as Array).filter(func(f): return not ("CaravanLost" in str(f.when) or "caravan_missing" in str(f.when)))
	u.check(_caravan_told(gx) == 0, "TT12 planted: without its lines it never is", _caravan_told(gx))
