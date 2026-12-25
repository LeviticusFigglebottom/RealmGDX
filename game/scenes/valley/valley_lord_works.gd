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
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = live_cfg_q82()
	ValleyLife.QE("valley_lord_works.live_cfg", _qt)
	return _qr


static func live_cfg_q82() -> Dictionary:
	if _cfg.is_empty():
		var raw: Variant = DataRoot.load_json(DATA_PATH)
		_cfg = (raw as Dictionary) if raw is Dictionary else {"words": {}}
	return _cfg


static func cfg(section: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = cfg_q82(section)
	ValleyLife.QE("valley_lord_works.cfg", _qt)
	return _qr


static func cfg_q82(section: String) -> Dictionary:
	return live_cfg().get(section, {}) as Dictionary


static func word(key: String, args: Dictionary = {}) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = word_q82(key, args)
	ValleyLife.QE("valley_lord_works.word", _qt)
	return _qr


static func word_q82(key: String, args: Dictionary = {}) -> String:
	var w: Variant = (live_cfg().get("words", {}) as Dictionary).get(key, key)
	return VoiceWords.fill(String(w), args) if not (w is Array) else ""


static func find(p_host: Node) -> ValleyLordWorks:
	var _qt := ValleyLife.QB()
	var _qr: ValleyLordWorks = find_q82(p_host)
	ValleyLife.QE("valley_lord_works.find", _qt)
	return _qr


static func find_q82(p_host: Node) -> ValleyLordWorks:
	var n := p_host.get_node_or_null(NODE_NAME) if p_host != null else null
	return n as ValleyLordWorks


static func of(p_host: Node) -> ValleyLordWorks:
	var _qt := ValleyLife.QB()
	var _qr: ValleyLordWorks = of_q82(p_host)
	ValleyLife.QE("valley_lord_works.of", _qt)
	return _qr


static func of_q82(p_host: Node) -> ValleyLordWorks:
	var n := find(p_host)
	if n != null:
		return n
	var lw := ValleyLordWorks.new()
	lw.name = NODE_NAME
	lw.host = p_host
	p_host.add_child(lw)
	return lw


func _exit_tree() -> void:
	var _qt := ValleyLife.QB()
	_exit_tree_q82()
	ValleyLife.QE("valley_lord_works._exit_tree", _qt)


func _exit_tree_q82() -> void:
	_clear_levy()
	if _card != null and is_instance_valid(_card):
		_card.dismiss()


func _session() -> ValleySession:
	var _qt := ValleyLife.QB()
	var _qr: ValleySession = _session_q82()
	ValleyLife.QE("valley_lord_works._session", _qt)
	return _qr


func _session_q82() -> ValleySession:
	var s: Variant = host.get(&"session") if host != null and is_instance_valid(host) else null
	return s as ValleySession if s is ValleySession else null


func _world() -> ValleyWorld:
	var _qt := ValleyLife.QB()
	var _qr: ValleyWorld = _world_q82()
	ValleyLife.QE("valley_lord_works._world", _qt)
	return _qr


func _world_q82() -> ValleyWorld:
	var w: Variant = host.get(&"world") if host != null else null
	return w as ValleyWorld if w is ValleyWorld and is_instance_valid(w) else null


func _enc() -> ValleyCombatEncounters:
	var _qt := ValleyLife.QB()
	var _qr: ValleyCombatEncounters = _enc_q82()
	ValleyLife.QE("valley_lord_works._enc", _qt)
	return _qr


func _enc_q82() -> ValleyCombatEncounters:
	var e: Variant = host.get(&"combat_encounters") if host != null else null
	return e as ValleyCombatEncounters if e is ValleyCombatEncounters and is_instance_valid(e) else null


func local_slot() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = local_slot_q82()
	ValleyLife.QE("valley_lord_works.local_slot", _qt)
	return _qr


func local_slot_q82() -> int:
	return int(host.get(&"local_slot")) if host != null else 0


func _process(dt: float) -> void:
	var _qt := ValleyLife.QB()
	_process_q82(dt)
	ValleyLife.QE("valley_lord_works._process", _qt)


func _process_q82(dt: float) -> void:
	_accum += dt
	_grumble_t += dt
	if _accum < TICK_S:
		return
	_accum = 0.0
	if host == null or not bool(host.get(&"_ready_done")):
		return
	refresh()
	_tick_grumble()


# ------------------------------------------------------------------ the town's state from the Chronicle

func read_state() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = read_state_q82()
	ValleyLife.QE("valley_lord_works.read_state", _qt)
	return _qr


func read_state_q82() -> Dictionary:
	var s := _session()
	if s == null or s.chronicle == null:
		return {}
	var sid := s.active_settlement_id
	var rec: Dictionary = {}
	for st: Variant in s.chronicle.call(&"get_settlements"):
		if st is Dictionary and int((st as Dictionary).get("id", 0)) == sid:
			rec = st
			break
	if rec.is_empty():
		return {}
	var fid := int(rec.get("owner", 0))
	var pol: Dictionary = s.chronicle.call(&"get_realm_policy", fid) if fid != 0 else {}
	# Several decrees may hold at once (one of each kind): every one is shown; the tax decree (else the first) is the
	# one the crier's notice speaks of. A wall decree counts here when it is aimed at this town.
	var all: Array = pol.get("directives", []) if pol.get("directives") is Array else ([pol["directive"]] if pol.get("directive") is Dictionary else [])
	var kinds: Array[String] = []
	var dir: Dictionary = {}
	var wall: Dictionary = {}
	for d_v: Variant in all:
		var d: Dictionary = d_v
		var k := String(d.get("kind_token", ""))
		kinds.append(k)
		if dir.is_empty() or k == "raise_taxes" or k == "lower_taxes":
			dir = d
		if k == "build_wall" and int(d.get("target", 0)) == sid:
			wall = d
	return {"sid": sid, "town": s.settlement_name(sid), "realm": fid, "realm_name": String(pol.get("name", "")),
		"kinds": kinds, "wall_since": int(wall.get("since", -1)) if not wall.is_empty() else -1,
		"kind": String(dir.get("kind_token", "")), "days": int(dir.get("days_left", 0)), "target": int(dir.get("target", 0)),
		"issuer": String(dir.get("issuer_name", "")), "since": int(dir.get("since", 0)), "tick": int(s.chronicle.call(&"get_tick")), "tax": float(pol.get("tax_rate", 0.0)), "troops": int(pol.get("army_troops", 0)),
		"walls": int(rec.get("walls", 0))}


## Reads the town's state and makes the town show it. Returns the state.
func refresh() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = refresh_q82()
	ValleyLife.QE("valley_lord_works.refresh", _qt)
	return _qr


func refresh_q82() -> Dictionary:
	state = read_state()
	var w := _world()
	if state.is_empty() or w == null or w.landscape == null or not ThemeTown.runs("lord_works"):      # B5 (ThemeTown)
		return state
	var lp := ValleyLordPlaces.ensure_lord(host)
	if not lp.is_built_for(w):
		lp.build(w)
		_clear_levy()               # a new ground: the levy is called up again on it
	var kind := String(state["kind"])
	var kinds: Array = state.get("kinds", [kind])
	var tax_on := kind == "raise_taxes" or kind == "lower_taxes"
	var works := ""
	# The masons work build_days from the decree; then the stretch of wall with its tower stands finished (the
	# Chronicle raised the walls at once when the decree was enacted).
	var building := int(state.get("wall_since", -1)) >= 0 \
		and int(state["tick"]) - int(state["wall_since"]) < int(cfg("works").get("build_days", 3)) * 1440
	if building:
		works = "works_scaffold"
	elif int(state["walls"]) >= int(cfg("works").get("show_rampart_walls_min", 1)):
		works = "works_rampart"
	var want := {"tax_notice": "tax_notice" if tax_on else "", "works_rampart": works}
	var court := ValleyCourt.of(host)
	want.merge(court.place_wants())
	lp.show_only(want)
	court.refresh_visuals()
	var want_bp := 0
	if kind == "raise_taxes":
		want_bp = int(cfg("tax").get("raise_price_bp", 1500))
	elif kind == "lower_taxes":
		want_bp = int(cfg("tax").get("lower_price_bp", -1000))
	_apply_prices(want_bp)
	if "muster" in kinds:
		_ensure_levy()
	else:
		_clear_levy()
	return state


# ------------------------------------------------------------------ taxes: the stalls

func _apply_prices(want_bp: int) -> void:
	var _qt := ValleyLife.QB()
	_apply_prices_q82(want_bp)
	ValleyLife.QE("valley_lord_works._apply_prices", _qt)


func _apply_prices_q82(want_bp: int) -> void:
	var s := _session()
	if s == null or s.surfaces == null:
		return
	var m: Dictionary = s.surfaces.market.price_mult_bp
	for g: Variant in m.keys():
		var cur := int(m[g])
		if not _applied_mult.has(g) or int(_applied_mult[g]) != cur:
			_base_mult[g] = cur              # the daily price sync (or a first look) set it: that is the base now
		var base := int(_base_mult.get(g, cur))
		var to := clampi(base + base * want_bp / 10000, ValleySurfaces.MIN_PRICE_MULT_BP, ValleySurfaces.MAX_PRICE_MULT_BP)
		if to != cur:
			m[g] = to
		_applied_mult[g] = to
	applied_bp = want_bp


## The stall prices now and without the decree: [{good, now, was}] (the card and the test read it).
func stall_prices(limit: int = 4) -> Array[Dictionary]:
	var _qt := ValleyLife.QB()
	var _qr: Array[Dictionary] = stall_prices_q82(limit)
	ValleyLife.QE("valley_lord_works.stall_prices", _qt)
	return _qr


func stall_prices_q82(limit: int = 4) -> Array[Dictionary]:
	var s := _session()
	var out: Array[Dictionary] = []
	if s == null:
		return out
	var keys := (s.surfaces.market.price_mult_bp as Dictionary).keys()
	keys.sort()
	for g: Variant in keys:
		var base_cp := int(ValleySurfaces.BASE_PRICES.get(StringName(String(g)), 12))
		var cur := int(s.surfaces.market.price_mult_bp[g])
		var was := int(_base_mult.get(g, cur))
		out.append({"good": ValleySurfaces.display_name(StringName(String(g))), "id": String(g),
			"now": maxi(1, base_cp * cur / ValleySurfaces.BP), "was": maxi(1, base_cp * was / ValleySurfaces.BP)})
		if out.size() >= limit:
			break
	return out


func _tick_grumble() -> void:
	var _qt := ValleyLife.QB()
	_tick_grumble_q82()
	ValleyLife.QE("valley_lord_works._tick_grumble", _qt)


func _tick_grumble_q82() -> void:
	if applied_bp == 0:
		return
	var every := float(cfg("tax").get("grumble_every_s", 40.0))
	if _grumble_t < every:
		return
	var a: Variant = host.get(&"player_actor")
	var w := _world()
	if not (a is Node3D) or w == null:
		return
	var mc: Vector3 = w.landscape.landmarks.get("market_cross", Vector3.ZERO)
	var p := (a as Node3D).global_position
	if Vector2(p.x - mc.x, p.z - mc.z).length() > float(cfg("tax").get("grumble_radius_m", 18.0)):
		return
	grumble()


## One line of the market's talk about the tax (raised: grumbling, lowered: cheer), in turn. Returns it.
func grumble() -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = grumble_q82()
	ValleyLife.QE("valley_lord_works.grumble", _qt)
	return _qr


func grumble_q82() -> String:
	var lines: Array = (live_cfg().get("words", {}) as Dictionary).get("grumble_raise" if applied_bp > 0 else "grumble_lower", [])
	if lines.is_empty():
		return ""
	_grumble_t = 0.0
	last_grumble = String(lines[grumbles % lines.size()])
	grumbles += 1
	ValleyFirstHour.tell(host, last_grumble, "talk")   # the market's talk: paced (cloud Z first hour)
	return last_grumble


# ------------------------------------------------------------------ the levy on the green

func _ensure_levy() -> void:
	var _qt := ValleyLife.QB()
	_ensure_levy_q82()
	ValleyLife.QE("valley_lord_works._ensure_levy", _qt)


func _ensure_levy_q82() -> void:
	var enc := _enc()
	var w := _world()
	if enc == null or w == null or not levy_ids.is_empty():
		return
	var lc := cfg("levy")
	var n := int(lc.get("men", 5))
	var green := Vector3(w.player_spawn.x, 0.0, w.player_spawn.z) + Vector3(6.0, 0.0, 6.0)
	var ws := _session().world_seed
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
	var _qt := ValleyLife.QB()
	_clear_levy_q82()
	ValleyLife.QE("valley_lord_works._clear_levy", _qt)


func _clear_levy_q82() -> void:
	var enc := _enc()
	if enc != null:
		for id: String in levy_ids:
			enc.remove_battle_fighter(id)
	levy_ids.clear()


## Where the levy stands (their bodies' positions), for the card's reach and the test.
func levy_positions() -> Array[Vector3]:
	var _qt := ValleyLife.QB()
	var _qr: Array[Vector3] = levy_positions_q82()
	ValleyLife.QE("valley_lord_works.levy_positions", _qt)
	return _qr


func levy_positions_q82() -> Array[Vector3]:
	var out: Array[Vector3] = []
	var enc := _enc()
	if enc == null:
		return out
	for id: String in levy_ids:
		var f: Dictionary = enc._targets_by_id.get(id, {})
		if not f.is_empty():
			out.append(f["pos"] as Vector3)
	return out


# ------------------------------------------------------------------ the interact rule and the cards

func interact_candidates(pos: Vector3) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = interact_candidates_q82(pos)
	ValleyLife.QE("valley_lord_works.interact_candidates", _qt)
	return _qr


func interact_candidates_q82(pos: Vector3) -> Array:
	var out: Array = []
	var lp := ValleyLordPlaces.find_lord(host)
	if lp != null:
		var near := lp.nearest_shown(pos, REACH_M)
		if not near.is_empty():
			var model := String(near["model"])
			var key := "notice_prompt" if model == "tax_notice" else ("works_prompt_scaffold" if model == "works_scaffold" else "works_prompt_rampart")
			var line := ValleyCourt.of(host).prompt(model, local_slot()) if model in COURT_MODELS else word(key)
			out.append({"id": "lord:" + String(near["id"]), "kind": "w_lord", "ref": model,
				"pos": Vector3((near["use"] as Vector3).x, pos.y, (near["use"] as Vector3).z), "reach": REACH_M, "fixed": true, "prompt": "[@interact] " + line})
	for lpos: Vector3 in levy_positions():
		if Vector2(lpos.x - pos.x, lpos.z - pos.z).length() <= REACH_M:
			out.append({"id": "lord:levy", "kind": "w_lord", "ref": "levy", "pos": Vector3(lpos.x, pos.y, lpos.z), "reach": REACH_M,
				"fixed": false, "prompt": "[@interact] " + word("levy_prompt")})
			break
	return out


func interact(t: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = interact_q82(t)
	ValleyLife.QE("valley_lord_works.interact", _qt)
	return _qr


func interact_q82(t: Dictionary) -> bool:
	return bool(open_card(String(t.get("ref", ""))).get("ok", false))


func open_card(ref: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = open_card_q82(ref)
	ValleyLife.QE("valley_lord_works.open_card", _qt)
	return _qr


func open_card_q82(ref: String) -> Dictionary:
	if ref in COURT_MODELS:
		return ValleyCourt.of(host).open_card(ref, local_slot())
	if state.is_empty():
		refresh()
	var a := {"realm": String(state.get("realm_name", "")), "town": String(state.get("town", "")), "days": int(state.get("days", 0)),
		"tax": snappedf(float(state.get("tax", 0.0)) * 100.0, 0.1), "troops": int(state.get("troops", 0)), "walls": int(state.get("walls", 0)),
		"men": levy_ids.size(), "build_left": maxi(1, (int(state.get("since", 0)) + int(cfg("works").get("build_days", 3)) * 1440
			- int(state.get("tick", 0)) + 1439) / 1440)}
	var spec := {}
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
	spec["choices"] = [{"id": "ok", "text": word("ok"), "hint": "", "enabled": true}]
	spec["realm_material"] = "forge_iron"
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "LordWorksCard"
		add_child(_card)
		_card.choice_selected.connect(func(_id: String) -> void: _card.dismiss())
		_card.dismissed.connect(func() -> void:
			if host != null and is_instance_valid(host) and host.has_method(&"sync_modal_input_state"):
				host.call(&"sync_modal_input_state", true))
	_card.bind(host.get(&"hud_orchestrator") if host != null else null, local_slot())
	last_card = spec.duplicate(true)
	last_card["ref"] = ref
	_card.present(spec)
	if host != null and host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)
	return {"ok": true, "ref": ref}


func close_card() -> void:
	var _qt := ValleyLife.QB()
	close_card_q82()
	ValleyLife.QE("valley_lord_works.close_card", _qt)


func close_card_q82() -> void:
	if _card != null and is_instance_valid(_card) and _card.is_open():
		_card.dismiss()
