# What the character page is offered

To the PC's interface lane, from cloud SK. The page (K) had weapon families and one line of figures ("AP 12% · Poise 1.05x ·
Riposte 0.68s"). It now has words to draw: who he is, how he is, what he is good at, what he has, what is wrong, then his
numbers with a plain name each. **You draw the page; this only says what stands on it.** Today the cards are plain labels on
the right side of Overview (`CharacterScreen._render_sheet`, nine lines); replace that freely.

## How to get it

`CharacterScreen.sheet_fn` is a Callable that gives a `CharacterSheetModel` (`game/ui/models/character_sheet_model.gd`) of the
page's player, handed over the way `skill_trees_fn` is (`ValleyEconomyBinding.hub_ctx`, key `character_sheet`). Ask it when you
draw; nothing in it is kept, so a card read again is the hero as he is then. It never draws and never changes anything.

- `cards()`: the cards that say something, in the order below. Enough for a plain page.
- `who_card()`, `health_card()`, `good_at_card()`, `means_card()`, `trouble_card()`, `numbers_card()`: one at a time.
- `snapshot()`: all six by name.

Each card is the usual `UiPanelModel` card: `title`, `lines` (whole sentences, ready to draw), `status` (tone, mark, word). The
fields below are the same facts one by one, for a layout that wants them apart. **What is not so is left out; no zero is drawn.**
Words are in `en_ui.json` (`sheet.*`); nouns of the theme (trades, places, the watch) in
`data/themes/<theme>/progression/sheet.json`, both themes.

## The cards

| Card | Field | What it holds | Empty when |
|---|---|---|---|
| `who_card` | `name` | the hero's name | never ("Traveller" without a journey) |
| | `trade` | two or three words: "Sword for hire", "Merchant" | a journey from before the creator |
| | `origin` | where he grew up and his youth; or whose life he took over, and where | the same |
| | `way` | what he became and how he learned to fight | he took over a life |
| | `goal` | why he came; or whom he answers to | a taken-over person with no lord |
| | `taken_over` | true / false | |
| | `service` | rank, realm and days left in a realm's host | he serves nobody |
| | `marks` | what deeds left on his body: soot, scars... | none show, or the journey has them off |
| | `standing` | how this town sees him; his rank in the realm that holds it | a taken-over person of no special standing |
| `health_card` | `state`, `word` | `whole`, `scratched`, `hurt`, `badly`, `down` and the word for it | |
| | `hp`, `max_hp` | whole numbers, as the body has them | |
| | `stamina`, `max_stamina` | the same; -1 where there is no body to ask | |
| | `wounds`, `wound_cost` | each lasting wound (`severity`, `line`); the health all of them took | he has none |
| | `felt` | `famished hungry parched thirsty exhausted weary chilled soaked` | nothing is felt; hunger, thirst and tiredness only where the journey's needs are full |
| | `sick` | names of sicknesses he can tell he has | well, or needs not full |
| `good_at_card` | `skills` | his best, up to five: `name`, `word`, `level` (of 300), `limit`, `line`. Past the third only from level 10 on | he knows nothing yet |
| | `learning` | the skill that last rose by use: `name`, `have`, `need`, `level`, `line` | nothing has risen yet |
| `means_card` | `funds`; `load_kg`, `cap_kg` | purse and load | |
| | `homes`, `companions`, `band`, `wages` | names; the band's pay a day | he has none |
| `trouble_card` | `wanted`, `settle` | wanted, for what (in the lines), what would settle it | **the whole card is `{}` when nothing is wrong** |
| | `owed` | pay owed to the band, upkeep owed on a house: `what`, `sum`, `line` | nothing is owed |
| | `licence_out` | he had a licence to cast and it has run out | |
| `numbers_card` | `weapon` | the skill that what he holds goes by | he holds nothing a skill answers for |
| | `rows` | `name`, `value`, `note`, `line` a number | a number that is the same for everybody is not a row |

The numbers there can be: armour your blows go through, how hard your blows shake a foe, extra reach, stamina each attack costs,
how fast you draw a bow, time to answer after a parry, how fast your stamina comes back (hunger and tiredness slow it), how fast
you run and swim, how much a hard landing slows you, what a companion near you gives, Will (casters).

## Order, and what should stand largest

1. **Who.** Name and trade largest; origin, way and goal as one short paragraph.
2. **How he is.** The one word (`word`) as large as the trade, with the two bars; wounds, hunger and sickness under it.
3. **Troubles, when there are any**, beside his health: the one card that should catch the eye. Where there is none, no empty frame.
4. **Good at**: name and word large, the level small.
5. **What he has.**
6. **Numbers** last and smallest: `name` left, `value` right, `note` beneath or on focus.

## Three heroes, copied from one run (`test_sk_sheet_live`, seed 11, a fresh journey)

Sword and shield, just after an outlaw had struck him:

> **Who you are.** You grew up on a farm at the end of a lane, and drove cattle on the old roads when you were young. You sold your
> sword to whoever paid, and learned to fight with sword and shield. You came here to be free of a debt you could not pay. Few
> people in Belorgard know you yet. To the Empire of Caeliabrook you are an outsider.
> **How you are.** You are hurt. Health: 64 of 100. Stamina: 100 of 100.
> **What you are good at.** Smithing: you know the work (level 40). Blades: you know the work (level 25). Athletics: you have made
> a start (level 20). Riding: you have made a start (level 10).
> **What you have.** 205 coppers in your purse. You carry 16.6 of the 40 kilos you can bear.
> **Your numbers.** What you hold now goes by this skill: Blades. Armour your blows go through: 12%. That much of what a foe wears is
> no help against you. How hard your blows shake a foe: 5% harder. A foe shaken enough loses his balance and stands open. Extra
> reach: 12 centimetres. You hit from further off than an untrained hand. Stamina each attack costs you: 9% less. You can go on
> longer before you are out of breath. Time to answer after a parry: 1.25 seconds. Strike the foe you parried within it and the blow
> lands much harder.

A staff-bearer (same past; the test changes only how he fights):

> **Who you are.** ... You sold your sword to whoever paid, and learned to call fire and water with a staff. ...
> **How you are.** You are whole. Health: 100 of 100. Stamina: 100 of 100.
> **What you are good at.** Smithing: you know the work (level 40). Athletics: you have made a start (level 15). Blades: you have made
> a start (level 10). Riding: you have made a start (level 10). Elements: you have made a start (level 10).
> **What you have.** 205 coppers in your purse. You carry 9.5 of the 40 kilos you can bear.
> **Your numbers.** What you hold now goes by this skill: Heavy Weapons. Time to answer after a parry: 1.25 seconds. Strike the foe you
> parried within it and the blow lands much harder. Will: 74 of 74. Every spell is paid from it, and it comes back with time.

A taken-over merchant:

> **Who you are.** You took over the life of Ulf of Osufell, a merchant of Belorgard. You answer to Yvain of Keliford.
> **How you are.** You are whole. Health: 100 of 100. Stamina: 100 of 100.
> **What you are good at.** Trade: you are good (level 60). Charm: you know the work (level 42). Smithing: you know the work (level
> 40). Stewardship: you know the work (level 30).
> **What you have.** 1875 coppers in your purse. You carry 7.2 of the 40 kilos you can bear.
> **Your numbers.** What you hold now goes by this skill: Blades. Armour your blows go through: 10%. That much of what a foe wears is no
> help against you. Time to answer after a parry: 1.25 seconds. Strike the foe you parried within it and the blow lands much harder.

What a bad month reads like (from `test_sk_sheet`, a session without a scene and the month made up): "You are badly hurt. A small
wound still aches. A deep wound still pulls at you. Old wounds have cost you 28 of your 100 health for good. You are starving." and
"The watch wants you for theft. 40 coppers would settle it. You owe your fighters 9 coppers in pay. Your licence to cast has run out."

## What we found on the way

- **"Riposte 0.68s" was never the game's number.** It is worked out in `WeaponSkills.get_combat_modifiers` and nothing in a fight reads
  it. The time a parry really leaves is 1.25 seconds (`impact_feel.json`, `CombatFeelHooks`), plus what a perk adds; the page says that.
- **Everybody starts with Smithing 40** (`ItemLedger` gives each slot craft 40, `ValleySkillBookLife.seed_start` takes it over), so it
  leads the list of a drover, a hedge-witch and a merchant alike. The sheet tells it as it is. A decision for the lead: the start,
  not the sheet, is what should change.
- The left list and the perk line under the cards still say "Lv" and "PERKS", and count a weapon by the older 100-step skill; the
  sheet counts by the skill tree (300). The two start equal and need not stay so. We left them: the layout is yours.
- The pack page says an overloaded man moves slowly. We found nothing in the walking body that reads the load, so the sheet only
  says how much he carries.

## What is not proved

- Nobody has looked at it: the tests read drawn labels headless. Line breaks, height and the look at small windows are open.
- Live, by keys: his words, health after a real blow, a save, three kinds of start. **Only without a scene**: wounds and their cost,
  hunger, wanted, pay owed, the licence, the band. **By no test**: the lines for service in a host, the cell, a house bought or lost,
  sickness, companions and what they give, marks on the body, running and swimming numbers, a bow in hand.
- The page is drawn when it opens. If time ran while it is open, the health would stand still until it is opened again.
- The other theme's words are checked to be there, not seen in a journey.

## Photographs, please

1. New Journey, The Open World, Blade and shield; K at once. The whole page, then scrolled to the numbers.
2. The same after a fight at the roadside with about a third of his health gone.
3. The hedge-staff start; K with the staff in hand.
4. A Merchant's Life or Serve a Household; K at once (whose life, whom he answers to).
5. After a theft seen by the watch: the trouble card.
6. The first page at 1280 x 720 with the largest text, and with a pad: the right stick down to the last number.
