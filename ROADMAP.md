# Roadmap

One big feature at a time. The runs own this file: choose, split into steps, tick off, change your mind and say why.

## Asked for by the owner
Do these before anything else, one per run, whatever kind of run it is. Tick them off when players have them.

- [x] **Make updates easy to get.** Players have it since version 22. The menu says when a new version is ready, and one tap closes the game and opens it again with the new version. The game also looks for updates when you come back to it. Entry 24 in JOURNAL.md says how, and what is known about restarting on Android.

## Now
**Seeds from the road: new plants to find, and you choose which nine come along.** From the owner's idea of more plants along the road. The nine kinds are the same from the first garden to the last, and nobody ever decides what can grow. Entry 30 in JOURNAL.md says why this and not something else.

The rules:
- **Nine kinds are dealt, always.** A plant you found takes the place of one you leave behind, and comes in on the same night: four kinds from night 1, three from night 2, two from night 3.
- **How to find one:** it stands wild somewhere on the road, at a spot that doesn't suit it. Keep it to the end of a won garden, and its seeds are yours. It can be dug up like any other, and that is the temptation. A moth may move it or join it with another, and a twin of it is as good.
- **The place decides which one is good.** For the bots Nightshade is the best of the four on Hermit Hill and the worst at the Twin Pools, and Echo the other way around. So the ground ahead is a reason to change your nine.

| Plant | Rule | Stands wild at | Kept and won by a bot that never digs it up, and by accident |
|---|---|---|---|
| Nightshade | Glows 13. Neighbors lose 3. | Twin Pools, up and right from the middle. In the middle plot it was too hard, 26/0 | 47/5 |
| Echo | Glows like the plant across the middle. | Standing Stones, the middle plot, where it copies nothing | 46/0 |
| Arch | 12 between two of a kind, else 2. | Murk Hollow, in a corner instead of the weed there, where it is never between two | 51/4 |
| Runner Bean | Glows 2 for each plant in its row. | Elder Grove, the plot above the middle | 52/4 |

- [x] 1. The rules, the four plants with their drawings, a charm for each, and bots (version 28, entry 31). `start` in `rules.gd` takes what stayed behind and what comes instead, as in `{"candle": "shade"}`, and a garden keeps that in its save. No garden starts with any of it yet, so there was nothing to switch off.
- [x] 2. Finding them, behind `wild_ones` in `content.gd` (version 29, entry 32): the wild plant in the garden, a sign on the map, what to do with it, and the moment at the end. A place that is lit already has one too. Two of the four places come early and lie on different sides of the fork.
- [ ] 3. The page to choose your nine, tried roughly and it fits: nine tiles in three rows by night, those you found in one or two rows below, and the chosen one large above, with what it replaces. It is reached from the map and from "Which plant comes along?". A place whose moth wishes for a kind you left behind has to say so. Then the switch goes on, and a line goes in `NEWS`. What is ready for it:
  - `seeds` in the save has the kinds that were found, and `start` in `rules.gd` takes the swaps. `_new_run` in `main.gd` gives it none yet. Which kinds stay behind needs a new key in the save.
  - "You found Nightshade" at the end of a garden has to say where to go with the seeds.
  - With the switch on, the map takes 7 draw calls more, 257 at most. That is under its own limit of 300, but every picture the test takes has to stay under 250.
- [ ] 4. A level past Wild, for those who have three of them or more. The bots win 90% on Wild then, now that each has a charm of its own (81 before that), and more with a moth, so it is needed. The numbers here are from before the charms, so try them again. Murkweed at every place: in two corners, or where the fewest plots touch if the corners aren't soil. About 1.3 times what Steady asks for, but half on the first night, or two weeds end most gardens right there. With three new plants and Magpie the greedy bot wins 29 to 78% like that, depending on the place, and with the old nine 28 instead of 78 on plain ground (90 games each, Nightshade still at 14).
- [ ] 5. More plants, one at a time. Something for rich soil would be a good one. The table under "About plants" has what was tried.

## Later
- From the owner, just an idea: more modes, maybe unlocked along the road. More plants came first, see "Now". Riddles are one way: a garden half grown, four seeds you can all see, and one goal. Made by chance they are too easy, in half of them the greedy move is right each time, and only 1 in 10 has just one or two answers that beat it by 3 glow or more. A solver takes half a second for each, so the best of thousands could be picked.
- The murk creeping back over the road once Home is lit, so that every place can be freed again. The level in step 4 may already do this job.
- Another valley after Home, with its places and roads laid out anew. The map ends at the house now, `last()` in `road.gd` finds it.
- Home for longer: the house is the one place on the map that could change with what you do, for example with every kind of moth, plant or level. Only if it lets you do something new.
- Mirrorleaves are what the bots plant most, about 7 in a winning garden nearly everywhere. Wishes pull away from that. If people do the same, look at the plant itself.
- Candlecaps are the weakest plant to take along almost everywhere, and with Hermit Lilies the hardest wish. Hermit Hill suits them best. Without them the greedy bot wins 73% instead of 64, so everyone will leave them behind first. Give them something of their own before "Seeds from the road" is done.
- More ground, not tried yet: shade where plants glow half (a place for the ones that only help others), and brambles that give way once two plants grow beside them.
- A Wide Moon on the last night is harder than the others at the Standing Stones (17 of 46 won, about 32 of 52 for the others), because stones leave few corners to touch.

## About plants
For whoever adds or changes one. A new one goes at the end of `PLANTS` with night `NEVER`, and in `FOUND` with the place and the plot where it stands wild. Pick a plot where the bots called "meets" keep it in less than 10% of gardens and those called "wants" in more than 30: with a corner at the Twin Pools, Nightshade was kept by accident in 53%. It gets its rule in `_own_glow`, or in `glows` if it does something to others, a charm in `CHARMS` and `CHARM_NEEDS`, and a color and a drawing in `art.gd`. The bots and the tests then know it by themselves.

**The four in the game,** each with its own charm in place of Candlecap. Wins of the greedy bot on Steady, 150 games each. Which one is best depends on the place:

| Plant | Plain ground | Twin Pools | Hermit Hill | Causeway | Green Barrows |
|---|---|---|---|---|---|
| None, Candlecap stays | 64 | 62 | 57 | 62 | 60 |
| Nightshade | 75 | 60 | **85** | 73 | 75 |
| Echo | 80 | **75** | 69 | **76** | 74 |
| Arch | 78 | 66 | 75 | 68 | 74 |
| Runner Bean | **89** | 71 | 77 | **76** | **78** |

Nightshade, Runner Bean and Echo for Candlecap, Choirbell and Eldermoss win 95% on Steady and 90 on Wild.

**What was tried before that,** without charms of their own. Wins of the greedy bot on Steady, 135 to 150 games each. "In turn" means that the new plant takes the place of each of the nine in turn, and there the old nine win 64%.

| Plant | On plain ground, in turn | For Candlecap: plain ground, Twin Pools, Hermit Hill, Causeway, Green Barrows |
|---|---|---|
| Chosen: Nightshade, 13, neighbors lose 3 | 56 | 70, 51, 83, 69, 75 |
| Chosen: Echo, like the plant across the middle | 62 | 79, 71, 65, 70, 63 |
| Chosen: Arch, 12 between two of a kind, else 2 | 51 | 72, 61, 67, 60, 70 |
| Chosen: Runner Bean, 2, plus 2 for each other plant in its row | 67 | 79, 71, 73, 64, 74 |
| Strong on mounds: Nightshade with 14 | 64 | 76, 49, 87, 71, 76 (90 games) |
| Too strong: Runner Bean, 3 for each other plant in its row | 82 | 91 on plain ground |
| Too strong: takes 3 from each neighbor and glows 5 for it | 78 | wins 91 to 96% where there is water, and 77 to 89 with 4 instead of 5 |
| Strong: every plant in its row glows 2 more | 65 | 89 on plain ground. Much like the bean, so only one of the two |
| Weak for bots: 3, or 12 on a night with a moon | 41 | 60 on plain ground. They plant it for the moon and lose the night after. People may plan better |
| Runs away: 3, and keeps half the glow of the plant it replaces | 60 | nearly twice the glow of other gardens at the end, on top of itself again and again |

**The nine without one of them,** 64% with all: no Candlecap 73, no Eldermoss 69, no Hermit Lily 67, no Choirbell 67, no Gossipvine 65, no Wallflower 53, no Lanternroot 43, no Huddlebud 34, no Mirrorleaf 16. Fewer kinds don't help much further: 64 without three of them and 59 without four. An Echo can't replace the Mirrorleaf either, that wins 44. So nobody can afford to leave the Mirrorleaf behind, one more reason to look at it.

**No single trick:** bots that love one of the four win 42 to 69% on plain ground (Nightshade tried with 14).

**Together they are strong:** Nightshade, Runner Bean and Echo for Candlecap, Choirbell and Eldermoss win 88% on Steady and 81 on Wild, where the old nine win 34. That is why step 4 is there.

## About moths
For whoever adds or changes one.

**Many moths at once.** Wins of the greedy bot with moths picked by chance, on plain ground on Steady, if the garden asks for this many times the usual glow. 100 games each, 60 for all thirteen. Home has its own numbers, in entry 27 of JOURNAL.md.

| Moths | 1.0 | 1.3 | 1.5 | 1.7 | 1.9 | Glow at the end |
|---|---|---|---|---|---|---|
| 3 | 92 | 13 | 0 | 0 | 0 | 472 |
| 5 | 91 | 35 | 8 | 1 | 0 | 538 |
| 7 | 93 | 59 | 24 | 8 | 4 | 617 |
| 9 | 89 | 73 | 45 | 23 | 8 | 718 |
| 11 | 92 | 89 | 66 | 50 | 38 | 855 |
| 13 | 93 | 93 | 80 | 65 | 50 | 1056 |

All thirteen are not too much, nobody has to leave any behind. No two of them together do much more than each alone. To find "needs" for new ground, let the bot play with a target of 0 and write down the glow of every night: then every "needs" can be worked out from the same games.

**Where two helps meet:** what belongs to a plant goes where it goes: its age, its thread, the moth on it. What belongs to a plot stays: ghosts and light. A ghost even stays over a new pond. When a plant goes away for good, its thread is gone and the moth on it needs another one.

**Every moth has a help of its own,** decided in entry 18. It does something no other does, or it brings a plant that grows nowhere else. A place that inspires neither stays without a moth, and that is fine. Nobody goes for a wish that gives nothing new.

**Adding a moth:** an entry in `MOTHS`, a color and a drawing in `art.gd`. The page, the map, the counter and the bots then know it by themselves. These wishes are there: "kinds", "kind", "apart", "together" (plants with a twin beside them), "first" (plants from the first two nights) "moonlit" (plants from nights with a moon), "corners" (one kind in all four corners) and "line" (a row or column of one kind). A new one goes in `wished`, `wished_plots` and `is_wished` in `rules.gd`.
- One that brings a plant: help "bring", and "brings" says which. The plant goes at the end of `PLANTS` with night `NEVER`, gets its rule in `_own_glow`, and a color and a drawing.
- Any other help: one where the moth itself is sent to a plot goes in `SENT`, `can_send` and `_send`. One where a plant is dragged goes in `can_carry` and `_carry`. One that takes a seed goes in `COSTS`, one that never runs out in `ALWAYS`, one that works only once in a garden in `ONCE`. If it changes something new, `_if_done` has to put that back. One that goes on by itself asks `who("...")`, because you may have turned to another moth. Emperor helps while a charm is chosen, see `can_reign`. The words for it are in `_draw_info` in `main.gd`.
- `_get_help` in `tests/bots.gd` has to know how to use it.
- Real moths have good names: the Emperor, the Vapourer, the Sallow, the Quaker, the China-mark, which lives at the water.

**What fits on the screen:** the page has room for three rows of five moths on a short phone. A wish and a help can be two lines of about 40 letters each.

**Wishes that work.** The first number is how often a bot that wants it wins the garden with the wish granted, on Steady. The second is how often it happens by accident. Only 24 and 50 games each, so check a wish again when it goes in. Good ones are at 30 to 80 and under 10. A wish below that is only for someone who likes it hard. The ones in the game were checked with 150 games.

| Place | Wish |
|---|---|
| Old Meadow | in the game: all nine kinds 63/0 |
| Fallen Wall | in the game: a full garden, no two of a kind side by side 57/0 |
| Still Pond | in the game: 6 Choirbells 34/4 |
| Standing Stones | in the game: 5 Gossipvines 50/4 |
| Twin Pools | in the game: 7 Huddlebuds 44/4 |
| The Ford | in the game: 5 plants from the first two nights 42/6 |
| Moon Well | in the game: 9 plants from nights with a moon 38/6 |
| Green Barrows | in the game: 7 Eldermosses 36/0 |
| Old Bells | in the game: 20 plants with a twin beside them 52/2 (18 is 55/16, 22 is 47/0, all 25 is 25/0) |
| Hermit Hill | in the game: 7 Wallflowers 48/6 |
| Mirror Court | in the game: one kind in all four corners 39/2 |
| The Causeway | in the game: 6 Lanternroots 47/6. Also 6 Huddlebuds 41/0, 5 Gossipvines 45/4, 4 Hermit Lilies 44/5 |
| Elder Grove | all nine kinds 45/0, a full row or column of one kind 20/2 |
| Lantern Gate | in the game: 5 of one kind in a row or column 44/7 |

Wishes that don't work: one plant that glows very much, or many that glow 20. Wanting it hardly changed how often it happened. A full garden of only four kinds is just too hard for the bot (26 to 31/6 on the Causeway), and 8 of any one kind happens too often by itself (31/11). Both sound good, so look at them again if people find wishes easy.

**Helpers.** Wins of the greedy bot, 150 games each for the ones in the game and 100 or less for the others. Alone it wins 64 on Steady and 34 on Wild.

| Help | Steady | Wild |
|---|---|---|
| In the game: Magpie, once a night two plants trade places | 77 | 46 |
| In the game: Brick, the plant it rests on touches at the corners and not the sides, moved any time | 77 | 50 |
| In the game: Drinker, once a night an exact twin of a plant for one seed | 72 | 50 |
| In the game: Herald, the next seeds show on the cards | 78 | 50 |
| In the game: Lackey, once a night a Strayberry for one seed: 4 glow, and one more grows beside it every night | 75 | 56 |
| In the game: Footman, a seed in the pot gains 2 glow every night | 82 | 55 |
| In the game: Luna, once a garden a column glows double for a night | 86 | 56 |
| In the game: Ghost, once a night a plant goes and half its glow stays in the plot | 82 | 46 |
| In the game: Truelove, once a night two plants are tied together for one seed, and touch while both live | 75 | 46 |
| In the game: Old Lady, once a night any of the nine kinds for one seed | 70 | 44 |
| In the game: Alchymist, once a night two plants that touch share a plot for one seed, and both glow | 82 | 52 |
| In the game: Sallow, once a garden a plot turns into a pond for one seed | 79 | 52 |
| In the game: Emperor, once a garden two charms at once | 80 | 54 |
| Too strong: Alchymist for no seed | 98 | 89 |
| Strong: Alchymist, but with any two plants and not just those that touch | 85 | 66 |
| Too strong: Sallow for no seed, or a pond every night | 92, 97 | 72, 87 |
| Too weak: Sallow, but digging takes a whole night | 61 | 32 |
| Too strong: Emperor with all three charms | 95 | 83 |
| Too weak: once a night a whole row or column slides along | 68 | |
| Too strong: Ghost, but all of the glow stays | 91 | 78 |
| Too strong: Truelove for no seed | 94 | 73 |
| Strong: Truelove for no seed, but only one thread, or only two in a garden | 83, 84 | 58, 50 |
| Too weak: Truelove for no seed, but the two touch only each other | 58 | 35 |
| Too strong: the same as Footman with 3 glow, or with 4 | 87, 92 | 66, 79 |
| Too strong: a Strayberry for no seed, even if it glows only 2 | 82 | 63 |
| Too strong: once a night, for no seed, a plant that glows 12 and 3 less every night | 95 | 78 |
| Too weak: that plant for one seed, or dealt among the others | 62, 44 | |
| Once a night, three new seeds | 65 | 31 |
| One night may fall short | 63 | 36 |
| Strong: rests on a plant, which glows 6 more, moved any time | 83 | 61 |
| Strong: rests on a plant that touches at the corners too, but the corners don't touch it back | 86 | 60 |
| Too strong: the same, and they do touch it back | 86 | 81 |
| Too strong: once a night, plant a seed twice for one turn | 90 | |

What nights ask for stays as it is. A helper is what makes Wild and the far places friendlier.

## Done
**Murkweed** (version 26). Something in the garden that isn't on your side, from the owner's idea of a plant that spreads and does harm. A weed takes 4 glow, can't be dug up, and every night one more grows beside each. A patch with no bare plot beside it withers overnight and leaves rich soil, where whatever grows glows 4 more. It grows in one place, Murk Hollow, a second way on from the Ford, and stays there for now. Entry 28 says why the rule is what it is. With weeds the first night is the hard one: `"first"` in `PLACES` lets a garden start slowly. After it, rich soil helps: on Wild the greedy bot won a little more often with one weed than with none at all five places tried.

**Moths with a wish** (versions 14 to 25). At every place on the road but one waits a moth that wants a certain garden. Grant its wish, and it flies along and helps, one at a time, thirteen in all. Past the Lantern Gate stands the house: Home opens with five moths, all of them help there at once, and lighting it brings them home. A place in `PLACES` with "moths" is one where all help, and that number opens it. What was learned about wishes and helpers is under "About moths".

**The road home** (versions 10 to 13). A map through a dark valley with fourteen places, each with ground of its own: stones, ponds, mounds and old plants. One plant comes along from garden to garden, and what grew at a place spreads into the land around it. New places go in `PLACES` in `game/content.gd`. The bots play every one, and `needs` is set so that the greedy bot wins 50 to 65% on Steady, with every kind of plant coming along in turn.
