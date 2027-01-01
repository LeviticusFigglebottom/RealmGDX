extends SceneTree
## Cloud PR gate: what people say of whoever rules fits where the throne stands and how long they have sat on it (TownWorld.throne).
##   TW1 the facts: the realm's own capital has the seat; a ruler is new for a season; nobody knows nothing of it
##   TW2 in the town of the throne nobody says that it is far away; they have words of their own
##   TW3 of a ruler of two days nobody speaks as if of years; they say that they are new
##   TW4 yesterday is not "just now"
##   TW5 PLANTED: without the two facts the far-off words and the old habits come, as they did
##   godot --headless --path game --script res://tests/pr/test_throne_words.gd   (exit = failures; seconds)

const U := preload("res://people/tests/t_util.gd")
const Grammar := preload("res://dialogue/text_grammar.gd")
const FAR := ["so far off", "never see this one", "far end of", "under the fold", "sneezes", "five days' ride", "a long way from", "ask the way", "small name in a big", "capital once", "the capital. He writes"]
const YEARS := ["each year", "last year", "Not this year", "has held so far", "firm hand", "roads safe", "Fat on our taxes", "fair ruler", "name day"]

var u: Object


func _initialize() -> void:
	u = U.new("throne_words")
	_go.call_deferred()


## Everything said of the one who rules with these facts of the world, from every pool a townsman draws from.
func said(more: Dictionary) -> Array:
	var g := Grammar.new()
	var out: Array = []
	var w := {"rule": "vast", "hold": "shaky", "realms": 3, "realms_said": "three", "wild": 1}
	w.merge(more, true)
	var facts := {"world": w, "place": {"ruler": "Dagna of Draaefell", "faction": "the Empire", "settlement": "Belorgard", "policies": []}}
	for pool: String in ["world.rule.vast", "world.rule.wide", "world.hold.shaky", "world.hold.firm", "politics.ruler_praise", "politics.ruler_complain"]:
		for s in 60:
			var t: String = g.realise(pool, facts, s, {"transforms": false})
			if not t in out:
				out.append(t)
	return out


static func having(lines: Array, words: Array) -> Array:
	return lines.filter(func(t: String) -> bool: return words.any(func(x: String) -> bool: return t.contains(x)))


func _go() -> void:
	var r := {"capital": 7, "last_succession_tick": 100 * 1440}
	var a := TownWorld.throne(r, 7, 102 * 1440)
	var b := TownWorld.throne(r, 8, 300 * 1440)
	u.check(a == {"seat": true, "new_ruler": true} and b.is_empty() and TownWorld.throne({}, 7, 5).is_empty() and TownWorld.throne({"capital": 7, "last_succession_tick": -1}, 8, 5).is_empty(),
		"TW1 the throne's town and a new ruler are known, and nothing where there is nothing", [a, b])
	var seat := said({"seat": true})
	u.check(having(seat, FAR).is_empty() and having(seat, ["in our own hall", "from this town"]).size() == 2 and seat.all(func(t: String) -> bool: return t != "" and not t.contains("{")),
		"TW2 where the throne stands nobody calls it far", [having(seat, FAR), seat.size()])
	var fresh := said({"new_ruler": true})
	u.check(having(fresh, YEARS).is_empty() and having(fresh, ["new to it", "New name on the decrees", "any harm yet", "used to that"]).size() >= 4, "TW3 a ruler of two days is new to them", having(fresh, YEARS))
	u.check(TownFates.ago(0) == "just now" and TownFates.ago(1) == "yesterday" and TownFates.ago(2) == "two days ago" and TownFates.ago(5) == "a few days ago", "TW4 yesterday is yesterday")
	var old := said({})
	u.check(having(old, FAR).size() >= 6 and having(old, YEARS).size() >= 5, "TW5 PLANTED: without the facts it is said as it was", [having(old, FAR).size(), having(old, YEARS).size()])
	quit(u.finish())
