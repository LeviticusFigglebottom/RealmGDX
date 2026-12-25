extends SkHooks
## Cloud SK: the wits skills' uses in the walked valley (learning by doing). See docs/cloud/sk/DESIGN.md and
## docs/cloud/sk/reach/wits.md.
##
##   roguery      a stall theft (ValleyDeeds.deed_recorded, Theft/stall): got away unnamed "lift_unseen", named
##                "lift_seen" (five lifts a day teach); a fence sale (UnderworldSim ledger, kind fence_sale, by the
##                coppers paid) "fence_sale"; a syndicate job paid (a contract completed) "syndicate_job"
##   scouting     map cells first seen (MapKnowledge.revealed_cells) "fog_cells"; a wild place found (the
##                discovery journal line) "place_found"; a road meeting logged (WildEncounterLog seq) "road_met",
##                six a day
##   tactics      a battle closed on the field (ValleyBattle.history, the instanced battle or a siege's assault)
##                "battle_fought"; an order shouted to the war band while a battle is on (WarBand.order_given)
##                "band_order", ten a day
##   engineering  the homestead's SIM commands: homestead_start "build_plan", homestead_deliver "build_stage",
##                homestead_furnish "build_furnish"; a siege's assault held on the walls "wall_defence"; gear mended
##                from real wear (repair_item, by the hits restored) "repair_mend", three a day
##
## Bounds: lifts 5 a day, road meetings 6 a day, orders 10 a day; fog cells are finite (the map), places once each,
## battles by the Chronicle's own pace. Baselines are taken on bind (a load counts nothing old).

const ATTRIBUTE := "wits"
const LIFTS_PER_DAY := 5
const MEETS_PER_DAY := 6
const ORDERS_PER_DAY := 10
const REPAIRS_PER_DAY := 3
const TICKS_PER_DAY := 1440

var last_uses: Array = []          # tests: [{source, amount, gained}] newest last (at most 16)

var _deeds_bound: Object = null
var _band_bound: Object = null
var _fog_seen := -1
var _tx_seen := -1
var _jobs_seen := -1
var _meet_seq := -1
var _battles_seen := -1
var _day := -1
var _per_day: Dictionary = {}      # source -> uses counted today


func _on_bind() -> void:
	_fog_seen = -1
	_tx_seen = -1
	_jobs_seen = -1
	_meet_seq = -1
	_battles_seen = -1
	_bind_signals()
	on_command(&"add_journal", _on_journal)
	on_sim(&"homestead_start", _on_build.bind("build_plan"))
	on_sim(&"homestead_deliver", _on_build.bind("build_stage"))
	on_sim(&"homestead_furnish", _on_build.bind("build_furnish"))
	on_sim(&"repair_item", _on_repair)
	on_sim(&"station_mend", _on_repair)


func _on_unbind() -> void:
	if _deeds_bound != null and is_instance_valid(_deeds_bound) and _deeds_bound.is_connected(&"deed_recorded", _on_deed):
		_deeds_bound.disconnect(&"deed_recorded", _on_deed)
	if _band_bound != null and _band_bound.is_connected(&"order_given", _on_order):
		_band_bound.disconnect(&"order_given", _on_order)
	_deeds_bound = null
	_band_bound = null


## The deeds and the war band may be made after the bind (or swapped by a load): (re)connected when they change.
func _bind_signals() -> void:
	var s := session()
	if s == null:
		return
	var d: Object = s.get(&"deeds") as Object
	if d != null and d != _deeds_bound and d.has_signal(&"deed_recorded"):
		if _deeds_bound != null and is_instance_valid(_deeds_bound) and _deeds_bound.is_connected(&"deed_recorded", _on_deed):
			_deeds_bound.disconnect(&"deed_recorded", _on_deed)
		_deeds_bound = d
		d.connect(&"deed_recorded", _on_deed)
	var band: WarBand = WarBandSave.band_of(s)
	if band != null and band != _band_bound:
		if _band_bound != null and _band_bound.is_connected(&"order_given", _on_order):
			_band_bound.disconnect(&"order_given", _on_order)
		_band_bound = band
		band.order_given.connect(_on_order)


func _today() -> int:
	var s := session()
	if s == null or s.chronicle == null:
		return 0
	return int(s.chronicle.call(&"get_tick")) / TICKS_PER_DAY


## Counts one use of `key` today; false when the day's `per_day` are spent (0: no cap).
func _allow(key: String, per_day: int) -> bool:
	var d := _today()
	if d != _day:
		_day = d
		_per_day.clear()
	if per_day <= 0:
		return true
	var n := int(_per_day.get(key, 0))
	if n >= per_day:
		return false
	_per_day[key] = n + 1
	return true


func _learn(source_id: String, amount: float) -> Dictionary:
	var r := use(source_id, amount)
	last_uses.append({"source": source_id, "amount": amount, "gained": float(r.get("gained", 0.0))})
	if last_uses.size() > 16:
		last_uses.remove_at(0)
	return r


# ------------------------------------------------------------------ roguery

func _on_deed(rec: Dictionary) -> void:
	if int(rec.get("slot", -1)) != slot or String(rec.get("kind", "")) != "Theft" or not (String(rec.get("subkind", "")) in ["stall", "purse"]):
		return
	# Both kinds of lift share the day's five (a thief who is always caught still learns, a little).
	if not _allow("lift", LIFTS_PER_DAY):
		return
	var unseen := not bool(rec.get("identified", true)) or (rec.get("witnesses", []) as Array).is_empty()
	_learn("lift_unseen" if unseen else "lift_seen", 1.0)


func _poll_underworld() -> void:
	var s := session()
	var c: CcSession = s.get(&"hub_cc") as CcSession if s != null else null
	if c == null or c.underworld == null:
		return
	var led: Array = c.underworld.ledger_by_slot.get(slot, [])
	var top := 0
	for tx_v: Variant in led:
		top = maxi(top, int((tx_v as Dictionary).get("tx_id", 0)))
	if _tx_seen < 0:
		_tx_seen = top
	elif top > _tx_seen:
		for tx_v: Variant in led:
			var tx: Dictionary = tx_v
			if int(tx.get("tx_id", 0)) > _tx_seen and String(tx.get("kind", "")) == "fence_sale":
				_learn("fence_sale", float(int(tx.get("payout_cp", 0))))
		_tx_seen = top
	var done := 0
	for c_v: Variant in (c.underworld.contracts_by_slot.get(slot, []) as Array):
		if String((c_v as Dictionary).get("status", "")) == "completed":
			done += 1
	if _jobs_seen < 0:
		_jobs_seen = done
	elif done > _jobs_seen:
		for _i in done - _jobs_seen:
			_learn("syndicate_job", 1.0)
		_jobs_seen = done


# ------------------------------------------------------------------ scouting

func _on_journal(rec: Dictionary) -> void:
	var args: Dictionary = rec.get("args", {})
	if StringName(args.get("kind", &"")) == &"discovery":
		_learn("place_found", 1.0)


func _poll_scouting() -> void:
	var s := session()
	if s == null:
		return
	var mk := MapKnowledge.of(s)
	if mk != null:
		var cells := mk.revealed_cells(slot)
		if _fog_seen < 0 or cells < _fog_seen:
			_fog_seen = cells
		elif cells > _fog_seen:
			_learn("fog_cells", float(cells - _fog_seen))
			_fog_seen = cells
	var wl := WildEncounterLog.of(s)
	if wl != null:
		var seq := int(wl.slot(slot).get("seq", 1))
		if _meet_seq < 0 or seq < _meet_seq:
			_meet_seq = seq
		elif seq > _meet_seq:
			for _i in seq - _meet_seq:
				if _allow("road_met", MEETS_PER_DAY):
					_learn("road_met", 1.0)
			_meet_seq = seq


# ------------------------------------------------------------------ tactics

func _battle() -> ValleyBattle:
	var n: Node = lv.get_node_or_null(NodePath(ValleyBattle.NODE_NAME)) if lv != null and is_instance_valid(lv) else null
	return n as ValleyBattle


func _poll_battles() -> void:
	var vb := _battle()
	if vb == null:
		return
	var h: Array = vb.history
	if _battles_seen < 0 or h.size() < _battles_seen:
		_battles_seen = h.size()
		return
	for i in range(_battles_seen, h.size()):
		var e: Dictionary = h[i]
		var outcome := String(e.get("outcome", ""))
		if outcome.begins_with("abandoned"):
			continue
		# Won counts most, then lost (a hard lesson), then undecided; each kill by you or your band adds a tenth.
		var f := 1.0 if outcome == "ours" else (0.7 if outcome == "theirs" else 0.4)
		f += 0.1 * float(int(e.get("player_kills", 0)) + int(e.get("band_kills", 0)))
		_learn("battle_fought", f)
		if String(e.get("why", "")) == "siege_assault" and outcome == "ours" and _siege_side() == "town":
			_learn("wall_defence", 1.0)
	_battles_seen = h.size()


## The side the slot took in the town's siege ("town" on the walls, "besiegers"), "" with no siege.
func _siege_side() -> String:
	var st: Variant = ValleySiege.state_of(session())
	if st == null:
		return ""
	return String(((st as Object).call(&"slot_state", slot) as Dictionary).get("sided", ""))


func _on_order(order_slot: int, _order: String, rec: Dictionary) -> void:
	if order_slot != slot or not bool(rec.get("ok", false)):
		return
	var vb := _battle()
	if vb == null or not vb.is_active():
		return                                   # orders shouted in peace teach nothing
	if _allow("band_order", ORDERS_PER_DAY):
		_learn("band_order", 1.0)


# ------------------------------------------------------------------ engineering

func _on_build(_cmd: GameCommand, result: Dictionary, source_id: String) -> void:
	if bool(result.get("ok", false)):
		_learn(source_id, 1.0)


## A repair: XP by the durability hits it restored (ItemModel writes "(<before> -> <after> hits)" in its history).
func _on_repair(cmd: GameCommand, result: Dictionary) -> void:
	if not bool(result.get("ok", false)) or String(cmd.args.get("by", "self")) != "self":     # the smith's mending teaches him nothing
		return
	var s := session()
	var led: ItemLedger = s.m9_world.item_ledger if s != null and s.m9_world != null else null
	var it: ItemModel = led.get_item(slot, int(cmd.args.get("item_id", 0))) if led != null else null
	if it == null or it.history.is_empty():
		return
	var ev: Dictionary = it.history[it.history.size() - 1]
	var det := String(ev.get("details", ""))
	if String(ev.get("kind", "")) != "repaired" or not det.contains(" -> "):
		return
	var nums := det.get_slice("(", det.get_slice_count("(") - 1).replace(" hits)", "").split(" -> ")
	var mended := int(nums[1]) - int(nums[0]) if nums.size() == 2 else 0
	if mended > 0 and _allow("repair_mend", REPAIRS_PER_DAY):
		_learn("repair_mend", float(mended))


# ------------------------------------------------------------------ the frame

func tick(_lv: Node, _dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if book == null:
		return
	zzt = LoadTrace.zz(zzt, "sk_hooks_wits.gd tick:265")
	_bind_signals()
	zzt = LoadTrace.zz(zzt, "sk_hooks_wits.gd tick:266")
	_poll_underworld()
	zzt = LoadTrace.zz(zzt, "sk_hooks_wits.gd tick:267")
	_poll_scouting()
	zzt = LoadTrace.zz(zzt, "sk_hooks_wits.gd tick:268")
	_poll_battles()
