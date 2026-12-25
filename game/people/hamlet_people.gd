class_name HamletPeople
extends RefCounted
## WS3: the hamlet's own people as a PersonStore, so its residents can be talked to with the same DialogueService
## the inn and the valley use. Built from the scene's `HamletResidents.populate` result the way the hamlet already
## builds its ItemLedger from the site: one Person per drawn resident (key = resident_id, so `person_by_key` finds
## the one the player walks up to), the Chronicle notables under their own names, household kin under names from
## their culture's name rules (data/themes/fantasy/cultures/<culture>.json; the stamped residents only carry
## "House 3 Head"), kin bonds inside each household, and a visible quirk each. Deterministic per seed (RealmRng);
## no raw RNG, no singletons.

const E := preload("res://people/people_enums.gd")
const Store := preload("res://people/person_store.gd")
const Sim := preload("res://people/people_sim.gd")
const D := preload("res://people/people_data.gd")
const KNOWN_ROLES := ["merchant", "artisan", "farmer", "fisher", "laborer", "herder", "miner", "guard", "priest",
	"noble", "official", "criminal"]
const ROLE_ALIAS := {"smith": "artisan", "carpenter": "artisan", "weaver": "artisan", "baker": "artisan",
	"miller": "artisan", "innkeeper": "merchant", "trader": "merchant", "hunter": "herder", "woodcutter": "laborer",
	"commoner": "laborer", "elder": "farmer", "healer": "priest", "soldier": "guard", "drover": "herder"}
const QUIRKS := ["hums_while_working", "counts_everything", "whittles", "speaks_in_rhyme", "gambler", "drinker",
	"fears_water", "fears_dark", "vain", "curious", "whistles"]
const CHILD_QUIRKS := ["hums_while_working", "whistles", "curious", "whittles", "fears_dark"]



## A PersonStore for the hamlet. `residents` is HamletResidents.populate()'s `residents` array; `site` the Chronicle
## site (name, culture, wealth); `start_tick` the hamlet's Chronicle tick.
## `display_name` is what people call the place in talk (the hamlet's own name); the key stays `settlement_name`.
static func build(seed: int, start_tick: int, residents: Array, site: Dictionary, settlement_name: String,
		culture: String, display_name: String = "") -> Object:
	var zzt := Time.get_ticks_usec()
	var shown := display_name if display_name != "" else settlement_name
	zzt = LoadTrace.zz(zzt, "hamlet_people.gd build:32")
	var s: Object = Store.new(seed)
	zzt = LoadTrace.zz(zzt, "hamlet_people.gd build:33")
	s.set_tick(start_tick)
	zzt = LoadTrace.zz(zzt, "hamlet_people.gd build:34")
	var wealth := clampi(int(site.get("wealth_tier", 1)), 0, 3)
	zzt = LoadTrace.zz(zzt, "hamlet_people.gd build:35")
	var ruler := ""
	zzt = LoadTrace.zz(zzt, "hamlet_people.gd build:36")
	for r: Dictionary in residents:
		if bool(r.get("is_notable", false)) and String(r.get("role", "")) in ["noble", "official", "priest"]:
			ruler = String(r.get("name", ""))
			break
	zzt = LoadTrace.zz(zzt, "hamlet_people.gd build:40")
	s.settlement_id = s.add_place(E.T_SETTLEMENT, &"settlement", shown, 0, StringName(settlement_name.to_lower()))
	zzt = LoadTrace.zz(zzt, "hamlet_people.gd build:41")
	s.settlement_info = {"key": settlement_name.to_lower(), "name": shown, "tier": 0,
		"ruler": ruler if ruler != "" else "the reeve", "government": "council", "safety": 0.6,
		"prosperity": 0.35 + 0.15 * float(wealth), "food_security": 0.55, "unrest": 0.15, "garrison": 0, "walls": 0,
		"biome": String(site.get("biome", "temperate_meadow")), "region": "the uplands"}
	zzt = LoadTrace.zz(zzt, "hamlet_people.gd build:45")
	s.venue = s.add_place(E.T_SITE, &"green", "the green", s.settlement_id, &"green")
	zzt = LoadTrace.zz(zzt, "hamlet_people.gd build:46")
	var families: Dictionary = {}       # household_id -> [Person ids]
	zzt = LoadTrace.zz(zzt, "hamlet_people.gd build:47")
	var family_name: Dictionary = {}    # household_id -> family name
	zzt = LoadTrace.zz(zzt, "hamlet_people.gd build:48")
	for r: Dictionary in residents:
		var rid := String(r.get("resident_id", ""))
		if rid == "":
			continue
		var eid := _key_id(rid)
		var sex := String(r.get("sex", "m"))
		var age := String(r.get("age_band", "adult"))
		var nm := String(r.get("name", ""))
		var first := nm.split(" ", false)[0] if nm != "" else ""
		if not bool(r.get("is_notable", false)):
			var hh := int(r.get("household_id", 0))
			if not family_name.has(hh):
				family_name[hh] = generate(culture, "family", seed, _key_id("hh%d" % hh))
			first = generate(culture, "given_f" if sex == "f" else "given_m", seed, eid)
			nm = "%s %s" % [first, family_name[hh]]
		var traits: Array = []
		for i in 8:
			traits.append(RealmRng.draw_int_range(seed, eid, RealmRng.STREAM_GEN_TRAITS, i, 0, -45, 65))
		var pool: Array = CHILD_QUIRKS if age == "child" else QUIRKS
		var q := String(pool[RealmRng.draw_int_range(seed, eid, RealmRng.STREAM_GEN_QUIRKS, 0, 0, 0, pool.size() - 1)])
		var id: int = s.add_person({"key": rid, "name": nm, "first": first, "sex": sex, "age_band": age,
			"role": _role(String(r.get("role", "commoner"))), "job": String(r.get("role", "")), "traits": traits,
			"quirks": [q], "wealth": 10 + 25 * wealth, "home": s.venue, "location": s.venue})
		if not bool(r.get("is_notable", false)):
			var hh2 := int(r.get("household_id", 0))
			if not families.has(hh2):
				families[hh2] = []
			(families[hh2] as Array).append(id)
	zzt = LoadTrace.zz(zzt, "hamlet_people.gd build:76")
	var bond_kin := 0
	zzt = LoadTrace.zz(zzt, "hamlet_people.gd build:77")
	for bit: int in E.BOND_NAMES:
		if E.BOND_NAMES[bit] == &"kin":
			bond_kin = bit
	zzt = LoadTrace.zz(zzt, "hamlet_people.gd build:80")
	var hhs := families.keys()
	zzt = LoadTrace.zz(zzt, "hamlet_people.gd build:81")
	hhs.sort()
	zzt = LoadTrace.zz(zzt, "hamlet_people.gd build:82")
	for hh: int in hhs:
		var ids: Array = families[hh]
		for a: int in ids:
			for b: int in ids:
				if a != b:
					s.set_rel(a, b, 400, 80, bond_kin)
	zzt = LoadTrace.zz(zzt, "hamlet_people.gd build:88")
	Sim.hourly(s)
	zzt = LoadTrace.zz(zzt, "hamlet_people.gd build:89")
	s._flush_events()
	zzt = LoadTrace.zz(zzt, "hamlet_people.gd build:90")
	return s


static func _role(r: String) -> String:
	var zzt := Time.get_ticks_usec()
	var k := String(ROLE_ALIAS.get(r, r))
	zzt = LoadTrace.zz(zzt, "hamlet_people.gd _role:95")
	return "role." + (k if k in KNOWN_ROLES else "laborer")


static func _key_id(k: String) -> int:
	var zzt := Time.get_ticks_usec()
	return AiData.key_id(k)


static func _rules(culture: String) -> Dictionary:
	# B5: a theme that ships its own people's name rules (`people/names.json` `names`) names every culture's kin with them.
	var zzt := Time.get_ticks_usec()
	if FileAccess.file_exists(DataRoot.path(ThemeData.resolve_rel("people/names.json"))):
		var tn: Variant = ThemeData.table("people/names.json").get("names")
		if tn is Dictionary and not ((tn as Dictionary).get("rules", {}) as Dictionary).is_empty():
			return tn
	zzt = LoadTrace.zz(zzt, "hamlet_people.gd _rules:108")
	var rel := DataPacks.theme_rel("cultures/%s.json" % culture)
	zzt = LoadTrace.zz(zzt, "hamlet_people.gd _rules:109")
	if not DataPacks.file_exists(D.root().path_join(rel)):
		CultureRegistry.say_plain(culture, "what its children are called")
		rel = DataPacks.theme_rel("cultures/hearthfolk.json")
	zzt = LoadTrace.zz(zzt, "hamlet_people.gd _rules:112")
	var d: Variant = D.data(rel)
	zzt = LoadTrace.zz(zzt, "hamlet_people.gd _rules:113")
	if not (d is Dictionary) or not ((d as Dictionary).get("names") is Dictionary):
		d = D.data(DataPacks.theme_rel("cultures/hearthfolk.json"))
	zzt = LoadTrace.zz(zzt, "hamlet_people.gd _rules:115")
	return (d as Dictionary).get("names", {}) if d is Dictionary else {}


## One name from a culture's name rules (`given_m`, `given_f`, `family`): weighted picks by RealmRng, re-drawn
## (up to 6 times) when a `forbid` pattern matches or the length is out of bounds.
static func generate(culture: String, rule: String, seed: int, entity: int) -> String:
	var zzt := Time.get_ticks_usec()
	var names := _rules(culture)
	zzt = LoadTrace.zz(zzt, "hamlet_people.gd generate:122")
	var rules: Dictionary = names.get("rules", {})
	zzt = LoadTrace.zz(zzt, "hamlet_people.gd generate:123")
	if not rules.has(rule):
		return "Ashby" if rule == "family" else "Tobin"
	zzt = LoadTrace.zz(zzt, "hamlet_people.gd generate:125")
	var forbid: Array = []
	zzt = LoadTrace.zz(zzt, "hamlet_people.gd generate:126")
	for p: String in names.get("forbid", []):
		var re := RegEx.new()
		if re.compile("(?i)" + p) == OK:
			forbid.append(re)
	zzt = LoadTrace.zz(zzt, "hamlet_people.gd generate:130")
	var lo := int(names.get("min_len", 3))
	zzt = LoadTrace.zz(zzt, "hamlet_people.gd generate:131")
	var hi := int(names.get("max_len", 13))
	zzt = LoadTrace.zz(zzt, "hamlet_people.gd generate:132")
	var out := ""
	zzt = LoadTrace.zz(zzt, "hamlet_people.gd generate:133")
	for attempt in 6:
		var n := [0]
		out = _expand(rules, rule, seed, entity, attempt, n, 0)
		out = out.substr(0, 1).to_upper() + out.substr(1)
		var ok := out.length() >= lo and out.length() <= hi
		for re: RegEx in forbid:
			ok = ok and not is_instance_valid(re.search(out.to_lower()))
		if ok:
			break
	zzt = LoadTrace.zz(zzt, "hamlet_people.gd generate:142")
	return plain_name(out)


## The rules' "~" before a word that stays small ("~ter", "~the"; docs/CULTURES.md, Finishing), taken out and its word kept
## small. Also for names kept by a save from before the mark was taken out. Any other "~" is somebody's own and stays.
static func plain_name(name: String) -> String:
	var zzt := Time.get_ticks_usec()
	if not name.contains("~"):
		return name
	zzt = LoadTrace.zz(zzt, "hamlet_people.gd plain_name:150")
	var out := ""
	zzt = LoadTrace.zz(zzt, "hamlet_people.gd plain_name:151")
	var small := false
	zzt = LoadTrace.zz(zzt, "hamlet_people.gd plain_name:152")
	for i in name.length():
		var c := name[i]
		var next := name.substr(i + 1, 1)
		if c == "~" and (i == 0 or [" ", "-", "_"].has(name[i - 1])) and next.to_lower() != next.to_upper():
			small = true
			continue
		out += c.to_lower() if small else c
		small = false
	zzt = LoadTrace.zz(zzt, "hamlet_people.gd plain_name:160")
	return out


static func _expand(rules: Dictionary, rule: String, seed: int, entity: int, attempt: int, n: Array, depth: int) -> String:
	var zzt := Time.get_ticks_usec()
	if depth > 6 or not rules.has(rule):
		return ""
	# A rule is a list of [text, weight] or a single string (docs/CULTURES.md, "Grammar"): one option of weight 1.
	zzt = LoadTrace.zz(zzt, "hamlet_people.gd _expand:167")
	var raw: Variant = rules[rule]
	zzt = LoadTrace.zz(zzt, "hamlet_people.gd _expand:168")
	var opts: Array = [[raw, 1]] if raw is String else (raw as Array if raw is Array else [])
	zzt = LoadTrace.zz(zzt, "hamlet_people.gd _expand:169")
	var total := 0
	zzt = LoadTrace.zz(zzt, "hamlet_people.gd _expand:170")
	for o: Array in opts:
		total += int(o[1])
	zzt = LoadTrace.zz(zzt, "hamlet_people.gd _expand:172")
	n[0] = int(n[0]) + 1
	zzt = LoadTrace.zz(zzt, "hamlet_people.gd _expand:173")
	var pick := RealmRng.draw_int_range(seed, entity, RealmRng.STREAM_GEN_NAME, attempt * 64 + int(n[0]), 0, 0, maxi(0, total - 1))
	zzt = LoadTrace.zz(zzt, "hamlet_people.gd _expand:174")
	var tmpl := ""
	zzt = LoadTrace.zz(zzt, "hamlet_people.gd _expand:175")
	for o: Array in opts:
		pick -= int(o[1])
		if pick < 0:
			tmpl = String(o[0])
			break
	zzt = LoadTrace.zz(zzt, "hamlet_people.gd _expand:180")
	var out := ""
	zzt = LoadTrace.zz(zzt, "hamlet_people.gd _expand:181")
	var i := 0
	zzt = LoadTrace.zz(zzt, "hamlet_people.gd _expand:182")
	while i < tmpl.length():
		var c := tmpl[i]
		if c == "<":
			var j := tmpl.find(">", i)
			if j < 0:
				break
			out += _expand(rules, tmpl.substr(i + 1, j - i - 1), seed, entity, attempt, n, depth + 1)
			i = j + 1
		else:
			out += c
			i += 1
	zzt = LoadTrace.zz(zzt, "hamlet_people.gd _expand:193")
	return out
