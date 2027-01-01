class_name DialogueService
extends RefCounted
## Host-side conversations (DIALOGUE.md §5–7). One session per (player Person id, NPC id); every choice arrives as
## the `dialogue_choice {npc, choice}` command (MULTIPLAYER_READY rule 2) through `handle_command`, and every answer
## leaves as a `response(player_id, resp)` signal for that player's UI only. Words never change the sim: outcomes go
## out as journaled player commands (`converse`, `learn_fact`, `pay`) or Deeds (`Bribe`, `Threaten`, `Yield`, ...)
## through the store's submit/submit_deed — the same path the Chronicle binding will take.
##
## resp = {npc, player, speaker, lines: [{who, text, kind}], menu: [{id, label}], closed: bool, outcome: String}
## Choice ids: open, topic:<rumours|people|self|smalltalk|your_deeds|prices|work|why>, people:<id>,
##             attitude:<charm|bribe|threaten>, arrest:<pay|jail|resist>, farewell.

signal response(player_id: int, resp: Dictionary)
signal outcome(player_id: int, npc_id: int, what: String)   # "combat" (the Bubble starts a fight), "jailed", "fined"

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const E := preload("res://people/people_enums.gd")
const R := preload("res://people/people_rng.gd")
const D := preload("res://people/people_data.gd")
const Judge := preload("res://people/deed_judge.gd")
const Ctx := preload("res://dialogue/dialogue_context.gd")
const Mem := preload("res://dialogue/dialogue_memory.gd")
const Grammar := preload("res://dialogue/text_grammar.gd")
const Town := preload("res://dialogue/town_talk.gd")
const TownStory := preload("res://people/town_story.gd")

var store: Object
var grammar: Object
var memories: Dictionary = {}       # player_id -> DialogueMemory
var sessions: Dictionary = {}       # "player:npc" -> session dict
var overrides: Dictionary = {}      # Bubble facts for contexts: weather, building_role, knobs
var player_knobs: Dictionary = {}   # player id -> {knob: value}: per-player knobs (content.gore) from their prefs
## Bubble hook: Callable(agent_id, target_id) -> Array[int] of witnesses who can see/hear the act. Default: everyone
## awake at the venue (the inn is one room).
var witness_fn: Callable
var deed_surfacing: Dictionary = {}
var attitudes: Dictionary = {}
var topics: Dictionary = {}
## The coin the people count in, as the player reads it in a guard's fine ("crowns" at the inn; the valley, whose
## people keep the player's purse in copper, sets "coppers": ValleyDeeds.ensure).
var coin_word := "crowns"
## The live price board for the Prices topic: Callable() -> Dictionary (ValleyEconomyNews.dialogue_prices shape:
## {settlement, goods: [{good, now_cp, base_cp, delta_pct, band, cause_kind, cause_place}], mover, cheap_good,
## dear_place, dear_place_pays_more}). Unset (the inn, headless tests without a Chronicle): the people's own facts.
var price_board_fn: Callable = Callable()
## (teller) -> [{text}]: what troubles the town and why, from the Chronicle's causes (TownReasons; ValleyDeeds sets it).
var reasons_fn: Callable = Callable()
## The weather people see over their heads: Callable() -> String (a WeatherClimateSim state). Unset: `overrides`, else clear.
var weather_fn: Callable = Callable()
## () -> Dictionary: the feast the town keeps today or speaks of beforehand (TownFeast.at), the `feast` scope of a line.
var feast_fn: Callable = Callable()
## () -> Array: the thrones, fallen realms and plagues the town still remembers (TownFates.of), the `fate` scope of a line.
var fates_fn: Callable = Callable()
## The simulator's states in the words small talk asks for.
const SKY := {"overcast": "cloudy", "thunderstorm": "storm", "blizzard": "snow", "heatwave": "heat"}
## Cloud SK: the skill book whose charm perks act on talk (set by the walked valley's presence hooks; null at the
## inn and in headless tests: every number then stays the default). Read per speaker's slot (`store.slot_of`).
var skill_book: SkillBook = null
## Cloud SK: the newest Charm/Bribe/Threaten try ({seq, verb, ok, npc, player, p}), for learning by doing.
var last_attitude: Dictionary = {}
var attitude_seq := 0
## (player_id, cause) -> int: the fine the arrest card asks, when a host keeps a charge sheet (the valley's law asks
## for every charge it holds, not only the warrant's own crime). Unset: arrest_fine(cause).
var arrest_fine_fn: Callable = Callable()
## (player_id, cause) -> String: the charges that fine is for, from the same sheet. Unset: the warrant's own crime.
var arrest_charge_fn: Callable = Callable()
var arrest_life := false                  # with the two above: a life stands on the sheet, and no coin answers it here
## (player_id, npc) -> what this one could tell of the player's crimes, for a host that keeps a charge sheet (the
## valley's law): {bribe: {events, price, label, grave, victim}, threaten: {events, label, ...}}, a verb left out when
## it has nothing to be about. With it Bribe and Threaten are about that knowledge (_silence). Unset or {}: as ever.
var stake_fn: Callable = Callable()
## (player_id, npc, verb, ok, told, stake) -> String: the deed just submitted is applied and answered for; what the
## player is told of it.
var silence_fn: Callable = Callable()


func _init(p_store: Object, p_grammar: Object = null) -> void:
	store = p_store
	grammar = p_grammar if is_instance_valid(p_grammar) else Grammar.shared()
	deed_surfacing = D.data("dialogue/deed_surfacing.json")
	attitudes = D.data("dialogue/attitudes.json")
	topics = D.data("dialogue/topics.json")
	# Ops this service consumes or emits (CommandOps.register is idempotent; names stay stable for the journal).
	var ops: Variant = load("res://core/commands/command_ops.gd") if ResourceLoader.exists("res://core/commands/command_ops.gd") else null
	if is_instance_valid(ops):
		ops.register(&"learn_fact", 0, ["event"])
		ops.register(&"converse", 0, ["npc"])


func memory(player_id: int) -> Object:
	if not memories.has(player_id):
		memories[player_id] = Mem.new(player_id)
	return memories[player_id]


## The command entry point (bus.sim_sink chain). Accepts a GameCommand or an equivalent Dictionary. Returns true if
## the op was a dialogue op (consumed).
func handle_command(cmd: Variant) -> bool:
	var op: StringName
	var actor := 0
	var args: Dictionary
	if cmd is Dictionary:
		op = StringName(cmd.get("op", ""))
		actor = int(cmd.get("actor_id", 0))
		args = cmd.get("args", {})
	else:
		op = cmd.op
		actor = cmd.actor_id
		args = cmd.args
	if op != &"dialogue_choice":
		return false
	choose(actor, int(args.get("npc", 0)), String(args.get("choice", "open")))
	return true


## Runs one choice for `player_id` talking to `npc` and returns (and emits) the response.
func choose(player_id: int, npc: int, choice: String) -> Dictionary:
	var resp: Dictionary
	if choice == "open" or not sessions.has(_key(player_id, npc)):
		resp = _open(player_id, npc)
	else:
		resp = _choose(player_id, npc, choice)
	response.emit(player_id, resp)
	return resp


func _key(p: int, n: int) -> String:
	return "%d:%d" % [p, n]


func _seed(npc: int, topic: String, ev: int = 0, k: int = 0) -> int:
	var day: int = store.day_of(store.tick)
	return R.mix64(npc ^ R.hash_str(topic) ^ (day * 0x9E37) ^ (ev << 1) ^ (k * 0x51ED27))


## The Bubble overrides plus this player's own per-player knobs (MULTIPLAYER_READY rule 10).
func overrides_for(player_id: int) -> Dictionary:
	var pk: Dictionary = player_knobs.get(player_id, {})
	var sky := String(weather_fn.call()) if weather_fn.is_valid() else ""
	var feast: Dictionary = feast_fn.call() if feast_fn.is_valid() else {}
	if pk.is_empty() and sky == "" and feast.is_empty():
		return overrides
	var o := overrides.duplicate()
	if not feast.is_empty():
		o["feast"] = feast
	if sky != "":
		o["weather"] = String(SKY.get(sky, sky))
	if pk.is_empty():
		return o
	var k: Dictionary = (o.get("knobs", {}) as Dictionary).duplicate()
	k.merge(pk, true)
	o["knobs"] = k
	return o


func _ctx(player_id: int, npc: int, sess: Dictionary) -> Dictionary:
	var mem := memory(player_id)
	mem.set_day(store.day_of(store.tick))
	var c: Dictionary = Ctx.build(store, npc, player_id, mem, overrides_for(player_id))
	c.conversation = {"turn": int(sess.get("turn", 0)), "topic": String(sess.get("topic", "")),
		"last_attitude": String(sess.get("last_attitude", "none")), "strikes": int(sess.get("strikes", 0))}
	c.listener.address = _address(c, npc)
	var arrest: Dictionary = sess.get("arrest", {})
	if not arrest.is_empty():
		c.listener.bounty = "%d %s" % [int(arrest.fine), coin_word]
		c.listener.charge = String(arrest.charge)
	return c


func _address(c: Dictionary, npc: int) -> String:
	for rule: Dictionary in grammar.voice.get("address_rules", {}).get("rules", []):
		if grammar.eval_pred(String(rule.when), c):
			var a: String = grammar.realise(String(rule.symbol), c, _seed(npc, "address"), {"transforms": false})
			return a if a == String(c.listener.get("rank_title", "")) else Grammar._lower_first(a, Grammar._known_names(c))   # "A word, neighbour, if you've a moment."
	return "friend"


func _say(c: Dictionary, symbol: String, seed: int, player_id: int, opts: Dictionary = {}) -> String:
	var o := opts.duplicate()
	o["memory"] = memory(player_id)
	return grammar.realise(symbol, c, seed, o)


## `feel`: how the line is meant, one of FacePlay.MOODS; only the speaker's face reads it (ResidentTalk.play_lines).
func _line(lines: Array, who: int, text: String, kind: String, feel := "") -> void:
	if text.strip_edges() != "":
		var l := {"who": who, "text": text, "kind": kind}
		if feel != "":
			l["feel"] = feel
		lines.append(l)


## The face that goes with each answer to a deed (reaction()), and with news of what happened in the world.
const FEEL_OF_REACTION := {"grief": "grief", "vengeful": "angry", "thank": "joy", "disbelief": "curious", "complicit": "sly",
	"greedy_interest": "sly", "pious_outrage": "angry", "blessing": "pleased", "amused": "laugh", "fear": "afraid", "admire": "joy",
	"approve": "pleased", "condemn": "stern", "gossip": "curious"}
const FEEL_OF_EVENT := {&"Death": "sad", &"Burial": "sad", &"FellInBattle": "sad", &"MissingPresumedDead": "sad", &"Massacre": "grief",
	&"Famine": "afraid", &"Plague": "afraid", &"MonsterRaid": "afraid", &"WarDeclared": "afraid", &"SettlementCaptured": "afraid", &"Sacked": "afraid",
	&"Battle": "afraid", &"FireStarted": "afraid", &"ThreatEscalated": "afraid", &"Flood": "afraid", &"BuildingBurned": "sad", &"Drought": "weary",
	&"CaravanLost": "sad", &"Shipwreck": "sad", &"Execution": "stern", &"Exile": "stern", &"Riot": "stern", &"Purge": "stern", &"Expulsion": "stern",
	&"WitchTrial": "sly", &"PlotRevealed": "sly", &"PlotFormed": "sly", &"PlotJoined": "sly", &"Married": "joy", &"Birth": "joy", &"Feast": "joy",
	&"Harvest": "joy", &"Peace": "joy", &"CaravanRecovered": "joy", &"PlagueEnded": "joy", &"FireContained": "pleased", &"Rebuilt": "pleased",
	&"Reconciled": "pleased", &"DebtForgiven": "pleased", &"ContestWon": "pleased", &"MarriagePact": "pleased", &"Pardon": "pleased"}
var _deed_feel := ""               # the face of the deed line told last (deed_line)


## How `npc` looks telling of an event; "lying" for one who tells what he knows was made up.
func _feel_of_news(npc: int, ev: Dictionary, c: Dictionary) -> String:
	if int(ev.flags) & E.E_FABRICATED and (_actor(ev, E.R_AGENT) == npc or grammar.pole_value(c, "honest") <= -30):
		return "lying"
	var kind: StringName = E.EVENT_KINDS[int(ev.kind)]
	if kind == &"Deed":
		return String(FEEL_OF_REACTION.get(reaction(npc, ev, c), ""))
	return String(FEEL_OF_EVENT.get(kind, ""))


func _label(c: Dictionary, symbol: String, fallback: String) -> String:
	if not grammar.has_symbol(symbol):
		return fallback
	return ScreenWords.row("dialogue.choice." + symbol.trim_prefix("menu."), grammar.realise(symbol, c, 1, {"transforms": false}))


# ---------------------------------------------------------------- open

## Whether the talk now going on is the first these two ever had (courting is offered from the second on, cloud Z).
func is_first_meeting(player_id: int, npc: int) -> bool:
	return bool((sessions.get(_key(player_id, npc), {}) as Dictionary).get("first_meeting", false))


func _open(player_id: int, npc: int) -> Dictionary:
	var sess := {"player": player_id, "npc": npc, "turn": 0, "strikes": 0, "topic": "greet", "last_fact": {}}
	sessions[_key(player_id, npc)] = sess
	var lines: Array = []
	var c := _ctx(player_id, npc, sess)
	var first_meeting := not bool(c.rel.met_before)
	sess["first_meeting"] = first_meeting
	var mem := memory(player_id)
	# A guard with an arrest goal on this player skips the chat (deed_surfacing mention_rules guard_exception).
	var goal: Dictionary = store.goals_of(npc)
	if StringName(goal.get("goal", "")) == &"arrest" and int(goal.target) == player_id:
		return _arrest_open(player_id, npc, sess, goal)
	var hostile := int(c.rel.opinion) <= -70
	# Someone who has always lived here (KnownHere) is met by name the first time the player speaks with each of them.
	var home := KnownHere.greeting(store, player_id) if mem.days_since_talk(npc, store.day_of(store.tick)) >= 999 and not hostile and not bool(c.settlement.get("fire.active", false)) else ""
	_line(lines, npc, _say(c, home if home != "" else "greet.open", _seed(npc, "greet", player_id), player_id, {"address": false, "quirk_tics": not first_meeting and home == ""}), "greet")
	if home != "" and not lines.is_empty():
		(lines[-1] as Dictionary)["by_name"] = true          # ValleyTalk's greeting by rank leaves this one be
	# The town's trouble, or what the player did about it, when the town has one (TownTalk; a quiet town adds nothing).
	# A good or a lean season does not outrank what marks this world, for a stranger and half the townsfolk (cloud PR).
	var child := String(c.speaker.get("age_band", "adult")) == "child"            # (who rules and what the harvest does to prices is their elders' talk)
	var world_first := first_meeting and not hostile and not child and not (c.get("world", {}) as Dictionary).is_empty() \
		and (not _town_in_trouble() or (sessions.size() == 1 and (String((c["world"] as Dictionary).get("rule", "")) == "vast" or int((c["world"] as Dictionary).get("deep", 0)) >= 3 or (c["world"] as Dictionary).has("muster")))) \
		and (sessions.size() == 1 or (_seed(npc, "world_hello") & 1) == 0)
	# A ruler fallen or a realm gone is news for a season: a few of the townsfolk bring it up, each of them once.
	# The first person he ever talks to here says what marks this world instead.
	var fate := {} if hostile or child or (mem.last_talk as Dictionary).is_empty() else _fate_untold(player_id, npc, true)
	if not fate.is_empty():
		world_first = false
		_tell_fate(player_id, npc, c, fate, lines, "town")
	if world_first:
		_line(lines, npc, _world_word(c, npc, player_id, home != ""), "town")
		if String((lines.back() as Dictionary).get("kind", "") if not lines.is_empty() else "") == "town":
			(lines[-1] as Dictionary)["to_known"] = _world_word(c, npc, player_id, true)
	elif _town_troubled():
		var tl: Dictionary = Town.line(store, grammar, npc, player_id, "greet", _seed(npc, "town_greet", player_id), mem, overrides_for(player_id))
		if first_meeting and not hostile and not child and String(tl.get("reason", "")) in ["plenty", "want"] and not (c.get("world", {}) as Dictionary).is_empty():
			tl = {"text": _world_word(c, npc, player_id, home != ""), "deed": "", "reason": ""}   # a good season is not the news beside a war
		if not tl.is_empty() and (not hostile or String(tl.deed) in ["set_fire", "stole_in_need", "left"]):
			_line(lines, npc, String(tl.text), "town")
			if String(tl.deed) != "":
				if not lines.is_empty() and String((lines[-1] as Dictionary).get("kind", "")) == "town":
					(lines[-1] as Dictionary).merge({"his": true, "deed": String(tl.deed)})      # what he himself did about it, to his face: no small talk (TalkMenu)
				var dd := Town.player_deed(store, npc, player_id, {"reason": String(tl.reason)})
				if int(dd.get("event", 0)) != 0:
					mem.mark_told(npc, int(dd.event))
	# A feast today or in the next days is on every other tongue (cloud PR; never to a face they cannot stand).
	var feast: Dictionary = c.get("feast", {}) as Dictionary
	if not hostile and not world_first and lines.all(func(l: Dictionary) -> bool: return not l.has("fate")) and not feast.is_empty() and (_seed(npc, "feast_word") & 1) == 0:
		var what := "none.%s" % String(feast.why) if String(feast.kept) == "none" else ("soon" if String(feast.near) == "soon" else String(feast.kept))
		_line(lines, npc, _say(c, "feast.%s" % what, _seed(npc, "feast_line"), player_id, {"quirk_tics": false, "address": false}), "town")
	# At most one deed hook (DIALOGUE §6 mention rules).
	if not hostile:
		var hook := _deed_hook(player_id, npc, c)
		if not hook.is_empty():
			_line(lines, npc, hook.text, "deed", String(hook.get("feel", "")))
			mem.mark_told(npc, int(hook.event))
	# First-meeting quirk tic, guaranteed for notables (P4: visible within 30 s).
	if (first_meeting or home != "") and (int(store.persons[npc].flags) & E.P_NOTABLE):
		var tic: String = grammar.realise("quirk.tic", c, _seed(npc, "tic"), {"transforms": false})
		if tic != "":
			_line(lines, npc, tic, "tic")
	# Situation hook: the speaker wants something urgent.
	var sit := _wanted_situation(npc)
	if not sit.is_empty() and not hostile:
		c.situation = _situation_ctx(sit, npc)
		_line(lines, npc, _say(c, "request.hook", _seed(npc, "hook", int(sit.id)), player_id), "hook")
	sess.turn = 1
	_converse(player_id, npc, 12 if first_meeting else 6, 0)
	mem.mark_talk(npc, store.day_of(store.tick))
	return _resp(player_id, npc, lines, _menu(player_id, npc, c, sess))


## What marks this world, told at a first talk: to a stranger ("You'll be new."), or to one the speaker has known for years.
## A line to a stranger carries the other as `to_known`, for whoever puts an old tie before it (OpeningDirector).
func _world_word(c: Dictionary, npc: int, player_id: int, known: bool) -> String:
	return _say(c, "world.rule_any" if known else "world.hello", _seed(npc, "world_hello_line"), player_id, {"quirk_tics": false})


## The deed hook: the best Info row about this player the speaker has not told them yet, gated by salience,
## age and a per-conversation chance (forced for victims and their kin). Returns {text, event} or {}.
func _deed_hook(player_id: int, npc: int, c: Dictionary) -> Dictionary:
	var rows := _about_player_rows(player_id, npc)
	var mem := memory(player_id)
	var deed_talk := float(store.knob("dialogue.deed_talk", 1.0))
	var best: Dictionary = {}
	var best_p := -1.0
	for r: Dictionary in rows:
		if mem.was_told(npc, int(r.event)):
			continue
		var ev: Dictionary = store.events[int(r.event)]
		var age: int = (int(store.tick) - int(ev.tick)) / 1440
		if age > 30:
			continue
		if float(r.salience) * float(r.confidence) / 255.0 < 40.0 / maxf(deed_talk, 0.01):
			continue
		var mag := float(ev.magnitude) / 65536.0
		var pri := mag * (2.0 if age <= 1 else 1.0) * (3.0 if _close_to_victim(npc, ev) else 1.0)
		if pri > best_p:
			best_p = pri
			best = r
	if best.is_empty():
		return {}
	var ev2: Dictionary = store.events[int(best.event)]
	var mag2 := float(ev2.magnitude) / 65536.0
	var gossip: float = grammar.tag_mult("gossip", c)
	var chance := clampf((0.35 + 0.3 * mag2 + (gossip - 1.0) * 0.2) * deed_talk, 0.0, 0.95)
	var dk_sn: StringName = E.DEED_KINDS[int(ev2.deed_kind)] if int(ev2.deed_kind) >= 0 and int(ev2.deed_kind) < E.DEED_KINDS.size() else &"None"
	if _close_to_victim(npc, ev2) or _actor(ev2, E.R_BENEFICIARY) == npc or (_is_helpful_target(dk_sn) and _actor(ev2, E.R_TARGET) == npc):
		chance = 1.0
	var rng := R.Local.new(_seed(npc, "deed_hook", int(best.event), player_id))
	if rng.unit() >= chance:
		return {}
	return {"text": deed_line(player_id, npc, best, c), "event": int(best.event), "feel": _deed_feel}


func _about_player_rows(player_id: int, npc: int) -> Array:
	var out: Array = []
	for r: Dictionary in store.info_of(npc):
		var ev: Dictionary = store.events.get(int(r.event), {})
		if ev.is_empty() or int(ev.kind) != E.event_kind(&"Deed"):
			continue
		if _actor(ev, E.R_AGENT) == player_id and not Judge.took_bribe(store, npc, ev):
			out.append(r)
	return out


func _close_to_victim(npc: int, ev: Dictionary) -> bool:
	var v := _actor(ev, E.R_VICTIM)
	if v == 0:
		return false
	return v == npc or (int(store.bonds(npc, v)) & (E.B_KIN | E.B_SPOUSE | E.B_LOVER)) != 0


## Resolves the `deeds.what.*` symbol for a deed kind name, falling back to neutral `deeds.what._generic`. A subkind with
## words of its own (`deeds.what.<Kind>.<subkind>`) is told in those alone.
func deed_what_symbol(kind_name: String, subkind: String = "") -> String:
	if subkind != "" and grammar.has_symbol("deeds.what.%s.%s" % [kind_name, subkind]):
		return "deeds.what.%s.%s" % [kind_name, subkind]
	var sym := "deeds.what.%s" % kind_name
	return sym if grammar.has_symbol(sym) else "deeds.what._generic"


static var _twice_there: RegEx = null


## One spoken deed line (deed_surfacing.json line_template):
## [when] [source] what [hedge]. reaction
func deed_line(player_id: int, npc: int, row: Dictionary, c: Dictionary) -> String:
	var ev: Dictionary = store.events[int(row.event)]
	c = c.duplicate(true)
	c.fact = Ctx.fact(store, npc, row, player_id, grammar)
	var dk_idx := int(ev.deed_kind)
	var dk := String(E.DEED_KINDS[dk_idx]) if dk_idx >= 0 and dk_idx < E.DEED_KINDS.size() else ""
	var seed := _seed(npc, "deed", int(row.event), player_id)
	var rng := R.Local.new(seed)
	var keep: float = grammar.verbosity_keep(c)
	var ladder := "legend"
	for step: Dictionary in deed_surfacing.get("freshness_ladder", []):
		if grammar.eval_pred(String(step.when), c):
			ladder = String(step.id)
			break
	var framing := "far"
	for step: Dictionary in deed_surfacing.get("source_framing", []):
		if grammar.eval_pred(String(step.when), c):
			framing = String(step.id)
			break
	var hedge := ""
	for step: Dictionary in deed_surfacing.get("confidence_hedges", []):
		if grammar.eval_pred(String(step.when), c):
			hedge = String(step.symbol)
			break
	var what_sym := deed_what_symbol(dk, String(store.token(int(ev.get("subkind", 0)))))
	var names: Array = Grammar._known_names(c)
	var parts: Array = []
	if rng.unit() < maxf(keep, 0.6):
		parts.append(_say(c, "deeds.when.%s" % ladder, seed ^ 1, player_id, {"transforms": false}))
	if framing == "told" or rng.unit() < maxf(keep, 0.5):
		var src_txt := _say(c, "deeds.source.%s" % framing, seed ^ 2, player_id, {"transforms": false})
		parts.append(_join_deed_part(parts, src_txt, names))
	var what_txt := _say(c, what_sym, seed ^ 3, player_id, {"transforms": false})
	parts.append(_join_deed_part(parts, what_txt, names))
	var body := " ".join(parts).strip_edges().rstrip(".")
	if hedge != "" and int(c.fact.confidence) < 200:
		body += " " + Grammar._lower_first(_say(c, hedge, seed ^ 4, player_id, {"transforms": false}), names).rstrip(".")
	var react := reaction(npc, ev, c)
	_deed_feel = String(FEEL_OF_REACTION.get(react, ""))
	var reaction_text := _say(c, "deeds.react.%s" % react, seed ^ 5, player_id, {"quirk_tics": false, "address": false})
	var out: String = Grammar._tidy(Grammar._sentence_case(Grammar._tidy(body + ". " + reaction_text)))
	var kind_sn := StringName(dk)
	var first_person := int(c.fact.get("victim_id", 0)) == npc or (not Judge.is_harmful(kind_sn) and int(c.fact.get("target_id", 0)) == npc)
	if first_person:
		out = _first_person_rewrite(out)
	if _twice_there == null:
		_twice_there = RegEx.create_from_string("\\b(the [\\w' ]+?) (?:at|in|by) \\1\\b")
	return _twice_there.sub(out, "$1")           # ("the tithe granary at the tithe granary")


static func _join_deed_part(parts: Array, piece: String, names: Array) -> String:
	if parts.is_empty():
		return piece
	var prev := String(parts[-1]).strip_edges()
	if prev.ends_with(".") or prev.ends_with("!") or prev.ends_with("?"):
		if not prev.ends_with("..."):
			return Grammar._sentence_case(piece)
	return Grammar._lower_first(piece, names)


static func _is_helpful_target(kind: StringName) -> bool:
	return kind in Judge.HELPFUL or kind == &"Escort"


static func _first_person_rewrite(out: String) -> String:
	out = out.replace(" me's ", " my ").replace(" Me's ", " My ")
	out = out.replace(" me's.", " mine.").replace(" me's,", " mine,").replace(" Me's.", " Mine.").replace(" Me's,", " Mine,")
	if out.begins_with("Me's "):
		out = "My " + out.substr(5)
	out = out.replace("- me found", "- I found").replace(" me was ", " I was ").replace(", and me paid", ", and I paid")
	out = out.replace(" and let them walk", " and let me walk")
	out = out.replace(" shaking in their boots", " shaking in my boots")
	out = out.replace(" a hiding they'll not forget", " a hiding I'll not forget")
	out = out.replace(" knocked down me", " knocked me down")
	out = out.replace(" cut down me", " cut me down")
	out = out.replace(" pulled out me", " pulled me out")
	out = out.replace(" brought back me", " brought me back")
	out = out.replace(" patched up me", " patched me up")
	out = out.replace(" let loose me", " let me loose")
	out = out.replace(" let go me", " let me go")
	out = out.replace("you was generous to me", "you were generous to me")
	out = out.replace("You was generous to me", "You were generous to me")
	return out


## First matching reaction rule (deed_surfacing.json reaction_rules), judged with the canonical table.
func reaction(npc: int, ev: Dictionary, c: Dictionary) -> String:
	var dk_idx := int(ev.deed_kind)
	var kind: StringName = E.DEED_KINDS[dk_idx] if dk_idx >= 0 and dk_idx < E.DEED_KINDS.size() else &"None"
	var row := Judge.row(kind)
	var j := Judge.judge(store, npc, ev)
	var harmful := Judge.is_harmful(kind)
	var close := _close_to_victim(npc, ev)
	var benefited := _actor(ev, E.R_BENEFICIARY) == npc or (_is_helpful_target(kind) and _actor(ev, E.R_TARGET) == npc)
	var sanct := bool(row.get("sanctity", kind in [&"Desecrate", &"Consecrate"]))
	var coin := bool(row.get("coin", kind in [&"Theft", &"Bribe", &"Pickpocket"]))
	var violent := bool(row.get("violent", false))
	var p := func(name: String) -> int: return grammar.pole_value(c, name)
	# Deviation (people/README): grief lines are about loss of life ("we buried..."), so they need somebody else's death;
	# who is close to a harm that nobody died of is vengeful if Bold+Hot, else falls through to the judgement rules.
	var lost := kind in [&"Kill", &"Death"] and _actor(ev, E.R_VICTIM) != npc
	var hard: bool = p.call("bold") >= 40 and p.call("hot") >= 30
	if close and harmful and lost and not hard:
		return "grief"
	if close and harmful and hard:
		return "vengeful"
	if benefited:
		return "thank"
	if int((c.get("fact", {}) as Dictionary).get("confidence", 255)) < 100 and p.call("honest") >= 30:
		return "disbelief"
	if String(c.speaker.role) == "role.criminal" and j > 0 and Judge.is_crime(kind):
		return "complicit"
	if p.call("greedy") >= 50 and coin:
		return "greedy_interest"
	if sanct and p.call("pious") >= 40:
		return "pious_outrage" if j < 0 else "blessing"
	if p.call("cruel") >= 40 and violent and j > -10:
		return "amused"
	if j <= -30 and (p.call("timid") >= 30 or float(c.listener.get("infamy", 0.0)) >= 0.5):
		return "fear"
	if j >= 40:
		return "admire"
	if j >= 10:
		return "approve"
	if j <= -10:
		return "condemn"
	return "gossip"


## The usual menu of `npc` with no word said: a scene that owned the talk (TalkScenes) is over, and the talk goes on.
func resume(player_id: int, npc: int) -> Array:
	if not sessions.has(_key(player_id, npc)):
		sessions[_key(player_id, npc)] = {"player": player_id, "npc": npc, "turn": 1, "strikes": 0, "topic": "greet", "last_fact": {}, "first_meeting": false}
		_converse(player_id, npc, 6, 0)
		memory(player_id).mark_talk(npc, store.day_of(store.tick))
	var sess: Dictionary = sessions[_key(player_id, npc)]
	return _menu(player_id, npc, _ctx(player_id, npc, sess), sess)


## Whether `npc`, who cannot stand him, agreed to hear him out (TalkStakes): whom -> the journey's day it was, and the day it is now (TalkMenu says so at every page).
var hearing: Dictionary = {}
var journey_day := -1


func hears(player_id: int, npc: int) -> bool:
	return int(hearing.get(_key(player_id, npc), -2)) == journey_day


## The chance, and what it is made of, that `npc` gives way to `verb`: the one sum there is (attitude_p, silence_p).
func odds(player_id: int, npc: int, verb: String, silence := false) -> Dictionary:
	var c := _ctx(player_id, npc, sessions.get(_key(player_id, npc), {}))
	var st := _stake(player_id, npc, verb, sessions.get(_key(player_id, npc), {})) if silence else {}
	var extra := {}
	if verb == "bribe" and not st.is_empty():
		extra = {"r": minf(float(st.price) / maxf(float(store.persons[npc].wealth) / 65536.0 / 30.0, 0.5), 4.0)}
	return {"p": silence_p(verb, player_id, npc, c, st) if silence and not st.is_empty() else attitude_p(verb, player_id, npc, c, extra),
		"terms": attitude_terms(verb, player_id, npc, c, extra)}


## Whether `npc` is a guard who has come to take this player: no other matter stands before that.
func takes_him(player_id: int, npc: int) -> bool:
	var goal: Dictionary = store.goals_of(npc)
	return StringName(goal.get("goal", "")) == &"arrest" and int(goal.get("target", 0)) == player_id


# ---------------------------------------------------------------- menu and choices

func _menu(player_id: int, npc: int, c: Dictionary, sess: Dictionary) -> Array:
	var m: Array = []
	var hostile := int(c.rel.opinion) <= -70 and not hears(player_id, npc)
	if not hostile:
		m.append({"id": "topic:rumours", "label": _label(c, "menu.rumours", "Rumours?")})
		m.append({"id": "topic:people", "label": _label(c, "menu.people", "People")})
		m.append({"id": "topic:self", "label": _label(c, "menu.self", "About you")})
		m.append({"id": "topic:smalltalk", "label": _label(c, "menu.smalltalk", "Small talk")})
		if not (c.get("world", {}) as Dictionary).is_empty():
			m.append({"id": "topic:ruler", "label": _label(c, "menu.ruler", "What do you make of the rulers here?")})
			if (c["world"] as Dictionary).has("far_city") and String(c.place.building_role) in ["tavern", "inn"]:
				m.append({"id": "topic:road", "label": _label(c, "menu.road", "What lies down the road?")})
		var role := String(c.speaker.role)
		if String(c.speaker.age_band) != "child" and role in ["role.merchant", "role.artisan", "role.farmer", "role.fisher", "role.laborer", "role.herder", "role.miner"] or String(c.place.building_role) in ["market", "tavern"]:
			m.append({"id": "topic:prices", "label": _label(c, "menu.prices", "Prices")})
		if not _wanted_situation(npc).is_empty():
			m.append({"id": "topic:work", "label": _label(c, "menu.work", "Work")})
		if reasons_fn.is_valid() and TownReasons.knows(role, String(c.place.building_role)):
			m.append({"id": "topic:reasons", "label": ValleyWarCampaign.words("reasons.menu")})
		if _town_troubled():
			m.append({"id": "topic:town", "label": _label(c, "menu.town", "How are things here?")})
	if not _about_player_rows(player_id, npc).is_empty():
		m.append({"id": "topic:your_deeds", "label": _label(c, "menu.deeds", "What do folk say of me?")})
	if not (sess.get("last_fact", {}) as Dictionary).is_empty() and int(sess.last_fact.get("cause_event", 0)) != 0:
		m.append({"id": "topic:why", "label": _label(c, "menu.why", "Why?")})
	m.append({"id": "attitude:charm", "label": _label(c, "menu.charm", "Charm")})
	var hush := _stake(player_id, npc, "bribe", sess)
	var cow := _stake(player_id, npc, "threaten", sess)
	m.append({"id": "attitude:bribe", "label": String(hush.label) if not hush.is_empty() else _label(c, "menu.bribe", "Bribe (10 crowns)")})
	m.append({"id": "attitude:threaten", "label": String(cow.label) if not cow.is_empty() else _label(c, "menu.threaten", "Threaten")})
	m.append({"id": "farewell", "label": _label(c, "menu.farewell", "Farewell")})
	return m


func _resp(player_id: int, npc: int, lines: Array, menu: Array, closed: bool = false, outc: String = "") -> Dictionary:
	return {"npc": npc, "player": player_id, "speaker": store.display_name(npc), "lines": lines, "menu": menu,
		"closed": closed, "outcome": outc, "tick": store.tick}


func _choose(player_id: int, npc: int, choice: String) -> Dictionary:
	var sess: Dictionary = sessions[_key(player_id, npc)]
	sess.turn = int(sess.turn) + 1
	var lines: Array = []
	var c := _ctx(player_id, npc, sess)
	var head := choice.get_slice(":", 0)
	var arg := choice.get_slice(":", 1) if ":" in choice else ""
	match head:
		"farewell":
			_line(lines, npc, _say(c, "farewell.line", _seed(npc, "farewell", player_id), player_id), "farewell")
			sessions.erase(_key(player_id, npc))
			return _resp(player_id, npc, lines, [], true)
		"topic":
			sess.topic = arg
			c.conversation.topic = arg
			match arg:
				"rumours":
					_topic_rumours(player_id, npc, c, sess, lines)
				"people":
					# Play review item 17: the intro ("I don't gossip. But since you asked...") is followed by the
					# gossip itself, about a real person the speaker knows of, and the menu names the others.
					var pl: Array = [{"who": npc, "text": _say(c, "people.intro" if grammar.has_symbol("people.intro") else "rumour.intro", _seed(npc, "people_intro"), player_id, {"transforms": false}), "kind": "topic"}]
					var who := _people_known(npc, c)
					# Somebody no one has told the player about today, among those the speaker knows best.
					for i in mini(3, who.size()):
						if not mem_heard_of(player_id, int(who[i])):
							who.push_front(who.pop_at(i))
							break
					if not who.is_empty():
						_topic_person(player_id, npc, int(who[0]), c, pl, true)
					return _resp(player_id, npc, pl, _people_menu(npc, c, who.slice(1)))
				"self":
					_topic_self(player_id, npc, c, lines)
				"smalltalk":
					_line(lines, npc, _say(c, "smalltalk.weather", _seed(npc, "smalltalk"), player_id), "topic")
					if not (c.get("world", {}) as Dictionary).is_empty():
						_line(lines, npc, _say(c, "world.fear" if (_seed(npc, "smalltalk_world") & 1) == 0 else "world.ways", _seed(npc, "smalltalk_world"), player_id, {"quirk_tics": false}), "topic")
				"your_deeds":
					_topic_deeds(player_id, npc, c, lines)
				"prices":
					_topic_prices(player_id, npc, c, lines)
				"work":
					_topic_work(player_id, npc, c, lines)
				"why":
					_topic_why(player_id, npc, c, sess, lines)
				"reasons":
					var told: Array = reasons_fn.call(npc) if reasons_fn.is_valid() else []
					for r: Dictionary in told:
						_line(lines, npc, String(r.text), "topic")
					if told.is_empty():
						_line(lines, npc, ValleyWarCampaign.words("reasons.quiet"), "topic")
				"town":
					_topic_town(player_id, npc, lines)
				"ruler":
					_topic_ruler(player_id, npc, c, lines)
				"road":
					_topic_road(player_id, npc, c, lines)
		"people":
			_topic_person(player_id, npc, int(arg), c, lines)
		"attitude":
			sess.last_attitude = arg
			var ended := _attitude(player_id, npc, arg, c, sess, lines)
			if ended:
				sessions.erase(_key(player_id, npc))
				return _resp(player_id, npc, lines, [], true)
		"arrest":
			return _arrest_choice(player_id, npc, arg, c, sess, lines)
	return _resp(player_id, npc, lines, _menu(player_id, npc, c, sess))


## Whether "What's the news?" would tell this player something from `npc` he has not had from them (TalkMenu): the conditions of
## _topic_rumours, without a word said.
func has_news(player_id: int, npc: int) -> bool:
	if not _fate_untold(player_id, npc).is_empty():
		return true
	var mem := memory(player_id)
	var t: Array = store.persons[npc].traits
	for r: Dictionary in store.info_of(npc):
		var ev: Dictionary = store.events.get(int(r.event), {})
		if ev.is_empty() or mem.was_told(npc, int(r.event)) or (int(ev.origin) == E.O_CHRONICLE and E.EVENT_KINDS[int(ev.kind)] in FATE_KINDS and fates_fn.is_valid()):
			continue
		var agent := _actor(ev, E.R_AGENT)
		if agent == player_id or (agent == npc and Judge.is_harmful(E.DEED_KINDS[int(ev.deed_kind)])) or ((int(ev.flags) & E.E_SECRET) and E.pole(t, &"loyal") >= 40):
			continue
		if npc in [agent, _actor(ev, E.R_TARGET)] and E.EVENT_KINDS[int(ev.kind)] in [&"AmbitionFulfilled", &"AmbitionThwarted"]:
			continue                       # (their own affair: said under "about yourself")
		if bool(Ctx.fact(store, npc, r, player_id, grammar).get("told", true)):
			return true
	return store.open_situations().any(func(sit: Dictionary) -> bool: return not mem.was_told(npc, int(sit.event)) \
		and (not store.info_row(npc, int(sit.causes[0])).is_empty() or npc in sit.wanting))


## Whether something hangs on it now that this player bribes, threatens or wins over `npc` (TalkMenu shows no row for nothing).
func at_stake(player_id: int, npc: int, verb: String) -> bool:
	return sessions.has(_key(player_id, npc)) and not _stake(player_id, npc, verb, sessions[_key(player_id, npc)]).is_empty()


# ---------------------------------------------------------------- topics

func _topic_rumours(player_id: int, npc: int, c: Dictionary, sess: Dictionary, lines: Array) -> void:
	var mem := memory(player_id)
	var count := 1
	if grammar.tag_mult("gossip", c) > 1.3:
		count += 1
	if int(c.rel.opinion) >= 30:
		count += 1
	var told := 0
	var t: Array = store.persons[npc].traits
	# Who rules now, and what realm is gone, comes before the gossip.
	var fate := _fate_untold(player_id, npc)
	if not fate.is_empty():
		_line(lines, npc, _say(c, "rumour.intro", _seed(npc, "rumour_intro"), player_id, {"transforms": false}), "topic")
		_tell_fate(player_id, npc, c, fate, lines, "rumour")
		told += 1
	for r: Dictionary in store.info_of(npc):
		if told >= mini(count, 3):
			break
		var ev: Dictionary = store.events.get(int(r.event), {})
		if ev.is_empty() or mem.was_told(npc, int(r.event)):
			continue
		if int(ev.origin) == E.O_CHRONICLE and E.EVENT_KINDS[int(ev.kind)] in FATE_KINDS and fates_fn.is_valid():
			continue                                  # told by name, or not at all (_tell_fate)
		var agent := _actor(ev, E.R_AGENT)
		if agent == player_id:
			continue
		if agent == npc and Judge.is_harmful(E.DEED_KINDS[int(ev.deed_kind)]):
			continue
		if npc in [agent, _actor(ev, E.R_TARGET)] and E.EVENT_KINDS[int(ev.kind)] in [&"AmbitionFulfilled", &"AmbitionThwarted"]:
			continue                       # their own affair: said under "about yourself"
		if (int(ev.flags) & E.E_SECRET) and E.pole(t, &"loyal") >= 40:
			continue
		var cc := c.duplicate(true)
		cc.fact = Ctx.fact(store, npc, r, player_id, grammar)
		if not bool(cc.fact.get("told", true)):
			continue                                  # nobody has words for it (names_kind)
		if told == 0:
			_line(lines, npc, _say(cc, "rumour.intro", _seed(npc, "rumour_intro"), player_id, {"transforms": false}), "topic")
		_line(lines, npc, _say(cc, "rumour.line", _seed(npc, "rumours", int(r.event), told), player_id), "rumour", _feel_of_news(npc, ev, cc))
		mem.mark_told(npc, int(r.event))
		sess.last_fact = {"event": int(r.event), "cause_event": int(ev.causes[0])}
		# The player now holds the fact (DIALOGUE §12 request 1: journaled LearnFact).
		store.submit(player_id, &"learn_fact", {"event": int(r.event), "source": npc,
			"confidence": maxi(int(r.confidence) - 35, 20), "distortion": int(r.distortion)}, 0)
		told += 1
	# A Situation the speaker knows about.
	for sit: Dictionary in store.open_situations():
		if told >= 3:
			break
		if mem.was_told(npc, int(sit.event)):
			continue
		var knows: bool = not store.info_row(npc, int(sit.causes[0])).is_empty() or npc in sit.wanting
		if not knows:
			continue
		var cs := c.duplicate(true)
		cs.situation = _situation_ctx(sit, npc)
		_line(lines, npc, _say(cs, "rumour.situation", _seed(npc, "situation", int(sit.id)), player_id), "rumour", "afraid" if String(E.SITUATION_KINDS[int(sit.kind)]) in ["threat", "siege", "fire"] else "")
		mem.mark_told(npc, int(sit.event))
		told += 1
	if told == 0:
		_line(lines, npc, _say(c, "rumour.none", _seed(npc, "rumour_none"), player_id), "topic")


const FATE_KINDS: Array[StringName] = [&"Succession", &"RealmFell", &"Plague"]
const FEEL_OF_FATE := {"coup": "sly", "claim": "sly", "fallen": "stern", "plague": "afraid", "heir": "sad"}


## The first of the town's fates (TownFates) this speaker has not told this player; `unasked`: only one they bring up.
func _fate_untold(player_id: int, npc: int, unasked := false) -> Dictionary:
	if not fates_fn.is_valid():
		return {}
	var mem := memory(player_id)
	for f: Dictionary in fates_fn.call():
		if not mem.was_told(npc, -int(f.event)) and (not unasked or TownFates.brings_up(npc, f)):
			return f
	return {}


## Tells it, once to each listener (kept in the player's memory under the Chronicle event's number, negated: the
## people's own events count up from 1).
func _tell_fate(player_id: int, npc: int, c: Dictionary, f: Dictionary, lines: Array, kind: String) -> void:
	var cc := c.duplicate(true)
	cc.fate = f
	var n := lines.size()
	_line(lines, npc, _say(cc, "fate.%s" % String(f.line), _seed(npc, "fate", int(f.event)), player_id, {"quirk_tics": false, "address": false}), kind, String(FEEL_OF_FATE.get(String(f.what), "")))
	if lines.size() > n:
		lines[n]["fate"] = int(f.event)
		lines[n]["fresh"] = true
	memory(player_id).mark_told(npc, -int(f.event))


## Who the speaker can talk about, the most worth telling first (play review item 17): the people they hold an edge to
## (by how strongly and how well they know them), then, when those are few, the town's others the speaker has only
## heard of, the most talked-about nature first (the strongest trait). Living, not players, not the speaker; at most 6.
func _people_known(npc: int, _c: Dictionary) -> Array:
	var rs: Array = []
	for r: Dictionary in store.relationships(npc):
		var to := int(r.to)
		if not store.is_player(to) and store.persons.has(to) and (int(store.persons[to].flags) & E.P_ALIVE) != 0:
			rs.append(r)
	rs.sort_custom(func(a, b):
		var va := absi(int(a.opinion)) * int(a.familiarity)
		var vb := absi(int(b.opinion)) * int(b.familiarity)
		return va > vb if va != vb else int(a.to) < int(b.to))
	var out: Array = []
	for r in rs.slice(0, 6):
		out.append(int(r.to))
	if out.size() >= 3:
		return out
	var town: Array = []
	for id: int in store.persons.keys():
		var p: Dictionary = store.persons[id]
		if id == npc or out.has(id) or store.is_player(id) or store.is_visitor(id) or (int(p.flags) & E.P_ALIVE) == 0:
			continue
		var best := 0
		for tv in (p.get("traits", []) as Array):
			best = maxi(best, absi(int(tv)))
		town.append([best, R.mix64(npc ^ (id << 3)) & 0xFFFF, id])
	town.sort_custom(func(a, b): return a[0] > b[0] if a[0] != b[0] else (a[1] < b[1] if a[1] != b[1] else a[2] < b[2]))
	for t in town:
		if out.size() >= 6:
			break
		out.append(int(t[2]))
	return out


func _people_menu(npc: int, c: Dictionary, who: Array = []) -> Array:
	if who.is_empty():
		who = _people_known(npc, c)
	var m: Array = []
	for id in who.slice(0, 5):
		m.append({"id": "people:%d" % int(id), "label": store.display_name(int(id))})
	m.append({"id": "topic:menu", "label": _label(c, "menu.back", "Ask about something else.")})
	m.append({"id": "farewell", "label": _label(c, "menu.farewell", "Farewell")})
	return m


## Whether anybody spoke to this player of `subj` today.
func mem_heard_of(player_id: int, subj: int) -> bool:
	return bool(memory(player_id).heard_today("subject", subj))


## The pool that tells `subj`'s nature with its reason (ledger V126): a child's view, the resident's own lines, else anybody's
## by trait, habit and deed.
func trait_symbol(c: Dictionary, subj: int) -> String:
	if String(c.speaker.age_band) == "child" and grammar.has_symbol("people.by_child"):
		return "people.by_child"
	var own := "people.known.%s" % String((store.extra.get(subj, {}) as Dictionary).get("key", ""))
	return own if grammar.has_symbol(own) and grammar.any_holds(own, c) else "people.trait_gossip"


## One line about `subj` in the speaker's voice: by their bond, or their opinion; someone the speaker holds no edge to
## is spoken of by what the town says of their nature (the trait gossip), or else as a stranger. `gossip`: the opening
## line of "Tell me about someone", so the town's talk of a nature is preferred to "Can't say I know them well".
func _topic_person(player_id: int, npc: int, subj: int, c: Dictionary, lines: Array, gossip: bool = false) -> void:
	c.subject = Ctx.subject(store, npc, subj)
	memory(player_id).note_fragment("subject", subj)
	var nature := trait_symbol(c, subj)
	var sym := ""
	var bond := String(c.subject.bond)
	var by_bond: Dictionary = {"spouse": "people.spouse", "kin": "people.kin", "lover": "people.lover", "rival": "people.rival",
		"mentor": "people.mentor", "debt": "people.debt", "liege": "people.liege", "oath": "people.oath"}
	var known: bool = not (store.rel(npc, subj) as Dictionary).is_empty()
	if bond != "" and by_bond.has(bond):
		sym = by_bond[bond]
	elif int(c.subject.opinion) >= 30:
		sym = "people.likes"
	elif int(c.subject.opinion) <= -30 and not (String(c.subject.role) == "role.criminal" and String(c.subject.pole) != ""):
		sym = "people.dislikes"              # (of an outlaw they say what he is known for)
	elif (not known or gossip or String(c.subject.role) == "role.criminal") and String(c.subject.pole) != "":
		sym = nature
	else:
		sym = "people.neutral"
	# A secret lover is not discussed as a lover with strangers.
	var denied := false
	if bond == "lover" and "secret(lover)" in c.speaker.quirks and int(c.rel.familiarity) < 160:
		sym = "people.likes"
		denied = true
	# and the face knows it
	var feel := "lying" if denied else String({"people.rival": "stern", "people.dislikes": "disgust", "people.likes": "pleased", "people.lover": "joy", "people.spouse": "pleased", "people.debt": "weary"}.get(sym, ""))
	_line(lines, npc, _say(c, sym, _seed(npc, "people", subj), player_id, {"quirk_tics": false} if sym == nature else {}), "topic", feel)
	if sym != nature and int(store.rel(npc, subj).get("familiarity", 0)) >= 120 and String(c.subject.pole) != "":
		_line(lines, npc, _say(c, nature, _seed(npc, "pole", subj), player_id, {"quirk_tics": false, "or_silent": true}), "topic")
	var tie := PeopleTies.line(store, npc, subj, _seed(npc, "tie", subj)) if not denied else ""      # cloud MQ (G049): and whom they get on with, or do not
	if tie != "":
		_line(lines, npc, tie, "topic")


func _topic_self(player_id: int, npc: int, c: Dictionary, lines: Array) -> void:
	_line(lines, npc, _say(c, "self.role", _seed(npc, "self_role"), player_id), "topic")
	var visible := false
	for q in store.quirk_tokens(npc):
		var qi: int = store.quirk_index(q)
		if bool(store.quirk_reg[qi].get("visible", false)):
			visible = true
	if visible:
		_line(lines, npc, _say(c, "quirk.self", _seed(npc, "self_quirk"), player_id, {"quirk_tics": false, "or_silent": true}), "topic")
	if String((c.speaker as Dictionary).get("ambition_line", "")) != "":
		_line(lines, npc, String(c.speaker["ambition_line"]), "topic")
		return
	var last := PeopleAmbitions.lately(store, npc)
	if not last.is_empty() and grammar.has_symbol("self.ambition_done"):
		var won := E.EVENT_KINDS[int(last.kind)] == &"AmbitionFulfilled"
		c.fact = Ctx.fact(store, npc, store.info_row(npc, int(last.id)), player_id, grammar)
		_line(lines, npc, _say(c, "self.ambition_done" if won else "self.ambition_lost", _seed(npc, "self_amb", int(last.id)), player_id, {"quirk_tics": false}),
			"topic", "pleased" if won else "weary")
		return
	var amb: bool = grammar.pole_value(c, "ambitious") >= 30 or not PeopleAmbitions.of(store, npc).is_empty()
	var wish := "self.child_wish" if String(c.speaker.age_band) == "child" and grammar.has_symbol("self.child_wish") else ("self.ambition" if amb else "self.content")
	_line(lines, npc, _say(c, wish, _seed(npc, "self_amb"), player_id, {"quirk_tics": false}), "topic")


func _topic_deeds(player_id: int, npc: int, c: Dictionary, lines: Array) -> void:
	var rows := _about_player_rows(player_id, npc)
	if rows.is_empty():
		_line(lines, npc, _say(c, "deeds.none", _seed(npc, "deeds_none"), player_id), "topic")
		return
	_line(lines, npc, _say(c, "deeds.intro", _seed(npc, "deeds_intro"), player_id, {"transforms": false}), "topic")
	for r in rows.slice(0, 3):
		var told := deed_line(player_id, npc, r, c)
		_line(lines, npc, told, "deed", _deed_feel)
		memory(player_id).mark_told(npc, int(r.event))


## True when the town has a trouble to talk of (TownStory.live_matters: coming, here, easing or lately over).
func _town_troubled() -> bool:
	var st: Variant = store.get(&"town_story")
	return st is Dictionary and TownStory.live_matters(st, int(store.tick)).any(func(m: Dictionary) -> bool: return Town.has_words(grammar, m))


## True when that trouble is more than a good or a lean season.
func _town_in_trouble() -> bool:
	var st: Variant = store.get(&"town_story")
	return st is Dictionary and TownStory.live_matters(st, int(store.tick)).any(func(m: Dictionary) -> bool:
		return not (String(m.get("reason", "")) in ["plenty", "want"]) and String(m.get("stage", "")) in ["here", "coming"])


## "How are things here?": the matter this speaker cares most about, then what they know the player did about it.
func _topic_town(player_id: int, npc: int, lines: Array) -> void:
	var mem := memory(player_id)
	var ov := overrides_for(player_id)
	var tl: Dictionary = Town.line(store, grammar, npc, player_id, "talk", _seed(npc, "town_talk", int(store.tick) / 60), mem, ov)
	if tl.is_empty():
		return
	_line(lines, npc, String(tl.text), "topic")
	var dl: Dictionary = Town.deed_line(store, grammar, npc, player_id, {"reason": String(tl.reason), "stage": String(tl.stage)},
		_seed(npc, "town_deed", player_id), mem, ov)
	if not dl.is_empty():
		_line(lines, npc, String(dl.text), "town")


## "What do you make of the rulers here?" (topics.json `ruler`; cloud PR): who rules in this world and how, then what
## it means to the speaker: the war, a law the realm keeps, or their own opinion of the ruler; then what they fear or
## how people get on here. A timid soul under harsh law says nothing.
func _topic_ruler(player_id: int, npc: int, c: Dictionary, lines: Array) -> void:
	var w: Dictionary = c.get("world", {})
	var tr: Array = store.persons.get(npc, {}).get("traits", [])
	var bold := int(tr[0]) if not tr.is_empty() else 0
	if float(c.politics.law_harshness) >= 1.4 and bold <= -20:
		_line(lines, npc, _say(c, "politics.fear_to_speak", _seed(npc, "ruler_fear"), player_id), "topic")
		return
	var sym := "world.rule.%s" % String(w.get("rule", "crown"))
	_line(lines, npc, _say(c, sym if grammar.has_symbol(sym) else "world.rule.crown", _seed(npc, "ruler"), player_id, {"quirk_tics": false}), "topic")
	var second := ""
	if String(w.get("rule", "")) == "vast" and String(w.get("hold", "")) == "shaky":
		second = "world.hold.shaky"
	elif int(w.get("wars", 0)) > 0:
		second = "politics.war"
	elif String(w.get("far_a", "")) != "":
		second = "world.far_war"
	elif not (c.place.policies as Array).is_empty():
		second = "politics.policy"
	elif String(w.get("rule", "")) != "none":
		if String(w.get("hold", "")) != "" and (_seed(npc, "ruler_hold") % 3) == 0:
			second = "world.hold.%s" % String(w["hold"])
		else:
			second = "politics.ruler_praise" if float(c.settlement.unrest) < 0.3 and (_seed(npc, "ruler_view") & 1) == 0 else "politics.ruler_complain"
	if second != "":
		_line(lines, npc, _say(c, second, _seed(npc, "ruler_second"), player_id, {"quirk_tics": false}), "topic")
	_line(lines, npc, _say(c, "world.fear" if (_seed(npc, "ruler_third") & 1) == 0 else "world.ways", _seed(npc, "ruler_world"), player_id, {"quirk_tics": false}), "topic")


## "What lies down the road?", asked in an inn of the wide country: the city by name and quarter; where these parts have none, that,
## and which place is the nearest thing to one, in the voice of who rules here (world.far.none.<rule>); then the other great place.
func _topic_road(player_id: int, npc: int, c: Dictionary, lines: Array) -> void:
	var w: Dictionary = c.get("world", {})
	var sym := "world.far.here" if bool(w.get("far_here", false)) else "world.far.city"
	if not bool(w.get("far_real", false)):
		sym = "world.far.none.%s" % String(w.get("rule", "crown"))
		if bool(w.get("far_here", false)):
			sym = "world.far.none_here"
		elif not grammar.has_symbol(sym):
			sym = "world.far.none.crown"
	_line(lines, npc, _say(c, sym, _seed(npc, "road"), player_id, {"quirk_tics": false}), "topic")
	if String(w.get("far_town", "")) != "":
		_line(lines, npc, _say(c, "world.far.town", _seed(npc, "road_town"), player_id, {"quirk_tics": false}), "topic")


func _topic_prices(player_id: int, npc: int, c: Dictionary, lines: Array) -> void:
	# A shopkeeper first says what the town's trouble does to prices (TownTalk town.price.<reason>).
	if _town_troubled():
		var tl: Dictionary = Town.line(store, grammar, npc, player_id, "prices", _seed(npc, "town_prices", int(store.tick) / 60), memory(player_id), overrides_for(player_id))
		if not tl.is_empty() and String(tl.symbol) != "town.price.quiet":
			_line(lines, npc, String(tl.text), "topic")
	var live: Dictionary = price_board_fn.call() if price_board_fn.is_valid() else {}
	if not live.is_empty() and not (live.get("goods", []) as Array).is_empty():
		_topic_prices_live(player_id, npc, c, lines, live)
		return
	# No live board: what the speaker has heard (a PriceShock fact), with no invented numbers.
	for r: Dictionary in store.info_of(npc):
		var ev: Dictionary = store.events.get(int(r.event), {})
		if ev.is_empty() or E.EVENT_KINDS[int(ev.kind)] != &"PriceShock":
			continue
		var f := Ctx.fact(store, npc, r, player_id, grammar)
		c.price = {"good": f.good, "delta_pct": "sharply"}
		if f.has("cause"):
			var why := Ctx.price_cause(grammar, String((f.cause as Dictionary).get("kind", "")), String((f.cause as Dictionary).get("place", "")))
			if not why.is_empty():
				c.price.cause = (f.cause as Dictionary).merged(why, true)
		_line(lines, npc, _say(c, "prices.up", _seed(npc, "prices", int(r.event)), player_id), "topic")
		return
	c.price = {"good": "drink", "delta_pct": 0}
	_line(lines, npc, _say(c, "prices.stable", _seed(npc, "prices"), player_id), "topic")


## The Prices topic on the Chronicle's board: the good that moved most (its change against the smoothed price, its
## price now, the event behind it), then where the good cheapest here fetches most among the neighbours.
func _topic_prices_live(player_id: int, npc: int, c: Dictionary, lines: Array, live: Dictionary) -> void:
	var goods: Array = live.goods
	var g: Dictionary = goods[clampi(int(live.get("mover", 0)), 0, goods.size() - 1)]
	var delta := int(g.get("delta_pct", 0))
	c.price = {"good": String(g.good), "now": int(g.get("now_cp", 0)), "base": int(g.get("base_cp", 0)),
		"delta_pct": "%d%%" % absi(delta), "cheap_good": String(live.get("cheap_good", "")),
		"dear_place": String(live.get("dear_place", ""))}
	if String(g.get("cause_kind", "")) != "":
		var cause := Ctx.price_cause(grammar, String(g.cause_kind), String(g.get("cause_place", "")), delta >= 10 or (delta > -10 and String(g.get("band", "fair")) != "glut"))
		if not cause.is_empty():
			c.price.cause = cause
	var band := String(g.get("band", "fair"))
	var sym := "prices.stable"
	if delta >= 10:
		sym = "prices.up"
	elif delta <= -10:
		sym = "prices.down"
	elif band == "scarce":
		sym = "prices.scarce"
	elif band == "glut":
		sym = "prices.glut"
	var line := _say(c, sym, _seed(npc, "prices", delta), player_id)
	if sym != "prices.stable":
		c.price.now_said = VoiceWords.money(1) if int(c.price.now) == 1 else "%d %s" % [int(c.price.now), coin_word]
		c.price.base_said = str(int(c.price.base))
		line += " " + _say(c, "prices.figures", _seed(npc, "prices_figures"), player_id, {"transforms": false})
	_line(lines, npc, line, "topic")
	if bool(live.get("dear_place_pays_more", false)) and String(c.price.dear_place) != "" and String(c.price.cheap_good) != "":
		_line(lines, npc, _say(c, "prices.advice", _seed(npc, "prices_advice"), player_id, {"or_silent": true}), "topic")


func _wanted_situation(npc: int) -> Dictionary:
	for sit: Dictionary in store.open_situations():
		if npc in sit.wanting and int(sit.urgency) >= 32768:
			return sit
	return {}


func _situation_ctx(sit: Dictionary, npc: int) -> Dictionary:
	var kind := String(E.SITUATION_KINDS[int(sit.kind)])
	var subj := int(sit.subjects[0])
	var place: Dictionary = store.places.get(int(sit.place), {})
	var days := -1
	if int(sit.due) > 0:
		days = maxi((int(sit.due) - int(store.tick)) / 1440, 0)
	var w0 := int(sit.wanting[0])
	var want := PeopleAmbitions.want(store, String(store.token(int(sit.get("subkind", 0)))), subj, true) if kind == "ambition_blocked" else ""
	return {"kind": kind, "want": want, "subject": store.first_name(subj) if subj != 0 else (store.first_name(w0) + "'s wagons" if kind == "caravan_missing" else "the matter"),
		"place": String(place.get("name", "the road")), "urgency": float(sit.urgency) / 65536.0, "days_left": days,
		"due_day": "the %dth" % (days + 3), "stakes": float(sit.stakes) / 65536.0, "giver_lies": false, "twist": "none",
		"reward": "20 crowns", "giver": store.first_name(w0) if w0 != 0 else "the reeve", "giver_place": "tavern",
		"rival": "Brannoc", "solver": "someone", "subject_bond": "", "failed": false}


func _topic_work(player_id: int, npc: int, c: Dictionary, lines: Array) -> void:
	var sit := _wanted_situation(npc)
	if sit.is_empty():
		_line(lines, npc, _say(c, "request.nothing", _seed(npc, "work_none"), player_id), "topic")
		return
	c.situation = _situation_ctx(sit, npc)
	var sym := "request.kind.%s" % String(c.situation.kind)
	_line(lines, npc, _say(c, sym if grammar.has_symbol(sym) else "request.offer", _seed(npc, "work", int(sit.id)), player_id), "request")
	_line(lines, npc, _say(c, "request.urgency", _seed(npc, "urgency", int(sit.id)), player_id, {"quirk_tics": false}), "request")


func _topic_why(player_id: int, npc: int, c: Dictionary, sess: Dictionary, lines: Array) -> void:
	var lf: Dictionary = sess.get("last_fact", {})
	var cause := int(lf.get("cause_event", 0))
	var row: Dictionary = store.info_row(npc, cause)
	var known: Dictionary = Ctx.fact(store, npc, store.info_row(npc, int(lf.event)), player_id, grammar) if cause != 0 and not row.is_empty() else {}
	var of: Dictionary = known.get("cause", {})
	var who_and_whom := String(of.get("kind", "")).begins_with("deed.") and not [0, npc].has(int(of.get("agent_id", 0))) and int(of.get("victim_id", 0)) != 0
	if not of.is_empty() and not who_and_whom:       # a thing nobody did to anybody by name: whole sentences for the kind, or nothing known
		c.fact = known
		var sym := "why.event" if grammar.has_symbol("why.event") and grammar.any_holds("why.event", c) else "why.guess.default"
		_line(lines, npc, _say(c, sym, _seed(npc, "why", cause), player_id), "why")
	elif not of.is_empty():
		c.fact = known
		_line(lines, npc, _say(c, "why.known", _seed(npc, "why", cause), player_id), "why")
	else:
		var g := "why.guess.default"
		for pole in ["pious", "profane", "greedy", "cruel", "fickle", "timid"]:
			if grammar.pole_value(c, pole) >= 40 and grammar.has_symbol("why.guess.%s" % pole):
				g = "why.guess.%s" % pole
				break
		_line(lines, npc, _say(c, g, _seed(npc, "why_guess"), player_id), "why")
	sess.last_fact = {}


# ---------------------------------------------------------------- attitudes (attitudes.json)

## p(success) = clamp(0.5 + score/200, 0.03, 0.97) / dialogue.persuasion_difficulty (attitudes.json doc).
func attitude_score(verb: String, player_id: int, npc: int, c: Dictionary, extra: Dictionary = {}) -> float:
	var score := 0.0
	for t: Array in attitude_terms(verb, player_id, npc, c, extra):
		score += float(t[1])
	return score


## What the score of `verb` is made of: [["offset", -35], ["speech", 13.5], ["opinion", 9] ...], the table's own terms.
func attitude_terms(verb: String, player_id: int, _npc: int, c: Dictionary, extra: Dictionary = {}) -> Array:
	var spec: Dictionary = {}
	for v: Dictionary in attitudes.get("verbs", []):
		if String(v.id) == verb:
			spec = v
	if spec.is_empty():
		return []
	var pl: Dictionary = store.persons[player_id]
	var vars := {"speech": speech_of(player_id), "arms": skilled(player_id, ARMS), "sleight": skilled(player_id, SLEIGHT), "presence": float(pl.attributes[3]), "might": float(pl.attributes[0]),
		"wits": float(pl.attributes[2]), "opinion": float(c.rel.opinion), "fame": float(c.listener.fame),
		"infamy": float(c.listener.infamy), "armed": bool(c.listener.armed), "party_size": 0.0,
		"familiarity": float(c.rel.familiarity), "r": float(extra.get("r", 1.0)),
		"bribe_against_liege": String(c.speaker.role) in ["role.guard", "role.soldier"]}   # he is sworn to the lord whose law it is
	var out: Array = [["offset", float(spec.score.get("offset", 0))]]
	for term: Dictionary in spec.score.get("terms", []):
		out.append([String(term.from), _term(String(term.from), vars, c) * float(term.w)])
	return out


## The attitude verbs' "speech" (0..100): what anybody has (30), and the player's charm on top (SkillBook, learnt by talking).
## With no book it is 30, as before.
const SPEECH_BASE := 30.0
const SPEECH_FULL_AT := 200.0


func speech_of(player_id: int) -> float:
	var sl := int(store.slot_of(player_id)) if skill_book != null and store.has_method(&"slot_of") else -1
	if sl < 0 or not skill_book.has_slot(sl):
		return SPEECH_BASE
	return clampf(SPEECH_BASE + (100.0 - SPEECH_BASE) * float(skill_book.level(sl, "charm")) / SPEECH_FULL_AT, SPEECH_BASE, 100.0)


## What the threat and the bribe read beside it (0..100, the best of `skills`; 0 with no book): a threat is believed of somebody
## who can plainly carry it out, a bribe taken from one who knows how it is done.
const ARMS: Array[String] = ["blade", "heavy", "polearm", "short", "ranged", "unarmed"]
const SLEIGHT: Array[String] = ["roguery"]


func skilled(player_id: int, skills: Array[String]) -> float:
	var sl := int(store.slot_of(player_id)) if skill_book != null and store.has_method(&"slot_of") else -1
	if sl < 0 or not skill_book.has_slot(sl):
		return 0.0
	return clampf(100.0 * float(skills.map(func(k: String) -> int: return int(skill_book.level(sl, k))).max()) / SPEECH_FULL_AT, 0.0, 100.0)


func _term(expr: String, vars: Dictionary, c: Dictionary) -> float:
	expr = expr.strip_edges()
	var q := expr.find(" ? ")
	if q > 0:
		var cond := expr.substr(0, q)
		var rest := expr.substr(q + 3)
		var a := rest.get_slice(" : ", 0)
		var b := rest.get_slice(" : ", 1)
		var ok := false
		if vars.has(cond):
			ok = bool(vars[cond])
		else:
			ok = grammar.eval_pred(cond, c)
		return _term(a if ok else b, vars, c)
	if expr.begins_with("log2("):
		var inner := expr.substr(5, expr.find(")") - 5)
		var mul := expr.substr(expr.find(")") + 1).strip_edges()
		var v := log(maxf(_term(inner, vars, c), 0.01)) / log(2.0)
		if mul.begins_with("*"):
			v *= mul.substr(1).strip_edges().to_float()
		return v
	if " * " in expr:
		var parts := expr.split(" * ")
		return _term(parts[0], vars, c) * _term(parts[1], vars, c)
	if " / " in expr:
		var p2 := expr.split(" / ")
		var den := _term(p2[1], vars, c)
		return _term(p2[0], vars, c) / den if den != 0.0 else 0.0
	if expr.is_valid_float():
		return expr.to_float()
	if vars.has(expr):
		var v2: Variant = vars[expr]
		return (1.0 if v2 else 0.0) if v2 is bool else float(v2)
	if expr in grammar.POLES:
		return float(maxi(grammar.pole_value(c, expr), 0))
	if expr == "conversation.strikes":
		return float(c.conversation.strikes)
	if expr.begins_with("("):
		return _term(expr.trim_prefix("(").trim_suffix(")"), vars, c)
	return 0.0


func attitude_p(verb: String, player_id: int, npc: int, c: Dictionary, extra: Dictionary = {}) -> float:
	var s := attitude_score(verb, player_id, npc, c, extra) + float(extra.get("add", 0.0))
	var diff := maxf(float(store.knob("dialogue.persuasion_difficulty", 1.0)), 0.01)
	var p := clampf(clampf(0.5 + s / 200.0, 0.03, 0.97) / diff, 0.0, 1.0)
	# cloud SK: a charm perk adds to the chance of its own verb (never past 0.97 unless it already was).
	var add := sk_fx(player_id, "charm.persuade_add", 0.0) if verb == "charm" else (sk_fx(player_id, "charm.threaten_add", 0.0) if verb == "threaten" else 0.0)
	if add > 0.0:
		p = clampf(p + add, 0.0, maxf(p, 0.97))
	return p


## Cloud SK: a skill-tree key's value for the slot of Person `player_id` (`ident` without a book or a slot).
func sk_fx(player_id: int, key: String, ident: float) -> float:
	if skill_book == null:
		return ident
	var sl := int(store.slot_of(player_id)) if store.has_method(&"slot_of") else -1
	return skill_book.fx(sl, key) if sl >= 0 and skill_book.has_slot(sl) else ident


func _witnesses(agent: int, target: int) -> Array:
	if witness_fn.is_valid():
		return witness_fn.call(agent, target)
	return venue_witnesses(agent, target)


func venue_witnesses(agent: int, target: int) -> Array:
	var out: Array = []
	for id in store.people_at(store.venue):
		if id == agent or id == target or store.is_player(id):
			continue
		if StringName(store.schedule.get(id, {}).get("activity", "")) == &"sleep":
			continue
		out.append(id)
	return out


## What `verb` would be about with this one now (stake_fn), {} when nothing, or when they have said no this talk.
func _stake(player_id: int, npc: int, verb: String, sess: Dictionary) -> Dictionary:
	if not stake_fn.is_valid() or sess.has("no_" + verb):
		return {}
	return (stake_fn.call(player_id, npc) as Dictionary).get(verb, {})


## Whoever is this honest is insulted by coin and takes none, whatever the luck and whatever it is for.
const INSULTED := 60


## The chance that they agree to keep quiet. Coin: the asking price is already fair, so more of it than four days'
## living adds nothing; an honest one is hard to buy, harder over a grave crime or one done to them. Fear: Threaten's own.
func silence_p(verb: String, player_id: int, npc: int, c: Dictionary, st: Dictionary) -> float:
	if verb != "bribe":
		return attitude_p(verb, player_id, npc, c)
	if grammar.pole_value(c, "honest") >= INSULTED:           # not for silence either: he refused a purse, and a second one about the first
		return 0.0
	var income := maxf(float(store.persons[npc].wealth) / 65536.0 / 30.0, 0.5)
	var add := -0.6 * float(maxi(grammar.pole_value(c, "honest"), 0)) - (20.0 if bool(st.get("grave", false)) else 0.0) - (10.0 if bool(st.get("victim", false)) else 0.0)
	return attitude_p(verb, player_id, npc, c, {"r": minf(float(st.price) / income, 4.0), "add": add})


## "Silencing a witness" (docs/cloud/x/law.md): Bribe and Threaten when they are about what this one knows. Taken, the
## deed carries the crimes they will keep quiet about (PeopleSim.apply_deed). Refused, an honest one or a guard, and
## anyone threatened, tells the watch: a crime of its own. The answer is the same all day, so asking again is no new throw.
func _silence(player_id: int, npc: int, verb: String, st: Dictionary, c: Dictionary, sess: Dictionary, lines: Array) -> bool:
	var pays := verb == "bribe"
	var coin := int(st.price) if pays else 0
	if pays and int(store.persons[player_id].wealth) < coin * E.FX_ONE:
		_line(lines, npc, _say(c, "haggle.no_coin", _seed(npc, "nocoin"), player_id), "attitude")
		return false
	var p := silence_p(verb, player_id, npc, c, st)
	var ok := R.Local.new(_seed(npc, "silence_" + verb, int(st.events[0]), player_id)).unit() < p
	attitude_seq += 1
	last_attitude = {"seq": attitude_seq, "verb": verb, "ok": ok, "npc": npc, "player": player_id, "p": p}
	var watch := String(c.speaker.role) in ["role.guard", "role.soldier"]
	var honest: int = grammar.pole_value(c, "honest")
	var told := not ok and (not pays or watch or honest >= 30)
	var ends := false
	var sym := "attitude.bribe.taken" if pays else "attitude.threaten.cowed"
	var feel := "sly" if pays else "afraid"
	if not ok:
		if pays:
			sym = "attitude.bribe.insulted" if told else "attitude.bribe.refused"
			feel = "angry" if told else "stern"
		elif watch:
			sym = "attitude.threaten.arrest"
			feel = "stern"
		else:
			ends = grammar.pole_value(c, "timid") >= 50
			sym = "attitude.threaten.flees" if ends else "attitude.threaten.defiant"
			feel = "afraid" if ends else "angry"
		sess["no_" + verb] = true
	_line(lines, npc, _say(c, sym, _seed(npc, sym, int(sess.turn)), player_id), "attitude", feel)
	if ok or told:
		var d := {"kind": "Bribe" if pays else "Threaten", "subkind": "silence" if ok else "refused", "agent": player_id, "targets": [npc],
			"place": store.venue, "magnitude": 0.3 if pays else 0.3 + 0.5 * float(c.listener.infamy), "payload": [coin if ok else 0, 0],
			"witnesses": _witnesses(player_id, npc) + ([npc] if told else []), "trace": 2 if told else 1, "cause": int(st.events[0]),
			"slot": store.slot_of(player_id)}
		if ok:
			d["silences"] = (st.events as Array).duplicate()
		store.submit_deed(d)
	if silence_fn.is_valid():
		_line(lines, 0, String(silence_fn.call(player_id, npc, verb, ok, told, st)), "law")
	return ends or (not ok and _strike(player_id, npc, c, sess, lines))


## A failed try is a strike; at the last the speaker has had enough. True when that ends the talk.
func _strike(player_id: int, npc: int, c: Dictionary, sess: Dictionary, lines: Array) -> bool:
	sess.strikes = int(sess.strikes) + 1
	if int(sess.strikes) < int(attitudes.get("strikes", {}).get("max", 3)) + int(sk_fx(player_id, "charm.patience_add", 0.0)):  # cloud SK
		return false
	c.refusal = {"reason": "fed_up"}
	_line(lines, npc, _say(c, "refusal.fed_up", _seed(npc, "fed_up"), player_id), "refusal", "angry")
	return true


## Returns true if the conversation ends.
func _attitude(player_id: int, npc: int, verb: String, c: Dictionary, sess: Dictionary, lines: Array) -> bool:
	var about := _stake(player_id, npc, verb, sess)
	if not about.is_empty():
		return _silence(player_id, npc, verb, about, c, sess, lines)
	var rng := R.Local.new(_seed(npc, "persuade_" + verb, int(sess.turn), player_id))   # dialogue.persuasion (local)
	var roll := rng.unit()
	var coin := 10
	var income := maxf(float(store.persons[npc].wealth) / 65536.0 / 30.0, 0.5)
	var p := attitude_p(verb, player_id, npc, c, {"r": coin / income})
	var ok := roll < p
	if verb == "bribe" and grammar.pole_value(c, "honest") >= INSULTED:
		ok = false   # one whom the offer insults (below) does not take it, whatever the luck
	attitude_seq += 1   # cloud SK: learning by doing reads the newest try
	last_attitude = {"seq": attitude_seq, "verb": verb, "ok": ok, "npc": npc, "player": player_id, "p": p}
	var pol := func(name: String) -> int: return grammar.pole_value(c, name)
	match verb:
		"charm":
			if ok:
				_line(lines, npc, _say(c, "attitude.charm.ok", _seed(npc, "charm_ok", int(sess.turn)), player_id), "attitude", "joy")
				_converse(player_id, npc, 4, roundi(float(40 + 40 * 30 / 100) * sk_fx(player_id, "charm.opinion_mult", 1.0)))  # cloud SK
			else:
				var sym := "attitude.charm.seen_through" if pol.call("honest") >= 40 else "attitude.charm.fail"
				if roll > 0.95 and pol.call("cruel") >= 40:
					sym = "attitude.charm.mocked"
				_line(lines, npc, _say(c, sym, _seed(npc, "charm_fail", int(sess.turn)), player_id), "attitude", "laugh" if sym == "attitude.charm.mocked" else ("stern" if sym == "attitude.charm.seen_through" else "bored"))
				_converse(player_id, npc, 2, -50)
		"bribe":
			if int(store.persons[player_id].wealth) < coin * E.FX_ONE:
				last_attitude["ok"] = false   # cloud SK: no coin, no try
				_line(lines, npc, _say(c, "haggle.no_coin", _seed(npc, "nocoin"), player_id), "attitude")
				return false
			if ok:
				_line(lines, npc, _say(c, "attitude.bribe.taken", _seed(npc, "bribe_ok", int(sess.turn)), player_id), "attitude", "sly")
				store.submit_deed({"kind": "Bribe", "agent": player_id, "targets": [npc], "place": store.venue, "magnitude": 0.3,
					"payload": [coin, 0], "witnesses": _witnesses(player_id, npc), "attribution": 0, "slot": store.slot_of(player_id)})
			else:
				var sym2 := "attitude.bribe.insulted" if pol.call("honest") >= INSULTED else "attitude.bribe.refused"
				_line(lines, npc, _say(c, sym2, _seed(npc, "bribe_fail", int(sess.turn)), player_id), "attitude", "angry" if sym2 == "attitude.bribe.insulted" else "stern")
				if pol.call("honest") >= INSULTED:
					# The attempt becomes a witnessed Bribe Deed (no coin moves).
					store.submit_deed({"kind": "Bribe", "subkind": "refused", "agent": player_id, "targets": [npc], "place": store.venue,
						"magnitude": 0.3, "payload": [0, 0], "witnesses": _witnesses(player_id, npc) + [npc], "trace": 2,
						"slot": store.slot_of(player_id)})
		"threaten":
			var sym3 := "attitude.threaten.cowed" if ok else "attitude.threaten.defiant"
			var ends := false
			if not ok:
				if String(c.speaker.role) in ["role.guard", "role.soldier"]:
					sym3 = "attitude.threaten.arrest"
				elif pol.call("hot") >= 50 and pol.call("bold") >= 30:
					sym3 = "attitude.threaten.fight"
					ends = true
					outcome.emit(player_id, npc, "combat")
				elif pol.call("timid") >= 50:
					sym3 = "attitude.threaten.flees"
					ends = true
			_line(lines, npc, _say(c, sym3, _seed(npc, "threat", int(sess.turn)), player_id), "attitude", "afraid" if sym3 in ["attitude.threaten.cowed", "attitude.threaten.flees"] else ("stern" if sym3 == "attitude.threaten.arrest" else "angry"))
			store.submit_deed({"kind": "Threaten", "agent": player_id, "targets": [npc], "place": store.venue,
				"magnitude": 0.3 + 0.5 * float(c.listener.infamy), "payload": [0, 0], "witnesses": _witnesses(player_id, npc),
				"trace": 2 if sym3 == "attitude.threaten.flees" else 1, "slot": store.slot_of(player_id)})
			if ends:
				return true
	return not ok and _strike(player_id, npc, c, sess, lines)


# ---------------------------------------------------------------- arrest (crime chain: guard response)

func _arrest_open(player_id: int, npc: int, sess: Dictionary, goal: Dictionary) -> Dictionary:
	var fine := int(arrest_fine_fn.call(player_id, int(goal.cause))) if arrest_fine_fn.is_valid() else arrest_fine(int(goal.cause))
	var charge := String(arrest_charge_fn.call(player_id, int(goal.cause))) if arrest_charge_fn.is_valid() else ""
	if charge == "":
		charge = Judge.charge_word(store, store.events.get(int(goal.cause), {}))
	sess.arrest = {"cause": int(goal.cause), "fine": fine, "charge": charge}
	var c := _ctx(player_id, npc, sess)
	var row: Dictionary = store.info_row(npc, int(goal.cause))
	c.fact = Ctx.fact(store, npc, row if not row.is_empty() else {"event": int(goal.cause), "hops": 1, "confidence": 200}, player_id, grammar)
	var lines: Array = []
	_line(lines, npc, _say(c, "threat.arrest", _seed(npc, "arrest", int(goal.cause)), player_id, {"quirk_tics": false}), "threat", "stern")
	# Whatever way he puts it, he says what the fine is for.
	if charge != "" and not String((lines.back() as Dictionary).text if not lines.is_empty() else "").contains(charge):
		_line(lines, npc, _say(c, "threat.charge", _seed(npc, "charge", int(goal.cause)), player_id, {"transforms": false}), "threat", "stern")
	var menu: Array = []
	# A life is not bought off at a guard's hand. In the valley the charge sheet says so (arrest_life) and the card shows the row shut;
	# Marta's old room has no sheet: there the warrant's own deed decides, and the row is not offered.
	var life := arrest_life if arrest_fine_fn.is_valid() else int((store.events.get(int(goal.cause), {}) as Dictionary).get("deed_kind", -1)) == E.deed_kind(&"Kill")
	sess.arrest["life"] = life
	if not life or arrest_fine_fn.is_valid():
		menu.append({"id": "arrest:pay", "label": "Pay the fine (%d %s)" % [fine, coin_word]})
	menu.append({"id": "arrest:jail", "label": "Go quietly"})
	menu.append({"id": "arrest:resist", "label": "Resist"})
	sess.turn = 1
	return _resp(player_id, npc, lines, menu)


## The fine the watch asks for crime event `cause` (10 coin, and up to 20 more for a grave deed).
func arrest_fine(cause: int) -> int:
	var ev: Dictionary = store.events.get(cause, {})
	return 10 + int(float(ev.get("magnitude", 65536)) / 65536.0 * 20.0)


func _arrest_choice(player_id: int, npc: int, arg: String, c: Dictionary, sess: Dictionary, lines: Array) -> Dictionary:
	var ar: Dictionary = sess.get("arrest", {})
	var fine := int(ar.get("fine", 10))
	if arg == "pay" and bool(ar.get("life", false)):
		return _resp(player_id, npc, lines, [{"id": "arrest:jail", "label": "Go quietly"}, {"id": "arrest:resist", "label": "Resist"}])
	match arg:
		"pay":
			if int(store.persons[player_id].wealth) < fine * E.FX_ONE:
				_line(lines, npc, _say(c, "haggle.no_coin", _seed(npc, "nocoin2"), player_id), "threat")
				return _resp(player_id, npc, lines, [{"id": "arrest:jail", "label": "Go quietly"}, {"id": "arrest:resist", "label": "Resist"}])
			store.submit(player_id, &"pay", {"to": npc, "amount": fine, "reason": "fine"}, 0)
			_line(lines, npc, _say(c, "threat.arrest_choice_pay", _seed(npc, "pay"), player_id), "threat")
			sessions.erase(_key(player_id, npc))
			outcome.emit(player_id, npc, "fined")
			return _resp(player_id, npc, lines, [], true, "fined")
		"jail":
			store.submit_deed({"kind": "Yield", "agent": player_id, "targets": [npc], "place": store.venue, "magnitude": 0.2,
				"payload": [0, 0], "witnesses": _witnesses(player_id, npc), "slot": store.slot_of(player_id)})
			_line(lines, npc, _say(c, "threat.arrest_choice_jail", _seed(npc, "jail"), player_id), "threat")
			sessions.erase(_key(player_id, npc))
			outcome.emit(player_id, npc, "jailed")
			return _resp(player_id, npc, lines, [], true, "jailed")
		_:
			_line(lines, npc, _say(c, "threat.arrest_choice_resist", _seed(npc, "resist"), player_id), "threat", "angry")
			sessions.erase(_key(player_id, npc))
			outcome.emit(player_id, npc, "combat")
			return _resp(player_id, npc, lines, [], true, "combat")


# ---------------------------------------------------------------- helpers

## Journaled follow-up of a conversation turn: familiarity (and opinion from charm) move in the sim.
func _converse(player_id: int, npc: int, fam: int, opinion_pm: int) -> void:
	store.submit(player_id, &"converse", {"npc": npc, "familiarity": fam, "opinion": opinion_pm}, 0)


static func _actor(ev: Dictionary, role: int) -> int:
	for a: Array in ev.get("actors", []):
		if int(a[1]) == role:
			return int(a[0])
	return 0
