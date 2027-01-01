extends SceneTree
## Ledger P33, P34, V126 (docs/cloud/x/VOICE.md section 9): one afternoon of questions in Belorgard, and how many
## sentences come from two or more mouths. From New Journey; every resident of the town is asked QA's kind of questions
## (qa_play_drawnin.gd: everything the talk offers but threats, trade and farewells) through the walked valley's own
## ValleyTalk, on its own menu rows. Staged and said so: the conversations are opened by id at the resident's own hour
## (nobody walks), and the clock is passed by ten minutes from one to the next, 13:00 to about 17:00.
##
## The measure: every sentence said is split off its line; one of 15 letters or more with a space counts (QA's rule);
## people's names are masked, so "I like Harl." and "I like Odile." are the same sentence from two mouths.
##
##   LN1  fewer than one sentence in ten comes from two or more mouths
##   LN2  planted fault: with the memory across mouths off (DialogueMemory.planted_off) the same afternoon is over the limit
##   LN3  P34: guard idle, weather and quirk barks have twelve lines of their own or more
##   LN4  V126: who tells a nature gives the reason: every resident has lines that hold for them, and only while they hold;
##        no "is never", no "my the"
##   LN5  everybody over four days: one trade noun each, the one that goes with their title, in the town they live in (at the
##        Flagon's bar too); the guild seat is wanted by its three rivals only, each naming another
##   LN6  P32: charm on the skill page moves the odds of Charm; the same try is likelier on the vain than on the honest
##   LN7  F5, F9: what was heard today is still known
##
## Run: godot --headless --path game --script res://tests/life/test_life_lines.gd
##      LIFE_LINES_PROBE=1 in the environment also prints every line said, for reading

const LJ := preload("res://tests/life/life_journey.gd")
const LIMIT := 0.10                  # under one sentence in ten
const SKIP := ["farewell", "attitude:threaten", "attitude:bribe", "topic:menu", "needs:", "family:", "rumours:", "hook:", "regard:", "flagon:", "room", "stories:"]

var checks := 0
var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


# ------------------------------------------------------------------ the measure

## The sentences of a spoken line, gestures left out.
static func sentences(text: String) -> PackedStringArray:
	var out := PackedStringArray()
	var t := RegEx.create_from_string("\\*[^*]*\\*").sub(text, "", true)
	t = RegEx.create_from_string("([.!?]+[\"']?)\\s+").sub(t, "$1\n", true)
	for s: String in t.split("\n", false):
		s = s.strip_edges()
		if s.length() > 14 and s.contains(" "):
			out.append(s)
	return out


static func mask(s: String, names: Array) -> String:
	for n: String in names:
		s = RegEx.create_from_string("\\b%s\\b" % n).sub(s, "~", true)
	return s.to_lower()


## said: [{who, text}]. Returns {different, shared, share, worst: [[mouths, times, sentence], ...]}.
static func measure(said: Array, names: Array) -> Dictionary:
	var mouths := {}
	var times := {}
	for l: Dictionary in said:
		for s: String in sentences(String(l["text"])):
			var k := mask(s, names)
			if not mouths.has(k):
				mouths[k] = {}
			(mouths[k] as Dictionary)[l["who"]] = true
			times[k] = int(times.get(k, 0)) + 1
	var worst: Array = []
	for k: String in mouths:
		if (mouths[k] as Dictionary).size() > 1:
			worst.append([(mouths[k] as Dictionary).size(), int(times[k]), k])
	worst.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] if a[0] != b[0] else String(a[2]) < String(b[2]))
	return {"different": mouths.size(), "shared": worst.size(), "share": float(worst.size()) / maxf(1.0, float(mouths.size())), "worst": worst}


# ------------------------------------------------------------------ the afternoon

func _names(st: Object) -> Array:
	var out := {}
	for id: int in (st.get(&"persons") as Dictionary):
		for w: String in [String(st.call(&"display_name", id)), String(st.call(&"first_name", id))]:
			if w != "" and w[0] == w[0].to_upper():
				out[w] = true
	var a := out.keys()
	a.sort_custom(func(x: String, y: String) -> bool: return x.length() > y.length())
	return a


## Every resident asked everything; [{who, key, asked, text, kind}].
func _afternoon(v: LivingValley, only := 0) -> Dictionary:
	var talk := ValleyTalk.of(v)
	var said: Array = []
	var asked := 0
	var people := 0
	var res: ValleyResidents = v.ai_director.residents
	for a: ValleyResidents.Agent in res.agents:
		if only > 0 and people >= only:
			break
		var id := talk._person_for({"key": a.key, "name": a.speaker, "role": String(a.person.get("role", "")), "age": a.age})
		if id == 0:
			print("  (nobody to talk to: %s)" % a.key)
			continue
		people += 1
		var resp := talk.talk_to(id)
		asked += 1
		_note(said, id, a.key, "open", resp)
		var done := {}
		for _i in 12:
			var pick := ""
			for row: Dictionary in resp.get("menu", []):
				var rid := String(row["id"])
				if done.has(rid) or SKIP.any(func(s: String) -> bool: return rid.begins_with(s)):
					continue
				if rid.begins_with("people:") and done.has("people"):
					continue
				pick = rid
				break
			if pick == "":
				if done.has("back") or not (resp.get("menu", []) as Array).any(func(r: Dictionary) -> bool: return String(r["id"]) == "topic:menu"):
					break
				done["back"] = true
				pick = "topic:menu"
			done[pick] = true
			if pick.begins_with("people:"):
				done["people"] = true
			resp = talk.choose(pick)
			asked += 1
			_note(said, id, a.key, pick, resp)
			if bool(resp.get("closed", false)):
				break
		talk.close()
		ValleyLawLife.pass_minutes(v, 10)
		await process_frame
	return {"said": said, "asked": asked, "people": people}


func _note(said: Array, id: int, key: String, choice: String, resp: Dictionary) -> void:
	for l: Dictionary in resp.get("lines", []):
		if int(l.get("who", 0)) == id:
			said.append({"who": id, "key": key, "asked": choice, "kind": String(l.get("kind", "")), "text": String(l["text"])})


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	var j: Dictionary = await LJ.begin(self, "life_lines")
	var v: LivingValley = j.get("v")
	if not bool(j.get("ok", false)):
		_gate("LN0", false, "New Journey boots the valley", String(j.get("error", "")))
		quit(1)
		return
	for _i in 30:
		await process_frame
	ValleyLawLife.pass_minutes(v, posmod(13 * 60 - FlagonDoor.valley_minute_of_day(v), 1440))
	await process_frame
	var r := await _afternoon(v)
	var names := _names(v.session.deeds.store)
	var m := measure(r["said"], names)
	var seven: Array = []
	var ids := {}
	for l: Dictionary in r["said"]:
		if ids.size() < 7 or ids.has(l["who"]):
			ids[l["who"]] = true
			seven.append(l)
	var m7 := measure(seven, names)
	print("MEASURE people=%d questions=%d different=%d shared=%d share=%.3f | first seven: different=%d shared=%d share=%.3f | %d ms" % [r["people"], r["asked"],
		m["different"], m["shared"], m["share"], m7["different"], m7["shared"], m7["share"], Time.get_ticks_msec() - t0])
	for w: Array in (m["worst"] as Array).slice(0, 60):
		print("  %d mouths %d times | %s" % [w[0], w[1], w[2]])
	if OS.get_environment("LIFE_LINES_PROBE") != "":          # every line said, for reading
		for l: Dictionary in r["said"]:
			print("  > %s | %s | %s | %s" % [l["key"], l["asked"], l["kind"], l["text"]])
	_gate("LN1", float(m["share"]) < LIMIT and int(r["people"]) >= 15 and int(m["different"]) >= 150, "one afternoon, everybody asked: under one sentence in ten from two or more mouths",
		"%d of %d" % [m["shared"], m["different"]])
	var svc: Object = v.session.deeds.dialogue
	var st: Object = v.session.deeds.store
	var slot := v.local_slot
	var pid: int = v.session.deeds.person_of(slot)

	# LN7 first, while the afternoon is fresh.
	var before: Dictionary = (svc.call(&"memory", pid).get(&"spoken") as Dictionary).duplicate()
	var qpath := v.quick_save_path()
	if FileAccess.file_exists(qpath):
		DirAccess.remove_absolute(qpath)
	await _key(KEY_F5)
	(svc.call(&"memory", pid).get(&"spoken") as Dictionary).clear()
	await _key(KEY_F9)
	for _i in 8:
		await process_frame
	svc = v.session.deeds.dialogue
	st = v.session.deeds.store
	pid = v.session.deeds.person_of(slot)
	var after: Dictionary = svc.call(&"memory", pid).get(&"spoken")
	# All he had heard is there. Somebody in the hall may have said a word between the key and this look (seen: one or two more).
	var lost := before.keys().filter(func(k: Variant) -> bool: return not after.has(k))
	var more := after.keys().filter(func(k: Variant) -> bool: return not before.has(k))
	_gate("LN7", before.size() > 100 and lost.is_empty() and more.size() <= 5, "F5, forgotten, F9: the sentences heard today are known again", "%d, %d, lost %s, more %s" % [before.size(), after.size(), lost.slice(0, 5), more.slice(0, 5)])

	# LN2: the next day, the same hours, nothing remembered across mouths.
	ValleyLawLife.pass_minutes(v, posmod(13 * 60 - FlagonDoor.valley_minute_of_day(v), 1440))
	await process_frame
	DialogueMemory.planted_off = true
	LineMemory.planted_off = true
	var rp := await _afternoon(v)
	DialogueMemory.planted_off = false
	LineMemory.planted_off = false
	var mp := measure(rp["said"], names)
	_gate("LN2", float(mp["share"]) >= LIMIT, "planted fault: the memory across mouths off, and the measure is over its limit", "%d of %d = %.3f" % [mp["shared"], mp["different"], mp["share"]])

	_barks(svc.get(&"grammar"))
	_natures(svc, st, r["said"])
	_trades(svc, st)
	_odds(svc, st, pid, slot)
	await LJ.finish(self, j)
	print("LIFE LINES: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _key(kc: Key) -> void:
	for pressed: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = kc
		ev.physical_keycode = kc
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await process_frame
		await process_frame


## Lines a symbol can end in, by what they say; "#other#" is followed.
func _reach(g: Object, sym: String, out: Dictionary, seen: Dictionary = {}) -> void:
	if seen.has(sym):
		return
	seen[sym] = true
	for f: Dictionary in (g.get(&"symbols") as Dictionary).get(sym, []):
		var t := String(f["t"])
		if t.begins_with("#") and t.ends_with("#") and t.count("#") == 2:
			_reach(g, t.replace("#", ""), out, seen)
		else:
			out[t] = true


func _barks(g: Object) -> void:
	var n := {}
	for sym: String in ["bark.idle.guard", "bark.weather", "bark.quirk"]:
		var own := 0
		for f: Dictionary in (g.get(&"symbols") as Dictionary)[sym]:
			own += 0 if String(f["t"]).begins_with("#") else 1
		var all := {}
		_reach(g, sym, all)
		n[sym] = [own, all.size()]
	_gate("LN3", int(n["bark.idle.guard"][0]) >= 12 and int(n["bark.weather"][0]) >= 12 and int(n["bark.quirk"][1]) >= 12, "guards idle, the weather and quirks: twelve lines or more", str(n))


func _natures(svc: Object, st: Object, said: Array) -> void:
	var g: Object = svc.get(&"grammar")
	var bare: Array = []
	var told := 0
	var ids: Array = (st.get(&"persons") as Dictionary).keys().filter(func(i: int) -> bool: return not bool(st.call(&"is_player", i)))
	var fell: Array = []
	for subj: int in ids:
		var npc: int = ids[0] if ids[0] != subj else ids[1]
		var c: Dictionary = DialogueContext.build(st, npc, 0)
		c.subject = DialogueContext.subject(st, npc, subj)
		if String(c.subject.pole) == "":
			continue
		var sym := String(svc.call(&"trait_symbol", c, subj))
		var holds := 0
		for f: Dictionary in (g.get(&"symbols") as Dictionary)[sym]:
			holds += 1 if not (f["when"] as Array).is_empty() and bool(g.call(&"_all_when", f["when"], c)) else 0
		told += 1
		if holds < 2:
			bare.append("%s: %d" % [c.subject.first, holds])
		# the leaning gone, its own lines go with it
		c.subject.poles = []
		c.subject.quirks = []
		c.subject.rival = ""
		if sym.begins_with("people.known.") and bool(g.call(&"any_holds", sym, c)):
			fell.append(c.subject.first)
	var slips: Array = []
	var says := 0
	for l: Dictionary in said:
		var t := String(l["text"])
		says += 1 if String(l["asked"]) == "topic:people" else 0
		if t.contains(" is never ") or t.contains("my the ") or t.contains("{") or t.contains("Brackenford"):
			slips.append(t)
	for sym: String in g.get(&"symbols"):                    # "!a == b" is read as !(a == b) by nobody: always true
		for f: Dictionary in (g.get(&"symbols") as Dictionary)[sym]:
			for w: Variant in f["when"]:
				if String(w).begins_with("!") and (String(w).contains("=") or String(w).contains(" in ")):
					slips.append("%s: %s" % [sym, w])
	_gate("LN4", told >= 15 and bare.is_empty() and fell.is_empty() and slips.is_empty() and says > 0, "%d people: each nature told with its reason, only while it holds, and no slips of grammar" % told,
		"thin=%s stay=%s slips=%s" % [bare, fell, slips])


const TITLES := {"Mastersmith": "smith", "Factor": "merchant", "Mistress": "weaver", "Broker": "broker", "Caravaner": "caravaner", "Sister": "priest", "Ser": "knight",
	"Captain": "guard", "Sergeant": "guard", "Warden": "guard", "Clerk": "clerk", "Matron": "healer"}


## Everybody in town over four days, asked who they are eight times a day: the trade in it is one word, their own; the only town
## named is this one; and only the guild seat's rivals want it, each with another of them by name.
func _trades(svc: Object, st: Object) -> void:
	var g: Object = svc.get(&"grammar")
	var nouns := {}
	for cat: String in ["roles", "jobs"]:
		for k: String in g.get(&"lexicon")[cat]:
			for n: String in g.get(&"lexicon")[cat][k]["noun"]:
				nouns[n.to_lower()] = true
	var claims := RegEx.create_from_string("(?i)(?:\\bI'm an? |\\bI'm the |the best |^|, )([a-z-]+)(?: of \\w+|\\.|$|, and I'm)")
	var town := String((st.get(&"settlement_info") as Dictionary)["name"])
	var rivals: Array = PeopleData.local("wants.json").seat.rivals
	var bad: Array = []
	var words := {}
	var seat: Array = []
	var now := int(st.get(&"tick"))
	for id: int in (st.get(&"persons") as Dictionary):
		if bool(st.call(&"is_player", id)):
			continue
		var key := String((st.get(&"extra") as Dictionary)[id].get("key", ""))
		var c: Dictionary = DialogueContext.build(st, id, 0)
		var got := {}
		var wish := {}
		for day in 4:
			for s in 8:
				var seed: int = hash("%s %d %d" % [key, day, s])
				got[String(g.call(&"realise_text", "{speaker.trade|noun}", c, seed)).to_lower()] = true
				for sym: String in ["self.role", "greet.first_meeting"]:
					var t: String = g.call(&"realise", sym, c, seed, {"transforms": false})
					if t.contains("Brackenford"):
						bad.append("%s: %s" % [key, t])
					for m: RegExMatch in claims.search_all(t):
						if nouns.has(m.get_string(1).to_lower()):
							got[m.get_string(1).to_lower()] = true
				wish[String(g.call(&"realise", "self.ambition", c, seed, {"transforms": false}))] = true
		var title := String(st.call(&"display_name", id)).get_slice(" ", 0)
		if got.size() > 1:
			got.erase(title.to_lower())        # Sister Odile is a priest, and "a sister of the hearth": the second is her title
		words[key] = got.keys()
		if got.size() != 1 or (TITLES.has(title) and got.keys()[0] != TITLES[title]):
			bad.append("%s: %s" % [key, got.keys()])
		var wants := wish.keys().filter(func(w: String) -> bool: return w.contains("guild"))
		if key in rivals:
			seat.append(key)
			var names: Array = rivals.filter(func(r: String) -> bool: return r != key).map(func(r: String) -> String: return String(st.call(&"first_name", st.call(&"person_by_key", StringName(r)))))
			if wants.size() != wish.size() or not wish.keys().all(func(w: String) -> bool: return names.any(func(n: String) -> bool: return w.contains(n))):
				bad.append("%s names no rival: %s" % [key, wish.keys()])
		elif not wants.is_empty():
			bad.append("%s wants the seat too" % key)
	# the same town inside the Flagon, whose people come from a table of their own
	var inn: Object = load("res://people/inn_seed.gd").call(&"build", 7)
	var ci: Dictionary = DialogueContext.build(inn, inn.call(&"person_by_key", &"marta"), 0, null, {"settlement": town})
	var at_bar := String(g.call(&"realise_text", "{speaker.trade|noun} of {place.settlement}", ci, 3))
	_gate("LN5", now > 0 and bad.is_empty() and seat.size() == 3 and words.size() >= 18 and at_bar == "Innkeeper of Belorgard",
		"%d people, four days: one trade each, the one of their title, in this town; three rivals for the guild seat, each naming another" % words.size(), "%s %s %s" % [bad, words, at_bar])


func _odds(svc: Object, st: Object, pid: int, slot: int) -> void:
	var book := svc.get(&"skill_book") as SkillBook
	var p := {}
	for key: String in ["ser_aldric", "wendel_marsh"]:
		var id: int = st.call(&"person_by_key", StringName(key))
		var c: Dictionary = svc.call(&"_ctx", pid, id, {})
		c.rel.opinion = 0
		p[key] = float(svc.call(&"attitude_p", "charm", pid, id, c))
	var skilled := {}
	var was: SkillBook = book
	var b := SkillBook.new()
	b.load_data()
	b.register_slot(slot, {"levels": {"charm": 100}})
	var plain := SkillBook.new()
	plain.load_data()
	plain.register_slot(slot, {"levels": {"charm": 0}})
	for bk: SkillBook in [plain, b]:
		svc.set(&"skill_book", bk)
		var id: int = st.call(&"person_by_key", &"wendel_marsh")
		var c: Dictionary = svc.call(&"_ctx", pid, id, {})
		skilled["skilled" if bk == b else "plain"] = float(svc.call(&"attitude_p", "charm", pid, id, c))
	svc.set(&"skill_book", was)
	_gate("LN6", book != null and float(skilled["skilled"]) > float(skilled["plain"]) + 0.05 and float(p["ser_aldric"]) > float(p["wendel_marsh"]) + 0.05,
		"the odds of Charm follow the skill and the listener", "%s %s" % [skilled, p])
