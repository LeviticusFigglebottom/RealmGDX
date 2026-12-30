class_name DelveBotPosts
extends RefCounted
## How a proof bot meets what a dungeon asks him to decide (docs/cloud/db/POSTS.md), by his skill (bots.json `posts` of a
## skill): creep (takes a sleeper's chest low instead of fighting him first), pay (gives the weight or the light instead of
## prying), round (comes at a held room by its other door), rest_at (the share of his health under which he rests by a fire
## he has seen), den (heeds what a den asks at all), riddle (answers it well). He uses the player's own points through
## ValleySiteDungeons.use_point, and does to himself what the valley does to the player (SitePostsLive.after_use).
## Each thing he did is in the row's `posts`.

var bot: DelveBot
var P: Dictionary = {}
var R: SiteRng                        # a draw of its own: what he decides here does not shift his luck in a fight
var _will: Dictionary = {}            # what he has made up his mind about: key -> bool
var _done: Dictionary = {}            # what he has tried


func _init(p_bot: DelveBot) -> void:
	bot = p_bot
	P = bot.skill.get("posts", {})
	R = SiteRng.new(bot.R.seed, bot.R.key ^ 0x0B057)


func live() -> SitePostsLive:
	return SitePostsLive.here(bot.sd.state(bot.slot))


func _wants(key: String, what: String) -> bool:
	if not _will.has(key):
		_will[key] = R.chance(float(P.get(what, 0.0)))
	return bool(_will[key])


func _note(what: String) -> void:
	(bot.out.posts as Array).append(what)


func _seen(room: String) -> bool:
	return ((bot.mem[bot.level] as Dictionary).visited as Dictionary).has(room)


## A chest with a price is his to think about, not the next thing to open.
func asks(id: String) -> bool:
	var pl := live()
	return pl != null and pl.asks(id)


## A sleeper whose chest he means to take low is let sleep until he has it.
func lets_sleep(id: String) -> bool:
	var pl := live()
	if pl == null:
		return false
	for s: Dictionary in pl.laid.sleepers:
		if String(s.id) == id and not pl.taken(String(s.room)) and not _done.has("prize:" + String(s.room)):
			return _wants("creep:%d:%s" % [bot.level, s.room], "creep")
	var den: Dictionary = pl.laid.den
	return not den.is_empty() and String(den.id) == id and _den_open(pl)


func _den_open(pl: SitePostsLive) -> bool:
	return _seen(String(pl.laid.den.from)) and not _done.has("den") and _wants("den", "den")


## The next thing of these worth doing here. True when he did something.
func step() -> bool:
	var pl := live()
	if pl == null:
		return false
	for id: String in pl.points:
		var p: Dictionary = pl.points[id]
		var room := String(p.room)
		if not _seen(room):
			continue
		match String(p.kind):
			"prize":
				if not pl.taken(room) and not _done.has("prize:" + room) and _prize(pl, id, p):
					return true
			"rest":
				if not _done.has("rest:%d" % bot.level) and bot._frac() < float(P.get("hearth_at" if pl.hearth() else "rest_at", P.get("rest_at", 0.0))) and not pl.hunted() and _rest(pl, id):
					return true
	for h: Dictionary in pl.laid.held:
		var key := "held:" + String(h.room)
		if _done.has(key) or _seen(String(h.room)) or not _seen(String(h.from)):
			continue
		if not _wants(key, "round"):
			_done[key] = true
			_note("held:door")
			continue
		_done[key] = true
		if _round(h):
			_note("held:round")
			return true
	if not (pl.laid.den as Dictionary).is_empty() and _den_open(pl) and not pl._boss().is_empty():
		_done["den"] = true
		return _den(pl)
	return false


## Walks to a point; false when no way leads there, or he was beaten back on it.
func _go(at: Vector3i, low := false) -> bool:
	var fl := bot._flood_from(bot._key_of(bot.hero.global_position))
	var goal := bot._near_key(at, fl)
	if goal == Vector3i(-999, -999, -999):
		return false
	var trips := int(bot.out.deaths) + int(bot.out.retreats)
	if low:
		_low(true)
		bot._pace_k = 0.5
	bot._walk_path(bot._path_to(fl, goal))
	bot._pace_k = 1.0
	return not bot.hero.is_down() and int(bot.out.deaths) + int(bot.out.retreats) == trips


## He fell, or went back up, while he was at it: the level he was on is no longer there.
func _gone(pl: Variant) -> bool:
	return not is_instance_valid(pl) or not (pl as Node).is_inside_tree() or bot.hero.is_down()


func _low(on: bool) -> void:
	bot.hero.command(&"crouch", {"on": on})
	bot._tick(0.05)


func _use(id: String) -> Dictionary:
	var r := bot.sd.use_point(bot.slot, id, bot.pslot, bot.sd.room_at(bot.slot, bot.hero.global_position))
	bot._dirty = true
	return r


func _prize(pl: SitePostsLive, id: String, p: Dictionary) -> bool:
	var room := String(p.room)
	var ask := String(p.ask)
	var use_id := id if bool(p.get("chest", false)) else "p|" + id
	if ask == "sleeper":
		var low := not pl.sleeper(room).is_empty() and _wants("creep:%d:%s" % [bot.level, room], "creep")
		if not low and not pl.sleeper(room).is_empty():
			return false                              # he settles with the sleeper first; the chest comes after
		_done["prize:" + room] = true
		if not _go(p.cell, low):
			_low(false)
			return true
		bot._wait_as("use", (4.0 if low else 1.0) * float(bot.pace.get("use_s", 2.0)))
		if not _gone(pl):
			_note("sleeper:" + ("low" if not pl.sleeper(room).is_empty() else "up") if bool(_use(use_id).ok) else "sleeper:no")
		_low(false)
		return true
	_done["prize:" + room] = true
	if _wants("pay:%d:%s" % [bot.level, room], "pay") and pl.points.has("%s:%s" % [ask, room]):
		if ask == "plate":
			# what he picked up on the way and can spare (his pack is the journey's own, the same for every run)
			DelveLive.grant(bot.session, bot.pslot, [["rope", 1]], "bot|%s|%s" % [bot.site_id, room])
		if not _go((pl.points["%s:%s" % [ask, room]] as Dictionary).cell):
			return true
		bot._wait_as("solve", float(bot.pace.get("read_s", 6.0)))
		if _gone(pl):
			return true
		_note("%s:%s" % [ask, "paid" if bool(_use("p|%s:%s" % [ask, room]).ok) else "poor"])
	else:
		_note(ask + ":pried")
	if _go(p.cell):
		bot._wait_as("use", float(bot.pace.get("use_s", 2.0)))
		if not _gone(pl):
			_use(use_id)
	return true


func _rest(pl: SitePostsLive, id: String) -> bool:
	if pl.wood() <= 0:
		_done["rest:%d" % bot.level] = true
		return false
	if not _go((pl.points[id] as Dictionary).cell):
		return _gone(pl)
	var r := _use("p|" + id)
	if not bool(r.ok):
		return false
	bot.t += float(SitePosts.rules("rest").get("card_s", 8.0))        # behind the card nobody strikes him
	bot._spent["wait"] = float(bot._spent.get("wait", 0.0)) + float(SitePosts.rules("rest").get("card_s", 8.0))
	SitePostsLive.mend(bot.hero.vitals, pl.hearth())
	var give := pl.fills(bot.pslot, func(what: String) -> int: return int(bot.kit.get(what, 0)))
	if not give.is_empty() and not bool(pl._send(bot.pslot, "post", SitePostsSave.fill_key(pl._save(), pl.site_id, pl.level, bot.pslot), {results = [], events = []}).get("ok", false)):
		give = []
	for row: Array in give:
		bot.kit[row[0]] = int(bot.kit.get(row[0], 0)) + int(row[1])
		bot.out.supplies_found = int(bot.out.supplies_found) + int(row[1])
	pl.watch_comes(int(r.act.k), bot.pslot)
	bot.out.downtime_h = float(bot.out.downtime_h) + float(int(r.act.rest)) / 60.0
	_note("rest")
	return true


## To the room the other door of a held room leads from, by a way that does not go through it, then in by that door.
func _round(h: Dictionary) -> bool:
	var room := String(h.room)
	var out := bot._nodes
	var less := out.duplicate()
	for k: Vector3i in bot._room_cells.get(room, []):
		less.erase(k)
	bot._nodes = less
	var fl := bot._flood_from(bot._key_of(bot.hero.global_position))
	var goal := Vector3i.ZERO
	var bd := INF
	for k: Vector3i in bot._room_cells.get(String(h.round), []):
		if (fl.dist as Dictionary).has(k) and float(fl.dist[k]) < bd:
			bd = float(fl.dist[k])
			goal = k
	bot._nodes = out
	if bd == INF:
		return false
	bot._walk_path(bot._path_to(fl, goal))
	if bot.hero.is_down() or bot._cur_room != String(h.round):
		return true
	_low(true)
	bot._pace_k = 0.5
	bot._walk_to(room, bot._flood_from(bot._key_of(bot.hero.global_position)))
	bot._pace_k = 1.0
	_low(false)
	return true


func _den(pl: SitePostsLive) -> bool:
	var kind := String(pl.posts.den.kind)
	var boss := String(pl.laid.den.id)
	match kind:
		"riddle":
			if not pl.points.has("ask") or not _go((pl.points.ask as Dictionary).cell) or pl._boss().is_empty():
				_note("den:riddle:not reached")
				return true
			_use("p|ask")
			bot._wait_as("solve", float(bot.pace.get("read_s", 6.0)) + 15.0)
			var i := 0 if _wants("riddle", "riddle") else 1
			if _gone(pl) or not pl.points.has("answer:%d" % i) or not _go((pl.points["answer:%d" % i] as Dictionary).cell):
				return true
			_use("p|answer:%d" % i)
			_note("den:riddle:" + ("right" if i == 0 else "wrong"))
			if i == 0:                                   # what was kept there is his now
				for id: String in bot._points():
					var mp: Dictionary = bot._points()[id]
					if id.begins_with("reward:") and String(mp.get("room", "")) == String(pl.laid.den.room) and _go(mp.pos):
						bot._wait_as("use", float(bot.pace.get("use_s", 2.0)))
						_use(id)
		"round":
			var gap := "in:" + String(pl.laid.den.room)
			if not pl.points.has(gap) or not _go((pl.points[gap] as Dictionary).cell) or pl._boss().is_empty():
				_note("den:round:not reached")
				return true
			var r := _use("p|" + gap)
			bot._wait_as("walk", float(r.act.seconds))
			bot.hero.global_position = r.act.move
			bot._dirty = true
			bot._refresh()
			bot._enter_room(String(pl.laid.den.room))
			_low(true)
			_note("den:round")
			_strike(boss)
			_low(false)
		"trap":
			# it gets up as he comes in: he runs for the rope before he draws his blade
			bot._ignored[boss] = true
			var there := pl.points.has("rope") and _go((pl.points.rope as Dictionary).cell)
			bot._ignored.erase(boss)
			if not there or pl._boss().is_empty():
				_note("den:trap:not reached")
				return true
			var b := pl._boss()
			pl._call(b, bot.pslot)                      # he shouts: it comes to him by the way under the stone
			var until := bot.t + 20.0
			while bot.t < until and not _gone(pl) and not pl.under() and not bot.hero.is_down() and not pl._boss().is_empty():
				bot._tick(0.05)
				if pl.best.cell_to_world((pl._rec(boss) as Dictionary).cell).distance_to(bot.hero.global_position) < 1.8:
					break
			if _gone(pl) or pl._boss().is_empty():
				return true
			_note("den:trap:" + ("hit" if pl.under() else "miss"))
			_use("p|rope")
			_strike(boss)
	return true


func _strike(id: String) -> void:
	bot._force_id = id
	bot._fight()
	bot._force_id = ""
