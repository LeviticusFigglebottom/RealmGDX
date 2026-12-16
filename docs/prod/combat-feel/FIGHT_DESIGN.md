# Fight design: the rhythm

A fight in REALM is a conversation of three beats, repeated until someone stops answering:

1. **Read.** The enemy winds up. You get a clean, learnable tell: the body draws back, a grunt (a deeper
   grunt and a scrape of iron for a heavy), the threat ring fills. Light wind-ups are 0.45-0.6 s, heavies
   0.85 s or more. Nothing hits you faster than 0.40 s after its tell starts.
2. **Answer.** Block (cheap, chips you a little), parry (guard raised in the last 0.18 s before contact:
   full stop, a ring of light, "Parried - strike now!"), or dodge (the only real answer to the cleaver's
   overhead, which breaks a held guard).
3. **Punish.** Every enemy attack ends in an honest recovery. That is your turn. A parried, guard-broken or
   poise-broken enemy *reels* (1.1-1.25 s, gold diamond over its head, "Reeling - strike!"). The first blow
   into a reeling enemy is a **riposte**: x1.75 damage, x2 poise, the biggest hit-stop and kick in the game,
   a layered crash, and it ends the reel. One riposte per opening.

Between the beats is **pressure**: stamina. Swinging, blocking and dodging all draw from it. A player who
swings until empty cannot block the next blow. A player who only blocks gets their guard broken.

## Feel per blow (data/combat/impact_feel.json)

| moment | hit-stop | camera | sound | picture |
|---|---|---|---|---|
| your light hit | 55-125 ms by weapon weight (dagger to greataxe) | kick 0.45-1.3 deg up + shake | whoosh by weight, then impact by material + a weight layer | sparks / chips / shards / dust / grit / pale flash, 12 cubes |
| your heavy hit | x1.3 | x1.35 | lower whoosh, +1.5 dB | bigger burst |
| riposte | +70 ms | kick 1.8, shake 0.42, FOV punch 2.5 | + parry ring + stone thud | gold ring |
| kill | +45 ms | kick 0.9 | + groan (bones rattle) | |
| enemy blocks you | 40 ms | small kick down | wood/iron knock | spark on the shield |
| you are hit | 50-120 ms by attacker weight | kick down 1-2.4 deg | leather/plate + weight layer | |
| you block | 45 ms | small kick down | knock | |
| your guard breaks | 140 ms | kick down 2.6, shake 0.55 | crash | |
| parry | 150 ms | kick 0.9 up, FOV punch 3 | parry ring + clang | gold ring, enemy reels |

Reduced motion: no kick, no shake, no FOV punch, and hit-stop capped at 90 ms.

## The three first fights (data/combat/encounter_tuning.json)

**The road bandits (Crag camp).** Three voices: the skirmisher (fast pairs, then a long recover: punish the
second slash), the cleaver (slow sweep; the overhead breaks guards, so dodge it, then hit him during his
1.3 s recovery), the marksman (keeps distance; close on him between shots). Attackers wait 0.7 s after one
blow before the next winds up, so a new player can answer one at a time. Careless play (swinging into
three people) loses; patient play wins with hp to spare.

**Ser Aldric's sparring.** One opponent, a teacher. He shields up between strikes, so spam is blocked and
chipped. His strike is readable (0.55 s) and his recovery honest; a parry makes him reel for a riposte.
He yields at 15% hp.

**The barrow occupants.** Skeletons (slow, rattle before they strike, rise again), goblins (quick and light,
break easily), the giant spider (scuttles, heavy poise). Each now has a recovery after a blow (0.7-0.9 s)
and poise that must be broken, so the barrow has the same read-answer-punish beat as the road.

Tuning numbers and the scripted fight results are in README.md (gates) and fight_log_*.txt.
