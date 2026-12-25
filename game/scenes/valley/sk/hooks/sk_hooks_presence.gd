extends SkHooks
## Cloud SK: the presence skills' uses in the walked valley (learning by doing). See docs/cloud/sk/DESIGN.md and
## docs/cloud/sk/reach/presence.md.
##
##   charm       "charm_attitude"  a Charm, Bribe or Threaten choice in talk (DialogueService.last_attitude, polled):
##                                 4 XP a try, 14 when it works; one counted try per resident a day, 8 a day in all
##               "charm_court"     a courting walk or gift (SIM court_npc after it ran; a gift by its price)
##   leadership  "band_hire"       a member joins the war band (WarBand.member_joined; a hire costs coin)
##               "band_order"      an order shouted (WarBand.order_given): half an XP a member in a quiet yard, three
##                                 times that while the band is shaken (a fight); 12 counted a day
##               "band_rally"      a routed band rallied by the shout (order_given rec.rallied)
##   trade       "market_sell"     a sale at the stall (ValleySurfaces sell; XP by the copper, 600 a day count)
##               "market_buy"      a purchase at the stall (ValleySurfaces buy; XP by the copper, 600 a day count)
##               "station_sell"    a piece sold to a craft buyer (SIM station_sell; XP by its price; the buyer's own
##                                 day cap bounds it)
##
## The module also hands the session's book to the systems where presence perks act (derived, never saved): the
## stall's prices (ValleySurfaces.skill_book), talk (DialogueService.skill_book), the war band (WarBand.skill_book).
## Courting (ValleyFamily) and the craft buyers (StationCraft) find the book on the session themselves.

const ATTRIBUTE := "presence"
const ATTITUDE_TRIES_PER_DAY := 8
const ORDERS_PER_DAY := 12

const TRADE_CP_PER_DAY := 600

var _band: WarBand = null
var _seen_attitude := -1
var _day := -1
var _attitude_npcs: Dictionary = {}     # npc Person id -> true (counted today)
var _attitude_tries := 0
var _orders := 0
var _trade_cp := 0


func _on_bind() -> void:
	var zzt := Time.get_ticks_usec()
	_band = null
	zzt = LoadTrace.zz(zzt, "sk_hooks_presence.gd _on_bind:38")
	_seen_attitude = -1
	zzt = LoadTrace.zz(zzt, "sk_hooks_presence.gd _on_bind:39")
	on_command(&"buy", _on_buy)
	zzt = LoadTrace.zz(zzt, "sk_hooks_presence.gd _on_bind:40")
	on_command(&"sell", _on_sell)
	zzt = LoadTrace.zz(zzt, "sk_hooks_presence.gd _on_bind:41")
	on_sim(&"station_sell", _on_station_sell)
	zzt = LoadTrace.zz(zzt, "sk_hooks_presence.gd _on_bind:42")
	on_sim(&"court_npc", _on_court)
	zzt = LoadTrace.zz(zzt, "sk_hooks_presence.gd _on_bind:43")
	_wire()


func _on_unbind() -> void:
	var zzt := Time.get_ticks_usec()
	_drop_band()


func tick(_lv: Node, _dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_wire()
	zzt = LoadTrace.zz(zzt, "sk_hooks_presence.gd tick:52")
	_poll_attitude()


# ------------------------------------------------------------------ handing the book to the consumers

func _wire() -> void:
	var zzt := Time.get_ticks_usec()
	var s := session()
	zzt = LoadTrace.zz(zzt, "sk_hooks_presence.gd _wire:59")
	if s == null or book == null:
		return
	zzt = LoadTrace.zz(zzt, "sk_hooks_presence.gd _wire:61")
	if s.surfaces != null and s.surfaces.skill_book != book:
		s.surfaces.skill_book = book
	zzt = LoadTrace.zz(zzt, "sk_hooks_presence.gd _wire:63")
	var svc: Object = s.deeds.dialogue if s.deeds != null else null
	zzt = LoadTrace.zz(zzt, "sk_hooks_presence.gd _wire:64")
	if svc != null and svc.get(&"skill_book") != book:
		svc.set(&"skill_book", book)
		_seen_attitude = int(svc.get(&"attitude_seq"))
	# The band is made by the valley's war band on first use; never made here.
	zzt = LoadTrace.zz(zzt, "sk_hooks_presence.gd _wire:68")
	var b: WarBand = s.get_meta(WarBandSave.META) as WarBand if s.has_meta(WarBandSave.META) else null
	zzt = LoadTrace.zz(zzt, "sk_hooks_presence.gd _wire:69")
	if b != null and b.skill_book != book:
		b.skill_book = book
	zzt = LoadTrace.zz(zzt, "sk_hooks_presence.gd _wire:71")
	if b != _band:
		_drop_band()
		_band = b
		if _band != null:
			_band.member_joined.connect(_on_member_joined)
			_band.order_given.connect(_on_order)


func _drop_band() -> void:
	var zzt := Time.get_ticks_usec()
	if _band != null:
		if _band.member_joined.is_connected(_on_member_joined):
			_band.member_joined.disconnect(_on_member_joined)
		if _band.order_given.is_connected(_on_order):
			_band.order_given.disconnect(_on_order)
	zzt = LoadTrace.zz(zzt, "sk_hooks_presence.gd _drop_band:85")
	_band = null


## The day's caps start over at each new day of the valley's clock.
func _roll_day() -> void:
	var zzt := Time.get_ticks_usec()
	var s := session()
	zzt = LoadTrace.zz(zzt, "sk_hooks_presence.gd _roll_day:91")
	var d := int(s.surfaces.world_hour) / 24 if s != null and s.surfaces != null else 0
	zzt = LoadTrace.zz(zzt, "sk_hooks_presence.gd _roll_day:92")
	if d != _day:
		_day = d
		_attitude_npcs.clear()
		_attitude_tries = 0
		_orders = 0
		_trade_cp = 0


# ------------------------------------------------------------------ charm

func _poll_attitude() -> void:
	var zzt := Time.get_ticks_usec()
	var s := session()
	zzt = LoadTrace.zz(zzt, "sk_hooks_presence.gd _poll_attitude:104")
	var svc: Object = s.deeds.dialogue if s != null and s.deeds != null else null
	zzt = LoadTrace.zz(zzt, "sk_hooks_presence.gd _poll_attitude:105")
	if svc == null:
		return
	zzt = LoadTrace.zz(zzt, "sk_hooks_presence.gd _poll_attitude:107")
	var seq := int(svc.get(&"attitude_seq"))
	zzt = LoadTrace.zz(zzt, "sk_hooks_presence.gd _poll_attitude:108")
	if seq == _seen_attitude:
		return
	zzt = LoadTrace.zz(zzt, "sk_hooks_presence.gd _poll_attitude:110")
	_seen_attitude = seq
	zzt = LoadTrace.zz(zzt, "sk_hooks_presence.gd _poll_attitude:111")
	var la: Dictionary = svc.get(&"last_attitude")
	zzt = LoadTrace.zz(zzt, "sk_hooks_presence.gd _poll_attitude:112")
	var store: Object = svc.get(&"store")
	zzt = LoadTrace.zz(zzt, "sk_hooks_presence.gd _poll_attitude:113")
	if la.is_empty() or store == null or int(store.call(&"slot_of", int(la.get("player", 0)))) != slot:
		return
	zzt = LoadTrace.zz(zzt, "sk_hooks_presence.gd _poll_attitude:115")
	_roll_day()
	zzt = LoadTrace.zz(zzt, "sk_hooks_presence.gd _poll_attitude:116")
	var npc := int(la.get("npc", 0))
	zzt = LoadTrace.zz(zzt, "sk_hooks_presence.gd _poll_attitude:117")
	if _attitude_npcs.has(npc) or _attitude_tries >= ATTITUDE_TRIES_PER_DAY:
		return
	zzt = LoadTrace.zz(zzt, "sk_hooks_presence.gd _poll_attitude:119")
	_attitude_npcs[npc] = true
	zzt = LoadTrace.zz(zzt, "sk_hooks_presence.gd _poll_attitude:120")
	_attitude_tries += 1
	zzt = LoadTrace.zz(zzt, "sk_hooks_presence.gd _poll_attitude:121")
	use("charm_attitude", 3.5 if bool(la.get("ok", false)) else 1.0)


func _on_court(cmd: GameCommand, res: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if not bool(res.get("ok", false)):
		return
	zzt = LoadTrace.zz(zzt, "sk_hooks_presence.gd _on_court:127")
	use("charm_court", 1.0 + float(int(cmd.args.get("gift_value_cp", 0))) / 20.0)


# ------------------------------------------------------------------ leadership

func _on_member_joined(p_slot: int, _m: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if p_slot == slot:
		use("band_hire")


func _on_order(p_slot: int, _order: String, rec: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if p_slot != slot or not bool(rec.get("ok", false)):
		return
	zzt = LoadTrace.zz(zzt, "sk_hooks_presence.gd _on_order:140")
	if bool(rec.get("rallied", false)):
		use("band_rally")
	zzt = LoadTrace.zz(zzt, "sk_hooks_presence.gd _on_order:142")
	_roll_day()
	zzt = LoadTrace.zz(zzt, "sk_hooks_presence.gd _on_order:143")
	if _orders >= ORDERS_PER_DAY:
		return
	zzt = LoadTrace.zz(zzt, "sk_hooks_presence.gd _on_order:145")
	_orders += 1
	zzt = LoadTrace.zz(zzt, "sk_hooks_presence.gd _on_order:146")
	var in_fight := _band != null and _band.morale_state(slot) != "steady"
	zzt = LoadTrace.zz(zzt, "sk_hooks_presence.gd _on_order:147")
	use("band_order", float(int(rec.get("members", 0))) * (1.5 if in_fight else 0.5))


# ------------------------------------------------------------------ trade

func _trade_amount(cp: int) -> float:
	var zzt := Time.get_ticks_usec()
	_roll_day()
	zzt = LoadTrace.zz(zzt, "sk_hooks_presence.gd _trade_amount:154")
	var counted := mini(maxi(0, TRADE_CP_PER_DAY - _trade_cp), maxi(0, cp))
	zzt = LoadTrace.zz(zzt, "sk_hooks_presence.gd _trade_amount:155")
	_trade_cp += counted
	zzt = LoadTrace.zz(zzt, "sk_hooks_presence.gd _trade_amount:156")
	return float(counted)


func _on_buy(_rec: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var s := session()
	zzt = LoadTrace.zz(zzt, "sk_hooks_presence.gd _on_buy:161")
	var amt := _trade_amount(s.surfaces.last_trade_cp if s != null and s.surfaces != null else 0)
	zzt = LoadTrace.zz(zzt, "sk_hooks_presence.gd _on_buy:162")
	if amt > 0.0:
		use("market_buy", amt)


func _on_sell(_rec: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var s := session()
	zzt = LoadTrace.zz(zzt, "sk_hooks_presence.gd _on_sell:168")
	var amt := _trade_amount(s.surfaces.last_trade_cp if s != null and s.surfaces != null else 0)
	zzt = LoadTrace.zz(zzt, "sk_hooks_presence.gd _on_sell:169")
	if amt > 0.0:
		use("market_sell", amt)


func _on_station_sell(_cmd: GameCommand, res: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var inner: Dictionary = res.get("result") as Dictionary if res.get("result") is Dictionary else res
	zzt = LoadTrace.zz(zzt, "sk_hooks_presence.gd _on_station_sell:175")
	if not bool(inner.get("ok", res.get("ok", false))):
		return
	zzt = LoadTrace.zz(zzt, "sk_hooks_presence.gd _on_station_sell:177")
	var price := int(inner.get("price_cp", 0))
	zzt = LoadTrace.zz(zzt, "sk_hooks_presence.gd _on_station_sell:178")
	if price > 0:
		use("station_sell", float(price))
