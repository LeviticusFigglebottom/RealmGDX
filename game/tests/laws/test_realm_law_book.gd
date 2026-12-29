extends SceneTree
## Cloud U laws (docs/cloud/u/LAWS.md): RealmLawBook over a real session and its Chronicle, no scene.
##   READ     the walked town's realm has four to six laws, read off its own ruler and people; a second session reads the same
##   REIGN    the Chronicle runs until another sits on the throne: at most two laws in, two out, customs kept; and where
##            the book changed it is cried: board, notice, rumour, the new ruler and each law by name; said once
##   SET      each law sets what it says and nothing when it does not stand: bed, prices, licence, fines, bounty, tithe, toll
##   SLIPS    a licence and a leave are paid from the one purse and run out; alms once in seven days, to the poor only
##   SAVE     slips and the cried book survive; a save from before the laws loads and cries nothing
##   godot --headless --path game --script res://tests/laws/test_realm_law_book.gd

const SEED := 11
const REIGN_SEEDS := [7, 1, 3, 5]        # worlds whose first throne falls empty within a generation; more than two since the well's law is not drawn where nobody thirsts (2026-12-23)
const MAX_YEARS := 30

var _checks := 0
var _fails := 0
var _tmp := ""


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(gate: String, what: String, cond: bool, detail := "") -> bool:
	_checks += 1
	if not cond:
		_fails += 1
	print("%s [%s] %s%s" % ["PASS" if cond else "FAIL", gate, what, ("  (" + detail + ")") if detail != "" else ""])
	return cond


func _boot(seed_v := SEED) -> ValleySession:
	var s := ValleySession.new()
	var r := s.boot({"seed": seed_v, "jump_in_year": 2})
	if not bool(r.get("ok", false)):
		print("boot: ", r)
		return null
	return s


static func _tags(b: RealmLawBook) -> Array:
	return b.here().map(func(l: Dictionary) -> String: return String(l.tag))


func _run() -> void:
	print("== the law book over a live Chronicle ==")
	_tmp = OS.get_user_data_dir().path_join("realm_law_book")
	DirAccess.make_dir_recursive_absolute(_tmp)
	var s := _boot()
	if not _ok("READ", "the session boots", s != null):
		quit(1)
		return
	_read(s)
	_sets(s)
	_slips(s)
	_save(s)
	s.release()
	_reigns()
	for f: String in DirAccess.get_files_at(_tmp):
		DirAccess.remove_absolute(_tmp.path_join(f))
	print("realm_law_book: %d/%d checks pass" % [_checks - _fails, _checks])
	quit(1 if _fails > 0 or _checks == 0 else 0)


func _read(s: ValleySession) -> void:
	var b := RealmLawBook.of(s)
	var t := _tags(b)
	var row := b.realm_row(b.home_realm())
	_ok("READ", "%s under %s has four to six laws" % [row.name, row.ruler], t.size() >= 4 and t.size() <= 6 + int(t.has("magic_license")), str(t))
	_ok("READ", "the ruler's traits came with them", (row.traits as Array).size() == 8, str(row.traits))
	var s2 := _boot()
	_ok("READ", "a second session of the world reads the same", s2 != null and JSON.stringify(RealmLawBook.of(s2).here()) == JSON.stringify(b.here()))
	if s2 != null:
		s2.release()
	var pg := b.page(0)
	var whole := JSON.stringify(pg)
	_ok("READ", "the page tells every law by name, with no hole in it", b.here().all(func(l: Dictionary) -> bool: return whole.contains(String(l.name))) and not whole.contains("{law}") and not whole.contains("{ruler}"),
		String(pg.body))
	_ok("READ", "and the other realms' laws are named", (b.abroad_page().facts as Array).size() >= 1, JSON.stringify(b.abroad_page().facts).left(200))


func _with(s: ValleySession, tags: Array) -> RealmLawBook:
	var b := RealmLawBook.of(s)
	b.pins = {0: tags}
	b.apply()
	s._sync_market_prices_from_chronicle(s.active_settlement_id)
	return b


func _sets(s: ValleySession) -> void:
	var sf := s.surfaces
	var none := ["blood_price", "conscription", "water_rights", "curfew"]
	_with(s, none)
	var bed := sf.room_rate(&"sunken_flagon")
	var good: StringName = &""                      # one the Chronicle prices off the floor and the ceiling
	for g: StringName in ValleySurfaces.BASE_PRICES:
		if good == &"" and int(sf.market.price_mult_bp[g]) in range(4000, 30000):
			good = g
	if not _ok("SET", "a good with room to move", good != &"", String(good)):
		return
	var grain := int(sf.market.price_mult_bp[good])
	var stock := int(sf.market.stock[good])
	_ok("SET", "no guest right, no trade law: the bed and the board are as ever", bed == ValleySurfaces.INN_ROOM_RATE)
	var b := _with(s, ["guest_right", "open_market"])
	_ok("SET", "guest right: the bed is cheaper", sf.room_rate(&"sunken_flagon") == bed * 6000 / 10000, "%d -> %d" % [bed, sf.room_rate(&"sunken_flagon")])
	_ok("SET", "open market: goods cost six in the hundred less, and there are more", int(sf.market.price_mult_bp[good]) == grain * 9400 / 10000 and int(sf.market.stock[good]) >= stock,
		"%d -> %d bp, %d -> %d" % [grain, int(sf.market.price_mult_bp[good]), stock, int(sf.market.stock[good])])
	_ok("SET", "said on the market's line", RealmCollectors.of(s).market_line(0).contains(String(b.law("open_market").name)), RealmCollectors.of(s).market_line(0))
	_with(s, ["guild_charter"])
	_ok("SET", "guild charter: six more, and fewer", int(sf.market.price_mult_bp[good]) == grain * 10600 / 10000 and int(sf.market.stock[good]) <= stock)
	_ok("SET", "the bed is back at its price", sf.room_rate(&"sunken_flagon") == bed)
	_with(s, ["magic_license"])
	var br := s.m9_spell_bridge
	var bolt := {"substance": "heat", "form": "bolt", "legality_class": "destructive"}
	var held := MagicLaw.sold(SpellCraft.of(s))
	b.pins = {}
	_ok("SET", "one law on spells: the realm's book says it exactly where MagicLaw asks a licence, at its own price and days", b.stands("magic_license") == held and (not held or (b.n_of("magic_license", "cost_cp") == MagicLaw.price()
		and b.n_of("magic_license", "days") == MagicLaw._days())), "sold %s, book %s" % [held, _tags(b)])
	_ok("SET", "and the bridge asks MagicLaw", br._is_cast_illegal(0, bolt) == (String(SpellCraft.of(s).law_of(0, bolt).crime) != ""))
	_with(s, none)
	_ok("SET", "blood price halves the fine for a hurt and no other", b.fine("Assault", 30) == 15 and b.fine("Theft", 30) == 30)
	_with(s, ["forest_law", "magic_license"])
	_ok("SET", "the wood has its own fine; a spell keeps the one MagicLaw set", b.fine("Poach", 30) == 18 and b.fine("IllegalCasting", 40) == 40 and b.fine("Assault", 30) == 30)
	_ok("SET", "and the watch's words name them", b.crime_line("Poach").contains(String(b.law("forest_law").name)) and b.crime_line("Theft") == "", b.crime_line("Poach"))
	var rc := RealmCollectors.of(s)
	_ok("SET", "no toll law: a free bridge", int(rc.toll_quote(0).amount) == 0 and String(rc.pass_toll(0).outcome) == "no_law")
	_with(s, ["tolls"])
	_ok("SET", "a toll law: the bridge asks, by name", int(rc.toll_quote(0).amount) > 0 and String(rc.toll_card(0).body).contains(String(b.law("tolls").name)), String(rc.toll_card(0).body))


func _slips(s: ValleySession) -> void:
	var b := _with(s, ["magic_license", "forest_law", "alms"])
	var m := ValleyManor.of(s)
	m.purse_move(0, 100 - m.purse_of(0))
	var r := b.ask(0, "licence")
	_ok("SLIPS", "the licence costs fifty and holds ninety days, and is the one MagicLaw reads", bool(r.ok) and m.purse_of(0) == 50 and b.days_left(0, "cast_until") == 90 and SpellCraft.of(s).licensed(0) and not SpellCraft.of(s).licensed(1), String(r.line))
	_ok("SLIPS", "it is not sold twice", not bool(b.ask(0, "licence").ok) and m.purse_of(0) == 50)
	_ok("SLIPS", "the hunter's leave costs twelve", bool(b.ask(0, "hunt").ok) and m.purse_of(0) == 38)
	_ok("SLIPS", "no alms for a purse of thirty-eight", not bool(b.ask(0, "alms").ok) and m.purse_of(0) == 38, String(b.ask(0, "alms").line))
	m.purse_move(0, -35)
	_ok("SLIPS", "six copper for a purse of three, once", bool(b.ask(0, "alms").ok) and m.purse_of(0) == 9 and not bool(b.ask(0, "alms").ok) and m.purse_of(0) == 9, String(b.ask(0, "alms").line))
	_ok("SLIPS", "and no licence on credit", not bool(b.ask(0, "licence").ok))


func _save(s: ValleySession) -> void:
	var b := RealmLawBook.of(s)
	b.check(b._now())
	var path := _tmp.path_join("laws.rlmsav")
	var sv: Dictionary = s.save_valley(path)
	var s2 := ValleySession.new()
	var ld: Dictionary = s2.load_valley(path)
	var b2 := RealmLawBook.of(s2)
	_ok("SAVE", "the slips and the book last cried come back", bool(sv.get("ok", false)) and bool(ld.get("ok", false)) and b2.slot_state(0) == b.slot_state(0) and b2.cried == b.cried and not b.cried.is_empty(),
		"%s / %s" % [b2.slot_state(0), b2.cried])
	# A save from before: neither section is there (the object as a new session makes it), and the clock steps on.
	var b3 := RealmLawBook.new()
	b3.session = s2
	var first := b3.check(b3._now())
	_ok("SAVE", "a save from before the laws: read, and nothing cried", not bool(first.changed) and b3.proclaimed.is_empty() and not b3.cried.is_empty() and b3.slots.is_empty())
	_ok("SAVE", "an unknown section is refused, an empty one is a fresh slot", not bool(b3.load_shared_dict({"schema_version": 99}).ok) and bool(b3.from_dict(0, {}).ok) and not bool(b3.from_dict(0, {"schema_version": 1}).ok))
	s2.release()


func _reigns() -> void:
	var tot := {"reigns": 0, "changed": 0, "worst": 0, "kept": true, "told_ok": true, "spoken": ""}
	for sd: int in REIGN_SEEDS:
		var s := _boot(sd)
		if s != null:
			_reign(s, tot)
			s.release()
	print("     cried: %s" % tot.spoken)
	_ok("REIGN", "another sat on the throne, more than once", int(tot.reigns) >= 2, "%d reigns" % tot.reigns)
	_ok("REIGN", "each reign moved at most two laws, and some moved one", int(tot.worst) <= 2 and int(tot.changed) >= 1, "at most %d, %d of %d reigns" % [tot.worst, tot.changed, tot.reigns])
	_ok("REIGN", "the customs stood through all of them", bool(tot.kept))
	_ok("REIGN", "every change was cried with the ruler and the laws by name, and nothing else was", bool(tot.told_ok))


static func _customs(rows: Array) -> Array:
	return rows.filter(func(l: Dictionary) -> bool: return not bool(l.own)).map(func(l: Dictionary) -> String: return String(l.tag))


## The people's side of a change: one law each, in their own words, every law of it heard from somebody, and over after a while.
func _folk(b: RealmLawBook) -> void:
	var sid := int(b.change["sid"])
	var heard := {}
	var longest := 0
	for i in 200:
		var f := b.folk_say(sid, "r%d" % i)
		heard[String(f.get("id", ""))] = String(f.get("text", ""))
		longest = maxi(longest, String(f.get("text", "")).length())
	_ok("REIGN", "whoever is asked says one law of it, and every law is heard of", heard.size() == (b.change["rows"] as Array).size() + 1 and not heard.has(""), str(heard.values()))
	_ok("REIGN", "in a breath, and no edict", longest > 0 and longest < 170 and not heard.values().any(func(t: String) -> bool: return t.contains("From today") or t.contains("{")), "%d letters" % longest)
	_ok("REIGN", "the same one says the same; another town says nothing", b.folk_say(sid, "r1") == b.folk_say(sid, "r1") and b.folk_say(sid + 1, "r1").is_empty())
	var b2 := RealmLawBook.new()
	b2.session = b.session
	b2.load_shared_dict(JSON.parse_string(JSON.stringify(b.save_shared_dict())))
	_ok("REIGN", "and after a save the same", b2.folk_say(sid, "r1") == b.folk_say(sid, "r1"))
	var t0 := int(b2.change["tick"])
	b2.change["tick"] = t0 - (RealmLawBook.SAY_DAYS + 1) * RealmLawBook.TICKS_PER_DAY
	_ok("REIGN", "two weeks later nobody talks of it", b2.folk_say(sid, "r1").is_empty())


func _reign(s: ValleySession, tot: Dictionary) -> void:
	var b := RealmLawBook.of(s)
	b.check(b._now())
	var home := b.home_realm()
	for _i in MAX_YEARS * 4:
		var ruler := int(b.realm_row(home).ruler_id)
		var before := b.here().duplicate(true)
		var n0 := b.proclaimed.size()
		s.chronicle.call(&"advance_days", 90)
		if b.home_realm() != home:
			print("     the town changed hands")
			return
		var r := b.check(b._now())
		var row := b.realm_row(home)
		if int(row.ruler_id) == ruler:
			tot["told_ok"] = bool(tot.told_ok) and b.proclaimed.size() == n0
			continue
		tot["reigns"] = int(tot.reigns) + 1
		var d := RealmLaws.change(before.map(func(l: Dictionary) -> String: return String(l.tag)), _tags(b))
		tot["worst"] = maxi(int(tot.worst), maxi((d["in"] as Array).size(), (d["out"] as Array).size()))
		tot["kept"] = bool(tot.kept) and _customs(before) == _customs(b.here())
		if (d["in"] as Array).is_empty() and (d["out"] as Array).is_empty():
			tot["told_ok"] = bool(tot.told_ok) and b.proclaimed.size() == n0
			continue
		tot["changed"] = int(tot.changed) + 1
		var t := String(r.get("text", ""))
		tot["told_ok"] = bool(tot.told_ok) and b.proclaimed.size() == n0 + 1 and t.contains(String(row.ruler)) \
			and (d["in"] as Array).all(func(g: String) -> bool: return t.contains(String(b.law(g).name)))
		if String(tot.spoken) != "":
			continue
		tot["spoken"] = t
		var pr: Array = s.quest_board.proclamations
		_ok("REIGN", "cried on the board", not pr.is_empty() and String(pr[0].text) == t, String(pr[0].title) if not pr.is_empty() else "")
		var toasts: Array = s.notice_feed.get_toasts(0) + s.notice_feed.get_pending_toasts(0)
		# One change whole; of more the first and a word of the board (QA AUDIT_10 row 5: seven edicts in one breath).
		_ok("REIGN", "told to the player", toasts.any(func(x: Dictionary) -> bool: return String(x.get("text", "")) == t or String(x.get("text", "")) == b.line("change_new_ruler", _tags(b)[0]) + " " + b.line("change_rest")))
		_folk(b)
		_ok("REIGN", "and talked of", s.quest_log.get_rumors(0).any(func(x: Dictionary) -> bool: return String(x.get("text", "")).contains(t)))
		_ok("REIGN", "once: the next hour says nothing", not bool(b.check(b._now()).changed) and b.proclaimed.size() == n0 + 1)
