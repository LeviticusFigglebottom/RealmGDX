class_name Opening
extends RefCounted
## Jump-in for the inn slice (docs/OPENING.md): applies a background to a joined player and writes its personal
## tie into the actor graph (relationship + bond, a learned fact, or a real lost_item Situation), then checks the
## arrival guarantees of quests/director.json → arrival.start_picker.must against the store.
##
##   Opening.apply(store, player_id, mode := "", preset := "") -> {background, tie: {kind, partner, ...}, hook}
##       mode = player.background_mode knob (generated | preset | custom) when "".
##   Opening.arrival_check(store, player_id) -> {must_id: {ok, detail, where}}   where = "sim" | "scene"
##
## Runs on the host as part of the journaled PlayerJoined handling (GEN_Background key 0 is a pure function of the
## world seed and the player's Person id, so every client derives the same tie).

const R := preload("res://people/people_rng.gd")
const D := preload("res://people/people_data.gd")
const E := preload("res://people/people_enums.gd")


static func presets() -> Array:
	return D.local("backgrounds.json").get("presets", [])


static func preset(id: String) -> Dictionary:
	for p: Dictionary in presets():
		if String(p.id) == id:
			return p
	return {}


## `partner_key`: who the tie is with, as the place he comes from has it (QA AUDIT_6: the valley and the Flagon each chose him
## an old teacher). "*" draws one here; a key nobody here has ("" too) leaves the tie outside: nobody claims him.
static func apply(s: Object, player: int, mode: String = "", preset_id: String = "", partner_key: String = "*") -> Dictionary:
	if mode == "":
		mode = String(s.knob("player.background_mode", "generated"))
	var cfg: Dictionary = D.local("backgrounds.json")
	var cur := R.Cursor.new(s.seed, player, R.GEN_BACKGROUND, 0)
	var bg: Dictionary
	var tie_kind := ""
	if mode == "generated" or (mode == "preset" and preset_id == ""):
		var tw: Dictionary = cfg.generated.tie_weights
		var keys: Array = tw.keys()
		keys.sort()
		var ws: Array = keys.map(func(k): return int(tw[k]))
		tie_kind = String(keys[cur.pick_weighted(ws)])
		bg = preset(String(cfg.generated.kind_to_preset[tie_kind])).duplicate(true)
		bg.id = "generated:" + tie_kind
		bg.tie = {"kind": tie_kind, "partner": [], "opinion": int(bg.tie.get("opinion", 0)) if String(bg.tie.kind) == tie_kind else 0,
			"amount": 12, "learn_secret": tie_kind == "rival", "item": "your grandfather's brass compass"}
		bg.hook = ""
	else:
		bg = preset(preset_id).duplicate(true)
		if bg.is_empty():
			bg = preset("nobody").duplicate(true)
		tie_kind = String(bg.tie.kind)
	var ex: Dictionary = s.extra[player]
	ex.background = StringName(bg.id)
	ex.skills = bg.get("skills", {}).duplicate()
	ex.kit = bg.get("kit", []).duplicate()
	ex.look_phrase = String(bg.get("look_phrase", ex.get("look_phrase", "")))
	s.persons[player].wealth = int(bg.get("coin", 5)) * E.FX_ONE
	s._touch("persons", player)
	var partner := _partner(s, player, bg.tie.get("partner", []), cur) if partner_key == "*" else same_person(s, partner_key)
	var tie := {"kind": tie_kind, "partner": partner}
	if partner != 0:
		_write_tie(s, player, partner, tie_kind, bg.tie, tie)
	var hook := String(bg.get("hook", "")).replace("{who}", s.first_name(partner) if partner != 0 else "")
	if partner == 0:
		hook = ""
	elif hook == "" or not _partner_matches_preset(s, partner, bg.tie.get("partner", [])):
		var who := "%s the %s" % [s.first_name(partner), String(s.extra.get(partner, {}).get("job", "local"))]
		hook = String({"kin": "%s is your kin; they have not seen you since you were small.",
			"debt_owed": "You owe %s a hundred and twenty coppers, and they know your face.",
			"debt_due": "%s owes you a hundred and twenty coppers from the last time you passed through.",
			"rival": "You and %s have crossed before, and neither of you came out of it well.",
			"mentor": "%s taught you once; they will want to know what you made of it.",
			"heirloom": "%s has your grandfather's compass. You saw it on the table."}.get(tie_kind, "%s knows you.")) % who
	return {"background": String(bg.id), "name": String(bg.name), "tie": tie, "hook": hook}


## Whether `partner` actually matches the preset's intended cast role/job/age_band (D2: stops a preset's hardcoded
## "The sister at the inn..." hook from firing when the drawn partner fell back to a guard or another local).
static func _partner_matches_preset(s: Object, partner: int, prefs: Array) -> bool:
	if partner == 0 or not (s.persons as Dictionary).has(partner):
		return false
	if prefs.is_empty():
		return true
	var ex: Dictionary = s.extra.get(partner, {})
	var job := String(ex.get("job", ""))
	var role_tok := String(s.token(int(s.persons[partner].role)))
	var age := String(ex.get("age_band", ""))
	for want in prefs:
		var w := String(want)
		if job == w or role_tok == "role." + w or age == w:
			return true
	return false


## The one here who is `key` of another place's people: the valley's "odile_vane" is the Flagon's "odile". 0: not here.
static func same_person(s: Object, key: String) -> int:
	var ids: Array = s.persons.keys()
	ids.sort()
	for i: int in ids:
		var k := String((s.extra.get(i, {}) as Dictionary).get("key", ""))
		if k != "" and (k == key or key.begins_with(k + "_") or k.begins_with(key + "_") and key != ""):
			return i
	return 0


## Prefer the listed jobs/roles in order; else the notable carrying the most state. Draw ties on the cursor.
static func _partner(s: Object, player: int, prefs: Array, cur: Object) -> int:
	var ids: Array = s.persons.keys().filter(func(i): return not s.is_player(i) and (int(s.persons[i].flags) & E.P_NOTABLE) != 0)
	ids.sort()
	for want in prefs:
		var hits: Array = ids.filter(func(i):
			var ex: Dictionary = s.extra.get(i, {})
			return String(ex.get("job", "")) == String(want) or String(s.token(int(s.persons[i].role))) == "role." + String(want) \
				or String(ex.get("age_band", "")) == String(want))
		if not hits.is_empty():
			return int(hits[cur.below(hits.size())])
	if ids.is_empty():
		return 0
	# Weighted by how much state each notable already carries (memories, relationships): busy people make
	# better ties, but anyone present can be drawn.
	var ws: Array = ids.map(func(i): return 1 + s.info_of(i).size() + s.relationships(i).size())
	return int(ids[cur.pick_weighted(ws)])


static func _write_tie(s: Object, player: int, partner: int, kind: String, spec: Dictionary, out: Dictionary) -> void:
	var op := int(spec.get("opinion", 0))
	match kind:
		"kin":
			s.set_rel(partner, player, maxi(op, 400), 230, E.B_KIN)
			s.set_rel(player, partner, maxi(op, 400), 230, E.B_KIN)
			# The partner's own kin know you too (one hop of family).
			for r: Dictionary in s.relationships(partner):
				if (int(r.bonds) & E.B_KIN) and int(r.to) != player and not s.is_player(int(r.to)):
					s.set_rel(int(r.to), player, 250, 120, E.B_KIN)
					s.set_rel(player, int(r.to), 250, 120, E.B_KIN)
		"debt_owed", "debt_due":
			var creditor := partner if kind == "debt_owed" else player
			var debtor := player if kind == "debt_owed" else partner
			s.set_rel(partner, player, op if op != 0 else (-150 if kind == "debt_owed" else 100), 160, E.B_DEBT)
			s.set_rel(player, partner, 0, 160, E.B_DEBT)
			var amount := int(spec.get("amount", 12))
			out.situation = s.open_situation(&"debt", [creditor, 0, 0], [debtor, 0, 0], s.venue, E.FX_ONE / 4,
				s.tick + 14 * 1440, amount * E.FX_ONE, [0, 0], &"tab", 1)
		"rival":
			s.set_rel(partner, player, op if op != 0 else -350, 150, E.B_RIVAL)
			s.set_rel(player, partner, op if op != 0 else -350, 150, E.B_RIVAL)
			if bool(spec.get("learn_secret", false)):
				# The rival's secret: the player already knows one SECRET event with the partner as agent.
				for id in s.events.keys():
					var ev: Dictionary = s.events[id]
					if (int(ev.flags) & E.E_SECRET) and ev.actors.size() > 0 and int(ev.actors[0][0]) == partner:
						s.add_info(player, id, 1, 200, 0, 0, 200, s.tick)
						out.secret = id
						break
		"mentor":
			s.set_rel(partner, player, maxi(op, 300), 200, E.B_MENTOR)
			s.set_rel(player, partner, maxi(op, 300), 200, E.B_MENTOR)
		"heirloom":
			s.set_rel(player, partner, -200, 40, 0)
			out.situation = s.open_situation(&"lost_item", [player, 0, 0], [partner, 0, 0], s.venue, E.FX_ONE / 3,
				s.tick + 10 * 1440, E.FX_ONE, [0, 0], &"heirloom", 1)
			s.names[int(out.situation)] = {"name": String(spec.get("item", "an heirloom")), "first": ""}


## The arrival guarantees (quests/director.json arrival.start_picker.must) as far as the people layer can check.
static func arrival_check(s: Object, player: int) -> Dictionary:
	var out := {}
	var present: Array = Array(s.people_at(s.venue)).filter(func(i): return not s.is_player(i))
	# loud_notable: a present notable with a visible first-meeting quirk and an extreme pole.
	var loud := []
	for i in present:
		if (int(s.persons[i].flags) & E.P_NOTABLE) == 0:
			continue
		var vis := false
		for q in s.quirk_tokens(i):
			vis = vis or bool(s.quirk_reg[s.quirk_index(q)].get("visible", false))
		var ext := 0
		for t in s.persons[i].traits:
			ext = maxi(ext, absi(int(t)))
		if vis and ext >= 60:
			loud.append(s.first_name(i))
	out.loud_notable = {"ok": not loud.is_empty(), "detail": loud, "where": "sim"}
	# boiling_situation: an open Situation at ladder >= 2 whose fact is held by >= 3 people present (rumours).
	var boil := []
	for st: Dictionary in s.open_situations():
		if int(st.ladder) < 2:
			continue
		var holders := 0
		var evs: Array = [int(st.event)] + Array(st.causes).filter(func(c): return int(c) != 0)
		for i in present:
			for ev in evs:
				if not s.info_row(i, int(ev)).is_empty():
					holders += 1
					break
		if holders >= 3:
			boil.append("%s (%d know)" % [E.SITUATION_KINDS[int(st.kind)], holders])
	out.boiling_situation = {"ok": not boil.is_empty(), "detail": boil, "where": "sim"}
	# dark_poi_in_sight: a dark site with a remembered dark event (the scene must make it visible from the door).
	var dark := []
	for pid in s.places.keys():
		var role := String(s.places[pid].role)
		if role in ["execution", "gallows", "barrow", "gibbet", "burned_farm", "haunt", "crypt", "graveyard"]:
			for id in s.events.keys():
				if int(s.events[id].place) == pid:
					dark.append(s.places[pid].name)
					break
	var dark_on := float(s.knob("content.dark_places", 1.0)) > 0.0
	out.dark_poi_in_sight = {"ok": not dark.is_empty() or not dark_on, "detail": dark, "where": "scene"}
	# physics_toy: Bubble-side (MatterSim props near the start point); recorded here, checked by the scene gate.
	out.physics_toy = {"ok": true, "detail": "checked by the scene's first-10-minutes capture (thatch, well, hearth)", "where": "scene"}
	# personal_tie: a bond with someone present, or a Situation that names the player.
	var ties := []
	for r: Dictionary in s.relationships(player):
		if int(r.bonds) != 0 and int(r.to) in present:
			ties.append(s.first_name(int(r.to)))
	for st: Dictionary in s.open_situations():
		if player in st.wanting or player in st.subjects:
			ties.append(String(E.SITUATION_KINDS[int(st.kind)]))
	out.personal_tie = {"ok": not ties.is_empty(), "detail": ties, "where": "sim"}
	return out
