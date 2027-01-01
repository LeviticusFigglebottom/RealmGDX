class_name ValleyTalk
extends ResidentTalk
## WS3: talk in the valley. The interact key in front of a Belorgard resident opens the S09 DialoguePanel on WS5's
## people (`session.deeds.dialogue`, a DialogueService on Belorgard's PersonStore), so what the town says carries the
## deeds (first- and second-hand lines with their source), rumours, prices and the watch's arrest flow:
##   - WS2's OPENING tie first: every response goes through `ValleyOpening.enrich` (Marta's hundred and twenty coppers);
##   - a quest giver (someone with a Situation of their own, or one of the people who post the town's work) adds a
##     request hook naming the work, and "I'll take it on" accepts it through
##     `session.quest_board.accept_from_hook(slot, giver, giver_name)`, into the journal;
##   - a drawn resident who is not in valley_cast.json (the baker, the night watch, the children: generated names)
##     joins Belorgard's people on first talk, with the name the bark caption shows and a quirk of their own.
## Mounted per local slot: `ValleyTalk.of(valley)`; the valley's interact key calls `try_interact` (one-line hook).

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const OldDeeds := preload("res://people/old_deeds.gd")
const NODE_NAME := "ValleyTalk"
const E := preload("res://people/people_enums.gd")
## The people who post Belorgard's work: the clerk keeps the notice board, the captain the watch's errands, Ser
## Aldric the lord's. Each asks the player about the first work on the board.
const GIVER_KEYS := ["rowan_ash", "torwald_reed", "ser_aldric"]
## Quirks a generated resident may carry: visible ones with a tic line of their own, so the first meeting shows it.
const GEN_QUIRKS := ["whistles", "hums_while_working", "curious", "whittles", "counts_everything", "fears_dark"]
const GEN_ROLES := {"guard": "role.guard", "baker": "role.artisan", "commoner": "role.laborer", "merchant": "role.merchant"}
const ACCEPT_LABEL := "valley.talk.ill_take_it_on"

var host: Node = null
var _offer: Dictionary = {}          # Person id -> the notice row they asked about this conversation
var _ask: Dictionary = {}            # cloud X rank: Person id -> what they bring to one they know (ValleyRegard.ask_for)
## talk-face: the held resident's pose while they stand facing the player (restored when they go back to work).
var _held_eid := 0
var _held_pose: StringName = &""
var _held_activity := ""


static func of(valley: Node) -> ValleyTalk:
	var n := valley.get_node_or_null(NODE_NAME)
	if n is ValleyTalk:
		return n as ValleyTalk
	var t := ValleyTalk.new()
	t.name = NODE_NAME
	t.host = valley
	valley.add_child(t)
	t.mount(int(valley.get(&"local_slot")), valley.get(&"input_binder") as InputBinder, valley.get(&"hud_orchestrator") as Node, "hearthfolk")
	return t


func _session() -> Object:
	return host.get(&"session") as Object if host != null else null


func _deeds() -> ValleyDeeds:
	var s := _session()
	return s.get(&"deeds") as ValleyDeeds if s != null else null


func _store() -> Object:
	var d := _deeds()
	return d.ensure() if d != null else null


func _service() -> Object:
	var d := _deeds()
	if d == null:
		return null
	d.ensure()
	# Where the town is drawn, a word or a purse is seen by those who can see it, not by all the Flagon's folk.
	if _residents() != null:
		d.dialogue.witness_fn = _who_sees if d._look(player_slot).is_empty() else d.talk_witnesses      # one rule: ValleyDeeds.TALK_SEEN_M
	var we := WeWeatherLife.on(host)                 # one mapping of this sky (WE); without it, the weather sim's word
	var sky := we.talk_weather() if we != null else String(WEATHER_WORDS.get(_weather_state(), _weather_state()))
	d.dialogue.overrides["weather"] = sky          # what they say of the weather is about this sky
	d.barks.overrides["weather"] = sky
	d.dialogue.overrides["building_role"] = "street"      # out of doors: only those who trade are asked how trade is
	return d.dialogue


## Who sees what is done to `target` in talk where ValleyDeeds has no eyes of its own yet: the drawn residents within TALK_SEEN_M, by the
## rule of every deed here (CrimeWitness). A quiet word is not seen from across the square.
func _who_sees(agent: int, target: int) -> Array:
	var me := _player_body()
	if me == null:
		return []
	var los := Callable(host.call(&"_deeds_presenter") as Object, &"_los") if host.has_method(&"_deeds_presenter") else Callable()
	var at := me.global_position
	var near := ValleyPeople.observers_from_residents(_store(), _residents()).filter(func(o: Dictionary) -> bool:
		return Vector2(o.pos.x - at.x, o.pos.z - at.z).length() <= ValleyDeeds.TALK_SEEN_M)
	return CrimeWitness.witnesses(_store(), agent, target, at + Vector3.UP, near, los)


## The weather sim's states in the dialogue grammar's words (the rest are the same).
const WEATHER_WORDS := {"overcast": "cloudy", "blizzard": "snow", "heatwave": "heat", "sandstorm": "wind"}


func _weather_state() -> String:
	var s := _session()
	var w: Variant = s.get(&"weather_sim") if s != null else null
	return String((w as Object).get(&"weather_state")) if w is Object and is_instance_valid(w) else "clear"


## The player's Person in Belorgard's people: the one WS2's OPENING tied to the town (joined with the background's
## character name), so the tie and the deeds are about the same person.
func _player_person() -> int:
	var d := _deeds()
	if d == null:
		return 0
	var op := ValleyOpening.of(host).apply_slot(player_slot)
	var pid := int(op.get("person", 0))
	pid = pid if pid != 0 else d.join_slot(player_slot)
	ValleyRegard.mark(_session(), player_slot, _store(), pid)      # cloud X rank: the grammar knows his rank and his home too
	return pid


func _residents() -> ValleyResidents:
	var ai: Variant = host.get(&"ai_director") if host != null else null
	if ai == null or not is_instance_valid(ai):
		return null
	return (ai as Object).get(&"residents") as ValleyResidents


## Residents out and about (indoor and away ones cannot be walked up to).
func _candidates() -> Array:
	var out: Array = scenes().placed_candidates(player_slot, host) if scenes() != null else []
	if _below():
		return out                       # the town's people are above
	var hm := host.get_node_or_null(ValleyHamlet.NODE_NAME) as ValleyHamlet if host != null else null
	if hm != null and hm.people != null:
		out.append_array(hm.people.talk_candidates())   # lane DG: the people of the player's place
	var r := _residents()
	if r == null:
		return out
	for a: ValleyResidents.Agent in r.agents:
		if a.phase != ValleyResidents.PH_AT and a.phase != ValleyResidents.PH_WALK:
			continue
		if host is LivingValley and (host as LivingValley).town_fighters().in_a_fight(a):
			continue
		if a.summoned:
			continue                   # led by the watch, or out on business nobody is to see: not now
		# A keeper at their stall deals through the stall's card (WS5: buy, and the grain the granary needs).
		if a.activity == "stall_front" and a.phase == ValleyResidents.PH_AT:
			continue
		out.append({"key": a.key, "name": a.speaker, "pos": _stands_at(a), "role": String(a.person.get("role", "")),
			"age": a.age, "activity": a.activity})
	return out


## Maud is in nobody's book of residents and speaks through the stable's key; but what she has to say she calls to him as others do.
func first_folk() -> Array:
	var out := _candidates()
	var m := _mounts() as ValleyMounts
	if not _below() and m != null and m.master_here():
		out.append({"key": ValleyMounts.MASTER_KEY, "name": ScreenWords.w("valley.talk.maud_harrow"), "pos": m.stablemaster_pos(), "role": "", "age": 0, "activity": ""})
	return out


func _person_of_first(who: Dictionary) -> int:
	return maud_person() if String(who["key"]) == ValleyMounts.MASTER_KEY else super(who)


func _below() -> bool:
	return host is LivingValley and bool(host.get(&"_in_dungeon"))


static var planted_one_body := false      # tests only: as if whoever fights or drills had no body but his own


## The body that is drawn for `a` while the encounters or the town's fighters show him, {} when his own is.
func _stand_in(a: ValleyResidents.Agent) -> Dictionary:
	if a == null or not a.hidden_as_duelist or planted_one_body or not host is LivingValley:
		return {}
	var row: Dictionary = (host as LivingValley).town_fighters().rows.get(a.eid, {})
	var ce := (host as LivingValley).combat_encounters
	var f: Dictionary = row.get("f", {}) if not row.is_empty() else (ce._targets_by_id.get("duelist_ser_aldric", {}) if ce != null and is_instance_valid(ce) and bool(a.act.get("duelist", false)) else {})
	var actor: Variant = f.get("actor", null)
	return f if actor is EncounterActor and is_instance_valid(actor) and (actor as EncounterActor).visible and (actor as EncounterActor).rig != null else {}


## Where he is to be spoken to: where his body stands. Ser Aldric in the yard is the encounters' duelist, and a bout moves
## him: measured to his post he could not be spoken to from beside him.
func _stands_at(a: ValleyResidents.Agent) -> Vector3:
	if a.phase == ValleyResidents.PH_AT and bool(a.act.get("duelist", false)):      # (with or without a screen)
		var ce: Variant = host.get(&"combat_encounters") if host != null else null
		if ce is ValleyCombatEncounters and is_instance_valid(ce):
			var st := (ce as ValleyCombatEncounters).get_target_status("duelist_ser_aldric")
			if bool(st.get("present", false)) and st.get("pos", null) is Vector3:
				return st.pos
	return a.pos


## A walked resident as one of Belorgard's people, talked with or not: their id (0: no real name, or no book).
func enter(a: ValleyResidents.Agent) -> int:
	return _person_for({"key": a.key, "name": a.speaker, "role": String(a.person.get("role", "")), "age": a.age})


func _person_for(cand: Dictionary) -> int:
	var d := _deeds()
	if d == null:
		return 0
	var id := d.person_by_key(String(cand.key))
	if id != 0:
		return id
	return _add_generated(cand)


func menu_ctx() -> Dictionary:
	return super.menu_ctx().merged({"more_news": ValleyRumours.has_tale(self)})          # cloud U: a rumour of a place is news too


func _asleep(key: String) -> bool:
	var a := _residents().agent(key) if _residents() != null else null
	return a != null and a.activity == "asleep"


func _at_work(key: String) -> bool:
	var a := _residents().agent(key) if _residents() != null else null
	return a != null and a.phase == ValleyResidents.PH_AT and (TalkWords.doc()["at_work"] as Array).has(a.activity)


## A drawn resident with no row in valley_cast.json joins Belorgard's people under the name their bark caption
## shows. Deterministic per world seed and resident key (RealmRng), so the same baker has the same quirk every run.
func _add_generated(cand: Dictionary) -> int:
	var st: Object = _store()
	var key := String(cand.key)
	var nm := String(cand.get("name", "")).strip_edges()
	var r := _residents()
	if st == null or nm == "" or (r != null and r.gate != null and not r.gate.is_real_name(nm)):
		return 0
	var seed := int(_session().get(&"world_seed")) if _session() != null else 1
	var eid := AiData.key_id(key)
	var words := nm.split(" ", false)
	var first := words[1] if words.size() >= 3 and words[0] in ["Watchman", "Goodwife"] else words[0]
	var traits: Array = []
	for i in 8:
		traits.append(RealmRng.draw_int_range(seed, eid, RealmRng.STREAM_GEN_TRAITS, i, 0, -40, 60))
	var q: String = GEN_QUIRKS[RealmRng.draw_int_range(seed, eid, RealmRng.STREAM_GEN_QUIRKS, 0, 0, 0, GEN_QUIRKS.size() - 1)]
	var role := String(GEN_ROLES.get(String(cand.get("role", "")), "role.laborer"))
	var age := String(cand.get("age", "adult"))
	var id: int = st.call(&"add_person", {"key": key, "name": nm, "first": first, "role": role, "traits": traits,
		"quirks": [q], "age_band": age, "sex": "x", "wealth": 20, "job": String(cand.get("role", "")),
		"home": st.get(&"venue"), "location": st.get(&"venue")})
	st.call(&"advance_ticks", 0)
	return id


## mount-b: Maud Harrow of Harrow's Stable (ValleyMounts draws and schedules her) as one of Belorgard's people: she
## joins on first talk with her own name, her trade and her whistle. Deterministic traits (RealmRng by her key).
func maud_person() -> int:
	var d := _deeds()
	var st: Object = _store()
	if d == null or st == null:
		return 0
	var key := ValleyMounts.MASTER_KEY
	var id := d.person_by_key(key)
	if id != 0:
		return id
	var seed := int(_session().get(&"world_seed")) if _session() != null and _session().get(&"world_seed") != null else 1
	var eid := AiData.key_id(key)
	var traits: Array = []
	for i in 8:
		traits.append(RealmRng.draw_int_range(seed, eid, RealmRng.STREAM_GEN_TRAITS, i, 0, -20, 60))
	id = st.call(&"add_person", {"key": key, "name": ScreenWords.w("valley.talk.maud_harrow"), "first": ScreenWords.w("valley.mounts.maud"), "role": "role.herder",
		"traits": traits, "quirks": ["whistles"], "age_band": "adult", "sex": "f", "wealth": 40, "job": "stablemaster",
		"home": st.get(&"venue"), "location": st.get(&"venue")})
	st.call(&"advance_ticks", 0)
	return id


func _mounts() -> ValleyMounts:
	return host.get_node_or_null("ValleyMounts") as ValleyMounts if host != null else null


func _is_maud(npc: int) -> bool:
	return npc != 0 and _resident_key(npc) == ValleyMounts.MASTER_KEY


## Maud's menu: her own topics (the horse, the road, her family, how a stranger earns Bramble, what she has heard,
## the trade), what folk say of the player, farewell. The town's generic charm / bribe / threaten are not hers.
func _maud_menu(menu: Array) -> Array:
	var m := _mounts()
	var out: Array = m.master_topics() if m != null else []
	for row: Dictionary in menu:
		if String(row.get("id", "")) in ["topic:your_deeds", "topic:why", "farewell"]:
			out.append(row)
	return out


func _decorate(resp: Dictionary, opening: bool) -> Dictionary:
	var out := ValleyOpening.of(host).enrich(player_slot, resp)
	var npc := int(out.get("npc", 0))
	if npc == 0 or bool(out.get("closed", false)):
		return out
	if _is_maud(npc):
		if opening and _mounts() != null:
			var lines: Array = out.get("lines", [])
			lines.append({"who": npc, "text": _mounts().master_greeting(), "kind": "maud"})
			var warn := ValleyHorseDealings.of(host).maud_warning(host, player_slot)   # cloud WE
			if warn != "":
				lines.append({"who": npc, "text": warn, "kind": "maud"})
			out["lines"] = lines
		out["menu"] = _maud_menu(out.get("menu", []))
		return ValleyTeachers.talk_decorate(self, out, npc)  # cloud SK: she teaches the saddle
	if opening and (out.get("menu", []) as Array).any(func(r: Dictionary) -> bool: return String(r["id"]) == "arrest:jail"):
		out.merge(_arrest_answer("open"), true)          # the fine and the charge are the sheet's from his first word, as on the card
		return out
	if opening and _resident_key(npc) == "marta_quillfeather":
		out = ValleyOrientation.marta_opens(host, out, _store())
	if opening:
		# lane N: Osric Wade had him out of the pond, and it has gone round; not in one breath with what somebody saw him do.
		var wet := "" if (out.get("lines", []) as Array).any(func(l: Dictionary) -> bool: return String(l.get("kind", "")) == "deed") else ValleyWater.heard_line(host, player_slot, _resident_key(npc),
			String(((_store().get(&"extra") as Dictionary).get(npc, {}) as Dictionary).get("age_band", "adult")) == "child")
		if wet != "":
			(out.get_or_add("lines", []) as Array).append({"who": npc, "text": wet, "kind": "place", "fresh": true, "kid": true})
		_offer.erase(npc)
		_ask.erase(npc)
		_regard_opening(out, npc)
		var owed := WishPleas.first_word(host, out, npc, _resident_key(npc))      # the map sent him for this word: it comes first, and nothing is asked after it
		if not owed:
			_consequence_line(out, npc)
		if owed:
			pass
		elif _is_giver(npc):
			var n := _hook_quest(npc)
			if not n.is_empty():
				_offer[npc] = n
				ValleyPleas.saw(_session(), player_slot, [n])
				_hook_lines(out, npc, n)
		else:
			_regard_ask(out, npc)
	if _resident_key(npc) == "marta_quillfeather" and not String(out.get("outcome", "")).begins_with("room"):
		if not FlagonHall.of(host).has_key():
			out["menu"] = FlagonRoom.with_row(out.get("menu", []))
	if String(out.get("outcome", "")) == "room" and (out.get("menu", []) as Array).any(func(r: Dictionary) -> bool: return String(r["id"]) == FlagonRoom.TAKE):
		return out                # she has named her price and waits for yes or no: nothing else is on the table (cloud Z)
	_giver_rows(out, npc, opening)
	if _offer.has(npc):
		var menu: Array = (out.get("menu", []) as Array).duplicate()
		var at := menu.size()
		for i in menu.size():
			if String((menu[i] as Dictionary).get("id", "")) == "farewell" or String((menu[i] as Dictionary).get("id", "")).begins_with("attitude:"):
				at = i
				break
		menu.insert(at, {"id": "hook:later", "label": ScreenWords.w("valley.talk.not_now")})
		menu.insert(at, {"id": "hook:accept", "label": ScreenWords.w(ACCEPT_LABEL)})
		menu.insert(at, {"id": "hook:ask", "label": String((_offer[npc] as Dictionary).get("reply", ScreenWords.w("valley.talk.what_do_you_need")))})
		out["menu"] = menu
	if _ask.has(npc):
		out["menu"] = _ask_rows(out.get("menu", []), npc)
	out = _weather_row(out)                       # cloud WE: a plain question about the weather
	out = SiteLoot.talk_decorate(self, out, npc)  # cloud DB loot: a keepsake's owner asks for it back
	if host is LivingValley and not AwayTown.is_away(host):      # cloud PR: somebody of a risen town is called before the bench
		out = TownTrial.talk(host, out, _resident_key(npc), String(out.get("speaker", "")), AwayTown.home_of(host), Vector2.ZERO, opening and not OneVoice.spoken(out))
	out = ValleyStories.talk_decorate(self, out, npc, opening)  # cloud MQ: what the town says of a great line that has ended; "Anyone need a hand?" at the innkeeper
	out = ValleyPleas.talk_decorate(self, out, npc, opening)  # cloud MQ: how a notice he left was ended by others (said once: the road, which is spoken of every day, waits)
	out = ValleyOnward.talk_decorate(self, out, npc, opening)  # cloud Y: what the town says of a thread on the road
	out = PlaceWord.say(host, out, int(_session().active_settlement_id) if _session() != null else 0, opening)  # cloud Y: what he did at a place near by is spoken of
	out = ValleyVillains.talk_decorate(self, out, npc, opening)  # cloud Y: how the player answered a villain's messenger
	out = ValleyMemory.talk_decorate(self, out, npc, opening)  # cloud Y: word carried from the dark place, and what is said of it
	out = ValleyHorseDealings.of(host).decorate_talk(host, player_slot, _resident_key(npc), npc, out, opening)  # cloud WE: a horse and whose she is
	out = ValleyHuntingLaw.of(host).decorate_talk(host, player_slot, _resident_key(npc), out)  # cloud WE: the clerk writes a licence
	out = ValleyRumours.talk_decorate(self, out, npc)  # cloud U part 4: a trader sells the valley's map and a book
	if opening:
		out = ValleyRumours.was_there(self, out, npc)  # cloud U: who told him of a place hears from him how it was
	out = ValleyErrandTalk.decorate(self, out, npc, opening)  # cloud MQ: a resident's errand, its two ways, what came of it
	out = ValleyMatters.talk_decorate(self, out, npc, opening)  # cloud MQ: the town's quarrel, the paper for names, a week later
	out = ValleyMagicLife.talk_decorate(self, out, npc)  # cloud SK: the one who teaches the schools of magic
	out = ValleyTeachers.talk_decorate(self, out, npc)  # cloud SK: "Would you show me how ...?"
	out = ValleyWaysDown.talk_decorate(self, out, npc, opening)  # cloud PR: old places under the hills, asked about and told of
	out = ValleyFamily.of(host).decorate_talk(self, out, npc, opening)  # lane N family: the Court row, the household, remembrance
	if _resident_key(npc).begins_with("family_"):   # lane N: his own child has his ear alone
		return out
	out = ValleyFriends.talk_decorate(self, out, npc)  # cloud X friends: "Will you come along with me?"
	out = _hamlet_talk(out, npc, opening)  # lane DG: the people of the player's place
	if opening:
		_shut_in_line(out, npc)            # lane DG: walled in with no door, that is what they speak of
	out = ValleyLivesLife.talk_decorate(self, out, npc, opening)  # cloud X lives: the dead, the new born, the heir's first word
	var tl := _town_life()
	if tl != null:
		for h: Object in (tl.get(&"handlers") as Dictionary).values():      # cloud PR: who gives one that serves his day's work; cloud CT: a word owed
			if h.has_method(&"decorate_talk"):
				out = h.call(&"decorate_talk", tl, host, out, _resident_key(npc)) as Dictionary
	out = ValleyUpbringing.talk_decorate(self, out, npc)  # cloud WE: the trade they grew up in, and an hour's lesson
	out = ValleyNeeds.of(host).decorate_talk(self, out, npc)  # lane N (QA audit 2): Matron Edyth dresses the hurt from her talk
	return ThemeLife.decorate_talk(_session(), player_slot, _resident_key(npc), out)  # B5: only what the theme words, and its own questions


# ------------------------------------------------------------------ cloud X rank (ValleyRegard, docs/cloud/x/rank.md)

func _kind_of_speaker(npc: int) -> String:
	var st := _store()
	var x: Dictionary = (st.get(&"extra") as Dictionary).get(npc, {})
	return ValleyRegard.kind_of(String(st.call(&"token", int((st.get(&"persons") as Dictionary)[npc].role))), String(x.get("age_band", "adult")))


## What `npc` thinks of this slot's player, -100 to 100.
func _opinion_of(npc: int) -> int:
	return int(_store().call(&"opinion", npc, _player_person())) / 10


## The greeting said to who the player is, in place of the grammar's: by his regard, the speaker and what they think of
## him. A stranger, somebody's own family, an open enemy and a guard who has come to take him are greeted as before.
func _regard_opening(resp: Dictionary, npc: int) -> void:
	var lines: Array = resp.get("lines", [])
	var at := -1
	for i in lines.size():
		if String((lines[i] as Dictionary).get("kind", "")) == "greet":
			at = i
			break
	var op := _opinion_of(npc)
	if at < 0 or op <= -70 or _is_family(npc):
		return
	# Who took up a life of this town hears his own name from each of them once (KnownHere: a lord as a lord, a beggar as
	# one); after that, and for a ruler or a man in disgrace at once, the words go by his regard.
	if bool((lines[at] as Dictionary).get("by_name", false)):
		var rg := ValleyRegard.of(_session(), player_slot)
		if not (rg in ["ruler", "fallen", "wanted", ValleyRegard.NOBODY]):
			(lines[at] as Dictionary)["regard"] = rg
			return
	var said := ValleyRegard.opening(_session(), player_slot, npc, _kind_of_speaker(npc), op, LineMemory.moment_of(host))
	if said.is_empty():
		return
	var l: Dictionary = (lines[at] as Dictionary).duplicate()
	l["text"] = String(said["text"])
	l["regard"] = String(said["regard"])
	l["news"] = String(said["news"])
	l.erase("feel")
	lines[at] = l
	resp["lines"] = lines


func _is_family(npc: int) -> bool:
	return (int(_store().call(&"bonds", npc, _player_person())) & (E.B_SPOUSE | E.B_KIN | E.B_LOVER)) != 0


## One thing this person would not ask of a stranger (ValleyRegard.ask_for): the board's work, a motion for the council,
## a word for one that lies there, a shift for the watch. Nothing in the journey's first hour, and nothing beside a hook
## the speaker already has.
func _regard_ask(resp: Dictionary, npc: int) -> void:
	if OrientationLine.holds(_session(), player_slot):
		return
	var fh := host.get_node_or_null(ValleyFirstHour.NODE_NAME) as ValleyFirstHour
	if fh != null and fh.played_min() < int(ValleyFirstHour.rules().get("first_hour_min", 60)):
		return
	var lines: Array = resp.get("lines", [])
	if _is_family(npc) or lines.any(func(l: Dictionary) -> bool: return String(l.get("kind", "")) in ["hook", "arrest"]):
		return
	var n := _hook_quest(npc)
	var a := ValleyRegard.ask_for(_session(), player_slot, npc, _kind_of_speaker(npc), _opinion_of(npc), not n.is_empty())
	if a.is_empty():
		return
	ValleyRankVerbs.of(_session()).note_ask(player_slot, npc)
	_ask[npc] = a
	lines.append({"who": npc, "text": String(a["text"]), "kind": "hook"})
	resp["lines"] = lines
	if String(a["kind"]) == "board":
		_offer[npc] = n
		_hook_lines(resp, npc, n)


## The menu with the answers to what they asked, where a giver's "I'll take it on" stands.
func _ask_rows(menu: Array, npc: int) -> Array:
	var cfg := ValleyRegard.ask_cfg(String((_ask[npc] as Dictionary)["kind"]))
	var out: Array = menu.duplicate()
	var at := out.size()
	for i in out.size():
		var id := String((out[i] as Dictionary).get("id", ""))
		if id == "farewell" or id.begins_with("attitude:"):
			at = i
			break
	if not _offer.has(npc):
		out.insert(at, {"id": "regard:yes", "label": String(cfg.get("yes", "Yes."))})
		at += 1
	out.insert(at, {"id": "regard:no", "label": String(cfg.get("no", "No."))})
	return out


## His answer. Yes does what the hall's card or the journal would (a motion put, a councillor spoken to, a shift
## promised); no costs some of the asker's good opinion, which greets him next time (sour).
func _regard_choice(choice: String) -> Dictionary:
	var npc := talking
	var a: Dictionary = _ask.get(npc, {})
	if a.is_empty():
		return {}
	_ask.erase(npc)
	_offer.erase(npc)
	var s := _session()
	var rv := ValleyRankVerbs.of(s)
	var kind := String(a["kind"])
	var yes := choice == "regard:yes"
	var lines: Array = []
	var res: Dictionary = {"ok": not yes}
	var note := ""
	if yes:
		var c := ValleyCouncil.of(s)
		match kind:
			"motion_put":
				res = c.propose(player_slot, String(a["motion"]))
				note = String(res.get("text", ""))
			"motion_back":
				var cid := c.unheard_councillor(player_slot, String(a["motion_id"]))
				res = c.lobby(player_slot, String(a["motion_id"]), cid) if cid != 0 else {"ok": false}
				note = String(res.get("text", ""))
			"watch":
				res = rv.make_promise(player_slot, npc, _giver_name(npc))
				note = ScreenWords.w("valley.talk.written_in_your_journal", {"title": String(res.get("title", ""))})
	var good := yes and bool(res.get("ok", false))
	if good or not yes:
		rv.opinion_moves(player_slot, npc, int(ValleyRegard.rule("yes_opinion_pm" if good else "no_opinion_pm", 0)))
	lines.append({"who": npc, "text": ValleyRegard.ask_say(s, player_slot, npc, kind, "done" if good else "refused"), "kind": "request"})
	var hud: Variant = host.get(&"hud")
	if yes and note != "" and hud != null and is_instance_valid(hud):
		hud.call(&"show_toast", note)
	var svc := _service()
	var pid := _player_person()
	var c2: Dictionary = Ctx.build(_store(), npc, pid, svc.call(&"memory", pid), svc.call(&"overrides_for", pid))
	var sess: Dictionary = (svc.get(&"sessions") as Dictionary).get("%d:%d" % [pid, npc], {})
	return {"npc": npc, "player": pid, "speaker": _giver_name(npc), "lines": lines, "menu": svc.call(&"_menu", pid, npc, c2, sess), "closed": false,
		"outcome": "asked:%s:%s" % [kind, "yes" if good else "no"], "accept": res}


## Cloud M part 4 (docs/cloud/m/DEEDS.md): the town talks about what the player's newest deed here did, with
## today's Chronicle numbers (the price of grain, days of bread, who has heard). "You" when the speaker holds a
## memory of the deed, else the town's talk. One line per conversation, on opening.
func _consequence_line(resp: Dictionary, npc: int) -> void:
	var d := _deeds()
	if d == null:
		return
	var s: ValleySession = _session()
	var knows := ValleyDeedConsequences.knows_newest(s, player_slot, npc)
	var t := ThemeLife.mention(s, player_slot, _resident_key(npc))     # B5: what you did for the theme's own people
	var his := false
	if t == "":
		t = ValleyDeedConsequences.talk_line(s, player_slot, knows)
		his = knows and t != ""
	if t == "":
		t = OldDeeds.tale(s.chronicle, s.active_settlement_id, player_slot, npc)   # cloud PR: a deed of years ago is a tale now
	if t == "":
		return
	var lines: Array = resp.get("lines", [])
	lines.append({"who": npc, "text": t, "kind": "deed_consequence"}.merged({"his": true} if his else {}))
	resp["lines"] = lines


## Work one person gives (giver_work.json): word the player carries to `npc` is told as the talk opens and answered; the
## giver of a job in hand asks after it, and takes it when it is done.
func _giver_rows(resp: Dictionary, npc: int, opening: bool) -> void:
	var book := _book()
	var key := _resident_key(npc)
	if book == null or key == "":
		return
	var lines: Array = resp.get("lines", [])
	if opening:
		for t: String in book.tell(player_slot, key):
			lines.append({"who": npc, "text": t, "kind": "request"})
	var r := book.in_hand(player_slot, key)
	if not r.is_empty():
		if book.goal_met(player_slot, String(r["id"])):
			var menu: Array = (resp.get("menu", []) as Array).duplicate()
			menu.push_front({"id": "hook:turn_in", "label": ValleyErrands.giver_word("turn_in").replace("{title}", String(r["title"]))})
			resp["menu"] = menu
		elif opening:
			lines.append({"who": npc, "text": ValleyErrands.giver_word("reminder").replace("{objective}", String(r["objective"])), "kind": "request"})
	resp["lines"] = lines


func _speaker_rig(npc: int) -> VoxelRig:
	if npc < 0:
		var put := scenes().placed(player_slot, talking_key) if scenes() != null else {}
		return put.get("rig", null) as VoxelRig
	if _is_maud(npc) and _mounts() != null:
		return _mounts().master_rig as VoxelRig
	var r := _residents()
	var a := r.agent(_resident_key(npc)) if r != null else null
	var other := _stand_in(a)
	if not other.is_empty():
		return (other["actor"] as EncounterActor).rig as VoxelRig
	return a.rig as VoxelRig if a != null and a.rig != null and is_instance_valid(a.rig) else null


func _is_giver(npc: int) -> bool:
	var st := _store()
	var key := String((st.get(&"extra") as Dictionary).get(npc, {}).get("key", ""))
	if AwayTown.post_of(key) in GIVER_KEYS or _book() != null and _book().is_giver(key):
		return true
	var svc := _service()
	return svc != null and not (svc.call(&"_wanted_situation", npc) as Dictionary).is_empty() and not WishPleas.wishes(_session(), npc)   # a wish of their own is asked in their own words


func _giver_name(npc: int) -> String:
	return String(_store().call(&"display_name", npc))


func _book() -> ValleyErrands:
	var s := _session()
	return (s.get(&"quest_board") as ValleyQuestBoard).errand_book() if s != null and s.get(&"quest_board") != null else null


## What they ask for: first the work they alone give; else, unless they give nothing else, the first on the board.
func _hook_quest(npc: int) -> Dictionary:
	var s := _session()
	if s == null or s.get(&"quest_board") == null:
		return {}
	var key := _resident_key(npc)
	if _book().is_giver(key):
		var own := (s.get(&"quest_board") as ValleyQuestBoard).own_work(player_slot, key)
		if not own.is_empty() or _book().only_own(key) or not _book().in_hand(player_slot, key).is_empty():
			return own
	return (s.get(&"quest_board") as ValleyQuestBoard).hook_quest(player_slot, 0, _giver_name(npc))


## The giver's request hook (the grammar's `request.hook`, in their voice), once in a conversation. The work itself is told when he
## asks (_hook_terms).
func _hook_lines(resp: Dictionary, npc: int, n: Dictionary) -> void:
	var lines: Array = resp.get("lines", [])
	var has_hook := false
	for l: Dictionary in lines:
		has_hook = has_hook or String(l.get("kind", "")) == "hook"
	var svc := _service()
	var pid := _player_person()
	if not has_hook:
		var c: Dictionary = Ctx.build(_store(), npc, pid, svc.call(&"memory", pid), svc.call(&"overrides_for", pid))
		c.listener.address = svc.call(&"_address", c, npc)
		var t: String = svc.get(&"grammar").call(&"realise", "request.hook", c, svc.call(&"_seed", npc, "hook", 0), {"quirk_tics": false, "address": false, "memory": svc.call(&"memory", pid)})
		if t.strip_edges() != "":
			lines.append({"who": npc, "text": t, "kind": "hook"})
	if String(n.get("first", "")) != "":              # their own work, and what it is about in one sentence of theirs: the rest when he asks (_hook_terms)
		if not _ask.has(npc):
			lines = lines.filter(func(x: Dictionary) -> bool: return String(x.get("kind", "")) != "hook")
		lines.append({"who": npc, "text": String(n["first"]), "kind": "hook"})
	resp["lines"] = lines


## He asked what it is: the work as they would tell it, and by when in words of their own.
func _hook_terms(npc: int) -> Dictionary:
	var n: Dictionary = _offer[npc]
	var svc := _service()
	var pid := _player_person()
	var cb: Dictionary = Ctx.build(_store(), npc, pid, svc.call(&"memory", pid), svc.call(&"overrides_for", pid))
	var here: Array = ThemeData.table(ValleyQuestBoard.MATTER).get("here", ["", ""])
	cb["board"] = {"objective": String(n.get("objective", "")).replace(String(here[0]), String(here[1]))}      # (the notice says "here"; he stands elsewhere)
	var say := func(symbol: String) -> String:
		return String(svc.get(&"grammar").call(&"realise", symbol, cb, svc.call(&"_seed", npc, "board", 0), {"transforms": false, "memory": svc.call(&"memory", pid)}))
	var parts: Array = []
	if n.has("ask"):
		parts.append(ValleyErrandTalk._bare(String(n["ask"])))
	elif String(n.get("spoken", "")) != "":      # it is their own trouble: what happened, and what they want done
		parts.append(String(n["spoken"]))
		parts.append(String(n["objective"]))
	else:                                                # somebody else's: what is wrong, and only then where to go
		parts.append(String(n.get("matter", "")))
		parts.append(say.call("request.board"))
	parts.append(String(n.get("way_words", "")))      # how it is done from here today (QuestWays)
	var days := int(n.get("days_said", n.get("days_remaining", 0)))      # cloud PR: -1, it hangs until somebody goes
	if days >= 0 and String(n.get("clock", "")) != "":
		cb["board"]["days"] = VoiceWords.count(days, "day")
		parts.append(say.call("request.by." + ("today" if days == 0 else "tomorrow" if days == 1 else "days" if days < 4 else "week" if days < 8 else "later")))
	return _hook_answer(npc, TalkMenu.spoken(" ".join(PackedStringArray(parts.filter(func(t: String) -> bool: return t.strip_edges() != "")))), "asked")


## Not now. It stays theirs to ask another time.
func _hook_later(npc: int) -> Dictionary:
	_offer.erase(npc)
	if _ask.has(npc):
		return _regard_choice("regard:no")
	return _hook_answer(npc, ScreenWords.w("valley.talk.another_time"), "later")


func _hook_answer(npc: int, text: String, outcome: String) -> Dictionary:
	var svc := _service()
	var pid := _player_person()
	var c: Dictionary = Ctx.build(_store(), npc, pid, svc.call(&"memory", pid), svc.call(&"overrides_for", pid))
	var sess: Dictionary = (svc.get(&"sessions") as Dictionary).get("%d:%d" % [pid, npc], {})
	return {"npc": npc, "player": pid, "speaker": _giver_name(npc), "lines": [{"who": npc, "text": text, "kind": "request"}],
		"menu": svc.call(&"_menu", pid, npc, c, sess), "closed": false, "outcome": outcome}


## mount-b: one of Maud's topics. "heard" adds what the town is saying (the service's own rumours); "trade" closes
## the talk and opens the stable's card at the rail.
func _maud_choice(choice: String) -> Dictionary:
	var npc := talking
	var m := _mounts()
	var svc := _service()
	var pid := _player_person()
	if m == null or svc == null:
		return {}
	var topic := choice.trim_prefix("maud:")
	var ans := m.master_answer(player_slot, topic)
	var lines: Array = []
	for t: String in ans.get("lines", []):
		if t != "":
			lines.append({"who": npc, "text": t, "kind": "maud"})
	if topic == "heard":
		var rr: Dictionary = svc.call(&"choose", pid, npc, "topic:rumours")
		for l: Dictionary in rr.get("lines", []):
			if int(l.get("who", 0)) == npc and String(l.get("kind", "")) != "tic":
				lines.append(l)
	if bool(ans.get("trade", false)):
		var slot := player_slot
		call_deferred(&"_maud_trade", slot)
		return {"npc": npc, "player": pid, "speaker": _giver_name(npc), "lines": lines, "menu": [], "closed": true,
			"outcome": "trade"}
	var c: Dictionary = Ctx.build(_store(), npc, pid, svc.call(&"memory", pid), svc.call(&"overrides_for", pid))
	var sess: Dictionary = (svc.get(&"sessions") as Dictionary).get("%d:%d" % [pid, npc], {})
	var menu: Array = svc.call(&"_menu", pid, npc, c, sess)
	return {"npc": npc, "player": pid, "speaker": _giver_name(npc), "lines": lines, "menu": menu, "closed": false,
		"outcome": "earned" if bool(ans.get("earned", false)) else ""}


## Cloud WE: "What will the weather do?" stands beside small talk; whoever is asked says what truly comes, and roughly
## when (WeWeatherLife.answer). The old say it with a knee.
func _weather_row(resp: Dictionary) -> Dictionary:
	return WeWeatherLife.talk_row(host, resp)


func _weather_choice() -> Dictionary:
	var r := _residents()
	var a := r.agent(_resident_key(talking)) if r != null else null
	return WeWeatherLife.talk_choice(self, host, a != null and a.age == WeWeatherLife.ELDER)


func _maud_trade(slot: int) -> void:
	close()
	var m := _mounts()
	if m != null:
		m.open_stable_card(slot)


## The guard who has come for him, spoken to before his card opened: the answer goes the card's way (law, bounty, cell), and
## the fine he names is the charge sheet's.
func _arrest_answer(choice: String) -> Dictionary:
	var d := _deeds()
	var dp: ValleyDeedsPresenter = host.get(&"deeds_presenter") as ValleyDeedsPresenter if host != null and &"deeds_presenter" in host else null
	if d == null or dp == null or int(d.arrest_goal(player_slot).get("guard", 0)) != talking:
		return {}
	var npc := talking
	var r: Dictionary = d.arrest_choice(player_slot, "open") if choice == "open" else dp.arrest_act(choice)
	if not bool(r.get("ok", false)):
		return {}
	var lines: Array = (r["lines"] as Array).map(func(t: String) -> Dictionary: return {"who": npc, "text": t, "kind": "threat"})
	return {"npc": npc, "player": _player_person(), "speaker": _giver_name(npc), "lines": lines, "menu": r["menu"], "closed": choice != "open" and String(r["outcome"]) != "", "outcome": String(r["outcome"])}


func _town_life() -> Object:
	var vl := ValleyLife.of(host)
	return vl.provider("townlife") if vl != null else null


## A row a part of town life put into the talk ("<part>:...": TownDuty, TownPenance): the answer, and the talk stays open.
func _part_choice(choice: String) -> Dictionary:
	var npc := talking
	var tl := _town_life()
	if tl == null or npc == 0:
		return {}
	var a: Array = (tl.get(&"handlers") as Dictionary)[choice.get_slice(":", 0)].answer(tl, host, choice)
	var lines: Array = []
	for t: String in a[0]:
		lines.append({"who": npc, "text": t, "kind": choice.get_slice(":", 0)})
	var pid := _player_person()
	var svc := _service()
	var c: Dictionary = Ctx.build(_store(), npc, pid, svc.call(&"memory", pid), svc.call(&"overrides_for", pid))
	var sess: Dictionary = (svc.get(&"sessions") as Dictionary).get("%d:%d" % [pid, npc], {})
	return {"npc": npc, "player": pid, "speaker": _giver_name(npc), "lines": lines, "menu": svc.call(&"_menu", pid, npc, c, sess), "closed": false, "outcome": String(a[1])}


func _scene_choice(choice: String) -> Dictionary:
	if choice.begins_with("arrest:"):
		return _arrest_answer(choice.trim_prefix("arrest:"))
	if choice.begins_with(TownDuty.PREFIX) or choice.begins_with(TownPenance.PREFIX) or choice.begins_with(TownSavedFor.PREFIX) or choice.begins_with(TownTrial.PREFIX): return _part_choice(choice)  # cloud PR: the day's work of one who serves; cloud CT: a word owed; cloud W: where one gets a thing
	if choice.begins_with(ThemeLife.TALK_PREFIX):       # B5: a question the active theme wrote for this person
		return {"npc": talking, "player": _player_person(), "speaker": _giver_name(talking), "closed": false, "outcome": "",
			"lines": ThemeLife.answer(_session(), player_slot, _resident_key(talking), choice, talking), "menu": last_response.get("menu", [])}
	if choice == "topic:rumours" or choice.begins_with("rumours:"): return ValleyRumours.talk_choice(self, choice)  # cloud U part 4: tellers and a trader's map
	if choice == WeWeatherLife.ASK_ID: return _weather_choice()  # cloud WE
	if choice.begins_with("family:"): return ValleyFamily.of(host).talk_choice(self, choice)  # lane N family: courting rows
	if choice.begins_with("tutor:"): return ValleyMagicLife.talk_choice(self, choice)  # cloud SK: a lesson in magic
	if choice.begins_with(ValleyTeachers.ASK): return ValleyTeachers.talk_choice(self, choice)  # cloud SK: a lesson in a skill
	if choice.begins_with(ValleyFriends.MENU): return ValleyFriends.talk_choice(self, choice)  # cloud X friends: asked along
	if choice.begins_with(ValleyUpbringing.PREFIX): return ValleyUpbringing.talk_choice(self, choice)  # cloud WE
	if choice.begins_with("needs:"): return ValleyNeeds.of(host).talk_choice(self, choice)  # lane N (QA audit 2): the healer's rows
	if choice.begins_with(ValleyErrandTalk.PREFIX): return ValleyErrandTalk.choose(self, choice)  # cloud MQ: a resident's errand
	if choice.begins_with(ValleyMatters.PREFIX): return ValleyMatters.talk_choice(self, choice)  # cloud MQ: the town's quarrel
	if choice == ValleyWaysDown.ASK: return ValleyWaysDown.talk_choice(self, choice)  # cloud PR: one way down from each person
	if choice.begins_with(WishPleas.ROW): return WishPleas.choose(self, choice)  # cloud MQ: a townsman's stopped wish
	if choice == "stories:ask": return ValleyStories.talk_choice(self, choice)  # cloud MQ: asking for work ends the first hour's quiet
	if choice == ValleyMemory.GIVE: return ValleyMemory.talk_choice(self, choice)  # cloud Y: the word carried in is given
	if choice.begins_with("hamlet:"): return _hamlet_answer(choice)  # lane DG: why they came, how they live
	if choice.begins_with(SiteLoot.MENU_PREFIX): return SiteLoot.talk_choice(self, choice)  # cloud DB loot: a keepsake goes home
	if choice == "hunt:licence": return _we_answer(String(ValleyHuntingLaw.of(host).buy_licence(host, player_slot).get("line", "")), "licence")  # cloud WE
	if choice.begins_with("horse:"): return _horse_choice(choice)  # cloud WE
	if choice.begins_with("maud:") and _is_maud(talking):
		return _maud_choice(choice)
	if choice.begins_with(FlagonRoom.ASK) and _resident_key(talking) == "marta_quillfeather":
		return _room_choice(choice)
	if choice.begins_with("regard:"): return _regard_choice(choice)  # cloud X rank: his answer to what they asked
	if choice == "hook:turn_in":
		return _turn_in(talking)
	if choice == "hook:ask" and _offer.has(talking):
		return _hook_terms(talking)
	if choice == "hook:later" and _offer.has(talking):
		return _hook_later(talking)
	if choice != "hook:accept":
		return {}
	var npc := talking
	if _ask.has(npc):
		_ask.erase(npc)
		ValleyRankVerbs.of(_session()).opinion_moves(player_slot, npc, int(ValleyRegard.rule("yes_opinion_pm", 0)))
	var s := _session()
	var svc := _service()
	var pid := _player_person()
	var lines: Array = []
	var res: Dictionary = {}
	if s != null and (_offer.get(npc, {}) as Dictionary).has("ask"):          # the work they alone give
		res = (s.get(&"quest_board") as ValleyQuestBoard).accept(player_slot, String(_offer[npc]["quest_id"]))
		res["title"] = _offer[npc]["title"]
		res["clock"] = _offer[npc]["clock"]
	elif s != null:
		res = (s.get(&"quest_board") as ValleyQuestBoard).accept_from_hook(player_slot, 0, _giver_name(npc))
	var hud: Variant = host.get(&"hud")
	if bool(res.get("ok", false)):
		_offer.erase(npc)
		lines.append({"who": npc, "text": ScreenWords.w("valley.talk.then_its_yours"), "kind": "request"})
		if hud != null and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
			hud.call(&"show_toast", ScreenWords.w("valley.talk.written_in_your_journal", {"title": String(res.get("title", ""))}))
	else:
		_offer.erase(npc)
		lines.append({"who": npc, "text": ScreenWords.w("valley.talk.ah_someones_already_seen_to_it"), "kind": "request"})
	# The rest of the conversation stays open: the speaker's topics, without the offer.
	var c: Dictionary = Ctx.build(_store(), npc, pid, svc.call(&"memory", pid), svc.call(&"overrides_for", pid))
	var sess: Dictionary = (svc.get(&"sessions") as Dictionary).get("%d:%d" % [pid, npc], {})
	var menu: Array = svc.call(&"_menu", pid, npc, c, sess)
	return {"npc": npc, "player": pid, "speaker": _giver_name(npc), "lines": lines, "menu": menu, "closed": false,
		"outcome": "accepted" if bool(res.get("ok", false)) else "", "accept": res}


## Lane DG: the people of the player's place say whose place it is, and what brought them there.
func _hamlet_talk(resp: Dictionary, npc: int, opening: bool) -> Dictionary:
	var hm := host.get_node_or_null(ValleyHamlet.NODE_NAME) as ValleyHamlet if host != null else null
	return hm.people.decorate_talk(self, resp, npc, opening) if hm != null and hm.people != null else resp


## Lane DG: somebody walled in on all sides says so (HandBars.shut_in; words of data/progression/works.json).
func _shut_in_line(resp: Dictionary, npc: int) -> void:
	var key := _resident_key(npc)
	for c: Dictionary in _candidates():
		if String(c.key) == key and HandBars.shut_in(Vector2((c.pos as Vector3).x, (c.pos as Vector3).z)):
			var lines: Array = (resp.get("lines", []) as Array).duplicate()
			lines.append({"who": npc, "text": ValleyWorks.shut_line("shut_talk", npc & 0xFFFF), "kind": "hamlet"})
			resp["lines"] = lines
			return


func _hamlet_answer(choice: String) -> Dictionary:
	var hm := host.get_node_or_null(ValleyHamlet.NODE_NAME) as ValleyHamlet
	var pid := _player_person()
	var svc := _service()
	var c: Dictionary = Ctx.build(_store(), talking, pid, svc.call(&"memory", pid), svc.call(&"overrides_for", pid))
	var sess: Dictionary = (svc.get(&"sessions") as Dictionary).get("%d:%d" % [pid, talking], {})
	return {"npc": talking, "player": pid, "speaker": _giver_name(talking), "closed": false, "outcome": "",
		"lines": [{"who": talking, "text": hm.people.answer(_resident_key(talking), choice) if hm != null else "", "kind": "hamlet"}],
		"menu": svc.call(&"_menu", pid, talking, c, sess)}
## The giver takes the finished work: their words, the pay into the one purse, the journal's entry closed.
func _turn_in(npc: int) -> Dictionary:
	var r := _book().in_hand(player_slot, _resident_key(npc))
	var res: Dictionary = (_session().get(&"quest_board") as ValleyQuestBoard).turn_in(player_slot, ValleyErrands.quest_id_of(String(r.get("id", "")))) if not r.is_empty() else {}
	var lines: Array = []
	if bool(res.get("ok", false)):
		lines.append({"who": npc, "text": String(res["line"]), "kind": "request"})
		var hud: Variant = host.get(&"hud")
		if hud != null and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
			hud.call(&"show_toast", "%s: %s" % [String(r["title"]), ValleyErrands.giver_word("paid").replace("{pay}", str(int(res["pay"])))])
	var svc := _service()
	var pid := _player_person()
	var c: Dictionary = Ctx.build(_store(), npc, pid, svc.call(&"memory", pid), svc.call(&"overrides_for", pid))
	var sess: Dictionary = (svc.get(&"sessions") as Dictionary).get("%d:%d" % [pid, npc], {})
	return {"npc": npc, "player": pid, "speaker": _giver_name(npc), "lines": lines, "menu": svc.call(&"_menu", pid, npc, c, sess), "closed": false,
		"outcome": "turned_in" if bool(res.get("ok", false)) else "", "turn_in": res}


## Cloud WE: a horse row (whose horse the player has, or who heard of his own): the answer, and the talk goes on.
func _horse_choice(choice: String) -> Dictionary:
	return _we_answer(String(ValleyHorseDealings.of(host).talk_answer(host, player_slot, _resident_key(talking), talking, choice).get("line", "")), "horse")


func _we_answer(line: String, kind: String) -> Dictionary:
	var npc := talking
	var svc := _service()
	var pid := _player_person()
	var c: Dictionary = Ctx.build(_store(), npc, pid, svc.call(&"memory", pid), svc.call(&"overrides_for", pid))
	var sess: Dictionary = (svc.get(&"sessions") as Dictionary).get("%d:%d" % [pid, npc], {})
	return {"npc": npc, "player": pid, "speaker": _giver_name(npc), "lines": [{"who": npc, "text": line, "kind": kind}],
		"menu": svc.call(&"_menu", pid, npc, c, sess), "closed": false, "outcome": kind}


## Marta's room, asked for in the village: her price and hour, then the night itself.
func _room_choice(choice: String) -> Dictionary:
	var s := _session()
	var pid := _player_person()
	var svc := _service()
	var c: Dictionary = Ctx.build(_store(), talking, pid, svc.call(&"memory", pid), svc.call(&"overrides_for", pid))
	var sess: Dictionary = (svc.get(&"sessions") as Dictionary).get("%d:%d" % [pid, talking], {})
	var resp := {"npc": talking, "player": pid, "speaker": _giver_name(talking), "lines": [], "menu": [], "closed": true, "outcome": "room"}
	var hall := FlagonHall.of(host)
	if choice == FlagonRoom.TAKE and hall.has_rooms() and hall.take_key():      # the key, and the way up; he goes to bed himself
		resp["closed"] = false
		resp["lines"] = [{"who": talking, "text": FlagonRoom.words_of("key"), "kind": "room"}]
		resp["menu"] = svc.call(&"_menu", pid, talking, c, sess)
		return resp
	if choice == FlagonRoom.TAKE:
		(func() -> void:
			close()
			host.call(&"action_rest_tavern")).call_deferred()
		return resp
	var sf: ValleySurfaces = s.get(&"surfaces")
	var now := ValleyOrientation.visible_minute(host)
	var out := FlagonRoom.answer(resp, choice, svc.call(&"_menu", pid, talking, c, sess), sf.room_rate(FlagonRoom.INN_ID, player_slot), sf.coin_of(player_slot),
		FlagonRoom.wake_at(now), FlagonRoom.refusal(s, player_slot, now), ValleyRegard.room_words(s, player_slot, "room_said"))
	if hall.has_rooms():
		FlagonRoom.row_for_key(out, sf.room_rate(FlagonRoom.INN_ID, player_slot))
	out["outcome"] = "room"
	return out


func _modal_changed(_open: bool) -> void:
	if host != null and is_instance_valid(host) and host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


## The interact key's hook in LivingValley.action_context_interact: the player's position and facing.
func interact_from_player() -> bool:
	var pa: Variant = host.get(&"player_actor")
	if pa == null or not is_instance_valid(pa):
		return false
	var p: Node3D = pa
	var yaw := float(p.get(&"face_yaw"))
	return try_interact(p.global_position, Vector3(sin(yaw), 0.0, cos(yaw)))


## The one of `key` among those who can be spoken to now, {} when they cannot.
func candidate(key: String) -> Dictionary:
	for c: Dictionary in _candidates():
		if String(c["key"]) == key:
			return c
	return {}


# ------------------------------------------------------------------ the portrait (TalkLens)

func _suns() -> Array:
	var air: Variant = host.get("atmosphere_rig") if host != null else null
	return [air.get("sun_light"), air.get("fill_light")] if air is Node else []


func _speaker() -> Dictionary:
	var r := _residents()
	var me := _player_body()
	if me == null:
		return {}
	var rig: VoxelRig = null
	var yaw := 0.0
	var turn := ValleyResidents.HEAD_YAW_MAX
	var feet := Vector3.ZERO
	var skip: Array[RID] = []
	var put := scenes().placed(player_slot, talking_key) if talking < 0 and scenes() != null else {}
	if not put.is_empty():
		rig = put["rig"]
		if rig == null or bool((put["opts"] as Dictionary).get("through_door", false)):
			return {}
		feet = (put["body"] as Node3D).global_position
		yaw = ResidentTalk.yaw_toward(feet, me.global_position)
	elif talking_key == ValleyMounts.MASTER_KEY:
		rig = _mounts().master_rig as VoxelRig if _mounts() != null else null
		turn = deg_to_rad(5.0)           # she stands square to whoever she talks with
		feet = rig.global_position if rig != null else feet
		yaw = ResidentTalk.yaw_toward(feet, me.global_position)
	else:
		var a := r.agent(talking_key) if r != null else null
		var other := _stand_in(a)
		if a == null or other.is_empty() and (a.rig == null or not a.drawn):
			return {}
		rig = a.rig
		feet = a.pos
		if not other.is_empty():         # Ser Aldric in the yard: it is this body one looks at
			var actor := other["actor"] as EncounterActor
			rig = actor.rig as VoxelRig
			feet = actor.global_position
			skip.append(actor.get_rid())
			if other.get("collider", null) is CollisionObject3D:
				skip.append((other["collider"] as CollisionObject3D).get_rid())
		yaw = a.yaw
		if not a.seated and held_key == a.key:
			yaw = ResidentTalk.yaw_toward(feet, me.global_position)
			turn = PI                    # they turn on their feet (_hold_tick)
	if rig == null or not rig.visible:
		return {}
	var others: Array = []
	if r != null:
		for o: ValleyResidents.Agent in r.agents:
			if o.key != talking_key and o.drawn and o.rig != null and o.pos.distance_to(feet) < 5.0:
				others.append(TalkLens.face_of(o.rig))
	return {"face": TalkLens.face_of(rig), "yaw": yaw, "turn": turn, "others": others, "skip": skip}


func _speaker_looks(yaw: float) -> void:
	var r := _residents()
	if r == null:
		return
	for a: ValleyResidents.Agent in r.agents:
		a.talk_look = yaw if a.key == talking_key and talking_key != "" else NAN


func host_node() -> Node:
	return host


# ------------------------------------------------------------------ talk-face: stop, face the player, resume

## The resident key of Person `npc` (a conversation opened by id: tests, the frames tool).
func _resident_key(npc: int) -> String:
	var st := _store()
	if st == null:
		return ""
	return String((st.get(&"extra") as Dictionary).get(npc, {}).get("key", ""))


func _player_body() -> Node3D:
	if host == null or not is_instance_valid(host):
		return null
	var w: Variant = host.get(&"world")
	if w != null and is_instance_valid(w):
		var ps: Variant = (w as Object).get(&"players")
		if ps is Array:
			for p_v: Variant in (ps as Array):
				if p_v is RigActor and is_instance_valid(p_v) and (p_v as RigActor).slot == player_slot:
					return p_v as Node3D
	var pa: Variant = host.get(&"player_actor")
	return pa as Node3D if (pa != null and is_instance_valid(pa)) else null


## The talk's share of ValleyResidents.external_hold for `eid`: {"talk": {slot: true}}, so two players talking to the
## same resident share one hold. Any other value is another holder's (the bucket crew, the watch's pursuit).
static func _talk_slots(r: ValleyResidents, eid: int) -> Dictionary:
	var v: Variant = r.external_hold.get(eid, null)
	if v is Dictionary and (v as Dictionary).get("talk", null) is Dictionary:
		return (v as Dictionary)["talk"] as Dictionary
	return {}


const GIVES_WAY := ["matters", "habits"]      # who holds a resident only to say something (ValleyMatters, ValleyHabits), and lets go of itself when he is taken
static var planted_no_way := false            # tests only: a quarrel goes on in the middle of his talk


func _head_of(key: String) -> Vector3:
	var a := _residents().agent(key) if _residents() != null else null
	return a.pos + Vector3.UP * 1.95 if a != null else Vector3.INF


func _hold_begin() -> bool:
	var r := _residents()
	var a := r.agent(held_key) if r != null else null
	if a == null:
		return false
	var held: Variant = r.external_hold.get(a.eid, null)
	if held is Dictionary and GIVES_WAY.any(func(k: String) -> bool: return (held as Dictionary).has(k)) and not planted_no_way:
		r.external_hold.erase(a.eid)      # whoever talks with him is busy: their quarrel waits for another hour
		held = null
	if held != null and not (held is Dictionary and (held as Dictionary).has("talk")):      # ({"talk": {}}: a room keeps them there to be spoken to)
		return false                 # the bucket crew or the watch has them: they are not ours to stop
	if not r.external_hold.has(a.eid):
		r.external_hold[a.eid] = {"talk": {}}
	_talk_slots(r, a.eid)[player_slot] = true
	_held_eid = a.eid
	_held_activity = a.activity
	_held_pose = a.pose_kind
	a.speed_now = 0.0
	if not a.seated:
		a.pose_kind = &""            # they put down the work to talk
	return true


func _body_told() -> String:
	var r := _residents()
	var a := r.agent(talking_key) if r != null else null
	return "" if a == null else "held '%s' by %s, seated %s, %s, pose '%s', yaw %.2f, wanted %.2f, stand-in %s" % [held_key, r.external_hold.get(a.eid, {}), a.seated, a.activity, a.pose_kind, a.yaw, float(shot.get("face_yaw", 0.0)), not _stand_in(a).is_empty()]      # l10n: ok (a trace of the camera for the tests, never on the screen)


func _hold_tick(dt: float) -> void:
	var r := _residents()
	var a := r.agent(held_key) if r != null else null
	if a == null or not _talk_slots(r, _held_eid).has(player_slot):
		var by: Variant = r.external_hold.get(a.eid, null) if a != null else null
		var crew: ValleyFireCrew = host.get(&"_fire_crew") as ValleyFireCrew if host != null else null
		var fire := a != null and crew != null and crew.wants(a.eid)
		_held_eid = 0                # another holder took them over (the watch's pursuit, a fight): leave them be
		held_key = ""
		called_away(talking_key, "fight" if by is Dictionary and (by as Dictionary).has("town_fight") else "fire" if fire else "other")
		return
	a.speed_now = 0.0
	# Two players talking to one resident: the lowest slot is faced.
	var slots := _talk_slots(r, _held_eid).keys()
	slots.sort()
	if int(slots[0]) != player_slot or a.seated:
		return
	var p := _player_body()
	if p == null:
		return
	var want := _stand_yaw(a.pos, p.global_position)
	a.yaw = wrapf(ValleyResidents._turn(a.yaw, want, FACE_TURN_RAD_S * dt), -PI, PI)
	var other := _stand_in(a)
	if not other.is_empty() and String(other.get("state", "")) == "idle":
		other["yaw"] = wrapf(ValleyResidents._turn(float(other["yaw"]), want, FACE_TURN_RAD_S * dt), -PI, PI)


func _hold_end() -> void:
	var r := _residents()
	if r == null or not is_instance_valid(r) or _held_eid == 0:
		_held_eid = 0
		return
	var slots := _talk_slots(r, _held_eid)
	if slots.has(player_slot):
		slots.erase(player_slot)
		if slots.is_empty():
			r.external_hold.erase(_held_eid)
		var a := r.agent(held_key)
		if a != null and slots.is_empty():
			a.speed_now = 0.0
			# Back to the work they put down, unless the schedule moved them on while they talked.
			if a.pose_kind == &"" and a.activity == _held_activity and not a.seated:
				a.pose_kind = _held_pose
	_held_eid = 0
