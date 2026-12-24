class_name MendRules
extends RefCounted
## Cloud W: the rules of mending worn gear (docs/GAME_PLAN.md: "repair"; docs/CRAFTING.md section 12, condition). The wear
## is the items lane's (ItemModel.apply_wear by every blow, ValleyGear); StationCraft station_mend carries the mending out.
## Numbers and words: data/ai/valley_mend.json.

const DATA := "ai/valley_mend.json"
const PATCHED := "patched"              ## condition key: mended by the owner's own hand (absent on everything else)


static func doc() -> Dictionary:
	var d: Variant = DataRoot.load_json(DATA)
	return d if d is Dictionary else {}


static func word(key: String, a: Dictionary = {}) -> String:
	return String((doc().get("words", {}) as Dictionary).get(key, key)).format(a)


static func share_left(it: ItemModel) -> float:
	return clampf(float(it.condition.get("durability_hits", 0)) / maxf(1.0, float(it.condition.get("max_durability_hits", 1))), 0.0, 1.0)


static func broken(it: ItemModel) -> bool:
	return String(it.condition.get("state", "sound")) == "broken" or int(it.condition.get("durability_hits", 0)) <= 0


static func wants_mending(it: ItemModel) -> bool:
	return it != null and GearCatalog.kind(it) in [&"weapon", &"shield", &"armour"] and not it.craft_spec.has(ValleyGear.LOAN_KEY) and (share_left(it) < 0.995 or eaten(it))


## Rust or worse on it (cloud DB: an ooze's work): the forge takes it off with the mending, as its card says.
static func eaten(it: ItemModel) -> bool:
	return int(it.condition.get("corrosion_steps", 0)) > 0


## A whetstone keeps the edge of a blade in good order; once it is worn, it wants the forge.
static func stone_will_do(it: ItemModel) -> bool:
	return String(it.condition.get("state", "sound")) == "sound"


static func has_stone(led: ItemLedger, slot: int) -> bool:
	return led != null and led.list_items(slot).any(func(i: ItemModel) -> bool: return GearCatalog.use_of(i) == "whet")


## Why a stone will not do for `it` ("" when it will): the words for the player.
static func stone_refusal(led: ItemLedger, slot: int, it: ItemModel) -> String:
	if it != null and share_left(it) < 1.0 and not stone_will_do(it):
		return word("whet_worn")
	return "" if has_stone(led, slot) else word("whet_none")


static func slips_for(it: ItemModel) -> int:
	return int((doc()["slips"] as Dictionary).get(String(it.condition.get("state", "sound")), 1))


## The share of its make a hand (StationCraft.hand_of) can bring a piece back to.
static func reach_of(hand: float) -> float:
	var r: Dictionary = doc()["reach"]
	var t := clampf((hand - float(StationCraft.SKILL_START)) / float(StationCraft.SKILL_MAX - StationCraft.SKILL_START), 0.0, 1.0)
	return lerpf(float(r["at_start"]), float(r["at_most"]), t)


## What the smith asks, `slip_cp` being the price of a slip of iron here: dearer than the iron, and dearer than all a shop
## would then pay more for the piece, so mending to sell never pays.
static func smith_price(it: ItemModel, slip_cp: float) -> int:
	var s: Dictionary = doc()["smith"]
	var now := float(GearCatalog.price_cp(it))
	var whole := float(GearCatalog.price_whole_cp(it))
	var work := whole * (float(s["remake_share"]) if broken(it) else float(s["wear_share"]) * (1.0 - share_left(it)))
	var gain := (whole - now) * ItemTrade.SHOP_PAYS * ItemTrade.PAYS_INDEX_MAX * float(s["over_gain"])
	return ceili(maxf(maxf(work, gain), maxf(float(s["least_cp"]), slip_cp * float(slips_for(it)) * float(s["iron_mult"]))))


static func state_word(it: ItemModel) -> String:
	return word("broken" if broken(it) else String(it.condition.get("state", "sound")))
