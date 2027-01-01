class_name ValleyWays
extends RefCounted
## Cloud SK (docs/cloud/sk/reach/ways.md): how a newcomer learns that one can fight with a staff, with a bow, or with quick fingers, and
## the first thing he does himself in each. Marta says who: a row on her page. Each of the three has a reason of their own, asks for one
## thing, and what comes of it changes how he fights:
##   magic   Matron Edyth's hands shake; the straw of two sickbeds lies past the last fence and must burn.   -> her staff, the Fan
##   bow     Warden Lyra's shoulder is hurt; a stag somebody shot badly is out there and is slow to die.     -> her bow, a quicker draw
##   hand    Broker Dain has a box and no key.                                                             -> his picks, more of a back to strike
##   the licence to cast: the clerk, why there is a roll, what it costs and what happens without it (talk way_rowan)
## The facts are WaysBook's; the talks are the owner "ways" of TalkScenes, run by StoryScene. Nobody calls to him: he asks. Whoever
## teaches and is dead or away is not spoken of. A ValleyLife provider; per player slot (lv.local_slot); no draws.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const _KeyCap := preload("res://ui/kit/ui_keycap.gd")
const SPOTS_REL := "quests/spots.json"
const MARTA := "marta_quillfeather"
const CLERK := "rowan_ash"
const EVERY_S := 0.4
const KEEP := {"magic": ["edyth_barrow", "way_edyth"], "bow": ["lyra_fenwick", "way_lyra"], "hand": ["dain_copper", "way_dain"]}   # theme-lint: ok (residents' keys)
const AFTER := {"magic": "burnt", "bow": "fallen", "hand": "open"}      # the talk's node once he has done it
const STEP := {"bow": "ranged", "hand": "short"}                        # the step of a skill it leaves him (data/progression/schools.json)
const PRACTICE := {"magic": ["elements", 60.0], "bow": ["ranged", 60.0], "hand": ["roguery", 60.0]}
const HEAP_M := [70.0, 130.0]           # from the market cross: past the town's own law on spells (MagicLaw.in_town)
const HEAP_R := 1.7                     # a spell that comes down this near it has met it
const CLEAR_M := 11.0                   # open ground round the thing, so that it can be hit from any side
const STAG_M := [95.0, 170.0]
const STAG_HP := 9.0
const LIMP_MPS := 2.4
const LOCK_ID := "way_box"
const LAST_WORD_S := 1.6
const PLACES := 5
const SCENES: Array[String] = ["way_marta", "way_edyth", "way_lyra", "way_dain", "way_rowan"]

var last_line := ""                     # tests: the last thing said to the player here
var _t := 0.0
var _story: StoryScene = null
var _card: InteractionCardPresenter = null
var _card_due := false
var _card_s := 0.0                      # how long the last word still stands before the talk gives way to the box
var _heap: Node3D = null
var _fire_s := 0.0
var _stag := -1                         # the herd of one, while it is out there
var _pin_was := ""


static func of(lv: Node) -> ValleyWays:
	var vl := ValleyLife.of(lv)
	return vl.provider("ways") as ValleyWays if vl != null else null


static func book(lv: Node) -> WaysBook:
	return WaysBook.register(lv.get(&"session") as Object) if lv != null and lv.get(&"session") != null else null


static func _slot(lv: Node) -> int:
	return int(lv.get(&"local_slot"))


static func word(key: String, v := {}) -> String:
	return ScreenWords.w("quest.ways." + key, v)


static func _gear(lv: Node) -> PlayerGear:
	return PlayerGear.of(lv.get(&"session") as Object, _slot(lv))


static func _now(lv: Node) -> int:
	return ValleyOrientation.visible_minute(lv)


# ------------------------------------------------------------------ who is there

## Alive, in town, and not gone with the levy.
static func here(lv: Node, key: String) -> bool:
	var st := ValleyTeachers._store(lv)
	return st != null and ValleyTeachers._here(st, key) and not AwayTown.is_away(lv)


## "by the well": where the day has them, as people say it.
static func where(lv: Node, key: String) -> String:
	var ai: Variant = lv.get(&"ai_director")
	var r: ValleyResidents = (ai as Object).get(&"residents") as ValleyResidents if ai != null and is_instance_valid(ai) else null
	var a := r.agent(key) if r != null else null
	var zones: Dictionary = (ThemeData.table(SPOTS_REL) as Dictionary).get("zones", {})
	return String(zones.get(a.zone, word("about"))) if a != null else word("about")


static func magic_open(lv: Node) -> bool:
	var c := ValleyMagicLife.craft(lv)
	return c != null and ValleyMagicLife._magic_on(lv) and c.school_on("heat")


## Who has the matter in hand: the one whose it is; Dain's box is under Marta's bar while he is away with the levy, and when he is dead.
static func teacher(lv: Node, way: String) -> String:
	var own := String(WaysBook.TEACHER[way])
	return MARTA if way == "hand" and not here(lv, own) else own


static func dead(lv: Node, key: String) -> bool:
	var st := ValleyTeachers._store(lv)
	var p: Dictionary = st.persons.get(int(st.person_by_key(StringName(key))), {}) if st != null else {}
	return p.is_empty() or (int(p["flags"]) & PersonStore.E.P_ALIVE) == 0


## The words of one of his entries: Marta's own where the box is with her.
static func _way_word(lv: Node, what: String, way: String, at := "") -> String:
	var key := "%s.%s%s" % [what, way, "_marta" if way == "hand" and teacher(lv, way) == MARTA else ""]
	return word(key + ("." + at if at != "" else ""))


func _offered(lv: Node, way: String) -> bool:
	return here(lv, teacher(lv, way)) and (way != "magic" or magic_open(lv))


# ------------------------------------------------------------------ the frame

func on_valley_tick(lv: Node, dt: float) -> void:
	if _fire_s > 0.0:
		_burn_down(dt)
	_t -= dt
	if _t > 0.0 or lv.get(&"session") == null or book(lv) == null:
		return
	_t = EVERY_S
	_let_go(lv)
	_rows(lv)
	var b := book(lv)
	var s := _slot(lv)
	_keep_heap(lv, b.stage(s, "magic") == "taken")
	_keep_stag(lv, b.stage(s, "bow") == "taken")
	_card_s -= EVERY_S
	if _card_due and _card_s <= 0.0 and _done_talking(lv):       # not left to him: the Esc that leaves the talk left the box as well
		ValleyTalk.of(lv).close()
	if _card_due and not bool(lv.call(&"_is_any_modal_open")):
		_card_due = false
		open_lock(lv)


## He still stands at the page where he said yes, and has begun nothing else there.
func _done_talking(lv: Node) -> bool:
	var t := ValleyTalk.of(lv)
	var ts := story(lv).scenes()
	return t.is_open() and t.talking_key == teacher(lv, "hand") and ts != null and ts.running(_slot(lv), t.talking_key) == ""


## A talk of ours that is shut is over, wherever in it he left: a scene that runs has the person's whole page, and Marta lets beds. The row
## that opens it stands there as before.
func _let_go(lv: Node) -> void:
	if planted_holds or ValleyTalk.of(lv).is_open():
		return
	var ts := story(lv).scenes()
	for id: String in (SCENES if ts != null else ([] as Array[String])):
		if ts.running(_slot(lv), String(ts.doc(id).get("who", ""))) == id:
			ts.finish(_slot(lv), id)


static var planted_holds := false       # tests: as it was, a talk he walks away from keeps their page


## Who has something to say to him now: written only where it changes.
func _rows(lv: Node) -> void:
	var b := book(lv)
	var s := _slot(lv)
	var st := story(lv)
	var any := WaysBook.WAYS.any(func(w: String) -> bool: return b.stage(s, w) == "" and _offered(lv, w))
	st.keep("ways_marta", any, MARTA, word("ask.marta"), "way_marta")
	for w: String in WaysBook.WAYS:
		var at := b.stage(s, w)
		var hers := teacher(lv, w) == MARTA              # (one of the two has each row, never both)
		st.keep("ways_ask_" + w, at in ["", "told"] and _offered(lv, w) and not hers, KEEP[w][0], word("ask." + w), KEEP[w][1])
		st.keep("ways_did_" + w, at == "did" and not hers, KEEP[w][0], word("did." + w), KEEP[w][1], AFTER[w])
	var with_her := teacher(lv, "hand") == MARTA and here(lv, MARTA)
	var box := b.stage(s, "hand")
	st.keep("ways_box", box == "taken" and not with_her, KEEP["hand"][0], word("ask.again"), KEEP["hand"][1], "again")
	st.keep("ways_ask_hand_marta", box == "told" and with_her, MARTA, word("ask.hand_marta"), "way_marta", "box")
	st.keep("ways_box_marta", box == "taken" and with_her, MARTA, word("ask.again"), "way_marta", "again")
	st.keep("ways_did_hand_marta", box == "did" and with_her, MARTA, word("did.hand"), "way_marta", "open")
	st.keep("ways_licence", _wants_paper(lv), CLERK, word("ask.licence"), "way_rowan")


func story(lv: Node) -> StoryScene:
	if _story == null:
		_story = StoryScene.new(lv, "ways", self, _slot(lv))
	_story.scenes()
	return _story


func _lv() -> Node:
	return _story.valley if _story != null and is_instance_valid(_story.valley) else null


## A licence is worth asking for once he can cast, while one is sold here and he has none.
func _wants_paper(lv: Node) -> bool:
	var c := ValleyMagicLife.craft(lv)
	return c != null and here(lv, CLERK) and magic_open(lv) and MagicLaw.sold(c) and not c.licensed(_slot(lv)) \
		and (c.warned(_slot(lv)) or book(lv).has(_slot(lv), "magic", "taken") or _has(lv, "staff"))


## Has he an arm of this kind: "staff" (that answers to spells), "bow"?
static func _has(lv: Node, kind: String) -> bool:
	var g := _gear(lv)
	return g != null and g.ledger.list_items(_slot(lv)).any(func(it: ItemModel) -> bool:
		return GearCatalog.kind(it) == &"weapon" and not it.craft_spec.has(ValleyGear.LOAN_KEY) and (GearCatalog.is_focus(it) if kind == "staff" else GearCatalog.archetype_of(it) == "recurve_bow"))


# ------------------------------------------------------------------ the talks (TalkScenes' owner)

func talk_fact(p_slot: int, name: StringName, _person: String) -> Variant:
	var lv := _lv()
	if lv == null:
		return null
	var b := book(lv)
	var c := ValleyMagicLife.craft(lv)
	var n := String(name)
	var w := n.get_slice("_", 0)
	if w in WaysBook.WAYS:
		match n.get_slice("_", 1):
			"offered": return b.stage(p_slot, w) == "" and _offered(lv, w) and teacher(lv, w) != MARTA
			"here": return b.stage(p_slot, w) == "" and _offered(lv, w) and teacher(lv, w) == MARTA
			"where": return where(lv, String(WaysBook.TEACHER[w]))
			"lent": return b.has(p_slot, w, "lent")
			_: return b.has(p_slot, w, n.get_slice("_", 1))
	match n:
		"staff": return _has(lv, "staff")
		"dain_dead": return dead(lv, String(WaysBook.TEACHER["hand"]))
		"bow_own": return _has(lv, "bow")
		"fan": return c != null and c.knows(p_slot, "forms", "cone")
		"law": return _law(c)
		"fine": return VoiceWords.money(roundi(10.0 + 20.0 * float((MagicLaw.rules().get("magnitude", {}) as Dictionary).get("unlicensed", 0.75))))
		"price": return VoiceWords.money(MagicLaw.price())
		"days": return MagicLaw._days()
		"can_pay": return c != null and c.coin(p_slot) >= MagicLaw.price()
		"wanted": return c != null and MagicLaw._charged(c, p_slot)
		"banned": return _names(c, ["banned", "feared"])
		"pins": return VoiceWords.count(int((LockpickTrapStealthSim.LOCK_TIERS["padlock_iron"] as Dictionary)["pin_count"]), "pin")
		"stag_dir": return _stag_dir(lv)
		"name": return TownKin.full_name(lv)
	return null


## What this town asks of whoever casts fire: "paper" | "free" | "shut".
static func _law(c: SpellCraft) -> String:
	if c == null:
		return "free"
	var reg := MagicLaw.regime_in(c.session, "heat")
	return "paper" if reg == "licensed" else ("free" if reg == "free" else "shut")


static func _names(c: SpellCraft, regs: Array) -> String:
	if c == null:
		return ""
	return " or ".join(PackedStringArray(M9SpellComposer.M9_SCHOOLS.filter(func(s: String) -> bool: return MagicLaw.regime_in(c.session, s) in regs).map(
		func(s: String) -> String: return ValleyMagicLife.school_name(s))))


## The healer's own card (ValleyNeeds) has the interact key as often as her talk: the rows a story keeps with her stand there too, while
## she is before him.
static func healer_rows(lv: Node, key: String) -> Array:
	var ts := TalkScenes.of(lv.get(&"session") as Object) if lv != null and lv.get(&"session") != null else null
	var at: Dictionary = QuestGoal._by_key(lv, key) if ts != null else {}
	var me: Variant = lv.get(&"player_actor") if lv != null else null
	if at.is_empty() or not (me is Node3D) or (me as Node3D).global_position.distance_to(at["pos"]) > ValleyMagicLife.SEEN_M:
		return []
	return ts.kept(_slot(lv), key).map(func(r: Dictionary) -> Dictionary: return {"id": r["id"], "text": r["label"], "enabled": true, "hint": ""})


## Her talk in the card's place, at the row he pressed there.
static func open_kept(lv: Node, key: String, row: String) -> void:
	var t := ValleyTalk.of(lv)
	t.talking_key = key
	t.talk_to(int((lv.get(&"session") as ValleySession).deeds.person_by_key(StringName(key))))
	t.choose(row)


func talk_act(p_slot: int, name: StringName, _person: String) -> Dictionary:
	var lv := _lv()
	var no := {"ok": false, "to": "", "says": []}
	if lv == null or p_slot != _slot(lv):
		return no
	var act := String(name).get_slice("_", 0)
	var way := String(name).get_slice("_", 1)
	match act:
		"tell":
			book(lv).put(p_slot, way, "told", _now(lv))
			_journal(lv, way, "told")
		"take":
			if not _take(lv, way):
				return {"ok": false, "to": "", "says": [word("no_room")]}
		"again":
			_card_due = true
			_card_s = LAST_WORD_S
		"learn":
			_learn(lv, way)
		"licence":
			var r := MagicLaw.buy_licence(lv, p_slot)
			if not bool(r["ok"]):
				return {"ok": false, "to": "", "says": [String(r["line"])]}
		_:
			return no
	_rows(lv)                                      # at once: the page he stands at is drawn next
	return {"ok": true, "to": "", "says": []}


## He says yes: what he lacks for it he is given, the thing is there, and the journal and the compass know of it.
func _take(lv: Node, way: String) -> bool:
	var s := _slot(lv)
	var b := book(lv)
	if way == "magic" and not _has(lv, "staff"):
		if not _give(lv, "wpn.blunt.staff", {"name": word("thing.staff"), "tier": "iron", "focus": true}):
			return false
		b.put(s, way, "lent", _now(lv))
	elif way == "bow" and not _has(lv, "bow"):
		if not _give(lv, "wpn.ranged.shortbow", {"name": word("thing.bow"), "tier": "iron", "arrows": true}):
			return false
		b.put(s, way, "lent", _now(lv))
	elif way == "hand":
		_heist(lv).add_picks(s, 4)
		_card_due = true
		_card_s = LAST_WORD_S
	if b.spot(s, way) == Vector2.INF and way != "hand":
		b.set_spot(s, way, _find(lv, HEAP_M if way == "magic" else STAG_M, way == "bow"))
	b.put(s, way, "taken", _now(lv))
	_journal(lv, way, "taken")
	return true


## What it was worth: the arm stays his, and he can do something he could not.
func _learn(lv: Node, way: String) -> void:
	var s := _slot(lv)
	if not book(lv).put(s, way, "done", _now(lv)):
		return
	var sk := LoreSk.book(lv.get(&"session") as Object)
	if sk != null and sk.has_slot(s):
		sk.practise(s, String(PRACTICE[way][0]), float(PRACTICE[way][1]))
		if STEP.has(way):
			sk.give_step(s, String(STEP[way]))
	if way == "magic":
		var c := ValleyMagicLife.craft(lv)
		c.gift(s, "forms", "cone")
		c.write(s, "heat", "cone", [], true)             # the first page is in her hand: he can cast it as he walks away
	var q := WaysBook.QUEST + way
	var ql := _log(lv)
	if ql != null:
		var mine := ql.get_pinned_quest_id(s) == q
		ql.complete_quest(s, q, _now(lv), _way_word(lv, "para", way, "done"), [], true, s)
		if mine and _pin_was != "":
			ql.pin_quest(s, _pin_was)
	var gain := word("gain." + way)
	for m: RegExMatch in RegEx.create_from_string("\\[@(\\w+)\\]").search_all(gain):
		gain = gain.replace(m.get_string(), _KeyCap.action_text(StringName(m.get_string(1)), _KeyCap.pad_connected()))
	_say(lv, gain)


func _give(lv: Node, base: String, opts: Dictionary) -> bool:
	var g := _gear(lv)
	var ctx := GearMaker.context(lv.get(&"session"), 0, "common", g.ledger.revision)
	var it := GearMaker.make(g.ledger.data, base, ctx, opts)
	var got: Dictionary = g.ledger.add_item(_slot(lv), it) if it != null else {}
	if int(got.get("item_id", 0)) == 0:
		return false
	g.quick_add(int(got["item_id"]))
	g.equip(int(got["item_id"]))                    # into his hand: with a full belt it would lie in the pack, and he would not know
	if bool(opts.get("arrows", false)):
		g.ledger.add_item(_slot(lv), GearMaker.make(g.ledger.data, ItemSources.shots_for(base), ctx))
	g.changed.emit(_slot(lv))
	return true


# ------------------------------------------------------------------ the journal and the compass

static func _log(lv: Node) -> PlayerQuestLog:
	return (lv.get(&"session") as Object).get(&"quest_log") as PlayerQuestLog


## The way's one entry: begun when somebody tells him of it, or when he says yes. Only his own yes turns the compass.
func _journal(lv: Node, way: String, at: String) -> void:
	var ql := _log(lv)
	if ql == null:
		return
	var s := _slot(lv)
	var q := WaysBook.QUEST + way
	var se := lv.get(&"session") as Object
	var aim := _way_word(lv, "aim", way, at)
	var para := _way_word(lv, "para", way, at)
	if ql.get_entry(s, q).is_empty():
		ql.accept_quest(s, {"quest_id": q, "quest_kind": WaysBook.KIND, "situation_kind": "", "state": "active", "state_token": "open", "player_linked": true,
			"settlement_id": int(se.get(&"active_settlement_id")), "giver_name": _way_word(lv, "who", way),
			"surfaces": {"title": word("title." + way), "objective": aim, "journal_full": para},
			"clock": {"clock_kind": "none", "days_remaining": 0, "urgency_tier": "calm", "stage": "simmer"}}, _now(lv))
	else:
		(ql.accepted_entry(s, q)["notes"] as Array).append(para)
		ql.set_objective(s, q, aim)
		ql.turn_aim(s, q)
	if at == "taken":
		var was := ql.get_pinned_quest_id(s)
		_pin_was = was if was != q and not was.begins_with(WaysBook.QUEST) else _pin_was
		QuestGoal.word_given(lv, s)
		ql.pin_quest(s, q)


const QuestGoal := preload("res://quests/quest_goal.gd")


## Where a way's entry leads now (QuestWhere): the straw, the stag, else the one who teaches it.
static func goal_at(lv: Node, slot: int, quest_id: String) -> Dictionary:
	var me := of(lv)
	var way := quest_id.trim_prefix(WaysBook.QUEST)
	var b := book(lv)
	if me == null or b == null or not way in WaysBook.WAYS:
		return {}
	if b.stage(slot, way) == "taken" and way != "hand":
		var p := b.spot(slot, way)
		if way == "bow" and me._beast(lv) != null:
			p = me._beast(lv).pos
		return {"at": QuestGoal._at(lv.get(&"world") as ValleyWorld, Vector3(p.x, 0.0, p.y))} if p != Vector2.INF else {}
	var at: Dictionary = QuestGoal._by_key(lv, teacher(lv, way))
	return {"at": at} if not at.is_empty() else {"at": {}, "why": "away"}


## He has done it. The entry says to whom he goes now.
func _did(lv: Node, way: String) -> void:
	if book(lv).stage(_slot(lv), way) == "taken" and book(lv).put(_slot(lv), way, "did", _now(lv)):
		_journal(lv, way, "did")
		_say(lv, word("line." + way))


# ------------------------------------------------------------------ the straw

## Open ground round the town, clear of trees, so far from the market cross: the nearest of it to him.
func _find(lv: Node, span: Array, woods: bool) -> Vector2:
	var w := lv.get(&"world") as ValleyWorld
	var hero := lv.get(&"player_actor") as Node3D
	var hp := Vector2(hero.global_position.x, hero.global_position.z)
	var best := Vector2.INF
	var least := INF
	var herds := _herds(lv)
	for ring in 4:
		var r := lerpf(float(span[0]), float(span[1]), float(ring) / 3.0)
		for k in 32:
			var p := Vector2.from_angle(TAU * float(k) / 32.0) * r
			if not ValleyLandscapeBuilder.WORLD_BOUNDS.grow(-12.0).has_point(p) or MagicLaw.in_town(lv, Vector3(p.x, 0.0, p.y)):
				continue
			if herds != null and not herds._place_ok(p, "deer", true):
				continue
			var y := w.ground_y_at(p.x, p.y)
			var rough := 0.0
			for d: Vector2 in [Vector2(3, 0), Vector2(-3, 0), Vector2(0, 3), Vector2(0, -3)]:
				rough += absf(w.ground_y_at(p.x + d.x, p.y + d.y) - y)
			var s := rough * 20.0 + p.distance_to(hp) * (0.4 if not woods else 0.15)
			if s >= least:
				continue
			for r_m: float in [CLEAR_M, CLEAR_M * 0.5]:      # a trunk or a bush before the hand takes the spell and the arrow
				s += 60.0 * in_the_way(lv, p, r_m)
			if s < least:
				least = s
				best = p
	return best


## How many bodies of the world stand within `r_m` of this spot at the height a shot goes: trunks, bushes, walls, rising ground.
static func in_the_way(lv: Node, p: Vector2, r_m: float) -> int:
	var hero := lv.get(&"player_actor") as CollisionObject3D
	var q := PhysicsShapeQueryParameters3D.new()
	var c := CylinderShape3D.new()
	c.radius = r_m
	c.height = 0.8
	q.shape = c
	q.collision_mask = 1
	q.exclude = [hero.get_rid()]
	q.transform = Transform3D(Basis(), Vector3(p.x, (lv.get(&"world") as ValleyWorld).ground_y_at(p.x, p.y) + 1.5, p.y))
	return hero.get_world_3d().direct_space_state.intersect_shape(q, 8).size()


func _keep_heap(lv: Node, on: bool) -> void:
	if not on:
		if _heap != null and _fire_s <= 0.0:
			if is_instance_valid(_heap):
				_heap.queue_free()
			_heap = null
		return
	if is_instance_valid(_heap):
		return
	var p := book(lv).spot(_slot(lv), "magic")
	if p == Vector2.INF:
		return
	_heap = Node3D.new()
	_heap.name = "SickbedStraw"
	lv.add_child(_heap)
	_heap.global_position = Vector3(p.x, (lv.get(&"world") as ValleyWorld).ground_y_at(p.x, p.y), p.y)
	if DisplayServer.get_name() == "headless":
		return
	for i in 14:                          # trampled straw, two sheets and a broken bed's end, on the world's 1/16 m
		var mi := MeshInstance3D.new()
		var bx := BoxMesh.new()
		var cloth := i in [5, 9]
		bx.size = Vector3(0.75, 0.0625, 0.5) if cloth else Vector3(0.9375 - 0.0625 * float(i % 4), 0.25, 0.75 - 0.0625 * float(i % 3))
		var m := StandardMaterial3D.new()
		m.albedo_color = Color("8f8a78") if cloth else [Color("7d6a3c"), Color("8c7743"), Color("6a5a36")][i % 3]
		m.roughness = 1.0
		bx.material = m
		mi.mesh = bx
		var ang := float(i) * 2.4
		var out := 0.75 * sqrt(1.0 - float(i) / 14.0)
		mi.position = Vector3(cos(ang) * out, 0.125 + 0.055 * float(i), sin(ang) * out).snapped(Vector3.ONE * 0.0625)
		mi.rotation.y = snappedf(ang, PI / 8.0)
		_heap.add_child(mi)


## Every spell that left his hand (ValleyMagicLife.left_hand): heat that meets the heap sets it alight.
static func on_cast(lv: Node, slot: int, recipe: Dictionary, from: Vector3, to: Vector3) -> void:
	var me := of(lv)
	if me == null or slot != _slot(lv) or String(recipe.get("substance", "")) != "heat" or not is_instance_valid(me._heap) or me._fire_s > 0.0:
		return
	var h := me._heap.global_position + Vector3.UP * 0.4
	if OS.has_environment("SK_WAYS_DBG"):
		print("DBG cast from %s to %s heap %s" % [from, to, h])
	var hit := to.distance_to(h) <= HEAP_R
	if not hit and from.is_finite() and to.is_finite():          # a fan, a line or a bolt goes through what it meets on its way
		hit = Geometry3D.get_closest_point_to_segment(h, from, to).distance_to(h) <= HEAP_R * 0.75
	if hit:
		me._light(lv)


func _light(lv: Node) -> void:
	_fire_s = 14.0
	var f := SpellTraces._fire()
	f.name = "Fire"
	_heap.add_child(f)
	_did(lv, "magic")


func _burn_down(dt: float) -> void:
	_fire_s -= dt
	if not is_instance_valid(_heap):
		_fire_s = 0.0
		return
	var k := clampf(_fire_s / 14.0, 0.0, 1.0)
	for c: Node in _heap.get_children():
		if c is MeshInstance3D:
			(c as MeshInstance3D).scale.y = maxf(0.15, k)
	if _fire_s <= 0.0:
		_heap.queue_free()
		_heap = null


# ------------------------------------------------------------------ the stag

static func _hunt(lv: Node) -> ValleyHunt:
	var land := ValleyLand.of(lv)
	return land.hunt if land != null else null


static func _herds(lv: Node) -> WildlifeHerds:
	var h := _hunt(lv)
	return h.herds() if h != null else null


## The open country's hunt (BeastHunt): its arrows meet the valley's own beasts too.
static func _wild_hunt(lv: Node) -> BeastHunt:
	var ai: Variant = lv.get(&"ai_director")
	return (ai as AiDirector).hunt if ai is AiDirector and is_instance_valid(ai) else null


func _beast(lv: Node) -> WildlifeHerds.Animal:
	var w := _herds(lv)
	if w != null and _stag >= 0:
		for a: WildlifeHerds.Animal in w.animals:
			if a.herd == _stag:
				return a
	return null


## It lies up where she saw it, with little blood left, and cannot run as a whole one does.
func _keep_stag(lv: Node, on: bool) -> void:
	var w := _herds(lv)
	var h := _hunt(lv)
	if not on or w == null or h == null or bool(lv.get(&"_in_dungeon")):
		if not on:
			_stag = -1
		return
	var a := _beast(lv)
	if a == null:
		var was := (1 << 40) + _stag * 32
		if _stag >= 0 and (h.carcasses.has(was) or _wild_hunt(lv) != null and _wild_hunt(lv).is_fallen("v%d" % was)):      # whichever of the two hunts it fell in
			_did(lv, "bow")
			_stag = -1
			return
		var p := book(lv).spot(_slot(lv), "bow")
		if p == Vector2.INF:
			return
		_stag = w.add_crossing("deer", 1, p + Vector2(1.5, 0.0), p, 1.0)
		a = _beast(lv)
		if a == null:
			return
	if _wild_hunt(lv) != null:
		_wild_hunt(lv).weaken("v%d" % a.id, STAG_HP)
	h.hp[a.id] = {"hp": minf(STAG_HP, float((h.hp.get(a.id, {"hp": STAG_HP}) as Dictionary)["hp"])), "bleed": 0.0}
	a.flee_speed = minf(a.flee_speed, LIMP_MPS)


func _stag_dir(lv: Node) -> String:
	var b := book(lv)
	var s := _slot(lv)
	if b.spot(s, "bow") == Vector2.INF:
		b.set_spot(s, "bow", _find(lv, STAG_M, true))
	var p := b.spot(s, "bow")
	var me := (lv.get(&"player_actor") as Node3D).global_position
	var pl := ValleyLife.of(lv).provider("places") as ValleyPlaces
	return pl._dir_word(me, Vector3(p.x, 0.0, p.y)) if pl != null and p != Vector2.INF else ""


# ------------------------------------------------------------------ the box

static func _heist(lv: Node) -> LockpickTrapStealthSim:
	return (lv.get(&"session") as ValleySession).ensure_heist_sim(_slot(lv))


## Dain's box on its card: the same lock, the same pick and the same answers as any other in the town.
func open_lock(lv: Node, line := "") -> void:
	var h := _heist(lv)
	if h.get_lock_state(LOCK_ID).is_empty():
		var at := (lv.get(&"player_actor") as Node3D).global_position
		h.add_lock(LOCK_ID, "padlock_iron", int(at.x * 1000.0), int(at.z * 1000.0), word("who.hand"))
	var lk := h.get_lock_state(LOCK_ID)
	var picks := ValleyThiefLife.picks_left(lv)
	if picks <= 0:                            # he snaps as many as it takes; Dain has more
		h.add_picks(_slot(lv), 2)
		picks = 2
		line = (line + " " + _way_word(lv, "box.more", "hand")).strip_edges()
	var choices: Array = []
	for i in PLACES:
		choices.append({"id": "try:%d" % i, "text": ValleyStealth.word_at("try", i), "enabled": true, "hint": ""})
	choices.append({"id": "later", "text": word("box.later"), "enabled": true, "hint": ""})
	var left := int(lk["pin_count"]) - int(lk["active_pin_index"])
	_present(lv, {"title": word("box.title"), "subtitle": "", "body": _way_word(lv, "box.body", "hand") + " " + (line if line != "" else ValleyStealth.word("try_first", {"n": left})),
		"facts": [{"k": ValleyStealth.word("fact_picks"), "v": str(picks)}], "choices": choices})


func _try(lv: Node, i: int) -> void:
	var h := _heist(lv)
	var before := h.get_lock_state(LOCK_ID)
	var pin: Dictionary = (before["pins"] as Array)[int(before["active_pin_index"])]
	var deg := 18000 + 36000 * clampi(i, 0, PLACES - 1)
	var r := h.apply_lockpick_tension(_slot(lv), LOCK_ID, deg, int((LockpickTrapStealthSim.LOCK_TIERS["padlock_iron"] as Dictionary)["ideal_torque_milli"]))
	match String(r.get("outcome", "")):
		"SET_PIN":
			open_lock(lv, ValleyStealth.word("try_set", {"n": int(r["pin_count"]) - int(r["pins_set"])}))
		"UNLOCKED", "ALREADY_UNLOCKED":
			_did(lv, "hand")
		"PICK_SNAP":
			open_lock(lv, ValleyStealth.word("try_snap"))
		_:
			open_lock(lv, ValleyStealth.word("try_right" if int(pin["sweet_spot_mdeg"]) > deg else "try_left"))


func _present(lv: Node, spec: Dictionary) -> void:
	var orch: Variant = lv.get(&"hud_orchestrator")
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "WaysCardPresenter"
		lv.add_child(_card)
		_card.choice_selected.connect(_on_choice.bind(weakref(lv)))
	_card.bind(orch if orch != null and is_instance_valid(orch) else null, _slot(lv))
	spec["show_hints"] = true
	_card.present(spec)


func card() -> InteractionCardPresenter:
	return _card if _card != null and is_instance_valid(_card) and _card.is_open() else null


func _on_choice(id: String, ref: WeakRef) -> void:
	var lv := ref.get_ref() as Node
	if lv == null:
		return
	_card.dismiss()
	if id.begins_with("try:"):
		_try(lv, int(id.get_slice(":", 1)))


func _say(lv: Node, line: String) -> void:
	last_line = line
	var hud: Variant = lv.get(&"hud")
	if line != "" and hud != null and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		hud.call(&"show_toast", line)
