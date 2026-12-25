class_name ValleyLordWorks
extends Node
## W lord play (docs/cloud/w/reach/travel.md, item 4): a realm decree has results you can walk past in the town.
## The decree is the Chronicle's (DirectiveDesk at the war-council map table, or the realm's own court): this node
## reads, for the town the valley stands in, its realm's directive in force (`get_realm_policy` -> `directive`), its
## tax rate and host, and the town's walls (`get_settlements`), and shows them:
##   taxes    raise_taxes / lower_taxes in force: the crier's notice post in the market (its card: the decree, the
##            tax, the stall prices now and before), every stall price up (or down) by tax.raise_price_bp
##            (ValleySurfaces market multipliers, re-applied after the daily price sync, restored when it ends), and
##            the market grumbling (or cheering) as the player walks by.
##   levy     muster in force: the levy stands in a line on the green (bodies through ValleyCombatEncounters, on the
##            player's side, idle), with a card naming the realm's host and the days left.
##   works    build_wall aimed at this town: a scaffold and a half-built course at the town's edge; once the
##            Chronicle's walls stand (walls >= works.show_rampart_walls_min) the finished stretch of wall.
## Everything here is derived from the Chronicle (saved with it): nothing of its own to save. The price surcharge is
## re-derived after a load. Per player slot: the cards speak to the host's local slot; what stands is the town's.
## No singletons, no RNG (grumbles take turns), words from data/progression/lord_works_live.json.

const NODE_NAME := "ValleyLordWorks"
const DATA_PATH := "progression/lord_works_live.json"
const TICK_S := 0.5
const REACH_M := 3.2
## The court's places (ValleyCourt opens their cards).
const COURT_MODELS: Array[String] = ["court_bench", "stocks"]

static var _cfg: Dictionary = {}

var host: Node = null
var state: Dictionary = {}           # {sid, town, realm, realm_name, kind, days, target, tax, troops, walls}
var applied_bp := 0                  # the stall surcharge in force (bp)
var _base_mult: Dictionary = {}      # good -> the multiplier before the surcharge
var _applied_mult: Dictionary = {}   # good -> the multiplier written
var levy_ids: Array[String] = []
var grumbles := 0
var last_grumble := ""
var _grumble_t := 0.0
var _accum := 0.0
var _card: InteractionCardPresenter = null
var last_card: Dictionary = {}


static func live_cfg() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _cfg.is_empty():
		var raw: Variant = DataRoot.load_json(DATA_PATH)
		_cfg = (raw as Dictionary) if raw is Dictionary else {"words": {}}
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd live_cfg:46")
	return _cfg


static func cfg(section: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return live_cfg().get(section, {}) as Dictionary


static func word(key: String, args: Dictionary = {}) -> String:
	var zzt := Time.get_ticks_usec()
	var w: Variant = (live_cfg().get("words", {}) as Dictionary).get(key, key)
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd word:55")
	return VoiceWords.fill(String(w), args) if not (w is Array) else ""


static func find(p_host: Node) -> ValleyLordWorks:
	var zzt := Time.get_ticks_usec()
	var n := p_host.get_node_or_null(NODE_NAME) if p_host != null else null
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd find:60")
	return n as ValleyLordWorks


static func of(p_host: Node) -> ValleyLordWorks:
	var zzt := Time.get_ticks_usec()
	var n := find(p_host)
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd of:65")
	if n != null:
		return n
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd of:67")
	var lw := ValleyLordWorks.new()
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd of:68")
	lw.name = NODE_NAME
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd of:69")
	lw.host = p_host
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd of:70")
	p_host.add_child(lw)
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd of:71")
	return lw


func _exit_tree() -> void:
	var zzt := Time.get_ticks_usec()
	_clear_levy()
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd _exit_tree:76")
	if _card != null and is_instance_valid(_card):
		_card.dismiss()


func _session() -> ValleySession:
	var zzt := Time.get_ticks_usec()
	var s: Variant = host.get(&"session") if host != null and is_instance_valid(host) else null
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd _session:82")
	return s as ValleySession if s is ValleySession else null


func _world() -> ValleyWorld:
	var zzt := Time.get_ticks_usec()
	var w: Variant = host.get(&"world") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd _world:87")
	return w as ValleyWorld if w is ValleyWorld and is_instance_valid(w) else null


func _enc() -> ValleyCombatEncounters:
	var zzt := Time.get_ticks_usec()
	var e: Variant = host.get(&"combat_encounters") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd _enc:92")
	return e as ValleyCombatEncounters if e is ValleyCombatEncounters and is_instance_valid(e) else null


func local_slot() -> int:
	var zzt := Time.get_ticks_usec()
	return int(host.get(&"local_slot")) if host != null else 0


func _process(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_accum += dt
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd _process:101")
	_grumble_t += dt
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd _process:102")
	if _accum < TICK_S:
		return
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd _process:104")
	_accum = 0.0
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd _process:105")
	if host == null or not bool(host.get(&"_ready_done")):
		return
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd _process:107")
	refresh()
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd _process:108")
	_tick_grumble()


# ------------------------------------------------------------------ the town's state from the Chronicle

func read_state() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd read_state:115")
	if s == null or s.chronicle == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd read_state:117")
	var sid := s.active_settlement_id
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd read_state:118")
	var rec: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd read_state:119")
	for st: Variant in s.chronicle.call(&"get_settlements"):
		if st is Dictionary and int((st as Dictionary).get("id", 0)) == sid:
			rec = st
			break
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd read_state:123")
	if rec.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd read_state:125")
	var fid := int(rec.get("owner", 0))
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd read_state:126")
	var pol: Dictionary = s.chronicle.call(&"get_realm_policy", fid) if fid != 0 else {}
	# Several decrees may hold at once (one of each kind): every one is shown; the tax decree (else the first) is the
	# one the crier's notice speaks of. A wall decree counts here when it is aimed at this town.
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd read_state:129")
	var all: Array = pol.get("directives", []) if pol.get("directives") is Array else ([pol["directive"]] if pol.get("directive") is Dictionary else [])
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd read_state:130")
	var kinds: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd read_state:131")
	var dir: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd read_state:132")
	var wall: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd read_state:133")
	for d_v: Variant in all:
		var d: Dictionary = d_v
		var k := String(d.get("kind_token", ""))
		kinds.append(k)
		if dir.is_empty() or k == "raise_taxes" or k == "lower_taxes":
			dir = d
		if k == "build_wall" and int(d.get("target", 0)) == sid:
			wall = d
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd read_state:141")
	return {"sid": sid, "town": s.settlement_name(sid), "realm": fid, "realm_name": String(pol.get("name", "")),
		"kinds": kinds, "wall_since": int(wall.get("since", -1)) if not wall.is_empty() else -1,
		"kind": String(dir.get("kind_token", "")), "days": int(dir.get("days_left", 0)), "target": int(dir.get("target", 0)),
		"issuer": String(dir.get("issuer_name", "")), "since": int(dir.get("since", 0)), "tick": int(s.chronicle.call(&"get_tick")), "tax": float(pol.get("tax_rate", 0.0)), "troops": int(pol.get("army_troops", 0)),
		"walls": int(rec.get("walls", 0))}


## Reads the town's state and makes the town show it. Returns the state.
func refresh() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	state = read_state()
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd refresh:151")
	var w := _world()
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd refresh:152")
	if state.is_empty() or w == null or w.landscape == null or not ThemeTown.runs("lord_works"):      # B5 (ThemeTown)
		return state
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd refresh:154")
	var lp := ValleyLordPlaces.ensure_lord(host)
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd refresh:155")
	if not lp.is_built_for(w):
		lp.build(w)
		_clear_levy()               # a new ground: the levy is called up again on it
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd refresh:158")
	var kind := String(state["kind"])
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd refresh:159")
	var kinds: Array = state.get("kinds", [kind])
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd refresh:160")
	var tax_on := kind == "raise_taxes" or kind == "lower_taxes"
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd refresh:161")
	var works := ""
	# The masons work build_days from the decree; then the stretch of wall with its tower stands finished (the
	# Chronicle raised the walls at once when the decree was enacted).
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd refresh:164")
	var building := int(state.get("wall_since", -1)) >= 0 \
		and int(state["tick"]) - int(state["wall_since"]) < int(cfg("works").get("build_days", 3)) * 1440
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd refresh:166")
	if building:
		works = "works_scaffold"
	elif int(state["walls"]) >= int(cfg("works").get("show_rampart_walls_min", 1)):
		works = "works_rampart"
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd refresh:170")
	var want := {"tax_notice": "tax_notice" if tax_on else "", "works_rampart": works}
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd refresh:171")
	var court := ValleyCourt.of(host)
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd refresh:172")
	want.merge(court.place_wants())
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd refresh:173")
	lp.show_only(want)
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd refresh:174")
	court.refresh_visuals()
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd refresh:175")
	var want_bp := 0
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd refresh:176")
	if kind == "raise_taxes":
		want_bp = int(cfg("tax").get("raise_price_bp", 1500))
	elif kind == "lower_taxes":
		want_bp = int(cfg("tax").get("lower_price_bp", -1000))
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd refresh:180")
	_apply_prices(want_bp)
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd refresh:181")
	if "muster" in kinds:
		_ensure_levy()
	else:
		_clear_levy()
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd refresh:185")
	return state


# ------------------------------------------------------------------ taxes: the stalls

func _apply_prices(want_bp: int) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd _apply_prices:192")
	if s == null or s.surfaces == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd _apply_prices:194")
	var m: Dictionary = s.surfaces.market.price_mult_bp
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd _apply_prices:195")
	for g: Variant in m.keys():
		var cur := int(m[g])
		if not _applied_mult.has(g) or int(_applied_mult[g]) != cur:
			_base_mult[g] = cur              # the daily price sync (or a first look) set it: that is the base now
		var base := int(_base_mult.get(g, cur))
		var to := clampi(base + base * want_bp / 10000, ValleySurfaces.MIN_PRICE_MULT_BP, ValleySurfaces.MAX_PRICE_MULT_BP)
		if to != cur:
			m[g] = to
		_applied_mult[g] = to
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd _apply_prices:204")
	applied_bp = want_bp


## The stall prices now and without the decree: [{good, now, was}] (the card and the test read it).
func stall_prices(limit: int = 4) -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd stall_prices:210")
	var out: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd stall_prices:211")
	if s == null:
		return out
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd stall_prices:213")
	var keys := (s.surfaces.market.price_mult_bp as Dictionary).keys()
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd stall_prices:214")
	keys.sort()
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd stall_prices:215")
	for g: Variant in keys:
		var base_cp := int(ValleySurfaces.BASE_PRICES.get(StringName(String(g)), 12))
		var cur := int(s.surfaces.market.price_mult_bp[g])
		var was := int(_base_mult.get(g, cur))
		out.append({"good": ValleySurfaces.display_name(StringName(String(g))), "id": String(g),
			"now": maxi(1, base_cp * cur / ValleySurfaces.BP), "was": maxi(1, base_cp * was / ValleySurfaces.BP)})
		if out.size() >= limit:
			break
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd stall_prices:223")
	return out


func _tick_grumble() -> void:
	var zzt := Time.get_ticks_usec()
	if applied_bp == 0:
		return
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd _tick_grumble:229")
	var every := float(cfg("tax").get("grumble_every_s", 40.0))
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd _tick_grumble:230")
	if _grumble_t < every:
		return
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd _tick_grumble:232")
	var a: Variant = host.get(&"player_actor")
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd _tick_grumble:233")
	var w := _world()
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd _tick_grumble:234")
	if not (a is Node3D) or w == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd _tick_grumble:236")
	var mc: Vector3 = w.landscape.landmarks.get("market_cross", Vector3.ZERO)
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd _tick_grumble:237")
	var p := (a as Node3D).global_position
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd _tick_grumble:238")
	if Vector2(p.x - mc.x, p.z - mc.z).length() > float(cfg("tax").get("grumble_radius_m", 18.0)):
		return
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd _tick_grumble:240")
	grumble()


## One line of the market's talk about the tax (raised: grumbling, lowered: cheer), in turn. Returns it.
func grumble() -> String:
	var zzt := Time.get_ticks_usec()
	var lines: Array = (live_cfg().get("words", {}) as Dictionary).get("grumble_raise" if applied_bp > 0 else "grumble_lower", [])
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd grumble:246")
	if lines.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd grumble:248")
	_grumble_t = 0.0
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd grumble:249")
	last_grumble = String(lines[grumbles % lines.size()])
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd grumble:250")
	grumbles += 1
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd grumble:251")
	ValleyFirstHour.tell(host, last_grumble, "talk")   # the market's talk: paced (cloud Z first hour)
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd grumble:252")
	return last_grumble


# ------------------------------------------------------------------ the levy on the green

func _ensure_levy() -> void:
	var zzt := Time.get_ticks_usec()
	var enc := _enc()
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd _ensure_levy:259")
	var w := _world()
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd _ensure_levy:260")
	if enc == null or w == null or not levy_ids.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd _ensure_levy:262")
	var lc := cfg("levy")
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd _ensure_levy:263")
	var n := int(lc.get("men", 5))
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd _ensure_levy:264")
	var green := Vector3(w.player_spawn.x, 0.0, w.player_spawn.z) + Vector3(6.0, 0.0, 6.0)
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd _ensure_levy:265")
	var ws := _session().world_seed
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd _ensure_levy:266")
	for k in n:
		var p := green + Vector3((float(k) - float(n - 1) * 0.5) * float(lc.get("spacing_m", 1.8)), 0.0, 0.0)
		p.y = w.ground_y_at(p.x, p.z)
		var id := "levy_%d" % k
		var f := enc.spawn_battle_fighter({
			"id": id, "display_name": word("levy_name", {"town": String(state.get("town", ""))}), "kind": "soldier",
			"faction": "realm_%d" % int(state.get("realm", 0)), "role": &"guard", "gear_kit": &"watch",
			"archetype": "falchion", "material_tier": "iron", "shield_kind": "buckler" if k % 2 else "",
			"armor_type": "leather", "armor_dr": 0.12, "impact_material": "flesh", "hp": float(lc.get("hp", 80.0)), "poise": 30.0,
			"attack_damage": 12.0, "attack_poise": 12.0, "windup_sec": 0.5, "active_sec": 0.16, "recover_sec": 0.55, "move_speed": 2.8,
			"hostile": false, "friendly": true, "side": "a", "pos": p, "patrol_points": [p], "person_seed": ws * 53 + k, "loot_index": 0,
			"with_trail": false,
		})
		if f.is_empty():
			continue
		f["aggro"] = false
		f["state"] = "idle"
		f["yaw"] = PI
		f["at_ease"] = true                     # called up, drawn up on the green: blades stay in their scabbards
		var actor := f.get("actor") as EncounterActor
		if actor != null:
			actor.at_peace(true, true)
			actor.place(p, PI)
		levy_ids.append(id)


func _clear_levy() -> void:
	var zzt := Time.get_ticks_usec()
	var enc := _enc()
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd _clear_levy:294")
	if enc != null:
		for id: String in levy_ids:
			enc.remove_battle_fighter(id)
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd _clear_levy:297")
	levy_ids.clear()


## Where the levy stands (their bodies' positions), for the card's reach and the test.
func levy_positions() -> Array[Vector3]:
	var zzt := Time.get_ticks_usec()
	var out: Array[Vector3] = []
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd levy_positions:303")
	var enc := _enc()
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd levy_positions:304")
	if enc == null:
		return out
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd levy_positions:306")
	for id: String in levy_ids:
		var f: Dictionary = enc._targets_by_id.get(id, {})
		if not f.is_empty():
			out.append(f["pos"] as Vector3)
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd levy_positions:310")
	return out


# ------------------------------------------------------------------ the interact rule and the cards

func interact_candidates(pos: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd interact_candidates:317")
	var lp := ValleyLordPlaces.find_lord(host)
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd interact_candidates:318")
	if lp != null:
		var near := lp.nearest_shown(pos, REACH_M)
		if not near.is_empty():
			var model := String(near["model"])
			var key := "notice_prompt" if model == "tax_notice" else ("works_prompt_scaffold" if model == "works_scaffold" else "works_prompt_rampart")
			var line := ValleyCourt.of(host).prompt(model, local_slot()) if model in COURT_MODELS else word(key)
			out.append({"id": "lord:" + String(near["id"]), "kind": "w_lord", "ref": model,
				"pos": Vector3((near["use"] as Vector3).x, pos.y, (near["use"] as Vector3).z), "reach": REACH_M, "fixed": true, "prompt": "[@interact] " + line})
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd interact_candidates:326")
	for lpos: Vector3 in levy_positions():
		if Vector2(lpos.x - pos.x, lpos.z - pos.z).length() <= REACH_M:
			out.append({"id": "lord:levy", "kind": "w_lord", "ref": "levy", "pos": Vector3(lpos.x, pos.y, lpos.z), "reach": REACH_M,
				"fixed": false, "prompt": "[@interact] " + word("levy_prompt")})
			break
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd interact_candidates:331")
	return out


func interact(t: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	return bool(open_card(String(t.get("ref", ""))).get("ok", false))


func open_card(ref: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if ref in COURT_MODELS:
		return ValleyCourt.of(host).open_card(ref, local_slot())
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd open_card:341")
	if state.is_empty():
		refresh()
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd open_card:343")
	var a := {"realm": String(state.get("realm_name", "")), "town": String(state.get("town", "")), "days": int(state.get("days", 0)),
		"tax": snappedf(float(state.get("tax", 0.0)) * 100.0, 0.1), "troops": int(state.get("troops", 0)), "walls": int(state.get("walls", 0)),
		"men": levy_ids.size(), "build_left": maxi(1, (int(state.get("since", 0)) + int(cfg("works").get("build_days", 3)) * 1440
			- int(state.get("tick", 0)) + 1439) / 1440)}
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd open_card:347")
	var spec := {}
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd open_card:348")
	match ref:
		"tax_notice":
			var facts: Array[Dictionary] = [
				{"k": word("notice_k_decree"), "v": String(state.get("kind", "")).replace("_", " ")},
				{"k": word("notice_k_tax"), "v": "%s%%" % str(a["tax"])},
			]
			var pl: Array[String] = []
			for r: Dictionary in stall_prices():
				pl.append(word("notice_v_prices", r))
			facts.append({"k": word("notice_k_prices"), "v": "\n".join(PackedStringArray(pl))})
			spec = {"title": word("notice_title", a), "subtitle": String(a["town"]),
				"body": word("notice_raise" if String(state.get("kind", "")) == "raise_taxes" else "notice_lower", a), "facts": facts}
		"levy":
			spec = {"title": word("levy_title"), "subtitle": String(a["town"]), "body": word("levy_body", a), "facts": []}
		"works_scaffold", "works_rampart":
			var sc := ref == "works_scaffold"
			spec = {"title": word("works_title_scaffold" if sc else "works_title_rampart"), "subtitle": String(a["town"]),
				"body": word("works_body_scaffold" if sc else "works_body_rampart", a), "facts": []}
		_:
			return {"ok": false}
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd open_card:368")
	spec["choices"] = [{"id": "ok", "text": word("ok"), "hint": "", "enabled": true}]
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd open_card:369")
	spec["realm_material"] = "forge_iron"
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd open_card:370")
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "LordWorksCard"
		add_child(_card)
		_card.choice_selected.connect(func(_id: String) -> void: _card.dismiss())
		_card.dismissed.connect(func() -> void:
			if host != null and is_instance_valid(host) and host.has_method(&"sync_modal_input_state"):
				host.call(&"sync_modal_input_state", true))
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd open_card:378")
	_card.bind(host.get(&"hud_orchestrator") if host != null else null, local_slot())
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd open_card:379")
	last_card = spec.duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd open_card:380")
	last_card["ref"] = ref
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd open_card:381")
	_card.present(spec)
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd open_card:382")
	if host != null and host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)
	zzt = LoadTrace.zz(zzt, "valley_lord_works.gd open_card:384")
	return {"ok": true, "ref": ref}


func close_card() -> void:
	var zzt := Time.get_ticks_usec()
	if _card != null and is_instance_valid(_card) and _card.is_open():
		_card.dismiss()
