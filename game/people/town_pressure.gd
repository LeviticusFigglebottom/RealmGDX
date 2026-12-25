class_name TownPressure
extends RefCounted
## The walked town's shared weather of feeling (docs/VISION.md section 2.1, owner decision 2026-12-21): moods hold a
## living band only while nothing big happens. A siege, a famine, a fire, ruins, a war or unrest in the Chronicle's
## settlement push every resident's mood far out of that band; plenty pulls it up a little. PeopleSim eases each
## person toward it: fast into a crisis (about a day), slowly out of it (about a week), so a town remembers hard times.
##
## from_settlement(row, at_war) reads one get_settlements() row (fire, ruined, famine, plague, besieged, food_security,
## prosperity, unrest, bread_short) and whether its realm is at war, and returns {value, reasons}: value is a mood offset in
## [MIN, MAX], reasons the tokens behind it, worst first (presenters word them; the people never see numbers).

const MIN := -90
const MAX := 20

## Mood offset per cause. Hard-coded on purpose (fun first): a siege must feel like a siege in every preset.
const W_SIEGE := -35
const W_FAMINE := -20
const W_PLAGUE := -18        # cloud WE: the Chronicle's plague on the town's province (row.plague)
const W_FIRE := -25
const W_RUINS := -30          # at most; -6 - 4 per burned dwelling not yet rebuilt
const W_WAR := -12
const FOOD_SAFE := 0.6       # below this the larder worries people: (FOOD_SAFE - food_security) x W_HUNGER
const W_HUNGER := 80.0
const UNREST_CALM := 0.2     # above this, (unrest - UNREST_CALM) x W_UNREST
const W_UNREST := 50.0
const W_PLENTY := 30.0       # (prosperity - 0.5) x W_PLENTY, either way
const W_TYRANT := -20        # row.tyrant_fear (0..1, cloud Y VillainRoll.fear_of) x W_TYRANT: a tyrant's men in town
const STORY_CAP := 30        # row.story_mood (cloud MQ StoryEngine.mood: what the great stories' endings left), within +-STORY_CAP


static func from_settlement(row: Dictionary, at_war: bool) -> Dictionary:
	var parts: Array = []      # [offset, token]
	if bool(row.get("besieged", false)):
		parts.append([W_SIEGE, "siege"])
	if bool(row.get("famine", false)):
		parts.append([W_FAMINE, "famine"])
	if bool(row.get("plague", false)):
		parts.append([W_PLAGUE, "plague"])
	if bool(row.get("fire", false)):
		parts.append([W_FIRE, "fire"])
	var ruined := int(row.get("ruined", 0))          # dwellings burned and not yet rebuilt
	if ruined > 0:
		parts.append([maxi(W_RUINS, -6 - 4 * ruined), "ruins"])
	if at_war:
		parts.append([W_WAR, "war"])
	var fs := float(row.get("food_security", 1.0))
	if fs < FOOD_SAFE:
		parts.append([int(round((fs - FOOD_SAFE) * W_HUNGER)), "hunger"])
	var fear := clampf(float(row.get("tyrant_fear", 0.0)), 0.0, 1.0)
	if fear > 0.0:
		parts.append([int(round(fear * W_TYRANT)), "tyrant"])
	var story := clampi(int(row.get("story_mood", 0)), -STORY_CAP, STORY_CAP)
	if story != 0:
		parts.append([story, "story"])
	var un := float(row.get("unrest", 0.0))
	if un > UNREST_CALM:
		parts.append([int(round((UNREST_CALM - un) * W_UNREST)), "unrest"])
	var pr := float(row.get("prosperity", 0.5))
	var plenty := int(round((pr - 0.5) * W_PLENTY))
	if plenty != 0:
		parts.append([plenty, "plenty" if plenty > 0 else "want"])
	parts.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]) or (int(a[0]) == int(b[0]) and String(a[1]) < String(b[1])))
	var v := 0
	var reasons: Array = []
	for p: Array in parts:
		v += int(p[0])
		if int(p[0]) < 0 or String(p[1]) == "plenty":
			reasons.append(String(p[1]))
	# Wealth lifts the mood all the same, but nobody praises the harvest over an empty larder, a sickness, a fire or a siege.
	for hard: String in ["hunger", "famine", "plague", "fire", "siege"]:
		if hard in reasons:
			reasons.erase("plenty")
	# Nor over a larder that is only just enough, nor while bread is short or dear (row.bread_short: ValleyDeeds): what is
	# said of plenty is said of barns.
	if fs < FOOD_SAFE + LOOM_HUNGER or bool(row.get("bread_short", false)):
		reasons.erase("plenty")
	return {"value": clampi(v, MIN, MAX), "reasons": reasons}


## What the town sees coming before it is here (the "it is coming" stage of TownStory): a realm at war whose town is
## not yet besieged fears a siege; a larder below FOOD_SAFE that is not yet a famine fears one; a larder close above
## FOOD_SAFE fears hunger; unrest just under UNREST_CALM fears trouble. Tokens are the same as from_settlement's.
const LOOM_HUNGER := 0.12    # food_security within this above FOOD_SAFE: hunger is coming
const LOOM_UNREST := 0.06    # unrest within this under UNREST_CALM: trouble is coming


static func looming(row: Dictionary, at_war: bool) -> Array:
	var out: Array = []
	if at_war and not bool(row.get("besieged", false)):
		out.append("siege")
	var fs := float(row.get("food_security", 1.0))
	if fs < FOOD_SAFE and not bool(row.get("famine", false)):
		out.append("famine")
	elif fs >= FOOD_SAFE and fs < FOOD_SAFE + LOOM_HUNGER:
		out.append("hunger")
	var un := float(row.get("unrest", 0.0))
	if un <= UNREST_CALM and un > UNREST_CALM - LOOM_UNREST:
		out.append("unrest")
	return out


## One hour's step of the town's felt mood toward `target`, both in tenths of a mood point (PersonStore.town_mood
## keeps tenths so a slow recovery does not round away): falls fast (1/12 of the gap an hour, about a day), recovers
## slowly (1/96 of the gap an hour, at least 0.2: most of the way back in about a week).
static func ease(cur10: int, target10: int) -> int:
	if target10 < cur10:
		return cur10 + mini(-1, (target10 - cur10) / 12)
	if target10 > cur10:
		return mini(target10, cur10 + maxi(2, (target10 - cur10) / 96))
	return cur10
