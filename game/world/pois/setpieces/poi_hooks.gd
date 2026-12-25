class_name PoiHooks
extends Node
## The live hooks of the region's places of interest (docs/cloud/l/POIS.md, Hooks). Each place's story record
## (PoiSetpiecePlan) names one hook and where it is (`hook_pos`, the anchor its set piece left clear and dressed):
##   loot   - a chest that rolls the kind's hoard (data/monsters/loot.json via ItemLedger's add_loot_hoard) into the
##            searching player's ledger, once per player slot (the mirage shrine's anti-dupe rule: claims keyed by
##            place and slot, kept and saved here);
##   clue   - something to read (a pinned letter, a carved name, a page, tracks) whose words point to where the place
##            leads (a plan dungeon site: its direction and distance; or the quest its situations ask for), written
##            into that slot's journal the first time;
##   person - someone standing there (PoiPeopleView draws them with the crowd rigs) who greets, tells the place's
##            story and gives the same lead, into the journal once.
## Pure core (`use`, `find`, `text_for`) runs anywhere and is what the test walks; the node is the valley's controller
## (`PoiHooks.interact(valley, pos)`, one line in LivingValley.action_context_interact). Multiplayer: everything is
## keyed by player_slot; the place's words are the same for every player (a hash of the place), the claims are not.

const NODE_NAME := "PoiHooks"
const HOOKS_REL := "themes/fantasy/lands/pois/_hooks.json"

## place id -> {slot (String) -> {"used": tick, "item_ids": [...]}}
var claims: Dictionary = {}
var host: Node = null


static func data() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = data_q115()
	ValleyLife.QE("poi_hooks.data", _qt)
	return _qr


static func data_q115() -> Dictionary:
	return PoiStyle._json(HOOKS_REL)


## The place whose hook is within reach of `pos` (world, metres), or {}.
static func find(design: Object, pos: Vector3) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = find_q115(design, pos)
	ValleyLife.QE("poi_hooks.find", _qt)
	return _qr


static func find_q115(design: Object, pos: Vector3) -> Dictionary:
	if design == null:
		return {}
	var reach := float(data().get("reach_m", 2.6))
	var best := {}
	var bd := reach
	for st: Dictionary in design.get(&"sites"):
		if not String(st["kind"]).begins_with("poi_"):
			continue
		var poi: Dictionary = st.get("poi", {})
		if not poi.has("hook_pos"):
			continue
		var hp: Vector2 = poi["hook_pos"]
		var d := Vector2(pos.x, pos.z).distance_to(hp)
		if d <= bd and absf(pos.y - float(poi.get("hook_y", pos.y))) < 4.0:
			bd = d
			best = st
	return best


static func _pick(lines: Array, st: Dictionary, salt: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _pick_q115(lines, st, salt)
	ValleyLife.QE("poi_hooks._pick", _qt)
	return _qr


static func _pick_q115(lines: Array, st: Dictionary, salt: int) -> String:
	if lines.is_empty():
		return ""
	var h := RealmRng.hash_string("%s|%d" % [String(st["id"]), salt])
	return String(lines[absi(h) % lines.size()])


static func _fill(t: String, tok: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _fill_q115(t, tok)
	ValleyLife.QE("poi_hooks._fill", _qt)
	return _qr


static func _fill_q115(t: String, tok: Dictionary) -> String:
	for k: String in tok:
		t = t.replace("{" + k + "}", String(tok[k]))
	return t


## The words of a place's lead: where its dungeon lies (compass and paces), what its quest asks, or nothing.
static func pointer(design: Object, st: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = pointer_q115(design, st)
	ValleyLife.QE("poi_hooks.pointer", _qt)
	return _qr


static func pointer_q115(design: Object, st: Dictionary) -> String:
	var tx: Dictionary = data().get("text", {})
	var poi: Dictionary = st["poi"]
	var lead := String(poi.get("leads_to", "none"))
	if lead.begins_with("dungeon:"):
		var sid := lead.substr(8)
		var plan: Dictionary = design.get(&"plan") if design != null else {}
		for ds: Dictionary in plan.get("sites", []):
			if String(ds["id"]) == sid:
				var dv: Vector2 = (ds["pos"] as Vector2) - (st["pos"] as Vector2)
				var dirs: Array = tx.get("dirs", ["north"])
				# Compass: north is -Z in the valley's axes.
				var ang := fposmod(atan2(dv.x, -dv.y), TAU)
				var di := int(roundf(ang / (TAU / float(dirs.size())))) % dirs.size()
				var paces := int(roundf(dv.length() / 0.75 / 50.0)) * 50
				var said := _fill(_pick(tx.get("pointer_dungeon", []), st, 3), {"dir": dirs[di], "dist": str(maxi(paces, 50)),
					"target": String((tx.get("targets", {}) as Dictionary).get("dungeon", "a way down"))})
				return said.left(1).to_upper() + said.substr(1)      # a sentence of its own, also where it begins with the direction
	if lead.begins_with("quest:"):
		var q := String((tx.get("quests", {}) as Dictionary).get(lead.substr(6), lead.substr(6).replace("_", " ")))
		return _fill(_pick(tx.get("pointer_quest", []), st, 4), {"quest": q})
	return _pick(tx.get("pointer_none", []), st, 5)


static func _tokens(design: Object, st: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _tokens_q115(design, st)
	ValleyLife.QE("poi_hooks._tokens", _qt)
	return _qr


static func _tokens_q115(design: Object, st: Dictionary) -> Dictionary:
	var tx: Dictionary = data().get("text", {})
	var poi: Dictionary = st["poi"]
	var kind := String(poi["kind"])
	var cause := String(poi.get("cause", ""))
	var cause_t := String((tx.get("causes", {}) as Dictionary).get(cause, cause.replace("_", " ")))
	return {"place": String((tx.get("places", {}) as Dictionary).get(kind, kind.replace("_", " "))),
		"era": String((tx.get("eras", {}) as Dictionary).get(String(poi.get("era", "")), String(poi.get("era", "")).replace("_", " "))),
		"years": str(int(poi.get("years_ago", 0))), "cause": cause_t,
		"role": String(poi.get("hook_detail", "")), "culture": String(poi.get("culture", "")),
		"pointer": pointer(design, st)}


## What a place's hook says: {title, lines: [String]} (loot says what was found when it is used).
static func text_for(design: Object, st: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = text_for_q115(design, st)
	ValleyLife.QE("poi_hooks.text_for", _qt)
	return _qr


static func text_for_q115(design: Object, st: Dictionary) -> Dictionary:
	var tx: Dictionary = data().get("text", {})
	var poi: Dictionary = st["poi"]
	var tok := _tokens(design, st)
	var lines: Array = []
	match String(poi["hook"]):
		"clue":
			lines.append(_fill(_pick((tx.get("clue", {}) as Dictionary).get(String(poi["hook_detail"]), ["{pointer}"]), st, 1), tok))
			return {"title": _fill(String(tx.get("journal_clue", "{place}")), tok), "lines": lines}
		"person":
			lines.append(_fill(_pick((tx.get("person_greet", {}) as Dictionary).get(String(poi["hook_detail"]), ["Well met."]), st, 1), tok))
			lines.append(_fill(_pick(tx.get("person_story", []), st, 2), tok))
			lines.append(_fill(_pick(tx.get("person_lead", ["{pointer}"]), st, 6), tok))
			return {"title": _fill(String(tx.get("journal_person", "{place}")), tok), "lines": lines}
	return {"title": tok["place"], "lines": lines}


## Uses a place's hook for `slot`. Loot: the kind's hoard into `ledger` once per slot ({ok, item_ids, coin_cp, text});
## clue and person: their lines, `journal` true the first time for this slot. `tick` is when (kept with the claim).
func use(design: Object, st: Dictionary, slot: int, ledger: ItemLedger, tick: int = 0) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = use_q115(design, st, slot, ledger, tick)
	ValleyLife.QE("poi_hooks.use", _qt)
	return _qr


func use_q115(design: Object, st: Dictionary, slot: int, ledger: ItemLedger, tick: int = 0) -> Dictionary:
	var poi: Dictionary = st["poi"]
	var pid := String(st["id"])
	var sk := str(slot)
	if not claims.has(pid):
		claims[pid] = {}
	var by_slot: Dictionary = claims[pid]
	var tx: Dictionary = data().get("text", {})
	var tok := _tokens(design, st)
	var hook := String(poi["hook"])
	if hook == "loot":
		if by_slot.has(sk):
			return {"ok": false, "error": "already_claimed", "kind": hook, "text": _fill(String(tx.get("loot_empty", "")), tok)}
		if ledger == null or not ledger.is_slot_active(slot):
			return {"ok": false, "error": "inactive_player_slot", "kind": hook}
		var hoard := String((data().get("loot_hoards", {}) as Dictionary).get(String(poi["kind"]), "camp_loot"))
		var lair := absi(RealmRng.hash_string(pid)) % 1000000 + 1
		var res := ledger.submit_command(slot, "add_loot_hoard", {"hoard_id": hoard, "lair_id": lair,
			"biome": String(poi.get("biome", "")), "found_place": String(tok["place"])})
		if not bool(res.get("ok", false)):
			return {"ok": false, "error": String(res.get("error", "loot")), "kind": hook}
		var ids: Array = res.get("item_ids", [])
		var names: Array[String] = []
		for iid: Variant in ids:
			var it := ledger.get_item(slot, int(iid))
			if it != null:
				names.append(it.display_name)
		if int(res.get("coin_cp", 0)) > 0:
			names.append(_fill(String(tx.get("loot_coin", "{coin}")), {"coin": str(int(res["coin_cp"]))}))
		by_slot[sk] = {"used": tick, "item_ids": ids, "hoard": hoard}
		var line := _fill(String(tx.get("loot_found", "{items}")), tok).replace("{items}", ", ".join(names)) if not names.is_empty() \
			else String(tx.get("loot_nothing", ""))
		return {"ok": true, "kind": hook, "item_ids": ids, "coin_cp": int(res.get("coin_cp", 0)), "text": line, "hoard": hoard}
	var said := text_for(design, st)
	var first := not by_slot.has(sk)
	if first:
		by_slot[sk] = {"used": tick}
	return {"ok": true, "kind": hook, "lines": said["lines"], "title": said["title"], "journal": first,
		"text": " ".join(said["lines"]), "leads_to": String(poi.get("leads_to", "none"))}


func export_state_dict() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = export_state_dict_q115()
	ValleyLife.QE("poi_hooks.export_state_dict", _qt)
	return _qr


func export_state_dict_q115() -> Dictionary:
	return {"format": "realm-poi-hooks/1", "claims": claims.duplicate(true)}


func import_state_dict(d: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	import_state_dict_q115(d)
	ValleyLife.QE("poi_hooks.import_state_dict", _qt)


func import_state_dict_q115(d: Dictionary) -> void:
	claims = (d.get("claims", {}) as Dictionary).duplicate(true)


# ------------------------------------------------------------------ the valley's controller

static func design_of(valley: Node) -> Object:
	var _qt := ValleyLife.QB()
	var _qr: Object = design_of_q115(valley)
	ValleyLife.QE("poi_hooks.design_of", _qt)
	return _qr


static func design_of_q115(valley: Node) -> Object:
	if valley == null or not is_instance_valid(valley):
		return null
	var w: Variant = valley.get(&"world")
	var reg: Variant = (w as Object).get(&"region") if w is Object and is_instance_valid(w) else null
	return (reg as Object).get(&"design") if reg is Object and is_instance_valid(reg) else null


static func of(valley: Node) -> PoiHooks:
	var _qt := ValleyLife.QB()
	var _qr: PoiHooks = of_q115(valley)
	ValleyLife.QE("poi_hooks.of", _qt)
	return _qr


static func of_q115(valley: Node) -> PoiHooks:
	var n := valley.get_node_or_null(NODE_NAME)
	if n is PoiHooks:
		return n as PoiHooks
	var ph := PoiHooks.new()
	ph.name = NODE_NAME
	ph.host = valley
	valley.add_child(ph)
	return ph


## The interact key's hook: false at once with the region off or no place's hook in reach.
static func interact(valley: Node, pos: Vector3) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = interact_q115(valley, pos)
	ValleyLife.QE("poi_hooks.interact", _qt)
	return _qr


static func interact_q115(valley: Node, pos: Vector3) -> bool:
	var design := design_of(valley)
	if design == null:
		return false
	var st := find(design, pos)
	if st.is_empty():
		return false
	var slot := int(valley.get(&"local_slot"))
	var ledger: ItemLedger = ValleyEconomyBinding.of(valley).ledger()
	var session: Variant = valley.get(&"session")
	var ai: Variant = valley.get(&"ai_director")
	var clock: Variant = (ai as Object).get(&"clock") if ai is Object and is_instance_valid(ai) else null
	var tick := 0
	if clock is ValleyClock:
		tick = (clock as ValleyClock).day() * 1440 + (clock as ValleyClock).minute_of_day()
	var res := of(valley).use(design, st, slot, ledger, tick)
	var hud: Variant = valley.get(&"hud")
	if hud is Object and (hud as Object).has_method(&"show_toast") and String(res.get("text", "")) != "":
		(hud as Object).call(&"show_toast", String(res["text"]))
	if bool(res.get("journal", false)) and session is Object:
		var surf: Variant = (session as Object).get(&"surfaces")
		if surf is Object and (surf as Object).call(&"has_player", slot):
			(surf as Object).call(&"submit", slot, &"add_journal", {"kind": &"road", "title": String(res["title"]), "body": String(res["text"])})
			(surf as Object).call(&"flush")
	return true
