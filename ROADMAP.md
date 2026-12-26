# Roadmap

One big feature at a time. The runs own this file: choose, split into steps, tick off, change your mind and say why.

## Now
**Moths with a wish.** At every place on the road waits one moth that wants a certain garden: seven Choirbells, or all nine kinds, or no two of a kind side by side. Finish a garden there that grants it, and the moth flies along from then on. One moth at a time helps you, and each gives you something new to do. So there is a reason to go back to every lit place, the two ways at a fork lead to different helpers, and gardens stop looking alike. Chosen in entry 15 of JOURNAL.md, where the numbers are.

It takes the place of steps 4 and 5 of the road.

- [x] **1. The first moth.** Magpie at the Old Meadow wishes for all nine kinds, and can then trade two plants once a night (version 14, hidden).
- [x] **2. The fork.** Brick waits at the Fallen Wall and Drinker at the Still Pond, and a page behind a button on the map shows everyone and lets you choose. Players have it since version 15.
- [ ] **3. The rest of the road.** A wish for every place, and a new helper for as many as deserve one. Take a stretch at a time: first the Standing Stones, Twin Pools, the Ford and the Moon Well. A place whose moth has no help of its own needs another reason to grant the wish, so decide that first.
- [ ] **4. Home.** Past the Lantern Gate, once enough moths fly with you. One long garden with all your moths helping at once, that asks for more than any other. More moths make it easier. This is the end the first line of the game promises.

**Adding a moth:** an entry in `MOTHS`, a color and a drawing in `art.gd`, and if they are new, a way to count its wish (`wished` and `is_wished` in `rules.gd`) and its help (`help`, `can_carry`, `can_rest`). The page, the map, the counter and the bots then know it by themselves. "kinds", "kind" and "apart" wishes are there already. Real moths have good names: the Lackey, the Footman, the Herald, the Ghost, the Emperor.

**What fits on the screen:** the page has room for four moths at their full height on a short phone, and for five at the least. Past that the rows have to move with the thumb, or show more only for the one that is tapped. A wish and a help can be two lines of about 30 letters each.

**Wishes that work.** The first number is how often a bot that wants it wins the garden with the wish granted, on Steady. The second is how often it happens by accident. Only 24 and 50 games each, so check a wish again when it goes in. Good ones are at 30 to 80 and under 10. A wish below that is only for someone who likes it hard. The ones in the game were checked with 150 games.

| Place | Wish |
|---|---|
| Old Meadow | in the game: all nine kinds 63/0 |
| Fallen Wall | in the game: a full garden, no two of a kind side by side 57/0 |
| Still Pond | in the game: 6 Choirbells 34/4 |
| Standing Stones | 5 Gossipvines 37/0, no two of a kind side by side 54/0 |
| Twin Pools | 7 Huddlebuds 41/4, all nine kinds 50/0 |
| The Ford | 7 Lanternroots 50/8, 6 Huddlebuds 41/6 |
| Moon Well | 6 Huddlebuds 41/6 |
| Green Barrows | 7 Eldermosses 37/2, 7 Choirbells 50/2 |
| Old Bells | all nine kinds 33/0, 6 Lanternroots 33/8 |
| Hermit Hill | 7 Wallflowers 45/6, 5 Candlecaps 25/6 |
| Mirror Court | four corners of one kind 45/4 |
| The Causeway | 6 Huddlebuds 41/0, 5 Gossipvines 45/4 |
| Elder Grove | all nine kinds 45/0, a full row or column of one kind 29/2 |
| Lantern Gate | a full row or column of one kind 41/2, 6 Huddlebuds 41/6 |

**Helpers.** Wins of the greedy bot, 150 games each for the ones in the game and 100 or less for the others. Alone it wins 64 on Steady and 34 on Wild.

| Help | Steady | Wild |
|---|---|---|
| In the game: Magpie, once a night two plants trade places | 77 | 46 |
| In the game: Brick, the plant it rests on touches at the corners and not the sides, moved any time | 77 | 50 |
| In the game: Drinker, once a night an exact twin of a plant for one seed | 72 | 50 |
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
