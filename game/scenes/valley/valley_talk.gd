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
	var zzt := Time.get_ticks_usec()
	var n := valley.get_node_or_null(NODE_NAME)
	zzt = LoadTrace.zz(zzt, "valley_talk.gd of:37")
	if n is ValleyTalk:
		return n as ValleyTalk
	zzt = LoadTrace.zz(zzt, "valley_talk.gd of:39")
	var t := ValleyTalk.new()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd of:40")
	t.name = NODE_NAME
	zzt = LoadTrace.zz(zzt, "valley_talk.gd of:41")
	t.host = valley
	zzt = LoadTrace.zz(zzt, "valley_talk.gd of:42")
	valley.add_child(t)
	zzt = LoadTrace.zz(zzt, "valley_talk.gd of:43")
	t.mount(int(valley.get(&"local_slot")), valley.get(&"input_binder") as InputBinder, valley.get(&"hud_orchestrator") as Node, "hearthfolk")
	zzt = LoadTrace.zz(zzt, "valley_talk.gd of:44")
	return t


func _session() -> Object:
	var zzt := Time.get_ticks_usec()
	return host.get(&"session") as Object if host != null else null


func _deeds() -> ValleyDeeds:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _deeds:53")
	return s.get(&"deeds") as ValleyDeeds if s != null else null


func _store() -> Object:
	var zzt := Time.get_ticks_usec()
	var d := _deeds()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _store:58")
	return d.ensure() if d != null else null


func _service() -> Object:
	var zzt := Time.get_ticks_usec()
	var d := _deeds()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _service:63")
	if d == null:
		return null
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _service:65")
	d.ensure()
	# Where the town is drawn, a word or a purse is seen by those who can see it, not by all the Flagon's folk.
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _service:67")
	if _residents() != null:
		d.dialogue.witness_fn = _who_sees if d._look(player_slot).is_empty() else d.talk_witnesses      # one rule: ValleyDeeds.TALK_SEEN_M
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _service:69")
	var we := WeWeatherLife.on(host)                 # one mapping of this sky (WE); without it, the weather sim's word
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _service:70")
	var sky := we.talk_weather() if we != null else String(WEATHER_WORDS.get(_weather_state(), _weather_state()))
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _service:71")
	d.dialogue.overrides["weather"] = sky          # what they say of the weather is about this sky
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _service:72")
	d.barks.overrides["weather"] = sky
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _service:73")
	d.dialogue.overrides["building_role"] = "street"      # out of doors: only those who trade are asked how trade is
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _service:74")
	return d.dialogue


## Who sees what is done to `target` in talk where ValleyDeeds has no eyes of its own yet: the drawn residents within TALK_SEEN_M, by the
## rule of every deed here (CrimeWitness). A quiet word is not seen from across the square.
func _who_sees(agent: int, target: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var me := _player_body()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _who_sees:81")
	if me == null:
		return []
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _who_sees:83")
	var los := Callable(host.call(&"_deeds_presenter") as Object, &"_los") if host.has_method(&"_deeds_presenter") else Callable()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _who_sees:84")
	var at := me.global_position
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _who_sees:85")
	var near := ValleyPeople.observers_from_residents(_store(), _residents()).filter(func(o: Dictionary) -> bool:
		return Vector2(o.pos.x - at.x, o.pos.z - at.z).length() <= ValleyDeeds.TALK_SEEN_M)
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _who_sees:87")
	return CrimeWitness.witnesses(_store(), agent, target, at + Vector3.UP, near, los)


## The weather sim's states in the dialogue grammar's words (the rest are the same).
const WEATHER_WORDS := {"overcast": "cloudy", "blizzard": "snow", "heatwave": "heat", "sandstorm": "wind"}


func _weather_state() -> String:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _weather_state:96")
	var w: Variant = s.get(&"weather_sim") if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _weather_state:97")
	return String((w as Object).get(&"weather_state")) if w is Object and is_instance_valid(w) else "clear"


## The player's Person in Belorgard's people: the one WS2's OPENING tied to the town (joined with the background's
## character name), so the tie and the deeds are about the same person.
func _player_person() -> int:
	var zzt := Time.get_ticks_usec()
	var d := _deeds()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _player_person:104")
	if d == null:
		return 0
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _player_person:106")
	var op := ValleyOpening.of(host).apply_slot(player_slot)
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _player_person:107")
	var pid := int(op.get("person", 0))
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _player_person:108")
	pid = pid if pid != 0 else d.join_slot(player_slot)
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _player_person:109")
	ValleyRegard.mark(_session(), player_slot, _store(), pid)      # cloud X rank: the grammar knows his rank and his home too
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _player_person:110")
	return pid


func _residents() -> ValleyResidents:
	var zzt := Time.get_ticks_usec()
	var ai: Variant = host.get(&"ai_director") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _residents:115")
	if ai == null or not is_instance_valid(ai):
		return null
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _residents:117")
	return (ai as Object).get(&"residents") as ValleyResidents


## Residents out and about (indoor and away ones cannot be walked up to).
func _candidates() -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _candidates:123")
	var hm := host.get_node_or_null(ValleyHamlet.NODE_NAME) as ValleyHamlet if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _candidates:124")
	if hm != null and hm.people != null:
		out.append_array(hm.people.talk_candidates())   # lane DG: the people of the player's place
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _candidates:126")
	var r := _residents()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _candidates:127")
	if r == null:
		return out
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _candidates:129")
	for a: ValleyResidents.Agent in r.agents:
		if a.phase != ValleyResidents.PH_AT and a.phase != ValleyResidents.PH_WALK:
			continue
		if a.summoned:
			continue                   # led by the watch, or out on business nobody is to see: not now
		# A keeper at their stall deals through the stall's card (WS5: buy, and the grain the granary needs).
		if a.activity == "stall_front" and a.phase == ValleyResidents.PH_AT:
			continue
		out.append({"key": a.key, "name": a.speaker, "pos": _stands_at(a), "role": String(a.person.get("role", "")),
			"age": a.age, "activity": a.activity})
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _candidates:139")
	return out


## Where he is to be spoken to: where his body stands. Ser Aldric in the yard is the encounters' duelist, and a bout moves
## him: measured to his post he could not be spoken to from beside him.
func _stands_at(a: ValleyResidents.Agent) -> Vector3:
	var zzt := Time.get_ticks_usec()
	if a.phase == ValleyResidents.PH_AT and bool(a.act.get("duelist", false)):      # (with or without a screen)
		var ce: Variant = host.get(&"combat_encounters") if host != null else null
		if ce is ValleyCombatEncounters and is_instance_valid(ce):
			var st := (ce as ValleyCombatEncounters).get_target_status("duelist_ser_aldric")
			if bool(st.get("present", false)) and st.get("pos", null) is Vector3:
				return st.pos
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _stands_at:151")
	return a.pos


func _person_for(cand: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	var d := _deeds()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _person_for:156")
	if d == null:
		return 0
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _person_for:158")
	var id := d.person_by_key(String(cand.key))
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _person_for:159")
	if id != 0:
		return id
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _person_for:161")
	return _add_generated(cand)


## A drawn resident with no row in valley_cast.json joins Belorgard's people under the name their bark caption
## shows. Deterministic per world seed and resident key (RealmRng), so the same baker has the same quirk every run.
func _add_generated(cand: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	var st: Object = _store()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _add_generated:168")
	var key := String(cand.key)
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _add_generated:169")
	var nm := String(cand.get("name", "")).strip_edges()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _add_generated:170")
	var r := _residents()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _add_generated:171")
	if st == null or nm == "" or (r != null and r.gate != null and not r.gate.is_real_name(nm)):
		return 0
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _add_generated:173")
	var seed := int(_session().get(&"world_seed")) if _session() != null else 1
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _add_generated:174")
	var eid := AiData.key_id(key)
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _add_generated:175")
	var words := nm.split(" ", false)
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _add_generated:176")
	var first := words[1] if words.size() >= 3 and words[0] in ["Watchman", "Goodwife"] else words[0]
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _add_generated:177")
	var traits: Array = []
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _add_generated:178")
	for i in 8:
		traits.append(RealmRng.draw_int_range(seed, eid, RealmRng.STREAM_GEN_TRAITS, i, 0, -40, 60))
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _add_generated:180")
	var q: String = GEN_QUIRKS[RealmRng.draw_int_range(seed, eid, RealmRng.STREAM_GEN_QUIRKS, 0, 0, 0, GEN_QUIRKS.size() - 1)]
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _add_generated:181")
	var role := String(GEN_ROLES.get(String(cand.get("role", "")), "role.laborer"))
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _add_generated:182")
	var age := String(cand.get("age", "adult"))
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _add_generated:183")
	var id: int = st.call(&"add_person", {"key": key, "name": nm, "first": first, "role": role, "traits": traits,
		"quirks": [q], "age_band": age, "sex": "x", "wealth": 20, "job": String(cand.get("role", "")),
		"home": st.get(&"venue"), "location": st.get(&"venue")})
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _add_generated:186")
	st.call(&"advance_ticks", 0)
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _add_generated:187")
	return id


## mount-b: Maud Harrow of Harrow's Stable (ValleyMounts draws and schedules her) as one of Belorgard's people: she
## joins on first talk with her own name, her trade and her whistle. Deterministic traits (RealmRng by her key).
func maud_person() -> int:
	var zzt := Time.get_ticks_usec()
	var d := _deeds()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd maud_person:194")
	var st: Object = _store()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd maud_person:195")
	if d == null or st == null:
		return 0
	zzt = LoadTrace.zz(zzt, "valley_talk.gd maud_person:197")
	var key := ValleyMounts.MASTER_KEY
	zzt = LoadTrace.zz(zzt, "valley_talk.gd maud_person:198")
	var id := d.person_by_key(key)
	zzt = LoadTrace.zz(zzt, "valley_talk.gd maud_person:199")
	if id != 0:
		return id
	zzt = LoadTrace.zz(zzt, "valley_talk.gd maud_person:201")
	var seed := int(_session().get(&"world_seed")) if _session() != null and _session().get(&"world_seed") != null else 1
	zzt = LoadTrace.zz(zzt, "valley_talk.gd maud_person:202")
	var eid := AiData.key_id(key)
	zzt = LoadTrace.zz(zzt, "valley_talk.gd maud_person:203")
	var traits: Array = []
	zzt = LoadTrace.zz(zzt, "valley_talk.gd maud_person:204")
	for i in 8:
		traits.append(RealmRng.draw_int_range(seed, eid, RealmRng.STREAM_GEN_TRAITS, i, 0, -20, 60))
	zzt = LoadTrace.zz(zzt, "valley_talk.gd maud_person:206")
	id = st.call(&"add_person", {"key": key, "name": ScreenWords.w("valley.talk.maud_harrow"), "first": ScreenWords.w("valley.mounts.maud"), "role": "role.herder",
		"traits": traits, "quirks": ["whistles"], "age_band": "adult", "sex": "f", "wealth": 40, "job": "stablemaster",
		"home": st.get(&"venue"), "location": st.get(&"venue")})
	zzt = LoadTrace.zz(zzt, "valley_talk.gd maud_person:209")
	st.call(&"advance_ticks", 0)
	zzt = LoadTrace.zz(zzt, "valley_talk.gd maud_person:210")
	return id


func _mounts() -> ValleyMounts:
	var zzt := Time.get_ticks_usec()
	return host.get_node_or_null("ValleyMounts") as ValleyMounts if host != null else null


func _is_maud(npc: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return npc != 0 and _resident_key(npc) == ValleyMounts.MASTER_KEY


## Maud's menu: her own topics (the horse, the road, her family, how a stranger earns Bramble, what she has heard,
## the trade), what folk say of the player, farewell. The town's generic charm / bribe / threaten are not hers.
func _maud_menu(menu: Array) -> Array:
	var zzt := Time.get_ticks_usec()
	var m := _mounts()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _maud_menu:225")
	var out: Array = m.master_topics() if m != null else []
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _maud_menu:226")
	for row: Dictionary in menu:
		if String(row.get("id", "")) in ["topic:your_deeds", "topic:why", "farewell"]:
			out.append(row)
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _maud_menu:229")
	return out


func _decorate(resp: Dictionary, opening: bool) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := ValleyOpening.of(host).enrich(player_slot, resp)
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _decorate:234")
	var npc := int(out.get("npc", 0))
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _decorate:235")
	if npc == 0 or bool(out.get("closed", false)):
		return out
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _decorate:237")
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
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _decorate:247")
	if opening and _resident_key(npc) == "marta_quillfeather":
		out = ValleyOrientation.marta_opens(host, out, _store())
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _decorate:249")
	if opening:
		_offer.erase(npc)
		_ask.erase(npc)
		_regard_opening(out, npc)
		_consequence_line(out, npc)
		if _is_giver(npc):
			var n := _hook_quest(npc)
			if not n.is_empty():
				_offer[npc] = n
				ValleyPleas.saw(_session(), player_slot, [n])
				_hook_lines(out, npc, n)
		else:
			_regard_ask(out, npc)
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _decorate:262")
	if _resident_key(npc) == "marta_quillfeather" and not String(out.get("outcome", "")).begins_with("room"):
		out["menu"] = FlagonRoom.with_row(out.get("menu", []))
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _decorate:264")
	if String(out.get("outcome", "")) == "room" and (out.get("menu", []) as Array).any(func(r: Dictionary) -> bool: return String(r["id"]) == FlagonRoom.TAKE):
		return out                # she has named her price and waits for yes or no: nothing else is on the table (cloud Z)
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _decorate:266")
	_giver_rows(out, npc, opening)
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _decorate:267")
	if _offer.has(npc):
		var menu: Array = (out.get("menu", []) as Array).duplicate()
		var at := menu.size()
		for i in menu.size():
			if String((menu[i] as Dictionary).get("id", "")) == "farewell" or String((menu[i] as Dictionary).get("id", "")).begins_with("attitude:"):
				at = i
				break
		menu.insert(at, {"id": "hook:accept", "label": ScreenWords.w(ACCEPT_LABEL)})
		out["menu"] = menu
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _decorate:276")
	if _ask.has(npc):
		out["menu"] = _ask_rows(out.get("menu", []), npc)
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _decorate:278")
	out = _weather_row(out)                       # cloud WE: a plain question about the weather
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _decorate:279")
	out = SiteLoot.talk_decorate(self, out, npc)  # cloud DB loot: a keepsake's owner asks for it back
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _decorate:280")
	out = ValleyStories.talk_decorate(self, out, npc, opening)  # cloud MQ: what the town says of a great line that has ended; "Anyone need a hand?" at the innkeeper
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _decorate:281")
	out = ValleyPleas.talk_decorate(self, out, npc, opening)  # cloud MQ: how a notice he left was ended by others (said once: the road, which is spoken of every day, waits)
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _decorate:282")
	out = ValleyOnward.talk_decorate(self, out, npc, opening)  # cloud Y: what the town says of a thread on the road
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _decorate:283")
	out = ValleyVillains.talk_decorate(self, out, npc, opening)  # cloud Y: how the player answered a villain's messenger
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _decorate:284")
	out = ValleyMemory.talk_decorate(self, out, npc, opening)  # cloud Y: word carried from the dark place, and what is said of it
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _decorate:285")
	out = ValleyHorseDealings.of(host).decorate_talk(host, player_slot, _resident_key(npc), npc, out, opening)  # cloud WE: a horse and whose she is
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _decorate:286")
	out = ValleyHuntingLaw.of(host).decorate_talk(host, player_slot, _resident_key(npc), out)  # cloud WE: the clerk writes a licence
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _decorate:287")
	out = ValleyRumours.talk_decorate(self, out, npc)  # cloud U part 4: a trader sells the valley's map and a book
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _decorate:288")
	out = ValleyErrandTalk.decorate(self, out, npc, opening)  # cloud MQ: a resident's errand, its two ways, what came of it
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _decorate:289")
	out = ValleyMatters.talk_decorate(self, out, npc, opening)  # cloud MQ: the town's quarrel, the paper for names, a week later
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _decorate:290")
	out = ValleyMagicLife.talk_decorate(self, out, npc)  # cloud SK: the one who teaches the schools of magic
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _decorate:291")
	out = ValleyTeachers.talk_decorate(self, out, npc)  # cloud SK: "Would you show me how ...?"
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _decorate:292")
	out = ValleyWaysDown.talk_decorate(self, out, npc, opening)  # cloud PR: old places under the hills, asked about and told of
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _decorate:293")
	out = ValleyFamily.of(host).decorate_talk(self, out, npc, opening)  # lane N family: the Court row, the household, remembrance
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _decorate:294")
	out = ValleyFriends.talk_decorate(self, out, npc)  # cloud X friends: "Will you come along with me?"
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _decorate:295")
	out = _hamlet_talk(out, npc, opening)  # lane DG: the people of the player's place
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _decorate:296")
	if opening:
		_shut_in_line(out, npc)            # lane DG: walled in with no door, that is what they speak of
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _decorate:298")
	out = ValleyLivesLife.talk_decorate(self, out, npc, opening)  # cloud X lives: the dead, the new born, the heir's first word
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _decorate:299")
	var tl := _town_life()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _decorate:300")
	if tl != null:
		for h: Object in (tl.get(&"handlers") as Dictionary).values():      # cloud PR: who gives one that serves his day's work; cloud CT: a word owed
			if h.has_method(&"decorate_talk"):
				out = h.call(&"decorate_talk", tl, host, out, _resident_key(npc)) as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _decorate:304")
	out = ValleyUpbringing.talk_decorate(self, out, npc)  # cloud WE: the trade they grew up in, and an hour's lesson
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _decorate:305")
	out = ValleyNeeds.of(host).decorate_talk(self, out, npc)  # lane N (QA audit 2): Matron Edyth dresses the hurt from her talk
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _decorate:306")
	return ThemeLife.decorate_talk(_session(), player_slot, _resident_key(npc), out)  # B5: only what the theme words, and its own questions


# ------------------------------------------------------------------ cloud X rank (ValleyRegard, docs/cloud/x/rank.md)

func _kind_of_speaker(npc: int) -> String:
	var zzt := Time.get_ticks_usec()
	var st := _store()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _kind_of_speaker:313")
	var x: Dictionary = (st.get(&"extra") as Dictionary).get(npc, {})
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _kind_of_speaker:314")
	return ValleyRegard.kind_of(String(st.call(&"token", int((st.get(&"persons") as Dictionary)[npc].role))), String(x.get("age_band", "adult")))


## What `npc` thinks of this slot's player, -100 to 100.
func _opinion_of(npc: int) -> int:
	var zzt := Time.get_ticks_usec()
	return int(_store().call(&"opinion", npc, _player_person())) / 10


## The greeting said to who the player is, in place of the grammar's: by his regard, the speaker and what they think of
## him. A stranger, somebody's own family, an open enemy and a guard who has come to take him are greeted as before.
func _regard_opening(resp: Dictionary, npc: int) -> void:
	var zzt := Time.get_ticks_usec()
	var lines: Array = resp.get("lines", [])
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _regard_opening:326")
	var at := -1
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _regard_opening:327")
	for i in lines.size():
		if String((lines[i] as Dictionary).get("kind", "")) == "greet":
			at = i
			break
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _regard_opening:331")
	var op := _opinion_of(npc)
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _regard_opening:332")
	if at < 0 or op <= -70 or _is_family(npc):
		return
	# Who took up a life of this town hears his own name from each of them once (KnownHere: a lord as a lord, a beggar as
	# one); after that, and for a ruler or a man in disgrace at once, the words go by his regard.
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _regard_opening:336")
	if bool((lines[at] as Dictionary).get("by_name", false)):
		var rg := ValleyRegard.of(_session(), player_slot)
		if not (rg in ["ruler", "fallen", "wanted", ValleyRegard.NOBODY]):
			(lines[at] as Dictionary)["regard"] = rg
			return
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _regard_opening:341")
	var said := ValleyRegard.opening(_session(), player_slot, npc, _kind_of_speaker(npc), op, LineMemory.moment_of(host))
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _regard_opening:342")
	if said.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _regard_opening:344")
	var l: Dictionary = (lines[at] as Dictionary).duplicate()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _regard_opening:345")
	l["text"] = String(said["text"])
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _regard_opening:346")
	l["regard"] = String(said["regard"])
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _regard_opening:347")
	l["news"] = String(said["news"])
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _regard_opening:348")
	l.erase("feel")
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _regard_opening:349")
	lines[at] = l
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _regard_opening:350")
	resp["lines"] = lines


func _is_family(npc: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return (int(_store().call(&"bonds", npc, _player_person())) & (E.B_SPOUSE | E.B_KIN | E.B_LOVER)) != 0


## One thing this person would not ask of a stranger (ValleyRegard.ask_for): the board's work, a motion for the council,
## a word for one that lies there, a shift for the watch. Nothing in the journey's first hour, and nothing beside a hook
## the speaker already has.
func _regard_ask(resp: Dictionary, npc: int) -> void:
	var zzt := Time.get_ticks_usec()
	var fh := host.get_node_or_null(ValleyFirstHour.NODE_NAME) as ValleyFirstHour
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _regard_ask:362")
	if fh != null and fh.played_min() < int(ValleyFirstHour.rules().get("first_hour_min", 60)):
		return
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _regard_ask:364")
	var lines: Array = resp.get("lines", [])
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _regard_ask:365")
	if _is_family(npc) or lines.any(func(l: Dictionary) -> bool: return String(l.get("kind", "")) in ["hook", "arrest"]):
		return
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _regard_ask:367")
	var n := _hook_quest(npc)
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _regard_ask:368")
	var a := ValleyRegard.ask_for(_session(), player_slot, npc, _kind_of_speaker(npc), _opinion_of(npc), not n.is_empty())
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _regard_ask:369")
	if a.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _regard_ask:371")
	ValleyRankVerbs.of(_session()).note_ask(player_slot, npc)
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _regard_ask:372")
	_ask[npc] = a
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _regard_ask:373")
	lines.append({"who": npc, "text": String(a["text"]), "kind": "hook"})
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _regard_ask:374")
	resp["lines"] = lines
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _regard_ask:375")
	if String(a["kind"]) == "board":
		_offer[npc] = n
		_hook_lines(resp, npc, n)


## The menu with the answers to what they asked, where a giver's "I'll take it on" stands.
func _ask_rows(menu: Array, npc: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var cfg := ValleyRegard.ask_cfg(String((_ask[npc] as Dictionary)["kind"]))
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _ask_rows:383")
	var out: Array = menu.duplicate()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _ask_rows:384")
	var at := out.size()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _ask_rows:385")
	for i in out.size():
		var id := String((out[i] as Dictionary).get("id", ""))
		if id == "farewell" or id.begins_with("attitude:"):
			at = i
			break
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _ask_rows:390")
	if not _offer.has(npc):
		out.insert(at, {"id": "regard:yes", "label": String(cfg.get("yes", "Yes."))})
		at += 1
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _ask_rows:393")
	out.insert(at, {"id": "regard:no", "label": String(cfg.get("no", "No."))})
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _ask_rows:394")
	return out


## His answer. Yes does what the hall's card or the journal would (a motion put, a councillor spoken to, a shift
## promised); no costs some of the asker's good opinion, which greets him next time (sour).
func _regard_choice(choice: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var npc := talking
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _regard_choice:401")
	var a: Dictionary = _ask.get(npc, {})
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _regard_choice:402")
	if a.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _regard_choice:404")
	_ask.erase(npc)
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _regard_choice:405")
	_offer.erase(npc)
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _regard_choice:406")
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _regard_choice:407")
	var rv := ValleyRankVerbs.of(s)
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _regard_choice:408")
	var kind := String(a["kind"])
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _regard_choice:409")
	var yes := choice == "regard:yes"
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _regard_choice:410")
	var lines: Array = []
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _regard_choice:411")
	var res: Dictionary = {"ok": not yes}
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _regard_choice:412")
	var note := ""
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _regard_choice:413")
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
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _regard_choice:426")
	var good := yes and bool(res.get("ok", false))
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _regard_choice:427")
	if good or not yes:
		rv.opinion_moves(player_slot, npc, int(ValleyRegard.rule("yes_opinion_pm" if good else "no_opinion_pm", 0)))
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _regard_choice:429")
	lines.append({"who": npc, "text": ValleyRegard.ask_say(s, player_slot, npc, kind, "done" if good else "refused"), "kind": "request"})
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _regard_choice:430")
	var hud: Variant = host.get(&"hud")
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _regard_choice:431")
	if yes and note != "" and hud != null and is_instance_valid(hud):
		hud.call(&"show_toast", note)
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _regard_choice:433")
	var svc := _service()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _regard_choice:434")
	var pid := _player_person()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _regard_choice:435")
	var c2: Dictionary = Ctx.build(_store(), npc, pid, svc.call(&"memory", pid), svc.call(&"overrides_for", pid))
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _regard_choice:436")
	var sess: Dictionary = (svc.get(&"sessions") as Dictionary).get("%d:%d" % [pid, npc], {})
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _regard_choice:437")
	return {"npc": npc, "player": pid, "speaker": _giver_name(npc), "lines": lines, "menu": svc.call(&"_menu", pid, npc, c2, sess), "closed": false,
		"outcome": "asked:%s:%s" % [kind, "yes" if good else "no"], "accept": res}


## Cloud M part 4 (docs/cloud/m/DEEDS.md): the town talks about what the player's newest deed here did, with
## today's Chronicle numbers (the price of grain, days of bread, who has heard). "You" when the speaker holds a
## memory of the deed, else the town's talk. One line per conversation, on opening.
func _consequence_line(resp: Dictionary, npc: int) -> void:
	var zzt := Time.get_ticks_usec()
	var d := _deeds()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _consequence_line:446")
	if d == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _consequence_line:448")
	var s: ValleySession = _session()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _consequence_line:449")
	var knows := ValleyDeedConsequences.knows_newest(s, player_slot, npc)
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _consequence_line:450")
	var t := ThemeLife.mention(s, player_slot, _resident_key(npc))     # B5: what you did for the theme's own people
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _consequence_line:451")
	if t == "":
		t = ValleyDeedConsequences.talk_line(s, player_slot, knows)
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _consequence_line:453")
	if t == "":
		t = OldDeeds.tale(s.chronicle, s.active_settlement_id, player_slot, npc)   # cloud PR: a deed of years ago is a tale now
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _consequence_line:455")
	if t == "":
		return
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _consequence_line:457")
	var lines: Array = resp.get("lines", [])
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _consequence_line:458")
	lines.append({"who": npc, "text": t, "kind": "deed_consequence"})
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _consequence_line:459")
	resp["lines"] = lines


## Work one person gives (giver_work.json): word the player carries to `npc` is told as the talk opens and answered; the
## giver of a job in hand asks after it, and takes it when it is done.
func _giver_rows(resp: Dictionary, npc: int, opening: bool) -> void:
	var zzt := Time.get_ticks_usec()
	var book := _book()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _giver_rows:466")
	var key := _resident_key(npc)
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _giver_rows:467")
	if book == null or key == "":
		return
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _giver_rows:469")
	var lines: Array = resp.get("lines", [])
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _giver_rows:470")
	if opening:
		for t: String in book.tell(player_slot, key):
			lines.append({"who": npc, "text": t, "kind": "request"})
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _giver_rows:473")
	var r := book.in_hand(player_slot, key)
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _giver_rows:474")
	if not r.is_empty():
		if book.goal_met(player_slot, String(r["id"])):
			var menu: Array = (resp.get("menu", []) as Array).duplicate()
			menu.push_front({"id": "hook:turn_in", "label": ValleyErrands.giver_word("turn_in").replace("{title}", String(r["title"]))})
			resp["menu"] = menu
		elif opening:
			lines.append({"who": npc, "text": ValleyErrands.giver_word("reminder").replace("{objective}", String(r["objective"])), "kind": "request"})
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _giver_rows:481")
	resp["lines"] = lines


func _speaker_rig(npc: int) -> VoxelRig:
	var zzt := Time.get_ticks_usec()
	if _is_maud(npc) and _mounts() != null:
		return _mounts().master_rig as VoxelRig
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _speaker_rig:487")
	var r := _residents()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _speaker_rig:488")
	var a := r.agent(_resident_key(npc)) if r != null else null
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _speaker_rig:489")
	return a.rig as VoxelRig if a != null and a.rig != null and is_instance_valid(a.rig) else null


func _is_giver(npc: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var st := _store()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _is_giver:494")
	var key := String((st.get(&"extra") as Dictionary).get(npc, {}).get("key", ""))
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _is_giver:495")
	if AwayTown.post_of(key) in GIVER_KEYS or _book() != null and _book().is_giver(key):
		return true
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _is_giver:497")
	var svc := _service()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _is_giver:498")
	return svc != null and not (svc.call(&"_wanted_situation", npc) as Dictionary).is_empty()


func _giver_name(npc: int) -> String:
	var zzt := Time.get_ticks_usec()
	return String(_store().call(&"display_name", npc))


func _book() -> ValleyErrands:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _book:507")
	return (s.get(&"quest_board") as ValleyQuestBoard).errand_book() if s != null and s.get(&"quest_board") != null else null


## What they ask for: first the work they alone give; else, unless they give nothing else, the first on the board.
func _hook_quest(npc: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _hook_quest:513")
	if s == null or s.get(&"quest_board") == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _hook_quest:515")
	var key := _resident_key(npc)
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _hook_quest:516")
	if _book().is_giver(key):
		var own := (s.get(&"quest_board") as ValleyQuestBoard).own_work(player_slot, key)
		if not own.is_empty() or _book().only_own(key) or not _book().in_hand(player_slot, key).is_empty():
			return own
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _hook_quest:520")
	return (s.get(&"quest_board") as ValleyQuestBoard).hook_quest(player_slot, 0, _giver_name(npc))


## The giver's request hook (the grammar's `request.hook`, in their voice) and the work itself, by its board title
## and clock. One hook line per conversation, as DialogueService allows.
func _hook_lines(resp: Dictionary, npc: int, n: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var lines: Array = resp.get("lines", [])
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _hook_lines:527")
	var has_hook := false
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _hook_lines:528")
	for l: Dictionary in lines:
		has_hook = has_hook or String(l.get("kind", "")) == "hook"
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _hook_lines:530")
	var svc := _service()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _hook_lines:531")
	var pid := _player_person()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _hook_lines:532")
	if not has_hook:
		var c: Dictionary = Ctx.build(_store(), npc, pid, svc.call(&"memory", pid), svc.call(&"overrides_for", pid))
		c.listener.address = svc.call(&"_address", c, npc)
		var t: String = svc.get(&"grammar").call(&"realise", "request.hook", c, svc.call(&"_seed", npc, "hook", 0), {"quirk_tics": false, "memory": svc.call(&"memory", pid)})
		if t.strip_edges() != "":
			lines.append({"who": npc, "text": t, "kind": "hook"})
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _hook_lines:538")
	if n.has("ask"):              # their own work, in their own words, not a notice's
		lines.append({"who": npc, "text": "%s (%s.)" % [n["ask"], n["clock"]], "kind": "request"})
		resp["lines"] = lines
		return
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _hook_lines:542")
	var where := String(n.get("settlement_name", ""))
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _hook_lines:543")
	var days := int(n.get("days_remaining", 0))
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _hook_lines:544")
	var cb: Dictionary = Ctx.build(_store(), npc, pid, svc.call(&"memory", pid), svc.call(&"overrides_for", pid))
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _hook_lines:545")
	cb["board"] = {"title": String(n.title), "where": (" in " + where) if where != "" and not bool(n.get("local", false)) else "",
		"left": "" if String(n.get("clock", "")) == "" else (ScreenWords.w("valley.talk.less_than_a_day_left") if days <= 0 else (ScreenWords.w("valley.talk.a_day_left") if days == 1 else ScreenWords.w("valley.talk.days_left", {"days": VoiceWords.count(days, "day")})))}
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _hook_lines:547")
	var work := String(svc.get(&"grammar").call(&"realise", "request.board", cb, svc.call(&"_seed", npc, "board", 0), {"transforms": false, "memory": svc.call(&"memory", pid)}))
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _hook_lines:548")
	if String(n.get("way_words", "")) != "":
		work += " " + String(n["way_words"])      # how it is done from here today (QuestWays)
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _hook_lines:550")
	lines.append({"who": npc, "text": work, "kind": "request"})
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _hook_lines:551")
	resp["lines"] = lines


## mount-b: one of Maud's topics. "heard" adds what the town is saying (the service's own rumours); "trade" closes
## the talk and opens the stable's card at the rail.
func _maud_choice(choice: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var npc := talking
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _maud_choice:558")
	var m := _mounts()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _maud_choice:559")
	var svc := _service()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _maud_choice:560")
	var pid := _player_person()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _maud_choice:561")
	if m == null or svc == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _maud_choice:563")
	var topic := choice.trim_prefix("maud:")
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _maud_choice:564")
	var ans := m.master_answer(player_slot, topic)
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _maud_choice:565")
	var lines: Array = []
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _maud_choice:566")
	for t: String in ans.get("lines", []):
		if t != "":
			lines.append({"who": npc, "text": t, "kind": "maud"})
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _maud_choice:569")
	if topic == "heard":
		var rr: Dictionary = svc.call(&"choose", pid, npc, "topic:rumours")
		for l: Dictionary in rr.get("lines", []):
			if int(l.get("who", 0)) == npc and String(l.get("kind", "")) != "tic":
				lines.append(l)
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _maud_choice:574")
	if bool(ans.get("trade", false)):
		var slot := player_slot
		call_deferred(&"_maud_trade", slot)
		return {"npc": npc, "player": pid, "speaker": _giver_name(npc), "lines": lines, "menu": [], "closed": true,
			"outcome": "trade"}
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _maud_choice:579")
	var c: Dictionary = Ctx.build(_store(), npc, pid, svc.call(&"memory", pid), svc.call(&"overrides_for", pid))
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _maud_choice:580")
	var sess: Dictionary = (svc.get(&"sessions") as Dictionary).get("%d:%d" % [pid, npc], {})
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _maud_choice:581")
	var menu: Array = svc.call(&"_menu", pid, npc, c, sess)
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _maud_choice:582")
	return {"npc": npc, "player": pid, "speaker": _giver_name(npc), "lines": lines, "menu": menu, "closed": false,
		"outcome": "earned" if bool(ans.get("earned", false)) else ""}


## Cloud WE: "What will the weather do?" stands beside small talk; whoever is asked says what truly comes, and roughly
## when (WeWeatherLife.answer). The old say it with a knee.
func _weather_row(resp: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return WeWeatherLife.talk_row(host, resp)


func _weather_choice() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var r := _residents()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _weather_choice:594")
	var a := r.agent(_resident_key(talking)) if r != null else null
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _weather_choice:595")
	return WeWeatherLife.talk_choice(self, host, a != null and a.age == WeWeatherLife.ELDER)


func _maud_trade(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	close()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _maud_trade:600")
	var m := _mounts()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _maud_trade:601")
	if m != null:
		m.open_stable_card(slot)


## The guard who has come for him, spoken to before his card opened: the answer goes the card's way (law, bounty, cell), and
## the fine he names is the charge sheet's.
func _arrest_answer(choice: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var d := _deeds()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _arrest_answer:609")
	var dp: ValleyDeedsPresenter = host.get(&"deeds_presenter") as ValleyDeedsPresenter if host != null and &"deeds_presenter" in host else null
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _arrest_answer:610")
	if d == null or dp == null or int(d.arrest_goal(player_slot).get("guard", 0)) != talking:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _arrest_answer:612")
	var npc := talking
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _arrest_answer:613")
	var r := dp.arrest_act(choice)
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _arrest_answer:614")
	if not bool(r.get("ok", false)):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _arrest_answer:616")
	var lines: Array = (r["lines"] as Array).map(func(t: String) -> Dictionary: return {"who": npc, "text": t, "kind": "threat"})
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _arrest_answer:617")
	return {"npc": npc, "player": _player_person(), "speaker": _giver_name(npc), "lines": lines, "menu": r["menu"], "closed": String(r["outcome"]) != "", "outcome": String(r["outcome"])}


func _town_life() -> Object:
	var zzt := Time.get_ticks_usec()
	var vl := ValleyLife.of(host)
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _town_life:622")
	return vl.provider("townlife") if vl != null else null


## A row a part of town life put into the talk ("<part>:...": TownDuty, TownPenance): the answer, and the talk stays open.
func _part_choice(choice: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var npc := talking
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _part_choice:628")
	var tl := _town_life()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _part_choice:629")
	if tl == null or npc == 0:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _part_choice:631")
	var a: Array = (tl.get(&"handlers") as Dictionary)[choice.get_slice(":", 0)].answer(tl, host, choice)
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _part_choice:632")
	var lines: Array = []
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _part_choice:633")
	for t: String in a[0]:
		lines.append({"who": npc, "text": t, "kind": choice.get_slice(":", 0)})
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _part_choice:635")
	var pid := _player_person()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _part_choice:636")
	var svc := _service()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _part_choice:637")
	var c: Dictionary = Ctx.build(_store(), npc, pid, svc.call(&"memory", pid), svc.call(&"overrides_for", pid))
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _part_choice:638")
	var sess: Dictionary = (svc.get(&"sessions") as Dictionary).get("%d:%d" % [pid, npc], {})
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _part_choice:639")
	return {"npc": npc, "player": pid, "speaker": _giver_name(npc), "lines": lines, "menu": svc.call(&"_menu", pid, npc, c, sess), "closed": false, "outcome": String(a[1])}


func _scene_choice(choice: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if choice.begins_with("arrest:"):
		return _arrest_answer(choice.trim_prefix("arrest:"))
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _scene_choice:645")
	if choice.begins_with(TownDuty.PREFIX) or choice.begins_with(TownPenance.PREFIX): return _part_choice(choice)  # cloud PR: the day's work of one who serves; cloud CT: a word owed
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _scene_choice:646")
	if choice.begins_with(ThemeLife.TALK_PREFIX):       # B5: a question the active theme wrote for this person
		return {"npc": talking, "player": _player_person(), "speaker": _giver_name(talking), "closed": false, "outcome": "",
			"lines": ThemeLife.answer(_session(), player_slot, _resident_key(talking), choice, talking), "menu": last_response.get("menu", [])}
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _scene_choice:649")
	if choice == "topic:rumours" or choice.begins_with("rumours:"): return ValleyRumours.talk_choice(self, choice)  # cloud U part 4: tellers and a trader's map
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _scene_choice:650")
	if choice == WeWeatherLife.ASK_ID: return _weather_choice()  # cloud WE
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _scene_choice:651")
	if choice.begins_with("family:"): return ValleyFamily.of(host).talk_choice(self, choice)  # lane N family: courting rows
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _scene_choice:652")
	if choice.begins_with("tutor:"): return ValleyMagicLife.talk_choice(self, choice)  # cloud SK: a lesson in magic
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _scene_choice:653")
	if choice.begins_with(ValleyTeachers.ASK): return ValleyTeachers.talk_choice(self, choice)  # cloud SK: a lesson in a skill
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _scene_choice:654")
	if choice.begins_with(ValleyFriends.MENU): return ValleyFriends.talk_choice(self, choice)  # cloud X friends: asked along
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _scene_choice:655")
	if choice.begins_with(ValleyUpbringing.PREFIX): return ValleyUpbringing.talk_choice(self, choice)  # cloud WE
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _scene_choice:656")
	if choice.begins_with("needs:"): return ValleyNeeds.of(host).talk_choice(self, choice)  # lane N (QA audit 2): the healer's rows
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _scene_choice:657")
	if choice.begins_with(ValleyErrandTalk.PREFIX): return ValleyErrandTalk.choose(self, choice)  # cloud MQ: a resident's errand
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _scene_choice:658")
	if choice.begins_with(ValleyMatters.PREFIX): return ValleyMatters.talk_choice(self, choice)  # cloud MQ: the town's quarrel
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _scene_choice:659")
	if choice == ValleyWaysDown.ASK: return ValleyWaysDown.talk_choice(self, choice)  # cloud PR: one way down from each person
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _scene_choice:660")
	if choice == "stories:ask": return ValleyStories.talk_choice(self, choice)  # cloud MQ: asking for work ends the first hour's quiet
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _scene_choice:661")
	if choice == ValleyMemory.GIVE: return ValleyMemory.talk_choice(self, choice)  # cloud Y: the word carried in is given
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _scene_choice:662")
	if choice.begins_with("hamlet:"): return _hamlet_answer(choice)  # lane DG: why they came, how they live
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _scene_choice:663")
	if choice.begins_with(SiteLoot.MENU_PREFIX): return SiteLoot.talk_choice(self, choice)  # cloud DB loot: a keepsake goes home
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _scene_choice:664")
	if choice == "hunt:licence": return _we_answer(String(ValleyHuntingLaw.of(host).buy_licence(host, player_slot).get("line", "")), "licence")  # cloud WE
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _scene_choice:665")
	if choice.begins_with("horse:"): return _horse_choice(choice)  # cloud WE
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _scene_choice:666")
	if choice.begins_with("maud:") and _is_maud(talking):
		return _maud_choice(choice)
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _scene_choice:668")
	if choice.begins_with(FlagonRoom.ASK) and _resident_key(talking) == "marta_quillfeather":
		return _room_choice(choice)
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _scene_choice:670")
	if choice.begins_with("regard:"): return _regard_choice(choice)  # cloud X rank: his answer to what they asked
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _scene_choice:671")
	if choice == "hook:turn_in":
		return _turn_in(talking)
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _scene_choice:673")
	if choice != "hook:accept":
		return {}
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _scene_choice:675")
	var npc := talking
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _scene_choice:676")
	if _ask.has(npc):
		_ask.erase(npc)
		ValleyRankVerbs.of(_session()).opinion_moves(player_slot, npc, int(ValleyRegard.rule("yes_opinion_pm", 0)))
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _scene_choice:679")
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _scene_choice:680")
	var svc := _service()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _scene_choice:681")
	var pid := _player_person()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _scene_choice:682")
	var lines: Array = []
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _scene_choice:683")
	var res: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _scene_choice:684")
	if s != null and (_offer.get(npc, {}) as Dictionary).has("ask"):          # the work they alone give
		res = (s.get(&"quest_board") as ValleyQuestBoard).accept(player_slot, String(_offer[npc]["quest_id"]))
		res["title"] = _offer[npc]["title"]
		res["clock"] = _offer[npc]["clock"]
	elif s != null:
		res = (s.get(&"quest_board") as ValleyQuestBoard).accept_from_hook(player_slot, 0, _giver_name(npc))
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _scene_choice:690")
	var hud: Variant = host.get(&"hud")
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _scene_choice:691")
	if bool(res.get("ok", false)):
		_offer.erase(npc)
		var clock := String(res.get("clock", ""))
		lines.append({"who": npc, "text": ScreenWords.w("valley.talk.then_its_yours_mind_the_clock", {"clock": (clock.left(1).to_upper() + clock.substr(1)).trim_suffix(".")}) if clock != "" else ScreenWords.w("valley.talk.then_its_yours"), "kind": "request"})
		if hud != null and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
			hud.call(&"show_toast", ScreenWords.w("valley.talk.written_in_your_journal", {"title": String(res.get("title", ""))}))
	else:
		_offer.erase(npc)
		lines.append({"who": npc, "text": ScreenWords.w("valley.talk.ah_someones_already_seen_to_it"), "kind": "request"})
	# The rest of the conversation stays open: the speaker's topics, without the offer.
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _scene_choice:701")
	var c: Dictionary = Ctx.build(_store(), npc, pid, svc.call(&"memory", pid), svc.call(&"overrides_for", pid))
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _scene_choice:702")
	var sess: Dictionary = (svc.get(&"sessions") as Dictionary).get("%d:%d" % [pid, npc], {})
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _scene_choice:703")
	var menu: Array = svc.call(&"_menu", pid, npc, c, sess)
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _scene_choice:704")
	return {"npc": npc, "player": pid, "speaker": _giver_name(npc), "lines": lines, "menu": menu, "closed": false,
		"outcome": "accepted" if bool(res.get("ok", false)) else "", "accept": res}


## Lane DG: the people of the player's place say whose place it is, and what brought them there.
func _hamlet_talk(resp: Dictionary, npc: int, opening: bool) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var hm := host.get_node_or_null(ValleyHamlet.NODE_NAME) as ValleyHamlet if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _hamlet_talk:711")
	return hm.people.decorate_talk(self, resp, npc, opening) if hm != null and hm.people != null else resp


## Lane DG: somebody walled in on all sides says so (HandBars.shut_in; words of data/progression/works.json).
func _shut_in_line(resp: Dictionary, npc: int) -> void:
	var zzt := Time.get_ticks_usec()
	var key := _resident_key(npc)
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _shut_in_line:717")
	for c: Dictionary in _candidates():
		if String(c.key) == key and HandBars.shut_in(Vector2((c.pos as Vector3).x, (c.pos as Vector3).z)):
			var lines: Array = (resp.get("lines", []) as Array).duplicate()
			lines.append({"who": npc, "text": ValleyWorks.shut_line("shut_talk", npc & 0xFFFF), "kind": "hamlet"})
			resp["lines"] = lines
			return


func _hamlet_answer(choice: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var hm := host.get_node_or_null(ValleyHamlet.NODE_NAME) as ValleyHamlet
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _hamlet_answer:727")
	var pid := _player_person()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _hamlet_answer:728")
	var svc := _service()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _hamlet_answer:729")
	var c: Dictionary = Ctx.build(_store(), talking, pid, svc.call(&"memory", pid), svc.call(&"overrides_for", pid))
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _hamlet_answer:730")
	var sess: Dictionary = (svc.get(&"sessions") as Dictionary).get("%d:%d" % [pid, talking], {})
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _hamlet_answer:731")
	return {"npc": talking, "player": pid, "speaker": _giver_name(talking), "closed": false, "outcome": "",
		"lines": [{"who": talking, "text": hm.people.answer(_resident_key(talking), choice) if hm != null else "", "kind": "hamlet"}],
		"menu": svc.call(&"_menu", pid, talking, c, sess)}
## The giver takes the finished work: their words, the pay into the one purse, the journal's entry closed.
func _turn_in(npc: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var r := _book().in_hand(player_slot, _resident_key(npc))
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _turn_in:737")
	var res: Dictionary = (_session().get(&"quest_board") as ValleyQuestBoard).turn_in(player_slot, ValleyErrands.quest_id_of(String(r.get("id", "")))) if not r.is_empty() else {}
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _turn_in:738")
	var lines: Array = []
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _turn_in:739")
	if bool(res.get("ok", false)):
		lines.append({"who": npc, "text": String(res["line"]), "kind": "request"})
		var hud: Variant = host.get(&"hud")
		if hud != null and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
			hud.call(&"show_toast", "%s: %s" % [String(r["title"]), ValleyErrands.giver_word("paid").replace("{pay}", str(int(res["pay"])))])
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _turn_in:744")
	var svc := _service()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _turn_in:745")
	var pid := _player_person()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _turn_in:746")
	var c: Dictionary = Ctx.build(_store(), npc, pid, svc.call(&"memory", pid), svc.call(&"overrides_for", pid))
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _turn_in:747")
	var sess: Dictionary = (svc.get(&"sessions") as Dictionary).get("%d:%d" % [pid, npc], {})
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _turn_in:748")
	return {"npc": npc, "player": pid, "speaker": _giver_name(npc), "lines": lines, "menu": svc.call(&"_menu", pid, npc, c, sess), "closed": false,
		"outcome": "turned_in" if bool(res.get("ok", false)) else "", "turn_in": res}


## Cloud WE: a horse row (whose horse the player has, or who heard of his own): the answer, and the talk goes on.
func _horse_choice(choice: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return _we_answer(String(ValleyHorseDealings.of(host).talk_answer(host, player_slot, _resident_key(talking), talking, choice).get("line", "")), "horse")


func _we_answer(line: String, kind: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var npc := talking
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _we_answer:759")
	var svc := _service()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _we_answer:760")
	var pid := _player_person()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _we_answer:761")
	var c: Dictionary = Ctx.build(_store(), npc, pid, svc.call(&"memory", pid), svc.call(&"overrides_for", pid))
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _we_answer:762")
	var sess: Dictionary = (svc.get(&"sessions") as Dictionary).get("%d:%d" % [pid, npc], {})
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _we_answer:763")
	return {"npc": npc, "player": pid, "speaker": _giver_name(npc), "lines": [{"who": npc, "text": line, "kind": kind}],
		"menu": svc.call(&"_menu", pid, npc, c, sess), "closed": false, "outcome": kind}


## Marta's room, asked for in the village: her price and hour, then the night itself.
func _room_choice(choice: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _room_choice:770")
	var pid := _player_person()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _room_choice:771")
	var svc := _service()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _room_choice:772")
	var c: Dictionary = Ctx.build(_store(), talking, pid, svc.call(&"memory", pid), svc.call(&"overrides_for", pid))
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _room_choice:773")
	var sess: Dictionary = (svc.get(&"sessions") as Dictionary).get("%d:%d" % [pid, talking], {})
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _room_choice:774")
	var resp := {"npc": talking, "player": pid, "speaker": _giver_name(talking), "lines": [], "menu": [], "closed": true, "outcome": "room"}
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _room_choice:775")
	if choice == FlagonRoom.TAKE:
		(func() -> void:
			close()
			host.call(&"action_rest_tavern")).call_deferred()
		return resp
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _room_choice:780")
	var sf: ValleySurfaces = s.get(&"surfaces")
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _room_choice:781")
	var now := ValleyOrientation.visible_minute(host)
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _room_choice:782")
	var out := FlagonRoom.answer(resp, choice, svc.call(&"_menu", pid, talking, c, sess), sf.room_rate(FlagonRoom.INN_ID, player_slot), sf.coin_of(player_slot),
		FlagonRoom.wake_at(now), FlagonRoom.refusal(s, player_slot, now), ValleyRegard.room_words(s, player_slot, "room_said"))
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _room_choice:784")
	out["outcome"] = "room"
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _room_choice:785")
	return out


func _modal_changed(_open: bool) -> void:
	var zzt := Time.get_ticks_usec()
	if host != null and is_instance_valid(host) and host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


## The interact key's hook in LivingValley.action_context_interact: the player's position and facing.
func interact_from_player() -> bool:
	var zzt := Time.get_ticks_usec()
	var pa: Variant = host.get(&"player_actor")
	zzt = LoadTrace.zz(zzt, "valley_talk.gd interact_from_player:796")
	if pa == null or not is_instance_valid(pa):
		return false
	zzt = LoadTrace.zz(zzt, "valley_talk.gd interact_from_player:798")
	var p: Node3D = pa
	zzt = LoadTrace.zz(zzt, "valley_talk.gd interact_from_player:799")
	var yaw := float(p.get(&"face_yaw"))
	zzt = LoadTrace.zz(zzt, "valley_talk.gd interact_from_player:800")
	return try_interact(p.global_position, Vector3(sin(yaw), 0.0, cos(yaw)))


# ------------------------------------------------------------------ the portrait (TalkLens)

func _sun() -> DirectionalLight3D:
	var zzt := Time.get_ticks_usec()
	var air: Variant = host.get("atmosphere_rig") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _sun:807")
	return air.get("sun_light") as DirectionalLight3D if air is Node else null


func _speaker() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var r := _residents()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _speaker:812")
	var me := _player_body()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _speaker:813")
	if me == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _speaker:815")
	var rig: VoxelRig = null
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _speaker:816")
	var yaw := 0.0
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _speaker:817")
	var turn := ValleyResidents.HEAD_YAW_MAX
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _speaker:818")
	var feet := Vector3.ZERO
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _speaker:819")
	if talking_key == ValleyMounts.MASTER_KEY:
		rig = _mounts().master_rig as VoxelRig if _mounts() != null else null
		turn = deg_to_rad(5.0)           # she stands square to whoever she talks with
		feet = rig.global_position if rig != null else feet
		yaw = ResidentTalk.yaw_toward(feet, me.global_position)
	else:
		var a := r.agent(talking_key) if r != null else null
		if a == null or a.rig == null or not a.drawn:
			return {}
		rig = a.rig
		feet = a.pos
		yaw = a.yaw if a.seated else ResidentTalk.yaw_toward(a.pos, me.global_position)
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _speaker:831")
	if rig == null or not rig.visible:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _speaker:833")
	var others: Array = []
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _speaker:834")
	if r != null:
		for o: ValleyResidents.Agent in r.agents:
			if o.key != talking_key and o.drawn and o.rig != null and o.pos.distance_to(feet) < 5.0:
				others.append(TalkLens.face_of(o.rig))
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _speaker:838")
	return {"face": TalkLens.face_of(rig), "yaw": yaw, "turn": turn, "others": others, "skip": [] as Array[RID]}


func _speaker_looks(yaw: float) -> void:
	var zzt := Time.get_ticks_usec()
	var r := _residents()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _speaker_looks:843")
	if r == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _speaker_looks:845")
	for a: ValleyResidents.Agent in r.agents:
		a.talk_look = yaw if a.key == talking_key and talking_key != "" else NAN


func host_node() -> Node:
	var zzt := Time.get_ticks_usec()
	return host


# ------------------------------------------------------------------ talk-face: stop, face the player, resume

## The resident key of Person `npc` (a conversation opened by id: tests, the frames tool).
func _resident_key(npc: int) -> String:
	var zzt := Time.get_ticks_usec()
	var st := _store()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _resident_key:858")
	if st == null:
		return ""
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _resident_key:860")
	return String((st.get(&"extra") as Dictionary).get(npc, {}).get("key", ""))


func _player_body() -> Node3D:
	var zzt := Time.get_ticks_usec()
	if host == null or not is_instance_valid(host):
		return null
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _player_body:866")
	var w: Variant = host.get(&"world")
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _player_body:867")
	if w != null and is_instance_valid(w):
		var ps: Variant = (w as Object).get(&"players")
		if ps is Array:
			for p_v: Variant in (ps as Array):
				if p_v is RigActor and is_instance_valid(p_v) and (p_v as RigActor).slot == player_slot:
					return p_v as Node3D
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _player_body:873")
	var pa: Variant = host.get(&"player_actor")
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _player_body:874")
	return pa as Node3D if (pa != null and is_instance_valid(pa)) else null


## The talk's share of ValleyResidents.external_hold for `eid`: {"talk": {slot: true}}, so two players talking to the
## same resident share one hold. Any other value is another holder's (the bucket crew, the watch's pursuit).
static func _talk_slots(r: ValleyResidents, eid: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var v: Variant = r.external_hold.get(eid, null)
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _talk_slots:881")
	if v is Dictionary and (v as Dictionary).get("talk", null) is Dictionary:
		return (v as Dictionary)["talk"] as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _talk_slots:883")
	return {}


func _hold_begin() -> bool:
	var zzt := Time.get_ticks_usec()
	var r := _residents()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _hold_begin:888")
	var a := r.agent(held_key) if r != null else null
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _hold_begin:889")
	if a == null:
		return false
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _hold_begin:891")
	if r.external_hold.has(a.eid) and _talk_slots(r, a.eid).is_empty():
		return false                 # the bucket crew or the watch has them: they are not ours to stop
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _hold_begin:893")
	if not r.external_hold.has(a.eid):
		r.external_hold[a.eid] = {"talk": {}}
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _hold_begin:895")
	_talk_slots(r, a.eid)[player_slot] = true
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _hold_begin:896")
	_held_eid = a.eid
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _hold_begin:897")
	_held_activity = a.activity
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _hold_begin:898")
	_held_pose = a.pose_kind
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _hold_begin:899")
	a.speed_now = 0.0
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _hold_begin:900")
	if not a.seated:
		a.pose_kind = &""            # they put down the work to talk
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _hold_begin:902")
	return true


func _hold_tick(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	var r := _residents()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _hold_tick:907")
	var a := r.agent(held_key) if r != null else null
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _hold_tick:908")
	if a == null or not _talk_slots(r, _held_eid).has(player_slot):
		_held_eid = 0                # another holder took them over (the watch's pursuit): leave them be
		held_key = ""
		return
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _hold_tick:912")
	a.speed_now = 0.0
	# Two players talking to one resident: the lowest slot is faced.
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _hold_tick:914")
	var slots := _talk_slots(r, _held_eid).keys()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _hold_tick:915")
	slots.sort()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _hold_tick:916")
	if int(slots[0]) != player_slot or a.seated:
		return
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _hold_tick:918")
	var p := _player_body()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _hold_tick:919")
	if p == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _hold_tick:921")
	var want := ResidentTalk.yaw_toward(a.pos, p.global_position)
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _hold_tick:922")
	a.yaw = wrapf(ValleyResidents._turn(a.yaw, want, FACE_TURN_RAD_S * dt), -PI, PI)


func _hold_end() -> void:
	var zzt := Time.get_ticks_usec()
	var r := _residents()
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _hold_end:927")
	if r == null or not is_instance_valid(r) or _held_eid == 0:
		_held_eid = 0
		return
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _hold_end:930")
	var slots := _talk_slots(r, _held_eid)
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _hold_end:931")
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
	zzt = LoadTrace.zz(zzt, "valley_talk.gd _hold_end:941")
	_held_eid = 0
