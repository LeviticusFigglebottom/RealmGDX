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
## Run: godot --headless --path game --script res://tests/life/test_life_lines.gd
##      ... -- --probe      prints the measure and the worst repeaters only (the base's number was taken so)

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
	if OS.get_cmdline_user_args().has("--probe"):
		for l: Dictionary in r["said"]:
			print("  > %s | %s | %s | %s" % [l["key"], l["asked"], l["kind"], l["text"]])
	else:
		_gate("LN1", float(m["share"]) < LIMIT, "under one sentence in ten from two or more mouths", "%.3f" % float(m["share"]))
	await LJ.finish(self, j)
	print("LIFE LINES: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
