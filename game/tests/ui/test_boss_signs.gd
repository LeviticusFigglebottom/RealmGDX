extends SceneTree
## The words of every lord's strokes (BossLessons), and what a player has learnt of them.
##   BS1  over all lords, in their own fight and in their hall: the sign of each stroke is three words or fewer and can be read in the time its
##        blow takes, about 15 letters a second and never under 0.8 s, in the part of the fight where it first comes; planted: the whole
##        sentence is the sign, as before. A blow too quick for that has no sign (BossLessons.readable; what it teaches is said after it): these
##        are QUIET, and their number may only fall. A later, quicker one of a stroke already told is listed.
##   BS2  the words are true: nobody is told to meet a blow that breaks a guard, or when he has nothing to meet it with; planted: a guard_break
##        stroke read as "parry" is not told so
##   BS3  a sign goes after two right answers, with light hints after the first, with none it never comes; planted: it is told for ever
##   BS4  the save: right answers count wherever he met that lord, a stroke that felled him begins anew, the round trip holds, a save without
##        them keeps its old shape, another player has none
##   BS6  who is felled by a stroke is told which it was and what answers it: every stroke has both parts; planted: one without an answer is named
##   BS5  the journal has the whole sentence under the lord's name, and nothing of a stroke he has not been told of
## godot --headless --path game --script res://tests/ui/test_boss_signs.gd   (exit = failures)

## Strokes that fall in under 0.8 s where they first come (0.66 to 0.74 s, an ordinary delve): his body alone tells them.
const QUIET: Array[String] = ["smuggler_queen (hall)/cutlass", "goblin_warchief/sweep", "den_mother/sweep", "thorn_queen/sweep", "vault_warden/left_cut", "vault_warden/right_cut"]
const U := preload("res://people/tests/t_util.gd")
var u: Object
var monsters := MonsterData.new()
var hurry := 1.0                        # what the hardest delve makes of a wind-up
var no_body: Array[String] = []


func _initialize() -> void:
	u = U.new("boss_signs")
	monsters.load_all()
	_words()
	_why()
	_learning()
	_journal()
	quit(u.finish())


## [{id, def, tx, bodies}]: every lord as he is met anywhere, and in the hall that was made for him.
static func lords() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for b: Dictionary in DbBossBook.data().bosses:
		var tx: Dictionary = (DbBossBook.text().bosses as Dictionary)[String(b.id)]
		out.append({"id": String(b.id), "def": b, "tx": tx, "name": String(b.id)})
		if b.has("hall"):
			out.append({"id": String(b.id), "def": DbBossBook.in_hall(b), "tx": DbBossBook.words_in_hall(tx), "name": "%s (hall)" % b.id})
	return out


## The shortest wind-up a body of this lord has where he is met (DungeonBestiary: its own first blow, then what the fights' table says of it).
func _base(def: Dictionary) -> float:
	var least := INF
	for sp: Variant in def.get("bodies", []):
		var got := monsters.resolve_species(String(sp))
		var attacks: Array = got.get("attacks", [])
		if attacks.is_empty():
			continue
		var s := clampf(float((attacks[0] as Dictionary).get("windup_s", 0.5)), 0.35, 1.0)
		var t := EncounterTuning.species(String(sp))
		if t.is_empty():
			t = EncounterTuning.kind(String(got.get("archetype_id", "")))
		if t.has("windup_s"):
			s = maxf(float(t.windup_s), CombatProfiles.telegraph_min_sec())
		least = minf(least, s)
	if not is_finite(least):
		no_body.append(String(def.id))
		return 0.5
	return maxf(CombatProfiles.telegraph_min_sec(), least * hurry)


## [[lord, stroke, part, words, seconds]] of every stroke in every part it comes in, the first part first.
func _all(long := false) -> Array:
	var out: Array = []
	for l: Dictionary in lords():
		var card := {"id": l.id, "def": l.def, "tx": l.tx, "name": "Somebody", "given": "Somebody", "body": "troll", "place": "the place", "near": "the town"}
		var fight := DbBossFight.new(l.def, {}, [])
		for p in fight.phases().size():
			fight.phase = p
			var here := {}
			var row := fight.phase_row()
			var many := maxi((row.get("strokes", []) as Array).size(), 2 * int(row.get("every", 3)))
			for n in range(1, many + 1):
				var w := fight.windup(n, _base(l.def), false)
				var st := String(w.stroke) if String(w.stroke) != "" else String(w.sig)
				if st != "":
					here[st] = [w, float(w.s)]
			if bool(row.get("charge", false)):
				var c := fight.shape("charge")
				here["charge"] = [c, clampf(_base(l.def) * float(row.get("windup_k", 1.0)) * float(c.windup_k), maxf(0.6, float(((DbBossBook.data().get("rules", {}) as Dictionary).get("tell_s", [0.6]) as Array)[0])), 2.6)]
			for st: String in here:
				var w: Dictionary = here[st][0]
				var words := BossLessons.sentence(card, st, String(w.read), false) if long else BossLessons.short(card, st, String(w.read), bool(w.guard_break), true)
				out.append([l.name, st, p, words, float(here[st][1]), bool(w.guard_break), BossLessons.short(card, st, String(w.read), bool(w.guard_break), false)])
	return out


func _words() -> void:
	var rows := _all()
	var too_long: Array = []
	var never: Array = []
	var quick: Array = []
	var untrue: Array = []
	var met := {}
	for r: Array in rows:
		var words := String(r[3])
		if words == "" or words.split(" ").size() > 3 or words.length() > ValleyHUD.SIGN_SHORT:
			too_long.append(r)
		var first := not met.has("%s/%s" % [r[0], r[1]])
		met["%s/%s" % [r[0], r[1]]] = true
		if not BossLessons.readable(words, float(r[4])):
			(never if first else quick).append("%s/%s part %d: %s in %.2f s" % [r[0], r[1], int(r[2]) + 1, words, r[4]])
		if bool(r[5]) and words == "Meet it!" or String(r[6]) == "Meet it!":
			untrue.append(r)
	print("  %d strokes of %d lords; without a sign in a later part, too quick: %s" % [met.size(), lords().size(), "; ".join(quick)])
	hurry = 0.75
	var hard := {}
	for r: Array in _all():
		if BossLessons.readable(String(r[3]), float(r[4])):
			hard["%s/%s" % [r[0], r[1]]] = true
	hurry = 1.0
	print("  on the hardest delve %d of %d strokes are ever told; no body: %s" % [hard.size(), met.size(), no_body])
	u.check(met.size() > 40 and too_long.is_empty(), "BS1 three words or fewer for every stroke", too_long)
	var new := never.filter(func(l: String) -> bool: return not QUIET.has(l.get_slice(" part ", 0)))
	print("  too quick for any words: %s" % "; ".join(never))
	u.check(new.is_empty() and no_body.is_empty(), "BS1 each can be read before the blow falls, where it first comes, but for %d quick ones that show none" % QUIET.size(), new)
	var sentences := _all(true).filter(func(r: Array) -> bool: return not BossLessons.readable(String(r[3]), float(r[4])))
	u.check(sentences.size() > rows.size() / 2, "BS1 planted: the whole sentence as the sign cannot be read (%d of %d)" % [sentences.size(), rows.size()])
	u.check(untrue.is_empty(), "BS2 nobody is told to meet what he cannot meet", untrue)
	var card := {"id": "x", "tx": {}, "name": "x"}
	u.check(BossLessons.short(card, "s", "parry", false, true) == "Meet it!" and BossLessons.short(card, "s", "parry", true, true) == "Get clear!" and BossLessons.short(card, "s", "parry", false, false) == "Get clear!",
		"BS2 planted: a blow no guard holds, read as one to meet, is still told rightly")


## Strokes of a lord whose sentence tells no answer, or does not say what he does.
func _dumb(cards: Array) -> Array:
	var out: Array = []
	for c: Array in cards:
		var said := BossLessons.sentence(c[0], c[1], c[2], true)
		var tell := DbBossBook.line(c[0], "tells/%s" % c[1])
		var answer := (DbBossBook.line(c[0], "reads/%s" % c[2]) if String(c[2]) != "" else "") + DbBossBook.line(c[0], "answer/%s" % c[1])
		if tell == "" or answer.strip_edges() == "" or not said.begins_with(tell) or said.contains("{") or said.contains("tells/"):
			out.append("%s/%s (%s): %s" % [c[0].id, c[1], c[2], said])
	return out


func _why() -> void:
	var cards: Array = []
	var met := {}
	for l: Dictionary in lords():
		var card := {"id": l.id, "def": l.def, "tx": l.tx, "name": "Somebody", "given": "Somebody", "body": "troll", "place": "the place", "near": "the town"}
		var fight := DbBossFight.new(l.def, {}, [])
		for p in fight.phases().size():
			fight.phase = p
			var row := fight.phase_row()
			for n in range(1, maxi((row.get("strokes", []) as Array).size(), 2 * int(row.get("every", 3))) + 1):
				var w := fight.windup(n, 0.6, false)
				var st := String(w.stroke) if String(w.stroke) != "" else String(w.sig)
				var k := "%s/%s/%s" % [l.name, st, w.read]
				if st != "" and not met.has(k):
					met[k] = true
					cards.append([card, st, String(w.read)])
	var dumb := _dumb(cards)
	u.check(cards.size() > 40 and dumb.is_empty(), "BS6 of %d strokes whoever falls by one is told what it was and what answers it" % cards.size(), dumb)
	var bare := {"id": "x", "tx": {"tells": {"cut": "It cuts."}}, "name": "x"}
	u.check(_dumb([[bare, "cut", ""]]).size() == 1, "BS6 planted: a stroke with no answer is named")


func _learning() -> void:
	var full := range(4).map(func(n: int) -> bool: return BossLessons.shown("full", n))
	var light := range(4).map(func(n: int) -> bool: return BossLessons.shown("light", n))
	var none := range(4).map(func(n: int) -> bool: return BossLessons.shown("none", n))
	u.check(full == [true, true, false, false] and light == [true, false, false, false] and none == [false, false, false, false], "BS3 until twice, with light hints once, with none never", [full, light, none])
	BossLessons.planted_always = true
	u.check(BossLessons.shown("full", 2), "BS3 planted: it is told for ever")
	BossLessons.planted_always = false
	var save := SiteDungeonSave.new()
	var k := "pillar_troll/charge"
	var bare := SiteDungeonSave.new()
	bare.visit_level(0, "a", 0)
	save.visit_level(0, "a", 0)
	save.learn_stroke(0, "a", k + "|told")
	save.learn_stroke(0, "a", k + "|right")
	save.learn_stroke(0, "b", k + "|right")
	u.check(BossLessons.rights(save, 0, k) == 2 and BossLessons.told(save, 0, k) and BossLessons.rights(save, 0, "pillar_troll/fists") == 0 and BossLessons.rights(save, 1, k) == 0, "BS4 one right answer here and one there are two, of this stroke, this player's")
	var twin := SiteDungeonSave.new()
	twin.load_shared_dict(save.save_shared_dict())
	twin.from_dict(0, JSON.parse_string(JSON.stringify(save.to_dict(0))))
	u.check(twin.state_hash() == save.state_hash() and BossLessons.rights(twin, 0, k) == 2, "BS4 kept through a save", BossLessons.rights(twin, 0, k))
	u.check(not JSON.stringify(bare.to_dict(0)).contains("boss_strokes") and not bool(save.learn_stroke(0, "a", k + "|nonsense").ok), "BS4 a save without them keeps its shape, and nonsense is not kept")
	save.learn_stroke(0, "b", k + "|felled")
	u.check(BossLessons.rights(save, 0, k) == 0 and BossLessons.told(save, 0, k), "BS4 it felled him: its sign comes again, the sentence is not said twice")


func _journal() -> void:
	const Lord := preload("res://world/dungeons/db/tests/test_db_lord_event.gd")
	var plan: Dictionary = Lord.troll_place("bs")
	var save := SiteDungeonSave.new()
	u.check(BossLessons.learnt(plan, {}, save, 0, "bs").is_empty(), "BS5 nothing fought, nothing written")
	save.learn_stroke(0, "bs", "pillar_troll/charge|told")
	save.learn_stroke(0, "bs", "pillar_troll/fists|right")
	var got := BossLessons.learnt(plan, {}, save, 0, "bs")
	var card := DbBossBook.card(plan)
	u.check(String(got.get("name", "")) == String(card.name) and (got.get("parts", []) as Array).size() == 1 and String(got.parts[0].text).begins_with(DbBossBook.line(card, "tells/charge")), "BS5 the charge under his name, and no other stroke", got)
