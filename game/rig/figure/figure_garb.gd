class_name FigureGarb
extends RefCounted
## What a people wears: the cut, the weave, the trimmings and the hats of the ten cultures by rank and calling, so that a
## crowd tells you where you are and a crown, a mitre or a soldier is known from across a square.
##
## dress() reads res://people/data/garb.json and rewrites a FigureSpec before it is sculpted (colours, garments, a list of
## extras); an instance then draws what FigureBody and FigureGear do not know: bands and patterns (cloth()), what is worn
## over the clothes (over()), stockings and shoes (legs()), and FigureGarb.hat() every hat of the peoples. A look keeps
## its own words (NpcLook): this only decides how they are drawn, so nothing in the simulation depends on it.

const PATH := "res://people/data/garb.json"
const TORSO := &"torso"
const HIPS := &"hips"
const HEAD := &"head"
const SKIRT := &"skirt"
const LEGS: Array[StringName] = [&"upper_leg_r", &"upper_leg_l", &"lower_leg_r", &"lower_leg_l"]
const SLEEVES: Array[StringName] = [&"upper_arm_r", &"upper_arm_l", &"lower_arm_r", &"lower_arm_l"]
## Callings with a row of their own, and those whose apron, tools and hat are their trade's and stay.
const CALLINGS := {"ruler": "ruler", "priest": "priest", "guard": "guard", "merchant": "merchant"}
const TRADES: Array[String] = ["smith", "artisan", "baker", "innkeeper", "healer", "miner", "farmer", "fisher", "woodcutter", "hunter", "herder", "bard"]
## Gear kits that are a trade's working dress; every other kit is armour, or somebody's own things, and is left alone.
const CIVIL: Array[StringName] = [&"", &"working", &"aproned", &"smith", &"robed", &"child"]
## The parts whose colour a neighbour's must differ from, and what is worn over the rest so that its colour is the one seen.
const CLOTHES: Array[String] = ["tunic", "over", "skirt"]
const COVERS: Array[String] = ["coat", "caftan", "cloak", "fur_cloak", "wrap_coat", "plaid", "apron_dress", "mantle"]
const PATTERN := {"ZIGZAG": FigureOps.ZIGZAG, "STRIPES": FigureOps.STRIPES, "CHECK": FigureOps.CHECK, "DIAMOND": FigureOps.DIAMOND, "SCALES": FigureOps.SCALES, "DOTS": FigureOps.DOTS, "PLAID": FigureOps.PLAID, "ROWS": FigureOps.ROWS}

static var _doc := {}
static var _lock := Mutex.new()


static func doc() -> Dictionary:
	_lock.lock()
	if _doc.is_empty():
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_doc = d if d is Dictionary else {"ramps": {}, "cultures": {}}
	var out := _doc
	_lock.unlock()
	return out


# ---------- deciding ----------

static func _pick(v: Variant, sd: int, salt: int, turn := 0) -> String:
	var a := String(v).split("|")
	return a[(int(FigureFaces.roll(sd, 300 + salt) * a.size()) + turn) % a.size()]


static func _lay(on: Dictionary, row: Dictionary) -> void:
	for k: String in row:
		if row[k] is Dictionary and on.has(k):
			var m: Dictionary = (on[k] as Dictionary).duplicate()
			m.merge(row[k], true)
			on[k] = m
		elif k == "extras" and on.has(k):
			on[k] = (on[k] as Array) + (row[k] as Array)
		else:
			on[k] = row[k]


## What the peoples' table says somebody of this rank and calling wears.
static func _row(all: Dictionary, role: String, calling: String, wealth: String, sex: String, child: bool, known_by: String) -> Dictionary:
	var row := {}
	_lay(row, {"tint": all.get("tint", {})})
	_lay(row, all.get("any", {}))
	if calling != "" and all.has(calling):
		_lay(row, all[calling])
	else:
		var by: Dictionary = all.get(wealth, {})
		_lay(row, by.get("any", {}))
		_lay(row, by.get(sex, {}))
		var work := String((all.get("trades", {}) as Dictionary).get(role, ""))
		if work != "" and wealth == "common" and not child:
			_lay(row, {"tint": {"tunic": work}})
	_lay(row, (doc().get("callings", {}) as Dictionary).get(known_by, {}))      # known by his dress whatever his people
	if row.get("plain", false):
		for k: String in ["bands", "pats", "extras"]:
			row.erase(k)
	return row


## The colour of each part: drawn by who he is, and `turn` steps further on for the clothes (PlaceLooks: not his neighbour's).
## `main`: the part everybody sees (_main); its colours go on into the people's `spare` ones, which only a turn reaches.
static func _chosen(tint: Dictionary, sd: int, turn: int, main: String, spare: String) -> Dictionary:
	var salt := 0
	var chosen := {}
	for r: String in tint:
		salt += 1
		chosen[r] = _pick(tint[r], sd, salt, turn if r in CLOTHES and r != main else 0)
	if turn > 0:
		var all := _hues(tint, main, spare)
		# without a colour of the table's he keeps his own at first, and the first step is the first spare one
		var at := all.find(String(chosen[main])) if chosen.has(main) else -1
		chosen[main] = all[posmod(at + turn, all.size())] if chosen.has(main) else all[(turn - 1) % all.size()]
	# Never one cloth from head to hem: what has a choice takes another colour than the gown.
	var gown := String(chosen.get("tunic", ""))
	for r: String in ["hat", "trim", "sash"]:
		var may: PackedStringArray = String(tint.get(r, "")).split("|")
		var its := String(chosen.get(r, ""))
		if may.size() > 1 and its == gown:
			chosen[r] = may[(may.find(its) + 1) % may.size()]
	return chosen


## Every colour the part comes in, each once: those one draws from, then the spare ones.
static func _hues(tint: Dictionary, main: String, spare: String) -> PackedStringArray:
	var out := PackedStringArray()
	for c: String in (String(tint[main]).split("|") if tint.has(main) else PackedStringArray()) + spare.split("|"):
		if not c in out and (c != "" or out.is_empty()) and not c.begins_with("="):
			out.append(c)
	return out


static func _ways(tint: Dictionary, main: String, spare: String) -> int:
	return maxi(1, _hues(tint, main, spare).size() + int(not tint.has(main)))


static func _spare(folk: String, wealth: String) -> String:
	return String(((doc().get("spare", {}) as Dictionary).get(folk, {}) as Dictionary).get(wealth, ""))


## Which part the eye takes for the colour of his clothes: what covers the rest. `over`, `garb`: what the look itself says.
static func _main(row: Dictionary, over: String, garb: String, trade: bool, child: bool, sd: int) -> String:
	if not child:
		garb = String(row.get("garb", garb))
		if row.has("over") and not (trade and over in ["apron", "leather_apron", "cloak"]):
			over = _pick(row.over, sd, 41)
	var main := "over" if over in COVERS else "skirt" if garb in ["kilt", "wrap_skirt"] else "tunic"
	var says := String((row.get("tint", {}) as Dictionary).get(main, ""))
	return says.substr(1) if says.begins_with("=") else main


## What is seen of a person's dress from across a square, `turn` steps on: {cloth, hat, turns: how many there are}. {} for one
## whose clothes are not the table's (armour, his own things, rags): a turn changes nothing on him.
## `known`: an empty dictionary the caller keeps while it asks one look for many turns.
static func seen(look: NpcLook, turn: int, known := {}) -> Dictionary:
	if known.is_empty() and not _know(look, known):
		return {}
	var row: Dictionary = known.row
	var main: String = known.main
	var chosen := _chosen(row.get("tint", {}), known.sd, turn, main, known.spare)
	return {"cloth": String(chosen.get(main, look.slots.get(StringName(main), chosen.get("trim" if main == "over" else "tunic", "")))),
		"hat": _pick(row.get("hat", ""), known.sd, 43, turn / int(known.ways)) if int(known.hats) > 0 else "", "turns": int(known.ways) * maxi(1, int(known.hats))}


static func _know(look: NpcLook, known: Dictionary) -> bool:
	var folk := String(look.recipe.get(&"culture", ""))
	var all: Dictionary = (doc().cultures as Dictionary).get(folk, {})
	var role := String(look.recipe.get(&"role", ""))
	if all.is_empty() or role == "beggar" or not GearLayers.npc_kit_for(look) in CIVIL or look.feature(&"sculpt", {}).get("own_clothes", false):
		return false
	var child: bool = String(look.recipe.get(&"age_band", "adult")) == "child"
	var wealth := String(look.recipe.get(&"wealth", "common"))
	if child and wealth in ["wealthy", "noble"]:
		wealth = "common"
	var row := _row(all, role, "" if child else String(CALLINGS.get(role, "")), wealth, String(look.recipe.get(&"sex", "m")), child, String(look.recipe.get(&"calling", "")))
	var sd := absi(look.seed)
	var main := _main(row, String(look.acc(&"over", &"")), String(look.acc(&"garb", &"tunic")), role in TRADES, child, sd)
	var spare := _spare(folk, wealth)
	known.merge({"row": row, "sd": sd, "main": main, "spare": spare, "ways": _ways(row.get("tint", {}), main, spare),
		"hats": String(row.get("hat", "")).split("|").size() if not child else 0})
	return true


## Rewrites `out` (FigureSpec.out) in place. `sp` gives colours by name. First as his people and his calling dress, then for the land
## and the weather he is in (recipe `climate`, LandDress): one rule for everybody who is given a body.
static func dress(sp: FigureSpec, look: NpcLook, kit: StringName) -> void:
	_dress(sp, look, kit)
	var land: Dictionary = (doc().get("climates", {}) as Dictionary).get(String(look.recipe.get(&"climate", "")), {})
	if String(look.recipe.get(&"calling", "")) in (land.get("not", []) as Array):
		return
	if not land.is_empty() and look.archetype != &"hero" and kit in CIVIL and not look.feature(&"sculpt", {}).get("own_clothes", false):
		_for_land(sp, land, absi(look.seed))


## A row of `climates`: slot -> {keep: what is good enough there, take: what is put on instead, tint: its colour}.
static func _for_land(sp: FigureSpec, land: Dictionary, sd: int) -> void:
	var out := sp.out
	var salt := 60
	for slot: String in ["garb", "over", "hat", "legs", "feet", "collar"]:
		salt += 1
		var r: Dictionary = land.get(slot, {})
		if r.is_empty() or String(out.get(slot, "")) in (r["keep"] as Array):
			continue
		var it := _pick(r["take"], sd, salt)
		out[slot] = it
		if slot == "hat":
			out.feather = false
			out.veil = false
			out.plume = false
		var m: StringName = {"garb": &"tunic", "over": &"over", "hat": &"hat"}.get(slot, &"")
		if r.has("tint") and it != "" and m != &"" and (slot != "garb" or not bool(out.mats.has(m))):
			_colour(sp, m, _pick(r["tint"], sd, salt + 20))
	if land.has("wide"):
		out.wide_sleeve = land.wide
	if land.has("rolled"):
		out.rolled = land.rolled
	if land.has("boots"):
		out.pieces["boots"] = maxi(int(out.pieces.get("boots", 0)), int(land.boots))
		if not bool(out.mats.has(&"boot")):
			_colour(sp, &"boot", "boot")
		out.bare_legs = false
		out.clogs = false


static func _dress(sp: FigureSpec, look: NpcLook, kit: StringName) -> void:
	var out := sp.out
	out.extras = {}
	out.bands = []
	out.pats = {}
	var folk := String(look.recipe.get(&"culture", ""))
	# the valley's own watch keeps its livery; every other people arms its soldiers its own way
	var arms: bool = kit in [&"watch", &"sergeant"] and folk != "hearthfolk" and (false if look.recipe.get(&"named", false) else true)
	if look.archetype == &"hero" or not (kit in CIVIL or arms) or look.feature(&"sculpt", {}).get("own_clothes", false):
		return
	var all: Dictionary = (doc().cultures as Dictionary).get(folk, {})
	if all.is_empty():
		return
	var role := String(look.recipe.get(&"role", ""))
	var wealth := String(look.recipe.get(&"wealth", "common"))
	var sd := absi(look.seed)
	var child: bool = str(out.age) == "child"
	if child and wealth in ["wealthy", "noble"]:
		wealth = "common"
	var calling := String(CALLINGS.get(role, "")) if not child else ""
	if arms:
		calling = "guard"
		out.pieces = {boots = 3 if kit == &"watch" else 1}
		if kit == &"sergeant":
			out.pieces.merge({spaulder_r = 2, spaulder_l = 2, greaves = true})
		out.over = ""
		if folk == "imperial":
			out.back = ""
	var row := _row(all, role, calling, wealth, str(out.sex), child, String(look.recipe.get(&"calling", "")))
	var trade := role in TRADES
	var beggar := role == "beggar"
	# colours
	var tint: Dictionary = row.get("tint", {})
	var turn := int(look.recipe.get(&"turn", 0))
	var main := _main(row, str(out.over), str(out.garb), trade, child, sd)
	var chosen := _chosen(tint, sd, turn, main, _spare(folk, wealth))
	for r: String in chosen:
		var c := String(chosen[r])
		if beggar and r != "trim":
			continue
		if c.begins_with("="):
			continue
		if c == "":
			out.mats.erase(StringName(r))
		else:
			_colour(sp, StringName(r), c)
	for r: String in tint:
		if String(tint[r]).begins_with("="):
			out.mats[StringName(r)] = out.mats.get(StringName(String(tint[r]).substr(1)), out.mats.get(&"tunic", 0))
	if child:
		if str(out.sex) == "f" and ["dress", "robe", "wrap_skirt"].has(str(row.get("garb", ""))):
			out.garb = row.garb
		_ground(sp, row, sd)
		return
	if beggar:
		# rags are the colour of dirt, whatever the people wear, and the patches of another cloth: they are seen across a square
		out.patches = 4
		_colour(sp, &"tunic", _pick("ash|bark|rag", sd, 46))
		_colour(sp, &"rag", _pick("sand|cream|sand", sd, 47))
		for r: StringName in [&"skirt", &"over", &"sash"]:
			if out.mats.has(r):
				out.mats[r] = out.mats.get(&"tunic", 0)
		_ground(sp, {"legs": "bare", "feet": "bare"}, sd)
		return
	if wealth in ["wealthy", "noble"] or role in ["ruler", "noble", "priest"]:
		out.patches = 0
	# what is worn
	var garb := String(row.get("garb", out.garb))
	if role == "guard" and not row.has("garb"):
		garb = "tunic"
	elif str(out.sex) == "m" and garb == "dress":
		garb = "robe"
	out.garb = garb
	if garb in ["kilt", "wrap_skirt"] and not bool(out.mats.has(&"skirt")):
		out.mats[&"skirt"] = out.mats.get(&"tunic", 0)
	if row.has("hem"):
		out.pieces["hem"] = float(row.hem)
	for k: String in ["wide", "rolled"]:
		if row.has(k) and not (k == "rolled" and trade):
			out["wide_sleeve" if k == "wide" else k] = row[k]
	out.plain = bool(row.get("plain", false))
	if row.has("collar"):
		out.collar = _pick(row.collar, sd, 40)
	if row.get("mail", false):
		out.pieces.merge({arms = "mail", mail_shirt = true, mail_collar = true}, true)
	var ex: Array = (row.get("extras", []) as Array).duplicate()
	var own_over: String = out.over
	if row.has("over") and not (trade and own_over in ["apron", "leather_apron", "cloak"]):
		var ov := _pick(row.over, sd, 41)
		out.over = ov
		if ov in ["waistcoat", "apron_dress", "shawl"]:
			ex.append(ov)
			out.over = ""
		elif ov == "caftan":
			out.over = "coat"
			out.coat_hem = 1.9
			out.wide_sleeve = true
		elif ov == "coat" and wealth in ["wealthy", "noble"]:
			out.coat_hem = 3.2
		if ov != "" and not bool(out.mats.has(&"over")):
			out.mats[&"over"] = out.mats.get(&"trim", out.mats.get(&"tunic", 0))
	elif trade and own_over in ["apron", "leather_apron"] and not (tint.has("over") and str(row.get("over", "")) == own_over):
		_colour(sp, &"over", "apron" if own_over == "leather_apron" else str(row.get("apron", "linen")))
	out.erase("no_buckle")
	if row.has("soot"):                            # who works in smoke has it in his face, and his apron is no clean linen
		out.soot = true
		out.black_arms = true
		_colour(sp, &"over", "apron")
	if row.has("sash"):
		var s := _pick(row.sash, sd, 42)
		if s == "":
			out.mats.erase(&"sash")
		elif out.mats.has(StringName(s)):
			out.mats[&"sash"] = out.mats[StringName(s)]
	if ex.has("facepaint"):
		out.paint = true
	for e: String in ex:
		out.extras[e] = true
	if out.extras.has("scales"):
		if not (out.belt_items as Array).has("purse"):
			out.belt_items.append("purse")
		if str(out.back) == "":
			out.back = "satchel"
	if row.has("chest") and str(out.chest) == "":
		out.extras[String(row.chest)] = true
	for bd: Array in row.get("bands", []):
		(out.bands as Array).append(bd)
	for r: String in row.get("pats", {}):
		out.pats[r] = row.pats[r]
	for name: String in ["saffron", "leaf"]:
		if not bool(out.mats.has(StringName(name))):
			_colour(sp, StringName(name), name)
	# on the head
	if row.has("hat") and not (trade and (out.lamp or str(out.hat) == "straw" or FigureFaces.roll(sd, 351) < 0.35)):
		var hat := _pick(row.hat, sd, 43, turn / _ways(tint, main, _spare(folk, wealth)))
		if str(out.hat) != str(hat):
			out.feather = false
			out.veil = false
		out.hat = hat
		out.crown = false
		if not tint.has("hat"):
			if hat in ["wimple", "winged_cap", "coif", "kerchief"]:
				_colour(sp, &"hat", "snow")
			elif hat in ["straw", "leaf_hat"]:
				_colour(sp, &"hat", "straw" if hat == "straw" else "leaf")
			elif hat in ["circlet", "high_crown", "ring_crown"]:
				_colour(sp, &"hat", "gold")
			elif hat == "helmet":
				_colour(sp, &"hat", "steel")
			elif not bool(out.mats.has(&"hat")):
				out.mats[&"hat"] = out.mats.get(&"over", out.mats.get(&"trous", 0))
		out.plume = row.get("plume", false)
	_ground(sp, row, sd)


static func _ground(sp: FigureSpec, row: Dictionary, sd: int) -> void:
	var out := sp.out
	out.legs = _pick(row.get("legs", ""), sd, 44)
	out.feet = _pick(row.get("feet", ""), sd, 45)
	if str(out.legs) == "bare":
		out.bare_legs = true
	if ["bare", "sandals"].has(str(out.feet)):
		out.bare_legs = out.get("bare_legs", false) or ["robe", "dress"].has(str(out.garb))
		out.clogs = false
		out.mats.erase(&"boot")
	elif not bool(out.mats.has(&"boot")) and str(out.feet) != "":
		_colour(sp, &"boot", "boot")


static func _colour(sp: FigureSpec, role: StringName, name: String) -> void:
	var ramps: Dictionary = doc().ramps
	sp.o.mats.erase(role)
	if ramps.has(name):
		sp.out.mats[role] = sp.o.mat(role, FigureOps.full_ramp(ramps[name]), VoxelPalette.Surface.CLOTH)
	else:
		sp._mat(role, StringName(name))


# ---------- drawing ----------

var o: FigureOps
var s: Dictionary
var b: FigureBody


func _init(body: FigureBody) -> void:
	b = body
	o = body.o
	s = body.s


func has(x: String) -> bool:
	return (s.get("extras", {}) as Dictionary).has(x)


func _ramp(name: StringName, cols: Array, surf := VoxelPalette.Surface.CLOTH) -> int:
	return o.mat(name, cols, surf)


func _named(name: String) -> int:
	if o.mats.has(StringName("n_" + name)):
		return o.mats[StringName("n_" + name)]
	return o.mat(StringName("n_" + name), FigureOps.full_ramp((doc().ramps as Dictionary).get(name, ["#d9d2c0", "#b8b09c", "#8c8574", "#625c50"])))


func gold() -> int:
	return _ramp(&"g_gold", ["#f2d67a", "#d4a93a", "#a27a20", "#6e5014"], VoxelPalette.Surface.METAL)


func trim() -> int:
	return b.m(&"trim") if b.has(&"trim") else b.m(&"metal")


func _shell(bone: StringName, mat: int, c: Vector3, r: Vector3, thick := 0.2, opt := {}) -> void:
	o.box(bone, mat, c, r, 0.0, ({mode = FigureOps.SHELL, thick = thick} as Dictionary).merged(opt, true))


func _paint(bones: Array, mat: int, c: Vector3, r: Vector3, opt := {}) -> void:
	for bone: StringName in bones:
		o.box(bone, mat, c, r, 0.0, ({mode = FigureOps.PAINT} as Dictionary).merged(opt, true))


func _pat(e: Array, at: int) -> Dictionary:
	if e.size() <= at:
		return {}
	var second := StringName(String(e[at + 2])) if e.size() > at + 2 else &"trim"
	return {pat = PATTERN.get(String(e[at]), 0), pf = float(e[at + 1]), mat2 = b.m(second)}


## Weave and bands: after the clothes are cut, before anything is worn over them.
func cloth() -> void:
	for r: String in s.get("pats", {}):
		if r != "over":
			_weave(StringName(r), s.pats[r])
	_bands(false)
	if s.get("black_arms", false) and s.get("rolled", false):       # to the elbow (the hands are BodyMarks' soot, StandIns)
		for side: int in [-1, 1]:
			o.box(StringName("lower_arm" + ("_r" if side < 0 else "_l")), _ramp(&"soot_arm", ["#8a6a55", "#6b4f3e", "#4d382c", "#33251d"], VoxelPalette.Surface.SKIN), Vector3(side * b.half, (b.wrist + b.elbow) * 0.5, b.az), Vector3(3, (b.elbow - b.wrist) * 0.5 - 0.15, 3), 0.0, {mode = FigureOps.PAINT, only = b.m(&"skin")})
	if has("patchwork"):
		_patchwork()
	if has("white_cuffs"):
		for side: int in [-1, 1]:
			_shell(StringName("lower_arm" + ("_r" if side < 0 else "_l")), _named("snow"), Vector3(side * b.half, b.wrist + 0.85, b.az), Vector3(3, 0.5, 3), 0.16)
	if has("bangles"):
		for side: int in [-1, 1]:
			for i in 2:
				_shell(StringName("lower_arm" + ("_r" if side < 0 else "_l")), gold(), Vector3(side * b.half, b.wrist + 0.6 + i * 0.5, b.az), Vector3(3, 0.13, 3), 0.15)
	if has("armrings"):
		for side: int in [-1, 1]:
			_shell(StringName("upper_arm" + ("_r" if side < 0 else "_l")), gold(), Vector3(side * b.half, b.elbow + b._up_arm(1.9), b.az), Vector3(3, 0.13, 3), 0.17)


func _weave(role: StringName, e: Array) -> void:
	if not b.has(role):
		return
	var m := b.m(role)
	var opt := _pat(e, 0).merged({only = m})
	var on: Array = [TORSO, HIPS, SKIRT]
	on.append_array(LEGS)
	if role != &"over":
		on.append_array(SLEEVES)
	for bone: StringName in on:       # (a coat's sleeves are plain: the whole patterned is noise)
		o.box(bone, m, Vector3(0, 9, 0), Vector3(14, 12, 14), 0.0, ({mode = FigureOps.PAINT} as Dictionary).merged(opt))


func _bands(over: bool) -> void:
	var cm := b.m(&"over") if over else b.m(&"tunic")
	for e: Array in s.get("bands", []):
		var where := String(e[0])
		if where.begins_with("over") != over:
			continue
		var t := b.m(StringName(e[1]))
		var wide := float(e[2])
		var op := {only = cm}
		if e.size() > 3:
			op = {only = cm, pat = PATTERN.get(String(e[3]), 0), pf = float(e[4]), mat2 = b.m(StringName(e[5]))}
		var mid := (b.tt + b.ty) * 0.5
		match where:
			"hem", "overhem":
				var y: float = b.hems.get(cm, -1.0)
				if y < 0.0 and b.has(&"skirt") and not over:
					cm = b.m(&"skirt")
					y = b.hems.get(cm, -1.0)
					op.only = cm
				if y >= 0.0:
					# on the shin the board is stretched more than on the thigh
					_paint([SKIRT], t, Vector3(0, y + 0.12 + wide * 0.5, 0), Vector3(9, wide * 0.5, 9), op)
			"cuff":
				_paint(SLEEVES, t, Vector3(0, b.wrist + 0.4 + wide * 0.5, 0), Vector3(9, wide * 0.5, 9), op)
			"neck":
				o.ell(TORSO, t, Vector3(0, b.tt - 0.1, 0.0), Vector3(2.05, 1.25, 3.4), op.merged({mode = FigureOps.PAINT}))
			"yoke":
				_paint([TORSO], t, Vector3(0, b.tt, 0), Vector3(9, 1.9, 9), op)
				_paint([&"upper_arm_r", &"upper_arm_l"], t, Vector3(0, b.tt + 1.2, 0), Vector3(9, 2.2, 9), op)
			"front":
				_paint([TORSO, HIPS, SKIRT], t, Vector3(0, mid - 2.0, 5), Vector3(0.45, 12, 5), op)
			"clavi":
				for side: int in [-1, 1]:
					_paint([TORSO, HIPS, SKIRT], t, Vector3(side * 1.6, mid - 2.0, 0), Vector3(0.3, 12, 9), op)
			"overfront":
				for side: int in [-1, 1]:
					_paint([TORSO, HIPS, SKIRT], t, Vector3(side * 0.95, mid - 2.0, 5), Vector3(0.36, 12, 5), op)
				_paint([HEAD], t, Vector3(0, b.tt + 1.0, 0), Vector3(9, 1.2, 9), op)
			"overwrap":
				# the coat is folded over to the right and its edge runs from the throat to the arm
				o.box(TORSO, t, Vector3(-0.2, b.tt - 3.4, 3.2), Vector3(0.34, 4.6, 2.6), 0.0, op.merged({mode = FigureOps.PAINT, rot = Vector3(0, 0, -0.5)}))
				_paint([SKIRT, HIPS], t, Vector3(-2.1, b.ty - 2.0, 5), Vector3(0.3, 5, 5), op)
				_paint([HEAD], t, Vector3(0, b.tt + 1.0, 0), Vector3(9, 1.2, 9), op)


func _patchwork() -> void:
	var cm := b.m(&"tunic")
	var sd: int = s.cut
	var names := ["ochre", "plumgold", "teal", "cream", "russet", "mossy", "rose"]
	for i in 7:
		var c := _named(names[(i + sd) % names.size()])
		var x := (FigureFaces.roll(sd, 500 + i) - 0.5) * 6.4
		var y := lerpf(b.knee + 1.0, b.tt - 1.6, FigureFaces.roll(sd, 520 + i))
		var z := 3.0 if i % 3 != 2 else -3.0
		var r := 0.55 + 0.4 * FigureFaces.roll(sd, 540 + i)
		var turn := Vector3(0, 0, (FigureFaces.roll(sd, 560 + i) - 0.5) * 0.7)
		for bone: StringName in [TORSO, HIPS, SKIRT]:
			o.box(bone, c, Vector3(x, y, z), Vector3(r + 0.14, r + 0.1, 3), 0.0, {mode = FigureOps.PAINT, only = cm, rot = turn, shade = 1.1})
			o.box(bone, c, Vector3(x, y, z), Vector3(r, r - 0.05, 3), 0.0, {mode = FigureOps.PAINT, only = c, rot = turn, pat = FigureOps.CHECK if i % 2 == 0 else 0, pf = 1.6, ps = 0.5})


## Stockings, wrappings, shoes.
func legs() -> void:
	var tm := b.m(&"trous")
	var kind := String(s.get("legs", ""))
	for side: int in [-1, 1]:
		var e := "_r" if side < 0 else "_l"
		var lo := StringName("lower_leg" + e)
		var ft := StringName("foot" + e)
		var x := (s.joints[lo] as Vector3).x
		match kind if ["tunic", "kilt", "wrap_skirt"].has(str(s.garb)) else "":     # (under a long skirt nobody sees them)
			"wraps":
				_shell(lo, b.m(&"trim") if b.has(&"trim") else _named("cream"), Vector3(x, (b.knee + 1.6) * 0.5, 0), Vector3(2.2, (b.knee - 2.0) * 0.5, 2.6), 0.13, {only = tm, pat = FigureOps.ROWS, pf = 1.7, ps = 0.75, shade = 0.35, rot = Vector3(0, 0, side * 0.16)})
			"stripes":
				_paint([lo, StringName("upper_leg" + e)], tm, Vector3(x, 4, 0), Vector3(3, 6, 4), {only = tm, pat = FigureOps.ROWS, pf = 0.95, mat2 = trim()})
			"argyle":
				_shell(lo, _named("cream"), Vector3(x, (b.knee + 0.6) * 0.5, 0), Vector3(2.2, (b.knee - 1.6) * 0.5, 2.6), 0.12, {pat = FigureOps.STRIPES, pf = 2.2, ps = 0.35})
				_shell(lo, trim(), Vector3(x, b.knee - 0.65, 0), Vector3(2.2, 0.28, 2.6), 0.2)
			"breeches":
				o.ell(StringName("upper_leg" + e), tm, Vector3(x * 1.05, b.knee + 1.5, 0), Vector3(1.75, 1.7, 1.85) * b.limb, {k = 0.5, pat = FigureOps.PLEATS, pf = 9.0, ps = 0.3, pd = 0.08})
				_paint([lo], _named("snow"), Vector3(x, 2.5, 0), Vector3(3, b.knee - 2.75, 4), {only = tm})
				_shell(lo, tm, Vector3(x, b.knee - 0.1, 0), Vector3(2.4, 0.26, 2.8), 0.18, {shade = 0.4})
		match String(s.get("feet", "")):
			"sandals":
				var lt := b.m(&"leather")
				o.box(ft, lt, Vector3(x + side * 0.12, 0.08, 0.42), Vector3(1.0, 0.14, 1.95), 0.1, {shade = -0.2})
				for q: Array in [[0.9, 0.5], [1.7, 0.4]]:
					_shell(ft, lt, Vector3(x, 0.7, float(q[0])), Vector3(2, 0.8, 0.17), 0.13, {shade = -0.2})
				_shell(ft, lt, Vector3(x, 1.75, 0), Vector3(2, 0.17, 2), 0.13, {shade = -0.2})
			"curl":
				if b.has(&"boot") and not bool(s.clogs):
					o.tube(ft, b.m(&"boot"), [[x + side * 0.12, 0.62, 1.7, 0.62], [x + side * 0.12, 0.72, 2.6, 0.42], [x + side * 0.1, 1.25, 3.1, 0.26], [x + side * 0.1, 1.65, 2.85, 0.16]], {k = 0.2})


## What is worn over the clothes.
func over() -> void:
	if (s.get("pats", {}) as Dictionary).has("over"):
		_weave(&"over", s.pats.over)
	_bands(true)
	var tt := b.tt
	var ty := b.ty
	var kw := b.kw
	var g := b.m(&"over")
	var t := trim()
	var au := gold()
	if has("shawl"):
		var weave := {} if s.get("plain", false) else {pat = FigureOps.PLAID, pf = 0.7, ps = 0.2, mat2 = t}      # (white checks on a hermit's grey wool)
		var pl := ({mode = FigureOps.SHELL, thick = 0.34} as Dictionary).merged(weave)
		o.loft(TORSO, g, 0, 3, [[tt - 4.6, 0, -0.6, b.half - 0.3, 2.9], [tt - 2.2, 0, -0.2, b.half - 0.6, 2.8], [tt - 0.8, 0, -0.2, b.half - 1.8, 2.3], [tt + 0.2, 0, -0.25, b.neck() + 0.45, b.neck() + 0.4]], pl)
		# over a rolled sleeve it ends where the roll does: lower, a forearm folded hard for a wind-up came through it
		var low := maxf(tt - 2.9, b.elbow + 0.62 * maxf(tt - 1.65 - b.elbow, 0.2)) if s.rolled else tt - 2.9
		for up: StringName in [&"upper_arm_r", &"upper_arm_l"]:
			_shell(up, g, Vector3(0, (tt + 0.9 + low) * 0.5, 0), Vector3(12, (tt + 0.9 - low) * 0.5, 6), 0.26, weave)
		o.ell(TORSO, -1, Vector3(0, tt - 0.4, 2.6), Vector3(0.85, 1.7, 1.4), {mode = FigureOps.CUT})
	if has("apron_dress"):
		# a tube of cloth to the armpits on two straps
		for bone: StringName in [TORSO, HIPS]:
			_shell(bone, g, Vector3(0, (tt - 2.6 + ty) * 0.5, 0), Vector3(b.half - 0.9, (tt - 2.6 - ty) * 0.5, 9), 0.24)
		_paint([TORSO], t, Vector3(0, tt - 2.85, 0), Vector3(9, 0.25, 9), {only = g})
		for side: int in [-1, 1]:
			o.box(TORSO, g, Vector3(side * 1.95, tt - 0.9, 0), Vector3(0.36, 1.9, 9), 0.0, {mode = FigureOps.SHELL, thick = 0.22, shade = -0.2})
	if has("waistcoat"):
		var w := g if b.has(&"over") else t
		for side: int in [-1, 1]:
			for bone: StringName in [TORSO, HIPS]:
				_shell(bone, w, Vector3(side * (0.75 + 3.0), (tt + ty) * 0.5 + 0.2, 0), Vector3(3.0, (tt - ty) * 0.5 - 0.9, 9), 0.24)
		_shell(TORSO, w, Vector3(0, (tt + ty) * 0.5 + 0.2, -5), Vector3(1, (tt - ty) * 0.5 - 0.9, 4.6), 0.24)
		_paint([TORSO, HIPS], w, Vector3(0, ty + 1.5, 0), Vector3(9, 0.3, 9), {only = w, shade = 0.8})
		for i in 3:
			b._stud(b.m(&"metal"), 1.1, ty + 3.4 + i * 1.5, 0.2, 0.2)
	if has("toga") or has("palla"):
		_toga(g, has("toga"))
	if has("segmentata"):
		_vest(b.m(&"iron"), {pat = FigureOps.ROWS, pf = 1.25, ps = 0.9, pd = 0.05}, 0.3)
		_skirt_flaps(b.m(&"leather"), au)
		for side: int in [-1, 1]:
			b._spaulder(side, 2, b.m(&"iron"))
	if has("scale_vest"):
		_vest(b.m(&"iron"), {pat = FigureOps.SCALES, pf = 1.35, ps = 0.8}, 0.3)
	if has("lamellar"):
		_vest(b.m(&"leather"), {pat = FigureOps.CHECK, pf = 1.7, ps = 0.6, mat2 = b.m(&"iron")}, 0.32)
		_skirt_flaps(b.m(&"leather"), b.m(&"iron"))
		for side: int in [-1, 1]:
			b._spaulder(side, 2, b.m(&"iron"))
	if has("studded_vest"):
		_vest(b.m(&"leather"), {pat = FigureOps.DOTS, pf = 1.0, mat2 = b.m(&"metal")}, 0.3)
	if has("wood_vest"):
		_vest(_ramp(&"g_bamboo", ["#c8a866", "#a68648", "#7e6432", "#574420"], VoxelPalette.Surface.WOOD), {pat = FigureOps.STRIPES, pf = 1.4, ps = 0.7, mat2 = t}, 0.32)
	if has("breastplate"):
		var iron := b.m(&"iron")
		o.loft(TORSO, iron, 0, 9, [[ty + 2.5, 0, 0.05, 3.5 * kw + b.st * 0.4, 2.55 + b.st * 0.4], [tt - 3.8, 0, 0.12, 4.25 * kw, 3.0], [tt - 2.2, 0, 0.0, 4.2 * kw, 2.75], [tt - 1.2, 0, -0.1, 3.0 * kw, 2.1]])
		o.loft(TORSO, iron, 0, 9, [[ty + 2.4, 0, 0.05, 3.6 * kw + b.st * 0.4, 2.65 + b.st * 0.4], [ty + 2.8, 0, 0.05, 3.6 * kw + b.st * 0.4, 2.65 + b.st * 0.4]], {shade = -0.8})
		_skirt_flaps(iron, iron)
	if s.pieces.get("mail_shirt", false):
		# the mail climbs to its own collar: no trough between the neck and the shoulder plates
		o.loft(TORSO, b.m(&"mail"), 0, 3, [[tt - 1.3, 0, -0.1, b.half - 1.2, 2.3], [tt - 0.05, 0, -0.2, 2.35, 1.9]], {pat = FigureOps.MAIL, pf = 4.0, ps = 0.6})
	if has("sun_disc"):
		_disc(0.0, tt - 3.4, 1.05, au)
	if has("bib"):
		# a broad collar of beads, row on row
		var bd := _named("turquoise")
		o.loft(TORSO, bd, 0, 3, [[tt - 2.7, 0, 0.0, 3.1, 3.2], [tt - 1.4, 0, -0.1, b.half - 1.3, 2.7], [tt + 0.15, 0, -0.2, b.neck() + 0.32, b.neck() + 0.3]], {mode = FigureOps.SHELL, thick = 0.2, pat = FigureOps.ROWS, pf = 1.3, mat2 = t})
		_paint([TORSO], _named("crimson"), Vector3(0, tt - 2.5, 0), Vector3(9, 0.16, 9), {only = bd})
	if has("ermine_cape") or has("fur_shoulders"):
		_fur_cape(has("ermine_cape"))
	if has("leaf_collar") or has("leaf_cape"):
		var lf := _named("leaf")
		var low := tt - (2.6 if has("leaf_collar") else 6.0)
		o.loft(TORSO, lf, 0, 3, [[low, 0, -0.3, b.half - 0.4, 2.9], [tt - 1.2, 0, -0.2, b.half - 1.2, 2.5], [tt + 0.25, 0, -0.25, b.neck() + 0.42, b.neck() + 0.4]], {mode = FigureOps.SHELL, thick = 0.3, pat = FigureOps.SCALES, pf = 0.95, ps = 0.7, mat2 = _named("forest"), pd = 0.05})
		if has("leaf_cape"):
			o.box(TORSO, -1, Vector3(0, tt - 4.4, 4.6), Vector3(1.6, 3.4, 4.0), 0.0, {mode = FigureOps.CUT, only = lf})
	if has("fall_collar"):
		o.loft(TORSO, _named("snow"), 0, 3, [[tt - 1.7, 0, 0.0, b.half - 0.8, 2.95], [tt - 0.7, 0, -0.15, 3.1, 2.2], [tt + 0.05, 0, -0.2, b.neck() + 0.28, b.neck() + 0.26]], {shade = -0.1})
		_paint([TORSO], _named("snow"), Vector3(0, tt - 1.6, 0), Vector3(9, 0.14, 9), {only = _named("snow"), shade = 0.7})
	if has("ruff"):
		var nk := b.neck()
		o.loft(TORSO, _named("snow"), 0, 2, [[tt - 0.55, 0, -0.2, nk + 0.6, nk + 0.6], [tt - 0.15, 0, -0.1, 2.75, 2.75], [tt + 0.3, 0, -0.1, 2.85, 2.85], [tt + 0.55, 0, -0.2, nk + 0.7, nk + 0.7]], {pat = FigureOps.PLEATS, pf = 22.0, ps = 0.7, pd = 0.16})
	if has("fur_edge"):
		_fur_edge()
	if has("broad_belt"):
		var lt := b.m(&"leather")
		_shell(HIPS, lt, Vector3(0, ty + 1.95, 0), Vector3(9, 1.0, 9), 0.42)
		_shell(TORSO, lt, Vector3(0, ty + 1.95, 0), Vector3(9, 0.9, 9), 0.2)
		for y: float in [1.05, 2.85]:
			_paint([HIPS], t, Vector3(0, ty + y, 0), Vector3(9, 0.13, 9), {only = lt})
		for x: float in [-2.1, 0.0, 2.1]:
			o.box(HIPS, b.m(&"metal"), Vector3(x, ty + 1.95, 3.5), Vector3(0.62, 0.62, 3.0), 0.0, {mode = FigureOps.SHELL, thick = 0.24, shade = -0.2, rot = Vector3(0, 0, PI * 0.25)})
	if has("torc"):
		b.neckband(au, 0.32, 0.3, {pat = FigureOps.ROWS, pf = 3.0, ps = 0.4})
	if has("brooch"):
		_disc(2.1, tt - 1.9, 0.62, au)
	if has("brooches"):
		for side: int in [-1, 1]:
			_disc(side * 1.95, tt - 2.7, 0.6, au)
		_string(1.7, tt - 2.9, 1.3, 7, [_named("crimson"), _named("sky"), au])
	if has("coins"):
		_string(1.9, tt - 1.3, 1.5, 9, [au])
		_string(1.5, tt - 0.9, 0.9, 7, [au, _named("turquoise")])
	if has("chain"):
		_string(2.7, tt - 1.2, 3.0, 9, [au], 0.32)
		_disc(0.0, tt - 4.6, 0.7, au)
	if has("charms"):
		var bone := _named("ivory")
		_string(1.9, tt - 1.1, 1.9, 7, [bone, _named("bark"), _named("crimson")], 0.24)
		for i in 5:
			var x := -2.6 + i * 1.3
			o.cone(HIPS, [bone, _named("crimson"), _named("bark")][i % 3], Vector3(x, ty + 1.4, 2.75 + b.st * 0.4), 0.17, Vector3(x, ty - 0.3 - 0.5 * float(i % 2), 2.95 + b.st * 0.4), 0.2)
	if has("ribbons"):
		for i in 7:
			var x := -3.0 + i
			o.box(HIPS, [_named("crimson"), _named("turquoise"), _named("ochre"), _named("snow")][i % 4], Vector3(x, ty - 0.4, 2.7 - absf(x) * 0.12), Vector3(0.24, 1.9 + 0.3 * float(i % 2), 0.12), 0.0)


func _vest(mat: int, op: Dictionary, thick: float) -> void:
	for bone: StringName in [TORSO, HIPS]:
		_shell(bone, mat, Vector3(0, (b.tt + b.ty) * 0.5 - 0.1, 0), Vector3(b.half - 0.8, (b.tt - b.ty) * 0.5 - 0.7, 9), thick, op)
	_paint([TORSO], mat, Vector3(0, b.tt - 1.0, 0), Vector3(9, 0.2, 9), {only = mat, shade = 0.9})


## Leather tongues (or lames) that hang from a cuirass over the thighs.
func _skirt_flaps(mat: int, tip: int) -> void:
	for bone: StringName in [HIPS, SKIRT]:
		_shell(bone, mat, Vector3(0, b.ty + 0.1, 0), Vector3(9, 1.5, 9), 0.24, {pat = FigureOps.STRIPES, pf = 1.0, ps = 0.7})
		_paint([bone], tip, Vector3(0, b.ty - 1.25, 0), Vector3(9, 0.18, 9), {only = mat})


func _toga(g: int, whole: bool) -> void:
	var fold := {pat = FigureOps.PLEATS, pf = 13.0, ps = 0.5, pd = 0.1}
	var wide := 1.9 if whole else 1.3
	b.band(g, wide, 1, 0.42, fold)
	# its border, along the lower edge of the band
	var turn := Vector3(0, 0, -0.62)
	for bone: StringName in [TORSO, HIPS]:
		o.box(bone, trim(), Vector3(0.5, (b.tt + b.ty) * 0.5 + 1.2, 0) + Basis.from_euler(turn) * Vector3(0.22 - wide, 0, 0), Vector3(0.24, 9, 9), 0.0, {mode = FigureOps.PAINT, only = g, rot = turn})
	o.ell(TORSO, g, Vector3(b.half - 1.6, b.tt - 1.75, -0.1), Vector3(1.9, 1.3, 2.4), {mode = FigureOps.SHELL, thick = 0.45})
	_shell(&"upper_arm_l", g, Vector3(b.half, b.tt - 1.6, b.az), Vector3(3, 2.4, 3), 0.34, fold)
	var low := b.knee - (2.4 if whole else 0.4)
	for back: bool in [false, true]:
		b._panel(g, -3.6 if whole else 0.4, 9.0, low, b.ty + 2.4, back, 0.3, fold)
	if whole:
		b._panel(trim(), -3.6, 9.0, low, low + 0.5, false, 0.32)
		b._panel(trim(), -3.6, 9.0, low, low + 0.5, true, 0.32)


## Fur over the shoulders, one closed shape over whatever is worn there, its edge one level line all round and over the arms. (Cut
## to a measured shape it ended inside the cloak where a bust or a broad back stood further out: shreds of blue on white, 25 December.)
## Ermine has a border and its tails in two even rows.
func _fur_cape(ermine: bool) -> void:
	var tt := b.tt
	var fur := _named("ermine") if ermine else b.m(&"fur")
	var low := tt - (3.1 if ermine else 2.2)
	var op := {} if ermine else {pat = FigureOps.FUR, pf = 1.2, ps = 0.7, pd = 0.16}
	var thick := 0.36 if ermine else 0.44
	var arms: Array = [&"upper_arm_r", &"upper_arm_l"]
	_shell(TORSO, fur, Vector3(0, (low + tt + 0.4) * 0.5, 0), Vector3(12, (tt + 0.4 - low) * 0.5, 9), thick, op)
	for up: StringName in arms:
		_shell(up, fur, Vector3(0, (low + tt + 1.0) * 0.5, 0), Vector3(12, (tt + 1.0 - low) * 0.5, 9), 0.3, op)
	# open round the neck: a finger's breadth, no fur up the throat
	o.loft(TORSO, -1, 0, 2, [[tt - 0.5, 0, -0.2, b.neck() + 0.12, b.neck() + 0.08], [tt + 1.2, 0, -0.2, b.neck() + 0.3, b.neck() + 0.26]], {mode = FigureOps.CUT, only = fur})
	if not ermine:
		return
	var ink := _named("ink")
	_paint([TORSO] + arms, trim(), Vector3(0, low + 0.16, 0), Vector3(12, 0.16, 9), {only = fur})
	for row: Array in [[tt - 1.25, [-2.4, -0.8, 0.8, 2.4]], [tt - 2.2, [-3.2, -1.6, 0.0, 1.6, 3.2]]]:
		for x: float in row[1]:
			_paint([TORSO], ink, Vector3(x, row[0], 0), Vector3(0.14, 0.26, 9), {only = fur})
	for up: StringName in arms:
		var x := (s.joints[up] as Vector3).x
		for q: Array in [[tt - 1.25, 0.0], [tt - 2.2, -0.7], [tt - 2.2, 0.7]]:
			_paint([up], ink, Vector3(x + float(q[1]), q[0], 0), Vector3(0.14, 0.26, 9), {only = fur})
			_paint([up], ink, Vector3(x, q[0], float(q[1])), Vector3(9, 0.26, 0.14), {only = fur})


func _fur_edge() -> void:
	var fur := b.m(&"fur")
	var op := {pat = FigureOps.FUR, pf = 1.3, ps = 0.8, pd = 0.14}
	var hem: float = b.hems.get(b.m(&"over"), b.knee + 0.2)
	if str(s.over) == "coat":
		for side: int in [-1, 1]:
			for bone: StringName in [TORSO, HIPS, SKIRT]:
				_shell(bone, fur, Vector3(side * 1.05, (hem + b.tt) * 0.5 - 0.6, 5), Vector3(0.42, (b.tt - hem) * 0.5 - 0.4, 5), 0.32, op.merged({only = b.m(&"over")}))
	if ["coat", "wrap_coat"].has(str(s.over)):
		for bone: StringName in [SKIRT]:
			_shell(bone, fur, Vector3(0, hem + 0.4, 0), Vector3(9, 0.42, 9), 0.3, op.merged({only = b.m(&"over")}))
		for side: int in [-1, 1]:
			_shell(StringName("lower_arm" + ("_r" if side < 0 else "_l")), fur, Vector3(side * b.half, b.wrist + 0.8, b.az), Vector3(3, 0.42, 3), 0.28, op)
	o.loft(TORSO, fur, 0, 3, [[b.tt - 1.0, 0, -0.25, 3.0, 2.3], [b.tt + 0.05, 0, -0.25, b.neck() + 0.4, b.neck() + 0.36]], op.merged({mode = FigureOps.SHELL, thick = 0.36}))


func _disc(x: float, y: float, r: float, mat: int) -> void:
	o.ell(TORSO, mat, Vector3(x, y, 3.0), Vector3(r, r, 3.0), {mode = FigureOps.SHELL, thick = 0.3, shade = -0.3})
	o.ell(TORSO, mat, Vector3(x, y, 3.0), Vector3(r * 0.66, r * 0.66, 3.0), {mode = FigureOps.PAINT, only = mat, shade = 0.9})
	o.ell(TORSO, mat, Vector3(x, y, 3.0), Vector3(r * 0.4, r * 0.4, 3.0), {mode = FigureOps.PAINT, only = mat, shade = -0.5})


## Beads on a string that hangs in a bow from x = -w to w.
func _string(w: float, y: float, drop: float, n: int, mats: Array, r := 0.2) -> void:
	for i in n:
		var t := lerpf(-1.0, 1.0, float(i) / (n - 1))
		o.box(TORSO, mats[i % mats.size()], Vector3(t * w, y - drop * (1.0 - t * t), 3.4), Vector3(r, r, 3.0), 0.0, {mode = FigureOps.SHELL, thick = 0.26, shade = -0.4 if i % 2 == 0 else 0.0})


# ---------- hats ----------

## Hats that sit on the hair or stand round it and leave it whole.
const OPEN: Array[String] = ["", "circlet", "headband", "ring_crown", "diadem", "laurel", "gold_laurel", "oak_crown", "flowers", "feathers", "feather_crown", "great_feather_crown", "antlers", "antler_crown", "fringe_crown", "high_crown", "iron_crown", "great_iron_crown", "mask_up", "palla"]
## Hats that hide all hair but the beard.
const CLOSE: Array[String] = ["wimple", "veil", "keffiyeh", "bear_hood", "spangen", "mask_helm", "galea", "helm_wrap", "plume_helm", "raven_helm", "winged_cap", "hennin"]
const RIM := {"cap": 5.5, "brim": 5.6, "straw": 5.6, "fur_hat": 5.4, "helmet": 5.3, "nasal_helm": 5.3, "bonnet": 5.6, "chaperon": 5.7, "tall_hat": 5.6, "mitre": 5.5, "fur_cap": 5.4, "goggles": 5.5, "skullcap": 5.9, "turban": 5.6,
	"big_turban": 5.6, "tall_cylinder": 5.5, "flame_mitre": 5.5, "kettle": 5.4, "acorn_helm": 5.4, "felt_cone": 5.4, "khan_hat": 5.4, "boqta": 6.0, "crooked_hat": 5.6, "mushroom": 5.7, "leaf_hat": 5.7, "eagle_bonnet": 5.6}


## Draws a hat of the peoples; false when it is not one of them.
static func hat(gear: FigureGear, kind: String) -> bool:
	if not (kind in OPEN or kind in CLOSE or RIM.has(kind)) or kind in ["", "circlet", "cap", "brim", "straw", "fur_hat", "helmet", "nasal_helm"]:
		return false
	var g := FigureGarb.new(gear.b)
	g._hat(gear, kind)
	return true


func _at(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, b.tt + y, z)


## A hoop of things round the head: `f` is called with the angle (0 = the brow, going to his left) and a place.
func _round(n: int, y: float, r: float, f: Callable, from := -PI, to := PI) -> void:
	for i in n:
		var a := lerpf(from, to, (i + 0.5) / n)
		f.call(a, _at(sin(a) * r, y, cos(a) * r * 1.06 - 0.35), i)


func _feather(mat: int, tip: int, p: Vector3, d: Vector3, l: float, w := 0.42) -> void:
	var e := p + d.normalized() * l
	var m := p.lerp(e, 0.62) + Vector3(0, 0.1 * l, 0) * 0.3
	o.tube(HEAD, mat, [[p.x, p.y, p.z, 0.14], [m.x, m.y, m.z, w], [e.x, e.y, e.z, w * 0.5]], {fz = 0.45, pat = FigureOps.ROWS, pf = 1.7, ps = 0.3})
	o.ell(HEAD, tip, e, Vector3(w * 0.9, w * 1.1, w * 0.6), {})


func _hat(gr: FigureGear, kind: String) -> void:
	var g := b.m(&"hat") if b.has(&"hat") else b.m(&"tunic")
	var t := trim()
	var au := gold()
	var h := b.tt
	var iron := b.m(&"iron")
	match kind:
		"bonnet", "eagle_bonnet":
			gr._ring(t, 5.45, 5.95, 3.14)
			o.loft(HEAD, g, 0, 2, [[h + 5.9, 0.1, -0.35, 3.1, 3.3], [h + 6.5, 0.35, -0.4, 3.75, 3.85], [h + 7.2, 0.4, -0.45, 3.55, 3.6], [h + 7.75, 0.3, -0.45, 2.1, 2.2]], {pat = FigureOps.FOLDS, pf = 9.0, ps = 0.3})
			o.ell(HEAD, b.m(&"trim"), _at(0.3, 7.9, -0.45), Vector3(0.6, 0.55, 0.6), {pat = FigureOps.FUR, pf = 2.0, ps = 0.6})
			if s.get("plume", false):
				_feather(_named("bark"), _named("snow"), _at(2.7, 6.0, 0.9), Vector3(0.25, 1, -0.3), 3.6, 0.36)
			if kind == "eagle_bonnet":
				_disc_head(2.75, 5.95, 0.95, 0.55, au)
				for i in 3:
					_feather(_named("bark"), _named("snow"), _at(2.8, 6.0, 0.9 - i * 0.4), Vector3(0.15 + 0.1 * i, 1, -0.12 - 0.25 * i), 5.2 - 0.4 * i, 0.44)
		"chaperon":
			gr._dome(g, 6.0, 8.1, 2.9, {pat = FigureOps.FOLDS, pf = 6.0, ps = 0.3})
			var pts: Array = []
			for i in 13:
				var a := i * TAU / 12.0
				pts.append([sin(a) * 2.95, h + 6.05, cos(a) * 3.1 - 0.35, 0.66])
			o.tube(HEAD, g, pts, {pat = FigureOps.ROWS, pf = 1.3, ps = 0.25, shade = -0.2})
			o.ell(HEAD, g, _at(-1.7, 7.7, 0.2), Vector3(1.3, 0.8, 1.5), {pat = FigureOps.FOLDS, pf = 8.0, ps = 0.5, shade = 0.2})
			o.tube(HEAD, g, [[2.7, h + 6.3, -0.4, 0.8], [3.35, h + 4.8, -0.7, 0.75], [3.3, h + 3.2, -0.8, 0.8], [3.1, h + 2.2, -0.7, 0.5]], {fz = 0.6, shade = 0.15, pat = FigureOps.FOLDS, pf = 6.0, ps = 0.3})
		"tall_hat":
			o.loft(HEAD, g, 0, 2, [[h + 5.45, 0, -0.3, 5.0, 5.0], [h + 5.8, 0, -0.3, 4.9, 4.9], [h + 6.1, 0, -0.35, 3.3, 3.5]])
			o.loft(HEAD, g, 0, 2, [[h + 5.8, 0, -0.35, 2.95, 3.15], [h + 8.4, 0, -0.35, 2.5, 2.7], [h + 9.9, 0, -0.4, 2.2, 2.35]])
			gr._ring(t, 6.05, 6.75, 3.1)
			o.box(HEAD, b.m(&"metal"), _at(0, 6.4, 3.0), Vector3(0.55, 0.42, 0.2), 0.0, {shade = -0.4})
			o.box(HEAD, t, _at(0, 6.4, 3.12), Vector3(0.3, 0.18, 0.2), 0.0, {mode = FigureOps.PAINT})
			if s.get("plume", false):
				o.tube(HEAD, _named("snow"), [[2.6, h + 6.4, 0.3, 0.4], [3.9, h + 7.2, -1.2, 0.8], [4.2, h + 6.8, -3.2, 0.75], [3.6, h + 5.6, -4.6, 0.4]], {pat = FigureOps.FUR, pf = 1.6, ps = 0.6, pd = 0.12})
		"winged_cap":
			gr._wrap_head(g, 0.3, {}, 5.65, 2.2)
			_band_round(g, 5.5, 5.95, 0.14, -0.4)
			for sd: int in [-1, 1]:
				o.tube(HEAD, g, [[sd * 2.6, h + 5.3, 0.9, 0.5], [sd * 3.15, h + 3.9, 1.1, 0.75], [sd * 3.9, h + 3.6, 1.7, 0.5], [sd * 4.35, h + 4.4, 1.9, 0.18]], {k = 0.2, fz = 0.6})
				o.ell(HEAD, au, _at(sd * 2.95, 4.75, 1.45), Vector3(0.24, 0.3, 0.24))
		"wimple":
			gr._wrap_head(g, 0.28, {}, 5.3, -0.9)
			var nr := FigureHead.neck_r(b.fem, b.child, b.st) * float(o.physique.get("neck_k", 1.0))
			o.loft(HEAD, g, 0, 2, [[h - 0.9, 0, -0.3, nr + 0.5, nr + 0.42], [h + 0.85, 0, -0.35, nr + 0.52, nr + 0.5]], {shade = 0.2})
			o.ell(HEAD, g, _at(0, 0.8, 1.25), Vector3(1.7, 0.56, 1.2), {mode = FigureOps.PAINT, only = b.m(&"skin"), shade = 0.15})       # and up under the chin
			_drape(g, 5.75, 1.5)
		"hennin":
			gr._wrap_head(g, 0.24, {}, 6.0, 3.4)
			_band_round(t, 5.75, 6.3, 0.12)
			o.tube(HEAD, b.m(&"tunic"), [[0, h + 6.5, -0.9, 2.55], [0, h + 8.8, -2.6, 1.65], [0, h + 11.6, -4.7, 0.5]], {pat = FigureOps.DIAMOND, pf = 0.8, mat2 = t})
			o.hang(&"hair_back", HEAD, _at(0, 11.0, -4.6), _at(0, 1.5, -5.4), Vector3(0, 0, -1), 24.0)
			o.sway(HEAD, &"hair_back", _named("snow"), 1, h + 10.0, h + 3.0, 1.0)
			o.loft(HEAD, _named("snow"), 0, 3, [[h + 1.4, 0, -5.0, 1.9, 0.24], [h + 6.0, 0, -5.0, 1.5, 0.24], [h + 11.5, 0, -4.8, 0.35, 0.3]], {pat = FigureOps.FOLDS, pf = 16.0, ps = 0.5, pd = 0.08})
		"mitre", "flame_mitre":
			var cm := g if kind == "mitre" else _named("ember")
			o.loft(HEAD, cm, 0, 3, [[h + 5.35, 0, -0.35, 3.1, 3.25], [h + 7.4, 0, -0.35, 3.15, 2.6], [h + 9.4, 0, -0.35, 1.7, 1.8], [h + 10.9, 0, -0.35, 0.25, 1.0]])
			o.box(HEAD, cm, _at(0, 10.6, -0.35), Vector3(3, 1.6, 0.34), 0.0, {mode = FigureOps.CUT, shade = 1.0})
			gr._ring(au, 5.3, 6.0, 3.2)
			o.box(HEAD, au, _at(0, 8.2, 3.0), Vector3(0.3, 2.8, 3.0), 0.0, {mode = FigureOps.PAINT, only = cm})
			if kind == "mitre":
				o.box(HEAD, au, _at(0, 8.0, 3.0), Vector3(1.0, 0.28, 3.0), 0.0, {mode = FigureOps.PAINT, only = cm})
				for sd: int in [-1, 1]:
					o.box(HEAD, cm, _at(sd * 0.9, 3.0, -3.4), Vector3(0.45, 2.6, 0.13), 0.0)
			else:
				for i in 5:
					var x := -1.6 + i * 0.8
					o.cone(HEAD, _named("ochre"), _at(x, 7.0, 2.4 - absf(x) * 0.3), 0.36, _at(x * 0.8, 9.2 - absf(x) * 0.7, 2.0 - absf(x) * 0.3), 0.1)
		"high_crown", "ring_crown", "iron_crown", "great_iron_crown", "diadem", "headband", "fringe_crown", "antlers", "antler_crown", "feathers", "feather_crown", "great_feather_crown", "mask_up", "flowers", "laurel", "gold_laurel", "oak_crown":
			_crown(gr, kind, t, au)
		"fur_cap":
			gr._dome(b.m(&"over") if b.has(&"over") and str(s.over) != "" else g, 6.0, 8.3, 2.95)
			o.loft(HEAD, b.m(&"fur"), 0, 2, [[h + 5.25, 0, -0.35, 3.3, 3.5], [h + 5.9, 0, -0.35, 3.6, 3.8], [h + 6.6, 0, -0.35, 3.3, 3.5]], {pat = FigureOps.FUR, pf = 1.2, ps = 0.8, pd = 0.24})
		"skullcap", "goggles":
			gr._dome(b.m(&"leather") if kind == "goggles" else g, 5.9, 7.95, 2.95)
			gr._ring(t, 5.75, 6.25, 3.05, {shade = -0.2})
			if kind == "goggles":
				o.box(HEAD, b.m(&"leather"), _at(0, 5.9, 0), Vector3(6, 0.34, 6), 0.0, {mode = FigureOps.SHELL, thick = 0.3, shade = 0.7})
				for sd: int in [-1, 1]:
					o.loft(HEAD, b.m(&"metal"), 1, 2, [[2.4, sd * 1.05, h + 6.0, 0.85, 0.8], [3.3, sd * 1.05, h + 6.05, 0.75, 0.7]], {shade = -0.3})
					o.ell(HEAD, _ramp(&"g_lens", ["#bfe8e0", "#6fa8a4", "#3a6a68"], VoxelPalette.Surface.GLASS), _at(sd * 1.05, 6.05, 3.2), Vector3(0.52, 0.5, 0.2))
		"turban", "big_turban":
			_turban(g, 3.1 if kind == "turban" else 3.55, 5 if kind == "turban" else 6, 0.52 if kind == "turban" else 0.66)
			if kind == "big_turban" or has("jewel_turban"):
				o.ell(HEAD, _ramp(&"gem", [Color("#e05a5a"), Color("#a02838"), Color("#6a1624")], VoxelPalette.Surface.GLASS), _at(0, 6.7, 3.75), Vector3(0.42, 0.5, 0.35))
				o.ell(HEAD, au, _at(0, 6.7, 3.55), Vector3(0.66, 0.74, 0.35))
				_feather(_named("snow"), _named("teal"), _at(0, 7.2, 3.5), Vector3(0, 1, -0.15), 3.6, 0.5)
		"tall_cylinder":
			o.loft(HEAD, g, 0, 2, [[h + 5.4, 0, -0.35, 3.05, 3.25], [h + 8.6, 0, -0.35, 2.95, 3.1], [h + 10.4, 0, -0.35, 3.2, 3.35], [h + 10.8, 0, -0.35, 2.4, 2.5]])
			gr._ring(t, 5.35, 6.3, 3.18)
			o.box(HEAD, t, _at(0, 9.9, 0), Vector3(6, 0.24, 6), 0.0, {mode = FigureOps.PAINT, only = g})
			_drape(g, 5.8, 0.6)
		"veil", "keffiyeh", "palla":
			var chk := {pat = FigureOps.CHECK, pf = 1.5, ps = 0.35} if kind == "keffiyeh" else {pat = FigureOps.FOLDS, pf = 6.0, ps = 0.3}
			var cm := g if kind != "palla" else b.m(&"over")
			if kind != "palla":
				gr._wrap_head(cm, 0.34, chk, 5.75, 1.2)
				_band_round(cm, 5.6, 6.1, 0.12, -0.35)
				if kind == "keffiyeh":
					for i in 2:
						_band_round(_named("ink"), 6.0 + i * 0.55, 6.35 + i * 0.55, 0.3)
				else:
					_band_round(t, 5.95, 6.25, 0.13)
			else:
				o.box(HEAD, cm, _at(0, 6.6, -3.0), Vector3(6, 3.8, 3.4), 0.0, {mode = FigureOps.SHELL, thick = 0.34})
			_drape(cm, 5.8, -0.6)
		"spangen", "raven_helm":
			gr._coif()
			gr._under_helm(b.m(&"mail"), 5.3)
			gr._dome(iron, 5.25, 9.2, 3.15)
			gr._ring(au, 5.15, 5.85, 3.28)
			for a: float in [0.0, PI * 0.5]:
				o.box(HEAD, au, _at(0, 7.4, -0.35), Vector3(0.32, 2.1, 4.2), 0.0, {mode = FigureOps.SHELL, thick = 0.2, rot = Vector3(0, a, 0)})
			o.box(HEAD, iron, _at(0, 4.3, 3.15), Vector3(0.36, 1.2, 0.22), 0.1, {shade = -0.4})
			for sd: int in [-1, 1]:
				o.tube(HEAD, iron, [[sd * 0.4, h + 4.95, 3.3, 0.2], [sd * 1.35, h + 4.95, 3.2, 0.2], [sd * 2.3, h + 4.4, 2.5, 0.2]], {shade = -0.2})
				if kind == "raven_helm":
					for i in 4:
						_feather(_named("ink"), _named("slate"), _at(sd * 3.15, 6.0 - i * 0.12, 0.6 - i * 0.55), Vector3(sd * (0.35 + 0.1 * i), 1.0, -0.35 - 0.32 * i), 4.6 - 0.5 * i, 0.5)
		"kettle":
			gr._kettle(iron)
		"mask_helm":
			gr._coif()
			gr._under_helm(b.m(&"mail"), 5.4)
			o.loft(HEAD, iron, 0, 8, [[h + 5.2, 0, -0.35, 3.3, 3.45], [h + 7.0, 0, -0.4, 2.9, 3.05], [h + 8.5, 0, -0.45, 1.5, 1.6]])
			gr._ring(au, 5.1, 5.8, 3.42)
			o.box(HEAD, au, _at(0, 7.2, -0.35), Vector3(0.45, 2.0, 4.4), 0.0, {mode = FigureOps.SHELL, thick = 0.26})
			for sd: int in [-1, 1]:
				o.box(HEAD, iron, _at(sd * 2.55, 3.4, 1.3), Vector3(0.24, 1.9, 1.2), 0.0, {shade = 0.1, rot = Vector3(0, sd * -0.5, 0)})
			o.box(HEAD, iron, _at(0, 4.2, 3.2), Vector3(0.42, 1.2, 0.24), 0.1, {shade = -0.4})
		"acorn_helm":
			var wd := _ramp(&"g_acorn", ["#a8783e", "#865a2a", "#62401c", "#432a12"], VoxelPalette.Surface.WOOD)
			gr._dome(wd, 5.3, 9.0, 3.2, {pat = FigureOps.SCALES, pf = 1.1, ps = 0.7, pd = 0.06})
			gr._ring(wd, 5.2, 5.9, 3.45, {shade = 0.4, pat = FigureOps.SCALES, pf = 1.1, ps = 0.5})
			o.tube(HEAD, wd, [[0, h + 8.7, -0.4, 0.36], [0.3, h + 9.9, -0.6, 0.24]], {shade = 0.8})
			_feather(_named("leaf"), _named("leaf"), _at(2.6, 6.2, 0.4), Vector3(0.5, 1, -0.3), 2.6, 0.6)
		"galea":
			var br := b.m(&"latten") if s.role_ruler else b.m(&"iron")
			gr._under_helm(hd_hair(gr), 5.4)
			gr._dome(br, 5.3, 8.5, 3.15)
			gr._ring(au, 5.2, 5.75, 3.3)
			o.loft(HEAD, br, 0, 2, [[h + 3.4, 0, -1.6, 3.3, 2.9], [h + 3.8, 0, -1.4, 3.0, 2.5], [h + 5.5, 0, -0.5, 3.1, 3.2]], {shade = 0.1})
			o.box(HEAD, br, _at(0, 3.9, 3.6), Vector3(6, 1.7, 3.4), 0.0, {mode = FigureOps.CUT, only = br})
			for sd: int in [-1, 1]:
				o.box(HEAD, br, _at(sd * 2.6, 3.3, 1.2), Vector3(0.2, 1.8, 0.85), 0.0, {shade = -0.2, rot = Vector3(0, sd * -0.4, 0)})
			o.loft(HEAD, _named("crimson"), 2, 2, [[-0.42, -0.4, h + 8.6, 3.6, 1.7], [0.42, -0.4, h + 8.6, 3.6, 1.7]], {pat = FigureOps.STRIPES, pf = 1.6, ps = 0.4})
			o.box(HEAD, _named("crimson"), _at(0, 6.4, -0.4), Vector3(1, 1.6, 2.6), 0.0, {mode = FigureOps.CUT, only = _named("crimson")})
		"helm_wrap", "plume_helm":
			gr._coif()
			gr._under_helm(b.m(&"mail"), 5.4)
			o.loft(HEAD, iron, 0, 2, [[h + 5.3, 0, -0.35, 3.1, 3.3], [h + 7.0, 0, -0.38, 2.7, 2.85], [h + 8.6, 0, -0.42, 1.2, 1.3], [h + 10.2, 0, -0.45, 0.24, 0.24]], {pat = FigureOps.STRIPES, pf = 0.9, ps = 0.4})
			if kind == "helm_wrap":
				_turban(g, 3.25, 2, 0.56)
			else:
				o.loft(HEAD, b.m(&"fur"), 0, 2, [[h + 5.2, 0, -0.35, 3.35, 3.55], [h + 5.9, 0, -0.35, 3.5, 3.7], [h + 6.4, 0, -0.35, 3.2, 3.4]], {pat = FigureOps.FUR, pf = 1.2, ps = 0.8, pd = 0.2})
				o.tube(HEAD, _named("crimson"), [[0, h + 10.0, -0.45, 0.4], [0, h + 11.2, -1.2, 0.75], [0, h + 10.6, -2.8, 0.7], [0, h + 8.6, -3.7, 0.4]], {pat = FigureOps.FUR, pf = 2.0, ps = 0.6, pd = 0.1})
		"felt_cone", "khan_hat":
			var big := 1.0 if kind == "khan_hat" else 0.0
			var cm := b.m(&"over")
			o.loft(HEAD, cm, 0, 2, [[h + 5.8, 0, -0.35, 3.0, 3.2], [h + 7.4, 0, -0.38, 2.5, 2.6], [h + 9.2 + big, 0, -0.42, 1.0, 1.0], [h + 10.6 + big * 1.6, 0, -0.45, 0.3, 0.3]], {pat = FigureOps.STRIPES, pf = 0.6, ps = 0.3, mat2 = t})
			o.ell(HEAD, au if big > 0.0 else t, _at(0, 10.9 + big * 1.6, -0.45), Vector3(0.45, 0.5, 0.45) * (1.0 + big * 0.3))
			o.loft(HEAD, b.m(&"fur"), 0, 2, [[h + 5.2, 0, -0.35, 3.35, 3.55], [h + 6.1 + big * 0.3, 0, -0.35, 3.75 + big * 0.3, 3.95 + big * 0.3], [h + 7.0 + big * 0.5, 0, -0.35, 3.4, 3.6]], {pat = FigureOps.FUR, pf = 1.2, ps = 0.8, pd = 0.24})
			for sd: int in [-1, 1]:
				o.tube(HEAD, _named("crimson"), [[sd * 0.5, h + 5.6, -3.6, 0.28], [sd * 0.8, h + 3.0, -3.9, 0.3], [sd * 0.9, h + 0.8, -3.7, 0.22]], {fz = 0.5})
		"boqta":
			gr._dome(g, 6.0, 7.9, 2.9)
			gr._ring(au, 5.8, 6.3, 3.0)
			o.loft(HEAD, b.m(&"over"), 0, 3, [[h + 7.4, 0, -0.7, 1.2, 1.2], [h + 10.6, 0, -1.1, 1.15, 1.15], [h + 12.4, 0, -1.3, 1.9, 1.9], [h + 12.8, 0, -1.3, 1.8, 1.8]], {pat = FigureOps.DIAMOND, pf = 0.8, mat2 = t})
			o.box(HEAD, au, _at(0, 12.3, -1.3), Vector3(3, 0.24, 3), 0.0, {mode = FigureOps.PAINT})
			_feather(_named("snow"), _named("crimson"), _at(0, 12.7, -1.3), Vector3(0, 1, -0.2), 2.0, 0.4)
			_drape(g, 6.2, 0.2)
			for sd: int in [-1, 1]:
				for i in 4:
					o.ell(HEAD, [au, _named("crimson"), _named("turquoise")][i % 3], _at(sd * 2.95, 5.0 - i * 0.75, 0.9), Vector3(0.24, 0.32, 0.24))
		"crooked_hat":
			o.loft(HEAD, g, 0, 2, [[h + 5.4, 0, -0.3, 5.0, 4.8], [h + 5.75, 0, -0.3, 4.7, 4.5], [h + 6.3, 0, -0.35, 3.2, 3.4]], {pat = FigureOps.FOLDS, pf = 4.0, ps = 0.6, pd = 0.24})
			o.tube(HEAD, g, [[0, h + 6.4, -0.35, 2.75], [-0.25, h + 7.9, -0.7, 2.05], [0.35, h + 9.1, -1.3, 1.45], [1.6, h + 9.9, -2.0, 0.95], [2.9, h + 9.5, -2.7, 0.6], [3.7, h + 8.4, -3.0, 0.3]], {k = 0.3, pat = FigureOps.FOLDS, pf = 2.6, ps = 0.6, pd = 0.16})
			gr._ring(t, 6.05, 6.75, 3.1, {mode = FigureOps.SHELL, thick = 0.2})
			o.box(HEAD, _named("ochre"), _at(-1.2, 8.0, 1.2), Vector3(0.6, 0.6, 1.2), 0.0, {mode = FigureOps.PAINT, only = g, rot = Vector3(0, 0, 0.3)})
			_feather(_named("leaf"), _named("ochre"), _at(-2.7, 6.4, 0.9), Vector3(-0.35, 1, -0.4), 2.4, 0.42)
		"mushroom":
			# a felt cap of that shape: pressed, sat on, darker at the edge, a few pale flecks of wool in it
			o.loft(HEAD, g, 0, 2, [[h + 5.3, 0, -0.3, 4.3, 4.3], [h + 5.75, 0.05, -0.35, 4.75, 4.65], [h + 6.7, 0.15, -0.45, 4.3, 4.2], [h + 7.6, 0.25, -0.55, 3.35, 3.25], [h + 8.3, 0.35, -0.65, 2.1, 2.0], [h + 8.7, 0.4, -0.7, 0.6, 0.6]], {pat = FigureOps.FOLDS, pf = 4.0, ps = 0.55, pd = 0.2})
			o.ell(HEAD, g, _at(2.1, 8.5, 1.2), Vector3(1.2, 0.8, 1.1), {mode = FigureOps.CUT, only = g})
			o.box(HEAD, g, _at(0, 3.5, 0), Vector3(9, 2.0, 9), 0.0, {mode = FigureOps.CUT, only = g})
			o.loft(HEAD, _named("bark"), 0, 2, [[h + 5.4, 0, -0.3, 3.2, 3.4], [h + 5.8, 0, -0.3, 3.9, 3.9]], {pat = FigureOps.STRIPES, pf = 1.4, ps = 0.4})
			for p: Array in [[-2.7, 6.9, 2.4, 0.5], [1.0, 6.6, 3.9, 0.38], [3.3, 6.8, 0.6, 0.45], [-3.6, 6.4, -1.2, 0.36], [-0.6, 7.9, -2.6, 0.45]]:
				o.ell(HEAD, _named("sand"), _at(p[0], p[1], p[2]), Vector3.ONE * float(p[3]) * 1.5, {mode = FigureOps.PAINT, only = g, shade = -0.25})
		"leaf_hat":
			var lf := _named("leaf")
			o.loft(HEAD, lf, 0, 2, [[h + 5.2, 0, -0.3, 5.5, 5.5], [h + 5.5, 0, -0.3, 5.2, 5.2], [h + 6.8, 0, -0.35, 3.0, 3.0], [h + 8.9, 0, -0.4, 0.5, 0.5]], {pat = FigureOps.STRIPES, pf = 0.7, ps = 0.5, mat2 = _named("forest")})
			o.tube(HEAD, _named("bark"), [[0, h + 8.6, -0.4, 0.26], [0.4, h + 9.7, -0.7, 0.18]])
		"bear_hood":
			var fur := b.m(&"fur")
			gr._wrap_head(fur, 0.6, {pat = FigureOps.FUR, pf = 1.2, ps = 0.8, pd = 0.12}, 5.9, 0.4)
			o.ell(HEAD, fur, _at(0, 7.4, 1.2), Vector3(2.4, 1.7, 2.6), {k = 0.6, pat = FigureOps.FUR, pf = 1.2, ps = 0.7, pd = 0.1})
			o.ell(HEAD, fur, _at(0, 6.9, 3.6), Vector3(1.1, 0.85, 1.3), {k = 0.4, shade = -0.3})
			o.ell(HEAD, _named("ink"), _at(0, 7.3, 4.8), Vector3(0.45, 0.34, 0.3))
			for sd: int in [-1, 1]:
				o.ell(HEAD, fur, _at(sd * 1.9, 9.0, 0.4), Vector3(0.75, 0.8, 0.4), {shade = 0.2})
				o.ell(HEAD, _named("ink"), _at(sd * 0.95, 7.9, 3.0), Vector3(0.26, 0.22, 0.3))
				o.cone(HEAD, _named("ivory"), _at(sd * 0.6, 6.4, 4.2), 0.2, _at(sd * 0.6, 5.7, 4.3), 0.06)
			_drape(fur, 5.8, -1.0)


## A band laid round the head on whatever it finds there, level.
func _band_round(mat: int, y0: float, y1: float, thick: float, shade := 0.0) -> void:
	o.box(HEAD, mat, _at(0, (y0 + y1) * 0.5, 0), Vector3(7, (y1 - y0) * 0.5, 7), 0.0, {mode = FigureOps.SHELL, thick = thick, shade = shade})


func hd_hair(gr: FigureGear) -> int:
	return gr.hd.hair


func _disc_head(x: float, y: float, z: float, r: float, mat: int) -> void:
	o.ell(HEAD, mat, _at(x, y, z), Vector3(r * 0.7, r, r), {shade = -0.3})


func _turban(g: int, r0: float, n: int, fat: float) -> void:
	for i in n:
		var tilt := 0.22 if i % 2 == 0 else -0.2
		var y := 5.85 + i * fat
		var r := r0 - i * i * 0.1
		var pts: Array = []
		for k in 13:
			var a := k * TAU / 12.0
			pts.append([sin(a) * r, b.tt + y + sin(a) * tilt * r * 0.5, cos(a) * r * 1.06 - 0.35, fat])
		o.tube(HEAD, g, pts, {shade = 0.25 if i % 2 == 0 else -0.2})
	o.loft(HEAD, g, 0, 2, [[b.tt + 5.9, 0, -0.35, r0 - 0.3, r0 - 0.1], [b.tt + 5.9 + n * fat, 0, -0.4, r0 - 0.9, r0 - 0.7], [b.tt + 6.5 + n * fat, 0, -0.42, 1.0, 1.0]])


## Cloth that falls from the crown behind the ears to the shoulders, and moves.
func _drape(mat: int, top: float, low: float) -> void:
	var h := b.tt
	o.loft(HEAD, mat, 0, 3, [[h + low, 0, -2.7, 3.0, 0.95], [h + 2.4, 0, -2.6, 3.25, 1.0], [h + top, 0, -1.9, 3.1, 1.5]], {pat = FigureOps.FOLDS, pf = 14.0, ps = 0.45, pd = 0.12})
	o.hang(&"hair_back", HEAD, _at(0, 3.0, -2.6), _at(0, low - 0.4, -3.0), Vector3(0, 0, -1), 24.0)
	o.sway(HEAD, &"hair_back", mat, 1, h + 2.0, h + low, 0.8, Vector3(-99, -99, -99), Vector3(99, 99, -1.2))


func _crown(gr: FigureGear, kind: String, t: int, au: int) -> void:
	var h := b.tt
	var gem := _ramp(&"gem", [Color("#e05a5a"), Color("#a02838"), Color("#6a1624")], VoxelPalette.Surface.GLASS)
	var iron := b.m(&"iron")
	var band := func(mat: int, y0: float, y1: float, thick := 0.4) -> void:
		o.box(HEAD, mat, _at(0, (y0 + y1) * 0.5, 0), Vector3(7, (y1 - y0) * 0.5, 7), 0.0, {mode = FigureOps.SHELL, thick = thick, shade = -0.2})
	match kind:
		"high_crown":
			gr._dome(_named("crimson"), 6.4, 8.6, 2.75)
			band.call(au, 5.6, 6.5, 0.46)
			o.loft(HEAD, _named("ermine"), 0, 2, [[h + 5.3, 0, -0.35, 3.3, 3.5], [h + 5.75, 0, -0.35, 3.35, 3.55]], {pat = FigureOps.DOTS, pf = 0.7, mat2 = _named("ink")})
			_round(8, 6.9, 3.2, func(a: float, p: Vector3, i: int) -> void:
				o.box(HEAD, au, p + Vector3(0, 0.4, 0), Vector3(0.42, 0.95, 0.18), 0.05, {shade = -0.5, rot = Vector3(0, a, 0)})
				o.ell(HEAD, au if i % 2 == 0 else gem, p + Vector3(0, 1.6, 0), Vector3(0.34, 0.4, 0.34), {shade = -0.7}))
			o.ell(HEAD, gem, _at(0, 6.05, 3.25), Vector3(0.45, 0.45, 0.3))
		"ring_crown":
			band.call(au, 5.55, 6.05)
			_round(5, 6.5, 3.15, func(a: float, p: Vector3, _i: int) -> void:
				o.cone(HEAD, au, p, 0.36, p + Vector3(0, 0.9, 0), 0.1, {shade = -0.5}), -1.3, 1.3)
			o.ell(HEAD, _ramp(&"gem2", [Color("#6ab0d8"), Color("#2f6a9a"), Color("#1c4060")], VoxelPalette.Surface.GLASS), _at(0, 5.8, 3.3), Vector3(0.36, 0.36, 0.3))
		"iron_crown", "great_iron_crown":
			var big := kind == "great_iron_crown"
			band.call(iron, 5.5, 6.7, 0.5)
			band.call(au, 5.45, 5.75, 0.56)
			_round(8, 7.0, 3.3, func(a: float, p: Vector3, i: int) -> void:
				var tall := (1.5 if i % 2 == 0 else 0.7) if big else 0.55
				o.box(HEAD, iron, p + Vector3(0, tall * 0.5, 0), Vector3(0.62, 0.5 + tall * 0.5, 0.24), 0.0, {rot = Vector3(0, a, 0)})
				o.box(HEAD, au, p + Vector3(0, tall + 0.1, 0), Vector3(0.62, 0.16, 0.3), 0.0, {rot = Vector3(0, a, 0)}))
			o.box(HEAD, gem, _at(0, 6.2, 3.45), Vector3(0.42, 0.42, 0.25), 0.0, {rot = Vector3(0, 0, PI * 0.25)})
		"diadem":
			band.call(au, 5.6, 5.95, 0.36)
			o.cone(HEAD, au, _at(0, 5.9, 3.0), 0.7, _at(0, 6.9, 2.8), 0.16, {fz = 0.4})
			o.ell(HEAD, gem, _at(0, 6.0, 3.3), Vector3(0.26, 0.3, 0.2))
		"headband", "feathers", "feather_crown", "great_feather_crown", "fringe_crown", "antlers", "antler_crown":
			band.call(t if kind != "antler_crown" else au, 5.4, 5.9, 0.36)
			if kind in ["headband", "feathers", "feather_crown", "great_feather_crown", "fringe_crown"]:
				o.box(HEAD, _named("crimson"), _at(0, 5.65, 0), Vector3(7, 0.1, 7), 0.0, {mode = FigureOps.PAINT, only = t})
			var hues := [_named("turquoise"), _named("crimson"), _named("saffron") if (doc().ramps as Dictionary).has("saffron") else _named("ochre"), _named("leaf")]
			if kind == "feathers":
				for i in 3:
					_feather(hues[(i + int(s.cut)) % 4], _named("snow"), _at(-1.1 + i * 0.5, 5.8, -3.2), Vector3(-0.3 + 0.3 * i, 1, -0.25), 3.6 + 0.4 * float(i % 2), 0.4)
			elif kind != "headband" and kind != "antlers" and kind != "antler_crown":
				var big := kind == "great_feather_crown"
				var count := 13 if big else (9 if kind == "feather_crown" else 7)
				for ring in (2 if big else 1):
					_round(count, 5.9, 2.9 + ring * 0.35, func(a: float, p: Vector3, i: int) -> void:
						var l := (5.8 - absf(a) * 1.0 if big else 3.9 - absf(a) * 0.6) - ring * 2.4
						_feather(hues[(i + ring) % 4], au if ring == 0 and big else _named("snow"), p, Vector3(sin(a) * 0.6, 1.0, cos(a) * 0.12 - 0.3), l, 0.52), -1.75, 1.75)
			if kind == "fringe_crown":
				for i in 11:
					var x := -2.3 + i * 0.46
					var z := sqrt(maxf(0.3, 1.0 - pow(x / 3.1, 2.0))) * 3.15
					o.cone(HEAD, _named("ink") if i % 2 == 0 else _named("crimson"), _at(x, 5.5, z + 0.1), 0.15, _at(x, 4.75, z + 0.16), 0.12)
			if kind in ["antlers", "antler_crown"]:
				var hn := _ramp(&"g_antler", ["#cbb48a", "#a68e64", "#7a6644", "#54452c"], VoxelPalette.Surface.STONE)
				for sd: int in [-1, 1]:
					o.tube(HEAD, hn, [[sd * 1.7, h + 6.6, -0.2, 0.36], [sd * 2.9, h + 8.4, -0.8, 0.32], [sd * 3.6, h + 10.4, -0.5, 0.26], [sd * 3.2, h + 12.0, 0.2, 0.12]])
					o.tube(HEAD, hn, [[sd * 2.6, h + 7.9, -0.6, 0.26], [sd * 2.5, h + 8.9, 0.8, 0.14]])
					o.tube(HEAD, hn, [[sd * 3.4, h + 9.8, -0.6, 0.24], [sd * 4.7, h + 11.2, -0.6, 0.12]])
			if kind == "antler_crown":
				_flowers(7, 6.1)
		"flowers":
			_flowers(10, 5.8)
		"laurel", "gold_laurel", "oak_crown":
			var lf := au if kind == "gold_laurel" else (_named("leaf") if kind == "laurel" else _named("mossy"))
			for sd: int in [-1, 1]:
				for i in 8:
					var a := sd * (0.2 + i * 0.32)
					o.ell(HEAD, lf, _at(sin(a) * 3.1, 5.75 + 0.3 * float(i % 2), cos(a) * 3.25 - 0.35), Vector3(0.22, 0.42, 0.62) * (1.0 if kind != "oak_crown" else 1.25), {shade = 0.35 * float(i % 2) - 0.2, rot = Vector3(0.35, a + PI * 0.5, 0)})
		"mask_up":
			var wd := _ramp(&"g_mask", ["#a8743e", "#855628", "#5f3c1a", "#3f2710"], VoxelPalette.Surface.WOOD)
			band.call(t, 5.6, 5.95, 0.34)
			var turn := Vector3(-0.75, 0, 0)
			o.ell(HEAD, wd, _at(0, 7.3, 2.0), Vector3(2.0, 2.3, 0.6), {rot = turn})
			for sd: int in [-1, 1]:
				o.ell(HEAD, _named("ink"), _at(sd * 0.8, 7.9, 2.2), Vector3(0.4, 0.3, 1.0), {mode = FigureOps.PAINT, only = wd, rot = turn})
				o.ell(HEAD, _named("snow"), _at(sd * 1.35, 7.1, 2.5), Vector3(0.28, 0.6, 1.0), {mode = FigureOps.PAINT, only = wd, rot = turn})
			o.box(HEAD, _named("crimson"), _at(0, 6.5, 3.2), Vector3(0.9, 0.24, 1.0), 0.0, {mode = FigureOps.PAINT, only = wd})
			for i in 5:
				_feather([_named("turquoise"), _named("crimson"), _named("ochre")][i % 3], _named("snow"), _at(-1.2 + i * 0.6, 8.6, 0.6), Vector3(-0.5 + i * 0.25, 1, -0.4), 2.6, 0.4)


func _flowers(n: int, y: float) -> void:
	var hues := [_named("rose"), _named("snow"), _named("ochre"), _named("heather")]
	_round(n, y, 3.15, func(a: float, p: Vector3, i: int) -> void:
		o.ell(HEAD, _named("leaf"), p + Vector3(0, -0.2, 0), Vector3(0.6, 0.3, 0.6), {shade = 0.3, rot = Vector3(0, a, 0)})
		o.ell(HEAD, hues[(i + int(s.cut)) % 4], p + Vector3(0, 0.12, 0), Vector3(0.44, 0.42, 0.44), {pat = FigureOps.FUR, pf = 2.0, ps = 0.5})
		o.ell(HEAD, _named("ochre"), p * Vector3(1.0, 1.0, 1.0) + Vector3(sin(a) * 0.38, 0.14, cos(a) * 0.38), Vector3(0.16, 0.16, 0.16)))
