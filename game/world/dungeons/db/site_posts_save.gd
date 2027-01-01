class_name SitePostsSave
extends RefCounted
## Cloud DB: what is kept of a site's things to decide (docs/cloud/db/POSTS.md): the optional shared set `posts` of a site
## in SiteDungeonSave (DUNG[255]; written only when it holds something, so an older save stays byte-equal). Its tags:
##   paid:<room>          the plate has its weight, the dish its light: the prize lies open
##   pried:<room>         the prize was taken by force: it lies open, and the noise was heard
##   dark:L<nn>           the fires of that level are out for good
##   rest:L<nn>:<k>       the k-th rest by that level's fire (its watch has come)
##   fill:L<nn>:s<slot>:<n>  the n-th time the hearth of that level filled that player's draughts
##   load:<id>            the stones hung in a place laid out by hand are down (SiteHungLoad)
##   den:<kind>:<how>     what the den asked is settled: trap:hit|miss, riddle:right|wrong
## Written by the bus op site_dungeon_progress, action "post", arg the tag (ValleySession.record_site_dungeon_progress).
## Everything is checked against the plan here: a tag the place does not have, or a price that cannot be paid, is refused.

##   moment:<kind>:<how>  how the place's one great moment stands (SiteMoments)

const Moments := preload("res://world/dungeons/db/site_moments.gd")
const SET := "posts"


static func tags(save: SiteDungeonSave, site_id: String) -> Array:
	return (save.shared.get(site_id, {}) as Dictionary).get(SET, []) as Array if save != null else []


static func has(save: SiteDungeonSave, site_id: String, tag: String) -> bool:
	return tags(save, site_id).has(tag)


static func rests(save: SiteDungeonSave, site_id: String, level: int) -> int:
	var n := 0
	for t: Variant in tags(save, site_id):
		if String(t).begins_with("rest:L%02d:" % level):
			n += 1
	return n


static func filled(save: SiteDungeonSave, site_id: String, level: int, slot: int) -> int:
	return tags(save, site_id).filter(func(t: Variant) -> bool: return String(t).begins_with("fill:L%02d:s%d:" % [level, slot])).size()


static func fill_key(save: SiteDungeonSave, site_id: String, level: int, slot: int) -> String:
	return "fill:L%02d:s%d:%d" % [level, slot, filled(save, site_id, level, slot) + 1]


static func watch_key(level: int, k: int) -> String:
	return "watch:L%02d:%d" % [level, k]


## How the den's question was settled ("" while it stands).
static func den_said(save: SiteDungeonSave, site_id: String) -> String:
	for t: Variant in tags(save, site_id):
		if String(t).begins_with("den:"):
			return String(t).get_slice(":", 2)
	return ""


## The thing of the pack `slot` could leave as a weight: the least of what is heavy enough and is neither worn, nor on
## the quick bar, nor one of a kind, nor somebody else's keepsake. Null when there is none.
static func weight_of(session: Object, slot: int) -> ItemModel:
	var led := SiteLoot.ledger_of(session, slot)
	if led == null:
		return null
	var st := led.slot_state(slot)
	var kept := {}
	for v: Variant in (st.get("equipment", {}) as Dictionary).values():
		kept[int(v)] = true
	for c: Variant in led.quickbar(slot):
		if c is Dictionary:
			kept[int((c as Dictionary).get("item_id", 0))] = true
	var best: ItemModel = null
	var worth := INF
	for it: ItemModel in led.list_items(slot):
		if it.weight_kg < float(SitePosts.rules("price").get("plate_kg", 0.4)) or kept.has(it.item_id) or it.promoted \
				or String(SiteLootGrant.meta(it).get("cls", "")) in ["unique", "keepsake", "tool", "history", "trophy"]:
			continue
		var w := float(it.craft_profile.get("value", 0.5))
		if w < worth:
			worth = w
			best = it
	return best


static func _no(why: String) -> Dictionary:
	return {ok = false, first = false, events = [], why = why}


static func apply(session: Object, save: SiteDungeonSave, slot: int, site_id: String, tag: String, plan: Dictionary, near: Dictionary = {}) -> Dictionary:
	if save == null or not SiteDungeonSave.is_valid_slot(slot) or plan.is_empty():
		return _no("no_place")
	var posts := SitePosts.of(plan)
	var parts := tag.split(":")
	if parts.size() < 2:
		return _no("no_such_post")
	if has(save, site_id, tag):
		return {ok = true, first = false, events = []}
	var out := {ok = true, first = true, events = ["post"], post = {}}
	match parts[0]:
		"moment":
			return Moments.apply(session, save, slot, site_id, parts, plan, near)
		"paid", "pried":
			var p := price_of(posts, parts[1])
			if p.is_empty() or String(p.kind) == "sleeper":
				return _no("no_such_post")
			if open(save, site_id, parts[1]):
				return _no("open_already")
			if parts[0] == "paid" and String(p.kind) == "plate":
				var it := weight_of(session, slot)
				if it == null:
					return _no("nothing_to_leave")
				var led := SiteLoot.ledger_of(session, slot)
				if led.remove_item(slot, it.item_id) == null:
					return _no("nothing_to_leave")
				out.post = {thing = it.display_name, item_id = it.item_id}
			elif parts[0] == "paid":
				_add(save, site_id, "dark:L%02d" % int(p.level))
		"rest":
			var lv := int(parts[1].trim_prefix("L"))
			if parts.size() != 3 or not (posts.rests as Array).any(func(r: Dictionary) -> bool: return int(r.level) == lv):
				return _no("no_such_post")
			var n := rests(save, site_id, lv)
			if n >= SitePosts.times_of(posts, lv) or int(parts[2]) != n + 1:
				return _no("burnt_out")
		"fill":
			var fl := int(parts[1].trim_prefix("L"))
			if parts.size() != 4 or not SitePosts.is_hearth(posts, fl) or tag != fill_key(save, site_id, fl, slot) or filled(save, site_id, fl, slot) > DelveRecord.falls(save, slot, site_id):
				return _no("no_such_post")
		"load":
			if not (posts.get("loads", []) as Array).any(func(l: Dictionary) -> bool: return String(l.id) == parts[1]):
				return _no("no_such_post")
		"den":
			var den: Dictionary = posts.den
			if parts.size() != 3 or den.is_empty() or String(den.kind) != parts[1] or den_said(save, site_id) != "":
				return _no("no_such_post")
			if parts[1] == "riddle" and parts[2] == "right":
				var pk := DbBossBook.boss_pack(plan)
				var r := save.end_boss(slot, site_id, "riddle", SiteDungeonSave.pack_key(pk), false, "", plan) if not pk.is_empty() else _no("no_boss")
				if not bool(r.ok):
					return _no("settled_already")
				out.events = r.events
				DbBossEnd._history(session, {"tick": DbBossEnd.tick(session), "slot": slot, "settlement_id": SiteDungeonStory._near_id(near),
					"deed_kind": "site_dungeon_boss_ending", "source": "db_posts", "site_id": site_id, "ending": "riddle", "tag": "riddle",
					"text": SitePosts.line("den/riddle/told")})
			elif not (parts[2] in ["hit", "miss", "wrong"]):
				return _no("no_such_post")
		_:
			return _no("no_such_post")
	_add(save, site_id, tag)
	return out


static func price_of(posts: Dictionary, room: String) -> Dictionary:
	for p: Dictionary in posts.get("price", []):
		if String(p.room) == room:
			return p
	return {}


## Whether the prize of `room` lies open (paid for, or pried).
static func open(save: SiteDungeonSave, site_id: String, room: String) -> bool:
	return has(save, site_id, "paid:" + room) or has(save, site_id, "pried:" + room)


static func _add(save: SiteDungeonSave, site_id: String, tag: String) -> void:
	var st := save._site(site_id)
	if not st.has(SET):
		st[SET] = []
	SiteDungeonSave._add(st[SET], tag)


## The place has changed hands: who lives there now has his own fires, weights and questions.
static func forget(st: Dictionary) -> void:
	st.erase(SET)
