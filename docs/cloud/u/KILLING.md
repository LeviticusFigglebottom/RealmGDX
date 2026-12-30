# A killing counts everywhere (batch 12, lane U)

The order: the lead, 30 December, 16:50 UTC. This is the half page asked for before the building.

## A hamlet of twelve, at noon
He strikes the smith once, lightly: the smith starts back and says so, no harm done. The second blow is meant. The smith is bold and
fights with his hammer; the weaver beside him would have run for her door. Whoever saw it does what a neighbour does, for there is no
watch: one runs to the horn by the well and blows it. At the horn mothers take the children in and the doors shut; three or four grown
neighbours who have the heart come with what they had in their hands, a fork, an axe, a flail, and stand between him and the houses.
If he lowers his hands they do not kill him: he may lay down the price of what he did, or go. The smith, once down, dies only of a second
blow that is meant. Then the oldest head of a house, who is the reeve here, sends to the seat; he is named to him: "Ashdown will hear of it."

## The same hamlet at night
Everybody is behind a door. Whom he meets by the well he can kill unseen; nobody cries, nothing is written against him. The dead lies there
until first light. Then somebody finds them, the horn blows, and nobody knows who it was: they speak of a stranger, and look at him
if he is still there.

## The journey after he has killed the smith
- **That day:** the forge is cold and its shutter says why. Nobody of the hamlet trades with him or tells him anything.
- **The next day:** the burial, by the custom of that people (a churchyard, a cairn, a barrow, a pyre, an urn), the whole place standing
  by, no work in the fields. The grave stays, with the name.
- **The word at the seat:** it takes as long as the road is long. Until then the towns of the realm know nothing; if he gets there
  first he can still pay. After it the watch of every town of that realm asks for him. Another realm does not ask, but it has heard.
- **His name goes before him:** on the road and in the next places they tell of the smith, and those who know his face say it to him.
- **The post:** in a village a son or a journeyman lights the forge again after some days, and knows whose blade it was. In a hamlet of twelve there is
  often nobody: then the forge stays cold for good, and they say how far the next one is.

## Rules
- Children never, and nobody who is not grown (the town's own rule, `TownDead.young`).
- Whom a story needs: he gets away wounded and keeps to his house for some days, or one of his house takes the matter over. A wall
  of "he cannot die" only where neither is possible; each such name goes to the lead in a list.
- Belorgard's own rules stay PEOPLE's. Nothing of them is written twice: who is warned, struck, down and killed is the same everywhere.

## Parts, each with a planted fault, each holding under save and load
| Part | What | Branch |
| --- | --- | --- |
| K1 | hamlets, villages, towns: struck, down, killed; the book of the dead; nobody walks again after a load | `cloud-u-killing` |
| K2 | the horn, the neighbours, the reeve who sends, the word on its way | `cloud-u-killing` |
| K3 | burial by custom, mourning, the grave, the post empty or taken over | `cloud-u-killing` |
| K4 | road folk | `cloud-u-killing-road` |
| K5 | inns of the country | `cloud-u-killing-inn` |
