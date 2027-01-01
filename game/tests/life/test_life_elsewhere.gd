extends SceneTree
## Cloud X (docs/cloud/x/LIVES_ANYWHERE.md): a life taken over in another town than Belorgard begins THERE. New Journey by its page: the place is
## chosen, one of its own people is taken over, Begin Journey. Then keys and the talk's rows.
##   LE1  the page shows that place's own people, those whose life can begin there, and nobody of Belorgard
##   LE2  he wakes in that town, before his own shop, and it is his by the book
##   LE3  whoever comes lives in that town; the talk's three turns name his shop and his sum
##   LE4  the matter is that town's own: taken, it stands in his journal and the line leads to somebody of the town
##   LE5  nobody walks the street in his shape, nor in his caller's; PLANTED: twins
##   LE6  a neighbour there knows him, and in Belorgard nobody does
##   LE7  F5 and F9: the same town, shop, person and matter
##   LIFE=artisan LIFE_TIER=2 LIFE_SEED=5 godot --headless --path game --script res://tests/life/test_life_elsewhere.gd

const LC := preload("res://tests/life/life_country.gd")
const TD := preload("res://tests/townlife/town_drive.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const Facts := preload("res://world/ownlife/own_life_facts.gd")
const QuestGoal := preload("res://quests/quest_goal.gd")
var c: RefCounted


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func env(k: String, d: String) -> String:
	return OS.get_environment(k) if OS.get_environment(k) != "" else d


func talk() -> ValleyTalk:
	return ValleyTalk.of(c.v)


func words() -> String:
	return " ".join(PackedStringArray((talk().last_response.get("lines", []) as Array).map(func(l: Variant) -> String: return String((l as Dictionary).get("text", "")) if l is Dictionary else str(l))))


func press_row(id: String) -> bool:
	for b: Button in talk().get(&"panel").call(&"choice_buttons"):
		if String(b.get_meta(&"choice_id", b.name)).ends_with(id):
			b.pressed.emit()
			await c.D.frames(6)
			return true
	return false


func twins(sid: int) -> Array:
	var not_these := [int((c.v.session.journey as Dictionary)["person_id"]), String(ValleyOwnLife.record(c.v).get("pid", "0")).to_int()]
	var out: Array = []
	for t: SettlementCrowd.Town in SettlementTalk.crowd_of(c.v).towns:
		if int(t.rec.get("settlement_id", 0)) == sid:
			for r: Dictionary in t.cast["residents"]:
				if int(r.get("person", 0)) != 0 and int(r["person"]) in not_these:
					out.append(r["name"])
	return out


func _run() -> void:
	var role := env("LIFE", "artisan")
	c = LC.new()
	c.D = TD.new(self, "life_elsewhere")
	c.D.takes = role
	c.D.place_tier = env("LIFE_TIER", "2").to_int()
	var j: Dictionary = await c.D.boot("", env("LIFE_SEED", "5").to_int(), {"preset": env("LIFE_PRESET", "old_empire")})
	c.v = c.D.v
	var place: Dictionary = c.D.place
	if not c.gate("LE1", bool(j.get("ok", false)) and bool(j.get("takes", false)) and not place.is_empty(), "New Journey: %s, %s" % [place.get("name", "?"), str(j.get("who", ""))], str(j)):
		quit(await c.end("LIFE ELSEWHERE"))
		return
	var sid := int(place["settlement_id"])
	var tl: TownLife = c.tl()
	for _i in 80:                              # his town has to stand before he can wake in it
		await c.seconds(0.25)
		if not ValleyOwnLife.record(c.v).is_empty() and not TownOwn.start_shop(tl, c.v).is_empty() and int(c.v.session.active_settlement_id) == sid:
			break
	await c.seconds(2.0)
	var rec := ValleyOwnLife.record(c.v)
	var shop := TownOwn.start_shop(tl, c.v)
	var me: Vector3 = c.v.player_actor.global_position
	c.gate("LE2", ValleyOwnLife.home_sid(c.v) == sid and int(c.v.session.active_settlement_id) == sid and String(shop.get("sid", "")) == "s%d" % sid and Facts.holds(c.v.session, c.v.local_slot, String(shop.get("bid", ""))) and me.distance_to(shop.get("pos", Vector3.INF)) < 3.5,
		"he wakes in %s, before %s, his own" % [place["name"], shop.get("name", "?")], "%s | at %s, stands in %d | %s" % [str(rec).left(300), str(me), int(c.v.session.active_settlement_id), str(shop).left(200)])
	if rec.is_empty():
		quit(await c.end("LIFE ELSEWHERE"))
		return
	var folk: Array = (c.v.session.chronicle.commoners(sid) as Array) + (c.v.session.chronicle.get_notables(0) as Array).filter(func(n: Dictionary) -> bool: return int(n["residence"]) == sid)
	var lives_here: bool = folk.any(func(n: Dictionary) -> bool: return str(int(n["id"])) == String(rec["pid"]))
	var fig: StoryFigure = ValleyOwnLife.of(c.v).figure
	var turns: Array = []
	if is_instance_valid(fig):
		var at := fig.global_position
		c.v.world.teleport_player(c.v.player_actor, at + (me - at).normalized() * 1.6)      # STAGED: the last steps
		LJ.face(c.v, at)
		for _i in 300:
			if talk().is_open():
				break
			await c.D.frames(1)
		print("    BEFORE E: open %s, rides %s, mount %s, E %s" % [talk().is_open(), c.v.player_actor.is_riding(), str(ValleyMounts.of(c.v).horse_state(0)).left(200), str(c.v.interact_target()).left(120)])
		if not talk().is_open():
			await c.D.press(&"interact")
		await c.seconds(0.6)
		print("    WHY open %s, figure %s at %s, he %s, hero %s, sees %s, keys %s, E %s, modal %s, due %s, fight %s, down %s, rides %s, placed %s" % [talk().is_open(), fig.visible, str(at), str(c.v.player_actor.global_position), str(talk().first_hero()), str(talk().first_sees(at)), str(talk().scenes().first_keys(0)), str(c.v.interact_target()).left(160), c.v._is_any_modal_open(),
			str(ValleyOwnLife.of(c.v).talk_fact(0, &"due", "")), ValleyKeyGate.fight_on(c.v), c.v.player_actor.is_down(), c.v.player_actor.is_riding(), str(talk().scenes().placed(0, "own_life_caller")).left(160)])
		turns.append(words())
		for go: String in ["on", "wait"]:
			await press_row(go)
			turns.append(words())
	for t: String in turns:
		print("    ", t)
	var said := " ".join(PackedStringArray(turns))
	c.gate("LE3", lives_here and said.contains(String(shop.get("name", "-"))) and said.contains(VoiceWords.money(TownLife.money_of(c.v.session, c.v.local_slot))) and not said.contains("Belorgard") and not said.contains("{"),
		"%s of this town comes, and speaks of what is here" % rec["caller"], "%s lives here %s, as %s" % [rec["pid"], lives_here, rec["as"]])
	var took := await press_row("yes")
	await c.seconds(2.0)
	var e: Dictionary = c.v.session.quest_log.get_entry(c.v.local_slot, String(rec["matter"]))
	var run := HamletBook.of(c.v.session).run_by_quest(c.v.local_slot, String(rec["matter"]))
	c.gate("LE4", took and not e.is_empty() and String(run.get("sid", "")) == str(sid) and not QuestGoal.tracked(c.v, c.v.local_slot).is_empty(), "the town's own matter: %s" % rec["title"], "%s | %s" % [str(e.get("objective", "")), words()])
	talk().close()
	c.gate("LE5", twins(sid).is_empty(), "nobody walks the street in his shape", str(twins(sid)))
	# ---- a neighbour
	var tk := SettlementTalk.of(c.v)
	var tw: SettlementCrowd.Town = c.life().towns_of(c.v).town(sid)
	var hero := String((c.v.session.journey["background"] as Dictionary)["character_name"]).get_slice(" ", 0)
	var by_name := 0
	for i in mini(8, tw.agents.size()):
		var r: Dictionary = tk.talk_to_key(tw.agents[i].key)
		if KnownHere.of(tk._store(), tk._player_person()).get("station", "") != "":
			by_name += 1
		if i < 3:
			print("    NEIGHBOUR ", str((r.get("lines", []) as Array).map(func(l: Dictionary) -> String: return String(l["text"]))).left(200))
		tk.close()
	var store: Object = c.v.session.deeds.ensure()
	c.gate("LE6", by_name > 4 and KnownHere.of(store, c.v.session.deeds.person_of(c.v.local_slot)).is_empty(), "known here, and a stranger in Belorgard", "%d, %s" % [by_name, hero])
	var before := rec.duplicate()
	await c.save_load()
	for _i in 60:
		await c.seconds(0.25)
		if not TownOwn.start_shop(c.tl(), c.v).is_empty():
			break
	var again := ValleyOwnLife.record(c.v)
	c.gate("LE7", ValleyOwnLife.home_sid(c.v) == sid and ["pid", "matter", "answer", "state"].all(func(k: String) -> bool: return String(again.get(k, "?")) == String(before[k])) and String(TownOwn.start_shop(c.tl(), c.v).get("bid", "")) == String(shop.get("bid", "-")) and twins(sid).is_empty(),
		"F5 and F9: the same", str(again).left(300))
	quit(await c.end("LIFE ELSEWHERE"))
