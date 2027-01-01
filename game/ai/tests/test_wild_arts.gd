extends SceneTree
## What one kind of the open country does and no other (WildArts, data/monsters/wilds.json `arts`), each with the fault that turns it red.
##   WA1  the coyote calls from the dark and does not come; seen, it stands up and beckons; within to_m it is on him; by day it is silent
##   WA2  hard pressed the outlaws throw smoke: whom it hides cannot be locked on, one of them comes round behind him; not in the rain
##   WA3  the dead man goes to the doors by night, knocks once at each and is home by day
##   WA6  by daylight somebody speaks of the knock
##   WA4  water ends a dust devil at one touch, and so does the rain that comes over it
##   WA7  who knocks lives alone, who calls in a borrowed voice with one other at most; a snatcher has a snatcher's life and blow, not a griffin's
##   WA8  who flees and is let be gets away and forgets him; who flees and cannot get away turns on him: none hangs out of reach for good
##   WA9  what is said to help against the dead man does help
##   WA10 who knows how beats the dead man without a fight: at first light he lets him be and goes home; under a roof he does not follow, he
##        knocks there; by day he lies in his grave, where fire ends him and an edge wakes him; and a dog whines before he comes
##   WA14 his knock and the dog are read on the screen, whatever else has just been heard, and again at the next door
##   WA15 the first thing said of him is that he cannot abide fire, and it is true; round his grave the grass is burnt
##   WA5  every art the data names is told in words and in sound: a line that speaks of it, a caption where it is heard
## godot --headless --path game --script res://ai/tests/test_wild_arts.gd

const DT := 1.0 / 30.0
const AT := Vector3(500, 2, 500)

var _bad := 0
var _good := 0
var _hero: RigActor = null
var _wild: WildMonsters = null
var _said: Array = []             # [how, where] in order


class FakeWorld extends Node3D:
	var region: Variant = null
	var world_bounds := Rect2(-3000, -3000, 6000, 6000)
	func ground_y_at(_x: float, _z: float) -> float:
		return 2.0
	func is_walkable(p: Vector3) -> bool:
		return not Rect2(538.0, 494.0, 8.0, 12.0).has_point(Vector2(p.x, p.z))      # a house


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	_good += int(c)
	_bad += int(not c)


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _band(species: String, n: int, key: int) -> WildBestiary:
	_said = []
	var b := _wild.raise_at(species, n, AT, key)
	b.warned.connect(func(_s: String, at: Vector3, how: String) -> void: _said.append([how, at]))
	return b


func _go(b: WildBestiary, secs: float, hero: Vector3, each := Callable()) -> void:
	_hero.global_position = hero
	for i in int(secs / DT):
		b.tick_combat(DT, [{"slot": 0, "actor": _hero, "untouchable": false, "gait": "walk"}], false)
		if each.is_valid():
			each.call(i * DT)


func _count(how: String) -> int:
	return _said.filter(func(r: Array) -> bool: return r[0] == how).size()


func _run() -> void:
	var w := FakeWorld.new()
	root.add_child(w)
	_hero = RigActor.new()
	root.add_child(_hero)
	_wild = WildMonsters.new()
	root.add_child(_wild)
	_wild.setup(w, {"visuals": false, "world_seed": 5})
	_voice()
	_smoke()
	_doors()
	_water()
	_of_fire()
	_talk_of_it()
	_told()
	_read_on_screen()
	_how_many()
	_gets_away()
	_by_knowing()
	_torch()
	_stone_at_his_head()
	_signs()
	_hero.queue_free()
	_wild.teardown()
	print("WILD ARTS: %s (%d passed, %d failed)" % ["PASS" if _bad == 0 else "FAILED", _good, _bad])
	quit(0 if _bad == 0 else 1)


func _voice() -> void:
	var b := _band("bone_coyote", 1, 11)
	b.by_day = false
	var rec: Dictionary = b.occupants[0]
	_go(b, 45.0, AT + Vector3(0, 0, 45))
	var far := _count("call")
	_ok(far >= 2 and far <= 6 and not bool(rec.awake) and String(rec.get("shows", "")) == "", "WA1 from 45 m it calls and is not seen to (%d in 45 s)" % far)
	var home := b.cell_to_world(rec.cell)
	_go(b, 8.0, home + Vector3(0, 0, 20))
	_ok(String(rec.get("shows", "")) == "threat" and not bool(rec.awake), "WA1 at 20 m it stands up and beckons, and does not come")
	_go(b, 4.0, b.cell_to_world(rec.cell) + Vector3(0, 0, 5))
	_ok(bool(rec.awake) and String(rec.get("shows", "")) == "", "WA1 at 5 m it is on him")
	_wild.send_away(b)
	b = _band("bone_coyote", 1, 12)
	b.by_day = true
	_go(b, 40.0, AT + Vector3(0, 0, 45))
	_ok(_count("call") == 0, "WA1 by day it is silent")
	_wild.send_away(b)
	b = _band("bone_coyote", 1, 13)
	b.arts = {}
	b.by_day = false
	_go(b, 3.0, b.cell_to_world(b.occupants[0].cell) + Vector3(0, 0, 12))
	_ok(bool(b.occupants[0].awake), "WA1 planted: without its art it comes at 12 m like any other")
	_wild.send_away(b)


## The least angle off his back (rad) at which one of them stood near him while the smoke lay, and whether the lock was refused.
func _pressed(key: int, sky: String, plant := false) -> Dictionary:
	var b := _band("charcoal_outlaws", 3, key)
	b.by_day = true
	b.sky = sky
	if plant:
		b.arts = {}
	_go(b, 3.0, AT + Vector3(0, 0, 7))
	var first: Dictionary = b.occupants[0]
	(first.ai as MonsterAI).hp = (first.ai as MonsterAI).max_hp * 0.3
	first.hurt_by_slot = 0
	var out := {lay = 0.0, refused = 0, seen = 0, round = 0.0, behind = 0.0}
	var way: Array[String] = []                                # where each of them was, second by second, for the row that is red
	var stand := AT + Vector3(0, 0, 5)
	_hero.rotation.y = PI                                      # he looks at where they were
	_go(b, 9.0, stand, func(t: float) -> void:
		if fmod(t, 1.0) < DT:
			way.append(", ".join(b.occupants.map(func(o: Dictionary) -> String: return "%s %.1f %.1f%s" % [(o.ai as MonsterAI).state, b.cell_to_world(o.cell).x - stand.x, b.cell_to_world(o.cell).z - stand.z, "" if bool(o.alive) else " dead"])))
		if b.smoke_s > 0.0:
			out.lay += DT
			for row: Dictionary in b.get_lock_on_candidates():
				if not bool(row.fallen):
					out.refused += int(not bool(row.valid))
					out.seen += int(bool(row.valid))
		var back := false
		for rec: Dictionary in b.occupants:
			var to := b.cell_to_world(rec.cell) - stand
			to.y = 0.0
			if bool(rec.alive) and to.length() < 6.0 and to.length() > 0.2:
				out.round = maxf(out.round, _hero.global_transform.basis.z.angle_to(to))
				back = back or _hero.global_transform.basis.z.angle_to(to) > 2.0
		out.behind += DT * float(back))
	out["said"] = _count("smoke")
	out["way"] = way
	_wild.send_away(b)
	return out


func _smoke() -> void:
	var dry := _pressed(21, "clear")
	_ok(int(dry.said) == 1 and float(dry.lay) > 5.0, "WA2 hard pressed they throw it, once, and it lies %.0f s" % float(dry.lay))
	_ok(int(dry.refused) > 60, "WA2 whom the smoke hides cannot be locked on")
	_ok(float(dry.behind) > 1.5, "WA2 one of them comes round behind him (%.1f s of nine at his back, %.2f rad off his facing; from him: %s)" % [float(dry.behind), float(dry.round), " | ".join(dry.way) if float(dry.behind) <= 1.5 else ""])
	var wet := _pressed(22, "rain")
	_ok(int(wet.said) == 0 and int(wet.refused) == 0, "WA2 in the rain there is none")
	var plain := _pressed(21, "clear", true)
	_ok(int(plain.refused) == 0 and float(plain.behind) < float(dry.behind) * 0.6, "WA2 planted: the same band without its art hides nobody and is less at his back (%.1f s against %.1f)" % [float(plain.behind), float(dry.behind)])


func _doors() -> void:
	var b := _band("vrykolakas", 1, 31)
	b.by_day = false
	var rec: Dictionary = b.occupants[0]
	var home := Vector3(rec.home)
	b.reach_m = 100.0
	b.stops = [[AT + Vector3(10, 0, 20), AT + Vector3(10, 0, 21), "empty"], [AT + Vector3(37, 0, 0), AT + Vector3(38, 0, 0), "a"], [AT + Vector3(47, 0, 0), AT + Vector3(46, 0, 0), "b"]]      # one nobody is in; before the house, and behind it
	var asked: Array = []
	b.at_home = func(bid: String) -> bool:
		asked.append(bid)
		return bid != "empty"
	b.life = WildArts.round_of_doors.bind(b)
	b.door_shut = func(_bid: String) -> bool: return true
	var knocked: Array = []
	var when: Array = []
	b.warned.connect(func(_sp: String, _at: Vector3, how: String) -> void: when.append([how, b.sim_time]))
	_go(b, 230.0, AT + Vector3(0, 0, -200))
	for r: Array in _said:
		if r[0] == "knock":
			knocked.append((r[1] as Vector3) - AT)
	_ok(knocked.size() >= 2 and absf((knocked[0] as Vector3).x - 37.0) < 0.8 and absf((knocked[1] as Vector3).x - 47.0) < 0.8, "WA3 he goes to the doors and knocks once at each, round the house too: %s" % str(knocked))
	_ok(b.up_near(b.cell_to_world(rec.cell) + Vector3(20, 0, 0), 25.0) and not b.up_near(b.cell_to_world(rec.cell) + Vector3(30, 0, 0), 25.0), "WA3 who walks his round is at hand for whoever asks within 25 m")
	rec.alive = false
	_ok(not b.up_near(b.cell_to_world(rec.cell), 25.0), "WA3 planted: a dead one is not")
	rec.alive = true
	var over := INF
	for i in range(1, when.size()):
		if when[i][0] == "dog" and when[i - 1][0] == "knock":
			over = minf(over, float(when[i][1]) - float(when[i - 1][1]))
	_ok(over > 4.0 and over < INF, "WA3 no dog whines over his knock: %.1f s between at the least" % over)
	_ok(asked.has("empty") and not knocked.any(func(p: Vector3) -> bool: return p.z > 10.0), "WA3 where nobody is in he does not knock")
	b.by_day = true
	_go(b, 150.0, AT + Vector3(0, 0, -200))
	_ok(Vector3(rec.cell).distance_to(home) * b.S < 1.0 and String(rec.get("doing", "")) == "rest", "WA3 by day he lies at home")
	_go(b, 60.0, AT + Vector3(0, 0, -200))
	_ok(_said.filter(func(r: Array) -> bool: return r[0] == "knock").size() == knocked.size(), "WA3 and knocks no more")
	_ok(not b.up_near(b.cell_to_world(rec.cell), 25.0), "WA3 who lies at home by day is not at hand")
	_wild.send_away(b)
	# a door that stands open, and one nobody can tell about (as it is until the houses say so): he comes, the dog whines, nobody knocks
	for how: String in ["open", "unknown"]:
		_said.clear()
		var o := _band("vrykolakas", 1, 31)
		o.by_day = false
		o.reach_m = 100.0
		o.stops = [[AT + Vector3(37, 0, 0), AT + Vector3(38, 0, 0), "a"]]
		o.life = WildArts.round_of_doors.bind(o)
		if how == "open":
			o.door_shut = func(_bid: String) -> bool: return false
		var near := INF
		for i in 9:
			_go(o, 10.0, AT + Vector3(0, 0, -200))
			near = minf(near, o.cell_to_world(o.occupants[0].cell).distance_to(AT + Vector3(37, 0, 0)))
		_ok(_count("knock") == 0 and _count("dog") >= 1 and near < 30.0, "WA3 no knock at a door that is %s (%d dogs, nearest %.1f m)" % [how, _count("dog"), near])
		_wild.send_away(o)


func _water() -> void:
	for how: Array in [["water", true], ["crush", false]]:
		var b := _band("dust_devil", 1, 41 + int(how[1]))
		_go(b, 1.0, AT + Vector3(0, 0, 9))
		b._damage_occupant(b.occupants[0], 1.0, String(how[0]), 0, Vector3.FORWARD, 0, "spell")
		_ok(bool(b.occupants[0].alive) != bool(how[1]), "WA4 one touch of %s: %s" % [how[0], "it is gone" if how[1] else "it stands"])
		_wild.send_away(b)
	var r := _band("dust_devil", 1, 44)
	_go(r, 1.0, AT + Vector3(0, 0, 9))
	r.sky = "rain"
	_go(r, 0.5, AT + Vector3(0, 0, 9))
	_ok(not bool(r.occupants[0].alive), "WA4 the rain that comes over it ends it")
	_wild.send_away(r)


func _talk_of_it() -> void:
	var cast := [{"id": "x", "home": "a", "schedule": [[7, "work", "mill"], [18, "inn", "inn"], [22, "home", "a"]]}, {"id": "y", "home": "b", "schedule": [[7, "home", "b"]]}]
	_ok(not WildArts.anybody_in(cast, "a", 20) and WildArts.anybody_in(cast, "a", 23) and WildArts.anybody_in(cast, "b", 20) and not WildArts.anybody_in(cast, "c", 23), "WA3 a house is asked by the hours its people keep")
	_ok(not ValleyRumours.told_now("knock", 23.0) and not ValleyRumours.told_now("knock", 4.0) and ValleyRumours.told_now("knock", 9.0) and ValleyRumours.told_now("wolves", 23.0), "WA6 it is spoken of when it is light")
	var mill := RumourMill.new()
	var says: Array = mill.data.topics.heard_says.knock
	var sb := {"id": "heard:knock", "topic": "knock", "level": 3, "name": "Hollin", "pos": Vector3(60, 0, 0), "road": "", "source": "heard", "says": says}
	var teller := {"kind": "townsfolk", "id": "t1", "pos": Vector3.ZERO, "honest": true}
	var said := mill.compose(5, teller, [sb], {}, 3, 0)
	_ok(not said.is_empty() and says.any(func(l: String) -> bool: return String(said.line).begins_with(l)) and String(said.text).contains("Hollin"), "WA6 and then somebody does: %s" % str(said.get("line", "")))
	sb.erase("says")
	var plain := mill.compose(5, teller, [sb], {}, 3, 0)
	_ok(not says.any(func(l: String) -> bool: return String(plain.line).begins_with(l)), "WA6 planted: without its own words it is told like anything else")


## WA15: what helps against the dead man is said before the first night, whoever is asked, and his grave shows it.
func _of_fire() -> void:
	var words: Dictionary = ThemeData.table("monsters/species.json").species.vrykolakas
	var first := String(words.get("first", ""))
	var mill := RumourMill.new()
	var told := [0, 0]
	for planted: int in 2:
		var row := words.duplicate()
		if planted == 1:
			row.erase("first")
		var talk := ValleyRumours.talk_of(row)
		var him := {"id": "beast:1", "topic": "beasts", "level": 1, "name": "his grave", "pos": Vector3(300, 0, 0), "road": "", "source": "beast", "says": talk.says, "plain": talk.plain, "press": talk.press}
		for i in 40:
			var said := mill.compose(100 + i, {"kind": "townsfolk", "id": "t%d" % i, "pos": Vector3.ZERO}, [him], {}, 1, 0)
			told[planted] += int(not said.is_empty() and String(said.line).begins_with(first))
	_ok(first.contains("fire") and first.contains("torch") and told[0] == 40 and told[1] == 0, "WA15 whoever tells of him tells of the fire, and truly (%d of 40; planted, without it: %d)" % told)
	var land := FlatLand.new()
	var burnt := GraveDress.lay_out(land, AT, 0.0, 7).filter(func(q: Array) -> bool: return (q[1] as Color).get_luminance() < 0.112)
	_ok(burnt.size() >= 8, "WA15 burnt-out torches stand about his grave (%d pieces)" % burnt.size())
	var cols := GraveDress.columns(AT, 0.0)
	var buf := PackedFloat32Array()
	for c: Vector2i in cols:
		for n: float in [0.05, 0.9]:
			buf.append_array([1, 0, 0, (c.x + 0.5) * 0.25, 0, 1, 0, 0, 0, 0, 1, (c.y + 0.5) * 0.25, 0.1, 0.2, 0.05, n])
	var left := GroundCarpet.charred(buf, 16, cols, true)
	var mid := [0, 0.0, 0.0]
	var rim := [0, 0.0, 0.0]
	for o in range(0, left.size(), 16):
		var d := float(cols[Vector2i(floori(left[o + 3] * 4.0), floori(left[o + 11] * 4.0))])
		var of: Array = mid if d < 0.4 else rim if d > 0.9 else []
		if not of.is_empty():
			of[0] += 1
			of[1] += left[o + 5]
			of[2] += left[o + 13]
	_ok(cols.size() > 100 and left.size() < buf.size() and mid[0] > 0 and rim[0] > 0 and mid[1] / mid[0] < 0.5 and rim[1] / rim[0] > 0.7 and mid[2] / mid[0] < 0.03 and rim[2] / rim[0] > 0.12
		and GroundCarpet.charred(buf, 16, {}, true).size() == buf.size(), "WA15 the grass there is thin, short and black, and green again outward (%d columns; middle %s, edge %s)" % [cols.size(), mid, rim])
	land.free()


func _told() -> void:
	var arts: Dictionary = (DataRoot.load_json("monsters/wilds.json") as Dictionary).arts
	var words: Dictionary = ThemeData.table("monsters/species.json").species
	var tells := {"calls": "calls you", "smoke": "wet leaves", "knocks": "one knock", "undone_by": "Throw water", "grave": "Take fire to him"}
	var heard := {"calls": "call", "smoke": "smoke", "knocks": "knock", "grave": "dog", "sign": "sign"}
	var v := CreatureVoices.new(1)
	for sp: String in arts:
		for art: String in arts[sp]:
			var said := (words[sp].rumours as Array).any(func(l: String) -> bool: return l.contains(String(tells.get(art, "no words for it"))))
			var row: Dictionary = v._monster(sp).get(String(heard.get(art, "")), {})
			_ok((said or art == "sign") and (not heard.has(art) or String(row.get("caption", "")) != ""), "WA5 %s: %s is %s" % [sp, art, "heard" if art == "sign" else "spoken of and heard" if heard.has(art) else "spoken of"])
			_ok(CreatureLibrary.has(sp) and (art != "calls" or MonsterLook.clips(sp).has(String(arts[sp].calls.shows))) and (art != "knocks" or MonsterLook.clips(sp).has("knock")), "WA5 %s has the clip for it" % sp)


## WA14: from the call to the line on the screen, by the way the game itself takes.
func _read_on_screen() -> void:
	var prefs := ClientPrefsStore.new(true)
	prefs.set_pref(0, "accessibility.bark_captions", true)
	var bank := SoundBank.new()
	root.add_child(bank)
	bank.bind_prefs(prefs, 0)
	var strip := CaptionStrip.new()
	root.add_child(strip)
	strip.bind(bank, 0, prefs)
	var read: Array = []
	strip.caption_displayed.connect(func(r: Dictionary) -> void: read.append(str(r)))
	for planted: bool in [false, true]:
		var v := CreatureVoices.new(1)
		v._ear = Vector3.ZERO
		v.now = 1000.0
		v.play = func(cue: StringName, p: Vector3, db: float, reach: float, pitch: float, caption: String) -> void:
			bank.play_3d(cue, p, SoundBank.BUS_SFX, 1, 0, pitch, db, reach, caption)
		if planted:
			for how: String in ["dog", "knock"]:
				(v._monster("vrykolakas")[how] as Dictionary).erase("always")
		read.clear()
		var seen := []
		for door in 2:
			for how: String in ["sign", "dog", "knock"]:
				v.now += 5.0
				strip.clear_captions()
				read.clear()
				v.warning("vrykolakas", Vector3(0, 0, -30), how)
				var text := String((v._monster("vrykolakas")[how] as Dictionary).caption)
				seen.append(read.any(func(r: String) -> bool: return r.contains(text)))
		if planted:
			_ok(seen[0] and not seen[1] and not seen[2], "WA14 planted, one caption like another: five seconds after a bird nobody reads of the dog or the knock %s" % [seen])
		else:
			_ok(seen[1] and seen[2] and seen[4] and seen[5], "WA14 the dog and the knock are read at each door, thirty metres off, five seconds after a bird %s" % [seen])
	strip.queue_free()
	bank.queue_free()


func _how_many() -> void:
	var most := {}
	for f: String in DirAccess.get_files_at(DataRoot.path("world/region_biomes")):
		var doc: Variant = DataRoot.load_json("world/region_biomes/" + f)
		for m: Dictionary in (doc as Dictionary).get("monsters", []) if doc is Dictionary else []:
			if String(m.species) in ["vrykolakas", "bone_coyote"]:
				most[m.species] = maxi(int(most.get(m.species, 0)), int((m.get("n", [1, 99]) as Array)[1]))
	_ok(int(most.get("vrykolakas", 99)) == 1 and int(most.get("bone_coyote", 99)) == 2, "WA7 the dead man is alone in his crypt, the coyotes are two at most %s" % str(most))
	var hers := _strength("harpy_flock", 31)
	var griffin := _strength("griffin", 32)
	_ok(hers[0] < griffin[0] * 0.7 and hers[1] < griffin[1] and is_equal_approx(hers[2], griffin[2]), "WA7 a snatcher is weaker than a griffin and as quick (life, blow, pace %s against %s)" % [hers, griffin])
	var rows := (EncounterTuning.doc().encounters as Dictionary).barrow.species as Dictionary
	var own: Dictionary = rows.harpy_flock
	rows.erase("harpy_flock")
	var bare := _strength("harpy_flock", 33)
	rows["harpy_flock"] = own
	_ok(bare[0] >= griffin[0] * 0.99, "WA7 planted: without her own row she would have a griffin's life (%.0f)" % bare[0])


## [life, blow, pace] of one of them as it stands in the open country.
func _strength(species: String, key: int) -> Array:
	var b := _band(species, 1, key)
	var rec: Dictionary = b.occupants[0]
	var out := [(rec.ai as MonsterAI).max_hp, float(((rec.ai as MonsterAI).species_data.stats as Dictionary).damage), float(rec.pace)]
	_wild.send_away(b)
	return out


## Seconds until a wounded one, whose enemy stands where he struck it, no longer minds him; -1 if it never does in a minute.
func _minds_him(key: int, cure: bool, ground_m := 60.0) -> Dictionary:
	var b := _band("harpy_flock", 1, key)
	b.gives_up = cure
	b.reach_m = ground_m
	var rec: Dictionary = b.occupants[0]
	_go(b, 3.0, AT + Vector3(0, 0, 5))
	(rec.ai as MonsterAI).hp = (rec.ai as MonsterAI).max_hp * 0.12
	rec.hurt_by_slot = 0
	var out := {forgot = -1.0, far = 0.0, blows = 0, woke = false}
	var had := _hero.hp
	_hero.hp = 1.0e6                     # he does not fall: one who lies there is let be anyway
	b.enemy_attack_resolved.connect(func(_e: Dictionary) -> void: out.blows += 1)
	_go(b, 60.0, AT + Vector3(0, 0, 5), func(t: float) -> void:
		out.far = maxf(out.far, b.cell_to_world(rec.cell).distance_to(_hero.global_position))
		out.woke = out.woke or bool(rec.awake)
		if out.forgot < 0.0 and out.woke and not bool(rec.awake):
			out.forgot = t)
	_hero.hp = had
	_wild.send_away(b)
	return out


func _gets_away() -> void:
	var mat := StandardMaterial3D.new()
	_hero.setup(RigParts.villager(), RigWorld.style(&"default"), mat, mat)      # one who has a life to lose
	var goes := _minds_him(41, true)
	var hangs := _minds_him(41, false)
	_ok(goes.woke and goes.forgot >= 0.0 and goes.forgot < 30.0 and goes.far > 15.0, "WA8 a wounded snatcher that is let be gets away and forgets him %s" % str(goes))
	_ok(hangs.woke and hangs.forgot < 0.0, "WA8 planted: as it was she minds him for good from the edge of her ground %s" % str(hangs))
	var shut := _minds_him(42, true, 12.0)
	var shut_was := _minds_him(42, false, 12.0)
	_ok(shut.forgot >= 0.0 or shut.blows > 0, "WA8 one that cannot get away turns on him or gives it up %s" % str(shut))
	_ok(shut_was.woke and shut_was.forgot < 0.0 and shut_was.blows == 0, "WA8 planted: as it was she hung there %s" % str(shut_was))
	var sp: Dictionary = (DataRoot.load_json("monsters/species.json") as Dictionary).species.vrykolakas
	var said := (ThemeData.table("monsters/species.json").species.vrykolakas.rumours as Array).any(func(l: String) -> bool: return l.contains("axe") and l.contains("hammer"))
	_ok(said and float(sp.weak.cut) > 1.0 and float(sp.resist.crush) < 1.0, "WA9 an edge and not a hammer: said, and so")


class FakeValley extends Node:
	var world: Variant = null
	var local_slot := 0


class FakeLand extends Object:
	var wild_monsters: Variant = null


class FlatLand extends Object:
	func ground_y_at(_x: float, _z: float) -> float:
		return 2.0


## By day he lies with his head to the stone.
func _stone_at_his_head() -> void:
	var land := FlatLand.new()
	var m := CreatureMotion.new(CreatureLibrary.spec_of("vrykolakas"))
	m.begin()
	m.add(m.clips["rest"], 0.3)
	m.solve()
	var seen: Array = []
	for off: float in [0.0, PI]:                       # PI: planted, the grave the wrong way round
		for yaw: float in [0.0, 0.5, 2.3]:
			var head := Basis(Vector3.UP, yaw) * (m.xf[m.names.find("head")].origin - m.xf[m.names.find("body")].origin)
			var top := Vector3.ZERO                       # the stone at the head is all that stands high
			for q: Array in GraveDress.lay_out(land, AT, yaw + off, 7):
				if (q[0] as Transform3D).origin.y > top.y:
					top = (q[0] as Transform3D).origin
			seen.append(Vector2(head.x, head.z).normalized().dot(Vector2(top.x, top.z).normalized()))
	_ok(seen.slice(0, 3).all(func(d: float) -> bool: return d > 0.9) and seen.slice(3).all(func(d: float) -> bool: return d < -0.9), "WA13 he lies with his head to the stone %s" % [seen])
	land.free()


func _torch() -> void:
	var lv := FakeValley.new()
	var land := FakeLand.new()
	land.wild_monsters = _wild
	lv.world = land
	root.add_child(lv)
	var g := GraveFire.new()
	var b := _band("vrykolakas", 1, 71)
	b.by_day = true
	b.life = WildArts.round_of_doors.bind(b)
	b.door_shut = func(_bid: String) -> bool: return true
	_go(b, 30.0, AT + Vector3(0, 0, -200))
	var rec: Dictionary = b.occupants[0]
	var by := b.cell_to_world(rec.cell) + Vector3(0, 0, 1.2)
	_ok(String(rec.get("doing", "")) == "rest" and g.interact_candidates(lv, by, Vector3.FORWARD).is_empty(), "WA12 he lies there, and who has no light is offered nothing")
	var light := WeHandLight.new()
	light.name = WeHandLight.NODE_NAME
	light.set_process(false)
	light.lit = 1
	lv.add_child(light)
	b.by_day = false
	_ok(g.interact_candidates(lv, by, Vector3.FORWARD).is_empty(), "WA12 nor by night, with a light")
	b.by_day = true
	var c := g.interact_candidates(lv, by, Vector3.FORWARD)
	_ok(c.size() == 1 and g.interact_prompt(lv, c[0]).contains("[@interact]"), "WA12 by day with a light in his hand he is")
	_ok(c.size() == 1 and g.use_interact_target(lv, c[0]) and not bool(rec.alive) and _count("burns") == 1, "WA12 and it is the end of him")
	_ok(g.interact_candidates(lv, by, Vector3.FORWARD).is_empty(), "WA12 once")
	_wild.send_away(b)
	lv.queue_free()
	land.free()


const AFAR_M := 30.0

## The word a man had of `species` before he was within AFAR_M of it, walking up from 60 m ("" for none), and how far off it was then.
func _word_of(species: String, key: int, night: bool, planted: bool) -> Array:
	var b := _band(species, 2, key)
	b.by_day = not night
	if planted:
		b.arts = b.arts.duplicate()
		b.arts.erase("sign")
	var one := b.cell_to_world(b.occupants[0].cell)
	var got := ["", 0.0]
	var d := 60.0
	while d > AFAR_M and got[0] == "":
		_go(b, 0.5, one + Vector3(0, 0, d))
		d -= 0.7
		if not _said.is_empty():
			got = [String(_said[0][0]), d]
	_wild.send_away(b)
	return got


## WA11: whoever walks on hears of each of the lands' beasts at 30 m and more: going round them is the way past that costs nothing.
func _signs() -> void:
	var voices := CreatureVoices.new(1)
	voices._ear = Vector3.ZERO
	var heard := []
	voices.play = func(cue: StringName, _p: Vector3, _db: float, reach: float, _pitch: float, caption: String) -> void: heard.append([cue, reach, caption])
	var since: Dictionary = (DataRoot.load_json("monsters/wilds.json") as Dictionary).since
	var key := 80
	var words := {}
	for species: String in since:
		key += 1
		var night: bool = species in ["bone_coyote", "vrykolakas", "giant_scorpion"]
		var got := _word_of(species, key, night, false)
		heard.clear()
		voices.now += 1000.0
		voices.warning(species, Vector3(0, 0, -AFAR_M), got[0])
		var ok: bool = got[0] != "" and heard.size() == 1 and float(heard[0][1]) >= AFAR_M and String(heard[0][2]) != "" and not words.has(heard[0][2])
		_ok(ok, "WA11 %s lets a man know of it before he is at %d m (%s at %.0f m: %s)" % [species, AFAR_M, got[0], got[1], heard])
		if not heard.is_empty():
			words[heard[0][2]] = true
		if species == "vrykolakas":
			_ok(_word_of(species, key + 50, night, true)[0] == "", "WA11 planted, without the art: nothing is heard")


## The dead man awake and at him by night, with one house to knock at: [b, rec].
func _at_night(key: int, art := true) -> Array:
	var b := _band("vrykolakas", 1, key)
	b.by_day = false
	b.stops = [[AT + Vector3(20, 0, 0), AT + Vector3(21, 0, 0), "a"]]
	b.life = WildArts.round_of_doors.bind(b)
	b.door_shut = func(_bid: String) -> bool: return true
	b.arts = b.arts.duplicate()
	if not art:
		b.arts.erase("grave")
	_go(b, 4.0, AT + Vector3(0, 0, 5))
	return [b, b.occupants[0]]


func _by_knowing() -> void:
	var had := _hero.hp
	for art: bool in [true, false]:
		var planted := "" if art else "planted, without the art: "
		_hero.hp = 1.0e6
		var a := _at_night(61, art)
		var b: WildBestiary = a[0]
		var rec: Dictionary = a[1]
		var was := bool(rec.awake)
		b.by_day = true
		var away := AT + Vector3(0, 0, 5)
		_go(b, 1.0, away)
		_ok(was and bool(rec.awake) != art, "WA10 %sat first light he %s" % [planted, "lets him be" if art else "fights on"])
		_go(b, 40.0, AT + Vector3(0, 0, -200))
		_ok(not art or String(rec.get("doing", "")) == "rest", "WA10 %sand lies in his grave" % planted)
		_go(b, 3.0, AT + Vector3(0, 0, 2))
		_ok(bool(rec.awake) != art, "WA10 %sby day a man may stand beside him: %s" % [planted, "he lies" if art else "he is up"])
		b._damage_occupant(rec, 10.0, "heat", 0, Vector3.FORWARD, 0, "spell")
		_ok(bool(rec.alive) != art, "WA10 %sfire on him there: %s" % [planted, "that is his end" if art else "he burns and stands"])
		_wild.send_away(b)
		_hero.hp = 1.0e6
		var c := _at_night(62, art)
		var b2: WildBestiary = c[0]
		b2.within = func(p: Vector3) -> String: return "a" if p.x > AT.x + 20.5 else ""
		var blows := [0]
		b2.enemy_attack_resolved.connect(func(_e: Dictionary) -> void: blows[0] += 1)
		_said = []
		_go(b2, 60.0, AT + Vector3(22.5, 0, 0))
		if art:
			_ok(not bool(c[1].awake) and blows[0] == 0 and _count("knock") >= 1, "WA10 under a roof he does not follow; he knocks there (%d knocks, %d blows)" % [_count("knock"), blows[0]])
			_ok(_count("dog") >= 1 and _said.find(_said.filter(func(r: Array) -> bool: return r[0] == "dog")[0]) < _said.find(_said.filter(func(r: Array) -> bool: return r[0] == "knock")[0]), "WA10 a dog whines before he knocks")
		else:
			_ok(bool(c[1].awake) or blows[0] > 0, "WA10 planted, without the art: he goes in after him (%d blows)" % blows[0])
		_wild.send_away(b2)
	_hero.hp = 1.0e6
	var d := _at_night(63)
	var b3: WildBestiary = d[0]
	b3.by_day = true
	_go(b3, 60.0, AT + Vector3(0, 0, -200))
	var full := (d[1].ai as MonsterAI).hp
	b3._damage_occupant(d[1], 10.0, "cut", 0, Vector3.FORWARD, 0, "melee")
	var first := full - (d[1].ai as MonsterAI).hp
	_go(b3, 2.0, AT + Vector3(0, 0, 3))
	var up := bool(d[1].awake)
	var mid := (d[1].ai as MonsterAI).hp
	b3._damage_occupant(d[1], 10.0, "cut", 0, Vector3.FORWARD, 0, "melee")
	var second := mid - (d[1].ai as MonsterAI).hp
	_ok(up and first > second * 2.5, "WA10 an edge in his sleep takes thrice as much, and he is up (%.0f, then %.0f)" % [first, second])
	_wild.send_away(b3)
	_hero.hp = had
	_ok(_wild.has_grave("vrykolakas") and not _wild.has_grave("barrow_wight"), "WA10 he is there by day, another of the night is not")
	var recs := [{"pos": Vector2.ZERO, "radius": 50.0, "buildings": [{"id": "h", "pos": Vector2(10, 0), "half": Vector2(4, 3), "y": 2.0, "door": Vector2(10, 3), "rot": 0}]}]
	_ok(WildArts.house_of_town(recs, Vector3(10, 2.2, 0)) == "h" and WildArts.house_of_town(recs, Vector3(10, 2.2, 4)) == "" and WildArts.house_of_town(recs, Vector3(10, 2.2, 2.95)) == "", "WA10 in the house, before it, and on its step")
