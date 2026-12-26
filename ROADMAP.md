# Roadmap

One big feature at a time. The runs own this file: choose, split into steps, tick off, change your mind and say why.

## Now
**Moths with a wish.** At every place on the road waits one moth that wants a certain garden: seven Choirbells, or all nine kinds, or no two of a kind side by side. Finish a garden there that grants it, and the moth flies along from then on. One moth at a time helps you, and each gives you something new to do. So there is a reason to go back to every lit place, the two ways at a fork lead to different helpers, and gardens stop looking alike. Chosen in entry 15 of JOURNAL.md, where the numbers are.

It takes the place of steps 4 and 5 of the road.

- [x] **1. The first moth.** Magpie at the Old Meadow wishes for all nine kinds, and can then trade two plants once a night (version 14, hidden).
- [x] **2. The fork.** Brick waits at the Fallen Wall and Drinker at the Still Pond, and a page behind a button on the map shows everyone and lets you choose. Players have it since version 15.
- [x] **3. On to the Moon Well.** Herald, Lackey, Footman and Luna at the next four places, and a page with room for everyone. Players have them since version 16.
- [ ] **4. The far road.** Green Barrows, Old Bells, Hermit Hill, Mirror Court, the Causeway, Elder Grove and the Lantern Gate have no moth yet. Again a stretch at a time, first the three up to Hermit Hill.
- [ ] **5. Home.** Past the Lantern Gate, once enough moths fly with you. One long garden with all your moths helping at once, that asks for more than any other. More moths make it easier. This is the end the first line of the game promises.

**Every moth has a help of its own,** decided in entry 18. It does something no other does, or it brings a plant that grows nowhere else. A place that inspires neither stays without a moth, and that is fine. Nobody goes for a wish that gives nothing new.

**Adding a moth:** an entry in `MOTHS`, a color and a drawing in `art.gd`. The page, the map, the counter and the bots then know it by themselves. These wishes are there: "kinds", "kind", "apart", "first" (plants from the first two nights) and "moonlit" (plants from nights with a moon). A new one goes in `wished` and `is_wished` in `rules.gd`.
- One that brings a plant: help "bring", and "brings" says which. The plant goes at the end of `PLANTS` with night `NEVER`, gets its rule in `_own_glow`, and a color and a drawing.
- Any other help: one where the moth itself is sent to a plot goes in `SENT`, `can_send`, `if_sent` and `send`. One that never runs out goes in `ALWAYS`. The words for it are in `_draw_info` in `main.gd`.
- `_get_help` in `tests/bots.gd` has to know how to use it.
- Real moths have good names: the Ghost, the Emperor, the Vapourer, the Old Lady, the Sallow, the Quaker.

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
| Green Barrows | 7 Eldermosses 37/2, 7 Choirbells 50/2 |
| Old Bells | all nine kinds 33/0, 6 Lanternroots 33/8 |
| Hermit Hill | 7 Wallflowers 45/6, 5 Candlecaps 25/6 |
| Mirror Court | four corners of one kind 45/4 |
| The Causeway | 6 Huddlebuds 41/0, 5 Gossipvines 45/4 |
| Elder Grove | all nine kinds 45/0, a full row or column of one kind 29/2 |
| Lantern Gate | a full row or column of one kind 41/2, 6 Huddlebuds 41/6 |

Wishes that don't work: one plant that glows very much, or many that glow 20. Wanting it hardly changed how often it happened.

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

## Later
- Another valley after Home, with its places and roads laid out anew.
- Mirrorleaves are what the bots plant most, about 7 in a winning garden nearly everywhere. Wishes pull away from that. If people do the same, look at the plant itself.
- Candlecaps are the weakest plant to take along almost everywhere, and with Hermit Lilies the hardest wish. Hermit Hill suits them best.
- More ground, not tried yet: shade where plants glow half (a place for the ones that only help others), and brambles that give way once two plants grow beside them.
- A Wide Moon on the last night is harder than the others at the Standing Stones (17 of 46 won, about 32 of 52 for the others), because stones leave few corners to touch.

## Done
**The road home** (versions 10 to 13). A map through a dark valley with fourteen places, each with ground of its own: stones, ponds, mounds and old plants. One plant comes along from garden to garden, and what grew at a place spreads into the land around it. New places go in `PLACES` in `game/content.gd`. The bots play every one, and `needs` is set so that the greedy bot wins 50 to 65% on Steady, with every kind of plant coming along in turn.
