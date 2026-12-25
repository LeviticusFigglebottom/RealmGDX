extends SceneTree
## What the people of a country town say of their own accord (SettlementVoice; QA AUDIT_9 point 3: twenty people of Evebrook had five
## sentences between them, the children too). Twenty people of each place of three countries, on two days:
##   VO1  within a day no sentence twice, and somebody asked a second time says another thing
##   VO2  one in three names a shop, a town or a wild place one can go and see
##   VO3  a child speaks as a child, a calling's lines come from that calling
##   VO4  a dearth is spoken of, by those it touches in their own words; without it nobody speaks of it
##   VO7  what happened in the place is told by those who were old enough then as their own, by the others as hearsay
##   VO5  every row can be said: no {token} left, each age has enough for a day's talk
##   VO6  PLANTED: the old talk of the place, four to eight sentences for everybody, fails VO1 by the same measure
##   godot --headless --path game --script res://world/settlement/tests/test_settlement_voice.gd [-- show]

const D := preload("res://world/region/region_design.gd")
const ASKED := 20

var u := preload("res://people/tests/t_util.gd").new("settlement_voice")
var doc: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	doc = SettlementVoice.doc()
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(1)
	var places := 0
	var twice: Array = []
	var few: Array = []
	var wrong: Array = []
	var dearth: Array = []
	var quiet: Array = []
	var broken: Array = []
	var planted := 0
	var used := {}
	for s in [1, 2, 3]:
		var d := RegionDesign.new()
		d.setup(bel, s, D.make_plan(s, [], 0, {}), true)
		for rec: Dictionary in d.settlement_recs:
			var cast := SettlementPeople.cast(rec, s)
			var folk := _asked(cast["residents"])
			if folk.size() < 8:
				continue
			places += 1
			var c: Vector2 = rec["pos"]
			var wild := [{"title": "the fairy ring", "pos": Vector3(c.x + 300, 0, c.y)}, {"title": "the ruined tower", "pos": Vector3(c.x, 0, c.y - 700)},
				{"title": "the oracle's cave", "pos": Vector3(c.x - 5000, 0, c.y)}]
			var shops := TownModel.plan_town(s, TownSizes.from_record(rec))
			var label := "%s of seed %d" % [rec["name"], s]
			for crises: Array in [[], ["famine"]]:
				var facts := SettlementVoice.town_facts(rec, cast, d.settlement_recs, shops, wild, crises)
				var last := {}
				var said := {}
				for day in [3, 4]:
					said = SettlementVoice.next_day(said)
					var texts := {}
					var first := {}
					var see := 0
					var of_it := 0
					var words := {}
					for turn in 2:                       # round the whole place once, then everybody again
						for r: Dictionary in folk:
							var q := SettlementVoice.pick(facts, r, {"hour": 11.0, "wet": false}, day, said, s)
							var text := String(q.get("text", ""))
							if text == "" or texts.has(text):
								twice.append("%s day %d: %s" % [label, day, text])
							if text.contains("{") or text.contains("the The") or text.contains("  ") or text.contains("oracle"):
								broken.append(text)
							texts[text] = true
							var row: Dictionary = (doc["rows"] as Array)[int(q.get("id", 0))]
							used[int(q.get("id", 0))] = true
							if row.has("who") and not String(r["age_band"]) in (row["who"] as Array):
								wrong.append(text)
							if row.has("job") and not (str(row["job"]).contains(String(r["role"])) or str(row["job"]).contains(String(r.get("calling", "-")))):
								wrong.append(text)
							if row.has("matter") and crises.is_empty():
								quiet.append(text)
							if String(last.get(r["id"], "")) == text:
								twice.append("%s: %s says the same again: %s" % [label, r["name"], text])
							last[r["id"]] = text
							if turn == 0:
								first[r["id"]] = text
								see += int(bool(q.get("see", false)))
								if row.has("matter"):
									of_it += 1
									words[int(q["id"])] = true
					if see * 3 < folk.size():
						few.append("%s day %d: %d of %d" % [label, day, see, folk.size()])
					if not crises.is_empty() and (of_it < 3 or words.size() < 2):
						dearth.append("%s day %d: %d in %d ways" % [label, day, of_it, words.size()])
					if OS.get_cmdline_user_args().has("show") and s == 1 and day == 3:
						print("  -- %s, a %s, %s" % [rec["name"], rec.get("tier", "?"), str(crises)])
						for r3: Dictionary in folk:
							print("     %s (%s, %s): %s" % [r3["name"], r3["age_band"], r3["role"], first[r3["id"]]])
			var old := SettlementPeople.talk(rec, d.settlement_recs, s)
			planted += int(old.size() < folk.size())
	u.check(places >= 6 and twice.is_empty(), "VO1 no sentence twice within a day, in %d places" % places, twice.slice(0, 5))
	u.check(few.is_empty(), "VO2 one in three names something to go and see", few.slice(0, 6))
	u.check(wrong.is_empty(), "VO3 a child speaks as a child, a smith as a smith", wrong.slice(0, 5))
	u.check(dearth.is_empty() and quiet.is_empty(), "VO4 a dearth is told by those it touches, and only then", [dearth.slice(0, 5), quiet.slice(0, 5)])
	_past()
	u.check(broken.is_empty() and _ages_have_enough(), "VO5 every row can be said (%d of %d heard)" % [used.size(), (doc["rows"] as Array).size()], broken.slice(0, 5))
	u.check(planted == places, "VO6 planted: the old talk of the place has too few sentences for twenty people", planted)
	quit(u.finish())


class History extends RefCounted:
	var evs: Array = []
	func event_count() -> int: return evs.size()
	func events_since(i: int, _imp: float, _secret: bool) -> Array: return evs.slice(i)
	func get_tick() -> int: return 100 * 360 * 1440


## A flood twenty years ago in town 7, an older one, a fire elsewhere; and one more event while the journey runs.
func _past() -> void:
	var E := preload("res://people/people_enums.gd")
	var h := History.new()
	var add := func(kind: StringName, place: int, years: int) -> void:
		h.evs.append({"id": h.evs.size() + 1, "kind": E.EVENT_KINDS.find(kind), "place": place, "tick": (100 - years) * 360 * 1440, "text": ""})
	add.call(&"Flood", 7, 60)
	add.call(&"Flood", 7, 20)
	add.call(&"FireStarted", 8, 3)
	add.call(&"Sacked", 7, 90)
	var got := SettlementVoice.past_of(h, 7)
	var first := got == {"flood": 20 * 360}
	add.call(&"Sacked", 7, 1)
	var then := SettlementVoice.past_of(h, 7)
	var rec := {"id": "t", "name": "Testham", "pos": Vector2.ZERO, "buildings": [], "tier": "village", "trade": "grain"}
	var folk := [{"id": "old", "name": "Ada Reed", "age": 60, "age_band": "elder", "role": "commoner", "work": "", "home": "", "household": "h"},
		{"id": "boy", "name": "Bo Reed", "age": 9, "age_band": "child", "role": "child", "work": "", "home": "", "household": "h"}]
	var facts := SettlementVoice.town_facts(rec, {"residents": folk}, [rec], [], [], [], got)
	var rows: Array = (doc["rows"] as Array).filter(func(r: Dictionary) -> bool: return String(r.get("past", "")) == "flood")
	var fits := func(p: Dictionary) -> Array: return rows.filter(func(r: Dictionary) -> bool: return SettlementVoice._fits(r, facts, p, {})).map(func(r: Dictionary) -> bool: return bool(r["saw"]))
	var heard := ""
	for day in 12:
		heard += String(SettlementVoice.pick(facts, folk[0], {"hour": 11.0}, day, {}, 5).get("text", "")) + "|"
	u.check(first and then == {"flood": 20 * 360, "sack": 360} and fits.call(folk[0]) == [true] and fits.call(folk[1]) == [false] and heard.contains("with a goose") and heard.contains("ago"),
		"VO7 who was there tells it as their own, who was not as hearsay", [got, then, heard.get_slice("|", 0)])


## Twenty people of the place, every age among them when it has them.
func _asked(all: Array) -> Array:
	var out: Array = []
	var step := maxi(1, all.size() / ASKED)
	for i in range(0, all.size(), step):
		if out.size() < ASKED:
			out.append(all[i])
	return out


func _ages_have_enough() -> bool:
	for band: String in ["child", "youth", "adult", "elder"]:
		var n := (doc["rows"] as Array).filter(func(r: Dictionary) -> bool: return not r.has("job") and not r.has("when") and not r.has("matter") and band in (r.get("who", [band]) as Array)).size()
		if n < 12:
			return false
	return true
