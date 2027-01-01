extends SceneTree
## Cloud W: a common man carries his ruler's answer to a neighbour's envoy (EnvoyBearer; the Chronicle's own rules: chronicle/tests/bear.sh).
##   EB1  an envoy comes to the court of the ruler he serves, and says who, how much and until when; he wears no crown himself
##   EB2  as it is: what his ruler answers happens, his own purse is untouched, and nobody waits any more
##   EB3  out of his own purse: the price leaves it once, there is no war; without the coin nothing moves at all
##   EB4  a ruder word brings more wars than a kinder one, over the same embassies
##   EB5  the war that comes of it says to him "you brought the no", to another man only that it was refused
##   EB6  saved with the envoy waiting and loaded: he still waits, and the same answer does the same
##   PLANT (EB_PLANT=1) the way is lost on the road (always as it is): EB4 must go red
##   godot --headless --path game --script res://tests/war/test_envoy_bearer.gd

const U := preload("res://people/tests/t_util.gd")
const DAYS := 130
const WORLDS := [["old_empire", 2], ["free_cities", 2], ["shattered_provinces", 3], ["free_cities", 6]]

var u: RefCounted


func _initialize() -> void:
	_go.call_deferred()


func _boot(preset: String, seed_v: int, year: int) -> ValleySession:
	var s := ValleySession.new()
	var b := s.boot({"preset": preset, "seed": seed_v, "jump_in_year": year, "player_slots": [0], "config_overrides": {"politics.model": "living", "economy.model": "living"}})
	return s if bool(b.get("ok", false)) else null


func _way(w: String) -> String:
	return EnvoyBearer.AS_IS if OS.get_environment("EB_PLANT") == "1" and w != EnvoyBearer.PAID else w


func _load(path: String) -> ValleySession:
	var s := _boot("old_empire", 1, 0)
	return s if bool(s.load_valley(path).get("ok", false)) else null


func _go() -> void:
	u = U.new("envoy_bearer")
	var saves: Array[String] = []
	for w: Array in WORLDS:
		var s := _boot(w[0], w[1], 2)
		if not u.check(s != null, "boot %s %d" % w):
			continue
		for d in DAYS:
			s.chronicle.call(&"advance_days", 1)
			var k := EnvoyBearer.waiting(s, 0)
			if k.is_empty() or int(k["until"]) - int(s.chronicle.call(&"get_tick")) < 2 * 1440:
				continue
			var path := OS.get_user_data_dir().path_join("bearer_%d.rlmsav" % saves.size())
			if bool(s.save_valley(path).get("ok", false)):
				saves.append(path)
			if saves.size() == 1:
				_first(s, k)
			break
	if u.check(not saves.is_empty(), "EB1 an envoy waits at the court of the ruler he serves, in %d of %d worlds within four months" % [saves.size(), WORLDS.size()]):
		_answers(saves)
	quit(u.finish())


func _first(s: ValleySession, k: Dictionary) -> void:
	var desk := s.directive_desk()
	u.check(not desk.is_ruler(0) and desk.embassies(0).is_empty() and String(k["realm_name"]) != "" and int(k["coin"]) >= 50 and int(k["price_cp"]) == int(k["coin"]) * 10
			and int(k["until"]) - int(k["since"]) == 5 * 1440, "EB1 he wears no crown, and can say who asks, how much and until when", k)
	s.surfaces.credit_coin(0, 5 - s.surfaces.coin_of(0))
	s.purse.adopt(0)
	var poor := EnvoyBearer.carry(s, 0, EnvoyBearer.PAID)
	u.check(not bool(poor["ok"]) and poor["error"] == "purse" and s.surfaces.coin_of(0) == 5 and EnvoyBearer.waiting(s, 0).get("key") == k["key"], "EB3 without the coin nothing moves, and the envoy waits", poor)


func _answers(saves: Array[String]) -> void:
	var wars := {}
	var told := 0
	var wrong := 0
	for path: String in saves:
		for way: String in EnvoyBearer.WAYS:
			var s := _load(path)
			if not u.check(s != null, "load " + path.get_file()):
				return
			var k := EnvoyBearer.waiting(s, 0)
			if way == EnvoyBearer.AS_IS:
				u.check(not k.is_empty(), "EB6 saved and loaded, the envoy still waits", k.get("key", ""))
			s.surfaces.credit_coin(0, 9000)
			s.purse.adopt(0)
			var c0 := s.surfaces.coin_of(0)
			var r := EnvoyBearer.carry(s, 0, _way(way))
			var left := c0 - s.surfaces.coin_of(0)
			var gone := EnvoyBearer.waiting(s, 0).is_empty() and not bool(EnvoyBearer.carry(s, 0, way)["ok"])
			if way == EnvoyBearer.PAID:
				u.check(bool(r["ok"]) and left == int(k["price_cp"]) and not bool(r["war"]) and gone, "EB3 out of his own purse: %d coppers, once, and no war" % left, r)
				continue
			wars[way] = int(wars.get(way, 0)) + int(bool(r["war"]))
			if way == EnvoyBearer.AS_IS:
				u.check(bool(r["ok"]) and left == 0 and bool(r["paid"]) == bool(k["pays"]) and gone, "EB2 his ruler's answer as it is (%s)" % ("the coin" if bool(k["pays"]) else "a no"), r)
			if bool(r["war"]):
				for row: Dictionary in s.chronicle.call(&"war_terms", s.directive_desk().person_of(0)):
					if int(row["realm"]) == int(k["realm"]):
						var mine := ValleyWarCampaign.why_war(row)
						var other := ValleyWarCampaign.why_war(row.merged({"why_mine": false}, true))
						told += int(mine.contains("you brought the no") and not other.contains("you") and other.contains("refused"))
						wrong += int(not (mine.contains("you brought the no") and other.contains("refused")))
	u.check(int(wars.get(EnvoyBearer.RUDER, 0)) > int(wars.get(EnvoyBearer.KINDER, 0)) and int(wars.get(EnvoyBearer.RUDER, 0)) >= int(wars.get(EnvoyBearer.AS_IS, 0)), "EB4 a ruder word brings more wars than a kinder one", wars)
	u.check(told > 0 and wrong == 0, "EB5 the herald tells him that he brought the no", [told, wrong])
