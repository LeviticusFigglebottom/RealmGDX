# U's rows for the table of all quests (the lead's standard of 31 December)

Read off the running game: the logs of `test_rumours_journey`, `test_news_asked_for`, `test_land_horn`, `test_land_killed`, `test_land_traces`,
`test_land_kin`, `test_road_killed` on 31 December, Linux, no picture. yes / no / part / not known (not seen running). "Branch" is where a cure lies.

| Kind | Cause in one sentence | Each step from the one before | Notice only where nothing else tells | How big | By when, and what if he does not come | End told by somebody | End seen in the world |
|---|---|---|---|---|---|---|---|
| **A rumour of a place** ("They say beasts breed at the wolf den under the fallen oak. A short walk south-east along the deepwood trail.") | yes: the teller says what and where; **why him: no**, it is told to anybody who asks | yes: asked, told, the way said, a mark on the map in the teller's words | **was no:** "Rumour marked on your map: they say ..." repeated the sentence just heard, up to three times a day. Now one word, the first time of all, that the map has it. `cloud-u-standard` | no | no: it fades after seven days, and the map says "an old rumour" only then | **was no:** a notice and the journal ("Aldous said ... Not so"). Now whoever told him asks after it when he comes back, by how it was. `cloud-u-standard` | yes: what stands there is what the notice says (true, less, not so) |
| **A rumour of trade** ("they are short of flour in Belunford") | yes | yes since tonight: a load that does not come has its reason, and who goes without where the board shows it ("... with the sickness there, and Thornby goes without"); a dear one says what it fetches ("they pay nearly double"). `cloud-u-standard` | as above, the same cure | no | no; the shortage ends by itself and nobody says so | as above | yes: the board and the stalls there have that price that hour (W's) |
| **Who wants the realm's chair** (a name at the wanted post) | yes since today: "There's a price on a name at the wanted post. Katla of Caelithas. Means to have the chair ..." `cloud-u-news-p4` | yes: told, then he can ask others, then the post has the deed | yes | part: "the chair of the realm" says it | no | not known (Y's and PR's from there on) | not known |
| **He has struck or killed somebody of a small place** | yes: the oldest says it to his face ("You came to our doors and raised your hand to one of us. What have you to say to that?") | yes: the runner, the alarm, the neighbours, the word | yes: only who raises the alarm, and that somebody is sent to the seat | part: "Ailsa Kinbeg of Caelunmund sends to Fenarfell" | **yes: "By tomorrow they know your name there."** Before that only the place itself can take him ("Go with them", on the card); the seat's court has nothing against him until the word is there (I had it wrong here: read in `ValleyLaw.asked_here`) | yes: the oldest; next day the place speaks of it, and the next place has heard | yes: the grave with the name, a cold forge, doors shut, somebody in the work after days |
| **He has killed on the road** | his own deed | yes | yes: "{name} has seen your face and is getting away. Before long they will know of it in {town}." Nobody else could tell him | no | part: "before long" can be half an hour or a day; the game knows which | yes: other travellers tell of it | yes: a body, then a cairn with the name; those who went that way every day are missing for six days |
| **Nobody saw it** | his own deed | yes: a dog, blood on the sleeve, a purse that is known, each said by a person | yes | no | no: that water takes the blood off is said nowhere | yes: whoever sees it says it | yes |
| **One of the dead one's house on a road** | yes: "{dead} of {place} was of my house." | yes: his name was known, they walked a day | yes | yes, by what is said | needs none: it is settled there and then | yes: in that talk or fight | yes: nobody comes a second time |

**Done since:** the reason in a rumour of trade (`cloud-u-standard`); "before long" on the road is now what the game knows (`cloud-u-killing`, past the READY sha). **Dropped:** "answer for it at the seat before the word is there": it is not so in the game, so nobody shall say it.
**Left:** scale and deadline. MQ has named the fields (INBOX_INTERFACE, 31 December); the call that takes them, `PlayerQuestLog.set_task` on `claude/cloud-mq-tasks`, is not built yet, so nothing is written. What U's kinds would put there, as a plan and not as work done:

| Field | A rumour | He has killed, and somebody got away |
|---|---|---|
| Is it an entry? | no quest of his: a mark and a line in the journal. It becomes a task only if he asks to have it kept | not a quest either; a line, as long as word is on its way |
| `aim` | "See for yourself what stands at {name}." | none: nobody sets him one, the choice is his |
| `who`, `why` | who told him; the claim, with its reason where it has one | the one who saw him; what he did |
| `scale` | 0; 1 where the claim is a host or a siege | 0; 1 when a town asks for him, 2 when the realm does |
| `due`, `due_hour`, `due_what`, `if_late` | -1: a rumour only grows old | the hour the town knows (`RoadDead`), "word reaches {town}", "The watch there will ask for you." |
| `gain`, `loss` | what the claim says it fetches, else "" | "" and the fine, where there is one |
| `fresh` | false: he has just been told | true: nobody else can tell him |

**Not mine, not judged here:** toll and tax, the serjeant, marches and sieges: W or PR, as the lead has it; I can fill them if you want.
