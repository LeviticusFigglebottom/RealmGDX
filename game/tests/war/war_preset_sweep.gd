extends SceneTree
## Cloud U (docs/cloud/u/PRESETS.md): war from above and from below in every realm preset, measured in the Chronicle alone.
## Not a test: a table. The worlds are New Journey's own (MainMenu grows them with the preset, the way to begin and the seed),
## the crowns CrownPicker's, the banners ValleyService's; nothing is walked and no body is built.
##   REALMS  one row a world: the realms alive, the three crowns (men, stronger neighbours, treasury)
##   CROWN   one row a crown: neighbours, wars that can be declared at once, who answers, leagues; then the war a sensible
##           ruler begins (WAR easy: the neighbour he outweighs most; WAR hard: the strongest one, his league called first
##           where one would come), hour by hour: hours to the first battle, how it ends when he takes the best terms on offer
##   QUIET   the same crown left alone for two years: the wars brought to it, the calls to arms, whether the reign lasts
##   BELOW   one row a world and way to begin (sandbox, war): the town's realm at war on the first day and the share of days
##           over two years; the serjeant's banners with a war on the first evening, the days until there is one
##   SUM     every number of a preset; at the end three tables for docs/cloud/u/PRESETS.md
## Run:
##   godot --headless --path game --script res://tests/war/war_preset_sweep.gd
##   SWEEP_PRESETS=dark_age,free_cities SWEEP_SEEDS=1,2 SWEEP_PARTS=realms,war,quiet,below   (all by default)
##   SWEEP_RULES=politics.war_frequency=constant,history.epoch_years=20   a rule of the realm tried before it is made
##   SWEEP_WAYS=sandbox,war   the ways to begin of BELOW

const PRESETS: Array[String] = ["old_empire", "shattered_provinces", "dark_age", "free_cities", "frontier_colonies", "daggerfall_classic"]
const SEEDS: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12]
const DAY := 1440
const QUIET_DAYS := 720
const WAR_CAP_DAYS := 90
const D_WAR := 6                       # core_tokens.h DIR_DECLARE_WAR
const D_LEAGUE := 14                   # DIR_CALL_LEAGUE
const D_BREAK := 16                    # DIR_BREAK_PACT, where the Chronicle has it
const TERMS_WON: Array[int] = [10, 8, 7]       # a town, a tribute, a plain peace: the best first
const TERMS_LOST: Array[int] = [7, 9, 11]      # a plain peace, a tribute, a town: the cheapest first


class StubSession:
	extends RefCounted
	var chronicle: Object = null
	var active_settlement_id := 0


class StubHost:
	extends Node
	var session: StubSession = StubSession.new()
	var local_slot := 0


var _tmp := ""
var _menu: MainMenu = null
var _host: StubHost = null
var _service: ValleyService = null
var _sum := {}
var _tables: Array[String] = [
	"| Realm | Realms | Crowns offered (great, middling, beset) | Median men | Wars a crown can declare | Bound to all / at war already | League where one is feared | Neighbours answer a great crown |",
	"| --- | --- | --- | --- | --- | --- | --- | --- |"]
var _tables2: Array[String] = [
	"| Realm | First battle, median h (fought before 08:00) | First battle won: weakest foe / strongest foe | War over, median days | How it ends | Attacked in 2 years, a crown | Reigns that last |",
	"| --- | --- | --- | --- | --- | --- | --- |"]
var _tables3: Array[String] = [
	"| Realm | Way | Town at war on day 0 | A company to march with on day 0 | Days of 2 years: town at war | with a company to march with |",
	"| --- | --- | --- | --- | --- | --- |"]


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _list(env: String, all: Array) -> Array:
	var s := OS.get_environment(env)
	return all if s == "" else Array(s.split(","))


func _run() -> void:
	_tmp = OS.get_user_data_dir().path_join("war_preset_sweep")
	DirAccess.make_dir_recursive_absolute(_tmp)
	_menu = (load("res://scenes/menu/main_menu.tscn") as PackedScene).instantiate() as MainMenu
	_menu.saves_root = _tmp.path_join("saves")
	_menu.prefs_dir = _tmp.path_join("prefs")
	_menu.auto_quit_on_exit = false
	root.add_child(_menu)
	_menu.ensure_initialized()
	_host = StubHost.new()
	root.add_child(_host)
	_service = ValleyService.new()
	_service.host = _host
	var parts := _list("SWEEP_PARTS", ["realms", "war", "quiet", "below"])
	for preset: String in _list("SWEEP_PRESETS", PRESETS):
		_sum = {}
		for sd: Variant in _list("SWEEP_SEEDS", SEEDS):
			var t0 := Time.get_ticks_msec()
			if parts.has("realms") or parts.has("war") or parts.has("quiet"):
				_above(preset, int(sd), parts)
			if parts.has("below"):
				for way: String in _list("SWEEP_WAYS", ["sandbox", "war"]):
					_below(preset, int(sd), way)
			print("  (%s %d: %.1f s)" % [preset, int(sd), (Time.get_ticks_msec() - t0) / 1000.0])
			await process_frame
		_tell_sum(preset)
	print("\n".join(_tables + [""] + _tables2 + [""] + _tables3))
	_service.free()
	quit(0)


func _add(key: String, v: float) -> void:
	if not _sum.has(key):
		_sum[key] = []
	(_sum[key] as Array).append(v)


func _tell_sum(preset: String) -> void:
	var out: Array[String] = []
	for k: String in _sum:
		var a: Array = (_sum[k] as Array).duplicate()
		a.sort()
		var tot := 0.0
		for x: float in a:
			tot += x
		out.append("%s mean %.2f median %.1f min %.1f max %.1f n %d" % [k, tot / a.size(), a[a.size() / 2], a[0], a[-1], a.size()])
	_table_rows(preset)
	print("SUM | %s\n    %s" % [preset, "\n    ".join(out)])


func _mean(k: String) -> float:
	var tot := 0.0
	for x: float in _sum.get(k, []):
		tot += x
	return tot / maxi(1, (_sum.get(k, []) as Array).size())


func _median(k: String) -> float:
	var a: Array = (_sum.get(k, []) as Array).duplicate()
	a.sort()
	return a[a.size() / 2] if not a.is_empty() else 0.0


func _pc(k: String) -> String:
	return "%d%%" % roundi(100.0 * _mean(k)) if _sum.has(k) else "-"


func _table_rows(preset: String) -> void:
	var worlds := (_sum.get("realms", []) as Array).size()
	var count := func(k: String) -> int: return (_sum.get(k, []) as Array).size()
	if worlds > 0:
		var crowns := (count.call("great offered") as int) + (count.call("middling offered") as int) + (count.call("beset offered") as int)
		_tables.append("| %s | %.1f | %d, %d, %d of %d | %d, %d, %d | %.1f, %.1f, %.1f | %s / %s of %d | %s | %s |" % [preset, _mean("realms"), count.call("great offered"), count.call("middling offered"), count.call("beset offered"), worlds,
			_median("great men"), _median("middling men"), _median("beset men"), _mean("great can declare"), _mean("middling can declare"), _mean("beset can declare"), _pc("bound to all"), _pc("at war already"), crowns, _pc("league"), _pc("answered")])
	if _sum.has("war battle"):
		var wars: int = count.call("war battle")
		var ends: Array[String] = []
		for k: String in ["terms_take_town", "terms_take_tribute", "terms_white", "terms_pay_tribute", "terms_cede_town", "other"]:
			if count.call("end " + k) > 0:
				ends.append("%s %d%%" % [k.trim_prefix("terms_").replace("_", " "), roundi(100.0 * count.call("end " + k) / wars)])
		var brought: Array = (_sum.get("quiet great brought", []) as Array) + (_sum.get("quiet middling brought", []) as Array) + (_sum.get("quiet beset brought", []) as Array)
		var hit := brought.filter(func(x: float) -> bool: return x > 0.0).size()
		_tables2.append("| %s | %d (%s) | %s / %s | %.1f | %s | %s of %d | %s |" % [preset, _median("war hours to battle"), _pc("battle before the morning"), _pc("war easy won"), _pc("war hard won"), _median("war days to its end"), ", ".join(ends),
			"%d%%" % roundi(100.0 * hit / maxi(1, brought.size())), brought.size(), _pc("quiet reign lasts")])
	for way: String in ["sandbox", "war"]:
		if _sum.has("%s town at war on day 0" % way):
			_tables3.append("| %s | %s | %s | %s | %s | %s |" % [preset, way, _pc("%s town at war on day 0" % way), _pc("%s banner to march with on day 0" % way), _pc("%s share of days town at war" % way), _pc("%s share of days with a banner to march with" % way)])


## New Journey's own world for this preset, way to begin and seed; the snapshot's path.
func _grow(preset: String, sd: int, way: String) -> String:
	_menu.select_experience("")
	_menu.select_experience(way)          # "A Land at War" picks its own realm; the realm's card is clicked after it
	_menu.select_preset(preset)
	_menu.set_world_seed(sd)
	for kv: String in _list("SWEEP_RULES", []):          # a rule tried before it is made: key=value
		var val := kv.get_slice("=", 1)
		_menu.schema_config.set_knob(kv.get_slice("=", 0), float(val) if val.is_valid_float() and not val.is_valid_int() else (int(val) if val.is_valid_int() else val), true)
	var got: Dictionary = _menu._grow_world_if_needed()
	if not bool(got.get("ok", false)):
		print("  no world: %s %d: %s" % [preset, sd, got])
		return ""
	var path := _tmp.path_join("w.bin")
	_menu.watch_mode.ch.call(&"save_snapshot", path)
	return path


func _load(path: String) -> Object:
	var ch: Object = ClassDB.instantiate("Chronicle")
	ch.set_threads(2)
	if not bool(ch.call(&"load_snapshot", path, DataRoot.schema_path())):
		print("  snapshot: %s" % ch.call(&"get_error"))
	return ch


## Joins as New Journey does (slot 0, a life taken over or a newcomer) and lets the clock come to 15:00. The person's id.
func _join(ch: Object, sid: int, adopt: int) -> int:
	ch.call(&"player_join", 0, sid, adopt)
	var t := int(ch.call(&"get_tick"))
	@warning_ignore("integer_division")
	var at := (t / DAY) * DAY + 15 * 60
	ch.call(&"run_to_tick", at if at > t + 1 else at + DAY)
	for p: Dictionary in ch.call(&"players"):
		if int(p.get("slot", -1)) == 0:
			return int(p.get("person", 0))
	return 0


func _realm_of(ch: Object, pid: int) -> Dictionary:
	for r: Dictionary in ch.call(&"get_realms"):
		if bool(r.get("alive", false)) and int(r.get("leader", 0)) == pid:
			return r
	return {}


func _order(ch: Object, pid: int, kind: int, town: int) -> bool:
	var seq := 1
	for p: Dictionary in ch.call(&"players"):
		if int(p.get("slot", -1)) == 0:
			seq = int(p.get("last_client_seq", 0)) + 1
	ch.call(&"submit_directive", pid, 0, kind, town, seq)
	var t0 := int(ch.call(&"get_tick"))
	for i in range(1, 62):                   # the world's clock may stand a minute behind the last tick asked for
		ch.call(&"run_to_tick", t0 + i)
		for p: Dictionary in ch.call(&"players"):
			if int(p.get("slot", -1)) == 0 and int(p.get("last_client_seq", 0)) == seq:
				return true
	return false


static func _men(rows: Array) -> int:
	var n := 0
	for a: Dictionary in rows:
		n += int(a.get("men", 0))
	return n


# ------------------------------------------------------------------ from above

func _above(preset: String, sd: int, parts: Array) -> void:
	var path := _grow(preset, sd, "ruler")
	if path == "":
		return
	var ch: Object = _menu.watch_mode.ch
	var rows := CrownPicker.survey(ch)
	var picked := CrownPicker.pick(ch)
	var alone := rows.filter(func(r: Dictionary) -> bool: return (r["neighbours"] as Array).is_empty()).size()
	var playable := rows.filter(func(r: Dictionary) -> bool: return bool(r["playable"])).size()
	var said: Array[String] = []
	for r: Dictionary in picked["rows"]:
		said.append("%s %d men, %d stronger, %d coin" % [r["id"], r["men_full"], r["stronger"], r["treasury"]])
	for id: String in picked["missing"]:
		said.append("%s MISSING" % id)
	print("REALMS | %s | %d | year %d | realms %d | no neighbour %d | ruler at home %d | at war %d | %s" % [preset, sd, int(ch.call(&"get_year")), rows.size(), alone, playable,
		rows.filter(func(r: Dictionary) -> bool: return not (r["at_war_with"] as Array).is_empty()).size(), " | ".join(said)])
	_add("realms", rows.size())
	_add("a ruler who lives away", (picked["rows"] as Array).filter(func(r: Dictionary) -> bool: return bool(r["away"])).size())
	_add("crowns", (picked["rows"] as Array).size())
	for r: Dictionary in picked["rows"]:
		_add("%s offered" % r["id"], 1.0)
		_add("%s men" % r["id"], int(r["men_full"]))
		if parts.has("war"):
			_crown_war(preset, sd, path, r, false)
			_crown_war(preset, sd, path, r, true)
		if parts.has("quiet"):
			_quiet(preset, sd, path, r)


## The league that would come (or is bound) and the numbers of a war on `t`, as a ruler reads them at the map table.
static func _odds(t: Dictionary) -> float:
	var bound: Array = t.get("league", [])
	var would: Array = t.get("league_would", []) if bool(t.get("league_ok", false)) else []
	return float(int(t["own_men"]) + _men(bound if not bound.is_empty() else would)) / float(maxi(1, int(t["enemy_levy"]) + _men(t["answer"])))


func _crown_war(preset: String, sd: int, path: String, crown: Dictionary, hard: bool) -> void:
	var ch := _load(path)
	var pid := _join(ch, int(crown["seat"]), int(crown["ruler"]))
	var targets := DirectiveDesk.targets_of(ch, pid)
	var open: Array = targets.filter(func(t: Dictionary) -> bool: return bool(t["ok"]))
	if not hard:
		var why := {}
		for t: Dictionary in targets:
			if not bool(t["ok"]):
				why[t["reason"]] = int(why.get(t["reason"], 0)) + 1
		var leagues := targets.filter(func(t: Dictionary) -> bool: return bool(t["league_ok"])).size()
		var bound := targets.filter(func(t: Dictionary) -> bool: return not (t["league"] as Array).is_empty()).size()
		var feared := targets.filter(func(t: Dictionary) -> bool: return bool(t["league_ok"]) or not String(t["league_reason"]) in ["not_feared", "not_ruler"]).size()
		var answered := open.filter(func(t: Dictionary) -> bool: return not (t["answer"] as Array).is_empty()).size()
		print("CROWN | %s | %d | %s | %d men | borders %d | can declare on %d %s | answered beside the enemy in %d | feared neighbours %d: league can be called %d, stands %d" % [preset, sd, crown["id"], crown["men_full"],
			targets.size(), open.size(), str(why) if not why.is_empty() else "", answered, feared, leagues, bound])
		_add("%s borders" % crown["id"], targets.size())
		_add("%s can declare" % crown["id"], open.size())
		_add("bound to all", 1.0 if open.is_empty() and not why.has("at_war") and not why.has("cant_feed") else 0.0)
		_add("at war already", 1.0 if why.has("at_war") else 0.0)
		if feared > 0:
			_add("league", 1.0 if leagues + bound > 0 else 0.0)
		if crown["id"] == CrownPicker.GREAT and not open.is_empty():
			_add("answered", 1.0 if answered > 0 else 0.0)
	var oath := ""
	if open.is_empty() and Array(ch.call(&"directive_kinds")).has("break_pact"):      # a Chronicle that lets a ruler break a pact (PRESETS.md)
		for t: Dictionary in targets:
			if String(t["reason"]) == "pacted" and _order(ch, pid, D_BREAK, int(t["settlement"])):
				oath = "a pact broken, "
				break
		targets = DirectiveDesk.targets_of(ch, pid)
		open = targets.filter(func(t: Dictionary) -> bool: return bool(t["ok"]))
	if open.is_empty():
		if not hard:
			print("WAR | %s | %d | %s | none can be declared" % [preset, sd, crown["id"]])
		return
	open.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if hard and int(a["enemy_levy"]) != int(b["enemy_levy"]):
			return int(a["enemy_levy"]) > int(b["enemy_levy"])
		return _odds(a) > _odds(b))
	var t: Dictionary = open[0]
	if hard and open.size() == 1:
		return                                     # the same war as the easy one
	var enemy := int(t["realm"])
	var league := "no league"
	if not (t["league"] as Array).is_empty():
		league = "league of %d men stands" % _men(t["league"])
	elif bool(t["league_ok"]):
		var want := _men(t["league_would"])
		league = "league of %d men %s" % [want, "called" if _order(ch, pid, D_LEAGUE, int(t["settlement"])) else "REFUSED"]
	var coin0 := int(_realm_of(ch, pid).get("treasury", 0))
	if not _order(ch, pid, D_WAR, int(t["settlement"])):
		print("WAR | %s | %d | %s | the decree was refused (%s)" % [preset, sd, crown["id"], ch.call(&"directive_check", pid, D_WAR, int(t["settlement"])).get("reason", "?")])
		return
	var t0 := int(ch.call(&"get_tick"))
	var battle_h := -1
	var first := ""
	var ends := ""
	var tried := {}
	while ends == "" and int(ch.call(&"get_tick")) - t0 < WAR_CAP_DAYS * DAY:
		ch.call(&"run_to_tick", int(ch.call(&"get_tick")) + 60)
		var h := (int(ch.call(&"get_tick")) - t0) / 60
		var mine := _realm_of(ch, pid)
		if mine.is_empty():
			ends = "the reign ended"
			break
		var rows: Array = (ch.call(&"war_terms", pid) as Array).filter(func(x: Dictionary) -> bool: return int(x["realm"]) == enemy)
		if rows.is_empty():
			ends = "the war ended without the player's word"
			break
		var war: Dictionary = rows[0]
		if battle_h < 0 and int(war["won"]) + int(war["lost"]) > 0:
			battle_h = h
			first = "won" if int(war["won"]) > 0 else "lost"
		if battle_h < 0 and int(war["took"]) + int(war["gave"]) == 0 and h < 14 * 24:
			continue                               # nothing has happened yet: a sensible ruler waits for it, two weeks at most
		var by := {}
		for term: Dictionary in war["terms"]:
			if bool(term["ok"]):
				by[int(term["kind"])] = term
		for k: int in (TERMS_WON if int(war["score"]) > 0 else TERMS_LOST):
			if by.has(k) and not tried.has(k):
				tried[k] = true
				if _order(ch, pid, k, int(war["town"])):
					ends = "%s%s at score %d" % [by[k]["token"], " of %d" % int(by[k]["amount"]) if int(by[k].get("amount", 0)) > 0 else "", int(war["score"])]
				break
	if ends == "":
		ends = "STILL AT WAR after %d days" % WAR_CAP_DAYS
	var days := (int(ch.call(&"get_tick")) - t0) / float(DAY)
	print("WAR | %s | %d | %s %s | %d men, %s, on %d men and %d who answer | first battle %s | %s, day %.1f | treasury %d -> %d" % [preset, sd, crown["id"], "hard" if hard else "easy", int(t["own_men"]), oath + league,
		int(t["enemy_levy"]), _men(t["answer"]), "after %d h, %s" % [battle_h, first] if battle_h >= 0 else "NEVER", ends, days, coin0, int(_realm_of(ch, pid).get("treasury", 0))])
	_add("war battle", 1.0 if battle_h >= 0 else 0.0)
	_add("end " + ends.get_slice(" ", 0) if ends.begins_with("terms_") else "end other", 1.0)
	if battle_h >= 0:
		_add("war hours to battle", battle_h)
		_add("battle before the morning", 1.0 if battle_h < 16 else 0.0)
		_add("war %s won" % ("hard" if hard else "easy"), 1.0 if first == "won" else 0.0)
	_add("war days to its end", days)


## Two years on the throne without an order: what the neighbours bring.
func _quiet(preset: String, sd: int, path: String, crown: Dictionary) -> void:
	var ch := _load(path)
	var pid := _join(ch, int(crown["seat"]), int(crown["ruler"]))
	var t0 := int(ch.call(&"get_tick"))
	var had := {}
	for war: Dictionary in ch.call(&"war_terms", pid):
		had[int(war["since"])] = true
	var at_start := had.size()
	var brought := 0
	var calls := {}
	var first := -1
	var over := ""
	var war_days := 0
	for d in QUIET_DAYS:
		ch.call(&"run_to_tick", t0 + (d + 1) * DAY)
		if _realm_of(ch, pid).is_empty():
			over = "the reign ended on day %d" % (d + 1)
			break
		var wars: Array = ch.call(&"war_terms", pid)
		war_days += 1 if not wars.is_empty() else 0
		for war: Dictionary in wars:
			if not had.has(int(war["since"])):
				had[int(war["since"])] = true
				brought += 1
				first = d + 1 if first < 0 else first
		for k: Dictionary in ch.call(&"war_calls", pid):
			calls["%d|%d|%d" % [k["partner"], k["threat"], k["since"]]] = true
	print("QUIET | %s | %d | %s | at war at the start %d | wars brought in 2 years %d%s | calls to arms %d | days at war %d | %s" % [preset, sd, crown["id"], at_start, brought,
		" (first on day %d)" % first if first >= 0 else "", calls.size(), war_days, over if over != "" else "still reigns"])
	_add("quiet %s brought" % crown["id"], brought)
	_add("quiet calls", calls.size())
	_add("quiet reign lasts", 0.0 if over != "" else 1.0)


# ------------------------------------------------------------------ from below

func _below(preset: String, sd: int, way: String) -> void:
	var path := _grow(preset, sd, way)
	if path == "":
		return
	_menu.prepare_spawn_picker()
	var sid := int(_menu.spawn_picker.get_slot_state(0).get("settlement_id", 0))
	var ch := _load(path)
	_join(ch, sid, 0)
	_host.session.chronicle = ch
	_host.session.active_settlement_id = sid
	var t0 := int(ch.call(&"get_tick"))
	var year := int(ch.call(&"get_year"))
	var realms := (ch.call(&"get_realms") as Array).filter(func(r: Dictionary) -> bool: return bool(r["alive"]))
	var warring := realms.filter(func(r: Dictionary) -> bool: return not Array(r.get("enemies", [])).is_empty()).size()
	var first := _service.banners()
	var first_war := first.filter(_can_fight).size()
	var home_days := 0
	var any_days := 0
	var none_days := 0
	var until := -1 if first_war == 0 else 0
	for d in QUIET_DAYS:
		if d > 0:
			ch.call(&"run_to_tick", t0 + d * DAY)
		var rows := _service.banners()
		if rows.is_empty():
			none_days += 1
			continue
		if int(rows[0]["enemy"]) != 0:
			home_days += 1
		if rows.any(_can_fight):
			any_days += 1
			until = d if until < 0 else until
	for b: Dictionary in first:
		print("BANNER | %s | %d | %s | %s | %s: %d men, %s, %.1f km, lines %s %.1f km" % [preset, sd, way, b["name"], ValleyService.calls_to(b), int(b["troops"]),
			"%d of %s" % [int(b["enemy_troops"]), b["enemy_name"]] if int(b["enemy_army"]) != 0 else "no enemy host", float(b["km"]) if int(b["enemy_army"]) != 0 else 0.0, b["lines_name"], float(b["lines_km"])])
	print("BELOW | %s | %d | %s | year %d | realms %d, at war %d | the town's realm: %s | banners on the first evening %d, with a host in the field %d | first such banner %s | 2 years: town's realm at war %d%%, a banner to march with %d%%, no banner at all %d%%" % [
		preset, sd, way, year, realms.size(), warring, "NONE" if first.is_empty() else ("at war" if int(first[0]["enemy"]) != 0 else "at peace"), first.size(), first_war,
		"never" if until < 0 else "day %d" % until, roundi(100.0 * home_days / QUIET_DAYS), roundi(100.0 * any_days / QUIET_DAYS), roundi(100.0 * none_days / QUIET_DAYS)])
	_add("%s town at war on day 0" % way, 0.0 if first.is_empty() or int(first[0]["enemy"]) == 0 else 1.0)
	_add("%s banner to march with on day 0" % way, 1.0 if first_war > 0 else 0.0)
	_add("%s share of days town at war" % way, float(home_days) / QUIET_DAYS)
	_add("%s share of days with a banner to march with" % way, float(any_days) / QUIET_DAYS)
	_add("%s share of days without a banner" % way, float(none_days) / QUIET_DAYS)


## A banner whose company would be called out now, by the serjeant's own rule.
static func _can_fight(b: Dictionary) -> bool:
	return ValleyService.calls_to(b) != ""
