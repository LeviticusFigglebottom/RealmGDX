class_name DialogueContext
extends RefCounted
## Builds the grammar context (data/dialogue/context.json `variables`) from read-only store views
## (PersonStore today, ChronicleView later: only person/info/relationships/opinion/event/situation/places are used)
## plus the Bubble's [local] per-player state. Everything here is keyed by the *viewing player's* Person id, never
## a global player: two players asking the same NPC get contexts with their own rel/listener/about_player.

const E := preload("res://people/people_enums.gd")
const Judge := preload("res://people/deed_judge.gd")
const LandOf := preload("res://world/region/land_of.gd")

## How a player looks to the people around them (morphology, kit, how witnesses saw them): the store's per-person
## extras, key "player_look" = {morph: {soot, rot, glow, scars}, armed, armour, wet, bloodied, look_phrase}, written by
## the Bubble when a player joins. It travels with the store's snapshot and delta (MULTIPLAYER_READY rule 1: no
## process-wide per-player state).
static func player_look(store: Object, player_id: int) -> Dictionary:
	return store.extra.get(player_id, {}).get("player_look", {})


static func speaker(store: Object, id: int) -> Dictionary:
	var p: Dictionary = store.persons.get(id, {})
	if p.is_empty():
		return {}
	var ex: Dictionary = store.extra.get(id, {})
	var effects: Array = store.quirk_effects(id)
	var sc: Dictionary = store.schedule.get(id, {})
	var h: int = store.hour_of(store.tick)
	var drunk: bool = StringName(sc.get("activity", "")) == &"drink" and ("vice(drink)" in effects) and (h >= 21 or h < 4)
	var wealth := int(p.wealth) / E.FX_ONE
	var tier := "middling"
	if wealth < 5:
		tier = "pauper"
	elif wealth < 25:
		tier = "poor"
	elif wealth < 80:
		tier = "middling"
	elif wealth < 200:
		tier = "comfortable"
	else:
		tier = "rich"
	var kin := ""
	var secret_target := ""
	for r in store.relationships(id):
		if int(r.bonds) & (E.B_KIN | E.B_SPOUSE) and kin == "":
			kin = store.first_name(int(r.to))
		if int(r.bonds) & E.B_LOVER and "secret(lover)" in effects:
			secret_target = store.first_name(int(r.to))
	var health := "whole"
	if int(p.health) < 60:
		health = "dying"
	elif int(p.health) < 160:
		health = "hurt"
	var amb: Dictionary = (p.ambitions as Array)[0]
	return {
		"id": id, "name": store.display_name(id), "first": store.first_name(id), "epithet": "",
		"role": String(store.token(int(p.role))), "traits": (p.traits as Array).duplicate(), "mood": int(p.mood),
		"quirks": effects, "quirk_tokens": store.quirk_tokens(id).map(func(x): return String(x)),
		"faith": String(store.token(int(p.faith))), "culture": int(p.culture), "wealth_tier": tier,
		"age_band": String(ex.get("age_band", "adult")), "sex": ["f", "m", "x"][clampi(int(p.sex), 0, 2)],
		"health": health, "drunk": drunk, "employer": int(p.employer), "liege": int(p.liege),
		"ambition": {"template": int(amb.template), "target": ""}, "ambition.target": TownMatters.ambition(String(ex.get("key", "")), String(store.token(int(p.role))), String(store.get_meta(&"town_seat", "")),
			TownWorld.hope(store.settlement_info["world"], id) if store.settlement_info.has("world") else ""),
		"ambition_flags": [], "household.size": 3, "household.food_days": 12,
		"is_companion": (int(p.flags) & E.P_COMPANION) != 0, "fame": float(p.fame) / 65536.0,
		"infamy": float(p.infamy) / 65536.0, "kin_name": kin if kin != "" else "my old mother",
		"secret_target": secret_target, "job": String(ex.get("job", "")),
		"activity": String(sc.get("activity", "")),
	}


static func listener(store: Object, player_id: int, speaker_id: int = 0) -> Dictionary:
	var p: Dictionary = store.persons.get(player_id, {})
	if p.is_empty():
		return {}
	var look: Dictionary = player_look(store, player_id)
	var morph: Dictionary = look.get("morph", {})
	var ex: Dictionary = store.extra.get(player_id, {})
	var d := {
		"id": player_id, "name": store.display_name(player_id), "epithet": "the stranger",
		"fame": clampf(float(p.fame) / 65536.0, 0.0, 1.0), "infamy": clampf(float(p.infamy) / 65536.0, 0.0, 1.0),
		"rank": int(ex.get("rank", 0)), "rank_title": String(ex.get("rank_title", "")), "local": bool(ex.get("local", false)), "bounty": 0, "background": String(ex.get("background", "nobody")),
		"morph.soot": bool(morph.get("soot", false)), "morph.glow": bool(morph.get("glow", false)),
		"morph.rot": bool(morph.get("rot", false)),
		"morph.scars": int(morph.get("scars", 0)), "armed": bool(look.get("armed", false)),
		"armour": String(look.get("armour", "none")), "bloodied": bool(look.get("bloodied", false)),
		"wet": bool(look.get("wet", false)), "outlaw": (int(p.flags) & E.P_OUTLAW) != 0,
		"look_phrase": String(look.get("look_phrase", ex.get("look_phrase", "a dusty cloak and a road-worn face"))),
	}
	return d


static func rel(store: Object, speaker_id: int, player_id: int, memory: Object = null) -> Dictionary:
	var r: Dictionary = store.rel(speaker_id, player_id)
	var bonds: Array = []
	for bit: int in E.BOND_NAMES:
		if int(r.get("bonds", 0)) & bit:
			bonds.append(String(E.BOND_NAMES[bit]))
	var days := 999
	if memory != null:
		days = memory.days_since_talk(speaker_id, store.day_of(store.tick))
	if days >= 999 and bool((store.extra.get(player_id, {}) as Dictionary).get("local", false)):
		days = 1                         # cloud X rank: a journey that took up a life here: they have known each other for years
	return {"opinion": int(r.get("opinion", 0)) / 10, "familiarity": int(r.get("familiarity", 0)), "bonds": bonds,
		# Met = this player has talked with them (per-player memory); seeing someone commit a crime is not meeting.
		"met_before": days < 999 if memory != null else int(r.get("familiarity", 0)) >= 12, "days_since_last_talk": days}


static func time_word(hour: int) -> String:
	if hour < 4:
		return "small_hours"
	if hour < 6:
		return "dawn"
	if hour < 11:
		return "morning"
	if hour < 14:
		return "noon"
	if hour < 17:
		return "afternoon"
	if hour < 19:
		return "dusk"
	if hour < 22:
		return "evening"
	return "night"


static func season_word(day: int, days_per := 90) -> String:
	return ["spring", "summer", "autumn", "winter"][(posmod(day, 360) / maxi(1, days_per)) % 4]


## The season of the journey's own calendar at `tick`.
static func season_at(store: Object, tick: int) -> String:
	if String(store.season_fixed) != "":
		return String(store.season_fixed)
	return season_word(store.day_of(tick) + int(store.season_shift), int(store.knob("time.days_per_season", 90)))


## place + settlement + politics + knob scopes. `overrides` (weather, building_role...) come from the Bubble.
static func world(store: Object, overrides: Dictionary = {}) -> Dictionary:
	var si: Dictionary = store.settlement_info
	var venue: Dictionary = store.places.get(store.venue, {})
	# The land the town stands in (LandOf, ValleyDeeds.sync); a store without a journey round it keeps its own word.
	var land := String(store.get(&"land")) if store.get(&"land") is String and String(store.get(&"land")) != "" else String(si.get("biome", ""))
	var land_said: Dictionary = LandOf.said_of(land)
	var place := {
		"settlement": String(si.get("name", "the village")), "tier": int(si.get("tier", 1)),
		"ruler": String(si.get("ruler", "the lord")), "ruler_role": String(si.get("government", "monarchy")),
		"faction": String(si.get("faction", "the Crown")), "biome": land,
		"biome_family": String(land_said["family"]), "ambience": si.get("ambience", []), "dread": 0.2, "whimsy": 0.6,
		"weather": String(overrides.get("weather", "clear")), "season": season_at(store, int(store.tick)),
		"time": time_word(store.hour_of(store.tick)), "festival": "none",
		"building_role": String(overrides.get("building_role", venue.get("role", "tavern"))), "dark_site": ["execution"],
		"biome_quirks": land_said["quirks"], "landmark": "Gallows Hill", "region": String(si.get("region", "the vale")),
		"policies": si.get("policies", []),
	}
	var settlement := {
		"safety": float(si.get("safety", 0.6)), "prosperity": float(si.get("prosperity", 0.5)),
		"food_security": float(si.get("food_security", 0.6)), "unrest": float(si.get("unrest", 0.2)),
		"fire.active": bool(overrides.get("fire_active", false)), "fire.response": "basic", "burned_recent": 0,
		"rebuilding": 0, "garrison": int(si.get("garrison", 2)), "walls": int(si.get("walls", 1)), "price_shock": "drink",
	}
	var knob := {}
	for k in ["content.gore", "content.whimsy", "dialogue.verbosity", "dialogue.variety", "dialogue.quirk_tics",
			"dialogue.deed_talk", "dialogue.bark_rate", "dialogue.persuasion_difficulty"]:
		knob[k] = store.knob(k)
	for k in overrides.get("knobs", {}):
		knob[k] = overrides.knobs[k]
	var tn: Variant = store.get(&"town_names")
	var enemy := String((tn as Dictionary).get("enemy", "")) if tn is Dictionary else ""
	return {"place": place, "settlement": settlement, "knob": knob, "world": si.get("world", {}),   # cloud PR: TownWorld.facts
		"feast": overrides.get("feast", {}),   # cloud PR: TownFeast.at
		"politics": {"law_harshness": float(store.knob("politics.law_harshness", 1.0)), "enemy": enemy if enemy != "" else "the hill clans", "plotter": ""}}


## Full conversation context for `speaker_id` talking to `player_id`.
static func build(store: Object, speaker_id: int, player_id: int, memory: Object = null, overrides: Dictionary = {}) -> Dictionary:
	var ctx := world(store, overrides)
	ctx.speaker = speaker(store, speaker_id)
	# What this one wants, by name (overrides.ambitions: resident key -> {target, line}; cloud MQ: the guild seat has three
	# claimants, and each says so in words of their own).
	var want: Dictionary = (overrides.get("ambitions", {}) as Dictionary).get(String((store.extra.get(speaker_id, {}) as Dictionary).get("key", "")), {})
	if not want.is_empty() and not (ctx.speaker as Dictionary).is_empty():
		ctx.speaker["ambition.target"] = String(want.get("target", ctx.speaker["ambition.target"]))
		ctx.speaker["ambition_line"] = String(want.get("line", ""))
	ctx.listener = listener(store, player_id, speaker_id)
	ctx.rel = rel(store, speaker_id, player_id, memory)
	ctx.conversation = {"turn": 0, "topic": "", "last_attitude": "none", "strikes": 0}
	ctx.quirk = {"arg": _first_quirk_arg(ctx.speaker.get("quirks", []))}
	return ctx


## Context for an ambient bark (no listener edge required; `player_id` = the nearest hearing player or 0).
static func bark_ctx(store: Object, speaker_id: int, player_id: int = 0, overrides: Dictionary = {}) -> Dictionary:
	var ctx := world(store, overrides)
	ctx.speaker = speaker(store, speaker_id)
	if player_id != 0:
		ctx.listener = listener(store, player_id, speaker_id)
		ctx.rel = rel(store, speaker_id, player_id)
	else:
		ctx.listener = {"name": "stranger", "address": "stranger", "look_phrase": "a stranger"}
		ctx.rel = {"opinion": 0, "familiarity": 0, "bonds": [], "met_before": false, "days_since_last_talk": 999}
	ctx.conversation = {"turn": 0, "topic": "bark", "last_attitude": "none", "strikes": 0}
	ctx.quirk = {"arg": _first_quirk_arg(ctx.speaker.get("quirks", []))}
	return ctx


static func _first_quirk_arg(effects: Array) -> String:
	for e in effects:
		var s := String(e)
		var a := s.find("(")
		if a > 0:
			return s.substr(a + 1, s.length() - a - 2)
	return "cheese"


static func days_ago_key(days: int) -> String:
	if days <= 0:
		return "0"
	if days == 1:
		return "1"
	if days == 2:
		return "2"
	if days <= 7:
		return "few"
	if days <= 40:
		return "weeks"
	if days <= 360:
		return "months"
	return "years"


## The `fact` scope for an Info row held by `holder`, as seen by `viewer` (a player Person id or 0).
## Agent naming is per viewer: "you" facts are about_player; a stranger the holder never met is described by look.
## Event kinds whose theme vocabulary lives under the Situation they open (prices.cause_phrase, rumour lines).
const KIND_ALIAS := {"event.CaravanLost": "situation.caravan_missing", "event.SiegeBegun": "situation.siege"}


## News nobody says "poor souls" to.
const GLAD: Array[String] = ["event.Feast", "event.Peace", "event.Married", "event.Birth", "event.MarriagePact", "event.CaravanRecovered",
	"event.PlagueEnded", "event.SiteCleared", "event.OreStrike", "event.Reconciled", "event.Rebuilt", "event.Harvest", "event.AmbitionFulfilled"]


static func fact(store: Object, holder: int, row: Dictionary, viewer: int, grammar: Object = null, depth: int = 0) -> Dictionary:
	var ev: Dictionary = store.events.get(int(row.get("event", 0)), {})
	if ev.is_empty():
		return {}
	var kind_name: StringName = E.EVENT_KINDS[int(ev.kind)]
	var kind := "event.%s" % kind_name
	if kind_name == &"Deed":
		kind = "deed.%s" % E.DEED_KINDS[int(ev.deed_kind)]
	kind = String(KIND_ALIAS.get(kind, kind))
	var agent := _actor(ev, E.R_AGENT)
	var victim := _actor(ev, E.R_VICTIM)
	var target := _actor(ev, E.R_TARGET)
	var place: Dictionary = store.places.get(int(ev.place), {})
	var age_days: int = (int(store.tick) - int(ev.tick)) / 1440
	var flags: Array = []
	for pair in [[E.E_SECRET, "SECRET"], [E.E_WITNESSED, "WITNESSED"], [E.E_TRACED, "TRACED"], [E.E_DEED, "DEED"],
			[E.E_PLAYER_INVOLVED, "PLAYER_INVOLVED"], [E.E_FABRICATED, "FABRICATED"], [E.E_GORE, "GORE"]]:
		if int(ev.flags) & int(pair[0]):
			flags.append(pair[1])
	var sub := String(store.token(int(ev.subkind)))
	var f := {
		"event": int(ev.id), "kind": kind, "subkind": sub,
		"victim": _who(store, holder, victim, viewer) if victim != 0 else String(store.names.get(int(ev.id), {}).get("name", "some poor soul")),
		"target": _who(store, holder, target, viewer) if target != 0 else String(place.get("name", "the place")),
		"place": String(place.get("name", "these parts")), "place_role": String(place.get("role", "")),
		"age_days": age_days, "hops": int(row.get("hops", 0)), "confidence": int(row.get("confidence", 255)),
		"distortion": int(row.get("distortion", 0)), "source": store.first_name(int(row.get("source", 0))) if int(row.get("source", 0)) != 0 else "someone",
		"magnitude": float(ev.magnitude) / 65536.0, "flags": flags, "about_player": viewer != 0 and agent == viewer,
		"age_ago": days_ago_key(age_days), "season": season_at(store, int(ev.tick)),
		"item": sub.replace("_", " ") if sub != "" else "purse", "good": sub if sub != "" else "drink",
		"instrument_dramatic": "a cursed blade", "monstrous_trait": "smoke for breath", "far_place": "Mossby",
		"victim_bond": "", "agent_id": agent, "victim_id": victim, "target_id": target,
	}
	var told := String((store.names.get(int(ev.id), {}) as Dictionary).get("news", ""))
	if told != "":
		f.news = told
		f.kind = "event.News"
	f.at = "here" if int(ev.place) != 0 and int(ev.place) == int(store.settlement_id) else "at %s" % String(f.place)
	f.told = grammar == null or not grammar.has_method(&"names_kind") or bool(grammar.call(&"names_kind", "rumour.body", String(f.kind)))
	f.glad = kind in GLAD
	if agent != 0:
		f.agent = _who(store, holder, agent, viewer)
	if victim != 0:
		var b := int(store.bonds(holder, victim))
		for bit: int in E.BOND_NAMES:
			if b & bit:
				f.victim_bond = String(E.BOND_NAMES[bit])
				break
	if depth < 2 and int(ev.causes[0]) != 0:
		var cr: Dictionary = store.info_row(holder, int(ev.causes[0]))
		var crow := cr if not cr.is_empty() else {"event": int(ev.causes[0]), "hops": 3, "confidence": 80}
		f.cause = fact(store, holder, crow, viewer, grammar, depth + 1)
	if depth < 2 and viewer != 0:
		var root: int = store.worldline(int(ev.id), viewer)
		if root != 0 and root != int(ev.id):
			f.player_root = fact(store, holder, {"event": root, "hops": 2, "confidence": 120}, viewer, grammar, depth + 1)
	return f


static func _who(store: Object, holder: int, id: int, viewer: int) -> String:
	if id == 0:
		return "someone"
	if id == viewer:
		return "you"
	if id == holder:
		return "me"
	if store.is_player(id) and int(store.rel(holder, id).get("familiarity", 0)) == 0:
		var look: Dictionary = player_look(store, id)
		return "a stranger with %s" % String(look.get("look_phrase", store.extra.get(id, {}).get("look_phrase", "a dusty cloak")))
	return store.display_name(id) if store.is_player(id) else store.first_name(id)


static func _actor(ev: Dictionary, role: int) -> int:
	for a: Array in ev.actors:
		if int(a[1]) == role:
			return int(a[0])
	return 0


## What somebody holds against a rival, each with its own article: a line says "they took {subject.grievance}", never "my {...}".
const GRIEVANCES: Array[String] = ["the money"]


## The `subject` scope for the people topic.
static func subject(store: Object, speaker_id: int, subj: int) -> Dictionary:
	var p: Dictionary = store.persons.get(subj, {})
	var r: Dictionary = store.rel(speaker_id, subj)
	var bond := ""
	for bit in [E.B_SPOUSE, E.B_KIN, E.B_LOVER, E.B_RIVAL, E.B_MENTOR, E.B_DEBT, E.B_LIEGE, E.B_OATH]:
		if int(r.get("bonds", 0)) & bit:
			bond = String(E.BOND_NAMES[bit])
			break
	var pole := ""
	var best := 49
	if not p.is_empty():
		var tr: Array = p.traits
		for i in 8:
			if absi(int(tr[i])) > best:
				best = absi(int(tr[i]))
				pole = String(E.TRAIT_POLES[i][0 if int(tr[i]) > 0 else 1])
	var pron := "they"
	if not p.is_empty():
		pron = ["she", "he", "they"][clampi(int(p.sex), 0, 2)]
	var owes := (int(r.get("bonds", 0)) & E.B_DEBT) != 0 and int(store.opinion(speaker_id, subj)) < 0
	return {"id": subj, "name": store.display_name(subj), "first": store.first_name(subj), "pron": pron, "bond": bond,
		"relation": "cousin" if bond == "kin" else bond, "opinion": int(r.get("opinion", 0)) / 10, "owes_speaker": owes,
		"home": "house", "death_ago": "", "grievance": GRIEVANCES[0], "pole": pole}
