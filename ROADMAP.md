# Roadmap

One big feature at a time. The runs own this file: choose, split into steps, tick off, change your mind and say why.

## Asked for by the owner
Do these before anything else, one per run, whatever kind of run it is. Tick them off when players have them.

- [x] **Make updates easy to get.** Players have it since version 22. The menu says when a new version is ready, and one tap closes the game and opens it again with the new version. The game also looks for updates when you come back to it. Entry 24 in JOURNAL.md says how, and what is known about restarting on Android.

## Now
**Murkweed: something in the garden that isn't on your side.** From the owner's idea of a plant that spreads and does harm. Until version 26 a garden only ever got better, and every moth makes it easier still. Entry 28 in JOURNAL.md says why the rule is what it is.

The rule: a weed takes 4 glow, can't be dug up, and every night one more grows beside each. A patch with no bare plot beside it withers overnight, and leaves rich soil, where whatever grows glows 4 more. It is meant as a danger and a chance. The bots show only the danger so far, see "Not solved" there.

- [x] 1. The rule, and one place where it grows: Murk Hollow, a second way on from the Ford. Players have it since version 26.
- [ ] 2. More of it, somewhere people choose it. Two ways to try: a level past Wild with weeds at every place, or the murk creeping back over the road once Home is lit, so that every place can be freed again. The second answers "what makes them start another garden?" for those who brought everyone home. Try with bots how many weeds a place can bear, and where: four in the corners are easy to close in, four near the middle lost nearly every game with the usual needs. "first" in `PLACES` lets a garden start slowly.
- [ ] 3. Something that wants weeds. For example a moth for the Hollow, or a plant that only grows on rich soil and comes along home from there. That one could be the first of the owner's plants to find along the road.

Entry 30 is a rethink and may choose otherwise. Then finish it as one place, which it can stay.

## Later
- From the owner, just an idea: more plants or modes, maybe unlocked along the road. Things to weigh: more kinds make it harder to get the seed you want, so players may need to choose which ones come along, and Magpie's wish counts on nine. Plants probably before modes.
- Another valley after Home, with its places and roads laid out anew. The map ends at the house now, `last()` in `road.gd` finds it.
- Home for longer: the house is the one place on the map that could change with what you do, for example with every kind of moth, plant or level. Only if it lets you do something new.
- After an update the menu says "This is version 22 now." and not what is new. A line about that would tell people what to try, but it needs a text in `game/`, because `release/notes.md` isn't in the pack.
- Mirrorleaves are what the bots plant most, about 7 in a winning garden nearly everywhere. Wishes pull away from that. If people do the same, look at the plant itself.
- Candlecaps are the weakest plant to take along almost everywhere, and with Hermit Lilies the hardest wish. Hermit Hill suits them best.
- More ground, not tried yet: shade where plants glow half (a place for the ones that only help others), and brambles that give way once two plants grow beside them.
- A Wide Moon on the last night is harder than the others at the Standing Stones (17 of 46 won, about 32 of 52 for the others), because stones leave few corners to touch.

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
**Moths with a wish** (versions 14 to 25). At every place on the road but one waits a moth that wants a certain garden. Grant its wish, and it flies along and helps, one at a time, thirteen in all. Past the Lantern Gate stands the house: Home opens with five moths, all of them help there at once, and lighting it brings them home. A place in `PLACES` with "moths" is one where all help, and that number opens it. What was learned about wishes and helpers is under "About moths".

**The road home** (versions 10 to 13). A map through a dark valley with fourteen places, each with ground of its own: stones, ponds, mounds and old plants. One plant comes along from garden to garden, and what grew at a place spreads into the land around it. New places go in `PLACES` in `game/content.gd`. The bots play every one, and `needs` is set so that the greedy bot wins 50 to 65% on Steady, with every kind of plant coming along in turn.
