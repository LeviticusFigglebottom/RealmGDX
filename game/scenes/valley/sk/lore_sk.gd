class_name LoreSk
extends RefCounted
## Cloud SK, part lore: how the lore skills' consumers (medicine, stewardship, elements, mysteries) find the skill
## book without making one. SkillBook.of registers a book on first ask; a consumer only reads, so a session with no
## book (a unit test's GameSession, a rig with no session) gets null and every perk reads as none (the key's identity).


## The session's skill book if the walked valley's bridge registered one, else null. `session`: a ValleySession or
## anything with a `game_session` (duck-typed, as SkillBook.of).
static func book(session: Object) -> SkillBook:
	if not is_instance_valid(session):
		return null
	var gs: GameSession = session.get(&"game_session") as GameSession
	if not is_instance_valid(gs):
		return null
	return gs.get_subsystem(SkillBook.SUB_NAME) as SkillBook


## `key` for `slot` at `scope` from `b`, or `ident` when there is no book.
static func fx(b: SkillBook, slot: int, key: String, ident: float, scope := "self") -> float:
	return b.fx(slot, key, scope) if b != null and slot >= 0 else ident
